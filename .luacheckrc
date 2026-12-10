std = "lua51"
max_line_length = 120
self = false -- methods may ignore self
exclude_files = { "WayfarersTale/Libs/**", ".luarocks/**", "WayfarersTale_Data_*/**", "data/**" } -- data: checked by tools/build.lua

files["WayfarersTale/**"] = {
    globals = { "WayfarersTale", "WayfarersTaleCharDB", "SLASH_WAYFARERSTALE1", "SLASH_WAYFARERSTALE2", "SlashCmdList" },
    read_globals = {
        "LibStub", "C_QuestLog", "C_SuperTrack", "C_Timer", "C_AddOns", "CreateFrame", "DEFAULT_CHAT_FRAME",
        "GetLocale", "GetRealZoneText", "GetSubZoneText", "InCombatLockdown", "date", "GetAddOnMetadata", "IsAddOnLoaded", "LoadAddOn", "UnitOnTaxi",
        "IsInRaid", "GetNumGroupMembers", "GetNumSubgroupMembers", "UnitName", "UnitIsUnit", "UnitIsVisible",
        "IsUnitOnQuest", "UNKNOWNOBJECT", "UnitRace", "UnitClass", "UnitFactionGroup", "UnitIsPlayer", "UnitExists",
        "C_ChatInfo", "C_FriendList", "IsInGuild", "IsInGroup", "Ambiguate", "PlaySound", "SOUNDKIT", "GameTooltip",
        "InspectFrame",
        "hooksecurefunc", "issecretvalue", "securecallfunction", "strtrim", "time",
        "QuestMapFrame", "WorldMapFrame", "QuestLogFrame", "UIParent", "SelectQuestLogEntry", "Questie", "Polestar", "Spoken",
    },
}

files["WayfarersTale/AchievementData.lua"] = { max_line_length = false } -- generated

files["tools/**"] = { globals = { "arg" } }

files["spec/**"] = { std = "+busted", unused_args = false }
