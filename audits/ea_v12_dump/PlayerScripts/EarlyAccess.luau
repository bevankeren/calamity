-- Script path: game:GetService("Players").kaerinark.PlayerScripts.EarlyAccess
-- Decompile time: 70.94 ms

local collectFades, v1, v2, v3, v4, v5, v6
local v7 = game:GetService("Players")
local v8 = game:GetService("ReplicatedStorage")
local v9 = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local StarterGui = game:GetService("StarterGui")
local v10 = game:GetService("SoundService")
local SocialService = game:GetService("SocialService")
local UserInputService = game:GetService("UserInputService")
local LocalizationService = game:GetService("LocalizationService")
local ContentProvider = game:GetService("ContentProvider")
local v11 = game:GetService("TweenService")

print("why u looking here")

local LocalPlayer = v7.LocalPlayer
local u63 = LocalPlayer:WaitForChild("PlayerGui")
local CurrentCamera = workspace.CurrentCamera
local EarlyAccess = v8:WaitForChild("EarlyAccess")
local u76 = require(EarlyAccess:WaitForChild("Config"))
local v12 = require(EarlyAccess:WaitForChild("Team"))
local v13 = EarlyAccess:WaitForChild("Bought")
local v14 = require(script:WaitForChild("TeamPanel"))
local PassId = u76.PassId
local u692 = u76.Release.UnixTimestampMillis / 1000
local u693 = Color3.fromRGB(246, 243, 236)
local u694 = Color3.fromRGB(226, 221, 212)
local u696 = Color3.fromRGB(232, 200, 130)
local u698 = Color3.fromRGB(226, 104, 86)

local function v15(a1) -- Line: 48
    return ((string.upper(a1):gsub(".", "%0 ")):gsub(" $", ""))
end

local function v16(a1) -- Line: 52
    return math.floor(a1 / 2 + 0.5) * 2
end

local function v17(a1) -- Line: 56
    return UDim2.new(0.5, 0, 0, a1)
end

local function hop(a1, a2, a3) -- Line: 61
    if not (a1 < 0) and not (a2 <= a1) then
        return -(math.floor(a3 * (math.sin(a1 / a2 * 3.141592653589793)) / 2 + 0.5)
            * 2)
    end

    return 0
end

local function approach(a1, a2, a3, a4) -- Line: 68
    return a1 + (a2 - a1) * (1 - math.exp(-a3 * a4))
end

local function addCommas(a1) -- Line: 72
    return (tostring((math.floor(a1))):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

local function isReleased() -- Line: 77; upvalues: u692 (val)
    return u692 - workspace:GetServerTimeNow() <= 0
end

local function claimText() -- Line: 82; upvalues: u692 (val)
    if u692 - workspace:GetServerTimeNow() <= 0 then
        return "You own the <font color=\"#E8C882\">game pass</font>. Calamity is open - play it right here on Roblox."
    end

    return "You own the <font color=\"#E8C882\">game pass</font>. Calamity opens for you right here on Roblox on the <font color=\"#E8C882\">16th</font>."
end

local function isPhone() -- Line: 86; upvalues: UserInputService (val)
    return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local EarlyAccess_2 = v10:WaitForChild("EarlyAccess")
local u135 = EarlyAccess_2:WaitForChild("Hall")

local function playSound(a1, a2, a3, a4) -- Line: 96; upvalues: EarlyAccess_2 (val), u135 (val)
    local v1 = EarlyAccess_2:FindFirstChild(a1)

    if not v1 then
        return
    end

    local u11 = v1:Clone()

    if a2 then
        u11.Volume = a2
    end

    u11.PlaybackSpeed = (a3 or 1) * (0.97 + math.random() * 0.06)

    if a4 then
        u11.SoundGroup = u135
    end

    u11.Parent = EarlyAccess_2
    u11:Play()

    task.delay(
        6,
        function() -- Line: 111; upvalues: u11 (val)
            u11:Destroy()
        end
    )
end

for i, j in {"Music", "City"} do
    v2 = EarlyAccess_2:WaitForChild(j)
    v3 = v2.Volume
    v2.Volume = 0

    v2:Play()

    v11:Create(
        v2,
        TweenInfo.new(3),
        {Volume = v3}
    ):Play()
end

task.spawn(function() -- Line: 127; upvalues: StarterGui (val)
    for i = 1, 40 do
        if pcall(function() -- Line: 129; upvalues: StarterGui (upval)
            StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
        end) then
            break
        end

        task.wait(0.25)
    end
end)

CurrentCamera.CameraType = Enum.CameraType.Scriptable
CurrentCamera.CFrame = CFrame.new(0, 5000, 0)

function v11(a1) -- Line: 142; upvalues: StarterGui (val), u63 (val)
    local v1 = StarterGui:WaitForChild(a1):Clone()
    v1.Parent = u63

    return v1
end

local u700 = StarterGui:WaitForChild("Background"):Clone()
u700.Parent = u63
local u175 = StarterGui:WaitForChild("Countdown"):Clone()
u175.Parent = u63
local v18 = StarterGui:WaitForChild("TeamPanel"):Clone()
v18.Parent = u63
local u189 = StarterGui:WaitForChild("PreOrder"):Clone()
u189.Parent = u63
local u196 = StarterGui:WaitForChild("Purchases"):Clone()
u196.Parent = u63

local function fitToScreen(a1) -- Line: 155; upvalues: CurrentCamera (val), UserInputService (val)
    local TouchEnabled_3, v1
    local Root = a1.Root
    local AbsoluteSize = a1.AbsoluteSize

    if AbsoluteSize.Y <= 0 then
        AbsoluteSize = CurrentCamera.ViewportSize
    end

    local v2 = math.min(AbsoluteSize.Y / 1080, AbsoluteSize.X / 1920)

    if v2 < 1 then
        v1 = math.clamp(v2, if not UserInputService.TouchEnabled or UserInputService.KeyboardEnabled then 0.45 else 0.62, 2.2)
        TouchEnabled_3 = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

        if TouchEnabled_3 then
            v1 = math.max(0.5, (math.min(v1, AbsoluteSize.Y / 600)))
        end
    else
        local TouchEnabled = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

        if not TouchEnabled then
            v1 = math.clamp(math.floor(v2 * 2 + 0.001) / 2, 1, 2.5)
        else
            v1 = math.clamp(v2, if not UserInputService.TouchEnabled or UserInputService.KeyboardEnabled then 0.45 else 0.62, 2.2)
            TouchEnabled_3 = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

            if TouchEnabled_3 then
                v1 = math.max(0.5, (math.min(v1, AbsoluteSize.Y / 600)))
            end
        end
    end

    Root.UIScale.Scale = v1
    v2 = AbsoluteSize.Y - 1080 * v1

    if v2 > 1 then
        Root.Size = UDim2.new(1 / v1, 0, 0, 1080)
        Root.Position = UDim2.fromOffset(0, (math.floor(v2 / 2)))

        return
    end

    Root.Size = UDim2.fromScale(1 / v1, 1 / v1)
    Root.Position = UDim2.new()
end

for k, n in {u175, v18, u189, u196} do
    fitToScreen(n)

    ;(n:GetPropertyChangedSignal("AbsoluteSize")):Connect(function() -- Line: 186; upvalues: fitToScreen (val), n (val)
        fitToScreen(n)
    end)
end

local Root = u175.Root
local Content = Root.Content
local Logo = Content.Logo
local Still = Logo.Still
local Build = Still.Build
local Title = Content.Title
local Clock = Content.Clock
local OpensText = Content.OpensText
local TimeZoneText = Content.TimeZoneText
local BuyButton = Content.BuyButton
local Note = Content.Note
local Count = Content.Count
local CountLabel = Content.CountLabel
local Team = Content.Team
local TeamButton = Team.TeamButton
local Arrow = Team.Arrow
local FeedbackButton = Content.FeedbackButton
local u719 = {}

function collectFades(a1) -- Line: 214; upvalues: u719 (val), collectFades (val)
    for i, j in a1:GetChildren() do
        if not j:GetAttribute("Animated") then
            if j:IsA("TextLabel") or j:IsA("TextButton") then
                table.insert(
                    u719,
                    {j, "TextTransparency", j.TextTransparency}
                )
            end

            if j:IsA("ImageLabel") or j:IsA("ImageButton") then
                table.insert(
                    u719,
                    {j, "ImageTransparency", j.ImageTransparency}
                )
            end

            if j:IsA("GuiObject") and j.BackgroundTransparency < 1 then
                table.insert(
                    u719,
                    {j, "BackgroundTransparency", j.BackgroundTransparency}
                )
            end

            if j:IsA("UIStroke") then
                table.insert(
                    u719,
                    {j, "Transparency", j.Transparency}
                )
            end

            collectFades(j)
        end
    end
end

local function setFade(a1) -- Line: 235; upvalues: u719 (val)
    for i, j in u719 do
        j[1][j[2]] = 1 - a1 * (1 - j[3])
    end
end

collectFades(Content)

for m, i5 in u719 do
    i5[1][i5[2]] = 1 - 0 * (1 - i5[3])
end

local function v19(a1, a2) -- Line: 247
    a1:SetAttribute("Kind", a2)

    local Attribute = a1:GetAttribute("Rect_" .. a2 .. (if not a1:GetAttribute("Hovered") then "" else "_hover"))

    if Attribute then
        a1.ImageRectOffset = Attribute
    end
end

local function v20(a1) -- Line: 256
    return a1.Content.Word
end

local function v21(a1, a2) -- Line: 260; upvalues: playSound (val)
    local Content = a1:FindFirstChild("Content")
    a1.MouseEnter:Connect(function() -- Line: 262; upvalues: a1 (val), playSound (upval)
        a1:SetAttribute("Hovered", true)

        local v1 = a1
        local Attribute = a1:GetAttribute("Kind")

        v1:SetAttribute("Kind", Attribute)

        local Attribute_2 = v1:GetAttribute("Rect_" .. Attribute .. (if not v1:GetAttribute("Hovered") then "" else "_hover"))

        if Attribute_2 then
            v1.ImageRectOffset = Attribute_2
        end

        playSound("Hover")
    end)

    a1.MouseLeave:Connect(function() -- Line: 267; upvalues: a1 (val), Content (val)
        a1:SetAttribute("Hovered", false)

        local v1 = a1
        local Attribute = a1:GetAttribute("Kind")

        v1:SetAttribute("Kind", Attribute)

        local Attribute_2 = v1:GetAttribute("Rect_" .. Attribute .. (if not v1:GetAttribute("Hovered") then "" else "_hover"))

        if Attribute_2 then
            v1.ImageRectOffset = Attribute_2
        end

        if Content then
            Content.Position = UDim2.new()
        end
    end)

    a1.MouseButton1Down:Connect(function() -- Line: 274; upvalues: Content (val), playSound (upval)
        if Content then
            Content.Position = UDim2.fromOffset(0, 2)
        end

        playSound("Click")
    end)

    a1.MouseButton1Up:Connect(function() -- Line: 280; upvalues: Content (val)
        if Content then
            Content.Position = UDim2.new()
        end
    end)

    a1.Activated:Connect(a2)
end

local u721 = {
    "rbxassetid://111488292991406",
    "rbxassetid://126267658213867",
    "rbxassetid://75840904332746",
    "rbxassetid://102208680902720",
    "rbxassetid://123669217819725",
    "rbxassetid://137673670339861",
}
local u723 = false

task.spawn(function() -- Line: 304; upvalues: ContentProvider (val), u721 (val), u723 (ref)
    pcall(function() -- Line: 305; upvalues: ContentProvider (upval), u721 (upval)
        ContentProvider:PreloadAsync(u721)
    end)

    u723 = true
end)

local function v22(a1) -- Line: 311; upvalues: u721 (val), Build (val)
    local v1 = math.clamp(math.floor(a1 * 24), 0, 71)
    local v2 = u721[v1 // 12 + 1]

    if Build.Image ~= v2 then
        Build.Image = v2
    end

    v2 = v1 % 12
    Build.ImageRectOffset = Vector2.new(v2 % 2 * 512, v2 // 2 * 159)
end

local u265 = "en-us"

pcall(function() -- Line: 325; upvalues: u265 (ref), LocalizationService (val)
    u265 = LocalizationService.RobloxLocaleId
end)

local function v23(a1) -- Line: 329; upvalues: u76 (val), u265 (ref)
    local success, err = pcall(function() -- Line: 330; upvalues: u76 (upval), a1 (val), u265 (upval)
        local v1 = u265
        return u76.Release:FormatLocalTime(a1, v1)
    end)

    if success then
        return err
    end

    return u76.Release:FormatLocalTime(a1, "en-us")
end

local u272 = "dddd, MMMM D"
local v24, v25 = pcall(function() -- Line: 330; upvalues: u76 (val), u272 (val), u265 (ref)
    return u76.Release:FormatLocalTime(u272, u265)
end)
local v26 = if not v24 then u76.Release:FormatLocalTime("dddd, MMMM D", "en-us") else v25
local u286 = "LT"
local v27, v28 = pcall(function() -- Line: 330; upvalues: u76 (val), u286 (val), u265 (ref)
    return u76.Release:FormatLocalTime(u286, u265)
end)
local u305 = v26
    .. "  at  " .. (if not v27 then u76.Release:FormatLocalTime("LT", "en-us") else v28)
OpensText.Text = "Opens " .. u305
TimeZoneText.Text = ((string.upper("your time"):gsub(".", "%0 ")):gsub(" $", ""))
    .. "    -    " .. (string.upper(u76.ReleaseLabel):gsub(".", "%0 ")):gsub(" $", "")
local u725 = {}

for i6, i7 in {"Days", "Hours", "Minutes", "Seconds"} do
    v4 = Clock[i7]
    v5 = v4.Digits
    v6 = {
        value = -1,
        roll = 1,
        glitch = 0,
        flash = 0,
        isLit = false,
        shake = 0,
        nextJitter = 0,
        edge = v4.Edge,
        current = v5.Current,
        previous = v5.Previous,
        ghosts = {v5.GhostRed, v5.GhostBlue},
        ghostOffsets = {Vector2.zero, Vector2.zero},
    }
    u725[i6] = v6
end

local u727 = {}
local u362 = {}

for i8, i9 in Clock:GetChildren() do
    if i9.Name == "Colon" then
        table.insert(u727, i9)
    elseif i9:GetAttribute("Unit") then
        table.insert(u362, i9)
    end
end

function v25(a1) -- Line: 376
    local v1 = math.max(0, (math.ceil(a1)))
    return {v1 // 86400, v1 % 86400 // 3600, v1 % 3600 // 60, v1 % 60}
end

local Card = u189.Root.Card
local Body = Card.Body
local Dim = u189.Dim
local u382 = 0
local u383 = false
local u384 = 99

local function openCard(a1)
    -- Line: 396
    -- upvalues: Body (val), u692 (val), u305 (val), u383 (ref), u384 (ref), u189 (val), playSound (val)
    local v1 = a1 == "bought"
    Body.OrderTitle.Visible = not v1
    Body.OrderedTitle.Visible = v1 and not (u692 - workspace:GetServerTimeNow() <= 0)
    Body.OpenTitle.Visible = v1 and u692 - workspace:GetServerTimeNow() <= 0
    Body.PreOrderButton.Visible = not v1
    Body.BackButton.Visible = not v1
    Body.GotItButton.Visible = v1

    if not v1 then
        Body.Message.Text = "Buy the <font color=\"#E8C882\">game pass</font> and you can play <font color=\"#E8C882\">Calamity</font> right here on Roblox from the <font color=\"#E8C882\">16th</font>."
        Body.Message.TextSize = 26
        Body.Details.Text = "Playable on Roblox from " .. u305 .. "  -  your time"
    else
        Body.Message.Text = if not (u692 - workspace:GetServerTimeNow() <= 0) then
            "You own the <font color=\"#E8C882\">game pass</font>. Calamity opens for you right here on Roblox on the <font color=\"#E8C882\">16th</font>."
        else
            "You own the <font color=\"#E8C882\">game pass</font>. Calamity is open - play it right here on Roblox."
        Body.Message.TextSize = 30
        Body.Details.Text = if not (u692 - workspace:GetServerTimeNow() <= 0) then
            "Early access opens " .. u305 .. "  -  your time"
        else
            ""
    end

    u383 = true
    u384 = 0
    u189.Enabled = true

    playSound("Appear")
end

local function v29() -- Line: 421; upvalues: u383 (ref)
    u383 = false
end

local function updateCard(a1)
    -- Line: 425
    -- upvalues: u189 (val), u383 (ref), u382 (ref), Card (val), Dim (val), Body (val), u384 (ref)
    local Root, UIScale_2, new, v1, v2, v3, v4, v5, v6, v7

    if not u189.Enabled then
        return
    end

    if u383 then
        u382 = math.min(1, u382 + a1 / 0.18)
        v1 = u382 * u382 * (3 - u382 * 2)
        Card.GroupTransparency = 1 - v1
        Dim.BackgroundTransparency = 1 - v1 * 0.85
        Root = u189.Root
        v3 = math.max(Root.UIScale.Scale, 0.01)
        v4 = Root.AbsoluteSize.X / v3
        v5 = Root.AbsoluteSize.Y / v3
        UIScale_2 = Body.UIScale
        v6 = (v5 - 40) / 330
        v7 = (v4 - 40) / 700
        UIScale_2.Scale = math.min(if not (v5 < 980) then 1 else 1.3, v6, v7)
        u384 = u384 + a1
        new = UDim2.new
        v2 = u384
        Body.Position = new(0.5, 0, 0.5, if v2 < 0 then 0 else if not (v2 >= 0.22) then -(math.floor(6 * (math.sin(v2 / 0.22 * 3.141592653589793)) / 2 + 0.5) * 2) else 0)

        return
    end

    u382 = math.max(0, u382 - a1 / 0.14)

    if u382 <= 0 then
        u189.Enabled = false
        return
    end

    v1 = u382 * u382 * (3 - u382 * 2)
    Card.GroupTransparency = 1 - v1
    Dim.BackgroundTransparency = 1 - v1 * 0.85
    Root = u189.Root
    v3 = math.max(Root.UIScale.Scale, 0.01)
    v4 = Root.AbsoluteSize.X / v3
    v5 = Root.AbsoluteSize.Y / v3
    UIScale_2 = Body.UIScale
    v6 = (v5 - 40) / 330
    v7 = (v4 - 40) / 700
    UIScale_2.Scale = math.min(if not (v5 < 980) then 1 else 1.3, v6, v7)
    u384 = u384 + a1
    new = UDim2.new
    v2 = u384
    Body.Position = new(0.5, 0, 0.5, if v2 < 0 then 0 else if not (v2 >= 0.22) then -(math.floor(6 * (math.sin(v2 / 0.22 * 3.141592653589793)) / 2 + 0.5) * 2) else 0)
end

Dim.Activated:Connect(v29)
v21(Body.BackButton, v29)
v21(Body.GotItButton, v29)

local u730 = LocalPlayer:GetAttribute("EarlyAccess") == true
local u412 = nil
local u413 = false
local u414 = false
local u732 = 99
local u734 = 99
local u735 = false

local function updateNote()
    -- Line: 468
    -- upvalues: u735 (ref), u730 (ref), Note (val), u692 (val), u693 (val), u694 (val)
    local v1 = if not u735 then 0 else 4

    if u730 then
        Note.Text = if not (u692 - workspace:GetServerTimeNow() <= 0) then
            "You own the <font color=\"#E8C882\">game pass</font>. Calamity opens for you right here on Roblox on the <font color=\"#E8C882\">16th</font>."
        else
            "You own the <font color=\"#E8C882\">game pass</font>. Calamity is open - play it right here on Roblox."
        Note.TextSize = v1 + 23
        Note.TextColor3 = u693
        Note.Visible = true

        return
    end

    if u692 - workspace:GetServerTimeNow() <= 0 then
        Note.Visible = false
        return
    end

    Note.Text = "Buy the <font color=\"#E8C882\">game pass</font> and you can play <font color=\"#E8C882\">Calamity</font> right here on Roblox from the <font color=\"#E8C882\">16th</font>."
    Note.TextSize = v1 + 20
    Note.TextColor3 = u694
    Note.Visible = true
end

local function updateBuyButton()
    -- Line: 485
    -- upvalues: BuyButton (val), u730 (ref), u696 (val), u412 (ref), u693 (val), Body (val), u735 (ref), Note (val)
    -- upvalues: u692 (val), u694 (val)
    local v1
    local Word = BuyButton.Content.Word

    if not u730 then
        v1 = BuyButton
        v1:SetAttribute("Kind", "ok")

        local Attribute_2 = v1:GetAttribute("Rect_" .. "ok" .. (if not v1:GetAttribute("Hovered") then "" else "_hover"))

        if Attribute_2 then
            v1.ImageRectOffset = Attribute_2
        end

        Word.Text = if not u412 then
            "GET EARLY ACCESS"
        else
            string.format("GET EARLY ACCESS   -   R$ %d", u412)
        Word.TextColor3 = u693
    else
        v1 = BuyButton
        v1:SetAttribute("Kind", "neutral")

        local Attribute = v1:GetAttribute("Rect_" .. "neutral" .. (if not v1:GetAttribute("Hovered") then "" else "_hover"))

        if Attribute then
            v1.ImageRectOffset = Attribute
        end

        Word.Text = "EARLY ACCESS   -   OWNED"
        Word.TextColor3 = u696
    end

    Body.PreOrderButton.Content.Word.Text = if not u412 then
        "PRE-ORDER"
    else
        string.format("PRE-ORDER   -   R$ %d", u412)
    local v2 = if not u735 then 0 else 4

    if u730 then
        Note.Text = if not (u692 - workspace:GetServerTimeNow() <= 0) then
            "You own the <font color=\"#E8C882\">game pass</font>. Calamity opens for you right here on Roblox on the <font color=\"#E8C882\">16th</font>."
        else
            "You own the <font color=\"#E8C882\">game pass</font>. Calamity is open - play it right here on Roblox."
        Note.TextSize = v2 + 23
        Note.TextColor3 = u693
        Note.Visible = true

        return
    end

    if u692 - workspace:GetServerTimeNow() <= 0 then
        Note.Visible = false
        return
    end

    Note.Text = "Buy the <font color=\"#E8C882\">game pass</font> and you can play <font color=\"#E8C882\">Calamity</font> right here on Roblox from the <font color=\"#E8C882\">16th</font>."
    Note.TextSize = v2 + 20
    Note.TextColor3 = u694
    Note.Visible = true
end

local function promptPurchase()
    -- Line: 500
    -- upvalues: u413 (ref), MarketplaceService (val), LocalPlayer (val), PassId (val)
    u413 = true

    if not pcall(function() -- Line: 502; upvalues: MarketplaceService (upval), LocalPlayer (upval), PassId (upval)
        MarketplaceService:PromptGamePassPurchase(LocalPlayer, PassId)
    end) then
        u413 = false
    end
end

local function onOwned(a1)
    -- Line: 510
    -- upvalues: u730 (ref), u734 (ref), updateBuyButton (val), playSound (val), u414 (ref), openCard (val)
    if not u730 then
        u730 = true
        u734 = 0

        updateBuyButton()

        if a1 then
            playSound("Done")
        end
    end

    if a1 and not u414 then
        u414 = true
        openCard("bought")
    end
end

v21(
    BuyButton,
    function()
        -- Line: 525
        -- upvalues: u730 (ref), openCard (val), u692 (val), u413 (ref), MarketplaceService (val), LocalPlayer (val)
        -- upvalues: PassId (val), Body (val), u305 (val), u383 (ref), u384 (ref), u189 (val), playSound (val)
        if u730 then
            openCard("bought")
            return
        end

        if u692 - workspace:GetServerTimeNow() <= 0 then
            u413 = true

            if pcall(function() -- Line: 502; upvalues: MarketplaceService (upval), LocalPlayer (upval), PassId (upval)
                MarketplaceService:PromptGamePassPurchase(LocalPlayer, PassId)
            end) then
                return
            end

            u413 = false

            return
        end

        Body.OrderTitle.Visible = true
        Body.OrderedTitle.Visible = false
        Body.OpenTitle.Visible = false
        Body.PreOrderButton.Visible = true
        Body.BackButton.Visible = true
        Body.GotItButton.Visible = false
        Body.Message.Text = "Buy the <font color=\"#E8C882\">game pass</font> and you can play <font color=\"#E8C882\">Calamity</font> right here on Roblox from the <font color=\"#E8C882\">16th</font>."
        Body.Message.TextSize = 26
        Body.Details.Text = "Playable on Roblox from " .. u305 .. "  -  your time"
        u383 = true
        u384 = 0
        u189.Enabled = true

        playSound("Appear")
    end
)

BuyButton.MouseEnter:Connect(function() -- Line: 534; upvalues: u732 (ref)
    u732 = 0
end)

v21(
    Body.PreOrderButton,
    function()
        -- Line: 538
        -- upvalues: u383 (ref), u413 (ref), MarketplaceService (val), LocalPlayer (val), PassId (val)
        u383 = false
        u413 = true

        if not pcall(function() -- Line: 502; upvalues: MarketplaceService (upval), LocalPlayer (upval), PassId (upval)
            MarketplaceService:PromptGamePassPurchase(LocalPlayer, PassId)
        end) then
            u413 = false
        end
    end
)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(a1, a2, a3)
    -- Line: 543
    -- upvalues: LocalPlayer (val), PassId (val), u730 (ref), u734 (ref), updateBuyButton (val), playSound (val)
    -- upvalues: u414 (ref), openCard (val), u413 (ref)
    if a1 == LocalPlayer and a2 == PassId then
        if a3 then
            if not u730 then
                u730 = true
                u734 = 0

                updateBuyButton()
                playSound("Done")
            end

            if not u414 then
                u414 = true
                openCard("bought")
            end
        end

        u413 = false
    end
end)

;(LocalPlayer:GetAttributeChangedSignal("EarlyAccess")):Connect(function()
    -- Line: 553
    -- upvalues: LocalPlayer (val), u413 (ref), u730 (ref), u734 (ref), updateBuyButton (val), playSound (val)
    -- upvalues: u414 (ref), openCard (val)
    if LocalPlayer:GetAttribute("EarlyAccess") == true then
        local v1 = u413

        if not u730 then
            u730 = true
            u734 = 0

            updateBuyButton()

            if v1 then
                playSound("Done")
            end
        end

        if v1 and not u414 then
            u414 = true
            openCard("bought")
        end
    end
end)

task.spawn(function()
    -- Line: 559
    -- upvalues: MarketplaceService (val), PassId (val), u412 (ref), updateBuyButton (val)
    local success, err = pcall(function() -- Line: 560; upvalues: MarketplaceService (upval), PassId (upval)
        return MarketplaceService:GetProductInfo(PassId, Enum.InfoType.GamePass)
    end)

    if success and err and err.IsForSale and tonumber(err.PriceInRobux) then
        u412 = tonumber(err.PriceInRobux)
        updateBuyButton()
    end
end)

updateBuyButton()

local u737 = v14.new(
    v18,
    v12,
    {hookButton = v21, playSound = playSound}
)
local u739 = false
local u741 = 0
local u743 = 99

v21(
    TeamButton,
    function() -- Line: 583; upvalues: u737 (val)
        u737:Open()
    end
)

TeamButton.MouseEnter:Connect(function() -- Line: 586; upvalues: u739 (ref), u743 (ref)
    u739 = true
    u743 = 0
end)

TeamButton.MouseLeave:Connect(function() -- Line: 590; upvalues: u739 (ref)
    u739 = false
end)

local u702 = {}

for i10, i11 in Arrow:GetChildren() do
    table.insert(u702, i11)
end

local u523 = false
v21(
    FeedbackButton,
    function() -- Line: 603; upvalues: u523 (ref), SocialService (val)
        if u523 then
            return
        end

        u523 = true
        task.spawn(function() -- Line: 608; upvalues: SocialService (upval), u523 (upval)
            pcall(function() -- Line: 609; upvalues: SocialService (upval)
                SocialService:PromptFeedbackSubmissionAsync()
            end)

            u523 = false
        end)
    end
)

local Offset = FeedbackButton.Size.X.Offset
local Offset_2 = FeedbackButton.Size.Y.Offset
local Toast = u196.Root.Toast
local u540 = 84
local u541 = {}

v13.OnClientEvent:Connect(function(a1, a2)
    -- Line: 628
    -- upvalues: Toast (val), u540 (ref), u196 (val), u541 (val), playSound (val)
    if type(a1) ~= "string" then
        return
    end

    local v1 = Toast:Clone()
    v1.Name = "Bought"
    v1.Visible = true
    v1.Head.Image = if not a2 then
        ""
    else
        string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", a2)
    v1.Message.Text = string.format("<font color=\"#E8C882\">%s</font> just bought early access!", a1)
    v1.Position = UDim2.new(0, -560, 1, -u540)
    v1.Parent = u196.Root
    local v2 = {}

    for i, j in v1:GetDescendants() do
        if j:IsA("TextLabel") then
            table.insert(
                v2,
                {j, "TextTransparency", j.TextTransparency}
            )
        elseif j:IsA("ImageLabel") then
            table.insert(
                v2,
                {j, "ImageTransparency", j.ImageTransparency}
            )
        elseif j:IsA("UIStroke") then
            table.insert(
                v2,
                {j, "Transparency", j.Transparency}
            )
        end
    end

    table.insert(
        u541,
        1,
        {age = 0, gui = v1, parts = v2, y = u540}
    )

    while true do
        if not (#u541 > 5) then
            break
        end

        table.remove(u541).gui:Destroy()
    end

    playSound("Appear", 0.4)
end)

local function updateToasts(a1, a2) -- Line: 660; upvalues: u541 (val), u540 (ref)
    local v1, v2, v3, v4, y
    local v5, v6 = a1, a2

    for i = #u541, 1, -1 do
        v1 = u541[i]
        v1.age = v1.age + v5

        if not (8 <= v1.age) then
            v2 = 1 - (1 - math.clamp(v1.age / 0.35, 0, 1)) ^ 3
            v3 = math.clamp((8 - v1.age) / 0.6, 0, 1)
            y = v1.y
            v1.y = y + (u540 + (i - 1) * 74 - y) * (1 - math.exp(-v5 * 12))
            v1.gui.Position = UDim2.new(0, math.floor((v2 * 600 + -560) / 2 + 0.5) * 2, 1, -(math.floor(v1.y / 2 + 0.5) * 2))
            v4 = (math.min(v2, v3)) * math.max(v6, 0.001)

            for j, k in v1.parts do
                k[1][k[2]] = 1 - v4 * (1 - k[3])
            end
        else
            v1.gui:Destroy()
            table.remove(u541, i)
        end
    end
end

local u691 = {}

local function v30()
    -- Line: 685
    -- upvalues: Root (val), u735 (ref), u691 (val), Logo (val), Title (val), Clock (val), u362 (val), OpensText (val)
    -- upvalues: TimeZoneText (val), Count (val), CountLabel (val), FeedbackButton (val), Offset_2 (val), Offset (val)
    -- upvalues: u540 (ref), u730 (ref), Note (val), u692 (val), u693 (val), u694 (val)
    local fromOffset_3, v1
    u735 = Root.AbsoluteSize.Y / (math.max(Root.UIScale.Scale, 0.01)) < 980
    u691.logo = if not u735 then 50 else 8
    u691.title = if not u735 then 226 else 118
    u691.clock = if not u735 then 284 else 156
    local v2 = u691.clock + math.floor((if not u735 then 1 else 0.62) * 304 / 2 + 0.5) * 2
    u691.info = v2 + (if not u735 then 14 else 6)
    u691.buy = u691.info + (if not u735 then 92 else 40)
    v2 = u691.buy + 60
    u691.note = v2 + (if not u735 then 16 else 8)
    u691.count = u691.note + (if not u735 then 56 else 36)
    u691.teamX = if not u735 then 96 else 48
    u691.teamY = if not u735 then 506 else 230
    local v3 = if not u735 then 1 else 0.66
    Logo.UIScale.Scale = v3
    Logo.Position = UDim2.new(0.5, 0, 0, u691.logo)
    Title.Position = UDim2.new(0.5, 0, 0, u691.title)
    Clock.UIScale.Scale = v1
    Clock.Position = UDim2.new(0.5, 0, 0, u691.clock)
    v3 = nil
    v2 = nil

    for i, j in u362, v3, v2 do
        j.TextSize = if not u735 then 16 else 26
        fromOffset_3 = UDim2.fromOffset
        j.Size = fromOffset_3(250, if not u735 then 22 else 34)
    end

    OpensText.Position = UDim2.new(0.5, 0, 0, u691.info)
    TimeZoneText.Position = UDim2.new(0.5, 0, 0, u691.info + 36)
    TimeZoneText.Visible = not u735
    Count.TextSize = if not u735 then 64 else 52
    CountLabel.TextSize = if not u735 then 15 else 20
    CountLabel.Size = UDim2.fromOffset(700, if not u735 then 20 else 26)
    CountLabel.Position = UDim2.new(0.5, 0, 0, u691.count + (if not u735 then 78 else 62))
    local v4 = if not u735 then 18 else 24
    FeedbackButton.Content.Word.TextSize = v4
    FeedbackButton.Size = UDim2.fromOffset(math.ceil((Offset - 56) * v4 / 18) + 56, if not u735 then Offset_2 else 52)
    u540 = 24 + v3 + 14
    v3 = if not u735 then 0 else 4

    if u730 then
        Note.Text = if not (u692 - workspace:GetServerTimeNow() <= 0) then
            "You own the <font color=\"#E8C882\">game pass</font>. Calamity opens for you right here on Roblox on the <font color=\"#E8C882\">16th</font>."
        else
            "You own the <font color=\"#E8C882\">game pass</font>. Calamity is open - play it right here on Roblox."
        Note.TextSize = v3 + 23
        Note.TextColor3 = u693
        Note.Visible = true

        return
    end

    if u692 - workspace:GetServerTimeNow() <= 0 then
        Note.Visible = false
        return
    end

    Note.Text = "Buy the <font color=\"#E8C882\">game pass</font> and you can play <font color=\"#E8C882\">Calamity</font> right here on Roblox from the <font color=\"#E8C882\">16th</font>."
    Note.TextSize = v3 + 20
    Note.TextColor3 = u694
    Note.Visible = true
end

v30()
;(Root:GetPropertyChangedSignal("AbsoluteSize")):Connect(v30)

local Far = u700.Far
local Dust = u700.Dust
local u581 = {speed = 6}
u581.front = Vector2.new(9, 5)
u581.dust = Vector2.new(8, 5)
u581.far = Vector2.new(18, 10)
local zero = Vector2.zero
local zero_2 = Vector2.zero

local function v31(a1, a2, a3) -- Line: 746
    local AbsoluteSize = a1.Parent.AbsoluteSize
    a1.Position = UDim2.fromScale(if not (0 < AbsoluteSize.X) then 0 else a2 / AbsoluteSize.X, if not (0 < AbsoluteSize.Y) then 0 else a3 / AbsoluteSize.Y)
end

local function updateParallax(a1)
    -- Line: 751
    -- upvalues: u175 (val), UserInputService (val), u581 (val), zero_2 (ref), zero (ref), Root (val), Content (val)
    -- upvalues: u700 (val), Far (val), Dust (val)
    local zero_3 = Vector2.zero
    local AbsoluteSize = u175.AbsoluteSize

    if UserInputService.MouseEnabled and 0 < AbsoluteSize.X and 0 < AbsoluteSize.Y then
        local MouseLocation = UserInputService:GetMouseLocation()
        zero_3 = Vector2.new(math.clamp(MouseLocation.X / AbsoluteSize.X * 2 - 1, -1, 1), (math.clamp(MouseLocation.Y / AbsoluteSize.Y * 2 - 1, -1, 1)))
    end

    local speed = u581.speed
    zero_2 = zero_2 + ((zero_3 - zero) * (speed * speed) - zero_2 * (2 * speed)) * a1
    zero = zero + zero_2 * a1
    local Scale = Root.UIScale.Scale
    local v1 = Content
    local v2 = zero.X * u581.front.X * Scale
    local v3 = zero.Y * u581.front.Y * Scale
    local AbsoluteSize_2 = v1.Parent.AbsoluteSize
    v1.Position = UDim2.fromScale(if not (0 < AbsoluteSize_2.X) then 0 else v2 / AbsoluteSize_2.X, if not (0 < AbsoluteSize_2.Y) then 0 else v3 / AbsoluteSize_2.Y)
    local v4 = u700.AbsoluteSize.Y / 1080
    v1 = Far
    v2 = -zero.X * u581.far.X * v4
    v3 = -zero.Y * u581.far.Y * v4
    local AbsoluteSize_3 = v1.Parent.AbsoluteSize
    v1.Position = UDim2.fromScale(if not (0 < AbsoluteSize_3.X) then 0 else v2 / AbsoluteSize_3.X, if not (0 < AbsoluteSize_3.Y) then 0 else v3 / AbsoluteSize_3.Y)
    v1 = Dust
    v2 = -zero.X * u581.dust.X * v4
    v3 = -zero.Y * u581.dust.Y * v4
    local AbsoluteSize_4 = v1.Parent.AbsoluteSize
    v1.Position = UDim2.fromScale(if not (0 < AbsoluteSize_4.X) then 0 else v2 / AbsoluteSize_4.X, if not (0 < AbsoluteSize_4.Y) then 0 else v3 / AbsoluteSize_4.Y)
end

local u602 = Random.new()
local u682 = {}

local function resetDust(a1, a2) -- Line: 777; upvalues: u602 (val)
    a1.x = u602:NextNumber(0, 1)
    local v1 = if not a2 then u602:NextNumber(1.01, 1.06) else u602:NextNumber(0, 1)
    a1.y = v1

    if not a1.soft then
        a1.vy = -u602:NextNumber(0.007, 0.022)
        a1.vx = u602:NextNumber(-0.004, 0.004)
        a1.sway = u602:NextNumber(0.002, 0.009)
        a1.alpha = u602:NextNumber(0.12, 0.42)
        a1.size = if not ((u602:NextNumber()) < 0.22) then 1 else 2
    else
        a1.vy = -u602:NextNumber(0.004, 0.009)
        a1.vx = u602:NextNumber(-0.003, 0.003)
        a1.sway = u602:NextNumber(0.006, 0.016)
        a1.alpha = u602:NextNumber(0.05, 0.13)
        a1.size = u602:NextNumber(16, 58)
    end

    a1.swaySpeed = u602:NextNumber(0.12, 0.45) * 3.141592653589793 * 2
    a1.phase = u602:NextNumber(0, 6.283185307179586)
    a1.twinkle = u602:NextNumber(0.6, 2.2)
    local v2 = if not a2 then 0 else 10
    a1.born = (os.clock()) - v2
end

for i12, i13 in Dust:GetChildren() do
    v1 = {gui = i13, soft = i13.Name == "Mote"}
    resetDust(v1, true)
    table.insert(u682, v1)
end

local function updateDust(a1) -- Line: 805; upvalues: u700 (val), u682 (val), resetDust (val)
    local AbsoluteSize = u700.AbsoluteSize

    if not (AbsoluteSize.X < 1) and not (AbsoluteSize.Y < 1) then
        local v1, v2, v3, v4, v5
        local v6 = math.max(1, (math.floor(2 * AbsoluteSize.Y / 1080 + 0.5)))
        local v7 = os.clock()
        local v8 = nil
        local v9 = nil
        local v10 = a1

        for i, j in u682, v8, v9 do
            j.x = j.x + j.vx * v10
            j.y = j.y + j.vy * v10

            if j.y < -0.06 or j.x < -0.05 or 1.05 < j.x then
                resetDust(j, false)
            end

            v5 = (j.x + (math.sin(v7 * j.swaySpeed + j.phase)) * j.sway)
                * AbsoluteSize.X
            v1 = j.y * AbsoluteSize.Y
            v2 = (math.clamp((v7 - j.born) / 2, 0, 1))
                * math.clamp((j.y + 0.04) / 0.12, 0, 1)
            v3 = j.alpha * (math.sin(v7 * j.twinkle + j.phase) * 0.3 + 0.7)
                * v2

            if not j.soft then
                v4 = j.size * v6
                j.gui.Size = UDim2.fromOffset(v4, v4)
                j.gui.Position = UDim2.fromOffset(math.floor(v5 / v6) * v6 + v4 / 2, math.floor(v1 / v6) * v6 + v4 / 2)
                j.gui.BackgroundTransparency = 1 - v3
            else
                v2 = j.size * AbsoluteSize.Y / 1080
                j.gui.Size = UDim2.fromOffset(v2, v2)
                j.gui.Position = UDim2.fromOffset(v5, v1)
                j.gui.ImageTransparency = 1 - v3
            end
        end
    end
end

local u621 = 0
local u622 = -1
local u623 = -1
local u624 = false
local u626 = os.clock()
local u627 = -1
local u628 = 0
local u629 = -1
local u630 = 99

v9.RenderStepped:Connect(function(a1)
    -- Line: 849
    -- upvalues: u622 (ref), u723 (ref), u626 (val), u623 (ref), u624 (ref), u721 (val), Build (val), Still (val)
    -- upvalues: u621 (ref), playSound (val), u719 (val), u692 (val), u627 (ref), u735 (ref), u730 (ref), Note (val)
    -- upvalues: u693 (val), u694 (val), u725 (val), u698 (val), u727 (val), EarlyAccess (val), u629 (ref), u630 (ref)
    -- upvalues: u628 (ref), Count (val), CountLabel (val), u691 (val), u696 (val), u741 (ref), u739 (ref), u737 (val)
    -- upvalues: TeamButton (val), u743 (ref), Team (val), Arrow (val), u702 (val), updateCard (val), updateToasts (val)
    -- upvalues: updateParallax (val), updateDust (val), u732 (ref), BuyButton (val), u734 (ref)
    local fromOffset_4, glitch_2, shake, v1, v2, v3, v4, v5, v6, v7, v8, v9, v10, v11, v12, v13, v14
    local v15 = math.min(a1, 0.1)
    local v16 = os.clock()

    if u622 < 0 then
        if u723 or 5 < v16 - u626 then
            if not u723 then
                u622 = 3.35
                u623 = 0
            else
                u622 = 0
                u623 = -1.1
            end
        end
    end

    if u622 >= 0 then
        u622 = u622 + v15
        u623 = u623 + v15

        if not u624 then
            v9 = math.clamp(math.floor(u622 * 24), 0, 71)
            v10 = u721[v9 // 12 + 1]

            if Build.Image ~= v10 then
                Build.Image = v10
            end

            v10 = v9 % 12
            Build.ImageRectOffset = Vector2.new(v10 % 2 * 512, v10 // 2 * 159)

            if not (u622 < 3) then
                Build.ImageTransparency = math.clamp((u622 - 3) / 0.35, 0, 1)
                Still.ImageTransparency = 0
            else
                Build.ImageTransparency = 0
                Still.ImageTransparency = 1
            end

            if u622 > 3.35 then
                u624 = true
                Build.Visible = false
            end
        end

        if u621 < 1 then
            v7 = math.clamp(u623 / 0.9, 0, 1)

            if u621 == 0 and v7 > 0 then
                playSound("Appear")
            end

            u621 = v7
            v9 = v7 * v7 * (3 - v7 * 2)

            for i, j in u719 do
                j[1][j[2]] = 1 - v9 * (1 - j[3])
            end
        end
    end

    v7 = u692 - workspace:GetServerTimeNow()
    v9 = math.max(0, (math.ceil(v7)))

    if v9 ~= u627 then
        local Text, TextSize, current_3, current_4, previous, previous_2
        v10 = u627 < 0
        u627 = v9

        if v9 <= 0 then
            v11 = if not u735 then 0 else 4

            if u730 then
                Note.Text = if not (u692 - workspace:GetServerTimeNow() <= 0) then
                    "You own the <font color=\"#E8C882\">game pass</font>. Calamity opens for you right here on Roblox on the <font color=\"#E8C882\">16th</font>."
                else
                    "You own the <font color=\"#E8C882\">game pass</font>. Calamity is open - play it right here on Roblox."
                Note.TextSize = v11 + 23
                Note.TextColor3 = u693
                Note.Visible = true
            elseif not (u692 - workspace:GetServerTimeNow() <= 0) then
                Note.Text = "Buy the <font color=\"#E8C882\">game pass</font> and you can play <font color=\"#E8C882\">Calamity</font> right here on Roblox from the <font color=\"#E8C882\">16th</font>."
                Note.TextSize = v11 + 20
                Note.TextColor3 = u694
                Note.Visible = true
            else
                Note.Visible = false
            end
        end

        v12 = math.max(0, (math.ceil(v7)))
        v11 = {v12 // 86400, v12 % 86400 // 3600, v12 % 3600 // 60, v12 % 60}
        local v17 = nil
        v13 = nil

        for k, n in u725, v17, v13 do
            v2 = v11[k]

            if v2 ~= n.value then
                v3 = string.format("%02d", v2)
                v4 = if not (#v3 > 2) then 168 else 117
                previous = n.previous
                previous_2 = n.previous
                Text = n.current.Text
                TextSize = n.current.TextSize
                previous.Text = Text
                previous_2.TextSize = TextSize
                current_3 = n.current
                current_4 = n.current
                current_3.Text = v3
                current_4.TextSize = v4

                for m, i5 in n.ghosts do
                    i5.Text = v3
                    i5.TextSize = v4
                end

                n.value = v2

                if not v10 then
                    n.roll = 0
                    n.flash = 0.14

                    if k < #u725 or v7 <= 10 then
                        n.glitch = 1
                    end
                end
            end
        end

        if v7 > 0 and not v10 then
            playSound("Tick", if not (v7 <= 10) then 0.22 else 0.4, 0.6, true)
        end
    end

    v9 = false

    if v7 > 0 then
        v9 = v7 <= 60
    end

    v11 = nil
    v12 = nil

    for i6, i7 in u725, v11, v12 do
        v2 = i7.roll + v15 / 0.42
        i7.roll = math.min(1, v2)
        v14 = 1 - (1 - i7.roll) ^ 3
        v1 = if not v9 then u693 else if i6 ~= #u725 then u693 else u698
        i7.current.TextColor3 = v1
        i7.previous.TextColor3 = v1
        v4 = i7.glitch - v15 / 0.32
        i7.glitch = math.max(0, v4)
        glitch_2 = i7.glitch

        if glitch_2 > 0 and i7.nextJitter <= v16 then
            i7.nextJitter = v16 + 0.045
            v2 = {
                Vector2.new(math.floor((math.random(-8, 8)) / 2 + 0.5) * 2, math.floor((math.random(-4, 4)) / 2 + 0.5) * 2),
                (Vector2.new(math.floor((math.random(-8, 8)) / 2 + 0.5) * 2, math.floor((math.random(-4, 4)) / 2 + 0.5) * 2)),
            }
            i7.ghostOffsets = v2
            v5 = (math.random(-3, 3)) / 2 + 0.5
            i7.shake = math.floor(v5) * 2
        end

        shake = if not (glitch_2 > 0) then 0 else i7.shake
        v3 = math.floor((1 - v14) * 151.28 / 2 + 0.5) * 2
        i7.current.Position = UDim2.fromOffset(shake, v3)
        i7.previous.Position = UDim2.fromOffset(0, math.floor(-v14 * 151.28 / 2 + 0.5) * 2)
        v4 = 1 - u621 * v14
        v5 = 1 - u621 * (1 - v14)
        i7.current.TextTransparency = v4
        i7.current.UIStroke.Transparency = v4
        i7.previous.TextTransparency = v5
        i7.previous.UIStroke.Transparency = v5

        for i8, i9 in i7.ghosts do
            v5 = i7.ghostOffsets[i8]
            fromOffset_4 = UDim2.fromOffset
            v8 = v5.X + shake
            i9.Position = fromOffset_4(v8, v5.Y + v3)
            i9.TextTransparency = 1 - u621 * glitch_2 * 0.8
        end

        i7.flash = i7.flash - v15
        v4 = 0 < i7.flash

        if v4 ~= i7.isLit then
            i7.isLit = v4
            v6 = if not v4 then "Rect" else "RectLit"
            i7.edge.ImageRectOffset = i7.edge:GetAttribute(v6)
        end
    end

    v9 = if not (v7 <= 0) then
        (math.cos((workspace:GetServerTimeNow()) % 1 * 3.141592653589793 * 2) * 0.5 + 0.5) * 0.65
            + 0.35
    else
        1
    v11 = nil

    for i10, i11 in u727, v11 do
        v7 = 1 - u621 * v9
        i11.BackgroundTransparency = v7
        i11.UIStroke.Transparency = v7
    end

    v9 = tonumber((EarlyAccess:GetAttribute("Count"))) or 0

    if u629 < v9 then
        if u629 >= 0 and u621 >= 1 then
            u630 = 0
        end

        u629 = v9
    end

    if u621 > 0 then
        v11 = u628
        u628 = v11 + (v9 - v11) * (1 - math.exp(-v15 * 3.5))

        if (math.abs(v9 - u628)) < 0.5 then
            u628 = v9
        end
    end

    v9 = math.floor(u628 + 0.5)
    Count.Text = tostring((math.floor(v9))):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
    CountLabel.Text = (string.upper(if v9 ~= 1 then "players have early access" else "player has early access"):gsub(".", "%0 ")):gsub(" $", "")
    u630 = u630 + v15
    local count = u691.count
    v14 = u630
    Count.Position = UDim2.new(0.5, 0, 0, count + (if v14 < 0 then 0 else if not (v14 >= 0.32) then -(math.floor(8 * (math.sin(v14 / 0.32 * 3.141592653589793)) / 2 + 0.5) * 2) else 0))
    Count.TextColor3 = u696:Lerp(u693, (math.clamp(u630 / 0.9, 0, 1)))
    v11 = u741
    u741 = v11
        + ((if u739 then 1 else if not u737:IsOpen() then 0 else 1) - v11)
            * (1 - math.exp(-v15 * 14))
    v13 = u741
    TeamButton.Content.Word.TextColor3 = u693:Lerp(u696, v13)
    u743 = u743 + v15
    local fromOffset = UDim2.fromOffset
    local teamX = u691.teamX
    v13 = u691.teamY - 40
    v1 = u743
    Team.Position = fromOffset(teamX, v13 + (if v1 < 0 then 0 else if not (v1 >= 0.22) then -(math.floor(4 * (math.sin(v1 / 0.22 * 3.141592653589793)) / 2 + 0.5) * 2) else 0))
    v9 = math.sin(v16 * 3.4) * 0.5 + 0.5
    Arrow.Position = UDim2.fromOffset(math.floor((TeamButton.Size.X.Offset / 2 - 14) / 2 + 0.5) * 2, math.floor((v9 * 10 - 6) / 2 + 0.5) * 2)
    v16 = 1 - u621 * (v9 * 0.55 + 0.45)

    for i12, i13 in u702 do
        i13.BackgroundTransparency = v16
    end

    u737:Update(v15)
    updateCard(v15)
    updateToasts(v15, u621)
    updateParallax(v15)
    updateDust(v15)

    u732 = u732 + v15
    local buy = u691.buy
    v14 = u732
    BuyButton.Position = UDim2.new(0.5, 0, 0, buy + (if v14 < 0 then 0 else if not (v14 >= 0.22) then -(math.floor(4 * (math.sin(v14 / 0.22 * 3.141592653589793)) / 2 + 0.5) * 2) else 0))
    u734 = u734 + v15
    local note = u691.note
    v14 = u734
    Note.Position = UDim2.new(0.5, 0, 0, note + (if v14 < 0 then 0 else if not (v14 >= 0.32) then -(math.floor(6 * (math.sin(v14 / 0.32 * 3.141592653589793)) / 2 + 0.5) * 2) else 0))
end)