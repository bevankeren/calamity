-- Script path: game:GetService("Players").kaerinark.PlayerScripts.EarlyAccess.TeamPanel
-- Decompile time: 7.75 ms

local ContentProvider = game:GetService("ContentProvider")
local u5 = {}
u5.__index = u5
local u10 = Color3.fromRGB(246, 243, 236)
local u15 = Color3.fromRGB(232, 200, 130)

local function headshot(a1, a2) -- Line: 12
    return string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=%d&h=%d", a1, a2, a2)
end

local function spaced(a1) -- Line: 16
    return ((string.upper(a1):gsub(".", "%0 ")):gsub(" $", ""))
end

function u5.new(a1, a2, a3) -- Line: 20; upvalues: u5 (val)
    local v1
    local u6 = setmetatable(
        {},
        u5
    )
    u6.gui = a1
    u6.members = a2
    u6.ui = a3
    u6.root = a1.Root
    u6.canvas = a1.Root.Panel
    u6.body = a1.Root.Panel.Body
    u6.dim = a1.Dim
    u6.alpha = 0
    u6.isOpen = false
    u6.selected = 0
    u6.page = 1
    u6.timer = 0
    u6.rows = {}
    local body = u6.body

    u6.dim.Activated:Connect(function() -- Line: 37; upvalues: u6 (val)
        u6:Close()
    end)

    a3.hookButton(
        body.CloseButton,
        function() -- Line: 40; upvalues: u6 (val)
            u6:Close()
        end
    )

    a3.hookButton(
        body.PrevButton,
        function() -- Line: 43; upvalues: u6 (val)
            u6:TurnPage(-1)
        end
    )

    a3.hookButton(
        body.NextButton,
        function() -- Line: 46; upvalues: u6 (val)
            u6:TurnPage(1)
        end
    )

    for i, j in a2 do
        v1 = body.Members:FindFirstChild(j.name)

        if v1 then
            u6.rows[i] = v1
            v1.MouseEnter:Connect(function() -- Line: 54; upvalues: a3 (val)
                a3.playSound("Hover")
            end)

            v1.Activated:Connect(function() -- Line: 57; upvalues: a3 (val), u6 (val), i (val)
                a3.playSound("Click")
                u6:Select(i)
            end)
        end
    end

    return u6
end

function u5:Select(a2) -- Line: 67; upvalues: u10 (val), u15 (val), ContentProvider (val)
    if self.selected == a2 then
        return
    end

    local v1 = self.rows[self.selected]

    if v1 then
        v1.Tile.ImageRectOffset = v1.Tile:GetAttribute("Rect")
        v1.NameText.TextColor3 = u10
    end

    self.selected = a2
    v1 = self.rows[a2]

    if v1 then
        v1.Tile.ImageRectOffset = v1.Tile:GetAttribute("RectLit")
        v1.NameText.TextColor3 = u15
    end

    v1 = self.members[a2]
    self.body.Head.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=%d&h=%d", v1.userId, 420, 420)
    self.body.NameText.Text = v1.name
    self.body.RoleText.Text = (string.upper(v1.role):gsub(".", "%0 ")):gsub(" $", "")
    self.page = 1
    local u96 = {}
    local media = v1.media or {}
    local v2 = nil
    local v3 = nil

    for i, j in media, v2, v3 do
        if j.kind ~= "flip" then
            table.insert(u96, j.image)
        else
            for k, n in j.sheets do
                table.insert(u96, n)
            end
        end
    end

    if #u96 > 0 then
        task.spawn(function() -- Line: 103; upvalues: ContentProvider (upval), u96 (val)
            pcall(function() -- Line: 104; upvalues: ContentProvider (upval), u96 (upval)
                ContentProvider:PreloadAsync(u96)
            end)
        end)
    end

    self:ShowPage()
end

function u5:TurnPage(a2) -- Line: 113
    local media = self.members[self.selected].media or {}

    if #media > 1 then
        self.page = (self.page - 1 + a2) % #media + 1
        self:ShowPage()
    end
end

function u5:ShowFlipFrame(a2) -- Line: 121
    local v1 = (math.floor(self.timer * a2.fps)) % a2.frames
    local v2 = a2.cols * a2.rows
    local v3 = a2.sheets[v1 // v2 + 1]
    local Work = self.body.Work

    if Work.Image ~= v3 then
        Work.Image = v3
    end

    v3 = v1 % v2
    Work.ImageRectSize = a2.cell
    Work.ImageRectOffset = Vector2.new(v3 % a2.cols * a2.cell.X, v3 // a2.cols * a2.cell.Y)
end

function u5:ShowPage() -- Line: 134
    local body = self.body
    local media = self.members[self.selected].media or {}
    local v1 = #media > 0
    local v2 = #media > 1
    body.WorkSlot.Visible = v1
    body.Work.Visible = v1
    body.PrevButton.Visible = v2
    body.NextButton.Visible = v2
    body.Counter.Visible = v2
    self.timer = 0

    if not v1 then
        return
    end

    v2 = media[self.page]
    body.Counter.Text = string.format("%d  /  %d", self.page, #media)

    if v2.kind == "flip" then
        self:ShowFlipFrame(v2)
        return
    end

    body.Work.Image = v2.image
    body.Work.ImageRectOffset = Vector2.zero
    body.Work.ImageRectSize = Vector2.zero
end

function u5.Open(a1) -- Line: 161
    if a1.selected == 0 then
        a1:Select(1)
    end

    a1.isOpen = true
    a1.gui.Enabled = true

    a1.ui.playSound("Appear")
end

function u5:Close() -- Line: 170
    self.isOpen = false
end

function u5.IsOpen(a1) -- Line: 174
    return a1.isOpen
end

function u5.Update(a1, a2) -- Line: 178
    local media, v1, v2, v3

    if not a1.gui.Enabled then
        return
    end

    if a1.isOpen then
        a1.alpha = math.min(1, a1.alpha + a2 / 0.18)
        v1 = a1.alpha * a1.alpha * (3 - 2 * a1.alpha)
        a1.canvas.GroupTransparency = 1 - v1
        a1.dim.BackgroundTransparency = 1 - 0.85 * v1
        v1 = math.max(a1.root.UIScale.Scale, 0.01)
        v2 = a1.root.AbsoluteSize.X / v1
        v3 = a1.root.AbsoluteSize.Y / v1
        a1.body.UIScale.Scale = math.min(1, (v3 - 24) / 800, (v2 - 24) / 1400)
        media = false

        if 0 < a1.selected then
            media = a1.members[a1.selected].media
        end

        v2 = media and media[a1.page]

        if v2 and v2.kind == "flip" then
            a1.timer = a1.timer + a2
            a1:ShowFlipFrame(v2)
        end

        return
    end

    a1.alpha = math.max(0, a1.alpha - a2 / 0.14)

    if a1.alpha <= 0 then
        a1.gui.Enabled = false
        return
    end

    v1 = a1.alpha * a1.alpha * (3 - 2 * a1.alpha)
    a1.canvas.GroupTransparency = 1 - v1
    a1.dim.BackgroundTransparency = 1 - 0.85 * v1
    v1 = math.max(a1.root.UIScale.Scale, 0.01)
    v2 = a1.root.AbsoluteSize.X / v1
    v3 = a1.root.AbsoluteSize.Y / v1
    a1.body.UIScale.Scale = math.min(1, (v3 - 24) / 800, (v2 - 24) / 1400)
    media = false

    if 0 < a1.selected then
        media = a1.members[a1.selected].media
    end

    v2 = media and media[a1.page]

    if v2 and v2.kind == "flip" then
        a1.timer = a1.timer + a2
        a1:ShowFlipFrame(v2)
    end
end

return u5