-- In-game self-test (/wft selftest): checks what only the real client can
-- show. Prints a short report and keeps the last result in the saved data.
local _, ns = ...
local SelfTest = {}
ns.SelfTest = SelfTest

local checks = {
    { "libraries", function()
        return LibStub ~= nil and LibStub("CallbackHandler-1.0", true) ~= nil, "LibStub/CallbackHandler"
    end },
    { "game API", function()
        local missing = {}
        local log = C_QuestLog or {}
        for _, name in ipairs({ "GetLogIndexForQuestID", "GetNumQuestLogEntries", "GetInfo", "GetTitleForQuestID",
            "GetNumQuestWatches", "GetQuestIDForQuestWatchIndex" }) do
            if type(log[name]) ~= "function" then missing[#missing + 1] = "C_QuestLog." .. name end
        end
        if type(C_Timer) ~= "table" or type(C_Timer.After) ~= "function" then
            missing[#missing + 1] = "C_Timer.After"
        end
        if type(securecallfunction) ~= "function" then missing[#missing + 1] = "securecallfunction" end
        return #missing == 0, table.concat(missing, ", ")
    end },
    { "event bus", function()
        local received, owner = false, {}
        ns.RegisterCallback(owner, "WT_SELFTEST", function() received = true end)
        ns.Fire("WT_SELFTEST")
        ns.UnregisterCallback(owner, "WT_SELFTEST")
        return received, "callback not received"
    end },
    { "saved data", function()
        return type(WayfarersTaleCharDB) == "table" and WayfarersTaleCharDB.history == ns.History.entries,
            "WayfarersTaleCharDB"
    end },
    { "quest log", function()
        local active = ns.Quest.Active()
        for _, questID in ipairs(active) do
            if not ns.Quest.IsActive(questID) then return false, "quest " .. questID .. " not found by ID" end
        end
        return true, #active .. " quests"
    end },
    { "focus sources", function()
        local broken = {}
        for _, source in ipairs(ns.Focus.sources) do
            if not pcall(source.get) then broken[#broken + 1] = source.name end
        end
        local ok = pcall(ns.Focus.Resolve, ns.Focus)
        if not ok then broken[#broken + 1] = "resolver" end
        return #broken == 0, table.concat(broken, ", ")
    end },
    { "group quests", function()
        local missing = {}
        for _, name in ipairs({ "IsInRaid", "GetNumSubgroupMembers", "GetNumGroupMembers", "UnitName",
            "UnitIsUnit" }) do
            if type(_G[name]) ~= "function" then missing[#missing + 1] = name end
        end
        if not ns.Companions.CanTell() then
            missing[#missing + 1] = "C_QuestLog.IsUnitOnQuest (journal falls back to group members close by)"
        end
        return #missing == 0, table.concat(missing, ", ")
    end },
    { "story data", function()
        local ok, record = pcall(ns.Data.Quest, ns.Data, 2147483647)
        if not ok or record ~= nil then return false, "lookup failed" end
        for locale, pack in pairs(ns.Data.packs) do
            for questID, quest in pairs(pack.quests) do
                local reason = ns.Data.ValidateQuest(quest)
                if reason then return false, locale .. " #" .. tostring(questID) .. ": " .. reason end
            end
        end
        return true
    end },
    { "reading window", function()
        return ns.Window:Ensure()
    end },
    { "integrations", function()
        local broken = ns.Adapters:Check()
        return #broken == 0, table.concat(broken, "; ")
    end },
}

function SelfTest:Run()
    local passed, failures = 0, {}
    for _, check in ipairs(checks) do
        local ok, result, detail = pcall(check[2])
        if ok and result then
            passed = passed + 1
        else
            failures[#failures + 1] = { name = check[1], detail = tostring(ok and detail or result) }
        end
    end
    local report = { at = time(), version = ns.version, passed = passed, total = #checks, failures = failures }
    WayfarersTaleCharDB.lastSelfTest = report
    return report
end

function SelfTest:Print()
    local report = self:Run()
    ns.Print(ns.L("SELFTEST_RESULT"), report.passed, report.total)
    for _, failure in ipairs(report.failures) do
        ns.Print(ns.L("SELFTEST_FAIL"), failure.name, failure.detail)
    end
    if #report.failures == 0 then ns.Print(ns.L("SELFTEST_OK")) end
    ns.Print(ns.Adapters:Summary())
    return report
end
