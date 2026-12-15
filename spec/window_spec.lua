local wow = require("spec.helpers.wow")

local function pack(quests)
    return function(api) api.RegisterDataPack("deDE", { quests = quests }) end
end

local STORIES = pack({
    [1] = { narrative = "Eber jagen im Tal.", zone = "Tal der Prüfungen" },
    [2] = { narrative = "Skorpide im Süden." },
})

local function window(options)
    options = options or {}
    options.packs = options.packs or { WayfarersTale_Data_deDE = STORIES }
    local world = wow.new(options)
    return world, world.ns.Window
end

describe("reading window", function()
    it("opens with /wft and shows the story of the focus quest", function()
        local world, Window = window({ quests = { { id = 1, title = "Eberjagd" } } })
        world.env.C_SuperTrack.GetSuperTrackedQuestID = function() return 1 end
        world.fire("SUPER_TRACKING_CHANGED")
        world.slash("")
        assert.is_true(Window.frame:IsShown())
        assert.equals("Eberjagd", Window.heading:GetText())
        assert.equals("Tal der Prüfungen", Window.zone:GetText())
        assert.equals("Eber jagen im Tal.", Window.body:GetText())
        assert.is_false(Window.tabs.story:IsEnabled())
        world.slash("")
        assert.is_false(Window.frame:IsShown())
    end)

    it("follows the focus and says when there is no story or no quest", function()
        local world, Window = window()
        world.slash("")
        assert.matches("keine Quest im Fokus", Window.body:GetText())
        world.accept(2, "Skorpide")
        assert.equals("Skorpide im Süden.", Window.body:GetText())
        world.accept(3, "Ohne Text")
        assert.equals("Ohne Text", Window.heading:GetText())
        assert.matches("noch keine Geschichte", Window.body:GetText())
    end)

    local CHAIN = pack({
        [10] = { narrative = "Erstes.", title = "Der Anfang", chain = { next = 11 } },
        [11] = { narrative = "Zweites.", zone = "Durotar", chain = { prev = 10, next = 12 } },
        [12] = { narrative = "Drittes.", chain = { prev = 11 } },
        [2] = { narrative = "Skorpide im Süden." },
    })

    it("reads a chain as one story: finished chapters above, the current one in view, nothing later", function()
        local world, Window = window({ packs = { WayfarersTale_Data_deDE = CHAIN } })
        world.accept(10, "Der Anfang")
        world.turnIn(10)
        world.accept(11, "Die Mitte")
        world.slash("")
        assert.equals("Die Mitte", Window.heading:GetText())
        assert.equals("Durotar · Kapitel 2", Window.zone:GetText())
        local first = Window.chapters[1]
        assert.equals("Kapitel 1 · Der Anfang", first.title:GetText()) -- title from the pack, quest left the log
        assert.same({ "Erstes.", true }, { first.body:GetText(), first.body:IsShown() })
        assert.is_true(Window.storyDivider:IsShown())
        assert.equals("Zweites.", Window.body:GetText())
        assert.same({ "Fortsetzung folgt …", true }, { Window.storyMore:GetText(), Window.storyMore:IsShown() })
        assert.is_nil(Window.chapters[2])

        local scroll = Window.storyBar:GetParent()
        scroll.scrollRange = 200
        scroll:RunScript("OnScrollRangeChanged")
        assert.equals(14 + 3 + 14 + 14 - 40, scroll.verticalScroll) -- current chapter in view, end of the last above

        world.turnIn(11)
        world.accept(12, "Das Ende")
        assert.equals("Kapitel 3", Window.zone:GetText())
        assert.equals("Kapitel 2 · Die Mitte", Window.chapters[2].title:GetText()) -- title from the history
        assert.equals("Drittes.", Window.body:GetText())
        assert.is_false(Window.storyMore:IsShown())

        world.accept(2, "Skorpide")
        assert.equals("", Window.zone:GetText())
        assert.is_false(Window.chapters[1].body:IsShown())
        assert.is_false(Window.storyDivider:IsShown())
        assert.equals("Skorpide im Süden.", Window.body:GetText())
    end)

    it("leaves out earlier chapters the client says were not done", function()
        local world, Window = window({ packs = { WayfarersTale_Data_deDE = CHAIN } })
        world.env.C_QuestLog.IsQuestFlaggedCompleted = function(questID) return questID ~= 10 end
        world.accept(11, "Die Mitte")
        world.slash("")
        assert.equals("Durotar · Kapitel 2", Window.zone:GetText())
        assert.is_nil(Window.chapters[1])
        assert.is_false(Window.storyDivider:IsShown())
        assert.equals("Zweites.", Window.body:GetText())
    end)

    it("lists the history and opens a story from it until the focus changes", function()
        local world, Window = window()
        world.accept(1, "Eberjagd")
        world.turnIn(1)
        world.accept(2, "Skorpide")
        world.slash("verlauf")
        assert.is_true(Window.pages.history:IsShown())
        assert.is_false(Window.pages.story:IsShown())
        assert.is_false(Window.historyEmpty:IsShown())
        assert.same({ "Eberjagd", "abgegeben" }, { Window.rows[1].text:GetText(), Window.rows[1].state:GetText() })
        assert.same({ "Skorpide", "angenommen" }, { Window.rows[2].text:GetText(), Window.rows[2].state:GetText() })
        Window.rows[1]:Click()
        assert.is_true(Window.pages.story:IsShown())
        assert.equals("Eberjagd", Window.heading:GetText())
        assert.equals("Eber jagen im Tal.", Window.body:GetText())
        Window.tabs.story:Click()
        assert.equals("Skorpide", Window.heading:GetText())
        Window.tabs.history:Click()
        Window.rows[1]:Click()
        world.accept(4, "Neu")
        assert.equals("Neu", Window.heading:GetText())
    end)

    it("reads the history as a journal with one chapter per zone, the latest zone first", function()
        local world, Window = window({ packs = { WayfarersTale_Data_deDE = function(api)
            api.RegisterDataPack("deDE", { quests = {
                [1] = { narrative = "Eins.", zone = "Tal der Prüfungen" },
                [5] = { narrative = "Fünf.", zone = "the Barrens" },
            }, zones = { ["the Barrens"] = "Weites Land." } })
        end } })
        world.zone = "Durotar"
        world.accept(1, "Eberjagd")
        world.turnIn(1)
        world.accept(2, "Skorpide")
        world.zone = "The Barrens"
        world.accept(3, "Kodos")
        world.zone = "Durotar"
        world.accept(4, "Zurück")
        world.ns.History:Record(5, "done", { title = "Ohne Ort" }) -- accepted before the addon knew the zone
        world.slash("tagebuch")
        local headings = Window.headings
        assert.equals("The Barrens", headings[1].title:GetText()) -- client spelling, merged with "the Barrens"
        assert.equals("Durotar", headings[2].title:GetText())
        assert.matches("1 von 2 abgegeben", headings[1].dates:GetText())
        assert.matches("%d%d%.%d%d%.", headings[1].dates:GetText())
        assert.equals("Weites Land.", headings[1].intro:GetText())
        assert.is_true(headings[1].intro:IsShown())
        assert.is_false(headings[2].intro:IsShown())
        local titles = {}
        for position = 1, 5 do titles[position] = Window.rows[position].text:GetText() end
        assert.same({ "Kodos", "Ohne Ort", "Eberjagd", "Skorpide", "Zurück" }, titles)
        assert.matches("%d+ von 3 abgegeben", headings[2].dates:GetText())
    end)

    it("names a chapter \"Unterwegs\" when nobody knows the zone", function()
        local world, Window = window()
        world.ns.History:Record(9, "done", { title = "Irgendwo" })
        world.slash("journal")
        assert.equals("Unterwegs", Window.headings[1].title:GetText())
        assert.equals("Irgendwo", Window.rows[1].text:GetText())
    end)

    it("shows an empty history and hides rows that are gone", function()
        local world, Window = window()
        world.slash("history")
        assert.is_true(Window.historyEmpty:IsShown())
        world.accept(1)
        Window:Update()
        assert.is_false(Window.historyEmpty:IsShown())
        assert.is_true(Window.rows[1]:IsShown())
    end)

    it("opens beside the quest log and closes with it", function()
        local world, Window = window({ quests = { { id = 1, title = "Eberjagd" } } })
        world.env.QuestMapFrame.DetailsFrame.questID = 1
        world.env.QuestMapFrame:Show()
        world.flush()
        assert.is_true(Window.frame:IsShown())
        assert.is_true(Window.attached)
        local point, anchor, relative = Window.frame:GetPoint()
        assert.same({ "TOPLEFT", world.env.WorldMapFrame, "TOPRIGHT" }, { point, anchor, relative })
        assert.equals("Eberjagd", Window.heading:GetText())
        world.env.QuestMapFrame:Hide()
        assert.is_false(Window.frame:IsShown())
    end)

    it("closes with the map, also when the quest details were never open", function()
        local world, Window = window({ quests = { { id = 1, title = "Eberjagd" } } })
        local details = world.env.CreateFrame("Frame", nil, world.env.QuestMapFrame)
        details.shown = false
        world.env.QuestMapFrame.DetailsFrame = details
        world.env.QuestMapFrame:Show()
        assert.is_true(Window.frame:IsShown())
        assert.is_true(Window.attached)
        world.env.WorldMapFrame:Hide()
        assert.is_false(Window.frame:IsShown())
    end)

    it("leaves a window opened on its own alone when the map closes", function()
        local world, Window = window()
        Window.settings.attach = false
        world.slash("")
        world.env.QuestMapFrame:Show()
        world.env.WorldMapFrame:Hide()
        assert.is_true(Window.frame:IsShown())
    end)

    it("keeps away from the quest log when the setting is off and remembers it", function()
        local saved = {}
        local world, Window = window({ saved = saved })
        world.slash("optionen")
        assert.is_true(Window.pages.settings:IsShown())
        assert.is_true(Window.attachCheck:GetChecked())
        Window.attachCheck:Click()
        assert.is_false(saved.settings.attach)
        Window:Hide()
        world.env.QuestMapFrame:Show()
        assert.is_false(Window.frame:IsShown())

        world = wow.new({ saved = saved })
        world.env.QuestMapFrame:Show()
        assert.is_nil(world.ns.Window.frame)
    end)

    it("cycles the text size and keeps a dragged position", function()
        local saved = {}
        local world, Window = window({ saved = saved, quests = { { id = 1 } } })
        world.slash("settings")
        assert.equals("Schriftgröße: normal", Window.sizeButton:GetText())
        Window.sizeButton:Click()
        assert.equals("Schriftgröße: groß", Window.sizeButton:GetText())
        Window.sizeButton:Click()
        assert.equals(1, saved.settings.size)
        Window.tabs.story:Click()
        assert.equals(12, Window.body.fontSize)

        Window.frame:ClearAllPoints()
        Window.frame:SetPoint("TOPLEFT", world.env.UIParent, "TOPLEFT", 50, -60)
        Window.frame:RunScript("OnDragStop")
        assert.same({ "TOPLEFT", "TOPLEFT", 50, -60 }, saved.settings.point)
        Window:Hide()
        world.slash("")
        assert.same({ "TOPLEFT", world.env.UIParent, "TOPLEFT", 50, -60 }, Window.frame.points[1])
    end)

    it("resizes with the grip, reflows the text and keeps the size", function()
        local saved = {}
        local world, Window = window({ saved = saved, quests = { { id = 1 } } })
        Window.settings.attach = false
        world.slash("")
        local frame = Window.frame
        assert.same({ 340, 450 }, { frame.width, frame.height })
        frame.left, frame.top = 100, 700
        Window.grip:RunScript("OnMouseDown", "LeftButton")
        assert.equals("BOTTOMRIGHT", frame.sizing)
        assert.same({ "TOPLEFT", world.env.UIParent, "BOTTOMLEFT", 100, 700 }, frame.points[1]) -- top left stays
        frame:SetSize(500, 600)
        frame:RunScript("OnSizeChanged", 500, 600)
        assert.equals(500 - 48 - 26, Window.textWidth)
        assert.equals(426, Window.storyChild.width)
        assert.equals(426, Window.body.width)
        assert.equals(452, Window.heading.width)
        assert.equals(113, Window.tabs.history.width)
        assert.equals(24 + 113, Window.tabs.history.points[1][4])
        world.slash("journal")
        world.slash("optionen")
        assert.equals(426 - 28, Window.attachText.width)
        assert.equals(426 / 3 - 28, Window.shareChecks.guild.text.width)
        assert.equals(2 * 426 / 3, Window.shareChecks.guild.points[1][4])
        Window.grip:RunScript("OnMouseUp", "LeftButton")
        assert.same({ 500, 600 }, { saved.settings.width, saved.settings.height })
        assert.same({ "TOPLEFT", "BOTTOMLEFT", 100, 700 }, saved.settings.point)

        world = wow.new({ saved = saved })
        world.slash("")
        assert.same({ 500, 600 }, { world.ns.Window.frame.width, world.ns.Window.frame.height })
        assert.equals(426, world.ns.Window.textWidth)
    end)

    it("stays beside the quest log while it is resized there", function()
        local saved = {}
        local world, Window = window({ saved = saved })
        world.env.QuestMapFrame:Show()
        assert.is_true(Window.attached)
        Window.grip:RunScript("OnMouseDown", "LeftButton")
        assert.equals(world.env.WorldMapFrame, Window.frame.points[1][2])
        Window.frame:ClearAllPoints() -- the client may re-anchor a frame when sizing stops
        Window.grip:RunScript("OnMouseUp", "LeftButton")
        assert.same({ "TOPLEFT", world.env.WorldMapFrame, "TOPRIGHT", 4, 0 }, Window.frame.points[1])
        assert.is_nil(saved.settings.point)
        Window.grip:RunScript("OnMouseUp", "LeftButton") -- a stray release does nothing
    end)

    it("keeps a saved size within bounds and on the screen", function()
        local saved = { settings = { width = 5000, height = 10 } }
        local world, Window = window({ saved = saved, beforeLogin = function(w) w.env.UIParent:SetSize(600, 500) end })
        world.slash("")
        assert.same({ 560, 320 }, { Window.frame.width, Window.frame.height })
        saved.settings.height = 900
        world, Window = window({ saved = saved, beforeLogin = function(w) w.env.UIParent:SetSize(600, 500) end })
        world.slash("")
        assert.equals(460, Window.frame.height) -- the screen is smaller than the usual limit
        world, Window = window({ saved = { settings = { width = "x", height = 9000 } } })
        world.slash("")
        assert.same({ 340, 1000 }, { Window.frame.width, Window.frame.height })
    end)

    it("scrolls the options, so a small window still reaches all of them", function()
        local world, Window = window()
        world.slash("optionen")
        assert.equals(Window.settingsChild, Window.attachCheck.points[1][2])
        assert.equals(Window.settingsChild, Window.settingsHint.points[1][2])
        assert.is_true(Window.settingsChild.height > 26 * 4)
    end)

    it("repairs broken settings from older versions", function()
        local saved = { settings = { attach = "yes", size = 9, point = "x" } }
        local world, Window = window({ saved = saved })
        assert.same({ true, 2 }, { saved.settings.attach, saved.settings.size })
        world.slash("")
        assert.equals("CENTER", Window.frame:GetPoint())
    end)

    it("draws on its own parchment and falls back to a plain fill without it", function()
        local world, Window = window()
        world.slash("")
        assert.is_true(Window.parchment)
        world, Window = window({ noMedia = true })
        world.slash("")
        assert.is_true(Window.frame:IsShown())
        assert.is_false(Window.parchment)
    end)

    it("uses the client's book fonts where it has them", function()
        local world, Window = window()
        world.env.QuestFont, world.env.QuestTitleFont = {}, {}
        world.slash("")
        assert.equals("QuestFont", Window.body.template)
        assert.equals("QuestTitleFont", Window.heading.template)
        world, Window = window()
        world.slash("")
        assert.equals("GameFontHighlight", Window.body.template)
    end)

    it("marks the open tab", function()
        local world, Window = window()
        world.slash("verlauf")
        assert.is_true(Window.tabs.history.underline:IsShown())
        assert.is_false(Window.tabs.story.underline:IsShown())
        Window.tabs.story:Click()
        assert.is_true(Window.tabs.story.underline:IsShown())
        assert.is_false(Window.tabs.history.underline:IsShown())
    end)

    it("fails alone when the client lacks a template, and the self-test names it", function()
        local world, Window = window({ badTemplates = { UIPanelCloseButton = true } })
        local output = world.slash("")
        assert.matches("Fenster konnte nicht geöffnet werden", output)
        assert.is_nil(Window.frame)
        for _, frame in ipairs(world.frames) do
            if frame.parent == world.env.UIParent and frame.kind == "Frame" and frame ~= world.env.WorldMapFrame then
                assert.is_false(frame:IsShown())
            end
        end
        assert.matches("9 von 10", world.slash("selftest"))
        assert.matches("reading window %(.*UIPanelCloseButton", world.slash("selftest"))
        world.accept(1, "Eberjagd")
        assert.equals(1, world.ns.Focus.questID)
    end)

    it("shows its own scroll bar only when there is something to scroll", function()
        local world, Window = window({ quests = { { id = 1 } } })
        world.slash("")
        local bar = Window.storyBar
        local scroll = bar:GetParent()
        assert.is_false(bar:IsShown())
        scroll.scrollRange = 100
        scroll:RunScript("OnScrollRangeChanged")
        assert.is_true(bar:IsShown())
        scroll:RunScript("OnMouseWheel", -1)
        assert.equals(54, scroll.verticalScroll)
        scroll:RunScript("OnMouseWheel", -1)
        assert.equals(100, scroll.verticalScroll)
        scroll.scrollRange = 20
        scroll:RunScript("OnScrollRangeChanged")
        assert.equals(20, scroll.verticalScroll)
        scroll.scrollRange = 0
        scroll:RunScript("OnScrollRangeChanged")
        assert.is_false(bar:IsShown())
        assert.equals(0, scroll.verticalScroll)
    end)

    it("wraps hints and option labels within the parchment", function()
        local world, Window = window()
        world.slash("optionen")
        world.slash("journal")
        local content = 340 - 2 * 24
        for _, text in ipairs({ Window.historyEmpty, Window.zone, Window.attachText, Window.zoneCheck.text,
            Window.companionCheck.text, Window.inspectCheck.text }) do
            assert.is_true(type(text.width) == "number" and text.width <= content)
        end
    end)

    it("writes ink without a shadow and frames the text size button", function()
        local world, Window = window()
        world.slash("optionen")
        assert.same({ 0, 0 }, Window.attachText.shadow)
        assert.same({ 0, 0 }, Window.body.shadow)
        assert.is_true(Window.sizeButton.outlined)
    end)

    it("speaks English on an English client", function()
        local world, Window = window({ locale = "enUS" })
        world.slash("options")
        assert.equals("Text size: normal", Window.sizeButton:GetText())
        assert.equals("Options", Window.tabs.settings:GetText())
    end)
end)
