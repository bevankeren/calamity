-- ============================================================================
-- FLUFFY (CALAMITY) — 06 AUTO-PARRY, 3D PROJECTILE/SKILL DEFENSE & TELEMETRY v5
-- Zero-hook dual-channel engine:
--   Channel A: Animator.AnimationPlayed + per-frame PlayingTracks speed/cancel sync
--   Channel B: VisualPacket (Replicator.*) 3D projectiles, beams, lock-ons & feints
-- ============================================================================
local ParryEngine = {
	activeThreats     = {}, -- [threatKey] = threatRecord
	activeProjectiles = {}, -- [projId] = projRecord
	activeCounters    = {}, -- [Model] = expireClock
	watchedEntities   = {}, -- [Model] = { conns = {...}, animator = Animator? }
	visualThreats     = {}, -- array snapshot for 3D Hitbox Visualizer
	nextThreatId      = 0,
	lastAction        = nil, -- { seq, kind, threatId, attName, src, clk }
	lastHudSummary    = "Idle — Watching threats",
	Telemetry = {
		schemaVersion = 5,
		stats = {
			parry        = 0,
			perfectDodge = 0,
			block        = 0,
			hit          = 0,
			guardbreak   = 0,
			defBlock     = 0,
			defDodge     = 0,
			feintCancel  = 0,
			unhandledHit = 0,
			skip         = 0,
			deltaCount   = 0,
			deltaSumMs   = 0,
		},
		skipReasons   = {},
		recentPackets = {},
		logs          = {},
		maxRetained   = 350,
		seq           = 0,
		dropped       = 0,
	},
}
ClientCtx.ParryEngine = ParryEngine

do
	local GameAdapter       = ClientCtx.GameAdapter
	local AnimCatalog       = ClientCtx.AnimCatalog
	local ReplicatorCatalog = ClientCtx.ReplicatorCatalog
	local HitboxMath        = ClientCtx.HitboxMath
	local Telemetry         = ParryEngine.Telemetry
	local rng               = Random.new()

	local function round1(n)
		return math.floor((tonumber(n) or 0) * 10 + 0.5) / 10
	end

	local function roundMs(sec)
		return math.floor((tonumber(sec) or 0) * 1000 + 0.5)
	end

	local function pushLog(entry)
		Telemetry.seq = Telemetry.seq + 1
		entry.seq = Telemetry.seq
		entry.clk = math.floor(os.clock() * 1000 + 0.5) / 1000
		entry.ts  = os.date("%H:%M:%S")
		entry.ping = ClientCtx.getPingMs()
		local logs = Telemetry.logs
		logs[#logs + 1] = entry
		if #logs > Telemetry.maxRetained then
			table.remove(logs, 1)
			Telemetry.dropped = Telemetry.dropped + 1
		end
		return entry.seq
	end

	local function recordSkip(reason, detail)
		Telemetry.stats.skip = Telemetry.stats.skip + 1
		Telemetry.skipReasons[reason] = (Telemetry.skipReasons[reason] or 0) + 1
		if detail then
			detail.kind   = "SKIP"
			detail.ev     = "SKIP"
			detail.stage  = detail.stage or "expired"
			detail.sample = "event"
			detail.note   = reason
			pushLog(detail)
		end
	end

	function ParryEngine.resetTelemetry()
		for k in pairs(Telemetry.stats) do
			Telemetry.stats[k] = 0
		end
		table.clear(Telemetry.skipReasons)
		table.clear(Telemetry.recentPackets)
		table.clear(Telemetry.logs)
		Telemetry.seq = 0
		Telemetry.dropped = 0
	end

	function ParryEngine.exportTelemetryJson(writeToDisk)
		local logs = Telemetry.logs
		local firstSeq = logs[1] and logs[1].seq or 0
		local lastSeq  = logs[#logs] and logs[#logs].seq or 0
		local payload = {
			schemaVersion = Telemetry.schemaVersion,
			game          = "CALAMITY",
			placeId       = game.PlaceId,
			placeVersion  = game.PlaceVersion,
			exportedAt    = os.date("%Y-%m-%d %H:%M:%S"),
			pingMs        = ClientCtx.getPingMs(),
			deltaBasis    = "same-actor or latest defense action to server outcome, max 850ms",
			statsBasis    = "session since reset; distant noise aggregated in skipReasons",
			retained      = #logs,
			dropped       = Telemetry.dropped,
			firstSeq      = firstSeq,
			lastSeq       = lastSeq,
			stats         = Telemetry.stats,
			skipReasons   = Telemetry.skipReasons,
			logs          = logs,
		}
		local ok, encoded = pcall(HttpService.JSONEncode, HttpService, payload)
		if not ok or type(encoded) ~= "string" then
			return nil, "json_encode_failed"
		end
		local clipFn = setclipboard or toclipboard or (Clipboard and Clipboard.set)
		local copied = false
		if type(clipFn) == "function" then
			copied = pcall(clipFn, encoded)
		end
		local savedFile = false
		if writeToDisk and type(writefile) == "function" then
			savedFile = pcall(writefile, "calamity_ap_telemetry.json", encoded)
		end
		return encoded, { copied = copied, savedFile = savedFile, count = #logs }
	end

	ParryEngine.CombatLog       = Telemetry
	ParryEngine.resetCombatLog  = ParryEngine.resetTelemetry
	ParryEngine.exportCombatLog = ParryEngine.exportTelemetryJson

	-- ========================================================================
	-- ENTITY CLASSIFICATION & COUNTER-STANCE TRACKING
	-- ========================================================================
	function ParryEngine.isInCounterStance(model, now)
		if not model then return false end
		local exp = ParryEngine.activeCounters[model]
		if not exp then return false end
		if (now or os.clock()) <= exp then
			return true
		end
		ParryEngine.activeCounters[model] = nil
		return false
	end

	function ParryEngine.classifyEntity(model)
		if typeof(model) ~= "Instance" or not model:IsA("Model") then
			return nil, false
		end
		local myChar = LocalPlayer.Character
		if model == myChar then
			return "self", false
		end

		-- Check if owned Shikigami / Rika belonging to LocalPlayer (includes Titan.BossFight SummonOfUserId!)
		local ownerId = model:GetAttribute("SummonOf")
			or model:GetAttribute("OwnerId")
			or model:GetAttribute("OwnerUserId")
			or model:GetAttribute("Owner")
		local summoner = model:GetAttribute("Summoner")
		if ownerId == LocalPlayer.UserId or ownerId == LocalPlayer.Name or summoner == LocalPlayer.Name or summoner == LocalPlayer.UserId then
			return "ally_summon", false
		end
		if model.Name == ("Rika_" .. LocalPlayer.Name) then
			return "ally_summon", false
		end

		local plr = Players:GetPlayerFromCharacter(model)
		if plr then
			if plr == LocalPlayer then return "self", false end
			-- Party ally check (allow sparring!)
			local myParty = LocalPlayer:GetAttribute("PartyId") or LocalPlayer:GetAttribute("Party")
			local theirParty = plr:GetAttribute("PartyId") or plr:GetAttribute("Party") or model:GetAttribute("PartyId")
			local sparring = (myChar and myChar:GetAttribute("Sparring") == true) or (model:GetAttribute("Sparring") == true)
			if myParty and myParty ~= "" and myParty == theirParty and not sparring then
				return "party_ally", false
			end
			return "player", S.parry.parryPlayers == true
		end

		local isBossModel = CollectionService:HasTag(model, "Boss")
			or model:GetAttribute("Boss") ~= nil
			or model:GetAttribute("BossId") ~= nil
			or model:GetAttribute("ChallengeBoss") ~= nil

		local mName = model.Name
		local parentName = model.Parent and model.Parent.Name or ""
		if parentName == "TenShadows"
			or mName:find("Nue", 1, true)
			or mName:find("Rika", 1, true)
			or mName:find("Shadow", 1, true)
			or mName:find("Mahoraga", 1, true)
			or model:GetAttribute("Shikigami") == true
		then
			return "shikigami", (S.parry.parryShikigami == true) or (isBossModel and S.parry.parryNpcs == true)
		end

		if model:GetAttribute("CursePersona") ~= nil
			or model:GetAttribute("Curse") == true
			or model:GetAttribute("Mammoth") ~= nil
			or mName:find("Curse", 1, true)
		then
			return "curse", (S.parry.parryCurses == true) or (isBossModel and S.parry.parryNpcs == true)
		end

		return "npc", S.parry.parryNpcs == true
	end

	local function isAttackerIncapacitated(model)
		if not model or not model.Parent then return true end
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health <= 0 then return true end
		if model:GetAttribute("Died") or model:GetAttribute("Limp") == true or model:GetAttribute("Ragdolled") == true then
			return true
		end
		local st = tostring(model:GetAttribute("state") or "")
		if st == "Stun" or st == "Guardbreak" or st == "Ragdoll" or st == "Dead" then
			return true
		end
		return false
	end

	local function hasRuntimeUnparryable(model, props)
		if type(props) == "table" then
			if props.Unparryable == true or props.MUnparry == true or props.BlockBypass == true then
				return true
			end
		end
		if model then
			if model:GetAttribute("MUnparry") == true
				or model:GetAttribute("Unparryable") == true
				or model:GetAttribute("GhostUnblockable") == true
			then
				return true
			end
		end
		return false
	end

	-- ========================================================================
	-- PURE TIMING & DECISION FUNCTIONS (DIRECTLY UNIT-TESTABLE)
	-- ========================================================================
	function ParryEngine.computeTriggerWindows(effParryWin, pingMs, cfg)
		cfg = cfg or S.parry
		local pWin = tonumber(effParryWin) or AC_LIMITS.guard.baseParryWindowSec
		local pingSec = (math.clamp(tonumber(pingMs) or 55, 0, 650)) / 1000
		local pingCompSec = (cfg.pingComp ~= false) and (pingSec * (tonumber(cfg.pingWeight) or 0.92)) or 0
		local leadSec = (tonumber(cfg.leadMs) or 18) / 1000

		-- Perfect Parry is first 0.10s (100ms) of guard raise on server; regular Parry is 0.30s+.
		local coreParrySec
		if cfg.aimPerfectParry ~= false then
			coreParrySec = math.min(0.084, pWin * 0.80)
		else
			coreParrySec = math.min(0.195, pWin * 0.68)
		end
		-- Perfect Dodge is first 0.14s (140ms) of dash on server; total dodge i-frames = 0.40s.
		local coreDodgeSec = 0.108

		local parryTriggerSec = math.clamp(coreParrySec + leadSec + pingCompSec, 0.055, 0.52)
		local dodgeTriggerSec = math.clamp(coreDodgeSec + leadSec + pingCompSec, 0.075, 0.55)
		return parryTriggerSec, dodgeTriggerSec, pingCompSec
	end

	function ParryEngine.chooseAction(threat, defState, cfg)
		cfg = cfg or S.parry
		if not defState or not defState.ok then
			return nil, (defState and defState.reason) or "incapacitated"
		end

		local mode = cfg.mode or "Smart (Parry+Dodge)"
		local mustDodge = (threat.unparryable == true)
			or (threat.blockBypass == true)
			or (threat.isGrab == true)
			or (threat.resp == "dodge")

		if mode == "Dodge Only" then
			if defState.canDodge then
				return "Dodge", "Dodge Only mode"
			end
			return nil, "Dodge unavailable"
		elseif mode == "Parry Only" then
			if mustDodge and threat.unparryable then
				return nil, "Unparryable (Parry Only)"
			end
			if defState.canParry then
				return "Parry", nil
			end
			return nil, "Parry unavailable"
		else
			-- Smart (Parry+Dodge)
			if mustDodge then
				if defState.canDodge then
					return "Dodge", threat.unparryable and "Unparryable" or "Dodge preferred"
				elseif (not threat.unparryable) and defState.canParry then
					return "Parry", "Dodge CD fallback"
				end
				return nil, "Dodge unavailable for unparryable"
			else
				if defState.canParry then
					return "Parry", nil
				elseif defState.canDodge then
					return "Dodge", "Block unavailable"
				end
				return nil, "All defenses on cooldown"
			end
		end
	end

	-- ========================================================================
	-- THREAT CREATION, DEDUPLICATION & CANCELLATION
	-- ========================================================================
	local function newThreatId()
		ParryEngine.nextThreatId = ParryEngine.nextThreatId + 1
		return ParryEngine.nextThreatId
	end

	local function sampleJitterSec()
		local maxJ = math.clamp(tonumber(S.parry.humanizerJitterMs) or 0, 0, 45)
		if maxJ <= 0 then return 0 end
		return (rng:NextNumber(0, maxJ)) / 1000
	end

	local function findMatchingAnimThreat(attacker, withinSec, now)
		if not attacker then return nil end
		for _, th in pairs(ParryEngine.activeThreats) do
			if th.attacker == attacker and not th.triggered and not th.canceled then
				if math.abs((th.hitTime or now) - now) <= (withinSec or 0.65) then
					return th
				end
			end
		end
		return nil
	end

	function ParryEngine.cancelAttackerThreats(attacker, replKey, reason)
		local now = os.clock()
		local canceledOurTarget = false
		for k, th in pairs(ParryEngine.activeThreats) do
			if th.attacker == attacker and (replKey == nil or th.replKey == replKey) then
				if th.triggered and (now - (th.triggeredAt or 0)) <= 0.26 then
					canceledOurTarget = true
				end
				th.canceled = true
				ParryEngine.activeThreats[k] = nil
			end
		end
		if replKey then
			for pk, proj in pairs(ParryEngine.activeProjectiles) do
				if proj.attacker == attacker and proj.replKey == replKey then
					ParryEngine.activeProjectiles[pk] = nil
				end
			end
		end

		-- Drop guard immediately on feint if no other threat is imminent!
		if canceledOurTarget and S.parry.cancelOnFeint and GameAdapter.ourBlockHeld then
			local otherImminent = false
			for _, th in pairs(ParryEngine.activeThreats) do
				if not th.canceled and not th.triggered and ((th.hitTime or 999) - now) <= 0.24 then
					otherImminent = true
					break
				end
			end
			if not otherImminent then
				GameAdapter.releaseBlock("feint_cancel")
				Telemetry.stats.feintCancel = Telemetry.stats.feintCancel + 1
				ParryEngine.lastHudSummary = ("Feint Cancel (%s)"):format(attacker and attacker.Name or "Enemy")
				pushLog({
					kind   = "FEINT_CANCEL",
					ev     = "FEINT_CANCEL",
					sample = "event",
					att    = attacker and attacker.Name or "?",
					src    = replKey or "Combat/Feint",
					note   = reason or "Attacker feinted; dropped guard",
				})
			end
		end
	end

	-- Register tracks from an Animator
	local function ingestAnimationTrack(model, track, now)
		if not track or not model then return end
		local anim = track.Animation
		local rawId = anim and anim.AnimationId
		local numId = AnimCatalog.extractId(rawId)
		if not numId then return end

		-- 1. Counter-stance check: record active enemy counter & NEVER false-parry it
		local counterSpec = AnimCatalog.getCounterStance(numId)
		if counterSpec then
			ParryEngine.activeCounters[model] = now + (counterSpec.duration or 0.9)
			return
		end

		-- 2. Explicit non-threat filter (idle, walk, emote, hurt, block, UI pose, etc.)
		if AnimCatalog.isNonThreat(numId) then
			return
		end

		local entityCat, allowed = ParryEngine.classifyEntity(model)
		if not allowed then return end

		local spec = AnimCatalog.getAttack(numId)
		if not spec then
			-- Conservative dynamic fallback ONLY for unknown Action-priority combat clips
			local prio = track.Priority
			local isAction = (prio == Enum.AnimationPriority.Action)
				or (prio == Enum.AnimationPriority.Action2)
				or (prio == Enum.AnimationPriority.Action3)
				or (prio == Enum.AnimationPriority.Action4)
			local clipLen = tonumber(track.Length) or 0
			if not isAction or clipLen < 0.26 or clipLen > 2.40 then
				return
			end
			local wName = tostring(model:GetAttribute("Weapon") or "Fist")
			local wReach = AnimCatalog.WEAPON_REACH[wName] or 8.0
			spec = {
				src    = ("Dynamic:%s(%s)"):format(wName, numId),
				cat    = "dynamic_action",
				hitAt  = math.clamp(clipLen * 0.42, 0.22, 0.54),
				len    = clipLen,
				reach  = wReach + 1.5,
				width  = 7.0,
				shape  = "lane",
				resp   = "parry",
			}
		end

		if spec.cat == "skill_aoe" or spec.cat == "domain" then
			if not S.parry.parryAoE then return end
		end
		if (spec.cat == "weapon_ranged" or spec.cat == "skill_ranged" or spec.cat == "skill_beam") and not S.parry.parryProjectiles then
			return
		end

		local speed = math.max(math.abs(tonumber(track.Speed) or 1), 0.15)
		local tPos  = tonumber(track.TimePosition) or 0
		local runtimeUnparry = hasRuntimeUnparryable(model, nil)

		-- Build hit list: primary hitAt + any multiHits
		local hitTimes = { spec.hitAt }
		if type(spec.multiHits) == "table" then
			for _, mh in ipairs(spec.multiHits) do
				hitTimes[#hitTimes + 1] = mh
			end
		end

		for hitIdx, hitAtPos in ipairs(hitTimes) do
			local key = tostring(track) .. "#" .. tostring(hitIdx)
			if not ParryEngine.activeThreats[key] then
				local remSec = (hitAtPos - tPos) / speed
				if remSec >= -0.03 then
					ParryEngine.activeThreats[key] = {
						id                 = newThreatId(),
						key                = key,
						channel            = "ANIM",
						attacker           = model,
						attName            = model.Name,
						entityCat          = entityCat,
						track              = track,
						animId             = numId,
						hitIndex           = hitIdx,
						hitAtTrack         = hitAtPos,
						hitTime            = now + remSec,
						bornAt             = now,
						src                = hitIdx > 1 and (spec.src .. "#H" .. hitIdx) or spec.src,
						cat                = spec.cat,
						reach              = spec.reach or 8.5,
						width              = spec.width or 7.0,
						shape              = spec.shape or "lane",
						resp               = runtimeUnparry and "dodge" or (spec.resp or "parry"),
						unparryable        = (spec.unparryable == true) or runtimeUnparry,
						blockBypass        = (spec.blockBypass == true) or runtimeUnparry,
						guardbreak         = spec.guardbreak == true,
						isGrab             = spec.isGrab == true,
						preferLateral      = spec.preferLateral == true,
						deferProjectile    = spec.deferProjectile == true,
						deferFarProjectile = spec.deferFarProjectile == true,
						jitterSec          = sampleJitterSec(),
					}
				end
			end
		end
	end

	-- ========================================================================
	-- ENTITY WATCHER (Workspace.World.Entities +Workspace Summons)
	-- ========================================================================
	local function attachEntity(model)
		if not model or not model:IsA("Model") or ParryEngine.watchedEntities[model] then return end
		if model == LocalPlayer.Character then return end

		local rec = { conns = {}, animator = nil }
		ParryEngine.watchedEntities[model] = rec

		local function bindAnimator(animator)
			if not animator or rec.animator == animator then return end
			rec.animator = animator
			local c = animator.AnimationPlayed:Connect(function(track)
				if not isAliveEpoch() or (not S.parry.enabled and not S.parry.showHitboxes) then return end
				ClientCtx.elevateThread()
				ingestAnimationTrack(model, track, os.clock())
			end)
			rec.conns[#rec.conns + 1] = c
			regConn(c)
		end

		local function watchSoloBody(objVal)
			if not objVal or not objVal:IsA("ObjectValue") then return end
			if objVal.Value and objVal.Value:IsA("Model") then
				attachEntity(objVal.Value)
			end
			local vc = objVal:GetPropertyChangedSignal("Value"):Connect(function()
				if isAliveEpoch() and objVal.Value and objVal.Value:IsA("Model") then
					attachEntity(objVal.Value)
				end
			end)
			rec.conns[#rec.conns + 1] = vc
			regConn(vc)
		end

		local function watchAnimatorContainer(container)
			if not container or rec.animator then return end
			local existing = container:FindFirstChildOfClass("Animator")
			if existing then
				bindAnimator(existing)
				return
			end
			local acConn
			acConn = container.ChildAdded:Connect(function(ch)
				if not isAliveEpoch() then return end
				if ch:IsA("Animator") then
					bindAnimator(ch)
					if acConn then pcall(function() acConn:Disconnect() end) end
				end
			end)
			rec.conns[#rec.conns + 1] = acConn
			regConn(acConn)
		end

		local hum = model:FindFirstChildOfClass("Humanoid")
		local ac  = model:FindFirstChildOfClass("AnimationController")
		local animObj = (hum and hum:FindFirstChildOfClass("Animator"))
			or (ac and ac:FindFirstChildOfClass("Animator"))
			or model:FindFirstChildWhichIsA("Animator", true)
		if animObj then
			bindAnimator(animObj)
		else
			if hum then watchAnimatorContainer(hum) end
			if ac then watchAnimatorContainer(ac) end
		end

		watchSoloBody(model:FindFirstChild("RikaSoloBody"))

		local childConn = model.ChildAdded:Connect(function(ch)
			if not isAliveEpoch() then return end
			if not rec.animator then
				if ch:IsA("Animator") then
					bindAnimator(ch)
				elseif ch:IsA("Humanoid") or ch:IsA("AnimationController") then
					watchAnimatorContainer(ch)
				end
			end
			if ch.Name == "RikaSoloBody" and ch:IsA("ObjectValue") then
				watchSoloBody(ch)
			end
		end)
		rec.conns[#rec.conns + 1] = childConn
		regConn(childConn)
	end

	local function detachEntity(model)
		local rec = ParryEngine.watchedEntities[model]
		if not rec then return end
		for _, c in ipairs(rec.conns) do
			pcall(function() c:Disconnect() end)
		end
		ParryEngine.watchedEntities[model] = nil
		ParryEngine.activeCounters[model] = nil
	end

	local function setupWorldEntityWatchers()
		local function watchFolder(folder, watchDeepModels)
			if not folder then return end
			for _, ch in ipairs(folder:GetChildren()) do
				if ch:IsA("Model") then attachEntity(ch) end
			end
			if watchDeepModels then
				for _, d in ipairs(folder:GetDescendants()) do
					if d:IsA("Model") and (d:FindFirstChildOfClass("Humanoid") or d:FindFirstChildOfClass("AnimationController")) then
						attachEntity(d)
					end
				end
				regConn(folder.DescendantAdded:Connect(function(d)
					if not isAliveEpoch() then return end
					if d:IsA("Animator") then
						local mdl = d:FindFirstAncestorOfClass("Model")
						if mdl then attachEntity(mdl) end
					elseif d:IsA("Model") and (d:FindFirstChildOfClass("Humanoid") or d:FindFirstChildOfClass("AnimationController")) then
						attachEntity(d)
					end
				end))
			else
				regConn(folder.ChildAdded:Connect(function(ch)
					if isAliveEpoch() and ch:IsA("Model") then
						attachEntity(ch)
					end
				end))
			end
			regConn(folder.ChildRemoved:Connect(function(ch)
				detachEntity(ch)
			end))
		end

		-- Watch CollectionService tags used by BossBar.luau & Titan combat rigs ("Boss", "Entity")
		for _, tagName in ipairs({ "Boss", "Entity" }) do
			for _, inst in ipairs(CollectionService:GetTagged(tagName)) do
				if inst:IsA("Model") then
					attachEntity(inst)
				elseif inst:IsA("BasePart") and inst.Parent and inst.Parent:IsA("Model") then
					attachEntity(inst.Parent)
				end
			end
			regConn(CollectionService:GetInstanceAddedSignal(tagName):Connect(function(inst)
				if not isAliveEpoch() then return end
				if inst:IsA("Model") then
					attachEntity(inst)
				elseif inst:IsA("BasePart") and inst.Parent and inst.Parent:IsA("Model") then
					attachEntity(inst.Parent)
				end
			end))
		end

		local world = Workspace:FindFirstChild("World")
		if world then
			-- World.Entities holds direct character Models (skip deep DescendantAdded to avoid per-hit blood/cloth/VFX lag).
			-- Never deep-watch World.Debris (spawns hundreds of rubble/particle parts per second).
			watchFolder(world:FindFirstChild("Entities"), false)
			watchFolder(world:FindFirstChild("Missions"), true)
			regConn(world.ChildAdded:Connect(function(ch)
				if not isAliveEpoch() then return end
				if ch.Name == "Entities" then
					watchFolder(ch, false)
				elseif ch.Name == "Missions" then
					watchFolder(ch, true)
				end
			end))
		end
		watchFolder(Workspace:FindFirstChild("TenShadows"), true)
		regConn(Workspace.ChildAdded:Connect(function(ch)
			if not isAliveEpoch() then return end
			if ch.Name == "World" then
				task.defer(function()
					if not isAliveEpoch() then return end
					local ent = ch:FindFirstChild("Entities")
					if ent then watchFolder(ent, false) end
					local mis = ch:FindFirstChild("Missions")
					if mis then watchFolder(mis, true) end
				end)
			elseif ch.Name == "TenShadows" then
				watchFolder(ch, true)
			elseif ch:IsA("Model") and (
				ch.Name:find("Rika", 1, true)
				or ch.Name:find("Mahoraga", 1, true)
				or ch.Name:find("Nue", 1, true)
				or ch:FindFirstChildOfClass("Humanoid")
				or ch:FindFirstChildOfClass("AnimationController")
			) then
				attachEntity(ch)
			end
		end))
	end

	-- ========================================================================
	-- VISUALPACKET & COMBATFEEDBACK LISTENERS (Channel B + Ground-Truth Outcomes)
	-- ========================================================================
	local function extractOriginAndDir(props, attacker, myPos)
		local attHrp = attacker and GameAdapter.getModelRoot(attacker)
		local origin = nil
		for _, k in ipairs({ "Origin", "From", "Start", "Muzzle", "At", "Position", "Center", "Spot" }) do
			local v = props[k]
			if typeof(v) == "Vector3" then
				origin = v
				break
			elseif typeof(v) == "CFrame" then
				origin = v.Position
				break
			elseif typeof(v) == "Instance" and v:IsA("BasePart") then
				origin = v.Position
				break
			end
		end
		if not origin and typeof(props.CFrame) == "CFrame" then
			origin = props.CFrame.Position
		end
		if not origin and attHrp then
			origin = attHrp.Position
		end

		local dir = nil
		local inferredSpeed = nil
		for _, k in ipairs({ "Direction", "Dir", "Look", "Normal", "Way" }) do
			local v = props[k]
			if typeof(v) == "Vector3" and v.Magnitude > 1e-3 then
				dir = v.Unit
				break
			end
		end
		if not dir and typeof(props.Velocity) == "Vector3" and props.Velocity.Magnitude > 1e-3 then
			inferredSpeed = props.Velocity.Magnitude
			dir = props.Velocity.Unit
		end
		if not dir then
			for _, k in ipairs({ "To", "Strike", "Goal", "End", "HitPos", "Aim" }) do
				local v = props[k]
				if typeof(v) == "Vector3" and origin and (v - origin).Magnitude > 0.2 then
					dir = (v - origin).Unit
					break
				end
			end
		end
		if not dir then
			local targ = props.Victim or props.Target
			if typeof(targ) == "Vector3" and origin and (targ - origin).Magnitude > 0.2 then
				dir = (targ - origin).Unit
			elseif typeof(targ) == "Instance" then
				local part = GameAdapter.getModelRoot(targ)
				if part and origin and (part.Position - origin).Magnitude > 0.2 then
					dir = (part.Position - origin).Unit
				end
			end
		end
		if not dir and typeof(props.CFrame) == "CFrame" then
			dir = props.CFrame.LookVector
		end
		if not dir and attHrp then
			dir = attHrp.CFrame.LookVector
		end
		if not dir and origin and myPos and (myPos - origin).Magnitude > 0.2 then
			dir = (myPos - origin).Unit
		end
		return origin, dir, inferredSpeed
	end

	local function captureForensicSnapshot(myPos)
		local snap = { nearbyAnims = {}, recentPackets = {} }
		if myPos then
			for model, rec in pairs(ParryEngine.watchedEntities) do
				if model and model.Parent and rec.animator then
					local root = GameAdapter.getModelRoot(model)
					local d = root and (root.Position - myPos).Magnitude or 999
					if d <= 58 then
						local okT, tracks = pcall(rec.animator.GetPlayingAnimationTracks, rec.animator)
						if okT and type(tracks) == "table" then
							for _, tr in ipairs(tracks) do
								local aid = AnimCatalog.extractId(tr.Animation and tr.Animation.AnimationId)
								if aid and not AnimCatalog.isNonThreat(aid) then
									local sp = AnimCatalog.getAttack(aid)
									local pName = tostring(tr.Priority and tr.Priority.Name or "")
									local isAmbient = (sp == nil) and (pName == "Idle" or pName == "Core" or pName == "Movement")
									if not isAmbient then
										snap.nearbyAnims[#snap.nearbyAnims + 1] = {
											att   = model.Name,
											dist  = round1(d),
											id    = aid,
											src   = sp and sp.src or "unknown",
											tPos  = math.floor((tonumber(tr.TimePosition) or 0) * 1000 + 0.5) / 1000,
											len   = math.floor((tonumber(tr.Length) or 0) * 1000 + 0.5) / 1000,
											spd   = round1(tonumber(tr.Speed) or 1),
											prio  = pName,
										}
										if #snap.nearbyAnims >= 8 then break end
									end
								end
							end
						end
					end
				end
				if #snap.nearbyAnims >= 8 then break end
			end
		end
		local rp = Telemetry.recentPackets
		local now = os.clock()
		for i = math.max(1, #rp - 5), #rp do
			local p = rp[i]
			if p and (now - p.clk) <= 2.2 then
				snap.recentPackets[#snap.recentPackets + 1] = {
					key   = p.key,
					idx   = p.idx,
					att   = p.att,
					ageMs = roundMs(now - p.clk),
				}
			end
		end
		return snap
	end

	local lastOutcomeClock = 0
	local function recordServerOutcome(kind, attName, note)
		local now = os.clock()
		lastOutcomeClock = now
		if kind == "PARRY" then
			Telemetry.stats.parry = Telemetry.stats.parry + 1
			GameAdapter.lastPerfectParryAt = now
			GameAdapter.serverParryReadyAt = 0
		elseif kind == "PERFECT_DODGE" then
			Telemetry.stats.perfectDodge = Telemetry.stats.perfectDodge + 1
		elseif kind == "BLOCK" then
			Telemetry.stats.block = Telemetry.stats.block + 1
			GameAdapter.serverParryReadyAt = 0
		elseif kind == "GUARDBREAK" then
			Telemetry.stats.guardbreak = Telemetry.stats.guardbreak + 1
			GameAdapter.ourBlockHeld = false
		elseif kind == "HIT" then
			Telemetry.stats.hit = Telemetry.stats.hit + 1
		end

		local last = ParryEngine.lastAction
		local deltaMs = nil
		local defSeq = nil
		local matchedSrc = nil
		if last and (now - last.clk) <= 0.85 then
			deltaMs = roundMs(now - last.clk)
			defSeq = last.seq
			matchedSrc = last.src
			Telemetry.stats.deltaCount = Telemetry.stats.deltaCount + 1
			Telemetry.stats.deltaSumMs = Telemetry.stats.deltaSumMs + deltaMs
			if not attName or attName == "?" then
				attName = last.attName
			end
		end

		local isUnhandled = (kind == "HIT" or kind == "GUARDBREAK") and (deltaMs == nil or deltaMs > 480)
		local forensic = nil
		if kind == "HIT" or kind == "GUARDBREAK" then
			if isUnhandled then
				Telemetry.stats.unhandledHit = Telemetry.stats.unhandledHit + 1
			end
			local _, myHrp = GameAdapter.getLocalCharacter()
			forensic = captureForensicSnapshot(myHrp and myHrp.Position or nil)
		end

		ParryEngine.lastHudSummary = ("%s vs %s%s"):format(
			kind,
			tostring(attName or "Enemy"),
			deltaMs and (" (" .. deltaMs .. "ms)") or (isUnhandled and " [UNHANDLED]" or "")
		)

		pushLog({
			kind       = kind,
			ev         = isUnhandled and "UNHANDLED_HIT" or kind,
			stage      = "outcome",
			sample     = "event",
			att        = attName or "?",
			attack     = matchedSrc or "-",
			defenseSeq = defSeq,
			deltaMs    = deltaMs,
			unhandled  = isUnhandled or nil,
			note       = note,
			forensic   = forensic,
		})
	end

	function ParryEngine.handleVisualPacket(packet)
		if type(packet) ~= "table" then return end
		local visualMod = packet.Visual
		local props = type(packet.Props) == "table" and packet.Props or {}
		local key = ReplicatorCatalog.keyOf(visualMod)
		if not key then return end

		local myChar, myHrp = GameAdapter.getLocalCharacter()
		local spec = ReplicatorCatalog.SPECS[key]

		-- 1. Server combat outcomes (Parry, PerfectDodge, Hits/Block/Guardbreak)
		if spec and spec.kind == "outcome" then
			if not myChar then return end
			if key == "Combat/Parry" then
				if props.Character == myChar then
					local enemyName = (typeof(props.Enemy) == "Instance" and props.Enemy.Name) or "?"
					recordServerOutcome("PARRY", enemyName, "VisualPacket Combat/Parry")
				end
			elseif key == "Combat/PerfectDodge" then
				if props.Character == myChar then
					recordServerOutcome("PERFECT_DODGE", "?", "VisualPacket Combat/PerfectDodge")
				end
			elseif key == "Combat/Hits" then
				if props.Character == myChar then
					local attName = (typeof(props.Attacker) == "Instance" and props.Attacker.Name) or "?"
					local hType = tostring(props.Type or "Blunt")
					if hType == "BluntBlock" or hType == "SlashBlock" then
						recordServerOutcome("BLOCK", attName, hType)
					elseif hType == "Guardbreak" then
						recordServerOutcome("GUARDBREAK", attName, "Guardbroken")
					else
						recordServerOutcome("HIT", attName, hType)
					end
				end
			end
			return
		end

		if (not S.parry.enabled and not S.parry.showHitboxes) or not myChar or not myHrp then return end

		if ReplicatorCatalog.isSelfAuthored(props, myChar, LocalPlayer.UserId) then
			return
		end
		local attacker = ReplicatorCatalog.attackerOf(props)
		if attacker == myChar then return end

		-- Rolling recent VisualPacket blackbox for unhandled-hit diagnostics
		do
			local rp = Telemetry.recentPackets
			rp[#rp + 1] = {
				key = key,
				idx = tostring(props.Index or "-"),
				att = attacker and attacker.Name or "-",
				clk = os.clock(),
			}
			if #rp > 16 then
				table.remove(rp, 1)
			end
		end

		-- Check entity category filter if attacker model is known
		local entityCat = "unknown"
		if attacker then
			local cat, allowed = ParryEngine.classifyEntity(attacker)
			if not allowed then return end
			entityCat = cat
		end

		-- 2. Feint & Universal Cancel handling
		if (spec and spec.kind == "feint") or key == "Combat/Feint" then
			if attacker then
				ParryEngine.cancelAttackerThreats(attacker, nil, "Combat/Feint")
			end
			return
		end

		local idx = props.Index
		if ReplicatorCatalog.isUniversalCancel(props) or (spec and spec.endIdx and idx ~= nil and spec.endIdx[idx] == true) then
			if attacker then
				ParryEngine.cancelAttackerThreats(attacker, key, ("End/Cancel Index=%s"):format(tostring(idx)))
			end
			return
		end

		if not spec then return end
		local now = os.clock()
		local runtimeUnparry = hasRuntimeUnparryable(attacker, props)

		-- 3. Ranged Target Lock-On (Bow/Target, Glock/Target)
		if spec.kind == "lockon" then
			if not S.parry.parryProjectiles then return end
			local targetsMe = (props.Victim == myChar) or (props.Target == myChar)
			if not targetsMe and typeof(props.At) == "Vector3" then
				targetsMe = ((props.At - myHrp.Position).Magnitude <= 6.5)
			end
			if not targetsMe then return end

			local lockDelay = tonumber(props.Time or props.Duration) or spec.defaultTime or 0.25
			local tKey = ("LOCK:%s:%s"):format(tostring(attacker or key), key)
			ParryEngine.activeThreats[tKey] = {
				id          = newThreatId(),
				key         = tKey,
				replKey     = key,
				channel     = "LOCKON",
				attacker    = attacker,
				attName     = attacker and attacker.Name or spec.src,
				entityCat   = entityCat,
				hitTime     = now + math.clamp(lockDelay, 0.06, 2.0),
				bornAt      = now,
				src         = spec.src or key,
				reach       = spec.range or 120,
				width       = (spec.radius or 4.5) * 2,
				shape       = "lockon",
				resp        = runtimeUnparry and "dodge" or (spec.resp or "parry"),
				unparryable = (spec.unparryable == true) or runtimeUnparry,
				jitterSec   = sampleJitterSec(),
			}
			return
		end

		-- 4. 3D Moving Projectiles (Arrows, Dismantle, Red, HollowPurple, FireArrow, Kunai, etc.)
		if spec.kind == "projectile" then
			if not S.parry.parryProjectiles then return end
			local isWindup = (spec.windupIdx and idx ~= nil and spec.windupIdx[idx] ~= nil)
			local isSteer  = (spec.steerIdx and idx ~= nil and spec.steerIdx[idx] == true)
			local isLaunch = (spec.launchIdx and idx ~= nil and spec.launchIdx[idx] == true)
				or (idx == nil and spec.defaultLaunch == true)
				or (not spec.windupIdx and not isSteer and not spec.launchIdx)

			local origin, dir, velSpeed = extractOriginAndDir(props, attacker, myHrp.Position)
			if not origin then return end

			if isWindup and not isLaunch then
				-- Windup awareness while charging arrow/orb/dismantle/crosses
				local baseWindup = tonumber(props.Windup or props.Release or props.Blow) or tonumber(spec.windupIdx[idx]) or 0.40
				local wReach = tonumber(spec.windupReach) or 16
				local distNow = (origin - myHrp.Position).Magnitude
				if distNow <= wReach then
					local flightAdd = (distNow > 6) and (distNow / math.max(tonumber(spec.speed) or 165, 60)) or 0
					local wDelay = math.clamp(baseWindup + flightAdd, 0.06, 2.2)
					local tKey = ("PWIND:%s:%s"):format(tostring(attacker or origin), key)
					ParryEngine.activeThreats[tKey] = {
						id            = newThreatId(),
						key           = tKey,
						replKey       = key,
						channel       = "REPL_WINDUP",
						attacker      = attacker,
						attName       = attacker and attacker.Name or (spec.src or key),
						entityCat     = entityCat,
						origin        = origin,
						dir           = dir,
						hitTime       = now + wDelay,
						bornAt        = now,
						src           = (spec.src or key) .. ":Charge",
						reach         = math.max(wReach, 14),
						width         = math.max((spec.radius or 4.5) * 2.2, 9.0),
						shape         = (wReach > 24) and "cone" or "ray",
						resp          = (spec.unparryable or runtimeUnparry) and "dodge" or (spec.resp or "parry"),
						unparryable   = (spec.unparryable == true) or runtimeUnparry,
						guardbreak    = spec.guardbreak == true,
						preferLateral = spec.preferLateral == true,
						jitterSec     = sampleJitterSec(),
					}
				end
				return
			end

			if isSteer and attacker then
				-- Update existing homing projectile trajectory (e.g. HomingRed Steer!)
				for _, proj in pairs(ParryEngine.activeProjectiles) do
					if proj.attacker == attacker and proj.replKey == key and not proj.triggered then
						proj.origin = origin
						if dir then proj.dir = dir end
						proj.bornAt = now
						return
					end
				end
			end

			if (isLaunch or isSteer) and dir then
				-- Remove any pre-launch windup placeholder from same skill
				if attacker then
					ParryEngine.activeThreats[("PWIND:%s:%s"):format(tostring(attacker), key)] = nil
				end
				local pId = newThreatId()
				local speed = tonumber(props.Speed) or velSpeed or spec.speed or 145
				local maxRange = tonumber(props.Range or props.Out or props.Distance) or spec.range or 140
				local radius = tonumber(props.Radius or props.Size) or spec.radius or 4.5
				local preElapsed = 0
				if type(props.T0) == "number" then
					local okSrv, srvNow = pcall(Workspace.GetServerTimeNow, Workspace)
					if okSrv and type(srvNow) == "number" then
						preElapsed = math.clamp(srvNow - props.T0, 0, 0.25)
					end
				end
				ParryEngine.activeProjectiles[pId] = {
					id            = pId,
					replKey       = key,
					attacker      = attacker,
					attName       = attacker and attacker.Name or (spec.src or key),
					entityCat     = entityCat,
					src           = spec.src or key,
					origin        = origin,
					dir           = dir.Unit,
					speed         = speed,
					maxRange      = maxRange,
					radius        = radius,
					tallCylinder  = spec.tallCylinder == true,
					bornAt        = now - preElapsed,
					expireAt      = now + math.clamp((maxRange / math.max(speed, 20)) + 0.45, 0.35, 4.5),
					resp          = (spec.unparryable or runtimeUnparry) and "dodge" or (spec.resp or "parry"),
					unparryable   = (spec.unparryable == true) or runtimeUnparry,
					guardbreak    = spec.guardbreak == true,
					preferLateral = (spec.preferLateral == true) or (spec.unparryable == true),
					homing        = spec.homing == true,
					homingTarget  = (spec.homing and (props.Target or props.Victim)) or nil,
					jitterSec     = sampleJitterSec(),
				}
			end
			return
		end

		-- 5. Combat/Indicator (Glint / Red Critical Flash) -> refines or creates melee threat
		if spec.kind == "indicator" then
			if not attacker then return end
			local isCrit = (props.Spot == "Critical") or (props.Critical == true)
			local existing = findMatchingAnimThreat(attacker, 0.70, now)
			if existing then
				if isCrit then existing.guardbreak = true end
				if runtimeUnparry then
					existing.unparryable = true
					existing.resp = "dodge"
				end
				return
			end
			local delaySec = isCrit and (spec.critDelay or 0.36) or (spec.normalDelay or 0.27)
			local reach = isCrit and (spec.critReach or 12.0) or (spec.normalReach or 9.0)
			local tKey = ("IND:%s:%d"):format(tostring(attacker), math.floor(now * 20))
			ParryEngine.activeThreats[tKey] = {
				id          = newThreatId(),
				key         = tKey,
				replKey     = key,
				channel     = "INDICATOR",
				attacker    = attacker,
				attName     = attacker.Name,
				entityCat   = entityCat,
				hitTime     = now + delaySec,
				bornAt      = now,
				src         = isCrit and "Indicator:Critical" or "Indicator:Glint",
				reach       = reach,
				width       = 8.0,
				shape       = "lane",
				resp        = runtimeUnparry and "dodge" or "parry",
				unparryable = runtimeUnparry,
				guardbreak  = isCrit,
				jitterSec   = sampleJitterSec(),
			}
			return
		end

		-- 6. Beams, AoEs & Phased Melee Telegraphs (PiercingBlood, JacobsLadder, Heavy weapons, Boss AoEs)
		if spec.kind == "beam" or spec.kind == "aoe" or spec.kind == "melee_tele" then
			if spec.kind == "aoe" and not S.parry.parryAoE then return end
			if spec.kind == "beam" and not S.parry.parryProjectiles then return end

			local delaySec = nil
			if spec.usePropsTime and tonumber(props.Time or props.In or props.Delay) then
				delaySec = math.clamp(tonumber(props.Time or props.In or props.Delay), 0.05, 2.5)
			end
			if not delaySec then
				if spec.strikeIdx and idx ~= nil and spec.strikeIdx[idx] ~= nil then
					delaySec = tonumber(spec.strikeIdx[idx])
				elseif spec.windupIdx and idx ~= nil and spec.windupIdx[idx] ~= nil then
					delaySec = tonumber(spec.windupIdx[idx])
				elseif idx == nil or (not spec.strikeIdx and not spec.windupIdx) then
					delaySec = tonumber(props.Delay or props.Windup or props.Time) or spec.defaultStrike
				end
			end
			if not delaySec then return end

			local isUnparry = runtimeUnparry
			if not isUnparry then
				if spec.unparryIdx then
					isUnparry = (idx ~= nil and spec.unparryIdx[idx] == true)
				else
					isUnparry = (spec.unparryable == true)
				end
			end
			local isDirectVictim = (ReplicatorCatalog.victimOf(props) == myChar)

			-- Deduplicate / sharpen existing animation threat from same attacker
			local existing = attacker and findMatchingAnimThreat(attacker, 0.65, now) or nil
			local origin, dir = extractOriginAndDir(props, attacker, myHrp.Position)
			if spec.usePropsToAsCenter then
				local impactPt = props.To or props.Strike or props.At
				if typeof(impactPt) == "Vector3" then
					origin = impactPt
				end
			end
			if existing and math.abs((existing.hitTime - now) - delaySec) <= 0.24 then
				existing.hitTime = now + delaySec
				existing.replKey = key
				if origin then existing.origin = origin end
				if dir then existing.dir = dir end
				if isDirectVictim then existing.lockedOnMe = true end
				if isUnparry then
					existing.unparryable = true
					existing.resp = "dodge"
				end
				if spec.preferLateral then existing.preferLateral = true end
				if spec.guardbreak then existing.guardbreak = true end
				return
			end

			local shape = spec.shape or (spec.kind == "aoe" and "circle") or (spec.kind == "beam" and "ray") or "lane"
			local reach = tonumber(props.Reach or props.Range or props.Radius) or spec.range or spec.reach or spec.radius or 12.0
			local width = (tonumber(props.Radius) or spec.radius or 5.0) * (shape == "circle" and 1 or 2)
			local tKey = ("REPL:%s:%s:%s"):format(tostring(attacker or origin or key), key, tostring(idx or "0"))
			ParryEngine.activeThreats[tKey] = {
				id            = newThreatId(),
				key           = tKey,
				replKey       = key,
				channel       = "REPL_" .. string.upper(spec.kind),
				attacker      = attacker,
				attName       = attacker and attacker.Name or (spec.src or key),
				entityCat     = entityCat,
				origin        = origin,
				dir           = dir,
				lockedOnMe    = isDirectVictim or nil,
				hitTime       = now + delaySec,
				bornAt        = now,
				src           = idx and ((spec.src or key) .. ":" .. tostring(idx)) or (spec.src or key),
				reach         = reach,
				width         = width,
				shape         = shape,
				resp          = isUnparry and "dodge" or ((spec.unparryIdx and "parry") or spec.resp or "parry"),
				unparryable   = isUnparry,
				blockBypass   = isUnparry or ((not spec.unparryIdx) and spec.blockBypass == true) or runtimeUnparry,
				guardbreak    = spec.guardbreak == true,
				isGrab        = (spec.unparryIdx and isUnparry) or ((not spec.unparryIdx) and spec.isGrab == true),
				preferLateral = (spec.preferLateral == true) or (spec.kind == "beam" and isUnparry),
				jitterSec     = sampleJitterSec(),
			}
		end
	end

	-- ========================================================================
	-- PER-FRAME EVALUATION & EXECUTION LOOP
	-- ========================================================================
	local function executeDefense(action, candidate, defState, fallbackNote, pingCompSec, windowSec, now)
		-- Per-threat Parry Chance roll (1..100%)
		local ref = candidate.ref
		if not ref.chanceChecked then
			ref.chanceChecked = true
			local pct = math.clamp(tonumber(S.parry.parryChance) or 100, 1, 100)
			ref.chancePassed = (pct >= 100) or (rng:NextInteger(1, 100) <= pct)
			if not ref.chancePassed then
				recordSkip("ParryChance roll skipped", {
					threatId = ref.id,
					att      = ref.attName,
					src      = ref.src,
					dist     = round1(candidate.dist),
					etaMs    = roundMs(candidate.eta),
				})
				return false
			end
		elseif not ref.chancePassed then
			return false
		end

		local fired, status = false, nil
		if action == "Parry" then
			-- Hold guard across full remaining ETA + server HitLength (0.08s) + tick margin,
			-- staying inside server's 0.30s..0.42s parry window so delayed impacts never hit after drop!
			local dynHold = math.max(tonumber(candidate.eta) or 0, 0) + 0.125
			local holdSec = math.clamp(math.max(dynHold, (tonumber(S.parry.holdMs) or 195) / 1000), 0.185, 0.34)
			fired, status = GameAdapter.pressBlock(holdSec, defState.swinging)
			if fired then
				ref.triggered = true
				ref.triggeredAt = now
				Telemetry.stats.defBlock = Telemetry.stats.defBlock + 1
				local seq = pushLog({
					kind          = "DEF_BLK",
					ev            = "DEF_BLK",
					stage         = "requested",
					sample        = "beforeAction",
					plannedAction = "Block",
					note          = fallbackNote or "Parry",
					threatId      = ref.id,
					att           = ref.attName,
					src           = ref.src,
					hb            = ref.channel or "ANIM",
					animId        = ref.animId or "-",
					hitIndex      = ref.hitIndex or 1,
					dist          = round1(candidate.dist),
					facingDeg     = math.floor((candidate.facingDeg or 0) + 0.5),
					etaMs         = roundMs(candidate.eta),
					windowMs      = roundMs(windowSec),
					pingCompMs    = roundMs(pingCompSec),
					leadMs        = tonumber(S.parry.leadMs) or 18,
					range         = round1(ref.reach or ref.maxRange or 0),
					width         = round1(ref.width or ((ref.radius or 0) * 2)),
					shape         = ref.shape or "projectile",
					unblockable   = ref.unparryable or nil,
					state         = {
						hpPct     = defState.hpPct,
						posture   = defState.posture,
						weapon    = defState.weapon,
						moveSpeed = defState.moveSpeed,
						swinging  = defState.swinging,
					},
				})
				ParryEngine.lastAction = {
					seq      = seq,
					kind     = "DEF_BLK",
					threatId = ref.id,
					attName  = ref.attName,
					src      = ref.src,
					clk      = now,
				}
				ParryEngine.lastHudSummary = ("PARRY -> %s (%dms)"):format(tostring(ref.src), roundMs(candidate.eta))
				if S.parry.notifyResponse then
					ClientCtx.notify("Auto Parry", ("Parrying %s (%s)"):format(tostring(ref.src), tostring(ref.attName)), 1.4)
				end
			end
		elseif action == "Dodge" then
			local dirKey = GameAdapter.solveRollDirection(candidate.origin, candidate.dir, ref.preferLateral)
			fired, status = GameAdapter.fireDodge(dirKey, defState.swinging)
			if fired then
				ref.triggered = true
				ref.triggeredAt = now
				Telemetry.stats.defDodge = Telemetry.stats.defDodge + 1
				local seq = pushLog({
					kind          = "DEF_DDG",
					ev            = "DEF_DDG",
					stage         = "requested",
					sample        = "beforeAction",
					plannedAction = "Dodge",
					rollDir       = tostring(status),
					fallback      = fallbackNote,
					note          = "Dodge (" .. tostring(status) .. ")",
					threatId      = ref.id,
					att           = ref.attName,
					src           = ref.src,
					hb            = ref.channel or "PROJECTILE",
					animId        = ref.animId or "-",
					hitIndex      = ref.hitIndex or 1,
					dist          = round1(candidate.dist),
					facingDeg     = math.floor((candidate.facingDeg or 0) + 0.5),
					etaMs         = roundMs(candidate.eta),
					windowMs      = roundMs(windowSec),
					pingCompMs    = roundMs(pingCompSec),
					leadMs        = tonumber(S.parry.leadMs) or 18,
					unblockable   = ref.unparryable or nil,
					state         = {
						hpPct     = defState.hpPct,
						posture   = defState.posture,
						weapon    = defState.weapon,
						moveSpeed = defState.moveSpeed,
						swinging  = defState.swinging,
					},
				})
				ParryEngine.lastAction = {
					seq      = seq,
					kind     = "DEF_DDG",
					threatId = ref.id,
					attName  = ref.attName,
					src      = ref.src,
					clk      = now,
				}
				ParryEngine.lastHudSummary = ("DODGE [%s] -> %s"):format(tostring(status), tostring(ref.src))
				if S.parry.notifyResponse then
					ClientCtx.notify("Auto Dodge", ("Rolled [%s] vs %s"):format(tostring(status), tostring(ref.src)), 1.4)
				end
			end
		end
		return fired
	end

	local lastTrackSweepAt = 0
	local function stepEngine()
		local now = os.clock()

		-- Release expired virtual block cleanly if no follow-up multi-hit is imminent
		if GameAdapter.ourBlockHeld and now >= GameAdapter.ourBlockReleaseAt then
			local keepForFollowup = false
			if S.parry.enabled and not ClientCtx.StaffPaused then
				for _, th in pairs(ParryEngine.activeThreats) do
					if not th.triggered and not th.canceled and ((th.hitTime or 999) - now) <= 0.12 and ((th.hitTime or 999) - now) >= -0.02 then
						keepForFollowup = true
						break
					end
				end
			end
			if not keepForFollowup then
				GameAdapter.releaseBlock("hold_complete")
			end
		end

		local myChar, myHrp, myHum = GameAdapter.getLocalCharacter()
		if not myChar or not myHrp then
			if S.parry.showHitboxes then pcall(HitboxMath.clearVisualizer) end
			return
		end

		local myPos = myHrp.Position
		local myVel = myHrp.AssemblyLinearVelocity

		if ClientCtx.StaffPaused or (not S.parry.enabled and not S.parry.showHitboxes) then
			if S.parry.showHitboxes then pcall(HitboxMath.clearVisualizer) end
			return
		end

		local scanRadius = math.max((tonumber(S.parry.range) or 45) + 35, 95)

		-- Periodic track sweep (60Hz / every 30ms) to catch mid-animation entries & speed changes
		if (now - lastTrackSweepAt) >= 0.030 then
			lastTrackSweepAt = now
			for model, rec in pairs(ParryEngine.watchedEntities) do
				if not model.Parent then
					detachEntity(model)
				else
					local hrp = GameAdapter.getModelRoot(model)
					if hrp and (hrp.Position - myPos).Magnitude <= scanRadius and not isAttackerIncapacitated(model) then
						local animator = rec.animator
						if animator then
							local okT, tracks = pcall(animator.GetPlayingAnimationTracks, animator)
							if okT and type(tracks) == "table" then
								for _, tr in ipairs(tracks) do
									ingestAnimationTrack(model, tr, now)
								end
							end
						end
					end
				end
			end
		end

		local effParryWin = GameAdapter.getEffectiveParryWindows()
		local pingMs = ClientCtx.getPingMs()
		local parryTrigSec, dodgeTrigSec, pingCompSec = ParryEngine.computeTriggerWindows(effParryWin, pingMs, S.parry)
		local extraPad = tonumber(S.parry.extraRange) or 2.5

		table.clear(ParryEngine.visualThreats)
		local bestCandidate = nil

		-- 1. Evaluate active melee / lockon / AoE / beam threats
		for k, th in pairs(ParryEngine.activeThreats) do
			local att = th.attacker
			if th.canceled or (att and isAttackerIncapacitated(att)) then
				ParryEngine.activeThreats[k] = nil
			else
				-- Sync live AnimationTrack TimePosition & Speed, and detect early stop (feint/stun interrupt!)
				if th.track then
					if not th.track.IsPlaying or (tonumber(th.track.WeightCurrent) or 1) <= 0.01 then
						ParryEngine.cancelAttackerThreats(att, nil, "Track stopped before hitAt")
						ParryEngine.activeThreats[k] = nil
						th = nil
					else
						local spd = math.max(math.abs(tonumber(th.track.Speed) or 1), 0.15)
						local rem = (th.hitAtTrack - (tonumber(th.track.TimePosition) or 0)) / spd
						th.hitTime = now + rem
					end
				end

				if th then
					-- Respect enemy counter stances (never swing/false-parry a passive counter pose)
					if S.parry.respectCounters and att and ParryEngine.isInCounterStance(att, now) and th.channel == "ANIM" then
						ParryEngine.activeThreats[k] = nil
					else
						local eta = (th.hitTime or now) - now
						if eta < -0.055 then
							if not th.triggered then
								local closeEnough = (th.lastDist or 999) <= ((th.reach or 9) + 12)
								local skipReason = "Outside predicted hitbox"
								if th.lastInBox then
									skipReason = th.lastGateReason
										and ("Expired inside hitbox (" .. tostring(th.lastGateReason) .. ")")
										or "Expired inside hitbox"
								end
								recordSkip(skipReason, closeEnough and {
									threatId = th.id,
									att      = th.attName,
									src      = th.src,
									hb       = th.channel,
									dist     = round1(th.lastDist or 999),
									etaMs    = roundMs(eta),
									range    = round1(th.reach or 0),
									shape    = th.shape,
								} or nil)
							end
							ParryEngine.activeThreats[k] = nil
						else
							local attHrp = att and GameAdapter.getModelRoot(att)
							local origin = th.origin or (attHrp and attHrp.Position)
							local dir    = th.dir or (attHrp and attHrp.CFrame.LookVector) or Vector3.new(0, 0, -1)
							local attVel = attHrp and attHrp.AssemblyLinearVelocity or Vector3.zero

							if origin then
								local curDist = (myPos - origin).Magnitude
								local inBox, facingDeg = false, 0

								if th.lockedOnMe then
									inBox = curDist <= math.max((th.reach or 16) + extraPad + 6, 26)
								elseif th.shape == "lockon" then
									inBox = curDist <= (th.reach or 140) + extraPad
								elseif th.deferProjectile and curDist > 10 then
									inBox = false
								elseif th.deferFarProjectile and curDist > (th.reach or 18) + 2 then
									inBox = false
								elseif curDist <= math.max(tonumber(S.parry.range) or 45, (th.reach or 9) + 18) then
									inBox, curDist, facingDeg = HitboxMath.evaluateMeleeOrBeam(
										origin, dir, attVel, myPos, myVel, math.max(eta, 0), th, extraPad
									)
								end

								th.lastDist = curDist
								th.lastInBox = inBox

								if S.parry.showHitboxes and curDist <= 95 then
									ParryEngine.visualThreats[#ParryEngine.visualThreats + 1] = {
										origin      = origin,
										dir         = dir,
										reach       = th.reach,
										width       = th.width,
										shape       = th.shape,
										unparryable = th.unparryable,
										triggered   = th.triggered,
									}
								end

								if inBox and not th.triggered then
									local effEta = eta + (th.jitterSec or 0)
									if not bestCandidate or effEta < bestCandidate.effEta then
										bestCandidate = {
											ref       = th,
											eta       = eta,
											effEta    = effEta,
											dist      = curDist,
											facingDeg = facingDeg,
											origin    = origin,
											dir       = dir,
										}
									end
								end
							end
						end
					end
				end
			end
		end

		-- 2. Evaluate active 3D moving projectiles
		for pId, proj in pairs(ParryEngine.activeProjectiles) do
			if now > proj.expireAt or (proj.triggered and (now - (proj.triggeredAt or 0)) > 0.35) then
				ParryEngine.activeProjectiles[pId] = nil
			else
				-- Homing curve steering fallback toward locked target
				if proj.homing and proj.homingTarget == myChar then
					local elapsed = math.max(0, now - proj.bornAt)
					local curP = proj.origin + proj.dir * (elapsed * proj.speed)
					local toMe = myPos - curP
					if toMe.Magnitude > 1.0 then
						proj.origin = curP
						proj.dir = (proj.dir * 0.72 + toMe.Unit * 0.28).Unit
						proj.bornAt = now
					end
				end

				local willHit, tEnter, closestSep = HitboxMath.solveProjectileThreat(proj, myPos, myVel, now, extraPad * 0.6)
				local curPos = proj.origin + proj.dir * (math.max(0, now - proj.bornAt) * proj.speed)

				if S.parry.showHitboxes and (curPos - myPos).Magnitude <= 140 then
					ParryEngine.visualThreats[#ParryEngine.visualThreats + 1] = {
						curPos      = curPos,
						dir         = proj.dir,
						reach       = math.max((proj.radius or 4.5) * 2.2, 7),
						width       = (proj.radius or 4.5) * 2,
						shape       = "lane",
						unparryable = proj.unparryable,
						triggered   = proj.triggered,
					}
				end

				if tEnter < 0 and not willHit then
					if not proj.triggered and closestSep <= 18 then
						recordSkip("Projectile passed outside radius", {
							threatId = proj.id,
							att      = proj.attName,
							src      = proj.src,
							hb       = "PROJECTILE",
							dist     = round1(closestSep),
						})
					end
					ParryEngine.activeProjectiles[pId] = nil
				elseif willHit and not proj.triggered then
					local effEta = tEnter + (proj.jitterSec or 0)
					if not bestCandidate or effEta < bestCandidate.effEta then
						bestCandidate = {
							ref       = proj,
							eta       = tEnter,
							effEta    = effEta,
							dist      = (curPos - myPos).Magnitude,
							facingDeg = 0,
							origin    = curPos,
							dir       = proj.dir,
						}
					end
				end
			end
		end

		-- 3. Trigger earliest imminent threat FIRST (strictly isolated from any visual rendering!)
		if S.parry.enabled and bestCandidate then
			local defState = GameAdapter.getDefenseState()
			local action, fallbackNote = ParryEngine.chooseAction(bestCandidate.ref, defState, S.parry)
			if action then
				local winSec = (action == "Dodge") and dodgeTrigSec or parryTrigSec
				if bestCandidate.effEta <= winSec and bestCandidate.eta >= -0.042 then
					local fired = executeDefense(action, bestCandidate, defState, fallbackNote, pingCompSec, winSec, now)
					if not fired and bestCandidate.ref then
						bestCandidate.ref.lastGateReason = "adapter_busy"
					end
				end
			elseif bestCandidate.ref then
				bestCandidate.ref.lastGateReason = fallbackNote or (defState and defState.reason) or "gated"
			end
		elseif (not S.parry.enabled) and bestCandidate and bestCandidate.ref then
			bestCandidate.ref.lastGateReason = "ap_off"
		end

		-- 4. Render 3D Hitbox Visualizer inside pcall so visuals can NEVER disrupt combat defense
		if S.parry.showHitboxes then
			if #ParryEngine.visualThreats == 0 then
				for model in pairs(ParryEngine.watchedEntities) do
					if model and model.Parent and not isAttackerIncapacitated(model) then
						local _, allowed = ParryEngine.classifyEntity(model)
						if allowed then
							local root = GameAdapter.getModelRoot(model)
							if root and (root.Position - myPos).Magnitude <= 34 then
								local wName = tostring(model:GetAttribute("Weapon") or "Fist")
								local wReach = AnimCatalog.WEAPON_REACH[wName] or 8.5
								ParryEngine.visualThreats[#ParryEngine.visualThreats + 1] = {
									origin      = root.Position,
									dir         = root.CFrame.LookVector,
									reach       = wReach + extraPad,
									width       = 6.8,
									shape       = "lane",
									idlePreview = true,
								}
								if #ParryEngine.visualThreats >= 5 then break end
							end
						end
					end
				end
			end
			pcall(HitboxMath.renderThreats, ParryEngine.visualThreats, myHrp)
		end
	end

	-- ========================================================================
	-- BIND SIGNALS & HEARTBEAT
	-- ========================================================================
	setupWorldEntityWatchers()

	local function hasActiveDotAttribute(char)
		if not char then return false end
		for k, v in pairs(char:GetAttributes()) do
			if type(k) == "string" and v ~= nil and v ~= false and v ~= "" then
				if k:find("Burn", 1, true) or k:find("Bleed", 1, true) or k:find("Poison", 1, true) or k == "LightCrosses" then
					return true
				end
			end
		end
		return false
	end

	-- Catch silent boss / skill HP drops that do not emit VisualPacket Combat/Hits (ignoring status DoT ticks!)
	local function hookLocalHealthDiagnostics(char)
		if not char then return end
		task.spawn(function()
			local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
			if not hum or not isAliveEpoch() then return end
			local prevHp = hum.Health
			local lastTickAt = 0
			regConn(hum.HealthChanged:Connect(function(newHp)
				if not isAliveEpoch() then return end
				ClientCtx.elevateThread()
				local drop = prevHp - newHp
				prevHp = newHp
				if drop >= 1.5 and S.parry.enabled then
					local now = os.clock()
					local dtTick = now - lastTickAt
					lastTickAt = now
					-- Filter periodic burn/bleed/poison DoT ticks (~0.5s cadence, small <=4.8 dmg)
					if drop <= 4.8 and (hasActiveDotAttribute(char) or (dtTick >= 0.42 and dtTick <= 0.62)) then
						return
					end
					task.delay(0.14, function()
						if not isAliveEpoch() then return end
						ClientCtx.elevateThread()
						if (os.clock() - lastOutcomeClock) > 0.22 then
							recordServerOutcome("HIT", "?", ("HealthDrop(-%.1f)"):format(drop))
						end
					end)
				end
			end))
		end)
	end
	if LocalPlayer.Character then
		hookLocalHealthDiagnostics(LocalPlayer.Character)
	end
	regConn(LocalPlayer.CharacterAdded:Connect(function(ch)
		if isAliveEpoch() then hookLocalHealthDiagnostics(ch) end
	end))

	local vpConn = nil
	if GameAdapter.VisualPacket and GameAdapter.VisualPacket.OnClientEvent then
		local vpSignal = GameAdapter.VisualPacket.OnClientEvent
		if type(ENV.__FluffyVisualPacketFns) ~= "table" then
			ENV.__FluffyVisualPacketFns = setmetatable({}, { __mode = "k" })
		end
		-- Disconnect any prior Fluffy VisualPacket connection or orphaned node from an earlier epoch
		if ENV.__FluffyVisualPacketConn then
			pcall(function() ENV.__FluffyVisualPacketConn:Disconnect() end)
			ENV.__FluffyVisualPacketConn = nil
		end
		pcall(function()
			local cur = vpSignal.Next
			local steps = 0
			while cur and steps < 128 do
				steps = steps + 1
				local nxt = cur.Next
				if cur.Function and ENV.__FluffyVisualPacketFns[cur.Function] then
					pcall(function() cur:Disconnect() end)
				end
				cur = nxt
			end
		end)

		local function onVisualPacket(packet)
			if not isAliveEpoch() then return end
			ClientCtx.elevateThread()
			local ok, err = pcall(ParryEngine.handleVisualPacket, packet)
			if not ok then
				warn("[Fluffy Calamity][VisualPacket] " .. tostring(err))
			end
		end
		ENV.__FluffyVisualPacketFns[onVisualPacket] = true
		vpConn = vpSignal:Connect(onVisualPacket)
		ENV.__FluffyVisualPacketConn = vpConn
		regConn(vpConn)
	end

	regCleanup(function()
		if vpConn then
			pcall(function() vpConn:Disconnect() end)
			if ENV.__FluffyVisualPacketConn == vpConn then
				ENV.__FluffyVisualPacketConn = nil
			end
			vpConn = nil
		end
		local toDetach = {}
		for model in pairs(ParryEngine.watchedEntities) do
			toDetach[#toDetach + 1] = model
		end
		for _, model in ipairs(toDetach) do
			detachEntity(model)
		end
		table.clear(ParryEngine.watchedEntities)
		table.clear(ParryEngine.activeThreats)
		table.clear(ParryEngine.activeProjectiles)
		table.clear(ParryEngine.activeCounters)
		table.clear(ParryEngine.visualThreats)
		table.clear(Telemetry.recentPackets)
	end)

	if GameAdapter.Remotes then
		local cf = GameAdapter.Remotes:FindFirstChild("CombatFeedback")
		if cf and cf:IsA("RemoteEvent") then
			regConn(cf.OnClientEvent:Connect(function(state)
				if not isAliveEpoch() then return end
				ClientCtx.elevateThread()
				-- Note: CombatFeedback("hit"/"crit"/"down"/"blocked"/"parried") are OUR offensive crosshair markers;
				-- ONLY "parry", "block", and "guardbroken" are OUR defensive outcomes!
				if state == "parry" then
					GameAdapter.lastPerfectParryAt = os.clock()
					GameAdapter.serverParryReadyAt = 0
				elseif state == "block" then
					GameAdapter.serverParryReadyAt = 0
				elseif state == "guardbroken" then
					GameAdapter.ourBlockHeld = false
				end
			end))
		end
	end

	regConn(RunService.Heartbeat:Connect(function()
		if not isAliveEpoch() then return end
		ClientCtx.elevateThread()
		local ok, err = pcall(stepEngine)
		if not ok then
			warn("[Fluffy Calamity][ParryEngine] " .. tostring(err))
		end
	end))
end
