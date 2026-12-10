local wow = require("spec.helpers.wow")

describe("focus resolver", function()
    local world, ns, changes
    before_each(function()
        world = wow.new({ quests = { { id = 10, title = "A" }, { id = 20, title = "B" }, { id = 30, title = "C" } } })
        ns = world.ns
        changes = {}
        ns.RegisterCallback(changes, ns.Events.FOCUS_CHANGED, function(_, questID, source)
            changes[#changes + 1] = { questID, source }
        end)
    end)

    it("has no focus without any signal", function()
        assert.is_nil(ns.Focus.questID)
        assert.is_true(ns.History:Get(10).fromLog) -- quests found in the log at login are not a signal
    end)

    it("falls back to the last accepted quest", function()
        world.accept(40)
        assert.equals(40, ns.Focus.questID)
        assert.equals("recent", ns.Focus.source)
        assert.same({ 40, "recent" }, changes[#changes])
    end)

    it("prefers the tracker over the last accepted quest", function()
        world.accept(40)
        world.watched = { 20 }
        world.fire("QUEST_WATCH_LIST_CHANGED")
        assert.equals(20, ns.Focus.questID)
        assert.equals("watch", ns.Focus.source)
        world.superTracked = 30
        world.fire("SUPER_TRACKING_CHANGED")
        assert.equals(30, ns.Focus.questID)
    end)

    it("uses the quest log selection only while the log is open", function()
        world.watched = { 20 }
        world.env.C_QuestLog.SetSelectedQuest(10)
        world.flush()
        assert.equals(20, ns.Focus.questID)
        world.env.QuestMapFrame:Show()
        world.flush()
        assert.equals(10, ns.Focus.questID)
        assert.equals("selection", ns.Focus.source)
        world.env.QuestMapFrame:Hide()
        world.flush()
        assert.equals(20, ns.Focus.questID)
    end)

    it("ignores quests that are not in the log", function()
        world.watched = { 999 }
        world.fire("QUEST_WATCH_LIST_CHANGED")
        assert.is_nil(ns.Focus.questID)
    end)

    it("skips a failing source and asks the next one", function()
        world.watched = { 20 }
        ns.Focus:RegisterSource("restedxp", function() error("internals changed") end)
        world.flush()
        assert.equals(20, ns.Focus.questID)
    end)

    it("ranks adapter sources between selection and tracker", function()
        world.watched = { 20 }
        ns.Focus:RegisterSource("questie", function() return 30 end)
        ns.Focus:RegisterSource("restedxp", function() return 10 end)
        world.flush()
        assert.equals(10, ns.Focus.questID)
        ns.Focus:UnregisterSource("restedxp")
        ns.Focus:Refresh()
        assert.equals(30, ns.Focus.questID)
    end)

    it("fires only when the focus changes", function()
        world.accept(40)
        local count = #changes
        world.fire("QUEST_LOG_UPDATE")
        world.fire("QUEST_LOG_UPDATE")
        assert.equals(count, #changes)
    end)

    it("rejects unknown source names", function()
        assert.has_error(function() ns.Focus:RegisterSource("nope", function() end) end)
    end)

    it("clears the focus when the quest leaves the log", function()
        world.accept(40)
        world.turnIn(40)
        assert.is_nil(ns.Focus.questID)
        assert.same({}, world.errors)
    end)
end)
