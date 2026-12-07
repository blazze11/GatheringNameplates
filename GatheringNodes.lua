local _, addon = ...
local byObject, byName = {}, {}

local function Register(kind, name, itemID, requiredSkill, accent, ...)
    local node = {
        kind = kind,
        name = name,
        itemID = itemID,
        requiredSkill = requiredSkill,
        red = math.floor(accent / 65536) / 255,
        green = (math.floor(accent / 256) % 256) / 255,
        blue = (accent % 256) / 255,
    }
    byName[name] = node
    for i = 1, select("#", ...) do
        local objectID = select(i, ...)
        byObject[objectID] = node
    end
end

local function Herb(name, itemID, requiredSkill, accent, ...)
    Register("herb", name, itemID, requiredSkill, accent, ...)
end

-- WoW Forever herb objects and their primary loot. Death Lotus is a bonus drop.
Herb("Peacebloom", 2447, 1, 0xEEE2AD, 1618, 3724, 657382, 657456)
Herb("Silverleaf", 765, 1, 0x83B64D, 1617, 3725, 657380, 657457)
Herb("Earthroot", 2449, 15, 0xB38340, 1619, 3726)
Herb("Mageroyal", 785, 50, 0xD97C63, 1620, 3727)
Herb("Briarthorn", 2450, 70, 0x9B8C65, 1621, 3729)
Herb("Stranglekelp", 3820, 85, 0xCAD744, 2045)
Herb("Bruiseweed", 2453, 100, 0xA5A33E, 1622, 3730)
Herb("Wild Steelbloom", 3355, 115, 0xF8C660, 1623)
Herb("Grave Moss", 3369, 120, 0xB7A795, 1628)
Herb("Kingsblood", 3356, 125, 0xCF61AE, 1624)
Herb("Liferoot", 3357, 150, 0x648DE8, 2041)
Herb("Fadeleaf", 3818, 160, 0xBD7D97, 2042)
Herb("Goldthorn", 3821, 170, 0xD79D4E, 2046)
Herb("Khadgar's Whisker", 3358, 185, 0xADD466, 2043)
Herb("Wintersbite", 3819, 195, 0xDDE8BE, 2044)
Herb("Firebloom", 4625, 205, 0xFF8A41, 2866)
Herb("Purple Lotus", 8831, 210, 0xD5A0E4, 142140)
Herb("Arthas' Tears", 8836, 220, 0xA379F0, 142141, 176642)
Herb("Sungrass", 8838, 230, 0xF7DD4F, 142142, 176636)
Herb("Blindweed", 8839, 235, 0x63ACBA, 142143)
Herb("Ghost Mushroom", 8845, 245, 0xC3B9C1, 142144)
Herb("Gromsblood", 8846, 250, 0xEF523E, 142145, 176637)
Herb("Golden Sansam", 13464, 260, 0xA98A77, 176583, 176638)
Herb("Dreamfoil", 13463, 270, 0x98A9FA, 176584, 176639)
Herb("Mountain Silversage", 13465, 280, 0x91DBC0, 176586, 176640)
Herb("Plaguebloom", 13466, 285, 0xC263E9, 176587, 176641)
Herb("Icecap", 13467, 290, 0x98DBFF, 176588)
Herb("Black Lotus", 13468, 300, 0x6478AF, 176589)
Herb("Marefoil", 248823, 300, 0xA88BBE, 566788)
Herb("Demonsage", 248821, 300, 0xEB6838, 566786)
Herb("Wilted Peacebloom", 2447, 1, 0xEEE2AD, 656160, 657454)
Herb("Stunted Silverleaf", 765, 1, 0x83B64D, 656161, 657455)

-- Deposits that yield the same ore share the accent from its item icon.
local oreAccents = {
    [2770] = 0xD5834A,   -- Copper
    [2771] = 0x9BA7A3,   -- Tin
    [2775] = 0xD2C7BB,   -- Silver
    [2772] = 0x8897B2,   -- Iron
    [2776] = 0xEBC358,   -- Gold
    [3858] = 0xDDE88D,   -- Mithril
    [7911] = 0x80D8ED,   -- Truesilver
    [11370] = 0xBA7D87,  -- Dark Iron
    [10620] = 0x7BD1B0,  -- Thorium
    [248815] = 0x4EAB87, -- Heavy Thorium
}

local function Ore(name, itemID, requiredSkill, ...)
    Register("ore", name, itemID, requiredSkill, oreAccents[itemID], ...)
end

Ore("Copper Vein", 2770, 1, 1731, 2055, 3763, 103713)
Ore("Poor Copper Vein", 2770, 1, 562111)
Ore("Chunk of Amber", 2770, 1, 656332)
Ore("Large Chunk of Amber", 2770, 1, 656333)
Ore("Tin Vein", 2771, 65, 1732, 2054, 3764, 103711)
Ore("Silver Vein", 2775, 75, 1733, 105569)
Ore("Ooze Covered Silver Vein", 2775, 75, 73940)
Ore("Iron Deposit", 2772, 125, 1735)
Ore("Gold Vein", 2776, 155, 1734, 150080, 181109)
Ore("Ooze Covered Gold Vein", 2776, 155, 73941)
Ore("Mithril Deposit", 3858, 175, 2040, 150079, 176645)
Ore("Ooze Covered Mithril Deposit", 3858, 175, 123310)
Ore("Truesilver Deposit", 7911, 230, 2047, 150081, 181108)
Ore("Ooze Covered Truesilver Deposit", 7911, 230, 123309)
Ore("Dark Iron Deposit", 11370, 230, 165658)
Ore("Small Thorium Vein", 10620, 245, 324, 150082, 176643)
Ore("Rich Thorium Vein", 10620, 275, 175404)
Ore("Ooze Covered Thorium Vein", 10620, 245, 123848)
Ore("Ooze Covered Rich Thorium Vein", 10620, 275, 177388)
Ore("Hakkari Thorium Vein", 10620, 275, 180215)
Ore("Heavy Thorium Vein", 248815, 300, 566779)

function addon.GetGatheringNode(objectID, name)
    return byObject[objectID] or byName[name]
end
