# Handover stage 16 – Alliance route: Duskwood, Wetlands, Ashenvale

Date: 2026-12-10

## Done

- `data/import.lua` lists Duskwood (10) and Wetlands (11); Ashenvale was imported before. The re-import with the same
  QuestieDB commit (7093442) only added rows (PR #126).
- Stories in German and English for 195 Alliance quests:

  | Area | Quests | PR |
  |---|---|---|
  | Duskwood | 80 | #127 |
  | Wetlands | 64 | #128 |
  | Ashenvale (Alliance side) | 51 | #129 |

  The addon now has stories for 2807 quests.
- Every text had an independent second review; 32 texts were corrected.

## Scope

Same rules as stages 14 and 15. Nothing was skipped. Duskwood 228 (Mor'Ladim) has spoiler 1, because the quest itself
reveals who he is.

## Decisions

- German client names: Worgs (worgen), die Flying Osprey, Hauptmann (Captain Stoutfist), Wildhammer-Zwerge, Schattenrat,
  Krieg der drei Hämmer, Alte Götter, Hafen von Menethil, Burg Menethil, Thelgenfelsen, Grüner Gürtel, Zuflucht
  (Refuge Pointe), Forest Song (the client also says "Schrein von Aessina" in 1022, 1031, 1032; kept Forest Song),
  Silberwindzuflucht, Mystralsee, Warsongschlucht.
- "Dämonenseele" (98223) is not in the client data; kept as the usual German name of the Demon Soul.

## Open

- Alliance levelling zones from about level 25 (see the stage 15 handover and the count of 2026-12-10), Alliance capitals,
  class quests, dungeons, events, professions, battlegrounds.
- No release yet (Sean, 2026-12-10). Not tested in game.
