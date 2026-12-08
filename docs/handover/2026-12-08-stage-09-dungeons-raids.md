# Handover stage 09 – Horde dungeon and raid quests

Date: 2026-12-08

## Done

- QuestieDB import extended to 23 dungeon and raid areas (PR #64), with zone names in both lists. The importer
  no longer decides "list or map" with the length operator; sparse ID tables used to come out as `{}`.
- Stories in German and English, 191 quests:

  | Group | Quests | PR |
  |---|---|---|
  | Ragefire Chasm, Wailing Caverns, Shadowfang Keep, Blackfathom Deeps, Razorfen Kraul, Gnomeregan | 40 | #65 |
  | Scarlet Monastery, Razorfen Downs, Uldaman, Zul'Farrak, Maraudon, Temple of Atal'Hakkar | 47 | #66 |
  | Blackrock Depths, Blackrock Spire | 47 | #67 |
  | Dire Maul, Stratholme, Scholomance | 43 | #68 |
  | Zul'Gurub, Molten Core, Onyxia's Lair, Blackwing Lair, Ahn'Qiraj | 14 | #69 |

  The addon now has stories for 1347 quests.
- Every group had an independent second review (Wowhead classic quest text, QuestieDB facts, Forever deDE client
  names, NPC genders, spoilers, language); its fixes are applied and the texts are marked `checked`.

## Decisions

- Out of scope: class quests (ZG and AQ class tokens, Dire Maul class books), Naxxramas (material and armour
  steps, not imported), Alliance-only quests and lead-ins.
- No story for repeatable exchanges (coins, bijous, honor tokens, Zanza enchantments, Qiraji armaments, Thorium
  Brotherhood favours, Libram exchanges, Gordok and Knot repeats, dragon scales). One-time intros such as
  "A Bijou for Zanza" get one.
- Hand-set chain links where the import had the Alliance lead-in or only one side: 6981 → 3369, 8945 after 8930.
  2770 keeps the imported Alliance-only previous quest 2769 (it has no story, so the chain view does not show it).
- This client's German keeps "Ironforge" (never "Eisenschmiede"), "Searingblade", "Hurley Pestatem",
  "Pip Quickwit", "Lord Schlangenzunge", "Ramstein der Verschlinger"; the Forever deDE traces win over the
  plain lookup lists.
- Quests filed under a raid but played elsewhere (8181 in Tanaris, 8227 in Dustwallow, 8802 in the Caverns of
  Time) keep the raid's zone, as QuestieDB files them.

## Not tested

- Everything in the real WoW: Forever client.

## Follow-up

- Existing western-plaguelands/5462 writes "Hoffnung des Lichts" for Light's Hope Chapel; check the client name.
- Earlier zone texts may use "Eisenschmiede"; this client says "Ironforge".
- Chain steps without stories still break some chains: Valthalak amulet lead-ins (8962–8965, 8985–8988, 8994),
  5727 (Thrall/Neeru), 3906 (Pyron), 4941, 1109's Kraul lead-in, 7508's earlier Quel'Serrar steps are written to
  stand alone.
- Still open: class quests, the new Forever areas, events, battlegrounds, professions.
