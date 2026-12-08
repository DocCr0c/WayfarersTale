# Handover stage 08 – Undead and Tauren starting zones and capitals

Date: 2026-12-08

## Done

- QuestieDB import extended to Deathknell, Tirisfal Glades, Silverpine Forest, Red Cloud Mesa (with Camp
  Narache), Mulgore, Undercity and Thunder Bluff, plus the client's zone names for the new areas (PR #55).
- Stories in German and English, 169 quests:

  | Area | Quests | PR |
  |---|---|---|
  | Deathknell, Tirisfal Glades | 13 + 31 | #58 |
  | Silverpine Forest | 42 | #59 |
  | Red Cloud Mesa, Mulgore | 12 + 25 | #60 |
  | Undercity, Thunder Bluff | 19 + 27 | #61 |

  The addon now has stories for 1156 quests: the three Horde starting regions, both capitals' one-time quests
  and the Horde levelling route to level 60.
- The zone introductions for these areas came in PR #56.
- Every area had an independent second review against the Wowhead classic quest texts, QuestieDB facts, the
  German client's names, NPC genders, spoilers and language. Its findings were applied before the texts were
  marked `checked`.

## Decisions

- City quests that are links of chains told in other zones (Zamah 1064–1086, Zinge 232–864, the Uldum discs,
  the Prodigal Lich's 357) now close those chains; the texts were written to read on from the existing chapters.
- Hand-set `chain` links only where the import knew the link from one side only or had it wrong (Mulgore 747,
  748, 754–759, 763, 771; Silverpine 443 follows 439, not 438, as in Wowhead's series).
- Skipped: cloth donations, Additional Runecloth, New Kodo replacements, repeatable turn-ins (3804, 4561, 4661),
  repeatable object steps inside 409 (410, 431).
- German keeps the client's English names (Deathknell, Brill, Pyrewood, Bloodhoof, Camp Narache, Red Cloud Mesa).
  Places without a confirmed German client name (Agamand Mills, Balnir Farmstead, Garren's Haunt, Shadowfang Keep,
  the Greymane Wall, Lake Lordamere) are described instead of translated.

## Not tested

- Everything in the real WoW: Forever client.

## Follow-up

- 854 "Journey to the Crossroads" is filed under Mulgore (zone 215) although Kirge Sternhorn stands in Camp
  Taurajo.
- "Quel'Danil" is written "Quel'Danil-Hütte" in Undercity 2995 and "Jagdhütte Quel'Danil" in the Hinterlands.
- Still open: class quests, Horde dungeon and raid chains, the new Forever areas, events, battlegrounds,
  professions.
