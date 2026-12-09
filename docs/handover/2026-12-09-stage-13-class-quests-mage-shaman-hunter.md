# Handover stage 13 – Class quests: mage, shaman, hunter

Date: 2026-12-09

## Done

- QuestieDB files most class quests under a class sort key instead of a zone, so the import never saw them.
  `data/import.lua` now lists the sort keys of mage (-161), shaman (-82) and hunter (-261); the re-import with the
  same QuestieDB commit (7093442) only added rows (PR #101). New zone name: Alterac Mountains (`zone:36`,
  "Alteracgebirge") for Bath'rah the Windwatcher.
- Stories in German and English for 131 Horde class quests, in `data/quests/class-<class>/`:

  | Class | Quests | PR |
  |---|---|---|
  | Mage | 36 | #102 |
  | Shaman (56 one-time, 4 repeatable Saptas) | 60 | #103 |
  | Hunter | 35 | #104 |

  The addon now has stories for 2196 quests.
- Every text had an independent second review (Wowhead Forever quest page, QuestieDB facts, client names, NPC
  genders, spoilers, Horde perspective, language). 40 texts were corrected, mostly unconfirmed genders, German case
  around placeholders and small invented details.

## Scope and count

Counted from QuestieDB Forever with its Forever corrections: quests with the class in their class mask and a race mask
that includes a Horde race (or none). Skipped on purpose:

- Raid tokens (Zul'Gurub, Ruins and Temple of Ahn'Qiraj, Naxxramas, Atiesh), the tier 0.5 set quests in Orgrimmar
  (Mokvar, Anthion Harmon), the Dire Maul class books (7500, 7503, 7505), the Winter Veil gifts (8767, 8788).
- "Armaments of War" (8377, 8380, 8381): Cenarion Circle rewards of the AQ war effort, not class stories.
- Undercity library quests for mages (82084, 97286), as in stage 12.
- 97169 "The Darkreaver Menace" and 94494 "Call of Water": Alliance copies (Eldrun Stormbreaker in Ironforge).

## Decisions

- Class quests go to `data/quests/class-<class>/`; `zone` is where the quest is picked up (the trainer's zone), the
  starting-area letters use the starting-area zone of the neighbouring stories (Valley of Trials, Deathknell, Red
  Cloud Mesa).
- Race variants of the same quest share their wording and only change trainer, place and beasts.
- Multi-class quests: "Stalk With The Earthmother" (76156, 76160, 76240) sits with the hunters and is written for any
  tauren; "The Gift of Skysight" (92598) sits with the shamans and is written class-neutral.
- Quest-starting items are not imported, so their names are written out instead of placeholders.
- Client spellings: "Grimmhauer" (Razormane), "Scharlachroter Kreuzzug"/"Scharlachrotes Kloster" (the client has no
  "Bruderschaft"), "auf der Insel Zephras" (never "im"). Skywall has no German client name ("im Reich des Windes").

## Not tested

- Everything in the real WoW: Forever client.

## Follow-up

- Other classes are still open: warlock, paladin (undead in Forever), rogue, warrior, druid, priest.
- Gender unconfirmed (texts avoid pronouns): Canaga Earthcaller, Uthel'nay, Kil'hala, Enyo, Sanath Lim-yo, Cain
  Firesong, Lydros, Rorian, Telf Joolam, Ventaari Brightwish, Xanis Flameweaver, Swart, Narm Skychaser, Rau
  Cliffrunner, Alaana Stormwalker, Jen'shan, Lanka Farshot, Kary Thunderhorn, Sian'dur, Boarton Shadetotem.
