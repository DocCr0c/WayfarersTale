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
local Q = { name = 1, startedBy = 2, finishedBy = 3, objectives = 10, preQuestSingle = 13, zoneOrSort = 17,
    nextQuestInChain = 22 }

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

function Import.Collect(root, areas)
    local quests = rawTable(root .. "/data/Forever/foreverQuestDB.lua", "questData")
    local npcs = rawTable(root .. "/data/Forever/foreverNpcDB.lua", "npcData")
    local items = rawTable(root .. "/data/Forever/foreverItemDB.lua", "itemData")
    local objects = rawTable(root .. "/data/Forever/foreverObjectDB.lua", "objectData")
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
                prev = first(row[Q.preQuestSingle]),
                next = row[Q.nextQuestInChain],
            }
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
