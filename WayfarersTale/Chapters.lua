-- Chapter endings: a short closing text per story area, shown once per character in the zone note when they
-- have finished most of the area's stories open to them (SHARE), or the last quest of its longest chain.
-- Kept in WayfarersTaleCharDB.chapters.reached; the journal shows the reached ones under their quests.
-- On the first start the endings already reached are entered quietly. Not tested in game.
local _, ns = ...
local Chapters = {}
ns.Chapters = Chapters

local SHARE = 0.8       -- part of the stories open to the character that closes a chapter
local MIN_FINALE = 3    -- quests a chain needs before its last one closes the chapter by itself
local DELAY = 3         -- seconds after the turn-in, so the client's own quest messages come first

local L = ns.L

-- store: the saved chapters table; settings: the shared settings (zoneIntro switches the note off).
function Chapters:Init(store, settings)
    self.db, self.settings, self.pending = store, settings, {}
    local fresh = type(store.reached) ~= "table"
    store.reached = fresh and {} or store.reached
    local facts = fresh and ns.Achievements.facts
    for area, stats in pairs(facts and facts.areas or {}) do
        if self:Closes(stats, facts.done) then store.reached[area] = { at = time(), retro = true } end
    end
end

-- Whether an area's numbers (Achievements:Facts().areas[area]) close its chapter.
function Chapters:Closes(stats, done)
    if not stats or stats.required == 0 then return false end
    if stats.settled >= SHARE * stats.required then return true end
    return stats.finale ~= nil and stats.finaleLength >= MIN_FINALE and done[stats.finale] == true
end

-- The record ({ at, retro }) of an area whose chapter ending was reached, or nil.
function Chapters:Reached(area)
    return self.db and self.db.reached[area]
end

-- Called after the achievements counted a turned-in quest, so their facts are fresh.
function Chapters:TurnedIn(questID)
    local facts, quest = ns.Achievements.facts, ns.AchievementData and ns.AchievementData.quests[questID]
    if not self.db or not facts or not quest then return end
    local area = quest[1]
    if self.db.reached[area] or not self:Closes(facts.areas[area], facts.done) then return end
    self.db.reached[area] = { at = time() }
    if self.settings.zoneIntro and ns.Data:GetChapterEnd(area) then
        self.pending[#self.pending + 1] = area
        C_Timer.After(DELAY, function() Chapters:Announce() end)
    end
end

-- Shows the next waiting chapter ending in the zone note, unless in combat or on a flight (asked again after).
function Chapters:Announce()
    if #self.pending == 0 or ns.Call(InCombatLockdown) or ns.Call(UnitOnTaxi, "player") then return end
    local name, text = ns.Data:GetChapterEnd(table.remove(self.pending, 1))
    if name then ns.Zones:Show(L("CHAPTER_END"):format(name), text) end
end

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function() if ns.ready then Chapters:Announce() end end)
frame:RegisterEvent("PLAYER_REGEN_ENABLED")
ns.RegisterCallback(Chapters, ns.Events.TAXI_ENDED, function() Chapters:Announce() end)
