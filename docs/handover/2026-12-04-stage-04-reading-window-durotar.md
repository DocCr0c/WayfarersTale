# Handover stage 04 – Reading window and Durotar

Date: 2026-12-04

## Done

- Reading window (`WayfarersTale/Window.lua`, PR #15): story of the focus quest beside the quest log, history
  (click a quest to read its story), settings (open beside the quest log, text size). `/wt` opens it,
  `/wt verlauf`/`history` and `/wt optionen`/`options` open its tabs, `/wt status` keeps the chat status.
  Self-test has a ninth check: can the window be built.
- Durotar data (PR #16): QuestieDB import extended to Durotar (AreaTable 14, 31 quests), zone names for the stories
  in three languages, deterministic chain completion in the importer.
- Durotar stories: 29 quests in German (own texts, "du", teaser), English and Spanish (own texts after QuestLore
  by Alejandro Sena, MIT). An independent second pass checked sense, facts against Wowhead classic, lore, spoilers
  and language; its findings were applied, then the texts were marked `checked`.

## Decisions

- The window draws its parchment look only from a colour fill and the client's tooltip border: no own images and
  nothing from other addons. A polished design is a later stage.
- Settings stay per character in `WayfarersTaleCharDB` (no second global saved variable).
- The window is built on first use and fails alone: a missing template switches off only the window.
- `/wt` now opens the window; the former chat status moved to `/wt status`.
- Importer: when several quests lead to the same quest, its previous quest stays empty unless the story source
  names it (`788.lua` names 4641; 787 is the optional lore quest).
- Durotar quests without a story: 7664 and 7665 (raptor mount replacement at level 60, no story to tell).
- Names of places, creatures and factions in German follow what this client uses (QuestieDB deDE): English proper
  names such as "Burning Blade" or "Orgnil Soulscar" stay English.

## Not tested

- Everything in the real WoW: Forever client, in particular the window's templates (`BackdropTemplate`,
  `UIPanelScrollFrameTemplate`, `UICheckButtonTemplate`, `UIPanelButtonTemplate`, `UIPanelCloseButton`) and its
  position beside the quest log (anchored to the world map's outer frame).

## Next stage (proposal)

Interface texts in Spanish (they fall back to German today), then the next zone of the orc and troll path
(The Barrens) or the RestedXP extras (accept preview, "what next").
