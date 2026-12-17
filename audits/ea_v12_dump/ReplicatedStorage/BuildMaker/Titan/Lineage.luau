-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.Lineage
-- Decompile time: 42.23 ms

local u582 = {}
local success, err = pcall(function() -- Line: 64
    local Specials = script.Parent:FindFirstChild("Specials")
        or script.Parent:WaitForChild("Specials", 5)

    if Specials then
        return (require(Specials))
    end

    return nil
end)
local u583 = if not success then nil else err
u582.Specials = u583
u582.Stats = {"Strength", "Agility", "Defense", "Reserves", "Output", "Barrier", "Intelligence"}
u582.Points = {Budget = 20, FlawCap = 10, Respec = false}
u582.Clans = {}
u582.Basic = {}
u582.BigThree = {}
u582.Retired = {}
local v1 = {
    {
        Id = "None",
        Name = "NO LINEAGE",
        Crest = "crest_none",
        Blurb = "Nobody in your family has ever seen a curse.",
        Boon = "+10% EXP",
        Flaw = "NO STAT BONUSES",
        Cost = 0,
        Mods = {},
        Effects = {ExpGain = 0.1},
    },
    {
        Id = "Fujiwara",
        Name = "FUJIWARA",
        Crest = "crest_fujiwara",
        Blurb = "Court sorcerers of the Heian age.",
        Boon = "+8 BARRIER  +4 INTELLIGENCE",
        Flaw = "-6 STRENGTH",
        Cost = 2,
        Mods = {Barrier = 8, Intelligence = 4, Strength = -6},
    },
    {
        Id = "Sugawara",
        Name = "SUGAWARA",
        Crest = "crest_sugawara",
        Blurb = "Michizane's descendants, and most of them are born with cursed energy to spare.",
        Boon = "+10 RESERVES  +2 OUTPUT",
        Flaw = "-6 DEFENSE",
        Cost = 2,
        Mods = {Reserves = 10, Output = 2, Defense = -6},
    },
    {
        Id = "Okkotsu",
        Name = "OKKOTSU",
        Crest = "crest_okkotsu",
        Blurb = "A quiet family with a monstrous well of cursed energy nobody ever taught to use.",
        Boon = "+8 RESERVES  +4 OUTPUT",
        Flaw = "-6 INTELLIGENCE",
        Cost = 2,
        Mods = {Reserves = 8, Output = 4, Intelligence = -6},
    },
    {
        Id = "Itadori",
        Name = "ITADORI",
        Crest = "crest_itadori",
        Blurb = "Ordinary on paper. Throws a shot put thirty meters.",
        Boon = "+8 STRENGTH  +4 AGILITY",
        Flaw = "-6 BARRIER",
        Cost = 2,
        Mods = {Strength = 8, Agility = 4, Barrier = -6},
    },
    {
        Id = "Kugisaki",
        Name = "KUGISAKI",
        Crest = "crest_kugisaki",
        Blurb = "From a village in the middle of nowhere, and they left the first chance they got.",
        Boon = "+6 STRENGTH  +6 OUTPUT",
        Flaw = "-6 RESERVES",
        Cost = 2,
        Mods = {Strength = 6, Output = 6, Reserves = -6},
    },
    {
        Id = "Fushiguro",
        Name = "FUSHIGURO",
        Crest = "crest_fushiguro",
        Blurb = "A Zen'in branch that left the estate and took another family's name.",
        Boon = "+8 AGILITY  +4 BARRIER",
        Flaw = "-6 STRENGTH",
        Cost = 2,
        Mods = {Agility = 8, Barrier = 4, Strength = -6},
    },
    {
        Id = "Gojo",
        Name = "GOJO",
        Big = true,
        Crest = "crest_gojo",
        Blurb = "The strongest of the big three.",
        Boon = "+12 OUTPUT  +8 RESERVES",
        Flaw = "-10 STRENGTH  -6 DEFENSE",
        Cost = 6,
        Mods = {Output = 12, Reserves = 8, Strength = -10, Defense = -6},
        Kin = {Techniques = {Limitless = 6}},
    },
    {
        Id = "Zenin",
        Name = "ZEN'IN",
        Big = true,
        Crest = "crest_zenin",
        Blurb = "A proud old clan from the Zen'in Estate. They only respect people who can fight.",
        Boon = "+12 STRENGTH  +8 AGILITY",
        Flaw = "-10 RESERVES  -6 BARRIER",
        Cost = 6,
        Mods = {Strength = 12, Agility = 8, Reserves = -10, Barrier = -6},
        Kin = {Techniques = {["Ten Shadows"] = 4, ["Projection Sorcery"] = 3}, Paths = {Toji = 3, Maki = 2}},
    },
    {
        Id = "Kamo",
        Name = "KAMO",
        Big = true,
        WasFree = true,
        Crest = "crest_kamo",
        Blurb = "An old Kyoto clan.",
        Boon = "+12 OUTPUT  +8 DEFENSE",
        Flaw = "-10 AGILITY  -6 RESERVES",
        Cost = 5,
        Mods = {Output = 12, Defense = 8, Agility = -10, Reserves = -6},
        Kin = {Techniques = {["Blood Manipulation"] = 3}},
    },
    {
        Id = "Inumaki",
        Name = "INUMAKI",
        Big = true,
        Retired = true,
        Crest = "crest_inumaki",
        Blurb = "A family of cursed speech users.",
        Boon = "+12 OUTPUT  +8 BARRIER",
        Flaw = "-10 DEFENSE  -6 AGILITY",
        Cost = 6,
        Mods = {Output = 12, Barrier = 8, Defense = -10, Agility = -6},
    },
}
local v2 = nil
local v3 = nil

for i, j in v1, v2, v3 do
    u582.Clans[j.Id] = j
    table.insert(if not j.Retired then if not j.Big then u582.Basic else u582.BigThree else u582.Retired, j.Id)
end

u582.Paths = {}
u582.PathOrder = {}

for k, n in {
    {
        Id = "Sorcerer",
        Name = "SORCERER",
        Icon = "path_sorcerer",
        Blurb = "Cursed energy and a technique of your own, if you buy one.",
        Boon = "A CURSED TECHNIQUE",
        Flaw = "NONE",
        Technique = true,
        Cost = 0,
        Mods = {},
    },
    {
        Id = "Toji",
        Name = "NO CURSED ENERGY",
        Restricted = true,
        Icon = "path_toji",
        Blurb = "Trades all your cursed energy for a body far stronger than anyone else's.",
        Boon = "A BODY PAST ANY HUMAN'S  SURE-HITS AND VEILS CAN'T READ YOU  CURSES BARELY FEEL YOU  CURSED TOOLS HIT FAR HARDER",
        Flaw = "NO TECHNIQUE, NO CHARGE, NO CURSED ARTS, NO SENSE, NO BLACK FLASH",
        Energy = "none",
        Cost = 14,
        Mods = {Strength = 30, Agility = 30, Defense = 20},
        Caps = {Reserves = 0, Output = 0, Barrier = 0},
        Effects = {Unsensed = true, EnergyScale = 0},
    },
    {
        Id = "Maki",
        Name = "BARELY ANY CURSED ENERGY",
        Short = "BARELY ANY",
        Restricted = true,
        Icon = "path_maki",
        Blurb = "You were born with barely any cursed energy and a body stronger than most to make up for it.",
        Boon = "+20 STRENGTH  +20 AGILITY  +10 DEFENSE  CURSED TOOLS HIT 15% HARDER  CARRY 5 TOOLS  ENOUGH CURSED ENERGY FOR A VEIL  CAN AWAKEN LATER",
        Flaw = "NO TECHNIQUE  A THIRD OF THE CURSED ENERGY  RESERVES AND OUTPUT HELD TO 25  CURSES ARE HARD TO SEE WITHOUT GLASSES",
        Energy = "scarce",
        Cost = 5,
        Mods = {Strength = 20, Agility = 20, Defense = 10},
        Caps = {Reserves = 25, Output = 25},
        Effects = {EnergyScale = 0.35, ToolMastery = 1.15, ToolCarry = 5, Partial = true},
    },
    {
        Id = "Mechamaru",
        Name = "OVERWHELMING CURSED ENERGY",
        Short = "OVERWHELMING",
        Restricted = true,
        Icon = "path_mechamaru",
        Blurb = "A frail body for life, and more cursed energy than any sorcerer.",
        Boon = "RESERVES AND OUTPUT START AT 100 AND GO HALF AGAIN PAST ANY GRADE'S CAP (450 AT SPECIAL GRADE)  A CURSED TECHNIQUE",
        Flaw = "STRENGTH, AGILITY AND DEFENSE HELD TO 25 FOREVER",
        Technique = true,
        Cost = 8,
        Mods = {},
        Caps = {Strength = 25, Agility = 25, Defense = 25},
        CapScale = {Reserves = 1.5, Output = 1.5},
        Start = {Reserves = 100, Output = 100},
    },
} do
    u582.Paths[n.Id] = n
    table.insert(u582.PathOrder, n.Id)
end

u582.AwakenedPath = {
    Id = "MakiAwakened",
    Name = "AWAKENED",
    Short = "AWAKENED",
    Restricted = true,
    Icon = "path_maki",
    Hidden = true,
    Blurb = "Not a scrap of cursed energy left, and a body that's stronger for it.",
    Boon = "A BODY PAST TOJI'S  +33 STRENGTH  +33 AGILITY  +22 DEFENSE  BODY CAPS 10% HIGHER  CURSED TOOLS HIT 10% HARDER  SURE-HITS AND VEILS CAN'T READ YOU",
    Flaw = "NO TECHNIQUE, NO CHARGE, NO CURSED ARTS, NO SENSE, NO BLACK FLASH",
    Energy = "none",
    Cost = 6,
    Mods = {Strength = 33, Agility = 33, Defense = 22},
    Caps = {Reserves = 0, Output = 0, Barrier = 0},
    CapScale = {Strength = 1.1, Agility = 1.1, Defense = 1.1},
    Effects = {Unsensed = true, EnergyScale = 0, ToolMastery = 1.1, Awakened = true},
}

function u582.PathOf(a1) -- Line: 307; upvalues: u582 (val); types: a1: table
    local v1 = a1.path or "Sorcerer"

    if v1 == "Maki" and a1.awakened == true then
        return u582.AwakenedPath
    end

    return u582.Paths[v1]
end

u582.Rarities = {
    {Id = "Common", Name = "COMMON"},
    {Id = "Uncommon", Name = "UNCOMMON"},
    {Id = "Rare", Name = "RARE"},
    {Id = "Legendary", Name = "LEGENDARY"},
    {Id = "Mythic", Name = "MYTHIC"},
}
u582.Techniques = {
    ["Disaster Flames"] = {
        Name = "DISASTER FLAMES",
        Rarity = "Uncommon",
        Cost = 7,
        Blurb = "Throws fire and lava, and most of it keeps burning whoever it hits.",
    },
    ["Boogie Woogie"] = {
        Name = "BOOGIE WOOGIE",
        Rarity = "Uncommon",
        Cost = 6,
        Blurb = "Clap your hands and two people trade places.",
    },
    Inverse = {Name = "INVERSE", Rarity = "Common", Cost = 3, Blurb = "Flips the blows that hit you."},
    Shrine = {
        Name = "SHRINE",
        Rarity = "Mythic",
        Cost = 18,
        Blurb = "Slashes thrown with a sweep of your hand, and an arrow of fire.",
    },
    ["Blood Manipulation"] = {
        Name = "BLOOD MANIPULATION",
        Rarity = "Rare",
        Cost = 10,
        Blurb = "Turn your own blood into weapons. Every move costs blood as well as cursed energy.",
    },
    ["Cursed Energy Discharge"] = {
        Name = "CURSED ENERGY DISCHARGE",
        Rarity = "Common",
        Cost = 5,
        Blurb = "Raw cursed energy fired from your forehead.",
    },
    ["Projection Sorcery"] = {
        Name = "PROJECTION SORCERY",
        Rarity = "Rare",
        Cost = 10,
        Blurb = "You split each second into 24 frames and move along the path you planned.",
    },
    ["Ten Shadows"] = {
        Name = "TEN SHADOWS",
        Rarity = "Legendary",
        Cost = 16,
        Blurb = "Shikigami called out of your own shadow. You have to beat each one alone before it will answer you.",
    },
    ["Cursed Spirit Manipulation"] = {
        Name = "CURSED SPIRIT MANIPULATION",
        Rarity = "Legendary",
        Cost = 15,
        Blurb = "Curses you beat become yours to swallow and set loose on whoever you're fighting.",
    },
    Rika = {
        Name = "RIKA",
        Rarity = "Legendary",
        Cost = 15,
        Blurb = "Rika, the Queen of Curses, bound to you by a promise.",
    },
    ["Technique Extinguishment"] = {
        Name = "TECHNIQUE EXTINGUISHMENT",
        Rarity = "Legendary",
        Cost = 13,
        Blurb = "The Angel's light, which puts out cursed techniques.",
    },
    Limitless = {
        Name = "LIMITLESS",
        Rarity = "Mythic",
        Cost = 20,
        Blurb = "Infinity around you stops blows before they touch you.",
    },
}
u582.TechniqueOrder = {
    "Inverse",
    "Cursed Energy Discharge",
    "Boogie Woogie",
    "Disaster Flames",
    "Blood Manipulation",
    "Projection Sorcery",
    "Technique Extinguishment",
    "Cursed Spirit Manipulation",
    "Rika",
    "Ten Shadows",
    "Shrine",
    "Limitless",
}
u582.K = {
    On = true,
    SecondWind = {Safe = 2, To = 0.25, Over = 2},
    QuickStudy = {Exp = 1.6},
    IronBody = {Throw = 0.5},
    LatePunch = {Every = 4, Share = 0.5, PvP = 0.35, After = 0.45},
    Lucky = {
        Good = 0.33,
        Bad = 0.2,
        Dealt = 1.2,
        DealtPvP = 1.12,
        Worse = 0.9,
        For = 20,
        Energy = 0.5,
        Gap = 45,
    },
    Fun = {Dealt = 1.15, DealtPvP = 1.1},
    Watched = {For = 4},
    Stubborn = {After = 3, Window = 3, Rest = 8},
    FiftyMetres = {Speed = 1.25, For = 3, Rest = 6},
    NeverEmpty = {Below = 0.1, Back = 0.25, Rest = 60},
    EatsAnything = {Heal = 0.15},
    Waits = {For = 1},
    Money = {Pay = {60, 100, 180, 300, 450, 700}},
    BigOne = {Wait = 8, Dealt = 1.3, DealtPvP = 1.2, For = 6},
    SevenThree = {Every = 7, Dealt = 1.6, DealtPvP = 1.4, Keep = 30},
    Friend = {Near = 30, Dealt = 1.08},
    Sun = {Taken = 1.25, From = 0.3},
    GlassJaw = {Stars = 2.5},
    Bored = {Under = 0.33, Rest = 0.9},
    Leaks = {Over = 0.5, Rate = 0.015},
    OutOfBreath = {For = 4, Walk = 0.8},
    Hungry = {Below = 0.5, Dealt = 0.85},
    Sloppy = {First = 2.5},
    OldWounds = {Share = 0.08, Gap = 2},
    Glasses = {Bare = 0.33},
    Burnout = {Casts = 3, Within = 8, For = 5},
    CantFinish = {Below = 0.4, Dealt = 0.65},
}
local K = u582.K

local function say(a1, ...) -- Line: 439; types: a1: string
    local v1
    local v2 = {...}

    for i, j in v2 do
        if type(j) == "number" then
            v1 = j + 0.5
            v2[i] = (math.floor(v1))
        end
    end

    return string.format(a1, table.unpack(v2))
end

v1 = {
    {
        Id = "SecondWind",
        Name = "WON'T STAY DOWN",
        Icon = "perk_secondwind",
        Cost = 5,
        Text = say("Once a life, the hit that should put you down doesn't. Nothing can touch you for %d seconds and you get back up to %d%% health.", K.SecondWind.Safe, K.SecondWind.To * 100),
        Effects = {},
    },
    {
        Id = "QuickStudy",
        Name = "LEARNS THE HARD WAY",
        Icon = "perk_quickstudy",
        Cost = 2,
        Text = say("Beating anything above your own grade gives %d%% more EXP.", (K.QuickStudy.Exp - 1) * 100),
        Effects = {},
        Excludes = {"SlowLearner"},
    },
    {
        Id = "IronBody",
        Name = "GORILLA BUILD",
        Icon = "perk_ironbody",
        Text = "15% more max health, and hits only throw you half as far. You sprint 5% slower.",
        Cost = 4,
        Effects = {HealthScale = 1.15, SprintScale = 0.95},
    },
    {
        Id = "LightFeet",
        Name = "SURPRISINGLY FAST WALKER",
        Icon = "perk_lightfeet",
        Text = "You walk 40% faster.",
        Cost = 2,
        Effects = {WalkScale = 1.4},
    },
    {
        Id = "BlackSpark",
        Name = "LATE PUNCH",
        Icon = "perk_late_punch",
        Cost = 5,
        Needs = "Energy",
        Text = say("Your cursed energy lags behind your fist: every %dth hit lands again half a second later for %d%% of it.", K.LatePunch.Every, K.LatePunch.Share * 100, K.LatePunch.PvP * 100),
        Effects = {},
    },
    {
        Id = "AllIn",
        Name = "FEELING LUCKY",
        Icon = "perk_lucky",
        Cost = 2,
        Text = say("1 fight in 3 starts well: you hit %d%% harder and get half your cursed energy back. 1 in 5 starts badly: %d%% softer.", (K.Lucky.Dealt - 1) * 100, (1 - K.Lucky.Worse) * 100),
        Effects = {},
    },
    {
        Id = "LastStand",
        Name = "HAVING FUN NOW",
        Icon = "perk_laststand",
        Cost = 3,
        Text = say("Your Adrenaline kicks in at 40%% health instead of 25%%, and you hit %d%% harder while it lasts.", (K.Fun.Dealt - 1) * 100, (K.Fun.DealtPvP - 1) * 100),
        Effects = {AdrenalineBelow = 0.4},
    },
    {
        Id = "SixthSense",
        Name = "SOMEONE'S WATCHING",
        Icon = "perk_sixthsense",
        Cost = 1,
        Text = say("The second something picks a fight with you, you see it through walls for %d seconds.", K.Watched.For),
        Effects = {},
    },
    {
        Id = "ThickSkin",
        Name = "TOO STUBBORN TO FLINCH",
        Icon = "perk_thick_skin",
        Cost = 4,
        Text = say("Get hit %d times in a row and the next hit can't stun or throw you. Every %d seconds at most.", K.Stubborn.After, K.Stubborn.Rest),
        Effects = {},
        Excludes = {"GlassJaw"},
    },
    {
        Id = "Tireless",
        Name = "50 METERS IN 3 SECONDS",
        Icon = "perk_tireless",
        Cost = 2,
        Text = say("The first %d seconds of a sprint are %d%% faster and cost no stamina. Stop sprinting for %d seconds and you can do it again.", K.FiftyMetres.For, (K.FiftyMetres.Speed - 1) * 100, K.FiftyMetres.Rest),
        Effects = {},
        Excludes = {"ShortWinded"},
    },
    {
        Id = "Wellspring",
        Name = "NEVER QUITE EMPTY",
        Icon = "perk_wellspring",
        Cost = 3,
        Needs = "Energy",
        Text = say("Drop under %d%% cursed energy in a fight and %d%% comes right back. Once every %d seconds.", K.NeverEmpty.Below * 100, K.NeverEmpty.Back * 100, K.NeverEmpty.Rest),
        Effects = {},
        Excludes = {"ShallowWell"},
    },
    {
        Id = "IronStomach",
        Name = "EATS ANYTHING",
        Icon = "perk_iron_stomach",
        Cost = 1,
        Text = say("You get hungry half as fast, and every meal heals %d%% of your health.", K.EatsAnything.Heal * 100),
        Effects = {HungerScale = 0.5},
        Excludes = {"Ravenous"},
    },
    {
        Id = "SteadyGuard",
        Name = "WAITS FOR IT",
        Icon = "perk_steady_guard",
        Text = "Hold your guard for a second without getting hit, and the next hit on it costs you no posture.",
        Cost = 3,
        Effects = {},
        Excludes = {"BrittleGuard"},
    },
    {
        Id = "Scavenger",
        Name = "WORKS FOR MONEY",
        Icon = "perk_scavenger",
        Cost = 2,
        Text = say("Every curse and curse user you beat pays you on the spot, ¥%d to ¥%d by its grade.", K.Money.Pay[1], K.Money.Pay[#K.Money.Pay]),
        Effects = {LootYenScale = 1.2},
        Excludes = {"OwesMeiMei"},
    },
    {
        Id = "Prodigy",
        Name = "SAVES THE BIG ONE",
        Icon = "perk_prodigy",
        Cost = 4,
        Needs = "Technique",
        Text = say("Go %d seconds in a fight without your technique and the next move is free and hits %d%% harder.", K.BigOne.Wait, (K.BigOne.Dealt - 1) * 100, (K.BigOne.DealtPvP - 1) * 100),
        Effects = {},
        Excludes = {"Unrefined"},
    },
    {
        Id = "HeavyHands",
        Name = "SEVEN TO THREE",
        Icon = "perk_heavy_hands",
        Cost = 3,
        Text = say("Every %dth hit you land with your fists or weapon does %d%% more.", K.SevenThree.Every, (K.SevenThree.Dealt - 1) * 100, (K.SevenThree.DealtPvP - 1) * 100),
        Effects = {},
    },
    {
        Id = "BestFriend",
        Name = "MY BEST FRIEND",
        Icon = "perk_best_friend",
        Cost = 2,
        Text = say("Fight within %d studs of someone in your party and you both hit %d%% harder.", K.Friend.Near, (K.Friend.Dealt - 1) * 100),
        Effects = {},
    },
}
u582.Perks = {}
u582.PerkOrder = {}

for m, i5 in v1 do
    u582.Perks[i5.Id] = i5
    table.insert(u582.PerkOrder, i5.Id)
end

v1 = {
    {
        Id = "Frail",
        Name = "BURNS IN THE SUN",
        Icon = "flaw_umbrella",
        Gain = 4,
        Text = say("Outside in daylight, hits do %d%% more to you. Inside a veil you're fine.", (K.Sun.Taken - 1) * 100),
        Effects = {},
    },
    {
        Id = "GlassJaw",
        Name = "GLASS JAW",
        Icon = "flaw_glass_jaw",
        Gain = 4,
        Text = say("Hits do 10%% more to you, and a heavy one leaves you seeing stars: slow, and no sprinting for %s seconds.", (tostring(K.GlassJaw.Stars))),
        Effects = {TakenScale = 1.1},
        Excludes = {"ThickSkin"},
    },
    {
        Id = "Sluggish",
        Name = "ALWAYS LATE",
        Icon = "flaw_sluggish",
        Text = "You sprint 15% slower, and your dash comes back 35% later.",
        Gain = 3,
        Effects = {SprintScale = 0.85, DashCooldownScale = 1.35},
    },
    {
        Id = "SlowLearner",
        Name = "BORED BY WEAKLINGS",
        Icon = "flaw_slow_learner",
        Gain = 1,
        Text = say("Beating anything under your own grade only gives a third of the EXP. Everything else gives %d%% less.", (1 - K.Bored.Rest) * 100),
        Effects = {},
        Excludes = {"QuickStudy"},
    },
    {
        Id = "ShallowWell",
        Name = "LEAKS CURSED ENERGY",
        Icon = "flaw_shallow_well",
        Gain = 3,
        Needs = "Energy",
        Text = say("Over half full, your cursed energy drips away, %s%% a second. Curses and curse users smell it from 50%% further.", (tostring(K.Leaks.Rate * 100))),
        Effects = {FeltScale = 0.67},
        Excludes = {"Wellspring"},
    },
    {
        Id = "Sparkless",
        Name = "SPARKLESS",
        Icon = "flaw_sparkless",
        Text = "You can never land a Black Flash.",
        Gain = 4,
        Needs = "Energy",
        Effects = {NoBlackFlash = true},
    },
    {
        Id = "ShortWinded",
        Name = "OUT OF BREATH",
        Icon = "flaw_short_winded",
        Gain = 2,
        Text = say("15%% less stamina. Run it dry and you have to stop: no sprint and no dash for %d seconds.", K.OutOfBreath.For),
        Effects = {StaminaScale = 0.85},
        Excludes = {"Tireless"},
    },
    {
        Id = "Ravenous",
        Name = "USELESS WHEN HUNGRY",
        Icon = "flaw_ravenous",
        Gain = 1,
        Text = say("You get hungry 50%% faster, and under half hunger you hit %d%% softer.", (1 - K.Hungry.Dealt) * 100),
        Effects = {HungerScale = 1.5},
        Excludes = {"IronStomach"},
    },
    {
        Id = "BrittleGuard",
        Name = "SLOPPY GUARD",
        Icon = "flaw_brittle_guard",
        Gain = 3,
        Text = say("The first hit on your guard each time you raise it wears it down %s times as much.", (tostring(K.Sloppy.First))),
        Effects = {},
        Excludes = {"SteadyGuard"},
    },
    {
        Id = "ThinBlood",
        Name = "OLD WOUNDS REOPEN",
        Icon = "flaw_thin_blood",
        Gain = 2,
        Text = say("Any hit that takes %d%% of your health starts you bleeding, and bleeding does 30%% more to you.", K.OldWounds.Share * 100),
        Effects = {BleedTakenScale = 1.3},
    },
    {
        Id = "DullSenses",
        Name = "LOST YOUR GLASSES",
        Icon = "flaw_glasses",
        Text = "Without glasses on, your sense (J) only reaches a third as far.",
        Gain = 1,
        Needs = "Energy",
        Effects = {},
    },
    {
        Id = "Infamous",
        Name = "INFAMOUS",
        Icon = "flaw_infamous",
        Text = "The clans think the worst of you. You lose standing with them twice as fast and earn it half as fast.",
        Gain = 1,
        Effects = {RepLossScale = 2, RepGainScale = 0.5},
    },
    {
        Id = "Unrefined",
        Name = "BURNS OUT",
        Icon = "flaw_unrefined",
        Gain = 4,
        Needs = "Technique",
        Text = say("Use your technique %d times inside %d seconds and it burns out: gone for %d seconds.", K.Burnout.Casts, K.Burnout.Within, K.Burnout.For),
        Effects = {},
        Excludes = {"Prodigy"},
    },
    {
        Id = "Feeble",
        Name = "CAN'T FINISH IT",
        Icon = "flaw_feeble",
        Gain = 4,
        Text = say("Once a person is under %d%% health you start holding back: your hits on them do %d%% less. Curses don't count.", K.CantFinish.Below * 100, (1 - K.CantFinish.Dealt) * 100),
        Effects = {},
    },
    {
        Id = "CurseMagnet",
        Name = "CURSES LOVE YOU",
        Icon = "flaw_curse_magnet",
        Text = "Curses and curse users notice you from twice as far, and go for you before anyone else.",
        Gain = 2,
        Effects = {FeltScale = 0.5},
    },
    {
        Id = "OwesMeiMei",
        Name = "OWES MEI MEI",
        Icon = "flaw_coin_cut",
        Text = "A quarter of all the yen you earn goes straight to Mei Mei.",
        Gain = 2,
        Effects = {EarnedYenScale = 0.75},
        Excludes = {"Scavenger"},
    },
}
u582.Flaws = {}
u582.FlawOrder = {}

for i6, i7 in v1 do
    u582.Flaws[i7.Id] = i7
    table.insert(u582.FlawOrder, i7.Id)
end

local function trait(a1) -- Line: 761; upvalues: u582 (val); types: a1: string
    local v1 = u582.Perks[a1]

    if v1 then
        return v1, "perk"
    end

    v1 = u582.Flaws[a1]

    if v1 then
        return v1, "flaw"
    end

    return nil, nil
end

function u582.TechniqueOf(a1) -- Line: 774; upvalues: u582 (val); types: a1: table
    local v1 = u582.Paths[a1.path or "Sorcerer"]

    if v1 and not v1.Technique then
        return nil
    end

    if type(a1.technique) == "string" and u582.Techniques[a1.technique] then
        return a1.technique
    end

    return nil
end

local function kin(a1, a2, a3) -- Line: 783; upvalues: u582 (val); types: a1: table, a2: string, a3: string
    local v1 = u582.Clans[a1.clan or "None"]
    local Kin = v1 and v1.Kin
    local Techniques = Kin
        and (if a2 ~= "technique" then
            if a2 ~= "path" then nil else Kin.Paths
        else
            Kin.Techniques)

    return Techniques and Techniques[a3] or 0
end

function u582.Forced(a1, a2, a3) -- Line: 792; upvalues: u583 (val); types: a1: table, a2: string, a3: string?
    local v1 = if not u583 then
        nil
    else
        if type(a1.special) ~= "string" then nil else u583.Get(a1.special)

    if v1 and type(a3) == "string" then
        if a2 == "clan"
            and type(v1.Clans) == "table"
            and #v1.Clans == 1
            and v1.Clans[1] == a3 then
            return a1.special
        end

        return nil
    end

    return nil
end

function u582.CostOf(a1, a2, a3) -- Line: 803; upvalues: u582 (val); types: a1: table, a2: string, a3: string?
    local v1

    if not a3 or u582.Forced(a1, a2, a3) then
        return 0
    end

    local v2 = 0

    if a2 == "clan" then
        v1 = u582.Clans[a3]
        v2 = v1 and v1.Cost or 0
    elseif a2 == "path" then
        v1 = u582.Paths[a3]
        v2 = v1 and v1.Cost or 0
    elseif a2 == "technique" then
        v1 = u582.Techniques[a3]
        v2 = v1 and v1.Cost or 0
    elseif a2 == "perk" then
        v1 = u582.Perks[a3]
        v2 = v1 and v1.Cost or 0
    end

    local v3 = u582.Clans[a1.clan or "None"]
    local Kin = v3 and v3.Kin
    local Techniques = Kin
        and (if a2 ~= "technique" then
            if a2 ~= "path" then nil else Kin.Paths
        else
            Kin.Techniques)

    return (math.max(0, v2 - (Techniques and Techniques[a3] or 0)))
end

function u582.GainOf(a1) -- Line: 827; upvalues: u582 (val); types: a1: string?
    local v1 = a1 and u582.Flaws[a1]
    return v1 and v1.Gain or 0
end

local function flawPoints(a1) -- Line: 833; upvalues: u582 (val); types: a1: table
    local v1 = 0

    for i, j in if type(a1.flaws) ~= "table" then {} else a1.flaws do
        v1 = v1 + u582.GainOf(j)
    end

    return v1
end

function u582.Spent(a1) -- Line: 841; upvalues: u582 (val); types: a1: table
    local v1 = (u582.CostOf(a1, "clan", a1.clan or "None"))
        + u582.CostOf(a1, "path", a1.path or "Sorcerer")
        + u582.CostOf(a1, "technique", u582.TechniqueOf(a1))

    for i, j in if type(a1.perks) ~= "table" then {} else a1.perks do
        v1 = v1 + u582.CostOf(a1, "perk", j)
    end

    return v1
end

function u582.Gained(a1) -- Line: 850; upvalues: flawPoints (val), u582 (val); types: a1: table
    return (math.min(flawPoints(a1), u582.Points.FlawCap))
end

function u582.Budget(a1) -- Line: 854; upvalues: u582 (val); types: a1: table
    return u582.Points.Budget + u582.Gained(a1)
end

function u582.Left(a1) -- Line: 858; upvalues: u582 (val); types: a1: table
    return (u582.Budget(a1)) - u582.Spent(a1)
end

function u582.KinText(a1) -- Line: 863; upvalues: u582 (val); types: a1: string?
    local Paths, Techniques, v1
    local v2 = a1 and u582.Clans[a1]
    local Kin = v2 and v2.Kin

    if not Kin then
        return nil
    end

    v2 = {}
    local v3 = nil
    local v4 = nil

    for i, j in u582.TechniqueOrder, v3, v4 do
        Techniques = Kin.Techniques and Kin.Techniques[j]

        if Techniques then
            table.insert(v2, u582.Techniques[j].Name .. " -" .. Techniques)
        end
    end

    v3 = nil
    v4 = nil

    for k, n in u582.PathOrder, v3, v4 do
        Paths = Kin.Paths and Kin.Paths[n]

        if Paths then
            v1 = u582.Paths[n]
            table.insert(v2, (v1.Short or v1.Name) .. " -" .. Paths)
        end
    end

    if #v2 > 0 then
        return (table.concat(v2, "   "))
    end

    return nil
end

local function needsMet(a1, a2) -- Line: 888; upvalues: u582 (val); types: a1: table, a2: string?
    if a2 == "Energy" then
        local v1 = u582.Paths[a1.path or "Sorcerer"]
        return not (v1 and v1.Energy == "none")
    end

    if a2 == "Technique" then
        return u582.TechniqueOf(a1) ~= nil
    end

    return true
end

local function excludedBy(a1, a2) -- Line: 899; upvalues: u582 (val); types: a1: table, a2: string
    local v1, v2, v3, v4, v5, v6
    local v7 = u582.Perks[a2]

    if not v7 then
        v7 = u582.Flaws[a2]
        v5 = if not v7 then nil else v7
    else
        v5 = v7
    end

    local Excludes = v5 and v5.Excludes or {}
    local v8 = {"perks", "flaws"}
    local v9 = nil
    local v10 = nil
    local v11 = a1

    for i, j in v8, v9, v10 do
        v6 = if type(v11[j]) ~= "table" then {} else v11[j]
        v2 = nil
        v3 = nil

        for k, n in v6, v2, v3 do
            if n ~= v1 then
                if table.find(Excludes, n) then
                    return n
                end

                v4 = u582.Perks[n]

                if not v4 then
                    v4 = u582.Flaws[n]
                    v5 = if not v4 then nil else v4
                else
                    v5 = v4
                end

                if v5 and v5.Excludes and table.find(v5.Excludes, v1) then
                    return n
                end
            end
        end
    end

    return nil
end

function u582.Allowed(a1, a2, a3)
    -- Line: 921
    -- upvalues: u582 (val), u583 (val), excludedBy (val)
    -- types: a1: table, a2: string, a3: string?
    local v1, v2

    if a2 == "clan" then
        v1 = a3 and u582.Clans[a3]

        if not v1 then
            return false, "unknown"
        end

        if v1.Retired and a1.clan ~= a3 then
            return false, "retired"
        end

        if u583 and u583.Blocks and u583.Blocks(a1, "clan", a3) then
            return false, "special", a1.special
        end

        return true
    end

    if a2 == "path" then
        if a3 ~= nil and u582.Paths[a3] ~= nil then
            if u583 and u583.Blocks and u583.Blocks(a1, "path", a3) then
                return false, "special", a1.special
            end

            return true
        end

        return false, "unknown"
    end

    if a2 == "technique" then
        if a3 ~= nil and a3 ~= "None" then
            if not u582.Techniques[a3] then
                return false, "unknown"
            end

            v1 = u582.Paths[a1.path or "Sorcerer"]

            if v1 and v1.Technique then
                if not table.find(u582.TechniqueOrder, a3) and a1.technique ~= a3 then
                    return false, "unoffered"
                end

                return true
            end

            return false, "notechnique"
        end

        return true
    end

    if a2 ~= "perk" and a2 ~= "flaw" then
        return false, "unknown"
    end

    v1 = a3 and (if a2 ~= "perk" then u582.Flaws[a3] else u582.Perks[a3])

    if not v1 then
        return false, "unknown"
    end

    local Needs = v1.Needs

    if Needs ~= "Energy" then
        v2 = if Needs ~= "Technique" then true else u582.TechniqueOf(a1) ~= nil
    else
        local v3 = u582.Paths[a1.path or "Sorcerer"]
        v2 = not (v3 and v3.Energy == "none")
    end

    if not v2 then
        v2 = false

        if v1.Needs == "Energy" then
            return v2, "energy"
        end

        return v2, "needtechnique"
    end

    v1 = excludedBy(a1, a3)

    if v1 then
        return false, "excluded", v1
    end

    return true
end

local function clean(a1, a2, a3)
    -- Line: 975
    -- upvalues: u582 (val), excludedBy (val)
    -- types: a1: table, a2: string, a3: table
    local Needs, v1, v2, v3
    local v4 = if type(a1[a2]) ~= "table" then {} else a1[a2]

    if #v4 == 0 and next(v4) ~= nil then
        v3 = {}

        for i, j in if a2 ~= "perks" then u582.FlawOrder else u582.PerkOrder do
            if v4[j] then
                table.insert(v3, j)
            end
        end

        v4 = v3
    end

    v3 = {}
    a1[a2] = v3
    local v5 = nil
    local v6 = nil
    local v7, v8 = a3, a1

    for k, n in v4, v5, v6 do
        if type(n) == "string" and v7[n] and not table.find(v3, n) then
            Needs = v7[n].Needs

            if Needs ~= "Energy" then
                v1 = if Needs ~= "Technique" then true else u582.TechniqueOf(v8) ~= nil
            else
                v2 = u582.Paths[v8.path or "Sorcerer"]
                v1 = not (v2 and v2.Energy == "none")
            end

            if v1 and not excludedBy(v8, n) then
                table.insert(v3, n)
            end
        end
    end
end

function u582.Sanitize(a1) -- Line: 996; upvalues: u582 (val), clean (val), u583 (val); types: a1: table
    if type(a1.clan) ~= "string" or not u582.Clans[a1.clan] then
        a1.clan = "None"
    end

    if type(a1.path) ~= "string" or not u582.Paths[a1.path] then
        a1.path = "Sorcerer"
    end

    if type(a1.technique) ~= "string" or not u582.Techniques[a1.technique] then
        a1.technique = nil
    end

    if not u582.Paths[a1.path].Technique then
        a1.technique = nil
    end

    if type(a1.perks) ~= "table" then
        a1.perks = if type(a1.perk) ~= "string" then {} else {a1.perk}
    end

    local perks_2 = a1.perks
    local flaws = a1.flaws
    a1.perks = {}
    a1.flaws = {}
    a1.perks = perks_2

    clean(a1, "perks", u582.Perks)

    a1.flaws = flaws
    clean(a1, "flaws", u582.Flaws)

    a1.perk = a1.perks[1]
    a1.buildSet = if a1.buildSet ~= true then nil else true

    if u583 and a1.special ~= nil then
        if type(a1.special) ~= "string"
            or not u583.List[a1.special]
            or a1.special == "None" then
            a1.special = nil
        end
    end

    if u583 and a1.specialPending ~= nil then
        if type(a1.specialPending) ~= "string" or not u583.List[a1.specialPending] then
            a1.specialPending = nil
        end
    end

    return a1
end

function u582.With(a1, a2, a3, a4)
    -- Line: 1037
    -- upvalues: u582 (val)
    -- types: a1: table, a2: string, a3: string?, a4: boolean?
    local v1
    local v2 = table.clone(a1)
    v2.perks = table.clone(
        if type(a1.perks) ~= "table" then {} else a1.perks
    )
    v2.flaws = table.clone(
        if type(a1.flaws) ~= "table" then {} else a1.flaws
    )

    if a2 == "clan" then
        v2.clan = a3
    elseif a2 == "path" then
        v2.path = a3
    elseif a2 == "technique" then
        v2.technique = if a3 ~= "None" then a3 else nil
    elseif a2 == "perk" or a2 == "flaw" then
        local perks_3 = if a2 ~= "perk" then v2.flaws else v2.perks
        v1 = a3 and table.find(perks_3, a3)

        if not a4 then
            if not a4 and v1 then
                table.remove(perks_3, v1)
            end
        elseif not v1 then
            table.insert(perks_3, a3)
        elseif not a4 and v1 then
            table.remove(perks_3, v1)
        end
    end

    local v3 = {}

    for i, j in v2.perks do
        table.insert(v3, j)
    end

    for k, n in v2.flaws do
        table.insert(v3, n)
    end

    u582.Sanitize(v2)

    v1 = {}

    for m, i5 in v3 do
        if not table.find(v2.perks, i5) and not table.find(v2.flaws, i5) then
            table.insert(v1, i5)
        end
    end

    return v2, v1
end

function u582.Check(a1) -- Line: 1074; upvalues: flawPoints (val), u582 (val); types: a1: table
    local v1 = flawPoints(a1)

    if u582.Points.FlawCap < v1 then
        return false, "flawcap", v1 - u582.Points.FlawCap
    end

    v1 = u582.Left(a1)

    if v1 < 0 then
        return false, "over", -v1
    end

    return true, nil, nil
end

function u582.Playable(a1) -- Line: 1088; upvalues: u582 (val); types: a1: table
    if a1.buildSet ~= true then
        return false, "build"
    end

    if u582.Points.Respec and not u582.Check(a1) then
        return false, "over"
    end

    return true, nil
end

function u582.Mods(a1) -- Line: 1099; upvalues: u582 (val); types: a1: table
    local v1, v2, v3, v4
    local u125 = {}

    local function add(a1) -- Line: 1101; upvalues: u125 (val); types: a1: table?
        for i, j in a1 or {} do
            u125[i] = (u125[i] or 0) + j
        end
    end

    local v5 = u582.Clans[a1.clan or "None"]

    for i, j in v5 and v5.Mods or {} do
        u125[i] = (u125[i] or 0) + j
    end

    v5 = u582.PathOf(a1)

    for k, n in v5 and v5.Mods or {} do
        u125[k] = (u125[k] or 0) + n
    end

    local v6 = {"perks", "flaws"}
    local v7 = nil
    local v8 = nil
    local v9 = a1

    for m, i5 in v6, v7, v8 do
        v4 = if type(v9[i5]) ~= "table" then {} else v9[i5]
        v1 = nil
        v2 = nil

        for i6, i7 in v4, v1, v2 do
            v3 = u582.Perks[i7]

            if not v3 then
                v3 = u582.Flaws[i7]
                v5 = if not v3 then nil else v3
            else
                v5 = v3
            end

            for i8, i9 in v5 and v5.Mods or {} do
                u125[i8] = (u125[i8] or 0) + i9
            end
        end
    end

    return u125
end

local function multiplies(a1) -- Line: 1120; types: a1: string
    local v1 = true

    if string.find(a1, "Scale$") == nil then
        v1 = a1 == "SenseRange"
    end

    return v1
end

function u582.Effects(a1) -- Line: 1124; upvalues: u582 (val), u583 (val); types: a1: table
    local v1, v2
    local u142 = {}

    local function merge(a1) -- Line: 1126; upvalues: u142 (val); types: a1: table?
        local v1, v2
        local v3 = nil
        local v4 = nil

        for i, j in a1 or {}, v3, v4 do
            if type(j) ~= "number" then
                u142[i] = j
            else
                v1 = u142[i]

                if type(v1) ~= "number" then
                    u142[i] = j
                else
                    v2 = true

                    if string.find(i, "Scale$") == nil then
                        v2 = i == "SenseRange"
                    end

                    v1 = if not v2 then u142[i] + j else u142[i] * j
                    u142[i] = v1
                end
            end
        end
    end

    local v3 = u582.Clans[a1.clan or "None"]

    merge(v3 and v3.Effects)

    v3 = u582.PathOf(a1)
    merge(v3 and v3.Effects)

    local perks_2 = if type(a1.perks) == "table" then
        a1.perks
    else
        if type(a1.perk) ~= "string" then {} else {a1.perk}
    local v4 = nil
    local v5 = nil
    local v6 = a1

    for i, j in perks_2, v4, v5 do
        v1 = u582.Perks[j]
        merge(v1 and v1.Effects)
    end

    local flaws_2 = if type(v6.flaws) ~= "table" then {} else v6.flaws
    v4 = nil
    v5 = nil

    for k, n in flaws_2, v4, v5 do
        v2 = u582.Flaws[n]
        merge(v2 and v2.Effects)
    end

    local v7 = u583 and u583.Get(v6.special)

    if v7 and u583.Fits(v6, v6.special) then
        merge(if type(v7.Effects) ~= "function" then v7.Effects else v7.Effects(u583.Num(v6, v6.special)))
    end

    if v3 and v3.Energy then
        u142.Energy = v3.Energy
    end

    return u142
end

function u582.Caps(a1) -- Line: 1160; upvalues: u582 (val); types: a1: table
    local v1 = u582.PathOf(a1)
    return v1 and v1.Caps
end

function u582.CapOf(a1, a2, a3)
    -- Line: 1168
    -- upvalues: u583 (val), u582 (val)
    -- types: a1: table, a2: string, a3: number
    local v1 = 0
    local v2 = u583 and u583.Get(a1.special)

    if v2 and type(v2.Caps) == "function" and u583.Fits(a1, a1.special) then
        v1 = tonumber((v2.Caps((u583.Num(a1, a1.special))))[a2]) or 0
    end

    v2 = u582.PathOf(a1)

    if not v2 then
        return a3 + v1
    end

    local Caps_3 = v2.Caps and v2.Caps[a2]

    if Caps_3 then
        return math.min(Caps_3, a3) + v1
    end

    local CapScale = v2.CapScale and v2.CapScale[a2]

    if not CapScale then
        return a3 + v1
    end

    local v3 = math.floor(a3 * CapScale)

    return math.max(v3, v2.Start and v2.Start[a2] or 0) + v1
end

function u582.Starts(a1) -- Line: 1192; upvalues: u582 (val), u583 (val); types: a1: table
    local v1 = {}
    local v2 = u582.PathOf(a1)

    for i, j in v2 and v2.Start or {} do
        v1[i] = j
    end

    v2 = u583 and u583.Get(a1.special)

    if v2 and type(v2.Starts) == "function" and u583.Fits(a1, a1.special) then
        local v3

        for k, n in v2.Starts(u583.Num(a1, a1.special)) do
            v3 = v1[k] or 0
            v1[k] = (math.max(v3, n))
        end
    end

    return v1
end

return u582