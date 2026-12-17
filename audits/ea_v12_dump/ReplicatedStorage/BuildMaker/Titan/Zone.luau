-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.Zone
-- Decompile time: 7.98 ms

local Parent = script.Parent
local Stats = require(Parent:WaitForChild("Stats"))
local u16 = require(Parent:WaitForChild("Config")).CursedEnergy.ChargedAt or 0.1
local u17 = {
    Max = 100,
    Ready = 100,
    Gain = {
        Hit = 0.6,
        Health = 18,
        Most = 6,
        String = 0.12,
        StringGap = 1.25,
        StringMost = 1,
        Technique = 1.6,
        Air = 1.5,
        Critical = 3,
        Down = 4,
        Taken = 0.4,
        TakenHealth = 18,
        TakenMost = 6,
        Parry = 6,
        Block = 0.35,
        Dodge = 4.5,
        GuardBreak = 3,
        LowHealth = 1.4,
        LowAt = 0.3,
        PerSecond = 14,
    },
    Bleed = {Quiet = 8, Rate = 1.2, Cold = 25, ColdRate = 3.5},
    Overdrive = {Duration = 30, AfterUsed = 0, Cooldown = 30},
    KeepOnDeath = false,
    Ultimates = {
        ["Hollow Purple"] = {Kind = "Ultimate", Need = 100, Spend = 100, Quiet = 8},
        Fuga = {Kind = "Ultimate", Need = 100, Spend = 100, Quiet = 16},
        Supernova = {Kind = "Ultimate", Need = 100, Spend = 100, Quiet = 10},
        ["Unlimited Void"] = {Kind = "Domain", Need = 100, Spend = 100, Quiet = 4},
        ["Malevolent Shrine"] = {Kind = "Domain", Need = 100, Spend = 100, Quiet = 4},
        ["Time Cell Moon Palace"] = {Kind = "Domain", Need = 100, Spend = 100, Quiet = 4},
        ["Coffin of the Iron Mountain"] = {Kind = "Domain", Need = 100, Spend = 100, Quiet = 4},
        ["Authentic Mutual Love"] = {Kind = "Domain", Need = 100, Spend = 100, Quiet = 4},
        ["Maximum: Meteor"] = {Kind = "Ultimate", Need = 50, Spend = 50, Quiet = 8},
        ["World-Cutting Slash"] = {Kind = "Ultimate", Need = 50, Spend = 50, Quiet = 8},
        ["Maximum: Uzumaki"] = {Kind = "Ultimate", Need = 50, Spend = 50, Quiet = 8},
        ["Queen of Curses"] = {Kind = "Ultimate", Need = 100, Spend = 100, Quiet = 10},
        ["Pure Love"] = {Kind = "Ultimate", Need = 100, Spend = 100, Quiet = 10},
        ["Unlimited Void: 0.2 Seconds"] = {Kind = "Domain", Need = 50, Spend = 50, Quiet = 4},
        ["Chimera Shadow Garden"] = {Kind = "Domain", Need = 100, Spend = 100, Quiet = 4},
    },
    BlackFlash = {
        Low = 7.5e-05,
        High = 0.0015,
        Curve = 2,
        SparkAdd = 0.012,
        PerOutput = 0.004,
        Spark = 1.4,
        Committed = 2.5,
        Finisher = 1.75,
        Charged = 1.25,
        Cap = 0.018,
        CapPlain = 0.0075,
        SparkCap = 0.00225,
        Cooldown = 1.5,
        NpcCap = 0.0015,
        Rare = 0.6,
        Npc = {0, 0, 0, 0.00018, 0.00033, 0.00057},
    },
}
u17.Color = Color3.fromRGB(226, 44, 58)

function u17.IsUltimate(a1) -- Line: 153; upvalues: u17 (val); types: a1: string?
    local v1 = false

    if a1 ~= nil then
        v1 = u17.Ultimates[a1] ~= nil
    end

    return v1
end

function u17.Need(a1) -- Line: 157; upvalues: u17 (val); types: a1: string
    local v1 = u17.Ultimates[a1]

    if not v1 then
        return 0
    end

    local Need = v1.Need

    if not Need then
        return u17.Ready
    end

    return Need
end

function u17.Of(a1) -- Line: 163; types: a1: userdata?
    local Attribute = a1 and a1:GetAttribute("Zone")

    if type(Attribute) == "number" then
        return Attribute
    end

    return 0
end

function u17.InOverdrive(a1) -- Line: 168; types: a1: userdata?
    local Attribute = a1 and a1:GetAttribute("ZoneOverdrive")
    local v1 = false

    if type(Attribute) == "number" then
        v1 = workspace:GetServerTimeNow() < Attribute
    end

    return v1
end

u17.VoidRunFeint = true

function u17.Open(a1, a2) -- Line: 177; upvalues: u17 (val); types: a1: userdata?, a2: string
    local v1, v2

    if not u17.IsUltimate(a2) then
        return true
    end

    if a2 == "Unlimited Void" and a1 then
        v1 = tonumber((a1:GetAttribute("TreeVoidFlash"))) or 0

        if v1 > 0 then
            if u17.VoidRunFeint and type((a1:GetAttribute("DomainVersion"))) ~= "string" then
                v1 = u17.InOverdrive(a1)

                if not v1 then
                    v2 = u17.Of(a1) + 1e-06
                    v1 = u17.Need(a2) <= v2
                end

                return v1
            end

            v1 = u17.Of(a1) + 1e-06

            if u17.Need("Unlimited Void: 0.2 Seconds") <= v1 then
                return true
            end
        end
    end

    v1 = u17.InOverdrive(a1)

    if not v1 then
        v2 = u17.Of(a1) + 1e-06
        v1 = u17.Need(a2) <= v2
    end

    return v1
end

function u17.Rolls(a1) -- Line: 193
    local v1 = false

    if type(a1) == "table" then
        v1 = not (a1.Cursed and not a1.CursedEdge
            or a1.Projectile
                or a1.SureHit or a1.Bleed or a1.Burn or a1.NoBlackFlash)
    end

    return v1
end

local u60 = nil

function u17.Sparks(a1) -- Line: 203; upvalues: u60 (ref), Parent (val); types: a1: userdata
    if u60 == nil then
        local Specials = Parent:FindFirstChild("Specials")
        local success, err = pcall(function() -- Line: 206; upvalues: Specials (val)
            if Specials and Specials:IsA("ModuleScript") then
                return (require(Specials))
            end

            return nil
        end)
        u60 = if not success then false else if type(err) ~= "table" then false else err
    end

    if not u60 then
        return 1, 0
    end

    local v1 = tonumber((u60.Value(a1, "ChosenByTheSparks", "Mult", 1))) or 1

    if v1 <= 1 then
        return 1, 0
    end

    local v2 = tonumber((u60.Value(a1, "ChosenByTheSparks", "Step", 0))) or 0
    local v3 = tonumber((u60.Value(a1, "ChosenByTheSparks", "Max", 0))) or 0

    return v1, (math.clamp(v2 * (tonumber((a1:GetAttribute("SparkFlashes"))) or 0), 0, v3))
end

function u17.BlackFlashOdds(a1, a2)
    -- Line: 227
    -- upvalues: u17 (val), Stats (val), u16 (val)
    -- types: a1: userdata?, a2: table?
    local v1, v2

    if not a1 then
        return 0
    end

    local v3 = a2 or {}
    local BlackFlash = u17.BlackFlash

    if a1:GetAttribute("Energy") == "none" or a1:GetAttribute("NoBlackFlash") == true then
        return 0
    end

    local v4 = math.clamp((tonumber(v3.Zone) or u17.Of(a1)) / u17.Max, 0, 1)

    if v3.Zone == nil and u17.InOverdrive(a1) then
        v4 = 1
    end

    local v5 = BlackFlash.Low
        + (BlackFlash.High - BlackFlash.Low) * v4 ^ BlackFlash.Curve
    v4 = tonumber((a1:GetAttribute("BlackFlashChance"))) or 0

    if v4 > 0 then
        v5 = v5 + v4 * BlackFlash.SparkAdd
    end

    v5 = v5 * (1 + BlackFlash.PerOutput * Stats.Effective(a1, "Output"))

    if v4 > 0 then
        v5 = v5 * BlackFlash.Spark
    end

    v5 = v5 * (tonumber((a1:GetAttribute("ZoneFlashScale"))) or 1)

    if v3.Committed then
        v5 = v5 * BlackFlash.Committed
    elseif v3.Finisher then
        v5 = v5 * BlackFlash.Finisher
    end

    local Charged = v3.Charged

    if Charged == nil then
        v1 = tonumber((a1:GetAttribute("CursedEnergy"))) or 0
        v2 = tonumber((a1:GetAttribute("MaxCursedEnergy"))) or 100
        local v6 = false

        if v2 > 0 then
            v6 = u16 <= v1 / v2
        end

        Charged = v6
    end

    if Charged then
        v5 = v5 * BlackFlash.Charged
    end

    v1, v2 = u17.Sparks(a1)
    v5 = v5 * (v1 * (1 + v2))
    local CapPlain = not v3.Committed and not v3.Finisher and BlackFlash.CapPlain
        or BlackFlash.Cap

    return (math.clamp(v5, 0, (CapPlain + (if not (v4 > 0) then 0 else BlackFlash.SparkCap)) * v1))
        * (BlackFlash.Rare or 1)
end

function u17.NpcBlackFlashOdds(a1, a2, a3)
    -- Line: 275
    -- upvalues: u17 (val)
    -- types: a1: number?, a2: boolean?, a3: boolean?
    local BlackFlash = u17.BlackFlash
    local v1 = BlackFlash.Npc[math.clamp(math.floor((tonumber(a1)) or 1), 1, #BlackFlash.Npc)]
        or 0

    if a2 then
        v1 = v1 * BlackFlash.Committed
    elseif a3 then
        v1 = v1 * BlackFlash.Finisher
    end

    return (math.min(v1, BlackFlash.NpcCap)) * (BlackFlash.Rare or 1)
end

function u17.Percent(a1) -- Line: 287; types: a1: number
    local v1 = a1 * 100

    if v1 < 0.995 then
        return string.format("%.2f%%", v1)
    end

    if v1 < 9.95 then
        return (string.format("%.1f%%", v1))
    end

    return (string.format("%d%%", (math.floor(v1 + 0.5))))
end

return u17