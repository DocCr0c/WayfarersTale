-- Stand-ins for the public surfaces of other addons, modelled on their current
-- releases (no code of theirs). Call from wow.new({ beforeLogin = ... }).
local M = {}

-- Shared Ace3 libraries as other addons embed them: AceAddon-3.0 (GetAddon)
-- and AceEvent-3.0 (messages between addons).
local function ace(world)
    if world.ace then return world.ace end
    local stub = world.env.LibStub
    local addons, messages = {}, {}
    local aceAddon = stub:NewLibrary("AceAddon-3.0", 1)
    function aceAddon:GetAddon(name, silent)
        if not addons[name] and not silent then error("Cannot find an AceAddon '" .. name .. "'") end
        return addons[name]
    end
    local aceEvent = stub:NewLibrary("AceEvent-3.0", 1)
    function aceEvent.RegisterMessage(_, message, fn)
        messages[message] = messages[message] or {}
        table.insert(messages[message], fn)
    end
    world.ace = { addons = addons }
    function world.sendMessage(message, ...)
        for _, fn in ipairs(messages[message] or {}) do fn(message, ...) end
        world.flush()
    end
    return world.ace
end

-- RestedXP ("RXPGuides"): a guide with steps of { tag, questId } elements.
-- steps = { { { "accept", 1 } }, { { "complete", 1 }, { "turnin", 2 } } }
function M.restedxp(world, steps, options)
    options = options or {}
    world.loaded.RXPGuides = true
    if options.noAce then return end
    local guide = { name = "1-6 Valley of Trials", steps = {} }
    for index, step in ipairs(steps or {}) do
        local elements = {}
        for _, element in ipairs(step) do elements[#elements + 1] = { tag = element[1], questId = element[2] } end
        guide.steps[index] = { index = index, elements = elements }
    end
    local rxp = { currentGuide = guide, step = 1 }
    function rxp.GetGuideProgress() return rxp.step end
    ace(world).addons.RXPGuides = rxp
    function world.setStep(index)
        rxp.step = index
        world.sendMessage("RXP_STEP_DEACTIVATED")
        world.sendMessage("RXP_STEP_ACTIVATED", guide.steps[index], guide)
    end
    world.rxp = rxp
    return rxp
end

-- Questie: Questie.API as documented in its Public/ folder.
function M.questie(world, options)
    options = options or {}
    world.loaded.Questie = true
    local callbacks = {}
    local api = { isReady = options.ready ~= false,
        Enums = { QuestUpdateTriggerReason = { QUEST_ACCEPTED = 1, QUEST_UPDATED = 2, QUEST_TURNED_IN = 3 } } }
    function api.RegisterForQuestUpdates(fn) table.insert(callbacks, fn) end
    if not options.noAPI then world.env.Questie = { API = api } end
    function world.questieUpdate(questID, reason)
        for _, fn in ipairs(callbacks) do fn(questID, 1, reason or 2) end
        world.flush()
    end
    return api
end

-- Polestar: Polestar.API (version 1) messages and Polestar.Nav.API (1.1) Target().
function M.polestar(world, options)
    options = options or {}
    world.loaded.Polestar = true
    local handlers = {}
    local polestar = { API = { version = options.version or 1 }, Nav = { API = { version = 1, minor = 1 } } }
    function polestar.On(message, fn)
        handlers[message] = handlers[message] or {}
        table.insert(handlers[message], fn)
    end
    function polestar.Nav.API.Target() return world.polestarQuest and { quest = world.polestarQuest, map = 1 } end
    world.env.Polestar = polestar
    function world.polestarStep(questID)
        world.polestarQuest = questID
        for _, fn in ipairs(handlers.STEP_CHANGED or {}) do fn(1) end
        world.flush()
    end
    return polestar
end

-- Spoken: its Public API version 1 (docs/spoken/API.md): quest stories and the queue events.
-- voiced = { [questID] = true } for the quests a voice pack covers.
function M.spoken(world, voiced, options)
    options = options or {}
    world.loaded.Spoken = true
    local callbacks, calls = {}, {}
    local spoken = { API_VERSION = options.version or 1 }
    function spoken:IsCompatible(required) return type(required) == "number" and required <= self.API_VERSION end
    function spoken.RegisterCallback(_, event, fn)
        callbacks[event] = callbacks[event] or {}
        table.insert(callbacks[event], fn)
        return fn
    end
    local function changed()
        for _, fn in ipairs(callbacks.AUDIO_CHANGED or {}) do fn() end
        world.flush()
    end
    function spoken.HasStory(_, kind, id) return kind == "quest" and voiced[id] == true end
    function spoken.IsPlayingStory(_, kind, id) return kind == "quest" and world.spokenPlaying == id end
    function spoken.PlayStory(_, kind, id)
        calls[#calls + 1] = { "play", kind, id }
        if not voiced[id] then return false end
        world.spokenPlaying = id
        changed()
        return true
    end
    function spoken.StopStory(_, kind, id)
        calls[#calls + 1] = { "stop", kind, id }
        if world.spokenPlaying ~= id then return false end
        world.spokenPlaying = nil
        changed()
        return true
    end
    world.env.Spoken = spoken
    world.spokenCalls = calls
    world.spokenChanged = changed
    return spoken
end

return M
