local wow = require("spec.helpers.wow")

local ZONES = function(api)
    api.RegisterDataPack("deDE", { quests = {}, zones = {
        ["Tal der Prüfungen"] = "Ein staubiges Tal.", ["Durotar"] = "Rotes Land.", ["the Barrens"] = "Weites Land.",
    } })
end

local function zones(options)
    options = options or {}
    options.packs = { WayfarersTale_Data_deDE = ZONES }
    local world = wow.new(options)
    return world, world.ns.Zones
end

local function enter(world, zone, subzone)
    world.zone, world.subzone = zone, subzone
    world.fire("ZONE_CHANGED_NEW_AREA")
end

describe("zone introductions", function()
    it("introduce a zone once, the subzone first", function()
        local world, Zones = zones()
        enter(world, "Durotar", "Tal der Prüfungen")
        assert.is_true(Zones.note:IsShown())
        assert.equals("Tal der Prüfungen", Zones.note.title:GetText())
        assert.equals("Ein staubiges Tal.", Zones.note.body:GetText())
        Zones.note:RunScript("OnMouseUp")
        assert.is_false(Zones.note:IsShown())
        enter(world, "Durotar", "Tal der Prüfungen")
        assert.is_false(Zones.note:IsShown())
        enter(world, "Durotar", "Klingenhügel")
        assert.equals("Durotar", Zones.note.title:GetText())
        assert.is_number(world.env.WayfarersTaleCharDB.zones["Durotar"])
    end)

    it("match the client's zone name against the name list", function()
        local world, Zones = zones()
        enter(world, "The Barrens")
        assert.equals("Weites Land.", Zones.note.body:GetText())
        assert.equals("The Barrens", Zones.note.title:GetText())
    end)

    it("stay quiet in zones without a text", function()
        local world, Zones = zones()
        enter(world, "Tirisfal")
        assert.is_nil(Zones.note)
        assert.matches("keine Einleitung", world.slash("gebiet"))
    end)

    it("do not replace a note that is still open", function()
        local world, Zones = zones()
        enter(world, "Durotar", "Tal der Prüfungen")
        world.subzone = "Klingenhügel"
        world.fire("ZONE_CHANGED")
        assert.equals("Tal der Prüfungen", Zones.note.title:GetText())
        assert.is_nil(world.env.WayfarersTaleCharDB.zones["Durotar"])
    end)

    it("wait for the end of combat and of a flight", function()
        local world, Zones = zones()
        world.inCombat = true
        enter(world, "Durotar")
        assert.is_nil(Zones.note)
        world.inCombat = false
        world.fire("PLAYER_REGEN_ENABLED")
        assert.is_true(Zones.note:IsShown())
        world.fire("PLAYER_REGEN_DISABLED")
        assert.is_false(Zones.note:IsShown())

        world.onTaxi = true
        world.fire("PLAYER_CONTROL_LOST")
        enter(world, "The Barrens")
        assert.is_false(Zones.note:IsShown())
        world.onTaxi = false
        world.fire("PLAYER_CONTROL_GAINED")
        assert.is_true(Zones.note:IsShown())
        assert.equals("The Barrens", Zones.note.title:GetText())
    end)

    it("close by themselves unless the mouse is over them", function()
        local world, Zones = zones()
        enter(world, "Durotar")
        Zones.note.mouseOver = true
        world.wait()
        assert.is_true(Zones.note:IsShown())
        Zones.note.mouseOver = false
        world.wait()
        assert.is_false(Zones.note:IsShown())
    end)

    it("can be switched off and shown again with /wft zone", function()
        local world, Zones = zones()
        world.slash("optionen")
        local Window = world.ns.Window
        assert.is_true(Window.zoneCheck:GetChecked())
        Window.zoneCheck:Click()
        assert.is_false(world.env.WayfarersTaleCharDB.settings.zoneIntro)
        enter(world, "Durotar")
        assert.is_nil(Zones.note)
        world.slash("zone")
        assert.equals("Durotar", Zones.note.title:GetText())
        assert.is_nil(world.env.WayfarersTaleCharDB.zones["Durotar"])
    end)

    it("keep the game running when the note cannot be built", function()
        local world, Zones = zones({ badTemplates = { UIPanelCloseButton = true } })
        enter(world, "Durotar")
        assert.is_nil(world.env.WayfarersTaleCharDB.zones["Durotar"])
        assert.matches("nicht geöffnet", world.slash("zone"))
        assert.is_false(Zones:Show("Durotar", "x"))
    end)
end)
