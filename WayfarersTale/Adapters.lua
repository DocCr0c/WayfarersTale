-- Optional integrations with other addons. Each adapter is enabled only when
-- its addon is loaded; an error disables just that adapter.
local _, ns = ...
local Adapters = { list = {} }
ns.Adapters = Adapters

-- definition = { addon = "FolderName", Enable = function(definition) end }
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

function Adapters:Status()
    local result = {}
    for _, adapter in ipairs(self.list) do
        result[#result + 1] = { name = adapter.name, state = adapter.state, err = adapter.err }
    end
    return result
end
