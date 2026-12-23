-- Flies over a list of points and notes every hostile NPC that streams in, with the nearest player's distance.
-- Usage: _G.CalScout = { points = { Vector3, ... }, height = 60 } then execute. Result in .seen, .done when back.
local cfg = _G.CalScout
cfg.seen, cfg.done = {}, false
local Players, RunService = game:GetService("Players"), game:GetService("RunService")
local me = Players.LocalPlayer
local ctx = getgenv().__FluffyCalamityCtx

local function note()
	for _, m in ipairs(workspace.World.Entities:GetChildren()) do
		local r, h = m:FindFirstChild("HumanoidRootPart"), m:FindFirstChildOfClass("Humanoid")
		if r and h and h.Health > 0 and not Players:GetPlayerFromCharacter(m)
			and (m:GetAttribute("CurseUser") or m:GetAttribute("CurseGrade") or m:GetAttribute("Boss")) then
			local near = 9999
			for _, p in ipairs(Players:GetPlayers()) do
				local pr = p ~= me and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if pr then near = math.min(near, (pr.Position - r.Position).Magnitude) end
			end
			cfg.seen[m.Name:sub(1, 8)] = ("%s%s grade %s hp %d %s/%s at %d,%d,%d player %d"):format(
				m:GetAttribute("Boss") and "BOSS " or "", tostring(m:GetAttribute("CurseUserName") or m:GetAttribute("CurseName") or m:GetAttribute("Boss")),
				tostring(m:GetAttribute("CurseUserGrade") or m:GetAttribute("CurseGrade")), h.Health, tostring(m:GetAttribute("Weapon")),
				tostring(m:GetAttribute("Technique")), r.Position.X, r.Position.Y, r.Position.Z, near)
		end
	end
end

task.spawn(function()
	for _, p in ipairs(cfg.points) do
		local goal, limit, nextNote = p + Vector3.new(0, cfg.height or 60, 0), os.clock() + 60, 0
		repeat
			local dt = RunService.Heartbeat:Wait()
			ctx.Movement.setFarmDriving(true)
			local there = ctx.Movement.stepTowardPoint(me.Character, me.Character.HumanoidRootPart, goal, 74, dt, 0)
			if os.clock() > nextNote then nextNote = os.clock() + 1 note() end
		until there or cfg.stop or os.clock() > limit
	end
	note()
	ctx.Movement.setFarmDriving(false)
	cfg.done = true
end)
