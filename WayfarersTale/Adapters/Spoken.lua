-- Spoken integration through its Public API version 1 (docs/spoken/API.md in Spoken's repository):
-- whether Spoken has a voiced recording of a quest, and playing or stopping it. Spoken voices the
-- game's own quest text, not our stories. Runtime only; not a focus source.
local _, ns = ...
local Voice = { active = false }
ns.Voice = Voice

local function api()
    local spoken = Spoken
    if type(spoken) == "table" and type(spoken.IsCompatible) == "function"
        and ns.Call(spoken.IsCompatible, spoken, 1) and type(spoken.HasStory) == "function"
        and type(spoken.PlayStory) == "function" and type(spoken.StopStory) == "function"
        and type(spoken.IsPlayingStory) == "function" then
        return spoken
    end
end

local function ask(method, questID)
    local spoken = Voice.active and ns.ValidID(questID) and api()
    return spoken and ns.Call(spoken[method], spoken, "quest", questID) and true or false
end

function Voice:Has(questID) return ask("HasStory", questID) end
function Voice:IsPlaying(questID) return ask("IsPlayingStory", questID) end

-- Stops the quest's recording while it speaks, else plays it (behind a line already speaking).
function Voice:Toggle(questID)
    if self:IsPlaying(questID) then return ask("StopStory", questID) end
    return ask("PlayStory", questID)
end

local function changed() ns.Fire(ns.Events.VOICE_CHANGED) end

ns.Adapters:Register("spoken", {
    addon = "Spoken",
    Enable = function()
        local spoken = api()
        assert(spoken and type(spoken.RegisterCallback) == "function", "Spoken API version 1 missing")
        -- Spoken's advice: ask HasStory again on these; quest changes reach the window anyway.
        spoken:RegisterCallback("AUDIO_CHANGED", changed)
        spoken:RegisterCallback("PART_SWITCHED", changed)
        Voice.active = true
    end,
    Check = function()
        return api() ~= nil, "Spoken API version 1 missing"
    end,
})
