-- The achievements tab of the reading window and the banner shown when one is earned.
-- Locked badges are drawn desaturated and faded. Not tested in game.
local _, ns = ...
local Window = ns.Window
local Achievements = ns.Achievements
local L = ns.L
local Ink = Window.Ink
local INK, FADED, EDGE = Ink.INK, Ink.FADED, Ink.EDGE

local ICON = 40
local TEXT_X = ICON + 8
local BANNER_ICON, BANNER_WIDTH, BANNER_TIME = 64, 330, 10
-- Tier colours of the labels (ink tones, readable on parchment).
local TIER_COLORS = { { 0.42, 0.32, 0.21 }, { 0.48, 0.35, 0.08 }, { 0.42, 0.16, 0.54 }, { 0.64, 0.20, 0.11 } }

local function stamp(record)
    if not record then return nil end
    if record.retro then return L("ACH_RETRO"):format(date(L("ACH_RETRO_SINCE"), record.at)) end
    return L("ACH_AT"):format(date(L("ACH_DATE"), record.at))
end
ns.AchievementStamp = stamp

-- Draws a badge into a texture: in colour when earned, else desaturated and faded.
local function badge(texture, achievement, earned)
    if not texture:SetTexture(Achievements.Texture(achievement)) then texture:SetColorTexture(0.55, 0.12, 0.08, 1) end
    if texture.SetDesaturated then texture:SetDesaturated(not earned) end
    texture:SetAlpha(earned and 1 or 0.45)
end
ns.AchievementBadge = badge

function Window:BuildAchievements(page)
    self.achSummary = Ink.label(page, Ink.font("QuestFontNormalSmall", "GameFontNormalSmall"), FADED)
    self.achSummary:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -4)
    -- Cycles through the players who shared their achievements, then back to none.
    self.compareButton = self.InkButton(page, "", 120, function() Window:NextCompare() end)
    self.Outline(self.compareButton)
    self.compareButton:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, 0)
    self.achSummary:SetPoint("RIGHT", self.compareButton, "LEFT", -6, 0)
    self.achChild, self.achBar = self.ScrollArea(page, self.compareButton)
    self.achChild:GetParent():SetPoint("TOPLEFT", page, "TOPLEFT", 0, -32)
    self.achRows, self.achHeadings = {}, {}
    ns.RegisterCallback(self, ns.Events.ACHIEVEMENTS_CHANGED, "Update")
end

function Window:AchievementRow(position)
    local row = self.achRows[position]
    if row then return row end
    local width = self.TEXT_WIDTH
    row = CreateFrame("Frame", nil, self.achChild)
    row:SetWidth(width)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ICON, ICON)
    row.icon:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    row.name = Ink.label(row, Ink.font("QuestFont", "GameFontHighlight"), INK)
    row.name:SetPoint("TOPLEFT", row, "TOPLEFT", TEXT_X, -1)
    row.name:SetWidth(width - TEXT_X)
    row.tier = Ink.label(row, "GameFontHighlightSmall", FADED)
    row.tier:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -1)
    row.text = Ink.label(row, Ink.font("QuestFontNormalSmall", "GameFontNormalSmall"), FADED)
    row.text:SetPoint("TOPLEFT", row.tier, "BOTTOMLEFT", 0, -2)
    row.text:SetWidth(width - TEXT_X)
    row.state = Ink.label(row, Ink.font("QuestFontNormalSmall", "GameFontNormalSmall"), INK)
    row.state:SetPoint("TOPLEFT", row.text, "BOTTOMLEFT", 0, -2)
    row.state:SetWidth(width - TEXT_X)
    row.other = Ink.label(row, Ink.font("QuestFontNormalSmall", "GameFontNormalSmall"), FADED)
    row.other:SetPoint("TOPLEFT", row.state, "BOTTOMLEFT", 0, -1)
    row.other:SetWidth(width - TEXT_X)
    self.achRows[position] = row
    return row
end

function Window:AchievementHeading(position)
    local heading = self.achHeadings[position]
    if not heading then
        heading = Ink.label(self.achChild, Ink.font("QuestTitleFont", "GameFontNormalLarge"), INK)
        heading:SetWidth(self.TEXT_WIDTH)
        self.achHeadings[position] = heading
    end
    return heading
end

-- Shows another player's shared achievements under ours (name as stored by Share), or none.
function Window:Compare(name)
    local entry = name and ns.Achievements.db and ns.Achievements.db.friends[name]
    self.compare = entry and { name = name, list = entry.list } or nil
    self:Open("achievements")
end

function Window:NextCompare()
    local friends = ns.Achievements.db and ns.Achievements.db.friends or {}
    local names = {}
    for name in pairs(friends) do names[#names + 1] = name end
    table.sort(names)
    local current, nextName = self.compare and self.compare.name, names[1]
    for position, name in ipairs(names) do
        if name == current then nextName = names[position + 1] end
    end
    self:Compare(nextName)
end

-- The list, category by category. compare (optional): another player's shared achievements
-- ({ name =, list = { [id] = { at, retro } } }), shown under each of ours.
function Window:UpdateAchievements()
    local facts = Achievements.facts or Achievements:Facts()
    local earnedCount, total = Achievements:Count()
    local compare = self.compare
    local summary = L("ACH_COUNT"):format(earnedCount, total)
    self.achSummary:SetText(summary)
    local anyone = next(Achievements.db and Achievements.db.friends or {}) ~= nil
    self.compareButton:SetShown(anyone)
    self.compareButton:SetText(compare and L("ACH_COMPARE"):format(compare.name) or L("ACH_COMPARE_NONE"))
    local y, rows, headings = 0, 0, 0
    local function place(region, height, gap)
        region:ClearAllPoints()
        region:SetPoint("TOPLEFT", self.achChild, "TOPLEFT", 0, -y)
        region:Show()
        y = y + height + gap
    end
    for _, category in ipairs(Achievements.CATEGORIES) do
        local first = true
        for _, achievement in ipairs(Achievements.list) do
            if achievement.cat == category and Achievements:Visible(achievement, facts) then
                if first then
                    headings = headings + 1
                    local heading = self:AchievementHeading(headings)
                    heading:SetText(L("CAT_" .. category))
                    if headings > 1 then y = y + 8 end
                    place(heading, heading:GetStringHeight(), 6)
                    first = false
                end
                rows = rows + 1
                local row = self:AchievementRow(rows)
                local record = Achievements:Get(achievement.id)
                badge(row.icon, achievement, record ~= nil)
                row.name:SetText(L("ACH_" .. achievement.id))
                local color = TIER_COLORS[achievement.tier]
                row.tier:SetText(L("TIER_" .. achievement.tier))
                row.tier:SetTextColor(color[1], color[2], color[3])
                row.text:SetText(L("ACHD_" .. achievement.id))
                if record then
                    row.state:SetText(stamp(record))
                else
                    local current, target = Achievements:Progress(achievement, facts)
                    row.state:SetText(L("ACH_PROGRESS"):format(math.min(current, target), target))
                end
                local height = 1 + row.name:GetStringHeight() + 1 + row.tier:GetStringHeight() + 2
                    + row.text:GetStringHeight() + 2 + row.state:GetStringHeight()
                if compare then
                    local theirs = compare.list[achievement.id]
                    row.other:SetText(compare.name .. ": " .. (theirs and stamp(theirs) or L("ACH_NOT_YET")))
                    row.other:Show()
                    height = height + 1 + row.other:GetStringHeight()
                else
                    row.other:Hide()
                end
                height = math.max(ICON, height)
                row:SetHeight(height)
                place(row, height, 10)
            end
        end
    end
    for position = rows + 1, #self.achRows do self.achRows[position]:Hide() end
    for position = headings + 1, #self.achHeadings do self.achHeadings[position]:Hide() end
    self.achChild:SetHeight(math.max(1, y))
end

-- The banner: a parchment strip at the top of the screen, one achievement at a time.
local Banner = { queue = {} }
ns.AchievementBanner = Banner

function Banner:Build()
    local frame = CreateFrame("Button", nil, UIParent)
    frame:Hide()
    frame:SetSize(BANNER_WIDTH, BANNER_ICON + 24)
    frame:SetPoint("TOP", UIParent, "TOP", 0, -110)
    frame:SetFrameStrata("HIGH")
    local background = frame:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    if not background:SetTexture(Ink.MEDIA .. "Parchment") then background:SetColorTexture(unpack(Ink.PARCHMENT)) end
    frame.icon = frame:CreateTexture(nil, "ARTWORK")
    frame.icon:SetSize(BANNER_ICON, BANNER_ICON)
    frame.icon:SetPoint("LEFT", frame, "LEFT", 14, 0)
    frame.caption = Ink.label(frame, Ink.font("QuestFontNormalSmall", "GameFontNormalSmall"), FADED)
    frame.caption:SetPoint("TOPLEFT", frame.icon, "TOPRIGHT", 12, -6)
    frame.name = Ink.label(frame, Ink.font("QuestTitleFont", "GameFontNormalLarge"), INK)
    frame.name:SetPoint("TOPLEFT", frame.caption, "BOTTOMLEFT", 0, -3)
    frame.name:SetWidth(BANNER_WIDTH - BANNER_ICON - 40)
    frame.tier = Ink.label(frame, "GameFontHighlightSmall", FADED)
    frame.tier:SetPoint("TOPLEFT", frame.name, "BOTTOMLEFT", 0, -3)
    local line = frame:CreateTexture(nil, "BORDER")
    line:SetColorTexture(EDGE[1], EDGE[2], EDGE[3], 0.6)
    line:SetHeight(1)
    line:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 10, 6)
    line:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -10, 6)
    frame:SetScript("OnClick", function()
        frame:Hide()
        Window:Open("achievements", true)
    end)
    self.frame = frame
end

function Banner:Show(id)
    local achievement = Achievements.byId[id]
    if not achievement then return end
    if self.frame and self.frame:IsShown() then
        self.queue[#self.queue + 1] = id
        return
    end
    if not self.frame and not pcall(self.Build, self) then return end
    local frame = self.frame
    badge(frame.icon, achievement, true)
    frame.caption:SetText(L("ACH_EARNED"))
    frame.name:SetText(L("ACH_" .. id))
    local color = TIER_COLORS[achievement.tier]
    frame.tier:SetText(L("TIER_" .. achievement.tier))
    frame.tier:SetTextColor(color[1], color[2], color[3])
    frame:Show()
    if SOUNDKIT and SOUNDKIT.UI_EPICLOOT_TOAST then ns.Call(PlaySound, SOUNDKIT.UI_EPICLOOT_TOAST) end
    local token = {}
    frame.token = token
    C_Timer.After(BANNER_TIME, function()
        if frame.token ~= token then return end
        frame:Hide()
        local nextID = table.remove(Banner.queue, 1)
        if nextID then Banner:Show(nextID) end
    end)
end

ns.RegisterCallback(Banner, ns.Events.ACHIEVEMENT_EARNED, function(_, id) Banner:Show(id) end)
