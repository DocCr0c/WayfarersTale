local wow = require("spec.helpers.wow")

local function pack(text, extra)
    return function(api)
        local quest = { narrative = text, teaser = "Teaser " .. text,
            chain = { prev = 1, next = 3, part = 2, total = 3 } }
        for key, value in pairs(extra or {}) do quest[key] = value end
        api.RegisterDataPack(text, { quests = { [2] = quest }, entities = { npc_1 = "Name " .. text } })
    end
end

describe("story data", function()
    it("loads a language pack only when needed", function()
        local world = wow.new({ packs = { WayfarersTale_Data_deDE = pack("deDE") } })
        assert.same({}, world.loadCalls)
        assert.equals("deDE", (world.ns.Data:GetNarrative(2)))
        assert.same({ "WayfarersTale_Data_deDE" }, world.loadCalls)
        world.ns.Data:GetTeaser(2)
        assert.equals(1, #world.loadCalls)
    end)

    it("falls back from the client language to German, then English", function()
        local world = wow.new({ locale = "frFR", packs = { WayfarersTale_Data_enUS = pack("enUS") } })
        local text, locale = world.ns.Data:GetNarrative(2)
        assert.same({ "enUS", "enUS" }, { text, locale })
        assert.same({ "WayfarersTale_Data_frFR", "WayfarersTale_Data_deDE", "WayfarersTale_Data_enUS" },
            world.loadCalls)
        world.ns.Data:GetNarrative(99)
        assert.equals(3, #world.loadCalls) -- missing packs are not retried
    end)

    it("maps regional locales to the shared pack", function()
        local world = wow.new({ locale = "enGB", packs = { WayfarersTale_Data_enUS = pack("enUS") } })
        assert.equals("enUS", (world.ns.Data:GetNarrative(2)))
    end)

    it("serves teaser, chain and entity names", function()
        local world = wow.new({ packs = { WayfarersTale_Data_deDE = pack("deDE") } })
        local Data = world.ns.Data
        assert.equals("Teaser deDE", (Data:GetTeaser(2)))
        assert.same({ prev = 1, next = 3, part = 2, total = 3 }, (Data:GetChain(2)))
        assert.equals("Name deDE", (Data:GetEntity("npc_1")))
        assert.is_nil(Data:GetNarrative(3))
        assert.is_nil(Data:GetNarrative("bad"))
    end)

    it("works without any data pack installed", function()
        local world = wow.new()
        assert.is_nil(world.ns.Data:GetNarrative(2))
        assert.is_nil(world.ns.Data:GetEntity("npc_1"))
    end)

    it("rejects malformed packs", function()
        local world = wow.new()
        assert.is_false(world.env.WayfarersTale.RegisterDataPack("deDE", { quests = "no" }))
        assert.is_false(world.env.WayfarersTale.RegisterDataPack(nil, { quests = {} }))
    end)

    it("validates quest records", function()
        local validate = wow.new().ns.Data.ValidateQuest
        assert.is_nil(validate({ narrative = "x", spoiler = 1, review = "checked", chain = { next = 4 } }))
        assert.equals("narrative missing", validate({ teaser = "x" }))
        assert.equals("spoiler not 0-2", validate({ narrative = "x", spoiler = 5 }))
        assert.equals("review invalid", validate({ narrative = "x", review = "ok" }))
        assert.equals("chain.prev invalid", validate({ narrative = "x", chain = { prev = -1 } }))
        assert.equals("not a table", validate("x"))
    end)

    it("finds zone introductions by the name the client shows", function()
        local world = wow.new({ locale = "enUS", packs = {
            WayfarersTale_Data_enUS = function(api)
                api.RegisterDataPack("enUS", { quests = {}, zones = { ["the Barrens"] = "Dry plains.",
                    ["Un'Goro Krater"] = "A crater." } })
            end,
        } })
        local Data = world.ns.Data
        assert.same({ "Dry plains.", "enUS" }, { Data:GetZoneIntro("The Barrens") })
        assert.equals("A crater.", (Data:GetZoneIntro("Un'Goro-Krater")))
        assert.equals("A crater.", (Data:GetZoneIntro("Der Un'Goro Krater")))
        assert.is_nil(Data:GetZoneIntro("Theramore"))
        assert.is_nil(Data:GetZoneIntro("Durotar"))
        assert.is_nil(Data:GetZoneIntro(nil))
        assert.is_nil(Data:GetZoneIntro(""))
    end)

    it("finds chapter endings by story area, in the client language first", function()
        local world = wow.new({ locale = "enUS", packs = {
            WayfarersTale_Data_enUS = function(api)
                api.RegisterDataPack("enUS", { quests = {}, outros = { durotar = { name = "Durotar", text = "Done." },
                    broken = "no table" } })
            end,
            WayfarersTale_Data_deDE = function(api)
                api.RegisterDataPack("deDE", { quests = {},
                    outros = { mulgore = { name = "Mulgore", text = "Fertig." } } })
            end,
        } })
        local Data = world.ns.Data
        assert.same({ "Durotar", "Done.", "enUS" }, { Data:GetChapterEnd("durotar") })
        assert.same({ "Mulgore", "Fertig.", "deDE" }, { Data:GetChapterEnd("mulgore") })
        assert.is_nil(Data:GetChapterEnd("broken"))
        assert.is_nil(Data:GetChapterEnd("tanaris"))
    end)
end)
