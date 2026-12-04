# Übergabe Etappe 02 – Daten und erstes Sprachpaket

Datum: 2026-12-04

## Fertig

- Datenformat: eine Quelldatei je Quest (`data/quests/`), Namenslisten je Sprache, Platzhalter wie `{npc:3143}`,
  Pflichtfeld `by` (Autor/Übersetzer), Zone als AreaTable-ID (PR #2, #6).
- Bauskript `tools/build.lua` mit Datenprüfung; CI scheitert bei fehlerhaften Quellen oder veralteten Paketen (PR #2).
- QuestieDB-Import `tools/import_questiedb.lua`: offizielle Namen (enUS/deDE/esES), Questgeber, Abgabe, Ketten,
  Ziele für die Gebiete in `data/import.lua`; Client-Mitschnitte haben Vorrang (PR #4, #6).
- Sprachpakete Deutsch/Englisch/Spanisch mit allen 13 Quests im Tal der Prüfungen (PR #6).

## Entscheidungen

- Autoren stehen nur in `CREDITS.md`, nie im Spiel (Sean). Später höchstens ein „What's new“-Fenster.
- Deutsche Texte selbst geschrieben nach der englischen Fassung, mit „du“ und Teaser; Status `draft`, bis Sean sie gelesen hat.
- Englisch/Spanisch aus QuestLore (MIT) übernommen, Status `checked`.
- QuestieDB nur beim Bauen, Herkunft in NOTICE.md und im Kopf der erzeugten Datei.
- Fehlende Vorgänger-Verknüpfungen ergänzt das Import-Skript aus den Nachfolger-Angaben.

## Nicht getestet

- Alles im echten WoW: Forever-Client, auch das Laden der Sprachpakete bei Bedarf.
- Deutsche Texte noch nicht von Sean gegengelesen.

## Offen / nächste Etappen (Vorschlag)

1. Adapter RestedXP (Vorrang), dann Questie und Polestar.
2. Oberfläche (Fenster, Leser, Einstellungen); danach Durotar und weitere Gebiete.
