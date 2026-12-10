-- Areas whose quests tools/import_questiedb.lua takes from QuestieDB (Forever).
-- zone = QuestieDB zoneOrSort (AreaTable ID).
return {
    areas = {
        { key = "valley-of-trials", zone = 363 }, -- Orc and troll starting area
        { key = "durotar", zone = 14 },           -- Orc and troll lands around Razor Hill and Sen'jin
        { key = "the-barrens", zone = 17 },       -- The Barrens, around the Crossroads and Ratchet
        { key = "stonetalon-mountains", zone = 406 }, -- Stonetalon Mountains, around Sun Rock Retreat
        { key = "ashenvale", zone = 331 },        -- Ashenvale, around Splintertree Post and Zoram'gar
        { key = "thousand-needles", zone = 400 }, -- Thousand Needles, around Freewind Post
        { key = "hillsbrad-foothills", zone = 267 }, -- Hillsbrad Foothills, around Tarren Mill
        { key = "arathi-highlands", zone = 45 },  -- Arathi Highlands, around Hammerfall
        { key = "desolace", zone = 405 },         -- Desolace, around Shadowprey Village
        { key = "dustwallow-marsh", zone = 15 },  -- Dustwallow Marsh, around Brackenwall Village
        { key = "stranglethorn-vale", zone = 33 }, -- Stranglethorn Vale, around Grom'gol
        { key = "badlands", zone = 3 },           -- Badlands, around Kargath
        { key = "swamp-of-sorrows", zone = 8 },   -- Swamp of Sorrows, around Stonard
        { key = "tanaris", zone = 440 },          -- Tanaris, around Gadgetzan
        { key = "feralas", zone = 357 },          -- Feralas, around Camp Mojache
        { key = "the-hinterlands", zone = 47 }, -- The Hinterlands, around Revantusk Village
        { key = "searing-gorge", zone = 51 }, -- Searing Gorge, around Thorium Point
        { key = "azshara", zone = 16 }, -- Azshara, around Valormok
        { key = "felwood", zone = 361 }, -- Felwood, around Bloodvenom Post
        { key = "ungoro-crater", zone = 490 }, -- Un'Goro Crater, around Marshal's Refuge
        { key = "blasted-lands", zone = 4 }, -- Blasted Lands, around Nethergarde Keep
        { key = "burning-steppes", zone = 46 }, -- Burning Steppes, around Flame Crest
        { key = "western-plaguelands", zone = 28 }, -- Western Plaguelands, around the Bulwark
        { key = "eastern-plaguelands", zone = 139 }, -- Eastern Plaguelands, around Light's Hope Chapel
        { key = "winterspring", zone = 618 }, -- Winterspring, around Everlook
        { key = "silithus", zone = 1377 }, -- Silithus, around Cenarion Hold
        { key = "deathknell", zone = 154 }, -- Undead starting area
        { key = "tirisfal-glades", zone = 85 }, -- Tirisfal Glades, around Brill
        { key = "silverpine-forest", zone = 130 }, -- Silverpine Forest, around the Sepulcher
        { key = "red-cloud-mesa", zone = 220 }, -- Tauren starting area around Camp Narache
        { key = "red-cloud-mesa", zone = 221 }, -- Camp Narache itself (one quest)
        { key = "mulgore", zone = 215 }, -- Mulgore, around Bloodhoof Village
        { key = "undercity", zone = 1497 }, -- Undercity, the Forsaken capital
        { key = "thunder-bluff", zone = 1638 }, -- Thunder Bluff, the tauren capital
        { key = "ragefire-chasm", zone = 2437 }, -- Ragefire Chasm, below Orgrimmar
        { key = "wailing-caverns", zone = 718 }, -- Wailing Caverns, the Barrens
        { key = "shadowfang-keep", zone = 209 }, -- Shadowfang Keep, Silverpine Forest
        { key = "blackfathom-deeps", zone = 719 }, -- Blackfathom Deeps, Ashenvale
        { key = "razorfen-kraul", zone = 1717 }, -- Razorfen Kraul, the Barrens
        { key = "gnomeregan", zone = 133 }, -- Gnomeregan, Dun Morogh
        { key = "scarlet-monastery", zone = 796 }, -- Scarlet Monastery, Tirisfal Glades
        { key = "razorfen-downs", zone = 722 }, -- Razorfen Downs, the Barrens
        { key = "uldaman", zone = 1517 }, -- Uldaman, Badlands
        { key = "zulfarrak", zone = 978 }, -- Zul'Farrak, Tanaris
        { key = "maraudon", zone = 2100 }, -- Maraudon, Desolace
        { key = "sunken-temple", zone = 1417 }, -- The Temple of Atal'Hakkar, Swamp of Sorrows
        { key = "blackrock-depths", zone = 1584 }, -- Blackrock Depths
        { key = "blackrock-spire", zone = 1583 }, -- Blackrock Spire
        { key = "dire-maul", zone = 2557 }, -- Dire Maul, Feralas
        { key = "stratholme", zone = 2017 }, -- Stratholme
        { key = "scholomance", zone = 2057 }, -- Scholomance
        { key = "zulgurub", zone = 1977 }, -- Zul'Gurub, Stranglethorn Vale
        { key = "zulgurub", zone = 19 }, -- Zul'Gurub (outdoor area id)
        { key = "molten-core", zone = 2717 }, -- Molten Core
        { key = "onyxias-lair", zone = 2159 }, -- Onyxia's Lair
        { key = "blackwing-lair", zone = 2677 }, -- Blackwing Lair
        { key = "ruins-of-ahnqiraj", zone = 3429 }, -- Ruins of Ahn'Qiraj
        { key = "temple-of-ahnqiraj", zone = 3428 }, -- Temple of Ahn'Qiraj
        { key = "orgrimmar", zone = 1637 }, -- Orgrimmar, links of chains told in other zones
        { key = "moonglade", zone = 493 }, -- Moonglade, links of the Nightmare and Silithus chains
        { key = "blackrock-mountain", zone = 25 }, -- Blackrock Mountain, links of dungeon chains
        { key = "northshire-valley", zone = 9 }, -- Human starting area, Northshire Valley
        { key = "elwynn-forest", zone = 12 }, -- Elwynn Forest, around Goldshire
        { key = "coldridge-valley", zone = 132 }, -- Dwarf and gnome starting area
        { key = "dun-morogh", zone = 1 }, -- Dun Morogh, around Kharanos
        { key = "shadowglen", zone = 188 }, -- Night elf starting area
        { key = "teldrassil", zone = 141 }, -- Teldrassil, around Dolanaar
        { key = "westfall", zone = 40 }, -- Westfall, around Sentinel Hill
        { key = "loch-modan", zone = 38 }, -- Loch Modan, around Thelsamar
        { key = "darkshore", zone = 148 }, -- Darkshore, around Auberdine
        { key = "redridge-mountains", zone = 44 }, -- Redridge Mountains, around Lakeshire
        { key = "duskwood", zone = 10 }, -- Duskwood, around Darkshire
        { key = "wetlands", zone = 11 }, -- Wetlands, around Menethil Harbor
        { key = "alterac-mountains", zone = 36 }, -- Alterac Mountains, Alliance and neutral quests
        { key = "stormwind-city", zone = 1519 }, -- Stormwind City, the human capital
        { key = "ironforge", zone = 1537 }, -- Ironforge, the dwarven capital
        { key = "darnassus", zone = 1657 }, -- Darnassus, the night elf capital
        -- Class quests QuestieDB files under a class instead of a zone (sort keys); stories set the real zone
        { key = "class-mage", zone = -161 }, -- Mage class quests
        { key = "class-shaman", zone = -82 }, -- Shaman class quests
        { key = "class-hunter", zone = -261 }, -- Hunter class quests
        -- New areas of WoW: Forever (QuestieDB adds their quests through its Forever corrections)
        { key = "mount-hyjal", zone = 616 }, -- Mount Hyjal, unsealed in Forever
        { key = "mount-hyjal", zone = 16848 }, -- Elderwild, a Mount Hyjal subarea (one quest)
        { key = "riverglades", zone = 16591 }, -- Riverglades
        { key = "zephras-isle", zone = 16593 }, -- Zephras Isle, Skyborne starting area
        { key = "shen-dralas", zone = 16651 }, -- Shen'dralas, between Desolace and Feralas
        { key = "darkspear-islands", zone = 16606 }, -- Darkspear Islands, world PvP area
        { key = "city-of-dalaran", zone = 16544 }, -- City of Dalaran, dungeon
        { key = "the-drowned-city", zone = 16550 }, -- The Drowned City, dungeon
        { key = "blackmaw-hold", zone = 16554 }, -- Blackmaw Hold, dungeon
        { key = "ruins-of-lordaeron", zone = 16611 }, -- Ruins of Lordaeron, dungeon
        { key = "alcaz-prison", zone = 16620 }, -- Alcaz Prison, dungeon
        { key = "the-shapers-terrace", zone = 16667 }, -- The Shaper's Terrace, dungeon
        { key = "excavation-site", zone = 16732 }, -- Excavation Site, Wetlands dungeon
        { key = "kroldok-stronghold", zone = 16842 }, -- Krol'dok Stronghold, dungeon
        { key = "hall-of-thanes", zone = 16919 }, -- The Hall of Thanes, dungeon
    },
}
