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
local BARRENS = { 819, 821, 822, 843, 844, 845, 846, 848, 849, 850, 851, 852, 853, 855, 857, 858, 860, 863,
    865, 867, 868, 869, 870, 871, 872, 873, 874, 875, 876, 877, 878, 879, 880, 881, 882, 883, 884, 885, 886,
    887, 888, 889, 890, 891, 892, 893, 894, 895, 896, 897, 898, 899, 900, 901, 902, 903, 905, 906, 907, 913,
    1060, 1069, 1145, 1153, 1483, 1492, 3261, 3281, 3301, 3369, 3513, 3514, 3921, 3922, 3923, 3924, 4021,
    4921, 5041, 5042, 5043, 5044, 5045, 5046, 5052, 6361, 6362, 6363, 6364, 6365, 6382, 6384, 6385, 6386,
    6541, 6543 }
local STONETALON = { 1058, 1061, 1062, 1063, 1068, 1087, 1088, 1089, 1090, 1092, 1093, 1094, 1095, 1096, 5881,
    6282, 6283, 6284, 6301, 6381, 6393, 6401, 6421, 6461, 6481, 6523, 6542, 6548, 6629 }
local ASHENVALE = { 2, 23, 24, 25, 216, 247, 824, 1918, 6383, 6441, 6442, 6462, 6482, 6503, 6504, 6544, 6545,
    6546, 6547, 6571, 6581, 6621, 6641, 6922 }

describe("committed language packs", function()
    for _, locale in ipairs({ "deDE", "enUS" }) do
        it("serve every story quest in " .. locale, function()
            local world = wow.new({ locale = locale, packs = {
                ["WayfarersTale_Data_" .. locale] = packLoader(locale) } })
            local quests = {}
            for _, questID in ipairs(VALLEY) do quests[#quests + 1] = questID end
            for _, questID in ipairs(DUROTAR) do quests[#quests + 1] = questID end
            for _, list in ipairs({ BARRENS, STONETALON, ASHENVALE }) do
                for _, questID in ipairs(list) do quests[#quests + 1] = questID end
            end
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
