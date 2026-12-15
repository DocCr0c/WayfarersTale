-- Sharing achievements with other Wayfarer's Tale players as addon messages. Each place (online friends, group,
-- guild) has a toggle; while it is on, the list goes out by itself: when switched on, after logging in, when an
-- achievement is earned, when someone joins the group or a friend comes online, and as an answer to a guild
-- member who shared with the guild. Also on request when someone inspects the character (unless the player
-- turned that off). What others shared is kept per character (achievements.friends) for comparing.
-- Only the achievement keys and their unlock moments are sent. Not tested in game.
local _, ns = ...
local Share = {}
ns.Share = Share

local PREFIX = "WayfarersTale"
local VERSION = "1"
local PER_MESSAGE = 25      -- entries per message (8 characters each, 255 allowed)
local MAX_PARTS = 4
local MAX_FRIENDS = 20      -- shared lists kept, the oldest dropped first
local GAP = 1.0             -- seconds between messages, below the client's addon-message throttle
local MAX_QUEUE = 60        -- messages waiting at most; more are dropped
local ANSWER_GAP = 60       -- seconds before the same player gets another answer to a request
local LOGIN_DELAY = 15      -- seconds after logging in before the first automatic share
local SETTLE = 3            -- seconds to let a burst of group, friend or achievement events settle

local L = ns.L
local chat = C_ChatInfo or {}

local function base36(number)
    local digits, text = "0123456789abcdefghijklmnopqrstuvwxyz", ""
    number = math.max(0, math.floor(number))
    repeat
        local rest = number % 36
        text = digits:sub(rest + 1, rest + 1) .. text
        number = (number - rest) / 36
    until number == 0
    return text
end

-- "<key><minutes since 1970 in base 36, 5 digits><r|->", one per earned achievement.
function Share.Encode(unlocked)
    local entries = {}
    for _, achievement in ipairs(ns.Achievements.list) do
        local record = unlocked[achievement.id]
        if type(record) == "table" and type(record.at) == "number" then
            local minutes = base36(record.at / 60)
            minutes = ("0"):rep(5 - #minutes) .. minutes
            entries[#entries + 1] = achievement.key .. minutes .. (record.retro and "r" or "-")
        end
    end
    local messages = {}
    local parts = math.max(1, math.ceil(#entries / PER_MESSAGE))
    for part = 1, parts do
        local chunk = table.concat(entries, "", (part - 1) * PER_MESSAGE + 1, math.min(#entries, part * PER_MESSAGE))
        messages[part] = ("A%s|%d/%d|%s"):format(VERSION, part, parts, chunk)
    end
    return messages
end

-- One message; returns part, parts and { [id] = { at, retro } }, or nil if it is not a valid share.
function Share.Decode(message)
    if type(message) ~= "string" or #message > 255 then return nil end
    local part, parts, body = message:match("^A" .. VERSION .. "|(%d)/(%d)|([%w%-]*)$")
    part, parts = tonumber(part), tonumber(parts)
    if not part or part < 1 or parts > MAX_PARTS or part > parts or #body % 8 ~= 0 then return nil end
    local list = {}
    for key, minutes, flag in body:gmatch("(%l%w)(%w%w%w%w%w)([r%-])") do
        local achievement = ns.Achievements.byKey[key]
        local at = tonumber(minutes, 36)
        if achievement and at then list[achievement.id] = { at = at * 60, retro = flag == "r" or nil } end
    end
    return part, parts, list
end

Share.places = { "friends", "group", "guild" }

function Share:Init(store, settings)
    self.store, self.settings, self.incoming, self.answered = store, settings, {}, {}
    if type(settings.shareOnInspect) ~= "boolean" then settings.shareOnInspect = true end
    if type(settings.shareWith) ~= "table" then settings.shareWith = {} end
    self.status, self.sentTo, self.members, self.told = {}, {}, {}, {}
    ns.Call(chat.RegisterAddonMessagePrefix, PREFIX)
    self.enabled = type(chat.SendAddonMessage) == "function"
    self:HookInspect()
end

function Share:IsOn(where)
    return self.settings ~= nil and self.settings.shareWith[where] == true
end

-- What the options page shows per place: { key = "SENT"|"NO_GROUP"|..., count, at }.
function Share:Note(where, key, count)
    self.status[where] = { key = key, count = count, at = time() }
    ns.Fire(ns.Events.SHARE_CHANGED)
end

local queue, sending = {}, false
-- SendAddonMessage returns true or Enum.SendAddonMessageResult (0 = success) on newer clients, nothing on older.
local function refused(result)
    return result == false or type(result) == "number" and result ~= 0
end

local function pump()
    local item = table.remove(queue, 1)
    if not item then sending = false; return end
    local ok, result = pcall(chat.SendAddonMessage, PREFIX, item[1], item[2], item[3])
    if item[4] and (not ok or refused(result)) then Share:Note(item[4], "FAILED") end
    C_Timer.After(GAP, pump)
end

-- Starts on the next frame, so a refusal is noted after (and over) the "sent" of SendTo.
local function start()
    if not sending then sending = true; C_Timer.After(0, pump) end
end

local function send(channel, target, where)
    for _, message in ipairs(Share.Encode(Share.store.unlocked or {})) do
        if #queue >= MAX_QUEUE then break end
        queue[#queue + 1] = { message, channel, target, where }
    end
    start()
end

local function onlineFriends()
    local list, friends = {}, C_FriendList or {}
    local count = tonumber((ns.Call(friends.GetNumFriends))) or 0
    for index = 1, math.min(count, 100) do
        local info = ns.Call(friends.GetFriendInfoByIndex, index)
        if type(info) == "table" and info.connected and type(info.name) == "string" then list[#list + 1] = info.name end
    end
    return list
end

local function groupChannel()
    local instance, home = _G.LE_PARTY_CATEGORY_INSTANCE, _G.LE_PARTY_CATEGORY_HOME
    return instance and ns.Call(IsInGroup, instance) and "INSTANCE_CHAT"
        or ns.Call(IsInRaid, home) and "RAID" or ns.Call(IsInGroup, home) and "PARTY" or nil
end

-- where: "friends", "group" or "guild". onlyNew: friends who already got it this session are skipped, and
-- nothing is noted when nobody new is there. Notes the outcome for the options page and returns its key.
function Share:SendTo(where, onlyNew)
    if not self.enabled then self:Note(where, "UNAVAILABLE"); return "UNAVAILABLE" end
    local key, count = "SENT", nil
    if where == "group" then
        local channel = groupChannel()
        if channel then send(channel, nil, where) else key = "NO_GROUP" end
    elseif where == "guild" then
        if ns.Call(IsInGuild) then send("GUILD", nil, where) else key = "NO_GUILD" end
    else
        local friends, new, online = onlineFriends(), 0, {}
        for _, name in ipairs(friends) do
            if not (onlyNew and self.sentTo[name]) then
                new = new + 1
                send("WHISPER", name, where)
            end
            online[name] = true
        end
        self.sentTo = online   -- a friend who went offline gets it again when back
        if onlyNew and new == 0 then return nil end
        key, count = #friends == 0 and "NO_FRIENDS" or "SENT", #friends
    end
    self:Note(where, key, count)
    return key
end

-- One line per place for the options page and the chat, e.g. "Freunde: an 3 online geschickt um 09:47".
function Share:StatusLine(where)
    local state, status = "OFF", self.status[where]
    if not self.enabled then
        state = "UNAVAILABLE"
    elseif self:IsOn(where) then
        state = status and status.key or "WAIT"
        if state == "SENT" and where == "friends" then state = "SENT_friends" end
    end
    local at = status and date("%H:%M", status.at) or ""
    local text = state == "SENT_friends" and L("SHARE_STATE_SENT_friends"):format(status.count or 0, at)
        or L("SHARE_STATE_" .. state):format(at)
    return L("SHARE_PLACE"):format(L("SHARE_" .. where), text)
end

function Share:ReceivedLine()
    local last = self.received
    if not last then return L("SHARE_NONE_RECEIVED") end
    return L("SHARE_LAST_RECEIVED"):format(last.name, last.count, date("%H:%M", last.at))
end

-- The toggle on the options page: on shares right away and from then on by itself; says so in the chat.
function Share:Set(where, on)
    self.settings.shareWith[where] = on and true or nil
    self.status[where] = nil
    if on then
        if where == "group" then self:GroupChanged(true) else self:SendTo(where) end
    end
    if not self.status[where] then ns.Fire(ns.Events.SHARE_CHANGED) end
    ns.Print(L("SHARE_CHAT"):format(self:StatusLine(where)))
end

local waiting = {}
local function soon(key, delay, fn)
    if waiting[key] then return end
    waiting[key] = true
    C_Timer.After(delay, function() waiting[key] = nil; fn() end)
end

-- After a loading screen: friends and group members who did not get it yet, the guild once per session.
function Share:SendNew()
    if self:IsOn("friends") then self:SendTo("friends", true) end
    if self:IsOn("group") then self:GroupChanged() end
    if self:IsOn("guild") and not self.guildSent then
        self.guildSent = true
        self:SendTo("guild")
    end
end

-- Someone joined the group (or force): send to the group; leaving forgets who was in it.
function Share:GroupChanged(force)
    local names, new, before = ns.Companions.GroupNames(), force, next(self.members)
    local seen = {}
    for _, name in ipairs(names) do
        seen[name] = true
        if not self.members[name] then new = true end
    end
    self.members = seen
    if new and (#names > 0 or force) then
        self:SendTo("group")
    elseif before and #names == 0 then
        self:Note("group", "NO_GROUP")
    end
end

-- Asks another player for their achievements (from the inspect window).
function Share:Request(name)
    if not (self.enabled and type(name) == "string" and name ~= "") then return false end
    self.asked = name
    queue[#queue + 1] = { "Q" .. VERSION, "WHISPER", name }
    start()
    return true
end

local function shortName(sender)
    return (ns.Call(Ambiguate, sender, "short")) or sender:match("^[^%-]+") or sender
end

function Share:Store(sender, list)
    local friends = self.store.friends
    friends[sender] = { at = time(), list = list }
    local names = {}
    for name in pairs(friends) do names[#names + 1] = name end
    table.sort(names, function(a, b) return friends[a].at > friends[b].at end)
    for position = MAX_FRIENDS + 1, #names do friends[names[position]] = nil end
end

-- At most one answer per player and minute; true when the last one was sent too recently.
function Share:TooSoon(sender)
    local now, last = time(), self.answered[sender]
    if last and now - last < ANSWER_GAP then return true end
    self.answered[sender] = now
    return false
end

function Share:Receive(message, sender, channel)
    if type(sender) ~= "string" or sender == "" then return end
    local me = ns.Call(UnitName, "player")
    if shortName(sender) == me then return end
    if message == "Q" .. VERSION then
        if channel == "WHISPER" and self.settings.shareOnInspect and not self:TooSoon(sender) then
            send("WHISPER", sender)
        end
        return
    end
    local part, parts, list = Share.Decode(message)
    if not part then return end
    local pending = self.incoming[sender]
    if part == 1 then
        pending = { parts = parts, nextPart = 1, list = {} }
    elseif not pending or pending.parts ~= parts or pending.nextPart ~= part then
        self.incoming[sender] = nil   -- a part is missing or repeated: drop the whole share
        return
    end
    for id, record in pairs(list) do pending.list[id] = record end
    pending.nextPart = part + 1
    self.incoming[sender] = pending
    if part < parts then return end
    self.incoming[sender] = nil
    local name = shortName(sender)
    self:Store(name, pending.list)
    local count = 0
    for _ in pairs(pending.list) do count = count + 1 end
    self.received = { name = name, count = count, at = time() }
    ns.Fire(ns.Events.SHARE_CHANGED)
    -- A guild member shared with the guild (just logged in): answer them directly if the guild is switched on.
    if channel == "GUILD" and self:IsOn("guild") and not self:TooSoon(sender) then send("WHISPER", sender) end
    if self.asked and shortName(self.asked) == name then
        self.asked = nil
        ns.Window:Compare(name)
    elseif not self.told[name] then
        self.told[name] = true   -- once per session and player, so automatic sharing does not fill the chat
        ns.Print(L("SHARE_RECEIVED"):format(name, count))
    end
end

-- The inspect window gets a button that asks the inspected player for their achievements.
function Share:HookInspect()
    local inspect = _G.InspectFrame
    if self.inspectButton or type(inspect) ~= "table" or type(inspect.HookScript) ~= "function" then return end
    local ok, button = pcall(CreateFrame, "Button", nil, inspect, "UIPanelButtonTemplate")
    if not ok or not button then return end
    button:SetSize(110, 22)
    button:SetPoint("TOPRIGHT", inspect, "TOPRIGHT", -30, -30)
    button:SetText(L("TAB_achievements"))
    button:SetScript("OnClick", function()
        local unit = inspect.unit or "target"
        local name, realm = ns.Call(UnitName, unit)
        if type(name) ~= "string" then return end
        if type(realm) == "string" and realm ~= "" then name = name .. "-" .. realm end
        if Share:Request(name) then ns.Print(L("SHARE_ASKED"):format(name, name)) end
    end)
    inspect:HookScript("OnShow", function()
        local unit = inspect.unit or "target"
        button:SetShown(ns.Call(UnitIsPlayer, unit) and not ns.Call(UnitIsUnit, unit, "player") and true or false)
    end)
    self.inspectButton = button
end

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event, ...)
    if not ns.ready then return end
    if event == "CHAT_MSG_ADDON" then
        local prefix, message, channel, sender = ...
        if prefix == PREFIX then Share:Receive(message, sender, channel) end
    elseif event == "ADDON_LOADED" then
        Share:HookInspect()
    elseif event == "PLAYER_ENTERING_WORLD" then
        -- After logging in (and each loading screen), once the friends list and guild are known.
        soon("login", LOGIN_DELAY, function() Share:SendNew() end)
    elseif event == "GROUP_ROSTER_UPDATE" then
        if Share:IsOn("group") then soon("group", SETTLE, function() Share:GroupChanged() end) end
    elseif event == "FRIENDLIST_UPDATE" then
        if Share:IsOn("friends") then soon("friends", SETTLE, function() Share:SendTo("friends", true) end) end
    end
end)
for _, event in ipairs({ "CHAT_MSG_ADDON", "ADDON_LOADED", "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE",
    "FRIENDLIST_UPDATE" }) do
    frame:RegisterEvent(event)
end

-- A new achievement goes out to every place that is switched on (several at once in one go).
ns.RegisterCallback(Share, ns.Events.ACHIEVEMENT_EARNED, function()
    if not ns.ready then return end
    soon("earned", SETTLE, function()
        for _, where in ipairs(Share.places) do
            if Share:IsOn(where) then Share:SendTo(where) end
        end
    end)
end)
