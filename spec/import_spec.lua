local Import = require("tools.import_questiedb")
local Build = require("tools.build")

local function write(path, content)
    os.execute('mkdir -p "' .. path:match("^(.*)/") .. '"')
    local handle = assert(io.open(path, "wb"))
    handle:write(content)
    handle:close()
end

local function db(field, rows)
    return 'local QuestieDB = QuestieLoader:ImportModule("QuestieDB");\nQuestieDB.' .. field
        .. ' = [[return {\n' .. rows .. '\n}]]\n'
end

local function l10n(locale, field, rows)
    return 'if GetLocale() ~= "' .. locale .. '" then return end\n'
        .. 'local l10n = QuestieLoader:ImportModule("l10n")\n'
        .. 'l10n.' .. field .. '["' .. locale .. '"] = loadstring([[return {\n' .. rows .. '\n}]])\n'
end

-- A tiny QuestieDB tree with two quests in zone 363 and one elsewhere.
local function fakeQuestieDB()
    local root = os.tmpname()
    os.remove(root)
    local q = root .. "/data/Forever/"
    write(q .. "foreverQuestDB.lua", db("questData", table.concat({
        '[4641] = {"Your Place In The World",{{10176}},{{3143}},1,1,130,nil,{"x"},nil,nil,nil,nil,nil,nil,nil,nil,'
            .. '363,nil,nil,nil,nil,788},',
        '[788] = {"Cutting Teeth",{{3143}},{{3143}},1,2,0,nil,{"x"},nil,{{{3098}}},nil,nil,nil,nil,nil,nil,363},',
        '[11] = {"Elsewhere",{{1}},{{1}},1,1,0,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,12},',
        '[20] = {"Orc start",nil,nil,1,1,0,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,363,nil,nil,nil,nil,22},',
        '[21] = {"Troll start",nil,nil,1,1,0,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,363,nil,nil,nil,nil,22},',
        '[22] = {"Shared follow-up",nil,nil,1,1,0,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,363},',
        '[30] = {"Horde giver",{{40}},nil,1,1,0,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,363},',
        '[31] = {"Mixed givers",{{40,41}},nil,1,1,0,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,363},',
        '[32] = {"Shaman only",nil,nil,1,1,2,64,nil,nil,nil,nil,nil,nil,nil,nil,{33,0},363,{164,1},nil,nil,nil,nil,'
            .. 'nil,1,nil,nil,35},',
    }, "\n")))
    write(q .. "foreverNpcDB.lua", db("npcData",
        "[10176] = {'Kaltunk'},\n[3143] = {'Gornek'},\n[3098] = {'Mottled Boar'},\n[1] = {'Other'},\n"
            .. "[40] = {'Grunt',nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,'H'},\n"
            .. "[41] = {'Guard',nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,'A'},"))
    write(q .. "foreverItemDB.lua", db("itemData", ""))
    write(q .. "foreverObjectDB.lua", db("objectData", ""))
    local l = root .. "/l10n/Forever/"
    write(l .. "lookupQuests/deDE.lua", l10n("deDE", "questLookup",
        '[4641] = {"Euer Platz in der Welt", {"x"}},\n[788] = {"Alter Name", {"x"}},'))
    write(l .. "traces/lookupQuests/deDE.lua", l10n("deDE", "questLookup", '[788] = {"Scharfe Zähne", {"x"}},'))
    write(l .. "lookupNpcs/deDE.lua", l10n("deDE", "npcNameLookup",
        '[3143] = {"Gornek",nil},\n[3098] = {"Scheckiger Eber",nil},'))
    -- Forever's own content comes from correction providers, not from the raw tables.
    write(root .. "/src/meta/questMeta.lua", "local meta = {\n  keys = {\n    ['name'] = 1,\n    ['startedBy'] = 2,\n"
        .. "    ['finishedBy'] = 3,\n    ['zoneOrSort'] = 17,\n    ['nextQuestInChain'] = 22,\n  },\n}\n")
    write(root .. "/src/meta/npcMeta.lua", "local meta = {\n  keys = {\n    ['name'] = 1,\n  },\n}\n")
    write(root .. "/src/corrections/enum/zones.lua",
        "local _, LibQuestieDB = ...\nLibQuestieDB.Enum.zoneIDs = { RIVERGLADES = 16591 }\n")
    local fixes = root .. "/src/corrections/Forever/"
    write(fixes .. "generated/foreverBaseQuest.lua", [[
local Base = QuestieLoader:CreateModule("ForeverBaseQuest")
local QuestieDB = QuestieLoader:ImportModule("QuestieDB")
local ZoneDB = QuestieLoader:ImportModule("ZoneDB")
function Base:Load()
    local questKeys, zoneIDs = QuestieDB.questKeys, ZoneDB.zoneIDs
    return {
        [90001] = { [questKeys.name] = "New Quest", [questKeys.startedBy] = {{900}},
            [questKeys.zoneOrSort] = zoneIDs.RIVERGLADES, [questKeys.nextQuestInChain] = 90002 },
        [90003] = { [questKeys.name] = "No Follow-up", [questKeys.zoneOrSort] = zoneIDs.RIVERGLADES,
            [questKeys.nextQuestInChain] = 0 },
        [788] = { [questKeys.name] = "Changed", [questKeys.zoneOrSort] = 12 },
    }
end
]])
    write(fixes .. "foreverQuestFixes.lua", [[
local Fixes = QuestieLoader:CreateModule("ForeverQuestFixes")
local QuestieDB = QuestieLoader:ImportModule("QuestieDB")
function Fixes:Load()
    local questKeys = QuestieDB.questKeys
    return { [90001] = { [questKeys.startedBy_add] = {{901}}, [questKeys.finishedBy] = {{901}} } }
end
]])
    write(fixes .. "foreverNPCFixes.lua", [[
local Fixes = QuestieLoader:CreateModule("ForeverNPCFixes")
local QuestieDB = QuestieLoader:ImportModule("QuestieDB")
function Fixes:Load()
    return { [900] = { [QuestieDB.npcKeys.name] = "New Giver" }, [3143] = { [QuestieDB.npcKeys.name] = "Renamed" } }
end
]])
    return root
end

describe("QuestieDB import", function()
    local data
    setup(function()
        data = Import.Collect(fakeQuestieDB(), { { key = "valley-of-trials", zone = 363 },
            { key = "riverglades", zone = 16591 } })
    end)

    it("adds Forever's new quests from the correction providers", function()
        assert.same({ area = "riverglades", givers = { 900, 901 }, enders = { 901 }, next = 90002,
            npcs = {}, items = {}, objects = {} }, data.quests[90001])
        assert.equals("New Quest", data.names.enUS["quest:90001"])
        assert.equals("New Giver", data.names.enUS["npc:900"])
        assert.is_nil(data.quests[90003].next) -- QuestieDB's 0 means "none"
    end)

    it("keeps the raw facts of quests and names the raw tables already have", function()
        assert.equals("valley-of-trials", data.quests[788].area)
        assert.equals("Gornek", data.names.enUS["npc:3143"])
    end)

    it("takes only quests of the configured areas", function()
        assert.is_table(data.quests[4641])
        assert.is_table(data.quests[788])
        assert.is_nil(data.quests[11])
    end)

    it("takes givers, enders, chain and objectives", function()
        assert.same({ area = "valley-of-trials", givers = { 10176 }, enders = { 3143 }, next = 788,
            npcs = {}, items = {}, objects = {}, races = 130 }, data.quests[4641])
        assert.equals(4641, data.quests[788].prev) -- completed from 4641's next
        assert.same({ 3098 }, data.quests[788].npcs)
    end)

    it("takes who may do a quest, guessing the faction from the givers like Questie", function()
        assert.equals(2 + 16 + 32 + 128, data.quests[30].races) -- Horde giver
        assert.is_nil(data.quests[31].races)                    -- givers of both factions: everyone
        assert.is_nil(data.quests[788].races)                   -- giver without a faction: everyone
        local shaman = data.quests[32]
        assert.equals(2, shaman.races)
        assert.equals(64, shaman.classes)
        assert.same({ 33 }, shaman.exclusive)
        assert.is_true(shaman.breadcrumb)
        assert.is_true(shaman.repeatable)
        assert.is_true(shaman.skill)
    end)

    it("leaves the previous quest empty when several quests lead to the same one", function()
        assert.equals(22, data.quests[20].next)
        assert.equals(22, data.quests[21].next)
        assert.is_nil(data.quests[22].prev)
    end)

    it("takes names per language, client traces winning", function()
        assert.equals("Mottled Boar", data.names.enUS["npc:3098"])
        assert.equals("Scheckiger Eber", data.names.deDE["npc:3098"])
        assert.equals("Scharfe Zähne", data.names.deDE["quest:788"])
        assert.is_nil(data.names.deDE["npc:10176"]) -- missing translations stay missing
        assert.is_nil(data.names.enUS["npc:1"])
    end)

    it("feeds names and chains into the build", function()
        local dir = os.tmpname()
        os.remove(dir)
        dir = dir .. "/"
        write(dir .. "generated/questiedb.lua", "return " .. Import.Render(data, ""))
        write(dir .. "names/deDE.lua", 'return { ["npc:3098"] = "Eber" }')
        write(dir .. "quests/area/788.lua", [[return { id = 788, source = "test", text = {
            deDE = { narrative = "{npc:3143} schickt dich zu den {npc:3098}n.", review = "draft", by = "x" } } }]])
        local files, problems = Build.Run("./", dir)
        assert.same({}, problems)
        local pack = files["WayfarersTale_Data_deDE/Data.lua"]
        assert.matches("Gornek schickt dich zu den Ebern%.", pack) -- hand-written name wins
        assert.matches('%["prev"%] = 4641', pack)
    end)

    it("renders sparse ID tables as maps, not lists", function()
        local text = Import.Render({ quests = { [2] = { area = "x" }, [788] = { area = "y" } }, ids = { 3, 4 } }, "")
        local rendered = assert(loadstring("return " .. text))()
        assert.are.equal("x", rendered.quests[2].area)
        assert.are.equal("y", rendered.quests[788].area)
        assert.are.same({ 3, 4 }, rendered.ids)
    end)
end)
