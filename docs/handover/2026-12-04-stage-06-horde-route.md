# Handover stage 06 – Parchment design and the Horde levelling route

Date: 2026-12-04

## Done

- Reading window (PR #22): parchment design with own textures (`tools/make_media.py` draws a ragged parchment
  sheet and an ink divider from noise; no game or third-party art), ink tabs with an underline for the open tab,
  and the client's book fonts (`QuestFont`, `QuestTitleFont`) with a fallback. Without the textures the window
  falls back to a plain colour.
- QuestieDB import extended along the Horde route up to Feralas (PRs #21, #24, #25).
- Stories in German and English, 479 quests in twelve zones:

  | Zone | Quests | PR |
  |---|---|---|
  | Stonetalon Mountains, Ashenvale | 29 + 24 | #23 |
  | Hillsbrad Foothills | 39 | #26 |
  | Thousand Needles, Arathi Highlands | 59 + 35 | #27 |
  | Dustwallow Marsh | 35 | #28 |
  | Desolace | 35 | #29 |
  | Stranglethorn Vale | 83 | #30 |
  | Badlands, Swamp of Sorrows | 23 + 18 | #31 |
  | Feralas | 39 | #32 |
  | Tanaris | 60 | #33 |

  With the earlier zones the addon now has stories for 617 quests.
- Every zone had at least one independent second review (large zones two, one per half) against the Wowhead
  classic quest texts, QuestieDB facts, the German client's names, NPC genders, spoilers and language. Their
  findings were applied before the texts were marked `checked`.

## Decisions

- Repeatable turn-ins and reputation or item exchanges with nothing to tell get no story (for example the Tanaris
  egg grades, the Brood of Nozdormu ring paths, Steamwheedle repeats). Giverless duplicates (STV 615/618) and
  pure object clicks covered by the previous quest (Badlands 779/795) are skipped too.
- Where a placeholder would render the wrong German case (`{npc:}` and `{item:}` render the nominative), the
  client's name is written out in the right form. A typo in the client's NPC name ("Sicherheitchef") is not
  copied; the spelling of the client's quest objectives is used.
- A quest that QuestieDB files outside a zone but that is told in it (Feralas 2981, 3380) lives in that zone's
  folder.
- German keeps the client's English proper names (Deathwing, Hammerfall, Brackenwall, Booty Bay); places with no
  client name are described instead of translated.

## Not tested

- Everything in the real WoW: Forever client, including the new textures and fonts.

## Follow-up

- Some texts write names out instead of using placeholders (see decisions); turning them into placeholders would
  need declined forms in the name lists.
- Horde chain quests that start in these zones but are sorted under dungeons or raids (Zul'Farrak, Zul'Gurub,
  Molten Core, Blackwing Lair, Dire Maul) have no stories yet.

## Next stage (proposal)

The remaining Horde levelling zones from level 45: Hinterlands, Searing Gorge, Azshara, Felwood, Un'Goro Crater,
Western and Eastern Plaguelands, Burning Steppes, Winterspring, Silithus; or a first in-game test round.
