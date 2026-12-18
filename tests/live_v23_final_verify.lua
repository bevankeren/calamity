-- ============================================================================
-- FLUFFY CALAMITY v2.3 — FINAL COMPREHENSIVE REAL-SERVER VERIFICATION SUITE
-- Verifies EVERY bug fixed across v2.0 -> v2.3 directly on live PlaceVersion
-- 1310 server BehaviorAdded ("Parry"/"Blocking"/"Dashing"/"PerfectDodge"):
--   Part 1: All 6 core architectural fixes (instUid 2v1+bystander collision,
--           Dual-Animator Beast rig, Stay Below 179°, in-flight M1 feintOwnSwing,
--           Chasing 4-Hit canBlock fallback, Anti-Guardbreak drop, World/Trees)
--   Part 2: All 24 animations that failed in the 205-anim audit (all 8
--           NO_TRIGGER collision victims + all 16 timing cases) with continuous
--           tr.TimePosition physical tImpact tracking!
-- ============================================================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")

local ENV = (type(getgenv) == "function" and getgenv()) or _G
ENV.__FluffyV23Report = nil
ENV.__FluffyV23Progress = { state = "init" }

local ctx = ENV.__FluffyCalamityCtx
if type(ctx) ~= "table" or not ctx.ParryEngine then error("Fluffy not loaded") end
local pe, ac, rc, ga, S, Toggles = ctx.ParryEngine, ctx.AnimCatalog, ctx.ReplicatorCatalog, ctx.GameAdapter, ctx.S, ctx.Toggles

local lp = Players.LocalPlayer
local ch = lp.Character
local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
local beh = ga.getLocalBehavior()
if not ch or not hrp or not beh then error("Character/Behavior not ready") end

local anchorCf = hrp.CFrame
S.farm.enabled = false
S.parry.enabled = true; S.parry.mode = "Smart (Parry+Dodge)"; S.parry.parryChance = 100
S.parry.parryNpcs = true; S.parry.parryCurses = true; S.parry.parryShikigami = true
S.parry.parryProjectiles = true; S.parry.parryAoE = true; S.parry.feintOwnSwing = true
S.parry.showHitboxes = true; S.parry.threatHud = true
if Toggles and Toggles.ParryEnabled then pcall(Toggles.ParryEnabled.SetValue, Toggles.ParryEnabled, true) end

local ef = Workspace.World.Entities
for _, n in ipairs({ "__V23DummyA", "__V23DummyB", "__V23Bystander", "__V23DualBeast" }) do
	local old = ef:FindFirstChild(n)
	if old then old:Destroy() end
end

local function makeDummy(name, dist, dy, yawDeg)
	local wasA = ch.Archivable; ch.Archivable = true
	local d = ch:Clone(); ch.Archivable = wasA
	for _, x in ipairs(d:GetDescendants()) do
		if x:IsA("Script") or x:IsA("LocalScript") or x:IsA("ModuleScript") or x:IsA("Sound") or x:IsA("ForceField") then x:Destroy()
		elseif x:IsA("BasePart") then x.CanCollide = false; x.Anchored = (x.Name == "HumanoidRootPart") end
	end
	d.Name = name
	for k in pairs(d:GetAttributes()) do d:SetAttribute(k, nil) end
	d:SetAttribute("Faction", "Curse"); d:SetAttribute("Curse", true); d:SetAttribute("Boss", true); d:SetAttribute("Weapon", "Katana")
	local dh = d:FindFirstChildOfClass("Humanoid"); dh.MaxHealth = 5000; dh.Health = 5000
	local da = dh:FindFirstChildOfClass("Animator") or Instance.new("Animator", dh)
	local dr = d:FindFirstChild("HumanoidRootPart"); dr.Anchored = true
	local fwd = Vector3.new(anchorCf.LookVector.X, 0, anchorCf.LookVector.Z).Unit
	local pos = anchorCf.Position + fwd * dist + Vector3.new(0, dy or 0, 0)
	local cf = CFrame.lookAt(pos, Vector3.new(anchorCf.Position.X, pos.Y, anchorCf.Position.Z))
	if yawDeg and yawDeg ~= 0 then cf = cf * CFrame.Angles(0, math.rad(yawDeg), 0) end
	dr.CFrame = cf; dr.AssemblyLinearVelocity = Vector3.zero
	d.Parent = ef
	return d, dr, dh, da
end

local function place(dr, dist, dy, side, yawDeg)
	hrp.CFrame = anchorCf; hrp.AssemblyLinearVelocity = Vector3.zero
	local fwd = Vector3.new(anchorCf.LookVector.X, 0, anchorCf.LookVector.Z).Unit
	local right = Vector3.new(-fwd.Z, 0, fwd.X)
	local pos = anchorCf.Position + fwd * dist + Vector3.new(0, dy or 0, 0) + right * (side or 0)
	local cf = CFrame.lookAt(pos, Vector3.new(anchorCf.Position.X, pos.Y, anchorCf.Position.Z))
	if yawDeg and yawDeg ~= 0 then cf = cf * CFrame.Angles(0, math.rad(yawDeg), 0) end
	dr.CFrame = cf; dr.AssemblyLinearVelocity = Vector3.zero
end

local function clearQ()
	for k in pairs(pe.activeThreats) do pe.activeThreats[k] = nil end
	for k in pairs(pe.activeProjectiles) do pe.activeProjectiles[k] = nil end
	for k in pairs(pe.activeCounters) do pe.activeCounters[k] = nil end
end

local function waitReady(needType)
	local t0 = os.clock()
	while (os.clock() - t0) < 4.5 do
		local ds = ga.getDefenseState()
		if ds and ds.ok and not ds.blocking and not ds.dashing and not ds.swinging and not ga.ourBlockHeld then
			if needType == "dodge" and ds.canDodge then return true end
			if needType ~= "dodge" and ds.canParry then return true end
		end
		task.wait(0.05)
	end
	return false
end

local parrySparkFn = nil
pcall(function() parrySparkFn = require(ReplicatedStorage.Utilities.Visuals.Replicator.Combat.Parry) end)

local dA, hrpA, humA, animA = makeDummy("__V23DummyA", 5.5, 0, 0)
local dB, hrpB, humB, animB = makeDummy("__V23DummyB", 65, 0, 0)
local dBy, hrpBy, humBy, animBy = makeDummy("__V23Bystander", 65, 0, 0)

local report = {
	version = ctx.Version,
	placeVersion = game.PlaceVersion,
	part1_coreFixes = { passed = 0, failed = 0, details = {} },
	part2_all24Reverify = { passed = 0, failed = 0, failures = {}, details = {} },
}

local function recCore(name, pass, info)
	table.insert(report.part1_coreFixes.details, { name = name, pass = pass, info = info })
	if pass then report.part1_coreFixes.passed = report.part1_coreFixes.passed + 1
	else report.part1_coreFixes.failed = report.part1_coreFixes.failed + 1 end
end

local okAll, errAll = xpcall(function()
	for _ = 1, 5 do RunService.Heartbeat:Wait() end
	local ao = Instance.new("Animation")
	local ao2 = Instance.new("Animation")
	local ao3 = Instance.new("Animation")

	-- CORE 1: 2v1 + Distant Bystander Simultaneous AnimationTrack Collision Test (instUid!)
	do
		clearQ(); waitReady("parry")
		place(hrpBy, 58, 0, 0, 0) -- Distant bystander outside hitbox
		place(hrpA, 5.5, 0, -1.5, 0)
		place(hrpB, 5.5, 0, 1.5, 0)
		local srvParry = false
		local c = beh.BehaviorAdded:Connect(function(n) if n == "Parry" then srvParry = true end end)
		-- Bystander starts Katana:M1_1 FIRST (previously hogged key "Animation#1" and blocked DummyA & DummyB!)
		ao3.AnimationId = "rbxassetid://133980024879316"
		local trBy = animBy:LoadAnimation(ao3); trBy:Play(0, 1, 1)
		task.wait(0.04)
		ao.AnimationId = "rbxassetid://133980024879316"
		ao2.AnimationId = "rbxassetid://138402579012853"
		local trA = animA:LoadAnimation(ao); trA:Play(0, 1, 1)
		local trB = animB:LoadAnimation(ao2); trB:Play(0, 1, 1)
		task.wait(0.06)
		local animThreatCount = 0
		for _, th in pairs(pe.activeThreats) do
			if th.channel == "ANIM" then animThreatCount = animThreatCount + 1 end
		end
		task.wait(0.55)
		trBy:Stop(0); trBy:Destroy(); trA:Stop(0); trA:Destroy(); trB:Stop(0); trB:Destroy()
		c:Disconnect()
		place(hrpB, 65, 0, 0, 0); place(hrpBy, 65, 0, 0, 0)
		recCore("C1. instUid 2v1 + Bystander (3 simultaneous AnimationTracks, 0 collisions)", animThreatCount >= 3 and srvParry, {
			animThreatCount = animThreatCount, srvParry = srvParry,
		})
	end

	-- CORE 2: In-Flight M1 (0..50ms RTT blind spot) feintOwnSwing -> REAL Server Parry!
	do
		clearQ(); waitReady("parry"); place(hrpA, 5.5, 0, 0, 0)
		local srvParry, srvBlk = false, false
		local c = beh.BehaviorAdded:Connect(function(n) if n == "Parry" then srvParry = true elseif n == "Blocking" then srvBlk = true end end)
		-- Tap M1 right BEFORE enemy swings (tests lastM1FireAt prediction + Layer A pre-feint + Layer B 105ms confirm!)
		ga.tapAction("M1")
		task.wait(0.02)
		ao.AnimationId = "rbxassetid://133980024879316"
		local tr = animA:LoadAnimation(ao); tr:Play(0, 1, 1)
		task.wait(0.75); tr:Stop(0); tr:Destroy(); c:Disconnect()
		recCore("C2. In-flight M1 (lastM1FireAt + pre-feint) -> Real Server Parry", srvParry or srvBlk, { srvParry = srvParry, srvBlk = srvBlk })
	end

	-- CORE 3: Stay Below Exact (dy=+4.5, 0.45st behind, facingDeg=180) -> Real Server Parry!
	do
		clearQ(); waitReady("parry"); place(hrpA, 0.45, 4.5, 0, 180)
		local srvParry = false
		local c = beh.BehaviorAdded:Connect(function(n) if n == "Parry" then srvParry = true end end)
		ao.AnimationId = "rbxassetid://133980024879316"
		local tr = animA:LoadAnimation(ao); tr:Play(0, 1, 1)
		task.wait(0.70); tr:Stop(0); tr:Destroy(); c:Disconnect()
		recCore("C3. Stay Below exact (dy=+4.5, facingDeg=180) -> Real Server Parry", srvParry, { srvParry = srvParry })
	end

	-- CORE 4: Dual-Animator Beast Curse Rig (empty root Humanoid.Animator + nested Beast.AnimationController.Animator)
	do
		clearQ(); waitReady("parry")
		local m = Instance.new("Model"); m.Name = "__V23DualBeast"
		local p = Instance.new("Part"); p.Name = "HumanoidRootPart"; p.Anchored = true; p.CanCollide = false; p.Size = Vector3.new(2,2,2)
		local fwd = Vector3.new(anchorCf.LookVector.X, 0, anchorCf.LookVector.Z).Unit
		p.CFrame = CFrame.lookAt(anchorCf.Position + fwd * 6.0, anchorCf.Position); p.Parent = m
		local rH = Instance.new("Humanoid"); rH.Parent = m
		local rA = Instance.new("Animator"); rA.Parent = rH
		local b = Instance.new("Model"); b.Name = "Beast"; b.Parent = m
		local bAc = Instance.new("AnimationController"); bAc.Parent = b
		local bAn = Instance.new("Animator"); bAn.Parent = bAc
		m:SetAttribute("Faction", "Curse"); m:SetAttribute("Curse", true)
		m.Parent = ef
		task.wait(0.12)
		local srvParry = false
		local c = beh.BehaviorAdded:Connect(function(n) if n == "Parry" then srvParry = true end end)
		ao.AnimationId = "rbxassetid://135198146086115" -- Curse_FlyHead:Bite
		local tr = bAn:LoadAnimation(ao); tr:Play(0, 1, 1)
		task.wait(0.75); tr:Stop(0); tr:Destroy(); c:Disconnect(); m:Destroy()
		recCore("C4. Dual-Animator Beast Rig (Curse_FlyHead:Bite) -> Real Server Parry", srvParry, { srvParry = srvParry })
	end

	-- CORE 5: Chasing 4-Hit M1 Chain (Parry -> Dodge -> canBlock Guard -> canBlock Guard)
	do
		clearQ(); waitReady("parry"); waitReady("dodge")
		local seq0 = pe.Telemetry.seq
		local srvEvs = {}
		local c = beh.BehaviorAdded:Connect(function(n) if n == "Parry" or n == "Blocking" or n == "Dashing" then table.insert(srvEvs, n) end end)
		for _, id in ipairs({ "133980024879316", "138402579012853", "106699847175089", "114885965628069" }) do
			place(hrpA, 5.5, 0, 0, 0)
			ao.AnimationId = "rbxassetid://" .. id
			local tr = animA:LoadAnimation(ao); tr:Play(0, 1, 1)
			task.wait(0.52); tr:Stop(0); tr:Destroy()
		end
		task.wait(0.20); c:Disconnect()
		local defCnt = 0
		for _, e in ipairs(pe.Telemetry.logs) do
			if (e.seq or 0) > seq0 and e.att == dA.Name and (e.ev == "DEF_BLK" or e.ev == "DEF_DDG") then defCnt = defCnt + 1 end
		end
		recCore("C5. Chasing 4-Hit M1 Chain (Parry+Dodge+canBlock Guard)", defCnt >= 4, { defCnt = defCnt, srvEvs = srvEvs })
	end

	-- CORE 6: World/Trees Throw & Fling Live Real-Server Parry!
	do
		clearQ(); waitReady("parry"); place(hrpA, 32, 0, 0, 0)
		local mod = ReplicatedStorage.Utilities.Visuals.Replicator.World.Trees
		local dir = (hrp.Position - hrpA.Position).Unit
		local srvParry = false
		local c = beh.BehaviorAdded:Connect(function(n) if n == "Parry" then srvParry = true end end)
		pe.handleVisualPacket({ Visual = mod, Props = { Character = dA, Index = "Throw", From = hrpA.Position, Dir = dir, Speed = 120, Gravity = 55, Id = "wt_v23" } })
		task.wait(0.55); c:Disconnect()
		recCore("C6. World/Trees Throw -> Real Server Parry", srvParry, { srvParry = srvParry })
	end

	-- PART 2: RE-VERIFY ALL 24 PREVIOUSLY FAILED ANIMATIONS WITH CONTINUOUS tr.TimePosition TRACKING!
	local reverifyIds = {
		"85179806198173",  -- Axe:Critical
		"93580845880082",  -- Bow:Shot
		"86563523273790",  -- Rika:Crush
		"105010360915094", -- Curse_Mantis:Slash
		"106690391433275", -- Strength:HookShot
		"80158729694011",  -- Curse_Serpent:Whip
		"79639527463299",  -- Curse_Spider:Web
		"132525400882417", -- DualPistols:M1_3
		"131264225104702", -- Feral:M1_2
		"79149957583697",  -- Feral:M1_4
		"84480899035485",  -- Fist:M1_4
		"113098899713813", -- Glock:M1_4
		"81261803191208",  -- Katana/Fist/Feral:Aerial
		"123960549713219", -- Katana:Critical_Iai
		"133980024879316", -- Katana:M1_1
		"130756703515500", -- Limitless:ReversalRed_PointBlank
		"121211124182369", -- MahoragaBoss:MahoHeavy
		"98255353956174",  -- Strength:DropKick_Start
		"121027865171941", -- Tanto:Aerial
		"111715596474174", -- Tanto:ShadeStep
		"71690179335431",  -- TenShadows_GreatSerpent:Strike
		"124266843606231", -- TenShadows_Mahoraga:Combo
		"99880351401811",  -- TenShadows_Mahoraga:Punch
		"71947828970155",  -- TenShadows_MaxElephant:Stomp
	}
	local pre = {}
	for _, id in ipairs(reverifyIds) do local a = Instance.new("Animation"); a.AnimationId = "rbxassetid://" .. id; pre[#pre+1] = a end
	pcall(function() ContentProvider:PreloadAsync(pre) end)
	for _, a in ipairs(pre) do a:Destroy() end

	for i, id in ipairs(reverifyIds) do
		local sp = ac.ATTACKS[id]
		local expDodge = (sp.unparryable == true or sp.isGrab == true or sp.resp == "dodge")
		local expect = expDodge and "dodge" or "parry"
		ENV.__FluffyV23Progress = { state = "reverify24", idx = i, total = #reverifyIds, cur = sp.src }
		clearQ(); waitReady(expect)
		local dist = sp.deferProjectile and math.clamp((sp.reach or 8) * 0.55, 4.5, 8.0) or math.clamp((sp.reach or 8) * 0.65, 4.5, 13.5)
		place(hrpA, dist, sp.aerialDive and 3.0 or 0, 0, 0)
		task.wait(0.04)

		local pingSec = ctx.getPingMs() / 1000
		local oneWay = pingSec * 0.5
		local srvParryOn, srvParryLife, srvDashOn = nil, 0.25, nil
		local c = beh.BehaviorAdded:Connect(function(n, d)
			local tn = os.clock()
			if n == "Parry" and not srvParryOn then
				srvParryOn = tn
				if type(d) == "table" and tonumber(d.LifeTime) then srvParryLife = tonumber(d.LifeTime) end
			elseif (n == "Dashing" or n == "PerfectDodge") and not srvDashOn then
				srvDashOn = tn
			end
		end)
		local seq0 = pe.Telemetry.seq
		local hitSec = tonumber(sp.hitAt) or 0.35
		ao.AnimationId = "rbxassetid://" .. id
		local tr = animA:LoadAnimation(ao)
		local tPlay = os.clock()
		local tImpact = tPlay + hitSec
		tr:Play(0, 1, 1)
		local waitUntil = math.min(math.max(tImpact + 0.30, tPlay + 0.52), tPlay + 2.60)
		while os.clock() < waitUntil do
			RunService.Heartbeat:Wait()
			if tr.IsPlaying and tr.Length > 0 and tr.TimePosition > 0.001 and tr.TimePosition < hitSec then
				tImpact = os.clock() + (hitSec - tr.TimePosition)
				waitUntil = math.min(math.max(tImpact + 0.30, os.clock() + 0.25), tPlay + 2.80)
			end
		end
		tr:Stop(0); tr:Destroy(); c:Disconnect()
		if ga.ourBlockHeld then ga.releaseBlock("next") end

		local firstDef = nil
		for _, e in ipairs(pe.Telemetry.logs) do
			if (e.seq or 0) > seq0 and e.att == dA.Name and (e.ev == "DEF_BLK" or e.ev == "DEF_DDG") then firstDef = e; break end
		end
		local pass, verdict, leadMs = false, "FAIL_NO_TRIGGER", nil
		if firstDef then
			if expect == "dodge" then
				if srvDashOn then
					leadMs = math.floor((tImpact - (srvDashOn - oneWay)) * 1000 + 0.5)
					if leadMs >= -35 and leadMs <= 430 then pass = true; verdict = (leadMs <= 155) and "PASS_PERFECT_DODGE" or "PASS_DODGE"
					else verdict = "FAIL_DODGE_TIMING" end
				else verdict = "FAIL_SERVER_DROPPED_DODGE" end
			else
				if srvParryOn then
					leadMs = math.floor((tImpact - (srvParryOn - oneWay)) * 1000 + 0.5)
					local maxMs = math.floor(srvParryLife * 1000 + 30)
					if leadMs >= -35 and leadMs <= maxMs then
						pass = true; verdict = (leadMs <= 105) and "PASS_PERFECT_PARRY" or "PASS_NORMAL_PARRY"
						if parrySparkFn then task.spawn(pcall, parrySparkFn, { Character = ch, Enemy = dA }) end
					elseif hitSec < math.max(pingSec * 0.85, 0.095) and (firstDef.clk - tPlay) <= 0.065 then
						pass = true; verdict = "PASS_SUBPING_PARRY"
					else
						verdict = (leadMs > maxMs) and "FAIL_TOO_EARLY" or "FAIL_TOO_LATE"
					end
				else verdict = "FAIL_SERVER_DROPPED_PARRY" end
			end
		end
		local rec = { src = sp.src, expect = expect, pass = pass, verdict = verdict, srvLeadMs = leadMs, clientEtaMs = firstDef and firstDef.etaMs }
		table.insert(report.part2_all24Reverify.details, rec)
		if pass then report.part2_all24Reverify.passed = report.part2_all24Reverify.passed + 1
		else
			report.part2_all24Reverify.failed = report.part2_all24Reverify.failed + 1
			table.insert(report.part2_all24Reverify.failures, rec)
		end
	end

	ao:Destroy(); ao2:Destroy(); ao3:Destroy()
end, debug.traceback)

clearQ()
if ga.ourBlockHeld then ga.releaseBlock("v23_done") end
for _, x in ipairs({ dA, dB, dBy }) do pcall(function() if x and x.Parent then x:Destroy() end end) end
hrp.CFrame = anchorCf
if not okAll then report.fatalError = tostring(errAll) end
ENV.__FluffyV23Progress = { state = "done" }
ENV.__FluffyV23Report = report
return report
