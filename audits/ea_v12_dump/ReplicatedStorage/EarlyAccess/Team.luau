-- Script path: game:GetService("ReplicatedStorage").EarlyAccess.Team
-- Decompile time: 1.90 ms

local function shot(a1) -- Line: 3; types: a1: number
    return {kind = "image", image = "rbxassetid://" .. a1}
end

local function flip(a1, a2) -- Line: 6; types: a1: table, a2: number
    local v1 = {}

    for i, j in a1 do
        table.insert(v1, "rbxassetid://" .. j)
    end

    return {
        kind = "flip",
        fps = 15,
        cols = 3,
        rows = 5,
        sheets = v1,
        frames = a2,
        cell = Vector2.new(341, 192),
    }
end

return {
    {name = "celestialclozy", userId = 1931322923, role = "Owner  -  Scripter", owner = true},
    {name = "Imnotgonnalikethis", userId = 1738633046, role = "Lead Scripter"},
    {
        name = "DonHydraPlayz",
        userId = 1043063009,
        role = "Modeler",
        media = {
            {kind = "image", image = "rbxassetid://" .. 108099083471563},
            {kind = "image", image = "rbxassetid://" .. 72582035188157},
            {kind = "image", image = "rbxassetid://" .. 119463253770618},
            {kind = "image", image = "rbxassetid://" .. 115579194016805},
        },
    },
    {
        name = "irix",
        userId = 1782643,
        role = "VFX Artist",
        media = {
            flip(
                {
                    133441873757269,
                    134151124391154,
                    109873541720415,
                    128954351889038,
                    117169520854615,
                    122858071583597,
                },
                90
            ),
            {kind = "image", image = "rbxassetid://" .. 125110655839989},
            {kind = "image", image = "rbxassetid://" .. 114076976070006},
            {kind = "image", image = "rbxassetid://" .. 134387735523195},
        },
    },
    {name = "dragonmaster3906ALT", userId = 955206640, role = "Project Manager"},
    {
        name = "kixanimates",
        userId = 3207108852,
        role = "Animator",
        media = {
            (flip(
                {
                    74823482741758,
                    112968558927865,
                    130515452262620,
                    125874387407416,
                    73103042464040,
                    102953009204473,
                },
                90
            )),
        },
    },
    {
        name = "AM9FT",
        userId = 2679510600,
        role = "Clothing Artist",
        media = {
            {kind = "image", image = "rbxassetid://" .. 101941563958530},
            {kind = "image", image = "rbxassetid://" .. 74894044270566},
            {kind = "image", image = "rbxassetid://" .. 102701750612182},
        },
    },
    {
        name = "Javnaww",
        userId = 3251335368,
        role = "Building Contributor",
        media = {{kind = "image", image = "rbxassetid://" .. 128754199185648}},
    },
    {name = "Kckylan", userId = 1509653611, role = "Sound Design"},
    {
        name = "jittabug",
        userId = 93430296,
        role = "Map Design",
        media = {
            {kind = "image", image = "rbxassetid://" .. 131954264317669},
            {kind = "image", image = "rbxassetid://" .. 92531163975578},
            {kind = "image", image = "rbxassetid://" .. 75817910670261},
        },
    },
}