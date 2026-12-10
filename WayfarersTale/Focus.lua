-- Focus resolver: decides which quest is "the current one". Sources are asked
-- in fixed priority; the first that names a quest in the log wins.
local _, ns = ...
local Focus = { sources = {} }
ns.Focus = Focus

-- Priorities of all known sources. Adapters register with their entry.
Focus.PRIORITY = {
    selection = 100, -- quest selected in the open quest log
    restedxp = 80,   -- current RestedXP guide step (adapter)
    questie = 60,    -- Questie (adapter)
    polestar = 50,   -- Polestar waypoint (adapter)
    watch = 40,      -- super-tracked or first tracked quest
    recent = 20,     -- last accepted quest still in the log
}

function Focus:RegisterSource(name, get)
    local priority = self.PRIORITY[name]
    assert(priority and type(get) == "function", "unknown focus source or missing function")
    self:UnregisterSource(name)
    self.sources[#self.sources + 1] = { name = name, priority = priority, get = get }
    table.sort(self.sources, function(a, b) return a.priority > b.priority end)
    self:QueueRefresh()
end

function Focus:UnregisterSource(name)
    for position = #self.sources, 1, -1 do
        if self.sources[position].name == name then table.remove(self.sources, position) end
    end
end

-- A failing source is skipped, so a broken adapter never blocks the others.
function Focus:Resolve()
    for _, source in ipairs(self.sources) do
        local questID = ns.ValidID(ns.Call(source.get))
        if questID and ns.Quest.IsActive(questID) then return questID, source.name end
    end
    return nil
end

function Focus:Refresh()
    self.queued = false
    local questID, source = self:Resolve()
    if questID ~= self.questID or source ~= self.source then
        self.questID, self.source = questID, source
        ns.Fire(ns.Events.FOCUS_CHANGED, questID, source)
    end
end

-- Coalesces bursts of game events into one refresh.
function Focus:QueueRefresh()
    if self.queued or not ns.ready then return end
    self.queued = true
    C_Timer.After(0.05, function() Focus:Refresh() end)
end

function Focus:RegisterBuiltInSources()
    self:RegisterSource("selection", function()
        if ns.Quest.IsLogVisible() then return ns.Quest.Selected() end
    end)
    self:RegisterSource("watch", function()
        return ns.Quest.SuperTracked() or ns.Quest.Watched()[1]
    end)
    self:RegisterSource("recent", function()
        for _, entry in ipairs(ns.History:Recent("active")) do
            if not entry.fromLog and ns.Quest.IsActive(entry.id) then return entry.id end
        end
    end)
end
