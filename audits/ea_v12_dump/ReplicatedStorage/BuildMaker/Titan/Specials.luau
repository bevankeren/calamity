-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.Specials
-- Decompile time: 24.40 ms

local Players = game:GetService("Players")
local u5 = {
    ATTR = "Special",
    TIER_ATTR = "SpecialTier",
    Config = {
        Rolling = true,
        FreshRollAt = 5,
        LoseOnReincarnation = false,
        RollsPerCurse = 20,
        ProductId = 0,
        BankStore = "SpecialRolls_v1",
    },
}
u5.Tiers = {
    {Id = "Mythic", Name = "MYTHIC", Odds = 0.1, Color = Color3.fromRGB(196, 168, 250)},
    {Id = "Legendary", Name = "LEGENDARY", Odds = 4.9, Color = Color3.fromRGB(232, 200, 130)},
    {Id = "Rare", Name = "RARE", Odds = 15, Color = Color3.fromRGB(150, 200, 255)},
    {Id = "Uncommon", Name = "UNCOMMON", Odds = 30, Color = Color3.fromRGB(164, 212, 148)},
    {Id = "Common", Name = "COMMON", Odds = 50, Color = Color3.fromRGB(226, 221, 212)},
}

local function pct(a1) -- Line: 66; types: a1: number
    local v1 = a1 * 100

    if (math.abs(v1 - (math.floor(v1 + 0.5)))) < 1e-06 then
        return string.format("%d%%", (math.floor(v1 + 0.5)))
    end

    return string.format("%.1f%%", v1)
end

local function times(a1) -- Line: 75; types: a1: number
    return (string.gsub(string.gsub(string.format("%.2f", a1), "0+$", ""), "%.$", ""))
end

local v1 = {Energy = true}
local v2 = {}
local v3 = {
    Id = "SixEyes",
    Name = "SIX EYES",
    Tier = "Mythic",
    Clans = {"Gojo"},
    Needs = v1,
    Gives = {"flw_sense.read"},
    Base = {Cost = 0.25, Sense = 1},
    Perma = {Cost = 0.4, Sense = 1.5},
    Effects = function(a1) -- Line: 91
        return {SenseRange = 1 + a1.Sense}
    end,
    Text = function(a1) -- Line: 94; upvalues: pct (val)
        local format = string.format
        local v1 = a1.Cost * 100

        return format("Everything costs %s less cursed energy, and Sense reaches %s farther, reads people for free and sees through Hide.", if not ((math.abs(v1 - (math.floor(v1 + 0.5)))) < 1e-06) then string.format("%.1f%%", v1) else string.format("%d%%", (math.floor(v1 + 0.5))), pct(a1.Sense))
    end,
}
local v4 = {
    Id = "SukunasVessel",
    Name = "SUKUNA'S VESSEL",
    Tier = "Mythic",
    Needs = v1,
    Base = {At = 0.1, Heal = 0.5, PerFinger = 0.015, Wake = "death"},
    Perma = {At = 0.1, Heal = 0.5, PerFinger = 0.015, Wake = "life"},
    Text = function(a1) -- Line: 103
        local format = string.format
        local v1 = a1.At * 100

        return format("At %s health, wake Sukuna %s: cursed energy, RCT efficiency and half your health come back, and a third bar holds his Shrine, stronger with every finger you eat.", if not ((math.abs(v1 - (math.floor(v1 + 0.5)))) < 1e-06) then string.format("%.1f%%", v1) else string.format("%d%%", (math.floor(v1 + 0.5))), if a1.Wake ~= "life" then "once until you die or rejoin" else "once a life")
    end,
    Note = function(a1) -- Line: 106; upvalues: pct (val)
        local format = string.format
        local v1 = a1.PerFinger * 100

        return format("Shrine users get no third bar, and their Shrine deals %s more damage for each finger, up to %s at 20.", if not ((math.abs(v1 - (math.floor(v1 + 0.5)))) < 1e-06) then string.format("%.1f%%", v1) else string.format("%d%%", (math.floor(v1 + 0.5))), pct(a1.PerFinger * 20))
    end,
}
local v5 = {
    Id = "ChosenByTheSparks",
    Name = "CHOSEN BY THE SPARKS",
    Tier = "Legendary",
    NotPaths = {"Toji", "Maki"},
    Base = {Mult = 1.5, Step = 0.2, Max = 0.6},
    Perma = {Mult = 1.75, Step = 0.3, Max = 0.9},
    Text = function(a1) -- Line: 133; upvalues: pct (val)
        local format = string.format
        local v1 = string.gsub(string.gsub(string.format("%.2f", a1.Mult), "0+$", ""), "%.$", "")
        local v2 = string.gsub(string.gsub(string.format("%.2f", a1.Mult), "0+$", ""), "%.$", "")
        local v3 = a1.Step * 100

        return format("Black flashes are %s times as likely and can climb %s times higher, and each one you land in a fight adds another %s, up to %s.", v1, v2, if not ((math.abs(v3 - (math.floor(v3 + 0.5)))) < 1e-06) then string.format("%.1f%%", v3) else string.format("%d%%", (math.floor(v3 + 0.5))), pct(a1.Max))
    end,
}
local v6 = {
    Id = "OverwhelmingReserves",
    Name = "OVERWHELMING RESERVES",
    Tier = "Legendary",
    Needs = v1,
    Base = {Energy = 0.4},
    Perma = {Energy = 0.6},
    Effects = function(a1) -- Line: 141
        return {EnergyScale = 1 + a1.Energy}
    end,
    Text = function(a1) -- Line: 144; upvalues: pct (val)
        return string.format("+%s cursed energy.", pct(a1.Energy))
    end,
}
local v7 = {
    Id = "LockedIn",
    Name = "LOCKED IN",
    Tier = "Rare",
    Base = {Floor = 10, Gain = 1.15},
    Perma = {Floor = 15, Gain = 1.25},
    Text = function(a1) -- Line: 161; upvalues: pct (val)
        return string.format("Zone never drops below %d%%, and it fills %s faster.", a1.Floor, pct(a1.Gain - 1))
    end,
}
local v8 = {
    Id = "ElectricCE",
    Name = "ELECTRIC CE",
    Tier = "Rare",
    Needs = v1,
    Base = {Chance = 0.01, Damage = 5},
    Perma = {Chance = 0.03, Damage = 6},
    Text = function(a1) -- Line: 169
        local format = string.format
        local v1 = a1.Chance * 100

        return format("Fists with cursed energy behind them build the Kamutoke's overcharge, and physical moves have a %s chance to strike with lightning for %d damage.", if not ((math.abs(v1 - (math.floor(v1 + 0.5)))) < 1e-06) then string.format("%.1f%%", v1) else string.format("%d%%", (math.floor(v1 + 0.5))), a1.Damage)
    end,
}
local v9 = {
    Id = "RoughCE",
    Name = "ROUGH CE",
    Tier = "Rare",
    Needs = v1,
    Base = {Fist = 0.05, FistPosture = 0.07, Move = 0.065, MovePosture = 0.1},
    Perma = {Fist = 0.065, FistPosture = 0.09, Move = 0.08, MovePosture = 0.12},
    Text = function(a1) -- Line: 178; upvalues: pct (val)
        local format = string.format
        local v1 = a1.Fist * 100
        local v2 = if not ((math.abs(v1 - (math.floor(v1 + 0.5)))) < 1e-06) then
            string.format("%.1f%%", v1)
        else
            string.format("%d%%", (math.floor(v1 + 0.5)))
        local v3 = a1.FistPosture * 100
        local v4 = if not ((math.abs(v3 - (math.floor(v3 + 0.5)))) < 1e-06) then
            string.format("%.1f%%", v3)
        else
            string.format("%d%%", (math.floor(v3 + 0.5)))
        local v5 = a1.Move * 100

        return format("Fists with cursed energy behind them deal %s more damage and %s more posture damage, and physical moves %s and %s more.", v2, v4, if not ((math.abs(v5 - (math.floor(v5 + 0.5)))) < 1e-06) then string.format("%.1f%%", v5) else string.format("%d%%", (math.floor(v5 + 0.5))), pct(a1.MovePosture))
    end,
}
local v10 = {
    Id = "CurtainCall",
    Name = "CURTAIN CALL",
    Tier = "Uncommon",
    Needs = v1,
    Base = {Range = 0.15},
    Perma = {Range = 0.3},
    Text = function(a1) -- Line: 187; upvalues: pct (val)
        return string.format("Veils, simple domains and domain expansions reach %s farther.", pct(a1.Range))
    end,
}
local v11 = {
    Id = "Vendetta",
    Name = "VENDETTA",
    Tier = "Uncommon",
    Base = {Damage = 0.08},
    Perma = {Damage = 0.12},
    Text = function(a1) -- Line: 195; upvalues: pct (val)
        return string.format("Whoever last knocked you out takes %s more damage from you, and Sense finds them at any range, until you knock them out.", pct(a1.Damage))
    end,
}
local v12 = {
    Id = "Emotional",
    Name = "EMOTIONAL",
    Tier = "Uncommon",
    Needs = v1,
    Base = {Refund = 0.01},
    Perma = {Refund = 0.02},
    Text = function(a1) -- Line: 203; upvalues: pct (val)
        return string.format("Every parry gives back %s of your cursed energy.", pct(a1.Refund))
    end,
}
local v13 = {
    Id = "Onguard",
    Name = "ONGUARD",
    Tier = "Common",
    Base = {Cut = 0.3},
    Perma = {Cut = 0.5},
    Text = function(a1) -- Line: 213; upvalues: pct (val)
        return string.format("The first blow you take in each fight deals %s less damage.", pct(a1.Cut))
    end,
}
local v14 = {
    Id = "Calm",
    Name = "CALM",
    Tier = "Common",
    Base = {Ease = 0.5},
    Perma = {Ease = 0.7},
    Text = function(a1) -- Line: 221; upvalues: pct (val)
        return string.format("Terrified's penalties on you are %s weaker.", pct(a1.Ease))
    end,
}
v2[1] = v3
v2[2] = v4
v2[3] = {
    Id = "UnmatchedProdigy",
    Name = "UNMATCHED PRODIGY",
    Tier = "Mythic",
    Base = {
        Cap = 150,
        Start = 30,
        Uses = 2,
        Cooldown = 1.15,
        Curse = 5,
        Stat = 25,
        DomainZone = 75,
    },
    Perma = {
        Cap = 200,
        Start = 50,
        Uses = 2,
        Cooldown = 1.15,
        Curse = 5,
        Stat = 25,
        DomainZone = 75,
    },
    Caps = function(a1) -- Line: 114
        return {Intelligence = a1.Cap}
    end,
    Starts = function(a1) -- Line: 117
        return {Intelligence = a1.Start}
    end,
    Text = function(a1) -- Line: 120
        return string.format("Your Intelligence cap is %d higher and it starts at %d, and Learn picks up the next move that hits you, for %d uses before the fight ends.", a1.Cap, a1.Start, a1.Uses)
    end,
    Note = function(a1) -- Line: 124
        return string.format("A domain that forms around you gives you one cast of your own at %d%% Zone.", a1.DomainZone)
    end,
}
v2[4] = v5
v2[5] = v6
v2[6] = {
    Id = "SoulPerception",
    Name = "SOUL PERCEPTION",
    Tier = "Legendary",
    Base = {Hold = 4},
    Perma = {Hold = 7},
    Text = function(a1) -- Line: 152
        return string.format("Damage you deal can't be healed for %d seconds, lost limbs included, and the Split Soul Katana works at full strength in your hands.", a1.Hold)
    end,
}
v2[7] = v7
v2[8] = v8
v2[9] = v9
v2[10] = v10
v2[11] = v11
v2[12] = v12
v2[13] = v13
v2[14] = v14
v2[15] = {
    Id = "None",
    Name = "NONE",
    Tier = "Common",
    Base = {},
    Perma = {},
    Text = function(a1) -- Line: 229
        return "No special."
    end,
}
u5.List = {}
u5.Order = {}

for i, j in v2 do
    u5.List[j.Id] = j
    table.insert(u5.Order, j.Id)
end

local u129 = {}

for k, n in u5.Tiers do
    u129[n.Id] = n
end

function u5.Get(a1) -- Line: 247; upvalues: u5 (val); types: a1: string?
    if type(a1) == "string" then
        return u5.List[a1]
    end

    return nil
end

function u5.TierOf(a1) -- Line: 251; upvalues: u5 (val), u129 (val); types: a1: string?
    local v1 = u5.Get(a1)
    return v1 and u129[v1.Tier]
end

function u5.InTier(a1) -- Line: 256; upvalues: u5 (val); types: a1: string
    local v1 = {}

    for i, j in u5.Order do
        if u5.List[j].Tier == a1 then
            table.insert(v1, j)
        end
    end

    return v1
end

local function lineage() -- Line: 267
    local Lineage = script.Parent:FindFirstChild("Lineage")

    if Lineage then
        return (require(Lineage))
    end

    return nil
end

function u5.Of(a1) -- Line: 273; upvalues: Players (val), u5 (val); types: a1: userdata?
    if typeof(a1) ~= "Instance" then
        return nil
    end

    local v1 = a1

    if v1:IsA("Model") then
        local PlayerFromCharacter = Players:GetPlayerFromCharacter(v1)

        if PlayerFromCharacter then
            v1 = PlayerFromCharacter
        end
    end

    local Attribute = v1:GetAttribute(u5.ATTR)

    if type(Attribute) == "string" and Attribute ~= "None" and u5.List[Attribute] then
        return Attribute
    end

    return nil
end

function u5.Has(a1, a2) -- Line: 288; upvalues: u5 (val); types: a1: userdata?, a2: string
    return u5.Of(a1) == a2
end

function u5.Gives(a1) -- Line: 293; upvalues: u5 (val); types: a1: userdata?
    local v1 = {}
    local v2 = u5.Of(a1)
    local v3 = v2 and u5.List[v2]

    for i, j in if not v3 then {} else if type(v3.Gives) ~= "table" then {} else v3.Gives do
        v1[j] = v2
    end

    return v1
end

function u5.ModeOf(a1) -- Line: 304; upvalues: Players (val)
    if a1 ~= "perma" and a1 ~= "infinite" then
        if type(a1) == "table" then
            if a1.lifeMode == "perma" then
                return "perma"
            end

            return "infinite"
        end

        if typeof(a1) ~= "Instance" then
            return "infinite"
        end

        local v1 = a1

        if v1:IsA("Model") then
            local PlayerFromCharacter = Players:GetPlayerFromCharacter(v1)

            if PlayerFromCharacter then
                v1 = PlayerFromCharacter
            end
        end

        local Attribute = v1:GetAttribute("SpecialPerma")

        if type(Attribute) == "boolean" then
            if Attribute then
                return "perma"
            end

            return "infinite"
        end

        if v1:GetAttribute("LifeMode") == "perma" then
            return "perma"
        end

        return "infinite"
    end

    return a1
end

function u5.Num(a1, a2) -- Line: 329; upvalues: u5 (val); types: a2: string?
    local v1 = u5.Get(a2)

    if not v1 then
        return nil
    end

    if u5.ModeOf(a1) == "perma" then
        return v1.Perma
    end

    return v1.Base
end

function u5.Value(a1, a2, a3, a4) -- Line: 338; upvalues: u5 (val); types: a2: string, a3: string
    local v1, v2

    if typeof(a1) == "Instance" then
        if not u5.Has(a1, a2) then
            return a4
        end

        v1 = u5.Num(a1, a2)
        v2 = v1 and v1[a3]

        if v2 == nil then
            return a4
        end

        return v2
    end

    if type(a1) == "table" and a1.special ~= a2 then
        return a4
    end

    v1 = u5.Num(a1, a2)
    v2 = v1 and v1[a3]

    if v2 == nil then
        return a4
    end

    return v2
end

function u5.Fits(a1, a2) -- Line: 357; upvalues: u5 (val); types: a1: table, a2: string?
    local v1 = u5.Get(a2)

    if not v1 then
        return false, "unknown", nil
    end

    local clan_2 = if type(a1.clan) ~= "string" then "None" else a1.clan
    local path_2 = if type(a1.path) ~= "string" then "Sorcerer" else a1.path

    if v1.Clans and not table.find(v1.Clans, clan_2) then
        return false, "clan", clan_2
    end

    if v1.NotPaths and table.find(v1.NotPaths, path_2) then
        return false, "path", path_2
    end

    if v1.Needs and v1.Needs.Energy then
        local Lineage = script.Parent:FindFirstChild("Lineage")
        local v2 = if not Lineage then nil else require(Lineage)
        local v3 = v2 and v2.Paths[path_2]

        if v3 and v3.Energy == "none" then
            return false, "energy", path_2
        end
    end

    return true, nil, nil
end

function u5.Blocks(a1, a2, a3) -- Line: 381; upvalues: u5 (val); types: a1: table?, a2: string, a3: string?
    local v1 = a1 and u5.Get(a1.special)

    if v1 and type(a3) == "string" then
        local v2

        if a2 == "clan" then
            v2 = false

            if v1.Clans ~= nil then
                v2 = not table.find(v1.Clans, a3)
            end

            return v2
        end

        if a2 == "path" then
            if v1.NotPaths and table.find(v1.NotPaths, a3) then
                return true
            end

            if v1.Needs and v1.Needs.Energy then
                local Lineage = script.Parent:FindFirstChild("Lineage")
                v2 = if not Lineage then nil else require(Lineage)
                local v3 = v2 and v2.Paths[a3]
                local v4 = false

                if v3 ~= nil then
                    v4 = v3.Energy == "none"
                end

                return v4
            end
        end

        return false
    end

    return false
end

function u5.Locks(a1) -- Line: 402; upvalues: u5 (val); types: a1: string?
    local v1 = u5.Get(a1)
    local v2 = {notPaths = {}}

    if not v1 then
        return v2
    end

    local v3 = v1.Clans and v1.Clans[1] or nil
    v2.clan = v3

    for i, j in v1.NotPaths or {} do
        table.insert(v2.notPaths, j)
    end

    if v1.Needs and v1.Needs.Energy then
        local Lineage = script.Parent:FindFirstChild("Lineage")
        v3 = if not Lineage then nil else require(Lineage)

        for k, n in if not v3 then {} else v3.Paths do
            if n.Energy == "none" and not table.find(v2.notPaths, k) then
                table.insert(v2.notPaths, k)
            end
        end
    end

    table.sort(v2.notPaths)

    return v2
end

function u5.LockLine(a1) -- Line: 425; upvalues: u5 (val); types: a1: string?
    local v1
    local v2 = u5.Locks(a1)
    local Lineage = script.Parent:FindFirstChild("Lineage")
    local v3 = if not Lineage then nil else require(Lineage)
    local v4 = {}

    if v2.clan then
        v1 = v3 and v3.Clans[v2.clan]
        table.insert(v4, "into the " .. (if not v1 then string.upper(v2.clan) else v1.Name) .. " clan")
    end

    v1 = #v2.notPaths

    if v1 > 0 then
        local v5
        v1 = {}
        local v6 = nil
        local v7 = nil

        for i, j in v2.notPaths, v6, v7 do
            v5 = v3 and v3.Paths[j]
            table.insert(v1, if not v5 then string.upper(j) else v5.Name)
        end

        table.insert(v4, "out of the " .. (table.concat(v1, " and ")) .. (if not (#v1 > 1) then " path" else " paths"))
    end

    if #v4 == 0 then
        return nil
    end

    return "Locks you " .. (table.concat(v4, " and ")) .. "."
end

function u5.Fix(a1, a2) -- Line: 448; upvalues: u5 (val); types: a1: table, a2: string?
    local v1 = {}

    if not u5.Get(a2) then
        return v1
    end

    local v2 = u5.Locks(a2)
    local clan_2 = if type(a1.clan) ~= "string" then "None" else a1.clan

    if v2.clan and clan_2 ~= v2.clan then
        v1.clan = v2.clan
    end

    if table.find(v2.notPaths, if type(a1.path) ~= "string" then "Sorcerer" else a1.path) then
        v1.path = "Sorcerer"
    end

    return v1
end

function u5.Roll(a1) -- Line: 466; upvalues: u5 (val); types: a1: userdata?
    local v1 = a1 or Random.new()
    local v2 = 0

    for i, j in u5.Tiers do
        v2 = v2 + j.Odds
    end

    local v3 = v1:NextNumber() * v2
    v2 = u5.Tiers[#u5.Tiers]

    for k, n in u5.Tiers do
        if v3 < n.Odds then
            v2 = n
            break
        end

        v3 = v3 - n.Odds
    end

    v3 = u5.InTier(v2.Id)

    return v3[v1:NextInteger(1, #v3)], v2.Id
end

function u5.CardText(a1, a2) -- Line: 486; upvalues: u5 (val); types: a1: string?, a2: string?
    local v1 = u5.Get(a1)

    if not v1 then
        return nil, nil
    end

    local Perma = if a2 ~= "perma" then v1.Base else v1.Perma
    local Text_2 = if type(v1.Text) ~= "function" then v1.Text else v1.Text(Perma)

    if type(v1.Note) == "function" then
        return Text_2, (v1.Note(Perma))
    end

    return Text_2, v1.Note
end

return u5