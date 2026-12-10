# AGENTS.md – Wayfarer's Tale

Lua 5.1 addon for WoW: Forever (Interface 16001, retail-style API: `C_QuestLog`, `QuestMapFrame`).
Read CONTRIBUTING.md first; its rules apply to agents too.

## Commands

```bash
luacheck .   # lint (config: .luacheckrc)
busted       # tests in spec/, WoW stand-ins in spec/helpers/wow.lua
lua5.1 tools/build.lua --check  # story sources valid, generated packs up to date
```

All three must pass before a pull request. Commit and PR titles use the prefixes from CONTRIBUTING.md,
at most 60 characters.

## Structure

```
WayfarersTale/WayfarersTale.toc  load order (tests load files from here too)
WayfarersTale/Init.lua           namespace, event bus (CallbackHandler), helpers, public WayfarersTale global
WayfarersTale/Locale.lua         interface texts, German first, silent fallback to German
WayfarersTale/QuestAPI.lua       guarded read access to the quest log
WayfarersTale/Data.lua           story data packs per language, loaded on demand
WayfarersTale/History.lua        per-character history
WayfarersTale/Companions.lua     group members who shared a quest (journal)
WayfarersTale/Focus.lua          focus resolver and source priorities
WayfarersTale/Adapters.lua       adapter registry for optional integrations
WayfarersTale/Adapters/          one file per integration (RestedXP, Questie, Polestar, Spoken)
WayfarersTale/Window.lua         reading window: story, history, settings
WayfarersTale/Zones.lua          zone introduction note on first entering a zone
WayfarersTale/SelfTest.lua       /wt selftest
WayfarersTale/Core.lua           start-up, game events, /wt
WayfarersTale/Libs/              embedded third-party libraries, do not edit
data/quests/, data/names/        story sources and name lists (see data/README.md)
data/generated/questiedb.lua     imported from QuestieDB by tools/import_questiedb.lua (do not edit)
tools/build.lua                  builds WayfarersTale_Data_<locale>/ (generated, do not edit)
spec/                            busted specs; spec/helpers/addons.lua imitates other addons' APIs
```

## Rules

- The addon must work fully without RestedXP, Questie, Polestar and Spoken.
- Everything foreign goes through an adapter; adapters register a focus source (Spoken: plays voiced quest text
  instead) and may fire bus events.
  A failing adapter must never break the core (wrap foreign calls in `ns.Call`).
- Only `WayfarersTale` and the saved variable `WayfarersTaleCharDB` are globals.
- Never copy RestedXP code or data (CC BY-NC-SA). Questie data only at build time, origin noted.
- Every new behaviour gets a spec. In pull requests, mark anything not tested in the real client as "not tested in game".
  Player-facing texts (README status, CHANGELOG, CurseForge page) carry no such notice.
- Keep code small: no layer or option without a second real user.
