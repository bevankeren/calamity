-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.Jobs
-- Decompile time: 8.27 ms

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sorcerer = require((ReplicatedStorage:WaitForChild("Titan")):WaitForChild("Config")).Sorcerer
local u16 = {
    Order = {"sorcerer", "executioner", "freelance", "contractor", "killer"},
    Default = "sorcerer",
    Min = 30,
    Switch = 1.15,
    Keys = {
        "missions",
        "missionCurses",
        "fieldCurses",
        "missionUsers",
        "fieldUsers",
        "users",
        "bosses",
        "executions",
        "murders",
        "civilians",
        "contracts",
    },
}
u16.List = {
    sorcerer = {
        Id = "sorcerer",
        Name = "Jujutsu Sorcerer",
        Plural = "Jujutsu Sorcerers",
        Side = "Jujutsu Tech",
        Line = "Jujutsu Tech sends you out to exorcise curses and get people home alive.",
        How = "Enrolled at Jujutsu Tech: clock in on your phone's Jujutsu Tech app and do the work well.",
        Base = 20,
        Color = Color3.fromRGB(150, 192, 240),
        Weights = {missions = 12, missionCurses = 1, missionUsers = 3},
        Merit = {Key = "missions", Label = "Missions"},
        Titles = {{0, "Newly sent out"}, {3, "Field sorcerer"}, {10, "Trusted hand"}, {25, "Jujutsu Tech's own"}},
    },
    executioner = {
        Id = "executioner",
        Name = "Executioner",
        Plural = "Executioners",
        Side = "Jujutsu Headquarters",
        Line = "Does the higher-ups' dirty work. Curse users, and sorcerers who turned on their own.",
        How = "Honored at Jujutsu Tech, with curse users to your name: headquarters offers the post.",
        Base = 0,
        Color = Color3.fromRGB(232, 200, 130),
        Weights = {users = 4, executions = 15},
        Merit = {Key = "putDown", Label = "Put down", Of = {"users", "executions"}},
        Titles = {
            {0, "Newly appointed"},
            {5, "Carries the sentence"},
            {15, "The higher-ups' go-to"},
            {40, "Headsman"},
        },
    },
    freelance = {
        Id = "freelance",
        Name = "Freelance Sorcerer",
        Plural = "Freelance Sorcerers",
        Side = "Nobody's school",
        Line = "No school to answer to. Hunts curses out in the world for whatever they drop.",
        How = "Expelled from Jujutsu Tech, or walked away from it. You hunt curses and bosses and work the noticeboards.",
        Base = 0,
        Color = Color3.fromRGB(164, 210, 150),
        Weights = {fieldCurses = 1.2, fieldUsers = 3, bosses = 10},
        Merit = {Key = "fieldCurses", Label = "Exorcised"},
        Titles = {{0, "Wanderer"}, {25, "Curse hunter"}, {80, "A name people know"}, {200, "The one they call"}},
    },
    contractor = {
        Id = "contractor",
        Name = "Contractor",
        Plural = "Contractors",
        Side = "Curse user",
        Line = "A curse user for hire. Takes contracts on sorcerers' lives and gets paid in yen.",
        How = "Do Kagemura's work in the Black Market under the Old Mine until he makes you one of his. The Contractor app takes the hits.",
        Base = 0,
        Not = "heavenly",
        Color = Color3.fromRGB(226, 104, 86),
        Weights = {contracts = 15, murders = 6, civilians = 3},
        Merit = {Key = "contracts", Label = "Contracts"},
        Titles = {{0, "For hire"}, {2, "Hired hand"}, {6, "Trusted killer"}, {15, "Known underground"}},
    },
    killer = {
        Id = "killer",
        Name = "Sorcerer Killer",
        Plural = "Sorcerer Killers",
        Side = "Heavenly restricted",
        Line = "No cursed energy at all, so barriers and senses don't pick you up. Paid to kill sorcerers.",
        How = "Total heavenly restriction only. Kagemura takes you on for hits on the Contractor app.",
        Base = 0,
        Only = "heavenly",
        Color = Color3.fromRGB(226, 224, 218),
        Weights = {contracts = 15, murders = 6, civilians = 3},
        Merit = {Key = "contracts", Label = "Contracts"},
        Titles = {
            {0, "Outside it all"},
            {2, "Hired killer"},
            {6, "Sorcerers' nightmare"},
            {15, "Sorcerer Killer"},
        },
    },
}

function u16.Get(a1) -- Line: 129; upvalues: u16 (val); types: a1: string?
    if type(a1) == "string" then
        return u16.List[a1]
    end

    return nil
end

function u16.Open(a1, a2) -- Line: 134; upvalues: u16 (val); types: a1: string, a2: boolean?
    local v1 = u16.List[a1]

    if not v1 then
        return false
    end

    if v1.Only == "heavenly" then
        return a2 == true
    end

    if v1.Not == "heavenly" then
        return a2 ~= true
    end

    return true
end

function u16.OpenList(a1) -- Line: 149; upvalues: u16 (val); types: a1: boolean?
    local v1 = {}

    for i, j in u16.Order do
        if u16.Open(j, a1) then
            table.insert(v1, j)
        end
    end

    return v1
end

local function num(a1) -- Line: 159
    local v1 = tonumber(a1)

    if v1 and v1 == v1 then
        return (math.max(0, v1))
    end

    return 0
end

function u16.Pull(a1, a2) -- Line: 164; upvalues: u16 (val); types: a1: string, a2: table?
    local v1, v2
    local v3 = u16.List[a1]

    if not v3 then
        return 0
    end

    local v4 = a2 or {}
    local v5 = v3.Base or 0
    local v6 = nil
    local v7 = nil

    for i, j in v3.Weights, v6, v7 do
        v2 = tonumber(v4[i])
        v1 = if not v2 then 0 else if v2 ~= v2 then 0 else math.max(0, v2)
        v5 = v5 + j * v1
    end

    return math.floor(v5 * 10 + 0.5) / 10
end

function u16.Pulls(a1, a2) -- Line: 177; upvalues: u16 (val); types: a1: table?, a2: boolean?
    local v1 = {}

    for i, j in u16.OpenList(a2) do
        v1[j] = (u16.Pull(j, a1))
    end

    return v1
end

function u16.Decide(a1, a2, a3) -- Line: 187; upvalues: u16 (val); types: a1: string?, a2: table?, a3: boolean?
    local v1
    local v2 = u16.Pulls(a2, a3)
    local v3 = if not a1 then nil else if v2[a1] == nil then nil else a1
    local v4 = nil
    local v5 = -1

    for i, j in u16.OpenList(a3) do
        v1 = v2[j]

        if v5 < v1 then
            v4 = j
            v5 = v1
        end
    end

    if v3 then
        if v4 and v4 ~= v3 and u16.Min <= v5 and v2[v3] * u16.Switch <= v5 then
            return v4
        end

        return v3
    end

    if a1 == "contractor" and a3 then
        return "killer"
    end

    if a1 == "killer" and not a3 then
        return "contractor"
    end

    if v4 and u16.Min <= v5 then
        return v4
    end

    return u16.Default
end

function u16.Merit(a1, a2) -- Line: 213; upvalues: u16 (val); types: a1: string, a2: table?
    local v1, v2
    local v3 = u16.List[a1]

    if not v3 then
        return 0
    end

    local v4 = a2 or {}
    local Merit = v3.Merit

    if not Merit.Of then
        v2 = tonumber(v4[Merit.Key])

        if v2 and v2 == v2 then
            return (math.max(0, v2))
        end

        return 0
    end

    v3 = 0
    local v5 = nil
    v2 = nil

    for i, j in Merit.Of, v5, v2 do
        v1 = tonumber(v4[j])
        v3 = v3 + (if not v1 then 0 else if v1 ~= v1 then 0 else math.max(0, v1))
    end

    return v3
end

function u16.Title(a1, a2) -- Line: 231; upvalues: u16 (val); types: a1: string, a2: number
    local v1
    local v2 = u16.List[a1]

    if not v2 then
        return "", nil, nil
    end

    local v3 = v2.Titles[1][2]
    local v4 = nil
    local v5 = nil
    local v6 = nil
    local v7 = nil

    for i, j in v2.Titles, v6, v7 do
        if j[1] <= a2 then
            v3 = j[2]
            v1 = v2.Titles[i + 1]
            v4 = if not v1 then nil else v1[1]
            v5 = if not v1 then nil else v1[2]
        end
    end

    return v3, v4, v5
end

u16.Unaffiliated = {freelance = true, contractor = true, killer = true}

function u16.GradeTitle(a1, a2) -- Line: 252; upvalues: u16 (val)
    local v1

    if (if type(a1) ~= "string" then "Grade 4" else if a1 == "" then "Grade 4" else a1) == "Grade 1"
        and type(a2) == "string"
        and u16.Unaffiliated[a2] then
        return "Special Grade 1"
    end

    return v1
end

function u16.Ladder() -- Line: 261; upvalues: Sorcerer (val)
    local v1 = {}
    local v2 = nil
    local v3 = nil

    for i, j in Sorcerer.Grades, v2, v3 do
        table.insert(
            v1,
            {
                Index = i,
                Name = j,
                Need = if not Sorcerer.GradeExp then nil else Sorcerer.GradeExp[i],
                Cap = (Sorcerer.CapPerGrade or 50) * i,
                Health = if not Sorcerer.Health then nil else Sorcerer.Health[i],
            }
        )
    end

    return v1
end

function u16.GradeIndex(a1) -- Line: 275; upvalues: Sorcerer (val)
    if type(a1) ~= "string" then
        return 1
    end

    return table.find(Sorcerer.Grades, a1) or 1
end

return u16