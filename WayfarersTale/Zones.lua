-- Zone introductions: a parchment note with a short text about a zone, shown once per character when
-- they first enter it (subzone first, so the Valley of Trials comes before Durotar). Never during
-- combat or a flight: it waits until they are over. /wft zone shows it again. Not tested in game.
local _, ns = ...
local Zones = {}
ns.Zones = Zones

local DELAY = 5        -- seconds after entering, so the client's own zone banner has faded
local LINGER = 45      -- seconds before the note closes by itself (not while the mouse is over it)
local WIDTH, PAD = 360, 22

local L = ns.L
local Ink = ns.Window.Ink

function Zones:Init(seen, settings)
    self.seen, self.settings = seen, settings
    if type(settings.zoneIntro) ~= "boolean" then settings.zoneIntro = true end
end

-- The subzone or zone the player stands in that has an introduction, subzone first.
local function current()
    for _, name in ipairs({ ns.Call(GetSubZoneText), ns.Quest.Zone() }) do
        local intro = ns.Data:GetZoneIntro(name)
        if intro then return name, intro end
    end
end

function Zones:Build()
    local note = CreateFrame("Frame", nil, UIParent)
    note:Hide()
    note:SetWidth(WIDTH)
    note:SetPoint("TOP", UIParent, "TOP", 0, -150)
    note:SetFrameStrata("MEDIUM")
    note:EnableMouse(true)
    note:SetScript("OnMouseUp", function() note:Hide() end)
    local background = note:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    if not background:SetTexture(Ink.MEDIA .. "Parchment") then background:SetColorTexture(unpack(Ink.PARCHMENT)) end
    note.title = Ink.label(note, Ink.font("QuestTitleFont", "GameFontNormalLarge"), Ink.INK)
    note.title:SetJustifyH("CENTER")
    note.title:SetPoint("TOP", note, "TOP", 0, -PAD)
    note.body = Ink.label(note, Ink.font("QuestFont", "GameFontHighlight"), Ink.INK)
    note.body:SetWidth(WIDTH - 2 * PAD)
    note.body:SetPoint("TOP", note.title, "BOTTOM", 0, -12)
    local close = CreateFrame("Button", nil, note, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", note, "TOPRIGHT", -4, -4)
    close:SetScript("OnClick", function() note:Hide() end)
    self.note = note
end

-- Shows the note; returns false if it cannot be built on this client.
function Zones:Show(name, intro)
    if not self.note and not pcall(self.Build, self) then return false end
    local note = self.note
    note.title:SetText(name)
    note.body:SetText(intro)
    note:SetHeight(note.body:GetStringHeight() + 3 * PAD + 24)
    note:Show()
    local token = {}
    note.token = token
    local function linger()
        if note.token ~= token or not note:IsShown() then return end
        if note:IsMouseOver() then C_Timer.After(10, linger) else note:Hide() end
    end
    C_Timer.After(LINGER, linger)
    return true
end

-- On every zone change: after a short delay, the first unseen introduction where the player is.
function Zones:Check(now)
    if not self.settings or not self.settings.zoneIntro then return end
    if not now then return C_Timer.After(DELAY, function() Zones:Check(true) end) end
    if self.note and self.note:IsShown() then return end
    if ns.Call(InCombatLockdown) or ns.Call(UnitOnTaxi, "player") then return end -- asked again afterwards
    local name, intro = current()
    if name and not self.seen[name] and self:Show(name, intro) then
        self.seen[name] = time()
        ns.Fire(ns.Events.ZONE_SEEN, name)
    end
end

-- /wft zone: the introduction of the zone the player is in, seen or not.
function Zones:ShowCurrent()
    local name, intro = current()
    if not name then return ns.Print(L("ZONE_NONE")) end
    if not self:Show(name, intro) then ns.Print(L("WINDOW_BROKEN"), "zone note") end
end

local frame = CreateFrame("Frame")
local handlers = {
    PLAYER_ENTERING_WORLD = function() Zones:Check() end,
    ZONE_CHANGED_NEW_AREA = function() Zones:Check() end,
    ZONE_CHANGED = function() Zones:Check() end,
    PLAYER_REGEN_ENABLED = function() Zones:Check(true) end,
    PLAYER_REGEN_DISABLED = function() if Zones.note then Zones.note:Hide() end end,
}
frame:SetScript("OnEvent", function(_, event)
    if ns.ready then handlers[event]() end
end)
for event in pairs(handlers) do frame:RegisterEvent(event) end
ns.RegisterCallback(Zones, ns.Events.TAXI_ENDED, function() Zones:Check() end)
