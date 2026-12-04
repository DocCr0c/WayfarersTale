local wow = require("spec.helpers.wow")

-- Stand-ins for the later RestedXP and Questie adapters. They prove that every
-- combination of installed addons keeps the core working.
local function register(world, log)
    local ns = world.ns
    ns.Adapters:Register("restedxp", { addon = "RXPGuides", Enable = function()
        log[#log + 1] = "restedxp"
        ns.Focus:RegisterSource("restedxp", function() return 10 end)
    end })
    ns.Adapters:Register("questie", { addon = "Questie", Enable = function()
        log[#log + 1] = "questie"
        ns.Focus:RegisterSource("questie", function() return 20 end)
    end })
end

local quests = { { id = 10, title = "Guide" }, { id = 20, title = "Questie" }, { id = 30, title = "Tracked" } }

describe("adapter combinations", function()
    local cases = {
        { name = "neither", loaded = {}, focus = 30 },
        { name = "only RestedXP", loaded = { RXPGuides = true }, focus = 10 },
        { name = "only Questie", loaded = { Questie = true }, focus = 20 },
        { name = "both", loaded = { RXPGuides = true, Questie = true }, focus = 10 },
    }
    for _, case in ipairs(cases) do
        it("works with " .. case.name, function()
            local world = wow.new({ quests = quests, loaded = case.loaded })
            world.watched = { 30 }
            local log = {}
            register(world, log)
            world.fire("QUEST_WATCH_LIST_CHANGED")
            assert.equals(case.focus, world.ns.Focus.questID)
            local states = {}
            for _, status in ipairs(world.ns.Adapters:Status()) do states[status.name] = status.state end
            assert.equals(case.loaded.RXPGuides and "active" or "missing", states.restedxp)
            assert.equals(case.loaded.Questie and "active" or "missing", states.questie)
            assert.same({}, world.errors)
        end)
    end

    it("enables an adapter when its addon loads later", function()
        local world = wow.new({ quests = quests })
        local log = {}
        register(world, log)
        assert.same({}, log)
        world.loaded.Questie = true
        world.fire("ADDON_LOADED", "Questie")
        assert.same({ "questie" }, log)
        world.fire("ADDON_LOADED", "Other")
        assert.same({ "questie" }, log) -- enabled once
        assert.equals(20, world.ns.Focus.questID)
    end)

    it("contains an adapter that fails to start", function()
        local world = wow.new({ quests = quests, loaded = { RXPGuides = true } })
        world.watched = { 30 }
        world.ns.Adapters:Register("restedxp", { addon = "RXPGuides", Enable = function()
            world.ns.Focus:RegisterSource("restedxp", function() return 10 end)
            error("boom")
        end })
        world.flush()
        local status = world.ns.Adapters:Status()[1]
        assert.equals("error", status.state)
        assert.matches("boom", status.err)
        assert.equals(30, world.ns.Focus.questID)
    end)
end)
