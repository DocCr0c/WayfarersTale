local wow = require("spec.helpers.wow")

describe("game events and history", function()
    it("records accepted and turned-in quests per character", function()
        local world = wow.new()
        local ns = world.ns
        local seen = {}
        ns.RegisterCallback(seen, ns.Events.QUEST_ACCEPTED, function(_, id) seen.accepted = id end)
        ns.RegisterCallback(seen, ns.Events.QUEST_TURNED_IN, function(_, id) seen.done = id end)
        world.zone = "Elwynn"
        world.accept(7, "Kobolds")
        assert.equals(7, seen.accepted)
        local entry = ns.History:Get(7)
        assert.same({ "active", "Kobolds", "Elwynn" }, { entry.state, entry.title, entry.zone })
        world.turnIn(7)
        assert.equals(7, seen.done)
        assert.equals("done", ns.History:Get(7).state)
        assert.equals(1, #world.env.WayfarersTaleCharDB.history)
    end)

    it("accepts the retail QUEST_ACCEPTED signature", function()
        local world = wow.new({ quests = { { id = 8, title = "X" } } })
        world.fire("QUEST_ACCEPTED", 8)
        assert.equals("active", world.ns.History:Get(8).state)
    end)

    it("adds quests already in the log to the journal once", function()
        local world = wow.new({ quests = { { id = 4, title = "Alt" } },
            saved = { history = { { id = 4, state = "done", at = 1 } } } })
        assert.equals("done", world.ns.History:Get(4).state) -- known quests stay as they are
        world = wow.new({ quests = { { id = 4, title = "Alt" } } })
        local entry = world.ns.History:Get(4)
        assert.same({ "active", "Alt" }, { entry.state, entry.title })
        world.turnIn(4)
        world.quests[1] = { id = 5, title = "Neu" }
        world.fire("QUEST_LOG_UPDATE")
        assert.is_nil(world.ns.History:Get(5)) -- later quests come from QUEST_ACCEPTED
        world.accept(4, "Alt")
        assert.is_nil(world.ns.History:Get(4).fromLog)
    end)

    it("keeps history across reloads, drops broken rows and keeps the newest duplicate", function()
        local saved = { history = { { id = 5, state = "done", at = 1 }, { id = "x" }, { id = 6, state = "weird" },
            { id = 5, state = "active", at = 2 } } }
        local world = wow.new({ saved = saved })
        assert.equals(1, #saved.history)
        assert.equals("active", world.ns.History:Get(5).state)
    end)

    it("moves a quest to the end when its state changes and caps the size", function()
        local world = wow.new()
        local History = world.ns.History
        for id = 1, 1005 do History:Record(id, "active") end
        assert.equals(1000, #History.entries)
        assert.is_nil(History:Get(1))
        History:Record(10, "missed")
        assert.equals(10, History.entries[#History.entries].id)
        assert.equals(10, History:Recent("missed")[1].id)
        assert.is_nil(History:Record(11, "unknown"))
    end)

    it("reports taxi flights on the bus", function()
        local world = wow.new()
        local ns = world.ns
        local seen = {}
        ns.RegisterCallback(seen, ns.Events.TAXI_STARTED, function() seen.start = true end)
        ns.RegisterCallback(seen, ns.Events.TAXI_ENDED, function() seen.stop = true end)
        world.fire("PLAYER_CONTROL_LOST")
        assert.is_nil(seen.start) -- stunned, not flying
        world.onTaxi = true
        world.fire("PLAYER_CONTROL_LOST")
        assert.is_true(seen.start)
        world.fire("PLAYER_CONTROL_GAINED")
        assert.is_true(seen.stop)
    end)

    it("ignores events before login", function()
        local world = wow.new({ beforeLogin = function(w) w.fire("QUEST_ACCEPTED", 1, 3) end })
        assert.is_nil(world.ns.History:Get(3))
    end)
end)
