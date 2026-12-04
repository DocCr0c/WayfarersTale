# Wayfarer's Tale

Lore-Addon für **WoW: Forever**: kurze, spoilerfreie Geschichten dazu, warum deine Figur eine Quest macht.
Läuft vollständig allein; RestedXP und Questie sind optional und werden über eigene Anbindungen (Adapter) genutzt.

*Lore addon for WoW: Forever – short, spoiler-free stories for your quests. Works on its own; RestedXP and Questie are optional.*

## Stand

Version 0.1.0 – Etappe 1: Kern. Noch keine Geschichten und kein Fenster; die kommen in den nächsten Etappen.

- Fokus-Auswahl: erkennt die Quest, die gerade „dran“ ist. Rangfolge: Auswahl im offenen Questlog,
  RestedXP-Schritt, Questie, Polestar, Questverfolgung, zuletzt angenommen.
- Verlauf je Charakter (angenommen, abgegeben, später „verpasst“ für vom Guide übersprungene Quests).
- Daten-Schnittstelle für Sprachpakete, die erst bei Bedarf geladen werden (Deutsch zuerst).
- Interner Ereignisbus für Fokuswechsel, Annahme, Abgabe, Flugrouten und Guide-Schritte.

## Befehle

| Befehl | Wirkung |
|---|---|
| `/wt` | zeigt die Quest im Fokus, ob es eine Geschichte gibt, und den Stand der Anbindungen |
| `/wt verlauf` | die letzten fünf Quests im Verlauf |
| `/wt selftest` | Selbsttest im Spiel mit kurzem Bericht (Ergebnis wird auch gespeichert) |

## Installation

Den Ordner `WayfarersTale` nach `World of Warcraft/_forever_/Interface/AddOns/` kopieren
(Ordnername des Forever-Clients: zu prüfen).

## Entwicklung

Siehe [CONTRIBUTING.md](CONTRIBUTING.md) und [AGENTS.md](AGENTS.md). Architektur: [docs/ARCHITEKTUR.md](docs/ARCHITEKTUR.md).

## Lizenz

GPL-3.0-or-later, siehe [LICENSE](LICENSE). Fremde Bestandteile: [NOTICE.md](NOTICE.md).
