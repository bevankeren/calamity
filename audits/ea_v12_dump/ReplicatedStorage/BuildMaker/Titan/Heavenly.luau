-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.Heavenly
-- Decompile time: 18.99 ms

local Players = game:GetService("Players")
local Config = require(script.Parent:WaitForChild("Config"))
local u13 = {}

local function playerOf(a1) -- Line: 32; upvalues: Players (val)
    if typeof(a1) == "Instance" then
        if a1:IsA("Player") then
            return a1
        end

        if not a1:IsA("Model") then
            return nil
        end

        local PlayerFromCharacter = Players:GetPlayerFromCharacter(a1)

        if not PlayerFromCharacter then
            if a1:GetAttribute("Energy") == "none" then
                return a1
            end

            PlayerFromCharacter = nil
        end

        return PlayerFromCharacter
    end

    if type(a1) == "table" then
        local Player = a1.Player

        if typeof(Player) == "Instance" and Player:IsA("Player") then
            return Player
        end

        local Entity = a1.Entity

        if typeof(Entity) == "Instance"
            and Entity:IsA("Model")
            and Entity:GetAttribute("Energy") == "none" then
            return Entity
        end
    end

    return nil
end

function u13.Is(a1) -- Line: 52; upvalues: playerOf (val)
    local v1 = playerOf(a1)
    local v2 = false

    if v1 ~= nil then
        v2 = v1:GetAttribute("Energy") == "none"
    end

    return v2
end

function u13.Tree(a1, a2) -- Line: 58; types: a1: userdata, a2: string
    return tonumber((a1:GetAttribute("Tree" .. a2))) or 0
end

u13.Forks = {
    Numb = 0.5,
    Regen = 3,
    Momentum = {Per = 0.03, Most = 0.09},
    Spite = {Below = 0.3, Dealt = 1.1},
    Scar = {Per = 0.015, Most = 0.06, For = 5},
    Shrug = {Every = 10, Taken = 0.75},
    Bulwark = {M1Only = true, Stun = 0.6},
    Ambush = {Again = 8, Away = -0.2},
    Execute = {Below = 0.25, Boss = 0.06},
    Blitz = {
        Reach = 24,
        Gap = 3.5,
        Cone = 0.5,
        Speed = 150,
        Agility = 300,
    },
    Pact = {Below = 0.5},
    Wind = {At = 0.1, Mend = 0.06},
    Limb = {Delay = 1.5, Regrow = 2},
    Disarm = {
        For = 5,
        Boss = 0.5,
        Chance = 0.35,
        ChancePvP = 0.25,
        Every = 20,
    },
}
u13.Forks.PvP = {
    On = true,
    Killer = 0.1,
    Spite = 1.05,
    Shrug = 0.85,
    BulwarkStun = 0.5,
    Execute = false,
    DisarmFor = 2.5,
    HeavyPosture = 55,
    Momentum = {Per = 0.02, Most = 0.06},
}

local function pvpFoe(a1) -- Line: 89; upvalues: u13 (val), Players (val)
    if u13.Forks.PvP.On and a1 ~= nil then
        if type(a1) == "table" then
            return typeof(a1.Player) == "Instance"
        end

        local v1 = false

        if typeof(a1) == "Instance" then
            v1 = a1:IsA("Player") or a1:IsA("Model") and Players:GetPlayerFromCharacter(a1) ~= nil
        end

        return v1
    end

    return false
end

u13.PvPFoe = pvpFoe
local u34 = nil

function u13.Fork(a1, a2) -- Line: 97; upvalues: playerOf (val), u34 (ref); types: a2: string
    local v1 = playerOf(a1)

    if v1 and v1:GetAttribute("Energy") == "none" then
        if u34 == nil then
            local success, err = pcall(require, (script.Parent:WaitForChild("SkillTree")))
            u34 = if not success then false else err
        end

        if v1:IsA("Model") then
            return string.find("," .. (tostring((v1:GetAttribute("TreeOwned")) or "")) .. ",", "," .. a2 .. ",", 1, true)
                ~= nil
        end

        local v2 = false

        if u34 ~= false then
            v2 = u34.OwnedOf(v1)[a2] == true
        end

        return v2
    end

    return false
end

u13.Server = {}

function u13.ToolDrawn(a1) -- Line: 113
    local Weapon = not (type(a1) ~= "table") and a1.Weapon or nil

    if Weapon and Weapon.Id and Weapon.Id ~= "Fist" and Weapon.Id ~= "Feral" then
        local Behavior = a1.Behavior
        local v1 = false

        if Behavior ~= nil then
            v1 = Behavior:GetBehavior("Weapon") ~= nil
        end

        return v1
    end

    return false
end

local u41 = setmetatable(
    {},
    {__mode = "k"}
)

local function unaware(a1, a2) -- Line: 124; upvalues: u41 (val)
    if type(a1) == "table" and not u41[a1] and a1.Hunting ~= a2 then
        local Entity = a1.Entity

        if typeof(Entity) ~= "Instance" then
            return false
        end

        if not Entity:GetAttribute("CurseGrade") and not Entity:GetAttribute("CurseUserGrade") then
            return false
        end

        return true
    end

    return false
end

local u43 = nil

local function body(a1, a2) -- Line: 137; upvalues: Config (val), u43 (ref); types: a1: userdata, a2: string
    local v1
    local Agility = Config.Heavenly.Agility

    if (type(Agility) == "table" and tonumber(Agility[a2]) or 0) == 0 then
        return 1
    end

    if u43 == nil then
        local success, err = pcall(require, (script.Parent:WaitForChild("Stats")))
        u43 = if not success then false else err
    end

    return 1 + v1 * math.max(0, u43 and tonumber((u43.Effective(a1, "Agility"))) or 0)
end

u13.Body = body

function u13.Outgoing(a1, a2, a3)
    -- Line: 153
    -- upvalues: playerOf (val), Config (val), pvpFoe (val), u13 (val), body (val), u41 (val)
    local v1 = playerOf(a1)

    if v1 and v1:GetAttribute("Energy") == "none" then
        local v2

        if a2 and a2.Cursed then
            return 1
        end

        local Heavenly = Config.Heavenly
        local v3 = tonumber((v1:GetAttribute("TreeHRKiller"))) or 0

        if v3 > 0 and pvpFoe(a3) then
            v3 = math.min(v3, u13.Forks.PvP.Killer)
        end

        local v4 = Heavenly.Physical
            * ((tonumber((v1:GetAttribute("TreeHRPhysical"))) or 0) + 1 + v3)
        local v5 = body(v1, "Blows")
        v4 = v4
            * (v5
                * (if not Config.Balance then
                    1
                else
                    if not tonumber(Config.Balance.Heavenly) then
                        1
                    else
                        Config.Balance.Heavenly))

        if u13.ToolDrawn(a1) then
            v4 = v4 * (Heavenly.Tools * ((tonumber((v1:GetAttribute("TreeHRTools"))) or 0) + 1))
        end

        if type(a3) ~= "table" or u41[a3] then
            v2 = false
        elseif a3.Hunting ~= a1 then
            local Entity = a3.Entity
            v2 = if typeof(Entity) ~= "Instance" then
                false
            else
                if Entity:GetAttribute("CurseGrade") then
                    true
                else
                    if Entity:GetAttribute("CurseUserGrade") then true else false
        else
            v2 = false
        end

        if v2 then
            u41[a3] = true
            v4 = v4
                * (Heavenly.Ambush
                    + (tonumber((v1:GetAttribute("TreeHRUnread"))) or 0) * Heavenly.AmbushTree)
        end

        return v4
    end

    return 1
end

function u13.Incoming(a1, a2) -- Line: 174; upvalues: playerOf (val), Config (val), body (val)
    local v1 = playerOf(a1)

    if v1 and v1:GetAttribute("Energy") == "none" then
        return Config.Heavenly.Taken
            * (1 - math.min(tonumber((v1:GetAttribute("TreeHRHide"))) or 0, 0.6))
            / body(v1, "Taken")
    end

    return 1
end

local Outgoing = u13.Outgoing
local Incoming = u13.Incoming

function u13.Aside(a1) -- Line: 185
    local v1 = true

    if type(a1) == "table" then
        v1 = true

        if a1.Bleed ~= true then
            v1 = true

            if a1.Burn ~= true then
                v1 = true

                if a1.Poison ~= true then
                    v1 = true

                    if a1.SureHit ~= true then
                        v1 = true

                        if a1.Shockwave ~= true then
                            v1 = true

                            if a1.GuardSpikes ~= true then
                                v1 = a1.GuardDeflected == true
                            end
                        end
                    end
                end
            end
        end
    end

    return v1
end

function u13.Outgoing(a1, a2, a3) -- Line: 191; upvalues: Outgoing (val), u13 (val), pvpFoe (val)
    local v1 = Outgoing(a1, a2, a3)
    local v2 = true

    if type(a2) == "table" then
        v2 = true

        if a2.Bleed ~= true then
            v2 = true

            if a2.Burn ~= true then
                v2 = true

                if a2.Poison ~= true then
                    v2 = true

                    if a2.SureHit ~= true then
                        v2 = true

                        if a2.Shockwave ~= true then
                            v2 = true

                            if a2.GuardSpikes ~= true then
                                v2 = a2.GuardDeflected == true
                            end
                        end
                    end
                end
            end
        end
    end

    if not v2 and not a2.Cursed and u13.Is(a1) and type(a1) == "table" then
        local Forks = u13.Forks
        local v3 = pvpFoe(a3)
        local v4 = tonumber(a1.CurrentSwing)

        if a2.M1 and v4 and v4 > 1 and u13.Fork(a1, "hr_body.momentum") then
            local Momentum = if not v3 then Forks.Momentum else Forks.PvP.Momentum
            v1 = v1 * (math.min(Momentum.Per * (v4 - 1), Momentum.Most) + 1)
        end

        local Humanoid = a1.Humanoid

        if Humanoid
            and 0 < Humanoid.MaxHealth
            and Humanoid.Health / Humanoid.MaxHealth < Forks.Spite.Below
            and u13.Fork(a1, "hr_hide.spite") then
            local Spite = if not v3 then Forks.Spite.Dealt else Forks.PvP.Spite
            v1 = v1 * Spite
        end

        return v1
    end

    return v1
end

local u54 = setmetatable(
    {},
    {__mode = "k"}
)
local u58 = setmetatable(
    {},
    {__mode = "k"}
)

function u13.Incoming(a1, a2, a3)
    -- Line: 212
    -- upvalues: Incoming (val), u13 (val), u54 (val), u58 (val), pvpFoe (val)
    local v1 = Incoming(a1, a2)
    local v2 = true

    if type(a2) == "table" then
        v2 = true

        if a2.Bleed ~= true then
            v2 = true

            if a2.Burn ~= true then
                v2 = true

                if a2.Poison ~= true then
                    v2 = true

                    if a2.SureHit ~= true then
                        v2 = true

                        if a2.Shockwave ~= true then
                            v2 = true

                            if a2.GuardSpikes ~= true then
                                v2 = a2.GuardDeflected == true
                            end
                        end
                    end
                end
            end
        end
    end

    if not v2 and type(a1) == "table" and u13.Is(a1) then
        local Forks = u13.Forks
        local v3 = os.clock()

        if u13.Fork(a1, "hr_hide.scar") then
            local v4 = u54[a1]

            if not v4 or Forks.Scar.For < v3 - v4.at then
                u54[a1] = {n = 0, at = v3}
            end

            v1 = v1
                * (1 - math.min(Forks.Scar.Per * v4.n, Forks.Scar.Most))
            v4.n = v4.n + 1
            v4.at = v3
        end

        if u13.Fork(a1, "hr_hide.shrug")
            and Forks.Shrug.Every <= v3 - (u58[a1] or (-1 / 0)) then
            u58[a1] = v3
            local Shrug = if not pvpFoe(a3) then Forks.Shrug.Taken else Forks.PvP.Shrug
            v1 = v1 * Shrug
        end

        return v1
    end

    return v1
end

function u13.Props(a1, a2, a3) -- Line: 240; upvalues: u13 (val), pvpFoe (val)
    local v1 = true

    if type(a2) == "table" then
        v1 = true

        if a2.Bleed ~= true then
            v1 = true

            if a2.Burn ~= true then
                v1 = true

                if a2.Poison ~= true then
                    v1 = true

                    if a2.SureHit ~= true then
                        v1 = true

                        if a2.Shockwave ~= true then
                            v1 = true

                            if a2.GuardSpikes ~= true then
                                v1 = a2.GuardDeflected == true
                            end
                        end
                    end
                end
            end
        end
    end

    if v1 then
        return a2
    end

    v1 = nil

    if a3 and a3 ~= a1 and not a2.Cursed and u13.Is(a3) then
        if u13.ToolDrawn(a3) and u13.Fork(a3, "hr_tools.spear") then
            v1 = v1 or table.clone(a2)
            v1.PiercesInfinity = true
            v1.Unwarded = true
        end

        if a2.Critical or a2.Charged then
            if u13.Fork(a3, "hr_body.heavy") then
                v1 = v1 or table.clone(a2)

                if a2.Critical then
                    v1.HRBreaks = true
                elseif pvpFoe(a1) then
                    v1.PostureDamage = math.max(tonumber(a2.PostureDamage) or 0, u13.Forks.PvP.HeavyPosture)
                else
                    v1.HRBreaks = true
                end
            end
        elseif a2.Finisher and u13.Fork(a3, "hr_body.heavy") then
            v1 = v1 or table.clone(a2)

            if a2.Critical then
                v1.HRBreaks = true
            elseif pvpFoe(a1) then
                v1.PostureDamage = math.max(tonumber(a2.PostureDamage) or 0, u13.Forks.PvP.HeavyPosture)
            else
                v1.HRBreaks = true
            end
        end
    end

    if a2.Projectile then
        if a2.Knockback or a2.Ragdoll or a2.Launch then
            if u13.Fork(a1, "hr_hide.root") then
                v1 = v1 or table.clone(a2)
                v1.Knockback = nil
                v1.Ragdoll = nil
                v1.Launch = nil
                v1.SuperKnock = nil
                v1.CanWallSlam = nil
                v1.RagdollOnWallSlamExit = nil
                v1.NoSuperKnock = true
                v1.NoRagdoll = true
            end
        elseif a2.SuperKnock and u13.Fork(a1, "hr_hide.root") then
            v1 = v1 or table.clone(a2)
            v1.Knockback = nil
            v1.Ragdoll = nil
            v1.Launch = nil
            v1.SuperKnock = nil
            v1.CanWallSlam = nil
            v1.RagdollOnWallSlamExit = nil
            v1.NoSuperKnock = true
            v1.NoRagdoll = true
        end
    end

    return v1 or a2
end

local bulwarkLight = nil

function u13.Unstunned(a1, a2, a3) -- Line: 268; upvalues: pvpFoe (val), u13 (val), bulwarkLight (ref)
    if pvpFoe(a3) and 0 < u13.Forks.PvP.BulwarkStun then
        return false
    end

    return bulwarkLight(a1, a2)
end

function bulwarkLight(a1, a2) -- Line: 272; upvalues: u13 (val)
    if type(a2) == "table"
        and not a2.TrueStun
        and not a2.Guardbreak
        and not a2.HRBreaks
        and not a2.Critical
        and not a2.Charged
        and not a2.Finisher
        and not a2.Knockback
        and not a2.Ragdoll
        and not a2.Launch
        and not a2.SuperKnock then
        if a2.M1 then
            return u13.Fork(a1, "hr_body.bulwark")
        end

        if not u13.Forks.Bulwark.M1Only
            and (tonumber(a2.Stun) or 0) <= u13.Forks.Bulwark.Stun then
            return u13.Fork(a1, "hr_body.bulwark")
        end

        return false
    end

    return false
end

function u13.Landed(a1, a2, a3) -- Line: 283; upvalues: u13 (val)
    local Landed = u13.Server.Landed

    if Landed and a3 and a3 ~= a1 then
        local success, err = pcall(Landed, a1, a2, a3)

        if not success then
            warn("[Heavenly] Landed", err)
        end
    end
end

function u13.Parried(a1, a2, a3) -- Line: 290; upvalues: u13 (val)
    local Parried = u13.Server.Parried

    if Parried and a2 and a2 ~= a1 then
        local success, err = pcall(Parried, a1, a2, a3)

        if not success then
            warn("[Heavenly] Parried", err)
        end
    end
end

function u13.Execute(a1, a2, a3, a4, a5) -- Line: 297; upvalues: u13 (val); types: a4: number, a5: boolean?
    local Execute = u13.Server.Execute

    if Execute and a5 and a2 and a2 ~= a1 then
        local success, err = pcall(Execute, a1, a2, a3, a4)

        if success and type(err) == "number" and err == err then
            return err
        end

        if not success then
            warn("[Heavenly] Execute", err)
        end

        return a4
    end

    return a4
end

function u13.Stun(a1, a2, a3) -- Line: 311; upvalues: u13 (val), pvpFoe (val), bulwarkLight (ref), Config (val)
    if not u13.Is(a1) then
        return 1
    end

    if a2 and pvpFoe(a3) and bulwarkLight(a1, a2) then
        return Config.Heavenly.Stun * u13.Forks.PvP.BulwarkStun
    end

    return Config.Heavenly.Stun
end

function u13.Felt(a1) -- Line: 318; upvalues: playerOf (val), Config (val)
    local v1 = playerOf(a1)

    if v1 and v1:GetAttribute("Energy") == "none" then
        return Config.Heavenly.Felt * ((tonumber((v1:GetAttribute("TreeHRUnread"))) or 0) + 1)
    end

    return 1
end

function u13.Immune(a1, a2) -- Line: 327; upvalues: Config (val), u13 (val); types: a2: string
    local v1 = false

    if Config.Heavenly.Immune[a2] == true then
        v1 = u13.Is(a1)
    end

    return v1
end

function u13.StrikeSpend(a1) -- Line: 332; upvalues: Config (val); types: a1: userdata
    return Config.Heavenly.Strike.Spend
        * (1
            - math.min((tonumber((a1:GetAttribute("TreeHRKiller"))) or 0) * Config.Heavenly.Strike.KillerSpend, 0.9))
end

function u13.Numbers(a1) -- Line: 337; upvalues: Config (val), body (val); types: a1: userdata
    local Heavenly = Config.Heavenly
    local v1 = Heavenly.Physical
        * ((tonumber((a1:GetAttribute("TreeHRPhysical"))) or 0) + 1
            + (tonumber((a1:GetAttribute("TreeHRKiller"))) or 0))
        * body(a1, "Blows")

    return {
        Blows = v1,
        Tools = v1 * Heavenly.Tools * ((tonumber((a1:GetAttribute("TreeHRTools"))) or 0) + 1),
        Health = Heavenly.Health,
        Taken = Heavenly.Taken * (1 - math.min(tonumber((a1:GetAttribute("TreeHRHide"))) or 0, 0.6))
            / body(a1, "Taken"),
        Walk = Heavenly.Walk * ((tonumber((a1:GetAttribute("TreeHRSpeed"))) or 0) + 1),
        Sprint = Heavenly.Walk * Heavenly.Sprint
            * ((tonumber((a1:GetAttribute("TreeHRSpeed"))) or 0) + 1),
        Jump = Heavenly.Jump,
        Stamina = Heavenly.Stamina,
        Carry = 1 + Heavenly.Carry,
    }
end

local Outgoing_2 = u13.Outgoing

function u13.Outgoing(a1, a2, a3) -- Line: 356; upvalues: Outgoing_2 (val), playerOf (val), u13 (val)
    local v1 = Outgoing_2(a1, a2, a3)
    local v2 = true

    if type(a2) == "table" then
        v2 = true

        if a2.Bleed ~= true then
            v2 = true

            if a2.Burn ~= true then
                v2 = true

                if a2.Poison ~= true then
                    v2 = true

                    if a2.SureHit ~= true then
                        v2 = true

                        if a2.Shockwave ~= true then
                            v2 = true

                            if a2.GuardSpikes ~= true then
                                v2 = a2.GuardDeflected == true
                            end
                        end
                    end
                end
            end
        end
    end

    if not v2 and not a2.Cursed then
        v2 = playerOf(a1)
        local v3 = v2 and tonumber((v2:GetAttribute("ToolMastery")))

        if v3 and v3 > 0 and v3 ~= 1 and u13.ToolDrawn(a1) then
            v1 = v1 * v3
        end

        return v1
    end

    return v1
end

return u13