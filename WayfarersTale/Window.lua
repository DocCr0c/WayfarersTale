-- Reading window: the story of the focus quest (beside the quest log), the history and the settings.
-- Built on first use. If the client lacks something it needs, only the window is off and
-- /wft selftest names the reason; the core keeps working. Not tested in game.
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
local HISTORY_LIMIT = 300                        -- newest history entries in the journal
local ROW_HEIGHT = 18
local WHEEL_STEP = 3 * ROW_HEIGHT                -- scroll distance per mouse wheel notch
local TEXT_WIDTH = WIDTH - 2 * PAD - 26          -- text column beside the scroll bar
local CHAPTER_GAP = 14                           -- space after an earlier chapter of a chain
local PEEK = 40                                  -- end of the previous chapter kept in view above the current one
local TABS = { "story", "history", "achievements", "settings" }

local L = ns.L

-- The look shared with other parchment frames (the zone note).
Window.Ink = { MEDIA = MEDIA, PARCHMENT = PARCHMENT, INK = INK, FADED = FADED, EDGE = EDGE }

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
Window.Ink.font, Window.Ink.label = fontObject, label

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
-- bar.pending: an offset to scroll to once the client knows the new scroll range.
local function scrollArea(page, below)
    local scroll = CreateFrame("ScrollFrame", nil, page)
    if below then
        scroll:SetPoint("TOPLEFT", below, "BOTTOMLEFT", 0, -10)
    else
        scroll:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
    end
    scroll:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -24, 0)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(TEXT_WIDTH, 1)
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
        if bar.pending then
            bar:SetValue(math.min(bar.pending, range))
            bar.pending = nil
        elseif bar:GetValue() > range then
            bar:SetValue(range)
        end
    end)
    return child, bar
end
Window.ScrollArea, Window.TEXT_WIDTH, Window.InkButton, Window.Outline = scrollArea, TEXT_WIDTH, inkButton, outline

-- The frame the quest log lives in (the world map on retail-style clients).
local function outerFrame(frame)
    for _ = 1, 10 do
        local parent = ns.Call(frame.GetParent, frame)
        if not parent or parent == UIParent then break end
        frame = parent
    end
    return frame
end

-- From the quest log while the quest is in it, else the official title from the pack or the history.
local function questTitle(questID)
    local title = ns.Quest.Title(questID)
    if title ~= "#" .. questID then return title end
    local record, entry = ns.Data:Quest(questID), ns.History:Get(questID)
    return record and record.title or entry and entry.title or title
end

-- An earlier chapter counts as read when the history or the client says it was turned in, or when
-- the client cannot tell: it came before the current quest, so the player most likely did it.
local function finished(questID)
    local entry = ns.History:Get(questID)
    return entry and entry.state == "done" or ns.Quest.IsCompleted(questID) ~= false
end

-- The quest's place in its chain: the earlier chapters the player finished ({ id, number }, oldest
-- first), its own chapter number (nil outside a chain) and whether a later chapter exists.
-- Later chapters are never read, so nothing is spoiled.
local function chapters(questID)
    local chain = ns.Data:GetChain(questID)
    local more = chain and chain.next and ns.Data:Quest(chain.next) ~= nil or false
    local before, seen = {}, { [questID] = true }
    local prev = chain and chain.prev
    while prev and not seen[prev] and ns.Data:Quest(prev) do
        seen[prev] = true
        table.insert(before, 1, prev)
        chain = ns.Data:GetChain(prev)
        prev = chain and chain.prev
    end
    local earlier = {}
    for number, id in ipairs(before) do
        if finished(id) then earlier[#earlier + 1] = { id = id, number = number } end
    end
    return earlier, (#before > 0 or more) and #before + 1 or nil, more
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
    self.zone:SetWidth(WIDTH - 2 * PAD)
    self.storyChild, self.storyBar = scrollArea(page, self.zone)
    self.chapters = {}
    self.storyDivider = self.storyChild:CreateTexture(nil, "ARTWORK")
    self.storyDivider:SetSize(180, 16)
    self.storyDivider.loaded = self.storyDivider:SetTexture(MEDIA .. "Divider") and true or false
    self.storyDivider:SetVertexColor(EDGE[1], EDGE[2], EDGE[3], 0.7)
    self.body = self:StoryText(INK)
    self.storyMore = label(self.storyChild, fontObject("QuestFontNormalSmall", "GameFontNormalSmall"), FADED)
    self.storyMore:SetText(L("CHAIN_MORE"))
end

function Window:StoryText(color)
    local text = label(self.storyChild, fontObject("QuestFont", "GameFontHighlight"), color)
    text:SetJustifyV("TOP")
    text:SetWidth(TEXT_WIDTH)
    return text
end

-- Title and text of an earlier chapter, faded, so the current chapter stands out below them.
function Window:Chapter(position)
    local chapter = self.chapters[position]
    if not chapter then
        chapter = { title = label(self.storyChild, fontObject("QuestFontNormalSmall", "GameFontNormalSmall"), FADED),
            body = self:StoryText(FADED) }
        chapter.title:SetWidth(TEXT_WIDTH)
        self.chapters[position] = chapter
    end
    return chapter
end

function Window:BuildHistory(page)
    self.historyChild, self.historyBar = scrollArea(page)
    self.historyEmpty = label(page, "GameFontHighlight", FADED)
    self.historyEmpty:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
    self.historyEmpty:SetWidth(WIDTH - 2 * PAD)
    self.historyEmpty:SetText(L("HISTORY_EMPTY"))
    self.rows, self.headings, self.withLines = {}, {}, {}
end

-- A checkbox with its label beside it; a label too long for one line wraps instead of leaving the parchment.
local function checkOption(page, text, onClick, width)
    local check = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
    check:SetSize(26, 26)
    check:SetScript("OnClick", onClick)
    check.text = label(page, "GameFontHighlight", INK)
    check.text:SetPoint("LEFT", check, "RIGHT", 2, 0)
    check.text:SetWidth((width or WIDTH - 2 * PAD) - 28)
    check.text:SetText(text)
    return check
end

-- How far a wrapped label reaches above and below its box; the rows around it keep that much more distance.
local function overhang(check)
    return math.max(0, check.text:GetStringHeight() - 26) / 2
end

function Window:BuildSettings(page)
    local settings = self.settings
    self.attachCheck = checkOption(page, L("OPT_ATTACH"), function(check)
        settings.attach = check:GetChecked() and true or false
        Window:Place()
    end)
    self.attachCheck:SetPoint("TOPLEFT", page, "TOPLEFT", -4, 0)
    self.attachText = self.attachCheck.text

    self.sizeButton = inkButton(page, "", 180, function()
        settings.size = settings.size % #SIZES + 1
        Window:Update()
    end)
    outline(self.sizeButton)
    self.sizeButton:SetPoint("TOPLEFT", self.attachCheck, "BOTTOMLEFT", 4, -12)

    self.zoneCheck = checkOption(page, L("OPT_ZONE_INTRO"), function(check)
        settings.zoneIntro = check:GetChecked() and true or false
    end)
    self.zoneCheck:SetPoint("TOPLEFT", self.sizeButton, "BOTTOMLEFT", -4, -12 - overhang(self.zoneCheck))

    self.companionCheck = checkOption(page, L("OPT_COMPANIONS"), function(check)
        settings.companions = check:GetChecked() and true or false
    end)
    self.companionCheck:SetPoint("TOPLEFT", self.zoneCheck, "BOTTOMLEFT", 0,
        -4 - overhang(self.zoneCheck) - overhang(self.companionCheck))

    -- Sharing achievements: three toggles in a row, a status line per place, and whether others may look at them
    -- when inspecting.
    local shareText = label(page, "GameFontHighlight", INK)
    shareText:SetPoint("TOPLEFT", self.companionCheck, "BOTTOMLEFT", 4, -12 - overhang(self.companionCheck))
    shareText:SetWidth(WIDTH - 2 * PAD)
    shareText:SetText(L("OPT_SHARE"))
    local column = (WIDTH - 2 * PAD) / 3
    self.shareChecks = {}
    for position, where in ipairs(ns.Share.places) do
        local check = checkOption(page, L("SHARE_" .. where), function(button)
            ns.Share:Set(where, button:GetChecked())
        end, column)
        check:SetPoint("TOPLEFT", shareText, "BOTTOMLEFT", -4 + (position - 1) * column, -4)
        self.shareChecks[where] = check
    end
    self.shareStatus = label(page, "GameFontHighlightSmall", FADED)
    self.shareStatus:SetPoint("TOPLEFT", self.shareChecks.friends, "BOTTOMLEFT", 4, -2)
    self.shareStatus:SetWidth(WIDTH - 2 * PAD)
    ns.RegisterCallback(self, ns.Events.SHARE_CHANGED, "UpdateShare")
    self.inspectCheck = checkOption(page, L("OPT_SHARE_INSPECT"), function(check)
        settings.shareOnInspect = check:GetChecked() and true or false
    end)
    self.inspectCheck:SetPoint("TOPLEFT", self.shareStatus, "BOTTOMLEFT", -4, -6 - overhang(self.inspectCheck))

    local hint = label(page, "GameFontHighlightSmall", FADED)
    hint:SetPoint("TOPLEFT", self.inspectCheck, "BOTTOMLEFT", 4, -12 - overhang(self.inspectCheck))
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
    self:BuildAchievements(self.pages.achievements)
    self:BuildSettings(self.pages.settings)
    self:BuildVoice(self.pages.story)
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

-- A chained quest reads as one story: the earlier chapters the player finished stand above the
-- current one, which is scrolled into view when the quest changes, with the end of the previous chapter
-- still showing above it.
function Window:UpdateStory()
    local questID = self.pinned or ns.Focus.questID
    local record = questID and ns.Data:Quest(questID)
    local earlier, number, more = {}, nil, false
    if record then earlier, number, more = chapters(questID) end
    self.heading:SetText(questID and questTitle(questID) or "")
    local where = record and record.zone
    if number then where = (where and where .. " · " or "") .. L("CHAPTER"):format(number) end
    self.zone:SetText(where or "")

    local size, y = SIZES[self.settings.size], 0
    local function place(region, height, gap, x)
        region:ClearAllPoints()
        region:SetPoint("TOPLEFT", self.storyChild, "TOPLEFT", x or 0, -y)
        region:Show()
        y = y + height + gap
    end
    local function write(text, value)
        text:SetText(value)
        local font, _, flags = text:GetFont()
        if font then text:SetFont(font, size, flags) end
        return text:GetStringHeight()
    end
    for position, chapter in ipairs(earlier) do
        local row = self:Chapter(position)
        row.title:SetText(L("CHAPTER"):format(chapter.number) .. " · " .. questTitle(chapter.id))
        place(row.title, row.title:GetStringHeight(), 3)
        place(row.body, write(row.body, ns.Data:GetNarrative(chapter.id)), CHAPTER_GAP)
    end
    for position = #earlier + 1, #self.chapters do
        self.chapters[position].title:Hide()
        self.chapters[position].body:Hide()
    end
    local current = 0
    if #earlier > 0 then
        current = math.max(0, y - PEEK)
        place(self.storyDivider, 16, 10, (TEXT_WIDTH - 180) / 2)
        self.storyDivider:SetShown(self.storyDivider.loaded) -- without the texture the space alone divides
    else
        self.storyDivider:Hide()
    end
    local narrative = not questID and L("FOCUS_NONE") or record and record.narrative or L("STORY_MISSING")
    place(self.body, write(self.body, narrative), 10)
    if more then place(self.storyMore, self.storyMore:GetStringHeight(), 0) else self.storyMore:Hide() end
    self.storyChild:SetHeight(y + 4)

    local layout = tostring(questID) .. ":" .. #earlier .. ":" .. size
    if layout ~= self.storyLayout then
        self.storyLayout = layout
        self.storyBar.pending = current
        self.storyBar:SetValue(current)
    end
end

-- The journal: the history as a chronicle of the journey, one chapter per zone. The zone visited last
-- comes first; inside a chapter the quests follow in the order they happened, under the zone's introduction.
local function journal(entries)
    local result, byKey = {}, {}
    for position = #entries, 1, -1 do
        local entry = entries[position]
        local record = ns.Data:Quest(entry.id)
        local name = entry.zone or record and record.zone or L("JOURNAL_ELSEWHERE")
        local key = ns.Data.ZoneKey(name)
        local chapter = byKey[key]
        if not chapter then
            chapter = { name = name, entries = {}, done = 0, first = entry.at, last = entry.at }
            byKey[key] = chapter
            result[#result + 1] = chapter
        end
        if entry.zone then chapter.name = entry.zone end -- the client's spelling wins over the name list
        chapter.entries[#chapter.entries + 1] = entry
        if entry.state == "done" then chapter.done = chapter.done + 1 end
        chapter.first = math.min(chapter.first or entry.at or 0, entry.at or 0)
        chapter.last = math.max(chapter.last or 0, entry.at or 0)
    end
    table.sort(result, function(a, b) return a.last > b.last end)
    return result
end

-- "A", "A und B", "A, B und C"
local function names(list)
    if #list < 2 then return list[1] or "" end
    return table.concat(list, ", ", 1, #list - 1) .. " " .. L("AND") .. " " .. list[#list]
end

-- Everyone who shared a quest in the chapter, the most frequent companion first.
local function chapterCompanions(entries)
    local count, result = {}, {}
    for _, entry in ipairs(entries) do
        for _, field in ipairs({ "with", "nearby" }) do
            for _, who in ipairs(type(entry[field]) == "table" and entry[field] or {}) do
                if not count[who] then result[#result + 1] = who end
                count[who] = (count[who] or 0) + 1
            end
        end
    end
    table.sort(result, function(a, b)
        if count[a] ~= count[b] then return count[a] > count[b] end
        return a < b
    end)
    return result
end

-- The chapter endings reached for the story areas of the chapter's quests, in the order they were reached.
local function chapterEndings(entries)
    local quests, areas, seen = (ns.AchievementData or {}).quests or {}, {}, {}
    for _, entry in ipairs(entries) do
        local area = quests[entry.id] and quests[entry.id][1]
        if area and not seen[area] and ns.Chapters:Reached(area) and ns.Data:GetChapterEnd(area) then
            seen[area] = true
            areas[#areas + 1] = area
        end
    end
    table.sort(areas, function(a, b) return ns.Chapters:Reached(a).at < ns.Chapters:Reached(b).at end)
    local parts = {}
    for _, area in ipairs(areas) do
        local name, text = ns.Data:GetChapterEnd(area)
        parts[#parts + 1] = L("CHAPTER_END"):format(name) .. "\n" .. text
    end
    return table.concat(parts, "\n\n")
end

local function day(at)
    return type(at) == "number" and at > 0 and date(L("JOURNAL_DATE"), at) or "?"
end

function Window:JournalRow(position)
    local row = self.rows[position]
    if row then return row end
    row = CreateFrame("Button", nil, self.historyChild)
    row:SetSize(TEXT_WIDTH, ROW_HEIGHT)
    -- The state stands apart on the right; a title too long for the rest is cut off with "...".
    row.state = label(row, fontObject("QuestFontNormalSmall", "GameFontNormalSmall"), FADED)
    row.state:SetJustifyH("RIGHT")
    row.state:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    row.text = label(row, fontObject("QuestFont", "GameFontHighlight"), INK)
    row.text:SetWordWrap(false)
    row.text:SetPoint("LEFT", row, "LEFT", 8, 0)
    row.text:SetPoint("RIGHT", row.state, "LEFT", -8, 0)
    local wash = row:CreateTexture(nil, "HIGHLIGHT")
    wash:SetAllPoints()
    wash:SetColorTexture(EDGE[1], EDGE[2], EDGE[3], 0.12)
    row:SetScript("OnClick", function() Window:ShowQuest(row.questID) end)
    self.rows[position] = row
    return row
end

function Window:JournalHeading(position)
    local heading = self.headings[position]
    if heading then return heading end
    heading = {
        title = label(self.historyChild, fontObject("QuestTitleFont", "GameFontNormalLarge"), INK),
        dates = label(self.historyChild, fontObject("QuestFontNormalSmall", "GameFontNormalSmall"), FADED),
        intro = label(self.historyChild, fontObject("QuestFontNormalSmall", "GameFontNormalSmall"), FADED),
        companions = label(self.historyChild, fontObject("QuestFontNormalSmall", "GameFontNormalSmall"), FADED),
        outro = label(self.historyChild, fontObject("QuestFontNormalSmall", "GameFontNormalSmall"), FADED),
    }
    for _, text in pairs(heading) do text:SetWidth(TEXT_WIDTH) end
    heading.intro:SetJustifyV("TOP")
    self.headings[position] = heading
    return heading
end

-- The small line under a quest that names who shared it.
function Window:WithLine(position)
    local line = self.withLines[position]
    if not line then
        line = label(self.historyChild, fontObject("QuestFontNormalSmall", "GameFontNormalSmall"), FADED)
        line:SetWidth(TEXT_WIDTH - 16)
        self.withLines[position] = line
    end
    return line
end

function Window:UpdateHistory()
    local entries = ns.History:Recent(nil, HISTORY_LIMIT)
    self.historyEmpty:SetShown(#entries == 0)
    local y, rows, lines = 0, 0, 0
    local showCompanions = self.settings.companions
    local function place(region, height, gap, indent)
        region:ClearAllPoints()
        region:SetPoint("TOPLEFT", self.historyChild, "TOPLEFT", indent or 0, -y)
        region:Show()
        y = y + height + gap
    end
    local zones = journal(entries)
    for position, chapter in ipairs(zones) do
        local heading = self:JournalHeading(position)
        if position > 1 then y = y + 12 end
        heading.title:SetText(chapter.name)
        place(heading.title, heading.title:GetStringHeight(), 2)
        local first, last = day(chapter.first), day(chapter.last)
        heading.dates:SetText((first == last and first or first .. " – " .. last) .. " · "
            .. L("JOURNAL_COUNT"):format(chapter.done, #chapter.entries))
        place(heading.dates, heading.dates:GetStringHeight(), 6)
        local intro = ns.Data:GetZoneIntro(chapter.name)
        heading.intro:SetText(intro or "")
        if intro then place(heading.intro, heading.intro:GetStringHeight(), 6) else heading.intro:Hide() end
        for _, entry in ipairs(chapter.entries) do
            rows = rows + 1
            local row = self:JournalRow(rows)
            row.questID = entry.id
            row.text:SetText(entry.title or questTitle(entry.id))
            row.state:SetText(L("STATE_" .. entry.state))
            place(row, ROW_HEIGHT, 0)
            local with = showCompanions and (type(entry.with) == "table" and entry.with
                or type(entry.nearby) == "table" and entry.nearby)
            if with and #with > 0 then
                lines = lines + 1
                local line = self:WithLine(lines)
                line:SetText(L(entry.with and "JOURNAL_WITH" or "JOURNAL_NEARBY"):format(names(with)))
                place(line, line:GetStringHeight(), 2, 16)
            end
        end
        local outro = chapterEndings(chapter.entries)
        heading.outro:SetText(outro)
        if outro ~= "" then
            y = y + 6
            place(heading.outro, heading.outro:GetStringHeight(), 6)
        else
            heading.outro:Hide()
        end
        local companions = showCompanions and chapterCompanions(chapter.entries) or {}
        if #companions > 0 then
            heading.companions:SetText(L("JOURNAL_COMPANIONS"):format(names(companions)))
            place(heading.companions, heading.companions:GetStringHeight(), 0, 0)
            y = y + 4
        else
            heading.companions:Hide()
        end
    end
    for position = rows + 1, #self.rows do self.rows[position]:Hide() end
    for position = lines + 1, #self.withLines do self.withLines[position]:Hide() end
    for position = #zones + 1, #self.headings do
        for _, text in pairs(self.headings[position]) do text:Hide() end
    end
    self.historyChild:SetHeight(math.max(1, y))
end

-- The share toggles and what happened last: one line per place switched on, then the last share received.
function Window:UpdateShare()
    if not self.shareStatus then return end
    local lines = {}
    for _, where in ipairs(ns.Share.places) do
        local on = ns.Share:IsOn(where)
        self.shareChecks[where]:SetChecked(on)
        if on then lines[#lines + 1] = ns.Share:StatusLine(where) end
    end
    lines[#lines + 1] = ns.Share:ReceivedLine()
    self.shareStatus:SetText(table.concat(lines, "\n"))
end

function Window:Update()
    if not self.frame or not self.frame:IsShown() then return end
    for _, name in ipairs(TABS) do
        self.pages[name]:SetShown(name == self.tab)
        markButton(self.tabs[name], name == self.tab)
    end
    self.attachCheck:SetChecked(self.settings.attach)
    self.zoneCheck:SetChecked(self.settings.zoneIntro)
    self.companionCheck:SetChecked(self.settings.companions)
    self.inspectCheck:SetChecked(self.settings.shareOnInspect)
    self:UpdateShare()
    self.sizeButton:SetText(L("OPT_SIZE"):format(L("SIZE_" .. self.settings.size)))
    if self.tab == "story" then
        self:UpdateStory()
    elseif self.tab == "history" then
        self:UpdateHistory()
        ns.Fire(ns.Events.JOURNAL_OPENED)
    elseif self.tab == "achievements" then
        self:UpdateAchievements()
    end
    self:UpdateVoice()
end

-- Beside the quest log while it is open and the setting allows it; else where the player left it.
function Window:Place()
    local frame = self.frame
    if not frame then return end
    frame:ClearAllPoints()
    -- The quest log frame itself counts: its details pane is often still hidden right after it opened.
    local log = self.questLog
    self.attached = self.settings.attach and log ~= nil
        and (ns.Call(log.IsVisible, log) == true or ns.Quest.IsLogVisible())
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
    self.withLog = nil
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
        self.withLog = true
    end
end

-- Closes the window when it was opened with the quest log or sits beside it.
function Window:QuestLogHidden()
    if self.attached or self.withLog then
        self.attached, self.withLog = false, nil
        self:Hide()
    end
end

-- Optional, with Spoken: a button below the story that plays the quest's own text as Spoken voices it.
-- Shown only while Spoken has a recording for the quest; the story scrolls in the space above it.
function Window:BuildVoice(page)
    self.storyScroll = self.storyChild:GetParent()
    self.voiceButton = inkButton(page, "", WIDTH - 2 * PAD, function()
        ns.Voice:Toggle(Window.pinned or ns.Focus.questID)
    end)
    outline(self.voiceButton)
    self.voiceButton:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 0, 0)
    self.voiceButton:Hide()
    ns.RegisterCallback(self, ns.Events.VOICE_CHANGED, "UpdateVoice")
end

function Window:UpdateVoice()
    if not (self.frame and self.frame:IsShown() and self.tab == "story") then return end
    local questID = self.pinned or ns.Focus.questID
    local shown = ns.Voice:Has(questID)
    self.voiceButton:SetShown(shown)
    if shown then self.voiceButton:SetText(L(ns.Voice:IsPlaying(questID) and "VOICE_STOP" or "VOICE_PLAY")) end
    self.storyScroll:SetPoint("BOTTOMRIGHT", self.pages.story, "BOTTOMRIGHT", -24, shown and 30 or 0)
end
