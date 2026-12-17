-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.Awakening
-- Decompile time: 1.40 ms

local u0 = {
    K = {
        On = true,
        Quest = "awk4",
        BurnStep = "report",
        ZoneFill = 100,
        Gift = "split_soul_katana",
        Chapters = {"awk1", "awk2", "awk3", "awk4"},
        Gates = {awk1 = 25, awk2 = 30, awk3 = 35, awk4 = 40},
        Sight = {Bare = 0.45, Glasses = 1, Worn = {"RoundShades", "RectGlasses", "CursedVisor"}},
        Upside = {
            BodyMods = 1.1,
            BodyCaps = 1.1,
            ToolMastery = 1.1,
            PartialToolMastery = 1.15,
            PartialCarry = 5,
        },
        Scene = {Burst = 2.4, Ring = 16, Flash = 0.35, Hold = 1.2},
        Words = {
            Burnt = "The last of your cursed energy burned out.",
            Gift = "Mai's katana is in your bag now.",
            GiftFull = "Mai's katana will be in your bag once you make room.",
            Glasses = "Without glasses you can barely make out curses.",
        },
    },
}

function u0.IsPartial(a1) -- Line: 49; types: a1: userdata?
    local v1 = false

    if a1 ~= nil then
        v1 = false

        if a1:GetAttribute("Partial") == true then
            v1 = a1:GetAttribute("Awakened") ~= true
        end
    end

    return v1
end

function u0.IsAwakened(a1) -- Line: 53; types: a1: userdata?
    local v1 = false

    if a1 ~= nil then
        v1 = a1:GetAttribute("Awakened") == true
    end

    return v1
end

function u0.Glasses(a1) -- Line: 58; upvalues: u0 (val)
    if type(a1) ~= "string" then
        return false
    end

    for i in string.gmatch(a1, "[^,]+") do
        if table.find(u0.K.Sight.Worn, i) then
            return true
        end
    end

    return false
end

function u0.Sight(a1) -- Line: 71; upvalues: u0 (val); types: a1: userdata
    if not u0.IsPartial(a1) then
        return nil
    end

    if u0.Glasses(a1:GetAttribute("WornGear")) then
        return u0.K.Sight.Glasses
    end

    return u0.K.Sight.Bare
end

return u0