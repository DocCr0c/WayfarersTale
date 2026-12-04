-- Polestar integration through its versioned public APIs (docs/API.md and
-- "Nav API" in Polestar's ARCHITECTURE.md): the quest of the target its arrow
-- shows (Polestar.Nav.API.Target, version 1, minor 1) and its STEP_CHANGED and
-- GUIDE_CHANGED messages (Polestar.API version 1). Runtime only, read only.
local _, ns = ...
local function nav()
    local api = type(Polestar) == "table" and type(Polestar.Nav) == "table" and Polestar.Nav.API
    if type(api) == "table" and api.version == 1 and (tonumber(api.minor) or 0) >= 1
        and type(api.Target) == "function" then
        return api
    end
end

local function refresh() ns.Focus:QueueRefresh() end

ns.Adapters:Register("polestar", {
    addon = "Polestar",
    Enable = function()
        local api = type(Polestar) == "table" and Polestar.API
        assert(type(api) == "table" and api.version == 1 and type(Polestar.On) == "function",
            "Polestar.API version 1 missing")
        assert(nav(), "Polestar.Nav.API version 1.1 missing")
        Polestar.On("STEP_CHANGED", refresh)
        Polestar.On("GUIDE_CHANGED", refresh)
        ns.Focus:RegisterSource("polestar", function()
            local navAPI = nav()
            local target = navAPI and ns.Call(navAPI.Target)
            return type(target) == "table" and target.quest or nil
        end)
    end,
    Check = function()
        return nav() ~= nil, "Polestar.Nav.API version 1.1 missing"
    end,
})
