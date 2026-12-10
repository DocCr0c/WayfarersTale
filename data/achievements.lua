-- What kind of place each story area (data/quests/<area>/) and zone introduction (data/zones/<area>.lua) is,
-- for the achievements. tools/build.lua turns it into WayfarersTale/AchievementData.lua.
-- Areas not listed under kinds are ordinary levelling zones ("zone").
return {
    kinds = {
        start = { "valley-of-trials", "deathknell", "red-cloud-mesa", "northshire-valley", "coldridge-valley",
            "shadowglen", "zephras-isle" },
        city = { "orgrimmar", "undercity", "thunder-bluff", "ruins-of-lordaeron", "stormwind-city", "ironforge",
            "darnassus" },
        -- Forever's own new zones; Zephras Isle is a starting zone (Skyborne only) and stays under start.
        forever = { "mount-hyjal", "riverglades", "shen-dralas" },
        dungeon = { "ragefire-chasm", "wailing-caverns", "shadowfang-keep", "blackfathom-deeps", "razorfen-kraul",
            "gnomeregan", "scarlet-monastery", "razorfen-downs", "uldaman", "zulfarrak", "maraudon", "sunken-temple",
            "blackrock-depths", "blackrock-spire", "dire-maul", "stratholme", "scholomance", "alcaz-prison",
            "blackmaw-hold", "excavation-site", "hall-of-thanes", "kroldok-stronghold", "the-drowned-city",
            "the-shapers-terrace", "city-of-dalaran" },
        raid = { "molten-core", "onyxias-lair", "blackwing-lair", "zulgurub", "ruins-of-ahnqiraj",
            "temple-of-ahnqiraj" },
        class = { "class-hunter", "class-mage", "class-shaman" },
        -- Links of chains told elsewhere and battlegrounds: they count for stories, not as zones of their own.
        other = { "blackrock-mountain", "darkspear-islands" },
    },
    -- Classes of the class areas (classID as the client's UnitClass gives it).
    classes = { ["class-hunter"] = 3, ["class-mage"] = 8, ["class-shaman"] = 7 },
    -- Zone introductions only one faction can reasonably reach; "none" = left out for everyone
    -- (Zephras Isle: Skyborne only). The rest count for both factions.
    introSides = {
        Horde = { "valley-of-trials", "deathknell", "camp-narache", "orgrimmar", "undercity", "thunder-bluff",
            "ruins-of-lordaeron", "ragefire-chasm" },
        Alliance = { "northshire-valley", "coldridge-valley", "shadowglen", "stormwind-city", "ironforge",
            "darnassus", "the-stockade" },
        none = { "zephras-isle" },
    },
}
