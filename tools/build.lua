-- Builds the language packs WayfarersTale_Data_<locale> from the quest source
-- files in data/quests/ and the name lists in data/names/.
--
--   lua5.1 tools/build.lua          build and write the packs
--   lua5.1 tools/build.lua --check  validate and fail if the packs are out of date
--
-- Source file (one per quest, data/quests/<area>/<questID>.lua):
--   return {
--     id = 788, zone = 363, spoiler = 0,              -- zone: AreaTable ID, name from {zone:363}
--     chain = { prev = 4641, next = 789 },            -- optional
--     source = "where the story comes from",
--     text = {
--       deDE = { narrative = "{npc:3143} ...", teaser = "...", review = "checked", by = "Author" },
--       enUS = { narrative = "...", review = "draft", by = "Author" },
--     },
--   }
-- Names in texts are placeholders like {npc:3143}, {quest:788}, {item:4905},
-- {object:12}, {zone:363}; data/names/<locale>.lua maps them to names, on top of
-- the official names imported from QuestieDB (data/generated/questiedb.lua).
-- Without a chain in the source, the build takes previous/next from the import.
-- Zone introductions (one per zone, data/zones/<area>.lua), shown when a character first enters the zone:
--   return { zone = 17, source = "...", text = { deDE = { intro = "...", review = "checked", by = "Author" } } }
-- The packs key them by the zone's name in each language, since the game knows zones by name.
-- "by" names the author or translator of a text. It never goes into the packs
-- (nothing about authors is shown in the game); the build lists them in CREDITS.md.
local Build = { log = io.stderr, out = io.stdout }

Build.LOCALES = { "deDE", "enUS" }
Build.MAX_WORDS = 100
Build.MAX_TEASER_WORDS = 30
Build.MAX_INTRO_WORDS = 80
local TOP_KEYS = { id = true, zone = true, spoiler = true, chain = true, source = true, text = true }
local TEXT_KEYS = { narrative = true, teaser = true, review = true, by = true }
local ZONE_KEYS = { zone = true, source = true, text = true }
local ZONE_TEXT_KEYS = { intro = true, review = true, by = true }
local PLACEHOLDER = "{(%a+):([%w_]+)}"
local KINDS = { npc = true, quest = true, item = true, object = true, zone = true }

local function sorted(map)
    local keys = {}
    for key in pairs(map) do keys[#keys + 1] = key end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    return keys
end

-- Reuse the addon's own record check, so build and game agree on the format.
local function loadValidator(root)
    local ns = { ValidID = function(value)
        value = tonumber(value)
        if value and value > 0 and value <= 2147483647 and value == math.floor(value) then return value end
    end, NormalizeLocale = function(locale) return locale end }
    local chunk = assert(loadfile(root .. "WayfarersTale/Data.lua"))
    setfenv(chunk, { ipairs = ipairs, type = type, tonumber = tonumber, math = math })
    chunk("WayfarersTale", ns)
    return ns.Data.ValidateQuest
end

local function words(text)
    local count = 0
    for _ in text:gmatch("%S+") do count = count + 1 end
    return count
end

local function loadTable(path)
    local chunk, err = loadfile(path)
    if not chunk then return nil, err end
    setfenv(chunk, {})
    local ok, result = pcall(chunk)
    if not ok then return nil, result end
    if type(result) ~= "table" then return nil, "does not return a table" end
    return result
end

local function listFiles(dir)
    local files = {}
    local pipe = io.popen('find "' .. dir .. '" -name "*.lua" -type f 2>/dev/null | sort')
    for line in pipe:lines() do files[#files + 1] = line end
    pipe:close()
    return files
end

-- German stories address the player with "du". Returns formal words found in
-- a text (placeholders are skipped, so official names like "Euer Platz" pass).
local FORMAL = { Euch = true, Euer = true, Eure = true, Euren = true, Eurem = true, Eurer = true, Eures = true,
    Ihnen = true, Ihr = true, Ihre = true, Ihren = true, Ihrem = true, Ihrer = true, Ihres = true, Sie = true }
function Build.FormalWords(text)
    local found = {}
    text = text:gsub(PLACEHOLDER, "x")
    for before, word in text:gmatch("(%S*)%s+(%a+)") do
        -- Capitalized at a sentence start is ordinary German ("Sie" = they).
        if FORMAL[word] and not before:find("[%.!%?:]$") then found[#found + 1] = word end
    end
    return found
end

-- Replaces placeholders; returns the text and a list of missing keys.
function Build.Resolve(text, names, used)
    local missing = {}
    local result = text:gsub(PLACEHOLDER, function(kind, id)
        local key = kind .. ":" .. id
        if not KINDS[kind] then missing[#missing + 1] = key .. " (unknown kind)"; return nil end
        local name = names[key]
        if not name then missing[#missing + 1] = key; return nil end
        if used then used[key] = name end
        return name
    end)
    return result, missing
end

-- Word limit, names, stray braces and the "du" form of one text field (skipped when not a string).
local function checkText(add, locale, field, value, limit, names)
    if type(value) ~= "string" then return end
    local text, missing = Build.Resolve(value, names[locale] or {})
    if words(text) > limit then add("%s: %s has %d words (max. %d)", locale, field, words(text), limit) end
    for _, key in ipairs(missing) do add("%s: %s has unresolved name %s", locale, field, key) end
    if text:find("[{}]") then add("%s: %s has a stray brace", locale, field) end
    if locale == "deDE" then
        for _, word in ipairs(Build.FormalWords(value)) do
            add("deDE: %s uses formal %q, write \"du\"", field, word)
        end
    end
end

-- Checks one source record; returns a list of problems.
function Build.Check(record, path, names, validate)
    local problems = {}
    local function add(text, ...) problems[#problems + 1] = path .. ": " .. text:format(...) end
    for key in pairs(record) do
        if not TOP_KEYS[key] then add("unknown field %q", tostring(key)) end
    end
    local fileID = tonumber(path:match("(%d+)%.lua$"))
    if record.id ~= fileID then add("id %s does not match file name", tostring(record.id)) end
    if type(record.source) ~= "string" or record.source == "" then add("source missing") end
    if type(record.text) ~= "table" or next(record.text) == nil then
        add("text missing")
        return problems
    end
    for locale, entry in pairs(record.text) do
        local known = false
        for _, wanted in ipairs(Build.LOCALES) do known = known or wanted == locale end
        if not known then add("unknown locale %s", tostring(locale)) end
        if type(entry) ~= "table" then
            add("%s: not a table", tostring(locale))
        else
            for key in pairs(entry) do
                if not TEXT_KEYS[key] then add("%s: unknown field %q", locale, tostring(key)) end
            end
            local quest = { narrative = entry.narrative, teaser = entry.teaser, review = entry.review,
                spoiler = record.spoiler, chain = record.chain, zone = record.zone }
            local reason = validate(quest)
            if reason then add("%s: %s", locale, reason) end
            if entry.review == nil then add("%s: review missing", locale) end
            if type(entry.by) ~= "string" or entry.by == "" then add("%s: by (author) missing", locale) end
            if type(record.zone) == "number" and not (names[locale] or {})["zone:" .. record.zone] then
                add("%s: zone has no name zone:%d", locale, record.zone)
            end
            checkText(add, locale, "narrative", entry.narrative, Build.MAX_WORDS, names)
            checkText(add, locale, "teaser", entry.teaser, Build.MAX_TEASER_WORDS, names)
        end
    end
    return problems
end

-- Checks one zone introduction source (data/zones/<area>.lua); returns a list of problems.
function Build.CheckZone(record, path, names)
    local problems = {}
    local function add(text, ...) problems[#problems + 1] = path .. ": " .. text:format(...) end
    for key in pairs(record) do
        if not ZONE_KEYS[key] then add("unknown field %q", tostring(key)) end
    end
    if type(record.source) ~= "string" or record.source == "" then add("source missing") end
    if type(record.zone) ~= "number" then add("zone missing") end
    if type(record.text) ~= "table" or next(record.text) == nil then
        add("text missing")
        return problems
    end
    for locale, entry in pairs(record.text) do
        if type(entry) ~= "table" or not (names[locale] or {})["zone:" .. tostring(record.zone)] then
            add("%s: not a table or zone has no name zone:%s", tostring(locale), tostring(record.zone))
        else
            for key in pairs(entry) do
                if not ZONE_TEXT_KEYS[key] then add("%s: unknown field %q", locale, tostring(key)) end
            end
            if type(entry.intro) ~= "string" or entry.intro == "" then add("%s: intro missing", locale) end
            if entry.review ~= "draft" and entry.review ~= "checked" then add("%s: review invalid", locale) end
            if type(entry.by) ~= "string" or entry.by == "" then add("%s: by (author) missing", locale) end
            checkText(add, locale, "intro", entry.intro, Build.MAX_INTRO_WORDS, names)
        end
    end
    return problems
end

-- Renders a Lua value deterministically.
local function render(value, indent)
    if type(value) == "string" then return string.format("%q", value) end
    if type(value) ~= "table" then return tostring(value) end
    local pad, lines = indent .. "    ", {}
    for _, key in ipairs(sorted(value)) do
        local label = type(key) == "number" and "[" .. key .. "]" or string.format("[%q]", key)
        lines[#lines + 1] = pad .. label .. " = " .. render(value[key], pad) .. ","
    end
    return "{\n" .. table.concat(lines, "\n") .. "\n" .. indent .. "}"
end

local TITLES = { deDE = "Deutsch", enUS = "English" }

-- Builds { [locale] = { [relativePath] = content } } and the problem list.
-- root: repository root; dataDir: defaults to root .. "data/".
function Build.Run(root, dataDir)
    dataDir = dataDir or root .. "data/"
    local validate = loadValidator(root)
    local problems, names, packs = {}, {}, {}
    -- Imported facts (tools/import_questiedb.lua); hand-written names win over imported ones.
    local imported = loadTable(dataDir .. "generated/questiedb.lua") or { quests = {}, names = {} }
    for _, locale in ipairs(Build.LOCALES) do
        local path = dataDir .. "names/" .. locale .. ".lua"
        local list, err = loadTable(path)
        if not list and io.open(path) then problems[#problems + 1] = path .. ": " .. err end
        names[locale] = {}
        for key, name in pairs(imported.names[locale] or {}) do names[locale][key] = name end
        for key, name in pairs(list or {}) do names[locale][key] = name end
    end
    local seen, credits = {}, {}
    local function packFor(locale)
        packs[locale] = packs[locale] or { quests = {}, entities = {} }
        return packs[locale]
    end
    local function credit(locale, by, kind)
        credits[locale] = credits[locale] or {}
        local counts = credits[locale][by] or { story = 0, intro = 0 }
        credits[locale][by] = counts
        counts[kind] = counts[kind] + 1
    end
    for _, path in ipairs(listFiles(dataDir .. "quests")) do
        local short = path:sub(#dataDir + 1)
        local record, err = loadTable(path)
        if not record then
            problems[#problems + 1] = short .. ": " .. err
        else
            local facts = imported.quests[record.id]
            if record.chain == nil and facts and (facts.prev or facts.next) then
                record.chain = { prev = facts.prev, next = facts.next }
            end
            local found = Build.Check(record, short, names, validate)
            for _, problem in ipairs(found) do problems[#problems + 1] = problem end
            if seen[record.id] then problems[#problems + 1] = short .. ": duplicate id, also in " .. seen[record.id] end
            seen[record.id] = short
            if #found == 0 then
                for locale, entry in pairs(record.text) do
                    local pack = packFor(locale)
                    pack.quests[record.id] = {
                        title = names[locale]["quest:" .. record.id],
                        narrative = (Build.Resolve(entry.narrative, names[locale], pack.entities)),
                        teaser = entry.teaser and (Build.Resolve(entry.teaser, names[locale], pack.entities)),
                        review = entry.review, spoiler = record.spoiler, chain = record.chain,
                        zone = type(record.zone) == "number"
                            and (Build.Resolve("{zone:" .. record.zone .. "}", names[locale], pack.entities))
                            or record.zone,
                    }
                    credit(locale, entry.by, "story")
                end
            end
        end
    end
    -- Zone introductions, keyed by the zone's name in each language (the game looks them up by name).
    local zonesSeen = {}
    for _, path in ipairs(listFiles(dataDir .. "zones")) do
        local short = path:sub(#dataDir + 1)
        local record, err = loadTable(path)
        local found = record and Build.CheckZone(record, short, names) or { short .. ": " .. tostring(err) }
        for _, problem in ipairs(found) do problems[#problems + 1] = problem end
        if record and zonesSeen[record.zone] then
            problems[#problems + 1] = short .. ": duplicate zone, also in " .. zonesSeen[record.zone]
        elseif #found == 0 then
            zonesSeen[record.zone] = short
            for locale, entry in pairs(record.text) do
                local pack = packFor(locale)
                pack.zones = pack.zones or {}
                pack.zones[names[locale]["zone:" .. record.zone]] = (Build.Resolve(entry.intro, names[locale],
                    pack.entities))
                credit(locale, entry.by, "intro")
            end
        end
    end
    local files = {}
    for locale, pack in pairs(packs) do
        local folder = "WayfarersTale_Data_" .. locale .. "/"
        files[folder .. "WayfarersTale_Data_" .. locale .. ".toc"] = table.concat({
            "## Interface: 16001",
            "## Title: Wayfarer's Tale – " .. TITLES[locale],
            "## Notes: Story data, loaded on demand by Wayfarer's Tale. Generated by tools/build.lua.",
            "## Author: DocCr0c",
            "## X-License: GPL-3.0-or-later",
            "## LoadOnDemand: 1",
            "## Dependencies: WayfarersTale",
            "",
            "Data.lua",
            "",
        }, "\n")
        files[folder .. "Data.lua"] = "-- Generated by tools/build.lua from data/. Do not edit.\n"
            .. "WayfarersTale.RegisterDataPack(\"" .. locale .. "\", " .. render(pack, "") .. ")\n"
    end
    local lines = { "# Credits", "",
        "Authors and translators of the quest stories and zone introductions, generated by tools/build.lua",
        "from the `by` field of the sources in data/quests/ and data/zones/. Not shown in the game.", "" }
    local function count(number, one, many)
        return number > 0 and ("%d %s"):format(number, number == 1 and one or many) or nil
    end
    for _, locale in ipairs(Build.LOCALES) do
        if credits[locale] then
            lines[#lines + 1] = "## " .. TITLES[locale]
            lines[#lines + 1] = ""
            for _, name in ipairs(sorted(credits[locale])) do
                local counts, parts = credits[locale][name], {}
                parts[#parts + 1] = count(counts.story, "story", "stories")
                parts[#parts + 1] = count(counts.intro, "zone introduction", "zone introductions")
                lines[#lines + 1] = ("- %s (%s)"):format(name, table.concat(parts, ", "))
            end
            lines[#lines + 1] = ""
        end
    end
    files["CREDITS.md"] = table.concat(lines, "\n")
    return files, problems
end

local function read(path)
    local handle = io.open(path, "rb")
    if not handle then return nil end
    local content = handle:read("*a")
    handle:close()
    return content
end

function Build.Main(args, root, dataDir)
    root = root or "./"
    local check = args[1] == "--check"
    local files, problems = Build.Run(root, dataDir)
    for _, problem in ipairs(problems) do Build.log:write(problem, "\n") end
    if #problems > 0 then return 1 end
    local stale = {}
    -- Packs on disk that the build no longer produces are stale too.
    for _, locale in ipairs(Build.LOCALES) do
        local folder = "WayfarersTale_Data_" .. locale .. "/"
        for _, name in ipairs({ "WayfarersTale_Data_" .. locale .. ".toc", "Data.lua" }) do
            if files[folder .. name] == nil and read(root .. folder .. name) then
                stale[#stale + 1] = folder .. name
                if not check then os.remove(root .. folder .. name) end
            end
        end
    end
    for _, path in ipairs(sorted(files)) do
        if read(root .. path) ~= files[path] then
            if check then
                stale[#stale + 1] = path
            else
                local folder = path:match("^(.*)/")
                if folder then os.execute('mkdir -p "' .. root .. folder .. '"') end
                local handle = assert(io.open(root .. path, "wb"))
                handle:write(files[path])
                handle:close()
            end
        end
    end
    if check and #stale > 0 then
        Build.log:write("Out of date, run lua5.1 tools/build.lua: ", table.concat(stale, ", "), "\n")
        return 1
    end
    local count = 0
    for _ in pairs(files) do count = count + 1 end
    Build.out:write(("%d pack files %s, no problems.\n"):format(count, check and "up to date" or "written"))
    return 0
end

if arg and arg[0] and arg[0]:match("build%.lua$") then
    os.exit(Build.Main(arg))
end

return Build
