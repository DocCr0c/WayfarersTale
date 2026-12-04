-- RestedXP integration. Reads RestedXP ("RXPGuides") only at runtime and only
-- reads: the current guide step from its AceAddon object, and the messages it
-- sends for WeakAuras (RXP_STEP_ACTIVATED, RXP_STEP_DEACTIVATED). No RestedXP
-- code or guide data is copied (CC BY-NC-SA). If anything is missing, only
-- this adapter drops out.
local _, ns = ...
local RestedXP = {}
ns.RestedXP = RestedXP

-- RestedXP step element tags that name a quest, and what they mean for us.
local QUEST_TAGS = {
    accept = "accept", daily = "accept",
    complete = "complete",
    turnin = "turnin", dailyturnin = "turnin",
}
local MESSAGES = { "RXP_STEP_ACTIVATED", "RXP_STEP_DEACTIVATED" }

local function findAddon()
    local ace = LibStub("AceAddon-3.0", true)
    local rxp = ace and ns.Call(ace.GetAddon, ace, "RXPGuides", true)
    return type(rxp) == "table" and rxp or nil
end

-- A plain copy of the current step, so no RestedXP table leaves this file:
-- { guide = name, index = n, accept = {ids}, complete = {ids}, turnin = {ids} } or nil.
local function readStep()
    local rxp = RestedXP.rxp
    local guide = rxp and rxp.currentGuide
    if type(guide) ~= "table" or type(guide.steps) ~= "table" then return nil end
    local index = ns.ValidID(ns.Call(rxp.GetGuideProgress))
    local step = index and guide.steps[index]
    if type(step) ~= "table" then return nil end
    local result = { guide = tostring(guide.name or "?"), index = index, accept = {}, complete = {}, turnin = {} }
    for _, element in ipairs(type(step.elements) == "table" and step.elements or {}) do
        local kind = type(element) == "table" and QUEST_TAGS[element.tag]
        local questID = kind and ns.ValidID(element.questId)
        if questID then table.insert(result[kind], questID) end
    end
    return result
end

function RestedXP:CurrentStep()
    return ns.Call(readStep)
end

-- Focus: a quest of the current step that is in the quest log, turn-ins first.
-- A step that only accepts quests has none yet; then lower sources decide.
function RestedXP:FocusQuest()
    local step = self:CurrentStep()
    if not step then return nil end
    for _, list in ipairs({ step.turnin, step.complete }) do
        for _, questID in ipairs(list) do
            if ns.Quest.IsActive(questID) then return questID end
        end
    end
end

-- RestedXP sends several messages per step change; one update per burst.
local function update()
    RestedXP.queued = false
    local step = RestedXP:CurrentStep()
    local key = step and (step.guide .. "#" .. step.index)
    if key ~= RestedXP.stepKey then
        RestedXP.stepKey = key
        ns.Fire(ns.Events.GUIDE_STEP_CHANGED, step)
    end
    ns.Focus:QueueRefresh()
end

local function queueUpdate()
    if RestedXP.queued then return end
    RestedXP.queued = true
    C_Timer.After(0.05, update)
end

-- The guide chapter a quest was accepted in, for the history.
local function recordSection(_, questID)
    local entry = ns.History:Get(questID)
    local step = entry and RestedXP:CurrentStep()
    if step then entry.section = step.guide end
end

ns.Adapters:Register("restedxp", {
    addon = "RXPGuides",
    Enable = function()
        local rxp = assert(findAddon(), "RestedXP addon object not found")
        local events = assert(LibStub("AceEvent-3.0", true), "AceEvent-3.0 not found")
        assert(type(rxp.GetGuideProgress) == "function", "GetGuideProgress missing")
        RestedXP.rxp = rxp
        for _, message in ipairs(MESSAGES) do events.RegisterMessage(RestedXP, message, queueUpdate) end
        ns.RegisterCallback(RestedXP, ns.Events.QUEST_ACCEPTED, recordSection)
        ns.Focus:RegisterSource("restedxp", function() return RestedXP:FocusQuest() end)
        queueUpdate()
    end,
    Check = function()
        local rxp = RestedXP.rxp
        if type(rxp.GetGuideProgress) ~= "function" then return false, "GetGuideProgress missing" end
        local guide = rxp.currentGuide
        if guide ~= nil and type(guide.steps) ~= "table" then return false, "guide without steps" end
        if guide ~= nil and not RestedXP:CurrentStep() then return false, "current step not readable" end
        return true
    end,
})
