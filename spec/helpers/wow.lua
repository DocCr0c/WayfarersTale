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

-- Widgets: frames, buttons, font strings and textures share one method table. Layout calls are
-- recorded only where specs look at them; an unknown method fails loudly.
local widget = {}
widget.__index = widget
local function noop() end
for _, method in ipairs({ "SetFrameStrata", "SetToplevel", "SetClampedToScreen",
    "SetMovable", "EnableMouse", "RegisterForDrag", "StartMoving", "StopMovingOrSizing", "SetAllPoints",
    "SetColorTexture", "SetBackdrop", "SetBackdropBorderColor", "SetTextColor", "SetJustifyH", "SetJustifyV",
    "SetScrollChild", "SetFontObject", "SetFontString", "SetVertexColor", "SetWordWrap", "SetOrientation",
    "SetThumbTexture", "SetValueStep", "EnableMouseWheel", "SetAlpha", "SetDesaturated", "SetResizable",
    "SetResizeBounds" }) do
    widget[method] = noop
end
function widget:RegisterEvent(event)
    self.world.events[event] = self.world.events[event] or {}
    table.insert(self.world.events[event], self)
end
function widget:SetScript(kind, fn) self.scripts[kind] = fn end
function widget:GetScript(kind) return self.scripts[kind] end
function widget:HookScript(kind, fn)
    self.hooks[kind] = self.hooks[kind] or {}
    table.insert(self.hooks[kind], fn)
end
function widget:RunScript(kind, ...)
    if self.scripts[kind] then self.scripts[kind](self, ...) end
    for _, fn in ipairs(self.hooks[kind] or {}) do fn(self, ...) end
end
function widget:Show()
    if self.shown then return end
    self.shown = true
    self:RunScript("OnShow")
end
function widget:Hide()
    if not self.shown then return end
    self.shown = false
    self:RunScript("OnHide")
end
function widget:SetShown(shown) if shown then self:Show() else self:Hide() end end
function widget:IsShown() return self.shown end
function widget:IsMouseOver() return self.mouseOver == true end
function widget:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function widget:GetParent() return self.parent end
function widget:SetPoint(point, relative, relativePoint, x, y)
    self.points[#self.points + 1] = { point, relative, relativePoint, x, y }
end
function widget:ClearAllPoints() self.points = {} end
function widget:GetPoint()
    local first = self.points[1]
    if first then return first[1], first[2], first[3], first[4], first[5] end
end
function widget:SetHeight(height) self.height = height end
function widget:SetWidth(width) self.width = width end
function widget:SetSize(width, height) self.width, self.height = width, height end
function widget:GetWidth() return self.width end
function widget:GetHeight() return self.height end
-- Screen position of a shown frame (left, top), as a spec sets it.
function widget:GetLeft() return self.left end
function widget:GetTop() return self.top end
function widget:StartSizing(point) self.sizing = point end
function widget:SetText(text) self.text = text end
function widget:GetText() return self.text end
function widget:SetFont(font, size) self.font, self.fontSize = font, size end
function widget:GetFont() return self.font, self.fontSize, "" end
function widget:GetStringHeight() return 14 end
function widget:SetShadowOffset(x, y) self.shadow = { x, y } end
-- Sliders clamp their value like the client; scroll frames report a range a spec can set (scrollRange).
function widget:SetMinMaxValues(low, high) self.low, self.high = low, high end
function widget:SetValue(value)
    value = math.max(self.low or value, math.min(self.high or value, value))
    if value == self.value then return end
    self.value = value
    self:RunScript("OnValueChanged", value)
end
function widget:GetValue() return self.value or 0 end
function widget:SetVerticalScroll(offset) self.verticalScroll = offset end
function widget:GetVerticalScrollRange() return self.scrollRange or 0 end
function widget:Enable() self.enabled = true end
function widget:Disable() self.enabled = false end
function widget:IsEnabled() return self.enabled end
function widget:SetChecked(checked) self.checked = checked and true or false end
function widget:GetChecked() return self.checked end
function widget:Click()
    if self.kind == "CheckButton" then self.checked = not self.checked end
    self:RunScript("OnClick", "LeftButton")
end
function widget:CreateFontString(_, _, template)
    return setmetatable({ world = self.world, parent = self, shown = true, points = {}, scripts = {}, hooks = {},
        font = "Fonts\\FRIZQT__.TTF", fontSize = 12, kind = "FontString", template = template }, widget)
end
function widget:CreateTexture()
    return setmetatable({ world = self.world, parent = self, shown = true, points = {}, scripts = {}, hooks = {},
        kind = "Texture" }, widget)
end
-- Like the client: true when the file loaded. noMedia makes every addon texture fail.
function widget:SetTexture(path)
    self.texture = path
    return not self.world.noMedia
end

local function newFrame(world, kind, name, parent, template)
    local frame = setmetatable({ world = world, kind = kind, name = name, parent = parent, template = template,
        shown = true, enabled = true, points = {}, scripts = {}, hooks = {} }, widget)
    if world.badTemplates[template or ""] then error("unknown template " .. template) end
    world.frames[#world.frames + 1] = frame
    return frame
end

-- options: quests = { {id=, title=}, ... }, loaded = { AddonName = true },
-- packs = { AddonName = function(WayfarersTale) end }, locale, saved, apiMissing = { "Name" },
-- badTemplates = { TemplateName = true } (CreateFrame fails with it), noMedia (textures fail to load)
function M.new(options)
    options = options or {}
    local world = { events = {}, timers = {}, later = {}, printed = {}, errors = {}, now = 1000,
        quests = options.quests or {}, watched = {}, loaded = options.loaded or {}, packs = options.packs or {},
        loadCalls = {}, frames = {}, badTemplates = options.badTemplates or {},
        noMedia = options.noMedia }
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
    -- Group: world.group = { { name =, realm =, quests = { [questID] = true }, visible = }, ... }, party or raid.
    world.group = {}
    local function member(unit)
        local number = tonumber(unit:match("^party(%d+)$") or unit:match("^raid(%d+)$"))
        return number and world.group[number]
    end
    env.C_QuestLog.IsUnitOnQuest = function(unit, questID)
        local who = member(unit)
        return who ~= nil and who.quests ~= nil and who.quests[questID] == true
    end
    env.LE_PARTY_CATEGORY_HOME, env.LE_PARTY_CATEGORY_INSTANCE = 1, 2
    env.IsInRaid = function(category) return category ~= 2 and world.raid == true end
    env.GetNumGroupMembers = function() return #world.group end
    env.GetNumSubgroupMembers = function() return #world.group end
    env.UnitName = function(unit)
        local who = member(unit)
        if who then return who.name, who.realm end
        if unit == "player" then return "Me" end
    end
    env.UnitIsUnit = function(a, b) return a == b or b == "player" and (member(a) or {}).me == true end
    env.UnitIsVisible = function(unit) local who = member(unit); return who ~= nil and who.visible == true end
    env.UNKNOWNOBJECT = "Unknown"
    -- Addon messages sent: world.sent = { { prefix, message, channel, target }, ... }; friends, guild.
    world.sent = {}
    env.C_ChatInfo = {
        RegisterAddonMessagePrefix = function() return true end,
        SendAddonMessage = function(prefix, message, channel, target)
            table.insert(world.sent, { prefix, message, channel, target })
        end,
    }
    world.friends = options.friends or {}
    env.C_FriendList = {
        GetNumFriends = function() return #world.friends end,
        GetFriendInfoByIndex = function(position) return world.friends[position] end,
    }
    env.IsInGuild = function() return world.guild == true end
    env.IsInGroup = function(category)
        if category == 2 then return world.instanceGroup == true end
        return #world.group > 0
    end
    env.Ambiguate = function(name) return (name:match("^[^%-]+")) end
    env.UnitIsPlayer = function(unit) return unit ~= nil end
    -- The player: options.race/class (IDs), options.faction; world.completed = { [questID] = true }.
    world.completed = options.completed or {}
    env.C_QuestLog.IsQuestFlaggedCompleted = function(questID) return world.completed[questID] or nil end
    env.UnitRace = function() return "Orc", "Orc", options.race or 2 end
    env.UnitClass = function() return "Shaman", "SHAMAN", options.class or 7 end
    env.UnitFactionGroup = function() return options.faction or "Horde", options.faction or "Horde" end
    env.C_SuperTrack = { GetSuperTrackedQuestID = function() return world.superTracked or 0 end }
    -- Short timers run when an event is done (world.flush); long ones only on world.wait().
    env.C_Timer = { After = function(delay, fn)
        table.insert(delay < 10 and world.timers or world.later, fn)
    end }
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
    env.CreateFrame = function(kind, name, parent, template) return newFrame(world, kind, name, parent, template) end
    env.UIParent = newFrame(world, "Frame", "UIParent")
    env.WorldMapFrame = newFrame(world, "Frame", "WorldMapFrame", env.UIParent)
    env.QuestMapFrame = newFrame(world, "Frame", "QuestMapFrame", env.WorldMapFrame)
    env.QuestMapFrame.shown = false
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
    env.GetSubZoneText = function() return world.subzone or "" end
    env.InCombatLockdown = function() return world.inCombat == true end
    env.UnitOnTaxi = function() return world.onTaxi == true end
    env.date = function(format, at) return os.date("!" .. format, at) end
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
    function world.wait()
        local due = world.later
        world.later = {}
        for _, fn in ipairs(due) do fn() end
        world.flush()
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
