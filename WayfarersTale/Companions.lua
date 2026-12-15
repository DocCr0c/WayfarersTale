-- Companions: who in the group had the same quest while it was in the player's log. The names stay in
-- the character's saved history (entry.with) and are never sent anywhere. When the client cannot tell
-- who shares a quest, the group members close by at turn-in count as travel companions (entry.nearby).
-- Not tested in game.
local _, ns = ...
local Companions = {}
ns.Companions = Companions

local MAX_NAMES = 10   -- per quest, so a raid quest does not fill the journal
local DELAY = 1        -- seconds; quest log events come in bursts

local log = C_QuestLog or {}
local call = ns.Call

function Companions:Init(settings)
    self.settings = settings
    if type(settings.companions) ~= "boolean" then settings.companions = true end
end

function Companions:Enabled()
    return self.settings ~= nil and self.settings.companions
end

-- The unit IDs of the other group members.
local function members()
    local units = {}
    local raid = call(IsInRaid)
    local count = tonumber((call(raid and GetNumGroupMembers or GetNumSubgroupMembers))) or 0
    for number = 1, math.min(count, 40) do
        local unit = (raid and "raid" or "party") .. number
        if not call(UnitIsUnit, unit, "player") then units[#units + 1] = unit end
    end
    return units
end

local function name(unit)
    local who, realm = call(UnitName, unit)
    if type(who) ~= "string" or who == "" or who == UNKNOWNOBJECT then return nil end
    if type(realm) == "string" and realm ~= "" then who = who .. "-" .. realm end
    return who
end

-- The names of the other group members (sharing achievements notices who is new).
function Companions.GroupNames()
    local names = {}
    for _, unit in ipairs(members()) do names[#names + 1] = name(unit) end
    return names
end

local function add(entry, field, who)
    local list = entry[field] or {}
    for _, known in ipairs(list) do
        if known == who then return end
    end
    if #list < MAX_NAMES then
        list[#list + 1] = who
        entry[field] = list
    end
end

-- Whether the client can tell if another unit has a quest: the modern call takes the quest ID,
-- the classic one the player's quest log index.
function Companions.CanTell()
    return type(log.IsUnitOnQuest) == "function" or type(IsUnitOnQuest) == "function"
end

local function onQuest(unit, questID)
    if type(log.IsUnitOnQuest) == "function" then return call(log.IsUnitOnQuest, unit, questID) and true or false end
    local index = call(log.GetLogIndexForQuestID, questID)
    return type(index) == "number" and index > 0 and call(IsUnitOnQuest, index, unit) and true or false
end

local function note(entry, questID, units)
    for _, unit in ipairs(units) do
        local who = onQuest(unit, questID) and name(unit)
        if who then add(entry, "with", who) end
    end
end

-- Notes every group member who has one of the player's active quests too.
function Companions:Sample()
    self.pending = false
    if not self:Enabled() or not Companions.CanTell() then return end
    local units = members()
    if #units == 0 then return end
    for _, questID in ipairs(ns.Quest.Active()) do
        local entry = ns.History:Get(questID)
        if entry and entry.state == "active" then note(entry, questID, units) end
    end
end

function Companions:Queue()
    if self.pending or not self:Enabled() then return end
    self.pending = true
    C_Timer.After(DELAY, function() Companions:Sample() end)
end

-- At turn-in: one last look while the client may still know the quest; without the quest check,
-- the group members close by are noted as travel companions instead.
function Companions:TurnedIn(entry)
    if not self:Enabled() then return end
    local units = members()
    if Companions.CanTell() then
        note(entry, entry.id, units)
        return
    end
    for _, unit in ipairs(units) do
        local who = call(UnitIsVisible, unit) and name(unit)
        if who then add(entry, "nearby", who) end
    end
end
