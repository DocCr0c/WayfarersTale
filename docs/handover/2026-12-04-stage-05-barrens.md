# Handover stage 05 – The Barrens

Date: 2026-12-04

## Done

- Spanish removed (PR #18): the addon is German and English only. Language fallback: client language, then German,
  then English.
- Barrens data (PR #19): QuestieDB import extended to the Barrens (AreaTable 17).
- Barrens stories: 96 Horde and neutral quests in German (own texts, "du", teaser) and English (own texts after
  QuestLore by Alejandro Sena, MIT). Two independent second passes checked sense, facts against Wowhead classic and
  the QuestieDB deDE quest texts, lore, spoilers and language; their findings were applied, then the texts were
  marked `checked`.
- German place names follow the client: Crossroads, Sen'jin, Camp Taurajo, Thunder Bluff, Ratchet, Ashenvale,
  Booty Bay stay English; Brachland, Klingenhügel, Echoinseln, Steinkrallengebirge are German. Valley of Trials and
  Durotar texts were adjusted to match (786, 805, 823, 842).

## Decisions

- Scope: Barrens quests open to the Horde (Horde mask, neutral, or Horde race masks). 3370 (Alliance only) and
  9267 are left out.
- German texts avoid the genitive with zone placeholders ("im {zone:17}", not "des {zone:17}"), because the
  client names have no genitive form.
- English texts use US spelling.

## Not tested

- Everything in the real WoW: Forever client.

## Follow-up

- Several Barrens texts write creature and NPC names out (for example Barak Kodobann, Verog, Isha Awak) instead
  of using placeholders. The spellings match the client; turning them into `{npc:ID}` placeholders is optional.

## Next stage (proposal)

The next Horde zones by level: Stonetalon Mountains and Ashenvale, or the reading window's polished design.
