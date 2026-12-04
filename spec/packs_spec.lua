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
local DUROTAR = { 784, 786, 791, 806, 808, 809, 812, 813, 815, 816, 817, 818, 823, 825, 826, 827, 828, 829, 830,
    831, 832, 834, 835, 837, 840, 842, 924, 926, 2161 }

describe("committed language packs", function()
    for _, locale in ipairs({ "deDE", "enUS", "esES" }) do
        it("serve every Valley of Trials and Durotar story quest in " .. locale, function()
            local world = wow.new({ locale = locale, packs = {
                ["WayfarersTale_Data_" .. locale] = packLoader(locale) } })
            local quests = {}
            for _, questID in ipairs(VALLEY) do quests[#quests + 1] = questID end
            for _, questID in ipairs(DUROTAR) do quests[#quests + 1] = questID end
            for _, questID in ipairs(quests) do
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
        assert.matches("9 von 9", world.slash("selftest"))
    end)

    it("link the starting chain", function()
        local world = wow.new({ packs = { WayfarersTale_Data_deDE = packLoader("deDE") } })
        assert.equals(788, world.ns.Data:GetChain(4641).next)
        assert.equals(4641, world.ns.Data:GetChain(788).prev)
    end)
end)
