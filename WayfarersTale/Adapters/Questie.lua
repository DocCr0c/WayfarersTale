-- Questie integration through its public API (Questie.API, documented as
-- stable in Questie's Public/README.md). Questie names no "current" quest, so
-- the focus is the quest whose objectives progressed last. Runtime only.
local _, ns = ...
local Adapter = {}
ns.Questie = Adapter

local QUEST_UPDATED = 2 -- Questie.API.Enums.QuestUpdateTriggerReason.QUEST_UPDATED

local function onQuestUpdate(questID, _, reason)
    if reason ~= Adapter.updated then return end
    Adapter.lastProgress = ns.ValidID(questID)
    ns.Focus:QueueRefresh()
end

ns.Adapters:Register("questie", {
    addon = "Questie",
    Enable = function()
        local api = type(Questie) == "table" and Questie.API
        assert(type(api) == "table" and type(api.RegisterForQuestUpdates) == "function", "Questie.API missing")
        local enums = type(api.Enums) == "table" and api.Enums.QuestUpdateTriggerReason
        Adapter.updated = type(enums) == "table" and enums.QUEST_UPDATED or QUEST_UPDATED
        Adapter.api = api
        api.RegisterForQuestUpdates(onQuestUpdate)
        ns.Focus:RegisterSource("questie", function()
            if Adapter.api.isReady then return Adapter.lastProgress end
        end)
    end,
    Check = function()
        return type(Adapter.api.RegisterForQuestUpdates) == "function", "RegisterForQuestUpdates missing"
    end,
})
