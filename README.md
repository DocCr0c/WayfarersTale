# Wayfarer's Tale

[![CI](https://github.com/DocCr0c/WayfarersTale/actions/workflows/ci.yml/badge.svg)](https://github.com/DocCr0c/WayfarersTale/actions/workflows/ci.yml)
[![Lizenz: GPL-3.0-or-later](https://img.shields.io/badge/Lizenz-GPL--3.0--or--later-blue.svg)](LICENSE)
![WoW: Forever](https://img.shields.io/badge/WoW-Forever%20(Interface%2016001)-8a6d3b.svg)

**Warum macht meine Figur diese Quest eigentlich?** Wayfarer's Tale erzählt es dir: kurze, spoilerfreie
Geschichten zu deinen Quests in **WoW: Forever**, auf Deutsch zuerst.

Das Addon läuft vollständig allein. Nutzt du **RestedXP** oder **Questie**, erkennt es das und folgt deinem Guide
bzw. deiner Questauswahl.

> *English: Lore addon for WoW: Forever. Short, spoiler-free stories that tell you why your character does a quest.
> Works on its own; RestedXP and Questie are optional. Issues and pull requests in English are welcome.*

## Stand

🚧 **Version 0.1.0, früher Stand.** Der Kern steht, Geschichten und das Fenster folgen in den nächsten Etappen.
Die ersten Geschichten kommen für das Orc-Startgebiet (Tal der Prüfungen, Durotar).

- **Fokus-Auswahl:** erkennt die Quest, die gerade „dran“ ist. Rangfolge: Auswahl im offenen Questlog,
  RestedXP-Schritt, Questie, Polestar, Questverfolgung, zuletzt angenommen.
- **Verlauf je Charakter:** angenommen, abgegeben, später auch „verpasst“ für vom Guide übersprungene Quests.
- **Sprachpakete:** werden erst bei Bedarf geladen (Deutsch zuerst).
- **Selbsttest im Spiel:** `/wt selftest` prüft das Addon und die Anbindungen.

## Befehle

| Befehl | Wirkung |
|---|---|
| `/wt` | zeigt die Quest im Fokus, ob es eine Geschichte gibt, und den Stand der Anbindungen |
| `/wt verlauf` | die letzten fünf Quests im Verlauf |
| `/wt selftest` | Selbsttest im Spiel mit kurzem Bericht (Ergebnis wird auch gespeichert) |

## Installation

1. Die ZIP-Datei des neuesten [Release](https://github.com/DocCr0c/WayfarersTale/releases) herunterladen.
2. Den Ordner `WayfarersTale` nach `World of Warcraft/_forever_/Interface/AddOns/` entpacken
   (Ordnername des Forever-Clients: zu prüfen).

## Mitmachen

Hilfe ist willkommen, besonders bei **Geschichten** und beim **Testen im Spiel**.

1. Lies zuerst die [Regeln für Beiträge (CONTRIBUTING.md)](CONTRIBUTING.md).
2. Fehler gefunden oder eine Idee? [Issue anlegen](https://github.com/DocCr0c/WayfarersTale/issues/new/choose),
   bei Fehlern bitte mit der Ausgabe von `/wt selftest`.
3. Code oder Texte beisteuern: kleine Pull Requests mit Präfix im Titel, z. B. `[story] Add story for a Durotar quest`.

Labels vergibt ein Bot automatisch nach Titel-Präfix und geänderten Dateien. Für die Entwicklung:
[AGENTS.md](AGENTS.md) und [docs/ARCHITEKTUR.md](docs/ARCHITEKTUR.md).

## Lizenz

GPL-3.0-or-later, siehe [LICENSE](LICENSE). Fremde Bestandteile: [NOTICE.md](NOTICE.md).
