local wow = require("spec.helpers.wow")

-- A tiny world: Durotar (5 Horde stories, one of them optional, one exclusive pair), an Alliance zone,
-- a dungeon, a raid, a shaman class area and one chain.
local function data()
    local quests = {
        [1] = { "durotar", 178, 0, false }, [2] = { "durotar", 178, 0, false }, [3] = { "durotar", 178, 0, false },
        [4] = { "durotar", 178, 0, false }, [5] = { "durotar", 178, 0, false, { 6 } },
        [6] = { "durotar", 178, 0, false, { 5 } }, [7] = { "durotar", 0, 0, true },
        [20] = { "elwynn", 77, 0, false }, [21] = { "elwynn", 77, 0, false }, [22] = { "elwynn", 77, 0, false },
        [23] = { "elwynn", 77, 0, false }, [24] = { "elwynn", 77, 0, false },
        [30] = { "deadmines", 0, 0, false }, [40] = { "molten-core", 0, 0, false },
        [50] = { "class-shaman", 2, 64, false }, [51] = { "class-shaman", 2, 64, false },
        [52] = { "class-shaman", 1, 64, false }, -- an Alliance shaman quest: not needed by an orc
    }
    return { quests = quests, chains = { { 1, 2, 3 } },
        areas = { durotar = "start", elwynn = "zone", deadmines = "dungeon", ["molten-core"] = "raid",
            ["class-shaman"] = "class" },
        classes = { ["class-shaman"] = 7 },
        intros = { { "Durotar", "Durotar", "Horde" }, { "Wald von Elwynn", "Elwynn Forest", "Alliance" },
            { "Brachland", "the Barrens", "both" } } }
end

local function world(options)
    options = options or {}
    local before = options.beforeLogin
    options.beforeLogin = function(w)
        w.now = 43200 -- noon, so turn-ins are not at night
        w.ns.AchievementData = data()
        if before then before(w) end
    end
    local w = wow.new(options)
    return w, w.ns.Achievements
end

local function earned(A, id) return A:Get(id) ~= nil end

describe("achievements", function()
    it("count stories the client marks as completed, retroactively and dated from the journal", function()
        local w, A = world({ completed = { [1] = true, [2] = true, [3] = true } })
        assert.is_true(earned(A, "chapter_closes"))
        assert.is_true(earned(A, "common_thread"))
        assert.is_true(A:Get("chapter_closes").retro) -- the journal is empty: marked as entered later
        assert.is_false(earned(A, "tales_10"))
        assert.matches("3 Erfolge nachgetragen", table.concat(w.printed, "\n"))
    end)

    it("fire an event for an achievement earned now and save the moment", function()
        local w, A = world()
        local got = {}
        w.ns.RegisterCallback(got, w.ns.Events.ACHIEVEMENT_EARNED, function(_, id) got[#got + 1] = id end)
        w.accept(1)
        assert.same({ "first_page" }, got)
        w.turnIn(1)
        assert.same({ "first_page", "chapter_closes" }, got)
        local record = A:Get("chapter_closes")
        assert.is_number(record.at)
        assert.is_nil(record.retro)
    end)

    it("complete a zone with the quests the character can take, optional and exclusive ones aside", function()
        local _, A = world({ completed = { [1] = true, [2] = true, [3] = true, [4] = true, [6] = true } })
        assert.is_true(earned(A, "first_chapter"))
        assert.is_true(earned(A, "chronicler"))
    end)

    it("keep the other faction's route hidden and the own one counting", function()
        local _, A = world({ faction = "Horde" })
        local facts = A:Facts()
        assert.is_false(A:Visible(A.byId.route_alliance, facts))
        assert.is_true(A:Visible(A.byId.route_horde, facts))
        assert.same({ 0, 0 }, { A:Progress(A.byId.route_horde, facts) }) -- Elwynn has no Horde stories
    end)

    it("ask for the class quests of the own class and race only", function()
        local _, A = world({ completed = { [50] = true, [51] = true } })
        assert.is_true(earned(A, "calling"))
        local _, mage = world({ class = 8 })
        assert.is_false(mage:Visible(mage.byId.calling, mage:Facts()))
    end)

    it("count dungeons and raids with at least one finished story", function()
        local _, A = world({ completed = { [30] = true, [40] = true } })
        assert.is_true(earned(A, "into_depths"))
        assert.is_true(earned(A, "raid_sagas"))
        assert.is_false(earned(A, "vault_chronicler"))
    end)

    it("count seen zone introductions and the ones the faction can reach", function()
        local _, A = world({ saved = { zones = { ["Durotar"] = 5, ["The Barrens"] = 6 } } })
        local facts = A:Facts()
        assert.equals(2, facts.intros)
        assert.same({ 2, 2 }, { A:Progress(A.byId.every_road, facts) })
        assert.is_true(earned(A, "every_road"))
    end)

    it("count quests turned in with companions and the most frequent one", function()
        local w, A = world()
        w.group = { { name = "Thrall", quests = { [1] = true } } }
        w.accept(1)
        w.turnIn(1)
        assert.equals(1, w.env.WayfarersTaleCharDB.achievements.group)
        assert.equals(1, w.env.WayfarersTaleCharDB.achievements.mates.Thrall)
        assert.equals(1, A:Facts().mate)
    end)

    it("note a night turn-in and the first look into the journal", function()
        local w, A = world()
        w.now = 3600 -- 01:00
        w.accept(1)
        w.turnIn(1)
        assert.is_true(earned(A, "night_watch"))
        w.slash("tagebuch")
        assert.is_true(earned(A, "diarist"))
    end)

    it("grant the completion achievement once every other visible one is earned", function()
        local _, A = world()
        for _, achievement in ipairs(A.list) do
            if achievement.id ~= "wayfarers_tale" then A.db.unlocked[achievement.id] = { at = 1 } end
        end
        A:Check()
        assert.is_true(earned(A, "wayfarers_tale"))
    end)

    it("keep their keys unique and short, since shared lists use them", function()
        local _, A = world()
        local keys = {}
        for _, achievement in ipairs(A.list) do
            assert.equals(2, #achievement.key)
            assert.is_nil(keys[achievement.key])
            keys[achievement.key] = true
        end
        assert.equals(31, #A.list)
    end)

    it("load the generated data of every story", function()
        local w = wow.new()
        local generated = w.ns.AchievementData
        assert.is_table(generated.quests[788])
        assert.equals("valley-of-trials", generated.quests[788][1])
        assert.equals("start", generated.areas["valley-of-trials"])
    end)

    it("have a badge texture each", function()
        local _, A = world()
        for _, achievement in ipairs(A.list) do
            local handle = io.open("WayfarersTale/Media/Achievements/" .. achievement.id .. ".tga", "rb")
            assert.is_truthy(handle, achievement.id)
            assert.equals(18 + 128 * 128 * 4, #handle:read("*a"))
            handle:close()
        end
    end)

    it("show a banner when one is earned and open the tab from it", function()
        local w = world()
        w.accept(1)
        local banner = w.ns.AchievementBanner.frame
        assert.is_true(banner:IsShown())
        assert.equals("Die erste Seite", banner.name:GetText())
        assert.equals("Gewöhnlich", banner.tier:GetText())
        banner:RunScript("OnClick")
        assert.is_false(banner:IsShown())
        assert.equals("achievements", w.ns.Window.tab)
    end)

    it("list them by category with the unlock date or the progress", function()
        local w, A = world({ completed = { [1] = true } })
        w.slash("erfolge")
        local Window = w.ns.Window
        assert.matches("^%d+ von %d+ Erfolgen errungen$", Window.achSummary:GetText())
        assert.equals("Anfänge", Window.achHeadings[1]:GetText())
        local byName = {}
        for _, row in ipairs(Window.achRows) do byName[row.name:GetText()] = row end
        assert.matches("^Errungen vor dem", byName["Ein Kapitel endet"].state:GetText())
        assert.equals("Fortschritt: 1 / 10", byName["Zehn Seiten"].state:GetText())
        assert.is_nil(byName["Von Nordhain bis Silithus"]) -- the other faction's route stays hidden
        A.db.unlocked.tales_10 = { at = 0 }
        Window:Update()
        assert.equals("Errungen am 01.01.1970, 00:00", byName["Zehn Seiten"].state:GetText())
    end)
end)
