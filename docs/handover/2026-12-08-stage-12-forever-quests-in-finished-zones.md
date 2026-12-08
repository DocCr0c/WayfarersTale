# Handover stage 12 – Forever quests in zones that already had stories

Date: 2026-12-08

## Done

- Stories in German and English for 256 quests that WoW: Forever added to zones that already had stories. The old
  import read only QuestieDB's raw tables and never saw them; since PR #80 the import also reads the Forever
  correction providers, which brought them in.

  | Zones | Quests | PR |
  |---|---|---|
  | Durotar, Orgrimmar, the Barrens (2 in Stonetalon) | 47 | #93 |
  | Mulgore, Thunder Bluff, Silverpine, Undercity, Hillsbrad, Stonetalon, Thousand Needles | 45 | #94 |
  | Tirisfal Glades, Stranglethorn Vale, Arathi Highlands | 44 | #95 |
  | Azshara, Felwood, Winterspring (single quests in Orgrimmar, Blasted Lands, Burning Steppes) | 45 | #96 |
  | Desolace, Feralas, Tanaris, Dustwallow Marsh, Razorfen Downs, Maraudon | 40 | #97 |
  | Blasted Lands, Swamp of Sorrows, Plaguelands, Badlands, Un'Goro, Blackrock, Hinterlands, Dire Maul | 35 | #98 |

  The addon now has stories for 2065 quests.
- Every text had an independent second review (Wowhead Forever quest page, QuestieDB facts, client names, NPC
  genders, spoilers, Horde perspective, language) and was checked against the neighbouring stories (chain links,
  same quest giver). About 75 texts were corrected.

## Scope and count

Counted as in stage 11 (Horde race mask, or no mask and a Horde-friendly giver; no class quests, no repeatables):
353 one-time quests without a story in zones with stories. 258 were kept, 256 got a story.

Skipped:

- 45 quests the German client traces never saw (taken as Season of Discovery leftovers): the 36 Feralas and
  Hinterlands "Mission" quests of the Field Captains, 79098, 78917, 84555, 79953, 81951, 95819, 95820, 95821, 96383.
- 33 library book turn-ins to Owen Thadd and 8 to Oran Snakewrithe (Undercity), 4 cloth donations (Mulgore),
  5 trades of goods (Legacy Reward, "In Demand", "Show Me the Money!"), 93862 (crate for reputation), 81570
  (duplicate of 1203).

## Decisions

- `zone` is QuestieDB's zone of each quest, so the stories sit in the existing zone folders.
- Season of Discovery quests that the German Forever client traces do show (Skonk's recipes in Arathi, Hemet
  Nesingwary's "Terror of the Desert Skies", the Desolace bandits) are treated as Forever quests and got stories.
- Riding quests ("Your First Riding …", "Learning to Ride", "Swift as the Wind", "An Epic Ride") got short stories
  from the trainers' people's point of view.
- Client spellings kept as in the neighbouring stories where the new Forever objectives differ ("sicheren Hafen",
  "Stonard", "Witherbark", "Beren's Peril").
- NPC 11718: the enUS name list says "Sar Browneye", the Forever quest pages "Sarna Brownhorn"; the English texts
  of 97264 and 97404 write "Sarna Brownhorn" out, German keeps the placeholder (Sarna Braunhorn).

## Not tested

- Everything in the real WoW: Forever client.

## Follow-up

- Still open by decision: class quests, events, battlegrounds, professions, repeatables.
