local wow = require("spec.helpers.wow")

-- Loads the committed language packs into the WoW stand-in.
local function packLoader(locale)
    return function(api)
        local chunk = assert(loadfile("WayfarersTale_Data_" .. locale .. "/Data.lua"))
        setfenv(chunk, { WayfarersTale = api })
        chunk()
    end
end

-- Every story source in data/quests/<area>/<id>.lua, so a new area needs no change here.
local function storyQuests()
    local quests = {}
    for path in io.popen("ls data/quests/*/*.lua"):lines() do
        quests[#quests + 1] = tonumber(path:match("(%d+)%.lua$"))
    end
    assert.is_true(#quests > 200)
    return quests
end

describe("committed language packs", function()
    for _, locale in ipairs({ "deDE", "enUS" }) do
        it("serve every story quest in " .. locale, function()
            local world = wow.new({ locale = locale, packs = {
                ["WayfarersTale_Data_" .. locale] = packLoader(locale) } })
            for _, questID in ipairs(storyQuests()) do
                local text, served = world.ns.Data:GetNarrative(questID)
                assert.equals(locale, served)
                assert.is_nil(text:find("[{}]"))
            end
            assert.same({}, world.errors)
        end)
    end

    it("pass the in-game self-test", function()
        local world = wow.new({ packs = { WayfarersTale_Data_deDE = packLoader("deDE") } })
        world.ns.Data:GetNarrative(788)
        assert.matches("10 von 10", world.slash("selftest"))
    end)

    it("link the starting chain", function()
        local world = wow.new({ packs = { WayfarersTale_Data_deDE = packLoader("deDE") } })
        assert.equals(788, world.ns.Data:GetChain(4641).next)
        assert.equals(4641, world.ns.Data:GetChain(788).prev)
    end)
end)
