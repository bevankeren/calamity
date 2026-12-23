-- Passive duel: stand in front of the nearest hostile NPC, never hit back, and count how the
-- server judged every swing aimed at us. Never picks a player.
-- Usage: _G.CalDuel = { seconds = 45, dist = 6 } then execute this file; result in _G.CalDuel.result
--   travel = { "Cursed Grounds" }  let the farm fly us to a hostile first, with these priorities
--   go = Vector3                   or fly straight to this point first
--   home = Vector3                 fly here when the duel ends, away from the enemy
--   target = "name"                only this CurseUserName / CurseName
--   move = "still"                 also "strafe", "sprint" (runs circles), "back" (keeps its back turned)
--   save = "name"                  also write cal_duel_name.json and, with the recorder on, calrec_name.txt
--   minHp = 0.25                   stop below this share of health
local cfg = _G.CalDuel or {}
_G.CalDuel = cfg
cfg.result = nil
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local me = Players.LocalPlayer
local ctx = getgenv().__FluffyCalamityCtx
assert(ctx, "load the hub first")

local out = { hit = 0, parry = 0, perfect = 0, block = 0, guardbreak = 0, dodge = 0, damage = 0, events = {} }
local function add(kind, who, extra)
	out[kind] += 1
	out.events[#out.events + 1] = ("%.3f %s %s %s"):format(os.clock(), kind, tostring(who), extra or "")
end
local conn = ctx.GameAdapter.connectVisualPacket(function(packet)
	local v, p = packet.Visual, packet.Props
	if typeof(v) ~= "Instance" or type(p) ~= "table" or p.Character ~= me.Character then return end
	local who = p.Attacker or p.Enemy
	who = typeof(who) == "Instance" and who.Name:sub(1, 8) or "?"
	if v.Name == "Parry" then add("parry", who)
	elseif v.Name == "PerfectDodge" then add("dodge", who)
	elseif v.Name == "GuardFX" and p.Index == "Perfect" then add("perfect", who)
	elseif v.Name == "Hits" then
		local t = tostring(p.Type)
		if t:find("Block") then add("block", who, t) elseif t == "Guardbreak" then add("guardbreak", who) else add("hit", who, t) end
	end
end)

local function hostile(m)
	local hum, root = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 or Players:GetPlayerFromCharacter(m) or m:GetAttribute("KnockedDown") then return end
	if not (m:GetAttribute("CurseUser") or m:GetAttribute("Curse") or m:GetAttribute("CurseGrade")) then return end
	-- never walk into a fight that belongs to someone else
	for _, p in ipairs(Players:GetPlayers()) do
		local pr = p ~= me and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if pr and (pr.Position - root.Position).Magnitude < 90 then return end
	end
	if m:GetAttribute("Boss") ~= nil and not cfg.target then return end
	if cfg.target and cfg.target ~= m:GetAttribute("CurseUserName") and cfg.target ~= m:GetAttribute("CurseName") then return end
	return root
end

local function nearest(from, limit)
	local best, found = limit, nil
	for _, m in ipairs(workspace.World.Entities:GetChildren()) do
		local r = hostile(m)
		local d = r and (r.Position - from).Magnitude
		if d and d < best then best, found = d, m end
	end
	return found, best
end

local function flyTo(point)
	local limit, arrived = os.clock() + 90, false
	repeat
		local dt = RunService.Heartbeat:Wait()
		local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		ctx.Movement.setFarmDriving(true)
		if root then arrived = ctx.Movement.stepTowardPoint(me.Character, root, point, 74, dt, 12) end
	until arrived or os.clock() > limit
	ctx.Movement.setFarmDriving(false)
	return arrived
end

task.spawn(function()
	ctx.S.parry.enabled = true
	if cfg.travel then
		cfg.state = "travel"
		ctx.S.farm.priority, ctx.S.farm.enabled = cfg.travel, true
		local limit = os.clock() + 240
		repeat
			task.wait(0.1)
			local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		until os.clock() > limit or root and nearest(root.Position, 12)
		ctx.S.farm.enabled = false
	end
	if cfg.go then
		cfg.state = "go"
		out.arrived = flyTo(cfg.go)
	end
	cfg.state = "duel"
	table.clear(out.events)
	out.hit, out.parry, out.perfect, out.block, out.guardbreak, out.dodge, out.damage = 0, 0, 0, 0, 0, 0, 0
	local started, target = os.clock(), nil
	local hum0 = me.Character.Humanoid
	local hp = hum0.Health
	local hc = hum0.HealthChanged:Connect(function(h) if h < hp then out.damage += hp - h end hp = h end)
	while os.clock() - started < (cfg.seconds or 45) do
		local ch = me.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if not root or not hum or hum.Health < hum.MaxHealth * (cfg.minHp or 0.25) then out.stopped = "low hp"; break end
		if not target or not target.Parent or not hostile(target) then
			target = nearest(root.Position, 200)
		end
		if target then
			local r = target.HumanoidRootPart
			local away = (root.Position - r.Position) * Vector3.new(1, 0, 1)
			local goal = r.Position + (away.Magnitude > 0.1 and away.Unit or Vector3.zAxis) * (cfg.dist or 6)
			local mode = cfg.move or "still"
			if mode == "strafe" or mode == "sprint" then
				local side = (away.Magnitude > 0.1 and away.Unit or Vector3.zAxis):Cross(Vector3.yAxis)
				if mode == "strafe" and math.floor(os.clock() / 0.7) % 2 == 0 then side = -side end
				goal = goal + side * (mode == "sprint" and 14 or 6)
			end
			hum:MoveTo(goal)
			-- sprint leaves the facing to the game; the other modes hold it, and the hub has to turn us when a hit comes
			if mode ~= "sprint" and not ctx.ParryEngine.getFacePoint() then
				local look = Vector3.new(r.Position.X, root.Position.Y, r.Position.Z)
				if mode == "back" then look = root.Position * 2 - look end
				if (look - root.Position).Magnitude > 0.5 then root.CFrame = CFrame.lookAt(root.Position, look) end
			end
			out.target = target:GetAttribute("CurseUserName") or target:GetAttribute("CurseName") or target.Name
		end
		RunService.Heartbeat:Wait()
	end
	hc:Disconnect()
	pcall(function() conn:Disconnect() end)
	out.seconds = os.clock() - started
	out.hp = me.Character and me.Character:FindFirstChildOfClass("Humanoid") and me.Character:FindFirstChildOfClass("Humanoid").Health
	out.stats = table.clone(ctx.ParryEngine.Telemetry.stats)
	if cfg.save then
		if _G.CalRec then _G.CalRec.save(cfg.save) end
		out.logs, out.skips = ctx.ParryEngine.Telemetry.logs, ctx.ParryEngine.Telemetry.skipReasons
		writefile("cal_duel_" .. cfg.save .. ".json", game:GetService("HttpService"):JSONEncode(out))
	end
	if cfg.home then cfg.state = "home"; flyTo(cfg.home) end
	cfg.state, cfg.result = "done", out
end)
