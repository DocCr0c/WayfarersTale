-- Achievements: the addon's own, kept per character in WayfarersTaleCharDB.achievements. They are counted only
-- from what the addon and the client already know: quests the client marks as completed (or the history
-- marks as turned in), seen zone introductions, the journal's companions. Nothing is sent anywhere except
-- when the player shares them (Share.lua). Facts per story quest come from AchievementData.lua (generated).
-- On the first start every achievement already earned is entered retroactively, dated from the journal
-- where it can tell, else marked as entered later. Not tested in game.
local _, ns = ...
local Achievements = {}
ns.Achievements = Achievements

local MIN_AREA = 5          -- required stories an area needs to count as a zone of its own
local NIGHT_FROM, NIGHT_TO = 0, 4

-- Race bit per raceID, as in QuestieDB (Skyborne: Forever's own races).
local RACE_BIT = { [1] = 1, [2] = 2, [3] = 4, [4] = 8, [5] = 16, [6] = 32, [7] = 64, [8] = 128, [9] = 256,
    [10] = 512, [11] = 1024, [22] = 2097152, [24] = 8388608, [25] = 16777216, [26] = 33554432,
    [95] = 4294967296, [96] = 8589934592 }

local function hasBit(mask, bit)
    return math.floor(mask / bit) % 2 == 1
end

-- The facts of one evaluation (see Achievements:Facts).
local function count(list) local n = 0; for _ in pairs(list) do n = n + 1 end; return n end
local function atLeast(field, target) return function(f) return f[field], target end end
local function all(field, totalField) return function(f) return f[field], f[totalField] end end

-- The list. key: two letters, used when sharing: never change or reuse one. tier: 1 common, 2 rare,
-- 3 legendary, 4 mythic. progress(facts) returns current and target; earned when current >= target > 0.
-- visible(facts): false hides it for this character (other faction's route, class without stories).
Achievements.list = {
    { id = "first_page", key = "fp", cat = "beginnings", tier = 1, progress = atLeast("accepted", 1) },
    { id = "chapter_closes", key = "cc", cat = "beginnings", tier = 1, progress = atLeast("stories", 1) },
    { id = "diarist", key = "di", cat = "beginnings", tier = 1, progress = atLeast("journal", 1) },
    { id = "route_horde", key = "rh", cat = "route", tier = 3, progress = all("routeDone", "routeTotal"),
        visible = function(f) return f.faction == "Horde" end },
    { id = "route_alliance", key = "ra", cat = "route", tier = 3, progress = all("routeDone", "routeTotal"),
        visible = function(f) return f.faction == "Alliance" end },
    { id = "new_shores", key = "ns", cat = "route", tier = 2, progress = all("foreverDone", "foreverTotal") },
    { id = "tales_10", key = "t1", cat = "tales", tier = 1, progress = atLeast("stories", 10), number = 10 },
    { id = "tales_50", key = "t2", cat = "tales", tier = 1, progress = atLeast("stories", 50), number = 50 },
    { id = "tales_100", key = "t3", cat = "tales", tier = 2, progress = atLeast("stories", 100), number = 100 },
    { id = "tales_250", key = "t4", cat = "tales", tier = 2, progress = atLeast("stories", 250), number = 250 },
    { id = "tales_1000", key = "t5", cat = "tales", tier = 3, progress = atLeast("stories", 1000), number = 1000 },
    { id = "tales_1500", key = "t6", cat = "tales", tier = 3, progress = atLeast("stories", 1500), number = 1500 },
    { id = "first_chapter", key = "fc", cat = "regions", tier = 1, progress = atLeast("startsComplete", 1) },
    { id = "chronicler", key = "ch", cat = "regions", tier = 1, progress = atLeast("regionsComplete", 1) },
    { id = "cartographer", key = "ca", cat = "regions", tier = 2, progress = atLeast("regionsComplete", 10) },
    { id = "keeper", key = "ke", cat = "regions", tier = 3, progress = atLeast("regionsComplete", 25) },
    { id = "calling", key = "cl", cat = "special", tier = 2, progress = all("classDone", "classTotal"),
        visible = function(f) return f.classTotal > 0 end },
    { id = "night_watch", key = "nw", cat = "special", tier = 1, progress = atLeast("night", 1) },
    { id = "traveller", key = "tr", cat = "world", tier = 1, progress = atLeast("intros", 10) },
    { id = "worldwalker", key = "ww", cat = "world", tier = 2, progress = atLeast("intros", 50) },
    { id = "every_road", key = "er", cat = "world", tier = 3, progress = all("introsReach", "introsTotal") },
    { id = "common_thread", key = "ct", cat = "chains", tier = 1, progress = atLeast("chains", 1) },
    { id = "chain_reader", key = "cr", cat = "chains", tier = 2, progress = atLeast("chains", 10) },
    { id = "long_road", key = "lr", cat = "chains", tier = 2, progress = atLeast("longChains", 1) },
    { id = "into_depths", key = "id", cat = "dungeons", tier = 1, progress = atLeast("dungeons", 1) },
    { id = "vault_chronicler", key = "vc", cat = "dungeons", tier = 2, progress = atLeast("dungeons", 10) },
    { id = "raid_sagas", key = "rs", cat = "dungeons", tier = 2, progress = atLeast("raids", 1) },
    { id = "together", key = "tg", cat = "companions", tier = 1, progress = atLeast("group", 10) },
    { id = "companions", key = "co", cat = "companions", tier = 2, progress = atLeast("group", 50) },
    { id = "kindred", key = "ks", cat = "companions", tier = 2, progress = atLeast("mate", 25) },
    { id = "wayfarers_tale", key = "wt", cat = "completion", tier = 4, progress = all("othersDone", "othersTotal") },
}
Achievements.byId, Achievements.byKey = {}, {}
for position, achievement in ipairs(Achievements.list) do
    achievement.position = position
    Achievements.byId[achievement.id] = achievement
    Achievements.byKey[achievement.key] = achievement
end
Achievements.CATEGORIES = { "beginnings", "route", "tales", "regions", "special", "world", "chains", "dungeons",
    "companions", "completion" }

-- store: the saved achievements table; seen: the seen zone introductions (Zones).
function Achievements:Init(store, seen)
    self.db, self.seen = store, seen
    local fresh = type(store.unlocked) ~= "table"
    store.unlocked = fresh and {} or store.unlocked
    store.mates = type(store.mates) == "table" and store.mates or {}
    store.friends = type(store.friends) == "table" and store.friends or {}
    store.group = tonumber(store.group) or 0
    if fresh then self:Backfill() end
    self:Check(fresh)
    ns.RegisterCallback(self, ns.Events.QUEST_ACCEPTED, function() Achievements:Check() end)
    ns.RegisterCallback(self, ns.Events.ZONE_SEEN, function() Achievements:Check() end)
    ns.RegisterCallback(self, ns.Events.JOURNAL_OPENED, function()
        if not store.journal then store.journal = time(); Achievements:Check() end
    end)
end

local function companionsOf(entry)
    local list = type(entry.with) == "table" and entry.with or type(entry.nearby) == "table" and entry.nearby
    return list and #list > 0 and list or nil
end

local function isNight(at)
    local hour = tonumber(date("%H", at))
    return hour ~= nil and hour >= NIGHT_FROM and hour < NIGHT_TO
end

-- First start: the counters the journal still knows (group quests, night turn-ins).
function Achievements:Backfill()
    local store = self.db
    for _, entry in ipairs(ns.History:Recent("done")) do
        local list = companionsOf(entry)
        if list then
            store.group = store.group + 1
            for _, who in ipairs(list) do store.mates[who] = (store.mates[who] or 0) + 1 end
        end
        if type(entry.at) == "number" and isNight(entry.at) then store.night = store.night or entry.at end
    end
end

-- Called after the history entry of a turned-in quest is complete (companions noted).
function Achievements:TurnedIn(entry)
    local store = self.db
    if not store then return end
    local list = companionsOf(entry)
    if list then
        store.group = store.group + 1
        for _, who in ipairs(list) do store.mates[who] = (store.mates[who] or 0) + 1 end
    end
    if isNight(entry.at or time()) then store.night = store.night or entry.at or time() end
    self:Check()
end

local function playerBits()
    local _, _, raceID = ns.Call(UnitRace, "player")
    local _, _, classID = ns.Call(UnitClass, "player")
    classID = tonumber(classID)
    return RACE_BIT[tonumber(raceID)], classID and 2 ^ (classID - 1), classID
end

-- Everything the conditions need, counted afresh.
function Achievements:Facts()
    local data = ns.AchievementData or { areas = {}, quests = {}, chains = {}, intros = {}, classes = {} }
    local raceBit, classBit, classID = playerBits()
    local faction = ns.Call(UnitFactionGroup, "player")
    local done = {}
    for _, entry in ipairs(ns.History:Recent("done")) do done[entry.id] = true end
    local f = { faction = faction, stories = 0, accepted = 0, journal = self.db.journal and 1 or 0,
        night = self.db.night and 1 or 0, group = self.db.group, mate = 0, done = done }
    for _, number in pairs(self.db.mates) do f.mate = math.max(f.mate, number) end

    local function open(facts)
        local races, classes = facts[2] or 0, facts[3] or 0
        return (races == 0 or not raceBit or hasBit(races, raceBit))
            and (classes == 0 or not classBit or hasBit(classes, classBit))
    end
    local areas = {}
    f.areas = areas
    local function area(name)
        areas[name] = areas[name] or { required = 0, settled = 0, done = 0, kind = data.areas[name] or "zone" }
        return areas[name]
    end
    for questID, facts in pairs(data.quests) do
        if done[questID] == nil and ns.Quest.IsCompleted(questID) then done[questID] = true end
        local stats = area(facts[1])
        if done[questID] then
            f.stories = f.stories + 1
            stats.done = stats.done + 1
        end
        if open(facts) and not facts[4] then
            stats.required = stats.required + 1
            local settled = done[questID]
            for _, other in ipairs(facts[5] or {}) do
                if done[other] or ns.Quest.IsCompleted(other) then settled = true end
            end
            if settled then stats.settled = stats.settled + 1 end
        end
    end
    for _, entry in ipairs(ns.History:Recent()) do
        if data.quests[entry.id] then f.accepted = f.accepted + 1 end
    end
    f.accepted = math.max(f.accepted, f.stories)

    f.startsComplete, f.regionsComplete, f.routeDone, f.routeTotal = 0, 0, 0, 0
    f.foreverDone, f.foreverTotal, f.dungeons, f.raids, f.classDone, f.classTotal = 0, 0, 0, 0, 0, 0
    for name, stats in pairs(areas) do
        local kind, complete = stats.kind, stats.required > 0 and stats.settled >= stats.required
        if (kind == "zone" or kind == "start" or kind == "city" or kind == "forever") and stats.required >= MIN_AREA
            and complete then
            f.regionsComplete = f.regionsComplete + 1
            if kind == "start" then f.startsComplete = f.startsComplete + 1 end
        end
        if kind == "zone" and stats.required >= MIN_AREA then
            f.routeTotal = f.routeTotal + 1
            if stats.done > 0 then f.routeDone = f.routeDone + 1 end
        elseif kind == "forever" and stats.required > 0 then
            f.foreverTotal = f.foreverTotal + 1
            if stats.done > 0 then f.foreverDone = f.foreverDone + 1 end
        elseif kind == "dungeon" and stats.done > 0 then
            f.dungeons = f.dungeons + 1
        elseif kind == "raid" and stats.done > 0 then
            f.raids = f.raids + 1
        elseif kind == "class" and data.classes[name] == classID and stats.required > 0 then
            f.classTotal, f.classDone = stats.required, stats.settled
        end
    end

    -- An area's finale: the last quest of its longest chain this character can take (chapter endings).
    f.chains, f.longChains = 0, 0
    for _, chain in ipairs(data.chains) do
        local last = data.quests[chain[#chain]]
        local stats = last and areas[last[1]]
        if stats and open(last) and #chain > (stats.finaleLength or 0) then
            stats.finale, stats.finaleLength = chain[#chain], #chain
        end
        local complete = true
        for _, questID in ipairs(chain) do
            if not done[questID] then complete = false; break end
        end
        if complete then
            f.chains = f.chains + 1
            if #chain >= 8 then f.longChains = f.longChains + 1 end
        end
    end

    local seen = {}
    for name in pairs(self.seen or {}) do seen[ns.Data.ZoneKey(name)] = true end
    f.intros, f.introsReach, f.introsTotal = count(self.seen or {}), 0, 0
    for _, intro in ipairs(data.intros) do
        if intro[3] == "both" or intro[3] == faction then
            f.introsTotal = f.introsTotal + 1
            if seen[ns.Data.ZoneKey(intro[1])] or seen[ns.Data.ZoneKey(intro[2])] then
                f.introsReach = f.introsReach + 1
            end
        end
    end
    return f
end

function Achievements:Visible(achievement, facts)
    return not achievement.visible or achievement.visible(facts)
end

-- Current and target of an achievement for these facts.
function Achievements:Progress(achievement, facts)
    if achievement.id == "wayfarers_tale" then
        local earned, total = 0, 0
        for _, other in ipairs(self.list) do
            if other ~= achievement and self:Visible(other, facts) then
                total = total + 1
                if self.db.unlocked[other.id] then earned = earned + 1 end
            end
        end
        return earned, total
    end
    local current, target = achievement.progress(facts)
    return current or 0, target or 0
end

-- The moment of a retroactive unlock where the journal can tell, else nil.
local function journalDate(achievement, facts, store)
    if achievement.id == "diarist" then return store.journal end
    if achievement.id == "night_watch" then return store.night end
    if achievement.progress == nil or not achievement.number and achievement.id ~= "chapter_closes" then return nil end
    local target = achievement.number or 1
    local times = {}
    for _, entry in ipairs(ns.History:Recent("done")) do
        if facts.done[entry.id] and (ns.AchievementData or {}).quests and ns.AchievementData.quests[entry.id] then
            times[#times + 1] = entry.at
        end
    end
    if #times < facts.stories then return nil end -- the journal no longer holds them all
    table.sort(times)
    return times[target]
end

-- Unlocks what is earned. retro: the first start, so the moments come from the journal.
-- Fires ACHIEVEMENT_EARNED for every new one that is not retroactive.
function Achievements:Check(retro)
    if not self.db then return end
    local facts = self:Facts()
    self.facts = facts
    local earned = {}
    -- Twice, so the completion achievement sees the ones unlocked in the first pass.
    for _ = 1, 2 do
        for _, achievement in ipairs(self.list) do
            if not self.db.unlocked[achievement.id] and self:Visible(achievement, facts) then
                local current, target = self:Progress(achievement, facts)
                if target > 0 and current >= target then
                    local at = retro and journalDate(achievement, facts, self.db)
                    self.db.unlocked[achievement.id] = { at = at or time(), retro = retro and not at or nil }
                    earned[#earned + 1] = achievement
                end
            end
        end
    end
    if retro then
        if #earned > 0 then ns.Print(ns.L("ACH_BACKFILLED"):format(#earned)) end
    else
        for _, achievement in ipairs(earned) do ns.Fire(ns.Events.ACHIEVEMENT_EARNED, achievement.id) end
    end
    if #earned > 0 or retro then ns.Fire(ns.Events.ACHIEVEMENTS_CHANGED) end
    return earned
end

-- The unlock record ({ at, retro }) of an achievement, or nil.
function Achievements:Get(id)
    return self.db and self.db.unlocked[id]
end

-- How many of the visible ones are earned, and how many there are.
function Achievements:Count()
    local facts, earned, total = self.facts or self:Facts(), 0, 0
    for _, achievement in ipairs(self.list) do
        if self:Visible(achievement, facts) then
            total = total + 1
            if self.db.unlocked[achievement.id] then earned = earned + 1 end
        end
    end
    return earned, total
end

-- The texture of an achievement's badge (tools/make_badges.mjs draws them).
function Achievements.Texture(achievement)
    return ns.Window.Ink.MEDIA .. "Achievements\\" .. achievement.id
end
