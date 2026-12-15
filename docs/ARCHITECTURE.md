# Architecture – Wayfarer's Tale

As of 2026-12-04, during stage 4 (reading window, Durotar). Based on the concept of 2026-12-04 in the project Drive.

## Overview

```
Core (always loaded, small)
├─ Event bus (CallbackHandler-1.0)
├─ Focus resolver: asks sources in fixed priority, the first quest in the quest log wins
├─ Data interface: GetNarrative, GetTeaser, GetChain, GetEntity
├─ Per-character history
├─ Adapter registry (optional integrations, drop out silently)
├─ Reading window: story of the focus quest beside the quest log, journal, settings
├─ Zone introductions: a note on first entering a zone
└─ /wft, /wft tagebuch, /wft gebiet, /wft optionen, /wft status, /wft selftest

Adapters (WayfarersTale/Adapters/): RestedXP, Questie, Polestar
Language packs: WayfarersTale_Data_deDE, _enUS (load on demand)
```

## Focus resolver

| Priority | Source | From | Status |
|---|---|---|---|
| 100 | `selection` | selected quest, only while the quest log is open | core |
| 80 | `restedxp` | quest of the current guide step that is in the log (turn-in before complete) | adapter |
| 60 | `questie` | quest whose objectives progressed last (`Questie.API.RegisterForQuestUpdates`) | adapter |
| 50 | `polestar` | quest of the target Polestar's arrow shows (`Polestar.Nav.API.Target`) | adapter |
| 40 | `watch` | super-tracked or first tracked quest | core |
| 20 | `recent` | last accepted quest still in the log | core |

A source that throws is skipped. A quest only counts while it is in the quest log.
Game events are coalesced (one recalculation per 0.05 s).

## Event bus

| Event | Payload | Fired by |
|---|---|---|
| `QUEST_FOCUS_CHANGED` | questID or nil, source | core |
| `QUEST_ACCEPTED` | questID | core |
| `QUEST_TURNED_IN` | questID | core |
| `TAXI_STARTED`, `TAXI_ENDED` | – | core |
| `DATA_LOADED` | locale | core |
| `GUIDE_STEP_CHANGED` | step or nil: `{ guide, index, accept = {ids}, complete = {ids}, turnin = {ids} }` (a copy) | RestedXP adapter |

Subscribe: `ns.RegisterCallback(owner, ns.Events.FOCUS_CHANGED, fn)`.

## Adapters

Each adapter registers with `ns.Adapters:Register(name, { addon, Enable, Check })`. `Enable` runs once the
addon is loaded; if it throws, only that adapter is off (state `error`). `Check` (optional) tells `/wft selftest`
whether the foreign API still looks as expected. Adapters only read and never pass foreign tables on.

- **RestedXP** (`RXPGuides`, CC BY-NC-SA, runtime only): its AceAddon object (`LibStub("AceAddon-3.0")
  :GetAddon("RXPGuides")`) for `currentGuide` and `GetGuideProgress()`, and its AceEvent messages for WeakAuras
  (`RXP_STEP_ACTIVATED`, `RXP_STEP_DEACTIVATED`). These are RestedXP internals, not a promised API: the
  self-test checks them. Fires `GUIDE_STEP_CHANGED` and stores the guide name as `section` in the history.
- **Questie** (`Questie`, runtime only): only `Questie.API`, which Questie documents as stable. It names no current
  quest, so the focus is the quest whose objectives progressed last, once `Questie.API.isReady`.
- **Polestar** (`Polestar`, GPL-3.0): its versioned APIs only: `Polestar.API` version 1 (`On("STEP_CHANGED")`,
  `On("GUIDE_CHANGED")`) and `Polestar.Nav.API` version 1, minor 1 (`Target().quest`). `Follow` is not used, since it
  makes Polestar sample positions for us.

## Language packs

A pack is its own addon `WayfarersTale_Data_<locale>` (load on demand) and registers with
`WayfarersTale.RegisterDataPack(locale, { quests = {...}, entities = {...}, zones = {...} })`; `zones` maps a zone
name to its introduction (`Data:GetZoneIntro(name)`).
Fields per quest: `narrative` (required), `teaser`, `chain` (`prev`, `next`, `part`, `total`), `zone`,
`spoiler` (0–2), `review` (`draft`/`checked`). Checked by `Data.ValidateQuest`, both in the self-test and in the
build script, so both agree on the format.

Packs are built by `tools/build.lua` from one source file per quest (`data/quests/`) and name lists per language
(`data/names/`, on top of names imported from QuestieDB); texts use placeholders like `{npc:3143}`.
Authors (`by`) and sources stay out of the packs and only feed `CREDITS.md`. Details: `data/README.md`.

Language order: client language, then German, then English (`enGB` → `enUS`). Only German and English are supported.

## Reading window

`WayfarersTale/Window.lua`, built on first use (`Window:Ensure`). Three tabs: story (focus quest, or a quest
picked in the history until the focus changes), journal (the newest 300 history entries, see below) and settings. It opens beside the quest
log while that is shown (anchored to its outermost frame, the world map on retail-style clients) and closes with it;
opened with `/wft` it stands on its own, can be dragged, and keeps its position.

Look: a sheet of aged parchment with a ragged, singed edge, an ink divider under the title, tabs written in ink
(the open one underlined) and the client's book fonts (`QuestTitleFont`, `QuestFont`) where it has them. The
textures in `WayfarersTale/Media/` are our own: `tools/make_media.py` draws the parchment and the divider,
`tools/make_icon.py` the wax seal logo (`Icon.tga` for the TOC's `IconTexture`, `docs/media/logo.png` for the
README and the CurseForge page), all from noise and simple shapes (GPL like the rest; nothing from the game or
other addons). If a texture does not load, the window falls back to a
plain parchment colour and hides the divider.

Settings per character in `WayfarersTaleCharDB.settings`: `attach` (open beside the quest log, default on),
`size` (story text 12/14/16 pt, default 14), `point` (position when standing alone). Broken values are reset.

If the client lacks a template or method the window needs, building fails once, the window stays off, `/wft` says so
and the self-test names the reason; focus, history and adapters keep working.

## Zone introductions

`WayfarersTale/Zones.lua`. On `PLAYER_ENTERING_WORLD`, `ZONE_CHANGED_NEW_AREA` and `ZONE_CHANGED` it waits 5 s
(the client's zone banner fades), then looks up the subzone, then the zone (`GetSubZoneText`, `GetRealZoneText`)
with `Data:GetZoneIntro` and shows the first one this character has not seen in a parchment note at the top of
the screen (look shared with the reading window via `Window.Ink`). One note at a time; not during combat or a
flight (asked again on `PLAYER_REGEN_ENABLED` and `TAXI_ENDED`); hidden when combat starts; closes after 45 s
unless the mouse is over it. Seen zones: `WayfarersTaleCharDB.zones[name] = time`; switch: `settings.zoneIntro`.

## Journal

The history tab reads as a journal (`Window:UpdateHistory`): one chapter per zone, the zone with the latest entry
first. A chapter is the zone the player stood in when accepting (`entry.zone`), else the quest's zone from the pack,
else "On the road"; names are compared like zone introductions (`Data.ZoneKey`), and the client's spelling wins.
Each chapter shows its first and last date, "n of m turned in", the zone introduction if there is one, then its
quests in the order they happened (click: story).

## History

`WayfarersTaleCharDB.history`: one entry per quest (`id`, `state` = `active`/`done`/`missed`, `at`, `title`, `zone`,
later `section` for the guide chapter). At most 1000 entries; the oldest drop out.

## Platform

Target is WoW: Forever (client 1.60.1, Interface 16001, retail-style API). The core uses the same API as retail and
does not block it, but retail quest data differs (reworked zones), so retail comes after Forever.

## Tests

- `busted`: WoW stand-in in `spec/helpers/wow.lua` loads the files in TOC order. Covered: focus priority, events,
  history, packs and fallback, all eight combinations of RestedXP, Questie and Polestar (imitated APIs in
  `spec/helpers/addons.lua`), addons present without their APIs, APIs changing at runtime,
  self-test and commands, reading window (tabs, focus, history, quest log, settings, missing templates), build script, QuestieDB import, committed packs.
- `luacheck` for style and accidental globals; `lua5.1 tools/build.lua --check` for story data.
- In game: `/wft selftest` (9 checks, including whether the reading window can be built; lists the integrations and runs each adapter's interface check). The real Forever client has not been tested yet.
