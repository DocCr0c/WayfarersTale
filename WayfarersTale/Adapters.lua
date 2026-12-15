-- Optional integrations with other addons. Each adapter is enabled only when
-- its addon is loaded; an error disables just that adapter.
local _, ns = ...
local Adapters = { list = {} }
ns.Adapters = Adapters

-- definition = { addon = "FolderName", Enable = function(definition) end,
--                Check = optional function() -> ok, detail (for /wft selftest) }
function Adapters:Register(name, definition)
    assert(type(definition) == "table" and type(definition.addon) == "string" and type(definition.Enable) == "function",
        "adapter needs addon and Enable")
    definition.name, definition.state = name, "missing"
    self.list[#self.list + 1] = definition
    if ns.ready then self:TryEnable() end
end

function Adapters:TryEnable()
    for _, adapter in ipairs(self.list) do
        if adapter.state == "missing" and ns.IsAddOnLoaded(adapter.addon) then
            local ok, err = pcall(adapter.Enable, adapter)
            adapter.state, adapter.err = ok and "active" or "error", not ok and tostring(err) or nil
            if not ok then ns.Focus:UnregisterSource(adapter.name) end
        end
    end
end

-- Runs the optional Check of every active adapter: does the foreign API still
-- look the way the adapter expects?
function Adapters:Check()
    local broken = {}
    for _, adapter in ipairs(self.list) do
        local reason = adapter.state == "error" and adapter.err
        if adapter.state == "active" and adapter.Check then
            local ran, ok, detail = pcall(adapter.Check)
            if not (ran and ok) then reason = tostring(ran and detail or ok) end
        end
        if reason then broken[#broken + 1] = adapter.name .. ": " .. reason end
    end
    return broken
end

function Adapters:Status()
    local result = {}
    for _, adapter in ipairs(self.list) do
        result[#result + 1] = { name = adapter.name, state = adapter.state, err = adapter.err }
    end
    return result
end

-- One line for /wft and /wft selftest, e.g. "RestedXP aktiv, Questie nicht installiert".
function Adapters:Summary()
    local parts = {}
    for _, adapter in ipairs(self.list) do
        parts[#parts + 1] = ns.L("SOURCE_" .. adapter.name) .. " " .. ns.L("ADAPTER_" .. adapter.state)
    end
    return ns.L("ADAPTERS"):format(#parts > 0 and table.concat(parts, ", ") or ns.L("ADAPTERS_NONE"))
end
