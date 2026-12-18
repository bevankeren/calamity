-- ============================================================================
-- FLUFFY CALAMITY — LIVE IN-GAME AUTO-PARRY TEST HARNESS (MCP / EXECUTOR)
-- Runs directly inside the live CALAMITY Roblox client against the active
-- ParryEngine (Channel A: real Animator.AnimationPlayed on a local dummy rig
-- in Workspace.World.Entities; Channel B: live Replicator ModuleScripts fed
-- into ParryEngine.handleVisualPacket; Phase 3: real end-to-end Block/Dodge/
-- Feint/Projectile execution on LocalPlayer's live character).
-- Stores full report in getgenv().__FluffyParryHarnessReport and returns it.
-- ============================================================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ENV = (type(getgenv) == "function" and getgenv()) or _G
ENV.__FluffyParryHarnessReport = nil
local ctx = ENV.__FluffyCalamityCtx
if type(ctx) ~= "table" or not ctx.ParryEngine or not ctx.AnimCatalog or not ctx.ReplicatorCatalog then
	error("Fluffy Calamity is not loaded! Execute main.lua first.")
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
local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
if not myChar or not myHrp or not myHum then
	error("LocalPlayer character/HumanoidRootPart not ready.")
end

-- Save user's current toggles so we restore cleanly after test
local prevState = {
	parryEnabled = S.parry.enabled,
	farmEnabled  = S.farm.enabled,
	parryMode    = S.parry.mode,
	parryChance  = S.parry.parryChance,
	showHitboxes = S.parry.showHitboxes,
	threatHud    = S.parry.threatHud,
	parryNpcs    = S.parry.parryNpcs,
	parryCurses  = S.parry.parryCurses,
	parryShik    = S.parry.parryShikigami,
	parryProj    = S.parry.parryProjectiles,
	parryAoE     = S.parry.parryAoE,
}

local function setToggle(name, val)
	if Toggles and Toggles[name] and type(Toggles[name].SetValue) == "function" then
		pcall(Toggles[name].SetValue, Toggles[name], val)
	end
end

-- Pause AutoFarm during harness; enable full Parry categories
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

-- Helper: clear active threats/projectiles/counters cleanly between test cases
local function clearParryQueues()
	for k in pairs(ParryEngine.activeThreats) do ParryEngine.activeThreats[k] = nil end
	for k in pairs(ParryEngine.activeProjectiles) do ParryEngine.activeProjectiles[k] = nil end
	for k in pairs(ParryEngine.activeCounters) do ParryEngine.activeCounters[k] = nil end
end

-- Helper: build a clean, realistic local dummy rig inside Workspace.World.Entities
local worldFolder = Workspace:FindFirstChild("World")
local entitiesFolder = (worldFolder and worldFolder:FindFirstChild("Entities")) or Workspace

-- Clean up any stale dummy from a previous aborted run
for _, ch in ipairs(entitiesFolder:GetChildren()) do
	if ch.Name == "__ParryTestDummy" then
		pcall(function() ch:Destroy() end)
	end
end

local function spawnDummyRig(distAhead)
	local wasArch = myChar.Archivable
	myChar.Archivable = true
	local clone = myChar:Clone()
	myChar.Archivable = wasArch

	local dummy
	if clone and clone:FindFirstChild("HumanoidRootPart") and clone:FindFirstChildOfClass("Humanoid") then
		dummy = clone
		for _, d in ipairs(dummy:GetDescendants()) do
			if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") or d:IsA("Sound") or d:IsA("ForceField") then
				pcall(function() d:Destroy() end)
			elseif d:IsA("BasePart") then
				d.CanCollide = false
				d.Anchored = (d.Name == "HumanoidRootPart")
			end
		end
	else
		dummy = Instance.new("Model")
		local hrp = Instance.new("Part")
		hrp.Name = "HumanoidRootPart"
		hrp.Size = Vector3.new(2, 2, 1)
		hrp.Anchored = true
		hrp.CanCollide = false
		hrp.Transparency = 0.35
		hrp.Color = Color3.fromRGB(255, 80, 80)
		hrp.Parent = dummy
		local hum = Instance.new("Humanoid")
		hum.MaxHealth = 500
		hum.Health = 500
		hum.Parent = dummy
		local anim = Instance.new("Animator")
		anim.Parent = hum
		dummy.PrimaryPart = hrp
	end

	dummy.Name = "__ParryTestDummy"
	-- Clear any local-player-owned or friendly attributes copied from clone
	for k in pairs(dummy:GetAttributes()) do
		pcall(function() dummy:SetAttribute(k, nil) end)
	end
	dummy:SetAttribute("Faction", "Curse")
	dummy:SetAttribute("Curse", true)
	dummy:SetAttribute("HasWeapon", true)
	dummy:SetAttribute("Weapon", "Katana")
	dummy:SetAttribute("state", "neutral")

	local dHum = dummy:FindFirstChildOfClass("Humanoid")
	if dHum then
		dHum.MaxHealth = 500
		dHum.Health = 500
		dHum.DisplayName = "Parry Test Dummy"
	end
	local dAnimator = dHum and (dHum:FindFirstChildOfClass("Animator") or Instance.new("Animator", dHum))
	local dHrp = dummy:FindFirstChild("HumanoidRootPart")
	local fwd = Vector3.new(myHrp.CFrame.LookVector.X, 0, myHrp.CFrame.LookVector.Z)
	fwd = (fwd.Magnitude > 0.05) and fwd.Unit or Vector3.new(0, 0, -1)
	local dPos = myHrp.Position + fwd * (distAhead or 6.0)
	if dHrp then
		dHrp.Anchored = true
		dHrp.CFrame = CFrame.lookAt(dPos, myHrp.Position)
	end
	dummy.Parent = entitiesFolder
	return dummy, dHrp, dHum, dAnimator
end

local function positionDummy(dHrp, distAhead)
	local fwd = Vector3.new(myHrp.CFrame.LookVector.X, 0, myHrp.CFrame.LookVector.Z)
	fwd = (fwd.Magnitude > 0.05) and fwd.Unit or Vector3.new(0, 0, -1)
	local dPos = myHrp.Position + fwd * distAhead
	dHrp.CFrame = CFrame.lookAt(dPos, myHrp.Position)
end

local function waitFrames(n)
	for _ = 1, (n or 2) do
		RunService.Heartbeat:Wait()
	end
end

local report = {
	version = ctx.Version,
	placeId = game.PlaceId,
	placeVersion = game.PlaceVersion,
	dummyAttached = false,
	phase1_anims = {
		totalAttacks = 0,
		ingested = 0,
		hitboxNearPass = 0,
		hitboxFarReject = 0,
		actionMatch = 0,
		loadFailed = {},
		ingestFailed = {},
		hitboxFailed = {},
		actionMismatch = {},
		countersTotal = 0,
		countersArmed = 0,
		countersFalseThreat = 0,
		nonThreatsTested = 0,
		nonThreatsFalseThreat = 0,
	},
	phase2_replicator = {
		totalCatalogSpecs = 0,
		liveModulesMapped = 0,
		missingInGame = {},
		unmappedInGame = {},
		branchesTested = 0,
		branchesProducedThreatOrProj = 0,
		branchesExpectedNoThreat = 0,
		branchErrors = {},
		branchSilentMisses = {},
	},
	phase3_live_e2e = {
		scenarios = {},
		passed = 0,
		failed = 0,
		telemetryStats = nil,
	},
}

local dummy, dHrp, dHum, dAnimator = spawnDummyRig(6.0)

local okRun, runErr = xpcall(function()
	-- Wait for ParryEngine's real ChildAdded watcher to bind dummy's Animator
	waitFrames(4)
	report.dummyAttached = (ParryEngine.watchedEntities[dummy] ~= nil)
		and (ParryEngine.watchedEntities[dummy].animator == dAnimator)

	local cat, allowed = ParryEngine.classifyEntity(dummy, true)
	report.dummyClass = { cat = cat, allowed = allowed }

	-- ========================================================================
	-- PHASE 1: FULL CHANNEL A ANIMATION SWEEP (ALL 205 ATTACKS + COUNTERS + NON-THREATS)
	-- Keep S.parry.enabled = false during the 205-ID sweep so we don't spam 205 real
	-- inputs; Phase 3 enables S.parry.enabled = true for real end-to-end execution!
	-- ========================================================================
	S.parry.enabled = false
	setToggle("ParryEnabled", false)
	clearParryQueues()

	-- Build synthetic ready defense state for pure chooseAction check
	local readyDefState = {
		ok = true,
		canParry = true,
		canBlock = true,
		canDodge = true,
		blocking = false,
		rolling = false,
		ourBlockHeld = false,
		inAction = false,
		swinging = false,
		hasWeapon = true,
		posture = 0,
		maxPosture = 100,
	}

	positionDummy(dHrp, 5.0)
	local animObj = Instance.new("Animation")
	local attackIds = {}
	for id in pairs(AnimCatalog.ATTACKS) do
		attackIds[#attackIds + 1] = id
	end
	table.sort(attackIds)
	report.phase1_anims.totalAttacks = #attackIds

	for _, id in ipairs(attackIds) do
		local spec = AnimCatalog.ATTACKS[id]
		clearParryQueues()
		animObj.AnimationId = "rbxassetid://" .. tostring(id)
		local okLoad, track = pcall(function() return dAnimator:LoadAnimation(animObj) end)
		if not okLoad or not track then
			table.insert(report.phase1_anims.loadFailed, { id = id, src = spec.src, err = tostring(track) })
		else
			pcall(function() track:Play(0, 1, 1) end)
			waitFrames(2)

			-- Find ingested threat in real ParryEngine.activeThreats
			local matchedTh = nil
			for _, th in pairs(ParryEngine.activeThreats) do
				if th.attacker == dummy and tostring(th.animId) == tostring(id) then
					matchedTh = th
					break
				end
			end

			if not matchedTh then
				table.insert(report.phase1_anims.ingestFailed, { id = id, src = spec.src, cat = spec.cat, isPlaying = track.IsPlaying, len = track.Length })
			else
				report.phase1_anims.ingested = report.phase1_anims.ingested + 1

				-- Check live 3D HitboxMath at 5.0 studs facing us (should be INSIDE)
				local fwd = dHrp.CFrame.LookVector
				local flatFwd = Vector3.new(fwd.X, 0, fwd.Z)
				flatFwd = (flatFwd.Magnitude > 0.01) and flatFwd.Unit or Vector3.new(0, 0, -1)
				local pad = S.parry.extraRange or 2.2
				local nearHit = HitboxMath.evaluateMeleeOrBeam(dHrp.Position, flatFwd, Vector3.zero, myHrp.Position, Vector3.zero, 0.08, matchedTh, pad)
				-- Check out-of-range (far away = 180 studs) should be OUTSIDE
				local farPos = dHrp.Position + Vector3.new(180, 0, 180)
				local farHit = HitboxMath.evaluateMeleeOrBeam(dHrp.Position, flatFwd, Vector3.zero, farPos, Vector3.zero, 0.08, matchedTh, pad)

				if nearHit then
					report.phase1_anims.hitboxNearPass = report.phase1_anims.hitboxNearPass + 1
				else
					table.insert(report.phase1_anims.hitboxFailed, { id = id, src = spec.src, range = matchedTh.range, width = matchedTh.width, shape = matchedTh.shape })
				end
				if not farHit then
					report.phase1_anims.hitboxFarReject = report.phase1_anims.hitboxFarReject + 1
				end

				-- Check ParryEngine.chooseAction matches expected response (Parry vs Dodge)
				local expectAction = (spec.unparryable == true or spec.isGrab == true or spec.resp == "dodge") and "Dodge" or "Parry"
				local chosenAction = ParryEngine.chooseAction(matchedTh, readyDefState, S.parry, 0.08, 0.22)
				if chosenAction == expectAction then
					report.phase1_anims.actionMatch = report.phase1_anims.actionMatch + 1
				else
					table.insert(report.phase1_anims.actionMismatch, {
						id = id, src = spec.src, expected = expectAction, got = tostring(chosenAction),
						resp = spec.resp, unparryable = spec.unparryable,
					})
				end
			end

			pcall(function() track:Stop(0) end)
			pcall(function() track:Destroy() end)
		end
	end

	-- Verify ALL 4 Counter Stances
	for id, cSpec in pairs(AnimCatalog.COUNTER_STANCES) do
		report.phase1_anims.countersTotal = report.phase1_anims.countersTotal + 1
		clearParryQueues()
		animObj.AnimationId = "rbxassetid://" .. tostring(id)
		local okLoad, track = pcall(function() return dAnimator:LoadAnimation(animObj) end)
		if okLoad and track then
			pcall(function() track:Play(0, 1, 1) end)
			waitFrames(2)
			if ParryEngine.isInCounterStance(dummy, os.clock()) then
				report.phase1_anims.countersArmed = report.phase1_anims.countersArmed + 1
			end
			local falseCnt = 0
			for _, th in pairs(ParryEngine.activeThreats) do
				if th.attacker == dummy then falseCnt = falseCnt + 1 end
			end
			report.phase1_anims.countersFalseThreat = report.phase1_anims.countersFalseThreat + falseCnt
			pcall(function() track:Stop(0) end)
			pcall(function() track:Destroy() end)
		end
	end

	-- Verify 25 sample NON_THREATS produce ZERO false threats
	local ntTested = 0
	for id in pairs(AnimCatalog.NON_THREATS) do
		if ntTested >= 25 then break end
		ntTested = ntTested + 1
		clearParryQueues()
		animObj.AnimationId = "rbxassetid://" .. tostring(id)
		local okLoad, track = pcall(function() return dAnimator:LoadAnimation(animObj) end)
		if okLoad and track then
			pcall(function() track:Play(0, 1, 1) end)
			waitFrames(1)
			for _, th in pairs(ParryEngine.activeThreats) do
				if th.attacker == dummy then
					report.phase1_anims.nonThreatsFalseThreat = report.phase1_anims.nonThreatsFalseThreat + 1
				end
			end
			pcall(function() track:Stop(0) end)
			pcall(function() track:Destroy() end)
		end
	end
	report.phase1_anims.nonThreatsTested = ntTested

	-- ========================================================================
	-- PHASE 2: LIVE CHANNEL B REPLICATOR GROUND-TRUTH AUDIT + PACKET SWEEP
	-- ========================================================================
	local replRoot = ReplicatedStorage:FindFirstChild("Utilities")
		and ReplicatedStorage.Utilities:FindFirstChild("Visuals")
		and ReplicatedStorage.Utilities.Visuals:FindFirstChild("Replicator")

	local keyToModule = {}
	if replRoot then
		for _, inst in ipairs(replRoot:GetDescendants()) do
			if inst:IsA("ModuleScript") then
				local k = ReplicatorCatalog.keyOf(inst)
				if k then
					keyToModule[k] = inst
					if not ReplicatorCatalog.SPECS[k] then
						table.insert(report.phase2_replicator.unmappedInGame, k)
					end
				end
			end
		end
	end

	local specKeys = {}
	for k in pairs(ReplicatorCatalog.SPECS) do
		specKeys[#specKeys + 1] = k
	end
	table.sort(specKeys)
	report.phase2_replicator.totalCatalogSpecs = #specKeys

	positionDummy(dHrp, 12.0)
	local dirToMe = (myHrp.Position - dHrp.Position)
	dirToMe = (dirToMe.Magnitude > 0.1) and dirToMe.Unit or Vector3.new(0, 0, -1)

	local function countActive()
		local n = 0
		for _ in pairs(ParryEngine.activeThreats) do n = n + 1 end
		for _ in pairs(ParryEngine.activeProjectiles) do n = n + 1 end
		return n
	end

	local function makeSyntheticProps(idxName, extra)
		local p = {
			Caster = dummy,
			Attacker = dummy,
			Character = dummy,
			Enemy = myChar,
			Target = myHrp.Position,
			TargetModel = myChar,
			Victim = myChar,
			Index = idxName,
			Kind = idxName,
			Origin = dHrp.Position,
			From = dHrp.Position,
			Start = dHrp.Position,
			At = myHrp.Position,
			Pos = myHrp.Position,
			Position = myHrp.Position,
			To = myHrp.Position,
			End = myHrp.Position,
			Direction = dirToMe,
			Dir = dirToMe,
			CFrame = dHrp.CFrame,
			StartCFrame = dHrp.CFrame,
			Radius = 16,
			Range = 45,
			Reach = 32,
			Width = 10,
			Speed = 120,
			Velocity = dirToMe * 120,
			Time = 0.45,
			Delay = 0.25,
			Duration = 0.6,
			Life = 1.2,
			Id = "harness_" .. tostring(idxName or "0"),
			Points = { myHrp.Position, myHrp.Position + Vector3.new(2, 0, 0) },
			Delays = { 0.18, 0.34 },
		}
		if type(extra) == "table" then
			for k, v in pairs(extra) do p[k] = v end
		end
		return p
	end

	local NON_SPAWN_KINDS = {
		ignore = true, outcome = true, feint_cancel = true, cancel = true,
		steer = true, proj_update = true, proj_end = true, proj_remove = true,
		counter = true, domain_end = true,
	}
	local NON_SPAWN_SPECIALS = {
		crosses_rain_steer = true, jacobs_ladder_steer = true, pack_land = true,
		domain_end = true, maho_ritual_mark = true, tool_land = true,
		judgement_scale = true, cancel = true,
	}

	for _, key in ipairs(specKeys) do
		local spec = ReplicatorCatalog.SPECS[key]
		local mod = keyToModule[key]
		if not mod then
			table.insert(report.phase2_replicator.missingInGame, key)
		else
			report.phase2_replicator.liveModulesMapped = report.phase2_replicator.liveModulesMapped + 1
			if spec.kind ~= "ignore" and spec.kind ~= "outcome" then
				local testCases = {}
				if type(spec.branches) == "table" then
					for bKey, bSpec in pairs(spec.branches) do
						testCases[#testCases + 1] = { idx = bKey, sub = bSpec }
					end
				elseif type(spec.byKind) == "table" then
					for kKey, kSpec in pairs(spec.byKind) do
						testCases[#testCases + 1] = { idx = kKey, sub = kSpec, isKind = true }
					end
				else
					testCases[#testCases + 1] = { idx = nil, sub = spec }
				end

				for _, tc in ipairs(testCases) do
					local sub = tc.sub
					local subKind = type(sub) == "table" and sub.kind or spec.kind
					local subSpecial = type(sub) == "table" and sub.special or spec.special
					report.phase2_replicator.branchesTested = report.phase2_replicator.branchesTested + 1
					clearParryQueues()
					local props = makeSyntheticProps(tc.idx)
					if tc.isKind then props.Kind = tc.idx end
					local okP, errP = pcall(ParryEngine.handleVisualPacket, { Visual = mod, Props = props })
					if not okP then
						table.insert(report.phase2_replicator.branchErrors, {
							key = key, idx = tostring(tc.idx), err = tostring(errP),
						})
					else
						local activeN = countActive()
						if activeN > 0 then
							report.phase2_replicator.branchesProducedThreatOrProj = report.phase2_replicator.branchesProducedThreatOrProj + 1
						elseif NON_SPAWN_KINDS[tostring(subKind or "")] or NON_SPAWN_SPECIALS[tostring(subSpecial or "")] then
							report.phase2_replicator.branchesExpectedNoThreat = report.phase2_replicator.branchesExpectedNoThreat + 1
						else
							table.insert(report.phase2_replicator.branchSilentMisses, {
								key = key, idx = tostring(tc.idx), kind = tostring(subKind), special = tostring(subSpecial),
							})
						end
					end
				end
			end
		end
	end

	-- ========================================================================
	-- PHASE 3: LIVE END-TO-END REAL DEFENSE EXECUTION ON LOCALPLAYER'S CHARACTER
	-- Enables REAL ParryEngine (S.parry.enabled = true), lets Heartbeat drive
	-- actual Block / Dodge / Feint-Cancel / Projectile TTC against the dummy!
	-- ========================================================================
	clearParryQueues()
	ParryEngine.resetTelemetry()
	S.parry.enabled = true
	setToggle("ParryEnabled", true)
	waitFrames(4)

	-- Wait until LocalPlayer defense is off cooldown before each E2E scenario
	local function waitDefenseReady(maxSec)
		local t0 = os.clock()
		while (os.clock() - t0) < (maxSec or 2.6) do
			local ds = GameAdapter.getDefenseState()
			if ds and ds.ok and ds.canBlock and ds.canDodge and not ds.blocking and not ds.rolling then
				return true
			end
			task.wait(0.06)
		end
		return false
	end

	local function getLogsSince(seqStart)
		local out = {}
		for _, entry in ipairs(ParryEngine.Telemetry.logs) do
			if (entry.seq or 0) > seqStart then
				out[#out + 1] = entry
			end
		end
		return out
	end

	-- Find a verified unblockable animation ID from AnimCatalog.ATTACKS
	local unparryId, unparrySrc = nil, nil
	for id, sp in pairs(AnimCatalog.ATTACKS) do
		if sp.unparryable == true and (sp.hitAt or 0) >= 0.25 and (sp.hitAt or 0) <= 1.2 then
			unparryId, unparrySrc = id, sp.src
			break
		end
	end

	local e2eList = {
		{ name = "1. Katana:M1_1 (Anim -> DEF_BLK)", kind = "anim", id = "133980024879316", dist = 5.5, expect = "DEF_BLK", wait = 0.85 },
		{ name = "2. Katana:Critical_Iai (Anim -> DEF_BLK)", kind = "anim", id = "123960549713219", dist = 6.5, expect = "DEF_BLK", wait = 1.15 },
		{ name = "3. Tanto:M1_1 (Anim -> DEF_BLK)", kind = "anim", id = "88092119912221", dist = 5.0, expect = "DEF_BLK", wait = 0.85 },
		{ name = "4. Fist:M1_1 (Anim -> DEF_BLK)", kind = "anim", id = "122448811740656", dist = 5.0, expect = "DEF_BLK", wait = 0.85 },
		{ name = "5. Katana:M1_2 Feint Cancel (Feint right after Block raised -> FEINT_CANCEL)", kind = "feint", id = "138402579012853", dist = 5.5, expect = "FEINT_CANCEL", wait = 0.55 },
		{ name = "6. Unblockable (" .. tostring(unparrySrc or "none") .. " -> DEF_DDG)", kind = "anim", id = unparryId, dist = 6.0, expect = "DEF_DDG", wait = 1.25 },
		{ name = "7. VisualPacket Weapons/Katana/Heavy Start -> DEF_BLK", kind = "packet", key = "Weapons/Katana/Heavy", idx = "Start", dist = 7.0, expect = "DEF_BLK", wait = 0.95 },
		{ name = "8. VisualPacket Ten-Shadows/Shadows Erupt -> DEF_BLK/DEF_DDG", kind = "packet", key = "Abilities/Ten-Shadows/Shadows", idx = "Erupt", dist = 6.0, expect = "DEF_ANY", wait = 0.85 },
		{ name = "9. VisualPacket Projectile StoneThrow @ 28st -> 3D TTC Defense", kind = "packet", key = "Abilities/Strength/StoneThrow", idx = "Throw", dist = 28.0, expect = "DEF_ANY", wait = 0.95 },
		{ name = "10. Negative Control: Katana:M1_1 @ 65st -> NO FALSE PARRY", kind = "anim", id = "133980024879316", dist = 65.0, expect = "NONE", wait = 0.85 },
	}

	for _, sc in ipairs(e2eList) do
		clearParryQueues()
		waitDefenseReady(2.6)
		task.wait(0.15)
		positionDummy(dHrp, sc.dist)
		local seq0 = ParryEngine.Telemetry.seq
		local track = nil

		if sc.kind == "anim" or sc.kind == "feint" then
			if sc.id then
				animObj.AnimationId = "rbxassetid://" .. tostring(sc.id)
				local okL, tr = pcall(function() return dAnimator:LoadAnimation(animObj) end)
				if okL and tr then
					track = tr
					pcall(function() track:Play(0, 1, 1) end)
					if sc.kind == "feint" then
						-- Wait until ParryEngine actually raises Block (within 0.30s), then feint-cancel immediately!
						local ft0 = os.clock()
						while not GameAdapter.ourBlockHeld and (os.clock() - ft0) < 0.30 do
							RunService.Heartbeat:Wait()
						end
						task.wait(0.02)
						pcall(function() track:Stop(0) end)
						local feintMod = keyToModule["Combat/Feint"]
						if feintMod then
							pcall(ParryEngine.handleVisualPacket, { Visual = feintMod, Props = { Character = dummy } })
						end
					end
				end
			end
		elseif sc.kind == "packet" then
			local mod = keyToModule[sc.key]
			if mod then
				local pDir = (myHrp.Position - dHrp.Position)
				pDir = (pDir.Magnitude > 0.1) and pDir.Unit or Vector3.new(0, 0, -1)
				local pr = makeSyntheticProps(sc.idx, {
					Origin = dHrp.Position,
					From = dHrp.Position,
					Direction = pDir,
					Dir = pDir,
					Velocity = pDir * 85,
					Speed = 85,
					At = myHrp.Position,
					Target = myHrp.Position,
					To = myHrp.Position,
				})
				pcall(ParryEngine.handleVisualPacket, { Visual = mod, Props = pr })
			end
		end

		task.wait(sc.wait or 0.9)
		if track then
			pcall(function() track:Stop(0) end)
			pcall(function() track:Destroy() end)
		end

		local evs = getLogsSince(seq0)
		local gotEvents = {}
		local hasBlk, hasDdg, hasFeint = false, false, false
		local firstDetail = nil
		for _, e in ipairs(evs) do
			gotEvents[#gotEvents + 1] = tostring(e.ev)
			if e.ev == "DEF_BLK" then hasBlk = true; firstDetail = firstDetail or e end
			if e.ev == "DEF_DDG" then hasDdg = true; firstDetail = firstDetail or e end
			if e.ev == "FEINT_CANCEL" then hasFeint = true; firstDetail = firstDetail or e end
		end

		local pass = false
		if sc.expect == "DEF_BLK" then pass = hasBlk
		elseif sc.expect == "DEF_DDG" then pass = hasDdg
		elseif sc.expect == "DEF_ANY" then pass = (hasBlk or hasDdg)
		elseif sc.expect == "FEINT_CANCEL" then pass = hasFeint
		elseif sc.expect == "NONE" then pass = (not hasBlk and not hasDdg)
		end

		if pass then
			report.phase3_live_e2e.passed = report.phase3_live_e2e.passed + 1
		else
			report.phase3_live_e2e.failed = report.phase3_live_e2e.failed + 1
		end
		table.insert(report.phase3_live_e2e.scenarios, {
			name = sc.name,
			expect = sc.expect,
			pass = pass,
			events = gotEvents,
			etaMs = firstDetail and firstDetail.etaMs or nil,
			windowMs = firstDetail and firstDetail.windowMs or nil,
			src = firstDetail and firstDetail.src or nil,
			note = firstDetail and firstDetail.note or nil,
		})
	end

	report.phase3_live_e2e.telemetryStats = ParryEngine.Telemetry.stats
	animObj:Destroy()
end, debug.traceback)

-- Always clean up dummy & restore settings!
clearParryQueues()
pcall(function() if dummy and dummy.Parent then dummy:Destroy() end end)
S.parry.mode = prevState.parryMode
S.parry.parryChance = prevState.parryChance
S.parry.showHitboxes = prevState.showHitboxes
S.parry.threatHud = prevState.threatHud
S.parry.parryNpcs = prevState.parryNpcs
S.parry.parryCurses = prevState.parryCurses
S.parry.parryShikigami = prevState.parryShik
S.parry.parryProjectiles = prevState.parryProj
S.parry.parryAoE = prevState.parryAoE
S.parry.enabled = prevState.parryEnabled
setToggle("ParryEnabled", prevState.parryEnabled)

if not okRun then
	report.fatalError = tostring(runErr)
end
ENV.__FluffyParryHarnessReport = report
return report
