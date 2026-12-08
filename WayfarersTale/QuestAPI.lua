-- Read-only access to the client's quest log. Every call is guarded, because
-- the WoW: Forever client may differ from retail and classic in details.
-- Approach based on QuestLore by Alejandro Sena (MIT), see NOTICE.md.
local _, ns = ...
local Quest = {}
ns.Quest = Quest

local log = C_QuestLog or {}
local super = C_SuperTrack or {}
local call, valid = ns.Call, ns.ValidID

function Quest.IsActive(questID)
    if not valid(questID) then return false end
    local index = call(log.GetLogIndexForQuestID, questID)
    return type(index) == "number" and index > 0
end

local function visible(frame)
    return type(frame) == "table" and type(frame.IsVisible) == "function" and call(frame.IsVisible, frame) or false
end

function Quest.IsLogVisible()
    return visible(QuestMapFrame and QuestMapFrame.DetailsFrame) or visible(QuestLogFrame)
end

function Quest.Selected()
    local details = QuestMapFrame and QuestMapFrame.DetailsFrame
    return valid(details and details.questID) or valid(call(log.GetSelectedQuest))
end

function Quest.SuperTracked()
    return valid(call(super.GetSuperTrackedQuestID))
end

function Quest.Watched()
    local result = {}
    local count = tonumber(call(log.GetNumQuestWatches)) or 0
    for index = 1, math.min(count, 100) do
        local questID = valid(call(log.GetQuestIDForQuestWatchIndex, index))
        if questID then result[#result + 1] = questID end
    end
    return result
end

-- Quest IDs currently in the log (headers skipped).
function Quest.Active()
    local result = {}
    local rows = tonumber((call(log.GetNumQuestLogEntries))) or 0
    for index = 1, math.min(rows, 500) do
        local info = call(log.GetInfo, index)
        local questID = type(info) == "table" and not info.isHeader and valid(info.questID)
        if questID then result[#result + 1] = questID end
    end
    return result
end

-- true or false when the client knows whether the quest was turned in; nil when it cannot tell.
function Quest.IsCompleted(questID)
    local done = call(log.IsQuestFlaggedCompleted, questID)
    if type(done) == "boolean" then return done end
    return nil
end

function Quest.Title(questID)
    local title = call(log.GetTitleForQuestID, questID)
    if type(title) == "string" and title ~= "" then return title end
    return "#" .. tostring(questID)
end

function Quest.Zone()
    local zone = call(GetRealZoneText)
    return type(zone) == "string" and zone ~= "" and zone or nil
end
