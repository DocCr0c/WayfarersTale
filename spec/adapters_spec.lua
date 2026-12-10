local wow = require("spec.helpers.wow")
local addons = require("spec.helpers.addons")

-- Quest 10 is RestedXP's current step, 20 progressed in Questie, 25 is Polestar's target, 30 is tracked.
local quests = { { id = 10, title = "Guide" }, { id = 20, title = "Questie" }, { id = 25, title = "Polestar" },
    { id = 30, title = "Tracked" } }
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
    -- Every combination of RestedXP, Questie and Polestar: the highest source wins, nothing breaks.
    for mask = 0, 7 do
        local rxp, questie, polestar = mask % 2 == 1, math.floor(mask / 2) % 2 == 1, mask >= 4
        local names = {}
        if rxp then names[#names + 1] = "RestedXP" end
        if questie then names[#names + 1] = "Questie" end
        if polestar then names[#names + 1] = "Polestar" end
        it("works with " .. (#names > 0 and table.concat(names, " + ") or "no other addon"), function()
            local world = newWorld(function(w)
                if rxp then addons.restedxp(w, GUIDE).step = 2 end
                if questie then addons.questie(w) end
                if polestar then addons.polestar(w) end
            end)
            if questie then world.questieUpdate(20) end
            if polestar then world.polestarStep(25) end
            local expected = rxp and 10 or questie and 20 or polestar and 25 or 30
            assert.equals(expected, world.ns.Focus.questID)
            local active = states(world)
            assert.same({ rxp, questie, polestar },
                { active.restedxp == "active", active.questie == "active", active.polestar == "active" })
            assert.matches("10 von 10", world.slash("selftest"))
            assert.same({}, world.errors)
        end)
    end

    it("keeps the core running when the addons are there but their APIs are not", function()
        local world = newWorld(function(w)
            addons.restedxp(w, GUIDE, { noAce = true })
            addons.questie(w, { noAPI = true })
            addons.polestar(w, { version = 2 })
        end)
        assert.same({ restedxp = "error", questie = "error", polestar = "error", spoken = "missing" }, states(world))
        assert.equals(30, world.ns.Focus.questID)
        local output = world.slash("selftest")
        assert.matches("9 von 10", output)
        assert.matches("questie: .*Questie.API missing", output)
        assert.matches("polestar: .*version 1 missing", output)
        assert.same({}, world.errors)
    end)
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

describe("Questie adapter", function()
    it("focuses the quest whose objectives progressed last, once Questie is ready", function()
        local world = newWorld(function(w) addons.questie(w, { ready = false }) end)
        world.questieUpdate(20)
        assert.equals(30, world.ns.Focus.questID)
        world.env.Questie.API.isReady = true
        world.questieUpdate(20)
        assert.same({ 20, "questie" }, { world.ns.Focus.questID, world.ns.Focus.source })
        world.questieUpdate(25, 1) -- accepted, not progressed: no change
        assert.equals(20, world.ns.Focus.questID)
        world.turnIn(20)
        assert.equals(30, world.ns.Focus.questID)
    end)
end)

describe("Polestar adapter", function()
    it("follows the quest of the arrow's target", function()
        local world = newWorld(function(w) addons.polestar(w) end)
        assert.equals(30, world.ns.Focus.questID)
        world.polestarStep(25)
        assert.same({ 25, "polestar" }, { world.ns.Focus.questID, world.ns.Focus.source })
        world.polestarStep(nil)
        assert.equals(30, world.ns.Focus.questID)
    end)

    it("drops out quietly when Polestar's navigation API changes later", function()
        local world = newWorld(function(w) addons.polestar(w) end)
        world.env.Polestar.Nav.API = nil
        world.polestarStep(25)
        assert.equals(30, world.ns.Focus.questID)
        assert.matches("polestar: Polestar.Nav.API version 1.1 missing", world.slash("selftest"))
        assert.same({}, world.errors)
    end)
end)
