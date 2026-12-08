-- Reading window: the story of the focus quest (beside the quest log), the history and the settings.
-- Built on first use. If the client lacks something it needs, only the window is off and
-- /wt selftest names the reason; the core keeps working. Not tested in game.
local _, ns = ...
local Window = { tab = "story" }
ns.Window = Window

local WIDTH, HEIGHT, PAD = 340, 450, 24
local SIZES = { 12, 14, 16 }                    -- story text size: small, normal, large
local MEDIA = "Interface\\AddOns\\WayfarersTale\\Media\\"   -- own textures, drawn by tools/make_media.py
local PARCHMENT = { 0.92, 0.85, 0.69, 0.97 }    -- plain fill if the parchment texture cannot be loaded
local EDGE = { 0.45, 0.31, 0.15 }
local INK = { 0.25, 0.16, 0.07 }
local FADED = { 0.47, 0.36, 0.22 }
local HISTORY_LIMIT = 100                        -- rows in the history list
local ROW_HEIGHT = 18
local WHEEL_STEP = 3 * ROW_HEIGHT                -- scroll distance per mouse wheel notch
local TABS = { "story", "history", "settings" }

local L = ns.L

-- The client's book fonts where it has them, else its standard fonts.
local function fontObject(preferred, fallback)
    return _G[preferred] and preferred or fallback
end

local function label(parent, font, color)
    local text = parent:CreateFontString(nil, "OVERLAY", font)
    text:SetTextColor(color[1], color[2], color[3])
    text:SetShadowOffset(0, 0) -- ink needs no shadow; the GameFont templates would smear it on parchment
    text:SetJustifyH("LEFT")
    return text
end

-- A button written in ink on the parchment: faint wash on hover, underline when marked.
local function inkButton(parent, text, width, onClick)
    local widget = CreateFrame("Button", nil, parent)
    widget:SetSize(width, 22)
    widget.label = label(widget, fontObject("QuestFontNormalSmall", "GameFontNormal"), INK)
    widget.label:SetJustifyH("CENTER")
    widget.label:SetAllPoints()
    widget:SetFontString(widget.label)
    widget:SetText(text)
    local wash = widget:CreateTexture(nil, "HIGHLIGHT")
    wash:SetAllPoints()
    wash:SetColorTexture(EDGE[1], EDGE[2], EDGE[3], 0.12)
    widget.underline = widget:CreateTexture(nil, "ARTWORK")
    widget.underline:SetColorTexture(EDGE[1], EDGE[2], EDGE[3], 0.9)
    widget.underline:SetHeight(2)
    widget.underline:SetPoint("BOTTOMLEFT", widget, "BOTTOMLEFT", 10, 0)
    widget.underline:SetPoint("BOTTOMRIGHT", widget, "BOTTOMRIGHT", -10, 0)
    widget.underline:Hide()
    widget:SetScript("OnClick", onClick)
    return widget
end

-- A thin ink border and a faint wash, so a button on the parchment reads as one.
local function outline(widget)
    local fill = widget:CreateTexture(nil, "BACKGROUND")
    fill:SetAllPoints()
    fill:SetColorTexture(EDGE[1], EDGE[2], EDGE[3], 0.08)
    for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT", true }, { "BOTTOMLEFT", "BOTTOMRIGHT", true },
        { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local line = widget:CreateTexture(nil, "BORDER")
        line:SetColorTexture(EDGE[1], EDGE[2], EDGE[3], 0.6)
        line:SetPoint(side[1])
        line:SetPoint(side[2])
        if side[3] then line:SetHeight(1) else line:SetWidth(1) end
    end
    widget.outlined = true
end

local function markButton(widget, marked)
    widget.underline:SetShown(marked)
    local color = marked and INK or FADED
    widget.label:SetTextColor(color[1], color[2], color[3])
    if marked then widget:Disable() else widget:Enable() end
end

-- A vertical scroll area filling the page (below a region, if given), with a slim ink scroll bar
-- that only shows when there is something to scroll. Returns the scroll child and the bar.
local function scrollArea(page, below)
    local scroll = CreateFrame("ScrollFrame", nil, page)
    if below then
        scroll:SetPoint("TOPLEFT", below, "BOTTOMLEFT", 0, -10)
    else
        scroll:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
    end
    scroll:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -24, 0)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(WIDTH - 2 * PAD - 26, 1)
    scroll:SetScrollChild(child)

    local bar = CreateFrame("Slider", nil, scroll)
    bar:SetOrientation("VERTICAL")
    bar:EnableMouse(true)
    bar:SetWidth(10)
    bar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 8, 0)
    bar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 8, 0)
    local track = bar:CreateTexture(nil, "BACKGROUND")
    track:SetWidth(2)
    track:SetPoint("TOP")
    track:SetPoint("BOTTOM")
    track:SetColorTexture(EDGE[1], EDGE[2], EDGE[3], 0.3)
    local thumb = bar:CreateTexture(nil, "OVERLAY")
    thumb:SetSize(6, 36)
    thumb:SetColorTexture(EDGE[1], EDGE[2], EDGE[3], 0.8)
    bar:SetThumbTexture(thumb)
    bar:SetValueStep(1)
    bar:SetMinMaxValues(0, 0)
    bar:SetValue(0)
    bar:Hide()
    bar:SetScript("OnValueChanged", function(_, value) scroll:SetVerticalScroll(value) end)

    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta) bar:SetValue(bar:GetValue() - delta * WHEEL_STEP) end)
    scroll:SetScript("OnScrollRangeChanged", function()
        local range = math.max(0, scroll:GetVerticalScrollRange() or 0)
        bar:SetMinMaxValues(0, range)
        bar:SetShown(range > 0)
        if bar:GetValue() > range then bar:SetValue(range) end
    end)
    return child, bar
end

-- The frame the quest log lives in (the world map on retail-style clients).
local function outerFrame(frame)
    for _ = 1, 10 do
        local parent = ns.Call(frame.GetParent, frame)
        if not parent or parent == UIParent then break end
        frame = parent
    end
    return frame
end

local function questTitle(questID)
    local title = ns.Quest.Title(questID)
    local entry = ns.History:Get(questID)
    if title == "#" .. questID and entry and entry.title then return entry.title end
    return title
end

function Window:Init(settings)
    self.settings = settings
    if type(settings.attach) ~= "boolean" then settings.attach = true end
    if not SIZES[settings.size] then settings.size = 2 end
    ns.RegisterCallback(self, ns.Events.FOCUS_CHANGED, "OnFocusChanged")
    ns.RegisterCallback(self, ns.Events.DATA_LOADED, "Update")
    ns.RegisterCallback(self, ns.Events.QUEST_ACCEPTED, "Update")
    ns.RegisterCallback(self, ns.Events.QUEST_TURNED_IN, "Update")
end

function Window:BuildStory(page)
    self.heading = label(page, fontObject("QuestTitleFont", "GameFontNormalLarge"), INK)
    self.heading:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
    self.heading:SetWidth(WIDTH - 2 * PAD)
    self.zone = label(page, fontObject("QuestFontNormalSmall", "GameFontNormalSmall"), FADED)
    self.zone:SetPoint("TOPLEFT", self.heading, "BOTTOMLEFT", 0, -4)
    self.storyChild, self.storyBar = scrollArea(page, self.zone)
    self.body = label(self.storyChild, fontObject("QuestFont", "GameFontHighlight"), INK)
    self.body:SetJustifyV("TOP")
    self.body:SetPoint("TOPLEFT", self.storyChild, "TOPLEFT", 0, 0)
    self.body:SetWidth(WIDTH - 2 * PAD - 26)
end

function Window:BuildHistory(page)
    self.historyChild, self.historyBar = scrollArea(page)
    self.historyEmpty = label(page, "GameFontHighlight", FADED)
    self.historyEmpty:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
    self.historyEmpty:SetText(L("HISTORY_EMPTY"))
    self.rows = {}
end

function Window:BuildSettings(page)
    local settings = self.settings
    self.attachCheck = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
    self.attachCheck:SetSize(26, 26)
    self.attachCheck:SetPoint("TOPLEFT", page, "TOPLEFT", -4, 0)
    self.attachCheck:SetScript("OnClick", function(check)
        settings.attach = check:GetChecked() and true or false
        Window:Place()
    end)
    self.attachText = label(page, "GameFontHighlight", INK)
    self.attachText:SetPoint("LEFT", self.attachCheck, "RIGHT", 2, 0)
    self.attachText:SetText(L("OPT_ATTACH"))

    self.sizeButton = inkButton(page, "", 180, function()
        settings.size = settings.size % #SIZES + 1
        Window:Update()
    end)
    outline(self.sizeButton)
    self.sizeButton:SetPoint("TOPLEFT", self.attachCheck, "BOTTOMLEFT", 4, -12)

    local hint = label(page, "GameFontHighlightSmall", FADED)
    hint:SetPoint("TOPLEFT", self.sizeButton, "BOTTOMLEFT", 0, -16)
    hint:SetWidth(WIDTH - 2 * PAD)
    hint:SetText(L("SETTINGS_HINT"))
end

function Window:Build()
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:Hide()
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function() if not Window.attached then frame:StartMoving() end end)
    frame:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        local point, _, relative, x, y = frame:GetPoint()
        Window.settings.point = { point, relative, x, y }
    end)

    local background = frame:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    self.parchment = background:SetTexture(MEDIA .. "Parchment") and true or false
    if not self.parchment then background:SetColorTexture(unpack(PARCHMENT)) end

    local title = label(frame, fontObject("QuestTitleFont", "GameFontNormalLarge"), INK)
    title:SetPoint("TOP", frame, "TOP", 0, -18)
    title:SetText("Wayfarer's Tale")
    local divider = frame:CreateTexture(nil, "ARTWORK")
    divider:SetSize(220, 16)
    divider:SetPoint("TOP", title, "BOTTOM", 0, -2)
    if divider:SetTexture(MEDIA .. "Divider") then
        divider:SetVertexColor(EDGE[1], EDGE[2], EDGE[3], 0.9)
    else
        divider:Hide()
    end
    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -6, -6)
    close:SetScript("OnClick", function() Window:Hide() end)

    self.frame, self.tabs, self.pages = frame, {}, {}
    local tabWidth = (WIDTH - 2 * PAD) / #TABS
    for position, name in ipairs(TABS) do
        local tab = inkButton(frame, L("TAB_" .. name), tabWidth, function() Window:Open(name, true) end)
        tab:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + (position - 1) * tabWidth, -56)
        local page = CreateFrame("Frame", nil, frame)
        page:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -90)
        page:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, PAD)
        self.tabs[name], self.pages[name] = tab, page
    end
    self:BuildStory(self.pages.story)
    self:BuildHistory(self.pages.history)
    self:BuildSettings(self.pages.settings)
end

-- Builds the window once. Returns false and the reason if the client lacks something.
function Window:Ensure()
    if self.frame then return true end
    if self.failure then return false, self.failure end
    local ok, err = pcall(self.Build, self)
    if not ok then
        self.frame, self.failure = nil, tostring(err)
        return false, self.failure
    end
    return true
end

function Window:UpdateStory()
    local questID = self.pinned or ns.Focus.questID
    local record = questID and ns.Data:Quest(questID)
    self.heading:SetText(questID and questTitle(questID) or "")
    self.zone:SetText(record and record.zone or "")
    self.body:SetText(not questID and L("FOCUS_NONE") or record and record.narrative or L("STORY_MISSING"))
    local font, _, flags = self.body:GetFont()
    if font then self.body:SetFont(font, SIZES[self.settings.size], flags) end
    self.storyChild:SetHeight(self.body:GetStringHeight() + 4)
end

function Window:UpdateHistory()
    local entries = ns.History:Recent(nil, HISTORY_LIMIT)
    self.historyEmpty:SetShown(#entries == 0)
    for position, entry in ipairs(entries) do
        local row = self.rows[position]
        if not row then
            row = CreateFrame("Button", nil, self.historyChild)
            row:SetSize(WIDTH - 2 * PAD - 26, ROW_HEIGHT)
            row:SetPoint("TOPLEFT", self.historyChild, "TOPLEFT", 0, -(position - 1) * ROW_HEIGHT)
            -- The state stands apart on the right; a title too long for the rest is cut off with "...".
            row.state = label(row, fontObject("QuestFontNormalSmall", "GameFontNormalSmall"), FADED)
            row.state:SetJustifyH("RIGHT")
            row.state:SetPoint("RIGHT", row, "RIGHT", 0, 0)
            row.text = label(row, fontObject("QuestFont", "GameFontHighlight"), INK)
            row.text:SetWordWrap(false)
            row.text:SetPoint("LEFT", row, "LEFT", 0, 0)
            row.text:SetPoint("RIGHT", row.state, "LEFT", -8, 0)
            local wash = row:CreateTexture(nil, "HIGHLIGHT")
            wash:SetAllPoints()
            wash:SetColorTexture(EDGE[1], EDGE[2], EDGE[3], 0.12)
            row:SetScript("OnClick", function() Window:ShowQuest(row.questID) end)
            self.rows[position] = row
        end
        row.questID = entry.id
        row.text:SetText(entry.title or questTitle(entry.id))
        row.state:SetText(L("STATE_" .. entry.state))
        row:Show()
    end
    for position = #entries + 1, #self.rows do self.rows[position]:Hide() end
    self.historyChild:SetHeight(math.max(1, #entries * ROW_HEIGHT))
end

function Window:Update()
    if not self.frame or not self.frame:IsShown() then return end
    for _, name in ipairs(TABS) do
        self.pages[name]:SetShown(name == self.tab)
        markButton(self.tabs[name], name == self.tab)
    end
    self.attachCheck:SetChecked(self.settings.attach)
    self.sizeButton:SetText(L("OPT_SIZE"):format(L("SIZE_" .. self.settings.size)))
    if self.tab == "story" then self:UpdateStory() elseif self.tab == "history" then self:UpdateHistory() end
end

-- Beside the quest log while it is open and the setting allows it; else where the player left it.
function Window:Place()
    local frame = self.frame
    if not frame then return end
    frame:ClearAllPoints()
    self.attached = self.settings.attach and self.questLog ~= nil and ns.Quest.IsLogVisible()
    local point = self.settings.point
    if self.attached then
        frame:SetPoint("TOPLEFT", outerFrame(self.questLog), "TOPRIGHT", 4, 0)
    elseif type(point) == "table" and type(point[1]) == "string" then
        frame:SetPoint(point[1], UIParent, point[2] or point[1], tonumber(point[3]) or 0, tonumber(point[4]) or 0)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 260, 40)
    end
end

-- tab: "story", "history" or "settings". Choosing the story tab returns to the focus quest.
function Window:Open(tab, fromTab)
    local ok, reason = self:Ensure()
    if not ok then
        ns.Print(L("WINDOW_BROKEN"), reason)
        return false
    end
    self.tab = tab or self.tab
    if fromTab and tab == "story" then self.pinned = nil end
    if not self.frame:IsShown() then
        self:Place()
        self.frame:Show()
    end
    self:Update()
    return true
end

function Window:Hide()
    if self.frame then self.frame:Hide() end
end

function Window:Toggle()
    if self.frame and self.frame:IsShown() then return self:Hide() end
    self.pinned = nil
    return self:Open("story")
end

-- A quest picked in the history; the next focus change returns to the focus quest.
function Window:ShowQuest(questID)
    self.pinned = questID
    self:Open("story")
end

function Window:OnFocusChanged()
    self.pinned = nil
    self:Update()
end

-- Called by the core's quest log hooks.
function Window:QuestLogShown(questLog)
    self.questLog = questLog
    if not (self.settings and self.settings.attach) then return end
    self.pinned = nil
    if self:Ensure() then
        self.frame:Hide() -- re-place even when it was already open on its own
        self:Open("story")
    end
end

function Window:QuestLogHidden()
    if self.attached then
        self.attached = false
        self:Hide()
    end
end
