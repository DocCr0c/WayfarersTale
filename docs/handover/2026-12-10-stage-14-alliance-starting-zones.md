# Handover stage 14 – Alliance starting zones

Date: 2026-12-10

## Done

- `data/import.lua` lists the Alliance starting areas and their home zones: Northshire Valley (9), Elwynn Forest (12),
  Coldridge Valley (132), Dun Morogh (1), Shadowglen (188), Teldrassil (141). The re-import with the same QuestieDB
  commit (7093442) only added rows (PR #114). The area key `northshire-valley` matches its zone intro file.
- Stories in German and English for 199 Alliance quests:

  | Area | Quests | PR |
  |---|---|---|
  | Northshire Valley | 12 | #115 |
  | Elwynn Forest | 62 | #115 |
  | Coldridge Valley | 13 | #116 |
  | Dun Morogh | 52 | #116 |
  | Shadowglen | 14 | #117 |
  | Teldrassil | 46 | #117 |

  The addon now has stories for 2395 quests.
- Every text had an independent second review (facts, placeholders, German client place names, du form, spoilers,
  length). 47 texts were corrected.

## Scope and count

Counted from QuestieDB Forever with its Forever corrections, with the dynamic corrections run as Alliance: one-time
quests whose race mask includes an Alliance race (or none), without class quests and without quests missing from the
German client traces. Skipped: repeatable quests and 934 "Crown of the Earth" (no giver or ender, dead duplicate of
7383). Gnomes have no own starting area in Forever (they share Coldridge Valley); Zephras Isle (Skyborne, both
factions) was already done in stage 11.

## Decisions

- German place names follow the client's quest texts: Abtei von Nordhain (one client text says "Nordshire"),
  Goldhain, Graufelsbau (Grizzled Den; quest 313's title says "Der altgediente Bau"), Steinbruch Gol'Bolar,
  Dorf Starbreeze, Volksmiliz. Places without a confirmed German name are described (Ironband's Compound,
  Shadowthread Cave).
- Names without an ID in the name lists (Garrick Padfoot, Grik'nir, Thunder Applejack, quest start items) are written
  out in plain words.

## Open

- Alliance capitals (Stormwind 130, Ironforge 47 plus 68 class quests, Darnassus 25) and the next zones (Westfall 51,
  Loch Modan 46, Darkshore 80, Redridge Mountains 42), counted the same way.
- Not tested in game.
