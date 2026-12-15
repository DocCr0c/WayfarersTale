-- Story data. One pack per language, loaded on demand as a separate addon
-- ("WayfarersTale_Data_<locale>"). The core never ships story texts itself.
--
-- Pack format:
--   quests[questID] = {
--     title     = "...",           -- official quest title, for quests no longer in the log
--     narrative = "...",           -- story text, required
--     teaser    = "...",           -- one spoiler-free sentence for before acceptance
--     chain     = { prev = id, next = id, part = n, total = n },
--     zone      = "...",           -- zone or guide chapter for grouping
--     spoiler   = 0 | 1 | 2,       -- 0 none, 1 light, 2 heavy
--     review    = "draft" | "checked",
--     source    = "...",           -- where the text comes from
--   }
--   entities[id] = "Name"          -- localized names (NPCs, places, items)
--   zones["Zone name"] = "..."     -- optional zone introduction, keyed by the zone's name in this language
--   outros[area] = { name = "Zone name", text = "..." } -- optional chapter ending of a story area
local _, ns = ...
local Data = { packs = {}, attempted = {} }
ns.Data = Data

local PACK_ADDON = "WayfarersTale_Data_%s"
local FALLBACK = { "deDE", "enUS" }

-- Returns nil when a quest record is valid, else a short reason.
function Data.ValidateQuest(record)
    if type(record) ~= "table" then return "not a table" end
    if type(record.narrative) ~= "string" or record.narrative == "" then return "narrative missing" end
    if record.teaser ~= nil and type(record.teaser) ~= "string" then return "teaser not text" end
    if record.spoiler ~= nil and record.spoiler ~= 0 and record.spoiler ~= 1 and record.spoiler ~= 2 then
        return "spoiler not 0-2"
    end
    if record.review ~= nil and record.review ~= "draft" and record.review ~= "checked" then return "review invalid" end
    local chain = record.chain
    if chain ~= nil then
        if type(chain) ~= "table" then return "chain not a table" end
        for _, key in ipairs({ "prev", "next", "part", "total" }) do
            if chain[key] ~= nil and not ns.ValidID(chain[key]) then return "chain." .. key .. " invalid" end
        end
    end
    return nil
end

function Data:RegisterPack(locale, pack)
    locale = ns.NormalizeLocale(locale)
    if type(locale) ~= "string" or type(pack) ~= "table" or type(pack.quests) ~= "table" then return false end
    pack.entities = type(pack.entities) == "table" and pack.entities or {}
    pack.zones = type(pack.zones) == "table" and pack.zones or {}
    pack.outros = type(pack.outros) == "table" and pack.outros or {}
    self.packs[locale] = pack
    ns.Fire(ns.Events.DATA_LOADED, locale)
    return true
end

-- Loads the pack for a locale once, if it is installed.
function Data:Load(locale)
    if self.packs[locale] then return true end
    if not self.attempted[locale] then
        self.attempted[locale] = true
        ns.LoadAddOn(PACK_ADDON:format(locale))
    end
    return self.packs[locale] ~= nil
end

-- Language order: client language, then German, then English.
function Data:Locales()
    local order, seen = {}, {}
    for _, locale in ipairs({ ns.locale, FALLBACK[1], FALLBACK[2] }) do
        if locale and not seen[locale] then
            seen[locale] = true
            order[#order + 1] = locale
        end
    end
    return order
end

function Data:Quest(questID)
    questID = ns.ValidID(questID)
    if not questID then return nil end
    for _, locale in ipairs(self:Locales()) do
        local record = self:Load(locale) and self.packs[locale].quests[questID]
        if record then return record, locale end
    end
    return nil
end

local function field(name)
    return function(self, questID)
        local record, locale = self:Quest(questID)
        if record then return record[name], locale end
    end
end
Data.GetNarrative = field("narrative")
Data.GetTeaser = field("teaser")
Data.GetChain = field("chain")

function Data:GetEntity(id)
    for _, locale in ipairs(self:Locales()) do
        local name = self:Load(locale) and self.packs[locale].entities[id]
        if name then return name, locale end
    end
    return nil
end

-- Zone names compared without case, a leading article and punctuation, so "The Barrens" (client) finds
-- "the Barrens" (name list), "Die Todesminen" finds "Todesminen" and "Un'Goro-Krater" finds "Un'Goro Krater".
local ARTICLES = { the = true, der = true, die = true, das = true }
local function zoneKey(name)
    local key = name:lower()
    local first, rest = key:match("^(%a+) (.+)$")
    if first and ARTICLES[first] then key = rest end
    return (key:gsub("[%s%p]", ""))
end
Data.ZoneKey = zoneKey

-- The introduction of a zone by its name as the client shows it; nil if there is none.
function Data:GetZoneIntro(name)
    if type(name) ~= "string" or name == "" then return nil end
    local key = zoneKey(name)
    for _, locale in ipairs(self:Locales()) do
        local pack = self:Load(locale) and self.packs[locale]
        if pack then
            if not pack.zoneIndex then
                pack.zoneIndex = {}
                for zone, intro in pairs(pack.zones) do pack.zoneIndex[zoneKey(zone)] = intro end
            end
            if pack.zoneIndex[key] then return pack.zoneIndex[key], locale end
        end
    end
    return nil
end

-- The chapter ending of a story area (data/quests/<area>/): its title, its text and the language; nil if none.
function Data:GetChapterEnd(area)
    for _, locale in ipairs(self:Locales()) do
        local outro = self:Load(locale) and self.packs[locale].outros[area]
        if type(outro) == "table" and type(outro.text) == "string" then
            return outro.name or area, outro.text, locale
        end
    end
    return nil
end
