-- Wayfarer's Tale: shared namespace, internal event bus and small helpers.
local addonName, ns = ...
ns.name = addonName

-- Internal events. Adapters and the core fire them; the UI and history listen.
ns.Events = {
    FOCUS_CHANGED = "QUEST_FOCUS_CHANGED",   -- questID|nil, sourceName|nil
    QUEST_ACCEPTED = "QUEST_ACCEPTED",       -- questID
    QUEST_TURNED_IN = "QUEST_TURNED_IN",     -- questID
    GUIDE_STEP_CHANGED = "GUIDE_STEP_CHANGED", -- fired by guide adapters (RestedXP)
    TAXI_STARTED = "TAXI_STARTED",
    TAXI_ENDED = "TAXI_ENDED",
    DATA_LOADED = "DATA_LOADED",             -- locale
    VOICE_CHANGED = "VOICE_CHANGED",         -- Spoken's queue or settings changed (Spoken adapter)
    ZONE_SEEN = "ZONE_SEEN",                 -- zone name: its introduction was shown for the first time
    JOURNAL_OPENED = "JOURNAL_OPENED",
    ACHIEVEMENT_EARNED = "ACHIEVEMENT_EARNED", -- achievement id, earned just now (not retroactively)
    ACHIEVEMENTS_CHANGED = "ACHIEVEMENTS_CHANGED",
    SHARE_CHANGED = "SHARE_CHANGED",         -- sharing achievements: a toggle, a send or a received share
}

ns.callbacks = LibStub("CallbackHandler-1.0"):New(ns)

function ns.Fire(event, ...)
    ns.callbacks:Fire(event, ...)
end

local function guard(ok, ...)
    if not ok then return nil end
    -- Never compare or store a secret value from the modern client.
    if issecretvalue then
        for index = 1, select("#", ...) do
            if issecretvalue((select(index, ...))) then return nil end
        end
    end
    return ...
end

-- Calls a game or foreign-addon function without letting it break ours.
function ns.Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    return guard(pcall(fn, ...))
end

function ns.ValidID(value)
    value = tonumber(value)
    if value and value > 0 and value <= 2147483647 and value == math.floor(value) then return value end
    return nil
end

function ns.Print(text, ...)
    if select("#", ...) > 0 then text = text:format(...) end
    DEFAULT_CHAT_FRAME:AddMessage("|cffd8b26eWayfarer's Tale:|r " .. text)
end

local addons = C_AddOns or {}
function ns.IsAddOnLoaded(name)
    return ns.Call(addons.IsAddOnLoaded or IsAddOnLoaded, name) and true or false
end

function ns.LoadAddOn(name)
    return ns.Call(addons.LoadAddOn or LoadAddOn, name) and true or false
end

ns.version = ns.Call(addons.GetAddOnMetadata or GetAddOnMetadata, addonName, "Version") or "?"

-- Public entry point for separately loaded data packs (load on demand).
WayfarersTale = {
    RegisterDataPack = function(locale, pack) return ns.Data:RegisterPack(locale, pack) end,
}
