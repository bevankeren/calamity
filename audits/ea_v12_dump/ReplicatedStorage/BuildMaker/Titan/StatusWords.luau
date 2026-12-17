-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.StatusWords
-- Decompile time: 35.05 ms

local Titan = game:GetService("ReplicatedStorage"):WaitForChild("Titan")
local v1 = {}
local u10 = nil
local u11 = nil

pcall(function() -- Line: 24; upvalues: u10 (ref), Titan (val)
    u10 = require((Titan:WaitForChild("StatusBook", 10)))
end)

pcall(function() -- Line: 27; upvalues: u11 (ref), Titan (val)
    u11 = require((Titan:WaitForChild("Config", 10)))
end)

local function pg(a1) -- Line: 31; upvalues: u10 (ref); types: a1: string
    return u10 and u10.Pages and u10.Pages[a1] or {}
end

local function cfg(...) -- Line: 34; upvalues: u11 (ref)
    local v1 = u11

    for i, j in {...} do
        if type(v1) ~= "table" then
            return nil
        end

        v1 = v1[j]
    end

    return v1
end

local function n(a1, a2) -- Line: 44; types: a2: number
    if type(a1) == "number" then
        return a1
    end

    return a2
end

local function pct(a1) -- Line: 48; types: a1: number
    return string.format("%d%%", (math.floor(a1 * 100 + 0.5)))
end

local function times(a1) -- Line: 52; types: a1: number
    return "x" .. (((string.format("%.2f", a1)):gsub("0+$", "")):gsub("%.$", ""))
end

local function num(a1) -- Line: 56; types: a1: number
    return ((string.format("%.1f", a1)):gsub("%.0$", ""))
end

local function good(a1) -- Line: 60; types: a1: string
    return {a1, true}
end

local function bad(a1) -- Line: 63; types: a1: string
    return {a1, false}
end

local u26 = {}

function u26.Adapting() -- Line: 71
    local v1
    local LocalPlayer = game:GetService("Players").LocalPlayer
    local v2 = {}
    local gmatch = string.gmatch

    for i, j, k, n in gmatch(LocalPlayer and LocalPlayer:GetAttribute("AdaptInfo") or "", "([^:|]+):(%d+):(%d+):(%d)") do
        v1 = tonumber(j) or 0
        table.insert(
            v2,
            {
                string.format("%s: %d of 4%s", (string.upper((string.sub(i, 1, 1)))) .. (string.sub(i, 2)), v1, if not (v1 >= 4) then (string.format(" (%s%% to the next)", k)) .. (if n ~= "1" then "" else ", working on it now") else ", fully adapted"),
                true,
            }
        )
    end

    return {
        Desc = "Mahoraga's wheel is adapting to whatever keeps hurting you. Each turn takes more off that kind of hit.",
        Note = "It starts over when you die.",
        Effects = v2,
    }
end

function u26.Poisoned(a1) -- Line: 81; upvalues: u10 (ref)
    local Poisoned = u10 and u10.Pages and u10.Pages.Poisoned or {}
    local PerStack = Poisoned.PerStack
    local v1 = if type(PerStack) ~= "number" then 0.3 else PerStack
    local Tick = Poisoned.Tick
    local v2 = v1 / (if type(Tick) ~= "number" then 0.5 else Tick)
    v1 = {Desc = "Poison from a curse's hit. Every new dose adds a stack and resets the timer."}
    local v3 = {}
    local v4 = {
        string.format("Lose %s health a second a stack (%s now)", (string.format("%.1f", v2)):gsub("%.0$", ""), ((string.format("%.1f", v2 * math.max(1, a1))):gsub("%.0$", ""))),
        false,
    }
    local Heal = Poisoned.Heal
    local v5 = {
        "Healing lands at "
            .. string.format("%d%%", (math.floor((if type(Heal) ~= "number" then 0.5 else Heal) * 100 + 0.5))),
        false,
    }
    local format_3 = string.format
    local WeakenAt = Poisoned.WeakenAt
    local v6 = {
        format_3("At %d stacks you're Weakened too", if type(WeakenAt) ~= "number" then 5 else WeakenAt),
        false,
    }
    v3[1] = v4
    v3[2] = v5
    v3[3] = v6
    v1.Effects = v3
    local RCTCleanse = Poisoned.RCTCleanse
    v1.Note = "RCT clears a stack every "
        .. (string.format("%.1f", if type(RCTCleanse) ~= "number" then 1 else RCTCleanse)):gsub("%.0$", "")
            .. " s. A first aid kit cures it."

    return v1
end

function u26.Dazed() -- Line: 94; upvalues: u10 (ref)
    local Dazed = u10 and u10.Pages and u10.Pages.Dazed or {}
    local v1 = {Desc = "Your head's ringing from a big hit."}
    local v2 = {}
    local Walk = Dazed.Walk
    v2[1] = {
        "Walk "
            .. "x"
                .. (((string.format("%.2f", if type(Walk) ~= "number" then 0.7 else Walk)):gsub("0+$", "")):gsub("%.$", "")),
        false,
    }
    v2[2] = {"No sprinting", false}
    v1.Effects = v2

    return v1
end

function u26.Exposed() -- Line: 98; upvalues: u10 (ref)
    local Exposed = u10 and u10.Pages and u10.Pages.Exposed or {}
    local v1 = {Desc = "Your guard got broken, so you're wide open until a moment after it comes back."}
    local v2 = {}
    local Taken = Exposed.Taken
    v2[1] = {
        "+"
            .. string.format("%d%%", (math.floor((if type(Taken) ~= "number" then 0.2 else Taken) * 100 + 0.5)))
                .. " damage from every hit",
        false,
    }
    v1.Effects = v2

    return v1
end

function u26.Weakened() -- Line: 105; upvalues: u10 (ref)
    local Weakened = u10 and u10.Pages and u10.Pages.Weakened or {}
    local v1 = {
        Desc = "Worn out from heavy bleeding, bad poison, or just getting back up after being knocked down.",
    }
    local v2 = {}
    local Dealt = Weakened.Dealt
    v2[1] = {
        "Your hits deal -"
            .. string.format("%d%%", (math.floor((if type(Dealt) ~= "number" then 0.25 else Dealt) * 100 + 0.5))),
        false,
    }
    v1.Effects = v2

    return v1
end

function u26.Sealed() -- Line: 112
    return {
        Effects = {
            {"Your technique's moves won't work", false},
            {"Cursed energy arts (veil, RCT, charging) still do", true},
        },
    }
end

function u26.Drained() -- Line: 118; upvalues: u10 (ref)
    local Drained = u10 and u10.Pages and u10.Pages.Drained or {}
    local v1 = {Desc = "Your cursed energy got ripped out of you or ran dry."}
    local v2 = {}
    local Bleed = Drained.Bleed
    v2[1] = {
        "Lose "
            .. (string.format("%.1f", if type(Bleed) ~= "number" then 3 else Bleed)):gsub("%.0$", "")
                .. " cursed energy a second",
        false,
    }
    v2[2] = {"You can't charge cursed energy", false}
    v1.Effects = v2

    return v1
end

function u26.Marked() -- Line: 125; upvalues: u10 (ref)
    local Marked = u10 and u10.Pages and u10.Pages.Marked or {}
    local v1 = {Desc = "Someone has marked you as their target."}
    local v2 = {}
    local Taken = Marked.Taken
    v2[1] = {
        "+"
            .. string.format("%d%%", (math.floor((if type(Taken) ~= "number" then 0.15 else Taken) * 100 + 0.5)))
                .. " damage from whoever marked you",
        false,
    }
    v1.Effects = v2

    return v1
end

function u26.Terrified() -- Line: 132; upvalues: u10 (ref)
    local Terrified = u10 and u10.Pages and u10.Pages.Terrified or {}
    local v1 = {Desc = "Something way stronger than you is nearby and can see you."}
    local v2 = {}
    local Walk = Terrified.Walk
    local v3 = {
        "Walk "
            .. "x"
                .. (((string.format("%.2f", if type(Walk) ~= "number" then 0.85 else Walk)):gsub("0+$", "")):gsub("%.$", "")),
        false,
    }
    local Dealt = Terrified.Dealt
    local v4 = {
        "Your hits deal -"
            .. string.format("%d%%", (math.floor((if type(Dealt) ~= "number" then 0.1 else Dealt) * 100 + 0.5))),
        false,
    }
    local Stamina = Terrified.Stamina
    local v5 = {
        "Stamina comes back "
            .. "x"
                .. (((string.format("%.2f", if type(Stamina) ~= "number" then 0.7 else Stamina)):gsub("0+$", "")):gsub("%.$", "")),
        false,
    }
    local Charge = Terrified.Charge
    local v6 = {
        "Cursed energy charges "
            .. "x"
                .. (((string.format("%.2f", if type(Charge) ~= "number" then 0.6 else Charge)):gsub("0+$", "")):gsub("%.$", "")),
        false,
    }
    v2[1] = v3
    v2[2] = v4
    v2[3] = v5
    v2[4] = v6
    v1.Effects = v2
    local Last = Terrified.Last
    v1.Note = "It wears off "
        .. (string.format("%.1f", if type(Last) ~= "number" then 3 else Last)):gsub("%.0$", "")
            .. " s after you're out of its sight."

    return v1
end

function u26.Anemic() -- Line: 145; upvalues: u10 (ref)
    local Anemic = u10 and u10.Pages and u10.Pages.Anemic or {}
    local v1 = {Desc = "You've spent all your blood. It lifts as your blood comes back."}
    local v2 = {}
    local Walk = Anemic.Walk
    local v3 = "x"
        .. (((string.format("%.2f", if type(Walk) ~= "number" then 0.78 else Walk)):gsub("0+$", "")):gsub("%.$", ""))
    local Jump = Anemic.Jump
    local v4 = {
        "Walk "
            .. v3
                .. ", jump "
                    .. ("x"
                        .. (((string.format("%.2f", if type(Jump) ~= "number" then 0.8 else Jump)):gsub("0+$", "")):gsub("%.$", "")))
                        .. ", no sprinting",
        false,
    }
    local Stamina = Anemic.Stamina
    local v5 = "x"
        .. (((string.format("%.2f", if type(Stamina) ~= "number" then 0.6 else Stamina)):gsub("0+$", "")):gsub("%.$", ""))
    local Charge = Anemic.Charge
    local v6 = {
        "Stamina back "
            .. v5
                .. ", cursed energy charges "
                    .. "x"
                        .. (((string.format("%.2f", if type(Charge) ~= "number" then 0.7 else Charge)):gsub("0+$", "")):gsub("%.$", "")),
        false,
    }
    local Dealt = Anemic.Dealt
    local v7 = {
        "Your hits deal -"
            .. string.format("%d%%", (math.floor((if type(Dealt) ~= "number" then 0.2 else Dealt) * 100 + 0.5))),
        false,
    }
    v2[1] = v4
    v2[2] = v6
    v2[3] = v7
    v1.Effects = v2

    return v1
end

function u26.Soaked() -- Line: 156; upvalues: u10 (ref)
    local Soaked = u10 and u10.Pages and u10.Pages.Soaked or {}
    local v1 = {Desc = "Wet through, from the rain or the water."}
    local v2 = {}
    local ColdBy = Soaked.ColdBy
    local v3 = {
        "The cold gets in "
            .. ("x"
                .. (((string.format("%.2f", if type(ColdBy) ~= "number" then 2 else ColdBy)):gsub("0+$", "")):gsub("%.$", "")))
                .. " as fast",
        false,
    }
    local Stamina = Soaked.Stamina
    local v4 = {
        "Stamina comes back "
            .. "x"
                .. (((string.format("%.2f", if type(Stamina) ~= "number" then 0.85 else Stamina)):gsub("0+$", "")):gsub("%.$", "")),
        false,
    }
    v2[1] = {"Fire can't catch you (and it puts you out)", true}
    v2[2] = v3
    v2[3] = v4
    v1.Effects = v2
    local Last = Soaked.Last
    v1.Note = "It dries "
        .. (string.format("%.1f", if type(Last) ~= "number" then 20 else Last)):gsub("%.0$", "")
            .. " s after you're out of the rain."

    return v1
end

function u26.Chilled(a1) -- Line: 168; upvalues: u10 (ref), pct (val)
    local Chilled = u10 and u10.Pages and u10.Pages.Chilled or {}
    local v1 = math.max(1, a1)
    local Walk = Chilled.Walk
    local v2 = if type(Walk) ~= "number" then 0.07 else Walk
    local Jump = Chilled.Jump
    local v3 = if type(Jump) ~= "number" then 0.1 else Jump
    local Stamina = Chilled.Stamina
    local v4 = if type(Stamina) ~= "number" then 0.08 else Stamina
    local v5 = {
        Desc = "The cold is getting into you. It builds out in the snow and thaws by a fire or indoors. Five stacks freeze you.",
        Note = "Warm clothes, hot food and drink keep it off.",
    }
    local v6 = {}
    local v7 = {
        string.format("Walk -%s, jump -%s a stack (now -%s / -%s)", string.format("%d%%", (math.floor(v2 * 100 + 0.5))), string.format("%d%%", (math.floor(v3 * 100 + 0.5))), string.format("%d%%", (math.floor((math.min(0.8, v2 * v1)) * 100 + 0.5))), pct((math.min(0.8, v3 * v1)))),
        false,
    }
    local v8 = {
        string.format("Stamina back -%s a stack (now -%s)", string.format("%d%%", (math.floor(v4 * 100 + 0.5))), pct((math.min(0.7, v4 * v1)))),
        false,
    }
    v6[1] = v7
    v6[2] = v8
    v5.Effects = v6

    return v5
end

function u26.Frozen() -- Line: 181; upvalues: u10 (ref)
    local Frozen = u10 and u10.Pages and u10.Pages.Frozen or {}
    local v1 = {Desc = "Frozen solid. You can't move or turn."}
    local v2 = {}
    local Taken = Frozen.Taken
    local v3 = {
        "The next hit deals +"
            .. string.format("%d%%", (math.floor((if type(Taken) ~= "number" then 0.3 else Taken) * 100 + 0.5)))
                .. " and shatters the ice",
        false,
    }
    local format_2 = string.format
    local After = Frozen.After
    local v4 = {
        format_2("You thaw with %d Chilled stacks", if type(After) ~= "number" then 2 else After),
        false,
    }
    v2[1] = v3
    v2[2] = v4
    v1.Effects = v2

    return v1
end

function u26.Burning() -- Line: 191
    return {
        Note = "Getting soaked puts it out.",
        Effects = {
            {
                string.format("Lose about %s health a second (more in a bigger fire)", ((string.format("%.1f", 7.5)):gsub("%.0$", ""))),
                false,
            },
        },
    }
end

function u26.Adrenaline() -- Line: 199; upvalues: u10 (ref)
    local Adrenaline = u10 and u10.Pages and u10.Pages.Adrenaline or {}
    local v1 = {}
    local Below = Adrenaline.Below
    local v2 = string.format("%d%%", (math.floor((if type(Below) ~= "number" then 0.25 else Below) * 100 + 0.5)))
    local Cooldown = Adrenaline.Cooldown
    v1.Desc = "You're almost dead and running on adrenaline. (Under "
        .. v2
            .. " health, once every "
                .. (string.format("%.1f", if type(Cooldown) ~= "number" then 45 else Cooldown)):gsub("%.0$", "")
                    .. " s.)"
    local v3 = {}
    local Walk = Adrenaline.Walk
    local v4 = {
        "Walk "
            .. "x"
                .. (((string.format("%.2f", if type(Walk) ~= "number" then 1.15 else Walk)):gsub("0+$", "")):gsub("%.$", "")),
        true,
    }
    local Taken = Adrenaline.Taken
    v2 = {
        "-"
            .. string.format("%d%%", (math.floor((if type(Taken) ~= "number" then 0.15 else Taken) * 100 + 0.5)))
                .. " damage taken",
        true,
    }
    v3[1] = v4
    v3[2] = v2
    v3[3] = {"Sprinting costs no stamina", true}
    v1.Effects = v3

    return v1
end

function u26.WellFed() -- Line: 210; upvalues: u10 (ref)
    local WellFed = u10 and u10.Pages and u10.Pages.WellFed or {}
    local v1 = {Desc = "A good meal in you."}
    local v2 = {}
    local Stamina = WellFed.Stamina
    local v3 = {
        "Stamina comes back "
            .. "x"
                .. (((string.format("%.2f", if type(Stamina) ~= "number" then 1.25 else Stamina)):gsub("0+$", "")):gsub("%.$", "")),
        true,
    }
    local Hunger = WellFed.Hunger
    local v4 = {
        "Hunger drains "
            .. "x"
                .. (((string.format("%.2f", if type(Hunger) ~= "number" then 0.5 else Hunger)):gsub("0+$", "")):gsub("%.$", "")),
        true,
    }
    v2[1] = v3
    v2[2] = v4
    v1.Effects = v2

    return v1
end

function u26.Wired() -- Line: 217; upvalues: u10 (ref)
    local Wired = u10 and u10.Pages and u10.Pages.Wired or {}
    local v1 = {Desc = "Caffeine from tea or coffee."}
    local v2 = {}
    local Charge = Wired.Charge
    local v3 = {
        "Cursed energy charges "
            .. "x"
                .. (((string.format("%.2f", if type(Charge) ~= "number" then 1.3 else Charge)):gsub("0+$", "")):gsub("%.$", "")),
        true,
    }
    local Stamina = Wired.Stamina
    local v4 = {
        "Stamina comes back "
            .. "x"
                .. (((string.format("%.2f", if type(Stamina) ~= "number" then 1.1 else Stamina)):gsub("0+$", "")):gsub("%.$", "")),
        true,
    }
    v2[1] = v3
    v2[2] = v4
    v1.Effects = v2

    return v1
end

function u26.Bathing() -- Line: 224; upvalues: u10 (ref)
    local Bathing = u10 and u10.Pages and u10.Pages.Bathing or {}
    local v1 = {Desc = "Standing in a bathhouse's hot water. Stay still and you'll sink in for a proper soak."}
    local v2 = {}
    local Heal = Bathing.Heal
    local v3 = {
        "Heals "
            .. string.format("%d%%", (math.floor((if type(Heal) ~= "number" then 0.01 else Heal) * 100 + 0.5)))
                .. " of your health a second (out of a fight)",
        true,
    }
    local Wade = Bathing.Wade
    local v4 = {
        "You wade slower: "
            .. "x"
                .. (((string.format("%.2f", if type(Wade) ~= "number" then 0.6 else Wade)):gsub("0+$", "")):gsub("%.$", "")),
        false,
    }
    v2[1] = v3
    v2[2] = {"The cold leaves you", true}
    v2[3] = v4
    v1.Effects = v2

    return v1
end

function u26.Refreshed() -- Line: 235; upvalues: u10 (ref)
    local Refreshed = u10 and u10.Pages and u10.Pages.Refreshed or {}
    local v1 = {Desc = "A long soak in a bathhouse's hot water."}
    local v2 = {}
    local Dealt = Refreshed.Dealt
    local v3 = {
        "+"
            .. string.format("%d%%", (math.floor((if type(Dealt) ~= "number" then 0.06 else Dealt) * 100 + 0.5)))
                .. " to your physical hits",
        true,
    }
    local Stamina = Refreshed.Stamina
    local v4 = {
        "Stamina comes back "
            .. "x"
                .. (((string.format("%.2f", if type(Stamina) ~= "number" then 1.15 else Stamina)):gsub("0+$", "")):gsub("%.$", "")),
        true,
    }
    local Sprint = Refreshed.Sprint
    local v5 = {
        "Sprinting drains stamina "
            .. "x"
                .. (((string.format("%.2f", if type(Sprint) ~= "number" then 0.9 else Sprint)):gsub("0+$", "")):gsub("%.$", "")),
        true,
    }
    v2[1] = v3
    v2[2] = v4
    v2[3] = v5
    v1.Effects = v2

    return v1
end

function u26.BurntOut() -- Line: 246
    return {
        Desc = "Your Domain Expansion burnt out your technique.",
        Effects = {{"Your technique's moves won't work until it recovers", false}},
    }
end

function u26.DoubleExp() -- Line: 249
    return {
        Note = "The clock stops while you're offline.",
        Effects = {{"Twice the Curse EXP and grade EXP", true}},
    }
end

function u26.DoubleYen() -- Line: 256
    return {
        Note = "The clock stops while you're offline.",
        Effects = {{"Twice the yen from anything that pays you", true}},
    }
end

function u26.BrokenArm(a1) -- Line: 263
    return {
        Note = "A few seconds' soak in a bathhouse mends broken bones, and so does finishing a job or respawning.",
        Desc = if not (a1 >= 2) then "One of your arms is broken." else "Both your arms are broken.",
        Effects = if not (a1 >= 2) then
            {{"Any move that needs that arm won't come out", false}}
        else
            {{"You can't attack or block", false}, {"No move that uses your arms will come out", false}},
    }
end

function u26.BrokenLeg(a1) -- Line: 270; upvalues: cfg (val)
    local v1 = cfg("Limbs", "OneLeg", "Walk")
    local v2 = if type(v1) ~= "number" then 0.55 else v1
    local v3 = cfg("Limbs", "NoLegs", "Walk")
    v1 = if type(v3) ~= "number" then 0.22 else v3

    return {
        Note = "A few seconds' soak in a bathhouse mends broken bones, and so does finishing a job or respawning.",
        Desc = if not (a1 >= 2) then "One of your legs is broken." else "Both your legs are broken.",
        Effects = if not (a1 >= 2) then
            {
                {
                    "You walk at "
                        .. ("x" .. (((string.format("%.2f", v2)):gsub("0+$", "")):gsub("%.$", "")))
                            .. " speed and can't sprint",
                    false,
                },
            }
        else
            {
                {
                    "You crawl at "
                        .. ("x" .. (((string.format("%.2f", v1)):gsub("0+$", "")):gsub("%.$", "")))
                            .. " speed and can't jump",
                    false,
                },
            },
    }
end

function u26.Maimed() -- Line: 279; upvalues: cfg (val)
    local v1 = cfg("Limbs", "OneLeg", "Walk")
    local v2 = if type(v1) ~= "number" then 0.55 else v1
    local v3 = cfg("Limbs", "NoLegs", "Walk")
    v1 = if type(v3) ~= "number" then 0.22 else v3

    return {
        Desc = "One of your legs is broken or gone.",
        Note = "A soak at a bathhouse sets a broken leg. RCT mends it or grows it back.",
        Effects = {
            {
                string.format("One leg: walk %s, no sprinting. Both: crawl at %s, no jumping", "x" .. (((string.format("%.2f", v2)):gsub("0+$", "")):gsub("%.$", "")), "x" .. (((string.format("%.2f", v1)):gsub("0+$", "")):gsub("%.$", ""))),
                false,
            },
        },
    }
end

function u26.Disturbed() -- Line: 288; upvalues: u10 (ref)
    local Disturbed = u10 and u10.Pages and u10.Pages.Disturbed or {}
    local v1 = {
        Desc = "You've killed more than one person in a short time and it's getting to you.",
        Note = "It passes by itself. Keep killing people and it gets worse.",
    }
    local v2 = {}
    local Stamina = Disturbed.Stamina
    local v3 = {
        "Stamina comes back "
            .. "x"
                .. (((string.format("%.2f", if type(Stamina) ~= "number" then 0.93 else Stamina)):gsub("0+$", "")):gsub("%.$", "")),
        false,
    }
    local Charge = Disturbed.Charge
    local v4 = {
        "Cursed energy charges "
            .. "x"
                .. (((string.format("%.2f", if type(Charge) ~= "number" then 0.92 else Charge)):gsub("0+$", "")):gsub("%.$", "")),
        false,
    }
    v2[1] = v3
    v2[2] = v4
    v1.Effects = v2

    return v1
end

function u26.Unhinged() -- Line: 296; upvalues: u10 (ref)
    local Unhinged = u10 and u10.Pages and u10.Pages.Unhinged or {}
    local v1 = {
        Desc = "You keep killing people and part of you likes it.",
        Note = "Leave people alone for a few minutes and it wears off.",
    }
    local v2 = {}
    local Dealt = Unhinged.Dealt
    local v3 = {
        "Your hits deal +"
            .. string.format("%d%%", (math.floor((if type(Dealt) ~= "number" then 0.04 else Dealt) * 100 + 0.5))),
        true,
    }
    local Taken = Unhinged.Taken
    local v4 = {
        "+"
            .. string.format("%d%%", (math.floor((if type(Taken) ~= "number" then 0.04 else Taken) * 100 + 0.5)))
                .. " damage taken",
        false,
    }
    local Stamina = Unhinged.Stamina
    local v5 = {
        "Stamina comes back "
            .. "x"
                .. (((string.format("%.2f", if type(Stamina) ~= "number" then 0.95 else Stamina)):gsub("0+$", "")):gsub("%.$", "")),
        false,
    }
    v2[1] = v3
    v2[2] = v4
    v2[3] = v5
    v1.Effects = v2

    return v1
end

function u26.Bloodlust() -- Line: 304; upvalues: u10 (ref)
    local Bloodlust = u10 and u10.Pages and u10.Pages.Bloodlust or {}
    local v1 = {
        Desc = "All you can think about is the next one.",
        Note = "Leave people alone for a few minutes and it wears off.",
    }
    local v2 = {}
    local Dealt = Bloodlust.Dealt
    local v3 = {
        "Your hits deal +"
            .. string.format("%d%%", (math.floor((if type(Dealt) ~= "number" then 0.08 else Dealt) * 100 + 0.5))),
        true,
    }
    local Taken = Bloodlust.Taken
    local v4 = {
        "+"
            .. string.format("%d%%", (math.floor((if type(Taken) ~= "number" then 0.06 else Taken) * 100 + 0.5)))
                .. " damage taken",
        false,
    }
    local Heal = Bloodlust.Heal
    local v5 = {
        "Healing lands at "
            .. string.format("%d%%", (math.floor((if type(Heal) ~= "number" then 0.85 else Heal) * 100 + 0.5))),
        false,
    }
    v2[1] = v3
    v2[2] = v4
    v2[3] = v5
    v2[4] = {"Crouching doesn't hide you from anyone", false}
    v1.Effects = v2

    return v1
end

function u26.Held() -- Line: 312
    return {
        Desc = "A technique's got hold of you (Lapse Blue's pull, a bite, a pin...).",
        Effects = {{"You can't act until it lets go", false}},
    }
end

local u56 = {}

function u56.knocked() -- Line: 319
    return {Desc = "You're down and can't fight.", Effects = {{"An enemy can grip or finish you", false}}}
end

function u56.gripped() -- Line: 322
    return {Effects = {{"You can't act until they let go", false}}}
end

function u56.stun() -- Line: 325
    return {Effects = {{"You can't attack or block for a moment", false}}}
end

function u56.bleeding(a1) -- Line: 328; upvalues: cfg (val)
    local v1 = cfg("Bleed", "PerStack")
    local v2 = if type(v1) ~= "number" then 0.4 else v1
    local v3 = cfg("Bleed", "Tick")
    local v4 = v2 / (if type(v3) ~= "number" then 0.5 else v3)
    v1 = cfg("Bleed", "Most")
    v2 = if type(v1) ~= "number" then 5 else v1
    v1 = {Note = "A bandage or first aid kit stops it."}
    local v5 = cfg("Bleed", "Last")
    v5 = string.format("%.1f", if type(v5) ~= "number" then 4 else v5)
    v1.Desc = "Open wounds from a blade or a bite. Each new cut adds a wound and "
        .. v5:gsub("%.0$", "") .. " s more."
    v1.Effects = {
        {
            string.format("Lose %s health a second a wound (up to %d)", (string.format("%.1f", v4)):gsub("%.0$", ""), v2),
            false,
        },
        {string.format("At %d wounds you're Weakened too", v2), false},
    }

    return v1
end

function u56.redscale() -- Line: 340
    return {
        Desc = "Flowing Red Scale is on, pumping your blood hard.",
        Effects = {
            {"Your stats are raised while it lasts", true},
            {"It burns blood, and ends if you run dry", false},
        },
    }
end

function u56.guardbreak() -- Line: 346; upvalues: u10 (ref)
    local Taken = (u10 and u10.Pages and u10.Pages.Exposed or {}).Taken
    return {
        Desc = "Your guard was broken.",
        Effects = {
            {"You can't block until it's back", false},
            {
                "+"
                    .. (string.format("%d%%", (math.floor((if type(Taken) ~= "number" then 0.2 else Taken) * 100 + 0.5))))
                        .. " damage taken (Exposed)",
                false,
            },
        },
    }
end

function u56.starving() -- Line: 350; upvalues: cfg (val)
    local v1 = cfg("Survival", "StarveDamage")
    local v2 = if type(v1) ~= "number" then 3 else v1
    v1 = cfg("Survival", "StarveInterval")
    local v3 = if type(v1) ~= "number" then 4 else v1
    v1 = {Desc = "Your hunger has run out."}
    local v4 = {}
    local v5 = {
        string.format("Lose %s health every %s s until you eat", (string.format("%.1f", v2)):gsub("%.0$", ""), ((string.format("%.1f", v3)):gsub("%.0$", ""))),
        false,
    }
    local v6 = cfg("Survival", "StarveFloor")
    local v7 = {
        "It never takes you under "
            .. string.format("%d%%", (math.floor((if type(v6) ~= "number" then 0.3 else v6) * 100 + 0.5)))
                .. " health, and stops in a fight",
        true,
    }
    v4[1] = v5
    v4[2] = v7
    v1.Effects = v4

    return v1
end

function u56.winded() -- Line: 354; upvalues: cfg (val)
    local v1 = {}
    local v2 = {}
    local v3 = cfg("Survival", "RecoverAt")
    v2[1] = {
        "No sprinting until it's back to "
            .. string.format("%d%%", (math.floor((if type(v3) ~= "number" then 0.3 else v3) * 100 + 0.5))),
        false,
    }
    v1.Effects = v2

    return v1
end

function u56.combat() -- Line: 360
    return {
        Effects = {
            {"You can't change servers", false},
            {"Your health only comes back on its own out of a fight", false},
        },
    }
end

function u56.sensing() -- Line: 363
    return {Desc = "Sensing (J): residue, curses and other people's cursed energy show around you."}
end

function u56.hungry() -- Line: 366
    return {Desc = "Your hunger is low."}
end

function u56.protected() -- Line: 369; upvalues: cfg (val)
    local v1 = {Effects = {{"Nothing can hurt you", true}}}
    local v2 = cfg("SpawnProtection", "Grace")
    v2 = string.format("%.1f", if type(v2) ~= "number" then 5 else v2)
    v1.Note = "It ends " .. v2:gsub("%.0$", "") .. " s after you first move."

    return v1
end

function u56.veil() -- Line: 376; upvalues: cfg (val)
    local v1 = {Desc = "You're inside your own veil."}
    local v2 = {}
    local v3 = cfg("Veil", "Buff")
    v3 = string.format("%.2f", if type(v3) ~= "number" then 1.1 else v3)
    v3 = v3:gsub("0+$", "")
    v3 = v3:gsub("%.$", "")
    v2[1] = {"Your hits deal " .. "x" .. v3, true}
    v1.Effects = v2

    return v1
end

function u56.simpledomain() -- Line: 379
    return {
        Desc = "Your simple domain is up around your feet.",
        Effects = {{"A domain's sure-hit can't reach you while it holds", true}},
    }
end

function u56.infinity() -- Line: 382
    return {
        Effects = {{"Hits land about a third lighter", true}, {"It costs cursed energy while it holds", false}},
    }
end

function u56.vows() -- Line: 385
    return {Desc = "Your active binding vows: what you gave up and what you got for it."}
end

function u56.vowsforever() -- Line: 388
    return {Desc = "Binding vows sworn forever."}
end

function u56.pacts() -- Line: 391
    return {Desc = "Pacts you've made with other people. Break one and you get hit with the recoil."}
end

function u56.vowbroken() -- Line: 394
    return {Desc = "You broke a binding vow, and you're stuck with the recoil."}
end

function v1.For(a1, a2) -- Line: 399; upvalues: u10 (ref), u26 (val), u56 (val); types: a1: string, a2: number?
    local v1 = a2 or 1
    local v2 = string.match(a1, "^st_(.+)$")

    if not v2 then
        v2 = u56[a1]

        if v2 then
            local success_2, err_2 = pcall(v2, v1)

            if success_2 then
                return err_2
            end

            return nil
        end

        return nil
    end

    local v3 = u10 and u10.Pages and u10.Pages[v2] or {}

    if type(v3.Desc) == "string" then
        local v4 = {}

        if type(v3.Effects) == "table" then
            local v5 = nil
            local v6 = nil

            for i, j in v3.Effects, v5, v6 do
                table.insert(
                    v4,
                    {tostring(j), v3.Kind == "good"}
                )
            end
        end

        return {Desc = v3.Desc, Effects = v4}
    end

    v3 = u26[v2]

    if not v3 then
        return nil
    end

    local success, err = pcall(v3, v1)

    if success then
        return err
    end

    return nil
end

function v1.Good(a1) -- Line: 429; upvalues: u10 (ref); types: a1: string
    local v1 = string.match(a1, "^st_(.+)$")

    if v1 then
        return (u10 and u10.Pages and u10.Pages[v1] or {}).Kind == "good"
    end

    local v2 = true

    if a1 ~= "redscale" then
        v2 = true

        if a1 ~= "protected" then
            v2 = true

            if a1 ~= "veil" then
                v2 = true

                if a1 ~= "simpledomain" then
                    v2 = true

                    if a1 ~= "infinity" then
                        v2 = true

                        if a1 ~= "vows" then
                            v2 = true

                            if a1 ~= "vowsforever" then
                                v2 = true

                                if a1 ~= "pacts" then
                                    v2 = a1 == "sensing"
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    return v2
end

v1.BOOK = u26
v1.HUD = u56

return v1