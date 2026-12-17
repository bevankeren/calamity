-- Script path: game:GetService("ReplicatedStorage").BuildMaker.UIKit
-- Decompile time: 63.29 ms

local sizeOf, v1
local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")
local u20 = {}
local Art = require(script:WaitForChild("Art"))
u20.Art = Art
u20.P = 2
local u33 = Color3.fromRGB(246, 243, 236)
local u38 = Color3.new(0, 0, 0)
u20.Colors = {
    White = u33,
    Dim = Color3.fromRGB(176, 170, 160),
    Soft = Color3.fromRGB(206, 200, 190),
    Gold = Color3.fromRGB(232, 200, 130),
    Ember = Color3.fromRGB(226, 104, 86),
    Sky = Color3.fromRGB(150, 192, 240),
    Line = Color3.fromRGB(222, 218, 210),
    Black = u38,
}
u20.Bold = Font.new("rbxasset://fonts/families/Sarpanch.json", Enum.FontWeight.Bold)
u20.Semi = Font.new("rbxasset://fonts/families/Sarpanch.json", Enum.FontWeight.SemiBold)

function u20.Snap(a1) -- Line: 88; types: a1: number
    return math.floor(a1 / 2 + 0.5) * 2
end

function u20.Whole(a1) -- Line: 92; types: a1: number
    return math.ceil(a1 / 2) * 2
end

function u20.Hop(a1, a2, a3) -- Line: 97; upvalues: u20 (val); types: a1: number, a2: number, a3: number
    if not (a1 < 0) and not (a2 <= a1) then
        return -u20.Snap(a3 * math.sin(a1 / a2 * 3.141592653589793))
    end

    return 0
end

function u20.Spaced(a1) -- Line: 104; types: a1: string
    return ((string.upper(a1):gsub(".", "%0 ")):gsub(" $", ""))
end

function u20.Fade(a1, a2) -- Line: 108; types: a1: table, a2: number
    local v1, v2, v3

    for i, j in a1 do
        v1 = j[1]
        v2 = j[2]
        v3 = j[3]

        if v1.Parent then
            v1[v2] = 1 - a2 * (1 - v3)
        end
    end
end

local function track(a1, a2, a3, a4) -- Line: 117; types: a1: table?, a2: userdata, a3: string, a4: number
    if a1 then
        table.insert(
            a1,
            {a2, a3, a4}
        )
    end
end

function u20.Measure(a1, a2, a3, a4)
    -- Line: 123
    -- upvalues: TextService (val)
    -- types: a1: string, a2: userdata, a3: number, a4: number?
    local GetTextBoundsParams = Instance.new("GetTextBoundsParams")
    GetTextBoundsParams.Text = a1
    GetTextBoundsParams.Font = a2
    GetTextBoundsParams.Size = a3
    GetTextBoundsParams.Width = a4 or 4000
    local success, err = pcall(function() -- Line: 129; upvalues: TextService (upval), GetTextBoundsParams (val)
        return TextService:GetTextBoundsAsync(GetTextBoundsParams)
    end)

    if success then
        return err
    end

    return (Vector2.new(#a1 * a3 * 0.5, a3))
end

function u20.EdgeFor(a1) -- Line: 136; types: a1: number
    if a1 >= 40 then
        return 3
    end

    return (math.clamp(a1 * 0.085 + 0.9, 2, 5.5))
end

function u20.Frame(a1, a2) -- Line: 144; types: a1: userdata?, a2: table
    local Frame = Instance.new("Frame")
    Frame.BackgroundTransparency = 1
    Frame.BorderSizePixel = 0

    for i, j in a2 do
        Frame[i] = j
    end

    Frame.Parent = a1

    return Frame
end

function u20.Words(a1, a2, a3, a4)
    -- Line: 156
    -- upvalues: u33 (val), u20 (val), u38 (val)
    -- types: a1: userdata, a2: table, a3: table?, a4: number?
    local TextLabel = Instance.new("TextLabel")
    TextLabel.BackgroundTransparency = 1
    TextLabel.TextXAlignment = Enum.TextXAlignment.Left
    TextLabel.TextYAlignment = Enum.TextYAlignment.Center
    TextLabel.TextColor3 = u33
    TextLabel.FontFace = u20.Semi

    for i, j in a2 do
        TextLabel[i] = j
    end

    TextLabel.Parent = a1
    local UIStroke = Instance.new("UIStroke")
    UIStroke.Color = u38
    local v1 = a4

    if not v1 then
        local TextSize = TextLabel.TextSize
        v1 = if not (TextSize >= 40) then math.clamp(TextSize * 0.085 + 0.9, 2, 5.5) else 3
    end

    UIStroke.Thickness = v1
    UIStroke.LineJoinMode = Enum.LineJoinMode.Round
    UIStroke.Parent = TextLabel

    if a3 then
        table.insert(
            a3,
            {TextLabel, "TextTransparency", 0}
        )
    end

    if a3 then
        table.insert(
            a3,
            {UIStroke, "Transparency", 0}
        )
    end

    return TextLabel, UIStroke
end

local function rect(a1) -- Line: 178; upvalues: Art (val); types: a1: string
    return Art.Rects and Art.Rects[a1]
end

function u20.SetPiece(a1, a2) -- Line: 182; upvalues: Art (val); types: a1: userdata, a2: string
    local Rects = Art.Rects and Art.Rects[a2]

    if Rects then
        a1.ImageRectOffset = Vector2.new(Rects[1], Rects[2])
        a1.ImageRectSize = Vector2.new(Rects[3], Rects[4])
        local Slices = Art.Slices and Art.Slices[a2]

        if Slices then
            a1.SliceCenter = Rect.new(Slices[1], Slices[2], Rects[3] - Slices[3], Rects[4] - Slices[4])
        end
    end
end

function u20.Piece(a1, a2, a3, a4, a5)
    -- Line: 195
    -- upvalues: Art (val)
    -- types: a1: userdata?, a2: string, a3: table?, a4: table?, a5: string?
    local v1 = Instance.new(a5 or "ImageLabel")
    v1.Name = a2
    v1.BackgroundTransparency = 1
    v1.ResampleMode = Enum.ResamplerMode.Pixelated
    v1.Image = Art.Image
    local Rects = Art.Rects and Art.Rects[a2]

    if Rects then
        v1.ImageRectOffset = Vector2.new(Rects[1], Rects[2])
        v1.ImageRectSize = Vector2.new(Rects[3], Rects[4])
        v1.Size = UDim2.fromOffset(Rects[3] * 2, Rects[4] * 2)
        local Slices = Art.Slices and Art.Slices[a2]

        if Slices then
            v1.ScaleType = Enum.ScaleType.Slice
            v1.SliceCenter = Rect.new(Slices[1], Slices[2], Rects[3] - Slices[3], Rects[4] - Slices[4])
            v1.SliceScale = 2
        end
    end

    for i, j in a3 or {} do
        v1[i] = j
    end

    v1.Parent = a1
    local ImageTransparency = a3 and a3.ImageTransparency or 0

    if a4 then
        table.insert(
            a4,
            {v1, "ImageTransparency", ImageTransparency}
        )
    end

    return v1
end

local u92 = Art.SmokeSize or 512

local function smokeRect(a1, a2, a3, a4)
    -- Line: 223
    -- upvalues: u92 (val)
    -- types: a1: userdata, a2: number, a3: number, a4: number
    local v1 = math.max(1, (math.floor(a2 / 2 + 0.5)))
    local v2 = math.max(1, (math.floor(a3 / 2 + 0.5)))
    local v3 = math.min(v1, u92)
    local v4 = math.min(v2, u92)
    a1.ImageRectOffset = Vector2.new(a4 * 157 % math.max(1, u92 - v3), a4 * 89 % math.max(1, u92 - v4))
    a1.ImageRectSize = Vector2.new(v3, v4)
end

function u20.Smoke(a1, a2, a3, a4, a5, a6)
    -- Line: 233
    -- upvalues: Art (val), smokeRect (val)
    -- types: a1: userdata?, a2: number, a3: number, a4: number?, a5: table?, a6: table?
    local ImageLabel = Instance.new("ImageLabel")
    ImageLabel.Name = "Smoke"
    ImageLabel.BackgroundTransparency = 1
    ImageLabel.Image = Art.Smoke or ""
    ImageLabel.ResampleMode = Enum.ResamplerMode.Pixelated
    ImageLabel.ScaleType = Enum.ScaleType.Stretch
    ImageLabel.Size = UDim2.fromOffset(a2, a3)

    smokeRect(ImageLabel, a2, a3, a4 or 1)

    for i, j in a5 or {} do
        ImageLabel[i] = j
    end

    ImageLabel.Parent = a1
    local ImageTransparency = a5 and a5.ImageTransparency or 0

    if a6 then
        table.insert(
            a6,
            {ImageLabel, "ImageTransparency", ImageTransparency}
        )
    end

    return ImageLabel
end

u20.SmokeRect = smokeRect

local function artModule(a1, a2)
    -- Line: 252
    -- upvalues: Players (val), StarterPlayer (val)
    -- types: a1: string, a2: string
    local err, success, v1, v2
    local LocalPlayer = Players.LocalPlayer
    local v3 = {
        LocalPlayer and LocalPlayer:FindFirstChild("PlayerScripts"),
        (StarterPlayer:FindFirstChild("StarterPlayerScripts")),
    }
    local v4 = nil
    local v5 = nil

    for i, j in v3, v4, v5 do
        v1 = j and j:FindFirstChild(a1)
        v2 = v1 and v1:FindFirstChild(v6)

        if v2 and v2:IsA("ModuleScript") then
            success, err = pcall(require, v2)

            if success then
                return err
            end
        end
    end

    return nil
end

local u96 = nil

local function hudArt() -- Line: 271; upvalues: u96 (ref), artModule (val)
    if not u96 then
        u96 = artModule("TitanHUD", "Art")
            or {Image = "rbxassetid://117137858763990", Rects = {key = {226, 24, 13, 13}}}
    end

    return u96
end

function u20.Keycap(a1, a2, a3, a4)
    -- Line: 278
    -- upvalues: hudArt (val), u20 (val), u38 (val)
    -- types: a1: userdata?, a2: string, a3: table?, a4: table?
    local v1 = hudArt()
    local key = v1.Rects.key
    local ImageLabel = Instance.new("ImageLabel")
    ImageLabel.Name = "Key"
    ImageLabel.BackgroundTransparency = 1
    ImageLabel.ResampleMode = Enum.ResamplerMode.Pixelated
    ImageLabel.Image = v1.Image
    ImageLabel.ImageRectOffset = Vector2.new(key[1], key[2])
    ImageLabel.ImageRectSize = Vector2.new(key[3], key[4])
    ImageLabel.Size = UDim2.fromOffset(key[3] * 2, key[4] * 2)

    for i, j in a3 or {} do
        ImageLabel[i] = j
    end

    ImageLabel.Parent = a1

    if a4 then
        table.insert(
            a4,
            {ImageLabel, "ImageTransparency", 0}
        )
    end

    local v2 = Instance.new("TextLabel")
    v2.Name = "Letter"
    v2.BackgroundTransparency = 1
    v2.Position = UDim2.fromOffset(0, 2)
    v2.Size = UDim2.new(1, 0, 0, 18)
    v2.FontFace = u20.Bold
    v2.TextSize = 15
    v2.TextColor3 = u38
    v2.Text = a2
    v2.ZIndex = ImageLabel.ZIndex + 1
    v2.Parent = ImageLabel

    if a4 then
        table.insert(
            a4,
            {v2, "TextTransparency", 0}
        )
    end

    return ImageLabel
end

u20.ForceScale = nil

function u20.Root(a1) -- Line: 313; upvalues: u20 (val), UserInputService (val); types: a1: userdata
    local v1 = {Name = "Root", ZIndex = 2, Size = UDim2.fromScale(1, 1)}
    local u9 = Instance.new("Frame")
    u9.BackgroundTransparency = 1
    u9.BorderSizePixel = 0

    for i, j in v1 do
        u9[i] = j
    end

    u9.Parent = a1
    local UIScale = Instance.new("UIScale")
    UIScale.Parent = u9

    local function fit()
        -- Line: 317
        -- upvalues: a1 (val), u20 (upval), UserInputService (upval), UIScale (val), u9 (val)
        local ForceScale
        local CurrentCamera = workspace.CurrentCamera
        local AbsoluteSize = if not (0 < a1.AbsoluteSize.Y) then
            if not CurrentCamera then Vector2.new(1920, 1080) else CurrentCamera.ViewportSize
        else
            a1.AbsoluteSize
        local v1 = AbsoluteSize.Y / 1080
        UIScale.Scale = if u20.ForceScale then
            u20.ForceScale
        else
            if v1 < 0.9 then
                math.clamp(v1, 0.62, 2.2)
            else
                if not UserInputService.TouchEnabled or UserInputService.KeyboardEnabled then
                    math.clamp(math.floor(v1 * 2 + 0.4) / 2, 1, 2.5)
                else
                    math.clamp(v1, 0.62, 2.2)
        u9.Size = UDim2.fromScale(1 / ForceScale, 1 / ForceScale)
    end

    fit()
    ;(a1:GetPropertyChangedSignal("AbsoluteSize")):Connect(fit)

    return u9, UIScale
end

local u101 = 0

local function nextSeed() -- Line: 339; upvalues: u101 (ref)
    u101 = u101 + 1
    return u101 * 7 + 3
end

function sizeOf(a1, a2) -- Line: 346; upvalues: sizeOf (val); types: a1: userdata?, a2: number?
    local v1 = a2 or 0

    if a1 and a1:IsA("GuiObject") and not (v1 > 8) then
        local Size = a1.Size

        if Size.X.Scale == 0 and Size.Y.Scale == 0 then
            return Vector2.new(Size.X.Offset, Size.Y.Offset)
        end

        local v2 = sizeOf(a1.Parent, v1 + 1)

        return Vector2.new(Size.X.Scale * v2.X + Size.X.Offset, Size.Y.Scale * v2.Y + Size.Y.Offset)
    end

    return Vector2.new(0, 0)
end

u20.SizeOf = sizeOf

function u20.Smoked(a1, a2)
    -- Line: 363
    -- upvalues: u101 (ref), u20 (val), sizeOf (val), smokeRect (val)
    -- types: a1: userdata, a2: number?
    local u7 = a2

    if not u7 then
        u101 = u101 + 1
        u7 = u101 * 7 + 3
    end

    local u32 = u20.Smoke(
        a1,
        4,
        4,
        u7,
        {
            Position = UDim2.fromOffset(4, 4),
            Size = UDim2.new(1, -8, 1, -8),
            ZIndex = math.max(0, a1.ZIndex - 1),
        }
    )

    local function sync() -- Line: 369; upvalues: sizeOf (upval), a1 (val), smokeRect (upval), u32 (val), u7 (val)
        local v1 = sizeOf(a1)

        if 8 < v1.X and 8 < v1.Y then
            smokeRect(u32, v1.X - 8, v1.Y - 8, u7)
        end
    end

    ;(a1:GetPropertyChangedSignal("Size")):Connect(sync)
    ;(a1:GetPropertyChangedSignal("AbsoluteSize")):Connect(sync)

    ;(a1:GetPropertyChangedSignal("ZIndex")):Connect(function() -- Line: 377; upvalues: u32 (val), a1 (val)
        u32.ZIndex = math.max(0, a1.ZIndex - 1)
    end)

    if a1:IsA("ImageLabel") or a1:IsA("ImageButton") then
        (a1:GetPropertyChangedSignal("ImageTransparency")):Connect(function()
            -- Line: 381
            -- upvalues: u32 (val), a1 (val)
            u32.ImageTransparency = a1.ImageTransparency
        end)

        u32.ImageTransparency = a1.ImageTransparency
    end

    local v1 = sizeOf(a1)

    if 8 < v1.X and 8 < v1.Y then
        smokeRect(u32, v1.X - 8, v1.Y - 8, u7)
    end

    return u32
end

function u20.Panel(a1, a2)
    -- Line: 393
    -- upvalues: sizeOf (val), u101 (ref), u20 (val), smokeRect (val), Art (val)
    -- types: a1: userdata?, a2: table?
    local v1
    local v2 = a2 or {}
    local Fades = v2.Fades
    local Size = if not (v2.Fill == true) then
        v2.Size or Vector2.new(200, 100)
    else
        sizeOf(a1)
    local u223 = v2.ZIndex or 1
    local u191 = {}
    local Seed = v2.Seed

    if not Seed then
        u101 = u101 + 1
        Seed = u101 * 7 + 3
    end

    u191.seed = Seed
    u191.lit = v2.Lit == true
    u191.smoke = v2.Smoke ~= false
    u191.w = Size.X
    u191.h = Size.Y
    local v3 = {Name = v2.Name or "Panel"}
    local v4 = if not v1 then
        UDim2.fromOffset(Size.X, Size.Y)
    else
        UDim2.fromScale(1, 1)
    v3.Size = v4
    local Position = v2.Position or UDim2.new()
    v3.Position = Position
    local AnchorPoint = v2.AnchorPoint or Vector2.zero
    v3.AnchorPoint = AnchorPoint
    v3.ZIndex = u223
    local u173 = Instance.new("Frame")
    u173.BackgroundTransparency = 1
    u173.BorderSizePixel = 0
    local v5 = nil

    for i, j in v3, v5 do
        u173[i] = j
    end

    u173.Parent = a1
    u191.Gui = u173

    if u191.smoke then
        u191.Fill = u20.Smoke(
            u173,
            math.max(2, Size.X - 8),
            math.max(2, Size.Y - 8),
            u191.seed,
            {Position = UDim2.fromOffset(4, 4), ZIndex = u223},
            Fades
        )

        if v1 then
            local Fill = u191.Fill
            Fill.Size = UDim2.new(1, -8, 1, -8)

            local function sync()
                -- Line: 416
                -- upvalues: sizeOf (upval), u173 (val), smokeRect (upval), Fill (val), u191 (val)
                local v1 = sizeOf(u173)

                if 8 < v1.X and 8 < v1.Y then
                    smokeRect(Fill, v1.X - 8, v1.Y - 8, u191.seed)
                end
            end

            local Parent = a1

            for k = 1, 3 do
                if Parent and Parent:IsA("GuiObject") then
                    (Parent:GetPropertyChangedSignal("Size")):Connect(sync)

                    Parent = Parent.Parent
                end
            end

            v5 = sizeOf(u173)

            if 8 < v5.X and 8 < v5.Y then
                smokeRect(Fill, v5.X - 8, v5.Y - 8, u191.seed)
            end
        end
    end

    local v6 = if not u191.lit then
        if u191.smoke then if not v2.Soft then "panel" else "panel_soft" else "panel_fill"
    else
        "panel_lit"
    u191.Frame = u20.Piece(
        u173,
        v6,
        {Name = "Edge", Size = UDim2.fromScale(1, 1), ZIndex = u223},
        Fades
    )
    u191.base = v6

    function u191.SetSize(a1, a2, a3)
        -- Line: 437
        -- upvalues: u191 (val), u173 (val), smokeRect (upval)
        -- types: a2: number, a3: number
        u191.w = a2
        u191.h = a3
        u173.Size = UDim2.fromOffset(a2, a3)

        if u191.Fill then
            u191.Fill.Size = UDim2.fromOffset(a2 - 8, a3 - 8)
            smokeRect(u191.Fill, a2 - 8, a3 - 8, u191.seed)
        end
    end

    function u191.SetLit(a1, a2) -- Line: 445; upvalues: u191 (val), u20 (upval); types: a2: boolean
        u191.lit = a2
        u20.SetPiece(u191.Frame, if not a2 then u191.base else "panel_lit")
    end

    local u234 = nil

    function u191.SetTail(a1, a2)
        -- Line: 451
        -- upvalues: u234 (ref), u20 (upval), u173 (val), u223 (val), Fades (val), Art (upval)
        -- types: a2: number?
        if a2 == nil then
            if u234 then
                u234.Visible = false
            end

            return
        end

        if not u234 then
            u234 = u20.Piece(
                u173,
                "tail",
                {Name = "Tail", ZIndex = u223 + 1},
                Fades
            )
        end

        local v1 = u234
        local Offset = v1.Size.X.Offset
        v1.Visible = true
        v1.Position = UDim2.fromOffset(u20.Snap(a2 - Offset / 2), -(Art.TailRise or 7) * 2)
    end

    function u191.Destroy(a1) -- Line: 466; upvalues: u173 (val)
        u173:Destroy()
    end

    return u191
end

local u106 = {
    r = "rule_r",
    l = "rule_l",
    lr = "rule_lr",
    short = "rule_short",
    cut = "rule_cut",
    line = "line",
    lit = "line_lit",
}

function u20.Rule(a1, a2) -- Line: 475; upvalues: u106 (val), Art (val), u20 (val); types: a1: userdata?, a2: table
    local v1 = u106[a2.Kind or "lr"] or "rule_lr"
    local Rects = Art.Rects and Art.Rects[v1] or {0, 0, 1, 1}
    local Piece = u20.Piece
    local v2 = {
        Name = a2.Name or "Rule",
        Size = UDim2.fromOffset(u20.Whole(a2.Width or 200), Rects[4] * 2),
    }
    local Position = a2.Position or UDim2.new()
    v2.Position = Position
    local AnchorPoint = a2.AnchorPoint or Vector2.zero
    v2.AnchorPoint = AnchorPoint
    v2.ZIndex = a2.ZIndex or 2
    v2.ImageTransparency = a2.ImageTransparency or 0

    return (Piece(a1, v1, v2, a2.Fades))
end

function u20.TitleRule(a1, a2) -- Line: 490; upvalues: u20 (val), u33 (val); types: a1: userdata?, a2: table
    local v1 = a2.TextSize or 18
    local Font_2 = a2.Font or u20.Semi
    local v2 = if not a2.Spaced then a2.Text or "" else u20.Spaced(a2.Text or "")
    local v3 = u20.Whole(a2.Width or 400)
    local v4 = u20.Whole(v1 + 8)
    local v5 = {Name = a2.Name or "TitleRule", Size = UDim2.fromOffset(v3, v4)}
    local Position = a2.Position or UDim2.new()
    v5.Position = Position
    local AnchorPoint = a2.AnchorPoint or Vector2.zero
    v5.AnchorPoint = AnchorPoint
    v5.ZIndex = a2.ZIndex or 2
    local v6 = Instance.new("Frame")
    v6.BackgroundTransparency = 1
    v6.BorderSizePixel = 0

    for i, j in v5 do
        v6[i] = j
    end

    v6.Parent = a1
    v5 = u20.Whole(u20.Measure(v2, Font_2, v1).X)
    local v7 = a2.Gap or 14
    local Words = u20.Words
    local v8 = {Name = "Title", Text = v2, FontFace = Font_2, TextSize = v1}
    local Color = a2.Color or u33
    v8.TextColor3 = Color
    v8.TextXAlignment = Enum.TextXAlignment.Center
    v8.Size = UDim2.fromScale(1, 1)
    v8.ZIndex = (a2.ZIndex or 2) + 1

    Words(v6, v8, a2.Fades)

    v2 = u20.Whole((math.max(0, (v3 - v5) / 2 - v7)))

    if v2 >= 8 then
        v7 = u20.Snap(v4 / 2)
        u20.Rule(
            v6,
            {
                Kind = "l",
                Width = v2,
                Position = UDim2.fromOffset(0, v7),
                ZIndex = a2.ZIndex or 2,
                Fades = a2.Fades,
            }
        )

        u20.Rule(
            v6,
            {
                Kind = "r",
                Width = v2,
                Position = UDim2.fromOffset(v3 - v2, v7),
                ZIndex = a2.ZIndex or 2,
                Fades = a2.Fades,
            }
        )
    end

    return v6
end

function u20.Label(a1, a2) -- Line: 514; upvalues: u20 (val); types: a1: userdata?, a2: table
    local u3 = a2.TextSize or 24
    local u5 = a2.SubSize or 13
    local u8 = a2.Align == "right"
    local v1 = a2.ZIndex or 3
    local u12 = {}
    local v2 = {Name = a2.Name or "Label", Size = UDim2.fromOffset(10, u3 + 14)}
    local Position = a2.Position or UDim2.new()
    v2.Position = Position
    v2.AnchorPoint = if not u8 then Vector2.zero else Vector2.new(1, 0)
    v2.ZIndex = v1
    local u40 = Instance.new("Frame")
    u40.BackgroundTransparency = 1
    u40.BorderSizePixel = 0

    for i, j in v2 do
        u40[i] = j
    end

    u40.Parent = a1
    u12.Gui = u40
    local u79 = u20.Words(
        u40,
        {
            Name = "Name",
            Text = "",
            FontFace = u20.Bold,
            TextSize = u3,
            Size = UDim2.fromOffset(10, u3 + 4),
            ZIndex = v1 + 1,
            TextXAlignment = if not u8 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right,
        },
        a2.Fades
    )
    local Words_2 = u20.Words
    local v3 = {Name = "Sub", Text = "", TextSize = u5}
    local SubColor_2 = a2.SubColor or u20.Colors.Gold
    v3.TextColor3 = SubColor_2
    v3.Size = UDim2.fromOffset(10, u3 + 4)
    v3.ZIndex = v1 + 1
    v3.TextXAlignment = if not u8 then
        Enum.TextXAlignment.Left
    else
        Enum.TextXAlignment.Right
    local u115 = Words_2(u40, v3, a2.Fades)
    local u133 = u20.Rule(
        u40,
        {Width = 200, Kind = if not u8 then "r" else "l", ZIndex = v1, Fades = a2.Fades}
    )
    u12.Name = u79
    u12.Sub = u115
    u12.Rule = u133

    function u12.Set(a1, a2_2, a3, a4)
        -- Line: 526
        -- upvalues: u79 (val), u115 (val), u20 (upval), u3 (val), u5 (val), a2 (val), u40 (val), u8 (val), u133 (val)
        -- upvalues: u12 (val)
        -- types: a2_2: string?, a3: string?, a4: userdata?
        u79.Text = a2_2 or ""
        u115.Text = if not a3 then "" else if a3 == "" then "" else u20.Spaced(a3)

        if a4 then
            u115.TextColor3 = a4
        end

        local v1 = u20.Whole(u20.Measure(u79.Text, u20.Bold, u3).X)
        local v2 = if u115.Text == "" then
            0
        else
            u20.Whole(u20.Measure(u115.Text, u20.Semi, u5).X)
        local v3 = v1 + (if not (v2 > 0) then 0 else 18 + v2)
        local v4 = u20.Whole(a2.RuleWidth or v3 + 140)
        u40.Size = UDim2.fromOffset(math.max(v3, v4), u3 + 14)
        u79.Size = UDim2.fromOffset(v1 + 4, u3 + 4)
        u115.Size = UDim2.fromOffset(v2 + 4, u3 + 4)

        if not u8 then
            u79.Position = UDim2.fromOffset(0, 0)
            u115.Position = UDim2.fromOffset(v1 + 18, 1)
            u133.Position = UDim2.fromOffset(-6, u20.Snap(u3 + 10))
        else
            u79.AnchorPoint = Vector2.new(1, 0)
            u79.Position = UDim2.new(1, 0, 0, 0)
            u115.AnchorPoint = Vector2.new(1, 0)
            u115.Position = UDim2.new(1, -(v1 + 18), 0, 1)
            u133.AnchorPoint = Vector2.new(1, 0)
            u133.Position = UDim2.new(1, 6, 0, u20.Snap(u3 + 10))
        end

        u133.Size = UDim2.fromOffset(v4, u133.Size.Y.Offset)
        u12.Width = v3
    end

    u12:Set(a2.Text, a2.Sub, a2.SubColor)

    return u12
end

function u20.Slot(a1, a2) -- Line: 560; upvalues: Art (val), u20 (val); types: a1: userdata?, a2: table
    local Size = a2.Size or Vector2.new(108, 108)
    local u9 = a2.ZIndex or 2
    local Fades = a2.Fades
    local v1 = {}
    local v2 = {Name = a2.Name or "Slot", Size = UDim2.fromOffset(Size.X, Size.Y)}
    local Position = a2.Position or UDim2.new()
    v2.Position = Position
    local AnchorPoint = a2.AnchorPoint or Vector2.zero
    v2.AnchorPoint = AnchorPoint
    v2.ZIndex = u9
    local u35 = Instance.new("Frame")
    u35.BackgroundTransparency = 1
    u35.BorderSizePixel = 0
    local v3 = v2
    local v4 = nil

    for i, j in v3, v4 do
        u35[i] = j
    end

    u35.Parent = a1
    v1.Gui = u35
    local u83 = nil

    if a2.Fill ~= false then
        v4 = {
            Name = "Inside",
            BackgroundTransparency = 0.45,
            BackgroundColor3 = Color3.new(0, 0, 0),
            Position = UDim2.fromOffset(2, 2),
            ZIndex = u9,
        }
        v3 = Instance.new("Frame")
        v3.BackgroundTransparency = 1
        v3.BorderSizePixel = 0

        for k, n in v4 do
            v3[k] = n
        end

        v3.Parent = u35
        v3 = v3

        if Fades then
            table.insert(
                Fades,
                {v3, "BackgroundTransparency", 0.45}
            )
        end
    end

    local function strip(a1)
        -- Line: 572
        -- upvalues: Art (upval), u9 (val), u35 (val), Fades (val)
        -- types: a1: string
        local ImageLabel = Instance.new("ImageLabel")
        ImageLabel.Name = a1
        ImageLabel.BackgroundTransparency = 1
        ImageLabel.ResampleMode = Enum.ResamplerMode.Pixelated
        ImageLabel.Image = Art.Image
        ImageLabel.ZIndex = u9 + 1
        ImageLabel.Parent = u35

        if Fades then
            table.insert(
                Fades,
                {ImageLabel, "ImageTransparency", 0}
            )
        end

        return ImageLabel
    end

    local u102 = Instance.new("ImageLabel")
    u102.Name = "Top"
    u102.BackgroundTransparency = 1
    u102.ResampleMode = Enum.ResamplerMode.Pixelated
    u102.Image = Art.Image
    u102.ZIndex = u9 + 1
    u102.Parent = u35

    if Fades then
        table.insert(
            Fades,
            {u102, "ImageTransparency", 0}
        )
    end

    local u119 = Instance.new("ImageLabel")
    u119.Name = "Bottom"
    u119.BackgroundTransparency = 1
    u119.ResampleMode = Enum.ResamplerMode.Pixelated
    u119.Image = Art.Image
    u119.ZIndex = u9 + 1
    u119.Parent = u35

    if Fades then
        table.insert(
            Fades,
            {u119, "ImageTransparency", 0}
        )
    end

    local u139 = Instance.new("ImageLabel")
    u139.Name = "Left"
    u139.BackgroundTransparency = 1
    u139.ResampleMode = Enum.ResamplerMode.Pixelated
    u139.Image = Art.Image
    u139.ZIndex = u9 + 1
    u139.Parent = u35

    if Fades then
        table.insert(
            Fades,
            {u139, "ImageTransparency", 0}
        )
    end

    local ImageLabel = Instance.new("ImageLabel")
    ImageLabel.Name = "Right"
    ImageLabel.BackgroundTransparency = 1
    ImageLabel.ResampleMode = Enum.ResamplerMode.Pixelated
    ImageLabel.Image = Art.Image
    ImageLabel.ZIndex = u9 + 1
    ImageLabel.Parent = u35

    if Fades then
        table.insert(
            Fades,
            {ImageLabel, "ImageTransparency", 0}
        )
    end

    local u186 = u20.Piece(
        u35,
        "slot_tl",
        {ZIndex = u9 + 2},
        Fades
    )
    local u194 = u20.Piece(
        u35,
        "slot_tr",
        {ZIndex = u9 + 2},
        Fades
    )
    local u202 = u20.Piece(
        u35,
        "slot_bl",
        {ZIndex = u9 + 2},
        Fades
    )
    local u210 = u20.Piece(
        u35,
        "slot_br",
        {ZIndex = u9 + 2},
        Fades
    )
    local u211 = {}

    if a2.Mids ~= false then
        local Piece_5, v5

        for m, i5 in {"slot_mid_h", "slot_mid_h", "slot_mid_v", "slot_mid_v"} do
            Piece_5 = u20.Piece
            v5 = {ZIndex = u9 + 2}

            table.insert(u211, (Piece_5(u35, i5, v5, Fades)))
        end
    end

    function v1.SetSize(a1, a2, a3)
        -- Line: 594
        -- upvalues: u20 (upval), u35 (val), Art (upval), u102 (val), u119 (val), u139 (val), ImageLabel (val)
        -- upvalues: u186 (val), u194 (val), u202 (val), u210 (val), u211 (val), u83 (ref)
        -- types: a2: number, a3: number
        local new, new_2, v1, v2
        local v3 = u20.Whole(a2)
        local v4 = u20.Whole(a3)
        u35.Size = UDim2.fromOffset(v3, v4)
        local v5 = v3 / 2
        local v6 = v4 / 2
        local Rects = Art.Rects and Art.Rects.dash_h
        local Rects_2 = Art.Rects and Art.Rects.dash_v

        for i, j in {u102, u119} do
            j.ImageRectOffset = Vector2.new(Rects[1], Rects[2])
            new_2 = Vector2.new
            v1 = math.min(v5, Rects[3])
            j.ImageRectSize = new_2(v1, 1)
            j.Size = UDim2.fromOffset(v3, 2)
        end

        u102.Position = UDim2.fromOffset(0, 0)
        u119.Position = UDim2.fromOffset(0, v4 - 2)
        local v7 = {u139, ImageLabel}
        local v8 = nil

        for k, n in v7, v8 do
            n.ImageRectOffset = Vector2.new(Rects_2[1], Rects_2[2])
            new = Vector2.new
            v2 = Rects_2[4]
            n.ImageRectSize = new(1, (math.min(v6, v2)))
            n.Size = UDim2.fromOffset(2, v4)
        end

        u139.Position = UDim2.fromOffset(0, 0)
        ImageLabel.Position = UDim2.fromOffset(v3 - 2, 0)
        u186.Position = UDim2.fromOffset(-2, -2)
        u194.Position = UDim2.fromOffset(v3 + 2 - 12, -2)
        u202.Position = UDim2.fromOffset(-2, v4 + 2 - 12)
        u210.Position = UDim2.fromOffset(v3 + 2 - 12, v4 + 2 - 12)

        if #u211 == 4 then
            v7 = u20.Snap(v3 / 2)
            v8 = u20.Snap(v4 / 2)
            u211[1].Position = UDim2.fromOffset(v7 - 2, -4)
            u211[2].Position = UDim2.fromOffset(v7 - 2, v4 - 6)
            u211[3].Position = UDim2.fromOffset(-4, v8 - 2)
            u211[4].Position = UDim2.fromOffset(v3 - 6, v8 - 2)
        end

        if u83 then
            u83.Size = UDim2.fromOffset(v3 - 4, v4 - 4)
        end
    end

    v1:SetSize(Size.X, Size.Y)

    function v1.Destroy(a1) -- Line: 630; upvalues: u35 (val)
        u35:Destroy()
    end

    return v1
end

function u20.Tile(a1, a2) -- Line: 636; upvalues: u20 (val); types: a1: userdata?, a2: table
    local Size = a2.Size or Vector2.new(72, 72)
    local Piece = u20.Piece
    local v1 = if not a2.Lit then "tile" else "tile_lit"
    local v2 = {
        Name = a2.Name or "Tile",
        Size = UDim2.fromOffset(u20.Whole(Size.X), u20.Whole(Size.Y)),
    }
    local Position = a2.Position or UDim2.new()
    v2.Position = Position
    local AnchorPoint = a2.AnchorPoint or Vector2.zero
    v2.AnchorPoint = AnchorPoint
    v2.ZIndex = a2.ZIndex or 2

    return Piece(a1, v1, v2, a2.Fades)
end

function u20.Button(a1, a2) -- Line: 649; upvalues: Art (val), u20 (val); types: a1: userdata?, a2: table
    local v1 = a2.Kind or "neutral"
    local v2 = a2.ZIndex or 3
    local u7 = a2.TextSize or 18
    local Fades = a2.Fades
    local u9 = {hover = false, kind = v1}
    local u13 = (Art.ButtonH or 18) * 2
    local Piece = u20.Piece
    local v3 = {AutoButtonColor = false, Name = a2.Name or "Button"}
    local Position = a2.Position or UDim2.new()
    v3.Position = Position
    local AnchorPoint = a2.AnchorPoint or Vector2.zero
    v3.AnchorPoint = AnchorPoint
    v3.ZIndex = v2
    v3.Size = UDim2.fromOffset(a2.Width or 160, u13)
    local u53 = Piece(nil, "button_" .. v1, v3, Fades, "ImageButton")
    u53.Parent = a1
    u9.Gui = u53
    local v4 = {Name = "Content", Size = UDim2.fromScale(1, 1), ZIndex = v2 + 1}
    local u67 = Instance.new("Frame")
    u67.BackgroundTransparency = 1
    u67.BorderSizePixel = 0

    for i, j in v4 do
        u67[i] = j
    end

    u67.Parent = u53
    local UIListLayout = Instance.new("UIListLayout")
    UIListLayout.FillDirection = Enum.FillDirection.Horizontal
    UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    UIListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
    UIListLayout.Padding = UDim.new(0, 8)
    UIListLayout.Parent = u67

    if a2.Key then
        u9.Key = u20.Keycap(
            u67,
            a2.Key,
            {LayoutOrder = 1, ZIndex = v2 + 2},
            Fades
        )
    end

    u9.Word = u20.Words(
        u67,
        {
            Name = "Word",
            LayoutOrder = 2,
            Text = a2.Text or "",
            FontFace = u20.Bold,
            TextSize = u7,
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, u13 - 4),
            ZIndex = v2 + 2,
        },
        Fades
    )

    local function fit() -- Line: 677; upvalues: a2 (val), u20 (upval), u9 (val), u7 (val), u53 (val), u13 (val)
        if a2.Width then
            return
        end

        local X = u20.Measure(u9.Word.Text, u20.Bold, u7).X
        u53.Size = UDim2.fromOffset(u20.Whole(X + (if not u9.Key then 0 else 34) + 56), u13)
    end

    if not a2.Width then
        local X = u20.Measure(u9.Word.Text, u20.Bold, u7).X
        u53.Size = UDim2.fromOffset(u20.Whole(X + (if not u9.Key then 0 else 34) + 56), u13)
    end

    function u9.SetText(a1, a2_2)
        -- Line: 685
        -- upvalues: u9 (val), a2 (val), u20 (upval), u7 (val), u53 (val), u13 (val)
        -- types: a2_2: string
        u9.Word.Text = a2_2

        if a2.Width then
            return
        end

        local X = u20.Measure(u9.Word.Text, u20.Bold, u7).X
        u53.Size = UDim2.fromOffset(u20.Whole(X + (if not u9.Key then 0 else 34) + 56), u13)
    end

    function u9.SetKind(a1, a2) -- Line: 689; upvalues: u9 (val), u20 (upval), u53 (val); types: a2: string
        u9.kind = a2
        u20.SetPiece(u53, "button_" .. a2 .. (if not u9.hover then "" else "_hover"))
    end

    function u9.SetHover(a1, a2) -- Line: 693; upvalues: u9 (val), u20 (upval), u53 (val); types: a2: boolean
        u9.hover = a2
        local v1 = if not a2 then "" else "_hover"

        u20.SetPiece(u53, "button_" .. u9.kind .. v1)
    end

    u53.MouseEnter:Connect(function() -- Line: 697; upvalues: u9 (val)
        u9:SetHover(true)
    end)

    u53.MouseLeave:Connect(function() -- Line: 700; upvalues: u9 (val), u67 (val)
        u9:SetHover(false)

        u67.Position = UDim2.fromOffset(0, 0)
    end)

    u53.MouseButton1Down:Connect(function() -- Line: 704; upvalues: u67 (val)
        u67.Position = UDim2.fromOffset(0, 2)
    end)

    u53.MouseButton1Up:Connect(function() -- Line: 707; upvalues: u67 (val)
        u67.Position = UDim2.fromOffset(0, 0)
    end)

    if a2.OnClick then
        u53.Activated:Connect(function() -- Line: 711; upvalues: a2 (val), u9 (val)
            a2.OnClick(u9)
        end)
    end

    return u9
end

local u113 = {empty = "check", on = "check_on", pop = "check_pop", x = "check_x"}

function u20.Check(a1, a2) -- Line: 720; upvalues: u20 (val), u113 (val); types: a1: userdata?, a2: table
    local Piece = u20.Piece
    local v1 = u113[a2.State or "empty"] or "check"
    local v2 = {Name = a2.Name or "Box"}
    local Position = a2.Position or UDim2.new()
    v2.Position = Position
    local AnchorPoint = a2.AnchorPoint or Vector2.zero
    v2.AnchorPoint = AnchorPoint
    v2.ZIndex = a2.ZIndex or 3

    return Piece(a1, v1, v2, a2.Fades)
end

function u20.SetCheck(a1, a2) -- Line: 725; upvalues: u20 (val), u113 (val); types: a1: userdata, a2: string
    u20.SetPiece(a1, u113[a2] or "check")
end

function u20.Band(a1, a2)
    -- Line: 732
    -- upvalues: u20 (val), u101 (ref), Art (val), smokeRect (val)
    -- types: a1: userdata?, a2: table
    local v1 = u20.Whole(a2.Width or 760)
    local v2 = u20.Whole(a2.Height or 132)
    local v3 = a2.ZIndex or 1
    local Fades = a2.Fades
    local u16 = {}
    local Seed = a2.Seed

    if not Seed then
        u101 = u101 + 1
        Seed = u101 * 7 + 3
    end

    u16.seed = Seed
    local v4 = {Name = a2.Name or "Band", Size = UDim2.fromOffset(v1, v2)}
    local Position = a2.Position or UDim2.new()
    v4.Position = Position
    local AnchorPoint = a2.AnchorPoint or Vector2.zero
    v4.AnchorPoint = AnchorPoint
    v4.ZIndex = v3
    local u51 = Instance.new("Frame")
    u51.BackgroundTransparency = 1
    u51.BorderSizePixel = 0

    for i, j in v4 do
        u51[i] = j
    end

    u51.Parent = a1
    u16.Gui = u51
    local u82 = u20.Smoke(
        u51,
        v1,
        v2,
        u16.seed,
        {ZIndex = v3, ImageTransparency = a2.SmokeTransparency or 0.04},
        Fades
    )
    local UIGradient = Instance.new("UIGradient")
    UIGradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.2, 0.08),
        NumberSequenceKeypoint.new(0.8, 0.08),
        (NumberSequenceKeypoint.new(1, 1)),
    })
    UIGradient.Parent = u82
    local v5 = if not a2.Cut then "lr" else "cut"
    local v6 = if not a2.Cut then "rule_lr" else "rule_cut"
    local Rects = Art.Rects and Art.Rects[v6] or {0, 0, 1, 1}
    local u126 = Rects[4] * 2
    local u132 = if not a2.Cut then 0 else -4
    u16.Top = u20.Rule(
        u51,
        {
            Kind = v5,
            Width = v1,
            Position = UDim2.fromOffset(0, u132),
            ZIndex = v3 + 1,
            Fades = Fades,
        }
    )
    u16.Bottom = u20.Rule(
        u51,
        {
            Kind = v5,
            Width = v1,
            Position = UDim2.fromOffset(0, v2 - 2 + u132),
            ZIndex = v3 + 1,
            Fades = Fades,
        }
    )
    u16.Smoke = u82

    function u16.SetSize(a1, a2, a3)
        -- Line: 755
        -- upvalues: u20 (upval), u51 (val), u82 (val), smokeRect (upval), u16 (val), u126 (val), u132 (val)
        -- types: a2: number, a3: number
        local v1 = u20.Whole(a2)
        local v2 = u20.Whole(a3)
        u51.Size = UDim2.fromOffset(v1, v2)
        u82.Size = UDim2.fromOffset(v1, v2)

        smokeRect(u82, v1, v2, u16.seed)

        u16.Top.Size = UDim2.fromOffset(v1, u126)
        u16.Bottom.Size = UDim2.fromOffset(v1, u126)
        u16.Bottom.Position = UDim2.fromOffset(0, v2 - 2 + u132)
    end

    function u16.Destroy(a1) -- Line: 764; upvalues: u51 (val)
        u51:Destroy()
    end

    return u16
end

return u20