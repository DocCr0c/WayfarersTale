local wow = require("spec.helpers.wow")

-- Loads the committed language packs into the WoW stand-in.
local function packLoader(locale)
    return function(api)
        local chunk = assert(loadfile("WayfarersTale_Data_" .. locale .. "/Data.lua"))
        setfenv(chunk, { WayfarersTale = api })
        chunk()
    end
end

local VALLEY = { 787, 788, 789, 790, 792, 794, 804, 805, 4402, 4641, 5441, 5843, 6394 }

describe("committed language packs", function()
    for _, locale in ipairs({ "deDE", "enUS", "esES" }) do
        it("serve every Valley of Trials quest in " .. locale, function()
            local world = wow.new({ locale = locale, packs = {
                ["WayfarersTale_Data_" .. locale] = packLoader(locale) } })
            for _, questID in ipairs(VALLEY) do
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
        assert.matches("8 von 8", world.slash("selftest"))
    end)

    it("link the starting chain", function()
        local world = wow.new({ packs = { WayfarersTale_Data_deDE = packLoader("deDE") } })
        assert.equals(788, world.ns.Data:GetChain(4641).next)
        assert.equals(4641, world.ns.Data:GetChain(788).prev)
    end)
end)
