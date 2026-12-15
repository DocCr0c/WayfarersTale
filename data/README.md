# Story data

Sources for the language packs. `tools/build.lua` turns them into the load-on-demand addons
`WayfarersTale_Data_<locale>/` (generated, committed, never edited by hand).

```bash
lua5.1 tools/build.lua          # build packs
lua5.1 tools/build.lua --check  # CI: sources valid and packs up to date
```

The build needs Lua 5.1 and a POSIX shell (macOS, Linux; on Windows Git Bash or WSL).

## One file per quest: `quests/<area>/<questID>.lua`

```lua
return {
    id = 788,                       -- must match the file name
    zone = 363,                     -- AreaTable ID; name from {zone:363} in each language
    spoiler = 0,                    -- 0 none, 1 light, 2 heavy
    chain = { prev = 4641, next = 789 }, -- optional
    source = "where the story comes from",
    text = {
        deDE = { narrative = "{npc:3143} …", teaser = "One sentence before accepting.", review = "checked",
                 by = "Author or translator" },
        enUS = { narrative = "…", review = "draft", by = "Author" },
    },
}
```

Rules checked by the build: known fields and languages (`deDE`, `enUS`), `review` is `draft` or
`checked`, `by` set, narrative at most 100 words, teaser at most 30 words, every name placeholder resolvable,
German texts use "du" (no formal "Sie/Ihr/Euch" outside name placeholders).

`review = "checked"` means a second pass against the English story, the official name list, the "du" form,
spoilers and grammar was done; `draft` means it was not.

`by` and `source` never go into the packs: nothing about authors is shown in the game. The build lists the
authors per language in `CREDITS.md` (for release notes and a later "What's new" window).

## Zone introductions: `zones/<area>.lua`

A short, spoiler-free text about what a zone is about, shown once per character on first entering it:

```lua
return {
    zone = 17,                      -- AreaTable ID; the zone needs a name {zone:17} in each language
    source = "where the text comes from",
    text = {
        deDE = { intro = "…", review = "checked", by = "Author" },
        enUS = { intro = "…", review = "checked", by = "Author" },
    },
}
```

Same rules as stories (placeholders, `review`, `by`, "du" in German), at most 80 words. The packs key an
introduction by the zone's name in that language; the game compares names without case, a leading "the" and
punctuation, so "the Barrens" in the name list matches the client's "The Barrens".

## Chapter endings: `chapters/<area>.lua`

A short closing text for a story area (`<area>` as in `quests/<area>/`), shown once per character when they have
finished four in five of the area's stories open to them, or the last quest of its longest chain (at least three
quests) they can take. The journal keeps it at the end of the zone's chapter. Same format and rules as a zone
introduction, with `outro` instead of `intro`; `zone` names the title:

```lua
return {
    zone = 14,
    source = "where the text comes from",
    text = {
        deDE = { outro = "…", review = "checked", by = "Author" },
        enUS = { outro = "…", review = "checked", by = "Author" },
    },
}
```

It looks back on the zone's stories without giving away how its main chain ends (the player may close the chapter
without it) and without anything from later zones. Areas with a zone introduction but no stories yet
(battlegrounds, for example) may have one already; it shows once their stories exist.

## Names: `names/<locale>.lua`

Texts write names as placeholders, `{npc:3143}`, `{quest:788}`, `{item:4905}`, `{object:12}`, `{zone:363}`,
so every language uses the official name from one list:

```lua
return { ["npc:3143"] = "Gornek" }
```

The packs carry the names they use as entities (`GetEntity("npc:3143")`).

## Imported facts: `generated/questiedb.lua`

Official names (enUS, deDE), quest givers and enders, previous/next quest and objectives for the areas
listed in `import.lua`, taken from QuestieDB's Forever data. Quests, NPCs, items and objects that only exist in WoW: Forever
(Mount Hyjal, Riverglades, Zephras Isle, ...) come from QuestieDB's Forever correction providers, which the import
runs in a sandbox; rows the raw tables already have are never changed by them. Hand-written names in `names/<locale>.lua` win;
a source without `chain` gets previous/next from here.

For achievements the import also keeps who may take a quest: `races` (QuestieDB race bit mask; when QuestieDB has none,
the faction is guessed from the quest givers as Questie does), `classes` (class bit mask), `exclusive` (quests that
rule this one out), and the flags `breadcrumb`, `repeatable` and `skill` (needs a profession). Missing fields mean
"everyone" or "no". Refresh it only when the area list changes:

```bash
git clone --depth 1 https://github.com/Questie/QuestieDB.git /tmp/qdb
lua5.1 tools/import_questiedb.lua /tmp/qdb
lua5.1 tools/build.lua
```
