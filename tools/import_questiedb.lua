-- Imports quest facts and official names for WoW: Forever from a QuestieDB
-- checkout into data/generated/questiedb.lua. Run it only when the area list
-- in data/import.lua changes or QuestieDB should be refreshed:
--
--   git clone --depth 1 https://github.com/Questie/QuestieDB.git /tmp/qdb
--   lua5.1 tools/import_questiedb.lua /tmp/qdb
--
-- Taken per quest: givers and enders, previous/next quest, objectives (NPCs,
-- items, objects) and the names of all of them in enUS and deDE.
-- QuestieDB is GPLv3 (see its LICENSE.md); its raw Forever tables come from
-- Questie and partly from client traces. The Questie name and logo are not used.
local Import = {}

local LOCALES = { deDE = "deDE" }
local Q = { name = 1, startedBy = 2, finishedBy = 3, requiredRaces = 6, requiredClasses = 7, objectives = 10,
    preQuestSingle = 13, exclusiveTo = 16, zoneOrSort = 17, requiredSkill = 18, nextQuestInChain = 22,
    specialFlags = 24, breadcrumbForQuestId = 27 }
local NPC_FRIENDLY = 13 -- npcKeys.friendlyToFaction: "A", "H" or "AH"
-- QuestieDB's classic faction masks (raceMaskById of human, dwarf, night elf, gnome / orc, undead, tauren, troll).
local ALLIANCE_MASK, HORDE_MASK = 1 + 4 + 8 + 64, 2 + 16 + 32 + 128

-- Every module the file imports is one table that records what gets assigned.
local function stubEnv(locale, store)
    local module = setmetatable({}, {
        __index = function(tbl, key) local value = {}; rawset(tbl, key, value); store[key] = value; return value end,
        __newindex = function(tbl, key, value) rawset(tbl, key, value); store[key] = value end,
    })
    return {
        GetLocale = function() return locale end,
        QuestieLoader = { ImportModule = function() return module end },
        loadstring = loadstring,
    }
end

-- Runs a QuestieDB file in a stub and returns the tables it assigned.
local function runFile(path, locale)
    local chunk = loadfile(path)
    if not chunk then return {} end
    local store = {}
    setfenv(chunk, stubEnv(locale or "enUS", store))
    chunk()
    return store
end

local function rawTable(path, field)
    local text = assert(runFile(path)[field], path .. ": " .. field .. " not found")
    return assert(loadstring(text))()
end

-- Lookup for one locale: base file, then client traces on top (trace wins).
local function lookup(root, dir, field, locale)
    local result = {}
    for _, path in ipairs({ root .. "/l10n/Forever/" .. dir .. "/" .. locale .. ".lua",
        root .. "/l10n/Forever/traces/" .. dir .. "/" .. locale .. ".lua" }) do
        local assigned = runFile(path, locale)[field]
        local loader = assigned and assigned[locale]
        if type(loader) == "function" then
            for id, value in pairs(loader()) do result[id] = value end
        end
    end
    return result
end

-- Who may take a quest, as a race bit mask (0 = everyone). QuestieDB leaves many masks at 0 and Questie guesses
-- the faction from the quest givers (src/derived/requiredRaces.lua, ApplyQuestieCompatibility); the same guess here.
local function raceMask(row, npcs)
    local mask = tonumber(row[Q.requiredRaces]) or 0
    if mask ~= 0 then return mask end
    local alliance, horde = false, false
    for _, id in pairs((row[Q.startedBy] or {})[1] or {}) do
        local friendly = npcs[id] and npcs[id][NPC_FRIENDLY]
        if friendly == "A" or friendly == "AH" then alliance = true end
        if friendly == "H" or friendly == "AH" then horde = true end
    end
    if alliance ~= horde then return alliance and ALLIANCE_MASK or HORDE_MASK end
    return 0
end

-- QuestieDB writes 0 for "no quest" in some Forever rows.
local function nonzero(id)
    if id ~= 0 then return id end
end

local function first(list)
    return type(list) == "table" and list[1] or nil
end

local function ids(list, out)
    for _, id in ipairs(list or {}) do out[#out + 1] = id end
    return out
end

local function sortedUnique(list)
    local seen, result = {}, {}
    for _, id in ipairs(list) do
        if not seen[id] then seen[id] = true; result[#result + 1] = id end
    end
    table.sort(result)
    return result
end

-- Forever's new content (Mount Hyjal, Riverglades, Zephras Isle, ...) is missing from the raw tables: QuestieDB
-- adds it through its Forever correction providers. They are run in a sandbox (no io, os or require) in QuestieDB's
-- static order, Horde's dynamic corrections last; only rows the raw tables lack are taken, so existing quests keep
-- exactly their raw facts.
local PROVIDERS = {
    { "quest", "generated/foreverBaseQuest.lua" }, { "npc", "generated/foreverBaseNpc.lua" },
    { "object", "generated/foreverBaseObject.lua" }, { "item", "generated/foreverBaseItem.lua" },
    { "quest", "traces/foreverQuestTraces.lua" }, { "quest", "traces/foreverQuestRelationTraces.lua" },
    { "npc", "traces/foreverNpcTraces.lua" }, { "object", "traces/foreverObjectTraces.lua" },
    { "item", "traces/foreverItemTraces.lua" },
    { "quest", "foreverQuestFixes.lua" }, { "npc", "foreverNPCFixes.lua" },
    { "object", "foreverObjectFixes.lua" }, { "item", "foreverItemFixes.lua" },
    { "quest", "traces/foreverQuestDynamicTraces.lua", "LoadDynamic" },
    { "quest", "foreverQuestFixes.lua", "LoadDynamic" },
}
local DATA_FIELD = { quest = "questData", npc = "npcData", object = "objectData", item = "itemData" }

local function readFile(path)
    local handle = io.open(path, "rb")
    if not handle then return nil end
    local text = handle:read("*a")
    handle:close()
    return text
end

-- Field keys with QuestieDB's authoring aliases: name = set, name_add = add to the list, name_remove = remove.
local function metaKeys(root, file)
    local text = readFile(root .. "/src/meta/" .. file) or ""
    local keys = {}
    for name, index in (text:match("keys%s*=%s*(%b{})") or ""):gmatch("%[%s*'([%w_]+)'%s*%]%s*=%s*(%d+)") do
        index = tonumber(index)
        keys[name], keys[name .. "_add"], keys[name .. "_remove"] = index, index + 1000, index - 1000
    end
    return keys
end

local function autoTable()
    local function create(tbl, key) local value = {}; rawset(tbl, key, value); return value end
    return setmetatable({}, { __index = create })
end

local SAFE = { "pairs", "ipairs", "type", "tostring", "tonumber", "next", "select", "unpack", "error", "assert",
    "setmetatable", "rawget", "rawset", "loadstring" }
local function sandbox(extra)
    local env = { math = math, string = string, table = table, print = function() end }
    for _, name in ipairs(SAFE) do env[name] = _G[name] end
    for key, value in pairs(extra) do env[key] = value end
    return env
end

-- The constant tables the providers read (zone IDs, race and class masks, sort keys, ...), Forever's sets first.
local function constants(root)
    local lib = { Enum = {} }
    for _, name in ipairs({ "constants", "expansions", "zones", "quests", "factions", "professions", "npcs",
        "phases", "items", "icons", "waypoints" }) do
        local chunk = loadfile(root .. "/src/corrections/enum/" .. name .. ".lua")
        if chunk then
            setfenv(chunk, sandbox({}))
            pcall(chunk, nil, lib)
        end
    end
    local enum = lib.Enum
    local byExpansion = enum.byExpansion or {}
    local forever, classic = byExpansion.Forever or {}, byExpansion.Classic or {}
    return function(name)
        if enum[name] ~= nil and name ~= "classKeys" and name ~= "npcFlags" then return enum[name] end
        return forever[name] or classic[name] or {}
    end
end

local function merge(old, add)
    old = type(old) == "table" and old or {}
    local nested = false
    for _, value in pairs(add) do nested = nested or type(value) == "table" end
    if not nested then
        for _, value in ipairs(add) do old[#old + 1] = value end
        return old
    end
    for index, list in pairs(add) do -- positional groups such as {nil, {objectIDs}}
        if type(list) == "table" then
            local current, seen = type(old[index]) == "table" and old[index] or {}, {}
            for _, value in ipairs(current) do seen[value] = true end
            for _, value in ipairs(list) do
                if type(value) == "table" or not seen[value] then current[#current + 1] = value end
            end
            old[index] = current
        end
    end
    return old
end

local function strip(old, remove)
    if type(old) ~= "table" or type(remove) ~= "table" then return nil end
    local function without(list, drop)
        local gone, result = {}, {}
        for _, value in ipairs(drop) do gone[value] = true end
        for _, value in ipairs(list) do if not gone[value] then result[#result + 1] = value end end
        return result
    end
    local nested = false
    for _, value in pairs(remove) do nested = nested or type(value) == "table" end
    if not nested then return without(old, remove) end
    for index, list in pairs(remove) do
        if type(list) == "table" and type(old[index]) == "table" then old[index] = without(old[index], list) end
    end
    return old
end

local function apply(rows, fixes)
    for id, fields in pairs(type(fixes) == "table" and fixes or {}) do
        if type(fields) == "table" then
            local row = rows[id] or {}
            rows[id] = row
            for key, value in pairs(fields) do if key < 0 then row[key + 1000] = strip(row[key + 1000], value) end end
            for key, value in pairs(fields) do if key > 0 and key < 1000 then row[key] = value end end
            for key, value in pairs(fields) do
                if key > 1000 and type(value) == "table" then row[key - 1000] = merge(row[key - 1000], value) end
            end
        end
    end
end

function Import.Additions(root, raw)
    local pick = constants(root)
    local captured = { questData = {}, npcData = {}, itemData = {}, objectData = {} }
    local QuestieDB = { questKeys = metaKeys(root, "questMeta.lua"), npcKeys = metaKeys(root, "npcMeta.lua"),
        itemKeys = metaKeys(root, "itemMeta.lua"), objectKeys = metaKeys(root, "objectMeta.lua") }
    for _, name in ipairs({ "raceKeys", "classKeys", "sortKeys", "specialFlags", "factionIDs", "questFlags",
        "npcFlags", "npcRanks", "itemClasses", "waypointPresets" }) do QuestieDB[name] = pick(name) end
    for field, rows in pairs(captured) do QuestieDB[field] = rows end
    local modules = {
        QuestieDB = QuestieDB,
        ZoneDB = { zoneIDs = pick("zoneIDs") },
        QuestieProfessions = { professionKeys = pick("professionKeys"),
            specializationKeys = pick("specializationKeys"), rankNames = pick("rankNames") },
        Phasing = { phases = pick("phases") },
        l10n = setmetatable({}, { __call = function(_, text) return text end }),
        Expansions = { Era = 1, Classic = 1, Tbc = 2, Wotlk = 3, Cata = 4, MoP = 5, Current = 1 },
    }
    local merged = { quest = {}, npc = {}, object = {}, item = {} }
    for _, step in ipairs(PROVIDERS) do
        local kind, file, method = step[1], step[2], step[3] or "Load"
        local chunk = loadfile(root .. "/src/corrections/Forever/" .. file)
        if chunk then
            local created = {}
            setfenv(chunk, sandbox({
                QuestieLoader = {
                    CreateModule = function(_, name) created[name] = {}; return created[name] end,
                    ImportModule = function(_, name) return modules[name] or autoTable() end,
                },
                Questie = autoTable(),
                UnitClassBase = function() return "WARRIOR" end,
                UnitFactionGroup = function() return "Horde" end,
            }))
            assert(pcall(chunk))
            for _, module in pairs(created) do
                if type(module[method]) == "function" then apply(merged[kind], module[method](module)) end
            end
            for id, row in pairs(captured[DATA_FIELD[kind]]) do
                merged[kind][id] = merged[kind][id] or {}
                if type(row) == "table" then for key, value in pairs(row) do merged[kind][id][key] = value end end
                captured[DATA_FIELD[kind]][id] = nil
            end
        end
    end
    local result = {}
    for kind, rows in pairs(merged) do
        result[kind] = {}
        for id, row in pairs(rows) do
            if not raw[kind][id] and row[1] then result[kind][id] = row end
        end
    end
    return result
end

function Import.Collect(root, areas)
    local quests = rawTable(root .. "/data/Forever/foreverQuestDB.lua", "questData")
    local npcs = rawTable(root .. "/data/Forever/foreverNpcDB.lua", "npcData")
    local items = rawTable(root .. "/data/Forever/foreverItemDB.lua", "itemData")
    local objects = rawTable(root .. "/data/Forever/foreverObjectDB.lua", "objectData")
    local raw = { quest = quests, npc = npcs, item = items, object = objects }
    for kind, rows in pairs(Import.Additions(root, raw)) do
        for id, row in pairs(rows) do raw[kind][id] = row end
    end
    local zones = {}
    for _, area in ipairs(areas) do zones[area.zone] = area.key end

    local result = { quests = {}, names = { enUS = {}, deDE = {} } }
    local wanted = { npc = {}, item = {}, object = {}, quest = {} }
    for questID, row in pairs(quests) do
        local area = zones[row[Q.zoneOrSort]]
        if area then
            local started, finished = row[Q.startedBy] or {}, row[Q.finishedBy] or {}
            local objectives = row[Q.objectives] or {}
            local entry = {
                area = area,
                givers = sortedUnique(ids(started[1], {})),
                enders = sortedUnique(ids(finished[1], {})),
                prev = nonzero(first(row[Q.preQuestSingle])),
                next = nonzero(row[Q.nextQuestInChain]),
                races = nonzero(raceMask(row, npcs)),
                classes = nonzero(tonumber(row[Q.requiredClasses]) or 0),
                breadcrumb = nonzero(tonumber(row[Q.breadcrumbForQuestId]) or 0) and true or nil,
                repeatable = (tonumber(row[Q.specialFlags]) or 0) % 2 == 1 or nil,
                skill = type(row[Q.requiredSkill]) == "table" and row[Q.requiredSkill][1] ~= nil or nil,
            }
            local exclusive = {}
            for _, id in ipairs(type(row[Q.exclusiveTo]) == "table" and row[Q.exclusiveTo] or {}) do
                if nonzero(id) then exclusive[#exclusive + 1] = id end
            end
            if #exclusive > 0 then entry.exclusive = sortedUnique(exclusive) end
            local mobs, loot, things = {}, {}, {}
            for _, objective in ipairs(objectives[1] or {}) do mobs[#mobs + 1] = objective[1] end
            for _, objective in ipairs(objectives[2] or {}) do things[#things + 1] = objective[1] end
            for _, objective in ipairs(objectives[3] or {}) do loot[#loot + 1] = objective[1] end
            entry.npcs, entry.items, entry.objects = sortedUnique(mobs), sortedUnique(loot), sortedUnique(things)
            result.quests[questID] = entry
            wanted.quest[questID] = true
            for _, list in ipairs({ entry.givers, entry.enders, entry.npcs }) do
                for _, id in ipairs(list) do wanted.npc[id] = true end
            end
            for _, id in ipairs(entry.items) do wanted.item[id] = true end
            for _, id in ipairs(entry.objects) do wanted.object[id] = true end
            for _, id in ipairs(started[2] or {}) do wanted.object[id] = true end
            for _, id in ipairs(finished[2] or {}) do wanted.object[id] = true end
        end
    end

    -- QuestieDB often records a link on one side only; complete previous from next. When several quests lead to
    -- the same one (race-specific starts), the previous quest is ambiguous and stays empty.
    local leading = {}
    for questID, entry in pairs(result.quests) do
        if entry.next then
            leading[entry.next] = leading[entry.next] or {}
            table.insert(leading[entry.next], questID)
        end
    end
    for nextID, from in pairs(leading) do
        local follower = result.quests[nextID]
        if follower and not follower.prev and #from == 1 then follower.prev = from[1] end
    end

    local english = { quest = quests, npc = npcs, item = items, object = objects }
    for kind in pairs(wanted) do
        for id in pairs(wanted[kind]) do
            local row = english[kind][id]
            if row then result.names.enUS[kind .. ":" .. id] = row[1] end
        end
    end
    local dirs = { quest = { "lookupQuests", "questLookup" }, npc = { "lookupNpcs", "npcNameLookup" },
        item = { "lookupItems", "itemLookup" }, object = { "lookupObjects", "objectLookup" } }
    for locale in pairs(LOCALES) do
        for kind, source in pairs(dirs) do
            local names = lookup(root, source[1], source[2], locale)
            for id in pairs(wanted[kind]) do
                local value = names[id]
                if type(value) == "table" then value = value[1] end
                if type(value) == "string" and value ~= "" then result.names[locale][kind .. ":" .. id] = value end
            end
        end
    end
    return result
end

local function sortedKeys(map)
    local keys = {}
    for key in pairs(map) do keys[#keys + 1] = key end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    return keys
end

-- A list only when its keys are exactly 1..n; a sparse ID table like { [2] = … } must stay a map
-- (the length operator gives no reliable answer for those).
local function isList(value)
    local count = 0
    for _ in pairs(value) do count = count + 1 end
    for index = 1, count do
        if value[index] == nil then return false end
    end
    return count > 0
end

local function render(value, indent)
    if type(value) == "string" then return string.format("%q", value) end
    if type(value) ~= "table" then return tostring(value) end
    if isList(value) then
        local parts = {}
        for _, item in ipairs(value) do parts[#parts + 1] = render(item, indent) end
        return "{ " .. table.concat(parts, ", ") .. " }"
    end
    local pad, lines = indent .. "    ", {}
    for _, key in ipairs(sortedKeys(value)) do
        local label = type(key) == "number" and "[" .. key .. "]" or string.format("[%q]", key)
        lines[#lines + 1] = pad .. label .. " = " .. render(value[key], pad) .. ","
    end
    if #lines == 0 then return "{}" end
    return "{\n" .. table.concat(lines, "\n") .. "\n" .. indent .. "}"
end
Import.Render = render

function Import.Main(args)
    local root = assert(args[1], "usage: lua5.1 tools/import_questiedb.lua <QuestieDB checkout>")
    local config = assert(loadfile("data/import.lua"))()
    local data = Import.Collect(root, config.areas)
    local pipe = io.popen('git -C "' .. root .. '" rev-parse --short HEAD 2>/dev/null')
    local commit = pipe:read("*l") or "unknown"
    pipe:close()
    local handle = assert(io.open("data/generated/questiedb.lua", "wb"))
    handle:write("-- Generated by tools/import_questiedb.lua from QuestieDB (Forever data), commit ", commit, ".\n",
        "-- Source: https://github.com/Questie/QuestieDB, licence GPLv3 (see its LICENSE.md and PROVENANCE.md).\n",
        "-- Names partly come from client traces and, per Questie's tooling, partly from Wowhead. Do not edit.\n",
        "return ", render(data, ""), "\n")
    handle:close()
    local count = 0
    for _ in pairs(data.quests) do count = count + 1 end
    io.stdout:write(("Imported %d quests from QuestieDB %s.\n"):format(count, commit))
end

if arg and arg[0] and arg[0]:match("import_questiedb%.lua$") then
    Import.Main(arg)
end

return Import
