-- Sharing achievements with other Wayfarer's Tale players: on a button press only, to the online friends,
-- the group or the guild, as addon messages; and on request when someone inspects the character (unless the
-- player turned that off). What others shared is kept per character (achievements.friends) for comparing.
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

function Share:Init(store, settings)
    self.store, self.settings, self.incoming, self.answered = store, settings, {}, {}
    if type(settings.shareOnInspect) ~= "boolean" then settings.shareOnInspect = true end
    ns.Call(chat.RegisterAddonMessagePrefix, PREFIX)
    self.enabled = type(chat.SendAddonMessage) == "function"
    self:HookInspect()
end

local queue, sending = {}, false
local function pump()
    local item = table.remove(queue, 1)
    if not item then sending = false; return end
    ns.Call(chat.SendAddonMessage, PREFIX, item[1], item[2], item[3])
    C_Timer.After(GAP, pump)
end

local function send(channel, target)
    for _, message in ipairs(Share.Encode(Share.store.unlocked or {})) do
        if #queue >= MAX_QUEUE then break end
        queue[#queue + 1] = { message, channel, target }
    end
    if not sending then sending = true; pump() end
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

-- where: "friends", "group" or "guild". Says in the chat where it went, or why not.
function Share:Send(where)
    if not self.enabled then return ns.Print(L("SHARE_UNAVAILABLE")) end
    if where == "group" then
        local instance, home = _G.LE_PARTY_CATEGORY_INSTANCE, _G.LE_PARTY_CATEGORY_HOME
        local channel = instance and ns.Call(IsInGroup, instance) and "INSTANCE_CHAT"
            or ns.Call(IsInRaid, home) and "RAID" or ns.Call(IsInGroup, home) and "PARTY"
        if not channel then return ns.Print(L("SHARE_NO_GROUP")) end
        send(channel)
    elseif where == "guild" then
        if not ns.Call(IsInGuild) then return ns.Print(L("SHARE_NO_GUILD")) end
        send("GUILD")
    else
        local friends = onlineFriends()
        if #friends == 0 then return ns.Print(L("SHARE_NO_FRIENDS")) end
        for _, name in ipairs(friends) do send("WHISPER", name) end
    end
    ns.Print(L("SHARE_SENT_" .. where))
end

-- Asks another player for their achievements (from the inspect window).
function Share:Request(name)
    if not (self.enabled and type(name) == "string" and name ~= "") then return false end
    self.asked = name
    queue[#queue + 1] = { "Q" .. VERSION, "WHISPER", name }
    if not sending then sending = true; pump() end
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

function Share:Receive(message, sender, channel)
    if type(sender) ~= "string" or sender == "" then return end
    local me = ns.Call(UnitName, "player")
    if shortName(sender) == me then return end
    if message == "Q" .. VERSION then
        local now = time()
        local last = self.answered[sender]
        local tooSoon = last and now - last < ANSWER_GAP
        if channel ~= "WHISPER" or not self.settings.shareOnInspect or tooSoon then return end
        self.answered[sender] = now
        send("WHISPER", sender)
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
    if self.asked and shortName(self.asked) == name then
        self.asked = nil
        ns.Window:Compare(name)
    else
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
    else
        Share:HookInspect()
    end
end)
frame:RegisterEvent("CHAT_MSG_ADDON")
frame:RegisterEvent("ADDON_LOADED")
