-- ============================================================================
-- FLUFFY CALAMITY — ZERO-BIAS LIVE IN-GAME AUTO-PARRY STRESS & EDGE-CASE SUITE
-- Tests EVERY weapon family, boss, special skill (with EXACT real server props
-- from PlaceVersion 1308 — zero crutch fields!), and 12 brutal combat edge
-- cases directly inside live CALAMITY via real ParryEngine Heartbeat + inputs.
-- Writes full unbiased report to getgenv().__FluffyEdgeStressReport.
-- ============================================================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ENV = (type(getgenv) == "function" and getgenv()) or _G
ENV.__FluffyEdgeStressReport = nil
local ctx = ENV.__FluffyCalamityCtx
if type(ctx) ~= "table" or not ctx.ParryEngine then
	error("Fluffy Calamity not loaded!")
end

local ParryEngine = ctx.ParryEngine
local AnimCatalog = ctx.AnimCatalog
local ReplicatorCatalog = ctx.ReplicatorCatalog
local HitboxMath = ctx.HitboxMath
local GameAdapter = ctx.GameAdapter
local S = ctx.S
local Toggles = ctx.Toggles

local LocalPlayer = Players.LocalPlayer
local myChar = LocalPlayer.Character
local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
if not myChar or not myHrp then error("Character not ready") end

local prevState = {
	parryEnabled = S.parry.enabled,
	farmEnabled  = S.farm.enabled,
	parryMode    = S.parry.mode,
	parryChance  = S.parry.parryChance,
	showHitboxes = S.parry.showHitboxes,
	threatHud    = S.parry.threatHud,
}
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
S.parry.showHitboxes = true
S.parry.threatHud = true
S.parry.enabled = true
setToggle("ParryEnabled", true)

local entitiesFolder = (Workspace:FindFirstChild("World") and Workspace.World:FindFirstChild("Entities")) or Workspace
for _, ch in ipairs(entitiesFolder:GetChildren()) do
	if ch.Name == "__StressDummyA" or ch.Name == "__StressDummyB" then
		pcall(function() ch:Destroy() end)
	end
end

-- Map real live Replicator ModuleScripts
local replRoot = ReplicatedStorage.Utilities.Visuals.Replicator
local keyToMod = {}
for _, inst in ipairs(replRoot:GetDescendants()) do
	if inst:IsA("ModuleScript") then
		local k = ReplicatorCatalog.keyOf(inst)
		if k then keyToMod[k] = inst end
	end
end

local function spawnDummy(name, distAhead, dyOff, sideOff)
	local wasArch = myChar.Archivable
	myChar.Archivable = true
	local clone = myChar:Clone()
	myChar.Archivable = wasArch
	local d = clone
	for _, desc in ipairs(d:GetDescendants()) do
		if desc:IsA("Script") or desc:IsA("LocalScript") or desc:IsA("ModuleScript") or desc:IsA("Sound") or desc:IsA("ForceField") then
			pcall(function() desc:Destroy() end)
		elseif desc:IsA("BasePart") then
			desc.CanCollide = false
			desc.Anchored = (desc.Name == "HumanoidRootPart")
		end
	end
	d.Name = name
	for k in pairs(d:GetAttributes()) do pcall(function() d:SetAttribute(k, nil) end) end
	d:SetAttribute("Faction", "Curse")
	d:SetAttribute("Curse", true)
	d:SetAttribute("HasWeapon", true)
	d:SetAttribute("Weapon", "Katana")
	local hum = d:FindFirstChildOfClass("Humanoid")
	hum.MaxHealth = 500; hum.Health = 500
	local anim = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	local hrp = d:FindFirstChild("HumanoidRootPart")
	hrp.Anchored = true
	local fwd = Vector3.new(myHrp.CFrame.LookVector.X, 0, myHrp.CFrame.LookVector.Z)
	fwd = (fwd.Magnitude > 0.05) and fwd.Unit or Vector3.new(0, 0, -1)
	local right = Vector3.new(-fwd.Z, 0, fwd.X)
	local pos = myHrp.Position + fwd * (distAhead or 6) + Vector3.new(0, dyOff or 0, 0) + right * (sideOff or 0)
	hrp.CFrame = CFrame.lookAt(pos, myHrp.Position)
	d.Parent = entitiesFolder
	return d, hrp, hum, anim
end

local function placeDummy(hrp, distAhead, dyOff, sideOff, yawDegOffset)
	local fwd = Vector3.new(myHrp.CFrame.LookVector.X, 0, myHrp.CFrame.LookVector.Z)
	fwd = (fwd.Magnitude > 0.05) and fwd.Unit or Vector3.new(0, 0, -1)
	local right = Vector3.new(-fwd.Z, 0, fwd.X)
	local pos = myHrp.Position + fwd * (distAhead or 6) + Vector3.new(0, dyOff or 0, 0) + right * (sideOff or 0)
	local baseCf = CFrame.lookAt(pos, Vector3.new(myHrp.Position.X, pos.Y, myHrp.Position.Z))
	if yawDegOffset and yawDegOffset ~= 0 then
		baseCf = baseCf * CFrame.Angles(0, math.rad(yawDegOffset), 0)
	end
	hrp.CFrame = baseCf
	hrp.AssemblyLinearVelocity = Vector3.zero
end

local function clearQueues()
	for k in pairs(ParryEngine.activeThreats) do ParryEngine.activeThreats[k] = nil end
	for k in pairs(ParryEngine.activeProjectiles) do ParryEngine.activeProjectiles[k] = nil end
	for k in pairs(ParryEngine.activeCounters) do ParryEngine.activeCounters[k] = nil end
end

local function waitDefenseReady(maxSec)
	local t0 = os.clock()
	while (os.clock() - t0) < (maxSec or 2.8) do
		local ds = GameAdapter.getDefenseState()
		if ds and ds.ok and ds.canParry and ds.canDodge and not ds.blocking and not ds.rolling and not GameAdapter.ourBlockHeld then
			return true
		end
		task.wait(0.05)
	end
	return false
end

local function logsSince(seq0)
	local out = {}
	for _, e in ipairs(ParryEngine.Telemetry.logs) do
		if (e.seq or 0) > seq0 then out[#out + 1] = e end
	end
	return out
end

local function countActive()
	local t, p = 0, 0
	for _ in pairs(ParryEngine.activeThreats) do t = t + 1 end
	for _ in pairs(ParryEngine.activeProjectiles) do p = p + 1 end
	return t, p
end

local dummyA, hrpA, humA, animA = spawnDummy("__StressDummyA", 6, 0, 0)
local dummyB, hrpB, humB, animB = spawnDummy("__StressDummyB", 70, 0, 0)

local report = {
	version = ctx.Version,
	placeVersion = game.PlaceVersion,
	partA_exact_server_packets = { passed = 0, failed = 0, failures = {}, results = {} },
	partB_all_weapons_mobs_bosses = { passed = 0, failed = 0, failures = {}, results = {} },
	partC_brutal_edge_cases = { passed = 0, failed = 0, failures = {}, results = {} },
}

local okAll, errAll = xpcall(function()
	for _ = 1, 5 do RunService.Heartbeat:Wait() end
	local animObj = Instance.new("Animation")
	local animObjB = Instance.new("Animation")

	-- ========================================================================
	-- PART A: ZERO-BIAS EXACT SERVER PACKET SCHEMAS (ALL 26 SPECIAL/BOSS/SKILL
	-- PACKETS USING ONLY REAL SERVER FIELDS — ZERO GENERIC CRUTCH PROPS!)
	-- ========================================================================
	placeDummy(hrpA, 22, 0, 0)
	local function dirA()
		local v = myHrp.Position - hrpA.Position
		return (v.Magnitude > 0.1) and v.Unit or Vector3.new(0, 0, -1)
	end

	local exactPacketCases = {
		-- Bosses / Special CTs / Projectiles with ONLY exact server fields
		{ name = "FireBlast [2] Launch", key = "Abilities/Disaster-Flames/FireBlast", props = function() return { Character = dummyA, Index = 2, Origin = hrpA.Position, Position = myHrp.Position, Id = "fb1" } end, expect = "proj" },
		{ name = "VolcanicHail [3] Bombs", key = "Abilities/Disaster-Flames/VolcanicHail", props = function() return { Character = dummyA, Index = 3, Bombs = { { To = myHrp.Position, T = 0.85, B = 5.0 } }, Id = "vh1" } end, expect = "threat" },
		{ name = "Plants Roots", key = "Abilities/Disaster-Plants/Plants", props = function() return { Character = dummyA, Index = "Roots", Points = { myHrp.Position }, Tell = 0.40, Id = "pl1" } end, expect = "threat" },
		{ name = "Plants Buds", key = "Abilities/Disaster-Plants/Plants", props = function() return { Character = dummyA, Index = "Buds", From = hrpA.Position, Dirs = { b1 = dirA() }, Speed = 90, Range = 70 } end, expect = "proj" },
		{ name = "ChainsOfHeaven Throw", key = "Abilities/InvertedSpear/ChainsOfHeaven", props = function() return { Character = dummyA, Index = "Throw", From = hrpA.Position, Way = dirA(), Speed = 210, Id = "ch1" } end, expect = "proj" },
		{ name = "HollowPurple [2] Launch", key = "Abilities/Limitless/HollowPurple", props = function() return { Character = dummyA, Index = 2, Origin = hrpA.Position, Position = myHrp.Position, Radius = 11, Id = "hp1" } end, expect = "proj" },
		{ name = "Infinity [1] Wide Push", key = "Abilities/Limitless/Infinity", props = function() return { Character = dummyA, Index = 1, At = myHrp.Position, Wide = true } end, expect = "threat" },
		{ name = "ReversalRed [2] Orb", key = "Abilities/Limitless/ReversalRed", props = function() return { Character = dummyA, Index = 2, Origin = hrpA.Position, Direction = dirA(), Range = 120, Id = "rr1" } end, expect = "proj" },
		{ name = "ReversalRed [2] Blast Line", key = "Abilities/Limitless/ReversalRed", props = function() return { Character = dummyA, Index = 2, Blast = true, Origin = hrpA.Position, Direction = dirA(), Range = 60, Id = "rr2" } end, expect = "threat" },
		{ name = "Dismantle [2] 900st/s", key = "Abilities/Shrine/Dismantle", props = function() return { Character = dummyA, Index = 2, Origin = hrpA.Position, Direction = dirA(), Length = 95, Id = "dm1" } end, expect = "proj" },
		{ name = "Fuga [2] Arrow Launch", key = "Abilities/Shrine/Fuga", props = function() return { Character = dummyA, Index = 2, Origin = hrpA.Position, Way = dirA(), Speed = 170, Id = "fg1" } end, expect = "proj" },
		{ name = "Fuga [9] Fall Rain", key = "Abilities/Shrine/Fuga", props = function() return { Character = dummyA, Index = 9, Stage = "fall", Fall = 0.45, Spots = { { At = myHrp.Position, Delay = 0.05 } } } end, expect = "threat" },
		{ name = "Rika [2] Roar", key = "Abilities/Rika/Rika", props = function() return { Character = dummyA, Index = 2, At = myHrp.Position } end, expect = "threat" },
		{ name = "Rika [10] Grab", key = "Abilities/Rika/Rika", props = function() return { Character = dummyA, Index = 10, At = myHrp.Position } end, expect = "threat" },
		{ name = "Rika [25] Megaphone Hand", key = "Abilities/Rika/Rika", props = function() return { Character = dummyA, Index = 25, Phase = "Hand", Direction = dirA(), Time = 0.55 } end, expect = "threat" },
		{ name = "CED SplitBarrage (Ways)", key = "Abilities/Cursed-Energy-Discharge/Discharge", props = function() return { Character = dummyA, Index = "SplitBarrage", Origin = hrpA.Position, Ways = { dirA() }, Speed = 160, Range = 90, Gap = 0.05, Id = "ced1" } end, expect = "proj" },
		{ name = "CED SplitRain (Curves)", key = "Abilities/Cursed-Energy-Discharge/Discharge", props = function() return { Character = dummyA, Index = "SplitRain", Curves = { hrpA.Position, hrpA.Position + Vector3.new(0, 20, 0), myHrp.Position }, Gap = 0.06, Radius = 8 } end, expect = "threat" },
		{ name = "CED Cluster (Spots)", key = "Abilities/Cursed-Energy-Discharge/Discharge", props = function() return { Character = dummyA, Index = "Cluster", Spots = { myHrp.Position }, Delays = { 0.20 }, Radius = 5 } end, expect = "threat" },
		{ name = "Angel Judgement Loose", key = "Abilities/Technique-Extinguishment/Angel/Judgement", props = function() return { Character = dummyA, Index = "Loose", From = hrpA.Position, Dir = dirA(), Speed = 150, Id = "jg1" } end, expect = "proj" },
		{ name = "TenShadows Flood Fire", key = "Abilities/Ten-Shadows/Flood", props = function() return { Character = dummyA, Index = "Fire", From = hrpA.Position, Dir = dirA(), Speed = 380, Id = "fl1" } end, expect = "proj" },
		{ name = "Strength StoneThrow", key = "Abilities/Strength/StoneThrow", props = function() return { Character = dummyA, Index = "Throw", Origin = hrpA.Position, Direction = dirA(), Speed = 140, Gravity = 40, Id = "st1" } end, expect = "proj" },
		{ name = "Strength Uproot Throw", key = "Abilities/Strength/Uproot", props = function() return { Character = dummyA, Index = "Throw", Origin = hrpA.Position, Direction = dirA(), Speed = 125, Gravity = 45, Id = "up1" } end, expect = "proj" },
		{ name = "TreeSkills Meteor Throw", key = "Abilities/TreeSkills", props = function() return { Character = dummyA, Kind = "Meteor", Index = "Throw", At = myHrp.Position, Time = 1.2 } end, expect = "threat" },
		{ name = "TreeSkills Insects Loose", key = "Abilities/TreeSkills", props = function() return { Character = dummyA, Kind = "Insects", Index = "Loose", From = hrpA.Position, Direction = dirA(), Id = "ins1" } end, expect = "proj" },
		{ name = "TreeSkills Uzumaki Loose", key = "Abilities/TreeSkills", props = function() return { Character = dummyA, Kind = "Uzumaki", Index = "Loose", From = hrpA.Position, Direction = dirA(), Id = "uzu1" } end, expect = "proj" },
		{ name = "TreeSkills Leap Pull", key = "Abilities/TreeSkills", props = function() return { Character = dummyA, Kind = "Leap", Index = "Pull", To = myHrp.Position, Time = 0.7 } end, expect = "threat" },
		{ name = "Bow Arrow Loose", key = "Weapons/Bow/Arrow", props = function() return { Character = dummyA, Index = "Loose", From = hrpA.Position, Dir = dirA(), Gravity = 14, Id = "bw1" } end, expect = "proj" },
		{ name = "ThrownTool Out", key = "Weapons/ThrownTool", props = function() return { Character = dummyA, Index = "Out", From = hrpA.Position, To = myHrp.Position, Speed = 150, Id = "tt1" } end, expect = "proj" },
		{ name = "World/Trees Throw", key = "World/Trees", props = function() return { Character = dummyA, Index = "Throw", From = hrpA.Position, Dir = dirA(), Speed = 120, Gravity = 55, Id = "wt1" } end, expect = "proj" },
		{ name = "World/Trees Fling", key = "World/Trees", props = function() return { Character = dummyA, Index = "Fling", From = hrpA.Position, Dir = dirA(), Speed = 120, Gravity = 62, Id = "wt2" } end, expect = "proj" },
		{ name = "Kamutoke Heavy", key = "Weapons/Kamutoke/Heavy", props = function() return { Character = dummyA, Index = "Start", At = myHrp.Position } end, expect = "any" },
		{ name = "Kamutoke Rain", key = "Weapons/Kamutoke/Rain", props = function() return { Character = dummyA, Index = "Start", At = myHrp.Position } end, expect = "any" },
		{ name = "BloodManipulation Supernova", key = "Abilities/Blood-Manipulation/Supernova", props = function() return { Character = dummyA, Index = "Burst", At = myHrp.Position, Reach = 40, Inward = true } end, expect = "threat" },
		{ name = "BloodPack Throw -> Clench", key = "Abilities/Blood-Manipulation/BloodPack", props = function() return { Character = dummyA, Index = "Throw", Origin = hrpA.Position, Target = myHrp.Position, Time = 0.4, Id = "bp1" } end, expect = "proj" },
	}

	S.parry.enabled = false
	setToggle("ParryEnabled", false)
	for _, tc in ipairs(exactPacketCases) do
		clearQueues()
		local mod = keyToMod[tc.key]
		if not mod then
			report.partA_exact_server_packets.failed = report.partA_exact_server_packets.failed + 1
			table.insert(report.partA_exact_server_packets.failures, { name = tc.name, reason = "missing_mod:" .. tc.key })
		else
			local okP, errP = pcall(ParryEngine.handleVisualPacket, { Visual = mod, Props = tc.props() })
			local nt, np = countActive()
			local pass = false
			if okP then
				if tc.expect == "proj" then pass = (np > 0)
				elseif tc.expect == "threat" then pass = (nt > 0)
				else pass = (nt + np > 0) end
			end
			if pass then
				report.partA_exact_server_packets.passed = report.partA_exact_server_packets.passed + 1
			else
				report.partA_exact_server_packets.failed = report.partA_exact_server_packets.failed + 1
				table.insert(report.partA_exact_server_packets.failures, {
					name = tc.name, key = tc.key, expect = tc.expect, gotThreats = nt, gotProj = np, err = (not okP) and tostring(errP) or nil,
				})
			end
		end
	end

	-- ========================================================================
	-- PART B: LIVE REAL CHARACTER E2E ACROSS EVERY WEAPON, MOB & BOSS FAMILY
	-- ========================================================================
	clearQueues()
	ParryEngine.resetTelemetry()
	S.parry.enabled = true
	setToggle("ParryEnabled", true)
	for _ = 1, 4 do RunService.Heartbeat:Wait() end

	-- Find real IDs from AnimCatalog by exact src prefix
	local function findAnimBySrc(pattern)
		for id, sp in pairs(AnimCatalog.ATTACKS) do
			if tostring(sp.src or ""):find(pattern, 1, true) then
				return id, sp
			end
		end
		return nil, nil
	end

	local familySpecs = {
		{ label = "Weapon: Katana M1", pat = "Katana:M1_1", dist = 5.5, expect = "DEF_BLK" },
		{ label = "Weapon: Tanto M1", pat = "Tanto:M1_1", dist = 5.0, expect = "DEF_BLK" },
		{ label = "Weapon: Fist M1", pat = "Fist:M1_1", dist = 5.0, expect = "DEF_BLK" },
		{ label = "Weapon: PlayfulCloud M1", pat = "PlayfulCloud:M1_1", dist = 6.0, expect = "DEF_BLK" },
		{ label = "Weapon: Rapier M1", pat = "Rapier:M1_1", dist = 6.0, expect = "DEF_BLK" },
		{ label = "Weapon: ThousandMiles M1", pat = "ThousandMiles:M1_1", dist = 6.0, expect = "DEF_BLK" },
		{ label = "Weapon: DualPistols M1", pat = "DualPistols:M1_1", dist = 12.0, expect = "DEF_BLK" },
		{ label = "Weapon: Glock M1", pat = "Glock:M1_1", dist = 12.0, expect = "DEF_BLK" },
		{ label = "Boss: Mahoraga Pummel", pat = "MahoragaBoss:MahoPummel1", dist = 7.0, expect = "DEF_BLK" },
		{ label = "Boss: TenShadows Mahoraga Slash", pat = "TenShadows_Mahoraga:Slash", dist = 7.0, expect = "DEF_BLK" },
		{ label = "Curse Mob: Spider Pounce", pat = "Curse_Spider:Pounce", dist = 6.5, expect = "DEF_BLK" },
		{ label = "Curse Mob: Mantis Slash", pat = "Curse_Mantis:Slash", dist = 6.0, expect = "DEF_BLK" },
		{ label = "Shikigami: GreatSerpent Strike", pat = "TenShadows_GreatSerpent:Strike", dist = 6.5, expect = "DEF_ANY" },
		{ label = "Skill: DisasterFlames HeatedBurst", pat = "DisasterFlames:HeatedBurst", dist = 6.5, expect = "DEF_BLK" },
		{ label = "Skill: Limitless LapseBlue Cast", pat = "Limitless:LapseBlue_Cast", dist = 7.0, expect = "DEF_BLK" },
		{ label = "Skill: General Rush", pat = "General:Rush", dist = 6.5, expect = "DEF_BLK" },
	}

	for _, fam in ipairs(familySpecs) do
		local id, sp = findAnimBySrc(fam.pat)
		if not id then
			report.partB_all_weapons_mobs_bosses.failed = report.partB_all_weapons_mobs_bosses.failed + 1
			table.insert(report.partB_all_weapons_mobs_bosses.failures, { label = fam.label, reason = "anim_not_found:" .. fam.pat })
		else
			clearQueues()
			waitDefenseReady(2.6)
			task.wait(0.10)
			placeDummy(hrpA, fam.dist, 0, 0, 0)
			local seq0 = ParryEngine.Telemetry.seq
			animObj.AnimationId = "rbxassetid://" .. tostring(id)
			local okL, tr = pcall(function() return animA:LoadAnimation(animObj) end)
			local tStart = os.clock()
			if okL and tr then pcall(function() tr:Play(0, 1, 1) end) end
			local waitSec = math.clamp((tonumber(sp.hitAt) or 0.4) + 0.35, 0.60, 1.50)
			task.wait(waitSec)
			if tr then pcall(function() tr:Stop(0); tr:Destroy() end) end
			local evs = logsSince(seq0)
			local hasBlk, hasDdg, first = false, false, nil
			for _, e in ipairs(evs) do
				if e.ev == "DEF_BLK" then hasBlk = true; first = first or e end
				if e.ev == "DEF_DDG" then hasDdg = true; first = first or e end
			end
			local pass = (fam.expect == "DEF_BLK" and hasBlk) or (fam.expect == "DEF_DDG" and hasDdg) or (fam.expect == "DEF_ANY" and (hasBlk or hasDdg))
			local rec = {
				label = fam.label, src = sp.src, pass = pass,
				ev = first and first.ev or "NONE",
				etaMs = first and first.etaMs or nil,
				winMs = first and first.windowMs or nil,
				realTriggerAtMs = first and math.floor((first.clk - tStart) * 1000) or nil,
				specHitAtMs = math.floor((tonumber(sp.hitAt) or 0) * 1000),
			}
			table.insert(report.partB_all_weapons_mobs_bosses.results, rec)
			if pass then
				report.partB_all_weapons_mobs_bosses.passed = report.partB_all_weapons_mobs_bosses.passed + 1
			else
				report.partB_all_weapons_mobs_bosses.failed = report.partB_all_weapons_mobs_bosses.failed + 1
				table.insert(report.partB_all_weapons_mobs_bosses.failures, rec)
			end
		end
	end

	-- ========================================================================
	-- PART C: 12 BRUTAL REAL-COMBAT EDGE CASES (ZERO MERCY!)
	-- ========================================================================
	local function recordEdge(name, pass, detail)
		local r = { name = name, pass = pass, detail = detail }
		table.insert(report.partC_brutal_edge_cases.results, r)
		if pass then
			report.partC_brutal_edge_cases.passed = report.partC_brutal_edge_cases.passed + 1
		else
			report.partC_brutal_edge_cases.failed = report.partC_brutal_edge_cases.failed + 1
			table.insert(report.partC_brutal_edge_cases.failures, r)
		end
	end

	-- E1: Stay Below vertical offset (enemy +4.5 studs above us -> Bug #4 repro!)
	do
		clearQueues(); waitDefenseReady(2.6); task.wait(0.10)
		placeDummy(hrpA, 0.8, 4.5, 0, 0) -- Enemy 4.5st directly above us (exact Stay Below!)
		local seq0 = ParryEngine.Telemetry.seq
		animObj.AnimationId = "rbxassetid://133980024879316" -- Katana:M1_1
		local tr = animA:LoadAnimation(animObj); tr:Play(0, 1, 1)
		task.wait(0.75); tr:Stop(0); tr:Destroy()
		local evs = logsSince(seq0)
		local got = nil
		for _, e in ipairs(evs) do if e.ev == "DEF_BLK" or e.ev == "DEF_DDG" then got = e; break end end
		recordEdge("E1. Stay Below dy=+4.5st (Katana:M1_1 overhead — Bug #4 check)", got ~= nil, {
			ev = got and got.ev or "NONE", etaMs = got and got.etaMs or nil, skipCount = #evs,
		})
	end

	-- E2: Flanking / angled enemy (facingDeg = 85° side-swing)
	do
		clearQueues(); waitDefenseReady(2.6); task.wait(0.10)
		placeDummy(hrpA, 5.0, 0, 0, 85) -- Rotated 85 deg off-axis
		local seq0 = ParryEngine.Telemetry.seq
		animObj.AnimationId = "rbxassetid://133980024879316"
		local tr = animA:LoadAnimation(animObj); tr:Play(0, 1, 1)
		task.wait(0.75); tr:Stop(0); tr:Destroy()
		local evs = logsSince(seq0)
		local got = nil
		for _, e in ipairs(evs) do if e.ev == "DEF_BLK" or e.ev == "DEF_DDG" then got = e; break end end
		recordEdge("E2. Angled enemy facingDeg=85deg @ 5st", got ~= nil, {
			ev = got and got.ev or "NONE", facingDeg = got and got.facingDeg or nil,
		})
	end

	-- E3: High-Speed 2.2x GreatSerpent:Emerge (79138643787628, speed=2.2x)
	do
		clearQueues(); waitDefenseReady(2.6); task.wait(0.10)
		placeDummy(hrpA, 5.5, 0, 0, 0)
		local seq0 = ParryEngine.Telemetry.seq
		animObj.AnimationId = "rbxassetid://79138643787628"
		local tr = animA:LoadAnimation(animObj); tr:Play(0, 1, 2.2)
		task.wait(0.70); tr:Stop(0); tr:Destroy()
		local evs = logsSince(seq0)
		local got = nil
		for _, e in ipairs(evs) do if e.ev == "DEF_BLK" or e.ev == "DEF_DDG" then got = e; break end end
		recordEdge("E3. Fast 2.2x GreatSerpent:Emerge (speed-scaled timing)", got ~= nil, {
			ev = got and got.ev or "NONE", etaMs = got and got.etaMs or nil, winMs = got and got.windowMs or nil,
		})
	end

	-- E4: Ultra-Fast 6.0x Combat:AirKick (90620047760829, speed=6.0x!)
	do
		clearQueues(); waitDefenseReady(2.6); task.wait(0.10)
		placeDummy(hrpA, 7.0, 0, 0, 0)
		local seq0 = ParryEngine.Telemetry.seq
		animObj.AnimationId = "rbxassetid://90620047760829"
		local tr = animA:LoadAnimation(animObj); tr:Play(0, 1, 6.0)
		task.wait(0.65); tr:Stop(0); tr:Destroy()
		local evs = logsSince(seq0)
		local got = nil
		for _, e in ipairs(evs) do if e.ev == "DEF_BLK" or e.ev == "DEF_DDG" then got = e; break end end
		recordEdge("E4. Ultra-Fast 6.0x Combat:AirKick", got ~= nil, {
			ev = got and got.ev or "NONE", etaMs = got and got.etaMs or nil,
		})
	end

	-- E5: Multi-Hit Rapid Combo (Katana:RendingMoon — verify multi-hit coverage!)
	do
		clearQueues(); waitDefenseReady(2.6); task.wait(0.10)
		placeDummy(hrpA, 6.0, 0, 0, 0)
		local rmId, rmSp = findAnimBySrc("Katana:RendingMoon")
		local seq0 = ParryEngine.Telemetry.seq
		local tr = nil
		if rmId then
			animObj.AnimationId = "rbxassetid://" .. tostring(rmId)
			tr = animA:LoadAnimation(animObj); tr:Play(0, 1, 1)
		end
		task.wait(1.35)
		if tr then tr:Stop(0); tr:Destroy() end
		local evs = logsSince(seq0)
		local defs = {}
		for _, e in ipairs(evs) do
			if e.ev == "DEF_BLK" or e.ev == "DEF_DDG" then
				table.insert(defs, { ev = e.ev, hitIdx = e.hitIndex, note = e.note, etaMs = e.etaMs })
			end
		end
		local expectedHits = (rmSp and type(rmSp.hits) == "table") and #rmSp.hits or 1
		recordEdge("E5. Multi-Hit Katana:RendingMoon (hits=" .. expectedHits .. ")", #defs >= math.min(expectedHits, 2), {
			expectedHits = expectedHits, defenseEvents = #defs, defs = defs,
		})
	end

	-- E6: 2v1 Simultaneous Staggered Gank (Dummy A @ t=0, Dummy B @ t+90ms -> must cover BOTH without burning Dodge if held block covers!)
	do
		clearQueues(); waitDefenseReady(2.6); task.wait(0.10)
		placeDummy(hrpA, 5.5, 0, -1.5, 0)
		placeDummy(hrpB, 5.5, 0, 1.5, 0)
		local seq0 = ParryEngine.Telemetry.seq
		animObj.AnimationId = "rbxassetid://133980024879316"
		animObjB.AnimationId = "rbxassetid://138402579012853"
		local trA = animA:LoadAnimation(animObj); trA:Play(0, 1, 1)
		task.wait(0.09)
		local trB = animB:LoadAnimation(animObjB); trB:Play(0, 1, 1)
		task.wait(0.85)
		trA:Stop(0); trA:Destroy(); trB:Stop(0); trB:Destroy()
		placeDummy(hrpB, 70, 0, 0, 0)
		local evs = logsSince(seq0)
		local defs = {}
		for _, e in ipairs(evs) do
			if e.ev == "DEF_BLK" or e.ev == "DEF_DDG" then
				table.insert(defs, { ev = e.ev, att = e.att, note = e.note, etaMs = e.etaMs })
			end
		end
		recordEdge("E6. 2v1 Staggered Gank (+90ms)", #defs >= 2, { defenseEvents = #defs, defs = defs })
	end

	-- E7: Feint-Trap (Feint right after Block raised -> FEINT_CANCEL -> Real Swing 80ms later -> MUST DEFEND!)
	do
		clearQueues(); waitDefenseReady(2.6); task.wait(0.10)
		placeDummy(hrpA, 5.5, 0, 0, 0)
		local seq0 = ParryEngine.Telemetry.seq
		animObj.AnimationId = "rbxassetid://138402579012853"
		local tr1 = animA:LoadAnimation(animObj); tr1:Play(0, 1, 1)
		local ft0 = os.clock()
		while not GameAdapter.ourBlockHeld and (os.clock() - ft0) < 0.35 do RunService.Heartbeat:Wait() end
		task.wait(0.02)
		tr1:Stop(0); tr1:Destroy()
		if keyToMod["Combat/Feint"] then
			pcall(ParryEngine.handleVisualPacket, { Visual = keyToMod["Combat/Feint"], Props = { Character = dummyA } })
		end
		task.wait(0.08)
		animObj.AnimationId = "rbxassetid://106699847175089" -- Katana:M1_3 real follow-up!
		local tr2 = animA:LoadAnimation(animObj); tr2:Play(0, 1, 1)
		task.wait(0.80)
		tr2:Stop(0); tr2:Destroy()
		local evs = logsSince(seq0)
		local feinted, defendedFollowup = false, false
		local summary = {}
		for _, e in ipairs(evs) do
			table.insert(summary, e.ev .. ":" .. tostring(e.src or ""))
			if e.ev == "FEINT_CANCEL" then feinted = true end
			if feinted and (e.ev == "DEF_BLK" or e.ev == "DEF_DDG") then defendedFollowup = true end
		end
		recordEdge("E7. Feint-Trap (Feint -> Real Follow-up 80ms later)", feinted and defendedFollowup, {
			feinted = feinted, defendedFollowup = defendedFollowup, events = summary,
		})
	end

	-- E8: Block-Bypass (Supernova Inward=true) WHILE Block is already held!
	do
		clearQueues(); waitDefenseReady(2.6); task.wait(0.10)
		placeDummy(hrpA, 6.0, 0, 0, 0)
		local seq0 = ParryEngine.Telemetry.seq
		-- Start Katana:M1_1 so our Block raises first
		animObj.AnimationId = "rbxassetid://133980024879316"
		local tr1 = animA:LoadAnimation(animObj); tr1:Play(0, 1, 1)
		local ft0 = os.clock()
		while not GameAdapter.ourBlockHeld and (os.clock() - ft0) < 0.35 do RunService.Heartbeat:Wait() end
		-- Fire block-bypass Supernova while Block is held!
		if keyToMod["Abilities/Blood-Manipulation/Supernova"] then
			pcall(ParryEngine.handleVisualPacket, {
				Visual = keyToMod["Abilities/Blood-Manipulation/Supernova"],
				Props = { Character = dummyA, Index = "Burst", At = myHrp.Position, Reach = 40, Inward = true },
			})
		end
		task.wait(0.65)
		tr1:Stop(0); tr1:Destroy()
		local evs = logsSince(seq0)
		local snEv = nil
		for _, e in ipairs(evs) do
			if tostring(e.src or ""):find("Supernova", 1, true) then snEv = e; break end
		end
		-- Must NOT reuse stale held block (`extended_fresh` forbidden on blockBypass)!
		local pass = (snEv ~= nil) and (snEv.note ~= "extended_fresh") and (snEv.note ~= "held_cover")
		recordEdge("E8. Block-Bypass (Supernova) while Block already held", pass, {
			snEv = snEv and { ev = snEv.ev, note = snEv.note, etaMs = snEv.etaMs } or "MISSED",
		})
	end

	-- E9: Counter Stance -> Immediate Riposte (0 false parry on counter, MUST parry riposte!)
	do
		clearQueues(); waitDefenseReady(2.6); task.wait(0.10)
		placeDummy(hrpA, 5.5, 0, 0, 0)
		local counterId = nil
		for id in pairs(AnimCatalog.COUNTER_STANCES) do counterId = id; break end
		local seq0 = ParryEngine.Telemetry.seq
		animObj.AnimationId = "rbxassetid://" .. tostring(counterId)
		local trC = animA:LoadAnimation(animObj); trC:Play(0, 1, 1)
		task.wait(0.25)
		local falseDuringCounter = #logsSince(seq0)
		trC:Stop(0); trC:Destroy()
		-- Immediate riposte!
		animObj.AnimationId = "rbxassetid://133980024879316"
		local trR = animA:LoadAnimation(animObj); trR:Play(0, 1, 1)
		task.wait(0.75)
		trR:Stop(0); trR:Destroy()
		local evs = logsSince(seq0)
		local riposteDef = nil
		for _, e in ipairs(evs) do if e.ev == "DEF_BLK" or e.ev == "DEF_DDG" then riposteDef = e; break end end
		recordEdge("E9. Counter Stance (0 false) -> Immediate Riposte (parry!)", falseDuringCounter == 0 and riposteDef ~= nil, {
			falseDuringCounter = falseDuringCounter, riposteEv = riposteDef and riposteDef.ev or "MISSED",
		})
	end

	-- E10: Moving / Dashing Attacker (45 st/s closing from 16st -> 6st!)
	do
		clearQueues(); waitDefenseReady(2.6); task.wait(0.10)
		placeDummy(hrpA, 16.0, 0, 0, 0)
		local toMe = (myHrp.Position - hrpA.Position).Unit
		local seq0 = ParryEngine.Telemetry.seq
		animObj.AnimationId = "rbxassetid://133980024879316" -- Katana:M1_1 (reach 8.2, starts at 16st!)
		local tr = animA:LoadAnimation(animObj); tr:Play(0, 1, 1)
		-- Physically dash dummy toward us over 0.35s at 40 st/s!
		local dt0 = os.clock()
		local startPos = hrpA.Position
		while (os.clock() - dt0) < 0.38 do
			local el = os.clock() - dt0
			local curP = startPos + toMe * math.min(el * 40, 11.5)
			hrpA.CFrame = CFrame.lookAt(curP, myHrp.Position)
			hrpA.AssemblyLinearVelocity = toMe * 40
			RunService.Heartbeat:Wait()
		end
		hrpA.AssemblyLinearVelocity = Vector3.zero
		task.wait(0.35)
		tr:Stop(0); tr:Destroy()
		local evs = logsSince(seq0)
		local got = nil
		for _, e in ipairs(evs) do if e.ev == "DEF_BLK" or e.ev == "DEF_DDG" then got = e; break end end
		recordEdge("E10. Dashing Attacker (16st -> 4.5st @ 40st/s)", got ~= nil, {
			ev = got and got.ev or "MISSED", distAtTrig = got and got.dist or nil, etaMs = got and got.etaMs or nil,
		})
	end

	-- E11: Ultra-Fast Projectile Dismantle (900 st/s from 45st)
	do
		clearQueues(); waitDefenseReady(2.6); task.wait(0.10)
		placeDummy(hrpA, 45.0, 0, 0, 0)
		local seq0 = ParryEngine.Telemetry.seq
		if keyToMod["Abilities/Shrine/Dismantle"] then
			pcall(ParryEngine.handleVisualPacket, {
				Visual = keyToMod["Abilities/Shrine/Dismantle"],
				Props = { Character = dummyA, Index = 2, Origin = hrpA.Position, Direction = dirA(), Length = 95, Id = "dm_e11" },
			})
		end
		task.wait(0.45)
		local evs = logsSince(seq0)
		local got = nil
		for _, e in ipairs(evs) do if e.ev == "DEF_BLK" or e.ev == "DEF_DDG" then got = e; break end end
		recordEdge("E11. Ultra-Fast Dismantle (900 st/s @ 45st)", got ~= nil, {
			ev = got and got.ev or "MISSED", etaMs = got and got.etaMs or nil,
		})
	end

	-- E12: Off-Axis Miss Projectile (StoneThrow aimed 14st wide -> MUST NOT false parry!)
	do
		clearQueues(); waitDefenseReady(2.6); task.wait(0.10)
		placeDummy(hrpA, 32.0, 0, 0, 0)
		local right = Vector3.new(-dirA().Z, 0, dirA().X)
		local missDir = ((myHrp.Position + right * 14) - hrpA.Position).Unit
		local seq0 = ParryEngine.Telemetry.seq
		if keyToMod["Abilities/Strength/StoneThrow"] then
			pcall(ParryEngine.handleVisualPacket, {
				Visual = keyToMod["Abilities/Strength/StoneThrow"],
				Props = { Character = dummyA, Index = "Throw", Origin = hrpA.Position, Direction = missDir, Speed = 140, Gravity = 40, Id = "st_miss" },
			})
		end
		task.wait(0.65)
		local evs = logsSince(seq0)
		local falseDef = nil
		for _, e in ipairs(evs) do if e.ev == "DEF_BLK" or e.ev == "DEF_DDG" then falseDef = e; break end end
		recordEdge("E12. Off-Axis Miss Projectile (14st wide -> NO FALSE PARRY)", falseDef == nil, {
			falseDef = falseDef and falseDef.ev or "NONE",
		})
	end

	animObj:Destroy(); animObjB:Destroy()
end, debug.traceback)

clearQueues()
pcall(function() if dummyA and dummyA.Parent then dummyA:Destroy() end end)
pcall(function() if dummyB and dummyB.Parent then dummyB:Destroy() end end)
S.parry.mode = prevState.parryMode
S.parry.parryChance = prevState.parryChance
S.parry.showHitboxes = prevState.showHitboxes
S.parry.threatHud = prevState.threatHud
S.parry.enabled = prevState.parryEnabled
setToggle("ParryEnabled", prevState.parryEnabled)

if not okAll then report.fatalError = tostring(errAll) end
ENV.__FluffyEdgeStressReport = report
return report
