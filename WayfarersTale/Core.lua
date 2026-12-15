-- Start-up, game events and the /wft command.
local _, ns = ...
local E = ns.Events
local frame = CreateFrame("Frame")
local hooked = {}
local onTaxi = false
local logNoted = false

local function refresh() ns.Focus:QueueRefresh() end

-- Quests already in the log when the addon was installed join the journal as active, once the log has loaded.
-- fromLog: not a fresh accept, so the "recent" focus source passes them by.
local function noteQuestLog()
    if logNoted then return end
    local active = ns.Quest.Active()
    for _, questID in ipairs(active) do
        if not ns.History:Get(questID) then
            ns.History:Record(questID, "active", { title = ns.Quest.Title(questID), fromLog = true })
        end
    end
    logNoted = #active > 0
end

-- Hooks are idempotent: quest log frames may appear after a load-on-demand addon.
local function installHooks()
    if not hooked.selected and C_QuestLog and type(C_QuestLog.SetSelectedQuest) == "function" then
        hooksecurefunc(C_QuestLog, "SetSelectedQuest", refresh)
        hooked.selected = true
    end
    if not hooked.legacy and type(SelectQuestLogEntry) == "function" then
        hooksecurefunc("SelectQuestLogEntry", refresh)
        hooked.legacy = true
    end
    for _, name in ipairs({ "QuestMapFrame", "QuestLogFrame" }) do
        local target = _G[name]
        if not hooked[name] and type(target) == "table" and type(target.HookScript) == "function" then
            target:HookScript("OnShow", function(shown)
                refresh()
                ns.Call(ns.Window.QuestLogShown, ns.Window, shown)
            end)
            target:HookScript("OnHide", function()
                refresh()
                ns.Call(ns.Window.QuestLogHidden, ns.Window)
            end)
            hooked[name] = true
        end
    end
    -- Closing the map hides the quest log inside it; the map's own OnHide covers clients that do not pass it on.
    if not hooked.map and type(WorldMapFrame) == "table" and type(WorldMapFrame.HookScript) == "function" then
        WorldMapFrame:HookScript("OnHide", function() ns.Call(ns.Window.QuestLogHidden, ns.Window) end)
        hooked.map = true
    end
end

local function initialise()
    WayfarersTaleCharDB = type(WayfarersTaleCharDB) == "table" and WayfarersTaleCharDB or {}
    local db = WayfarersTaleCharDB
    db.history = type(db.history) == "table" and db.history or {}
    db.settings = type(db.settings) == "table" and db.settings or {}
    db.zones = type(db.zones) == "table" and db.zones or {}
    db.achievements = type(db.achievements) == "table" and db.achievements or {}
    db.chapters = type(db.chapters) == "table" and db.chapters or {}
    ns.History:Attach(db.history)
    ns.Companions:Init(db.settings)
    ns.Window:Init(db.settings)
    ns.Zones:Init(db.zones, db.settings)
    ns.Achievements:Init(db.achievements, db.zones)
    ns.Chapters:Init(db.chapters, db.settings)
    ns.Share:Init(db.achievements, db.settings)
    ns.ready = true
    ns.Focus:RegisterBuiltInSources()
    installHooks()
    ns.Adapters:TryEnable()
    ns.Focus:Refresh()
    noteQuestLog()
end

-- QUEST_ACCEPTED passes (questID) on the modern Forever client; older clients passed (index, questID).
local function acceptedID(a, b)
    return ns.ValidID(b) or ns.ValidID(a)
end

local handlers = {
    PLAYER_LOGIN = initialise,
    ADDON_LOADED = function()
        installHooks()
        ns.Adapters:TryEnable()
    end,
    QUEST_ACCEPTED = function(a, b)
        local questID = acceptedID(a, b)
        if not questID then return end
        local entry = ns.History:Record(questID, "active", { title = ns.Quest.Title(questID), zone = ns.Quest.Zone() })
        entry.fromLog = nil -- accepted again after it was found in the log
        ns.Companions:Queue()
        ns.Fire(E.QUEST_ACCEPTED, questID)
        refresh()
    end,
    QUEST_TURNED_IN = function(questID)
        questID = ns.ValidID(questID)
        if not questID then return end
        local entry = ns.History:Record(questID, "done")
        entry.title = entry.title or ns.Quest.Title(questID)
        ns.Companions:TurnedIn(entry)
        ns.Fire(E.QUEST_TURNED_IN, questID)
        ns.Achievements:TurnedIn(entry)
        ns.Chapters:TurnedIn(questID)
        refresh()
    end,
    PLAYER_CONTROL_LOST = function()
        -- The taxi flag is set shortly after control is lost.
        C_Timer.After(0.5, function()
            if not onTaxi and ns.Call(UnitOnTaxi, "player") then
                onTaxi = true
                ns.Fire(E.TAXI_STARTED)
            end
        end)
    end,
    PLAYER_CONTROL_GAINED = function()
        if onTaxi then
            onTaxi = false
            ns.Fire(E.TAXI_ENDED)
        end
    end,
}
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "QUEST_REMOVED", "QUEST_WATCH_LIST_CHANGED",
    "SUPER_TRACKING_CHANGED" }) do
    handlers[event] = refresh
end
local function sample() ns.Companions:Queue() end
handlers.QUEST_LOG_UPDATE = function()
    noteQuestLog()
    refresh()
    sample()
end
handlers.GROUP_ROSTER_UPDATE = sample
handlers.UNIT_QUEST_LOG_CHANGED = sample

frame:SetScript("OnEvent", function(_, event, ...)
    if event ~= "PLAYER_LOGIN" and not ns.ready then return end
    handlers[event](...)
end)
for event in pairs(handlers) do frame:RegisterEvent(event) end

local function status()
    local focus = ns.Focus
    if focus.questID then
        ns.Print(ns.L("FOCUS"), ns.Quest.Title(focus.questID), ns.L("SOURCE_" .. focus.source))
        local _, locale = ns.Data:GetNarrative(focus.questID)
        ns.Print(locale and ns.L("STORY_FOUND"):format(locale) or ns.L("STORY_MISSING"))
    else
        ns.Print(ns.L("FOCUS_NONE"))
    end
    ns.Print(ns.Adapters:Summary())
end

local function open(tab) return function() ns.Window:Open(tab, true) end end

local commands = {
    [""] = function() ns.Window:Toggle() end,
    status = status,
    selftest = function() ns.SelfTest:Print() end,
    verlauf = open("history"), history = open("history"), tagebuch = open("history"), journal = open("history"),
    erfolge = open("achievements"), achievements = open("achievements"),
    optionen = open("settings"), einstellungen = open("settings"),
    options = open("settings"), settings = open("settings"),
    gebiet = function() ns.Zones:ShowCurrent() end, zone = function() ns.Zones:ShowCurrent() end,
}

SLASH_WAYFARERSTALE1 = "/wft"
SLASH_WAYFARERSTALE2 = "/wayfarer"
SlashCmdList.WAYFARERSTALE = function(input)
    if not ns.ready then return end
    local command = commands[strtrim(input or ""):lower()]
    if command then command() else ns.Print(ns.L("HELP")) end
end
