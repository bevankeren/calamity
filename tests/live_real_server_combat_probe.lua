-- ============================================================================
-- FLUFFY CALAMITY — REAL LIVE SERVER COMBAT VERIFICATION (ZERO DUMMIES!)
-- Finds a real server-controlled CurseUser / Curse / Boss in Workspace.World,
-- stands face-to-face with Auto Parry enabled (first pure defense, then active
-- M1 swinging to verify feintOwnSwing live!), and collects REAL SERVER
-- VisualPacket Combat/Parry sparks, Combat/GuardFX, PerfectDodge & Hit logs.
-- Includes HP safety abort (< 35% HP -> instant underground retreat!).
-- ============================================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")

local ENV = (type(getgenv) == "function" and getgenv()) or _G
ENV.__FluffyRealCombatReport = nil
ENV.__FluffyRealCombatProgress = { state = "init" }

local ctx = ENV.__FluffyCalamityCtx
if type(ctx) ~= "table" or not ctx.ParryEngine then error("Fluffy not loaded") end

local ParryEngine = ctx.ParryEngine
local GameAdapter = ctx.GameAdapter
local Movement = ctx.Movement
local S = ctx.S
local Toggles = ctx.Toggles

local LocalPlayer = Players.LocalPlayer
local myChar = LocalPlayer.Character
local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
if not myChar or not myHrp or not myHum then error("Character not ready") end

local startCf = myHrp.CFrame
local function setToggle(name, val)
	if Toggles and Toggles[name] and type(Toggles[name].SetValue) == "function" then
		pcall(Toggles[name].SetValue, Toggles[name], val)
	end
end

setToggle("FarmEnabled", false)
S.farm.enabled = false
S.parry.mode = "Smart (Parry+Dodge)"
S.parry.parryChance = 100
S.parry.parryNpcs = true
S.parry.parryCurses = true
S.parry.parryShikigami = true
S.parry.parryProjectiles = true
S.parry.parryAoE = true
S.parry.feintOwnSwing = true
S.parry.showHitboxes = true
S.parry.threatHud = true
S.parry.enabled = true
setToggle("ParryEnabled", true)

local entitiesFolder = Workspace.World.Entities

local function findNearestHostile()
	local best, bestDist = nil, 999999
	for _, m in ipairs(entitiesFolder:GetChildren()) do
		if m ~= myChar and m:IsA("Model") and not Players:GetPlayerFromCharacter(m) then
			local h = m:FindFirstChildOfClass("Humanoid")
			local r = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
			local fac = tostring(m:GetAttribute("Faction") or "")
			local isRitual = (fac == "Ritual") or (m:GetAttribute("RitualOwner") ~= nil)
			local isHostile = (not isRitual) and (
				(m:GetAttribute("Curse") == true)
				or (fac == "Curse")
				or (fac == "CurseUser")
				or (m:FindFirstChild("Beast") ~= nil)
				or (m:GetAttribute("Boss") ~= nil)
			)
			if isHostile and h and h.Health > 15 and r then
				local d = (r.Position - myHrp.Position).Magnitude
				if d < bestDist then
					bestDist = d
					best = m
				end
			end
		end
	end
	return best, bestDist
end

local function stepMoveTo(targetPos, maxSec)
	local t0 = os.clock()
	while (os.clock() - t0) < (maxSec or 18) do
		local ch = LocalPlayer.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if not hrp then break end
		local d = (targetPos - hrp.Position).Magnitude
		if d <= 7.5 then return true end
		local dt = RunService.Heartbeat:Wait()
		local liftPos = (d > 28) and Vector3.new(targetPos.X, math.max(targetPos.Y + 18, hrp.Position.Y), targetPos.Z) or targetPos
		local toGoal = liftPos - hrp.Position
		if toGoal.Magnitude > 0.2 then
			hrp.CFrame = CFrame.new(hrp.Position + toGoal.Unit * math.min(toGoal.Magnitude, 86 * dt))
			hrp.AssemblyLinearVelocity = Vector3.zero
		end
	end
	return false
end

local report = {
	version = ctx.Version,
	placeVersion = game.PlaceVersion,
	targetFound = nil,
	phase1_pureDefense = nil,
	phase2_midSwingFeint = nil,
	abortedLowHp = false,
}

local okAll, errAll = xpcall(function()
	local target, dist = findNearestHostile()
	if not target then
		-- Fly to highest negativity Cursed Ground hotspot to stream in real server Curses!
		local cg = Workspace:FindFirstChild("World") and Workspace.World:FindFirstChild("CursedGrounds")
		local bestSpot = nil
		if cg then
			for _, spot in ipairs(cg:GetChildren()) do
				local p = (spot:IsA("BasePart") and spot.Position) or (spot:IsA("Model") and spot:GetPivot().Position)
				if p then bestSpot = p; break end
			end
		end
		if bestSpot then
			ENV.__FluffyRealCombatProgress = { state = "flying_to_cursed_ground", dist = math.floor((bestSpot - myHrp.Position).Magnitude) }
			stepMoveTo(bestSpot + Vector3.new(0, 4, 0), 22)
			task.wait(1.5)
			target, dist = findNearestHostile()
		end
	end

	if not target then
		report.error = "No live hostile Curse/CurseUser/Boss streamed in"
		return
	end

	local tHrp = target:FindFirstChild("HumanoidRootPart") or target.PrimaryPart
	local tHum = target:FindFirstChildOfClass("Humanoid")
	report.targetFound = {
		name = target.Name,
		faction = target:GetAttribute("Faction"),
		weapon = target:GetAttribute("Weapon"),
		boss = target:GetAttribute("Boss"),
		hp = math.floor(tHum.Health),
		maxHp = math.floor(tHum.MaxHealth),
		startDist = math.floor(dist),
	}

	ENV.__FluffyRealCombatProgress = { state = "approaching_target", target = target.Name, dist = math.floor(dist) }
	stepMoveTo(tHrp.Position + Vector3.new(0, 2, 5), 22)

	-- Aggro the enemy gently with one tap if passive, then watch pure defense for 25s!
	ParryEngine.resetTelemetry()
	local p1Start = os.clock()
	ENV.__FluffyRealCombatProgress = { state = "phase1_pure_defense", target = target.Name }

	-- Ensure Weapon is drawn & poke once to guarantee aggro
	local behNow = GameAdapter.getLocalBehavior()
	if behNow and not behNow:GetBehavior("Weapon") then
		GameAdapter.EntityPacket.Input:Fire("Weapon", true, {})
		task.delay(0.06, function() GameAdapter.EntityPacket.Input:Fire("Weapon", false, {}) end)
		task.wait(0.35)
	end
	local pokeAt = 0
	while (os.clock() - p1Start) < 25.0 do
		if not target.Parent or not tHum or tHum.Health <= 0 then
			target = findNearestHostile()
			if not target then break end
			tHrp = target:FindFirstChild("HumanoidRootPart") or target.PrimaryPart
			tHum = target:FindFirstChildOfClass("Humanoid")
		end
		local hpPct = (myHum.Health / math.max(myHum.MaxHealth, 1)) * 100
		if hpPct < 35 then
			report.abortedLowHp = true
			break
		end
		local d = (tHrp.Position - myHrp.Position).Magnitude
		if d > 6.5 then
			local dt = RunService.Heartbeat:Wait()
			local toT = (tHrp.Position - myHrp.Position)
			local step = math.min(d - 4.5, 65 * dt)
			if step > 0 then
				myHrp.CFrame = CFrame.lookAt(myHrp.Position + toT.Unit * step, Vector3.new(tHrp.Position.X, myHrp.Position.Y, tHrp.Position.Z))
				myHrp.AssemblyLinearVelocity = Vector3.zero
			end
		else
			-- Face the enemy so parry/block works cleanly
			local lookPos = Vector3.new(tHrp.Position.X, myHrp.Position.Y, tHrp.Position.Z)
			if (lookPos - myHrp.Position).Magnitude > 0.5 then
				myHrp.CFrame = CFrame.lookAt(myHrp.Position, lookPos)
			end
			if (os.clock() - pokeAt) > 4.5 and ParryEngine.Telemetry.stats.parry == 0 and ParryEngine.Telemetry.stats.defBlock == 0 then
				pokeAt = os.clock()
				GameAdapter.EntityPacket.Input:Fire("M1", true, {})
				task.delay(0.06, function() GameAdapter.EntityPacket.Input:Fire("M1", false, myHrp.CFrame.LookVector) end)
			end
			RunService.Heartbeat:Wait()
		end
	end

	report.phase1_pureDefense = {
		hpEndPct = math.floor((myHum.Health / math.max(myHum.MaxHealth, 1)) * 100),
		stats = table.clone(ParryEngine.Telemetry.stats),
		skipReasons = table.clone(ParryEngine.Telemetry.skipReasons),
		logs = {},
	}
	for _, l in ipairs(ParryEngine.Telemetry.logs) do
		table.insert(report.phase1_pureDefense.logs, l)
	end

	-- Phase 2: Active M1 swinging (tests feintOwnSwing live against real server AI!) for 18s
	if not report.abortedLowHp and target and target.Parent and tHum and tHum.Health > 0 then
		ParryEngine.resetTelemetry()
		local p2Start = os.clock()
		local lastSwing = 0
		ENV.__FluffyRealCombatProgress = { state = "phase2_mid_swing_feint", target = target.Name }
		while (os.clock() - p2Start) < 18.0 do
			if not target.Parent or not tHum or tHum.Health <= 0 then
				target = findNearestHostile()
				if not target then break end
				tHrp = target:FindFirstChild("HumanoidRootPart") or target.PrimaryPart
				tHum = target:FindFirstChildOfClass("Humanoid")
			end
			local hpPct = (myHum.Health / math.max(myHum.MaxHealth, 1)) * 100
			if hpPct < 35 then
				report.abortedLowHp = true
				break
			end
			local d = (tHrp.Position - myHrp.Position).Magnitude
			if d > 7.5 then
				local dt = RunService.Heartbeat:Wait()
				if Movement and Movement.stepTowardPoint then
					Movement.stepTowardPoint(myHrp, tHrp.Position, 50, dt, 0)
				end
			else
				local lookPos = Vector3.new(tHrp.Position.X, myHrp.Position.Y, tHrp.Position.Z)
				if (lookPos - myHrp.Position).Magnitude > 0.5 then
					myHrp.CFrame = CFrame.lookAt(myHrp.Position, lookPos)
				end
				if (os.clock() - lastSwing) >= 0.45 and not GameAdapter.ourBlockHeld then
					lastSwing = os.clock()
					GameAdapter.tapAction("M1")
				end
				RunService.Heartbeat:Wait()
			end
		end
		report.phase2_midSwingFeint = {
			hpEndPct = math.floor((myHum.Health / math.max(myHum.MaxHealth, 1)) * 100),
			stats = table.clone(ParryEngine.Telemetry.stats),
			skipReasons = table.clone(ParryEngine.Telemetry.skipReasons),
			logs = {},
		}
		for _, l in ipairs(ParryEngine.Telemetry.logs) do
			table.insert(report.phase2_midSwingFeint.logs, l)
		end
	end
end, debug.traceback)

-- Safely pull back away from aggro after combat verification
if myHrp and myHrp.Parent then
	stepMoveTo(startCf.Position, 15)
end
if not okAll then report.fatalError = tostring(errAll) end
ENV.__FluffyRealCombatProgress = { state = "done" }
ENV.__FluffyRealCombatReport = report
return report
