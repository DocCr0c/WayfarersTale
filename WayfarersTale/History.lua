-- Per-character story history: one entry per quest, newest last.
-- "missed" is reserved for quests a guide skips (RestedXP, later stage).
local _, ns = ...
local History = {}
ns.History = History

local LIMIT = 1000
local STATES = { active = true, done = true, missed = true }

function History:Attach(entries)
    self.entries = entries
    self.index = {}
    for position = #entries, 1, -1 do
        local entry = entries[position]
        if type(entry) ~= "table" or not ns.ValidID(entry.id) or not STATES[entry.state] or self.index[entry.id] then
            table.remove(entries, position) -- drop broken or duplicate rows from older versions
        else
            self.index[entry.id] = entry
        end
    end
end

function History:Get(questID)
    return self.index[questID]
end

-- extra: optional { zone = "...", section = "..." }
function History:Record(questID, state, extra)
    questID = ns.ValidID(questID)
    if not questID or not STATES[state] then return nil end
    local entry = self.index[questID]
    if entry then
        for position = #self.entries, 1, -1 do
            if self.entries[position] == entry then table.remove(self.entries, position); break end
        end
    else
        entry = { id = questID }
        self.index[questID] = entry
    end
    entry.state, entry.at = state, time()
    for key, value in pairs(extra or {}) do entry[key] = value end
    self.entries[#self.entries + 1] = entry
    while #self.entries > LIMIT do
        self.index[table.remove(self.entries, 1).id] = nil
    end
    return entry
end

-- Newest entries first; optional state filter and limit.
function History:Recent(state, limit)
    local result = {}
    for position = #self.entries, 1, -1 do
        local entry = self.entries[position]
        if not state or entry.state == state then
            result[#result + 1] = entry
            if limit and #result >= limit then break end
        end
    end
    return result
end
