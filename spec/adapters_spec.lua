local wow = require("spec.helpers.wow")
local addons = require("spec.helpers.addons")

-- Quest 10 is RestedXP's current step, quest 30 is tracked.
local quests = { { id = 10, title = "Guide" }, { id = 30, title = "Tracked" } }
local GUIDE = { { { "accept", 10 } }, { { "complete", 10 } }, { { "turnin", 10 }, { "accept", 11 } } }

local function newWorld(install, extra)
    local options = { quests = quests, beforeLogin = function(world)
        world.watched = { 30 }
        install(world)
    end }
    for key, value in pairs(extra or {}) do options[key] = value end
    local world = wow.new(options)
    world.flush()
    return world
end

local function states(world)
    local result = {}
    for _, status in ipairs(world.ns.Adapters:Status()) do result[status.name] = status.state end
    return result
end

describe("adapter combinations", function()
    local cases = {
        { name = "no other addon", install = function() end, focus = 30, restedxp = "missing", selftest = "8 von 8" },
        { name = "RestedXP", install = function(world) addons.restedxp(world, GUIDE).step = 2 end,
            focus = 10, restedxp = "active", selftest = "8 von 8" },
        { name = "RestedXP without its API",
            install = function(world) addons.restedxp(world, GUIDE, { noAce = true }) end,
            focus = 30, restedxp = "error", selftest = "7 von 8" },
    }
    for _, case in ipairs(cases) do
        it("works with " .. case.name, function()
            local world = newWorld(case.install)
            assert.equals(case.focus, world.ns.Focus.questID)
            assert.equals(case.restedxp, states(world).restedxp)
            assert.matches(case.selftest, world.slash("selftest"))
            assert.same({}, world.errors)
        end)
    end
end)

describe("RestedXP adapter", function()
    it("follows the current step: complete and turn-in name the focus, accept does not", function()
        local world = newWorld(function(w) addons.restedxp(w, GUIDE) end)
        assert.equals(30, world.ns.Focus.questID) -- step 1 only accepts quest 10
        world.setStep(2)
        assert.same({ 10, "restedxp" }, { world.ns.Focus.questID, world.ns.Focus.source })
        world.setStep(3)
        assert.equals(10, world.ns.Focus.questID)
    end)

    it("fires GUIDE_STEP_CHANGED once per step with a plain copy of the step", function()
        local world = newWorld(function(w) addons.restedxp(w, GUIDE) end)
        local seen, owner = { n = 0 }, {}
        world.ns.RegisterCallback(owner, world.ns.Events.GUIDE_STEP_CHANGED, function(_, step)
            seen.n = seen.n + 1
            seen[seen.n] = step
        end)
        world.setStep(3)
        world.sendMessage("RXP_STEP_ACTIVATED")
        assert.equals(1, seen.n)
        assert.same({ guide = "1-6 Valley of Trials", index = 3, accept = { 11 }, complete = {}, turnin = { 10 } },
            seen[1])
        assert.are_not.equal(world.rxp.currentGuide.steps[3], seen[1])
        world.rxp.currentGuide = nil
        world.sendMessage("RXP_STEP_DEACTIVATED")
        assert.same({ 2, true }, { seen.n, seen[2] == nil })
    end)

    it("stores the guide chapter in the history", function()
        local world = newWorld(function(w) addons.restedxp(w, GUIDE) end)
        world.accept(11, "Next")
        assert.equals("1-6 Valley of Trials", world.ns.History:Get(11).section)
    end)

    it("starts when RestedXP loads after Wayfarer's Tale", function()
        local world = newWorld(function() end)
        addons.restedxp(world, GUIDE).step = 2
        world.fire("ADDON_LOADED", "RXPGuides")
        assert.same({ "active", 10 }, { states(world).restedxp, world.ns.Focus.questID })
    end)

    it("survives a RestedXP update that changes its internals", function()
        local world = newWorld(function(w) addons.restedxp(w, GUIDE).step = 2 end)
        world.rxp.GetGuideProgress = function() error("changed") end
        world.fire("QUEST_LOG_UPDATE")
        assert.equals(30, world.ns.Focus.questID)
        world.rxp.GetGuideProgress = function() return 2 end
        world.rxp.currentGuide = { steps = "not a table" }
        world.fire("QUEST_LOG_UPDATE")
        assert.equals(30, world.ns.Focus.questID)
        local output = world.slash("selftest")
        assert.matches("restedxp: guide without steps", output)
        assert.matches("RestedXP aktiv", output)
        assert.same({}, world.errors)
    end)
end)
