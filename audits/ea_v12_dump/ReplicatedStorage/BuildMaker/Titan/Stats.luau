-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.Stats
-- Decompile time: 11.88 ms

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require((ReplicatedStorage:WaitForChild("Titan")):WaitForChild("Config"))
local Sorcerer = Config.Sorcerer
local Effects = Sorcerer.Effects
local u22 = {}

function u22.GradeIndex(a1) -- Line: 24; upvalues: Sorcerer (val)
    if type(a1) == "string" then
        local v1 = table.find(Sorcerer.Grades, a1)

        if v1 then
            return v1
        end
    end

    return 1
end

function u22.Cap(a1) -- Line: 35; upvalues: Sorcerer (val), u22 (val)
    return Sorcerer.CapPerGrade * u22.GradeIndex(a1)
end

function u22.GradeForLevel(a1) -- Line: 40; upvalues: Sorcerer (val); types: a1: number
    local v1 = 1

    for i, j in Sorcerer.GradeAt do
        if j <= a1 then
            v1 = i + 1
        end
    end

    return Sorcerer.Grades[math.min(v1, #Sorcerer.Grades)]
end

function u22.PlayerOf(a1) -- Line: 51; upvalues: Players (val); types: a1: userdata?
    if a1 and a1:IsA("Model") then
        return Players:GetPlayerFromCharacter(a1)
    end

    return nil
end

function u22.Base(a1, a2) -- Line: 58; types: a1: userdata?, a2: string
    if a1 then
        return tonumber((a1:GetAttribute(a2))) or 0
    end

    return 0
end

function u22.Bonus(a1, a2) -- Line: 62; types: a1: userdata?, a2: string
    if a1 then
        return tonumber((a1:GetAttribute(a2 .. "Bonus"))) or 0
    end

    return 0
end

function u22.Effective(a1, a2) -- Line: 67; upvalues: u22 (val); types: a1: userdata?, a2: string
    return (math.max(0, (u22.Base(a1, a2)) + (u22.Bonus(a1, a2))))
end

function u22.Tier(a1) -- Line: 73; upvalues: Sorcerer (val); types: a1: number
    if Sorcerer.TierAt[2] <= a1 then
        return 3
    end

    if Sorcerer.TierAt[1] <= a1 then
        return 2
    end

    return 1
end

function u22.TierOf(a1) -- Line: 82; upvalues: u22 (val); types: a1: userdata?
    local v1 = 1
    local v2 = if typeof(a1) == "Instance" then
        if not a1:IsA("Player") then u22.PlayerOf(a1) else a1
    else
        nil

    if v2 then
        v1 = math.clamp((tonumber((v2:GetAttribute("OutputControl"))) or 100) / 100, 0, 1)
    end

    return u22.Tier(u22.Effective(a1, "Output") * v1)
end

function u22.TechniqueScale(a1) -- Line: 95; upvalues: u22 (val), Sorcerer (val); types: a1: number
    local v1 = u22.Tier(a1)
    local v2 = math.clamp((a1 - (if v1 ~= 1 then if v1 ~= 2 then Sorcerer.TierAt[2] else Sorcerer.TierAt[1] else 0)) / 100, 0, 1.5)

    return Sorcerer.TierScale[v1] * (1 + Sorcerer.TierGrowth * v2)
end

function u22.ScaleOf(a1) -- Line: 102; upvalues: u22 (val); types: a1: userdata?
    return u22.TechniqueScale(u22.Effective(a1, "Output"))
end

function u22.Outgoing(a1, a2) -- Line: 107; upvalues: Effects (val), u22 (val); types: a1: userdata?, a2: boolean?
    if not a1 then
        return 1
    end

    if a2 then
        return 1 + Effects.Output * u22.Effective(a1, "Output")
    end

    return 1 + Effects.Strength * u22.Effective(a1, "Strength")
end

function u22.Incoming(a1) -- Line: 118; upvalues: Effects (val), u22 (val); types: a1: userdata?
    return 1 / (1 + Effects.Defense.Resist * u22.Effective(a1, "Defense"))
end

function u22.HealthWith(a1, a2) -- Line: 123; upvalues: Effects (val); types: a1: number, a2: number
    return (math.floor(a1 * (1 + Effects.Defense.Health * (math.max(0, a2))) + 0.5))
end

function u22.MaxHealth(a1) -- Line: 129; upvalues: Sorcerer (val), u22 (val); types: a1: userdata?
    local Health = Sorcerer.Health
    local GradeIndex = u22.GradeIndex
    local v1 = Health[GradeIndex(a1 and a1:GetAttribute("Grade"))] or Sorcerer.Health[1]
    local v2 = a1 and tonumber((a1:GetAttribute("HealthScale"))) or 1
    local v3 = a1 and tonumber((a1:GetAttribute("VowHealthScale"))) or 1
    v2 = v2 * v3
    v3 = a1 and tonumber((a1:GetAttribute("KeyHealthScale"))) or 1
    v2 = v2 * v3

    return (math.floor((u22.HealthWith(v1, (u22.Effective(a1, "Defense")))) * v2 + 0.5))
end

function u22.SprintBonus(a1) -- Line: 139; upvalues: Effects (val), u22 (val); types: a1: userdata?
    return Effects.Agility.Sprint * u22.Effective(a1, "Agility")
end

function u22.DashCooldown(a1, a2) -- Line: 144; upvalues: Effects (val), u22 (val); types: a1: number, a2: userdata?
    local v1 = a2 and tonumber((a2:GetAttribute("DashCooldownScale"))) or 1
    local v2 = a1
        * math.max(Effects.Agility.DashLeast, 1 - Effects.Agility.Dash * (u22.Effective(a2, "Agility")))
        * v1
    local v3 = a2 and tonumber((a2:GetAttribute("TreeDash"))) or 0

    return v2 * (1 - math.min(v3, 0.6))
end

function u22.MaxStamina(a1) -- Line: 150; upvalues: Config (val), Effects (val), u22 (val); types: a1: userdata?
    return (math.floor(Config.Survival.MaxStamina * (1 + (Effects.Agility.Stamina or 0) * u22.Effective(a1, "Agility")) * (a1 and tonumber((a1:GetAttribute("StaminaScale"))) or 1) + 0.5))
end

function u22.SprintDrainScale(a1, a2)
    -- Line: 156
    -- upvalues: Config (val), Sorcerer (val), u22 (val)
    -- types: a1: userdata?, a2: boolean
    if a2 then
        return 1
    end

    local Survival = Config.Survival
    local OutOfCombatAgility = Survival.OutOfCombatAgility
        or Sorcerer.CapPerGrade * #Sorcerer.Grades
    local v1 = math.clamp((u22.Effective(a1, "Agility")) / math.max(1, OutOfCombatAgility), 0, 1)

    return (Survival.OutOfCombatDrain or 1) * (1 - v1)
end

local u42 = nil

local function flowModule() -- Line: 168; upvalues: u42 (ref)
    if u42 == nil then
        u42 = require(script.Parent:WaitForChild("Flow"))
    end

    return u42
end

function u22.MaxEnergy(a1)
    -- Line: 176
    -- upvalues: u22 (val), Sorcerer (val), Config (val), Effects (val), u42 (ref)
    -- types: a1: userdata?
    local v1 = math.floor(Config.CursedEnergy.Max + Effects.Reserves.Energy * (math.max(0, (u22.Effective(a1, "Reserves")) - Sorcerer.Start)) + 0.5)
    local v2 = a1 and tonumber((a1:GetAttribute("EnergyScale")))

    if v2 then
        v1 = math.max(1, (math.floor(v1 * v2 + 0.5)))
    end

    if u42 == nil then
        u42 = require(script.Parent:WaitForChild("Flow"))
    end

    v2 = u42.MaxScale(a1)
    local v3 = a1 and tonumber((a1:GetAttribute("VowEnergyScale"))) or 1
    v2 = v2 * v3

    if v2 ~= 1 then
        return (math.max(1, (math.floor(v1 * v2 + 0.5))))
    end

    return v1
end

function u22.SenseScale(a1) -- Line: 192; upvalues: Effects (val), u22 (val); types: a1: userdata?
    return 1 + Effects.Reserves.Sense * u22.Effective(a1, "Reserves")
end

local u46 = nil

local function specialsModule() -- Line: 199; upvalues: u46 (ref), ReplicatedStorage (val)
    if u46 == nil then
        local Specials = (ReplicatedStorage:WaitForChild("Titan")):FindFirstChild("Specials")
        local v1 = false
        local v2 = nil

        if Specials then
            local success, err = pcall(require, Specials)
            v1 = success
            v2 = err
        end

        u46 = if not v1 then false else if type(v2) ~= "table" then false else v2
    end

    return u46 or nil
end

function u22.BarrierReach(a1) -- Line: 210; upvalues: u46 (ref), ReplicatedStorage (val)
    local Player = a1

    if type(a1) == "table" then
        Player = a1.Player
    end

    if typeof(Player) ~= "Instance" then
        return 1
    end

    if u46 == nil then
        local Specials = (ReplicatedStorage:WaitForChild("Titan")):FindFirstChild("Specials")
        local v1 = false
        local v2 = nil

        if Specials then
            local success, err = pcall(require, Specials)
            v1 = success
            v2 = err
        end

        u46 = if not v1 then false else if type(v2) ~= "table" then false else v2
    end

    local v3 = u46 or nil

    return 1 + (v3 and tonumber((v3.Value(Player, "CurtainCall", "Range", 0))) or 0)
end

function u22.VeilRadius(a1) -- Line: 223; upvalues: Config (val), Effects (val), u22 (val); types: a1: userdata?
    return (math.min(Config.Veil.Most, Config.Veil.Base + Effects.Barrier.Veil * (u22.Effective(a1, "Barrier"))))
        * u22.BarrierReach(a1)
end

function u22.ExpGain(a1) -- Line: 229; upvalues: Effects (val), u22 (val); types: a1: userdata?
    return 1 + Effects.Intelligence * u22.Effective(a1, "Intelligence")
end

function u22.GradeExpGain(a1) -- Line: 233; upvalues: Effects (val), u22 (val); types: a1: userdata?
    return 1 + (Effects.IntelligenceGradeExp or 0) * u22.Effective(a1, "Intelligence")
end

function u22.SenseReach(a1) -- Line: 237; upvalues: Effects (val), u22 (val), u42 (ref); types: a1: userdata?
    local v1 = 1 + (Effects.IntelligenceSense or 0) * u22.Effective(a1, "Intelligence")

    if u42 == nil then
        u42 = require(script.Parent:WaitForChild("Flow"))
    end

    return v1 * u42.SenseScale(a1)
end

function u22.ExpToNext(a1) -- Line: 243; upvalues: Sorcerer (val); types: a1: number
    if Sorcerer.MaxLevel <= a1 then
        return 0
    end

    local Early = Sorcerer.Exp.Early

    if Early and a1 < (Early.Until or 0) then
        return (math.floor(Sorcerer.Exp.Base * a1 ^ Sorcerer.Exp.Power * ((Early.Least or 1) + (1 - (Early.Least or 1)) * (math.clamp((a1 - 1) / math.max(1, (Early.Until or 1) - 1), 0, 1)))))
    end

    return (math.floor(Sorcerer.Exp.Base * a1 ^ Sorcerer.Exp.Power))
end

return u22