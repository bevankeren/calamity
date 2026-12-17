-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.Vows
-- Decompile time: 206.92 ms

local v1, v2, v3, v4, v5
local u1759 = {
    WeaponTypes = {
        Katana = "Katana",
        Staff = "Staff",
        Tanto = "Tanto",
        InvertedSpear = "Tanto",
        Glock = "Gun",
        DualPistols = "Gun",
        Axe = "Axe",
        Bow = "Bow",
        Rapier = "Rapier",
    },
    TypeNames = {
        Katana = "katana-type",
        Staff = "staff-type",
        Tanto = "tanto-type",
        Gun = "gun-type",
        Axe = "axe-type",
        Bow = "bow-type",
        Rapier = "rapier-type",
    },
    WeaponItems = {
        katana = "Katana",
        staff = "Staff",
        tanto = "Tanto",
        inverted_spear = "InvertedSpear",
        glock = "Glock",
        dual_pistols = "DualPistols",
        meimei_axe = "Axe",
        bow = "Bow",
        rapier = "Rapier",
    },
    ItemNames = {
        katana = "Katana",
        staff = "Glaive staff",
        tanto = "Tanto",
        inverted_spear = "Inverted Spear of Heaven",
        glock = "Glock",
        dual_pistols = "Dual Pistols",
        meimei_axe = "Mei Mei's Axe",
        bow = "Bow",
        rapier = "Rapier",
    },
}
u1759.WeaponTypes.PlayfulCloud = "Staff"
u1759.WeaponItems.playful_cloud = "PlayfulCloud"
u1759.WeaponTypes.SplitSoul = "Katana"
u1759.WeaponItems.split_soul_katana = "SplitSoul"
u1759.ItemNames.split_soul_katana = "Split Soul Katana"
u1759.ItemNames.playful_cloud = "Playful Cloud"
u1759.WeaponTypes.ThousandMiles = "Chain"
u1759.TypeNames.Chain = "chain-type"
u1759.WeaponItems.thousand_miles = "ThousandMiles"
u1759.WeaponTypes.Kamutoke = "Tanto"
u1759.WeaponItems.kamutoke = "Kamutoke"
u1759.ItemNames.kamutoke = "Kamutoke"
u1759.ItemNames.thousand_miles = "Chain of a Thousand Miles"

function u1759.TypeOf(a1) -- Line: 46; upvalues: u1759 (val); types: a1: string?
    if a1 then
        return u1759.WeaponTypes[a1]
    end

    return nil
end

u1759.Lengths = {
    once = {Name = "once", Mul = 1, Words = ""},
    s10 = {Name = "10 s", Mul = 0.3, Words = "for ten seconds", Seconds = 10},
    s30 = {Name = "30 s", Mul = 0.5, Words = "for thirty seconds", Seconds = 30},
    s60 = {Name = "60 s", Mul = 0.75, Words = "for a minute", Seconds = 60},
    fight = {Name = "this fight", Mul = 1, Words = "until this fight ends"},
    on = {Name = "while on", Mul = 1, Words = "while I hold it"},
    life = {Name = "this life", Mul = 2, Words = "until I die"},
    forever = {Name = "forever", Mul = 4, Words = "forever"},
}
u1759.LengthOrder = {"once", "s10", "s30", "s60", "fight", "on", "life", "forever"}
u1759.LengthsFor = {
    sworn = {life = true, forever = true},
    trigger = {
        once = true,
        s10 = true,
        s30 = true,
        s60 = true,
        fight = true,
        life = true,
        forever = true,
    },
    toggle = {on = true},
    event = {
        once = true,
        s10 = true,
        s30 = true,
        s60 = true,
        fight = true,
        life = true,
        forever = true,
    },
    pact = {fight = true, life = true},
}
u1759.LongHold = 1.5
u1759.Hold = 0.4
u1759.Conditions = {
    hp50 = {Name = "health under 50%", Mul = 0.6, Words = "while my health is under half"},
    hp30 = {Name = "health under 30%", Mul = 0.4, Words = "while my health is under a third"},
    early = {Name = "fight under 45 s", Mul = 0.65, Words = "until a fight has run 45 seconds"},
    late = {Name = "fight past 45 s", Mul = 0.35, Words = "once a fight has run 45 seconds"},
    night = {Name = "at night", Mul = 0.5, Words = "at night"},
    owndomain = {Name = "in my own domain", Mul = 0.4, Words = "inside my own domain"},
    near8 = {Name = "within 8 studs", Mul = 0.7, Words = "within 8 studs of the last foe I hit"},
    alone = {Name = "no party near", Mul = 0.8, Words = "with no party member near"},
    boss = {Name = "fighting a boss", Mul = 0.6, Words = "against a boss"},
    vspartner = {Name = "fighting them", Mul = 0.7, Words = "while we fight each other", Pact = true},
    nearpartner = {Name = "near them", Mul = 0.7, Words = "while we're near each other", Pact = true},
}
u1759.ConditionOrder = {
    "hp50",
    "hp30",
    "early",
    "late",
    "night",
    "owndomain",
    "near8",
    "alone",
    "boss",
    "vspartner",
    "nearpartner",
}
u1759.Events = {
    Bloodied = {Name = "Bloodied", Text = "my health drops under half"},
    LastLegs = {Name = "Last Legs", Text = "my health drops under a third"},
    Downed = {Name = "Downed", Text = "I'm downed"},
    Grabbed = {Name = "Grabbed", Text = "I'm grabbed"},
    GuardBroken = {Name = "Guard Broken", Text = "my guard breaks"},
    Inside = {Name = "Inside", Text = "a domain closes round me"},
    BlackFlash = {Name = "Black Flash", Text = "I land a black flash"},
    Parry = {Name = "Parry", Text = "I land a parry"},
    AllyDown = {Name = "Ally Down", Text = "a party member falls"},
    FirstBlow = {Name = "First Blow", Text = "a fight starts"},
    Dry = {Name = "Dry", Text = "my cursed energy runs dry"},
    Maimed = {Name = "Maimed", Text = "I lose a limb"},
}
u1759.EventOrder = {
    "Bloodied",
    "LastLegs",
    "Downed",
    "Grabbed",
    "GuardBroken",
    "Inside",
    "BlackFlash",
    "Parry",
    "AllyDown",
    "FirstBlow",
    "Dry",
    "Maimed",
}
u1759.EventGain = 1.2
u1759.PactGive = 1.25
u1759.Caps = {
    Blow = 0.75,
    Cost = 0.4,
    Charge = 0.6,
    MaxCE = 0.4,
    Taken = 0.25,
    Cooldown = 0.4,
    Flash = 2,
    Floor = 0.5,
}

function u1759.SlotsAt(a1) -- Line: 123; types: a1: number?
    local v1 = tonumber(a1) or 0
    local v2 = if not (v1 >= 40) then
        if not (v1 >= 25) then if not (v1 >= 10) then 0 else 1 else 2
    else
        3

    if v1 >= 35 then
        return v2, 3
    end

    if v1 >= 20 then
        return v2, 2
    end

    if v1 >= 5 then
        return v2, 1
    end

    return v2, 0
end

u1759.MaxPacts = 3
u1759.MaxDrafts = 10
local u114 = {
    [10] = "a tenth",
    [20] = "a fifth",
    [25] = "a quarter",
    [30] = "almost a third",
    [40] = "two fifths",
    [50] = "half",
}

local function v6(a1) -- Line: 134; upvalues: u114 (val); types: a1: number
    return u114[a1] or (tostring(a1)) .. "%"
end

local function v7(a1) -- Line: 137
    return (math.max(1, (math.floor((tonumber(a1.N)) or 1))))
end

local v8 = {
    s10 = true,
    s30 = true,
    s60 = true,
    fight = true,
    on = true,
}
u1759.PhraseMax = 24
u1759.Phrases = {
    "Phase",
    "Twilight",
    "Paramita",
    "Nine Ropes",
    "Polarized Light",
    "Crow and Declaration",
    "Between Front and Back",
    "Scale of the Dragon",
    "Recoil",
    "Twin Meteors",
    "Hollow",
    "Open",
    "Dismantle",
    "Cleave",
    "By my blood",
    "By my bones",
    "Sealed in iron",
    "The earth answers",
    "Black sun",
    "Red moon",
    "Hear me",
    "I bind myself",
    "Thrice over",
    "Nothing held back",
}

function u1759.Spoken(a1) -- Line: 159
    local v1
    local Say = false

    if type(a1) == "table" then
        Say = a1.Say
    end

    if type(Say) ~= "table" then
        return nil, 0
    end

    local v2 = {}

    for i = 1, (math.min(math.max(1, (math.floor((tonumber(a1.N)) or 1))), 60)) do
        v1 = Say[i]

        if type(v1) == "string" and v1 ~= "" then
            table.insert(v2, v1)
        end
    end

    return if not (#v2 > 0) then nil else "\"" .. (table.concat(v2, ", ")) .. "\"", #v2
end

local v9 = {
    s10 = true,
    s30 = true,
    s60 = true,
    fight = true,
    on = true,
}
local v10 = {
    s10 = true,
    s30 = true,
    s60 = true,
    fight = true,
    life = true,
}
local v11 = {once = true}
local u1770 = {}
u1759.Blocks = u1770
u1770.NoType = {
    Side = "Give",
    Kind = "Seal",
    Group = "Seals",
    Name = "Never wield a weapon type",
    W = 4,
    Attach = "Type",
    Settings = "Types",
    Words = function(a1) -- Line: 182; upvalues: u1759 (val)
        return "I will never wield a " .. (u1759.TypeNames[a1.S] or "weapon") .. " weapon"
    end,
}
u1770.NoWeapon = {
    Side = "Give",
    Kind = "Seal",
    Group = "Seals",
    Name = "Never wield one weapon",
    W = 2,
    Attach = "Weapon",
    Settings = "Weapons",
    Words = function(a1) -- Line: 184; upvalues: u1759 (val)
        return "I will never wield my " .. (u1759.ItemNames[a1.S] or "weapon")
    end,
}
u1770.NoMove = {
    Side = "Give",
    Kind = "Seal",
    Group = "Seals",
    Name = "Never cast one move",
    W = 2,
    Attach = "Move",
    Settings = "Moves",
    Words = function(a1) -- Line: 186
        return "I will never cast " .. tostring(a1.S or "it")
    end,
}
u1770.NoTech = {
    Side = "Give",
    Kind = "Seal",
    Group = "Seals",
    Name = "No technique moves",
    W = 8,
    Needs = "Technique",
    Words = function() -- Line: 188
        return "I won't use my technique"
    end,
}
u1770.NoRCT = {
    Side = "Give",
    Kind = "Seal",
    Group = "Seals",
    Name = "No RCT",
    W = 3,
    Needs = "Reversed Cursed Technique",
    Words = function() -- Line: 190
        return "I won't heal myself with reversed cursed energy"
    end,
}
u1770.NoDomain = {
    Side = "Give",
    Kind = "Seal",
    Group = "Seals",
    Name = "No Domain Expansion",
    W = 3,
    Needs = "Domain",
    Words = function() -- Line: 192
        return "I won't open my domain"
    end,
}
u1770.NoSimple = {
    Side = "Give",
    Kind = "Seal",
    Group = "Seals",
    Name = "No Simple Domain",
    W = 1,
    Needs = "Simple Domain",
    Words = function() -- Line: 194
        return "I won't use Simple Domain"
    end,
}
u1770.NoVeil = {
    Side = "Give",
    Kind = "Seal",
    Group = "Seals",
    Name = "No Veil",
    W = 1,
    Needs = "Veil",
    Words = function() -- Line: 196
        return "I won't drop a veil"
    end,
}
u1770.NoAmp = {
    Side = "Give",
    Kind = "Seal",
    Group = "Seals",
    Name = "No Domain Amplification",
    W = 1,
    Needs = "Domain Amplification",
    Words = function() -- Line: 198
        return "I won't wrap my domain round me"
    end,
}
u1770.NoBlock = {
    Side = "Give",
    Kind = "Seal",
    Group = "Seals",
    Name = "No blocking",
    W = 4,
    Words = function() -- Line: 200
        return "I won't raise my guard"
    end,
}
u1770.Arm = {
    Side = "Give",
    Kind = "Body",
    Group = "Body",
    Name = "Lose an arm",
    W = 4,
    Settings = "Sides",
    Lengths = v8,
    Weight = function(a1) -- Line: 204
        if a1.S == "Right" then
            return 5
        end

        return 4
    end,
    Words = function(a1) -- Line: 205
        return "I give my " .. (string.lower((tostring(a1.S or "left")))) .. " arm"
    end,
}
u1770.Leg = {
    Side = "Give",
    Kind = "Body",
    Group = "Body",
    Name = "Lose a leg",
    W = 5,
    Settings = "Sides",
    Lengths = v8,
    Words = function(a1) -- Line: 207
        return "I give my " .. (string.lower((tostring(a1.S or "left")))) .. " leg"
    end,
}
u1770.Legs = {
    Side = "Give",
    Kind = "Body",
    Group = "Body",
    Name = "Lose both legs",
    W = 14,
    Lengths = v8,
    Words = function() -- Line: 209
        return "I give both my legs"
    end,
}
u1770.Arms = {
    Side = "Give",
    Kind = "Body",
    Group = "Body",
    Name = "Lose both arms",
    W = 12,
    Lengths = v8,
    Words = function() -- Line: 213
        return "I give both my arms"
    end,
}
u1759.BreakMul = 1.5
u1770.BreakArm = {
    Side = "Give",
    Kind = "Body",
    Group = "Body",
    Name = "Break an arm",
    W = 6,
    Settings = "Sides",
    Lengths = v8,
    Weight = function(a1) -- Line: 227
        return (if a1.S ~= "Right" then 4 else 5) * 1.5
    end,
    Words = function(a1) -- Line: 228
        return "I break my " .. (string.lower((tostring(a1.S or "left")))) .. " arm"
    end,
}
u1770.BreakLeg = {
    Side = "Give",
    Kind = "Body",
    Group = "Body",
    Name = "Break a leg",
    W = 7.5,
    Settings = "Sides",
    Lengths = v8,
    Words = function(a1) -- Line: 230
        return "I break my " .. (string.lower((tostring(a1.S or "left")))) .. " leg"
    end,
}
u1770.BreakLegs = {
    Side = "Give",
    Kind = "Body",
    Group = "Body",
    Name = "Break both legs",
    W = 21,
    Lengths = v8,
    Words = function() -- Line: 232
        return "I break both my legs"
    end,
}
u1770.BreakArms = {
    Side = "Give",
    Kind = "Body",
    Group = "Body",
    Name = "Break both arms",
    W = 18,
    Lengths = v8,
    Words = function() -- Line: 234
        return "I break both my arms"
    end,
}

for i, j in {Arm = "Arm", Leg = "Leg", Legs = "Legs", Arms = "Arms"} do
    v8 = u1770["Break" .. i]
    v2 = u1770[i]
    v3 = u1770[i]
    v4 = u1770[i]
    v5 = "Break" .. i
    v2.Limb = j
    v3.Needs = "Regrow"
    v4.Pair = v5
    v8.Limb = j
    v8.Needs = "NoRegrow"
    v8.Pair = i
    v8.Breaks = true
end

function u1759.LimbsOf(a1) -- Line: 242; upvalues: u1770 (val)
    local v1 = false

    if type(a1) == "table" then
        v1 = u1770[a1.B]
    end

    local Limb = v1 and v1.Limb

    if Limb ~= "Arm" and Limb ~= "Leg" then
        if Limb == "Legs" then
            return {"Left Leg", "Right Leg"}
        end

        if Limb == "Arms" then
            return {"Left Arm", "Right Arm"}
        end

        return {}
    end

    return {(tostring(a1.S or "Left")) .. " " .. Limb}
end

u1770.MaxHP = {
    Side = "Give",
    Kind = "Body",
    Group = "Body",
    Name = "Max health",
    W = 1.5,
    Steps = 5,
    Per = 10,
    Stat = "MaxHP",
    Words = function(a1) -- Line: 255; upvalues: u114 (val)
        local v1 = math.max(1, (math.floor((tonumber(a1.N)) or 1))) * 10
        local v2 = u114[v1] or (tostring(v1)) .. "%"

        return "I give up " .. v2 .. " of my health"
    end,
}
u1770.Taken = {
    Side = "Give",
    Kind = "Body",
    Group = "Body",
    Name = "Damage taken",
    W = 2,
    Steps = 5,
    Per = 10,
    Stat = "Taken",
    Words = function(a1) -- Line: 257
        return "I take "
            .. math.max(1, (math.floor((tonumber(a1.N)) or 1))) * 10
                .. "% more from every blow"
    end,
}
u1770.Weaker = {
    Side = "Give",
    Kind = "Body",
    Group = "Body",
    Name = "Dealt damage down",
    W = 2,
    Steps = 5,
    Per = 10,
    Stat = "Dealt",
    Words = function(a1) -- Line: 259; upvalues: u114 (val)
        local v1 = math.max(1, (math.floor((tonumber(a1.N)) or 1))) * 10
        local v2 = u114[v1] or (tostring(v1)) .. "%"

        return "I hold back " .. v2 .. " of my strength"
    end,
}
u1770.HPDrain = {
    Side = "Give",
    Kind = "Body",
    Group = "Body",
    Name = "Health drain",
    W = 3,
    Steps = 5,
    Per = 1,
    Stat = "HPDrain",
    Lengths = v9,
    Words = function(a1) -- Line: 261
        return "my health bleeds "
            .. (math.max(1, (math.floor((tonumber(a1.N)) or 1)))) .. "% a second"
    end,
}
u1770.MaxCE = {
    Side = "Give",
    Kind = "Energy",
    Group = "Energy",
    Name = "Max cursed energy",
    W = 1,
    Steps = 5,
    Per = 10,
    Stat = "MaxCE",
    Needs = "Energy",
    Words = function(a1) -- Line: 265; upvalues: u114 (val)
        local v1 = math.max(1, (math.floor((tonumber(a1.N)) or 1))) * 10
        local v2 = u114[v1] or (tostring(v1)) .. "%"

        return "I give up " .. v2 .. " of my cursed energy"
    end,
}
u1770.CEDrain = {
    Side = "Give",
    Kind = "Energy",
    Group = "Energy",
    Name = "Cursed energy drain",
    W = 2,
    Steps = 5,
    Per = 1,
    Stat = "CEDrain",
    Needs = "Energy",
    Lengths = v9,
    Words = function(a1) -- Line: 267
        return "my cursed energy bleeds "
            .. (math.max(1, (math.floor((tonumber(a1.N)) or 1)))) .. "% a second"
    end,
}
u1770.PayHP = {
    Side = "Give",
    Kind = "Instant",
    Group = "Instant",
    Name = "Health now",
    W = 1,
    Lengths = v11,
    Words = function() -- Line: 271
        return "I give a fifth of my health"
    end,
}
u1770.Incant = {
    Side = "Give",
    Kind = "Instant",
    Group = "Instant",
    Name = "Incantation",
    W = 2,
    Steps = 3,
    Says = true,
    Lengths = v11,
    Words = function(a1) -- Line: 273; upvalues: u1759 (val)
        local v1, v2 = u1759.Spoken(a1)
        local v3 = math.max(1, (math.floor((tonumber(a1.N)) or 1)))
        local v4 = v3 .. " second" .. (if not (v3 > 1) then "" else "s")

        if v1 and v3 <= v2 then
            return "I speak " .. v1 .. " aloud first"
        end

        if v1 then
            return "I speak " .. v1 .. " aloud for " .. v4 .. " first"
        end

        return "I speak it aloud for " .. v4 .. " first"
    end,
}
u1770.PayCE = {
    Side = "Give",
    Kind = "Instant",
    Group = "Instant",
    Name = "Cursed energy now",
    W = 1,
    Needs = "Energy",
    Lengths = v11,
    Words = function() -- Line: 283
        return "I give almost a third of my cursed energy"
    end,
}
u1770.PayRCT = {
    Side = "Give",
    Kind = "Instant",
    Group = "Instant",
    Name = "RCT efficiency now",
    W = 1,
    Needs = "Reversed Cursed Technique",
    Lengths = v11,
    Words = function() -- Line: 285
        return "I give half my reversal"
    end,
}
u1770.Stake = {
    Side = "Give",
    Kind = "Instant",
    Group = "Instant",
    Name = "Stake a life",
    W = 12,
    Needs = "Perma",
    Lengths = v11,
    Words = function() -- Line: 287
        return "I give one of my lives"
    end,
}
u1770.Stay = {
    Side = "Give",
    Kind = "Oath",
    Group = "Oaths",
    Name = "Stay in the fight",
    W = 2,
    Lengths = v10,
    Words = function() -- Line: 291
        return "I won't run from this fight"
    end,
}
u1770.OneFoe = {
    Side = "Give",
    Kind = "Oath",
    Group = "Oaths",
    Name = "One foe",
    W = 3,
    Lengths = v10,
    Words = function() -- Line: 293
        return "I'll strike no one but the first foe I hit"
    end,
}
u1770.Untouchable = {
    Side = "Give",
    Kind = "Oath",
    Group = "Oaths",
    Name = "Untouchable",
    W = 4,
    Lengths = {s10 = true, s30 = true},
    Words = function() -- Line: 295
        return "nothing will touch me"
    end,
}
u1770.Dealt = {
    Side = "Gain",
    Kind = "Lasting",
    Group = "Lasting",
    Name = "Dealt damage",
    W = 2,
    Steps = 5,
    Per = 10,
    Stat = "Dealt",
    Words = function(a1) -- Line: 299
        return "I hit "
            .. math.max(1, (math.floor((tonumber(a1.N)) or 1))) * 10 .. "% harder"
    end,
}
u1770.TechUp = {
    Side = "Gain",
    Kind = "Lasting",
    Group = "Lasting",
    Name = "Technique damage",
    W = 2,
    Steps = 4,
    Per = 15,
    Stat = "Tech",
    Needs = "Technique",
    Words = function(a1) -- Line: 301
        return "my technique hits "
            .. math.max(1, (math.floor((tonumber(a1.N)) or 1))) * 15 .. "% harder"
    end,
}
u1770.PhysUp = {
    Side = "Gain",
    Kind = "Lasting",
    Group = "Lasting",
    Name = "Physical damage",
    W = 2,
    Steps = 4,
    Per = 15,
    Stat = "Phys",
    Words = function(a1) -- Line: 303
        return "my body hits "
            .. math.max(1, (math.floor((tonumber(a1.N)) or 1))) * 15 .. "% harder"
    end,
}
u1770.Cheap = {
    Side = "Gain",
    Kind = "Lasting",
    Group = "Lasting",
    Name = "Cursed energy cost",
    W = 2,
    Steps = 4,
    Per = 10,
    Stat = "Cost",
    Needs = "Energy",
    Words = function(a1) -- Line: 305
        return "my cursed energy goes "
            .. math.max(1, (math.floor((tonumber(a1.N)) or 1))) * 10 .. "% further"
    end,
}
u1770.Charge = {
    Side = "Gain",
    Kind = "Lasting",
    Group = "Lasting",
    Name = "Charge speed",
    W = 1,
    Steps = 3,
    Per = 20,
    Stat = "Charge",
    Needs = "Energy",
    Words = function(a1) -- Line: 307
        return "my cursed energy gathers "
            .. math.max(1, (math.floor((tonumber(a1.N)) or 1))) * 20 .. "% faster"
    end,
}
u1770.MoreCE = {
    Side = "Gain",
    Kind = "Lasting",
    Group = "Lasting",
    Name = "Max cursed energy",
    W = 1.5,
    Steps = 3,
    Per = 15,
    Stat = "MoreCE",
    Needs = "Energy",
    Words = function(a1) -- Line: 309
        return "I hold "
            .. math.max(1, (math.floor((tonumber(a1.N)) or 1))) * 15
                .. "% more cursed energy"
    end,
}
u1770.Tough = {
    Side = "Gain",
    Kind = "Lasting",
    Group = "Lasting",
    Name = "Damage taken down",
    W = 3,
    Steps = 2,
    Per = 10,
    Stat = "Tough",
    Words = function(a1) -- Line: 311
        return "every blow takes "
            .. math.max(1, (math.floor((tonumber(a1.N)) or 1))) * 10 .. "% less from me"
    end,
}
u1770.Guard = {
    Side = "Gain",
    Kind = "Lasting",
    Group = "Lasting",
    Name = "Guard holds",
    W = 1,
    Steps = 3,
    Per = 20,
    Stat = "Guard",
    Words = function(a1) -- Line: 313
        return "my guard wears "
            .. math.max(1, (math.floor((tonumber(a1.N)) or 1))) * 20 .. "% slower"
    end,
}
u1770.RCTHeal = {
    Side = "Gain",
    Kind = "Lasting",
    Group = "Lasting",
    Name = "RCT heals more",
    W = 1,
    Steps = 2,
    Per = 25,
    Stat = "RCTHeal",
    Needs = "Reversed Cursed Technique",
    Words = function(a1) -- Line: 315
        return "my reversal heals "
            .. math.max(1, (math.floor((tonumber(a1.N)) or 1))) * 25 .. "% more"
    end,
}
u1770.RCTSlow = {
    Side = "Gain",
    Kind = "Lasting",
    Group = "Lasting",
    Name = "RCT wears slower",
    W = 1,
    Steps = 2,
    Per = 30,
    Stat = "RCTWear",
    Needs = "Reversed Cursed Technique",
    Words = function(a1) -- Line: 317
        return "my reversal wears "
            .. math.max(1, (math.floor((tonumber(a1.N)) or 1))) * 30 .. "% slower"
    end,
}
u1770.Flash = {
    Side = "Gain",
    Kind = "Lasting",
    Group = "Lasting",
    Name = "Black flash odds",
    W = 2.5,
    Steps = 2,
    Per = 50,
    Stat = "Flash",
    Needs = "Energy",
    Words = function(a1) -- Line: 319
        return "black flashes come "
            .. (if not (2 <= (math.max(1, (math.floor((tonumber(a1.N)) or 1))))) then
                "half again"
            else
                "twice")
                .. " as often"
    end,
}
u1770.Quicker = {
    Side = "Gain",
    Kind = "Lasting",
    Group = "Lasting",
    Name = "Cooldowns",
    W = 2.5,
    Steps = 4,
    Per = 10,
    Stat = "Cooldown",
    Words = function(a1) -- Line: 321
        return "my moves come back "
            .. math.max(1, (math.floor((tonumber(a1.N)) or 1))) * 10 .. "% sooner"
    end,
}
u1770.Borrow = {
    Side = "Gain",
    Kind = "Instant",
    Group = "Instant",
    Name = "Borrow a move",
    Settings = "Borrowable",
    Needs = "Technique",
    Lengths = v11,
    Words = function(a1) -- Line: 325
        return "let me use " .. (tostring(a1.S or "it")) .. ", once"
    end,
}
u1770.Maximum = {
    Side = "Gain",
    Kind = "Instant",
    Group = "Instant",
    Name = "Maximum",
    W = 2.5,
    Settings = "Moves",
    Lengths = v11,
    Words = function(a1) -- Line: 327
        return "my next " .. (tostring(a1.S or "move")) .. " goes at its maximum"
    end,
}
u1770.VowMove = {
    Side = "Gain",
    Kind = "Instant",
    Group = "Instant",
    Name = "Vow move",
    Settings = "VowMoves",
    Lengths = v11,
    Words = function(a1) -- Line: 329; upvalues: u1759 (val)
        local VowMoveById = u1759.VowMoveById and u1759.VowMoveById[a1.S or ""]

        if VowMoveById then
            return VowMoveById.Words
        end

        return "let me use my vow's own move, once"
    end,
}
u1770.GetUp = {
    Side = "Gain",
    Kind = "Instant",
    Group = "Instant",
    Name = "Get up",
    W = 4,
    Event = "Downed",
    Lengths = v11,
    Words = function() -- Line: 334
        return "I stand back up"
    end,
}
u1770.Fill = {
    Side = "Gain",
    Kind = "Instant",
    Group = "Instant",
    Name = "Fill cursed energy",
    W = 2,
    Needs = "Energy",
    Lengths = v11,
    Words = function() -- Line: 336
        return "fill me with cursed energy"
    end,
}
u1770.BreakFree = {
    Side = "Gain",
    Kind = "Instant",
    Group = "Instant",
    Name = "Break free",
    W = 1.5,
    Lengths = v11,
    Words = function() -- Line: 338
        return "let me go"
    end,
}
u1770.Ready = {
    Side = "Gain",
    Kind = "Instant",
    Group = "Instant",
    Name = "Clear a cooldown",
    W = 1,
    Settings = "Moves",
    Lengths = v11,
    Words = function(a1) -- Line: 340
        return (tostring(a1.S or "my move")) .. " is ready again"
    end,
}
u1770.Cleanse = {
    Side = "Gain",
    Kind = "Instant",
    Group = "Instant",
    Name = "Cleanse",
    W = 1,
    Lengths = v11,
    Words = function() -- Line: 342
        return "my wounds and burns close"
    end,
}

function v11(a1, a2, a3, a4, a5, a6)
    -- Line: 345
    -- upvalues: u1770 (val)
    -- types: a1: string, a2: string, a3: number, a5: function
    local v1 = {
        Side = "Give",
        Kind = "MovePrice",
        Group = "Move",
        Move = true,
        Name = a2,
        W = a3,
        Fits = a4,
        Words = a5,
    }

    for i, j in a6 or {} do
        v1[i] = j
    end

    u1770[a1] = v1
end

function v10(a1, a2, a3, a4, a5, a6)
    -- Line: 352
    -- upvalues: u1770 (val)
    -- types: a1: string, a2: string, a3: number, a5: function
    local v1 = {
        Side = "Gain",
        Kind = "MoveBuff",
        Group = "Move",
        Move = true,
        Name = a2,
        W = a3,
        Fits = a4,
        Words = a5,
    }

    for i, j in a6 or {} do
        v1[i] = j
    end

    u1770[a1] = v1
end

v11(
    "Announce",
    "Announce",
    1,
    "any",
    function(a1) -- Line: 363
        return "a mark warns them as I cast " .. tostring(a1.On or "it")
    end
)

v11(
    "SlowWind",
    "Slow windup",
    1,
    "notmover",
    function(a1) -- Line: 364
        return (tostring(a1.On or "it"))
            .. " comes out "
                .. (string.format("%.1f", math.max(1, (math.floor((tonumber(a1.N)) or 1))) * 0.3))
                    .. " s later"
    end,
    {Steps = 2}
)

v11(
    "MIncant",
    "Incantation",
    2,
    "any",
    function(a1) -- Line: 365; upvalues: u1759 (val)
        local v1, v2 = u1759.Spoken(a1)
        local v3 = math.max(1, (math.floor((tonumber(a1.N)) or 1)))
        local v4 = tostring(a1.On or "it")
        local v5 = if not v1 then
            if not v1 then "it aloud for " .. v3 .. " s" else v1 .. " aloud for " .. v3 .. " s"
        else
            if not (v3 <= v2) then
                if not v1 then "it aloud for " .. v3 .. " s" else v1 .. " aloud for " .. v3 .. " s"
            else
                v1 .. " aloud"

        return "before " .. v4 .. ", I speak " .. v5
    end,
    {Steps = 3, Says = true}
)

v11(
    "CloseOnly",
    "Close range only",
    1.5,
    {Projectile = true, Beam = true, Area = true},
    function(a1) -- Line: 371
        return "I cast " .. (tostring(a1.On or "it")) .. " only within 8 studs of a foe"
    end
)

v11(
    "FarOnly",
    "Long range only",
    1.5,
    {Projectile = true, Beam = true, Area = true},
    function(a1) -- Line: 372
        return "I cast " .. (tostring(a1.On or "it")) .. " only from 25 studs away"
    end
)

v3 = {
    Steps = 2,
    Retired = true,
    Weight = function(a1) -- Line: 374
        if 2 <= (math.max(1, (math.floor((tonumber(a1.N)) or 1)))) then
            return 2.5
        end

        return 1.5
    end,
}
v11(
    "Resort",
    "Last resort",
    1.5,
    "any",
    function(a1) -- Line: 373
        return "I cast "
            .. (tostring(a1.On or "it"))
                .. " only under "
                    .. (if not (2 <= (math.max(1, (math.floor((tonumber(a1.N)) or 1))))) then
                        "half"
                    else
                        "a third")
                        .. " of my health"
    end,
    v3
)

v3 = {
    Steps = 2,
    Weight = function(a1) -- Line: 376
        if 2 <= (math.max(1, (math.floor((tonumber(a1.N)) or 1)))) then
            return 2
        end

        return 1
    end,
}
v11(
    "Limited",
    "Uses a fight",
    1,
    "any",
    function(a1) -- Line: 375
        return "I cast "
            .. (tostring(a1.On or "it"))
                .. " "
                    .. (if not (2 <= (math.max(1, (math.floor((tonumber(a1.N)) or 1))))) then
                        "twice"
                    else
                        "once")
                        .. " a fight"
    end,
    v3
)

v11(
    "Opener",
    "Opener",
    2,
    "any",
    function(a1) -- Line: 377
        return "I cast " .. (tostring(a1.On or "it")) .. " only to open a fight"
    end
)

v11(
    "AfterParry",
    "After a parry",
    2,
    "any",
    function(a1) -- Line: 378
        return "I cast " .. (tostring(a1.On or "it")) .. " only right after a parry"
    end
)

v11(
    "AfterFlash",
    "After a black flash",
    2.5,
    "any",
    function(a1) -- Line: 379
        return "I cast " .. (tostring(a1.On or "it")) .. " only right after a black flash"
    end,
    {Needs = "Energy"}
)

v11(
    "ComboEnd",
    "Combo end",
    1.5,
    "any",
    function(a1) -- Line: 380
        return "I cast " .. (tostring(a1.On or "it")) .. " only to end a string"
    end
)

v11(
    "Grounded",
    "Grounded only",
    0.5,
    "any",
    function(a1) -- Line: 381
        return "I cast " .. (tostring(a1.On or "it")) .. " only on the ground"
    end
)

v11(
    "Airborne",
    "Airborne only",
    1.5,
    "any",
    function(a1) -- Line: 382
        return "I cast " .. (tostring(a1.On or "it")) .. " only in the air"
    end
)

v11(
    "Rooted",
    "Rooted",
    1,
    "notmover",
    function(a1) -- Line: 383
        return "I can't move as I cast " .. tostring(a1.On or "it")
    end
)

v11(
    "SlowCD",
    "Longer cooldown",
    1,
    "any",
    function(a1) -- Line: 384
        return (tostring(a1.On or "it"))
            .. " takes "
                .. (if not (2 <= (math.max(1, (math.floor((tonumber(a1.N)) or 1))))) then
                    "half again"
                else
                    "twice")
                    .. " as long to come back"
    end,
    {Steps = 2}
)

v11(
    "Costly",
    "Costs more",
    1,
    "costs",
    function(a1) -- Line: 385
        return (tostring(a1.On or "it"))
            .. " costs "
                .. (if not (2 <= (math.max(1, (math.floor((tonumber(a1.N)) or 1))))) then
                    "half again"
                else
                    "twice")
                    .. " as much"
    end,
    {Steps = 2}
)

v11(
    "BloodPrice",
    "Blood price",
    2,
    "any",
    function(a1) -- Line: 386
        return "each " .. (tostring(a1.On or "cast")) .. " takes a twentieth of my health"
    end
)

v11(
    "Backlash",
    "Backlash",
    2,
    {Area = true},
    function(a1) -- Line: 387
        return (tostring(a1.On or "it")) .. " hurts me too"
    end
)

v11(
    "Telegraph",
    "Telegraph",
    1,
    {Area = true, Projectile = true},
    function(a1) -- Line: 388
        return "a ring shows them where " .. (tostring(a1.On or "it")) .. " lands"
    end
)

v11(
    "Slower",
    "Slower",
    1,
    {Projectile = true},
    function(a1) -- Line: 389
        return (tostring(a1.On or "it")) .. " flies slower"
    end
)

v11(
    "Spent",
    "Spent",
    1.5,
    "any",
    function(a1) -- Line: 390
        return "after " .. (tostring(a1.On or "it")) .. ", my technique rests for 3 seconds"
    end
)

v11(
    "OneTarget",
    "One target",
    1.5,
    "hurts",
    function(a1) -- Line: 391
        return (tostring(a1.On or "it")) .. " hurts no one but the first foe I struck"
    end
)

v10(
    "Harder",
    "Harder",
    0.5,
    "hurts",
    function(a1) -- Line: 394
        return (tostring(a1.On or "it"))
            .. " hits "
                .. math.max(1, (math.floor((tonumber(a1.N)) or 1))) * 20 .. "% harder"
    end,
    {Steps = 3}
)

v10(
    "MUnblock",
    "Can't be blocked",
    2.5,
    "hurts",
    function(a1) -- Line: 395
        return (tostring(a1.On or "it")) .. " can't be blocked"
    end
)

v10(
    "MUnparry",
    "Can't be parried",
    1.5,
    "hurts",
    function(a1) -- Line: 396
        return (tostring(a1.On or "it")) .. " can't be parried"
    end
)

v10(
    "MBreak",
    "Breaks guard",
    2,
    "hurts",
    function(a1) -- Line: 397
        return (tostring(a1.On or "it")) .. " breaks a guard"
    end
)

v10(
    "MFree",
    "Free",
    1.5,
    "costs",
    function(a1) -- Line: 398
        return (tostring(a1.On or "it")) .. " costs nothing"
    end
)

v10(
    "MCheap",
    "Cheaper",
    0.75,
    "costs",
    function(a1) -- Line: 399
        return (tostring(a1.On or "it")) .. " costs half"
    end
)

v10(
    "MQuick",
    "Quicker cooldown",
    1,
    "notmover",
    function(a1) -- Line: 400
        return (tostring(a1.On or "it"))
            .. " comes back "
                .. math.max(1, (math.floor((tonumber(a1.N)) or 1))) * 25 .. "% sooner"
    end,
    {Steps = 2}
)

v10(
    "QuickWind",
    "Quick windup",
    1.5,
    "notmover",
    function(a1) -- Line: 401
        return (tostring(a1.On or "it")) .. " comes out sooner"
    end
)

v10(
    "Bigger",
    "Bigger",
    1,
    {Strike = true, Projectile = true, Area = true, Beam = true},
    function(a1) -- Line: 402
        return (tostring(a1.On or "it"))
            .. " is "
                .. (if not (2 <= (math.max(1, (math.floor((tonumber(a1.N)) or 1))))) then
                    "30"
                else
                    "60")
                    .. "% bigger"
    end,
    {Steps = 2}
)

v10(
    "Further",
    "Further",
    1,
    {Projectile = true, Beam = true, Area = true},
    function(a1) -- Line: 403
        return (tostring(a1.On or "it")) .. " reaches further"
    end
)

v10(
    "Faster",
    "Faster",
    1,
    {Projectile = true},
    function(a1) -- Line: 404
        return (tostring(a1.On or "it")) .. " flies faster"
    end
)

v10(
    "Pierce",
    "Pierce",
    1.5,
    {Projectile = true, Beam = true},
    function(a1) -- Line: 405
        return (tostring(a1.On or "it")) .. " goes through the first body"
    end
)

v10(
    "Echo",
    "Echo",
    2,
    "hurts",
    function(a1) -- Line: 406
        return (tostring(a1.On or "it")) .. " lands twice"
    end
)

v10(
    "Tag",
    "Tag",
    1.5,
    "hurts",
    function(a1) -- Line: 407
        local v1 = {
            Bleed = "bleeds them",
            Burn = "sets them alight",
            Poison = "poisons them",
            Launch = "throws them up",
            Slam = "slams them down",
        }
        return (tostring(a1.On or "it")) .. " " .. v1[a1.S or "Bleed"] or "marks them"
    end,
    {Settings = "Tags"}
)

v10(
    "MStun",
    "Longer stun",
    1,
    "hurts",
    function(a1) -- Line: 408
        return (tostring(a1.On or "it")) .. " holds them longer"
    end
)

v10(
    "MFlash",
    "Black flash odds",
    1.5,
    "hurts",
    function(a1) -- Line: 409
        return (tostring(a1.On or "it")) .. " flashes black twice as often"
    end,
    {Needs = "Energy"}
)

v10(
    "MSure",
    "Sure black flash",
    2,
    "hurts",
    function(a1) -- Line: 410
        return (tostring(a1.On or "it")) .. " is a black flash, once a fight"
    end,
    {Needs = "Energy"}
)

v10(
    "Drain",
    "Drain",
    1.5,
    "hurts",
    function(a1) -- Line: 411
        return (tostring(a1.On or "it")) .. " heals me a tenth of what it deals"
    end
)

v10(
    "Refund",
    "Refund",
    1,
    "costs",
    function(a1) -- Line: 412
        return (tostring(a1.On or "it")) .. " gives half its cost back when it lands"
    end
)

v10(
    "Unstoppable",
    "Unstoppable",
    2,
    "any",
    function(a1) -- Line: 413
        return "nothing stops me casting " .. tostring(a1.On or "it")
    end
)

v10(
    "Breakout",
    "Breakout",
    3,
    "any",
    function(a1) -- Line: 414
        return "I can cast " .. (tostring(a1.On or "it")) .. " even when I'm stunned"
    end
)

v10(
    "SummonUp",
    "Stronger summon",
    1.5,
    {Summon = true},
    function(a1) -- Line: 415
        return (tostring(a1.On or "it")) .. " comes out stronger"
    end
)

v10(
    "DLast",
    "Domain lasts longer",
    2,
    {Domain = true},
    function() -- Line: 416
        return "my domain holds three seconds longer"
    end
)

v10(
    "DSure",
    "Sure-hit harder",
    2,
    {Domain = true},
    function() -- Line: 417
        return "my domain's sure-hit lands a fifth harder"
    end
)

v10(
    "DSigns",
    "Swift hand signs",
    2,
    {Domain = true},
    function() -- Line: 418
        return "my hand signs take half the time"
    end
)

for k, n in {
    "Bigger",
    "Further",
    "Faster",
    "Pierce",
    "Slower",
    "Telegraph",
    "QuickWind",
    "ComboEnd",
    "SummonUp",
    "DLast",
    "DSure",
    "DSigns",
} do
    u1770[n].Retired = true
    u1770[n].Inert = true
end

u1770.Refund.Fits = {Costs = true, Hurts = true}
u1770.Backlash.Fits = {Hurts = true, Area = true}
u1770.MQuick.Fits = {Cooldown = true, NotMover = true}
u1770.SlowCD.Fits = {Cooldown = true}
u1770.CloseOnly.Fits = {Ranged = true}
u1770.FarOnly.Fits = {Ranged = true}
local u661 = {}

function v10(a1, a2) -- Line: 452; upvalues: u661 (val); types: a1: table
    for i, j in a1 do
        u661[j] = (table.clone(a2))
    end
end

for m, i5 in {"Blood Meteorite"} do
    u661[i5] = (table.clone({Hurts = true, Window = 4, Ranged = true, Cooldown = true}))
end

for i6, i7 in {"Piercing Blood"} do
    u661[i7] = (table.clone({Hurts = true, Window = 5, Ranged = true, Cooldown = true}))
end

for i8, i9 in {"Slicing Exorcism"} do
    u661[i9] = (table.clone({
        Hurts = true,
        Window = 4,
        Ranged = true,
        Area = true,
        Cooldown = true,
    }))
end

for i10, i11 in {"Supernova"} do
    u661[i11] = (table.clone({Hurts = true, Window = 7, Area = true, Cooldown = true}))
end

for i12, i13 in {"Crimson Binding"} do
    u661[i13] = (table.clone({Ranged = true, Cooldown = true}))
end

for i14, i15 in {"Blood Edge"} do
    u661[i15] = (table.clone({
        Hurts = true,
        Window = 2,
        Mover = true,
        Area = true,
        Cooldown = true,
    }))
end

for i16, i17 in {"Flowing Red Scale"} do
    u661[i17] = (table.clone({Cooldown = true}))
end

for i18, i19 in {"Swap"} do
    u661[i19] = (table.clone({Mover = true, Ranged = true, Cooldown = true}))
end

for i20, i21 in {"Blast", "Split"} do
    u661[i21] = (table.clone({
        Hurts = true,
        Window = 6,
        Ranged = true,
        Area = true,
        Cooldown = true,
    }))
end

for i22, i23 in {"Compress"} do
    u661[i23] = (table.clone({Cooldown = true}))
end

for i24, i25 in {"Maximum: Uzumaki"} do
    u661[i25] = (table.clone({
        Hurts = true,
        Window = 5,
        Ranged = true,
        Area = true,
        Cooldown = true,
    }))
end

for i26, i27 in {"Summon Curse"} do
    u661[i27] = (table.clone({Hurts = true, Window = 8, Ranged = true, Cooldown = true}))
end

for i28, i29 in {"Reversed Cursed Technique", "Simple Domain", "Domain Amplification", "Veil"} do
    u661[i29] = (table.clone({Cooldown = true}))
end

for i30, i31 in {"Ember Insects"} do
    u661[i31] = (table.clone({Hurts = true, Window = 7, Ranged = true, Cooldown = true}))
end

for i32, i33 in {"Fire Blast"} do
    u661[i33] = (table.clone({
        Hurts = true,
        Window = 4,
        Ranged = true,
        Area = true,
        Cooldown = true,
    }))
end

for i34, i35 in {"Heated Burst"} do
    u661[i35] = (table.clone({Hurts = true, Window = 4, Mover = true, Cooldown = true}))
end

for i36, i37 in {"Maximum: Meteor"} do
    u661[i37] = (table.clone({
        Hurts = true,
        Window = 6,
        Ranged = true,
        Area = true,
        Cooldown = true,
    }))
end

for i38, i39 in {
    "Divergent Fist",
    "Hook Shot",
    "Piledriver",
    "Suplex",
    "Snapback",
    "Drop Down Kick",
    "Bullet Barrage",
    "Triple Kick",
    "Barrage Slam",
} do
    u661[i39] = (table.clone({Hurts = true, Window = 3, Cooldown = true}))
end

for i40, i41 in {"Turbo Combo", "Flurry"} do
    u661[i41] = (table.clone({Hurts = true, Window = 5, Cooldown = true}))
end

for i42, i43 in {"Repress"} do
    u661[i43] = (table.clone({Hurts = true, Window = 4, Cooldown = true}))
end

for i44, i45 in {"Axe Kick", "Rending Palm"} do
    u661[i45] = (table.clone({Hurts = true, Window = 3, Area = true, Cooldown = true}))
end

for i46, i47 in {"Cyclone Sweep"} do
    u661[i47] = (table.clone({Hurts = true, Window = 4, Area = true, Cooldown = true}))
end

for i48, i49 in {"Aftershock", "Upkick", "Drop Kick", "Skyfall"} do
    u661[i49] = (table.clone({Hurts = true, Window = 4, Mover = true, Cooldown = true}))
end

for i50, i51 in {"Stone Throw"} do
    u661[i51] = (table.clone({Hurts = true, Window = 3, Ranged = true, Cooldown = true}))
end

for i52, i53 in {"Uproot"} do
    u661[i53] = (table.clone({
        Hurts = true,
        Window = 4,
        Ranged = true,
        Area = true,
        Cooldown = true,
    }))
end

for i54, i55 in {"Burst"} do
    u661[i55] = (table.clone({Hurts = true, Window = 2, Area = true, Cooldown = true}))
end

for i56, i57 in {"Counter Kick"} do
    u661[i57] = (table.clone({Hurts = true, Window = 3, Cooldown = true}))
end

for i58, i59 in {"Rush"} do
    u661[i59] = (table.clone({Hurts = true, Window = 3, Mover = true, Cooldown = true}))
end

for i60, i61 in {"Invert"} do
    u661[i61] = (table.clone({Cooldown = true}))
end

for i62, i63 in {"Chains of Heaven"} do
    u661[i63] = (table.clone({Hurts = true, Window = 3, Ranged = true, Cooldown = true}))
end

for i64, i65 in {"Batto Draw", "Rising Cut"} do
    u661[i65] = (table.clone({Hurts = true, Window = 3, Mover = true, Cooldown = true}))
end

for i66, i67 in {"Evening Moon"} do
    u661[i67] = (table.clone({Hurts = true, Window = 3, Ranged = true, Cooldown = true}))
end

for i68, i69 in {"Full Moon"} do
    u661[i69] = (table.clone({Hurts = true, Window = 4, Area = true, Cooldown = true}))
end

for i70, i71 in {"Moon Guard", "Three Stroke"} do
    u661[i71] = (table.clone({Hurts = true, Window = 3, Cooldown = true}))
end

for i72, i73 in {"Rending Moon"} do
    u661[i73] = (table.clone({
        Hurts = true,
        Window = 3,
        Ranged = true,
        Area = true,
        Cooldown = true,
    }))
end

for i74, i75 in {"Whirling Cut"} do
    u661[i75] = (table.clone({Hurts = true, Window = 2, Area = true, Cooldown = true}))
end

for i76, i77 in {"Hollow Purple"} do
    u661[i77] = (table.clone({
        Hurts = true,
        Window = 7,
        Ranged = true,
        Area = true,
        Cooldown = true,
    }))
end

for i78, i79 in {"Lapse Blue"} do
    u661[i79] = (table.clone({
        Hurts = true,
        Window = 8,
        Ranged = true,
        Area = true,
        Cooldown = true,
    }))
end

for i80, i81 in {"Lapse Leap"} do
    u661[i81] = (table.clone({
        Hurts = true,
        Window = 5,
        Mover = true,
        Area = true,
        Cooldown = true,
    }))
end

for i82, i83 in {"Reversal Red"} do
    u661[i83] = (table.clone({Hurts = true, Window = 4, Ranged = true, Cooldown = true}))
end

for i84, i85 in {"Teleport"} do
    u661[i85] = (table.clone({Mover = true, Cooldown = true}))
end

for i86, i87 in {"Frame Barrage"} do
    u661[i87] = (table.clone({Hurts = true, Window = 5, Cooldown = true}))
end

for i88, i89 in {"Frame Rush"} do
    u661[i89] = (table.clone({Hurts = true, Window = 6, Mover = true, Cooldown = true}))
end

for i90, i91 in {"Air Frames"} do
    u661[i91] = (table.clone({
        Hurts = true,
        Window = 3,
        Ranged = true,
        Area = true,
        Cooldown = true,
    }))
end

for i92, i93 in {"Afterimage Ring"} do
    u661[i93] = (table.clone({Hurts = true, Window = 4, Cooldown = true}))
end

for i94, i95 in {"Bite"} do
    u661[i95] = (table.clone({Hurts = true, Window = 4, Ranged = true, Cooldown = true}))
end

for i96, i97 in {"Rika Crush"} do
    u661[i97] = (table.clone({Hurts = true, Window = 6, Ranged = true, Cooldown = true}))
end

for i98, i99 in {"Call Rika", "Queen of Curses", "Arsenal"} do
    u661[i99] = (table.clone({Cooldown = true}))
end

for i100, i101 in {"Pure Love"} do
    u661[i101] = (table.clone({Cooldown = true}))
end

for i102, i103 in {"Cleave"} do
    u661[i103] = (table.clone({Hurts = true, Window = 4, Mover = true, Cooldown = true}))
end

for i104, i105 in {"Dismantle"} do
    u661[i105] = (table.clone({Hurts = true, Window = 3, Ranged = true, Cooldown = true}))
end

for i106, i107 in {"Web Dismantle"} do
    u661[i107] = (table.clone({
        Hurts = true,
        Window = 3,
        Ranged = true,
        Area = true,
        Cooldown = true,
    }))
end

for i108, i109 in {"Fuga"} do
    u661[i109] = (table.clone({
        Hurts = true,
        Window = 8,
        Ranged = true,
        Area = true,
        Cooldown = true,
    }))
end

for i110, i111 in {"Blade Flurry", "Shade Step"} do
    u661[i111] = (table.clone({Hurts = true, Window = 3, Mover = true, Cooldown = true}))
end

for i112, i113 in {"Viper Fang"} do
    u661[i113] = (table.clone({Hurts = true, Window = 3, Cooldown = true}))
end

for i114, i115 in {"Angelic Flight"} do
    u661[i115] = (table.clone({Hurts = true, Window = 6, Mover = true}))
end

for i116, i117 in {"Judgement Cross"} do
    u661[i117] = (table.clone({Hurts = true, Window = 4, Ranged = true, Cooldown = true}))
end

for i118, i119 in {"Jacob's Ladder"} do
    u661[i119] = (table.clone({
        Hurts = true,
        Window = 8,
        Ranged = true,
        Area = true,
        Cooldown = true,
    }))
end

for i120, i121 in {"Crosses of Light"} do
    u661[i121] = (table.clone({Hurts = true, Window = 3, Ranged = true, Cooldown = true}))
end

for i122, i123 in {"Divine Dogs", "Great Serpent"} do
    u661[i123] = (table.clone({Hurts = true, Window = 6, Ranged = true, Cooldown = true}))
end

for i124, i125 in {"Nue", "Piercing Ox"} do
    u661[i125] = (table.clone({Hurts = true, Window = 5, Ranged = true, Cooldown = true}))
end

for i126, i127 in {"Max Elephant"} do
    u661[i127] = (table.clone({
        Hurts = true,
        Window = 7,
        Ranged = true,
        Area = true,
        Cooldown = true,
    }))
end

for i128, i129 in {"Toad"} do
    u661[i129] = (table.clone({Ranged = true, Cooldown = true}))
end

for i130, i131 in {"Rabbit Escape"} do
    u661[i131] = (table.clone({Hurts = true, Window = 6, Mover = true, Cooldown = true}))
end

u1759.MoveTraits = u661
u1759.CastWindow = 2.5

function u1759.TraitsOf(a1) -- Line: 544; upvalues: u661 (val); types: a1: string?
    return a1 and u661[a1] or {}
end

u1759.GateW = 6

function v10(a1, a2, a3) -- Line: 562; types: a2: string, a3: string?
    if a1.Who ~= "I" and a1.Who ~= "They" then
        if a1.Moved then
            return "I can only use " .. (tostring(a1.On or "this move")) .. " " .. a2
        end

        return "this vow only takes effect " .. a2
    end

    return "my side only takes effect " .. (a3 or a2)
end

function v9(a1, a2, a3) -- Line: 570; upvalues: u1770 (val); types: a1: string, a2: string
    local u3 = {
        Side = "Give",
        Kind = "Gate",
        Group = "Conditions",
        Gate = true,
        W = 0,
        Name = a2,
    }

    for i, j in a3 do
        u3[i] = j
    end

    local Levels = a3.Levels

    if not Levels then
        for k, n in {"Cond", "P", "When", "Me", "Short"} do
            local u74 = u3[n]

            if u74 ~= nil and type(u74) ~= "function" then
                u3[n] = function() -- Line: 594; upvalues: u74 (val)
                    return u74
                end
            end
        end
    else
        u3.Steps = #Levels

        function u3.Value(a1) -- Line: 578; upvalues: Levels (val)
            local N = false

            if type(a1) == "table" then
                N = a1.N
            end

            return Levels[math.clamp(math.floor((tonumber(N)) or 1), 1, #Levels)]
        end

        function u3.Cond(a1) -- Line: 582; upvalues: a3 (val), Levels (val)
            local Cond = a3.Cond
            local N = false

            if type(a1) == "table" then
                N = a1.N
            end

            return Cond
                .. Levels[math.clamp(math.floor((tonumber(N)) or 1), 1, #Levels)]
        end

        function u3.P(a1) -- Line: 583; upvalues: a3 (val), Levels (val)
            local P = a3.P
            local N = false

            if type(a1) == "table" then
                N = a1.N
            end

            return P(Levels[math.clamp(math.floor((tonumber(N)) or 1), 1, #Levels)])
        end

        for m, i5 in {"When", "Me", "Short"} do
            local u35 = a3[i5]

            if type(u35) == "string" then
                u3[i5] = function(a1) -- Line: 587; upvalues: u35 (val), Levels (val)
                    local format = string.format
                    local N = false

                    if type(a1) == "table" then
                        N = a1.N
                    end

                    return (format(u35, Levels[math.clamp(math.floor((tonumber(N)) or 1), 1, #Levels)]))
                end
            end
        end
    end

    local Me = u3.Me or u3.When
    u3.Me = Me
    local Words = u3.Words
        or function(a1) -- Line: 599; upvalues: u3 (val)
            local v1 = u3.When(a1)
            local v2 = u3.Me(a1)

            if a1.Who ~= "I" and a1.Who ~= "They" then
                if a1.Moved then
                    return "I can only use " .. (tostring(a1.On or "this move")) .. " " .. v1
                end

                return "this vow only takes effect " .. v1
            end

            return "my side only takes effect " .. (v2 or v1)
        end
    u3.Words = Words
    u1770[a1] = u3
end

local function v12(a1, a2, a3) -- Line: 603; types: a1: number, a2: number, a3: number
    local v1 = {}

    for i = a1, a2, a3 do
        table.insert(v1, i)
    end

    return v1
end

local function v13(a1) -- Line: 610; types: a1: number
    return (math.clamp(a1, 0.05, 0.95))
end

v9(
    "GateBelow",
    "Only below some health",
    {
        Start = 9,
        Cond = "below",
        When = "below %d%% HP",
        Me = "while I'm below %d%% HP",
        Short = "below %d%% health",
        Levels = v12(90, 10, -5),
        P = function(a1) -- Line: 614
            return a1 / 100
        end,
    }
)

v9(
    "GateAbove",
    "Only above some health",
    {
        Start = 9,
        Cond = "above",
        When = "above %d%% HP",
        Me = "while I'm above %d%% HP",
        Short = "above %d%% health",
        Levels = v12(10, 90, 5),
        P = function(a1) -- Line: 616
            return 1 - a1 / 100
        end,
    }
)

v9(
    "GateEarly",
    "Only early in a fight",
    {
        Start = 7,
        Cond = "early",
        When = "until a fight has run %d seconds",
        Short = "in a fight's first %d s",
        Levels = v12(120, 10, -10),
        P = function(a1) -- Line: 619
            return (math.clamp(a1 / 120, 0.05, 0.95))
        end,
    }
)

v9(
    "GateLate",
    "Only late in a fight",
    {
        Start = 5,
        Cond = "late",
        When = "once a fight has run %d seconds",
        Short = "after a fight's first %d s",
        Levels = v12(10, 120, 10),
        P = function(a1) -- Line: 621
            return (math.clamp(1 - a1 / 120, 0.05, 0.95))
        end,
    }
)

v9(
    "GateClose",
    "Only up close",
    {
        Start = 7,
        Cond = "near",
        When = "within %d studs of the last foe I hit",
        Short = "within %d studs of your foe",
        Levels = v12(20, 4, -2),
        P = function(a1) -- Line: 624
            return (math.clamp(a1 / 24, 0.05, 0.95))
        end,
    }
)

v9(
    "GateNight",
    "Only at night",
    {Cond = "night", P = 0.5, When = "at night", Short = "at night"}
)

v9(
    "GateDomain",
    "Only in my domain",
    {
        Cond = "owndomain",
        P = 0.1,
        When = "inside my own domain",
        Short = "in your own domain",
        Needs = "Domain",
    }
)

v9(
    "GateAlone",
    "Only alone",
    {Cond = "alone", P = 0.85, When = "with no party member near", Short = "with no party member near"}
)

v9(
    "GateBoss",
    "Only against a boss",
    {Cond = "boss", P = 0.3, When = "against a boss", Short = "against a boss"}
)

v9(
    "GateVs",
    "Only fighting them",
    {
        Cond = "vspartner",
        P = 0.5,
        Pact = true,
        When = "while we fight each other",
        Short = "while you fight them",
        Words = function(a1) -- Line: 632
            return (if a1.Who ~= "They" then "my" else "their")
                .. " side only takes effect while we fight each other"
        end,
    }
)

v9(
    "GateNear",
    "Only near them",
    {
        Cond = "nearpartner",
        P = 0.6,
        Pact = true,
        When = "while we're near each other",
        Short = "near them",
        Words = function(a1) -- Line: 634
            return (if a1.Who ~= "They" then "my" else "their")
                .. " side only takes effect while we're near each other"
        end,
    }
)

u1770.Truce = {
    Side = "Give",
    Kind = "Promise",
    Group = "Promises",
    Name = "Truce",
    W = 2,
    Pact = true,
    Lengths = {fight = true, life = true},
    Words = function(a1) -- Line: 638
        if a1.Who == "They" then
            return "they won't strike me"
        end

        return "I won't strike them"
    end,
}
u1770.Spare = {
    Side = "Give",
    Kind = "Promise",
    Group = "Promises",
    Name = "Spare",
    W = 1.5,
    Pact = true,
    Lengths = {fight = true, life = true},
    Words = function(a1) -- Line: 640
        if a1.Who == "They" then
            return "they won't execute me"
        end

        return "I won't execute them"
    end,
}
u1770.StandDown = {
    Side = "Give",
    Kind = "Promise",
    Group = "Promises",
    Name = "Stand down",
    W = 3,
    Pact = true,
    Lengths = {fight = true},
    Words = function(a1) -- Line: 642
        if a1.Who == "They" then
            return "they leave this fight"
        end

        return "I leave this fight"
    end,
}
u1770.Escort = {
    Side = "Give",
    Kind = "Promise",
    Group = "Promises",
    Name = "Escort",
    W = 2,
    Pact = true,
    Lengths = {fight = true, life = true},
    Words = function(a1) -- Line: 644
        if a1.Who == "They" then
            return "they stay near me"
        end

        return "I stay near them"
    end,
}
u1770.Duel = {
    Side = "Give",
    Kind = "Promise",
    Group = "Promises",
    Name = "Duel",
    W = 3,
    Pact = true,
    Lengths = {fight = true},
    Words = function(a1) -- Line: 646
        if a1.Who == "They" then
            return "they strike only me"
        end

        return "I strike only them"
    end,
}
u1770.GiftCE = {
    Side = "Give",
    Kind = "Gift",
    Group = "Gifts",
    Name = "Give cursed energy",
    W = 0,
    Pact = true,
    Steps = 5,
    Per = 10,
    Lengths = {fight = true, life = true},
    Words = function(a1) -- Line: 648
        return (if a1.Who ~= "They" then "I give them" else "they give me")
            .. " "
                .. math.max(1, (math.floor((tonumber(a1.N)) or 1))) * 10
                    .. "% of a full bar of cursed energy"
    end,
}
u1770.GiftHP = {
    Side = "Give",
    Kind = "Gift",
    Group = "Gifts",
    Name = "Give health",
    W = 0,
    Pact = true,
    Steps = 4,
    Per = 5,
    Lengths = {fight = true, life = true},
    Words = function(a1) -- Line: 650
        local v1 = if a1.Who ~= "They" then "I heal them" else "they heal me"
        local v2 = math.max(1, (math.floor((tonumber(a1.N)) or 1))) * 5

        return v1 .. " with " .. v2 .. "% of " .. (if a1.Who ~= "They" then "mine" else "theirs")
    end,
}
u1770.GiftLoot = {
    Side = "Give",
    Kind = "Gift",
    Group = "Gifts",
    Name = "Give the loot",
    W = 0,
    Pact = true,
    Lengths = {fight = true, life = true},
    Words = function(a1) -- Line: 652
        if a1.Who == "They" then
            return "the loot is mine"
        end

        return "the loot is theirs"
    end,
}
u1770.GiftRoll = {
    Side = "Give",
    Kind = "Gift",
    Group = "Gifts",
    Name = "Its drop twice",
    W = 0,
    Pact = true,
    NPC = true,
    Lengths = {fight = true},
    Words = function(a1) -- Line: 655
        if a1.Who == "They" then
            return "their drop rolls twice for me"
        end

        return "my drop rolls twice for them"
    end,
}
u1770.NoVowMove = {
    Side = "Give",
    Kind = "Seal",
    Group = "Seals",
    Name = "No vow move",
    W = 2,
    Pact = true,
    Lengths = {fight = true, life = true},
    Words = function(a1) -- Line: 658
        if a1.Who == "They" then
            return "they won't use a vow move"
        end

        return "I won't use a vow move"
    end,
}
u1759.VowMoves = {
    {
        Id = "Purple200",
        Name = "Hollow Purple: 200%",
        Technique = "Limitless",
        W = 9,
        Words = "let me loose Hollow Purple at 200%, once",
    },
    {
        Id = "WorldCut",
        Name = "World-Cutting Slash",
        Technique = "Shrine",
        W = 9,
        Words = "let me cut the world, once",
    },
    {
        Id = "Pyroclasm",
        Name = "Pyroclasm",
        Technique = "Disaster Flames",
        W = 8,
        Words = "let the ground erupt around me",
    },
    {
        Id = "Encore",
        Name = "Encore",
        Technique = "Boogie Woogie",
        W = 7,
        Words = "let my claps come as fast as I can clap",
    },
    {
        Id = "MirrorLaw",
        Name = "Mirror Law",
        Technique = "Inverse",
        W = 7,
        Words = "let every blow on me land on whoever threw it",
    },
    {
        Id = "Emptying",
        Name = "Emptying",
        Technique = "Cursed Energy Discharge",
        W = 7,
        Words = "let all my cursed energy out at once",
    },
    {
        Id = "CrimsonSea",
        Name = "Crimson Sea",
        Technique = "Blood Manipulation",
        W = 8,
        Words = "let all my blood out at once",
    },
    {
        Id = "FrameZero",
        Name = "Frame Zero",
        Technique = "Projection Sorcery",
        W = 8,
        Words = "hold everyone near me to twenty-four frames",
    },
    {
        Id = "Ritual",
        Name = "Exorcism Ritual",
        Technique = "Ten Shadows",
        W = 10,
        Words = "call what I haven't tamed into this fight",
    },
    {
        Id = "Exodus",
        Name = "Spirit Exodus",
        Technique = "Cursed Spirit Manipulation",
        W = 8,
        Words = "let every spirit I hold out at once",
    },
    {
        Id = "LastTrumpet",
        Name = "Last Trumpet",
        Technique = "Technique Extinguishment",
        W = 10,
        Words = "let the trumpet put out every technique near me",
    },
    {
        Id = "PureLove",
        Name = "Pure Love",
        Technique = "Rika",
        W = 9,
        Words = "let Rika show all of her love",
    },
    {
        Id = "LastDraw",
        Name = "Last Draw",
        WeaponType = "Katana",
        W = 8,
        Words = "let me draw one last time",
    },
    {
        Id = "ThousandCuts",
        Name = "Thousand Cuts",
        WeaponType = "Tanto",
        W = 6,
        Words = "let my blade cut a thousand times",
    },
    {
        Id = "MoonSweep",
        Name = "Full Moon Sweep",
        WeaponType = "Staff",
        W = 6,
        Words = "let my staff sweep a full circle",
    },
    {
        Id = "LastBullet",
        Name = "Last Bullet",
        WeaponType = "Gun",
        W = 6,
        Words = "let one bullet find them",
    },
    {
        Id = "FlashChain",
        Name = "Black Flash Chain",
        Fists = true,
        Energy = true,
        W = 8,
        Words = "let my next three blows flash black",
    },
    {
        Id = "BeyondBody",
        Name = "Beyond the Body",
        Heavenly = true,
        W = 8,
        Words = "let my body go past its limits",
    },
}
u1759.VowMoveById = {}

for i132, i133 in u1759.VowMoves do
    u1759.VowMoveById[i133.Id] = i133
end

function v12(a1, a2) -- Line: 687
    return (tostring(a2.For or a1.For or ""))
end

function u1759.KindOf(a1) -- Line: 691
    if a1.When ~= "key" then
        return (tostring(a1.When or "sworn"))
    end

    if a1.Mode == "toggle" then
        return "toggle"
    end

    return "trigger"
end

local function fits(a1, a2, a3) -- Line: 702; types: a2: table?, a3: boolean?
    local Fits = a1.Fits

    if Fits ~= nil and Fits ~= "any" then
        local v1 = a2 or {}

        if Fits == "hurts" then
            return v1.Hurts == true
        end

        if Fits == "notmover" then
            return not v1.Mover
        end

        if Fits == "costs" then
            return a3 ~= false
        end

        local v2 = nil
        local v3 = nil

        for i in Fits, v2, v3 do
            if i ~= "Costs" then
                if i ~= "NotMover" then
                    if not v1[i] then
                        return false
                    end
                elseif v1.Mover then
                    return false
                end
            elseif a3 == false then
                return false
            end
        end

        return true
    end

    return true
end

u1759.Fits = fits
u1759.Price = {
    On = true,
    Curve = 1.5,
    Others = true,
    Pressure = 40,
    VowMoveMul = 2,
    GiveMul = 0.7,
}

if u1759.Price.On then
    local v14
    v2 = nil
    v3 = nil

    for i134, i135 in {
        Dealt = 2,
        TechUp = 2.5,
        PhysUp = 2.5,
        Cheap = 2.5,
        Charge = 1.5,
        MoreCE = 2,
        Tough = 4,
        Guard = 1.5,
        RCTHeal = 2,
        RCTSlow = 2,
        Flash = 4,
        Quicker = 3,
        Maximum = 6,
        GetUp = 10,
        Fill = 4,
        BreakFree = 3,
        Ready = 2.5,
        Cleanse = 2,
        Harder = 1.2,
        MUnblock = 6,
        MUnparry = 4,
        MBreak = 5,
        MFree = 4,
        MCheap = 2,
        MQuick = 2,
        Echo = 8,
        Tag = 2.5,
        MStun = 2.5,
        MFlash = 4,
        MSure = 6,
        Drain = 3,
        Refund = 2,
        Unstoppable = 6,
        Breakout = 8,
    }, v2, v3 do
        v5 = u1770[i134]

        if v5 then
            v14 = v5.WasW or v5.W
            v5.WasW = v14
            v5.W = i135
        end
    end

    v2 = nil
    v3 = nil

    for i136, i137 in u1759.VowMoves, v2, v3 do
        v5 = i137.WasW or i137.W
        i137.WasW = v5
        i137.W = i137.W * u1759.Price.VowMoveMul
    end
end

local function v15(a1) -- Line: 772; upvalues: u1759 (val); types: a1: number
    if a1 <= 0 then
        return 0
    end

    return a1 ^ (tonumber(u1759.Price.Curve) or 1)
end

local u1767 = {}

for i138, i139 in u1770 do
    if i139.Side == "Gain" and i139.Stat and i139.Per then
        u1767[i139.Stat] = i139
    end
end

local function gainBase(a1, a2) -- Line: 782; upvalues: u1770 (val), u1759 (val)
    local v1, v2, v3
    local v4 = false

    if type(a1) == "table" then
        v4 = u1770[a1.B]
    end

    if not v4 then
        return 0
    end

    if v4.Weight then
        return tonumber((v4.Weight(a1))) or 0
    end

    if a1.B == "Borrow" then
        v1 = 0
        v2 = 0

        if a2 and a2.Borrowable then
            local v5
            v3, v5 = a2.Borrowable(a1.S)
            v1 = v3
            v2 = v5
        end

        return (math.max(4, (tonumber(v1) or 0) + (math.floor((math.max(0, (tonumber(v2) or 0) - ((tonumber(a2 and a2.Level)) or 0))) / 5))))
    end

    if a1.B == "VowMove" then
        v1 = u1759.VowMoveById[a1.S or ""]

        if v1 then
            return tonumber(v1.W) or 0
        end

        return 0
    end

    v1 = tonumber(v4.W) or 0

    if not v4.Steps then
        return v1
    end

    v2 = math.max(1, (math.floor((tonumber(a1.N)) or 1)))
    v3 = 0

    if u1759.Price.Others
        and v4.Stat
        and v4.Per
        and a2
        and type(a2.Totals) == "table" then
        v3 = math.max(0, (math.floor((tonumber(a2.Totals[v4.Stat .. "+"]) or 0) / v4.Per + 1e-06)))
    end

    local v6 = v3 + v2

    return v1
        * ((if not (v6 <= 0) then v6 ^ (tonumber(u1759.Price.Curve) or 1) else 0)
            - (if not (v3 <= 0) then v3 ^ (tonumber(u1759.Price.Curve) or 1) else 0))
end

u1759.GainBase = gainBase

local function pressureOf(a1, a2, a3) -- Line: 815; upvalues: u1759 (val), u1770 (val), gainBase (val), u1767 (val)
    local v1
    local v2 = 0
    local OnceKey = u1759.OnceKey and u1759.OnceKey(a2)
    local Gain_2 = if type(a1) ~= "table" then
        {}
    else
        if type(a1.Gain) ~= "table" then {} else a1.Gain
    local v3 = nil
    local v4 = nil
    local v5 = a3

    for i, j in Gain_2, v3, v4 do
        v1 = false

        if type(j) == "table" then
            v1 = u1770[j.B]
        end

        if j ~= v6 and v1 and v1.Side == "Gain" then
            if not OnceKey or u1759.OnceKey(j) ~= OnceKey then
                v2 = v2 + gainBase(j, v5)
            end
        end
    end

    if u1759.Price.Others and v5 and type(v5.Totals) == "table" then
        local v7
        v3 = nil
        v4 = nil

        for k, n in u1767, v3, v4 do
            v7 = math.floor((tonumber(v5.Totals[k .. "+"]) or 0) / n.Per + 1e-06)

            if v7 > 0 then
                v2 = v2
                    + (tonumber(n.W) or 0)
                        * (if not (v7 <= 0) then v7 ^ (tonumber(u1759.Price.Curve) or 1) else 0)
            end
        end
    end

    return v2 / math.max(1, (tonumber(u1759.Price.Pressure)) or 30) + 1
end

u1759.PressureOf = pressureOf

function u1759.LineWeight(a1, a2, a3)
    -- Line: 838
    -- upvalues: u1770 (val), u1759 (val), gainBase (val), pressureOf (val)
    local W, v1, v2, v3, v4
    local v5 = u1770[a2.B]

    if not v5 then
        return 0
    end

    if v5.Gate then
        local v6 = u1759.GateWeight(a1, a2, a3)

        if u1759.Price.On then
            v6 = math.floor(v6 * ((tonumber(u1759.Price.GiveMul)) or 1) * 100 + 0.5)
                / 100
        end

        return v6
    end

    if not u1759.Price.On then
        if v5.Weight then
            W = v5.Weight(a2)
        elseif v5.Kind ~= "Instant" then
            if a2.B ~= "VowMove" then
                W = (tonumber(v5.W) or 0)
                    * (if not v5.Steps or v5.Weight then
                        1
                    else
                        math.max(1, (math.floor((tonumber(a2.N)) or 1))))
            else
                v1 = u1759.VowMoveById[a2.S or ""]
                W = if not v1 then 0 else v1.W
            end
        elseif a2.B == "Borrow" then
            v1 = 0
            v2 = 0

            if a3 and a3.Borrowable then
                v3, v4 = a3.Borrowable(a2.S)
                v1 = v3
                v2 = v4
            end

            v3 = math.max(0, (tonumber(v2) or 0) - ((tonumber(a3 and a3.Level)) or 0))
            W = math.max(2, (tonumber(v1) or 0) / 2 + (math.floor(v3 / 10)))
        elseif a2.B ~= "VowMove" then
            W = (tonumber(v5.W) or 0)
                * (if not v5.Steps or v5.Weight then
                    1
                else
                    math.max(1, (math.floor((tonumber(a2.N)) or 1))))
        else
            v1 = u1759.VowMoveById[a2.S or ""]
            W = if not v1 then 0 else v1.W
        end
    elseif v5.Side == "Gain" then
        W = (gainBase(a2, a3)) * pressureOf(a1, a2, a3)
    elseif v5.Weight then
        W = v5.Weight(a2)
    elseif v5.Kind ~= "Instant" then
        if a2.B ~= "VowMove" then
            W = (tonumber(v5.W) or 0)
                * (if not v5.Steps or v5.Weight then
                    1
                else
                    math.max(1, (math.floor((tonumber(a2.N)) or 1))))
        else
            v1 = u1759.VowMoveById[a2.S or ""]
            W = if not v1 then 0 else v1.W
        end
    elseif a2.B == "Borrow" then
        v1 = 0
        v2 = 0

        if a3 and a3.Borrowable then
            v3, v4 = a3.Borrowable(a2.S)
            v1 = v3
            v2 = v4
        end

        v3 = math.max(0, (tonumber(v2) or 0) - ((tonumber(a3 and a3.Level)) or 0))
        W = math.max(2, (tonumber(v1) or 0) / 2 + (math.floor(v3 / 10)))
    elseif a2.B ~= "VowMove" then
        W = (tonumber(v5.W) or 0)
            * (if not v5.Steps or v5.Weight then
                1
            else
                math.max(1, (math.floor((tonumber(a2.N)) or 1))))
    else
        v1 = u1759.VowMoveById[a2.S or ""]
        W = if not v1 then 0 else v1.W
    end

    if v5.Kind ~= "Instant" then
        local Lengths = u1759.Lengths
        local For = a2.For or a1.For or ""
        v1 = Lengths[tostring(For)]
        W = W * (if not v1 then 1 else v1.Mul)
    end

    local While = a2.While and u1759.Conditions[a2.While]

    if While then
        W = W * While.Mul
    end

    if v5.Attach and a3 and a3.Attach then
        W = W
            * math.clamp(tonumber((a3.Attach(v5.Attach, a2.S))) or 0.25, 0.25, 1)
    end

    if v5.Side == "Gain" and a1.When == "event" then
        W = W * u1759.EventGain
    end

    if v5.Side == "Give" and a1.When == "pact" then
        W = W * u1759.PactGive
    end

    if u1759.Price.On and v5.Side == "Give" then
        W = W * (tonumber(u1759.Price.GiveMul) or 1)
    end

    return math.floor(W * 100 + 0.5) / 100
end

function u1759.GateWeight(a1, a2, a3) -- Line: 893; upvalues: u1770 (val), u1759 (val)
    local v1 = u1770[a2.B]

    if v1 and v1.Gate then
        v1 = math.max(1, (1 - (math.clamp(tonumber((v1.P(a2))) or 1, 0, 1))) * 6)
        local Lengths = u1759.Lengths
        local For = a2.For or (if type(a1) ~= "table" then nil else a1.For) or ""
        local v2 = Lengths[tostring(For)]
        v1 = v1 * (if not v2 then 1 else v2.Mul)

        return math.floor(v1 * 100 + 0.5) / 100
    end

    return 0
end

function u1759.Links(a1, a2) -- Line: 910; upvalues: u1759 (val); types: a2: number?
    local v1 = tonumber(a2) or 0

    if v1 <= 0 then
        return 0
    end

    local Lengths = u1759.Lengths
    local v2 = Lengths[tostring(not (type(a1) ~= "table") and a1.For or "")]

    return (math.max(1, (math.floor(v1 / (if not v2 then 1 else if not (0 < v2.Mul) then 1 else v2.Mul) + 0.5 + 1e-06))))
end

function u1759.TakesKey(a1) -- Line: 921; upvalues: u1770 (val)
    local B = a1.B

    if B == "NoType" then
        return "Type:" .. tostring(a1.S)
    end

    if B == "NoWeapon" then
        return "Weapon:" .. tostring(a1.S)
    end

    if B == "NoMove" then
        return "Move:" .. tostring(a1.S)
    end

    if u1770[B] and u1770[B].Limb then
        local Limb = u1770[B].Limb

        if Limb ~= "Arms" and Limb ~= "Legs" then
            return "Limb:" .. (tostring(a1.S or "Left")) .. " " .. Limb
        end

        return "Limb:" .. Limb
    end

    if B ~= "NoTech"
        and B ~= "NoRCT"
        and B ~= "NoDomain"
        and B ~= "NoSimple"
        and B ~= "NoVeil"
        and B ~= "NoAmp"
        and B ~= "NoBlock"
        and B ~= "NoVowMove" then
        return nil
    end

    return B
end

for i140, i141 in {
    "Fill",
    "BreakFree",
    "GetUp",
    "Cleanse",
    "Ready",
    "Maximum",
    "Borrow",
    "VowMove",
    "GiftLoot",
    "GiftRoll",
} do
    if u1770[i141] then
        u1770[i141].Once = true
    end
end

function u1759.OnceKey(a1) -- Line: 950; upvalues: u1770 (val), u1759 (val)
    local v1 = false

    if type(a1) == "table" then
        v1 = u1770[a1.B]
    end

    if not v1 then
        return nil
    end

    if v1.Gate then
        return "Gate"
    end

    local v2 = if v1.Side ~= "Give" then nil else u1759.TakesKey(a1)

    if v2 then
        return v2
    end

    if v1.Move then
        return "MoveLine:" .. a1.B
    end

    if v1.Kind ~= "Oath" and v1.Kind ~= "Promise" then
        if v1.Once then
            local B = a1.B
            return "Once:" .. B .. (if not v1.Settings then "" else ":" .. tostring(a1.S))
        end

        local B_2 = a1.B

        return "Line:" .. B_2 .. (if not v1.Settings then "" else ":" .. tostring(a1.S))
    end

    return v1.Kind .. ":" .. a1.B
end

function u1759.ClashKeys(a1) -- Line: 976; upvalues: u1770 (val), u1759 (val)
    local B = false

    if type(a1) == "table" then
        B = a1.B
    end

    local Limb = B and u1770[B] and u1770[B].Limb

    if Limb == "Leg" then
        return {"Limb:Legs"}
    end

    if Limb == "Legs" then
        return {"Limb:Left Leg", "Limb:Right Leg"}
    end

    if Limb == "Arm" then
        return {"Limb:Arms"}
    end

    if Limb == "Arms" then
        return {"Limb:Left Arm", "Limb:Right Arm"}
    end

    if B == "NoWeapon" and u1759.WeaponItems[a1.S or ""] then
        return {"Type:" .. tostring(u1759.WeaponTypes[u1759.WeaponItems[a1.S]])}
    end

    return {}
end

function u1759.Weigh(a1, a2) -- Line: 1007; upvalues: u1759 (val), u1770 (val), fits (val)
    local u2 = {
        Give = 0,
        Gain = 0,
        GiveLinks = 0,
        GainLinks = 0,
        Binds = false,
        Errors = {},
        Lines = {},
    }

    local function err(a1) -- Line: 1009; upvalues: u2 (val); types: a1: string
        if #u2.Errors < 8 then
            table.insert(u2.Errors, a1)
        end
    end

    if type(a1) ~= "table" then
        if #u2.Errors < 8 then
            table.insert(u2.Errors, "That isn't a vow.")
        end

        return u2
    end

    local u24 = if a1.When ~= "key" then
        tostring(a1.When or "sworn")
    else
        if a1.Mode ~= "toggle" then "trigger" else "toggle"
    local u28 = u1759.LengthsFor[u24]

    if not u28 then
        if #u2.Errors < 8 then
            table.insert(u2.Errors, "A vow starts when it's sworn, from a key, on an event, or as a pact.")
        end

        return u2
    end

    if u24 ~= "event" or u1759.Events[a1.Event or ""] then
        if u24 == "event"
            and a1.Event == "BlackFlash"
            and a2
            and a2.Heavenly
            and #u2.Errors < 8 then
            table.insert(u2.Errors, "WHEN: a heavenly restriction never lands a black flash.")
        end
    elseif #u2.Errors < 8 then
        table.insert(u2.Errors, "WHEN: pick the event that swears it.")
    end

    if not u28[tostring(a1.For)] then
        local v1

        if not a1.For then
            v1 = "pick how long it lasts."
        else
            local Name = u1759.Lengths[a1.For] and u1759.Lengths[a1.For].Name
                or tostring(a1.For)
            v1 = Name .. " doesn't suit this kind of vow."
        end

        local v2 = "FOR: " .. v1

        if #u2.Errors < 8 then
            table.insert(u2.Errors, v2)
        end
    end

    local Give_2 = if type(a1.Give) ~= "table" then {} else a1.Give
    local Gain_2 = if type(a1.Gain) ~= "table" then {} else a1.Gain

    if #Give_2 == 0 and #u2.Errors < 8 then
        table.insert(u2.Errors, "GIVE: a vow needs a price.")
    end

    if #Gain_2 == 0 and u24 ~= "pact" and #u2.Errors < 8 then
        table.insert(u2.Errors, "GAIN: a vow needs something in return.")
    end

    if 12 < #Give_2 + #Gain_2 and #u2.Errors < 8 then
        table.insert(u2.Errors, "A vow can't hold more than 12 lines.")
    end

    local u181 = a2 or {}
    local u182 = u181
    local On = a1.On
    local u193 = if not On then nil else if not u182.Shapes then nil else u182.Shapes(On)
    local u202 = if not On then nil else if not u182.Costs then nil else u182.Costs(On)

    if On and u182.Owns and not u182.Owns(On) then
        local v3 = "ON: you don't have " .. (tostring(On)) .. "."

        if #u2.Errors < 8 then
            table.insert(u2.Errors, v3)
        end
    end

    local u230 = {}

    for i in u182.Taken or {} do
        u230[i] = true
    end

    local u243 = {}
    local u244 = {}
    local Totals = u182.Totals or {}
    local v4 = nil

    for j, k in Totals, nil, v4 do
        u244[j] = k
    end

    local u258 = false
    local u259 = false

    local function check(a1_2, a2)
        -- Line: 1062
        -- upvalues: u1770 (upval), u2 (val), u24 (val), On (val), fits (upval), u193 (val), u202 (val), a1 (val)
        -- upvalues: u258 (ref), u1759 (upval), u28 (val), u259 (ref), u182 (val), u181 (ref), u230 (val), u243 (val)
        -- upvalues: u244 (val)
        -- types: a1_2: string
        local For, Limb, Name, Name_2, Name_3, Name_4, Needs, Stat, Stat_2, Weapons, Weapons_2, v1, v2, v3, v4, v5,
            v6, v7, v8, v9, v10, v11, v12, v13, v14, v15, v16, v17
        local dispatch = 0

        while true do
            if not (dispatch < 269) then
                return
            end

            v11 = a2
            v13 = nil
            v14 = nil
            local dispatchExit = nil
            v1 = a1_2

            for k, n in v11, v13, v14 do
                local dispatch2 = 1

                while true do
                    if dispatch2 < 130 then
                        if dispatch2 < 65 then
                            if dispatch2 < 33 then
                                if dispatch2 < 17 then
                                    if dispatch2 < 9 then
                                        if dispatch2 < 5 then
                                            if dispatch2 < 3 then
                                                if dispatch2 < 2 then
                                                    dispatch2 = if v1 ~= "Give" then 3 else 2
                                                else
                                                    v16 = "GIVE"
                                                    dispatch2 = 4
                                                end
                                            elseif dispatch2 < 4 then
                                                v16 = "GAIN"
                                                dispatch2 = 4
                                            else
                                                v15 = v16 .. ", line " .. k .. ": "
                                                v16 = false
                                                dispatch2 = if type(n) ~= "table" then 6 else 5
                                            end
                                        elseif not (dispatch2 < 7) then
                                            if not (dispatch2 < 8) then
                                                table.insert(u2.Errors, v17)
                                                break
                                            end

                                            v17 = v15 .. "pick what it is."

                                            if not (#u2.Errors < 8) then
                                                break
                                            else
                                                dispatch2 = 8
                                            end
                                        elseif dispatch2 < 6 then
                                            v16 = u1770[n.B]
                                            dispatch2 = 6
                                        else
                                            dispatch2 = if v16 then 9 else 7
                                        end
                                    elseif dispatch2 < 13 then
                                        if dispatch2 < 11 then
                                            dispatch2 = if dispatch2 < 10 then
                                                if v16.Side == v1 then 17 else 10
                                            else
                                                if u24 ~= "pact" then 12 else 11
                                        elseif dispatch2 < 12 then
                                            dispatch2 = if v16.Pact then 17 else 12
                                        else
                                            Name = v16.Name
                                            dispatch2 = if v16.Side ~= "Give" then 14 else 13
                                        end
                                    elseif not (dispatch2 < 15) then
                                        if not (dispatch2 < 16) then
                                            table.insert(u2.Errors, v17)
                                            break
                                        end

                                        v17 = v15 .. Name .. " is a " .. v5 .. "."

                                        if not (#u2.Errors < 8) then
                                            break
                                        else
                                            dispatch2 = 16
                                        end
                                    else
                                        v5 = if dispatch2 < 14 then "price" else "gain"
                                        dispatch2 = 15
                                    end
                                elseif dispatch2 < 25 then
                                    if dispatch2 < 21 then
                                        if dispatch2 < 19 then
                                            if dispatch2 < 18 then
                                                dispatch2 = if not v16.NPC then 20 else 18
                                            else
                                                v17 = v15 .. v16.Name .. " is only a boss's to give."
                                                dispatch2 = if not (#u2.Errors < 8) then 20 else 19
                                            end
                                        elseif dispatch2 < 20 then
                                            table.insert(u2.Errors, v17)

                                            dispatch2 = 20
                                        else
                                            dispatch2 = if not v16.Pact then 24 else 21
                                        end
                                    elseif dispatch2 < 23 then
                                        if dispatch2 < 22 then
                                            dispatch2 = if u24 == "pact" then 24 else 22
                                        else
                                            v17 = v15 .. v16.Name .. " is for pacts."
                                            dispatch2 = if not (#u2.Errors < 8) then 24 else 23
                                        end
                                    elseif dispatch2 < 24 then
                                        table.insert(u2.Errors, v17)

                                        dispatch2 = 24
                                    else
                                        dispatch2 = if not v16.Move then 28 else 25
                                    end
                                elseif dispatch2 < 29 then
                                    if dispatch2 < 27 then
                                        if dispatch2 < 26 then
                                            dispatch2 = if On then 28 else 26
                                        else
                                            v17 = v15 .. v16.Name .. " needs an ON line naming the move."
                                            dispatch2 = if not (#u2.Errors < 8) then 49 else 27
                                        end
                                    elseif dispatch2 < 28 then
                                        table.insert(u2.Errors, v17)

                                        dispatch2 = 49
                                    else
                                        dispatch2 = if not v16.Inert then 31 else 29
                                    end
                                elseif not (dispatch2 < 31) then
                                    dispatch2 = if dispatch2 < 32 then
                                        if not v16.Move then 49 else 32
                                    else
                                        if fits(v16, u193, u202) then 49 else 33
                                elseif dispatch2 < 30 then
                                    v17 = v15
                                        .. v16.Name .. " doesn't do anything to a move yet: take it off."
                                    dispatch2 = if not (#u2.Errors < 8) then 49 else 30
                                else
                                    table.insert(u2.Errors, v17)

                                    dispatch2 = 49
                                end
                            elseif dispatch2 < 49 then
                                if dispatch2 < 41 then
                                    if dispatch2 < 37 then
                                        if not (dispatch2 < 35) then
                                            dispatch2 = if dispatch2 < 36 then
                                                if not v17.Mover then 41 else 36
                                            else
                                                if v16.Fits == "notmover" then 39 else 37
                                        elseif dispatch2 < 34 then
                                            v17 = u193
                                            dispatch2 = if v17 then 35 else 34
                                        else
                                            v17 = {}
                                            dispatch2 = 35
                                        end
                                    elseif dispatch2 < 39 then
                                        dispatch2 = if dispatch2 < 38 then
                                            if type(v16.Fits) ~= "table" then 41 else 38
                                        else
                                            if not v16.Fits.NotMover then 41 else 39
                                    elseif dispatch2 < 40 then
                                        v2 = v15
                                            .. (tostring(On))
                                                .. " carries you. Vows can't make it carry you further, faster or more often."
                                        dispatch2 = if not (#u2.Errors < 8) then 49 else 40
                                    else
                                        table.insert(u2.Errors, v2)

                                        dispatch2 = 49
                                    end
                                elseif dispatch2 < 45 then
                                    dispatch2 = if not (dispatch2 < 43) then
                                        if dispatch2 < 44 then
                                            if not v16.Fits.Hurts then 47 else 44
                                        else
                                            if v17.Hurts then 47 else 45
                                    else
                                        if dispatch2 < 42 then
                                            if v16.Fits == "hurts" then 45 else 42
                                        else
                                            if type(v16.Fits) ~= "table" then 47 else 43
                                elseif dispatch2 < 47 then
                                    if dispatch2 < 46 then
                                        v2 = v15
                                            .. (tostring(On))
                                                .. " doesn't hurt anyone itself: "
                                                    .. (string.lower(v16.Name))
                                                        .. " can't do anything for it."
                                        dispatch2 = if not (#u2.Errors < 8) then 49 else 46
                                    else
                                        table.insert(u2.Errors, v2)

                                        dispatch2 = 49
                                    end
                                elseif dispatch2 < 48 then
                                    v2 = v15
                                        .. (string.lower(v16.Name))
                                            .. " does nothing for " .. (tostring(On)) .. "."
                                    dispatch2 = if not (#u2.Errors < 8) then 49 else 48
                                else
                                    table.insert(u2.Errors, v2)

                                    dispatch2 = 49
                                end
                            elseif dispatch2 < 57 then
                                if dispatch2 < 53 then
                                    if dispatch2 < 51 then
                                        if dispatch2 < 50 then
                                            For = n.For
                                            dispatch2 = if For then 52 else 50
                                        else
                                            For = a1.For
                                            dispatch2 = if For then 52 else 51
                                        end
                                    elseif dispatch2 < 52 then
                                        For = ""
                                        dispatch2 = 52
                                    else
                                        v17 = tostring(For)
                                        dispatch2 = if v16.Kind ~= "Instant" then 61 else 53
                                    end
                                elseif dispatch2 < 55 then
                                    if dispatch2 < 54 then
                                        u258 = true
                                        dispatch2 = if u24 == "trigger" then 57 else 54
                                    else
                                        dispatch2 = if u24 == "event" then 57 else 55
                                    end
                                elseif dispatch2 < 56 then
                                    v2 = v15
                                        .. v16.Name .. " is paid or given at once: quick and event vows only."
                                    dispatch2 = if not (#u2.Errors < 8) then 57 else 56
                                else
                                    table.insert(u2.Errors, v2)

                                    dispatch2 = 57
                                end
                            elseif dispatch2 < 61 then
                                if dispatch2 < 59 then
                                    dispatch2 = if dispatch2 < 58 then
                                        if not v16.Event then 80 else 58
                                    else
                                        if a1.Event == v16.Event then 80 else 59
                                elseif dispatch2 < 60 then
                                    v2 = v15
                                        .. v16.Name
                                            .. " only fits a vow that swears itself when "
                                                .. u1759.Events[v16.Event].Text .. "."
                                    dispatch2 = if not (#u2.Errors < 8) then 80 else 60
                                else
                                    table.insert(u2.Errors, v2)

                                    dispatch2 = 80
                                end
                            elseif dispatch2 < 63 then
                                if dispatch2 < 62 then
                                    dispatch2 = if u28[v17] then 67 else 62
                                else
                                    v3 = v15
                                    dispatch2 = if not u1759.Lengths[v17] then 64 else 63
                                end
                            elseif dispatch2 < 64 then
                                Name_2 = u1759.Lengths[v17].Name
                                dispatch2 = if Name_2 then 65 else 64
                            else
                                Name_2 = "that length"
                                dispatch2 = 65
                            end
                        elseif dispatch2 < 97 then
                            if dispatch2 < 81 then
                                if dispatch2 < 73 then
                                    if dispatch2 < 69 then
                                        if not (dispatch2 < 67) then
                                            dispatch2 = if dispatch2 < 68 then
                                                if not v16.Lengths then 74 else 68
                                            else
                                                if v16.Lengths[v17] then 74 else 69
                                        elseif dispatch2 < 66 then
                                            v2 = v3 .. Name_2 .. " doesn't suit this kind of vow."
                                            dispatch2 = if not (#u2.Errors < 8) then 74 else 66
                                        else
                                            table.insert(u2.Errors, v2)

                                            dispatch2 = 74
                                        end
                                    elseif dispatch2 < 71 then
                                        if dispatch2 < 70 then
                                            v3 = v15
                                            Name_3 = v16.Name
                                            v5 = " can't last "
                                            dispatch2 = if not u1759.Lengths[v17] then 71 else 70
                                        else
                                            Name_4 = u1759.Lengths[v17].Name
                                            dispatch2 = if Name_4 then 72 else 71
                                        end
                                    elseif dispatch2 < 72 then
                                        Name_4 = v17
                                        dispatch2 = 72
                                    else
                                        v2 = v3 .. Name_3 .. v5 .. Name_4 .. "."
                                        dispatch2 = if not (#u2.Errors < 8) then 74 else 73
                                    end
                                elseif dispatch2 < 77 then
                                    if not (dispatch2 < 75) then
                                        dispatch2 = if dispatch2 < 76 then
                                            if v17 == "life" then 77 else 76
                                        else
                                            if v17 ~= "forever" then 80 else 77
                                    elseif dispatch2 < 74 then
                                        table.insert(u2.Errors, v2)

                                        dispatch2 = 74
                                    else
                                        dispatch2 = if v1 ~= "Give" then 80 else 75
                                    end
                                elseif dispatch2 < 79 then
                                    dispatch2 = if dispatch2 < 78 then
                                        if u24 == "sworn" then 80 else 78
                                    else
                                        if v16.Gate then 80 else 79
                                elseif dispatch2 < 80 then
                                    u259 = true
                                    dispatch2 = 80
                                else
                                    dispatch2 = if not v16.Steps then 87 else 81
                                end
                            elseif dispatch2 < 89 then
                                if dispatch2 < 85 then
                                    if not (dispatch2 < 83) then
                                        dispatch2 = if dispatch2 < 84 then
                                            if v16.Steps < v17 then 85 else 84
                                        else
                                            if v17 == math.floor(v17) then 87 else 85
                                    elseif dispatch2 < 82 then
                                        dispatch2 = if n.N == nil then 87 else 82
                                    else
                                        v17 = tonumber(n.N) or 0
                                        dispatch2 = if v17 < 1 then 85 else 83
                                    end
                                elseif not (dispatch2 < 87) then
                                    dispatch2 = if dispatch2 < 88 then
                                        if not n.While then 91 else 88
                                    else
                                        if u1759.Conditions[n.While] then 91 else 89
                                elseif dispatch2 < 86 then
                                    v2 = v15
                                        .. v16.Name .. " goes from 1 to " .. v16.Steps .. "."
                                    dispatch2 = if not (#u2.Errors < 8) then 87 else 86
                                else
                                    table.insert(u2.Errors, v2)

                                    dispatch2 = 87
                                end
                            elseif dispatch2 < 93 then
                                if not (dispatch2 < 91) then
                                    dispatch2 = if dispatch2 < 92 then
                                        if not n.While then 96 else 92
                                    else
                                        if not u1759.Conditions[n.While].Pact then 96 else 93
                                elseif dispatch2 < 90 then
                                    v2 = v15 .. "that WHILE isn't one there is."
                                    dispatch2 = if not (#u2.Errors < 8) then 96 else 90
                                else
                                    table.insert(u2.Errors, v2)

                                    dispatch2 = 96
                                end
                            elseif dispatch2 < 95 then
                                if dispatch2 < 94 then
                                    dispatch2 = if u24 == "pact" then 96 else 94
                                else
                                    v2 = v15 .. "that WHILE is for pacts."
                                    dispatch2 = if not (#u2.Errors < 8) then 96 else 95
                                end
                            elseif dispatch2 < 96 then
                                table.insert(u2.Errors, v2)

                                dispatch2 = 96
                            else
                                Needs = v16.Needs
                                dispatch2 = if Needs ~= "Technique" then 102 else 97
                            end
                        elseif dispatch2 < 113 then
                            if dispatch2 < 105 then
                                if dispatch2 < 101 then
                                    if dispatch2 < 99 then
                                        dispatch2 = if dispatch2 < 98 then
                                            if u182.Heavenly then 100 else 98
                                        else
                                            if not u182.Technique then 100 else 99
                                    elseif dispatch2 < 100 then
                                        dispatch2 = if u182.Technique ~= "" then 102 else 100
                                    else
                                        v3 = v15 .. v16.Name .. " needs a technique."
                                        dispatch2 = if not (#u2.Errors < 8) then 135 else 101
                                    end
                                elseif dispatch2 < 103 then
                                    if dispatch2 < 102 then
                                        table.insert(u2.Errors, v3)

                                        dispatch2 = 135
                                    else
                                        dispatch2 = if Needs ~= "Energy" then 106 else 103
                                    end
                                elseif dispatch2 < 104 then
                                    dispatch2 = if not u182.Heavenly then 106 else 104
                                else
                                    v3 = v15 .. "a heavenly restriction has no cursed energy to give or gain."
                                    dispatch2 = if not (#u2.Errors < 8) then 135 else 105
                                end
                            elseif dispatch2 < 109 then
                                if dispatch2 < 107 then
                                    if dispatch2 < 106 then
                                        table.insert(u2.Errors, v3)

                                        dispatch2 = 135
                                    else
                                        dispatch2 = if Needs ~= "Perma" then 110 else 107
                                    end
                                elseif dispatch2 < 108 then
                                    dispatch2 = if u182.Perma then 110 else 108
                                else
                                    v3 = v15 .. "only a perma-death character has lives to stake."
                                    dispatch2 = if not (#u2.Errors < 8) then 135 else 109
                                end
                            elseif dispatch2 < 111 then
                                if dispatch2 < 110 then
                                    table.insert(u2.Errors, v3)

                                    dispatch2 = 135
                                else
                                    dispatch2 = if Needs ~= "Perma" then 114 else 111
                                end
                            elseif dispatch2 < 112 then
                                dispatch2 = if not ((tonumber(u182.Lives) or 0) <= 1) then 114 else 112
                            else
                                v3 = v15 .. "you can't stake your last life."
                                dispatch2 = if not (#u2.Errors < 8) then 135 else 113
                            end
                        elseif dispatch2 < 121 then
                            if dispatch2 < 117 then
                                if dispatch2 < 115 then
                                    if dispatch2 < 114 then
                                        table.insert(u2.Errors, v3)

                                        dispatch2 = 135
                                    else
                                        dispatch2 = if Needs ~= "Regrow" then 118 else 115
                                    end
                                elseif dispatch2 < 116 then
                                    dispatch2 = if u182.Regrows ~= false then 118 else 116
                                else
                                    v3 = v15
                                        .. "you can't grow a limb back, so a vow breaks it instead: pick \""
                                            .. (u1770[v16.Pair or ""] or v16).Name .. "\"."
                                    dispatch2 = if not (#u2.Errors < 8) then 135 else 117
                                end
                            elseif dispatch2 < 119 then
                                if dispatch2 < 118 then
                                    table.insert(u2.Errors, v3)

                                    dispatch2 = 135
                                else
                                    dispatch2 = if Needs ~= "NoRegrow" then 122 else 119
                                end
                            elseif dispatch2 < 120 then
                                dispatch2 = if u182.Regrows ~= true then 122 else 120
                            else
                                v3 = v15
                                    .. "your body grows limbs back, so a vow takes it instead: pick \""
                                        .. (u1770[v16.Pair or ""] or v16).Name .. "\"."
                                dispatch2 = if not (#u2.Errors < 8) then 135 else 121
                            end
                        elseif not (dispatch2 < 125) then
                            dispatch2 = if dispatch2 < 127 then
                                if dispatch2 < 126 then
                                    if Needs == "Perma" then 135 else 126
                                else
                                    if Needs == "Regrow" then 135 else 127
                            else
                                if dispatch2 < 128 then
                                    if Needs == "NoRegrow" then 135 else 128
                                else
                                    if dispatch2 < 129 then
                                        if not u182.Owns then 135 else 129
                                    else
                                        if u182.Owns(Needs) then 135 else 130
                        elseif not (dispatch2 < 123) then
                            dispatch2 = if dispatch2 < 124 then
                                if Needs == "Technique" then 135 else 124
                            else
                                if Needs == "Energy" then 135 else 125
                        elseif dispatch2 < 122 then
                            table.insert(u2.Errors, v3)

                            dispatch2 = 135
                        else
                            dispatch2 = if not Needs then 135 else 123
                        end
                    elseif dispatch2 < 200 then
                        if dispatch2 < 165 then
                            if dispatch2 < 149 then
                                if dispatch2 < 138 then
                                    if dispatch2 < 134 then
                                        if dispatch2 < 132 then
                                            if dispatch2 < 131 then
                                                dispatch2 = if Needs ~= "Domain" then 132 else 131
                                            else
                                                v6 = "a domain"
                                                dispatch2 = 133
                                            end
                                        elseif dispatch2 < 133 then
                                            v6 = Needs
                                            dispatch2 = 133
                                        else
                                            v3 = v15 .. "you don't have " .. v6 .. "."
                                            dispatch2 = if not (#u2.Errors < 8) then 135 else 134
                                        end
                                    elseif dispatch2 < 136 then
                                        if dispatch2 < 135 then
                                            table.insert(u2.Errors, v3)

                                            dispatch2 = 135
                                        else
                                            dispatch2 = if v16.Settings ~= "Types" then 147 else 136
                                        end
                                    elseif dispatch2 < 137 then
                                        dispatch2 = if u1759.TypeNames[n.S or ""] then 139 else 137
                                    else
                                        v3 = v15 .. "pick a weapon type."
                                        dispatch2 = if not (#u2.Errors < 8) then 207 else 138
                                    end
                                elseif dispatch2 < 145 then
                                    if dispatch2 < 140 then
                                        if dispatch2 < 139 then
                                            table.insert(u2.Errors, v3)

                                            dispatch2 = 207
                                        else
                                            dispatch2 = if not u182.Weapons then 207 else 140
                                        end
                                    elseif dispatch2 < 144 then
                                        v2 = false
                                        Weapons = u182.Weapons
                                        v4 = nil
                                        v5 = nil
                                        local dispatchExit2 = nil

                                        for m in Weapons, v4, v5 do
                                            local dispatch3 = 141

                                            while true do
                                                if not (dispatch3 < 142) then
                                                    v2 = true
                                                    break
                                                end

                                                if u1759.WeaponTypes[u1759.WeaponItems[m] or ""]
                                                    ~= n.S then
                                                    break
                                                else
                                                    dispatch3 = 142
                                                end
                                            end

                                            if dispatchExit2 then
                                                break
                                            end
                                        end

                                        dispatch2 = 144
                                    else
                                        dispatch2 = if v2 then 207 else 145
                                    end
                                elseif not (dispatch2 < 147) then
                                    dispatch2 = if dispatch2 < 148 then
                                        if v16.Settings ~= "Weapons" then 155 else 148
                                    else
                                        if u1759.WeaponItems[n.S or ""] then 151 else 149
                                elseif dispatch2 < 146 then
                                    v3 = v15
                                        .. "you don't own a " .. u1759.TypeNames[n.S] .. " weapon."
                                    dispatch2 = if not (#u2.Errors < 8) then 207 else 146
                                else
                                    table.insert(u2.Errors, v3)

                                    dispatch2 = 207
                                end
                            elseif dispatch2 < 157 then
                                if dispatch2 < 153 then
                                    if not (dispatch2 < 151) then
                                        dispatch2 = if dispatch2 < 152 then
                                            if not u182.Weapons then 207 else 152
                                        else
                                            if u182.Weapons[n.S] then 207 else 153
                                    elseif dispatch2 < 150 then
                                        v3 = v15 .. "pick one of your weapons."
                                        dispatch2 = if not (#u2.Errors < 8) then 207 else 150
                                    else
                                        table.insert(u2.Errors, v3)

                                        dispatch2 = 207
                                    end
                                elseif dispatch2 < 155 then
                                    if dispatch2 < 154 then
                                        v3 = v15
                                            .. "you don't own a " .. u1759.ItemNames[n.S] .. "."
                                        dispatch2 = if not (#u2.Errors < 8) then 207 else 154
                                    else
                                        table.insert(u2.Errors, v3)

                                        dispatch2 = 207
                                    end
                                else
                                    dispatch2 = if dispatch2 < 156 then
                                        if v16.Settings ~= "Moves" then 164 else 156
                                    else
                                        if type(n.S) ~= "string" then 158 else 157
                                end
                            elseif dispatch2 < 161 then
                                if dispatch2 < 159 then
                                    if dispatch2 < 158 then
                                        dispatch2 = if n.S ~= "" then 160 else 158
                                    else
                                        v3 = v15 .. "pick a move."
                                        dispatch2 = if not (#u2.Errors < 8) then 207 else 159
                                    end
                                elseif dispatch2 < 160 then
                                    table.insert(u2.Errors, v3)

                                    dispatch2 = 207
                                else
                                    dispatch2 = if not u182.Owns then 207 else 161
                                end
                            elseif dispatch2 < 163 then
                                if dispatch2 < 162 then
                                    dispatch2 = if u182.Owns(n.S) then 207 else 162
                                else
                                    v3 = v15 .. "you don't have " .. n.S .. "."
                                    dispatch2 = if not (#u2.Errors < 8) then 207 else 163
                                end
                            elseif dispatch2 < 164 then
                                table.insert(u2.Errors, v3)

                                dispatch2 = 207
                            else
                                dispatch2 = if v16.Settings ~= "Borrowable" then 173 else 165
                            end
                        elseif dispatch2 < 181 then
                            if dispatch2 < 173 then
                                if dispatch2 < 169 then
                                    if dispatch2 < 167 then
                                        dispatch2 = if dispatch2 < 166 then
                                            if type(n.S) ~= "string" then 167 else 166
                                        else
                                            if n.S ~= "" then 169 else 167
                                    elseif dispatch2 < 168 then
                                        v3 = v15 .. "pick a move of your technique you don't have."
                                        dispatch2 = if not (#u2.Errors < 8) then 207 else 168
                                    else
                                        table.insert(u2.Errors, v3)

                                        dispatch2 = 207
                                    end
                                elseif dispatch2 < 171 then
                                    dispatch2 = if dispatch2 < 170 then
                                        if not u182.Borrowable then 207 else 170
                                    else
                                        if u182.Borrowable(n.S) ~= nil then 207 else 171
                                elseif dispatch2 < 172 then
                                    v3 = v15
                                        .. (tostring(n.S))
                                            .. " isn't a move of your technique you're missing."
                                    dispatch2 = if not (#u2.Errors < 8) then 207 else 172
                                else
                                    table.insert(u2.Errors, v3)

                                    dispatch2 = 207
                                end
                            elseif dispatch2 < 177 then
                                if dispatch2 < 175 then
                                    if dispatch2 < 174 then
                                        dispatch2 = if v16.Settings ~= "VowMoves" then 198 else 174
                                    else
                                        v3 = u1759.VowMoveById[n.S or ""]
                                        dispatch2 = if v3 then 177 else 175
                                    end
                                elseif dispatch2 < 176 then
                                    v4 = v15 .. "pick a vow move."
                                    dispatch2 = if not (#u2.Errors < 8) then 207 else 176
                                else
                                    table.insert(u2.Errors, v4)

                                    dispatch2 = 207
                                end
                            elseif dispatch2 < 179 then
                                dispatch2 = if dispatch2 < 178 then
                                    if not v3.Technique then 181 else 178
                                else
                                    if v3.Technique == u182.Technique then 181 else 179
                            elseif dispatch2 < 180 then
                                v4 = v15 .. v3.Name .. " is " .. v3.Technique .. "'s."
                                dispatch2 = if not (#u2.Errors < 8) then 207 else 180
                            else
                                table.insert(u2.Errors, v4)

                                dispatch2 = 207
                            end
                        elseif dispatch2 < 189 then
                            if dispatch2 < 185 then
                                if dispatch2 < 183 then
                                    dispatch2 = if dispatch2 < 182 then
                                        if not v3.Energy then 185 else 182
                                    else
                                        if not u182.Heavenly then 185 else 183
                                elseif dispatch2 < 184 then
                                    v4 = v15
                                        .. v3.Name
                                            .. " needs cursed energy: a heavenly restriction never flashes black."
                                    dispatch2 = if not (#u2.Errors < 8) then 207 else 184
                                else
                                    table.insert(u2.Errors, v4)

                                    dispatch2 = 207
                                end
                            elseif dispatch2 < 187 then
                                dispatch2 = if dispatch2 < 186 then
                                    if not v3.Heavenly then 189 else 186
                                else
                                    if u182.Heavenly then 189 else 187
                            elseif dispatch2 < 188 then
                                v4 = v15 .. v3.Name .. " is a heavenly restriction's."
                                dispatch2 = if not (#u2.Errors < 8) then 207 else 188
                            else
                                table.insert(u2.Errors, v4)

                                dispatch2 = 207
                            end
                        elseif dispatch2 < 196 then
                            if dispatch2 < 191 then
                                dispatch2 = if dispatch2 < 190 then
                                    if not v3.WeaponType then 207 else 190
                                else
                                    if not u182.Weapons then 207 else 191
                            elseif dispatch2 < 195 then
                                v4 = false
                                Weapons_2 = u182.Weapons
                                v6 = nil
                                v7 = nil
                                local dispatchExit3 = nil

                                for i5 in Weapons_2, v6, v7 do
                                    local dispatch4 = 192

                                    while true do
                                        if not (dispatch4 < 193) then
                                            v4 = true
                                            break
                                        end

                                        if u1759.WeaponTypes[u1759.WeaponItems[i5] or ""]
                                            ~= v3.WeaponType then
                                            break
                                        else
                                            dispatch4 = 193
                                        end
                                    end

                                    if dispatchExit3 then
                                        break
                                    end
                                end

                                dispatch2 = 195
                            else
                                dispatch2 = if v4 then 207 else 196
                            end
                        elseif not (dispatch2 < 198) then
                            dispatch2 = if dispatch2 < 199 then
                                if v16.Settings ~= "Sides" then 203 else 199
                            else
                                if n.S == "Left" then 207 else 200
                        elseif dispatch2 < 197 then
                            v5 = v15
                                .. v3.Name
                                    .. " needs a " .. u1759.TypeNames[v3.WeaponType] .. " weapon."
                            dispatch2 = if not (#u2.Errors < 8) then 207 else 197
                        else
                            table.insert(u2.Errors, v5)

                            dispatch2 = 207
                        end
                    elseif dispatch2 < 235 then
                        if dispatch2 < 216 then
                            if dispatch2 < 208 then
                                if dispatch2 < 204 then
                                    if dispatch2 < 202 then
                                        if dispatch2 < 201 then
                                            dispatch2 = if n.S == "Right" then 207 else 201
                                        else
                                            v3 = v15 .. "left or right?"
                                            dispatch2 = if not (#u2.Errors < 8) then 207 else 202
                                        end
                                    elseif dispatch2 < 203 then
                                        table.insert(u2.Errors, v3)

                                        dispatch2 = 207
                                    else
                                        dispatch2 = if v16.Settings ~= "Tags" then 207 else 204
                                    end
                                elseif dispatch2 < 206 then
                                    if dispatch2 < 205 then
                                        v4 = {
                                            Bleed = true,
                                            Burn = true,
                                            Poison = true,
                                            Launch = true,
                                            Slam = true,
                                        }
                                        dispatch2 = if v4[n.S or ""] then 207 else 205
                                    else
                                        v3 = v15 .. "pick what it leaves on them."
                                        dispatch2 = if not (#u2.Errors < 8) then 207 else 206
                                    end
                                elseif dispatch2 < 207 then
                                    table.insert(u2.Errors, v3)

                                    dispatch2 = 207
                                else
                                    Limb = v16.Limb
                                    dispatch2 = if not u182.Limbs then 213 else 208
                                end
                            elseif dispatch2 < 212 then
                                if dispatch2 < 210 then
                                    dispatch2 = if dispatch2 < 209 then
                                        if Limb == "Arm" then 210 else 209
                                    else
                                        if Limb ~= "Leg" then 213 else 210
                                elseif dispatch2 < 211 then
                                    dispatch2 = if u182.Limbs[(tostring(n.S or "Left")) .. " " .. Limb] then
                                        213
                                    else
                                        211
                                else
                                    v4 = v15 .. "that limb's gone or broken: heal it first."
                                    dispatch2 = if not (#u2.Errors < 8) then 225 else 212
                                end
                            elseif not (dispatch2 < 214) then
                                dispatch2 = if dispatch2 < 215 then
                                    if Limb ~= "Legs" then 219 else 215
                                else
                                    if not u182.Limbs["Left Leg"] then 217 else 216
                            elseif dispatch2 < 213 then
                                table.insert(u2.Errors, v4)

                                dispatch2 = 225
                            else
                                dispatch2 = if not u182.Limbs then 219 else 214
                            end
                        elseif dispatch2 < 224 then
                            if dispatch2 < 220 then
                                if dispatch2 < 218 then
                                    if dispatch2 < 217 then
                                        dispatch2 = if u182.Limbs["Right Leg"] then 219 else 217
                                    else
                                        v4 = v15 .. "you haven't both legs to give: heal them first."
                                        dispatch2 = if not (#u2.Errors < 8) then 225 else 218
                                    end
                                elseif dispatch2 < 219 then
                                    table.insert(u2.Errors, v4)

                                    dispatch2 = 225
                                else
                                    dispatch2 = if not u182.Limbs then 225 else 220
                                end
                            elseif dispatch2 < 222 then
                                dispatch2 = if dispatch2 < 221 then
                                    if Limb ~= "Arms" then 225 else 221
                                else
                                    if not u182.Limbs["Left Arm"] then 223 else 222
                            elseif dispatch2 < 223 then
                                dispatch2 = if u182.Limbs["Right Arm"] then 225 else 223
                            else
                                v4 = v15 .. "you haven't both arms to give: heal them first."
                                dispatch2 = if not (#u2.Errors < 8) then 225 else 224
                            end
                        elseif dispatch2 < 228 then
                            if dispatch2 < 226 then
                                if dispatch2 < 225 then
                                    table.insert(u2.Errors, v4)

                                    dispatch2 = 225
                                else
                                    dispatch2 = if v1 ~= "Give" then 227 else 226
                                end
                            else
                                v3 = if dispatch2 < 227 then u1759.TakesKey(n) else nil
                                dispatch2 = 228
                            end
                        elseif dispatch2 < 233 then
                            if dispatch2 < 229 then
                                v4 = u1759.LineWeight(a1, n, u181)
                                dispatch2 = if not v3 then 238 else 229
                            else
                                v5 = u230[v3]
                                local dispatchExit4 = nil

                                for i6, i7 in u1759.ClashKeys(n) do
                                    local dispatch5 = 230

                                    while true do
                                        if not (dispatch5 < 231) then
                                            v5 = true
                                            break
                                        end

                                        if not u230[i7] then
                                            break
                                        else
                                            dispatch5 = 231
                                        end
                                    end

                                    if dispatchExit4 then
                                        break
                                    end
                                end

                                dispatch2 = 233
                            end
                        elseif dispatch2 < 234 then
                            dispatch2 = if not v5 then 237 else 234
                        else
                            v6 = v15 .. "you've already given that, here or in another vow."
                            dispatch2 = if not (#u2.Errors < 8) then 236 else 235
                        end
                    elseif dispatch2 < 251 then
                        if dispatch2 < 243 then
                            if dispatch2 < 239 then
                                if dispatch2 < 237 then
                                    if dispatch2 < 236 then
                                        table.insert(u2.Errors, v6)

                                        dispatch2 = 236
                                    else
                                        v4 = 0
                                        dispatch2 = 237
                                    end
                                elseif dispatch2 < 238 then
                                    u230[v3] = true
                                    dispatch2 = 248
                                else
                                    v5 = u1759.OnceKey(n)
                                    dispatch2 = if not v5 then 248 else 239
                                end
                            elseif dispatch2 < 241 then
                                if dispatch2 < 240 then
                                    dispatch2 = if not u243[v5] then 247 else 240
                                else
                                    v7 = v15
                                    v8 = "it's in this vow already"
                                    dispatch2 = if not v16.Steps then 243 else 241
                                end
                            elseif dispatch2 < 242 then
                                dispatch2 = if not (1 < v16.Steps) then 243 else 242
                            else
                                v9 = ": use more or less on it instead."
                                dispatch2 = 244
                            end
                        elseif dispatch2 < 247 then
                            if dispatch2 < 245 then
                                if dispatch2 < 244 then
                                    v9 = ": one is all a vow holds."
                                    dispatch2 = 244
                                else
                                    v6 = v7 .. v8 .. v9
                                    dispatch2 = if not (#u2.Errors < 8) then 246 else 245
                                end
                            elseif dispatch2 < 246 then
                                table.insert(u2.Errors, v6)

                                dispatch2 = 246
                            else
                                v4 = 0
                                dispatch2 = 247
                            end
                        elseif dispatch2 < 249 then
                            if dispatch2 < 248 then
                                u243[v5] = true
                                dispatch2 = 248
                            else
                                dispatch2 = if v16.Kind ~= "Gift" then 250 else 249
                            end
                        elseif dispatch2 < 250 then
                            v4 = 0
                            dispatch2 = 250
                        else
                            dispatch2 = if not v16.Stat then 265 else 251
                        end
                    elseif dispatch2 < 259 then
                        if dispatch2 < 255 then
                            if dispatch2 < 253 then
                                dispatch2 = if dispatch2 < 252 then
                                    if not v16.Per then 265 else 252
                                else
                                    if v1 ~= "Give" then 254 else 253
                            else
                                v3 = if dispatch2 < 254 then -1 else 1
                                dispatch2 = 255
                            end
                        elseif dispatch2 < 257 then
                            if dispatch2 < 256 then
                                v15 = v16.Per
                                    * math.max(1, (math.floor((tonumber(n.N)) or 1)))
                                v5 = u244
                                Stat = v16.Stat
                                dispatch2 = if v1 ~= "Give" then 257 else 256
                            else
                                v8 = "-"
                                dispatch2 = 258
                            end
                        elseif dispatch2 < 258 then
                            v8 = "+"
                            dispatch2 = 258
                        else
                            v6 = Stat .. v8
                            v10 = u244
                            Stat_2 = v16.Stat
                            dispatch2 = if v1 ~= "Give" then 260 else 259
                        end
                    elseif dispatch2 < 263 then
                        if dispatch2 < 261 then
                            v12 = if dispatch2 < 260 then "-" else "+"
                            dispatch2 = 261
                        elseif dispatch2 < 262 then
                            v8 = v10[Stat_2 .. v12] or 0
                            dispatch2 = if not (v3 < 0) then 263 else 262
                        else
                            v10 = 1
                            dispatch2 = 264
                        end
                    elseif not (dispatch2 < 265) then
                        if not (dispatch2 < 266) then
                            if not (dispatch2 < 267) then
                                u2.Gain = u2.Gain + v4
                                u2.GainLinks = u2.GainLinks + v16
                                break
                            end

                            u2.Give = u2.Give + v4
                            u2.GiveLinks = u2.GiveLinks + v16
                            break
                        end

                        v16 = u1759.Links(a1, v4)
                        table.insert(
                            u2.Lines,
                            {Side = v1, I = k, W = v4, L = v16}
                        )

                        dispatch2 = if v1 ~= "Give" then 267 else 266
                    elseif dispatch2 < 264 then
                        v10 = 1
                        dispatch2 = 264
                    else
                        v5[v6] = v8 + v15 * v10
                        dispatch2 = 265
                    end
                end

                if dispatchExit then
                    break
                end
            end

            dispatch = 269
        end
    end

    check("Give", Give_2)
    check("Gain", Gain_2)

    local Caps = u1759.Caps
    local v5 = u244["Cost+"] or 0

    if Caps.Cost * 100 + 1e-06 < v5 then
        v5 = "GAIN: cursed energy cost would reach -"
            .. (math.floor(u244["Cost+"]))
                .. "%. Vows stop at -" .. (math.floor(Caps.Cost * 100)) .. "%."

        if #u2.Errors < 8 then
            table.insert(u2.Errors, v5)
        end
    end

    v5 = u244["Charge+"] or 0

    if Caps.Charge * 100 + 1e-06 < v5 then
        v5 = "GAIN: charge speed would reach +"
            .. (math.floor(u244["Charge+"]))
                .. "%. Vows stop at +" .. (math.floor(Caps.Charge * 100)) .. "%."

        if #u2.Errors < 8 then
            table.insert(u2.Errors, v5)
        end
    end

    v5 = u244["MoreCE+"] or 0

    if Caps.MaxCE * 100 + 1e-06 < v5 then
        v5 = "GAIN: max cursed energy would reach +"
            .. (math.floor(u244["MoreCE+"]))
                .. "%. Vows stop at +" .. (math.floor(Caps.MaxCE * 100)) .. "%."

        if #u2.Errors < 8 then
            table.insert(u2.Errors, v5)
        end
    end

    v5 = u244["Tough+"] or 0

    if Caps.Taken * 100 + 1e-06 < v5 then
        v5 = "GAIN: damage taken would fall "
            .. (math.floor(u244["Tough+"]))
                .. "%. Vows stop at -" .. (math.floor(Caps.Taken * 100)) .. "%."

        if #u2.Errors < 8 then
            table.insert(u2.Errors, v5)
        end
    end

    v5 = u244["Cooldown+"] or 0

    if Caps.Cooldown * 100 + 1e-06 < v5 then
        v5 = "GAIN: cooldowns would come "
            .. (math.floor(u244["Cooldown+"]))
                .. "% sooner. Vows stop at " .. (math.floor(Caps.Cooldown * 100)) .. "%."

        if #u2.Errors < 8 then
            table.insert(u2.Errors, v5)
        end
    end

    if 100.000001 < (u244["Flash+"] or 0) and #u2.Errors < 8 then
        table.insert(u2.Errors, "GAIN: black flash odds would go past twice. Vows stop there.")
    end

    v5 = u244["MaxHP-"] or 0

    if (1 - Caps.Floor) * 100 + 1e-06 < v5 and #u2.Errors < 8 then
        table.insert(u2.Errors, "GIVE: max health can't go below half.")
    end

    v5 = u244["MaxCE-"] or 0

    if (1 - Caps.Floor) * 100 + 1e-06 < v5 and #u2.Errors < 8 then
        table.insert(u2.Errors, "GIVE: max cursed energy can't go below half.")
    end

    local v6 = (u244["Dealt+"] or 0) + math.max(u244["Tech+"] or 0, u244["Phys+"] or 0)

    if Caps.Blow * 100 + 1e-06 < v6 then
        v5 = "GAIN: a blow could land "
            .. (math.floor(v6))
                .. "% harder. Vows stop at +" .. (math.floor(Caps.Blow * 100)) .. "%."

        if #u2.Errors < 8 then
            table.insert(u2.Errors, v5)
        end
    end

    if u24 == "sworn" and u182.InFight and #u2.Errors < 8 then
        table.insert(u2.Errors, "Standing vows are sworn outside a fight.")
    end

    if u24 == "sworn"
        and u182.StandingFree ~= nil
        and u182.StandingFree <= 0
        and #u2.Errors < 8 then
        table.insert(u2.Errors, "Your standing slots are full.")
    end

    u2.Long = u259
    u2.Instant = u258
    u2.Give = math.floor(u2.Give * 100 + 0.5) / 100
    u2.Gain = math.floor(u2.Gain * 100 + 0.5) / 100

    if u24 ~= "pact" then
        if #u2.Errors == 0 and u2.GiveLinks < u2.GainLinks then
            v4 = u2.GainLinks - u2.GiveLinks
            v5 = "UNEVEN: what it asks for hangs "
                .. v4 .. " link" .. (if v4 ~= 1 then "s" else "") .. " longer than what it gives."

            if #u2.Errors < 8 then
                table.insert(u2.Errors, v5)
            end
        end
    end

    u2.Binds = #u2.Errors == 0

    return u2
end

function u1759.SideOf(a1, a2) -- Line: 1315; types: a2: string
    local function pick(a1) -- Line: 1316; upvalues: a2 (val)
        local v1
        local v2 = {}

        for i, j in a1 or {} do
            v1 = j.Who or "I"

            if v1 == a2 then
                v1 = table.clone(j)
                v1.Who = "I"

                table.insert(v2, v1)
            end
        end

        return v2
    end

    return {
        When = "pact",
        Name = a1.Name,
        For = a1.For,
        Give = pick(a1.Give),
        Gain = pick(a1.Gain),
        Mercy = a1.Mercy,
    }
end

function u1759.Flipped(a1) -- Line: 1331
    local function turn(a1) -- Line: 1332
        local v1
        local v2 = {}
        local v3 = nil
        local v4 = nil

        for i, j in a1 or {}, v3, v4 do
            v1 = table.clone(j)
            v1.Who = if (j.Who or "I") ~= "I" then "I" else "They"

            table.insert(v2, v1)
        end

        return v2
    end

    return {
        When = "pact",
        Name = a1.Name,
        For = a1.For,
        Give = turn(a1.Give),
        Gain = turn(a1.Gain),
        Mercy = a1.Mercy,
    }
end

function u1759.WeighPact(a1, a2, a3) -- Line: 1346; upvalues: u1759 (val)
    local v1, v2, v3
    local v4 = {Binds = false, Errors = {}, Sides = {}}
    local Give = a1.Give or {}

    if #Give == 0 then
        table.insert(v4.Errors, "A pact needs at least one promise or price.")
    end

    local v5 = {"I", "They"}
    local v6 = nil
    local v7 = nil
    local v8, v9, v10 = a1, a2, a3

    for i, j in v5, v6, v7 do
        v3 = u1759.Weigh(u1759.SideOf(v8, j), if j ~= "I" then v10 else v9)
        v4.Sides[j] = v3
        v1 = if j ~= "I" then "THEIR SIDE: " else "YOUR SIDE: "

        for k, n in v3.Errors do
            table.insert(v4.Errors, v1 .. n)
        end

        if #v3.Errors == 0 and v3.GiveLinks < v3.GainLinks then
            v2 = v3.GainLinks - v3.GiveLinks
            table.insert(v4.Errors, v1 .. "UNEVEN: what it asks for hangs " .. v2 .. " link" .. (if v2 ~= 1 then "s" else "") .. " longer than what it gives.")
        end
    end

    v4.Binds = #v4.Errors == 0

    return v4
end

function v4(a1) -- Line: 1368; types: a1: string
    return (string.gsub(a1, "^%l", string.upper))
end

local function v16(a1) -- Line: 1372; types: a1: table
    if #a1 == 0 then
        return ""
    end

    if #a1 == 1 then
        return a1[1]
    end

    return (table.concat(a1, ", ", 1, #a1 - 1)) .. " and " .. a1[#a1]
end

local function third(a1) -- Line: 1382; types: a1: string
    return (string.sub(string.gsub(string.gsub(string.gsub(string.gsub(string.gsub(string.gsub(string.gsub(string.gsub(" " .. a1 .. " ", " I'm ", " they're "), " I'll ", " they'll "), " I've ", " they've "), " I ", " they "), " my ", " their "), " myself ", " themselves "), " mine ", " theirs "), " me([%s%.,])", " them%1"), 2, -2))
end

u1759.Third = third

function u1759.Sentence(a1) -- Line: 1396; upvalues: u1770 (val), third (val), u1759 (val)
    local v1, v2, v3

    if type(a1) ~= "table" then
        return ""
    end

    local v4 = if a1.When ~= "key" then
        tostring(a1.When or "sworn")
    else
        if a1.Mode ~= "toggle" then "trigger" else "toggle"

    local function phrases(a1_2) -- Line: 1401; upvalues: u1770 (upval), a1 (val), third (upval), u1759 (upval)
        local v1, v2, v3
        local v4 = {}
        local v5 = if type(a1_2) ~= "table" then {} else a1_2
        local v6 = nil
        local v7 = nil

        for i, j in v5, v6, v7 do
            v1 = false

            if type(j) == "table" then
                v1 = u1770[j.B]
            end

            if v1 and v1.Words then
                v2 = table.clone(j)
                v2.On = a1.On
                v3 = false

                if type(a1.On) == "string" then
                    v3 = a1.On ~= ""
                end

                v2.Moved = v3
                v3 = v1.Words(v2)

                if j.Who == "They" and not v1.Pact then
                    v3 = third(v3)
                end

                if j.While and u1759.Conditions[j.While] then
                    v3 = v3 .. " " .. u1759.Conditions[j.While].Words
                end

                if j.For
                    and j.For ~= a1.For
                    and u1759.Lengths[j.For]
                    and u1759.Lengths[j.For].Words ~= "" then
                    v3 = v3 .. " " .. u1759.Lengths[j.For].Words
                end

                table.insert(v4, v3)
            end
        end

        return v4
    end

    local v5 = phrases(a1.Give)
    local v6 = phrases(a1.Gain)

    if type(a1.On) == "string" and a1.On ~= "" then
        local v7, v8, v9, v10, v11, v12
        local v13 = false
        v1 = {v5, v6}
        v2 = nil
        v3 = nil

        for i, j in v1, v2, v3 do
            v7 = nil
            v8 = nil

            for k, n in j, v7, v8 do
                v9 = string.find(n, a1.On, 1, true)

                if v9 then
                    if v13 then
                        v11 = v9 - 1
                        v10 = string.sub(n, 1, v11)
                        v12 = v9 + #a1.On
                        j[k] = v10 .. "it" .. string.sub(n, v12)
                    end

                    v13 = true
                end
            end
        end
    end

    v1 = ""

    if v4 == "event" and u1759.Events[a1.Event or ""] then
        v1 = "When " .. u1759.Events[a1.Event].Text .. ", "
    end

    v2 = v1

    if #v5 > 0 then
        if v1 == "" then
            v3 = string.gsub(if #v5 == 0 then "" else if #v5 ~= 1 then (table.concat(v5, ", ", 1, #v5 - 1)) .. " and " .. v5[#v5] else v5[1], "^%l", string.upper)
        else
            v3 = v1
                .. (if #v5 == 0 then
                    ""
                else
                    if #v5 ~= 1 then
                        (table.concat(v5, ", ", 1, #v5 - 1)) .. " and " .. v5[#v5]
                    else
                        v5[1])
        end

        v2 = v3 .. "."
    end

    if #v6 > 0 then
        v2 = v2
            .. (if not (#v5 > 0) then if v1 == "" then "In return, " else "in return, " else " In return, ")
                .. (if #v6 == 0 then
                    ""
                else
                    if #v6 ~= 1 then
                        (table.concat(v6, ", ", 1, #v6 - 1)) .. " and " .. v6[#v6]
                    else
                        v6[1])
                    .. "."
    end

    v1 = u1759.Lengths[tostring(a1.For)]

    if not v1 or v1.Words == "" then
        if v4 == "toggle" then
            v2 = v2 .. " While I hold it."
        end
    elseif v4 ~= "toggle" then
        v2 = v2 .. " " .. string.gsub(v1.Words, "^%l", string.upper) .. "."
    elseif v4 == "toggle" then
        v2 = v2 .. " While I hold it."
    end

    return (string.gsub(v2, "^%s+", ""))
end

u1759.Drafts = {
    {
        Name = "Blade Forsaken",
        When = "sworn",
        For = "forever",
        Give = {{B = "NoType", S = "Katana"}},
        Gain = {{B = "Cheap", N = 1}},
    },
    {
        Name = "Overtime",
        When = "sworn",
        For = "life",
        Give = {{B = "GateLate", N = 6}, {B = "Weaker", N = 3}},
        Gain = {{B = "Dealt", N = 2}},
    },
    {
        Name = "No Second Chances",
        When = "sworn",
        For = "life",
        Give = {{B = "NoRCT"}, {B = "MaxHP", N = 2}},
        Gain = {{B = "MoreCE", N = 1}, {B = "Charge", N = 1}},
    },
    {
        Name = "Announce",
        When = "sworn",
        For = "forever",
        On = "",
        Give = {{B = "Announce"}},
        Gain = {{B = "Harder", N = 1}},
    },
    {
        Name = "Close Range",
        When = "sworn",
        For = "forever",
        On = "",
        Give = {{B = "CloseOnly"}, {B = "Announce"}},
        Gain = {{B = "MCheap"}},
    },
    {
        Name = "Last Resort",
        When = "sworn",
        For = "forever",
        On = "",
        Give = {{B = "GateBelow", N = 13}, {B = "Limited", N = 2}, {B = "BloodPrice"}, {B = "Announce"}},
        Gain = {{B = "MUnblock"}},
    },
    {
        Name = "Once a Fight",
        When = "sworn",
        For = "forever",
        On = "",
        Give = {{B = "Limited", N = 2}, {B = "AfterParry"}, {B = "GateBelow", N = 13}, {B = "Announce"}},
        Gain = {{B = "MSure"}},
    },
    {
        Name = "Arm for a Move",
        When = "key",
        Mode = "trigger",
        For = "once",
        Give = {{B = "Arm", S = "Left", For = "fight"}, {B = "PayHP"}, {B = "Incant", N = 2}},
        Gain = {{B = "Borrow", S = ""}},
    },
    {
        Name = "Arms and Legs",
        When = "key",
        Mode = "trigger",
        For = "once",
        Give = {{B = "Arms", For = "fight"}, {B = "Legs", For = "fight"}, {B = "Incant", N = 3}},
        Gain = {{B = "VowMove", S = ""}},
    },
    {
        Name = "Empty the Well",
        When = "key",
        Mode = "trigger",
        For = "fight",
        Give = {{B = "MaxCE", N = 5}},
        Gain = {{B = "Fill"}},
    },
    {
        Name = "Limiter",
        When = "key",
        Mode = "toggle",
        For = "on",
        Give = {{B = "CEDrain", N = 3}, {B = "Taken", N = 3}},
        Gain = {{B = "Dealt", N = 2}, {B = "Guard", N = 1}},
    },
    {
        Name = "One Foe",
        When = "key",
        Mode = "trigger",
        For = "fight",
        Give = {{B = "OneFoe"}},
        Gain = {{B = "Dealt", N = 1}},
    },
    {
        Name = "Last Light",
        When = "key",
        Mode = "trigger",
        For = "fight",
        Give = {{B = "Stake"}, {B = "Taken", N = 2}},
        Gain = {{B = "Dealt", N = 3}},
    },
    {
        Name = "Last Draw",
        When = "key",
        Mode = "trigger",
        For = "once",
        Give = {
            {B = "NoType", S = "Katana", For = "life"},
            {B = "Arm", S = "Left", For = "fight"},
            {B = "Leg", S = "Left", For = "fight"},
            {B = "Incant", N = 3},
        },
        Gain = {{B = "VowMove", S = "LastDraw"}},
    },
    {
        Name = "Second Wind",
        When = "event",
        Event = "LastLegs",
        For = "fight",
        Give = {{B = "MaxCE", N = 3}},
        Gain = {{B = "RCTHeal", N = 1}},
    },
    {
        Name = "Slip the Hold",
        When = "event",
        Event = "Grabbed",
        For = "once",
        Give = {{B = "PayHP"}, {B = "NoBlock", For = "fight"}},
        Gain = {{B = "BreakFree"}},
    },
    {
        Name = "Get Back Up",
        When = "event",
        Event = "Downed",
        For = "fight",
        Give = {{B = "Stake"}, {B = "NoBlock", For = "fight"}, {B = "PayHP"}},
        Gain = {{B = "GetUp"}},
    },
    {
        Name = "The Fair Fight",
        When = "pact",
        For = "fight",
        Give = {
            {B = "NoDomain", Who = "I"},
            {B = "NoDomain", Who = "They"},
            {B = "GateVs", Who = "I"},
            {B = "GateVs", Who = "They"},
        },
        Gain = {{B = "Dealt", N = 1, Who = "I"}, {B = "Dealt", N = 1, Who = "They"}},
    },
    {
        Name = "Truce",
        When = "pact",
        For = "fight",
        Give = {{B = "Truce", Who = "I"}, {B = "Truce", Who = "They"}},
        Gain = {},
    },
    {
        Name = "Back to Back",
        When = "pact",
        For = "life",
        Give = {
            {B = "Escort", Who = "I"},
            {B = "Escort", Who = "They"},
            {B = "GateNear", Who = "I"},
            {B = "GateNear", Who = "They"},
        },
        Gain = {{B = "Tough", N = 1, Who = "I"}, {B = "Tough", N = 1, Who = "They"}},
    },
    {
        Name = "Mercy",
        When = "pact",
        For = "fight",
        Mercy = true,
        Give = {{B = "StandDown", Who = "I"}, {B = "GiftLoot", Who = "I"}, {B = "Spare", Who = "They"}},
        Gain = {},
    },
}

function u1759.Copy(a1) -- Line: 1492; upvalues: u1759 (val)
    if type(a1) ~= "table" then
        return a1
    end

    local v1 = {}

    for i, j in a1 do
        v1[i] = (u1759.Copy(j))
    end

    return v1
end

return u1759