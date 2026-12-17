-- Script path: game:GetService("Players").kaerinark.PlayerScripts.BuildMaker
-- Decompile time: 423.87 ms

local u115, u1241, u1243, u175, u195, u215, u95, v1, v2, v3, v4, v5, v6, v7, v8, v9, v10
local v11 = game:GetService("Players")
local v12 = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local v13 = game:GetService("SoundService")
local GuiService = game:GetService("GuiService")
local LocalPlayer = v11.LocalPlayer
local u1229 = LocalPlayer:WaitForChild("PlayerGui")
local v14 = v12:WaitForChild("BuildMaker")
local u44 = v14:WaitForChild("Titan")
local UIKit = require(v14:WaitForChild("UIKit"))
local Builds = v14:WaitForChild("Builds", 30)

function v14(a1) -- Line: 26; upvalues: u44 (val)
    local success, err = pcall(require, (u44:WaitForChild(a1)))

    if success then
        return err
    end

    warn("[BuildMaker] " .. a1 .. ": " .. tostring(err))

    return nil
end

local v15, v16 = pcall(require, (u44:WaitForChild("Lineage")))

if not v15 then
    warn("[BuildMaker] " .. "Lineage" .. ": " .. tostring(v16))

    u1241 = nil
else
    u1241 = v16
end

v16, v1 = pcall(require, (u44:WaitForChild("Specials")))

if not v16 then
    warn("[BuildMaker] " .. "Specials" .. ": " .. tostring(v1))

    u95 = nil
else
    u95 = v1
end

v1, v2 = pcall(require, (u44:WaitForChild("SkillTree")))

if not v1 then
    warn("[BuildMaker] " .. "SkillTree" .. ": " .. tostring(v2))

    u115 = nil
else
    u115 = v2
end

v2, v4 = pcall(require, (u44:WaitForChild("Vows")))

if not v2 then
    warn("[BuildMaker] " .. "Vows" .. ": " .. tostring(v4))

    u1243 = nil
else
    u1243 = v4
end

v4, v6 = pcall(require, (u44:WaitForChild("Config")))

if not v4 then
    warn("[BuildMaker] " .. "Config" .. ": " .. tostring(v6))

    v2 = nil
else
    v2 = v6
end

v6, v7 = pcall(require, (u44:WaitForChild("Lives")))

if not v6 then
    warn("[BuildMaker] " .. "Lives" .. ": " .. tostring(v7))

    u175 = nil
else
    u175 = v7
end

v7, v8 = pcall(require, (u44:WaitForChild("RikaBond")))

if not v7 then
    warn("[BuildMaker] " .. "RikaBond" .. ": " .. tostring(v8))

    u195 = nil
else
    u195 = v8
end

v8, v9 = pcall(require, (u44:WaitForChild("SkillBook")))

if not v8 then
    warn("[BuildMaker] " .. "SkillBook" .. ": " .. tostring(v9))

    u215 = nil
else
    u215 = v9
end

local Sorcerer = v2.Sorcerer
v2 = UIKit.Colors
local White = v2.White
local Dim = v2.Dim
local Soft = v2.Soft
local Gold = v2.Gold
local Ember = v2.Ember
local Sky = v2.Sky
local u241 = Color3.fromRGB(164, 212, 148)
local v17 = Color3.fromRGB(14, 12, 20)
local Bold = UIKit.Bold
local Semi = UIKit.Semi
local EarlyAccess = v13:FindFirstChild("EarlyAccess")

local function sfx(a1, a2) -- Line: 53; upvalues: EarlyAccess (val)
    local v1 = EarlyAccess and EarlyAccess:FindFirstChild(a1)

    if v1 and v1:IsA("Sound") then
        local u15 = v1:Clone()

        if a2 then
            u15.Volume = a2
        end

        u15.Parent = EarlyAccess
        u15:Play()

        task.delay(
            4,
            function() -- Line: 62; upvalues: u15 (val)
                u15:Destroy()
            end
        )
    end
end

local Stats = u1241.Stats
local u272 = Sorcerer.MaxLevel or 60
local u273 = {
    {
        Id = "sorcerer",
        Name = "Jujutsu Sorcerer",
        Side = "Jujutsu Tech",
        Line = "Missions for the school, curses and curse users put down on the job.",
    },
    {
        Id = "executioner",
        Name = "Executioner",
        Side = "Jujutsu Headquarters",
        Line = "Hunts curse users and the hitmen who come for sorcerers.",
    },
    {
        Id = "freelance",
        Name = "Freelance Sorcerer",
        Side = "Nobody's school",
        Line = "Curses put down out in the world, bosses, no phone jobs.",
    },
    {
        Id = "contractor",
        Name = "Contractor",
        Side = "Curse user",
        Line = "Kagemura's work and hitman contracts.",
    },
    {
        Id = "killer",
        Name = "Sorcerer Killer",
        Side = "Heavenly restricted",
        Line = "A contractor with no cursed energy at all. Toji's trade.",
        Energy = "none",
    },
}
local u279 = {"Runner", "Associate", "Enforcer", "Lieutenant", "Special Grade Curse User"}

local function blank() -- Line: 81; upvalues: u272 (val)
    return {
        v = 1,
        name = "New Build",
        clan = "None",
        path = "Sorcerer",
        life = "perma",
        reborn = 0,
        side = "sorcerer",
        job = "sorcerer",
        rank = 1,
        awakened = false,
        bond = 0,
        perks = {},
        flaws = {},
        level = u272,
        stats = {},
        tree = {},
        vows = {},
        tamed = {},
    }
end

local u1255 = blank()

local function v18() -- Line: 108; upvalues: u1255 (ref)
    return {
        clan = u1255.clan,
        path = u1255.path,
        technique = u1255.technique,
        perks = u1255.perks,
        flaws = u1255.flaws,
        special = u1255.special,
        awakened = u1255.awakened,
    }
end

local function v19(a1) -- Line: 120; upvalues: Sorcerer (val)
    local v1 = 1

    for i, j in Sorcerer.GradeAt do
        if j <= a1 then
            v1 = i + 1
        end
    end

    return (math.min(v1, #Sorcerer.Grades))
end

local function v20() -- Line: 129; upvalues: Sorcerer (val), u1255 (ref)
    local Grades = Sorcerer.Grades
    local v1 = 1

    for i, j in Sorcerer.GradeAt do
        if j <= u1255.level then
            v1 = i + 1
        end
    end

    return Grades[math.min(v1, #Sorcerer.Grades)]
end

local function statCap() -- Line: 132; upvalues: Sorcerer (val), u1255 (ref)
    local CapPerGrade = Sorcerer.CapPerGrade
    local v1 = 1

    for i, j in Sorcerer.GradeAt do
        if j <= u1255.level then
            v1 = i + 1
        end
    end

    return CapPerGrade * math.min(v1, #Sorcerer.Grades)
end

local function capOf(a1) -- Line: 135; upvalues: u1241 (val), u1255 (ref), Sorcerer (val)
    local CapOf = u1241.CapOf
    local v1 = {
        clan = u1255.clan,
        path = u1255.path,
        technique = u1255.technique,
        perks = u1255.perks,
        flaws = u1255.flaws,
        special = u1255.special,
        awakened = u1255.awakened,
    }
    local CapPerGrade = Sorcerer.CapPerGrade
    local v2 = 1

    for i, j in Sorcerer.GradeAt do
        if j <= u1255.level then
            v2 = i + 1
        end
    end

    local success, err = pcall(CapOf, v1, a1, CapPerGrade * (math.min(v2, #Sorcerer.Grades)))

    if success then
        return err
    end

    local CapPerGrade_2 = Sorcerer.CapPerGrade
    local v3 = 1

    for k, n in Sorcerer.GradeAt do
        if n <= u1255.level then
            v3 = k + 1
        end
    end

    return CapPerGrade_2 * math.min(v3, #Sorcerer.Grades)
end

local function startOf(a1) -- Line: 139; upvalues: u1241 (val), u1255 (ref)
    local success, err = pcall(
        u1241.Starts,
        {
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        }
    )

    if success and err then
        return err[a1] or 0
    end

    return 0
end

local function modsOf() -- Line: 143; upvalues: u1241 (val), u1255 (ref)
    local success, err = pcall(
        u1241.Mods,
        {
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        }
    )

    if success and err then
        return err
    end

    return {}
end

local function pathData() -- Line: 147; upvalues: u1241 (val), u1255 (ref)
    local success, err = pcall(
        u1241.PathOf,
        {
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        }
    )

    if success then
        return err
    end

    return u1241.Paths[u1255.path]
end

local function energy() -- Line: 151; upvalues: u1241 (val), u1255 (ref)
    local success, err = pcall(
        u1241.PathOf,
        {
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        }
    )
    local v1 = if not success then u1241.Paths[u1255.path] else err

    return v1 and v1.Energy
end

local function statPointsTotal() -- Line: 155; upvalues: Sorcerer (val), u1255 (ref)
    return (Sorcerer.StartingPoints or 5) + (Sorcerer.PointsPerLevel or 17) * (u1255.level - 1)
end

local function statSpent() -- Line: 158; upvalues: Stats (val), u1255 (ref)
    local v1 = 0

    for i, j in Stats do
        v1 = v1 + (u1255.stats[j] or 0)
    end

    return v1
end

local function statValue(a1) -- Line: 165; upvalues: u1241 (val), u1255 (ref)
    local success, err = pcall(
        u1241.Starts,
        {
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        }
    )
    return (success and err and err[a1] or 0) + (u1255.stats[a1] or 0)
end

local function statEffective(a1) -- Line: 168; upvalues: u1241 (val), u1255 (ref)
    local success, err = pcall(
        u1241.Starts,
        {
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        }
    )
    local v1 = (success and err and err[a1] or 0) + (u1255.stats[a1] or 0)
    local success_2, err_2 = pcall(
        u1241.Mods,
        {
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        }
    )

    return v1 + ((if not success_2 then {} else if not err_2 then {} else err_2)[a1] or 0)
end

local function ownedSet() -- Line: 173; upvalues: u1255 (ref)
    local v1 = {}

    for i, j in u1255.tree do
        v1[j] = true
    end

    return v1
end

local function cpSpent(a1) -- Line: 180; upvalues: u115 (val)
    local err, success
    local v1 = 0
    local v2 = nil
    local v3 = nil

    for i in a1, v2, v3 do
        success, err = pcall(u115.PriceOf, i)
        v1 = v1 + (success and err or 0)
    end

    return v1
end

local function cpTotal() -- Line: 188; upvalues: u115 (val), u1255 (ref)
    return u115.Earned(u1255.level)
end

local function tamedSet() -- Line: 191; upvalues: u1255 (ref)
    local v1 = {}

    for i, j in u1255.tamed do
        v1[j] = true
    end

    return v1
end

local function view(a1) -- Line: 198; upvalues: u1255 (ref), u1241 (val), u115 (val), cpSpent (val), Sorcerer (val)
    local v1
    local v2 = a1

    if not v2 then
        v2 = {}

        for i, j in u1255.tree do
            v2[j] = true
        end
    end

    local v3 = v2
    v2 = {UpgradesOpen = true}
    v2.Level = u1255.level
    local success, err = pcall(
        u1241.Starts,
        {
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        }
    )
    local v4 = (success and err and err.Output or 0) + (u1255.stats.Output or 0)
    local success_2, err_2 = pcall(
        u1241.Mods,
        {
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        }
    )
    v2.Output = math.max(
        0,
        v4 + ((if not success_2 then {} else if not err_2 then {} else err_2).Output or 0)
    )
    v2.Points = (u115.Earned(u1255.level)) - cpSpent(v3)
    v2.Owned = v3
    v2.Technique = u1255.technique
    local success_3, err_3 = pcall(
        u1241.PathOf,
        {
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        }
    )
    local v5 = if not success_3 then u1241.Paths[u1255.path] else err_3
    v2.Energy = v5 and v5.Energy
    v2.Clan = u1255.clan
    v2.Given = {}
    v2.Bond = u1255.bond
    local CapOf = u1241.CapOf
    v4 = {
        clan = u1255.clan,
        path = u1255.path,
        technique = u1255.technique,
        perks = u1255.perks,
        flaws = u1255.flaws,
        special = u1255.special,
        awakened = u1255.awakened,
    }
    local CapPerGrade = Sorcerer.CapPerGrade
    local v6 = 1

    for k, n in Sorcerer.GradeAt do
        if n <= u1255.level then
            v6 = k + 1
        end
    end

    local success_4, err_4 = pcall(CapOf, v4, "Output", CapPerGrade * (math.min(v6, #Sorcerer.Grades)))

    if not success_4 then
        local CapPerGrade_2 = Sorcerer.CapPerGrade
        local v7 = 1

        for m, i5 in Sorcerer.GradeAt do
            if i5 <= u1255.level then
                v7 = m + 1
            end
        end

        v1 = CapPerGrade_2 * math.min(v7, #Sorcerer.Grades)
    else
        v1 = err_4
    end

    v2.OutputCap = v1
    local CapPerGrade_3 = Sorcerer.CapPerGrade
    local v8 = 1

    for i6, i7 in Sorcerer.GradeAt do
        if i7 <= u1255.level then
            v8 = i6 + 1
        end
    end

    v2.StatCap = CapPerGrade_3 * math.min(v8, #Sorcerer.Grades)
    v1 = {}

    for i8, i9 in u1255.tamed do
        v1[i9] = true
    end

    v2.Tamed = v1

    return v2
end

local function setOwned(a1) -- Line: 216; upvalues: u1255 (ref)
    local v1 = {}

    for i in a1 do
        table.insert(v1, i)
    end

    table.sort(v1)

    u1255.tree = v1
end

local function tidyTree() -- Line: 225; upvalues: u1255 (ref), u115 (val)
    local err, success, v1
    local v2 = {}

    for i, j in u1255.tree do
        v2[j] = true
    end

    for k = 1, 6 do
        success, err = pcall(u115.Tidy, v2, u1255.technique)

        if not success or not err or #err == 0 then
            break
        end
    end

    local v3 = nil
    local v4 = nil

    for n in v2, v3, v4 do
        v1 = u115.ById[n]
            or u115.Ext[n] and u115.ById[u115.Ext[n].Node]

        if v1
            and v1.Technique
            and u1255.technique
            and v1.Technique ~= u1255.technique then
            v2[n] = nil
        end
    end

    local v5 = {}

    for m in v2 do
        table.insert(v5, m)
    end

    table.sort(v5)

    u1255.tree = v5
end

local function clampStats() -- Line: 244; upvalues: Stats (val), u1241 (val), u1255 (ref), Sorcerer (val)
    local CapOf, CapPerGrade, CapPerGrade_2, err, err_2, stats_3, success, success_2, v1, v2, v3, v4, v5, v6
    local v7 = nil
    local v8 = nil

    for i, j in Stats, v7, v8 do
        CapOf = u1241.CapOf
        v1 = {
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        }
        CapPerGrade = Sorcerer.CapPerGrade
        v4 = 1

        for k, n in Sorcerer.GradeAt do
            if n <= u1255.level then
                v4 = k + 1
            end
        end

        v2 = CapPerGrade * (math.min(v4, #Sorcerer.Grades))
        success, err = pcall(CapOf, v1, j, v2)

        if not success then
            CapPerGrade_2 = Sorcerer.CapPerGrade
            v3 = 1

            for m, i5 in Sorcerer.GradeAt do
                if i5 <= u1255.level then
                    v3 = m + 1
                end
            end

            v6 = CapPerGrade_2 * math.min(v3, #Sorcerer.Grades)
        else
            v6 = err
        end

        success_2, err_2 = pcall(
            u1241.Starts,
            {
                clan = u1255.clan,
                path = u1255.path,
                technique = u1255.technique,
                perks = u1255.perks,
                flaws = u1255.flaws,
                special = u1255.special,
                awakened = u1255.awakened,
            }
        )
        v5 = math.max(0, v6 - (success_2 and err_2 and err_2[j] or 0))
        stats_3 = u1255.stats
        v6 = u1255.stats[j] or 0
        stats_3[j] = (math.clamp(v6, 0, v5))
    end

    v7 = 0
    local v9 = nil

    for i6, i7 in Stats, nil, v9 do
        v7 = v7 + (u1255.stats[i7] or 0)
    end

    local v10 = v7
        - ((Sorcerer.StartingPoints or 5) + (Sorcerer.PointsPerLevel or 17) * (u1255.level - 1))

    if v10 > 0 then
        local stats_2

        for i8 = #Stats, 1, -1 do
            v9 = Stats[i8]
            v5 = math.min(v10, u1255.stats[v9] or 0)
            stats_2 = u1255.stats
            stats_2[v9] = stats_2[v9] - v5
            v10 = v10 - v5

            if v10 <= 0 then
                break
            end
        end
    end
end

local function vowSlots() -- Line: 263; upvalues: u1243 (val), u1255 (ref)
    local success, err, v1 = pcall(u1243.SlotsAt, u1255.level)
    local v2 = if not success then 0 else err

    if success then
        return v2, v1
    end

    return v2, 0
end

local function vowKind(a1) -- Line: 267
    if a1.When == "sworn" then
        return "standing"
    end

    return "quick"
end

local function clampVows() -- Line: 270; upvalues: u1243 (val), u1255 (ref)
    local v1
    local success, err, v2 = pcall(u1243.SlotsAt, u1255.level)
    local v3 = if not success then 0 else err
    local v4 = if not success then 0 else v2
    local v5 = {}
    local v6 = 0
    v2 = 0
    local v7 = nil
    local v8 = nil

    for i, j in u1255.vows, v7, v8 do
        v1 = u1243.Drafts[j]

        if v1 then
            if (if v1.When ~= "sworn" then "quick" else "standing") ~= "standing" then
                if (if v1.When ~= "sworn" then "quick" else "standing") == "quick" and v2 < v4 then
                    v2 = v2 + 1
                    table.insert(v5, j)
                end
            elseif v6 < v3 then
                v6 = v6 + 1
                table.insert(v5, j)
            elseif (if v1.When ~= "sworn" then "quick" else "standing") == "quick" and v2 < v4 then
                v2 = v2 + 1
                table.insert(v5, j)
            end
        end
    end

    u1255.vows = v5
end

local function settle()
    -- Line: 288
    -- upvalues: u1255 (ref), u1241 (val), clampStats (val), tidyTree (val), clampVows (val)
    if u1255.path ~= "Maki" then
        u1255.awakened = false
    end

    local v1 = u1241.Paths[u1255.path]

    if not v1 then
        if v1 and v1.Technique and not u1255.technique then
            for i, j in u1241.TechniqueOrder do
                if u1241.Allowed(
                    {
                        clan = u1255.clan,
                        path = u1255.path,
                        technique = u1255.technique,
                        perks = u1255.perks,
                        flaws = u1255.flaws,
                        special = u1255.special,
                        awakened = u1255.awakened,
                    },
                    "technique",
                    j
                ) then
                    u1255.technique = j
                    break
                end
            end
        end
    elseif not v1.Technique then
        u1255.technique = nil
    elseif v1 and v1.Technique and not u1255.technique then
        for k, n in u1241.TechniqueOrder do
            if u1241.Allowed(
                {
                    clan = u1255.clan,
                    path = u1255.path,
                    technique = u1255.technique,
                    perks = u1255.perks,
                    flaws = u1255.flaws,
                    special = u1255.special,
                    awakened = u1255.awakened,
                },
                "technique",
                n
            ) then
                u1255.technique = n
                break
            end
        end
    end

    if u1255.technique ~= "Rika" then
        u1255.bond = 0
    end

    if u1255.technique ~= "Ten Shadows" then
        u1255.tamed = {}
    end

    if u1255.job == "killer" then
        local success, err = pcall(
            u1241.PathOf,
            {
                clan = u1255.clan,
                path = u1255.path,
                technique = u1255.technique,
                perks = u1255.perks,
                flaws = u1255.flaws,
                special = u1255.special,
                awakened = u1255.awakened,
            }
        )
        v1 = if not success then u1241.Paths[u1255.path] else err

        if (v1 and v1.Energy) ~= "none" then
            u1255.job = "contractor"
        end
    end

    if u1255.job == "contractor" then
        local success_2, err_2 = pcall(
            u1241.PathOf,
            {
                clan = u1255.clan,
                path = u1255.path,
                technique = u1255.technique,
                perks = u1255.perks,
                flaws = u1255.flaws,
                special = u1255.special,
                awakened = u1255.awakened,
            }
        )
        local v2 = if not success_2 then u1241.Paths[u1255.path] else err_2

        if (v2 and v2.Energy) == "none" then
            u1255.job = "killer"
        end
    end

    if u1255.life ~= "perma" then
        u1255.reborn = 0
    end

    clampStats()
    tidyTree()
    clampVows()
end

local v21 = Instance.new("ScreenGui")
v21.Name = "BuildMaker"
v21.ResetOnSpawn = false
v21.IgnoreGuiInset = true
v21.DisplayOrder = 40
v21.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
v21.Parent = u1229
v21.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
local u1261, u1263 = UIKit.Root(v21)

local function fitTo(a1, a2, a3, a4, a5)
    -- Line: 336
    -- types: a1: userdata, a2: number, a3: number, a4: userdata, a5: userdata
    local Fit = a1:FindFirstChild("Fit")

    if not Fit then
        Fit = Instance.new("UIScale")
    end

    Fit.Name = "Fit"
    Fit.Parent = a1
    local v1 = a4.AbsoluteSize / (if not (0 < a5.Scale) then 1 else a5.Scale)

    if not (v1.X <= 0) and not (v1.Y <= 0) then
        Fit.Scale = math.min(1, (v1.X - 16) / a2, (v1.Y - 16) / a3)
    end

    ;(a4:GetPropertyChangedSignal("AbsoluteSize")):Connect(function()
        -- Line: 340
        -- upvalues: a5 (val), a4 (val), Fit (val), a2 (val), a3 (val)
        local v1 = a4.AbsoluteSize / (if not (0 < a5.Scale) then 1 else a5.Scale)

        if not (v1.X <= 0) and not (v1.Y <= 0) then
            Fit.Scale = math.min(1, (v1.X - 16) / a2, (v1.Y - 16) / a3)
        end
    end)
end

local function frame(a1, a2) -- Line: 352
    local Frame = Instance.new("Frame")
    Frame.BackgroundTransparency = 1
    Frame.BorderSizePixel = 0

    for i, j in a2 or {} do
        Frame[i] = j
    end

    Frame.Parent = a1

    return Frame
end

local u347 = {
    [13] = 16,
    [14] = 17,
    [15] = 18,
    [16] = 19,
    [17] = 21,
    [18] = 22,
    [20] = 24,
    [22] = 27,
    [24] = 28,
    [28] = 32,
    [30] = 34,
    [34] = 38,
    [40] = 44,
}

local function words(a1, a2, a3, a4) -- Line: 364; upvalues: u347 (val), Bold (val), Semi (val), UIKit (val)
    local v1 = u347[a3 or 18] or a3
    local v2 = {
        TextWrapped = false,
        Text = a2,
        TextSize = v1 or 18,
        FontFace = if not (20 <= (v1 or 18)) then Semi else Bold,
        Size = UDim2.fromOffset(400, (v1 or 18) + 8),
    }

    for i, j in a4 or {} do
        v2[i] = j
    end

    return (UIKit.Words(a1, v2))
end

local function box(a1, a2, a3) -- Line: 381; upvalues: UIKit (val)
    local Frame = Instance.new("Frame")
    Frame.BackgroundTransparency = 1
    Frame.BorderSizePixel = 0

    for i, j in a2 or {} do
        Frame[i] = j
    end

    Frame.Parent = a1
    local ZIndex = a2 and a2.ZIndex or 2
    local u40 = UIKit.Piece(
        Frame,
        a3 or "panel_fill",
        {Name = "Edge", Size = UDim2.fromScale(1, 1), ZIndex = ZIndex}
    )

    return Frame,
        {
            Set = function(a1, a2) -- Line: 386; upvalues: UIKit (upval), u40 (val)
                UIKit.SetPiece(u40, a2)
            end,
            Fade = function(a1, a2) -- Line: 389; upvalues: u40 (val)
                u40.ImageTransparency = a2
            end,
        }
end

local function clickable(a1, a2, a3) -- Line: 394; upvalues: sfx (val)
    local TextButton = Instance.new("TextButton")
    TextButton.Name = "Hit"
    TextButton.Text = ""
    TextButton.BackgroundTransparency = 1
    TextButton.Size = UDim2.fromScale(1, 1)
    TextButton.ZIndex = (a1.ZIndex or 1) + 5
    TextButton.Parent = a1

    TextButton.MouseEnter:Connect(function() -- Line: 402; upvalues: sfx (upval), a3 (val)
        sfx("Hover", 0.25)

        if a3 then
            a3(true)
        end
    end)

    TextButton.MouseLeave:Connect(function() -- Line: 408; upvalues: a3 (val)
        if a3 then
            a3(false)
        end
    end)

    TextButton.Activated:Connect(function() -- Line: 413; upvalues: sfx (upval), a2 (val)
        sfx("Click", 0.35)
        a2()
    end)

    return TextButton
end

local function button(a1, a2, a3, a4, a5, a6, a7) -- Line: 419; upvalues: UIKit (val), sfx (val)
    local u16 = UIKit.Button(
        a1,
        {
            TextSize = 19,
            ZIndex = 4,
            Text = a2,
            Width = a5,
            Position = UDim2.fromOffset(a3, a4),
            Kind = a6 or "neutral",
        }
    )
    u16.Gui.Name = "B_" .. string.gsub(a2, "[^%w]", "")

    u16.Gui.MouseEnter:Connect(function() -- Line: 429; upvalues: sfx (upval), u16 (val)
        sfx("Hover", 0.25)
        pcall(u16.SetHover, u16, true)
    end)

    u16.Gui.MouseLeave:Connect(function() -- Line: 433; upvalues: u16 (val)
        pcall(u16.SetHover, u16, false)
    end)

    u16.Gui.Activated:Connect(function() -- Line: 436; upvalues: sfx (upval), a7 (val)
        sfx("Click", 0.35)
        a7()
    end)

    return u16
end

local function icon(a1, a2, a3, a4) -- Line: 442
    local ImageLabel = Instance.new("ImageLabel")
    ImageLabel.BackgroundTransparency = 1
    ImageLabel.Image = a2 or ""
    ImageLabel.Size = UDim2.fromOffset(a3, a3)
    ImageLabel.Position = a4 or UDim2.new()
    ImageLabel.ScaleType = Enum.ScaleType.Fit
    ImageLabel.ZIndex = 3
    ImageLabel.Parent = a1

    return ImageLabel
end

local function clear(a1) -- Line: 453
    for i, j in a1:GetChildren() do
        if not j:IsA("UILayout") and not j:IsA("UIPadding") then
            j:Destroy()
        end
    end
end

local function cap(a1) -- Line: 460
    return string.upper((tostring(a1 or "")))
end

local function plain(a1) -- Line: 463
    return (tostring(a1 or ""):gsub("<[^>]->", ""))
end

local v22 = {
    Name = "Dim",
    BackgroundTransparency = 0.12,
    ZIndex = 1,
    Visible = false,
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(6, 4, 10),
}
local u1269 = Instance.new("Frame")
u1269.BackgroundTransparency = 1
u1269.BorderSizePixel = 0

for i, j in v22 or {} do
    u1269[i] = j
end

u1269.Parent = u1261
local v23 = {
    Name = "Window",
    ZIndex = 2,
    Visible = false,
    Size = UDim2.fromOffset(1840, 1000),
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
}
local u1271 = Instance.new("Frame")
u1271.BackgroundTransparency = 1
u1271.BorderSizePixel = 0

for k, n in v23 or {} do
    u1271[k] = n
end

u1271.Parent = u1261
fitTo(u1271, 1840, 1000, u1261, u1263)

local u1273 = UIKit.Panel(
    u1271,
    {ZIndex = 1, Seed = 41, Size = Vector2.new(1840, 1000)}
)
local u1275 = words(
    u1271,
    "BUILD MAKER",
    34,
    {
        ZIndex = 4,
        Position = UDim2.fromOffset(28, 14),
        Size = UDim2.fromOffset(300, 44),
    }
)
local TextBox = Instance.new("TextBox")
TextBox.Name = "BuildName"
TextBox.Size = UDim2.fromOffset(330, 38)
TextBox.Position = UDim2.fromOffset(290, 18)
TextBox.BackgroundTransparency = 1
TextBox.BorderSizePixel = 0
TextBox.FontFace = Bold
TextBox.TextSize = 22
TextBox.TextColor3 = Gold
TextBox.PlaceholderText = "Build name"
TextBox.ClearTextOnFocus = false
TextBox.ZIndex = 4
TextBox.Parent = u1271
local u1279 = UIKit.Piece(
    u1271,
    "well",
    {
        Name = "NameWell",
        ZIndex = 3,
        Size = UDim2.fromOffset(330, 38),
        Position = UDim2.fromOffset(290, 18),
    }
)
local u1281 = words(
    u1271,
    "",
    16,
    {
        RichText = true,
        ZIndex = 4,
        Position = UDim2.fromOffset(640, 22),
        Size = UDim2.fromOffset(620, 30),
    }
)
local u1283 = words(
    u1271,
    "",
    15,
    {
        ZIndex = 4,
        Position = UDim2.fromOffset(220, 968),
        Size = UDim2.fromOffset(1160, 24),
        TextColor3 = Soft,
    }
)
local u1285 = 0

local function v24(a1, a2) -- Line: 494; upvalues: u1283 (val), Soft (val), u1285 (ref)
    u1283.Text = a1
    u1283.TextColor3 = a2 or Soft
    u1285 = os.clock()
    local u10 = u1285

    task.delay(
        5,
        function() -- Line: 499; upvalues: u1285 (upval), u10 (val), u1283 (upval)
            if u1285 == u10 then
                u1283.Text = ""
            end
        end
    )
end

local u1286 = {"IDENTITY", "STATS", "SKILL TREE", "VOWS", "PROGRESS", "SUMMARY"}
local u1212 = "IDENTITY"
local u1227 = {}
local ScrollingFrame = Instance.new("ScrollingFrame")
ScrollingFrame.Name = "Content"
ScrollingFrame.Position = UDim2.fromOffset(220, 84)
ScrollingFrame.Size = UDim2.fromOffset(1160, 878)
ScrollingFrame.BackgroundTransparency = 1
ScrollingFrame.BorderSizePixel = 0
ScrollingFrame.ScrollBarThickness = 6
ScrollingFrame.ScrollBarImageColor3 = Soft
ScrollingFrame.CanvasSize = UDim2.new()
ScrollingFrame.ZIndex = 3
ScrollingFrame.Parent = u1271
local v25 = {ZIndex = 2, Position = UDim2.fromOffset(1400, 84), Size = UDim2.fromOffset(414, 878)}
local u1291 = Instance.new("Frame")
u1291.BackgroundTransparency = 1
u1291.BorderSizePixel = 0

for m, i5 in v25 or {} do
    u1291[m] = i5
end

u1291.Parent = u1271
local v26 = {
    Name = "Backing",
    BackgroundTransparency = 0.04,
    ZIndex = 1,
    Visible = false,
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = v17,
}
local u1293 = Instance.new("Frame")
u1293.BackgroundTransparency = 1
u1293.BorderSizePixel = 0

for i6, i7 in v26 or {} do
    u1293[i6] = i7
end

u1293.Parent = u1291
local u1251 = UIKit.Panel(
    u1291,
    {ZIndex = 2, Soft = true, Seed = 59, Size = Vector2.new(414, 878)}
)
local ScrollingFrame_2 = Instance.new("ScrollingFrame")
ScrollingFrame_2.BackgroundTransparency = 1
ScrollingFrame_2.BorderSizePixel = 0
ScrollingFrame_2.Size = UDim2.new(1, -24, 1, -24)
ScrollingFrame_2.Position = UDim2.fromOffset(12, 12)
ScrollingFrame_2.ScrollBarThickness = 4
ScrollingFrame_2.CanvasSize = UDim2.new()
ScrollingFrame_2.AutomaticCanvasSize = Enum.AutomaticSize.Y
ScrollingFrame_2.ZIndex = 3
ScrollingFrame_2.Parent = u1291
local v27 = Instance.new("UIListLayout")
v27.Padding = UDim.new(0, 8)
v27.SortOrder = Enum.SortOrder.LayoutOrder
v27.Parent = ScrollingFrame_2

local function infoText(a1, a2, a3, a4, a5) -- Line: 540; upvalues: words (val), ScrollingFrame_2 (val), White (val)
    return (words(
        ScrollingFrame_2,
        a1,
        a2 or 16,
        {
            TextWrapped = true,
            ZIndex = 4,
            Size = UDim2.new(1, -8, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextColor3 = a3 or White,
            LayoutOrder = a4 or 0,
            RichText = a5 == true,
        }
    ))
end

local render = nil
local selectIn = nil
local closeWindow = nil
local u1300 = nil
local u1302 = false

local function showInfo(a1)
    -- Line: 559
    -- upvalues: u1300 (ref), clear (val), ScrollingFrame_2 (val), u1302 (ref), u1291 (val)
    u1300 = a1
    clear(ScrollingFrame_2)

    if a1 then
        a1()
    end

    if u1302 then
        u1291.Visible = true
        u1302 = false
    end
end

local u660 = {on = "panel_lit", can = "panel_fill", off = "panel_fill", bad = "panel_fill"}

local function card(a1, a2, a3, a4, a5, a6)
    -- Line: 573
    -- upvalues: box (val), u660 (val), icon (val), Dim (val), Gold (val), White (val), words (val), Soft (val)
    -- upvalues: clickable (val), u1302 (ref)
    local v1
    local v2, u22 = box(
        a1,
        {
            ZIndex = 3,
            Position = UDim2.fromOffset(a2, a3),
            Size = UDim2.fromOffset(a4, a5),
        },
        u660[a6.State or "can"]
    )
    v2.Name = "C_" .. string.gsub(tostring(a6.Title or ""), "[^%w]", "")

    if a6.State == "off" then
        u22:Fade(0.45)
    end

    local v3 = 10

    if a6.Icon and a6.Icon ~= "" then
        v1 = a5 - 14
        icon(v2, a6.Icon, v1, UDim2.fromOffset(7, 7))

        v3 = v1 + 14
    end

    v1 = if a6.State ~= "off" then if a6.State ~= "on" then White else Gold else Dim
    local v4 = a6.Title or ""
    local v5 = a6.TitleSize or 17
    local v6 = {
        ZIndex = 4,
        Position = UDim2.fromOffset(v3, 7),
        Size = UDim2.fromOffset(a4 - v3 - (a6.TagW or 96), 26),
        TextColor3 = v1,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }

    words(v2, v4, v5, v6)

    if a6.Sub then
        words(
            v2,
            a6.Sub,
            13,
            {
                TextWrapped = true,
                ZIndex = 4,
                Position = UDim2.fromOffset(v3, 36),
                Size = UDim2.fromOffset(a4 - v3 - 12, a5 - 42),
                TextColor3 = if a6.State ~= "off" then Soft else Dim,
                TextYAlignment = Enum.TextYAlignment.Top,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }
        )
    end

    if a6.Tag then
        local Tag = a6.Tag
        v6 = {
            ZIndex = 5,
            Position = UDim2.fromOffset(a4 - (a6.TagW or 96) - 8, 7),
            Size = UDim2.fromOffset(a6.TagW or 96, 26),
            TextXAlignment = Enum.TextXAlignment.Right,
        }
        local TagColor = a6.TagColor or Gold
        v6.TextColor3 = TagColor

        words(v2, Tag, 15, v6)
    end

    clickable(
        v2,
        function() -- Line: 614; upvalues: a6 (val), u1302 (upval)
            if a6.OnHover then
                u1302 = true
                a6.OnHover()
            end

            if a6.OnClick then
                a6.OnClick()
            end
        end,
        function(a1) -- Line: 623; upvalues: u22 (val), a6 (val), u660 (upval)
            u22:Set(if a1 then "panel_lit" else if a6.State ~= "on" then u660[a6.State or "can"] else "panel_lit")

            if a1 and a6.OnHover then
                a6.OnHover()
            end
        end
    )

    return v2
end

local function section(a1, a2, a3) -- Line: 632; upvalues: words (val), ScrollingFrame (val), Dim (val), UIKit (val)
    words(
        ScrollingFrame,
        string.upper((tostring(a2 or ""))),
        22,
        {
            ZIndex = 4,
            Position = UDim2.fromOffset(4, a1),
            Size = UDim2.fromOffset(600, 34),
        }
    )

    if a3 then
        words(
            ScrollingFrame,
            a3,
            14,
            {
                ZIndex = 4,
                RichText = true,
                Position = UDim2.fromOffset(4, a1 + 36),
                Size = UDim2.fromOffset(1120, 22),
                TextColor3 = Dim,
            }
        )
    end

    UIKit.Rule(
        ScrollingFrame,
        {
            Kind = "r",
            Width = 1120,
            ZIndex = 4,
            Position = UDim2.fromOffset(4, a1 + (if not a3 then 38 else 64)),
        }
    )

    return a1 + (if not a3 then 50 else 76)
end

local u670 = {
    retired = "No longer in the game.",
    notechnique = "Your path has no technique.",
    unoffered = "Not offered.",
    energy = "Needs cursed energy.",
    needtechnique = "Needs a technique.",
    excluded = "Can't be taken with something you have.",
    unknown = "Unknown.",
    special = "Your special locks it out.",
}

local function tryLineage(a1, a2)
    -- Line: 659
    -- upvalues: u1255 (ref), u1241 (val), u670 (val), Ember (val), u1283 (val), Soft (val), u1285 (ref), settle (val)
    -- upvalues: render (ref)
    local perks, u158, u200, u222, v1, v2, v3, v4, v5
    local v6 = table.clone(u1255)
    v6.perks = table.clone(u1255.perks)
    v6.flaws = table.clone(u1255.flaws)

    if a1 == "clan" then
        u1255.clan = a2

        if a1 ~= "clan" and a1 ~= "path" and a1 ~= "technique" then
            settle()

            v1, v2, v3 = u1241.Check({
                clan = u1255.clan,
                path = u1255.path,
                technique = u1255.technique,
                perks = u1255.perks,
                flaws = u1255.flaws,
                special = u1255.special,
                awakened = u1255.awakened,
            })

            if not v1 then
                if v2 == "over" then
                    v4 = "That goes " .. (tostring(v3)) .. " points over. Take a flaw or drop something."
                    u1283.Text = v4
                    u1283.TextColor3 = Ember or Soft
                    u1285 = os.clock()
                    u200 = u1285

                    task.delay(
                        5,
                        function() -- Line: 499; upvalues: u1285 (upval), u200 (val), u1283 (upval)
                            if u1285 == u200 then
                                u1283.Text = ""
                            end
                        end
                    )
                elseif v2 == "flawcap" then
                    v4 = "Flaws only give " .. (tostring(u1241.Points.FlawCap)) .. " points."
                    u1283.Text = v4
                    u1283.TextColor3 = Ember or Soft
                    u1285 = os.clock()
                    u222 = u1285

                    task.delay(
                        5,
                        function() -- Line: 499; upvalues: u1285 (upval), u222 (val), u1283 (upval)
                            if u1285 == u222 then
                                u1283.Text = ""
                            end
                        end
                    )
                end
            end

            render()

            return
        end

        if a2 then
            v1, v2, v3 = u1241.Allowed(
                {
                    clan = u1255.clan,
                    path = u1255.path,
                    technique = u1255.technique,
                    perks = u1255.perks,
                    flaws = u1255.flaws,
                    special = u1255.special,
                    awakened = u1255.awakened,
                },
                a1,
                a2
            )

            if not v1 then
                u1255 = v6
                v5 = u670[v2] or tostring(v2)
                v4 = v5 .. (if not v3 then "" else " (" .. (tostring(v3)) .. ")")
                u1283.Text = v4
                u1283.TextColor3 = Ember or Soft
                u1285 = os.clock()
                u158 = u1285

                task.delay(
                    5,
                    function() -- Line: 499; upvalues: u1285 (upval), u158 (val), u1283 (upval)
                        if u1285 == u158 then
                            u1283.Text = ""
                        end
                    end
                )

                return
            end
        end

        settle()

        v1, v2, v3 = u1241.Check({
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        })

        if not v1 then
            if v2 == "over" then
                v4 = "That goes " .. (tostring(v3)) .. " points over. Take a flaw or drop something."
                u1283.Text = v4
                u1283.TextColor3 = Ember or Soft
                u1285 = os.clock()
                u200 = u1285

                task.delay(
                    5,
                    function() -- Line: 499; upvalues: u1285 (upval), u200 (val), u1283 (upval)
                        if u1285 == u200 then
                            u1283.Text = ""
                        end
                    end
                )
            elseif v2 == "flawcap" then
                v4 = "Flaws only give " .. (tostring(u1241.Points.FlawCap)) .. " points."
                u1283.Text = v4
                u1283.TextColor3 = Ember or Soft
                u1285 = os.clock()
                u222 = u1285

                task.delay(
                    5,
                    function() -- Line: 499; upvalues: u1285 (upval), u222 (val), u1283 (upval)
                        if u1285 == u222 then
                            u1283.Text = ""
                        end
                    end
                )
            end
        end

        render()

        return
    end

    if a1 == "path" then
        u1255.path = a2
        u1255.technique = nil

        if a1 ~= "clan" and a1 ~= "path" and a1 ~= "technique" then
            settle()

            v1, v2, v3 = u1241.Check({
                clan = u1255.clan,
                path = u1255.path,
                technique = u1255.technique,
                perks = u1255.perks,
                flaws = u1255.flaws,
                special = u1255.special,
                awakened = u1255.awakened,
            })

            if not v1 then
                if v2 == "over" then
                    v4 = "That goes " .. (tostring(v3)) .. " points over. Take a flaw or drop something."
                    u1283.Text = v4
                    u1283.TextColor3 = Ember or Soft
                    u1285 = os.clock()
                    u200 = u1285

                    task.delay(
                        5,
                        function() -- Line: 499; upvalues: u1285 (upval), u200 (val), u1283 (upval)
                            if u1285 == u200 then
                                u1283.Text = ""
                            end
                        end
                    )
                elseif v2 == "flawcap" then
                    v4 = "Flaws only give " .. (tostring(u1241.Points.FlawCap)) .. " points."
                    u1283.Text = v4
                    u1283.TextColor3 = Ember or Soft
                    u1285 = os.clock()
                    u222 = u1285

                    task.delay(
                        5,
                        function() -- Line: 499; upvalues: u1285 (upval), u222 (val), u1283 (upval)
                            if u1285 == u222 then
                                u1283.Text = ""
                            end
                        end
                    )
                end
            end

            render()

            return
        end

        if a2 then
            v1, v2, v3 = u1241.Allowed(
                {
                    clan = u1255.clan,
                    path = u1255.path,
                    technique = u1255.technique,
                    perks = u1255.perks,
                    flaws = u1255.flaws,
                    special = u1255.special,
                    awakened = u1255.awakened,
                },
                a1,
                a2
            )

            if not v1 then
                u1255 = v6
                v5 = u670[v2] or tostring(v2)
                v4 = v5 .. (if not v3 then "" else " (" .. (tostring(v3)) .. ")")
                u1283.Text = v4
                u1283.TextColor3 = Ember or Soft
                u1285 = os.clock()
                u158 = u1285

                task.delay(
                    5,
                    function() -- Line: 499; upvalues: u1285 (upval), u158 (val), u1283 (upval)
                        if u1285 == u158 then
                            u1283.Text = ""
                        end
                    end
                )

                return
            end
        end

        settle()

        v1, v2, v3 = u1241.Check({
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        })

        if not v1 then
            if v2 == "over" then
                v4 = "That goes " .. (tostring(v3)) .. " points over. Take a flaw or drop something."
                u1283.Text = v4
                u1283.TextColor3 = Ember or Soft
                u1285 = os.clock()
                u200 = u1285

                task.delay(
                    5,
                    function() -- Line: 499; upvalues: u1285 (upval), u200 (val), u1283 (upval)
                        if u1285 == u200 then
                            u1283.Text = ""
                        end
                    end
                )
            elseif v2 == "flawcap" then
                v4 = "Flaws only give " .. (tostring(u1241.Points.FlawCap)) .. " points."
                u1283.Text = v4
                u1283.TextColor3 = Ember or Soft
                u1285 = os.clock()
                u222 = u1285

                task.delay(
                    5,
                    function() -- Line: 499; upvalues: u1285 (upval), u222 (val), u1283 (upval)
                        if u1285 == u222 then
                            u1283.Text = ""
                        end
                    end
                )
            end
        end

        render()

        return
    end

    if a1 == "technique" then
        u1255.technique = a2

        if a1 ~= "clan" and a1 ~= "path" and a1 ~= "technique" then
            settle()

            v1, v2, v3 = u1241.Check({
                clan = u1255.clan,
                path = u1255.path,
                technique = u1255.technique,
                perks = u1255.perks,
                flaws = u1255.flaws,
                special = u1255.special,
                awakened = u1255.awakened,
            })

            if not v1 then
                if v2 == "over" then
                    v4 = "That goes " .. (tostring(v3)) .. " points over. Take a flaw or drop something."
                    u1283.Text = v4
                    u1283.TextColor3 = Ember or Soft
                    u1285 = os.clock()
                    u200 = u1285

                    task.delay(
                        5,
                        function() -- Line: 499; upvalues: u1285 (upval), u200 (val), u1283 (upval)
                            if u1285 == u200 then
                                u1283.Text = ""
                            end
                        end
                    )
                elseif v2 == "flawcap" then
                    v4 = "Flaws only give " .. (tostring(u1241.Points.FlawCap)) .. " points."
                    u1283.Text = v4
                    u1283.TextColor3 = Ember or Soft
                    u1285 = os.clock()
                    u222 = u1285

                    task.delay(
                        5,
                        function() -- Line: 499; upvalues: u1285 (upval), u222 (val), u1283 (upval)
                            if u1285 == u222 then
                                u1283.Text = ""
                            end
                        end
                    )
                end
            end

            render()

            return
        end

        if a2 then
            v1, v2, v3 = u1241.Allowed(
                {
                    clan = u1255.clan,
                    path = u1255.path,
                    technique = u1255.technique,
                    perks = u1255.perks,
                    flaws = u1255.flaws,
                    special = u1255.special,
                    awakened = u1255.awakened,
                },
                a1,
                a2
            )

            if not v1 then
                u1255 = v6
                v5 = u670[v2] or tostring(v2)
                v4 = v5 .. (if not v3 then "" else " (" .. (tostring(v3)) .. ")")
                u1283.Text = v4
                u1283.TextColor3 = Ember or Soft
                u1285 = os.clock()
                u158 = u1285

                task.delay(
                    5,
                    function() -- Line: 499; upvalues: u1285 (upval), u158 (val), u1283 (upval)
                        if u1285 == u158 then
                            u1283.Text = ""
                        end
                    end
                )

                return
            end
        end

        settle()

        v1, v2, v3 = u1241.Check({
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        })

        if not v1 then
            if v2 == "over" then
                v4 = "That goes " .. (tostring(v3)) .. " points over. Take a flaw or drop something."
                u1283.Text = v4
                u1283.TextColor3 = Ember or Soft
                u1285 = os.clock()
                u200 = u1285

                task.delay(
                    5,
                    function() -- Line: 499; upvalues: u1285 (upval), u200 (val), u1283 (upval)
                        if u1285 == u200 then
                            u1283.Text = ""
                        end
                    end
                )
            elseif v2 == "flawcap" then
                v4 = "Flaws only give " .. (tostring(u1241.Points.FlawCap)) .. " points."
                u1283.Text = v4
                u1283.TextColor3 = Ember or Soft
                u1285 = os.clock()
                u222 = u1285

                task.delay(
                    5,
                    function() -- Line: 499; upvalues: u1285 (upval), u222 (val), u1283 (upval)
                        if u1285 == u222 then
                            u1283.Text = ""
                        end
                    end
                )
            end
        end

        render()

        return
    end

    if a1 ~= "perk" and a1 ~= "flaw" then
        if a1 == "special" then
            u1255.special = if u1255.special ~= a2 then a2 else nil
        end

        if a1 ~= "clan" and a1 ~= "path" and a1 ~= "technique" then
            settle()

            v1, v2, v3 = u1241.Check({
                clan = u1255.clan,
                path = u1255.path,
                technique = u1255.technique,
                perks = u1255.perks,
                flaws = u1255.flaws,
                special = u1255.special,
                awakened = u1255.awakened,
            })

            if not v1 then
                if v2 == "over" then
                    v4 = "That goes " .. (tostring(v3)) .. " points over. Take a flaw or drop something."
                    u1283.Text = v4
                    u1283.TextColor3 = Ember or Soft
                    u1285 = os.clock()
                    u200 = u1285

                    task.delay(
                        5,
                        function() -- Line: 499; upvalues: u1285 (upval), u200 (val), u1283 (upval)
                            if u1285 == u200 then
                                u1283.Text = ""
                            end
                        end
                    )
                elseif v2 == "flawcap" then
                    v4 = "Flaws only give " .. (tostring(u1241.Points.FlawCap)) .. " points."
                    u1283.Text = v4
                    u1283.TextColor3 = Ember or Soft
                    u1285 = os.clock()
                    u222 = u1285

                    task.delay(
                        5,
                        function() -- Line: 499; upvalues: u1285 (upval), u222 (val), u1283 (upval)
                            if u1285 == u222 then
                                u1283.Text = ""
                            end
                        end
                    )
                end
            end

            render()

            return
        end

        if a2 then
            v1, v2, v3 = u1241.Allowed(
                {
                    clan = u1255.clan,
                    path = u1255.path,
                    technique = u1255.technique,
                    perks = u1255.perks,
                    flaws = u1255.flaws,
                    special = u1255.special,
                    awakened = u1255.awakened,
                },
                a1,
                a2
            )

            if not v1 then
                u1255 = v6
                v5 = u670[v2] or tostring(v2)
                v4 = v5 .. (if not v3 then "" else " (" .. (tostring(v3)) .. ")")
                u1283.Text = v4
                u1283.TextColor3 = Ember or Soft
                u1285 = os.clock()
                u158 = u1285

                task.delay(
                    5,
                    function() -- Line: 499; upvalues: u1285 (upval), u158 (val), u1283 (upval)
                        if u1285 == u158 then
                            u1283.Text = ""
                        end
                    end
                )

                return
            end
        end

        settle()

        v1, v2, v3 = u1241.Check({
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        })

        if not v1 then
            if v2 == "over" then
                v4 = "That goes " .. (tostring(v3)) .. " points over. Take a flaw or drop something."
                u1283.Text = v4
                u1283.TextColor3 = Ember or Soft
                u1285 = os.clock()
                u200 = u1285

                task.delay(
                    5,
                    function() -- Line: 499; upvalues: u1285 (upval), u200 (val), u1283 (upval)
                        if u1285 == u200 then
                            u1283.Text = ""
                        end
                    end
                )
            elseif v2 == "flawcap" then
                v4 = "Flaws only give " .. (tostring(u1241.Points.FlawCap)) .. " points."
                u1283.Text = v4
                u1283.TextColor3 = Ember or Soft
                u1285 = os.clock()
                u222 = u1285

                task.delay(
                    5,
                    function() -- Line: 499; upvalues: u1285 (upval), u222 (val), u1283 (upval)
                        if u1285 == u222 then
                            u1283.Text = ""
                        end
                    end
                )
            end
        end

        render()

        return
    end

    v2 = table.find(if a1 ~= "perk" then u1255.flaws else u1255.perks, a2)

    if v2 then
        table.remove(perks, v2)

        if a1 ~= "clan" and a1 ~= "path" and a1 ~= "technique" then
            settle()

            v1, v2, v3 = u1241.Check({
                clan = u1255.clan,
                path = u1255.path,
                technique = u1255.technique,
                perks = u1255.perks,
                flaws = u1255.flaws,
                special = u1255.special,
                awakened = u1255.awakened,
            })

            if not v1 then
                if v2 == "over" then
                    v4 = "That goes " .. (tostring(v3)) .. " points over. Take a flaw or drop something."
                    u1283.Text = v4
                    u1283.TextColor3 = Ember or Soft
                    u1285 = os.clock()
                    u200 = u1285

                    task.delay(
                        5,
                        function() -- Line: 499; upvalues: u1285 (upval), u200 (val), u1283 (upval)
                            if u1285 == u200 then
                                u1283.Text = ""
                            end
                        end
                    )
                elseif v2 == "flawcap" then
                    v4 = "Flaws only give " .. (tostring(u1241.Points.FlawCap)) .. " points."
                    u1283.Text = v4
                    u1283.TextColor3 = Ember or Soft
                    u1285 = os.clock()
                    u222 = u1285

                    task.delay(
                        5,
                        function() -- Line: 499; upvalues: u1285 (upval), u222 (val), u1283 (upval)
                            if u1285 == u222 then
                                u1283.Text = ""
                            end
                        end
                    )
                end
            end

            render()

            return
        end

        if a2 then
            v1, v2, v3 = u1241.Allowed(
                {
                    clan = u1255.clan,
                    path = u1255.path,
                    technique = u1255.technique,
                    perks = u1255.perks,
                    flaws = u1255.flaws,
                    special = u1255.special,
                    awakened = u1255.awakened,
                },
                a1,
                a2
            )

            if not v1 then
                u1255 = v6
                v5 = u670[v2] or tostring(v2)
                v4 = v5 .. (if not v3 then "" else " (" .. (tostring(v3)) .. ")")
                u1283.Text = v4
                u1283.TextColor3 = Ember or Soft
                u1285 = os.clock()
                u158 = u1285

                task.delay(
                    5,
                    function() -- Line: 499; upvalues: u1285 (upval), u158 (val), u1283 (upval)
                        if u1285 == u158 then
                            u1283.Text = ""
                        end
                    end
                )

                return
            end
        end

        settle()

        v1, v2, v3 = u1241.Check({
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        })

        if not v1 then
            if v2 == "over" then
                v4 = "That goes " .. (tostring(v3)) .. " points over. Take a flaw or drop something."
                u1283.Text = v4
                u1283.TextColor3 = Ember or Soft
                u1285 = os.clock()
                u200 = u1285

                task.delay(
                    5,
                    function() -- Line: 499; upvalues: u1285 (upval), u200 (val), u1283 (upval)
                        if u1285 == u200 then
                            u1283.Text = ""
                        end
                    end
                )
            elseif v2 == "flawcap" then
                v4 = "Flaws only give " .. (tostring(u1241.Points.FlawCap)) .. " points."
                u1283.Text = v4
                u1283.TextColor3 = Ember or Soft
                u1285 = os.clock()
                u222 = u1285

                task.delay(
                    5,
                    function() -- Line: 499; upvalues: u1285 (upval), u222 (val), u1283 (upval)
                        if u1285 == u222 then
                            u1283.Text = ""
                        end
                    end
                )
            end
        end

        render()

        return
    end

    v3, v4, v5 = u1241.Allowed(
        {
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        },
        a1,
        a2
    )

    if not v3 then
        local v7 = u670[v4] or tostring(v4)
        local v8 = v7 .. (if not v5 then "" else " (" .. (tostring(v5)) .. ")")
        u1283.Text = v8
        u1283.TextColor3 = Ember or Soft
        u1285 = os.clock()
        local u90 = u1285

        task.delay(
            5,
            function() -- Line: 499; upvalues: u1285 (upval), u90 (val), u1283 (upval)
                if u1285 == u90 then
                    u1283.Text = ""
                end
            end
        )

        return
    end

    table.insert(perks, a2)

    if a1 ~= "clan" and a1 ~= "path" and a1 ~= "technique" then
        settle()

        v1, v2, v3 = u1241.Check({
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        })

        if not v1 then
            if v2 == "over" then
                v4 = "That goes " .. (tostring(v3)) .. " points over. Take a flaw or drop something."
                u1283.Text = v4
                u1283.TextColor3 = Ember or Soft
                u1285 = os.clock()
                u200 = u1285

                task.delay(
                    5,
                    function() -- Line: 499; upvalues: u1285 (upval), u200 (val), u1283 (upval)
                        if u1285 == u200 then
                            u1283.Text = ""
                        end
                    end
                )
            elseif v2 == "flawcap" then
                v4 = "Flaws only give " .. (tostring(u1241.Points.FlawCap)) .. " points."
                u1283.Text = v4
                u1283.TextColor3 = Ember or Soft
                u1285 = os.clock()
                u222 = u1285

                task.delay(
                    5,
                    function() -- Line: 499; upvalues: u1285 (upval), u222 (val), u1283 (upval)
                        if u1285 == u222 then
                            u1283.Text = ""
                        end
                    end
                )
            end
        end

        render()

        return
    end

    if a2 then
        v1, v2, v3 = u1241.Allowed(
            {
                clan = u1255.clan,
                path = u1255.path,
                technique = u1255.technique,
                perks = u1255.perks,
                flaws = u1255.flaws,
                special = u1255.special,
                awakened = u1255.awakened,
            },
            a1,
            a2
        )

        if not v1 then
            u1255 = v6
            v5 = u670[v2] or tostring(v2)
            v4 = v5 .. (if not v3 then "" else " (" .. (tostring(v3)) .. ")")
            u1283.Text = v4
            u1283.TextColor3 = Ember or Soft
            u1285 = os.clock()
            u158 = u1285

            task.delay(
                5,
                function() -- Line: 499; upvalues: u1285 (upval), u158 (val), u1283 (upval)
                    if u1285 == u158 then
                        u1283.Text = ""
                    end
                end
            )

            return
        end
    end

    settle()

    v1, v2, v3 = u1241.Check({
        clan = u1255.clan,
        path = u1255.path,
        technique = u1255.technique,
        perks = u1255.perks,
        flaws = u1255.flaws,
        special = u1255.special,
        awakened = u1255.awakened,
    })

    if not v1 then
        if v2 == "over" then
            v4 = "That goes " .. (tostring(v3)) .. " points over. Take a flaw or drop something."
            u1283.Text = v4
            u1283.TextColor3 = Ember or Soft
            u1285 = os.clock()
            u200 = u1285

            task.delay(
                5,
                function() -- Line: 499; upvalues: u1285 (upval), u200 (val), u1283 (upval)
                    if u1285 == u200 then
                        u1283.Text = ""
                    end
                end
            )
        elseif v2 == "flawcap" then
            v4 = "Flaws only give " .. (tostring(u1241.Points.FlawCap)) .. " points."
            u1283.Text = v4
            u1283.TextColor3 = Ember or Soft
            u1285 = os.clock()
            u222 = u1285

            task.delay(
                5,
                function() -- Line: 499; upvalues: u1285 (upval), u222 (val), u1283 (upval)
                    if u1285 == u222 then
                        u1283.Text = ""
                    end
                end
            )
        end
    end

    render()
end

local function lineageInfo(a1, a2, a3, a4, a5)
    -- Line: 708
    -- upvalues: infoText (val), Gold (val), Sky (val), Soft (val), White (val)
    return function()
        -- Line: 709
        -- upvalues: infoText (upval), a1 (val), Gold (upval), a2 (val), Sky (upval), a4 (val), Soft (upval), a3 (val)
        -- upvalues: White (upval), a5 (val)
        infoText(string.upper((tostring(a1 or ""))), 24, Gold, 1)

        if a2 and a2 ~= "" then
            infoText(a2, 15, Sky, 2)
        end

        if a4 then
            infoText(a4, 15, Soft, 3)
        end

        if a3 and a3 ~= "" then
            infoText(tostring(a3 or ""):gsub("<[^>]->", ""), 16, White, 4)
        end

        if a5 then
            infoText(a5, 15, Soft, 5, true)
        end
    end
end

local function renderIdentity()
    -- Line: 726
    -- upvalues: u1255 (ref), u1241 (val), card (val), ScrollingFrame (val), u241 (val), Gold (val), tryLineage (val)
    -- upvalues: u670 (val), infoText (val), Sky (val), Soft (val), White (val), u1300 (ref), clear (val)
    -- upvalues: ScrollingFrame_2 (val), u1302 (ref), u1291 (val), section (val), u95 (val)
    local v1, v2, v3, v4, v5, v6
    local u376 = {}
    u376.clan = u1255.clan
    u376.path = u1255.path
    u376.technique = u1255.technique
    u376.perks = u1255.perks
    u376.flaws = u1255.flaws
    u376.special = u1255.special
    u376.awakened = u1255.awakened
    local u15 = 0

    local function grid(a1, a2, a3, a4)
        -- Line: 729
        -- upvalues: u1241 (upval), u376 (val), u15 (ref), card (upval), ScrollingFrame (upval), u241 (upval)
        -- upvalues: Gold (upval), tryLineage (upval), u670 (upval), infoText (upval), Sky (upval), Soft (upval)
        -- upvalues: White (upval), u1300 (upval), clear (upval), ScrollingFrame_2 (upval), u1302 (upval), u1291 (upval)
        local Boon, v1, v2, v3, v4, v5, v6, v7
        local v8 = 0
        local v9 = nil
        local v10 = nil
        local v11, v12 = a3, a4

        for i, j in a2, v9, v10 do
            local u24 = v11[j]

            if u24 and not u24.Retired then
                v1 = v12(j)
                local u40 = true
                local u41 = nil

                if not v1 then
                    v2, v3 = u1241.Allowed(u376, a1, j)
                    u40 = v2
                    u41 = v3
                end

                local u49 = u1241.CostOf(u376, a1, j)
                v3 = if a1 ~= "flaw" then
                    if not u49 then "FREE" else if not (u49 > 0) then "FREE" else tostring(u49)
                else
                    "+" .. tostring(u24.Gain or 0)
                Boon = u24.Boon or u24.Text or u24.Blurb or ""

                if a1 == "clan" and u24.Flaw and u24.Flaw ~= "" then
                    Boon = (tostring(u24.Boon or "")) .. "   " .. tostring(u24.Flaw)
                end

                v4 = v8 % 3 * 380
                v5 = u15 + math.floor(v8 / 3) * 114
                v6 = card
                v7 = {
                    Title = u24.Name or j,
                    Sub = tostring(Boon or ""):gsub("<[^>]->", ""),
                    Tag = v3,
                    TagColor = if a1 ~= "flaw" then Gold else u241,
                    State = if not v1 then if not u40 then "off" else "can" else "on",
                    OnClick = function() -- Line: 760; upvalues: tryLineage (upval), a1 (val), j (val)
                        tryLineage(a1, j)
                    end,
                    OnHover = function()
                        -- Line: 763
                        -- upvalues: a1 (val), u1241 (upval), j (val), u24 (val), u40 (ref), u41 (ref), u670 (upval)
                        -- upvalues: u49 (val), infoText (upval), Gold (upval), Sky (upval), Soft (upval), White (upval)
                        -- upvalues: u1300 (upval), clear (upval), ScrollingFrame_2 (upval), u1302 (upval)
                        -- upvalues: u1291 (upval)
                        local v1
                        local u62 = nil

                        if a1 == "clan" then
                            v1 = u1241.KinText(j)
                            u62 = (if not u24.Flaw then
                                ""
                            else
                                "Flaw: " .. (tostring(u24.Flaw)) .. "\n")
                                .. (if not v1 then "" else "Kin: " .. v1)
                        elseif a1 == "path" then
                            u62 = "Gives: "
                                .. (tostring(u24.Boon or ""))
                                    .. "\nCosts you: " .. tostring(u24.Flaw or "")
                        elseif a1 == "technique" then
                            u62 = "Rarity: " .. tostring(u24.Rarity or "")
                        end

                        if not u40 and u41 then
                            local v2 = u670[u41] or tostring(u41)
                            u62 = (u62 or "") .. "\n<font color=\"#E26856\">" .. v2 .. "</font>"
                        end

                        local Name = u24.Name

                        if not Name then
                            Name = j
                        end

                        local u72 = string.upper((tostring(a1 or "")))
                        local Blurb = u24.Blurb

                        if not Blurb then
                            Blurb = u24.Text
                        end

                        local u90 = if a1 ~= "flaw" then
                            "Costs " .. (tostring(u49)) .. " points"
                        else
                            "Gives " .. (tostring(u24.Gain)) .. " points"

                        function v1()
                            -- Line: 709
                            -- upvalues: infoText (upval), Name (val), Gold (upval), u72 (val), Sky (upval), u90 (val)
                            -- upvalues: Soft (upval), Blurb (val), White (upval), u62 (val)
                            infoText(string.upper((tostring(Name or ""))), 24, Gold, 1)

                            if u72 and u72 ~= "" then
                                infoText(u72, 15, Sky, 2)
                            end

                            if u90 then
                                infoText(u90, 15, Soft, 3)
                            end

                            if Blurb and Blurb ~= "" then
                                infoText(tostring(Blurb or ""):gsub("<[^>]->", ""), 16, White, 4)
                            end

                            if u62 then
                                infoText(u62, 15, Soft, 5, true)
                            end
                        end

                        u1300 = v1

                        clear(ScrollingFrame_2)

                        if v1 then
                            v1()
                        end

                        if u1302 then
                            u1291.Visible = true
                            u1302 = false
                        end
                    end,
                }

                v6(ScrollingFrame, v4, v5, 368, 104, v7)

                v8 = v8 + 1
            end
        end

        return u15 + math.ceil(v8 / 3) * 114 + 18
    end

    local v7 = "Points: <font color=\"#E8C882\">"
        .. (tostring((u1241.Left(u376))))
            .. "</font> left of "
                .. (tostring((u1241.Budget(u376))))
                    .. " ("
                        .. (tostring(u1241.Points.Budget))
                            .. " + flaws up to " .. (tostring(u1241.Points.FlawCap)) .. ")"
    u15 = (section(u15, "Clan", v7))
    local v8 = {}

    for i, j in u1241.Basic or {} do
        table.insert(v8, j)
    end

    for k, n in u1241.BigThree or {} do
        table.insert(v8, n)
    end

    u15 = grid(
        "clan",
        v8,
        u1241.Clans,
        function(a1) -- Line: 794; upvalues: u1255 (upval)
            return (u1255.clan or "None") == a1
        end
    )
    u15 = (section(u15, "Path"))
    u15 = grid(
        "path",
        u1241.PathOrder,
        u1241.Paths,
        function(a1) -- Line: 798; upvalues: u1255 (upval)
            return u1255.path == a1
        end
    )
    v8 = u1241.Paths[u1255.path]

    if v8 and v8.Technique then
        u15 = (section(u15, "Cursed technique"))
        u15 = grid(
            "technique",
            u1241.TechniqueOrder,
            u1241.Techniques,
            function(a1) -- Line: 804; upvalues: u1255 (upval)
                return u1255.technique == a1
            end
        )
    end

    u15 = (section(u15, "Perks"))
    u15 = grid(
        "perk",
        u1241.PerkOrder,
        u1241.Perks,
        function(a1) -- Line: 809; upvalues: u1255 (upval)
            return table.find(u1255.perks, a1) ~= nil
        end
    )
    u15 = (section(u15, "Flaws", "Each one gives points back - and is a real handicap."))
    u15 = grid(
        "flaw",
        u1241.FlawOrder,
        u1241.Flaws,
        function(a1) -- Line: 813; upvalues: u1255 (upval)
            return table.find(u1255.flaws, a1) ~= nil
        end
    )
    u15 = section(u15, "Special", "Rolled in the menu - pick the one you'd build around.")
    v8 = 0
    local v9 = nil
    local v10 = nil

    for m, i5 in u95.Order, v9, v10 do
        local u183 = u95.Get(i5)

        if u183 then
            local u368 = nil

            for i6, i7 in u95.Tiers do
                if i7.Id == u183.Tier then
                    u368 = i7
                end
            end

            u202, u203 = u95.Fits(u376, i5)
            v1 = u1255.special == i5
            local u214 = u95.CardText(i5, u1255.life)
            v2 = v8 % 3 * 380
            v5 = v8 / 3
            v3 = u15 + math.floor(v5) * 114
            v4 = card
            v6 = {
                Title = u183.Name or i5,
                Sub = tostring(u214 or "" or ""):gsub("<[^>]->", ""),
            }
            v6.Tag = u368 and u368.Name or ""
            v6.TagColor = u368 and u368.Color or Gold
            v6.State = if not v1 then if not u202 then "off" else "can" else "on"

            function v6.OnClick() -- Line: 840; upvalues: tryLineage (upval), i5 (val)
                tryLineage("special", i5)
            end

            function v6.OnHover()
                -- Line: 843
                -- upvalues: u95 (upval), i5 (val), u183 (val), u368 (ref), u214 (val), u202 (val), u203 (val)
                -- upvalues: infoText (upval), Gold (upval), Sky (upval), Soft (upval), White (upval), u1300 (upval)
                -- upvalues: clear (upval), ScrollingFrame_2 (upval), u1302 (upval), u1291 (upval)
                local Name_2
                local v1 = u95.LockLine(i5)
                local Name = u183.Name

                if not Name then
                    Name = i5
                end

                if not u368 then
                    Name_2 = ""
                else
                    Name_2 = u368.Name

                    if not Name_2 then
                        Name_2 = ""
                    end
                end

                local u11 = u214
                local u33 = (v1 or "")
                    .. (if u202 then
                        ""
                    else
                        "\n<font color=\"#E26856\">Doesn't fit this build"
                            .. (if not u203 then "" else ": " .. tostring(u203)) .. "</font>")
                local u34 = nil

                local function v2()
                    -- Line: 709
                    -- upvalues: infoText (upval), Name (val), Gold (upval), Name_2 (val), Sky (upval), u34 (val)
                    -- upvalues: Soft (upval), u11 (val), White (upval), u33 (val)
                    infoText(string.upper((tostring(Name or ""))), 24, Gold, 1)

                    if Name_2 and Name_2 ~= "" then
                        infoText(Name_2, 15, Sky, 2)
                    end

                    if u34 then
                        infoText(u34, 15, Soft, 3)
                    end

                    if u11 and u11 ~= "" then
                        infoText(tostring(u11 or ""):gsub("<[^>]->", ""), 16, White, 4)
                    end

                    if u33 then
                        infoText(u33, 15, Soft, 5, true)
                    end
                end

                u1300 = v2

                clear(ScrollingFrame_2)

                if v2 then
                    v2()
                end

                if u1302 then
                    u1291.Visible = true
                    u1302 = false
                end
            end

            v4(ScrollingFrame, v2, v3, 368, 104, v6)

            v8 = v8 + 1
        end
    end

    local v11 = (math.ceil(v8 / 3)) * 114 + 18
    u15 = u15 + v11

    return u15
end

local u683 = {
    Strength = "Physical blows, carrying, grabs.",
    Defense = "Health and damage taken.",
    Agility = "Run, dash, and how fast you recover.",
    Intelligence = "EXP, grade EXP, sensing.",
    Output = "Technique damage and its tier (101 STRONG, 201 FINAL). Gates Maximum Output upgrades.",
    Barrier = "Veils, Simple Domain, Domain Expansion (100 incomplete, 200 closed, 300 open).",
    Reserves = "Your cursed energy pool.",
}

local function renderStats()
    -- Line: 866
    -- upvalues: section (val), Sorcerer (val), words (val), ScrollingFrame (val), u1255 (ref), Gold (val), Sky (val)
    -- upvalues: button (val), u272 (val), settle (val), render (ref), Stats (val), u1241 (val), box (val), u683 (val)
    -- upvalues: Dim (val), Ember (val)
    local CapOf, CapPerGrade_2, CapPerGrade_3, err_12, err_13, success_12, success_13, v1, v2, v3, v4
    local concat = table.concat
    local v5 = {}
    local v6 = nil

    for i, j in Sorcerer.GradeAt, nil, v6 do
        table.insert(v5, (tostring(j)) .. " " .. Sorcerer.Grades[i + 1])
    end

    local v7 = section(0, "Curse level", "Grade comes with the level (Curse " .. (concat(v5, ", ")) .. ").")
    words(
        ScrollingFrame,
        "CURSE " .. u1255.level,
        30,
        {
            ZIndex = 4,
            Position = UDim2.fromOffset(4, v7),
            Size = UDim2.fromOffset(220, 40),
            TextColor3 = Gold,
        }
    )

    local Grades = Sorcerer.Grades
    local v8 = 1

    for k, n in Sorcerer.GradeAt do
        if n <= u1255.level then
            v8 = k + 1
        end
    end

    words(
        ScrollingFrame,
        string.upper((tostring(Grades[math.min(v8, #Sorcerer.Grades)] or ""))),
        20,
        {
            ZIndex = 4,
            Position = UDim2.fromOffset(230, v7 + 6),
            Size = UDim2.fromOffset(260, 30),
            TextColor3 = Sky,
        }
    )

    local v9 = 500
    local v10 = {-10, -1, 1, 10}
    local v11 = nil
    local v12 = nil

    for m, i5 in v10, v11, v12 do
        button(
            ScrollingFrame,
            (if not (i5 > 0) then "" else "+") .. tostring(i5),
            v9,
            v7 + 2,
            66,
            "neutral",
            function() -- Line: 878; upvalues: u1255 (upval), i5 (val), u272 (upval), settle (upval), render (upval)
                u1255.level = math.clamp(u1255.level + i5, 1, u272)
                settle()
                render()
            end
        )

        v9 = v9 + 74
    end

    v10 = {1, 10, 20, 30, 40, 50, 60}
    v11 = nil
    v12 = nil

    for i6, i7 in v10, v11, v12 do
        v6 = tostring(i7)
        v3 = if u1255.level ~= i7 then "neutral" else "ok"

        button(
            ScrollingFrame,
            v6,
            v9,
            v7 + 2,
            52,
            v3,
            function() -- Line: 886; upvalues: u1255 (upval), i7 (val), settle (upval), render (upval)
                u1255.level = i7
                settle()
                render()
            end
        )

        v9 = v9 + 58
    end

    v7 = v7 + 60
    v10 = (Sorcerer.StartingPoints or 5) + (Sorcerer.PointsPerLevel or 17) * (u1255.level - 1)
    v11 = 0

    for i8, i9 in Stats do
        v11 = v11 + (u1255.stats[i9] or 0)
    end

    v6 = tostring(v10 - v11)
    local v13 = tostring(v10)
    v3 = tostring(Sorcerer.StartingPoints)
    local v14 = tostring(Sorcerer.PointsPerLevel)
    local CapPerGrade = Sorcerer.CapPerGrade
    v9 = 1

    for i10, i11 in Sorcerer.GradeAt do
        if i11 <= u1255.level then
            v9 = i10 + 1
        end
    end

    local v15 = tostring(CapPerGrade * (math.min(v9, #Sorcerer.Grades)))
    local Grades_4 = Sorcerer.Grades
    local v16 = 1

    for i12, i13 in Sorcerer.GradeAt do
        if i13 <= u1255.level then
            v16 = i12 + 1
        end
    end

    v7 = section(v7, "Stats", "Points: <font color=\"#E8C882\">" .. v6 .. "</font> left of " .. v13 .. " (" .. v3 .. " + " .. v14 .. " a level). Cap " .. v15 .. " at " .. Grades_4[math.min(v16, #Sorcerer.Grades)] .. ".")
    local success, err = pcall(
        u1241.Mods,
        {
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        }
    )
    v11 = if not success then {} else if not err then {} else err
    local v17 = nil
    v5 = nil

    for i14, i15 in Stats, v17, v5 do
        CapOf = u1241.CapOf
        v13 = {
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        }
        CapPerGrade_2 = Sorcerer.CapPerGrade
        v15 = 1

        for i16, i17 in Sorcerer.GradeAt do
            if i17 <= u1255.level then
                v15 = i16 + 1
            end
        end

        v3 = CapPerGrade_2 * (math.min(v15, #Sorcerer.Grades))
        success_12, err_12 = pcall(CapOf, v13, i15, v3)

        if not success_12 then
            CapPerGrade_3 = Sorcerer.CapPerGrade
            v4 = 1

            for i18, i19 in Sorcerer.GradeAt do
                if i19 <= u1255.level then
                    v4 = i18 + 1
                end
            end

            u1240 = CapPerGrade_3 * math.min(v4, #Sorcerer.Grades)
        else
            local u1240 = err_12
        end

        success_13, err_13 = pcall(
            u1241.Starts,
            {
                clan = u1255.clan,
                path = u1255.path,
                technique = u1255.technique,
                perks = u1255.perks,
                flaws = u1255.flaws,
                special = u1255.special,
                awakened = u1255.awakened,
            }
        )
        v6 = (success_13 and err_13 and err_13[i15] or 0) + (u1255.stats[i15] or 0)
        v1 = v11[i15] or 0
        v13 = box(
            ScrollingFrame,
            {
                ZIndex = 3,
                Name = "S_" .. i15,
                Position = UDim2.fromOffset(0, v7),
                Size = UDim2.fromOffset(1120, 84),
            }
        )

        words(
            v13,
            string.upper((tostring(i15 or ""))),
            20,
            {
                ZIndex = 4,
                Position = UDim2.fromOffset(14, 8),
                Size = UDim2.fromOffset(200, 30),
            }
        )

        words(
            v13,
            u683[i15] or "",
            13,
            {
                TextWrapped = true,
                ZIndex = 4,
                Position = UDim2.fromOffset(14, 42),
                Size = UDim2.fromOffset(410, 36),
                TextYAlignment = Enum.TextYAlignment.Top,
                TextColor3 = Dim,
            }
        )

        words(
            v13,
            (tostring(v6)) .. (if v1 == 0 then "" else string.format("  <font color=\"%s\">%+d</font>", if not (v1 > 0) then "#E26856" else "#A4D494", v1)) .. "  <font color=\"#B0AAA0\">/ " .. (tostring(u1240)) .. "</font>",
            20,
            {
                RichText = true,
                ZIndex = 4,
                Position = UDim2.fromOffset(440, 8),
                Size = UDim2.fromOffset(240, 30),
            }
        )

        v3 = {
            BackgroundTransparency = 0,
            ZIndex = 4,
            Position = UDim2.fromOffset(440, 50),
            Size = UDim2.fromOffset(240, 10),
            BackgroundColor3 = Color3.fromRGB(50, 46, 58),
        }
        v2 = Instance.new("Frame")
        v2.BackgroundTransparency = 1
        v2.BorderSizePixel = 0

        for i20, i21 in v3 or {} do
            v2[i20] = i21
        end

        v2.Parent = v13
        v3 = {
            BackgroundTransparency = 0,
            ZIndex = 5,
            Size = UDim2.fromScale(if not (u1240 > 0) then 0 else math.clamp(v6 / u1240, 0, 1), 1),
            BackgroundColor3 = if not (u1240 <= 0) then Gold else Dim,
        }
        v1 = Instance.new("Frame")
        v1.BackgroundTransparency = 1
        v1.BorderSizePixel = 0
        v4 = v3 or {}
        v14 = nil

        for i22, i23 in v4, v14 do
            v1[i22] = i23
        end

        v1.Parent = v2

        if not (u1240 <= 0) then
            v2 = 700
            v3 = {-10, -1, 1, 10}
            v4 = nil
            v14 = nil

            for i24, i25 in v3, v4, v14 do
                button(
                    v13,
                    (if not (i25 > 0) then "" else "+") .. tostring(i25),
                    v2,
                    24,
                    62,
                    "neutral",
                    function()
                        -- Line: 914
                        -- upvalues: u1240 (val), i15 (val), u1241 (upval), u1255 (upval), Sorcerer (upval)
                        -- upvalues: Stats (upval), i25 (val), render (upval)
                        local success, err = pcall(
                            u1241.Starts,
                            {
                                clan = u1255.clan,
                                path = u1255.path,
                                technique = u1255.technique,
                                perks = u1255.perks,
                                flaws = u1255.flaws,
                                special = u1255.special,
                                awakened = u1255.awakened,
                            }
                        )
                        local v1 = u1240 - (success and err and err[i15] or 0)
                        local v2 = (Sorcerer.StartingPoints or 5)
                            + (Sorcerer.PointsPerLevel or 17) * (u1255.level - 1)
                        local v3 = 0

                        for i, j in Stats do
                            v3 = v3 + (u1255.stats[j] or 0)
                        end

                        local v4 = v2 - v3
                        v2 = u1255.stats[i15] or 0
                        v3 = math.clamp(v2 + i25, 0, v1)

                        if v2 < v3 then
                            v3 = math.min(v3, v2 + v4)
                        end

                        u1255.stats[i15] = v3
                        render()
                    end
                )

                v2 = v2 + 68
            end

            button(
                v13,
                "MAX",
                v2,
                24,
                62,
                "ok",
                function()
                    -- Line: 927
                    -- upvalues: u1240 (val), i15 (val), u1241 (upval), u1255 (upval), Sorcerer (upval), Stats (upval)
                    -- upvalues: render (upval)
                    local success, err = pcall(
                        u1241.Starts,
                        {
                            clan = u1255.clan,
                            path = u1255.path,
                            technique = u1255.technique,
                            perks = u1255.perks,
                            flaws = u1255.flaws,
                            special = u1255.special,
                            awakened = u1255.awakened,
                        }
                    )
                    local v1 = u1240 - (success and err and err[i15] or 0)
                    local v2 = (Sorcerer.StartingPoints or 5)
                        + (Sorcerer.PointsPerLevel or 17) * (u1255.level - 1)
                    local v3 = 0

                    for i, j in Stats do
                        v3 = v3 + (u1255.stats[j] or 0)
                    end

                    local v4 = v2 - v3
                    v2 = u1255.stats[i15] or 0
                    u1255.stats[i15] = (math.min(v1, v2 + v4))

                    render()
                end
            )

            button(
                v13,
                "0",
                v2 + 68,
                24,
                50,
                "no",
                function() -- Line: 934; upvalues: u1255 (upval), i15 (val), render (upval)
                    u1255.stats[i15] = 0
                    render()
                end
            )
        else
            words(
                v13,
                "LOCKED BY YOUR PATH",
                15,
                {
                    ZIndex = 4,
                    Position = UDim2.fromOffset(720, 20),
                    Size = UDim2.fromOffset(380, 24),
                    TextColor3 = Ember,
                }
            )
        end

        v7 = v7 + 92
    end

    v7 = v7 + 10
    local success_2, err_2 = pcall(
        u1241.Starts,
        {
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        }
    )
    v12 = (success_2 and err_2 and err_2.Output or 0) + (u1255.stats.Output or 0)
    local success_3, err_3 = pcall(
        u1241.Mods,
        {
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        }
    )
    v11 = v12 + ((if not success_3 then {} else if not err_3 then {} else err_3).Output or 0)
    v12 = 1

    for i26, i27 in Sorcerer.TierAt do
        if i27 <= v11 then
            v12 = i26 + 1
        end
    end

    local Health = Sorcerer.Health
    v1 = 1

    for i28, i29 in Sorcerer.GradeAt do
        if i29 <= u1255.level then
            v1 = i28 + 1
        end
    end

    v17 = Health[math.min(v1, #Sorcerer.Grades)] or 100
    v7 = section(v7, "What it comes to")
    local format = string.format
    local Grades_7 = Sorcerer.Grades
    v14 = 1

    for i30, i31 in Sorcerer.GradeAt do
        if i31 <= u1255.level then
            v14 = i30 + 1
        end
    end

    v13 = Grades_7[math.min(v14, #Sorcerer.Grades)]
    v2 = Sorcerer.TierNames[v12] or "?"
    local success_4, err_4 = pcall(
        u1241.Starts,
        {
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        }
    )
    v14 = (success_4 and err_4 and err_4.Barrier or 0) + (u1255.stats.Barrier or 0)
    local success_5, err_5 = pcall(
        u1241.Mods,
        {
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        }
    )
    v4 = v14 + ((if not success_5 then {} else if not err_5 then {} else err_5).Barrier or 0)
    local success_6, err_6 = pcall(
        u1241.Starts,
        {
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        }
    )
    v15 = (success_6 and err_6 and err_6.Barrier or 0) + (u1255.stats.Barrier or 0)
    local success_7, err_7 = pcall(
        u1241.Mods,
        {
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        }
    )

    if not (300
        <= v15 + ((if not success_7 then {} else if not err_7 then {} else err_7).Barrier or 0)) then
        local success_8, err_8 = pcall(
            u1241.Starts,
            {
                clan = u1255.clan,
                path = u1255.path,
                technique = u1255.technique,
                perks = u1255.perks,
                flaws = u1255.flaws,
                special = u1255.special,
                awakened = u1255.awakened,
            }
        )
        v15 = (success_8 and err_8 and err_8.Barrier or 0) + (u1255.stats.Barrier or 0)
        local success_9, err_9 = pcall(
            u1241.Mods,
            {
                clan = u1255.clan,
                path = u1255.path,
                technique = u1255.technique,
                perks = u1255.perks,
                flaws = u1255.flaws,
                special = u1255.special,
                awakened = u1255.awakened,
            }
        )

        if not (200
            <= v15 + ((if not success_9 then {} else if not err_9 then {} else err_9).Barrier or 0)) then
            local success_10, err_10 = pcall(
                u1241.Starts,
                {
                    clan = u1255.clan,
                    path = u1255.path,
                    technique = u1255.technique,
                    perks = u1255.perks,
                    flaws = u1255.flaws,
                    special = u1255.special,
                    awakened = u1255.awakened,
                }
            )
            v15 = (success_10 and err_10 and err_10.Barrier or 0)
                + (u1255.stats.Barrier or 0)
            local success_11, err_11 = pcall(
                u1241.Mods,
                {
                    clan = u1255.clan,
                    path = u1255.path,
                    technique = u1255.technique,
                    perks = u1255.perks,
                    flaws = u1255.flaws,
                    special = u1255.special,
                    awakened = u1255.awakened,
                }
            )
            v14 = if not (100
                <= v15
                    + ((if not success_11 then {} else if not err_11 then {} else err_11).Barrier or 0)) then
                "no domain"
            else
                "incomplete domain (needs a room)"
        else
            v14 = "closed domain anywhere"
        end
    else
        v14 = "open domain"
    end

    words(
        ScrollingFrame,
        format("Base health %d at %s.   Technique tier: %s (Output %d).   Barrier %d: %s.", v17, v13, v2, v11, v4, v14),
        16,
        {
            TextWrapped = true,
            ZIndex = 4,
            Position = UDim2.fromOffset(4, v7),
            Size = UDim2.fromOffset(1120, 50),
        }
    )

    return v7 + 60
end

local u689 = {
    owned = "Owned.",
    given = "Your special gives it.",
    later = "Not in the game yet.",
    technique = "Another technique's.",
    noenergy = "Needs cursed energy.",
    nodomain = "Needs Domain Expansion.",
    curse = "Needs a higher Curse level.",
    output = "Needs more Output.",
    needs = "Needs another node first.",
    cp = "Not enough Curse Points.",
    clan = "Clan only.",
    bond = "Needs a closer bond with Rika.",
    ritual = "Tame its shikigami first (PROGRESS).",
    node = "Learn the move first.",
    forked = "Another upgrade holds this tier.",
    special = "Its Specialization is taken.",
    tiered = "A tier pick shuts its Specialization.",
    tier = "Pick the tier below first.",
    pair = "Goes with an upgrade you don't have.",
    slots = "Every keystone slot is full.",
    tags = "Needs more of its tags.",
    unknown = "Unknown.",
}

local function whyTree(a1, a2, a3) -- Line: 988; upvalues: u689 (val), u115 (val)
    local v1 = u689[a1] or tostring(a1)

    if a1 == "curse" and a2 then
        return "Needs Curse "
            .. (tostring(a2.Curse or u115.KeyCurse and u115.KeyCurse(a2) or "?"))
                .. "."
    end

    if a1 == "output" and a2 then
        local success, err = pcall(u115.OutputNeeded, a2, a3)
        return "Needs Output " .. (tostring(if not success then a2.Output else err)) .. "."
    end

    if a1 == "needs" and a2 and a2.Needs then
        local v2
        local v3 = {}
        local v4 = nil
        local v5 = nil

        for i, j in a2.Needs, v4, v5 do
            v2 = u115.ById[j]
            table.insert(v3, v2 and nodeName(v2) or j)
        end

        return "Needs " .. (table.concat(v3, ", ")) .. "."
    end

    if a1 == "clan" and a2 and a2.Clans then
        return "Clan only: " .. (table.concat(a2.Clans, ", ")) .. "."
    end

    if a1 == "bond" and a2 and a2.Bond then
        return "Needs Rika's bond at " .. (tostring(a2.Bond)) .. "."
    end

    if a1 == "ritual" and a2 and a2.Ritual then
        v1 = "Tame " .. (tostring(a2.Ritual)) .. " first (PROGRESS)."
    end

    return v1
end

local function nodeName_2(a1) -- Line: 1012; upvalues: u115 (val), u1255 (ref)
    if a1.Name then
        return a1.Name
    end

    local success, err = pcall(u115.SkillOf, a1, u1255.technique)

    if success and err then
        return err
    end

    return a1.Id
end

local function nodePage(a1) -- Line: 1019; upvalues: u115 (val), u1255 (ref), u215 (val)
    local Name

    if not a1.Name then
        local success, err = pcall(u115.SkillOf, a1, u1255.technique)
        Name = if not success then a1.Id else if not err then a1.Id else err
    else
        Name = a1.Name
    end

    local success_2, err_2 = pcall(function() -- Line: 1021; upvalues: u215 (upval), Name (val)
        return u215 and u215.Get(Name)
    end)

    if success_2 then
        return err_2
    end

    return nil
end

local function nodeIcon(a1) -- Line: 1026; upvalues: u115 (val), u1255 (ref), u215 (val)
    local Name

    if a1.Icon then
        return a1.Icon
    end

    if not a1.Name then
        local success, err = pcall(u115.SkillOf, a1, u1255.technique)
        Name = if not success then a1.Id else if not err then a1.Id else err
    else
        Name = a1.Name
    end

    local success_2, err_2 = pcall(function() -- Line: 1021; upvalues: u215 (upval), Name (val)
        return u215 and u215.Get(Name)
    end)
    local v1 = if not success_2 then nil else err_2

    return v1 and v1.Icon
end

local function nodeText(a1) -- Line: 1033; upvalues: u115 (val), u1255 (ref), u215 (val)
    local Name

    if a1.Text then
        return a1.Text
    end

    if not a1.Name then
        local success, err = pcall(u115.SkillOf, a1, u1255.technique)
        Name = if not success then a1.Id else if not err then a1.Id else err
    else
        Name = a1.Name
    end

    local success_2, err_2 = pcall(function() -- Line: 1021; upvalues: u215 (upval), Name (val)
        return u215 and u215.Get(Name)
    end)
    local v1 = if not success_2 then nil else err_2

    return v1 and v1.Text or ""
end

local u697 = 1
local u1215 = nil

local function own(a1, a2) -- Line: 1044; upvalues: u1255 (ref), tidyTree (val)
    local v1 = {}

    for i, j in u1255.tree do
        v1[j] = true
    end

    if not a2 then
        local v2
        v1[a1] = nil

        for k in table.clone(v1) do
            v2 = #a1 + 1

            if (string.sub(k, 1, v2)) == a1 .. "." then
                v1[k] = nil
            end
        end
    else
        v1[a1] = true
    end

    local v3 = {}

    for n in v1 do
        table.insert(v3, n)
    end

    table.sort(v3)

    u1255.tree = v3
    tidyTree()
end

local function nodeInfo(a1)
    -- Line: 1060
    -- upvalues: view (val), infoText (val), u115 (val), u1255 (ref), Gold (val), Sky (val), u215 (val), White (val)
    -- upvalues: u241 (val), whyTree (val), Ember (val), ScrollingFrame_2 (val), button (val), own (val), render (ref)
    -- upvalues: tidyTree (val), box (val), words (val), Dim (val), Soft (val), clickable (val), u1283 (val)
    -- upvalues: u1285 (ref)
    return function()
        -- Line: 1061
        -- upvalues: view (upval), a1 (val), infoText (upval), u115 (upval), u1255 (upval), Gold (upval), Sky (upval)
        -- upvalues: u215 (upval), White (upval), u241 (upval), whyTree (upval), Ember (upval), ScrollingFrame_2 (upval)
        -- upvalues: button (upval), own (upval), render (upval), tidyTree (upval), box (upval), words (upval)
        -- upvalues: Dim (upval), Soft (upval), clickable (upval), u1283 (upval), u1285 (upval)
        local Name_2, Text
        local u511 = view()
        local v1 = u511.Owned[a1.Id]
        local v2 = infoText
        local v3 = a1

        if not v3.Name then
            local success, err = pcall(u115.SkillOf, v3, u1255.technique)
            Name_2 = if not success then v3.Id else if not err then v3.Id else err
        else
            Name_2 = v3.Name
        end

        v2(string.upper((tostring(Name_2 or ""))), 24, Gold, 1)
        infoText(string.format("%s  -  Curse %s  Output %s  -  %s CP", string.upper((tostring(a1.Kind or "skill" or ""))), tostring(a1.Curse or 1), tostring(a1.Output or 0), (tostring((u115.PriceOf(a1.Id))))), 14, Sky, 2)

        v2 = infoText
        v3 = a1

        if not v3.Text then
            local Name

            if not v3.Name then
                local success_2, err_2 = pcall(u115.SkillOf, v3, u1255.technique)
                Name = if not success_2 then v3.Id else if not err_2 then v3.Id else err_2
            else
                Name = v3.Name
            end

            local success_3, err_3 = pcall(function() -- Line: 1021; upvalues: u215 (upval), Name (val)
                return u215 and u215.Get(Name)
            end)
            local v4 = if not success_3 then nil else err_3
            Text = v4 and v4.Text or ""
        else
            Text = v3.Text
        end

        v2(tostring(Text or ""):gsub("<[^>]->", ""), 16, White, 3)

        if a1.Footer then
            infoText(a1.Footer, 14, u241, 4)
        end

        v2 = u115.Check(a1, u511)

        if not v1 and v2 then
            infoText(whyTree(v2, a1, u511), 15, Ember, 5)
        end

        local v5 = ScrollingFrame_2
        v3 = {LayoutOrder = 6, Size = UDim2.new(1, 0, 0, 44)}
        local v6 = Instance.new("Frame")
        v6.BackgroundTransparency = 1
        v6.BorderSizePixel = 0
        local v7 = nil
        local v8 = nil

        for i, j in v3 or {}, v7, v8 do
            v6[i] = j
        end

        v6.Parent = v5

        if v1 then
            button(
                v6,
                "UNLEARN",
                0,
                4,
                160,
                "no",
                function() -- Line: 1076; upvalues: own (upval), a1 (upval), render (upval)
                    own(a1.Id, false)
                    render()
                end
            )
        elseif not v2 then
            button(
                v6,
                "LEARN",
                0,
                4,
                160,
                "ok",
                function() -- Line: 1081; upvalues: a1 (upval), u1255 (upval), tidyTree (upval), render (upval)
                    local Id = a1.Id
                    local v1 = {}

                    for i, j in u1255.tree do
                        v1[j] = true
                    end

                    v1[Id] = true
                    local v2 = {}

                    for k in v1 do
                        table.insert(v2, k)
                    end

                    table.sort(v2)

                    u1255.tree = v2
                    tidyTree()
                    render()
                end
            )
        end

        v6 = u115.ExtsOf[a1.Id]

        if v6 then
            local UIListLayout, UIPadding, err_4, success_4, v9, v10, v11, v12, v13, v14, v15, v16, v17
            v2 = 10

            for k = 1, 3 do
                v1 = v6[k]

                if v1 then
                    v2 = v2 + 1
                    v7 = infoText
                    v9 = if k ~= 3 then Sky else Ember

                    v7(if k ~= 3 then "TIER " .. string.rep("I", k) else "MAXIMUM OUTPUT", 18, v9, v2)

                    v8 = nil
                    v17 = nil

                    for n, m in v1, v8, v17 do
                        v2 = v2 + 1
                        local u257 = u511.Owned[m.Id]

                        if not u257 then
                            u263 = u115.CheckExt(m, u511)
                        else
                            local u263 = nil
                        end

                        success_4, err_4 = pcall(u115.ExtCost, a1, m.Tier)
                        v10 = box
                        v12 = {
                            Size = UDim2.new(1, -8, 0, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            LayoutOrder = v2,
                        }
                        v10, v11 = v10(ScrollingFrame_2, v12, if not u257 then "panel_fill" else "panel_lit")

                        if u263 and not u257 then
                            v11:Fade(0.45)
                        end

                        v12 = {
                            Name = "Body",
                            ZIndex = 4,
                            Size = UDim2.new(1, 0, 0, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                        }
                        v11 = Instance.new("Frame")
                        v11.BackgroundTransparency = 1
                        v11.BorderSizePixel = 0

                        for i5, i6 in v12 or {} do
                            v11[i5] = i6
                        end

                        v11.Parent = v10
                        UIPadding = Instance.new("UIPadding")
                        v13 = UDim.new(0, 10)
                        v14 = UDim.new(0, 10)
                        v15 = UDim.new(0, 8)
                        v16 = UDim.new(0, 10)
                        UIPadding.PaddingLeft = v13
                        UIPadding.PaddingRight = v14
                        UIPadding.PaddingTop = v15
                        UIPadding.PaddingBottom = v16
                        UIPadding.Parent = v11
                        UIListLayout = Instance.new("UIListLayout")
                        UIListLayout.Padding = UDim.new(0, 4)
                        UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
                        UIListLayout.Parent = v11

                        words(
                            v11,
                            (m.Name or m.Key) .. (if not success_4 then "" else "   " .. (tostring(err_4)) .. " CP") .. (if not m.Extra then "" else "  (beside any pick)"),
                            16,
                            {
                                LayoutOrder = 1,
                                ZIndex = 4,
                                Size = UDim2.new(1, 0, 0, 26),
                                TextColor3 = if not u257 then if not u263 then White else Dim else Gold,
                            }
                        )

                        words(
                            v11,
                            tostring(m.Text or "" or ""):gsub("<[^>]->", ""),
                            13,
                            {
                                TextWrapped = true,
                                LayoutOrder = 2,
                                ZIndex = 4,
                                Size = UDim2.new(1, 0, 0, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                TextColor3 = Soft,
                            }
                        )

                        if u263 and u263 ~= "owned" then
                            words(
                                v11,
                                whyTree(u263, a1, u511),
                                13,
                                {
                                    LayoutOrder = 3,
                                    ZIndex = 4,
                                    Size = UDim2.new(1, 0, 0, 22),
                                    TextColor3 = Ember,
                                }
                            )
                        end

                        clickable(
                            v10,
                            function()
                                -- Line: 1118
                                -- upvalues: u257 (val), own (upval), m (val), u263 (val), u1255 (upval)
                                -- upvalues: tidyTree (upval), whyTree (upval), a1 (upval), u511 (val), Ember (upval)
                                -- upvalues: u1283 (upval), Soft (upval), u1285 (upval), render (upval)
                                local v1

                                if u257 then
                                    own(m.Id, false)
                                    render()

                                    return
                                end

                                if u263 then
                                    local v2 = whyTree(u263, a1, u511)
                                    v1 = Ember
                                    u1283.Text = v2
                                    u1283.TextColor3 = v1 or Soft
                                    u1285 = os.clock()
                                    local u62 = u1285

                                    task.delay(
                                        5,
                                        function() -- Line: 499; upvalues: u1285 (upval), u62 (val), u1283 (upval)
                                            if u1285 == u62 then
                                                u1283.Text = ""
                                            end
                                        end
                                    )

                                    return
                                end

                                local Id = m.Id
                                v1 = {}

                                for i, j in u1255.tree do
                                    v1[j] = true
                                end

                                v1[Id] = true
                                local v3 = {}

                                for k in v1 do
                                    table.insert(v3, k)
                                end

                                table.sort(v3)

                                u1255.tree = v3
                                tidyTree()
                                render()
                            end
                        )
                    end
                end
            end
        end
    end
end

local function keyInfo(a1)
    -- Line: 1136
    -- upvalues: view (val), infoText (val), Gold (val), u115 (val), Sky (val), White (val), Ember (val)
    -- upvalues: ScrollingFrame_2 (val), button (val), own (val), render (ref), u1255 (ref), tidyTree (val)
    -- upvalues: whyTree (val)
    return function()
        -- Line: 1137
        -- upvalues: view (upval), infoText (upval), a1 (val), Gold (upval), u115 (upval), Sky (upval), White (upval)
        -- upvalues: Ember (upval), ScrollingFrame_2 (upval), button (upval), own (upval), render (upval), u1255 (upval)
        -- upvalues: tidyTree (upval), whyTree (upval)
        local v1 = view()
        infoText(string.upper((tostring(a1.Name or ""))), 24, Gold, 1)

        local v2 = a1
        infoText("KEYSTONE  -  Curse " .. (tostring((u115.KeyCurse(v2)))) .. "  -  " .. (tostring((u115.PriceOf(a1.Id)))) .. " CP", 14, Sky, 2)
        infoText(tostring(a1.Rule or "" or ""):gsub("<[^>]->", ""), 16, White, 3)

        if a1.Drawback then
            infoText("Drawback: " .. tostring(a1.Drawback or ""):gsub("<[^>]->", ""), 15, Ember, 4)
        end

        local v3 = u115.CheckKey(a1, v1)
        local v4 = ScrollingFrame_2
        local v5 = {LayoutOrder = 6, Size = UDim2.new(1, 0, 0, 44)}
        local v6 = Instance.new("Frame")
        v6.BackgroundTransparency = 1
        v6.BorderSizePixel = 0

        for i, j in v5 or {} do
            v6[i] = j
        end

        v6.Parent = v4

        if v1.Owned[a1.Id] then
            button(
                v6,
                "DROP IT",
                0,
                4,
                160,
                "no",
                function() -- Line: 1148; upvalues: own (upval), a1 (upval), render (upval)
                    own(a1.Id, false)
                    render()
                end
            )
            return
        end

        if not v3 then
            button(
                v6,
                "TAKE IT",
                0,
                4,
                160,
                "ok",
                function() -- Line: 1153; upvalues: a1 (upval), u1255 (upval), tidyTree (upval), render (upval)
                    local Id = a1.Id
                    local v1 = {}

                    for i, j in u1255.tree do
                        v1[j] = true
                    end

                    v1[Id] = true
                    local v2 = {}

                    for k in v1 do
                        table.insert(v2, k)
                    end

                    table.sort(v2)

                    u1255.tree = v2
                    tidyTree()
                    render()
                end
            )
            return
        end

        infoText(whyTree(v3, a1, v1), 15, Ember, 5)
    end
end

local function renderTree()
    -- Line: 1163
    -- upvalues: view (val), section (val), cpTotal (val), u1255 (ref), u115 (val), button (val), ScrollingFrame (val)
    -- upvalues: u697 (ref), render (ref), words (val), Soft (val), card (val), u1215 (ref), infoText (val), Gold (val)
    -- upvalues: Sky (val), White (val), Ember (val), ScrollingFrame_2 (val), own (val), tidyTree (val), whyTree (val)
    -- upvalues: u1300 (ref), clear (val), u1302 (ref), u1291 (val), u1241 (val), u215 (val), u241 (val), box (val)
    -- upvalues: Dim (val), clickable (val), u1283 (val), u1285 (ref)
    local Icon, Name_3, NodesOf, SkillOf, SkillOf_2, err_2, err_3, err_4, err_5, success_2, success_3, success_4,
        success_5, technique, technique_2, technique_3, v1, v2, v3, v4, v5, v6, v7, v8, v9, v10, v11, v12, v13, v14
    local v15 = view()
    local v16 = section(0, "Skill tree", "Curse Points: <font color=\"#E8C882\">" .. (tostring(v15.Points)) .. "</font> left of " .. (tostring((cpTotal()))) .. " at Curse " .. u1255.level .. ".  Click a node for its upgrades.")
    local v17 = {}

    for i, j in u115.Paths do
        table.insert(
            v17,
            {i = i, name = j.Name}
        )
    end

    table.insert(
        v17,
        {i = 0, name = "Keystones"}
    )

    local v18 = 4
    local v19 = nil
    local v20 = nil

    for k, n in v17, v19, v20 do
        button(
            ScrollingFrame,
            string.upper((tostring(n.name or ""))),
            v18,
            v16,
            200,
            if u697 ~= n.i then "neutral" else "ok",
            function() -- Line: 1173; upvalues: u697 (upval), n (val), render (upval)
                u697 = n.i
                render()
            end
        )

        v18 = v18 + 210
    end

    v16 = v16 + 54

    if u697 == 0 then
        local v21
        v18 = u115.KeySlots(u1255.level)
        v17 = 0

        for i11, i12 in u115.KeyList do
            if v15.Owned[i12.Id] then
                v17 = v17 + 1
            end
        end

        words(
            ScrollingFrame,
            "Keystone slots: " .. v17 .. " / " .. v18 .. "  (one at Curse " .. (table.concat(u115.Keys.Levels, ", ")) .. ")",
            16,
            {
                ZIndex = 4,
                Position = UDim2.fromOffset(4, v16),
                Size = UDim2.fromOffset(1100, 24),
                TextColor3 = Soft,
            }
        )

        v16 = v16 + 34
        v19 = nil
        v20 = nil

        for i13, i14 in u115.KeyList, v19, v20 do
            v18 = v15.Owned[i14.Id]
            v17 = if not v18 then u115.CheckKey(i14, v15) else nil
            v21 = v16 + math.floor((i13 - 1) / 3) * 134
            v2 = {
                Title = i14.Name,
                Sub = tostring(i14.Rule or "" or ""):gsub("<[^>]->", ""),
                Tag = tostring((u115.PriceOf(i14.Id))),
                State = if not v18 then if not v17 then "can" else "off" else "on",
                OnClick = function()
                    -- Line: 1200
                    -- upvalues: u1215 (upval), i14 (val), view (upval), infoText (upval), Gold (upval), u115 (upval)
                    -- upvalues: Sky (upval), White (upval), Ember (upval), ScrollingFrame_2 (upval), button (upval)
                    -- upvalues: own (upval), render (upval), u1255 (upval), tidyTree (upval), whyTree (upval)
                    -- upvalues: u1300 (upval), clear (upval), u1302 (upval), u1291 (upval)
                    u1215 = i14.Id
                    local u2 = i14

                    local function v1()
                        -- Line: 1137
                        -- upvalues: view (upval), infoText (upval), u2 (val), Gold (upval), u115 (upval), Sky (upval)
                        -- upvalues: White (upval), Ember (upval), ScrollingFrame_2 (upval), button (upval), own (upval)
                        -- upvalues: render (upval), u1255 (upval), tidyTree (upval), whyTree (upval)
                        local v1 = view()
                        infoText(string.upper((tostring(u2.Name or ""))), 24, Gold, 1)

                        local v2 = u2
                        infoText("KEYSTONE  -  Curse " .. (tostring((u115.KeyCurse(v2)))) .. "  -  " .. (tostring((u115.PriceOf(u2.Id)))) .. " CP", 14, Sky, 2)
                        infoText(tostring(u2.Rule or "" or ""):gsub("<[^>]->", ""), 16, White, 3)

                        if u2.Drawback then
                            infoText("Drawback: " .. tostring(u2.Drawback or ""):gsub("<[^>]->", ""), 15, Ember, 4)
                        end

                        local v3 = u115.CheckKey(u2, v1)
                        local v4 = ScrollingFrame_2
                        local v5 = {LayoutOrder = 6, Size = UDim2.new(1, 0, 0, 44)}
                        local v6 = Instance.new("Frame")
                        v6.BackgroundTransparency = 1
                        v6.BorderSizePixel = 0

                        for i, j in v5 or {} do
                            v6[i] = j
                        end

                        v6.Parent = v4

                        if v1.Owned[u2.Id] then
                            button(
                                v6,
                                "DROP IT",
                                0,
                                4,
                                160,
                                "no",
                                function() -- Line: 1148; upvalues: own (upval), u2 (upval), render (upval)
                                    own(u2.Id, false)
                                    render()
                                end
                            )
                            return
                        end

                        if not v3 then
                            button(
                                v6,
                                "TAKE IT",
                                0,
                                4,
                                160,
                                "ok",
                                function()
                                    -- Line: 1153
                                    -- upvalues: u2 (upval), u1255 (upval), tidyTree (upval), render (upval)
                                    local Id = u2.Id
                                    local v1 = {}

                                    for i, j in u1255.tree do
                                        v1[j] = true
                                    end

                                    v1[Id] = true
                                    local v2 = {}

                                    for k in v1 do
                                        table.insert(v2, k)
                                    end

                                    table.sort(v2)

                                    u1255.tree = v2
                                    tidyTree()
                                    render()
                                end
                            )
                            return
                        end

                        infoText(whyTree(v3, u2, v1), 15, Ember, 5)
                    end

                    u1300 = v1

                    clear(ScrollingFrame_2)

                    if v1 then
                        v1()
                    end

                    if u1302 then
                        u1291.Visible = true
                        u1302 = false
                    end
                end,
                OnHover = function()
                    -- Line: 1204
                    -- upvalues: i14 (val), view (upval), infoText (upval), Gold (upval), u115 (upval), Sky (upval)
                    -- upvalues: White (upval), Ember (upval), ScrollingFrame_2 (upval), button (upval), own (upval)
                    -- upvalues: render (upval), u1255 (upval), tidyTree (upval), whyTree (upval), u1300 (upval)
                    -- upvalues: clear (upval), u1302 (upval), u1291 (upval)
                    local u0 = i14

                    local function v1()
                        -- Line: 1137
                        -- upvalues: view (upval), infoText (upval), u0 (val), Gold (upval), u115 (upval), Sky (upval)
                        -- upvalues: White (upval), Ember (upval), ScrollingFrame_2 (upval), button (upval), own (upval)
                        -- upvalues: render (upval), u1255 (upval), tidyTree (upval), whyTree (upval)
                        local v1 = view()
                        infoText(string.upper((tostring(u0.Name or ""))), 24, Gold, 1)

                        local v2 = u0
                        infoText("KEYSTONE  -  Curse " .. (tostring((u115.KeyCurse(v2)))) .. "  -  " .. (tostring((u115.PriceOf(u0.Id)))) .. " CP", 14, Sky, 2)
                        infoText(tostring(u0.Rule or "" or ""):gsub("<[^>]->", ""), 16, White, 3)

                        if u0.Drawback then
                            infoText("Drawback: " .. tostring(u0.Drawback or ""):gsub("<[^>]->", ""), 15, Ember, 4)
                        end

                        local v3 = u115.CheckKey(u0, v1)
                        local v4 = ScrollingFrame_2
                        local v5 = {LayoutOrder = 6, Size = UDim2.new(1, 0, 0, 44)}
                        local v6 = Instance.new("Frame")
                        v6.BackgroundTransparency = 1
                        v6.BorderSizePixel = 0

                        for i, j in v5 or {} do
                            v6[i] = j
                        end

                        v6.Parent = v4

                        if v1.Owned[u0.Id] then
                            button(
                                v6,
                                "DROP IT",
                                0,
                                4,
                                160,
                                "no",
                                function() -- Line: 1148; upvalues: own (upval), u0 (upval), render (upval)
                                    own(u0.Id, false)
                                    render()
                                end
                            )
                            return
                        end

                        if not v3 then
                            button(
                                v6,
                                "TAKE IT",
                                0,
                                4,
                                160,
                                "ok",
                                function()
                                    -- Line: 1153
                                    -- upvalues: u0 (upval), u1255 (upval), tidyTree (upval), render (upval)
                                    local Id = u0.Id
                                    local v1 = {}

                                    for i, j in u1255.tree do
                                        v1[j] = true
                                    end

                                    v1[Id] = true
                                    local v2 = {}

                                    for k in v1 do
                                        table.insert(v2, k)
                                    end

                                    table.sort(v2)

                                    u1255.tree = v2
                                    tidyTree()
                                    render()
                                end
                            )
                            return
                        end

                        infoText(whyTree(v3, u0, v1), 15, Ember, 5)
                    end

                    u1300 = v1

                    clear(ScrollingFrame_2)

                    if v1 then
                        v1()
                    end

                    if u1302 then
                        u1291.Visible = true
                        u1302 = false
                    end
                end,
            }

            card(ScrollingFrame, (i13 - 1) % 3 * 377, v21, 366, 124, v2)
        end

        return v16 + math.ceil(#u115.KeyList / 3) * 134 + 20
    end

    local v22 = u115.Paths[u697]
    local Branches = v22.Branches

    if u697 == 1 then
        local success, err = pcall(
            u1241.PathOf,
            {
                clan = u1255.clan,
                path = u1255.path,
                technique = u1255.technique,
                perks = u1255.perks,
                flaws = u1255.flaws,
                special = u1255.special,
                awakened = u1255.awakened,
            }
        )
        v14 = if not success then u1241.Paths[u1255.path] else err
        Branches = if (v14 and v14.Energy) ~= "none" then
            u115.CurseBranches or v22.Branches
        else
            u115.RestrictedBranches or v22.Branches
    end

    v14 = nil
    local v23 = nil

    for m, i5 in Branches, v14, v23 do
        NodesOf = u115.NodesOf
        technique = u1255.technique
        success_2, err_2 = pcall(NodesOf, i5, technique)

        if success_2 and err_2 and #err_2 > 0 then
            v16 = section(v16, not (i5.Name == "") and i5.Name or i5.Id, not (i5.Line == "") and i5.Line or nil)
            v22 = i5.Cols or 3
            v1 = math.floor((1120 - (v22 - 1) * 12) / v22)
            v22 = 0
            v2 = nil
            v3 = nil

            for i6, i7 in err_2, v2, v3 do
                v4 = i7.Pos and i7.Pos[1] or 1
                v5 = i7.Pos and i7.Pos[2] or 1
                v22 = math.max(v22, v5)
                v6 = v15.Owned[i7.Id]
                v7 = if not v6 then u115.Check(i7, v15) else nil
                v8 = 0
                v9 = u115.ExtsOf[i7.Id]

                if v9 then
                    for i8 = 1, 3 do
                        for i9, i10 in v9[i8] or {} do
                            if v15.Owned[i10.Id] then
                                v8 = v8 + 1
                            end
                        end
                    end
                end

                v10 = v16 + (v5 - 1) * 102
                v11 = {TagW = 44, TitleSize = 15}

                if not i7.Name then
                    SkillOf = u115.SkillOf
                    technique_2 = u1255.technique
                    success_3, err_3 = pcall(SkillOf, i7, technique_2)
                    Name_3 = if not success_3 then
                        i7.Id
                    else
                        if not err_3 then i7.Id else err_3
                else
                    Name_3 = i7.Name
                end

                v11.Title = Name_3
                v12 = if i7.Kind == "passive" then
                    "Passive"
                else
                    if not i7.Passive then "Skill" else "Passive"
                v13 = tostring(i7.Curse or 1)
                v11.Sub = v12
                    .. "  -  Curse "
                        .. v13
                            .. (if not (v8 > 0) then
                                ""
                            else
                                "  -  " .. v8 .. " upgrade" .. (if not (v8 > 1) then "" else "s"))
                v11.Tag = tostring((u115.PriceOf(i7.Id)))

                if not i7.Icon then
                    if not i7.Name then
                        SkillOf_2 = u115.SkillOf
                        technique_3 = u1255.technique
                        success_4, err_4 = pcall(SkillOf_2, i7, technique_3)
                        Name = if not success_4 then
                            i7.Id
                        else
                            if not err_4 then i7.Id else err_4
                    else
                        local Name = i7.Name
                    end

                    success_5, err_5 = pcall(function() -- Line: 1021; upvalues: u215 (upval), Name (val)
                        return u215 and u215.Get(Name)
                    end)
                    v9 = if not success_5 then nil else err_5
                    Icon = v9 and v9.Icon
                else
                    Icon = i7.Icon
                end

                v11.Icon = Icon
                v11.State = if not v6 then
                    if not v7 then
                        if not v7 then "can" else "bad"
                    else
                        if v7 == "cp" then if not v7 then "can" else "bad" else "off"
                else
                    "on"

                function v11.OnClick()
                    -- Line: 1249
                    -- upvalues: u1215 (upval), i7 (val), view (upval), infoText (upval), u115 (upval), u1255 (upval)
                    -- upvalues: Gold (upval), Sky (upval), u215 (upval), White (upval), u241 (upval), whyTree (upval)
                    -- upvalues: Ember (upval), ScrollingFrame_2 (upval), button (upval), own (upval), render (upval)
                    -- upvalues: tidyTree (upval), box (upval), words (upval), Dim (upval), Soft (upval)
                    -- upvalues: clickable (upval), u1283 (upval), u1285 (upval), u1300 (upval), clear (upval)
                    -- upvalues: u1302 (upval), u1291 (upval)
                    u1215 = i7.Id
                    local u2 = i7

                    local function v1()
                        -- Line: 1061
                        -- upvalues: view (upval), u2 (val), infoText (upval), u115 (upval), u1255 (upval), Gold (upval)
                        -- upvalues: Sky (upval), u215 (upval), White (upval), u241 (upval), whyTree (upval)
                        -- upvalues: Ember (upval), ScrollingFrame_2 (upval), button (upval), own (upval)
                        -- upvalues: render (upval), tidyTree (upval), box (upval), words (upval), Dim (upval)
                        -- upvalues: Soft (upval), clickable (upval), u1283 (upval), u1285 (upval)
                        local Name_2, Text
                        local u511 = view()
                        local v1 = u511.Owned[u2.Id]
                        local v2 = infoText
                        local v3 = u2

                        if not v3.Name then
                            local success, err = pcall(u115.SkillOf, v3, u1255.technique)
                            Name_2 = if not success then
                                v3.Id
                            else
                                if not err then v3.Id else err
                        else
                            Name_2 = v3.Name
                        end

                        v2(string.upper((tostring(Name_2 or ""))), 24, Gold, 1)
                        infoText(string.format("%s  -  Curse %s  Output %s  -  %s CP", string.upper((tostring(u2.Kind or "skill" or ""))), tostring(u2.Curse or 1), tostring(u2.Output or 0), (tostring((u115.PriceOf(u2.Id))))), 14, Sky, 2)

                        v2 = infoText
                        v3 = u2

                        if not v3.Text then
                            local Name

                            if not v3.Name then
                                local success_2, err_2 = pcall(u115.SkillOf, v3, u1255.technique)
                                Name = if not success_2 then
                                    v3.Id
                                else
                                    if not err_2 then v3.Id else err_2
                            else
                                Name = v3.Name
                            end

                            local success_3, err_3 = pcall(function()
                                -- Line: 1021
                                -- upvalues: u215 (upval), Name (val)
                                return u215 and u215.Get(Name)
                            end)
                            local v4 = if not success_3 then nil else err_3
                            Text = v4 and v4.Text or ""
                        else
                            Text = v3.Text
                        end

                        v2(tostring(Text or ""):gsub("<[^>]->", ""), 16, White, 3)

                        if u2.Footer then
                            infoText(u2.Footer, 14, u241, 4)
                        end

                        v2 = u115.Check(u2, u511)

                        if not v1 and v2 then
                            infoText(whyTree(v2, u2, u511), 15, Ember, 5)
                        end

                        local v5 = ScrollingFrame_2
                        v3 = {LayoutOrder = 6, Size = UDim2.new(1, 0, 0, 44)}
                        local v6 = Instance.new("Frame")
                        v6.BackgroundTransparency = 1
                        v6.BorderSizePixel = 0
                        local v7 = nil
                        local v8 = nil

                        for i, j in v3 or {}, v7, v8 do
                            v6[i] = j
                        end

                        v6.Parent = v5

                        if v1 then
                            button(
                                v6,
                                "UNLEARN",
                                0,
                                4,
                                160,
                                "no",
                                function() -- Line: 1076; upvalues: own (upval), u2 (upval), render (upval)
                                    own(u2.Id, false)
                                    render()
                                end
                            )
                        elseif not v2 then
                            button(
                                v6,
                                "LEARN",
                                0,
                                4,
                                160,
                                "ok",
                                function()
                                    -- Line: 1081
                                    -- upvalues: u2 (upval), u1255 (upval), tidyTree (upval), render (upval)
                                    local Id = u2.Id
                                    local v1 = {}

                                    for i, j in u1255.tree do
                                        v1[j] = true
                                    end

                                    v1[Id] = true
                                    local v2 = {}

                                    for k in v1 do
                                        table.insert(v2, k)
                                    end

                                    table.sort(v2)

                                    u1255.tree = v2
                                    tidyTree()
                                    render()
                                end
                            )
                        end

                        v6 = u115.ExtsOf[u2.Id]

                        if v6 then
                            local UIListLayout, UIPadding, err_4, success_4, v9, v10, v11, v12, v13, v14, v15, v16,
                                v17
                            v2 = 10

                            for k = 1, 3 do
                                v1 = v6[k]

                                if v1 then
                                    v2 = v2 + 1
                                    v7 = infoText
                                    v9 = if k ~= 3 then Sky else Ember

                                    v7(if k ~= 3 then "TIER " .. string.rep("I", k) else "MAXIMUM OUTPUT", 18, v9, v2)

                                    v8 = nil
                                    v17 = nil

                                    for n, m in v1, v8, v17 do
                                        v2 = v2 + 1
                                        local u257 = u511.Owned[m.Id]

                                        if not u257 then
                                            u263 = u115.CheckExt(m, u511)
                                        else
                                            local u263 = nil
                                        end

                                        success_4, err_4 = pcall(u115.ExtCost, u2, m.Tier)
                                        v10 = box
                                        v12 = {
                                            Size = UDim2.new(1, -8, 0, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            LayoutOrder = v2,
                                        }
                                        v10, v11 = v10(ScrollingFrame_2, v12, if not u257 then "panel_fill" else "panel_lit")

                                        if u263 and not u257 then
                                            v11:Fade(0.45)
                                        end

                                        v12 = {
                                            Name = "Body",
                                            ZIndex = 4,
                                            Size = UDim2.new(1, 0, 0, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                        }
                                        v11 = Instance.new("Frame")
                                        v11.BackgroundTransparency = 1
                                        v11.BorderSizePixel = 0

                                        for i5, i6 in v12 or {} do
                                            v11[i5] = i6
                                        end

                                        v11.Parent = v10
                                        UIPadding = Instance.new("UIPadding")
                                        v13 = UDim.new(0, 10)
                                        v14 = UDim.new(0, 10)
                                        v15 = UDim.new(0, 8)
                                        v16 = UDim.new(0, 10)
                                        UIPadding.PaddingLeft = v13
                                        UIPadding.PaddingRight = v14
                                        UIPadding.PaddingTop = v15
                                        UIPadding.PaddingBottom = v16
                                        UIPadding.Parent = v11
                                        UIListLayout = Instance.new("UIListLayout")
                                        UIListLayout.Padding = UDim.new(0, 4)
                                        UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
                                        UIListLayout.Parent = v11

                                        words(
                                            v11,
                                            (m.Name or m.Key) .. (if not success_4 then "" else "   " .. (tostring(err_4)) .. " CP") .. (if not m.Extra then "" else "  (beside any pick)"),
                                            16,
                                            {
                                                LayoutOrder = 1,
                                                ZIndex = 4,
                                                Size = UDim2.new(1, 0, 0, 26),
                                                TextColor3 = if not u257 then
                                                    if not u263 then White else Dim
                                                else
                                                    Gold,
                                            }
                                        )

                                        words(
                                            v11,
                                            tostring(m.Text or "" or ""):gsub("<[^>]->", ""),
                                            13,
                                            {
                                                TextWrapped = true,
                                                LayoutOrder = 2,
                                                ZIndex = 4,
                                                Size = UDim2.new(1, 0, 0, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                TextColor3 = Soft,
                                            }
                                        )

                                        if u263 and u263 ~= "owned" then
                                            words(
                                                v11,
                                                whyTree(u263, u2, u511),
                                                13,
                                                {LayoutOrder = 3, ZIndex = 4, Size = UDim2.new(1, 0, 0, 22), TextColor3 = Ember}
                                            )
                                        end

                                        clickable(
                                            v10,
                                            function()
                                                -- Line: 1118
                                                -- upvalues: u257 (val), own (upval), m (val), u263 (val), u1255 (upval)
                                                -- upvalues: tidyTree (upval), whyTree (upval), u2 (upval), u511 (val)
                                                -- upvalues: Ember (upval), u1283 (upval), Soft (upval), u1285 (upval)
                                                -- upvalues: render (upval)
                                                local v1

                                                if u257 then
                                                    own(m.Id, false)
                                                    render()

                                                    return
                                                end

                                                if u263 then
                                                    local v2 = whyTree(u263, u2, u511)
                                                    v1 = Ember
                                                    u1283.Text = v2
                                                    u1283.TextColor3 = v1 or Soft
                                                    u1285 = os.clock()
                                                    local u62 = u1285

                                                    task.delay(
                                                        5,
                                                        function()
                                                            -- Line: 499
                                                            -- upvalues: u1285 (upval), u62 (val), u1283 (upval)
                                                            if u1285 == u62 then
                                                                u1283.Text = ""
                                                            end
                                                        end
                                                    )

                                                    return
                                                end

                                                local Id = m.Id
                                                v1 = {}

                                                for i, j in u1255.tree do
                                                    v1[j] = true
                                                end

                                                v1[Id] = true
                                                local v3 = {}

                                                for k in v1 do
                                                    table.insert(v3, k)
                                                end

                                                table.sort(v3)

                                                u1255.tree = v3
                                                tidyTree()
                                                render()
                                            end
                                        )
                                    end
                                end
                            end
                        end
                    end

                    u1300 = v1

                    clear(ScrollingFrame_2)

                    if v1 then
                        v1()
                    end

                    if u1302 then
                        u1291.Visible = true
                        u1302 = false
                    end
                end

                function v11.OnHover()
                    -- Line: 1253
                    -- upvalues: u1215 (upval), i7 (val), view (upval), infoText (upval), u115 (upval), u1255 (upval)
                    -- upvalues: Gold (upval), Sky (upval), u215 (upval), White (upval), u241 (upval), whyTree (upval)
                    -- upvalues: Ember (upval), ScrollingFrame_2 (upval), button (upval), own (upval), render (upval)
                    -- upvalues: tidyTree (upval), box (upval), words (upval), Dim (upval), Soft (upval)
                    -- upvalues: clickable (upval), u1283 (upval), u1285 (upval), u1300 (upval), clear (upval)
                    -- upvalues: u1302 (upval), u1291 (upval)
                    if not u1215 or u1215 == i7.Id then
                        local u4 = i7

                        local function v1()
                            -- Line: 1061
                            -- upvalues: view (upval), u4 (val), infoText (upval), u115 (upval), u1255 (upval)
                            -- upvalues: Gold (upval), Sky (upval), u215 (upval), White (upval), u241 (upval)
                            -- upvalues: whyTree (upval), Ember (upval), ScrollingFrame_2 (upval), button (upval)
                            -- upvalues: own (upval), render (upval), tidyTree (upval), box (upval), words (upval)
                            -- upvalues: Dim (upval), Soft (upval), clickable (upval), u1283 (upval), u1285 (upval)
                            local Name_2, Text
                            local u511 = view()
                            local v1 = u511.Owned[u4.Id]
                            local v2 = infoText
                            local v3 = u4

                            if not v3.Name then
                                local success, err = pcall(u115.SkillOf, v3, u1255.technique)
                                Name_2 = if not success then
                                    v3.Id
                                else
                                    if not err then v3.Id else err
                            else
                                Name_2 = v3.Name
                            end

                            v2(string.upper((tostring(Name_2 or ""))), 24, Gold, 1)
                            infoText(string.format("%s  -  Curse %s  Output %s  -  %s CP", string.upper((tostring(u4.Kind or "skill" or ""))), tostring(u4.Curse or 1), tostring(u4.Output or 0), (tostring((u115.PriceOf(u4.Id))))), 14, Sky, 2)

                            v2 = infoText
                            v3 = u4

                            if not v3.Text then
                                local Name

                                if not v3.Name then
                                    local success_2, err_2 = pcall(u115.SkillOf, v3, u1255.technique)
                                    Name = if not success_2 then
                                        v3.Id
                                    else
                                        if not err_2 then v3.Id else err_2
                                else
                                    Name = v3.Name
                                end

                                local success_3, err_3 = pcall(function()
                                    -- Line: 1021
                                    -- upvalues: u215 (upval), Name (val)
                                    return u215 and u215.Get(Name)
                                end)
                                local v4 = if not success_3 then nil else err_3
                                Text = v4 and v4.Text or ""
                            else
                                Text = v3.Text
                            end

                            v2(tostring(Text or ""):gsub("<[^>]->", ""), 16, White, 3)

                            if u4.Footer then
                                infoText(u4.Footer, 14, u241, 4)
                            end

                            v2 = u115.Check(u4, u511)

                            if not v1 and v2 then
                                infoText(whyTree(v2, u4, u511), 15, Ember, 5)
                            end

                            local v5 = ScrollingFrame_2
                            v3 = {LayoutOrder = 6, Size = UDim2.new(1, 0, 0, 44)}
                            local v6 = Instance.new("Frame")
                            v6.BackgroundTransparency = 1
                            v6.BorderSizePixel = 0
                            local v7 = nil
                            local v8 = nil

                            for i, j in v3 or {}, v7, v8 do
                                v6[i] = j
                            end

                            v6.Parent = v5

                            if v1 then
                                button(
                                    v6,
                                    "UNLEARN",
                                    0,
                                    4,
                                    160,
                                    "no",
                                    function() -- Line: 1076; upvalues: own (upval), u4 (upval), render (upval)
                                        own(u4.Id, false)
                                        render()
                                    end
                                )
                            elseif not v2 then
                                button(
                                    v6,
                                    "LEARN",
                                    0,
                                    4,
                                    160,
                                    "ok",
                                    function()
                                        -- Line: 1081
                                        -- upvalues: u4 (upval), u1255 (upval), tidyTree (upval), render (upval)
                                        local Id = u4.Id
                                        local v1 = {}

                                        for i, j in u1255.tree do
                                            v1[j] = true
                                        end

                                        v1[Id] = true
                                        local v2 = {}

                                        for k in v1 do
                                            table.insert(v2, k)
                                        end

                                        table.sort(v2)

                                        u1255.tree = v2
                                        tidyTree()
                                        render()
                                    end
                                )
                            end

                            v6 = u115.ExtsOf[u4.Id]

                            if v6 then
                                local UIListLayout, UIPadding, err_4, success_4, v9, v10, v11, v12, v13, v14, v15,
                                    v16, v17
                                v2 = 10

                                for k = 1, 3 do
                                    v1 = v6[k]

                                    if v1 then
                                        v2 = v2 + 1
                                        v7 = infoText
                                        v9 = if k ~= 3 then Sky else Ember

                                        v7(if k ~= 3 then "TIER " .. string.rep("I", k) else "MAXIMUM OUTPUT", 18, v9, v2)

                                        v8 = nil
                                        v17 = nil

                                        for n, m in v1, v8, v17 do
                                            v2 = v2 + 1
                                            local u257 = u511.Owned[m.Id]

                                            if not u257 then
                                                u263 = u115.CheckExt(m, u511)
                                            else
                                                local u263 = nil
                                            end

                                            success_4, err_4 = pcall(u115.ExtCost, u4, m.Tier)
                                            v10 = box
                                            v12 = {
                                                Size = UDim2.new(1, -8, 0, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                LayoutOrder = v2,
                                            }
                                            v10, v11 = v10(ScrollingFrame_2, v12, if not u257 then "panel_fill" else "panel_lit")

                                            if u263 and not u257 then
                                                v11:Fade(0.45)
                                            end

                                            v12 = {
                                                Name = "Body",
                                                ZIndex = 4,
                                                Size = UDim2.new(1, 0, 0, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                            }
                                            v11 = Instance.new("Frame")
                                            v11.BackgroundTransparency = 1
                                            v11.BorderSizePixel = 0

                                            for i5, i6 in v12 or {} do
                                                v11[i5] = i6
                                            end

                                            v11.Parent = v10
                                            UIPadding = Instance.new("UIPadding")
                                            v13 = UDim.new(0, 10)
                                            v14 = UDim.new(0, 10)
                                            v15 = UDim.new(0, 8)
                                            v16 = UDim.new(0, 10)
                                            UIPadding.PaddingLeft = v13
                                            UIPadding.PaddingRight = v14
                                            UIPadding.PaddingTop = v15
                                            UIPadding.PaddingBottom = v16
                                            UIPadding.Parent = v11
                                            UIListLayout = Instance.new("UIListLayout")
                                            UIListLayout.Padding = UDim.new(0, 4)
                                            UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
                                            UIListLayout.Parent = v11

                                            words(
                                                v11,
                                                (m.Name or m.Key) .. (if not success_4 then "" else "   " .. (tostring(err_4)) .. " CP") .. (if not m.Extra then "" else "  (beside any pick)"),
                                                16,
                                                {LayoutOrder = 1, ZIndex = 4, Size = UDim2.new(1, 0, 0, 26), TextColor3 = if not u257 then
                                                    if not u263 then White else Dim
                                                else
                                                    Gold}
                                            )

                                            words(
                                                v11,
                                                tostring(m.Text or "" or ""):gsub("<[^>]->", ""),
                                                13,
                                                {
                                                    TextWrapped = true,
                                                    LayoutOrder = 2,
                                                    ZIndex = 4,
                                                    Size = UDim2.new(1, 0, 0, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    TextColor3 = Soft,
                                                }
                                            )

                                            if u263 and u263 ~= "owned" then
                                                words(
                                                    v11,
                                                    whyTree(u263, u4, u511),
                                                    13,
                                                    {LayoutOrder = 3, ZIndex = 4, Size = UDim2.new(1, 0, 0, 22), TextColor3 = Ember}
                                                )
                                            end

                                            clickable(
                                                v10,
                                                function()
                                                    -- Line: 1118
                                                    -- upvalues: u257 (val), own (upval), m (val), u263 (val)
                                                    -- upvalues: u1255 (upval), tidyTree (upval), whyTree (upval)
                                                    -- upvalues: u4 (upval), u511 (val), Ember (upval), u1283 (upval)
                                                    -- upvalues: Soft (upval), u1285 (upval), render (upval)
                                                    local v1

                                                    if u257 then
                                                        own(m.Id, false)
                                                        render()

                                                        return
                                                    end

                                                    if u263 then
                                                        local v2 = whyTree(u263, u4, u511)
                                                        v1 = Ember
                                                        u1283.Text = v2
                                                        u1283.TextColor3 = v1 or Soft
                                                        u1285 = os.clock()
                                                        local u62 = u1285

                                                        task.delay(
                                                            5,
                                                            function()
                                                                -- Line: 499
                                                                -- upvalues: u1285 (upval), u62 (val), u1283 (upval)
                                                                if u1285 == u62 then
                                                                    u1283.Text = ""
                                                                end
                                                            end
                                                        )

                                                        return
                                                    end

                                                    local Id = m.Id
                                                    v1 = {}

                                                    for i, j in u1255.tree do
                                                        v1[j] = true
                                                    end

                                                    v1[Id] = true
                                                    local v3 = {}

                                                    for k in v1 do
                                                        table.insert(v3, k)
                                                    end

                                                    table.sort(v3)

                                                    u1255.tree = v3
                                                    tidyTree()
                                                    render()
                                                end
                                            )
                                        end
                                    end
                                end
                            end
                        end

                        u1300 = v1

                        clear(ScrollingFrame_2)

                        if v1 then
                            v1()
                        end

                        if u1302 then
                            u1291.Visible = true
                            u1302 = false
                        end
                    end
                end

                card(ScrollingFrame, (v4 - 1) * (v1 + 12), v10, v1, 92, v11)
            end

            v16 = v16 + (v22 * 102 + 18)
        end
    end

    return v16
end

local function renderVows()
    -- Line: 1267
    -- upvalues: u1243 (val), u1255 (ref), section (val), card (val), ScrollingFrame (val), Ember (val), u1283 (val)
    -- upvalues: Soft (val), u1285 (ref), render (ref), infoText (val), Gold (val), Sky (val), White (val), u1300 (ref)
    -- upvalues: clear (val), ScrollingFrame_2 (val), u1302 (ref), u1291 (val)
    local Binds, Name, v1, v2, v3, v4, v5, v6, v7, v8
    local success_3, err_3, v9 = pcall(u1243.SlotsAt, u1255.level)
    local v10 = 0
    local v11 = 0
    local v12 = nil
    local v13 = nil

    for i, j in u1255.vows, v12, v13 do
        v8 = u1243.Drafts[j]

        if v8 then
            if (if v8.When ~= "sworn" then "quick" else "standing") ~= "standing" then
                v11 = v11 + 1
            else
                v10 = v10 + 1
            end
        end
    end

    v9 = section(0, "Binding vows", string.format("Sworn vows: <font color=\"#E8C882\">%d / %d</font>   Quick vows: <font color=\"#E8C882\">%d / %d</font>   (slots at Curse 10 / 25 / 40, quick at 5 / 20 / 35). Bigger gains cost more links.", v10, if not success_3 then 0 else err_3, v11, if not success_3 then 0 else v9))
    v13 = nil
    local v14 = nil

    for k, n in u1243.Drafts, v13, v14 do
        v3 = table.find(u1255.vows, k) ~= nil
        success, err = pcall(u1243.Weigh, n)
        success_2, err_2 = pcall(u1243.Sentence, n)

        if n.When ~= "sworn" then
            u85 = "quick"
        else
            local u85 = "standing"
        end

        if u85 ~= "standing" then
            u94 = v2 <= v11
        elseif v1 <= v10 then
            u94 = true
        else
            local u94 = false
        end

        v4 = if not success or not err then
            ""
        else
            string.format("%s links", (tostring(err.GiveLinks or "?")))
        Binds = success and err and err.Binds
        v5 = (k - 1) % 2 * 566
        v6 = v9 + math.floor((k - 1) / 2) * 160
        v7 = {}
        Name = n.Name
        v7.Title = Name .. "   " .. (if u85 ~= "standing" then "QUICK" else "SWORN")
        v7.Sub = (if not success_2 then "" else tostring(err_2 or ""):gsub("<[^>]->", ""))
            .. (if Binds then "" else "  (picks its move / weapon in game)")
        v7.Tag = v4
        v7.State = if not v3 then if not u94 then "can" else "off" else "on"

        function v7.OnClick()
            -- Line: 1296
            -- upvalues: u1255 (upval), k (val), u94 (val), u85 (val), Ember (upval), u1283 (upval), Soft (upval)
            -- upvalues: u1285 (upval), render (upval)
            local v1 = table.find(u1255.vows, k)

            if v1 then
                table.remove(u1255.vows, v1)
                render()

                return
            end

            if not u94 then
                table.insert(u1255.vows, k)
                render()

                return
            end

            local v2 = "No "
                .. (if u85 ~= "standing" then "quick" else "sworn")
                    .. " vow slot left at Curse " .. u1255.level .. "."
            local v3 = Ember
            u1283.Text = v2
            u1283.TextColor3 = v3 or Soft
            u1285 = os.clock()
            local u31 = u1285

            task.delay(
                5,
                function() -- Line: 499; upvalues: u1285 (upval), u31 (val), u1283 (upval)
                    if u1285 == u31 then
                        u1283.Text = ""
                    end
                end
            )
        end

        function v7.OnHover()
            -- Line: 1308
            -- upvalues: infoText (upval), n (val), Gold (upval), u85 (val), Sky (upval), success_2 (val), err_2 (val)
            -- upvalues: White (upval), success (val), err (val), Soft (upval), Ember (upval), u1300 (upval)
            -- upvalues: clear (upval), ScrollingFrame_2 (upval), u1302 (upval), u1291 (upval)
            local function v1()
                -- Line: 1309
                -- upvalues: infoText (upval), n (upval), Gold (upval), u85 (upval), Sky (upval), success_2 (upval)
                -- upvalues: err_2 (upval), White (upval), success (upval), err (upval), Soft (upval), Ember (upval)
                infoText(string.upper((tostring(n.Name or ""))), 24, Gold, 1)
                infoText((if u85 ~= "standing" then "QUICK VOW" else "SWORN VOW") .. "  -  " .. tostring(n.For or ""), 14, Sky, 2)
                infoText(if not success_2 then "" else tostring(err_2 or ""):gsub("<[^>]->", ""), 16, White, 3)

                if success and err then
                    infoText(string.format("Gain %s  -  costs %s links (gives %s).", tostring(err.Gain), tostring(err.GiveLinks), (tostring(err.Give))), 15, Soft, 4)

                    if err.Errors and #err.Errors > 0 then
                        infoText(table.concat(err.Errors, "\n"), 14, Ember, 5)
                    end
                end
            end

            u1300 = v1

            clear(ScrollingFrame_2)

            if v1 then
                v1()
            end

            if u1302 then
                u1291.Visible = true
                u1302 = false
            end
        end

        card(ScrollingFrame, v5, v6, 554, 150, v7)
    end

    return v9 + (math.ceil(#u1243.Drafts / 2) * 160 + 20)
end

local function choiceRow(a1, a2, a3, a4, a5)
    -- Line: 1328
    -- upvalues: words (val), ScrollingFrame (val), Soft (val), button (val), settle (val), render (ref)
    local v1
    words(
        ScrollingFrame,
        string.upper((tostring(a2 or ""))),
        18,
        {
            ZIndex = 4,
            Position = UDim2.fromOffset(4, a1 + 4),
            Size = UDim2.fromOffset(240, 26),
            TextColor3 = Soft,
        }
    )

    local v2 = 250
    local v3 = nil
    local v4 = nil
    local v5 = a1

    for i, j in a3, v3, v4 do
        v1 = j.W or 170

        if 1120 < v2 + v1 then
            v2 = 250
            v5 = v5 + 46
        end

        button(
            ScrollingFrame,
            j.Text,
            v2,
            v5,
            v1,
            if v6 ~= j.Id then "neutral" else "ok",
            function() -- Line: 1337; upvalues: a5 (val), j (val), settle (upval), render (upval)
                a5(j.Id)
                settle()
                render()
            end
        )

        v2 = v2 + (v1 + 8)
    end

    return v5 + 54
end

local function renderProgress()
    -- Line: 1347
    -- upvalues: section (val), choiceRow (val), u1255 (ref), u175 (val), words (val), ScrollingFrame (val), u241 (val)
    -- upvalues: u1241 (val), u273 (val), Soft (val), u279 (val), u195 (val), u115 (val), button (val), settle (val)
    -- upvalues: render (ref), Dim (val)
    local Energy, err, err_2, success, success_2, v1, v2, v3
    local v4 = choiceRow(
        section(0, "Life", "Perma death: lives, bigger EXP, reincarnation when the last goes. Infinite: no lives, slower."),
        "Life mode",
        {{Id = "perma", Text = "PERMA DEATH"}, {Id = "infinite", Text = "INFINITE LIVES"}},
        u1255.life,
        function(a1) -- Line: 1349; upvalues: u1255 (upval)
            u1255.life = a1
        end
    )

    if u175.Modes then
        v1 = u175.Modes[u1255.life]
    end

    local Perma = if u1255.life ~= "perma" then u175.Infinite else u175.Perma

    if Perma then
        words(
            ScrollingFrame,
            string.format("EXP +%d%%   Grade EXP +%d%%   Yen +%d%%%s", (Perma.ExpBonus or 0) * 100, (Perma.GradeExpBonus or 0) * 100, (Perma.YenBonus or 0) * 100, if u1255.life ~= "perma" then "" else "   Lives " .. (tostring(u175.Max)) .. ", one back every " .. (tostring(u175.LevelsPerLife)) .. " Curse levels"),
            15,
            {
                ZIndex = 4,
                Position = UDim2.fromOffset(250, v4 - 6),
                Size = UDim2.fromOffset(860, 22),
                TextColor3 = u241,
            }
        )

        v4 = v4 + 26
    end

    if u1255.life == "perma" then
        v1 = {}

        for i = 0, u175.Reincarnation and u175.Reincarnation.MaxStacks or 5 do
            table.insert(
                v1,
                {W = 60, Id = i, Text = tostring(i)}
            )
        end

        v4 = choiceRow(
            v4,
            "Reincarnations",
            v1,
            u1255.reborn,
            function(a1) -- Line: 1363; upvalues: u1255 (upval)
                u1255.reborn = a1
            end
        )
        local Reincarnation = u175.Reincarnation

        if Reincarnation and 0 < u1255.reborn then
            words(
                ScrollingFrame,
                string.format("Each one: EXP +%d%%, grade EXP +%d%% (stacking: +%d%% / +%d%% now).", Reincarnation.ExpBonus * 100, Reincarnation.GradeExpBonus * 100, Reincarnation.ExpBonus * 100 * u1255.reborn, Reincarnation.GradeExpBonus * 100 * u1255.reborn),
                15,
                {
                    ZIndex = 4,
                    Position = UDim2.fromOffset(250, v4 - 6),
                    Size = UDim2.fromOffset(860, 22),
                    TextColor3 = u241,
                }
            )

            v4 = v4 + 26
        end
    end

    v4 = section(v4 + 6, "Side + work")
    v4 = choiceRow(
        v4,
        "Starts as",
        {
            {Id = "sorcerer", Text = "JUJUTSU SORCERER", W = 220},
            {Id = "curse", Text = "CURSE USER", W = 170},
        },
        u1255.side,
        function(a1) -- Line: 1374; upvalues: u1255 (upval), u1241 (upval)
            u1255.side = a1

            if a1 == "curse" then
                if u1255.job == "sorcerer"
                    or u1255.job == "executioner"
                    or u1255.job == "freelance" then
                    local v1 = u1255
                    local success, err = pcall(
                        u1241.PathOf,
                        {
                            clan = u1255.clan,
                            path = u1255.path,
                            technique = u1255.technique,
                            perks = u1255.perks,
                            flaws = u1255.flaws,
                            special = u1255.special,
                            awakened = u1255.awakened,
                        }
                    )
                    local v2 = if not success then u1241.Paths[u1255.path] else err
                    v1.job = if (v2 and v2.Energy) ~= "none" then "contractor" else "killer"
                end
            end
        end
    )
    local v5 = {}
    local v6 = nil
    local v7 = nil

    for j, k in u273, v6, v7 do
        if k.Energy then
            Energy = k.Energy
            success, err = pcall(
                u1241.PathOf,
                {
                    clan = u1255.clan,
                    path = u1255.path,
                    technique = u1255.technique,
                    perks = u1255.perks,
                    flaws = u1255.flaws,
                    special = u1255.special,
                    awakened = u1255.awakened,
                }
            )
            v2 = if not success then u1241.Paths[u1255.path] else err

            if Energy == (v2 and v2.Energy) then
                if k.Id ~= "contractor" then
                    table.insert(
                        v5,
                        {
                            W = 230,
                            Id = k.Id,
                            Text = string.upper((tostring(k.Name or ""))),
                        }
                    )
                else
                    success_2, err_2 = pcall(
                        u1241.PathOf,
                        {
                            clan = u1255.clan,
                            path = u1255.path,
                            technique = u1255.technique,
                            perks = u1255.perks,
                            flaws = u1255.flaws,
                            special = u1255.special,
                            awakened = u1255.awakened,
                        }
                    )
                    v3 = if not success_2 then u1241.Paths[u1255.path] else err_2

                    if (v3 and v3.Energy) ~= "none" then
                        table.insert(
                            v5,
                            {
                                W = 230,
                                Id = k.Id,
                                Text = string.upper((tostring(k.Name or ""))),
                            }
                        )
                    end
                end
            end
        elseif k.Id ~= "contractor" then
            table.insert(
                v5,
                {
                    W = 230,
                    Id = k.Id,
                    Text = string.upper((tostring(k.Name or ""))),
                }
            )
        else
            success_2, err_2 = pcall(
                u1241.PathOf,
                {
                    clan = u1255.clan,
                    path = u1255.path,
                    technique = u1255.technique,
                    perks = u1255.perks,
                    flaws = u1255.flaws,
                    special = u1255.special,
                    awakened = u1255.awakened,
                }
            )
            v3 = if not success_2 then u1241.Paths[u1255.path] else err_2

            if (v3 and v3.Energy) ~= "none" then
                table.insert(
                    v5,
                    {
                        W = 230,
                        Id = k.Id,
                        Text = string.upper((tostring(k.Name or ""))),
                    }
                )
            end
        end
    end

    v4 = choiceRow(
        v4,
        "Job",
        v5,
        u1255.job,
        function(a1) -- Line: 1388; upvalues: u1255 (upval)
            u1255.job = a1
        end
    )
    v6 = nil
    v7 = nil

    for n, m in u273, v6, v7 do
        if m.Id == u1255.job then
            words(
                ScrollingFrame,
                m.Side .. ": " .. m.Line,
                15,
                {
                    ZIndex = 4,
                    Position = UDim2.fromOffset(250, v4 - 6),
                    Size = UDim2.fromOffset(860, 22),
                    TextColor3 = Soft,
                }
            )

            v4 = v4 + 26
        end
    end

    if u1255.job == "contractor" then
        v5 = {}
        v6 = nil
        v7 = nil

        for i5, i6 in u279, v6, v7 do
            table.insert(
                v5,
                {
                    Id = i5,
                    Text = string.upper((tostring(i6 or ""))),
                    W = if i5 ~= 5 then 170 else 300,
                }
            )
        end

        v4 = choiceRow(
            v4,
            "Rank (Kagemura)",
            v5,
            u1255.rank,
            function(a1) -- Line: 1402; upvalues: u1255 (upval)
                u1255.rank = a1
            end
        )
    elseif u1255.job == "killer" then
        v5 = {}
        v6 = nil
        v7 = nil

        for i7, i8 in u279, v6, v7 do
            table.insert(
                v5,
                {
                    Id = i7,
                    Text = string.upper((tostring(i8 or ""))),
                    W = if i7 ~= 5 then 170 else 300,
                }
            )
        end

        v4 = choiceRow(
            v4,
            "Rank (Kagemura)",
            v5,
            u1255.rank,
            function(a1) -- Line: 1402; upvalues: u1255 (upval)
                u1255.rank = a1
            end
        )
    end

    v4 = section(v4 + 6, "Your technique's own")
    local v8 = false

    if u1255.path == "Maki" then
        v8 = true
        v4 = choiceRow(
            v4,
            "Awakening",
            {{Id = false, Text = "NOT YET"}, {Id = true, Text = "AWAKENED", W = 190}},
            u1255.awakened,
            function(a1) -- Line: 1411; upvalues: u1255 (upval)
                u1255.awakened = a1
            end
        )

        words(
            ScrollingFrame,
            "Half a Restriction (Curse 25 / 30 / 35 / 40): burn the last of it out and your body passes a born Toji's.",
            15,
            {
                ZIndex = 4,
                Position = UDim2.fromOffset(250, v4 - 6),
                Size = UDim2.fromOffset(860, 22),
                TextColor3 = Soft,
            }
        )

        v4 = v4 + 26
    end

    if u1255.technique == "Rika" and u195 and u195.Tiers then
        local bond
        v8 = true
        v6 = {}

        for i9, i10 in u195.Tiers do
            table.insert(
                v6,
                {
                    W = 160,
                    Id = i10.At,
                    Text = string.upper((tostring(i10.Name or ""))),
                }
            )
        end

        local At = 0

        for i11, i12 in u195.Tiers do
            bond = u1255.bond

            if i12.At <= bond then
                At = i12.At
            end
        end

        v4 = choiceRow(
            v4,
            "Rika's bond",
            v6,
            At,
            function(a1) -- Line: 1429; upvalues: u1255 (upval)
                u1255.bond = a1
            end
        )
    end

    if u1255.technique == "Ten Shadows" then
        local v9
        v8 = true
        v6 = {}
        v7 = {}

        for i13, i14 in u115.ById do
            if i14.Ritual and not v7[i14.Ritual] then
                v7[i14.Ritual] = true
                table.insert(v6, i14.Ritual)
            end
        end

        table.sort(v6)

        words(
            ScrollingFrame,
            "TAMED SHADOWS",
            18,
            {
                ZIndex = 4,
                Position = UDim2.fromOffset(4, v4 + 4),
                Size = UDim2.fromOffset(240, 26),
                TextColor3 = Soft,
            }
        )

        v7 = 250
        local v10 = nil
        local v11 = nil

        for i15, i16 in v6, v10, v11 do
            if 1120 < v7 + 200 then
                v7 = 250
                v4 = v4 + 46
            end

            v9 = if not (table.find(u1255.tamed, i16) ~= nil) then "neutral" else "ok"
            button(
                ScrollingFrame,
                string.upper((tostring(i16 or ""))),
                v7,
                v4,
                200,
                v9,
                function() -- Line: 1451; upvalues: u1255 (upval), i16 (val), settle (upval), render (upval)
                    local v1 = table.find(u1255.tamed, i16)

                    if not v1 then
                        table.insert(u1255.tamed, i16)
                    else
                        table.remove(u1255.tamed, v1)
                    end

                    settle()
                    render()
                end
            )

            v7 = v7 + 208
        end

        v4 = v4 + 54
    end

    if not v8 then
        words(
            ScrollingFrame,
            "Nothing extra for this path / technique. (Maki: the awakening. Rika: her bond. Ten Shadows: tamed shadows.)",
            15,
            {
                ZIndex = 4,
                Position = UDim2.fromOffset(4, v4),
                Size = UDim2.fromOffset(1100, 22),
                TextColor3 = Dim,
            }
        )

        v4 = v4 + 30
    end

    return v4
end

local function techName() -- Line: 1473; upvalues: u1255 (ref), u1241 (val)
    local technique = u1255.technique and u1241.Techniques[u1255.technique]

    if technique then
        return technique.Name
    end

    local success, err = pcall(
        u1241.PathOf,
        {
            clan = u1255.clan,
            path = u1255.path,
            technique = u1255.technique,
            perks = u1255.perks,
            flaws = u1255.flaws,
            special = u1255.special,
            awakened = u1255.awakened,
        }
    )

    if if not success then u1241.Paths[u1255.path] else err then
        local success_2, err_2 = pcall(
            u1241.PathOf,
            {
                clan = u1255.clan,
                path = u1255.path,
                technique = u1255.technique,
                perks = u1255.perks,
                flaws = u1255.flaws,
                special = u1255.special,
                awakened = u1255.awakened,
            }
        )

        if not (if not success_2 then u1241.Paths[u1255.path] else err_2).Technique then
            return "NO TECHNIQUE"
        end
    end

    return "-"
end

local function jobName() -- Line: 1477; upvalues: u273 (val), u1255 (ref)
    for i, j in u273 do
        if j.Id == u1255.job then
            return j.Name
        end
    end

    return u1255.job
end

local function drawCard(a1, a2, a3)
    -- Line: 1486
    -- upvalues: UIKit (val), u1255 (ref), words (val), Gold (val), u1241 (val), cap (val), Sorcerer (val), Sky (val)
    -- upvalues: LocalPlayer (val), u273 (val), Soft (val), u347 (val), White (val), u95 (val), Dim (val), u241 (val)
    -- upvalues: Ember (val), Stats (val), u115 (val), view (val), cpSpent (val), cpTotal (val), box (val), icon (val)
    -- upvalues: u215 (val), u1243 (val), u279 (val), u195 (val)
    local CapOf, CapPerGrade, CapPerGrade_2, GradeAt, GradeAt_2, GradeAt_3, GradeAt_4, Grades, Grades_3, Icon,
        ImageLabel, Name_2, Name_3, Name_4, Name_5, Name_6, Name_7, Name_8, SkillOf, Tiers, clan, err, err_10, err_11,
        err_2, err_3, err_4, err_5, err_6, err_7, err_8, err_9, flaws, format, format_4, head, job, job_2, level,
        level_2, level_3, level_4, line, name, perks, special, success, success_10, success_11, success_2, success_3,
        success_4, success_5, success_6, success_7, success_8, success_9, technique, technique_2, tree, u2216, u2235,
        v1, v2, v3, v4, v5, v6, v7, v8, v9, v10, v11, v12, v13, v14, v15, v16, v17, v18, v19, v20, v21, v22, v23, v24,
        v25, v26, v27, v28, v29, v30, v31, vows
    local dispatch = 0

    while true do
        if dispatch < 65 then
            if dispatch < 29 then
                if dispatch < 15 then
                    if dispatch < 8 then
                        if dispatch < 5 then
                            if dispatch < 1 then
                                v26 = {
                                    Name = "Card",
                                    ZIndex = 2,
                                    Size = UDim2.fromOffset(a2, a3),
                                }
                                u2216 = Instance.new("Frame")
                                u2216.BackgroundTransparency = 1
                                u2216.BorderSizePixel = 0
                                v27 = v26
                                dispatch = if v27 then 2 else 1
                            elseif dispatch < 2 then
                                v27 = {}
                                dispatch = 2
                            else
                                v28 = nil
                                v29 = nil
                                local dispatchExit = nil

                                for i76, i77 in v27, v28, v29 do
                                    local dispatch2 = 3

                                    while true do
                                        u2216[i76] = i77
                                        break
                                    end

                                    if dispatchExit then
                                        break
                                    end
                                end

                                dispatch = 5
                            end
                        elseif dispatch < 6 then
                            u2216.Parent = a1
                            UIKit.Panel(
                                u2216,
                                {
                                    ZIndex = 1,
                                    Seed = 77,
                                    Lit = true,
                                    Size = Vector2.new(a2, a3),
                                }
                            )

                            v26 = {
                                clan = u1255.clan,
                                path = u1255.path,
                                technique = u1255.technique,
                                perks = u1255.perks,
                                flaws = u1255.flaws,
                                special = u1255.special,
                                awakened = u1255.awakened,
                            }
                            v27 = words
                            v28 = u2216
                            dispatch = if u1255.name == "" then 7 else 6
                        elseif dispatch < 7 then
                            name = u1255.name
                            dispatch = if name then 8 else 7
                        else
                            name = "Unnamed build"
                            dispatch = 8
                        end
                    elseif dispatch < 11 then
                        if dispatch < 9 then
                            v27(
                                v28,
                                name,
                                40,
                                {
                                    ZIndex = 4,
                                    Position = UDim2.fromOffset(36, 26),
                                    Size = UDim2.fromOffset(a2 - 400, 50),
                                    TextColor3 = Gold,
                                    TextTruncate = Enum.TextTruncate.AtEnd,
                                }
                            )

                            clan = u1255.clan
                            dispatch = if not clan then 10 else 9
                        elseif dispatch < 10 then
                            clan = u1241.Clans[u1255.clan]
                            dispatch = 10
                        else
                            success, err = pcall(
                                u1241.PathOf,
                                {
                                    clan = u1255.clan,
                                    path = u1255.path,
                                    technique = u1255.technique,
                                    perks = u1255.perks,
                                    flaws = u1255.flaws,
                                    special = u1255.special,
                                    awakened = u1255.awakened,
                                }
                            )
                            dispatch = if not success then 12 else 11
                        end
                    elseif dispatch < 13 then
                        v28 = if dispatch < 12 then err else u1241.Paths[u1255.path]
                        dispatch = 13
                    elseif dispatch < 14 then
                        format = string.format
                        v30 = "%s  -  %s  -  %s  -  %s"
                        dispatch = if not clan then 16 else 14
                    else
                        dispatch = if u1255.clan == "None" then 16 else 15
                    end
                elseif dispatch < 22 then
                    if dispatch < 18 then
                        if dispatch < 16 then
                            Name_2 = clan.Name
                            dispatch = 17
                        elseif dispatch < 17 then
                            Name_2 = "NO CLAN"
                            dispatch = 17
                        else
                            dispatch = if not v28 then 19 else 18
                        end
                    elseif dispatch < 20 then
                        if dispatch < 19 then
                            Name_3 = v28.Name
                            dispatch = if Name_3 then 20 else 19
                        else
                            Name_3 = u1255.path
                            dispatch = 20
                        end
                    elseif dispatch < 21 then
                        technique = u1255.technique
                        dispatch = if not technique then 22 else 21
                    else
                        technique = u1241.Techniques[u1255.technique]
                        dispatch = 22
                    end
                elseif dispatch < 25 then
                    if dispatch < 23 then
                        dispatch = if not technique then 24 else 23
                    elseif dispatch < 24 then
                        Name_4 = technique.Name
                        dispatch = 34
                    else
                        success_2, err_2 = pcall(
                            u1241.PathOf,
                            {
                                clan = u1255.clan,
                                path = u1255.path,
                                technique = u1255.technique,
                                perks = u1255.perks,
                                flaws = u1255.flaws,
                                special = u1255.special,
                                awakened = u1255.awakened,
                            }
                        )
                        dispatch = if not success_2 then 26 else 25
                    end
                elseif dispatch < 27 then
                    v5 = if dispatch < 26 then err_2 else u1241.Paths[u1255.path]
                    dispatch = 27
                elseif dispatch < 28 then
                    dispatch = if not v5 then 33 else 28
                else
                    success_3, err_3 = pcall(
                        u1241.PathOf,
                        {
                            clan = u1255.clan,
                            path = u1255.path,
                            technique = u1255.technique,
                            perks = u1255.perks,
                            flaws = u1255.flaws,
                            special = u1255.special,
                            awakened = u1255.awakened,
                        }
                    )
                    dispatch = if not success_3 then 30 else 29
                end
            elseif dispatch < 48 then
                if dispatch < 38 then
                    if dispatch < 32 then
                        if dispatch < 30 then
                            v5 = err_3
                            dispatch = 31
                        elseif dispatch < 31 then
                            v5 = u1241.Paths[u1255.path]
                            dispatch = 31
                        else
                            dispatch = if v5.Technique then 33 else 32
                        end
                    elseif dispatch < 33 then
                        Name_4 = "NO TECHNIQUE"
                        dispatch = 34
                    elseif dispatch < 34 then
                        Name_4 = "-"
                        dispatch = 34
                    else
                        v4 = cap
                        Grades = Sorcerer.Grades
                        level = u1255.level
                        v9 = 1
                        GradeAt = Sorcerer.GradeAt
                        v11 = nil
                        v13 = nil
                        local dispatchExit2 = nil

                        for i78, i79 in GradeAt, v11, v13 do
                            local dispatch3 = 35

                            while true do
                                if not (dispatch3 < 36) then
                                    v9 = i78 + 1
                                    break
                                end

                                if not (i79 <= level) then
                                    break
                                else
                                    dispatch3 = 36
                                end
                            end

                            if dispatchExit2 then
                                break
                            end
                        end

                        dispatch = 38
                    end
                elseif dispatch < 41 then
                    if dispatch < 39 then
                        v29 = format(v30, Name_2, Name_3, Name_4, v4(Grades[math.min(v9, #Sorcerer.Grades)]))
                        words(
                            u2216,
                            v29,
                            18,
                            {
                                ZIndex = 4,
                                Position = UDim2.fromOffset(36, 78),
                                Size = UDim2.fromOffset(a2 - 400, 26),
                                TextColor3 = Sky,
                            }
                        )

                        ImageLabel = Instance.new("ImageLabel")
                        ImageLabel.BackgroundTransparency = 1
                        ImageLabel.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", LocalPlayer.UserId)
                        ImageLabel.Size = UDim2.fromOffset(84, 84)
                        ImageLabel.Position = UDim2.fromOffset(a2 - 330 - 96, 20)
                        ImageLabel.ZIndex = 4
                        ImageLabel.Parent = u2216

                        UIKit.Slot(
                            u2216,
                            {
                                Fill = false,
                                ZIndex = 5,
                                Size = Vector2.new(92, 92),
                                Position = UDim2.fromOffset(a2 - 330 - 100, 16),
                            }
                        )

                        words(
                            u2216,
                            "CURSE " .. u1255.level,
                            34,
                            {
                                ZIndex = 4,
                                Position = UDim2.fromOffset(a2 - 330, 24),
                                Size = UDim2.fromOffset(300, 44),
                                TextXAlignment = Enum.TextXAlignment.Right,
                            }
                        )

                        v30 = words
                        v31 = u2216
                        dispatch = if u1255.life ~= "perma" then 43 else 39
                    elseif dispatch < 40 then
                        dispatch = if not (0 < u1255.reborn) then 41 else 40
                    else
                        v5 = "  x" .. u1255.reborn .. " REBORN"
                        dispatch = 42
                    end
                elseif dispatch < 43 then
                    if dispatch < 42 then
                        v5 = ""
                        dispatch = 42
                    else
                        v3 = "PERMA DEATH" .. v5
                        dispatch = 44
                    end
                elseif dispatch < 44 then
                    v3 = "INFINITE LIVES"
                    dispatch = 44
                else
                    v7 = u273
                    v8 = nil
                    v9 = nil
                    local dispatchExit3 = nil

                    for i80, i81 in v7, v8, v9 do
                        local dispatch4 = 45

                        while true do
                            if not (dispatch4 < 46) then
                                job = i81.Name
                                dispatchExit3 = 49
                                break
                            end

                            if i81.Id ~= u1255.job then
                                break
                            else
                                dispatch4 = 46
                            end
                        end

                        if dispatchExit3 then
                            break
                        end
                    end

                    dispatch = if dispatchExit3 == 49 then 49 else 48
                end
            elseif dispatch < 58 then
                if dispatch < 51 then
                    if dispatch < 49 then
                        job = u1255.job
                        dispatch = 49
                    elseif dispatch < 50 then
                        v30(
                            v31,
                            v3 .. "  -  " .. string.upper((tostring(job or ""))),
                            15,
                            {
                                ZIndex = 4,
                                Position = UDim2.fromOffset(a2 - 530, 72),
                                Size = UDim2.fromOffset(500, 22),
                                TextXAlignment = Enum.TextXAlignment.Right,
                                TextColor3 = Soft,
                            }
                        )

                        UIKit.Rule(
                            u2216,
                            {
                                Kind = "lr",
                                ZIndex = 4,
                                Width = a2 - 72,
                                Position = UDim2.fromOffset(36, 114),
                            }
                        )

                        u2235 = math.floor((a2 - 72 - 60) / 3)
                        v31 = u2235 + 36 + 30
                        v2 = (u2235 + 30) * 2 + 36

                        function head(a1, a2, a3)
                            -- Line: 1516
                            -- upvalues: words (upval), u2216 (val), u2235 (val), Gold (upval), UIKit (upval)
                            words(
                                u2216,
                                string.upper((tostring(a3 or ""))),
                                22,
                                {
                                    ZIndex = 4,
                                    Position = UDim2.fromOffset(a1, a2),
                                    Size = UDim2.fromOffset(u2235, 32),
                                    TextColor3 = Gold,
                                }
                            )

                            UIKit.Rule(
                                u2216,
                                {
                                    Kind = "r",
                                    ZIndex = 4,
                                    Width = u2235,
                                    Position = UDim2.fromOffset(a1, a2 + 34),
                                }
                            )

                            return a2 + 46
                        end

                        function line(a1, a2, a3, a4, a5)
                            -- Line: 1521
                            -- upvalues: u347 (upval), words (upval), u2216 (val), u2235 (val), White (upval)
                            local v1 = a5 or 17
                            local v2 = u347[v1] or v1

                            words(
                                u2216,
                                a3,
                                v1,
                                {
                                    ZIndex = 4,
                                    RichText = true,
                                    Position = UDim2.fromOffset(a1, a2),
                                    Size = UDim2.fromOffset(u2235, v2 + 4),
                                    TextColor3 = a4 or White,
                                    TextTruncate = Enum.TextTruncate.AtEnd,
                                }
                            )

                            return a2 + v2 + 8
                        end

                        v28 = head(36, 132, "Special")
                        special = u1255.special
                        dispatch = if not special then 51 else 50
                    else
                        special = u95.Get(u1255.special)
                        dispatch = 51
                    end
                elseif dispatch < 56 then
                    if dispatch < 52 then
                        dispatch = if not special then 65 else 52
                    else
                        v5 = nil
                        Tiers = u95.Tiers
                        v7 = nil
                        v8 = nil
                        local dispatchExit4 = nil

                        for i82, i83 in Tiers, v7, v8 do
                            local dispatch5 = 53

                            while true do
                                if not (dispatch5 < 54) then
                                    v5 = i83
                                    break
                                end

                                if i83.Id ~= special.Tier then
                                    break
                                else
                                    dispatch5 = 54
                                end
                            end

                            if dispatchExit4 then
                                break
                            end
                        end

                        dispatch = 56
                    end
                elseif dispatch < 57 then
                    v6 = line
                    v7 = 36
                    v8 = v28
                    Name_5 = special.Name
                    v11 = "  <font color=\"#"
                    dispatch = if not v5 then 58 else 57
                else
                    v13 = v5.Color:ToHex()
                    dispatch = if v13 then 59 else 58
                end
            elseif dispatch < 61 then
                if dispatch < 59 then
                    v13 = "E8C882"
                    dispatch = 59
                elseif dispatch < 60 then
                    v14 = "\">"
                    dispatch = if not v5 then 61 else 60
                else
                    Name_6 = v5.Name
                    dispatch = if Name_6 then 62 else 61
                end
            elseif dispatch < 63 then
                if dispatch < 62 then
                    Name_6 = ""
                    dispatch = 62
                else
                    v28 = v6(v7, v8, Name_5 .. v11 .. v13 .. v14 .. Name_6 .. "</font>", White, 20)
                    success_4, err_4 = pcall(u95.CardText, u1255.special, u1255.life)
                    dispatch = if not success_4 then 66 else 63
                end
            elseif dispatch < 64 then
                dispatch = if not err_4 then 66 else 64
            else
                words(
                    u2216,
                    tostring(err_4 or ""):gsub("<[^>]->", ""),
                    14,
                    {
                        TextWrapped = true,
                        ZIndex = 4,
                        Position = UDim2.fromOffset(36, v28),
                        Size = UDim2.fromOffset(u2235, 62),
                        TextYAlignment = Enum.TextYAlignment.Top,
                        TextColor3 = Soft,
                    }
                )

                v28 = v28 + 66
                dispatch = 66
            end
        elseif dispatch < 182 then
            if dispatch < 154 then
                if dispatch < 81 then
                    if dispatch < 78 then
                        if dispatch < 66 then
                            v28 = line(36, v28, "None", Dim)
                            dispatch = 66
                        elseif dispatch < 72 then
                            v28 = head(36, v28 + 6, "Perks + flaws")
                            perks = u1255.perks
                            v6 = nil
                            v7 = nil
                            local dispatchExit5 = nil
                            v1, v12 = a2, a3

                            for i84, i85 in perks, v6, v7 do
                                local dispatch6 = 67

                                while true do
                                    if not (dispatch6 < 69) then
                                        if not (dispatch6 < 70) then
                                            v28 = v10(v11, v13, v15 .. v16, u241)
                                            break
                                        end

                                        v16 = i85
                                        dispatch6 = 70
                                    elseif dispatch6 < 68 then
                                        v4 = u1241.Perks[i85]
                                        v10 = line
                                        v11 = 36
                                        v13 = v28
                                        v15 = "+ "
                                        dispatch6 = if not v4 then 69 else 68
                                    else
                                        v16 = v4.Name
                                        dispatch6 = if v16 then 70 else 69
                                    end
                                end

                                if dispatchExit5 then
                                    break
                                end
                            end

                            dispatch = 72
                        else
                            flaws = u1255.flaws
                            v6 = nil
                            v7 = nil
                            local dispatchExit6 = nil

                            for i86, i87 in flaws, v6, v7 do
                                local dispatch7 = 73

                                while true do
                                    if not (dispatch7 < 75) then
                                        if not (dispatch7 < 76) then
                                            v28 = v11(v13, v14, v16 .. v17, Ember)
                                            break
                                        end

                                        v17 = i87
                                        dispatch7 = 76
                                    elseif dispatch7 < 74 then
                                        v10 = u1241.Flaws[i87]
                                        v11 = line
                                        v13 = 36
                                        v14 = v28
                                        v16 = "- "
                                        dispatch7 = if not v10 then 75 else 74
                                    else
                                        v17 = v10.Name
                                        dispatch7 = if v17 then 76 else 75
                                    end
                                end

                                if dispatchExit6 then
                                    break
                                end
                            end

                            dispatch = 78
                        end
                    elseif dispatch < 79 then
                        dispatch = if #u1255.perks + #u1255.flaws ~= 0 then 80 else 79
                    elseif dispatch < 80 then
                        v28 = line(36, v28, "None", Dim)
                        dispatch = 80
                    else
                        v28 = head(36, v28 + 6, "Stats")
                        success_5, err_5 = pcall(
                            u1241.Mods,
                            {
                                clan = u1255.clan,
                                path = u1255.path,
                                technique = u1255.technique,
                                perks = u1255.perks,
                                flaws = u1255.flaws,
                                special = u1255.special,
                                awakened = u1255.awakened,
                            }
                        )
                        dispatch = if not success_5 then 83 else 81
                    end
                elseif dispatch < 84 then
                    if dispatch < 82 then
                        dispatch = if not err_5 then 83 else 82
                    else
                        v5 = if dispatch < 83 then err_5 else {}
                        dispatch = 84
                    end
                elseif dispatch < 118 then
                    if dispatch < 115 then
                        v6 = Stats
                        v7 = nil
                        v8 = nil
                        local dispatchExit7 = nil

                        for i88, i89 in v6, v7, v8 do
                            local dispatch8 = 85

                            while true do
                                if dispatch8 < 100 then
                                    if dispatch8 < 89 then
                                        if dispatch8 < 87 then
                                            if dispatch8 < 86 then
                                                success_10, err_10 = pcall(
                                                    u1241.Starts,
                                                    {
                                                        clan = u1255.clan,
                                                        path = u1255.path,
                                                        technique = u1255.technique,
                                                        perks = u1255.perks,
                                                        flaws = u1255.flaws,
                                                        special = u1255.special,
                                                        awakened = u1255.awakened,
                                                    }
                                                )
                                                dispatch8 = if not success_10 then 88 else 86
                                            else
                                                dispatch8 = if not err_10 then 88 else 87
                                            end
                                        else
                                            v14 = dispatch8 < 88 and err_10[i89] or 0
                                            dispatch8 = 89
                                        end
                                    elseif dispatch8 < 94 then
                                        if dispatch8 < 93 then
                                            v11 = v14 + (u1255.stats[i89] or 0)
                                            CapOf = u1241.CapOf
                                            v16 = {
                                                clan = u1255.clan,
                                                path = u1255.path,
                                                technique = u1255.technique,
                                                perks = u1255.perks,
                                                flaws = u1255.flaws,
                                                special = u1255.special,
                                                awakened = u1255.awakened,
                                            }
                                            CapPerGrade = Sorcerer.CapPerGrade
                                            level_3 = u1255.level
                                            v22 = 1
                                            GradeAt_3 = Sorcerer.GradeAt
                                            v24 = nil
                                            v25 = nil
                                            local dispatchExit8 = nil

                                            for i90, i91 in GradeAt_3, v24, v25 do
                                                local dispatch9 = 90

                                                while true do
                                                    if not (dispatch9 < 91) then
                                                        v22 = i90 + 1
                                                        break
                                                    end

                                                    if not (i91 <= level_3) then
                                                        break
                                                    else
                                                        dispatch9 = 91
                                                    end
                                                end

                                                if dispatchExit8 then
                                                    break
                                                end
                                            end

                                            dispatch8 = 93
                                        else
                                            v18 = CapPerGrade * (math.min(v22, #Sorcerer.Grades))
                                            success_11, err_11 = pcall(CapOf, v16, i89, v18)
                                            dispatch8 = if not success_11 then 95 else 94
                                        end
                                    elseif dispatch8 < 95 then
                                        v13 = err_11
                                        dispatch8 = 100
                                    elseif dispatch8 < 99 then
                                        CapPerGrade_2 = Sorcerer.CapPerGrade
                                        level_4 = u1255.level
                                        v19 = 1
                                        GradeAt_4 = Sorcerer.GradeAt
                                        v21 = nil
                                        v22 = nil
                                        local dispatchExit9 = nil

                                        for i92, i93 in GradeAt_4, v21, v22 do
                                            local dispatch10 = 96

                                            while true do
                                                if not (dispatch10 < 97) then
                                                    v19 = i92 + 1
                                                    break
                                                end

                                                if not (i93 <= level_4) then
                                                    break
                                                else
                                                    dispatch10 = 97
                                                end
                                            end

                                            if dispatchExit9 then
                                                break
                                            end
                                        end

                                        dispatch8 = 99
                                    else
                                        v13 = CapPerGrade_2 * math.min(v19, #Sorcerer.Grades)
                                        dispatch8 = 100
                                    end
                                elseif dispatch8 < 107 then
                                    if dispatch8 < 102 then
                                        if dispatch8 < 101 then
                                            v14 = v5[i89] or 0
                                            words(
                                                u2216,
                                                string.upper((tostring(i89 or ""))),
                                                16,
                                                {ZIndex = 4, Position = UDim2.fromOffset(36, v28), Size = UDim2.fromOffset(150, 26), TextColor3 = Soft}
                                            )

                                            v16 = {
                                                BackgroundTransparency = 0,
                                                ZIndex = 4,
                                                Position = UDim2.fromOffset(192, v28 + 8),
                                                Size = UDim2.fromOffset(u2235 - 156 - 70, 10),
                                                BackgroundColor3 = Color3.fromRGB(50, 46, 58),
                                            }
                                            v15 = Instance.new("Frame")
                                            v15.BackgroundTransparency = 1
                                            v15.BorderSizePixel = 0
                                            v17 = v16
                                            dispatch8 = if v17 then 102 else 101
                                        else
                                            v17 = {}
                                            dispatch8 = 102
                                        end
                                    elseif dispatch8 < 105 then
                                        v18 = nil
                                        v19 = nil
                                        local dispatchExit10 = nil

                                        for i94, i95 in v17, v18, v19 do
                                            local dispatch11 = 103

                                            while true do
                                                v15[i94] = i95
                                                break
                                            end

                                            if dispatchExit10 then
                                                break
                                            end
                                        end

                                        dispatch8 = 105
                                    elseif dispatch8 < 106 then
                                        v15.Parent = u2216
                                        v16 = {BackgroundTransparency = 0, ZIndex = 5}
                                        v17 = UDim2.fromScale
                                        dispatch8 = if not (v13 > 0) then 107 else 106
                                    else
                                        v18 = math.clamp(v11 / v13, 0, 1)
                                        dispatch8 = 108
                                    end
                                elseif dispatch8 < 109 then
                                    if dispatch8 < 108 then
                                        v18 = 0
                                        dispatch8 = 108
                                    else
                                        v16.Size = v17(v18, 1)
                                        v16.BackgroundColor3 = Gold
                                        v17 = Instance.new("Frame")
                                        v17.BackgroundTransparency = 1
                                        v17.BorderSizePixel = 0
                                        v18 = v16
                                        dispatch8 = if v18 then 110 else 109
                                    end
                                elseif dispatch8 < 110 then
                                    v18 = {}
                                    dispatch8 = 110
                                else
                                    if not (dispatch8 < 113) then
                                        v17.Parent = v15
                                        words(
                                            u2216,
                                            tostring((math.max(0, v11 + v14))),
                                            17,
                                            {
                                                ZIndex = 4,
                                                Position = UDim2.fromOffset(u2235 + 36 - 64, v28),
                                                Size = UDim2.fromOffset(64, 26),
                                                TextXAlignment = Enum.TextXAlignment.Right,
                                            }
                                        )

                                        v28 = v28 + 34
                                        break
                                    end

                                    v19 = nil
                                    v20 = nil
                                    local dispatchExit11 = nil

                                    for i96, i97 in v18, v19, v20 do
                                        local dispatch12 = 111

                                        while true do
                                            v17[i96] = i97
                                            break
                                        end

                                        if dispatchExit11 then
                                            break
                                        end
                                    end

                                    dispatch8 = 113
                                end
                            end

                            if dispatchExit7 then
                                break
                            end
                        end

                        dispatch = 115
                    else
                        v28 = head(v31, 132, "Skill tree")
                        v5 = {}
                        tree = u1255.tree
                        v7 = nil
                        v8 = nil
                        local dispatchExit12 = nil

                        for i98, i99 in tree, v7, v8 do
                            local dispatch13 = 116

                            while true do
                                v5[i99] = true
                                break
                            end

                            if dispatchExit12 then
                                break
                            end
                        end

                        dispatch = 118
                    end
                elseif dispatch < 126 then
                    v6 = {}
                    v7 = 0
                    v8 = {}
                    v9 = v5
                    v10 = nil
                    v11 = nil
                    local dispatchExit13 = nil

                    for i100 in v9, v10, v11 do
                        local dispatch14 = 119

                        while true do
                            if dispatch14 < 122 then
                                if dispatch14 < 120 then
                                    dispatch14 = if not u115.ById[i100] then 121 else 120
                                elseif dispatch14 < 121 then
                                    table.insert(v6, u115.ById[i100])
                                    break
                                else
                                    dispatch14 = if not u115.Key[i100] then 123 else 122
                                end
                            elseif dispatch14 < 123 then
                                table.insert(v8, u115.Key[i100])
                                break
                            else
                                if not (dispatch14 < 124) then
                                    v7 = v7 + 1
                                    break
                                end

                                if not u115.Ext[i100] then
                                    break
                                else
                                    dispatch14 = 124
                                end
                            end
                        end

                        if dispatchExit13 then
                            break
                        end
                    end

                    dispatch = 126
                else
                    table.sort(
                        v6,
                        function(a1, a2) -- Line: 1585
                            return (a1.Curse or 0) < (a2.Curse or 0)
                        end
                    )

                    v30 = view(v5)
                    v28 = line(v31, v28, string.format("%d moves  -  %d upgrades  -  %d / %d CP", #v6, v7, cpSpent(v5), cpTotal()), Soft, 16)
                    v7 = math.floor(u2235 / 68)
                    v9 = v6
                    v10 = nil
                    v11 = nil
                    local dispatchExit14 = nil

                    for i101, i102 in v9, v10, v11 do
                        local Name
                        local dispatch15 = 127

                        while true do
                            if dispatch15 < 135 then
                                if dispatch15 < 131 then
                                    if dispatch15 < 129 then
                                        if not (dispatch15 < 128) then
                                            v17 = box(
                                                u2216,
                                                {ZIndex = 3, Position = UDim2.fromOffset(v31 + (i101 - 1) % v7 * 68, v28 + math.floor((i101 - 1) / v7) * 68), Size = UDim2.fromOffset(62, 62)}
                                            )
                                            v18 = icon
                                            v19 = v17
                                            dispatch15 = if not i102.Icon then 130 else 129
                                        elseif v7 * 6 < i101 then
                                            dispatchExit14 = 154
                                            break
                                        else
                                            dispatch15 = 128
                                        end
                                    elseif dispatch15 < 130 then
                                        Icon = i102.Icon
                                        dispatch15 = 141
                                    else
                                        dispatch15 = if not i102.Name then 132 else 131
                                    end
                                elseif dispatch15 < 133 then
                                    if dispatch15 < 132 then
                                        Name = i102.Name
                                        dispatch15 = 136
                                    else
                                        SkillOf = u115.SkillOf
                                        technique_2 = u1255.technique
                                        success_6, err_6 = pcall(SkillOf, i102, technique_2)
                                        dispatch15 = if not success_6 then 135 else 133
                                    end
                                elseif dispatch15 < 134 then
                                    dispatch15 = if not err_6 then 135 else 134
                                else
                                    Name = err_6
                                    dispatch15 = 136
                                end
                            elseif dispatch15 < 139 then
                                if dispatch15 < 137 then
                                    if dispatch15 < 136 then
                                        Name = i102.Id
                                        dispatch15 = 136
                                    else
                                        success_7, err_7 = pcall(
                                            ((function(Name) -- upvalues: u215 (upval)
                                                return function() -- Line: 1021; upvalues: u215 (upval), Name (val)
                                                    return u215 and u215.Get(Name)
                                                end
                                            end)(Name))
                                        )
                                        dispatch15 = if not success_7 then 138 else 137
                                    end
                                else
                                    v15 = if dispatch15 < 138 then err_7 else nil
                                    dispatch15 = 139
                                end
                            elseif dispatch15 < 141 then
                                if dispatch15 < 140 then
                                    Icon = v15
                                    dispatch15 = if not Icon then 141 else 140
                                else
                                    Icon = v15.Icon
                                    dispatch15 = 141
                                end
                            elseif dispatch15 < 151 then
                                v16 = v18(v19, Icon, 52, UDim2.fromOffset(5, 5))
                                v16.ZIndex = 5
                                v16 = 0
                                local dispatchExit15 = nil

                                for i103 = 1, 3 do
                                    local dispatch16 = 142

                                    while true do
                                        if dispatch16 < 144 then
                                            if dispatch16 < 143 then
                                                v24 = u115.ExtsOf[i102.Id]
                                                dispatch16 = if v24 then 144 else 143
                                            else
                                                v24 = {}
                                                dispatch16 = 144
                                            end
                                        elseif dispatch16 < 145 then
                                            v21 = v24[i103]
                                            dispatch16 = if v21 then 146 else 145
                                        else
                                            if not (dispatch16 < 146) then
                                                v22 = nil
                                                v23 = nil
                                                local dispatchExit16 = nil

                                                for i104, i105 in v21, v22, v23 do
                                                    local dispatch17 = 147

                                                    while true do
                                                        if not (dispatch17 < 148) then
                                                            v16 = v16 + 1
                                                            break
                                                        end

                                                        if not v5[i105.Id] then
                                                            break
                                                        else
                                                            dispatch17 = 148
                                                        end
                                                    end

                                                    if dispatchExit16 then
                                                        break
                                                    end
                                                end

                                                break
                                            end

                                            v21 = {}
                                            dispatch16 = 146
                                        end
                                    end

                                    if dispatchExit15 then
                                        break
                                    end
                                end

                                if not dispatchExit15 then end

                                dispatch15 = 151
                            else
                                if not (dispatch15 < 152) then
                                    words(
                                        v17,
                                        tostring(v16),
                                        15,
                                        {
                                            ZIndex = 6,
                                            Position = UDim2.fromOffset(36, 38),
                                            Size = UDim2.fromOffset(22, 20),
                                            TextXAlignment = Enum.TextXAlignment.Right,
                                            TextColor3 = Gold,
                                        }
                                    )
                                    break
                                end

                                if not (v16 > 0) then
                                    break
                                else
                                    dispatch15 = 152
                                end
                            end
                        end

                        if dispatchExit14 then
                            break
                        end
                    end

                    dispatch = 154
                end
            elseif dispatch < 169 then
                if dispatch < 159 then
                    if dispatch < 155 then
                        v28 = v28 + (math.min(6, (math.ceil(#v6 / v7))) * 68 + 10)
                        dispatch = if not (#v8 > 0) then 158 else 155
                    elseif dispatch < 158 then
                        v28 = head(v31, v28, "Keystones")
                        v9 = v8
                        v10 = nil
                        v11 = nil
                        local dispatchExit17 = nil

                        for i106, i107 in v9, v10, v11 do
                            local dispatch18 = 156

                            while true do
                                v28 = line(v31, v28, i107.Name, Gold)
                                break
                            end

                            if dispatchExit17 then
                                break
                            end
                        end

                        if not dispatchExit17 then end

                        dispatch = 158
                    else
                        dispatch = if not (v30.Points < 0) then 160 else 159
                    end
                elseif dispatch < 161 then
                    if dispatch < 160 then
                        v9 = line(v31, v28, "OVER ON CURSE POINTS", Ember)
                        dispatch = 160
                    else
                        v28 = head(v2, 132, "Binding vows")
                        dispatch = if #u1255.vows ~= 0 then 162 else 161
                    end
                elseif dispatch < 162 then
                    v28 = line(v2, v28, "None", Dim)
                    dispatch = 162
                else
                    vows = u1255.vows
                    v10 = nil
                    v11 = nil
                    local dispatchExit18 = nil

                    for i108, i109 in vows, v10, v11 do
                        local dispatch19 = 163

                        while true do
                            if dispatch19 < 165 then
                                if dispatch19 < 164 then
                                    v8 = u1243.Drafts[i109]

                                    if not v8 then
                                        break
                                    else
                                        dispatch19 = 164
                                    end
                                else
                                    success_9, err_9 = pcall(u1243.Sentence, v8)
                                    v17 = words
                                    Name_8 = v8.Name
                                    dispatch19 = if not success_9 then 166 else 165
                                end
                            else
                                if dispatch19 < 166 then
                                    v23 = tostring(err_9 or ""):gsub("<[^>]->", "")
                                else
                                    if not (dispatch19 < 167) then
                                        v17 = v17(
                                            u2216,
                                            "<font color=\"#E8C882\">" .. Name_8 .. ":</font> " .. v23,
                                            16,
                                            {
                                                TextWrapped = true,
                                                RichText = true,
                                                ZIndex = 4,
                                                Position = UDim2.fromOffset(v2, v28),
                                                Size = UDim2.fromOffset(u2235, 72),
                                                TextYAlignment = Enum.TextYAlignment.Top,
                                            }
                                        )
                                        v28 = v28 + 78
                                        break
                                    end

                                    v23 = ""
                                end

                                dispatch19 = 167
                            end
                        end

                        if dispatchExit18 then
                            break
                        end
                    end

                    dispatch = 169
                end
            elseif dispatch < 175 then
                if dispatch < 173 then
                    v28 = head(v2, v28 + 6, "Progression")
                    Grades_3 = Sorcerer.Grades
                    level_2 = u1255.level
                    v6 = 1
                    GradeAt_2 = Sorcerer.GradeAt
                    v20 = nil
                    v21 = nil
                    local dispatchExit19 = nil

                    for i110, i111 in GradeAt_2, v20, v21 do
                        local dispatch20 = 170

                        while true do
                            if not (dispatch20 < 171) then
                                v6 = i110 + 1
                                break
                            end

                            if not (i111 <= level_2) then
                                break
                            else
                                dispatch20 = 171
                            end
                        end

                        if dispatchExit19 then
                            break
                        end
                    end

                    dispatch = 173
                elseif dispatch < 174 then
                    v28 = line(v2, v28, "Grade: " .. Grades_3[math.min(v6, #Sorcerer.Grades)], White)
                    dispatch = if u1255.side ~= "curse" then 175 else 174
                else
                    v15 = "Curse User"
                    dispatch = 176
                end
            elseif dispatch < 180 then
                if dispatch < 176 then
                    v15 = "Jujutsu Sorcerer"
                    dispatch = 176
                else
                    v28 = line(v2, v28, "Starts as: " .. v15, White)
                    v9 = line
                    v10 = v2
                    v11 = v28
                    v14 = "Job: "
                    v16 = u273
                    v17 = nil
                    v18 = nil
                    local dispatchExit20 = nil

                    for i112, i113 in v16, v17, v18 do
                        local dispatch21 = 177

                        while true do
                            if not (dispatch21 < 178) then
                                job_2 = i113.Name
                                dispatchExit20 = 181
                                break
                            end

                            if i113.Id ~= u1255.job then
                                break
                            else
                                dispatch21 = 178
                            end
                        end

                        if dispatchExit20 then
                            break
                        end
                    end

                    dispatch = if dispatchExit20 == 181 then 181 else 180
                end
            elseif dispatch < 181 then
                job_2 = u1255.job
                dispatch = 181
            else
                dispatch = if u1255.job == "contractor" then 183 else 182
            end
        elseif dispatch < 196 then
            if dispatch < 189 then
                if dispatch < 185 then
                    if dispatch < 183 then
                        dispatch = if u1255.job ~= "killer" then 184 else 183
                    else
                        v16 = if dispatch < 184 then " (" .. u279[u1255.rank or 1] .. ")" else ""
                        dispatch = 185
                    end
                elseif dispatch < 187 then
                    if dispatch < 186 then
                        v28 = v9(v10, v11, v14 .. job_2 .. v16, White)
                        dispatch = if u1255.path ~= "Maki" then 193 else 186
                    else
                        dispatch = if not u1255.awakened then 188 else 187
                    end
                else
                    v15 = if dispatch < 188 then "AWAKENED" else "not yet"
                    dispatch = 189
                end
            elseif dispatch < 192 then
                if dispatch < 190 then
                    v13 = "Awakening: " .. v15
                    dispatch = if not u1255.awakened then 191 else 190
                else
                    v14 = if dispatch < 191 then Gold else White
                    dispatch = 192
                end
            elseif dispatch < 194 then
                if dispatch < 193 then
                    v28 = line(v2, v28, v13, v14)
                    dispatch = 193
                else
                    dispatch = if u1255.technique ~= "Rika" then 200 else 194
                end
            elseif dispatch < 195 then
                dispatch = if not u195 then 200 else 195
            else
                success_8, err_8 = pcall(u195.Tier, u1255.bond)
                v11 = line
                v13 = v2
                v14 = v28
                v16 = "Rika's bond: "
                dispatch = if not success_8 then 198 else 196
            end
        elseif dispatch < 203 then
            if dispatch < 199 then
                if dispatch < 197 then
                    dispatch = if not err_8 then 198 else 197
                else
                    Name_7 = if dispatch < 198 then err_8.Name else tostring(u1255.bond)
                    dispatch = 199
                end
            elseif dispatch < 201 then
                if dispatch < 200 then
                    v28 = v11(v13, v14, v16 .. Name_7, White)
                    dispatch = 200
                else
                    dispatch = if u1255.technique ~= "Ten Shadows" then 205 else 201
                end
            elseif dispatch < 202 then
                dispatch = if not (#u1255.tamed > 0) then 203 else 202
            else
                v15 = table.concat(u1255.tamed, ", ")
                dispatch = 204
            end
        elseif dispatch < 206 then
            if dispatch < 204 then
                v15 = "none"
                dispatch = 204
            elseif dispatch < 205 then
                v28 = line(v2, v28, "Tamed: " .. v15, White)
                dispatch = 205
            else
                v9 = u1241.Check(v26)
                v28 = v28 + 6
                v15 = string.format("Lineage %d / %d points", u1241.Spent(v26), u1241.Budget(v26))
                dispatch = if not v9 then 207 else 206
            end
        elseif not (dispatch < 208) then
            if not (dispatch < 211) then
                v11 = line(v2, v28, format_4("Stats %d / %d points", v17, (Sorcerer.StartingPoints or 5) + (Sorcerer.PointsPerLevel or 17) * (u1255.level - 1)), Soft, 16)
                UIKit.Rule(
                    u2216,
                    {
                        Kind = "lr",
                        ZIndex = 4,
                        Width = v1 - 72,
                        Position = UDim2.fromOffset(36, v12 - 56),
                    }
                )

                words(
                    u2216,
                    "C A L A M I T Y   B U I L D   M A K E R",
                    16,
                    {
                        ZIndex = 4,
                        Position = UDim2.fromOffset(36, v12 - 44),
                        Size = UDim2.fromOffset(600, 22),
                        TextColor3 = Dim,
                    }
                )

                words(
                    u2216,
                    "by " .. LocalPlayer.DisplayName,
                    15,
                    {
                        ZIndex = 4,
                        Position = UDim2.fromOffset(v1 - 36 - 400, v12 - 44),
                        Size = UDim2.fromOffset(400, 22),
                        TextXAlignment = Enum.TextXAlignment.Right,
                        TextColor3 = Dim,
                    }
                )

                return u2216
            end

            v28 = line(v2, v28, v15, v16, 16)
            format_4 = string.format
            v17 = 0
            v18 = Stats
            v19 = nil
            v20 = nil
            local dispatchExit21 = nil

            for i114, i115 in v18, v19, v20 do
                local dispatch22 = 209

                while true do
                    v17 = v17 + (u1255.stats[i115] or 0)
                    break
                end

                if dispatchExit21 then
                    break
                end
            end

            dispatch = 211
        else
            v16 = if dispatch < 207 then Soft else Ember
            dispatch = 208
        end
    end
end

local function renderSummary()
    -- Line: 1671
    -- upvalues: section (val), ScrollingFrame (val), drawCard (val), u1255 (ref), u1241 (val), view (val), Stats (val)
    -- upvalues: Sorcerer (val), words (val), Ember (val)
    local v1, v2
    local v3 = section(0, "Your build card", "CARD shows it full screen with nothing else on it - screenshot it there.")
    local v4 = {
        ZIndex = 3,
        Position = UDim2.fromOffset(0, v3),
        Size = UDim2.fromOffset(1600, 900),
    }
    local v5 = Instance.new("Frame")
    v5.BackgroundTransparency = 1
    v5.BorderSizePixel = 0

    for i, j in v4 or {} do
        v5[i] = j
    end

    v5.Parent = ScrollingFrame
    local UIScale = Instance.new("UIScale")
    UIScale.Scale = 0.7
    UIScale.Parent = v5

    drawCard(v5, 1600, 900)

    local v6 = {
        clan = u1255.clan,
        path = u1255.path,
        technique = u1255.technique,
        perks = u1255.perks,
        flaws = u1255.flaws,
        special = u1255.special,
        awakened = u1255.awakened,
    }
    v5 = {}
    v4, v1, v2 = u1241.Check(v6)

    if not v4 then
        table.insert(v5, "Lineage " .. (if v1 ~= "over" then "past the flaw cap" else (tostring(v2)) .. " points over"))
    end

    if view().Points < 0 then
        table.insert(v5, "Curse Points over")
    end

    local v7 = 0

    for k, n in Stats do
        v7 = v7 + (u1255.stats[n] or 0)
    end

    if (Sorcerer.StartingPoints or 5) + (Sorcerer.PointsPerLevel or 17) * (u1255.level - 1)
        < v7 then
        table.insert(v5, "Stat points over")
    end

    v3 = v3 + 660

    if #v5 > 0 then
        words(
            ScrollingFrame,
            "Not legal in game: " .. (table.concat(v5, ", ")) .. ".",
            16,
            {
                ZIndex = 4,
                Position = UDim2.fromOffset(4, v3),
                Size = UDim2.fromOffset(1100, 24),
                TextColor3 = Ember,
            }
        )

        v3 = v3 + 30
    end

    return v3
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "BuildMakerOverlay"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 60
ScreenGui.Enabled = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = u1229
ScreenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
local u735, u736 = UIKit.Root(ScreenGui)
local u750 = frame(
    u735,
    {
        BackgroundTransparency = 0.06,
        ZIndex = 1,
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(8, 6, 12),
    }
)
local u1319 = frame(
    u735,
    {ZIndex = 2, Size = UDim2.fromScale(1, 1)}
)
local u1321 = nil

local function closeOverlay() -- Line: 1714; upvalues: ScreenGui (val), u1321 (ref), clear (val), u1319 (val)
    ScreenGui.Enabled = false
    u1321 = nil

    clear(u1319)
end

local function openCard()
    -- Line: 1720
    -- upvalues: clear (val), u1319 (val), u1321 (ref), ScreenGui (val), fitTo (val), u735 (val), u736 (val)
    -- upvalues: drawCard (val), words (val), UserInputService (val), Dim (val), clickable (val), u750 (val)
    -- upvalues: closeOverlay (val), selectIn (ref)
    clear(u1319)

    u1321 = "card"
    ScreenGui.Enabled = true
    local v1 = {
        ZIndex = 2,
        Size = UDim2.fromOffset(1600, 900),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
    }
    local v2 = Instance.new("Frame")
    v2.BackgroundTransparency = 1
    v2.BorderSizePixel = 0

    for i, j in v1 or {} do
        v2[i] = j
    end

    v2.Parent = u1319
    fitTo(v2, 1600, 900, u735, u736)
    drawCard(v2, 1600, 900)

    words(
        u1319,
        if not UserInputService.GamepadEnabled then if not UserInputService.TouchEnabled then "Click or press Esc to close" else if UserInputService.KeyboardEnabled then "Click or press Esc to close" else "Tap to close" else if UserInputService.KeyboardEnabled then if not UserInputService.TouchEnabled then "Click or press Esc to close" else if UserInputService.KeyboardEnabled then "Click or press Esc to close" else "Tap to close" else "Press B to close",
        14,
        {
            ZIndex = 3,
            AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.new(0.5, 0, 1, -8),
            Size = UDim2.fromOffset(400, 20),
            TextXAlignment = Enum.TextXAlignment.Center,
            TextColor3 = Dim,
        }
    )

    clickable(u750, closeOverlay)
    task.defer(selectIn, u1319)
end

local function v28() -- Line: 1733; upvalues: u1255 (ref), HttpService (val)
    local v1 = table.clone(u1255)
    v1.saved = nil

    return HttpService:JSONEncode(v1)
end

local function adopt(a1)
    -- Line: 1738
    -- upvalues: blank (val), u1241 (val), u95 (val), u272 (val), Stats (val), u1255 (ref), settle (val)
    local v1, v2

    if type(a1) ~= "table" then
        return false
    end

    local v3 = blank()
    local v4 = nil
    local v5 = nil
    local v6 = a1

    for i, j in v3, v4, v5 do
        v2 = v6[i]

        if v2 == nil then
            if v2 ~= nil and j == nil and type(v2) == "string" then
                v3[i] = v2
            end
        elseif (type(v2)) == type(j) or v2 ~= nil and j == nil and type(v2) == "string" then
            v3[i] = v2
        end
    end

    for k, n in {"clan", "technique", "special"} do
        if type(v6[n]) == "string" then
            v3[n] = v6[n]
        end
    end

    if not u1241.Paths[v3.path] then
        v3.path = "Sorcerer"
    end

    if not v3.clan or not u1241.Clans[v3.clan] then
        v3.clan = "None"
    end

    if v3.technique and not u1241.Techniques[v3.technique] then
        v3.technique = nil
    end

    if v3.special and not u95.Get(v3.special) then
        v3.special = nil
    end

    v3.level = math.clamp(math.floor(tonumber(v3.level) or u272), 1, u272)
    local v7 = {}

    for m, i5 in Stats do
        v1 = math.floor((tonumber(v3.stats[i5])) or 0)
        v7[i5] = (math.max(0, v1))
    end

    v3.stats = v7
    u1255 = v3

    settle()

    return true
end

local function openCode()
    -- Line: 1779
    -- upvalues: clear (val), u1319 (val), u1321 (ref), ScreenGui (val), fitTo (val), u735 (val), u736 (val)
    -- upvalues: UIKit (val), words (val), Soft (val), u1255 (ref), HttpService (val), button (val), adopt (val)
    -- upvalues: TextBox (val), render (ref), u241 (val), u1283 (val), u1285 (ref), Ember (val), closeOverlay (val)
    -- upvalues: selectIn (ref)
    clear(u1319)

    u1321 = "code"
    ScreenGui.Enabled = true
    local v1 = u1319
    local v2 = {
        ZIndex = 2,
        Size = UDim2.fromOffset(1000, 520),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
    }
    local v3 = Instance.new("Frame")
    v3.BackgroundTransparency = 1
    v3.BorderSizePixel = 0

    for i, j in v2 or {} do
        v3[i] = j
    end

    v3.Parent = v1
    fitTo(v3, 1000, 520, u735, u736)

    UIKit.Panel(
        v3,
        {ZIndex = 1, Size = Vector2.new(1000, 520)}
    )

    words(
        v3,
        "BUILD CODE",
        28,
        {
            ZIndex = 4,
            Position = UDim2.fromOffset(30, 20),
            Size = UDim2.fromOffset(500, 36),
        }
    )

    words(
        v3,
        "Copy it (Ctrl+A, Ctrl+C) to share, or paste one in and press IMPORT.",
        15,
        {
            ZIndex = 4,
            Position = UDim2.fromOffset(30, 58),
            Size = UDim2.fromOffset(900, 22),
            TextColor3 = Soft,
        }
    )

    local TextBox_2 = Instance.new("TextBox")
    TextBox_2.Size = UDim2.fromOffset(940, 330)
    TextBox_2.Position = UDim2.fromOffset(30, 92)
    TextBox_2.BackgroundTransparency = 1
    TextBox_2.BorderSizePixel = 0

    UIKit.Piece(
        v3,
        "well",
        {
            Name = "CodeWell",
            ZIndex = 3,
            Size = UDim2.fromOffset(948, 338),
            Position = UDim2.fromOffset(26, 88),
        }
    )

    TextBox_2.TextWrapped = true
    TextBox_2.MultiLine = true
    TextBox_2.ClearTextOnFocus = false
    TextBox_2.TextXAlignment = Enum.TextXAlignment.Left
    TextBox_2.TextYAlignment = Enum.TextYAlignment.Top
    TextBox_2.FontFace = Font.new("rbxasset://fonts/families/RobotoMono.json")
    TextBox_2.TextSize = 16
    TextBox_2.TextColor3 = Soft
    local v4 = table.clone(u1255)
    v4.saved = nil
    TextBox_2.Text = HttpService:JSONEncode(v4)
    TextBox_2.ZIndex = 4
    TextBox_2.Parent = v3

    button(
        v3,
        "IMPORT",
        30,
        446,
        180,
        "ok",
        function()
            -- Line: 1806
            -- upvalues: HttpService (upval), TextBox_2 (val), adopt (upval), TextBox (upval), u1255 (upval)
            -- upvalues: ScreenGui (upval), u1321 (upval), clear (upval), u1319 (upval), render (upval), u241 (upval)
            -- upvalues: u1283 (upval), Soft (upval), u1285 (upval), Ember (upval)
            local v1
            local success, err = pcall(HttpService.JSONDecode, HttpService, TextBox_2.Text)

            if success and adopt(err) then
                TextBox.Text = u1255.name
                ScreenGui.Enabled = false
                u1321 = nil

                clear(u1319)
                render()

                v1 = u241
                u1283.Text = "Build imported."
                u1283.TextColor3 = v1 or Soft
                u1285 = os.clock()
                local u32 = u1285

                task.delay(
                    5,
                    function() -- Line: 499; upvalues: u1285 (upval), u32 (val), u1283 (upval)
                        if u1285 == u32 then
                            u1283.Text = ""
                        end
                    end
                )

                return
            end

            v1 = Ember
            u1283.Text = "That isn't a build code."
            u1283.TextColor3 = v1 or Soft
            u1285 = os.clock()
            local u47 = u1285

            task.delay(
                5,
                function() -- Line: 499; upvalues: u1285 (upval), u47 (val), u1283 (upval)
                    if u1285 == u47 then
                        u1283.Text = ""
                    end
                end
            )
        end
    )

    button(v3, "CLOSE", 790, 446, 180, "no", closeOverlay)
    task.defer(selectIn, u1319)
end

local function openLoad()
    -- Line: 1821
    -- upvalues: clear (val), u1319 (val), u1321 (ref), ScreenGui (val), fitTo (val), u735 (val), u736 (val)
    -- upvalues: UIKit (val), words (val), button (val), closeOverlay (val), Builds (val), Ember (val), box (val)
    -- upvalues: Dim (val), Gold (val), Soft (val), adopt (val), TextBox (val), u1255 (ref), render (ref), u241 (val)
    -- upvalues: u1283 (val), u1285 (ref), selectIn (ref)
    local fill
    clear(u1319)

    u1321 = "load"
    ScreenGui.Enabled = true
    local v1 = u1319
    local v2 = {
        ZIndex = 2,
        Size = UDim2.fromOffset(1000, 760),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
    }
    local v3 = Instance.new("Frame")
    v3.BackgroundTransparency = 1
    v3.BorderSizePixel = 0

    for i, j in v2 or {} do
        v3[i] = j
    end

    v3.Parent = v1
    fitTo(v3, 1000, 760, u735, u736)

    UIKit.Panel(
        v3,
        {ZIndex = 1, Size = Vector2.new(1000, 760)}
    )

    words(
        v3,
        "SAVED BUILDS",
        28,
        {
            ZIndex = 4,
            Position = UDim2.fromOffset(30, 20),
            Size = UDim2.fromOffset(500, 36),
        }
    )

    button(v3, "CLOSE", 790, 22, 180, "no", closeOverlay)

    v2 = {
        ZIndex = 3,
        Position = UDim2.fromOffset(30, 76),
        Size = UDim2.fromOffset(940, 660),
    }
    local u91 = Instance.new("Frame")
    u91.BackgroundTransparency = 1
    u91.BorderSizePixel = 0

    for k, n in v2 or {} do
        u91[k] = n
    end

    u91.Parent = v3

    function fill()
        -- Line: 1832
        -- upvalues: clear (upval), u91 (val), Builds (upval), words (upval), Ember (upval), box (upval), Dim (upval)
        -- upvalues: Gold (upval), Soft (upval), button (upval), adopt (upval), TextBox (upval), u1255 (upval)
        -- upvalues: ScreenGui (upval), u1321 (upval), u1319 (upval), render (upval), u241 (upval), u1283 (upval)
        -- upvalues: u1285 (upval), fill (val)
        clear(u91)

        if not Builds then
            words(
                u91,
                "Saving isn't available here.",
                16,
                {ZIndex = 4, Size = UDim2.fromOffset(600, 24), TextColor3 = Ember}
            )
            return
        end

        local v1 = Builds
        local success, err = pcall(Builds.InvokeServer, v1, "list")

        if success and type(err) == "table" then
            local v2, v3, v4

            for i = 1, 12 do
                v2 = err[i]
                v3 = (i - 1) * 54
                v4 = box(
                    u91,
                    {
                        ZIndex = 3,
                        Position = UDim2.fromOffset(0, v3),
                        Size = UDim2.fromOffset(940, 48),
                    }
                )

                words(
                    v4,
                    tostring(i),
                    18,
                    {
                        ZIndex = 4,
                        Position = UDim2.fromOffset(12, 10),
                        Size = UDim2.fromOffset(30, 26),
                        TextColor3 = Dim,
                    }
                )

                if type(v2) ~= "table" then
                    words(
                        v4,
                        "Empty",
                        16,
                        {
                            ZIndex = 4,
                            Position = UDim2.fromOffset(50, 12),
                            Size = UDim2.fromOffset(300, 24),
                            TextColor3 = Dim,
                        }
                    )

                    button(
                        v4,
                        "SAVE HERE",
                        628,
                        6,
                        150,
                        "ok",
                        function()
                            -- Line: 1872
                            -- upvalues: u1255 (upval), TextBox (upval), Builds (upval), i (val), u241 (upval)
                            -- upvalues: Ember (upval), u1283 (upval), Soft (upval), u1285 (upval), fill (upval)
                            u1255.name = TextBox.Text
                            local v1 = u1255
                            local success, err, v2 = pcall(Builds.InvokeServer, Builds, "save", i, v1)
                            local v3 = if not success or not err then
                                "Couldn't save (" .. (tostring(v2)) .. ")."
                            else
                                "Saved to slot " .. i .. "."
                            u1283.Text = v3
                            u1283.TextColor3 = (if not success then
                                Ember
                            else
                                if not err then Ember else u241)
                                or Soft
                            u1285 = os.clock()
                            local u42 = u1285

                            task.delay(
                                5,
                                function() -- Line: 499; upvalues: u1285 (upval), u42 (val), u1283 (upval)
                                    if u1285 == u42 then
                                        u1283.Text = ""
                                    end
                                end
                            )

                            fill()
                        end
                    )
                else
                    words(
                        v4,
                        tostring(v2.name or "Build"),
                        18,
                        {
                            ZIndex = 4,
                            Position = UDim2.fromOffset(50, 4),
                            Size = UDim2.fromOffset(420, 24),
                            TextColor3 = Gold,
                            TextTruncate = Enum.TextTruncate.AtEnd,
                        }
                    )

                    words(
                        v4,
                        string.format("%s  -  %s  -  Curse %s", tostring(v2.clan or "no clan"), tostring(v2.technique or v2.path or ""), (tostring(v2.level or "?"))),
                        13,
                        {
                            ZIndex = 4,
                            Position = UDim2.fromOffset(50, 26),
                            Size = UDim2.fromOffset(420, 18),
                            TextColor3 = Soft,
                        }
                    )

                    button(
                        v4,
                        "LOAD",
                        500,
                        6,
                        120,
                        "ok",
                        function()
                            -- Line: 1851
                            -- upvalues: Builds (upval), i (val), adopt (upval), TextBox (upval), u1255 (upval)
                            -- upvalues: ScreenGui (upval), u1321 (upval), clear (upval), u1319 (upval), render (upval)
                            -- upvalues: u241 (upval), u1283 (upval), Soft (upval), u1285 (upval)
                            local v1 = Builds
                            local success, err = pcall(Builds.InvokeServer, v1, "get", i)

                            if success and adopt(err) then
                                TextBox.Text = u1255.name
                                ScreenGui.Enabled = false
                                u1321 = nil

                                clear(u1319)
                                render()

                                v1 = "Loaded " .. u1255.name .. "."
                                local v2 = u241
                                u1283.Text = v1
                                u1283.TextColor3 = v2 or Soft
                                u1285 = os.clock()
                                local u36 = u1285

                                task.delay(
                                    5,
                                    function() -- Line: 499; upvalues: u1285 (upval), u36 (val), u1283 (upval)
                                        if u1285 == u36 then
                                            u1283.Text = ""
                                        end
                                    end
                                )
                            end
                        end
                    )

                    button(
                        v4,
                        "SAVE HERE",
                        628,
                        6,
                        150,
                        "neutral",
                        function()
                            -- Line: 1860
                            -- upvalues: u1255 (upval), TextBox (upval), Builds (upval), i (val), u241 (upval)
                            -- upvalues: Ember (upval), u1283 (upval), Soft (upval), u1285 (upval), fill (upval)
                            u1255.name = TextBox.Text
                            local v1 = u1255
                            local success, err, v2 = pcall(Builds.InvokeServer, Builds, "save", i, v1)
                            local v3 = if not success or not err then
                                "Couldn't save (" .. (tostring(v2)) .. ")."
                            else
                                "Saved to slot " .. i .. "."
                            u1283.Text = v3
                            u1283.TextColor3 = (if not success then
                                Ember
                            else
                                if not err then Ember else u241)
                                or Soft
                            u1285 = os.clock()
                            local u42 = u1285

                            task.delay(
                                5,
                                function() -- Line: 499; upvalues: u1285 (upval), u42 (val), u1283 (upval)
                                    if u1285 == u42 then
                                        u1283.Text = ""
                                    end
                                end
                            )

                            fill()
                        end
                    )

                    button(
                        v4,
                        "DELETE",
                        786,
                        6,
                        120,
                        "no",
                        function() -- Line: 1866; upvalues: Builds (upval), i (val), fill (upval)
                            local v1 = Builds
                            pcall(Builds.InvokeServer, v1, "delete", i)
                            fill()
                        end
                    )
                end
            end

            return
        end

        words(
            u91,
            "Couldn't read your saves.",
            16,
            {ZIndex = 4, Size = UDim2.fromOffset(600, 24), TextColor3 = Ember}
        )
    end

    task.spawn(function() -- Line: 1881; upvalues: fill (val), selectIn (upval), u1319 (upval)
        fill()
        selectIn(u1319)
    end)
end

local u1323 = {}
local v29 = 1812

for i8, i9 in {
    {"CLOSE", "no", 130},
    {"CARD", "ok", 120},
    {"CODE", "neutral", 120},
    {"SAVES", "neutral", 130},
    {"NEW", "neutral", 110},
} do
    v29 = v29 - i9[3]
    local u1330 = i9[1]

    table.insert(
        u1323,
        {
            gui = (button(
                u1271,
                u1330,
                v29,
                20,
                i9[3],
                i9[2],
                function()
                    -- Line: 1899
                    -- upvalues: u1330 (val), closeWindow (ref), u1255 (ref), TextBox (val), openCard (val)
                    -- upvalues: openCode (val), openLoad (val), blank (val), settle (val), render (ref)
                    if u1330 == "CLOSE" then
                        closeWindow()
                        return
                    end

                    if u1330 == "CARD" then
                        u1255.name = TextBox.Text
                        openCard()

                        return
                    end

                    if u1330 == "CODE" then
                        u1255.name = TextBox.Text
                        openCode()

                        return
                    end

                    if u1330 == "SAVES" then
                        u1255.name = TextBox.Text
                        openLoad()

                        return
                    end

                    if u1330 == "NEW" then
                        u1255 = blank()
                        settle()

                        TextBox.Text = u1255.name
                        render()
                    end
                end
            )).Gui,
            w = i9[3],
        }
    )

    v29 = v29 - 10
end

local v30 = nil
local v31 = nil

for i10, i11 in u1286, v30, v31 do
    v3 = 84 + (i10 - 1) * 50
    v5 = if i11 ~= u1212 then "neutral" else "ok"
    u1227[i11] = (button(
        u1271,
        i11,
        28,
        v3,
        172,
        v5,
        function() -- Line: 1923; upvalues: u1212 (ref), i11 (val), ScrollingFrame (val), u1215 (ref), render (ref)
            if u1212 ~= i11 then
                ScrollingFrame.CanvasPosition = Vector2.zero
            end

            u1212 = i11
            u1215 = nil

            render()
        end
    ))
end

local u815 = false
local u816 = nil

function v31()
    -- Line: 1940
    -- upvalues: u1263 (val), u1261 (val), u815 (ref), UserInputService (val), u1271 (val), u1273 (val), u1275 (val)
    -- upvalues: TextBox (val), u1279 (val), u1281 (val), u1283 (val), u1286 (val), u1227 (val), u1323 (val)
    -- upvalues: ScrollingFrame (val), u1291 (val), u1251 (val), u1293 (val), u816 (ref), button (val)
    -- upvalues: ScrollingFrame_2 (val), u1300 (ref)
    local Gui_2, v1, v2, v3, v4, v5
    local v6 = u1261.AbsoluteSize / (if not (0 < u1263.Scale) then 1 else u1263.Scale)

    if v6.X <= 0 then
        return
    end

    local TouchEnabled = true

    if not (v6.X < 1856) then
        TouchEnabled = true

        if not (v6.Y < 1016) then
            TouchEnabled = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
        end
    end

    u815 = TouchEnabled
    local v7 = game:GetService("RunService"):IsStudio() and workspace:GetAttribute("BMPhoneTest")

    if typeof(v7) == "Vector2" then
        u815 = true
        v6 = v7 / 0.62
    end

    v7 = u1271:FindFirstChild("Fit")

    if not u815 then
        local Gui

        if v7 then
            v7.Scale = math.min(1, (v6.X - 16) / 1840, (v6.Y - 16) / 1000)
        end

        u1271.Size = UDim2.fromOffset(1840, 1000)
        u1273:SetSize(1840, 1000)

        u1275.Visible = true
        v3 = UDim2.fromOffset(290, 18)
        v4 = UDim2.fromOffset(290, 18)
        TextBox.Position = v3
        u1279.Position = v4
        v3 = UDim2.fromOffset(640, 22)
        v4 = UDim2.fromOffset(620, 30)
        u1281.Position = v3
        u1281.Size = v4
        v3 = UDim2.fromOffset(220, 968)
        v4 = UDim2.fromOffset(1160, 24)
        u1283.Position = v3
        u1283.Size = v4
        v2 = nil
        v3 = nil

        for m, i5 in u1286, v2, v3 do
            Gui = u1227[i5] and u1227[i5].Gui

            if Gui then
                Gui.Position = UDim2.fromOffset(28, 84 + (m - 1) * 50)
                Gui.Size = UDim2.fromOffset(172, Gui.Size.Y.Offset)
            end
        end

        v1 = 1812

        for i6, i7 in u1323 do
            v1 = v1 - i7.w
            i7.gui.Position = UDim2.fromOffset(v1, 20)
            v1 = v1 - 10
        end

        v4 = UDim2.fromOffset(220, 84)
        v5 = UDim2.fromOffset(1160, 878)
        ScrollingFrame.Position = v4
        ScrollingFrame.Size = v5
        v2 = u1291
        v3 = u1291
        v4 = UDim2.fromOffset(1400, 84)
        v5 = UDim2.fromOffset(414, 878)
        v2.Position = v4
        v3.Size = v5

        u1251:SetSize(414, 878)

        u1291.Visible = true
        u1291.ZIndex = 2
        u1293.Visible = false
        u1281.TextScaled = true
        u1293.Visible = true

        if u816 then
            u816.Gui.Visible = false
        end

        return
    end

    if v7 then
        v7.Scale = 1
    end

    v7 = math.floor((math.max(1200, v6.X - 16)))
    v1 = math.floor((math.max(560, v6.Y - 16)))
    u1271.Size = UDim2.fromOffset(v7, v1)

    u1273:SetSize(v7, v1)

    u1275.Visible = false
    v4 = UDim2.fromOffset(16, 16)
    v5 = UDim2.fromOffset(16, 16)
    TextBox.Position = v4
    u1279.Position = v5
    v6 = v7 - 16

    for i, j in u1323 do
        v6 = v6 - j.w
        j.gui.Position = UDim2.fromOffset(v6, 16)
        v6 = v6 - 8
    end

    v6 = 16
    v3 = nil
    v4 = nil

    for k, n in u1286, v3, v4 do
        Gui_2 = u1227[n] and u1227[n].Gui

        if Gui_2 then
            Gui_2.Position = UDim2.fromOffset(v6, 66)
            Gui_2.Size = UDim2.fromOffset(160, Gui_2.Size.Y.Offset)
            v6 = v6 + 166
        end
    end

    u1281.Position = UDim2.fromOffset(v6 + 8, 70)
    u1281.Size = UDim2.fromOffset(math.max(200, v7 - v6 - 24), 30)
    u1281.TextScaled = false
    v4 = UDim2.fromOffset(16, 116)
    v5 = UDim2.fromOffset(v7 - 32, v1 - 116 - 34)
    ScrollingFrame.Position = v4
    ScrollingFrame.Size = v5
    v4 = UDim2.fromOffset(16, v1 - 30)
    v5 = UDim2.fromOffset(v7 - 32, 24)
    u1283.Position = v4
    u1283.Size = v5
    v6 = math.min(460, v7 - 60)
    v2 = u1291
    v3 = u1291
    v4 = UDim2.fromOffset(v7 - v6 - 12, 110)
    v5 = UDim2.fromOffset(v6, v1 - 150)
    v2.Position = v4
    v3.Size = v5

    u1251:SetSize(v6, v1 - 150)

    u1291.ZIndex = 20

    if not u816 then
        u816 = button(
            u1291,
            "CLOSE",
            v6 - 130,
            10,
            116,
            "no",
            function() -- Line: 2027; upvalues: u1291 (upval)
                u1291.Visible = false
            end
        )
        u816.Gui.ZIndex = 6
    end

    u816.Gui.Position = UDim2.fromOffset(v6 - 130, 10)
    u816.Gui.Visible = true
    v4 = UDim2.fromOffset(12, 52)
    v5 = UDim2.new(1, -24, 1, -64)
    ScrollingFrame_2.Position = v4
    ScrollingFrame_2.Size = v5
    v2 = u1291
    local Visible = false

    if u1300 ~= nil then
        Visible = u1271.Visible and false
    end

    v2.Visible = Visible
end

;(u1261:GetPropertyChangedSignal("AbsoluteSize")):Connect(v31)
;(workspace:GetAttributeChangedSignal("BMPhoneTest")):Connect(v31)
task.defer(v31)

function render()
    -- Line: 2041
    -- upvalues: u1227 (val), u1212 (ref), u1255 (ref), u1241 (val), view (val), u1243 (val), u1281 (val), Stats (val)
    -- upvalues: Sorcerer (val), ScrollingFrame (val), clear (val), renderIdentity (val), renderStats (val)
    -- upvalues: renderTree (val), renderVows (val), renderProgress (val), renderSummary (val), Ember (val), u1283 (val)
    -- upvalues: Soft (val), u1285 (ref), u1300 (ref), ScrollingFrame_2 (val), u1302 (ref), u1291 (val), u1271 (val)
    -- upvalues: ScreenGui (val), selectIn (ref)
    local SetKind, v1
    local v2 = nil
    local v3 = nil

    for i, j in u1227, v2, v3 do
        SetKind = j.SetKind
        v1 = if i ~= u1212 then "neutral" else "ok"

        pcall(SetKind, j, v1)
    end

    local v4 = {
        clan = u1255.clan,
        path = u1255.path,
        technique = u1255.technique,
        perks = u1255.perks,
        flaws = u1255.flaws,
        special = u1255.special,
        awakened = u1255.awakened,
    }
    v2 = u1241.Check(v4)
    v3 = view()
    local success, err, v5 = pcall(u1243.SlotsAt, u1255.level)
    local format = string.format
    local v6 = u1241.Left(v4)
    local v7 = 0

    for k, n in Stats do
        v7 = v7 + (u1255.stats[n] or 0)
    end

    local v8 = if not (v7
        <= (Sorcerer.StartingPoints or 5) + (Sorcerer.PointsPerLevel or 17) * (u1255.level - 1)) then
        "#E26856"
    else
        "#E8C882"
    local v9 = (Sorcerer.StartingPoints or 5)
        + (Sorcerer.PointsPerLevel or 17) * (u1255.level - 1)
    local v10 = 0

    for m, i5 in Stats do
        v10 = v10 + (u1255.stats[i5] or 0)
    end

    u1281.Text = format("LINEAGE <font color=\"%s\">%d</font>   STATS <font color=\"%s\">%d</font>   CURSE POINTS <font color=\"%s\">%d</font>   VOWS %d / %d", if not v2 then "#E26856" else "#E8C882", v6, v8, v9 - v10, if not (0 <= v3.Points) then "#E26856" else "#E8C882", v3.Points, #u1255.vows, (if not success then 0 else err) + (if not success then 0 else v5))
    local CanvasPosition = ScrollingFrame.CanvasPosition

    clear(ScrollingFrame)

    local u144 = 0
    local success_2, err_2 = pcall(function()
        -- Line: 2065
        -- upvalues: u1212 (upval), u144 (ref), renderIdentity (upval), renderStats (upval), renderTree (upval)
        -- upvalues: renderVows (upval), renderProgress (upval), renderSummary (upval)
        if u1212 == "IDENTITY" then
            u144 = renderIdentity()
            return
        end

        if u1212 == "STATS" then
            u144 = renderStats()
            return
        end

        if u1212 == "SKILL TREE" then
            u144 = renderTree()
            return
        end

        if u1212 == "VOWS" then
            u144 = renderVows()
            return
        end

        if u1212 == "PROGRESS" then
            u144 = renderProgress()
            return
        end

        if u1212 == "SUMMARY" then
            u144 = renderSummary()
        end
    end)

    if not success_2 then
        warn("[BuildMaker] " .. tostring(err_2))

        u1283.Text = "Something went wrong drawing this page."
        u1283.TextColor3 = Ember or Soft
        u1285 = os.clock()
        local u166 = u1285

        task.delay(
            5,
            function() -- Line: 499; upvalues: u1285 (upval), u166 (val), u1283 (upval)
                if u1285 == u166 then
                    u1283.Text = ""
                end
            end
        )
    end

    ScrollingFrame.CanvasSize = UDim2.fromOffset(0, u144 + 20)
    ScrollingFrame.CanvasPosition = CanvasPosition

    if u1300 then
        v1 = u1300
        u1300 = v1

        clear(ScrollingFrame_2)

        if v1 then
            v1()
        end

        if u1302 then
            u1291.Visible = true
            u1302 = false
        end
    end

    if u1271.Visible and not ScreenGui.Enabled then
        task.defer(selectIn, u1271)
    end
end

TextBox.FocusLost:Connect(function() -- Line: 2095; upvalues: u1255 (ref), TextBox (val)
    u1255.name = string.sub(TextBox.Text, 1, 40)
    TextBox.Text = u1255.name
end)

local function padMode() -- Line: 2101; upvalues: UserInputService (val)
    return UserInputService:GetLastInputType().Name:find("Gamepad") ~= nil
end

function selectIn(a1) -- Line: 2105; upvalues: padMode (ref), GuiService (val), u1271 (val), u1212 (ref)
    if not padMode() then
        return
    end

    local SelectedObject = GuiService.SelectedObject

    if SelectedObject and SelectedObject:IsDescendantOf(a1) and SelectedObject.Visible then
        return
    end

    local v1 = u1271:FindFirstChild("B_" .. (string.gsub(u1212, "[^%w]", "")))

    if a1 == u1271 and v1 then
        GuiService.SelectedObject = v1
        return
    end

    for i, j in a1:GetDescendants() do
        if j:IsA("GuiButton") and j.Visible and j.Selectable then
            GuiService.SelectedObject = j
            return
        end
    end
end

function closeWindow() -- Line: 2125; upvalues: u1271 (val), u1269 (val), padMode (ref), u1229 (val), GuiService (val)
    u1271.Visible = false
    u1269.Visible = false

    if padMode() then
        local Countdown = u1229:FindFirstChild("Countdown")
        GuiService.SelectedObject = Countdown and Countdown:FindFirstChild("OpenBuildMaker", true)
    end
end

UserInputService.InputBegan:Connect(function(a1, a2)
    -- Line: 2134
    -- upvalues: ScreenGui (val), u1321 (ref), clear (val), u1319 (val), selectIn (ref), u1271 (val), closeWindow (ref)
    -- upvalues: u1286 (val), u1212 (ref), ScrollingFrame (val), u1215 (ref), render (ref), GuiService (val)
    -- upvalues: u1269 (val)
    if a1.KeyCode == Enum.KeyCode.ButtonB then
        if not ScreenGui.Enabled then
            if u1271.Visible then
                closeWindow()
            end

            return
        end

        ScreenGui.Enabled = false
        u1321 = nil

        clear(u1319)
        selectIn(u1271)

        return
    end

    if u1271.Visible and not ScreenGui.Enabled then
        if a1.KeyCode ~= Enum.KeyCode.ButtonL1
            and a1.KeyCode ~= Enum.KeyCode.ButtonR1 then
            if a1.KeyCode == Enum.KeyCode.Escape then
                if ScreenGui.Enabled then
                    ScreenGui.Enabled = false
                    u1321 = nil

                    clear(u1319)

                    return
                end

                if u1271.Visible then
                    u1271.Visible = false
                    u1269.Visible = false
                end
            end

            return
        end

        local v1 = (table.find(u1286, u1212) or 1) - 1
        local v2 = (v1 + (if a1.KeyCode ~= Enum.KeyCode.ButtonR1 then -1 else 1)) % #u1286
            + 1
        ScrollingFrame.CanvasPosition = Vector2.zero
        u1212 = u1286[v2]
        u1215 = nil

        render()

        GuiService.SelectedObject = u1271:FindFirstChild("B_" .. (string.gsub(u1212, "[^%w]", "")))

        return
    end

    if a1.KeyCode == Enum.KeyCode.Escape then
        if ScreenGui.Enabled then
            ScreenGui.Enabled = false
            u1321 = nil

            clear(u1319)

            return
        end

        if u1271.Visible then
            u1271.Visible = false
            u1269.Visible = false
        end
    end
end)

local ScreenGui_2 = Instance.new("ScreenGui")
ScreenGui_2.Name = "BuildMakerButton"
ScreenGui_2.ResetOnSpawn = false
ScreenGui_2.IgnoreGuiInset = true
ScreenGui_2.DisplayOrder = 12
ScreenGui_2.Parent = u1229

local function padPage()
    -- Line: 2178
    -- upvalues: padMode (ref), u1271 (val), ScreenGui (val), GuiService (val), u1229 (val)
    if padMode() and not u1271.Visible and not ScreenGui.Enabled then
        local SelectedObject = GuiService.SelectedObject

        if SelectedObject and SelectedObject.Parent and SelectedObject.Visible then
            return
        end

        local Countdown = u1229:FindFirstChild("Countdown")
        local BuyButton = Countdown and Countdown:FindFirstChild("BuyButton", true)
        GuiService.SelectedObject = if not BuyButton then
            Countdown and Countdown:FindFirstChild("OpenBuildMaker", true)
        else
            if not BuyButton.Visible then
                Countdown and Countdown:FindFirstChild("OpenBuildMaker", true)
            else
                BuyButton
    end
end

UserInputService.LastInputTypeChanged:Connect(function() -- Line: 2190; upvalues: padPage (val)
    task.defer(padPage)
end)

task.delay(3, padPage)

local v32 = u1229:WaitForChild("Countdown", 10)
local v33 = v32 and v32:FindFirstChild("Root") and v32.Root:FindFirstChild("Content")
v32 = v33 and v33:FindFirstChild("Team")
local TeamButton = v32

if TeamButton then
    TeamButton = v32:FindFirstChild("TeamButton")
end

if not TeamButton then
    local v34 = UIKit.Root(ScreenGui_2)
    button(
        v34,
        "BUILD MAKER",
        96,
        596,
        230,
        "ok",
        function() -- Line: 2171; upvalues: u1271 (val), u1269 (val), render (ref), selectIn (ref)
            u1271.Visible = true
            u1269.Visible = true

            render()
            task.defer(selectIn, u1271)
        end
    ).Gui.Name = "OpenBuildMaker"
else
    local v35
    local u1128 = TeamButton:Clone()
    u1128.Name = "OpenBuildMaker"

    for i12, i13 in u1128:GetDescendants() do
        if i13:IsA("LocalScript") or i13:IsA("Script") then
            i13:Destroy()
        end
    end

    v3 = u1128:FindFirstChild("Word", true)

    if v3 and v3:IsA("TextLabel") then
        v3.Text = "BUILD MAKER"
    end

    u1128.Size = UDim2.fromOffset(204, u1128.Size.Y.Offset)
    u1128.Position = UDim2.fromOffset(v32.Position.X.Offset, v32.Position.Y.Offset + v32.Size.Y.Offset + 14)
    u1128.Parent = v33
    local u997 = {}
    local v36 = TeamButton:GetDescendants()

    for i14, i15 in (u1128:GetDescendants()) do
        v35 = v36[i14]

        if v35 and v35.ClassName == i15.ClassName then
            table.insert(
                u997,
                {i15, v35}
            )
        end
    end

    ;(game:GetService("RunService")).RenderStepped:Connect(function()
        -- Line: 2224
        -- upvalues: u1128 (val), TeamButton (val), u997 (val)
        local v1, v2
        u1128.ImageTransparency = TeamButton.ImageTransparency

        for i, j in u997 do
            v1 = j[1]
            v2 = j[2]

            if v1:IsA("TextLabel") then
                v1.TextTransparency = v2.TextTransparency
            elseif v1:IsA("UIStroke") then
                v1.Transparency = v2.Transparency
            elseif v1:IsA("ImageLabel") then
                v1.ImageTransparency = v2.ImageTransparency
            elseif v1:IsA("Frame") then
                v1.BackgroundTransparency = v2.BackgroundTransparency
            end
        end
    end)

    local ImageColor3 = u1128.ImageColor3
    u1128.MouseEnter:Connect(function() -- Line: 2240; upvalues: u1128 (val), Gold (val), sfx (val)
        u1128.ImageColor3 = Gold
        sfx("Hover", 0.3)
    end)

    u1128.MouseLeave:Connect(function() -- Line: 2244; upvalues: u1128 (val), ImageColor3 (val)
        u1128.ImageColor3 = ImageColor3
    end)

    u1128.Activated:Connect(function()
        -- Line: 2247
        -- upvalues: sfx (val), u1271 (val), u1269 (val), render (ref), selectIn (ref)
        sfx("Click", 0.4)

        u1271.Visible = true
        u1269.Visible = true

        render()
        task.defer(selectIn, u1271)
    end)

    ScreenGui_2:Destroy()
end

task.spawn(function() -- Line: 2259; upvalues: ScreenGui_2 (val), u1229 (val)
    local Panel, Root, v1, v2, v3, v4, v5

    while ScreenGui_2 do
        if not ScreenGui_2.Parent then
            break
        end

        v1 = false
        v2 = {"TeamPanel", "PreOrder"}
        v3 = nil
        v4 = nil

        for i, j in v2, v3, v4 do
            v5 = u1229:FindFirstChild(j)

            if v5 and v5:IsA("ScreenGui") and v5.Enabled then
                Root = v5:FindFirstChild("Root")
                Panel = Root and (Root:FindFirstChild("Panel") or Root:FindFirstChild("Card"))

                if Panel and Panel:IsA("GuiObject") and Panel.Visible then
                    if not Panel:IsA("CanvasGroup") or Panel.GroupTransparency < 0.95 then
                        v1 = true
                    end
                end
            end
        end

        ScreenGui_2.Enabled = not v1
        task.wait(0.25)
    end
end)

settle()

TextBox.Text = u1255.name
render()