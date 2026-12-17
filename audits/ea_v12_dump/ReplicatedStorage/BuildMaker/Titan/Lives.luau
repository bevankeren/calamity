-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.Lives
-- Decompile time: 1.09 ms

local u0 = {
    Max = 3,
    LevelsPerLife = 5,
    Perma = {ExpBonus = 1, GradeExpBonus = 0.5, YenBonus = 0.5},
    Infinite = {ExpBonus = 0.35, GradeExpBonus = 0.25, YenBonus = 0},
    Reincarnation = {ExpBonus = 0.1, GradeExpBonus = 0.1, StartPoints = 3, MaxStacks = 5},
    Modes = {
        perma = {
            Name = "Perma death",
            Short = "3 lives - x2 EXP",
            Line = "Every 5 Curse levels you gain give a life back.",
            Perks = {
                "x2 Curse EXP",
                "x1.5 grade EXP",
                "x1.5 yen from loot",
                "Reincarnation: each sorcerer you lose makes the next one stronger (more EXP, more starting points)",
            },
        },
        infinite = {
            Name = "Infinite lives",
            Short = "No lives to lose - x1.35 EXP",
            Line = "Die as often as you like and keep everything.",
            Perks = {"x1.35 Curse EXP", "x1.25 grade EXP"},
        },
    },
    Confirm = "Once you leave Customize this is set for this slot.",
}

function u0.ModeOf(a1) -- Line: 67
    if type(a1) == "table" and a1.lifeMode == "perma" then
        return "perma"
    end

    return "infinite"
end

function u0.Bonuses(a1, a2) -- Line: 72; upvalues: u0 (val); types: a1: string, a2: number?
    if a1 ~= "perma" then
        local Infinite = u0.Infinite or {}
        return {
            Exp = Infinite.ExpBonus or 0,
            GradeExp = Infinite.GradeExpBonus or 0,
            Yen = Infinite.YenBonus or 0,
        }
    end

    local v1 = math.clamp(math.floor((tonumber(a2)) or 0), 0, u0.Reincarnation.MaxStacks)

    return {
        Exp = u0.Perma.ExpBonus + v1 * u0.Reincarnation.ExpBonus,
        GradeExp = u0.Perma.GradeExpBonus + v1 * u0.Reincarnation.GradeExpBonus,
        Yen = u0.Perma.YenBonus,
    }
end

return u0