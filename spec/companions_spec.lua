local wow = require("spec.helpers.wow")

describe("companions in the journal", function()
    it("notes group members who share a quest and shows them under it and at the chapter end", function()
        local world = wow.new()
        local ns = world.ns
        world.group = { { name = "Thrall", quests = { [7] = true } }, { name = "Rexxar", quests = {} } }
        world.zone = "Durotar"
        world.accept(7, "Eberjagd")
        world.accept(8, "Skorpide")
        world.group[2].quests[7] = true -- joined later; noticed on the next quest log update
        world.group[3] = { name = "Jaina", realm = "Other", quests = { [8] = true } }
        world.fire("QUEST_LOG_UPDATE")
        world.turnIn(7)
        assert.same({ "Thrall", "Rexxar" }, ns.History:Get(7).with)
        assert.same({ "Jaina-Other" }, ns.History:Get(8).with)

        world.slash("journal")
        local Window = ns.Window
        -- quest 8 comes first: turning quest 7 in moved it to the end
        assert.equals("Gemeinsam mit Jaina-Other", Window.withLines[1]:GetText())
        assert.equals("Gemeinsam mit Thrall und Rexxar", Window.withLines[2]:GetText())
        assert.equals("Gefährten in diesem Gebiet: Jaina-Other, Rexxar und Thrall",
            Window.headings[1].companions:GetText())
    end)

    it("records nothing alone, skips the player in a raid and stops when switched off", function()
        local world = wow.new()
        local ns = world.ns
        world.accept(1)
        world.turnIn(1)
        assert.is_nil(ns.History:Get(1).with)

        world.raid = true
        world.group = { { name = "Me", me = true, quests = { [2] = true } },
            { name = "Cairne", quests = { [2] = true } } }
        world.accept(2)
        assert.same({ "Cairne" }, ns.History:Get(2).with)

        world.slash("settings")
        ns.Window.companionCheck:Click()
        assert.is_false(world.env.WayfarersTaleCharDB.settings.companions)
        world.accept(3)
        world.group[2].quests[3] = true
        world.fire("GROUP_ROSTER_UPDATE")
        world.turnIn(3)
        assert.is_nil(ns.History:Get(3).with)
        world.slash("journal")
        assert.is_false(ns.Window.headings[1].companions:IsShown())
        assert.is_nil(ns.Window.withLines[1])
    end)

    it("uses the classic quest check by log index", function()
        local world = wow.new({ apiMissing = { "IsUnitOnQuest" } })
        world.env.IsUnitOnQuest = function(index, unit) return index == 1 and unit == "party1" and 1 or nil end
        world.group = { { name = "Vol'jin" } }
        world.accept(5)
        assert.same({ "Vol'jin" }, world.ns.History:Get(5).with)
    end)

    it("falls back to group members close by when the client cannot tell", function()
        local world = wow.new({ apiMissing = { "IsUnitOnQuest" }, locale = "enUS" })
        world.group = { { name = "Nazgrel", visible = true }, { name = "Far", visible = false } }
        world.accept(6)
        assert.is_nil(world.ns.History:Get(6).with)
        world.turnIn(6)
        assert.same({ "Nazgrel" }, world.ns.History:Get(6).nearby)
        world.slash("journal")
        assert.equals("Travelling with Nazgrel", world.ns.Window.withLines[1]:GetText())
        assert.matches("IsUnitOnQuest", world.slash("selftest"))
    end)

    it("keeps at most ten names per quest", function()
        local world = wow.new()
        world.raid = true
        for number = 1, 15 do world.group[number] = { name = "P" .. number, quests = { [9] = true } } end
        world.accept(9)
        assert.equals(10, #world.ns.History:Get(9).with)
    end)
end)
