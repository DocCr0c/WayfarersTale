<img src="docs/media/logo.png" alt="Wayfarer's Tale logo: a red wax seal with an open book" width="160" align="right">

# Wayfarer's Tale

[![CI](https://github.com/DocCr0c/WayfarersTale/actions/workflows/ci.yml/badge.svg)](https://github.com/DocCr0c/WayfarersTale/actions/workflows/ci.yml)
[![License: GPL-3.0-or-later](https://img.shields.io/badge/license-GPL--3.0--or--later-blue.svg)](LICENSE)
![WoW: Forever](https://img.shields.io/badge/WoW-Forever%20(Interface%2016001)-8a6d3b.svg)

**Why is my character doing this quest anyway?** Wayfarer's Tale tells you: short, spoiler-free stories
for your quests in **WoW: Forever**, in German and English.

The addon works entirely on its own. If you use **RestedXP**, **Questie** or **Polestar**, it notices and follows
your guide or the quest you are working on.

## Status

📜 **Version 1.5.0.** Stories for 3454 quests in German and English. Horde (and quests open
to both factions): the levelling route from the Valley of Trials to Silithus (level 1–60), the Undead and Tauren
starting lands, the capitals, the dungeons and raids, and the new WoW: Forever areas (Mount Hyjal, Riverglades,
Shen'dralas, Zephras Isle, the Darkspear Islands and the new dungeons). Alliance: the starting lands (Northshire and
Elwynn Forest, Coldridge Valley and Dun Morogh, Shadowglen and Teldrassil) and the whole levelling route up to level 60. A reading window in parchment style shows them.
Everything passes the automatic checks. If you find an error, please
[report it](https://github.com/DocCr0c/WayfarersTale/issues).

- **Reading window:** the story of the quest in focus, right beside the quest log; your journal and the
  settings in the same window. Drag its bottom right corner to make it larger or smaller.
- **Chains read as one story:** in a quest chain, the chapters you have finished stand above the current one,
  so the story grows chapter by chapter. Later chapters stay hidden.
- **Zone introductions:** the first time you enter a zone (every zone, capital, battleground, dungeon and raid of
  WoW: Forever, Alliance zones included), a parchment note tells you in a few
  lines what the zone is about. Never during combat or a flight; `/wft zone` shows it again.
- **Chapter endings:** when you have finished most of a zone's stories (four in five of those open to you) or the
  last quest of its main chain, a closing note looks back on your time there. It stays in your journal at the end
  of that zone's chapter.
- **Focus:** finds the quest you are on right now. Order: selection in the open quest log,
  RestedXP step, Questie, Polestar, quest tracker, last accepted.
- **Spoken (optional):** if Spoken has a voiced recording of the quest, a button below the story plays the
  quest's own text aloud. Our stories themselves are not voiced.
- **Journal per character:** your quests as a chronicle of the journey, one chapter per zone (latest zone first),
  each with its dates, how many quests you turned in there and the zone's introduction. Click a quest to read its
  story again. Group members who had the same quest are noted as your companions (can be switched off).
- **Achievements:** 31 badges in four tiers for your journey, counted from the quests you already finished; switch
  on sharing with friends, your group or your guild once and compare them with unlock dates.
- **Language packs:** loaded only when needed.
- **In-game self-test:** `/wft selftest` checks the addon and its integrations.

## Commands

| Command | What it does |
|---|---|
| `/wft` | opens or closes the reading window with the story of the quest in focus |
| `/wft tagebuch` (`/wft journal`; also `/wft verlauf`, `/wft history`) | the window with your journal; click a quest to read its story |
| `/wft gebiet` (`/wft zone`) | the introduction of the zone you are in |
| `/wft erfolge` (`/wft achievements`) | the window with your achievements |
| `/wft optionen` (`/wft options`) | the window's settings: open beside the quest log, text size, zone introductions and chapter endings |
| `/wft status` | the quest in focus, whether it has a story, and the state of the integrations, in the chat |
| `/wft selftest` | in-game self-test with a short report (the result is saved too) |

## Installation

1. Download `WayfarersTale-<version>.zip` from the newest entry under
   [Releases](https://github.com/DocCr0c/WayfarersTale/releases) (betas, if any, are marked "Pre-release").
2. Extract the folders `WayfarersTale` and `WayfarersTale_Data_*` (language packs, loaded only when needed)
   to `World of Warcraft/_forever_/Interface/AddOns/`.
3. If the addon is missing from the in-game addon list, tick "Load out of date AddOns" there.

## Contributing

Help is welcome, especially with **stories** and **testing in the game**.

1. Read the [contribution rules (CONTRIBUTING.md)](CONTRIBUTING.md) first.
2. Found a bug or have an idea? [Open an issue](https://github.com/DocCr0c/WayfarersTale/issues/new/choose);
   for bugs, please include the output of `/wft selftest`.
3. Send code or texts: small pull requests with a prefix in the title, e.g. `[story] Add story for a Durotar quest`.

A bot adds labels automatically from the title prefix and the changed files. For development:
[AGENTS.md](AGENTS.md) and [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Contributors

Thanks to everyone who helps! Every kind of contribution counts, including stories (🖋 content),
translations (🌍 translation), bug reports (🐛 bug) and in-game tests (⚠️ test).
The [All Contributors](https://allcontributors.org/) bot adds new entries after a comment like
`@all-contributors please add @name for content, translation` on an issue or pull request.

<!-- ALL-CONTRIBUTORS-LIST:START - Do not remove or modify this section -->
<!-- prettier-ignore-start -->
<!-- markdownlint-disable -->
<table>
  <tbody>
    <tr>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/DocCr0c"><img src="https://avatars.githubusercontent.com/u/338448843?v=4?s=80" width="80px;" alt="DocCr0c"/><br /><sub><b>DocCr0c</b></sub></a><br /><a href="https://github.com/DocCr0c/WayfarersTale/commits?author=DocCr0c" title="Code">💻</a> <a href="#content-DocCr0c" title="Content">🖋</a> <a href="#ideas-DocCr0c" title="Ideas, Planning, & Feedback">🤔</a> <a href="#maintenance-DocCr0c" title="Maintenance">🚧</a></td>
    </tr>
  </tbody>
</table>

<!-- markdownlint-restore -->
<!-- prettier-ignore-end -->

<!-- ALL-CONTRIBUTORS-LIST:END -->

Every release also lists the authors of its pull requests and everyone who contributed for the first time.

## License

GPL-3.0-or-later, see [LICENSE](LICENSE). Third-party parts: [NOTICE.md](NOTICE.md).
Story authors: [CREDITS.md](CREDITS.md).
