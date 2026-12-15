local wow = require("spec.helpers.wow")

-- Durotar: five Horde stories and one optional one. The Barrens: ten stories, a chain of three that ends the
-- zone and an Alliance-only chain of four whose end must not count for an orc.
local function data()
    local quests = { [7] = { "durotar", 0, 0, true } }
    for id = 1, 5 do quests[id] = { "durotar", 178, 0, false } end
    for id = 10, 19 do quests[id] = { "the-barrens", 0, 0, false } end
    for id = 20, 23 do quests[id] = { "the-barrens", 77, 0, false } end
    return { quests = quests, chains = { { 10, 11, 12 }, { 20, 21, 22, 23 }, { 1, 2 } },
        areas = { durotar = "zone", ["the-barrens"] = "zone" }, classes = {}, intros = {} }
end

local PACK = function(api)
    api.RegisterDataPack("deDE", { quests = {}, outros = {
        durotar = { name = "Durotar", text = "Das rote Land liegt hinter dir." },
        ["the-barrens"] = { name = "Brachland", text = "Die Steppe verabschiedet dich." },
    } })
end

local function world(options)
    options = options or {}
    options.packs = { WayfarersTale_Data_deDE = PACK }
    options.beforeLogin = function(w)
        w.now = 43200
        w.ns.AchievementData = data()
    end
    local w = wow.new(options)
    w.zone = "Durotar"
    return w, w.ns.Chapters
end

local function finish(w, ...)
    for _, id in ipairs({ ... }) do
        w.accept(id)
        w.turnIn(id)
    end
end

local function note(w) return w.ns.Zones.note end

describe("chapter endings", function()
    it("close a zone at four fifths of the stories open to the character, once", function()
        local w, Chapters = world()
        finish(w, 1, 2, 3)
        assert.is_nil(Chapters:Reached("durotar"))
        finish(w, 4)
        assert.is_number(Chapters:Reached("durotar").at)
        assert.is_true(note(w):IsShown())
        assert.equals("Kapitelende: Durotar", note(w).title:GetText())
        assert.equals("Das rote Land liegt hinter dir.", note(w).body:GetText())
        note(w):Hide()
        finish(w, 5)
        assert.is_false(note(w):IsShown())
    end)

    it("close a zone with the last quest of its longest chain the character can take", function()
        local w, Chapters = world()
        finish(w, 23) -- the Alliance chain is longer, but not for an orc
        assert.is_nil(Chapters:Reached("the-barrens"))
        finish(w, 12)
        assert.is_table(Chapters:Reached("the-barrens"))
        assert.equals("Kapitelende: Brachland", note(w).title:GetText())
    end)

    it("ignore short chains as a finale", function()
        local w, Chapters = world()
        finish(w, 2)
        assert.is_nil(Chapters:Reached("durotar"))
    end)

    it("wait for the end of combat and of a flight", function()
        local w, Chapters = world()
        w.inCombat = true
        finish(w, 1, 2, 3, 4)
        assert.is_table(Chapters:Reached("durotar"))
        assert.is_nil(note(w))
        w.inCombat = false
        w.fire("PLAYER_REGEN_ENABLED")
        assert.equals("Kapitelende: Durotar", note(w).title:GetText())

        note(w):Hide()
        w.onTaxi = true
        w.fire("PLAYER_CONTROL_LOST")
        finish(w, 10, 11, 12)
        assert.is_false(note(w):IsShown())
        w.onTaxi = false
        w.fire("PLAYER_CONTROL_GAINED")
        assert.equals("Kapitelende: Brachland", note(w).title:GetText())
    end)

    it("are noted but not shown with zone notes switched off", function()
        local w, Chapters = world({ saved = { settings = { zoneIntro = false } } })
        finish(w, 1, 2, 3, 4)
        assert.is_table(Chapters:Reached("durotar"))
        assert.is_nil(note(w))
    end)

    it("enter the endings already reached quietly on the first start", function()
        local w, Chapters = world({ completed = { [1] = true, [2] = true, [3] = true, [4] = true } })
        assert.is_true(Chapters:Reached("durotar").retro)
        assert.is_nil(Chapters:Reached("the-barrens"))
        assert.is_nil(note(w))
        local _, again = world({ saved = w.env.WayfarersTaleCharDB })
        assert.is_true(again:Reached("durotar").retro)
    end)

    it("stand in the journal under the chapter's quests", function()
        local w = world()
        finish(w, 1, 2, 3)
        w.slash("tagebuch")
        local heading = w.ns.Window.headings[1]
        assert.is_false(heading.outro:IsShown())
        finish(w, 4)
        w.ns.Window:UpdateHistory()
        assert.is_true(heading.outro:IsShown())
        assert.equals("Kapitelende: Durotar\nDas rote Land liegt hinter dir.", heading.outro:GetText())
    end)
end)
