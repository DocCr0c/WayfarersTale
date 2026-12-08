# Handover stage 10 – Remaining quests in zones with stories

Date: 2026-12-08

## Done

- QuestieDB import extended to Orgrimmar, Moonglade and Blackrock Mountain (PR #73), only so that chain links
  QuestieDB files there get facts and names. Zone names "Moonglade" and "Blackrock" (German client) added.
- German names in the early zones checked against the client traces (PR #74): Darkspear, Noboru der Knüppel,
  die Brüder Brassbolt, Jagdhütte Quel'Danil, Kapelle des hoffnungsvollen Lichts, Janice Teufelsstein, Deathwing,
  Szepter. About 150 written-out names were checked; the rest already matched the client.
- Stories in German and English, 57 quests:

  | Group | Quests | PR |
  |---|---|---|
  | Orgrimmar and Moonglade links, Booty Bay, Tanaris, Arathi, Thousand Needles | 24 | #75 |
  | Blackrock and Valthalak chain links, Onyxia attunement steps, Spectral Chalice | 18 | #76 |
  | Silithus (Scepter, Anachronos, Twilight's Hammer) and the Nightmare chain | 15 | #77 |

  The addon now has stories for 1404 quests.
- Every group had an independent second review (Wowhead classic quest page, QuestieDB facts, client names, NPC
  genders, spoilers, language, neighbouring chapters); its fixes are applied and the texts are marked `checked`.

## Scope and count

The count of 08.12. ("about 480 remaining quests in finished zones") was too high. Counted again from QuestieDB
Forever (Horde races or none, no class): the zones with stories, together with the missing links of chains told
there, held 107 one-time quests without a story plus about 230 repeatable ones. The 57 stories (56 one-time quests
and 1191) cover every one-time quest with something to tell, including chain links that QuestieDB files under
Orgrimmar, Moonglade, Blackrock Mountain, Booty Bay or Alcaz Island.

Skipped (no story), 51 one-time quests and all other repeatable ones:

- Cloth donations (Undercity, Thunder Bluff), Outrider care packages (Ashenvale), Argent Dawn mantle exchanges,
  Superior Armaments, Silithus supply turn-ins (Desert Survival Kits, Boots, Grinding Stones, Scrying Materials).
- Naxxramas attunement and armour quests (out of scope since stage 9), the Brood of Nozdormu ring paths
  (decision of stage 6), STV 615/618 (giverless duplicates), 636 (not obtainable), 1318 (duplicate of 7703),
  5103 (blacksmithing).
- Repeatables: reputation and item exchanges, bounties, Craftsman's Writs, buffs, teleports (3503, 3421).
  Exception: 1191 Zamek's Distraction is marked repeatable but is a one-time story step; it got a story.

## Decisions

- Quests are filed by QuestieDB's zone (new folders orgrimmar, moonglade, blackrock-mountain). Not imported ones go
  to the folder of the place where they are played: 3721 in stranglethorn-vale (zone Booty Bay), 8970 in
  blackrock-mountain (Bodley gives and takes it), 8734 in moonglade.
- Hand-set chain links: 8961 after 9032 (import had the Alliance twin 8960); 8985–8988 after 8970, imported next
  kept; 8734 between 8733 and 8735.
- German client names confirmed: "Darkspear" (never "Dunkelspeer"), "im Blackrock", "Etrigg", "Insel Alcaz",
  "Teufelssteinfeld", "Kapelle des hoffnungsvollen Lichts" (the client's 5462 objective says "Hoffnung des
  Lichts"; the majority form wins). "Deathwing" stays English as in the rest of the project.

## Not tested

- Everything in the real WoW: Forever client.

## Follow-up

- Quests not imported have no title in the packs (8734, 3721, 8970, as before 8307 and 8461); the game shows its
  own title.
- Still open by decision: Orgrimmar's own quests (cities), class quests, the new Forever areas, events,
  battlegrounds, professions.
