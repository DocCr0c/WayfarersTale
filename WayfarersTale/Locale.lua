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
        HISTORY_EMPTY = "Der Verlauf ist noch leer.",
        HISTORY_ENTRY = "%s – %s",
        HELP = "Befehle: /wt (Status), /wt verlauf (letzte Quests), /wt selftest (Selbsttest)",
        SELFTEST_RESULT = "Selbsttest: %d von %d Prüfungen bestanden.",
        SELFTEST_FAIL = "Nicht bestanden: %s (%s)",
        SELFTEST_OK = "Alles in Ordnung.",
        STATE_active = "angenommen", STATE_done = "abgegeben", STATE_missed = "verpasst",
        ADAPTER_active = "aktiv", ADAPTER_missing = "nicht installiert", ADAPTER_error = "Fehler",
        SOURCE_selection = "Auswahl im Questlog", SOURCE_restedxp = "RestedXP",
        SOURCE_questie = "Questie", SOURCE_polestar = "Polestar",
        SOURCE_watch = "Questverfolgung", SOURCE_recent = "zuletzt angenommen",
    },
    enUS = {
        FOCUS = "In focus: %s (source: %s)",
        FOCUS_NONE = "No quest is in focus right now.",
        STORY_MISSING = "There is no story for this quest yet.",
        STORY_FOUND = "Story available (%s).",
        ADAPTERS = "Integrations: %s",
        ADAPTERS_NONE = "none",
        HISTORY_EMPTY = "Your history is still empty.",
        HISTORY_ENTRY = "%s – %s",
        HELP = "Commands: /wt (status), /wt history (recent quests), /wt selftest (self-test)",
        SELFTEST_RESULT = "Self-test: %d of %d checks passed.",
        SELFTEST_FAIL = "Failed: %s (%s)",
        SELFTEST_OK = "Everything is fine.",
        STATE_active = "accepted", STATE_done = "turned in", STATE_missed = "missed",
        ADAPTER_active = "active", ADAPTER_missing = "not installed", ADAPTER_error = "error",
        SOURCE_selection = "quest log selection", SOURCE_restedxp = "RestedXP",
        SOURCE_questie = "Questie", SOURCE_polestar = "Polestar",
        SOURCE_watch = "quest tracker", SOURCE_recent = "last accepted",
    },
}

-- Client locales that share a data or text language.
local aliases = { enGB = "enUS", esMX = "esES" }

function ns.NormalizeLocale(locale)
    return aliases[locale] or locale
end

ns.locale = ns.NormalizeLocale(GetLocale())
local current = texts[ns.locale] or texts.deDE

function ns.L(key)
    return current[key] or texts.deDE[key] or key
end
