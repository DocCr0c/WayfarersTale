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
    it("opens with /wt and shows the story of the focus quest", function()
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

    it("lists the history and opens a story from it until the focus changes", function()
        local world, Window = window()
        world.accept(1, "Eberjagd")
        world.turnIn(1)
        world.accept(2, "Skorpide")
        world.slash("verlauf")
        assert.is_true(Window.pages.history:IsShown())
        assert.is_false(Window.pages.story:IsShown())
        assert.is_false(Window.historyEmpty:IsShown())
        assert.equals("Skorpide – angenommen", Window.rows[1].text:GetText())
        assert.equals("Eberjagd – abgegeben", Window.rows[2].text:GetText())
        Window.rows[2]:Click()
        assert.is_true(Window.pages.story:IsShown())
        assert.equals("Eberjagd", Window.heading:GetText())
        assert.equals("Eber jagen im Tal.", Window.body:GetText())
        Window.tabs.story:Click()
        assert.equals("Skorpide", Window.heading:GetText())
        Window.tabs.history:Click()
        Window.rows[2]:Click()
        world.accept(4, "Neu")
        assert.equals("Neu", Window.heading:GetText())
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

    it("repairs broken settings from older versions", function()
        local saved = { settings = { attach = "yes", size = 9, point = "x" } }
        local world, Window = window({ saved = saved })
        assert.same({ true, 2 }, { saved.settings.attach, saved.settings.size })
        world.slash("")
        assert.equals("CENTER", Window.frame:GetPoint())
    end)

    it("works without backdrop support", function()
        local world, Window = window({ noBackdrop = true })
        world.slash("")
        assert.is_true(Window.frame:IsShown())
    end)

    it("fails alone when the client lacks a template, and the self-test names it", function()
        local world, Window = window({ badTemplates = { UIPanelScrollFrameTemplate = true } })
        local output = world.slash("")
        assert.matches("Fenster konnte nicht geöffnet werden", output)
        assert.is_nil(Window.frame)
        for _, frame in ipairs(world.frames) do
            if frame.template == "BackdropTemplate" then assert.is_false(frame:IsShown()) end
        end
        assert.matches("8 von 9", world.slash("selftest"))
        assert.matches("reading window %(.*UIPanelScrollFrameTemplate", world.slash("selftest"))
        world.accept(1, "Eberjagd")
        assert.equals(1, world.ns.Focus.questID)
    end)

    it("speaks English on an English client", function()
        local world, Window = window({ locale = "enUS" })
        world.slash("options")
        assert.equals("Text size: normal", Window.sizeButton:GetText())
        assert.equals("Settings", Window.tabs.settings:GetText())
    end)
end)
