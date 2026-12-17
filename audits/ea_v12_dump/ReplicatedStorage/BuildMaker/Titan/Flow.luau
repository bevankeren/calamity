-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.Flow
-- Decompile time: 15.74 ms

local Players = game:GetService("Players")
local SkillTree = require(script.Parent:WaitForChild("SkillTree"))
local Config = require(script.Parent:WaitForChild("Config"))
local Specials = require(script.Parent:WaitForChild("Specials"))
local u29 = {
    Knobs = {
        Reinforce = 0.05,
        FistBonus = 0.15,
        FistCost = 2,
        ShellShare = 0.25,
        LastReserveBelow = 0.5,
        LegsScale = 1.25,
        SpillAt = 0.98,
        SpillShare = 0.35,
        SpillRadius = 10,
        FocusCharge = 1.1,
        MeditateScale = 1.5,
        MeditateStill = 2,
        BattleGain = 2.5,
        BattleGainCursed = 1,
        SteadyRegen = 1,
        Well = 0.1,
        SiphonShare = 0.01,
        ReservoirShare = 0.25,
        ReservoirFill = 15,
        SparkHold = 0.4,
        SenseStuds = 60,
        HideAfter = 3,
        TraceLife = 2.5,
        TraceBright = 0.35,
        TracePulse = 1.2,
        HeldBackCost = 0.9,
        FinesseUnder = 50,
        HoldBackUnder = 30,
        FinishMost = 3,
        FirstSpark = 4,
        Distortion = 1.25,
        FreeFor = 3,
        Clarity = 2,
    },
}
u29.Knobs.PvP = {
    On = true,
    ShellShare = 0.12,
    ShellFreeLow = false,
    BattleGain = 1.25,
    BattleGainCursed = 0.5,
    SiphonShare = 0.005,
    FinishMost = 1.75,
    FirstSpark = 2,
    FreeFor = 1.5,
}
local Knobs = u29.Knobs

local function playerOf(a1) -- Line: 87; upvalues: Players (val)
    if typeof(a1) == "Instance" then
        if a1:IsA("Player") then
            return a1
        end

        if a1:IsA("Model") then
            return Players:GetPlayerFromCharacter(a1)
        end

        return nil
    end

    if type(a1) == "table" then
        if typeof(a1.Player) == "Instance" then
            return a1.Player
        end

        if typeof(a1.Entity) == "Instance" then
            return Players:GetPlayerFromCharacter(a1.Entity)
        end
    end

    return nil
end

u29.PlayerOf = playerOf

function u29.VsPlayer(a1, a2) -- Line: 107; upvalues: Knobs (val), playerOf (val)
    local On = Knobs.PvP.On

    if On then
        On = false

        if a1 ~= nil then
            On = false

            if a2 ~= nil then
                On = false

                if playerOf(a1) ~= nil then
                    On = playerOf(a2) ~= nil
                end
            end
        end
    end

    return On
end

local function now() -- Line: 112
    return workspace:GetServerTimeNow()
end

function u29.Has(a1, a2) -- Line: 116; upvalues: playerOf (val), SkillTree (val); types: a2: string
    local v1 = playerOf(a1)
    local v2 = false

    if v1 ~= nil then
        v2 = SkillTree.OwnedOf(v1)[a2] == true
    end

    return v2
end

function u29.Pick(a1, a2, a3) -- Line: 122; upvalues: playerOf (val), SkillTree (val); types: a2: string, a3: number
    local v1 = playerOf(a1)

    if v1 then
        return (SkillTree.Mod(v1, a2, a3))
    end

    return nil
end

function u29.Physical(a1) -- Line: 128
    local Cursed = a1.Cursed
        or a1.Bleed or a1.Burn or a1.Poison or a1.SureHit or a1.Shockwave
    return not Cursed
end

function u29.Sensing(a1) -- Line: 134; upvalues: playerOf (val)
    local v1 = playerOf(a1)
    local v2 = false

    if v1 ~= nil then
        v2 = v1:GetAttribute("SenseActive") == true
    end

    return v2
end

function u29.MaxScale(a1) -- Line: 140; upvalues: u29 (val), Knobs (val)
    if u29.Has(a1, "flw_well") then
        return 1 + Knobs.Well
    end

    return 1
end

function u29.SenseScale(a1) -- Line: 145; upvalues: u29 (val), Config (val), Knobs (val)
    if not u29.Has(a1, "flw_sense") then
        return 1
    end

    local CursedEnergy = Config.CursedEnergy and Config.CursedEnergy.SenseRadius

    return 1 + Knobs.SenseStuds / math.max(1, (tonumber(CursedEnergy)) or 120)
end

function u29.ReservoirMax(a1, a2) -- Line: 154; upvalues: u29 (val), Knobs (val); types: a2: number
    if u29.Pick(a1, "flw_well", 1) == "reservoir" then
        return (math.floor(a2 * Knobs.ReservoirShare + 0.5))
    end

    return 0
end

function u29.Cost(a1, a2)
    -- Line: 160
    -- upvalues: playerOf (val), SkillTree (val), Config (val), Knobs (val), Specials (val)
    -- types: a2: number
    local v1 = playerOf(a1)

    if v1 and not (a2 <= 0) then
        local v2
        local v3 = SkillTree.OwnedOf(v1)

        if v3.flw_zone then
            v2 = tonumber((v1:GetAttribute("FlowFreeUntil"))) or 0

            if workspace:GetServerTimeNow() < v2 then
                return 0, false
            end
        end

        if v3.flw_well and v1:GetAttribute("FlowSpark") == true then
            return 0, true
        end

        v2 = 1
        local OutputControl = Config.OutputControl
        local v4 = tonumber(OutputControl and OutputControl.CostLeast)

        if v4 then
            local v5 = math.clamp((tonumber((v1:GetAttribute("OutputControl"))) or 100) / 100, 0, 1)
            v2 = v2 * (v4 + (1 - v4) * v5)
        end

        if v3.flw_output then
            local v6 = tonumber((v1:GetAttribute("OutputControl"))) or 100

            if v6 < 100 then
                v2 = if not (v6 < Knobs.FinesseUnder) then
                    v2 * Knobs.HeldBackCost
                else
                    v2 * (Knobs.HeldBackCost * math.max(v6, 1) / Knobs.FinesseUnder)
            end
        end

        return a2 * (v2 * (1 - (tonumber((Specials.Value(v1, "SixEyes", "Cost", 0))) or 0))), false
    end

    return a2, false
end

function u29.ChargeScale(a1, a2) -- Line: 199; upvalues: u29 (val), Knobs (val); types: a2: number
    local FocusCharge = if not u29.Has(a1, "flw_focus") then 1 else Knobs.FocusCharge

    if u29.Pick(a1, "flw_focus", 1) == "meditate" and a2 < Knobs.MeditateStill then
        FocusCharge = FocusCharge * Knobs.MeditateScale
    end

    return FocusCharge
end

function u29.Steady(a1) -- Line: 208; upvalues: u29 (val)
    return u29.Pick(a1, "flw_focus", 1) == "steady"
end

function u29.LastReserve(a1) -- Line: 214; upvalues: u29 (val), playerOf (val), Knobs (val)
    local Humanoid_2, v1

    if u29.Pick(a1, "flw_reinforce", 2) ~= "lean" then
        return false
    end

    if type(a1) ~= "table" or typeof(a1.Humanoid) ~= "Instance" then
        v1 = playerOf(a1)
        Humanoid_2 = v1 and v1.Character and v1.Character:FindFirstChildOfClass("Humanoid")
            or nil
    else
        Humanoid_2 = a1.Humanoid
    end

    v1 = false

    if Humanoid_2 ~= nil then
        v1 = false

        if 0 < Humanoid_2.MaxHealth then
            v1 = Humanoid_2.Health / Humanoid_2.MaxHealth < Knobs.LastReserveBelow
        end
    end

    return v1
end

function u29.Outgoing(a1, a2, a3)
    -- Line: 230
    -- upvalues: playerOf (val), u29 (val), SkillTree (val), Knobs (val)
    -- types: a3: function?
    local v1 = playerOf(a1)

    if v1 and u29.Physical(a2) and SkillTree.OwnedOf(v1).flw_reinforce then
        local v2

        if type(a1) == "table" then
            v2 = tonumber(a1.NullifiedUntil) or 0

            if os.clock() < v2 then
                return 1
            end
        end

        v2 = 1 + Knobs.Reinforce

        if SkillTree.Mod(v1, "flw_reinforce", 1) == "fist" then
            if u29.LastReserve(a1) or a3 ~= nil and a3(v1, Knobs.FistCost) then
                v2 = v2 * (1 + Knobs.FistBonus)
            end
        end

        return v2
    end

    return 1
end

function u29.Incoming(a1, a2, a3, a4, a5, a6)
    -- Line: 247
    -- upvalues: playerOf (val), SkillTree (val), Knobs (val), u29 (val)
    -- types: a3: number, a4: function?, a5: function?
    if type(a2) == "table" and a2.Nullify then
        return a3
    end

    local v1 = playerOf(a1)

    if v1
        and not (a3 <= 0)
        and not a2.Bleed
        and not a2.Burn
        and SkillTree.Mod(v1, "flw_reinforce", 1) == "shell" then
        local v2
        local On = Knobs.PvP.On

        if On then
            On = false

            if a1 ~= nil then
                On = false

                if a6 ~= nil then
                    On = false

                    if playerOf(a1) ~= nil then
                        On = playerOf(a6) ~= nil
                    end
                end
            end
        end

        local ShellShare = if not On then Knobs.ShellShare else Knobs.PvP.ShellShare
        local v3 = a3 * ShellShare

        if not u29.LastReserve(a1) then
            v2 = math.min(v3, if not a4 then 0 else a4(v1))

            if v2 > 0.05 and a5 and a5(v1, v2) then
                return a3 - v2
            end

            return a3
        end

        if On and not Knobs.PvP.ShellFreeLow then
            v2 = math.min(v3, if not a4 then 0 else a4(v1))

            if v2 > 0.05 and a5 and a5(v1, v2) then
                return a3 - v2
            end

            return a3
        end

        return a3 - v3
    end

    return a3
end

function u29.Spares(a1) -- Line: 266; upvalues: playerOf (val), SkillTree (val), Knobs (val)
    local v1 = playerOf(a1)

    if v1 and SkillTree.OwnedOf(v1).flw_output then
        return (tonumber((v1:GetAttribute("OutputControl"))) or 100) < Knobs.HoldBackUnder
    end

    return false
end

local function healthOf(a1) -- Line: 275
    local Character
    local Humanoid_2 = nil

    if type(a1) ~= "table" then
        if typeof(a1) == "Instance" then
            Character = if not a1:IsA("Player") then a1 else a1.Character
            Humanoid_2 = Character and Character:FindFirstChildOfClass("Humanoid")
        end
    elseif typeof(a1.Humanoid) == "Instance" then
        Humanoid_2 = a1.Humanoid
    elseif typeof(a1) == "Instance" then
        Character = if not a1:IsA("Player") then a1 else a1.Character
        Humanoid_2 = Character and Character:FindFirstChildOfClass("Humanoid")
    end

    if Humanoid_2 and 0 < Humanoid_2.MaxHealth then
        return (math.clamp(Humanoid_2.Health / Humanoid_2.MaxHealth, 0, 1))
    end

    return nil
end

function u29.FlashOdds(a1, a2) -- Line: 290; upvalues: playerOf (val), SkillTree (val), Knobs (val), healthOf (val)
    local v1 = playerOf(a1)

    if v1 and SkillTree.OwnedOf(v1).flw_zone then
        local v2 = SkillTree.Mod(v1, "flw_zone", 1)
        local On = Knobs.PvP.On

        if On then
            On = false

            if v1 ~= nil then
                On = false

                if a2 ~= nil then
                    On = false

                    if playerOf(v1) ~= nil then
                        On = playerOf(a2) ~= nil
                    end
                end
            end
        end

        if v2 == "finish" then
            local v3

            if not (if a2 == nil then nil else healthOf(a2)) then
                return 1
            end

            local FinishMost = if not On then Knobs.FinishMost else Knobs.PvP.FinishMost

            return 1 + (FinishMost - 1) * (1 - v3)
        end

        if v2 == "spark" and v1:GetAttribute("FlowFirstBlow") == true then
            if On then
                return Knobs.PvP.FirstSpark
            end

            return Knobs.FirstSpark
        end

        return 1
    end

    return 1
end

function u29.Flashed(a1, a2, a3) -- Line: 310; upvalues: playerOf (val), SkillTree (val), Knobs (val)
    local v1 = playerOf(a1)

    if v1 and SkillTree.OwnedOf(v1).flw_zone then
        local Distortion = 1

        if SkillTree.Mod(v1, "flw_zone", 1) == "heavy" then
            if a2.Critical or a2.Charged then
                Distortion = Knobs.Distortion
            end
        end

        local v2 = SkillTree.Mod(v1, "flw_zone", 2)

        if v2 ~= "free" then
            if v2 == "clear" then
                v1:SetAttribute("FlowClarity", true)
            end

            return Distortion
        end

        local ServerTimeNow = workspace:GetServerTimeNow()
        local On = Knobs.PvP.On

        if On then
            On = false

            if v1 ~= nil then
                On = false

                if a3 ~= nil then
                    On = false

                    if playerOf(v1) ~= nil then
                        On = playerOf(a3) ~= nil
                    end
                end
            end
        end

        v1:SetAttribute("FlowFreeUntil", ServerTimeNow + (if not On then Knobs.FreeFor else Knobs.PvP.FreeFor))

        return Distortion
    end

    return 1
end

function u29.Landed(a1, a2, a3, a4, a5)
    -- Line: 330
    -- upvalues: playerOf (val), SkillTree (val), Knobs (val), u29 (val)
    -- types: a3: function?, a4: boolean?
    local v1 = playerOf(a1)

    if v1 and not a2.Bleed and not a2.Burn and not a2.Shockwave then
        local v2

        if v1:GetAttribute("FlowFirstBlow") == true then
            v1:SetAttribute("FlowFirstBlow", false)
        end

        local v3 = SkillTree.OwnedOf(v1)
        local On = Knobs.PvP.On

        if On then
            On = false

            if v1 ~= nil then
                On = false

                if a5 ~= nil then
                    On = false

                    if playerOf(v1) ~= nil then
                        On = playerOf(a5) ~= nil
                    end
                end
            end
        end

        if a3 and v3.flw_focus and SkillTree.Mod(v1, "flw_focus", 1) == "battle" then
            a3(v1, if not a2.Cursed then if not On then Knobs.BattleGain else Knobs.PvP.BattleGain else if not On then Knobs.BattleGainCursed else Knobs.PvP.BattleGainCursed)
        end

        if a3 and a2.M1 and v3.flw_well and SkillTree.Mod(v1, "flw_well", 1) == "siphon" then
            v2 = tonumber((v1:GetAttribute("MaxCursedEnergy"))) or 0

            if v2 > 0 then
                a3(v1, v2 * (if not On then Knobs.SiphonShare else Knobs.PvP.SiphonShare))
            end
        end

        v2 = false

        if a4 == true then
            v2 = false

            if v3.flw_reinforce == true then
                v2 = u29.Physical(a2) and SkillTree.Mod(v1, "flw_reinforce", 2) == "spill"
            end
        end

        return v2
    end

    return false
end

function u29.ParryScale(a1) -- Line: 354; upvalues: playerOf (val), SkillTree (val), Knobs (val)
    local v1 = playerOf(a1)

    if v1 and v1:GetAttribute("FlowClarity") == true then
        v1:SetAttribute("FlowClarity", nil)

        if SkillTree.Mod(v1, "flw_zone", 2) == "clear" then
            return Knobs.Clarity
        end

        return 1
    end

    return 1
end

function u29.LegsScale(a1) -- Line: 364; upvalues: u29 (val), Knobs (val)
    if u29.Pick(a1, "flw_reinforce", 1) == "legs" then
        return Knobs.LegsScale
    end

    return 1
end

function u29.Trace(a1) -- Line: 371; upvalues: u29 (val)
    return u29.Pick(a1, "flw_sense", 1) == "trace"
end

function u29.Read(a1) -- Line: 375; upvalues: u29 (val), Specials (val), playerOf (val)
    local v1 = true

    if u29.Pick(a1, "flw_sense", 1) ~= "read" then
        v1 = Specials.Has(playerOf(a1), "SixEyes")
    end

    return v1
end

return u29