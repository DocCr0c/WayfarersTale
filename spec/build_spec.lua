local Build = require("tools.build")
local wow = require("spec.helpers.wow")

local function tempDir()
    local path = os.tmpname()
    os.remove(path)
    os.execute('mkdir -p "' .. path .. '/quests/area" "' .. path .. '/names"')
    return path .. "/"
end

local function write(path, content)
    local handle = assert(io.open(path, "wb"))
    handle:write(content)
    handle:close()
end

local GOOD = [[return {
    id = 788, zone = 363, spoiler = 0, source = "test",
    chain = { prev = 4641, next = 789 },
    text = {
        deDE = { narrative = "{npc:3143} will dich prüfen.", teaser = "Eine erste Prüfung.", review = "checked",
            by = "Ana" },
        enUS = { narrative = "{npc:3143} wants to test you.", review = "draft", by = "Ben" },
    },
}]]

local function setup(quest, names)
    local dir = tempDir()
    write(dir .. "quests/area/788.lua", quest or GOOD)
    write(dir .. "names/deDE.lua", names or 'return { ["npc:3143"] = "Gornek", ["zone:363"] = "Tal der Prüfungen" }')
    write(dir .. "names/enUS.lua",
        'return { ["npc:3143"] = "Gornek", ["zone:363"] = "Valley of Trials", ["quest:788"] = "Lazy Peons" }')
    return dir
end

describe("build script", function()
    it("builds load-on-demand packs with resolved names", function()
        local files, problems = Build.Run("./", setup())
        assert.same({}, problems)
        local toc = files["WayfarersTale_Data_deDE/WayfarersTale_Data_deDE.toc"]
        assert.matches("## LoadOnDemand: 1", toc)
        assert.matches("## Dependencies: WayfarersTale", toc)
        local data = files["WayfarersTale_Data_deDE/Data.lua"]
        assert.matches("Gornek will dich prüfen", data)
        assert.is_nil(data:find("{npc", 1, true))
        assert.matches('"Tal der Prüfungen"', data)
        assert.is_nil(data:find("Ana", 1, true)) -- authors stay out of the game
        assert.is_nil(data:find('"test"', 1, true)) -- so does the source
    end)

    it("lists authors per language in CREDITS.md", function()
        local credits = Build.Run("./", setup())["CREDITS.md"]
        assert.matches("## Deutsch\n\n%- Ana %(1 story%)", credits)
        assert.matches("## English\n\n%- Ben %(1 story%)", credits)
    end)

    it("produces packs the addon can load", function()
        local files = Build.Run("./", setup())
        local world = wow.new({ packs = { WayfarersTale_Data_deDE = function(api)
            local chunk = assert(loadstring(files["WayfarersTale_Data_deDE/Data.lua"]))
            setfenv(chunk, { WayfarersTale = api })
            chunk()
        end } })
        local Data = world.ns.Data
        assert.equals("Gornek will dich prüfen.", (Data:GetNarrative(788)))
        assert.equals("Eine erste Prüfung.", (Data:GetTeaser(788)))
        assert.same({ prev = 4641, next = 789 }, (Data:GetChain(788)))
        assert.equals("Gornek", (Data:GetEntity("npc:3143")))
        assert.equals("checked", Data:Quest(788).review)
        assert.is_nil(Data:Quest(788).title) -- no German title in the name list
        assert.matches('"Lazy Peons"', files["WayfarersTale_Data_enUS/Data.lua"])
    end)

    it("is deterministic", function()
        local dir = setup()
        local first = Build.Run("./", dir)
        local second = Build.Run("./", dir)
        assert.same(first, second)
    end)

    local function problemsFor(quest, names)
        local _, problems = Build.Run("./", setup(quest, names))
        return table.concat(problems, "\n")
    end

    it("reports unresolved names", function()
        local found = problemsFor(nil, "return {}")
        assert.matches("deDE: narrative has unresolved name npc:3143", found)
        assert.matches("deDE: zone has no name zone:363", found)
    end)

    it("reports texts over the word limit", function()
        local long = string.rep("Wort ", 101)
        local quest = GOOD:gsub("{npc:3143} will dich prüfen%.", long)
        assert.matches("narrative has 101 words", problemsFor(quest))
    end)

    it("insists on \"du\" in German stories", function()
        local formal = GOOD:gsub("will dich prüfen%.", "will Euch prüfen. Gebt Ihr auf?")
        local found = problemsFor(formal)
        assert.matches('narrative uses formal "Euch"', found)
        assert.matches('narrative uses formal "Ihr"', found)
        assert.same({}, Build.FormalWords("Die Orcs kämpfen. Sie geben nicht auf. {quest:4641} ruft."))
        assert.same({ "Sie" }, Build.FormalWords("Gornek wartet, Sie kommen spät."))
    end)

    it("reports format errors", function()
        local cases = {
            { GOOD:gsub("id = 788", "id = 789"), "id 789 does not match file name" },
            { GOOD:gsub('source = "test",', ""), "source missing" },
            { GOOD:gsub("spoiler = 0", "spoiler = 4"), "spoiler not 0%-2" },
            { GOOD:gsub('review = "draft"', 'review = "ok"'), "review invalid" },
            { GOOD:gsub(', review = "draft"', ""), "enUS: review missing" },
            { GOOD:gsub(', by = "Ben"', ""), "enUS: by %(author%) missing" },
            { GOOD:gsub("enUS =", "frFR ="), "unknown locale frFR" },
            { GOOD:gsub("zone =", "zonee ="), 'unknown field "zonee"' },
            { GOOD:gsub("teaser =", "tease ="), 'deDE: unknown field "tease"' },
            { GOOD:gsub("{npc:3143}", "{spell:1}"), "spell:1 %(unknown kind%)" },
            { GOOD:gsub("{npc:3143} will", "{npc:3143 will"), "stray brace" },
            { "return 5", "does not return a table" },
            { "return {", "expected" },
        }
        for _, case in ipairs(cases) do
            assert.matches(case[2], problemsFor(case[1]))
        end
    end)

    local ZONE = [[return {
    zone = 363, source = "test",
    text = {
        deDE = { intro = "Hier beginnt dein Weg bei {npc:3143}.", review = "checked", by = "Ana" },
        enUS = { intro = "Your road starts with {npc:3143}.", review = "draft", by = "Ana" },
    },
}]]

    local function withZones(...)
        local dir = setup()
        os.execute('mkdir -p "' .. dir .. 'zones"')
        for position, content in ipairs({ ... }) do write(dir .. "zones/z" .. position .. ".lua", content) end
        return dir
    end

    it("builds zone introductions keyed by the zone name in each language", function()
        local files, problems = Build.Run("./", withZones(ZONE))
        assert.same({}, problems)
        assert.matches('%["zones"%] = {\n%s+%["Tal der Prüfungen"%] = "Hier beginnt dein Weg bei Gornek%."',
            files["WayfarersTale_Data_deDE/Data.lua"])
        assert.matches('%["Valley of Trials"%] = "Your road starts with Gornek%."',
            files["WayfarersTale_Data_enUS/Data.lua"])
        assert.matches("%- Ana %(1 story, 1 zone introduction%)", files["CREDITS.md"])
        assert.is_nil(Build.Run("./", setup())["WayfarersTale_Data_deDE/Data.lua"]:find("zones", 1, true))
    end)

    it("reports broken zone introductions", function()
        local cases = {
            { ZONE:gsub("zone = 363", "zone = 999"), "deDE: not a table or zone has no name zone:999" },
            { ZONE:gsub('source = "test",', ""), "source missing" },
            { ZONE:gsub("zone = 363,", ""), "zone missing" },
            { ZONE:gsub("dein Weg", "Euer Weg"), 'deDE: intro uses formal "Euer"' },
            { ZONE:gsub('review = "draft"', 'review = "ok"'), "enUS: review invalid" },
            { ZONE:gsub(', by = "Ana" },\n    },', " },\n    },"), "enUS: by %(author%) missing" },
            { ZONE:gsub("intro =", "intr ="), 'unknown field "intr"' },
            { ZONE:gsub("Your road", string.rep("word ", 81)), "enUS: intro has 8%d words %(max%. 80%)" },
            { ZONE:gsub("{npc:3143}%.\", review = \"checked", "{npc:1}.\", review = \"checked"),
                "unresolved name npc:1" },
            { "return 5", "does not return a table" },
        }
        for _, case in ipairs(cases) do
            local _, problems = Build.Run("./", withZones(case[1]))
            assert.matches(case[2], table.concat(problems, "\n"))
        end
        local _, problems = Build.Run("./", withZones(ZONE, ZONE))
        assert.matches("duplicate zone", table.concat(problems, "\n"))
    end)

    it("builds chapter endings keyed by the story area, titled with the zone name", function()
        local dir = setup()
        os.execute('mkdir -p "' .. dir .. 'chapters"')
        write(dir .. "chapters/area.lua", (ZONE:gsub("intro =", "outro =")))
        local files, problems = Build.Run("./", dir)
        assert.same({}, problems)
        assert.matches('%["outros"%] = {\n%s+%["area"%] = {\n%s+%["name"%] = "Tal der Prüfungen",\n'
            .. '%s+%["text"%] = "Hier beginnt dein Weg bei Gornek%."', files["WayfarersTale_Data_deDE/Data.lua"])
        assert.matches("%- Ana %(1 story, 1 chapter ending%)", files["CREDITS.md"])

        write(dir .. "chapters/nowhere.lua", (ZONE:gsub("intro =", "outro =")))
        write(dir .. "chapters/area.lua", ZONE)
        local _, broken = Build.Run("./", dir)
        broken = table.concat(broken, "\n")
        assert.matches("chapters/nowhere.lua: no story area or zone introduction of that name", broken)
        assert.matches('chapters/area.lua: deDE: unknown field "intro"', broken)
        assert.matches("chapters/area.lua: deDE: outro missing", broken)
    end)

    it("writes packs, then reports them as up to date or stale", function()
        local root = os.tmpname()
        os.remove(root)
        root = root .. "/"
        os.execute('mkdir -p "' .. root .. 'WayfarersTale" && cp WayfarersTale/Data.lua "' .. root .. 'WayfarersTale/"')
        local dir = setup()
        local silent = { write = function() end }
        Build.log, Build.out = silent, silent
        local results = { Build.Main({ "--check" }, root, dir), Build.Main({}, root, dir),
            Build.Main({ "--check" }, root, dir) }
        os.remove(dir .. "quests/area/788.lua")
        results[4] = Build.Main({ "--check" }, root, dir)
        results[5] = Build.Main({}, root, dir)
        results[6] = Build.Main({ "--check" }, root, dir)
        Build.log, Build.out = io.stderr, io.stdout
        assert.same({ 1, 0, 0, 1, 0, 0 }, results)
        assert.is_nil(io.open(root .. "WayfarersTale_Data_deDE/Data.lua"))
    end)

    it("writes the achievement facts without any story text", function()
        local stories = { [1] = { area = "durotar", chain = { next = 2 } }, [2] = { area = "durotar" },
            [3] = { area = "deadmines" } }
        local imported = { quests = { [1] = { races = 178, exclusive = { 9 } }, [3] = { breadcrumb = true } } }
        local text = Build.AchievementData({ kinds = { dungeon = { "deadmines" } } }, stories, imported,
            { deDE = {}, enUS = {} }, "/nonexistent/")
        local ns = {}
        assert(loadstring(text))("WayfarersTale", ns)
        local data = ns.AchievementData
        assert.same({ "durotar", 178, 0, false, { 9 } }, data.quests[1])
        assert.same({ "deadmines", 0, 0, true }, data.quests[3])
        assert.same({ durotar = "zone", deadmines = "dungeon" }, data.areas)
        assert.same({ { 1, 2 } }, data.chains)
        assert.is_nil(text:find("narrative"))
    end)
end)
