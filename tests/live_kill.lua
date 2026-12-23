-- Finds out what really kills an NPC: flies to the nearest hostile, waits for physics ownership, then
-- tries one method and logs the server's health attribute. Never picks a player or a fight near one.
-- Usage: _G.CalKill = { method = "health" | "state" | "drop" | "watch", at = Vector3, seconds = 20 } then execute.
--   health  Humanoid.Health = 0        state  ChangeState(Dead)
--   drop    move the body to y = -450  watch  only log who owns it
--   hit = true also punches it, stopHp = 0.4 stops punching below that share of its health
local cfg = _G.CalKill
cfg.log, cfg.done = {}, false
local Players, RunService = game:GetService("Players"), game:GetService("RunService")
local me = Players.LocalPlayer
local ctx = getgenv().__FluffyCalamityCtx
local t0 = os.clock()
local function log(...) cfg.log[#cfg.log + 1] = ("%.2f "):format(os.clock() - t0) .. table.concat({ ... }, " ") end

local function alone(root)
	for _, p in ipairs(Players:GetPlayers()) do
		local r = p ~= me and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if r and (r.Position - root.Position).Magnitude < 90 then return false end
	end
	return true
end
local function nearest(from)
	local best, found = 60, nil
	for _, m in ipairs(workspace.World.Entities:GetChildren()) do
		local r, h = m:FindFirstChild("HumanoidRootPart"), m:FindFirstChildOfClass("Humanoid")
		if r and h and h.Health > 0 and not Players:GetPlayerFromCharacter(m) and m:GetAttribute("Boss") == nil
			and (m:GetAttribute("CurseUser") or m:GetAttribute("CurseGrade")) and alone(r) then
			local d = (r.Position - from).Magnitude
			if d < best then best, found = d, m end
		end
	end
	return found
end

task.spawn(function()
	local function fly(point, limit)
		limit = os.clock() + limit
		repeat
			local dt = RunService.Heartbeat:Wait()
			ctx.Movement.setFarmDriving(true)
			local root = me.Character.HumanoidRootPart
		until ctx.Movement.stepTowardPoint(me.Character, root, point, 74, dt, 12) or os.clock() > limit
		ctx.Movement.setFarmDriving(false)
	end
	fly(cfg.at, 60)
	local m = nearest(me.Character.HumanoidRootPart.Position)
	if not m then log("nobody here") cfg.done = true return end
	local hum, root = m:FindFirstChildOfClass("Humanoid"), m.HumanoidRootPart
	log("target", tostring(m:GetAttribute("CurseUserName") or m:GetAttribute("CurseName")), "grade", tostring(m:GetAttribute("CurseGrade") or m:GetAttribute("CurseUserGrade")), "hp", tostring(hum.Health))
	local owned, tries, last = nil, 0, ""
	m.AttributeChanged:Connect(function(k)
		if k ~= "Posture" and k ~= "CursedEnergy" and #cfg.log < 150 then log("attr", k, tostring(m:GetAttribute(k)):sub(1, 30), "hum", ("%.0f"):format(hum.Health)) end
	end)
	while os.clock() - t0 < (cfg.seconds or 20) + 10 and m.Parent and not cfg.stop do
		local now = ctx.InstaKill.isEntityNetworkOwned(root)
		local line = ("owned=%s hum=%.0f attr=%s died=%s state=%s limp=%s dist=%.0f"):format(tostring(now), hum.Health,
			tostring(m:GetAttribute("Health")), tostring(m:GetAttribute("Died")), tostring(m:GetAttribute("state")), tostring(m:GetAttribute("Limp")),
			(root.Position - me.Character.HumanoidRootPart.Position).Magnitude)
		if line:gsub("dist.*", "") ~= last:gsub("dist.*", "") then log(line) last = line end
		if now and not owned then owned = os.clock() log("ownership after", ("%.2f"):format(owned - t0)) end
		if now and cfg.method ~= "watch" and tries < 6 and os.clock() - owned > tries * 0.4 then
			tries += 1
			log("try", cfg.method, tostring(tries))
			if cfg.method == "health" then hum.Health = 0
			elseif cfg.method == "state" then hum:ChangeState(Enum.HumanoidStateType.Dead)
			elseif cfg.method == "drop" then root.CFrame = CFrame.new(root.Position.X, -450, root.Position.Z) end
		end
		if cfg.hit and os.clock() - (cfg.hitAt or 0) > 0.42 and hum.Health > hum.MaxHealth * (cfg.stopHp or 0)
			and (root.Position - me.Character.HumanoidRootPart.Position).Magnitude < 9
			and not ctx.Automation.shouldYieldToDefense(os.clock()) then
			cfg.hitAt = os.clock()
			if me.Character:GetAttribute("HasWeapon") ~= true then ctx.GameAdapter.tapAction("Weapon")
			else ctx.GameAdapter.tapAction("M1", "Default", (root.Position - me.Character.HumanoidRootPart.Position).Unit) end
		end
		me.Character.Humanoid:MoveTo(root.Position + (me.Character.HumanoidRootPart.Position - root.Position).Unit * 4)
		RunService.Heartbeat:Wait()
	end
	log("gone", tostring(m.Parent == nil), "tries", tostring(tries))
	if cfg.home then fly(cfg.home, 60) end
	cfg.done = true
end)
