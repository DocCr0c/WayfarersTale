# Contributing to Wayfarer's Tale

Wayfarer's Tale is a small lore addon for **WoW: Forever** (client 1.60.1, Interface 16001).
Retail and classic are not targets for now.

## Before you start

- Search open and closed issues and pull requests first, so nothing is done twice.
- For anything bigger than a small fix, open an issue and describe the idea before you write code.
- If someone said in an issue that they are working on it, ask there first.

## Issues

Use the templates. A good report says what you saw in the game and what you expected instead.
For bugs, paste the output of `/wft selftest` and list the other addons you use (RestedXP, Questie, ...).

## Pull requests

- One branch and one topic per pull request. Keep changes small.
- Title: a prefix and a short English sentence in the imperative, at most 60 characters,
  for example `[fix] Keep focus when the quest log closes`.
- Prefixes (also for commit messages):
  - `[feature]` new behaviour
  - `[fix]` bug fix
  - `[story]` story texts (narratives, teasers)
  - `[data]` build data (quest chains, names, quest givers)
  - `[locale]` interface translations
  - `[chore]` tests, CI, docs, tooling
- All checks must be green: `luacheck .`, `busted` and `lua5.1 tools/build.lua --check`
  (CI runs them, plus the title check).
- Fill in the template. Leave a checkbox empty and write "not tested in game" if you could not test it.
- Credits: release notes name every pull request author automatically, and the README lists all contributors
  (stories, translations, bug reports and tests count too) via the All Contributors bot.
- By opening a pull request you agree to license your contribution under GPL-3.0-or-later.

## Story texts

- Stories live in `data/quests/<area>/<questID>.lua`, names in `data/names/<locale>.lua` (see data/README.md).
  Run `lua5.1 tools/build.lua` and commit the regenerated `WayfarersTale_Data_*` folders.
- Your own words. Do not copy quest texts from the game, Wowhead or other addons.
- At most about 100 words per language, no spoilers of later quest steps.
- German texts address the player with "du".
- Name the quest ID, the Forever quest title and your source in the pull request, and put your name in `by`
  (it ends up in CREDITS.md, not in the game).

## Licences of other addons

- RestedXP guides are CC BY-NC-SA 4.0, which is not compatible with GPL: never copy code or guide data.
  The adapter talks to RestedXP only at runtime.
- Questie data may only be used at build time and with its origin noted; never use the Questie name or logo.

## Local setup

Lua 5.1, LuaRocks, then `luarocks install busted` and `luarocks install luacheck`.
Run `luacheck .` and `busted` from the repository root.
