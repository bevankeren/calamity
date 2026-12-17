-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.Heavenly.ForksB
-- Decompile time: 3.42 ms

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local u10 = {}
u10.K = {
    On = true,
    AirJump = 1.35,
    Crash = 4,
    ChainReach = Vector3.new(1, 1, 1.5),
    Kick = {
        Out = 46,
        Up = 50,
        Along = 0.5,
        Reach = 2.8,
        Gap = 0.3,
    },
    Sprint = {
        After = 0.6,
        Rate = 0.08,
        Most = 0.3,
        Step = 0.02,
        Moving = 8,
    },
    Pounce = {
        Range = 48,
        Least = 7,
        Cone = 14,
        Speed = 70,
        Short = 3.5,
        Arc = 0.35,
        Gap = 3.5,
    },
    Slide = {IFrames = 0.3, Gap = 3},
    Chase = {Reach = 32, Away = 0.35, Scale = 1.3, For = 2},
    Throw = {
        Range = 46,
        Speed = 150,
        Back = 190,
        Cone = 22,
        Radius = 2.6,
        Damage = 14,
        BackDamage = 7,
        Stun = 0.6,
        Most = 30,
        Release = 0.4,
        Length = 0.917,
    },
    Hunt = {Reach = 18, Wait = 0.35, WaitPvP = 0.1},
    Ghost = {Still = 1.2, For = 0.6, Quiet = 3},
}
u10.Keys = {
    light = "hr_body.light",
    sprint = "hr_stride.sprint",
    wall = "hr_stride.wall",
    pounce = "hr_stride.pounce",
    slide = "hr_stride.slide",
    chase = "hr_stride.chase",
    walkout = "hr_breaker.walkout",
    crash = "hr_breaker.crash",
    null = "hr_breaker.null",
    two = "hr_tools.two",
    throw = "hr_tools.throw",
    chain = "hr_tools.chain",
    hunt = "hr_killer.hunt",
    ghost = "hr_unread.ghost",
}

function u10.PlayerOf(a1) -- Line: 55; upvalues: Players (val)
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

function u10.Has(a1, a2) -- Line: 76; upvalues: u10 (val), RunService (val); types: a2: string
    if not u10.K.On then
        return false
    end

    local v1 = u10.PlayerOf(a1)

    if v1 and v1:GetAttribute("Energy") == "none" then
        local Attribute_2
        local v2 = u10.Keys[a2]

        if RunService:IsStudio() then
            local Attribute = v1:GetAttribute("HRForksTest")

            if type(Attribute) == "string" then
                if Attribute ~= "all"
                    and string.find("," .. Attribute .. ",", "," .. a2 .. ",", 1, true) == nil then
                    Attribute_2 = v1:GetAttribute("TreeOwned")

                    if v2 and type(Attribute_2) == "string" then
                        return string.find("," .. Attribute_2 .. ",", "," .. v2 .. ",", 1, true)
                            ~= nil
                    end

                    return false
                end

                return true
            end
        end

        Attribute_2 = v1:GetAttribute("TreeOwned")

        if v2 and type(Attribute_2) == "string" then
            return string.find("," .. Attribute_2 .. ",", "," .. v2 .. ",", 1, true) ~= nil
        end

        return false
    end

    return false
end

function u10.AirJump(a1) -- Line: 100; upvalues: u10 (val)
    if u10.Has(a1, "light") then
        return u10.K.AirJump
    end

    return 1
end

function u10.Crash(a1) -- Line: 105; upvalues: u10 (val)
    if a1 ~= nil and u10.Has(a1, "crash") then
        return u10.K.Crash
    end

    return 1
end

function u10.Null(a1) -- Line: 110; upvalues: u10 (val)
    local v1 = false

    if a1 ~= nil then
        v1 = u10.Has(a1, "null")
    end

    return v1
end

function u10.Ghosted(a1) -- Line: 115
    local Entity = if type(a1) ~= "table" then
        if typeof(a1) ~= "Instance" then nil else a1
    else
        a1.Entity
    local v1 = false

    if typeof(Entity) == "Instance" then
        v1 = Entity:GetAttribute("HRGhost") == true
    end

    return v1
end

function u10.WalkOut(a1, a2) -- Line: 121; upvalues: u10 (val); types: a1: userdata, a2: number
    local v1 = false

    if a2 >= 0 then
        v1 = u10.Has(a1, "walkout")
    end

    return v1
end

return u10