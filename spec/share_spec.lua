local wow = require("spec.helpers.wow")

local function world(options)
    options = options or {}
    local w = wow.new(options)
    w.flush()
    return w, w.ns.Share, w.ns.Achievements
end

local function deliver(w, from, message)
    w.fire("CHAT_MSG_ADDON", "WayfarersTale", message, "WHISPER", from)
end

local function sentMessages(w)
    local list = {}
    for _, entry in ipairs(w.sent) do
        if entry[1] == "WayfarersTale" then list[#list + 1] = entry end
    end
    return list
end

describe("sharing achievements", function()
    it("encode keys and unlock minutes and decode them again", function()
        local _, Share = world()
        local messages = Share.Encode({ first_page = { at = 1765370000 },
            tales_10 = { at = 1765371200, retro = true } })
        assert.equals(1, #messages)
        assert.equals("A1|1/1|fp", messages[1]:sub(1, 9))
        local part, parts, list = Share.Decode(messages[1])
        assert.same({ 1, 1 }, { part, parts })
        assert.equals(math.floor(1765370000 / 60) * 60, list.first_page.at)
        assert.is_nil(list.first_page.retro)
        assert.is_true(list.tales_10.retro)
    end)

    it("split all 31 into messages the client accepts and refuse broken ones", function()
        local _, Share, A = world()
        local all = {}
        for _, achievement in ipairs(A.list) do all[achievement.id] = { at = 1765370000 } end
        local messages = Share.Encode(all)
        assert.equals(2, #messages)
        for _, message in ipairs(messages) do assert.is_true(#message <= 255) end
        assert.is_nil(Share.Decode("A1|1/9|"))
        assert.is_nil(Share.Decode("A1|1/1|fp123"))
        assert.is_nil(Share.Decode("hello"))
    end)

    it("send nothing while the toggles are off, and right away when one is switched on", function()
        local w, Share = world({ friends = { { name = "Thrall", connected = true },
            { name = "Jaina", connected = false } } })
        w.guild = true
        w.fire("PLAYER_ENTERING_WORLD", true, false)
        w.wait()
        w.fire("GROUP_ROSTER_UPDATE")
        assert.equals(0, #sentMessages(w))
        Share:Set("group", true)
        assert.matches("Erfolge teilen – Gruppe: an, du bist in keiner Gruppe", w.printed[#w.printed])
        Share:Set("guild", true)
        w.flush()
        assert.equals("GUILD", sentMessages(w)[1][3])
        assert.matches("Gilde: an, geschickt um %d%d:%d%d", w.printed[#w.printed])
        Share:Set("friends", true)
        w.flush()
        assert.same({ "WHISPER", "Thrall" }, { sentMessages(w)[2][3], sentMessages(w)[2][4] })
        assert.matches("Freunde: an, an 1 online geschickt", w.printed[#w.printed])
        assert.equals(2, #sentMessages(w))
        Share:Set("guild", false)
        assert.matches("Gilde: aus", w.printed[#w.printed])
        assert.is_nil(w.env.WayfarersTaleCharDB.settings.shareWith.guild)
    end)

    it("keep sharing while switched on: group joins, friends coming online, new achievements, logins", function()
        local w, Share, A = world({ friends = { { name = "Thrall", connected = true } } })
        Share:Set("group", true)
        Share:Set("friends", true)
        w.flush()
        assert.equals(1, #sentMessages(w))
        w.group = { { name = "Rexxar" } }
        w.fire("GROUP_ROSTER_UPDATE")
        assert.equals("PARTY", sentMessages(w)[2][3])
        w.fire("GROUP_ROSTER_UPDATE")
        assert.equals(2, #sentMessages(w))
        w.instanceGroup = true
        w.group[2] = { name = "Rokhan" }
        w.fire("GROUP_ROSTER_UPDATE")
        assert.equals("INSTANCE_CHAT", sentMessages(w)[3][3])
        w.friends[2] = { name = "Jaina", connected = true }
        w.fire("FRIENDLIST_UPDATE")
        assert.same({ "WHISPER", "Jaina" }, { sentMessages(w)[4][3], sentMessages(w)[4][4] })
        assert.equals(4, #sentMessages(w))
        w.ns.Fire(w.ns.Events.ACHIEVEMENT_EARNED, A.list[1].id)
        w.ns.Fire(w.ns.Events.ACHIEVEMENT_EARNED, A.list[2].id)
        w.flush()
        assert.equals(7, #sentMessages(w))   -- once to the group and to both friends, not twice
        w.fire("PLAYER_ENTERING_WORLD", false, false)
        w.wait()
        assert.equals(7, #sentMessages(w))   -- the same friends and group members already have it
        w.friends[1].connected = false
        w.fire("FRIENDLIST_UPDATE")
        w.friends[1].connected = true
        w.fire("FRIENDLIST_UPDATE")
        assert.same({ "WHISPER", "Thrall" }, { sentMessages(w)[8][3], sentMessages(w)[8][4] })
        w.group, w.instanceGroup = {}, false
        w.fire("GROUP_ROSTER_UPDATE")
        assert.matches("Gruppe: an, du bist in keiner Gruppe", Share:StatusLine("group"))
    end)

    it("answer a guild member who shared with the guild, if the guild is switched on", function()
        local w, Share = world()
        w.guild = true
        local message = Share.Encode({ first_page = { at = 1765370000 } })[1]
        w.fire("CHAT_MSG_ADDON", "WayfarersTale", message, "GUILD", "Rexxar-Forever")
        assert.equals(0, #sentMessages(w))
        Share:Set("guild", true)
        w.flush()
        w.fire("CHAT_MSG_ADDON", "WayfarersTale", message, "GUILD", "Garrosh-Forever")
        assert.same({ "WHISPER", "Garrosh-Forever" }, { sentMessages(w)[2][3], sentMessages(w)[2][4] })
        local printed = #w.printed
        w.fire("CHAT_MSG_ADDON", "WayfarersTale", message, "GUILD", "Garrosh-Forever")
        assert.equals(2, #sentMessages(w))
        assert.equals(printed, #w.printed)   -- told once per player and session
        deliver(w, "Garrosh-Forever", message)
        assert.equals(2, #sentMessages(w))   -- a whispered share gets no answer
    end)

    it("show on the options page what was sent and received, and when the game refused", function()
        local w, Share = world()
        local Window = w.ns.Window
        Window:Open("settings")
        w.guild = true
        assert.equals("Noch nichts erhalten. Teilen geht nur mit Spielern, die Wayfarer's Tale nutzen.",
            Window.shareStatus:GetText())
        Window.shareChecks.guild:Click()
        w.flush()
        assert.is_true(Window.shareChecks.guild:GetChecked())
        assert.matches("^Gilde: an, geschickt um", Window.shareStatus:GetText())
        w.env.C_ChatInfo.SendAddonMessage = function() return 3 end
        Share:SendTo("guild")
        w.flush()
        assert.matches("^Gilde: an, das Spiel hat das Senden um %d%d:%d%d abgelehnt", Window.shareStatus:GetText())
        deliver(w, "Thrall-Forever", Share.Encode({ first_page = { at = 1765370000 } })[1])
        assert.matches("Zuletzt erhalten: Thrall %(1 Erfolge%) um", Window.shareStatus:GetText())
    end)

    it("keep what others shared and compare it in the achievements tab", function()
        local w, Share, A = world()
        local messages = Share.Encode({ first_page = { at = 1765370000 } })
        deliver(w, "Thrall-Forever", messages[1])
        assert.matches("Thrall hat Erfolge mit dir geteilt %(1 errungen%)", w.printed[#w.printed])
        assert.is_table(A.db.friends.Thrall.list.first_page)
        local Window = w.ns.Window
        Window:Compare("Thrall")
        assert.equals("achievements", Window.tab)
        assert.equals("Vergleich: Thrall", Window.compareButton:GetText())
        local first = Window.achRows[1]
        assert.matches("^Thrall: Errungen am", first.other:GetText())
        Window:NextCompare()
        assert.is_nil(Window.compare)
    end)

    it("answer an inspect request unless the player turned it off, and show the answer", function()
        local w, Share = world()
        deliver(w, "Thrall-Forever", "Q1")
        w.flush()
        assert.same({ "WHISPER", "Thrall-Forever" }, { sentMessages(w)[1][3], sentMessages(w)[1][4] })
        deliver(w, "Thrall-Forever", "Q1")
        w.flush()
        assert.equals(1, #sentMessages(w))
        w.fire("CHAT_MSG_ADDON", "WayfarersTale", "Q1", "GUILD", "Rexxar-Forever")
        w.flush()
        assert.equals(1, #sentMessages(w))
        w.env.WayfarersTaleCharDB.settings.shareOnInspect = false
        deliver(w, "Garrosh-Forever", "Q1")
        w.flush()
        assert.equals(1, #sentMessages(w))
        assert.is_true(Share:Request("Jaina-Forever"))
        w.flush()
        assert.equals("Q1", sentMessages(w)[2][2])
        deliver(w, "Jaina-Forever", Share.Encode({ diarist = { at = 1765370000 } })[1])
        assert.equals("Jaina", w.ns.Window.compare.name)
    end)

    it("drop a share when a part is missing", function()
        local w, Share, A = world()
        local unlocked = {}
        for index = 1, 31 do unlocked[A.list[index].id] = { at = 1765370000 } end
        local messages = Share.Encode(unlocked)
        assert.is_true(#messages >= 2)
        deliver(w, "Thrall-Forever", messages[#messages])
        assert.is_nil(A.db.friends.Thrall)
        deliver(w, "Thrall-Forever", messages[1])
        for index = 2, #messages do deliver(w, "Thrall-Forever", messages[index]) end
        assert.is_table(A.db.friends.Thrall)
    end)

    it("add a button to the inspect window once it exists", function()
        local w, Share = world()
        w.env.InspectFrame = w.env.CreateFrame("Frame", "InspectFrame", w.env.UIParent)
        w.env.InspectFrame.unit = "target"
        w.fire("ADDON_LOADED", "Blizzard_InspectUI")
        assert.is_table(Share.inspectButton)
        w.env.InspectFrame:Show()
        for _, hook in ipairs(w.env.InspectFrame.hooks.OnShow or {}) do hook(w.env.InspectFrame) end
        w.env.UnitName = function(unit) if unit == "target" then return "Thrall", "Forever" end return "Me" end
        Share.inspectButton:RunScript("OnClick")
        w.flush()
        assert.same({ "Q1", "WHISPER", "Thrall-Forever" }, { sentMessages(w)[1][2], sentMessages(w)[1][3],
            sentMessages(w)[1][4] })
    end)
end)
