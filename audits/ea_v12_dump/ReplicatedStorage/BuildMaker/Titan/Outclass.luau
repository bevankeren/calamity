-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.Outclass
-- Decompile time: 7.10 ms

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require((ReplicatedStorage:WaitForChild("Titan")):WaitForChild("Config"))
local Stats = require(ReplicatedStorage.Titan:WaitForChild("Stats"))
local u22 = {}

local function K() -- Line: 20; upvalues: Config (val)
    local Balance = Config.Balance
    return Balance and Balance.Outclass
end

function u22.Grade(a1) -- Line: 26
    if typeof(a1) == "Instance"
        and a1:GetAttribute("RaidFoe") == nil
        and a1:GetAttribute("Boss") == nil
        and a1:GetAttribute("BossId") == nil
        and a1:GetAttribute("SummonOf") == nil then
        local v1 = tonumber((a1:GetAttribute("CurseUserGrade")))

        if v1 then
            return v1
        end

        v1 = tonumber((a1:GetAttribute("KaisenGrade")))

        if v1 and v1 >= 1 then
            return v1
        end

        return (tonumber((a1:GetAttribute("CurseGrade"))))
    end

    return nil
end

function u22.Edge(a1, a2) -- Line: 37; upvalues: Config (val), Stats (val); types: a2: number?
    local Balance = Config.Balance
    local Outclass = Balance and Balance.Outclass

    if Outclass
        and Outclass.On ~= false
        and a2
        and typeof(a1) == "Instance"
        and a1:IsA("Player") then
        if a1:GetAttribute("InTutorial") then
            return 0
        end

        local v1 = math.clamp(math.floor(a2), 1, 6)
        local v2 = tonumber((a1:GetAttribute("Level"))) or 1
        local v3 = math.clamp((v2 - (Outclass.Levels and tonumber(Outclass.Levels[v1]) or 1)) / (tonumber(Outclass.Per) or 10), 0, (tonumber(Outclass.Most)) or 4)
        local v4 = a1:GetAttribute("Grade")

        if type(v4) == "string" then
            v2 = Stats.GradeIndex(v4) - v1

            if v2 > 0 then
                v3 = v3 + (tonumber(Outclass.Grade) or 0) * v2
            end
        end

        return v3
    end

    return 0
end

local u26 = nil

local function recommendOf(a1) -- Line: 64; upvalues: u26 (ref), ReplicatedStorage (val); types: a1: userdata
    if u26 == nil then
        local success, err = pcall(function() -- Line: 66; upvalues: ReplicatedStorage (upval)
            return (require(ReplicatedStorage.Titan:WaitForChild("SpecialEncounters")))
        end)
        u26 = if not success then false else if type(err) ~= "table" then false else err
    end

    local Attribute = a1:GetAttribute("Mammoth")

    if u26 and type(u26.ENCOUNTERS) == "table" then
        local v1 = nil
        local v2 = nil

        for i, j in u26.ENCOUNTERS, v1, v2 do
            if type(j) == "table" then
                if j.Name ~= Attribute and i ~= Attribute then
                    continue
                end

                if tonumber(j.Recommend) then
                    return (tonumber(j.Recommend))
                end
            end
        end
    end

    return 30
end

function u22.Mammoth(a1, a2) -- Line: 79; upvalues: Config (val), Stats (val), recommendOf (val)
    local Balance = Config.Balance
    local Outclass = Balance and Balance.Outclass
    local Mammoth = Outclass and Outclass.Mammoth

    if Mammoth and Mammoth.On ~= false and a1 and a2 then
        local Player, v1, v2, v3

        if a1.Player
            and not a2.Player
            and typeof(a2.Entity) == "Instance"
            and a2.Entity:GetAttribute("Mammoth") ~= nil then
            Player = a1.Player

            if Player:GetAttribute("InTutorial") then
                return 1
            end

            v1 = Player:GetAttribute("Grade")

            if type(v1) == "string" then
                v3 = Stats.GradeIndex(v1)

                if (tonumber(Mammoth.MinGrade) or 6) <= v3 then
                    v2 = math.clamp(((tonumber((Player:GetAttribute("Level"))) or 1) - recommendOf(a2.Entity)) / (tonumber(Mammoth.Per) or 10), 0, (tonumber(Mammoth.Most)) or 4)

                    if true then
                        return 1 + (tonumber(Mammoth.Base) or 0)
                            + (tonumber(Mammoth.Dealt) or 0) * v2
                    end

                    return 1 / (1 + (tonumber(Mammoth.Taken) or 0) * (v2 + 1))
                end
            end

            return 1
        end

        if a2.Player
            and not a1.Player
            and typeof(a1.Entity) == "Instance"
            and a1.Entity:GetAttribute("Mammoth") ~= nil then
            Player = a2.Player
            local Entity_2 = a1.Entity

            if Player:GetAttribute("InTutorial") then
                return 1
            end

            v1 = Player:GetAttribute("Grade")

            if type(v1) == "string" then
                v3 = Stats.GradeIndex(v1)

                if (tonumber(Mammoth.MinGrade) or 6) <= v3 then
                    v2 = math.clamp(((tonumber((Player:GetAttribute("Level"))) or 1) - recommendOf(Entity_2)) / (tonumber(Mammoth.Per) or 10), 0, (tonumber(Mammoth.Most)) or 4)

                    if false then
                        return 1 + (tonumber(Mammoth.Base) or 0)
                            + (tonumber(Mammoth.Dealt) or 0) * v2
                    end

                    return 1 / (1 + (tonumber(Mammoth.Taken) or 0) * (v2 + 1))
                end
            end

            return 1
        end

        return nil
    end

    return nil
end

function u22.Blow(a1, a2) -- Line: 102; upvalues: Config (val), u22 (val)
    local Balance = Config.Balance
    local Outclass = Balance and Balance.Outclass

    if Outclass and Outclass.On ~= false and a1 and a2 then
        local v1 = u22.Mammoth(a1, a2)

        if v1 then
            return v1
        end

        if a1.Player and not a2.Player then
            v1 = u22.Edge(a1.Player, u22.Grade(a2.Entity))
            return 1 + (tonumber(Outclass.Dealt) or 0) * v1
        end

        if a2.Player and not a1.Player then
            local v2 = u22.Edge(a2.Player, (u22.Grade(a1.Entity)))
            return 1 / (1 + (tonumber(Outclass.Taken) or 0) * v2)
        end

        return 1
    end

    return 1
end

function u22.Answer(a1, a2) -- Line: 120; upvalues: Config (val), u22 (val)
    local Balance = Config.Balance
    local Outclass = Balance and Balance.Outclass
    local Player = a2 and a2.Player

    if Outclass and Outclass.On ~= false and Player then
        local v1 = u22.Edge(Player, (u22.Grade(a1)))
        return 1 / (1 + (tonumber(Outclass.Answer) or 0) * v1)
    end

    return 1
end

return u22