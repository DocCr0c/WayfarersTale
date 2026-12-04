# Third-party notices

Wayfarer's Tale is licensed under GPL-3.0-or-later (see LICENSE). It contains or builds on:

| Part | Origin | Licence |
|---|---|---|
| `WayfarersTale/Libs/LibStub` | Ace3 / WoWAce (Kaelten, Cladhaire, ckknight, Mikk, Ammo, Nevcairiel, joshborke) | Public domain |
| `WayfarersTale/Libs/CallbackHandler-1.0` | Ace3 Development Team, github.com/WoWUIDev/Ace3 (commit 0111af4) | Ace3 licence, see `WayfarersTale/Libs/LICENSE-Ace3.txt` (embedded, not redistributed stand-alone) |
| `data/generated/questiedb.lua` (quest givers, enders, chains, objectives and official names in enUS/deDE for the areas in `data/import.lua`) | QuestieDB, github.com/Questie/QuestieDB, Forever data; commit noted in the file header. Raw data originally from Questie; names partly from client traces and, per Questie's tooling, partly from Wowhead | GPLv3 as granted by the QuestieDB/Questie team (see their LICENSE.md and PROVENANCE.md). The Questie name and logo are not used |
| Quest log access approach (`QuestAPI.lua`) | QuestLore by Alejandro Sena, github.com/mexiar/QuestLore | MIT, see below |
| English stories in `data/quests/` (marked in each file's `source`) | QuestLore by Alejandro Sena, `QuestLore/Narratives.lua` at commit 25e3f69 | MIT, see below |

## QuestLore (MIT)

```
Copyright (c) 2026 Alejandro Sena

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## Not included

RestedXP (CC BY-NC-SA 4.0) is only addressed at runtime; no code or guide data is copied.
Questie and Polestar (GPL-3.0) are only called at runtime through their public APIs; no code is copied.
QuestieDB is never accessed at runtime; its data is imported once by `tools/import_questiedb.lua`.
The window's textures (`WayfarersTale/Media/`) are drawn by `tools/make_media.py` from noise and simple shapes and
are part of this project (GPL-3.0-or-later); no texture of the game or of another addon is copied.
