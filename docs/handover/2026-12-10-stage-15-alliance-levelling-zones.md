# Handover stage 15 – Alliance levelling zones (level 10–20)

Date: 2026-12-10

## Done

- `data/import.lua` lists Westfall (40), Loch Modan (38), Darkshore (148) and Redridge Mountains (44). The re-import
  with the same QuestieDB commit (7093442) only added rows (PR #120).
- Stories in German and English for 217 Alliance quests:

  | Area | Quests | PR |
  |---|---|---|
  | Westfall | 51 | #121 |
  | Loch Modan | 46 | #122 |
  | Darkshore | 79 | #123 |
  | Redridge Mountains | 41 | #124 |

  The addon now has stories for 2612 quests.
- Every text had an independent second review; 49 texts were corrected (German plurals after placeholders, zone
  placeholders, unconfirmed names described, wording).

## Scope

Same rules as stage 14: one-time quests an Alliance character can get, without class quests and without quests
missing from the German client traces. Nothing was skipped. 961 "Onu is meditating" (no ender, no objective) is kept.

## Decisions

- German client names: Seenhain (Lakeshire; "Kammwacht" is a different Forever place), Späherkuppe, Moonbrook
  (English), Todesminen, Immerruhsee, Burg Steinwacht, Dunkelhain, Weitschreiter-Lodge, Stonewroughtdamm, Dun Modr,
  Hain der Uralten, Meistergleve, Cliffspring, Moonkin (English), Zephyrium (seaforium).
- 86613: the objective text names Magmar Fellhew, the imported ender is Prospector Ironband; the story follows the ender.

## Open

- Counted on 2026-12-10: Alliance levelling zones from level 20 (Duskwood 80, Wetlands 64, Ashenvale 51, the
  Alliance side of Riverglades 77 and Mount Hyjal 38, ...), Alliance capitals (202), Alliance class quests, dungeons,
  events, professions, battlegrounds; on the Horde side class quests, events, professions, battlegrounds.
- Not tested in game.
