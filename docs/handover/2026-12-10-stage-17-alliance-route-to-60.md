# Handover stage 17 – Alliance levelling route to level 60

Date: 2026-12-10

## Done

- `data/import.lua` lists Alterac Mountains (36) (PR #132); all other zones were imported in earlier stages.
- Stories in German and English for 489 Alliance quests in 29 zones. Existing Horde stories were not changed.

  | PR | Zones | Quests |
  |---|---|---|
  | #133 | Riverglades | 77 |
  | #134 | Mount Hyjal 39, Moonglade 3, Felwood 14, Winterspring 11 | 67 |
  | #135 | Feralas 39, Desolace 24, Thousand Needles 5, the Barrens 2 | 70 |
  | #136 | Stranglethorn Vale 37, Swamp of Sorrows 6, Blasted Lands 7, Darkspear Islands 7, Silithus 2, Un'Goro 4, Zephras Isle 18 | 78 |
  | #137 | Western Plaguelands 26, Eastern Plaguelands 11, Alterac Mountains 17 | 54 |
  | #138 | Dustwallow Marsh 22, Tanaris 6, Azshara 19, Stonetalon Mountains 18 | 65 |
  | #139 | Badlands 17, Hillsbrad 16, Arathi Highlands 14, Hinterlands 13, Burning Steppes 11, Searing Gorge 7 | 78 |

  The addon now has stories for 3296 quests. With stages 14–16 the Alliance levelling route from level 1 to 60 is told.
- Every text had an independent second review; 152 texts were corrected (mostly invented details removed, unconfirmed
  genders made neutral, German case around placeholders).

## Skipped on purpose (37)

- Exchange and reward quests without a story: Tanaris signet rings of the Brood of Nozdormu (8747–8761), Argent Dawn
  valor-token mantles (5507, 5513, 5517, 5521), Naxxramas insignia turn-ins (9124, 9126, 9128, 9131, 9136, 9141, 9223),
  cloth donations in Alterac (99191–99194), 93862 Crate Return, 96339 Legacy Reward.
- Dead duplicates without giver and ender: 614, 615, 618, 636, 8856, 934.
- Odd one-off rows in zones outside the route (about 35, mostly level 60 in small subzones) were not counted as route.

## Decisions

- German client names: Seenhain, Chillwind-Lager, Sorrow Hill (English), Hammertoe-Grabungsstätte, Festung Angor,
  Horst bei Aerie Peak, Tarrens Mühle, Schlackengrube, Festung Thunder Axe, Mannorocs Koven, Kodofriedhof, das verbrannte
  Tal, Talrendisspitze, Alzzin der Wildformer, sicheren Hafen (lowercase), Bleichborken (German) / Witherbark (English).
- The client mixes "Blackthorne-Pakt" and "Schwarzdornpakt" (Mount Hyjal); new texts use the form of their own quest.
- 96674 uses zone 616 because the Elderwild subzone 16848 has no name in the lists.

## Open

- Alliance capitals, class quests, dungeons, events, professions, battlegrounds; Horde class quests, events, professions,
  battlegrounds.
- No release yet (Sean, 2026-12-10). Not tested in game.
