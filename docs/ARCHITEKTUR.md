# Architektur – Wayfarer's Tale

Stand: 2026-12-04, Etappe 1 (Kern). Grundlage: Konzept vom 2026-12-04 im Projekt-Drive.

## Überblick

```
Kern (immer geladen, klein)
├─ Ereignisbus (CallbackHandler-1.0)
├─ Fokus-Auswahl: fragt Quellen nach fester Rangfolge, erste Quest im Questlog gewinnt
├─ Daten-Schnittstelle: GetNarrative, GetTeaser, GetChain, GetEntity
├─ Verlauf je Charakter
├─ Adapter-Verwaltung (optionale Anbindungen, fallen still weg)
└─ /wt, /wt verlauf, /wt selftest

Adapter (spätere Etappe): RestedXP, Questie, Polestar
Sprachpakete (spätere Etappe): WayfarersTale_Data_deDE, _enUS, … (Load on Demand)
```

## Fokus-Auswahl

| Rang | Quelle | Woher | Stand |
|---|---|---|---|
| 100 | `selection` | ausgewählte Quest, nur solange das Questlog offen ist | im Kern |
| 80 | `restedxp` | aktueller Guide-Schritt | Adapter, später |
| 60 | `questie` | Questie-Schnittstelle | Adapter, später |
| 50 | `polestar` | Polestar-Wegpunkt | Adapter, später |
| 40 | `watch` | hervorgehobene oder erste verfolgte Quest | im Kern |
| 20 | `recent` | zuletzt angenommene Quest, die noch im Log ist | im Kern |

Eine Quelle, die einen Fehler wirft, wird übersprungen. Eine Quest zählt nur, wenn sie im Questlog steht.
Ereignisse werden gebündelt (eine Neuberechnung je 0,05 s).

## Ereignisbus

| Ereignis | Daten | Wer feuert |
|---|---|---|
| `QUEST_FOCUS_CHANGED` | questID oder nil, Quelle | Kern |
| `QUEST_ACCEPTED` | questID | Kern |
| `QUEST_TURNED_IN` | questID | Kern |
| `TAXI_STARTED`, `TAXI_ENDED` | – | Kern |
| `DATA_LOADED` | Sprache | Kern |
| `GUIDE_STEP_CHANGED` | später festgelegt | RestedXP-Adapter |

Anmelden: `ns.RegisterCallback(owner, ns.Events.FOCUS_CHANGED, fn)`.

## Datenformat (Sprachpaket)

Ein Paket ist ein eigenes Addon `WayfarersTale_Data_<Sprache>` (Load on Demand) und meldet sich mit
`WayfarersTale.RegisterDataPack(locale, { quests = {...}, entities = {...} })`.
Felder je Quest: `narrative` (Pflicht), `teaser`, `chain` (`prev`, `next`, `part`, `total`), `zone`,
`spoiler` (0–2), `review` (`draft`/`checked`), `source`. Geprüft von `Data.ValidateQuest`
(im Selbsttest und im Bauskript, damit beide dasselbe prüfen).

Gebaut werden die Pakete mit `tools/build.lua` aus einer Quelldatei je Quest (`data/quests/`) und
Namenslisten je Sprache (`data/names/`); Namen stehen in den Texten als Platzhalter wie `{npc:3143}`.
Einzelheiten: `data/README.md`.

Sprachfolge: Sprache des Clients, dann Deutsch, dann Englisch (`enGB` → `enUS`, `esMX` → `esES`).

## Verlauf

`WayfarersTaleCharDB.history`: ein Eintrag je Quest (`id`, `state` = `active`/`done`/`missed`, `at`, `title`, `zone`,
später `section` für den Guide-Abschnitt). Höchstens 1000 Einträge, älteste fallen weg.

## Plattform

Ziel ist WoW: Forever (Client 1.60.1, Interface 16001, Retail-ähnliche Schnittstellen). Der Kern nutzt dieselben
Schnittstellen wie Retail und verbaut Retail damit nicht; Retail-Questdaten sind aber andere (umgebaute Gebiete)
und kommen erst nach Forever.

## Tests

- `busted`: WoW-Nachbau in `spec/helpers/wow.lua`, lädt die Dateien in TOC-Reihenfolge. Geprüft werden
  Fokus-Rangfolge, Ereignisse, Verlauf, Datenpakete und Rückfall, Adapter-Kombinationen (ohne, nur RestedXP,
  nur Questie, beide, Adapter mit Fehler), Selbsttest und Befehle.
- `luacheck` für Stil und unbeabsichtigte globale Variablen.
- Im Spiel: `/wt selftest` (8 Prüfungen). Der echte Forever-Client wurde bisher nicht getestet.
