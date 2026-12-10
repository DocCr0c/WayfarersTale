-- Interface texts. German first; a missing text falls back to German silently.
local _, ns = ...

local texts = {
    deDE = {
        FOCUS = "Im Fokus: %s (Quelle: %s)",
        FOCUS_NONE = "Gerade ist keine Quest im Fokus.",
        STORY_MISSING = "Zu dieser Quest gibt es noch keine Geschichte.",
        STORY_FOUND = "Geschichte vorhanden (%s).",
        ADAPTERS = "Anbindungen: %s",
        ADAPTERS_NONE = "keine",
        HISTORY_EMPTY = "Dein Tagebuch ist noch leer. Nimm eine Quest an, und deine Reise beginnt.",
        HELP = "Befehle: /wt (Fenster), /wt tagebuch, /wt gebiet, /wt optionen, /wt status, /wt selftest",
        TAB_story = "Geschichte", TAB_history = "Tagebuch", TAB_settings = "Einstellungen",
        OPT_ATTACH = "Neben dem Questlog öffnen",
        OPT_SIZE = "Schriftgröße: %s",
        SIZE_1 = "klein", SIZE_2 = "normal", SIZE_3 = "groß",
        SETTINGS_HINT = "/wt öffnet und schließt dieses Fenster, /wt tagebuch zeigt dein Tagebuch. "
            .. "Ein Klick auf eine Quest im Tagebuch zeigt ihre Geschichte; der Reiter Geschichte führt zurück "
            .. "zur Quest im Fokus. Das Fenster lässt sich mit der Maus verschieben, "
            .. "solange es nicht am Questlog hängt.",
        WINDOW_BROKEN = "Das Fenster konnte nicht geöffnet werden (%s). Mehr dazu: /wt selftest",
        SELFTEST_RESULT = "Selbsttest: %d von %d Prüfungen bestanden.",
        SELFTEST_FAIL = "Nicht bestanden: %s (%s)",
        SELFTEST_OK = "Alles in Ordnung.",
        ACH_BACKFILLED = "%d Erfolge nachgetragen, die du schon verdient hattest. Sieh im Reiter Erfolge nach.",
        STATE_active = "angenommen", STATE_done = "abgegeben", STATE_missed = "verpasst",
        ADAPTER_active = "aktiv", ADAPTER_missing = "nicht installiert", ADAPTER_error = "Fehler",
        SOURCE_selection = "Auswahl im Questlog", SOURCE_restedxp = "RestedXP",
        SOURCE_questie = "Questie", SOURCE_polestar = "Polestar",
        SOURCE_watch = "Questverfolgung", SOURCE_recent = "zuletzt angenommen",
        CHAPTER = "Kapitel %d", CHAIN_MORE = "Fortsetzung folgt …",
        SOURCE_spoken = "Spoken",
        VOICE_PLAY = "Questtext anhören (Spoken)", VOICE_STOP = "Vorlesen beenden",
        OPT_ZONE_INTRO = "Gebiete beim ersten Betreten vorstellen",
        ZONE_NONE = "Zu diesem Gebiet gibt es keine Einleitung.",
        JOURNAL_DATE = "%d.%m.", JOURNAL_COUNT = "%d von %d abgegeben", JOURNAL_ELSEWHERE = "Unterwegs",
        OPT_COMPANIONS = "Im Tagebuch festhalten, mit wem du questest",
        JOURNAL_WITH = "Gemeinsam mit %s", JOURNAL_NEARBY = "Unterwegs mit %s",
        JOURNAL_COMPANIONS = "Gefährten in diesem Gebiet: %s", AND = "und",
    },
    enUS = {
        FOCUS = "In focus: %s (source: %s)",
        FOCUS_NONE = "No quest is in focus right now.",
        STORY_MISSING = "There is no story for this quest yet.",
        STORY_FOUND = "Story available (%s).",
        ADAPTERS = "Integrations: %s",
        ADAPTERS_NONE = "none",
        HISTORY_EMPTY = "Your journal is still empty. Accept a quest, and your journey begins.",
        HELP = "Commands: /wt (window), /wt journal, /wt zone, /wt options, /wt status, /wt selftest",
        TAB_story = "Story", TAB_history = "Journal", TAB_settings = "Settings",
        OPT_ATTACH = "Open beside the quest log",
        OPT_SIZE = "Text size: %s",
        SIZE_1 = "small", SIZE_2 = "normal", SIZE_3 = "large",
        SETTINGS_HINT = "/wt opens and closes this window, /wt journal shows your journal. "
            .. "Click a quest in the journal to read its story; the Story tab takes you back to the quest in focus. "
            .. "Drag the window to move it while it is not attached to the quest log.",
        WINDOW_BROKEN = "The window could not be opened (%s). More: /wt selftest",
        SELFTEST_RESULT = "Self-test: %d of %d checks passed.",
        SELFTEST_FAIL = "Failed: %s (%s)",
        SELFTEST_OK = "Everything is fine.",
        ACH_BACKFILLED = "%d achievements you had already earned were added. See the Achievements tab.",
        STATE_active = "accepted", STATE_done = "turned in", STATE_missed = "missed",
        ADAPTER_active = "active", ADAPTER_missing = "not installed", ADAPTER_error = "error",
        SOURCE_selection = "quest log selection", SOURCE_restedxp = "RestedXP",
        SOURCE_questie = "Questie", SOURCE_polestar = "Polestar",
        SOURCE_watch = "quest tracker", SOURCE_recent = "last accepted",
        CHAPTER = "Chapter %d", CHAIN_MORE = "To be continued …",
        SOURCE_spoken = "Spoken",
        VOICE_PLAY = "Listen to the quest text (Spoken)", VOICE_STOP = "Stop reading aloud",
        OPT_ZONE_INTRO = "Introduce zones on first visit",
        ZONE_NONE = "There is no introduction for this zone.",
        JOURNAL_DATE = "%b %d", JOURNAL_COUNT = "%d of %d turned in", JOURNAL_ELSEWHERE = "On the road",
        OPT_COMPANIONS = "Note in the journal who you quest with",
        JOURNAL_WITH = "Together with %s", JOURNAL_NEARBY = "Travelling with %s",
        JOURNAL_COMPANIONS = "Companions in this zone: %s", AND = "and",
    },
}

-- Client locales that share a data or text language.
local aliases = { enGB = "enUS" }

function ns.NormalizeLocale(locale)
    return aliases[locale] or locale
end

ns.locale = ns.NormalizeLocale(GetLocale())
local current = texts[ns.locale] or texts.deDE

function ns.L(key)
    return current[key] or texts.deDE[key] or key
end
