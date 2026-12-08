local wow = require("spec.helpers.wow")
local addons = require("spec.helpers.addons")

local STORIES = function(api)
    api.RegisterDataPack("deDE", { quests = { [1] = { narrative = "Eber jagen im Tal." },
        [2] = { narrative = "Skorpide im Süden." } } })
end

-- Quest 1 is voiced by Spoken, quest 2 is not.
local function newWorld(install, extra)
    local options = { packs = { WayfarersTale_Data_deDE = STORIES }, beforeLogin = install }
    for key, value in pairs(extra or {}) do options[key] = value end
    local world = wow.new(options)
    return world, world.ns.Window
end

local function lastBottom(scroll)
    for position = #scroll.points, 1, -1 do
        local point = scroll.points[position]
        if point[1] == "BOTTOMRIGHT" then return point[5] end
    end
end

describe("Spoken adapter", function()
    it("offers the voiced quest text and plays or stops it", function()
        local world, Window = newWorld(function(w) addons.spoken(w, { [1] = true }) end)
        world.accept(1, "Eberjagd")
        world.slash("")
        local button = Window.voiceButton
        assert.is_true(button:IsShown())
        assert.equals("Questtext anhören (Spoken)", button:GetText())
        assert.equals(30, lastBottom(Window.storyScroll))
        button:Click()
        assert.same({ "play", "quest", 1 }, world.spokenCalls[1])
        assert.equals("Vorlesen beenden", button:GetText())
        button:Click()
        assert.same({ "stop", "quest", 1 }, world.spokenCalls[2])
        assert.equals("Questtext anhören (Spoken)", button:GetText())
        assert.matches("Spoken aktiv", world.slash("status"))
        assert.same({}, world.errors)
    end)

    it("hides the button for a quest Spoken has no recording of", function()
        local world, Window = newWorld(function(w) addons.spoken(w, { [1] = true }) end)
        world.accept(1, "Eberjagd")
        world.slash("")
        world.accept(2, "Skorpide")
        assert.equals("Skorpide im Süden.", Window.body:GetText())
        assert.is_false(Window.voiceButton:IsShown())
        assert.equals(0, lastBottom(Window.storyScroll))
    end)

    it("shows no button without Spoken", function()
        local world, Window = newWorld(function() end)
        world.accept(1, "Eberjagd")
        world.slash("")
        assert.is_false(Window.voiceButton:IsShown())
        assert.matches("Spoken nicht installiert", world.slash("status"))
        assert.same({}, world.errors)
    end)

    it("stays out of the way when Spoken's API is not version 1", function()
        local world, Window = newWorld(function(w) addons.spoken(w, { [1] = true }, { version = 0 }) end)
        world.accept(1, "Eberjagd")
        world.slash("")
        assert.is_false(Window.voiceButton:IsShown())
        assert.matches("spoken: .*Spoken API version 1 missing", world.slash("selftest"))
        assert.same({}, world.errors)
    end)

    it("survives a Spoken that raises errors later", function()
        local world, Window = newWorld(function(w) addons.spoken(w, { [1] = true }) end)
        world.accept(1, "Eberjagd")
        world.slash("")
        world.env.Spoken.HasStory = function() error("broken") end
        world.spokenChanged()
        assert.is_false(Window.voiceButton:IsShown())
        assert.equals("Eber jagen im Tal.", Window.body:GetText())
        assert.same({}, world.errors)
    end)
end)
