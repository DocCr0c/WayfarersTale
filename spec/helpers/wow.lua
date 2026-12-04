-- Minimal WoW client stand-in for busted. Each call to new() builds a fresh
-- world, loads the addon files in TOC order and logs the player in.
local M = {}

local ROOT = "WayfarersTale/"

local function tocFiles()
    local files = {}
    for line in io.lines(ROOT .. "WayfarersTale.toc") do
        if line:match("%S") and not line:match("^##") then
            files[#files + 1] = (line:gsub("\\", "/"):gsub("%s+$", ""))
        end
    end
    return files
end

local function newFrame(world, name)
    local scripts, hooks, shown = {}, {}, false
    local frame = { name = name }
    function frame:RegisterEvent(event)
        world.events[event] = world.events[event] or {}
        table.insert(world.events[event], self)
    end
    function frame:SetScript(kind, fn) scripts[kind] = fn end
    function frame:GetScript(kind) return scripts[kind] end
    function frame:HookScript(kind, fn)
        hooks[kind] = hooks[kind] or {}
        table.insert(hooks[kind], fn)
    end
    function frame:RunScript(kind, ...)
        if scripts[kind] then scripts[kind](self, ...) end
        for _, fn in ipairs(hooks[kind] or {}) do fn(self, ...) end
    end
    function frame:Show() shown = true; self:RunScript("OnShow") end
    function frame:Hide() shown = false; self:RunScript("OnHide") end
    function frame:IsShown() return shown end
    function frame:IsVisible() return shown end
    return frame
end

-- options: quests = { {id=, title=}, ... }, loaded = { AddonName = true },
-- packs = { AddonName = function(WayfarersTale) end }, locale, saved, apiMissing = { "Name" }
function M.new(options)
    options = options or {}
    local world = { events = {}, timers = {}, printed = {}, errors = {}, now = 1000,
        quests = options.quests or {}, watched = {}, loaded = options.loaded or {}, packs = options.packs or {},
        loadCalls = {} }
    local env = setmetatable({}, { __index = _G })
    env._G = env
    world.env = env

    local function index(questID)
        for position, quest in ipairs(world.quests) do
            if quest.id == questID then return position end
        end
    end
    env.C_QuestLog = {
        GetLogIndexForQuestID = index,
        GetNumQuestLogEntries = function() return #world.quests, #world.quests end,
        GetInfo = function(position)
            local quest = world.quests[position]
            return quest and { questID = quest.id, title = quest.title, isHeader = false }
        end,
        GetTitleForQuestID = function(questID)
            local position = index(questID)
            return position and world.quests[position].title
        end,
        GetSelectedQuest = function() return world.selected end,
        SetSelectedQuest = function(questID) world.selected = questID end,
        GetNumQuestWatches = function() return #world.watched end,
        GetQuestIDForQuestWatchIndex = function(position) return world.watched[position] end,
    }
    env.C_SuperTrack = { GetSuperTrackedQuestID = function() return world.superTracked or 0 end }
    env.C_Timer = { After = function(_, fn) table.insert(world.timers, fn) end }
    env.C_AddOns = {
        IsAddOnLoaded = function(name) return world.loaded[name] == true end,
        LoadAddOn = function(name)
            world.loadCalls[#world.loadCalls + 1] = name
            local pack = world.packs[name]
            if not pack then return false, "MISSING" end
            world.loaded[name] = true
            pack(env.WayfarersTale)
            return true
        end,
        GetAddOnMetadata = function() return "0.1.0-test" end,
    }
    env.CreateFrame = function(_, name) return newFrame(world, name) end
    env.QuestMapFrame = newFrame(world, "QuestMapFrame")
    env.QuestMapFrame.DetailsFrame = env.QuestMapFrame
    env.hooksecurefunc = function(target, name, hook)
        if type(target) == "string" then target, name, hook = env, target, name end
        local original = target[name]
        target[name] = function(...)
            local a, b, c = original(...)
            hook(...)
            return a, b, c
        end
    end
    env.securecallfunction = function(fn, ...)
        local ok, err = pcall(fn, ...)
        if not ok then table.insert(world.errors, err) end
    end
    env.geterrorhandler = function() return function(err) table.insert(world.errors, err) end end
    env.GetLocale = function() return options.locale or "deDE" end
    env.GetRealZoneText = function() return world.zone or "Tirisfal" end
    env.UnitOnTaxi = function() return world.onTaxi == true end
    env.time = function() world.now = world.now + 1; return world.now end
    env.strtrim = function(text) return (text:gsub("^%s+", ""):gsub("%s+$", "")) end
    env.SlashCmdList = {}
    env.DEFAULT_CHAT_FRAME = { AddMessage = function(_, text) table.insert(world.printed, text) end }
    env.WayfarersTaleCharDB = options.saved
    for _, name in ipairs(options.apiMissing or {}) do env.C_QuestLog[name] = nil end

    world.ns = {}
    for _, file in ipairs(tocFiles()) do
        local chunk = assert(loadfile(ROOT .. file))
        setfenv(chunk, env)
        chunk("WayfarersTale", world.ns)
    end

    function world.fire(event, ...)
        for _, frame in ipairs(world.events[event] or {}) do frame:RunScript("OnEvent", event, ...) end
        world.flush()
    end
    function world.flush()
        local guard = 0
        while #world.timers > 0 do
            guard = guard + 1
            assert(guard < 100, "timer loop")
            table.remove(world.timers, 1)()
        end
    end
    function world.slash(text)
        world.printed = {}
        env.SlashCmdList.WAYFARERSTALE(text)
        return table.concat(world.printed, "\n")
    end
    function world.accept(questID, title)
        table.insert(world.quests, { id = questID, title = title or ("Quest " .. questID) })
        world.fire("QUEST_ACCEPTED", #world.quests, questID)
    end
    function world.turnIn(questID)
        world.fire("QUEST_TURNED_IN", questID, 100, 0)
        table.remove(world.quests, index(questID))
        world.fire("QUEST_REMOVED", questID)
    end

    if options.beforeLogin then options.beforeLogin(world) end
    world.fire("ADDON_LOADED", "WayfarersTale")
    world.fire("PLAYER_LOGIN")
    return world
end

return M
