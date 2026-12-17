-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.RikaBond
-- Decompile time: 2.60 ms

local u0 = {
    Max = 100,
    Full = 60,
    RefuseMost = 0.12,
    RefuseUntil = 40,
    Gain = {
        Summon = 1,
        MinOut = 12,
        Gap = 30,
        Again = 0.25,
        PerSecond = 0.02,
        SecondsMost = 1,
        Blow = 0.12,
        BlowsMost = 0.6,
    },
}
u0.Tiers = {
    {
        At = 0,
        Name = "Estranged",
        Line = "She barely answers, and sometimes she won't come at all. Only her arms and face come through the dark.",
        Color = Color3.fromRGB(176, 170, 186),
    },
    {
        At = 15,
        Name = "Wary",
        Line = "She comes when you call, mostly. Still only her arms and her face, out of the dark behind you.",
        Color = Color3.fromRGB(198, 184, 222),
    },
    {
        At = 35,
        Name = "Attached",
        Line = "She always answers now. She keeps reaching further out of the dark to be near you.",
        Color = Color3.fromRGB(226, 182, 214),
    },
    {
        At = 60,
        Name = "Devoted",
        Line = "She comes to you whole, and she doesn't like to leave your side.",
        Color = Color3.fromRGB(244, 170, 200),
    },
    {
        At = 85,
        Name = "Pure Love",
        Line = "Nothing comes between the two of you now.",
        Color = Color3.fromRGB(255, 150, 186),
    },
}

function u0.Clamp(a1) -- Line: 49; upvalues: u0 (val); types: a1: number?
    local v1 = tonumber(a1) or 0

    if v1 ~= v1 then
        v1 = 0
    end

    return (math.clamp(v1, 0, u0.Max))
end

function u0.Tier(a1) -- Line: 57; upvalues: u0 (val); types: a1: number?
    local v1 = u0.Clamp(a1)
    local v2 = u0.Tiers[1]
    local v3 = 1

    for i, j in u0.Tiers do
        if j.At <= v1 then
            v2 = j
            v3 = i
        end
    end

    return v2, v3
end

function u0.Whole(a1) -- Line: 68; upvalues: u0 (val); types: a1: number?
    return u0.Full <= (u0.Clamp(a1))
end

function u0.RefuseChance(a1) -- Line: 72; upvalues: u0 (val); types: a1: number?
    local v1 = u0.Clamp(a1)

    if u0.RefuseUntil <= v1 then
        return 0
    end

    return u0.RefuseMost * (1 - v1 / u0.RefuseUntil)
end

function u0.Outing(a1, a2, a3) -- Line: 81; upvalues: u0 (val); types: a1: number, a2: number, a3: number?
    local Gain = u0.Gain
    local v1 = math.max(0, (tonumber(a1)) or 0)
    local v2 = 0

    if Gain.MinOut <= v1 then
        local Summon = Gain.Summon
        v2 = v2
            + Summon * (if not a3 then 1 else if not (a3 < Gain.Gap) then 1 else Gain.Again)
    end

    v2 = v2 + math.min(v1 * Gain.PerSecond, Gain.SecondsMost)

    return v2
        + math.min((math.max(0, (tonumber(a2)) or 0)) * Gain.Blow, Gain.BlowsMost)
end

return u0