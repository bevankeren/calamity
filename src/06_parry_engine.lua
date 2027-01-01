-- ============================================================================
-- FLUFFY (CALAMITY) — 06 AUTO-PARRY, 3D PROJECTILE/SKILL DEFENSE & TELEMETRY v6
-- Zero-hook dual-channel engine (audited across 50 weapon/mob/boss/skill tracks):
--   Channel A: Animator.AnimationPlayed + PlayingTracks sync (paused/loop/curve aware)
--   Channel B: VisualPacket (Replicator.* branches/byKind/Id) + HollowNukeFX + Domains
-- ============================================================================
local ParryEngine = {
	activeThreats     = {}, -- [threatKey] = threatRecord
	activeProjectiles = {}, -- [projId] = projRecord
	activeCounters    = {}, -- [Model] = expireClock
	ownSummonUntil    = {}, -- [first 6 letters of the shikigami] = expireClock; short summons carry no owner attribute
	staggeredUntil    = setmetatable({}, { __mode = "k" }), -- [Model] = expireClock after our parry stunned it
	chargingUntil     = setmetatable({}, { __mode = "k" }), -- [Model] = expireClock while it holds a charged hit
	burningBladeUntil = setmetatable({}, { __mode = "k" }), -- [Model] = expireClock while its next hit breaks any block
	dangerZones       = setmetatable({}, { __mode = "k" }), -- [Model] = { till, radius } around an enemy the farm should step out of
	watchedEntities   = {}, -- [Model] = { conns = {...}, animator = Animator? }
	visualThreats     = {}, -- array snapshot for 3D Hitbox Visualizer
	nextThreatId      = 0,
	lastAction        = nil, -- { seq, kind, threatId, attName, src, clk }
	lastHudSummary    = "Idle",
	Telemetry = {
		schemaVersion = 5,
		stats = {
			parry        = 0,
			perfectParry = 0,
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
	local HitLearn          = ClientCtx.HitLearn
	local Telemetry         = ParryEngine.Telemetry
	local rng               = Random.new()

	-- Consolidated mutable engine caches (keeps top-level lexical local count lean << 160)
	local engineState = {
		lastOutcomeClock = 0,
		lastTrackSweepAt = 0,
		lastStepClock    = os.clock(),
		lagDt            = 0.016,
		candidates       = {},
		posTrail         = {},
		bloodPackPos     = {}, -- [id] = Vector3
		mahoRitualPos    = {}, -- [id] = { pos = Vector3, radius = number }
		judgementScale   = {}, -- [attacker] = number
		thrownToolPos    = {}, -- [id] = Vector3
		didLoopTracks    = setmetatable({}, { __mode = "k" }),
		triggeredTracks  = setmetatable({}, { __mode = "k" }),
		lastTriggeredBy  = setmetatable({}, { __mode = "k" }),
		instanceIds      = setmetatable({}, { __mode = "k" }),
		lastTojiSwap     = setmetatable({}, { __mode = "k" }),
		lastTmStart      = setmetatable({}, { __mode = "k" }),
		lastLockonBy     = setmetatable({}, { __mode = "k" }),
		nextInstId       = 0,
		lastSerpentErupt = nil,
	}

	-- Roblox tostring(Instance) returns Instance.Name (e.g. "Animation" for EVERY AnimationTrack!),
	-- causing catastrophic key collisions in 2v1s, fast M1 chains, and same-name mobs. Use weak-key UIDs!
	local function instUid(obj)
		if obj == nil then return "nil" end
		if typeof(obj) == "Instance" then
			local uid = engineState.instanceIds[obj]
			if not uid then
				engineState.nextInstId = engineState.nextInstId + 1
				uid = "I" .. tostring(engineState.nextInstId)
				engineState.instanceIds[obj] = uid
			end
			return uid
		end
		return tostring(obj)
	end

	local FRIENDLY_TAGS = { "WeaponShop_Keeper", "FoodShop_Keeper", "Tailor_Keeper", "BM_Vendor" }
	local WATCH_TAGS    = { "Boss", "Entity", "Beast", "MahoragaBoss", "OgiBoss" }
	local SHIKIGAMI_PATTERNS = { "Nue", "Rika", "Shadow", "Mahoraga", "DivineDog", "GreatSerpent", "MaxElephant", "PiercingOx", "RoundDeer", "Toad", "Rabbit" }

	local function round1(n)
		return math.floor((tonumber(n) or 0) * 10 + 0.5) / 10
	end

	local function roundMs(sec)
		return math.floor((tonumber(sec) or 0) * 1000 + 0.5)
	end

	local function pushLog(entry)
		Telemetry.seq = Telemetry.seq + 1
		entry.seq  = Telemetry.seq
		entry.clk  = math.floor(os.clock() * 1000 + 0.5) / 1000
		entry.ts   = os.date("%H:%M:%S")
		entry.ping = ClientCtx.getPingMs()
		local Diag = ClientCtx.Diag
		if Diag and Diag.enabled then
			local copy, skipped = table.clone(entry), entry.kind == "SKIP"
			copy.clk, copy.ts = nil, nil
			Diag.log(skipped and "skip" or "defense", copy, not skipped)
			Diag.verdict(entry.ev or entry.kind)
		end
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
			wireRttMs     = ClientCtx.getWireRttMs and ClientCtx.getWireRttMs() or ClientCtx.getPingMs(),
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
	-- ENTITY CLASSIFICATION, OWN-SUMMON / PARTY / FRIENDLY FILTER & SCALE
	-- ========================================================================
	function ParryEngine.isInCounterStance(model, now)
		if not model then return false end
		if model:GetAttribute("ShadowStance") == true then
			return true
		end
		local exp = ParryEngine.activeCounters[model]
		if not exp then return false end
		if (now or os.clock()) <= exp then
			return true
		end
		ParryEngine.activeCounters[model] = nil
		return false
	end

	local function isTruthyAttr(v)
		return v ~= nil and v ~= false and v ~= ""
	end

	local function isPartyAllyOwner(ownerVal, myChar)
		if ownerVal == nil then return false end
		local myParty = LocalPlayer:GetAttribute("PartyId") or LocalPlayer:GetAttribute("Party")
		if not isTruthyAttr(myParty) then return false end
		if myChar and isTruthyAttr(myChar:GetAttribute("Sparring")) then return false end
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and (ownerVal == plr.UserId or ownerVal == plr.Name) then
				local pChar = plr.Character
				local theirParty = plr:GetAttribute("PartyId") or plr:GetAttribute("Party") or (pChar and pChar:GetAttribute("PartyId"))
				local sparring = pChar and isTruthyAttr(pChar:GetAttribute("Sparring"))
				if theirParty == myParty and not sparring then
					return true
				end
			end
		end
		return false
	end

	-- Detect client-cloned Workspace.Rika belonging to LocalPlayer (Rika/init.luau sets NO owner attr on clone!)
	local function isLocalPlayersRikaClone(model, myChar)
		if not myChar or myChar:GetAttribute("RikaDrawn") ~= true then return false end
		if model.Name ~= "Rika" then return false end
		local rRoot = GameAdapter.getModelRoot(model)
		local myRoot = GameAdapter.getModelRoot(myChar)
		if not rRoot or not myRoot then return true end
		local myDist = (rRoot.Position - myRoot.Position).Magnitude
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and plr.Character and plr.Character:GetAttribute("RikaDrawn") == true then
				local oRoot = GameAdapter.getModelRoot(plr.Character)
				if oRoot and (rRoot.Position - oRoot.Position).Magnitude + 2.0 < myDist then
					return false
				end
			end
		end
		return myDist <= 42
	end

	-- The game never says who an NPC is after, so take it to be the closest player.
	local function npcIsAfterMe(npc)
		local root = npc and GameAdapter.getModelRoot(npc)
		if not root or Players:GetPlayerFromCharacter(npc) then return false end
		local mine, closest = nil, math.huge
		for _, p in ipairs(Players:GetPlayers()) do
			local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			local d = r and (r.Position - root.Position).Magnitude
			if d and p == LocalPlayer then mine = d end
			if d and d < closest then closest = d end
		end
		return mine ~= nil and mine <= closest
	end

	local function getModelScaleFactor(model)
		if not model then return 1.0 end
		if model:GetAttribute("Mammoth") == nil and model:GetAttribute("SpecialEncounter") == nil then
			return 1.0
		end
		local ok, sc = pcall(function() return model:GetScale() end)
		local s = (ok and type(sc) == "number" and sc > 1.2) and math.clamp(sc, 1.0, 5.5) or 4.2
		return 1.0 + (s - 1.0) * 0.55
	end

	function ParryEngine.classifyEntity(model, isAttacking)
		if typeof(model) ~= "Instance" or not model:IsA("Model") then
			return nil, false
		end
		local mName = model.Name
		if mName == "MammothCopy" or mName == "MammothFlight" then
			return "visual_clone", false
		end
		local myChar = LocalPlayer.Character
		if model == myChar then
			return "self", false
		end

		-- BossFight instance isolation (BossFight.Apart)
		if myChar then
			local myFight = myChar:GetAttribute("InBossFight")
			local theirFight = model:GetAttribute("InBossFight")
			if (myFight ~= nil or theirFight ~= nil) and myFight ~= theirFight then
				return "other_instance", false
			end
		end

		-- Owned Shikigami / Full Summon / Rika belonging to LocalPlayer or non-sparring party ally
		local ownerId = model:GetAttribute("SummonOf")
			or model:GetAttribute("FullOf")
			or model:GetAttribute("OwnerId")
			or model:GetAttribute("OwnerUserId")
			or model:GetAttribute("Owner")
		local summoner = model:GetAttribute("Summoner")
		if ownerId == LocalPlayer.UserId or ownerId == LocalPlayer.Name or summoner == LocalPlayer.Name or summoner == LocalPlayer.UserId then
			return "ally_summon", false
		end
		if mName == ("Rika_" .. LocalPlayer.Name) or isLocalPlayersRikaClone(model, myChar) then
			return "ally_summon", false
		end
		if isPartyAllyOwner(ownerId, myChar) or isPartyAllyOwner(summoner, myChar) then
			return "ally_summon", false
		end

		local plr = Players:GetPlayerFromCharacter(model)
		if plr then
			if plr == LocalPlayer then return "self", false end
			local myParty = LocalPlayer:GetAttribute("PartyId") or LocalPlayer:GetAttribute("Party")
			local theirParty = plr:GetAttribute("PartyId") or plr:GetAttribute("Party") or model:GetAttribute("PartyId")
			local sparring = (myChar and isTruthyAttr(myChar:GetAttribute("Sparring"))) or isTruthyAttr(model:GetAttribute("Sparring"))
			if isTruthyAttr(myParty) and myParty == theirParty and not sparring then
				return "party_ally", false
			end
			return "player", S.parry.parryPlayers == true
		end

		-- Filter out friendly NPCs, shops, civilians, escorts, witnesses & peaceful Kaisen townsfolk
		for _, tag in ipairs(FRIENDLY_TAGS) do
			if CollectionService:HasTag(model, tag) then
				return "friendly_npc", false
			end
		end
		local faction = tostring(model:GetAttribute("Faction") or "")
		if faction == "Ally" or faction == "Civilian" or faction == "Friendly"
			or model:GetAttribute("Ally") == true
			or model:GetAttribute("Friendly") == true
			or model:GetAttribute("EscortAlly") == true
			or model:GetAttribute("Escort") ~= nil
			or model:GetAttribute("EscortOf") ~= nil
			or model:GetAttribute("MissionEscort") ~= nil
			or model:GetAttribute("Witness") == true
			or model:GetAttribute("StoryPerson") ~= nil
			or model:GetAttribute("Assessor") ~= nil
		then
			return "friendly_npc", false
		end
		if model:GetAttribute("Civilian") == true
			and model:GetAttribute("Disguised") ~= true
			and model:GetAttribute("CurseUser") ~= true
		then
			return "friendly_npc", false
		end
		if model:GetAttribute("KaisenFolk") == true or faction == "Kaisen" then
			local kState = tostring(model:GetAttribute("KaisenState") or "")
			if kState == "escort" then
				return "friendly_npc", false
			end
			if not isAttacking then
				local kAggro = model:GetAttribute("KaisenAggro")
				local isHostileKaisen = (kState == "fight")
					or (kAggro ~= nil and kAggro ~= 0 and kAggro ~= false)
					or (model:GetAttribute("InCombat") == true)
					or (model:GetAttribute("HasWeapon") == true)
				if not isHostileKaisen then
					return "friendly_npc", false
				end
			end
		end

		local isBossModel = CollectionService:HasTag(model, "Boss")
			or CollectionService:HasTag(model, "MahoragaBoss")
			or CollectionService:HasTag(model, "OgiBoss")
			or model:GetAttribute("Boss") ~= nil
			or model:GetAttribute("BossId") ~= nil
			or model:GetAttribute("ChallengeBoss") ~= nil

		-- Explicit CurseUsers / Raid humanoid foes BEFORE "Curse" substring check
		if model:GetAttribute("CurseUser") == true
			or model:GetAttribute("CurseUserGrade") ~= nil
			or faction == "CurseUser"
			or model:GetAttribute("RaidFoe") ~= nil
		then
			return "npc", S.parry.parryNpcs == true
		end

		local parentName = model.Parent and model.Parent.Name or ""
		local isShikigami = (parentName == "TenShadows")
			or (model:GetAttribute("Shikigami") ~= nil and model:GetAttribute("Shikigami") ~= false)
			or (model:GetAttribute("FullSummon") ~= nil)
		if not isShikigami then
			for _, pat in ipairs(SHIKIGAMI_PATTERNS) do
				if mName:find(pat, 1, true) then
					isShikigami = true
					break
				end
			end
		end
		if isShikigami and os.clock() < (ParryEngine.ownSummonUntil[mName:sub(1, 6)] or 0) then
			return "ally_summon", false
		end
		if isShikigami then
			return "shikigami", (S.parry.parryShikigami == true) or (isBossModel and S.parry.parryNpcs == true)
		end

		if CollectionService:HasTag(model, "Beast")
			or model:GetAttribute("Beast") ~= nil
			or model:GetAttribute("CurseGrade") ~= nil
			or model:GetAttribute("Vengeful") == "Spirit"
			or model:GetAttribute("SpecialEncounter") ~= nil
			or model:GetAttribute("CursePersona") ~= nil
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
		-- Not Limp: it is still set when an enemy gets up swinging, and those hits landed unanswered
		if model:GetAttribute("Died") or model:GetAttribute("Ragdolled") == true then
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
			if props.Unparryable == true or props.MUnparry == true then
				return true
			end
		end
		if model then
			if model:GetAttribute("MUnparry") == true or model:GetAttribute("Unparryable") == true then
				return true
			end
		end
		return false
	end

	-- ========================================================================
	-- PURE TIMING & DECISION FUNCTIONS (DIRECTLY UNIT-TESTABLE)
	-- ========================================================================
	function ParryEngine.computeTriggerWindows(effParryWin, pingMs, cfg, hasPerfectParry, lagDt)
		cfg = cfg or S.parry
		local pWin = tonumber(effParryWin) or AC_LIMITS.guard.baseParryWindowSec
		local pingSec = (math.clamp(tonumber(pingMs) or 55, 0, 650)) / 1000
		local pingCompSec = (cfg.pingComp ~= false) and (pingSec * (tonumber(cfg.pingWeight) or 1)) or 0
		local leadSec = (tonumber(cfg.leadMs) or 18) / 1000
		-- Zero extra pad at 45-60+ FPS; smooth EMA absorbs up to +45ms sustained low-FPS without GC-spike feint baits!
		local dtPad = math.clamp(math.max(0, (tonumber(lagDt) or 0) - 0.022) * 0.90, 0, 0.045)

		-- Perfect Parry is first 0.100s (Guard.Knobs.PerfectWindow) ONLY when player owns `def_perfect`.
		-- Target 0.068s so core(68ms) + lead(18ms) - avgFlush(8ms) lands cleanly at ~78ms inside 100ms!
		-- Without `def_perfect`, target 0.085s (not 0.165s!) so 350ms M1 feints abort BEFORE we raise Block
		-- while Block still lands ~95ms before server impact inside the 250ms base Parry window.
		local coreParrySec
		if (cfg.aimPerfectParry ~= false) and (hasPerfectParry ~= false) then
			coreParrySec = math.min(0.068, pWin * 0.68)
		else
			coreParrySec = math.min(0.085, pWin * 0.34)
		end
		-- Perfect Dodge is first 0.14s of dash on server; total dodge i-frames = 0.40s.
		-- Aim the hit at the middle of that: 65 ms for the dash to start on the server, 70 ms into it.
		local coreDodgeSec = 0.070

		local parryTriggerSec = math.clamp(coreParrySec + leadSec + pingCompSec + dtPad, 0.050, 0.52)
		local dodgeTriggerSec = math.clamp(coreDodgeSec + leadSec + pingCompSec + dtPad, 0.075, 0.55)
		return parryTriggerSec, dodgeTriggerSec, pingCompSec
	end

	function ParryEngine.chooseAction(threat, defState, cfg, eta, effParryWin)
		cfg = cfg or S.parry
		if not defState or not defState.ok then
			return nil, (defState and defState.reason) or "incapacitated"
		end

		local mode = cfg.mode or "Smart (Parry+Dodge)"
		-- blockBypass is intentionally NOT in mustDodge: timed Parry succeeds on parryable_block_bypass moves
		-- (FrameRush, FrameBarrage, AfterimageRing, ChainsOfHeaven, LapseBlue, Supernova, Aftershock, SplitSoul),
		-- while pressBlock forbids stale extended_fresh reuse!
		local mustDodge = (threat.unparryable == true)
			or (threat.isGrab == true)
			or (threat.resp == "dodge")

		-- Some swings hardly ever reach us (one in ten or less in the logs). A parry that meets nothing costs 1.5 s in which
		-- everything else can only be blocked, so those get a guard while the parry is recharging, never the parry itself
		if threat.lowYield and not mustDodge and defState.canParry and not defState.ourBlockHeld then
			return nil, "rarely lands"
		end

		-- Mid-technique the server ignores a guard, so only a dash is left. Without one the guard still goes out: pressBlock
		-- raises it again as soon as the technique is over
		if defState.guardRefused and mode ~= "Parry Only" and defState.canDodge then
			return "Dodge", "Guard refused: " .. tostring(defState.guardRefused)
		end

		local canGuardBlock = (defState.canBlock == true)
			and (not threat.unparryable)
			and (not threat.isGrab)
			and (not threat.blockBypass)
			and (not threat.guardbreak)
			and ((tonumber(defState.posture) or 0) < 82)

		if mode == "Dodge Only" then
			if defState.canDodge then
				return "Dodge", "Dodge Only mode"
			end
			return nil, "Dodge unavailable"
		elseif mode == "Parry Only" then
			if threat.unparryable then
				return nil, "Unparryable (Parry Only)"
			end
			if defState.canParry then
				return "Parry", nil
			elseif canGuardBlock then
				return "Block", "Parry CD guard fallback"
			end
			return nil, "Parry unavailable"
		else
			if threat.resp == "block" and not mustDodge then
				-- Never parried in the logs, only blocked
				if canGuardBlock then
					return "Block", "Can only be blocked"
				elseif defState.canDodge then
					return "Dodge", "Block unavailable"
				end
				return defState.canBlock and "Block" or nil, "Last resort guard"
			elseif mustDodge then
				if defState.canDodge then
					return "Dodge", threat.unparryable and "Unparryable" or "Dodge preferred"
				elseif (not threat.unparryable) and defState.canParry then
					return "Parry", "Dodge CD fallback"
				elseif canGuardBlock then
					return "Block", "Dodge CD guard fallback"
				end
				return nil, "Dodge unavailable for unparryable"
			else
				-- If our own Block is already held and still covers this parryable hit inside our live Parry window
				-- (even after server Block/Parry cooldown replicates), extend smoothly — NEVER drop Block to burn Dash!
				if defState.ourBlockHeld == true and (threat.blockBypass ~= true) then
					local effWin = tonumber(effParryWin) or AC_LIMITS.guard.baseParryWindowSec
					local heldAge = tonumber(defState.ourBlockAge) or 999
					local hitEta = math.max(tonumber(eta) or 0, 0)
					if (heldAge + hitEta) < (effWin - 0.045) then
						return "Parry", "held_cover"
					end
					if (not defState.canParry) and canGuardBlock then
						return "Block", "guard_hold_extend"
					end
					if (not defState.canParry) and (not threat.guardbreak) and heldAge < effWin then
						return nil, "already_blocking"
					end
				end
				if defState.canParry then
					return "Parry", nil
				elseif threat.piercesBlock and defState.canDodge then
					-- Soul-cutting weapons (SplitSoul) chip straight through normal Block; Dodge when Parry is on CD
					return "Dodge", "Parry CD pierce dodge"
				elseif canGuardBlock then
					-- a dash costs about 3 s, so keep it for hits that break guard
					return "Block", "Parry CD guard fallback"
				elseif defState.canDodge then
					return "Dodge", "Block unavailable"
				elseif defState.canBlock and not threat.blockBypass then
					-- 142 recorded blocks, 1 broken guard: even a flagged heavy is better blocked than eaten
					return "Block", "Last resort guard"
				end
				return nil, "All defenses on cooldown"
			end
		end
	end

	-- Compute wall-clock remaining time for an AnimationTrack, accounting for piecewise speed curves
	-- (e.g. Katana:Critical_Classic slows to 0.7x inside [0.1, 0.317))
	local function computeTrackRemainingSec(tPos, hitAtTrack, curSpd, slowFrom, slowTo, slowRate)
		if tPos >= hitAtTrack then
			return (hitAtTrack - tPos) / curSpd
		end
		if slowFrom and slowTo and slowRate and slowRate > 0 and slowRate < 0.99 and tPos < slowTo and hitAtTrack > slowFrom then
			local segStart = math.max(tPos, slowFrom)
			local segEnd   = math.min(hitAtTrack, slowTo)
			if segEnd > segStart then
				local pre    = math.max(0, segStart - tPos) / curSpd
				local slowed = (segEnd - segStart) / (curSpd * slowRate)
				local post   = math.max(0, hitAtTrack - segEnd) / curSpd
				return pre + slowed + post
			end
		end
		return (hitAtTrack - tPos) / curSpd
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

	local function computeT0PreElapsed(props)
		if type(props) ~= "table" then return 0 end
		local ts = props.T0 or props.T or props.Start or props.Now
		if type(ts) ~= "number" or ts < 1e6 then return 0 end
		local okSrv, srvNow = pcall(Workspace.GetServerTimeNow, Workspace)
		if okSrv and type(srvNow) == "number" then
			return math.clamp(srvNow - ts, 0, 0.30)
		end
		return 0
	end

	-- Find best-matching active ANIM threat by minimum |existingEta - targetDelay| (supports attacker OR body model!)
	local function findMatchingAnimThreat(attacker, bodyModel, targetDelay, withinSec, now)
		if not attacker and not bodyModel then return nil end
		local best, bestDiff = nil, withinSec or 1.35
		for _, th in pairs(ParryEngine.activeThreats) do
			if not th.triggered and not th.canceled
				and (th.attacker == attacker or (bodyModel and th.attacker == bodyModel))
			then
				local rem = (th.hitTime or now) - now
				local diff = targetDelay and math.abs(rem - targetDelay) or math.abs(rem)
				if diff <= bestDiff then
					best = th
					bestDiff = diff
				end
			end
		end
		return best
	end

	local function hasOtherImminentThreat(now, myPos, myVel)
		for _, th in pairs(ParryEngine.activeThreats) do
			if not th.canceled and not th.triggered and th.lastInBox then
				local eta = (th.hitTime or 999) - now
				if eta >= -0.02 and eta <= 0.24 then
					return true
				end
			end
		end
		if myPos then
			for _, proj in pairs(ParryEngine.activeProjectiles) do
				if not proj.triggered then
					local willHit, tEnter = HitboxMath.solveProjectileThreat(proj, myPos, myVel or Vector3.zero, now, 1.5)
					if willHit and tEnter <= 0.24 then
						return true
					end
				end
			end
		end
		return false
	end

	-- opts: { replId?, cancelByIdOnly?, cancelWindupOnly?, onlyTrack?, cancelTrackFollowups? }
	function ParryEngine.cancelAttackerThreats(attacker, replKey, reason, opts)
		local now = os.clock()
		local replId = opts and opts.replId
		local byIdOnly = opts and opts.cancelByIdOnly == true
		local windupOnly = opts and opts.cancelWindupOnly == true
		local onlyTrack = opts and opts.onlyTrack
		local cancelFollowups = opts and opts.cancelTrackFollowups == true

		if byIdOnly and replId == nil and not attacker then
			return
		end

		local canceledOurTarget = false
		for k, th in pairs(ParryEngine.activeThreats) do
			local match = false
			if onlyTrack then
				match = (th.track == onlyTrack)
			elseif byIdOnly and replId ~= nil then
				match = (th.replId == replId) and (replKey == nil or th.replKey == replKey)
			elseif windupOnly then
				match = (th.attacker == attacker) and (th.channel == "REPL_WINDUP") and (replKey == nil or th.replKey == replKey)
			elseif cancelFollowups then
				match = (th.attacker == attacker) and ((th.replKey == replKey) or (th.condFollowup == true and (th.hitIndex or 1) > 1))
			else
				match = (attacker ~= nil and th.attacker == attacker) and (replKey == nil or th.replKey == replKey)
				if (not match) and replId ~= nil and th.replId == replId and (replKey == nil or th.replKey == replKey) then
					match = true
				end
			end
			-- a swing that started together with the feint packet is the next one, not the feinted one
			if match and not (opts and opts.bornBefore and th.bornAt > opts.bornBefore) then
				if th.triggered and (now - (th.triggeredAt or 0)) <= 0.26 then
					canceledOurTarget = true
				end
				th.canceled = true
				ParryEngine.activeThreats[k] = nil
			end
		end

		if (not onlyTrack) and (not windupOnly) then
			for pk, proj in pairs(ParryEngine.activeProjectiles) do
				local match = false
				if replId ~= nil and proj.replId ~= nil then
					match = (proj.replId == replId) and (replKey == nil or proj.replKey == replKey)
				elseif byIdOnly then
					match = (replId ~= nil and proj.replId == replId)
				elseif replKey and attacker then
					match = (proj.attacker == attacker and proj.replKey == replKey)
				end
				if match then
					ParryEngine.activeProjectiles[pk] = nil
				end
			end
		end

		if canceledOurTarget and S.parry.cancelOnFeint and GameAdapter.ourBlockHeld then
			local _, myHrp = GameAdapter.getLocalCharacter()
			local myPos = myHrp and myHrp.Position or nil
			local myVel = myHrp and myHrp.AssemblyLinearVelocity or nil
			if not hasOtherImminentThreat(now, myPos, myVel) then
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

	-- Cancel conditional follow-up hits (e.g. DivergentFist Hit #2) when Hit #1 is parried/blocked/whiffed
	local function cancelConditionalFollowups(attacker)
		if not attacker then return end
		for k, th in pairs(ParryEngine.activeThreats) do
			if th.attacker == attacker and th.condFollowup and (th.hitIndex or 1) > 1 then
				th.canceled = true
				ParryEngine.activeThreats[k] = nil
			end
		end
	end

	-- Register tracks from an Animator
	local function ingestAnimationTrack(model, track, now, forceReingest)
		if not track or not model or model == LocalPlayer.Character then return end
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

		-- 2. Explicit non-threat filter
		if AnimCatalog.isNonThreat(numId) then
			return
		end

		local spec = AnimCatalog.getAttack(numId)
		-- Shots and beams land when they arrive, not at a point of the animation
		if not spec or not (spec.looped or spec.cat == "weapon_ranged" or spec.cat == "skill_ranged" or spec.cat == "skill_beam") then
			HitLearn.watch(model, track, numId)
		end
		local entityCat, allowed = ParryEngine.classifyEntity(model, spec ~= nil)
		if not allowed then return end

		if not spec then
			-- Suppress unknown animations triggered right alongside Bosses/Toji:Swap weapon draws
			local swapAt = engineState.lastTojiSwap[model]
			if swapAt and (now - swapAt) <= 0.30 then
				return
			end
			local prio = track.Priority
			local isAction = (prio == Enum.AnimationPriority.Action)
				or (prio == Enum.AnimationPriority.Action2)
				or (prio == Enum.AnimationPriority.Action3)
				or (prio == Enum.AnimationPriority.Action4)
			local clipLen = tonumber(track.Length) or 0
			local seen = HitLearn.hitTimes(numId)
			if not seen and (not isAction or clipLen < 0.26 or clipLen > 2.40) then
				return
			end
			local marked = not seen and HitLearn.clipHitTimes(numId)
			if not seen and (marked == nil or marked and #marked == 0) then return end -- asked again on the next sweep
			local wName = tostring(model:GetAttribute("Weapon") or "Fist")
			-- Never pull 72-140st firearm range for unmapped animations (prevents weapon swaps triggering from 70st!)
			local wReach = AnimCatalog.WEAPON_REACH[wName] or 8.5
			spec = {
				src    = ("Dynamic:%s(%s)"):format(wName, numId),
				cat    = "dynamic_action",
				hitAt  = seen and seen[1] or marked and marked[1] or math.clamp(clipLen * 0.42, 0.22, 0.54),
				len    = clipLen,
				multiHits = marked and #marked > 1 and { table.unpack(marked, 2, 6) } or nil,
				reach  = wReach + 1.5,
				width  = 7.0,
				shape  = "lane",
				resp   = "parry",
			}
		end

		-- New real attack clip clears any expired/interrupted counter stance (so ripostes are NEVER deleted!)
		if ParryEngine.activeCounters[model] then
			ParryEngine.activeCounters[model] = nil
		end

		if (spec.cat == "skill_aoe" or spec.cat == "domain") and not S.parry.parryAoE then return end
		if (spec.cat == "weapon_ranged" or spec.cat == "skill_ranged" or spec.cat == "skill_beam") and not S.parry.parryProjectiles then
			return
		end

		local rawSpeed = math.abs(tonumber(track.Speed) or 1)
		local tPos     = tonumber(track.TimePosition) or 0
		-- Guard paused stance holds (e.g. NewShadow ShadowStance, or Glock/DualPistols paused while aiming for Weapons/Glock/Target)
		if rawSpeed < 0.05 then
			if spec.ignorePaused or spec.cat == "weapon_ranged" or track.Priority == Enum.AnimationPriority.Movement then
				return
			end
		end
		-- If a live Weapons/Glock/Target or Bow/Target LOCKON already owns this attacker's shot, skip duplicate ranged ANIM
		if spec.cat == "weapon_ranged" then
			local lockAt = engineState.lastLockonBy[model]
			if lockAt and (now - lockAt) <= 0.45 then
				return
			end
		end
		local speed = (rawSpeed >= 0.05) and rawSpeed or 1.0
		local runtimeUnparry = hasRuntimeUnparryable(model, nil)
		local scaleMult = getModelScaleFactor(model)

		-- Bind DidLoop once for looping attacks (e.g. FistStorm) so cycle 2+ re-arms immediately
		local isLooped = (spec.looped == true) or (track.Looped == true)
		if isLooped and not engineState.didLoopTracks[track] then
			engineState.didLoopTracks[track] = true
			pcall(function()
				regConn(track.DidLoop:Connect(function()
					if not isAliveEpoch() then return end
					local tNow = os.clock()
					engineState.triggeredTracks[track] = nil
					for _, th in pairs(ParryEngine.activeThreats) do
						if th.track == track then
							th.triggered = false
							th.triggeredAt = nil
							th.chanceChecked = false
							th.chancePassed = nil
							th.lastTrackPos = 0
						end
					end
					ingestAnimationTrack(model, track, tNow, true)
				end))
			end)
		end

		-- Spatial dedup: TenShadows_GreatSerpent:Emerge (79138643787628) vs attackerless Shadows:Erupt
		if numId == "79138643787628" then
			local serpRoot = GameAdapter.getModelRoot(model)
			local serpPos = serpRoot and serpRoot.Position or nil
			if serpPos then
				local lastE = engineState.lastSerpentErupt
				if lastE and (now - lastE.at) <= 0.48 and (lastE.pos - serpPos).Magnitude <= 14.0 then
					return
				end
				for _, th in pairs(ParryEngine.activeThreats) do
					if not th.canceled and th.replKey == "Abilities/Ten-Shadows/Shadows"
						and th.src and th.src:find("Erupt", 1, true)
						and th.origin and (th.origin - serpPos).Magnitude <= 14.0
					then
						if th.triggered and (now - (th.triggeredAt or 0)) <= 0.48 then
							return
						end
						-- Merge into single unified grab threat (prefer tighter ETA)
						local remE = computeTrackRemainingSec(tPos, spec.hitAt, speed, spec.slowFrom, spec.slowTo, spec.slowRate)
						if remE > 0 then
							th.hitTime = math.min(th.hitTime or (now + remE), now + remE)
						end
						th.attacker = model
						th.attName = model.Name
						th.animId = numId
						return
					end
				end
			end
		end

		local hitTimes = { spec.hitAt }
		if type(spec.multiHits) == "table" then
			for _, mh in ipairs(spec.multiHits) do
				hitTimes[#hitTimes + 1] = mh
			end
		end
		hitTimes = HitLearn.hitTimes(numId, hitTimes, spec.cat == "weapon_m1")

		local trigMap = (not isLooped) and engineState.triggeredTracks[track] or nil
		local trackUid = instUid(track)
		for hitIdx, hitAtPos in ipairs(hitTimes) do
			local key = "ANIM:" .. trackUid .. "#" .. tostring(hitIdx)
			if (not forceReingest) and trigMap and trigMap[hitIdx] then
				-- Never re-spawn an already-triggered non-looped track hit during 30ms track sweeps (fixes AirKick double-trigger!)
			elseif forceReingest or not ParryEngine.activeThreats[key] then
				local remSec = computeTrackRemainingSec(tPos, hitAtPos, speed, spec.slowFrom, spec.slowTo, spec.slowRate)
				if remSec >= -0.03 then
					local isGb = (spec.guardbreak == true) or (spec.gbHitIndex ~= nil and spec.gbHitIndex == hitIdx)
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
						lastTrackPos       = tPos,
						slowFrom           = spec.slowFrom,
						slowTo             = spec.slowTo,
						slowRate           = spec.slowRate,
						looped             = (spec.looped == true) or (track.Looped == true),
						condFollowup       = spec.condFollowup == true,
						aerialDive         = spec.aerialDive == true,
						lowYield           = spec.lowYield == true,
						maxUp              = spec.maxUp,
						hitTime            = now + remSec,
						bornAt             = now,
						src                = hitIdx > 1 and (spec.src .. "#H" .. hitIdx) or spec.src,
						cat                = spec.cat,
						reach              = HitLearn.reach(numId, (spec.reach or 8.5) * scaleMult),
						width              = (spec.width or 7.0) * math.max(1.0, scaleMult * 0.85),
						maxDy              = (scaleMult > 1.2) and (14.0 * scaleMult) or nil,
						shape              = spec.shape or "lane",
						resp               = runtimeUnparry and "dodge" or (spec.resp or "parry"),
						unparryable        = (spec.unparryable == true) or runtimeUnparry,
						blockBypass        = (spec.blockBypass == true) or runtimeUnparry,
						piercesBlock       = spec.piercesBlock == true,
						guardbreak         = isGb,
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
	-- ENTITY WATCHER (World.Entities + Missions + TenShadows + Workspace + Tags)
	-- ========================================================================
	local function findAnimatorsInModel(model)
		local found = {}
		local seen = {}
		local function add(a)
			if a and a:IsA("Animator") and not seen[a] then
				seen[a] = true
				found[#found + 1] = a
			end
		end
		-- Prioritize nested Beast rig first (FlyHead/Spider/Mantis/Centipede/Serpent play attacks here, NOT on root Humanoid!)
		local beastChild = model:FindFirstChild("Beast")
		if beastChild then
			local bAc = beastChild:FindFirstChildOfClass("AnimationController")
			local bHum = beastChild:FindFirstChildOfClass("Humanoid")
			if bAc then add(bAc:FindFirstChildOfClass("Animator")) end
			if bHum then add(bHum:FindFirstChildOfClass("Animator")) end
			add(beastChild:FindFirstChildOfClass("Animator"))
		end
		local hum = model:FindFirstChildOfClass("Humanoid")
		local ac  = model:FindFirstChildOfClass("AnimationController")
		if hum then add(hum:FindFirstChildOfClass("Animator")) end
		if ac then add(ac:FindFirstChildOfClass("Animator")) end
		add(model:FindFirstChildOfClass("Animator"))
		-- Check any other direct child Model with an AnimationController (e.g. Encounters / Shikigami / Rika)
		for _, ch in ipairs(model:GetChildren()) do
			if ch:IsA("Model") and ch ~= beastChild then
				local cAc = ch:FindFirstChildOfClass("AnimationController")
				if cAc then add(cAc:FindFirstChildOfClass("Animator")) end
			end
		end
		if #found == 0 then
			add(model:FindFirstChildWhichIsA("Animator", true))
		end
		return found
	end

	local detachEntity

	local function attachEntity(model)
		if not model or not model:IsA("Model") or ParryEngine.watchedEntities[model] then return end
		if model == LocalPlayer.Character then return end
		if model.Name == "MammothCopy" or model.Name == "MammothFlight" then return end

		local rec = { conns = {}, animator = nil, animators = {}, watchedContainers = {}, soloModel = nil }
		ParryEngine.watchedEntities[model] = rec

		local function bindAnimator(animator)
			if not animator or rec.animators[animator] then return end
			rec.animators[animator] = true
			rec.animator = animator
			local c = animator.AnimationPlayed:Connect(function(track)
				if not isAliveEpoch() or (not S.parry.enabled and not S.parry.showHitboxes) then return end
				-- Every play event is a new swing. A feint replays the same track in the same instant, so the
				-- old swing has to let go of the track or the real one is taken for "already answered".
				engineState.triggeredTracks[track] = nil
				local answered = {}
				for k, th in pairs(ParryEngine.activeThreats) do
					if th.track == track then
						ParryEngine.activeThreats[k] = nil
						if th.triggered then
							th.track = nil
							answered[#answered + 1] = th
						end
					end
				end
				ingestAnimationTrack(model, track, os.clock(), false)
				for _, th in ipairs(answered) do
					th.key = th.key .. "@replayed"
					ParryEngine.activeThreats[th.key] = th
				end
			end)
			rec.conns[#rec.conns + 1] = c
		end

		local function watchAnimatorContainer(container)
			if not container or rec.watchedContainers[container] then return end
			rec.watchedContainers[container] = true
			local existing = container:FindFirstChildOfClass("Animator")
			if existing then
				bindAnimator(existing)
			end
			local acConn
			acConn = container.ChildAdded:Connect(function(ch)
				if not isAliveEpoch() then return end
				if ch:IsA("Animator") then
					bindAnimator(ch)
				end
			end)
			rec.conns[#rec.conns + 1] = acConn
		end

		local function watchNestedBeast(subModel)
			if not subModel or not subModel:IsA("Model") or rec.watchedContainers[subModel] then return end
			rec.watchedContainers[subModel] = true
			local subAc = subModel:FindFirstChildOfClass("AnimationController")
			local subHum = subModel:FindFirstChildOfClass("Humanoid")
			local directAnim = subModel:FindFirstChildOfClass("Animator")
			if subAc then watchAnimatorContainer(subAc) end
			if subHum then watchAnimatorContainer(subHum) end
			if directAnim then bindAnimator(directAnim) end
			local subConn = subModel.ChildAdded:Connect(function(ch)
				if not isAliveEpoch() then return end
				if ch:IsA("Animator") then
					bindAnimator(ch)
				elseif ch:IsA("AnimationController") or ch:IsA("Humanoid") then
					watchAnimatorContainer(ch)
				end
			end)
			rec.conns[#rec.conns + 1] = subConn
		end

		local function watchSoloBody(objVal)
			if not objVal or not objVal:IsA("ObjectValue") then return end
			local function syncSolo()
				local prev = rec.soloModel
				local cur = (objVal.Value and objVal.Value:IsA("Model")) and objVal.Value or nil
				if prev and prev ~= cur then
					detachEntity(prev)
				end
				rec.soloModel = cur
				if cur then attachEntity(cur) end
			end
			syncSolo()
			local vc = objVal:GetPropertyChangedSignal("Value"):Connect(function()
				if isAliveEpoch() then syncSolo() end
			end)
			rec.conns[#rec.conns + 1] = vc
		end

		-- Bind ALL existing Animators (root Humanoid + nested Beast/AnimationController) — NEVER stop at empty root Humanoid!
		for _, a in ipairs(findAnimatorsInModel(model)) do
			bindAnimator(a)
		end
		local hum = model:FindFirstChildOfClass("Humanoid")
		local ac  = model:FindFirstChildOfClass("AnimationController")
		if hum then watchAnimatorContainer(hum) end
		if ac then watchAnimatorContainer(ac) end
		local beastChild = model:FindFirstChild("Beast")
		if beastChild and beastChild:IsA("Model") then
			watchNestedBeast(beastChild)
		end

		watchSoloBody(model:FindFirstChild("RikaSoloBody"))

		-- Unconditionally catch late-attached Beast rigs, AnimationControllers, and Animators (even when root Humanoid exists!)
		local childConn = model.ChildAdded:Connect(function(ch)
			if not isAliveEpoch() then return end
			if ch:IsA("Animator") then
				bindAnimator(ch)
			elseif ch:IsA("Humanoid") or ch:IsA("AnimationController") then
				watchAnimatorContainer(ch)
			elseif ch:IsA("Model") and (ch.Name == "Beast" or ch:FindFirstChildOfClass("AnimationController") ~= nil) then
				watchNestedBeast(ch)
			end
			if ch.Name == "RikaSoloBody" and ch:IsA("ObjectValue") then
				watchSoloBody(ch)
			end
		end)
		rec.conns[#rec.conns + 1] = childConn
		rec.bindAnimator = bindAnimator
		rec.watchNestedBeast = watchNestedBeast
	end

	detachEntity = function(model)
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
				regConn(folder.DescendantRemoving:Connect(function(d)
					if d:IsA("Model") and ParryEngine.watchedEntities[d] then
						detachEntity(d)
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

		for _, tagName in ipairs(WATCH_TAGS) do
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
			regConn(CollectionService:GetInstanceRemovedSignal(tagName):Connect(function(inst)
				if inst:IsA("Model") and not inst.Parent then
					detachEntity(inst)
				end
			end))
		end

		local world = Workspace:FindFirstChild("World")
		if world then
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

		local function maybeAttachWorkspaceModel(ch)
			if not ch:IsA("Model") or ch == LocalPlayer.Character then return end
			if ch.Name == "MammothCopy" or ch.Name == "MammothFlight" then return end
			if ch.Name:find("Rika", 1, true)
				or ch.Name:find("Mahoraga", 1, true)
				or ch.Name:find("Nue", 1, true)
				or ch:FindFirstChildOfClass("Humanoid")
				or ch:FindFirstChildOfClass("AnimationController")
			then
				attachEntity(ch)
			end
		end

		-- Scan existing top-level Workspace models on startup (catches already-spawned Rika/summons!)
		for _, ch in ipairs(Workspace:GetChildren()) do
			maybeAttachWorkspaceModel(ch)
		end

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
			else
				maybeAttachWorkspaceModel(ch)
			end
		end))
		regConn(Workspace.ChildRemoved:Connect(function(ch)
			if ch:IsA("Model") and ParryEngine.watchedEntities[ch] then
				detachEntity(ch)
			end
		end))
	end

	-- ========================================================================
	-- DOMAIN RADIUS LOOKUP & HOLLOW NUKE REMOTE LISTENER
	-- ========================================================================
	local function getLiveDomainRadius(attacker, fallbackRadius)
		local world = Workspace:FindFirstChild("World")
		local domains = world and world:FindFirstChild("Domains")
		if not domains then return fallbackRadius end
		local attRoot = attacker and GameAdapter.getModelRoot(attacker)
		local attPos = attRoot and attRoot.Position
		for _, dom in ipairs(domains:GetChildren()) do
			local r = tonumber(dom:GetAttribute("Radius"))
			if r and r > 10 then
				local center = dom:GetAttribute("Center")
				if (not attPos) or (typeof(center) == "Vector3" and (center - attPos).Magnitude <= 35) then
					return r
				end
			end
		end
		return fallbackRadius
	end

	local function bindHollowNukeRemote()
		local rem = ReplicatedStorage:FindFirstChild("HollowNukeFX")
		if not rem or not rem:IsA("RemoteEvent") then return end
		regConn(rem.OnClientEvent:Connect(function(action, payload)
			if not isAliveEpoch() or (not S.parry.enabled and not S.parry.showHitboxes) then return end
			ClientCtx.elevateThread()
			if action == "Stop" then
				ParryEngine.activeThreats["HOLLOW_NUKE"] = nil
				return
			end
			if action ~= "Cast" or type(payload) ~= "table" or not S.parry.parryAoE then return end
			local myChar = LocalPlayer.Character
			if payload.Caster == myChar or payload.Character == myChar then return end
			local center = payload.Center or payload.Origin
			if typeof(center) ~= "Vector3" then return end
			local timing = type(payload.Timing) == "table" and payload.Timing or nil
			local boomAt = timing and tonumber(timing.BoomAt) or 2.2
			local radius = tonumber(payload.Radius) or 65.0
			local now = os.clock()
			ParryEngine.activeThreats["HOLLOW_NUKE"] = {
				id                 = newThreatId(),
				key                = "HOLLOW_NUKE",
				replKey            = "HollowNukeFX",
				channel            = "REPL_AOE",
				attacker           = payload.Caster or payload.Character,
				attName            = (payload.Caster and payload.Caster.Name) or "Limitless",
				entityCat          = "unknown",
				origin             = center,
				dir                = Vector3.new(0, 0, -1),
				hitTime            = now + math.clamp(boomAt, 0.25, 6.0),
				bornAt             = now,
				hitTimeLockedByRepl = true,
				src                = "Limitless:HollowNuke",
				reach              = radius,
				width              = radius,
				shape              = "circle",
				resp               = "dodge",
				unparryable        = true,
				blockBypass        = true,
				preferLateral      = true,
				jitterSec          = sampleJitterSec(),
			}
		end))
	end

	-- ========================================================================
	-- VISUALPACKET & COMBATFEEDBACK LISTENERS (Channel B + Outcomes)
	-- ========================================================================
	local function extractOriginAndDir(props, attacker, bodyModel, myPos)
		local attRoot = (bodyModel and GameAdapter.getModelRoot(bodyModel))
			or (attacker and GameAdapter.getModelRoot(attacker))
		-- If attacker has an active RikaSoloBody, prefer RikaSoloBody root for Rika packets
		if (not bodyModel) and attacker then
			local soloVal = attacker:FindFirstChild("RikaSoloBody")
			if soloVal and soloVal:IsA("ObjectValue") and soloVal.Value and soloVal.Value:IsA("Model") then
				-- caller passes useSoloRoot if needed via origin override
			end
		end

		local origin, live = nil, false
		for _, k in ipairs({ "Origin", "From", "Start", "Muzzle", "At", "Position", "Center", "Spot", "C" }) do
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
		if not origin and attRoot then
			origin = attRoot.Position
			-- the packet names no place, so the attack starts wherever the attacker is by then
			live = attacker ~= nil and attRoot == GameAdapter.getModelRoot(attacker)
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
		live = live and dir == nil
		if not dir and attRoot then
			dir = attRoot.CFrame.LookVector
		end
		if not dir and origin and myPos and (myPos - origin).Magnitude > 0.2 then
			dir = (myPos - origin).Unit
		end
		return origin, dir, inferredSpeed, live
	end

	local function captureForensicSnapshot(myPos)
		local snap = { nearbyAnims = {}, recentPackets = {} }
		if myPos then
			for model, rec in pairs(ParryEngine.watchedEntities) do
				if model and model.Parent and rec.animators then
					local root = GameAdapter.getModelRoot(model)
					local d = root and (root.Position - myPos).Magnitude or 999
					if d <= 58 then
						for animator in pairs(rec.animators) do
							if animator and animator.Parent then
								local okT, tracks = pcall(animator.GetPlayingAnimationTracks, animator)
								if okT and type(tracks) == "table" then
									for _, tr in ipairs(tracks) do
										local aid = AnimCatalog.extractId(tr.Animation and tr.Animation.AnimationId)
										if aid and not AnimCatalog.isNonThreat(aid) then
											local sp = AnimCatalog.getAttack(aid)
											local pName = tostring(tr.Priority and tr.Priority.Name or "")
											local isAmbient = (sp == nil) and (pName == "Idle" or pName == "Core" or pName == "Movement")
											if not isAmbient then
												snap.nearbyAnims[#snap.nearbyAnims + 1] = {
													att  = model.Name,
													dist = round1(d),
													id   = aid,
													src  = sp and sp.src or "unknown",
													tPos = math.floor((tonumber(tr.TimePosition) or 0) * 1000 + 0.5) / 1000,
													len  = math.floor((tonumber(tr.Length) or 0) * 1000 + 0.5) / 1000,
													spd  = round1(tonumber(tr.Speed) or 1),
													prio = pName,
												}
												if #snap.nearbyAnims >= 8 then break end
											end
										end
									end
								end
							end
							if #snap.nearbyAnims >= 8 then break end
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

	local function recordServerOutcome(kind, attName, note)
		local now = os.clock()
		engineState.lastOutcomeClock = now
		if kind == "PERFECT_PARRY" then
			Telemetry.stats.perfectParry = (Telemetry.stats.perfectParry or 0) + 1
			GameAdapter.markPerfectParry(now)
		elseif kind == "PARRY" then
			Telemetry.stats.parry = Telemetry.stats.parry + 1
			GameAdapter.onParryOutcome(now)
		elseif kind == "PERFECT_DODGE" then
			Telemetry.stats.perfectDodge = Telemetry.stats.perfectDodge + 1
			GameAdapter.onPerfectDodgeOutcome(now)
		elseif kind == "BLOCK" then
			Telemetry.stats.block = Telemetry.stats.block + 1
			GameAdapter.serverParryReadyAt = 0
		elseif kind == "GUARDBREAK" then
			Telemetry.stats.guardbreak = Telemetry.stats.guardbreak + 1
			engineState.comboHits, engineState.lastHitAt = 2, now
			GameAdapter.onHitOutcome(now)
		elseif kind == "HIT" then
			Telemetry.stats.hit = Telemetry.stats.hit + 1
			engineState.comboHits = (now - (engineState.lastHitAt or 0)) < 1.2 and (engineState.comboHits or 0) + 1 or 1
			engineState.lastHitAt = now
			GameAdapter.onHitOutcome(now)
		end

		local last = ParryEngine.lastAction
		local deltaMs, defSeq, matchedSrc = nil, nil, nil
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
				for _, th in pairs(ParryEngine.activeThreats) do
					if th.attName == attName then
						note = ("%s, %s: %s"):format(tostring(note), tostring(th.src), th.triggered and "triggered" or tostring(th.lastGateReason or "no candidate"))
					end
				end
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

	-- Merge parent spec defaults with per-Index branch overrides cleanly
	local function resolveBranchSpec(baseSpec, props)
		local cur = baseSpec
		if cur.byKind then
			cur = props.Kind and cur.byKind[props.Kind] or nil
			if not cur then return nil end
		end
		if not cur.branches then
			return cur, false
		end
		local idx = props.Index
		local br = (idx ~= nil and cur.branches[idx]) or cur.branches._default
		if not br then
			return nil, true
		end
		if br.kind == "ignore" or br.kind == "cancel" or br.kind == "counter" then
			return br, true
		end
		local merged = {}
		for k, v in pairs(cur) do
			if k ~= "branches" and k ~= "byKind" then
				merged[k] = v
			end
		end
		for k, v in pairs(br) do
			merged[k] = v
		end
		return merged, true
	end

	local function spawnProjectileRecord(key, spec, props, attacker, entityCat, origin, dir, speed, maxRange, radius, preElapsed, now, replId, delayOffset)
		local pId = newThreatId()
		local runtimeUnparry = hasRuntimeUnparryable(attacker, props)
		local isUnparry = (spec.unparryable == true) or runtimeUnparry
		local isGb = (spec.guardbreak == true) or (props.Heavy == true) or (props.Power == true)
		local isBb = (spec.blockBypass == true) or isUnparry or (props.Chain == true) or (props.BlockBypass == true)
		local grav = tonumber(props.Gravity) or spec.gravity or 0
		local bornOffset = (tonumber(delayOffset) or 0) - preElapsed
		ParryEngine.activeProjectiles[pId] = {
			id            = pId,
			replKey       = key,
			replId        = replId,
			attacker      = attacker,
			attName       = attacker and attacker.Name or (spec.src or key),
			entityCat     = entityCat,
			src           = spec.src or key,
			origin        = origin,
			dir           = dir.Unit,
			speed         = math.max(tonumber(speed) or 145, 5),
			maxRange      = math.max(tonumber(maxRange) or 120, 4),
			radius        = math.max(tonumber(radius) or 4.5, 1.5),
			gravity       = grav,
			accel         = spec.accel,
			accelStart    = spec.accelStart,
			tallCylinder  = spec.tallCylinder == true,
			t0CompSec     = preElapsed,
			bornAt        = now + bornOffset,
			expireAt      = now + math.max(0, bornOffset) + math.clamp((maxRange / math.max(speed, 20)) + 0.55, 0.40, 5.0),
			resp          = isUnparry and "dodge" or (spec.resp or "parry"),
			unparryable   = isUnparry,
			blockBypass   = isBb,
			guardbreak    = isGb,
			preferLateral = (spec.preferLateral == true) or isUnparry,
			homing        = (spec.homing == true) or (props.Seek ~= nil),
			homingTarget  = props.Seek or props.Target or props.Victim or nil,
			jitterSec     = sampleJitterSec(),
		}
		return pId
	end

	local function spawnTimedThreat(key, spec, props, attacker, entityCat, origin, dir, delaySec, reach, width, shape, preElapsed, now, subKey, forceLockedOnMe)
		local runtimeUnparry = hasRuntimeUnparryable(attacker, props)
		local isUnparry = (spec.unparryable == true) or runtimeUnparry
		local isBb = (spec.blockBypass == true) or isUnparry or (props.BlockBypass == true)
		local replId = props.Id or props.Bud
		local idPart = (replId ~= nil) and (":" .. tostring(replId)) or ""
		local subStr = tostring(subKey or props.Index or "0")
		local tKey = ("REPL:%s:%s:%s%s"):format(instUid(attacker or origin or key), key, subStr, idPart)
		local adjDelay = math.max(0.01, (tonumber(delaySec) or 0.15) - preElapsed)
		local newHitTime = now + adjDelay

		-- One rush = one threat: Go refines Start unless Start is already being answered
		if spec.rushLead then
			tKey = ("REPL:%s:%s%s"):format(instUid(attacker or key), key, idPart)
			local old = ParryEngine.activeThreats[tKey]
			if old and old.triggered and (now - (old.triggeredAt or 0)) <= 0.38 then return end
		end

		-- Spatial dedup for attackerless Shadows:Erupt vs nearby GreatSerpent:Emerge ANIM threat
		if key == "Abilities/Ten-Shadows/Shadows" and subStr == "Erupt" and origin then
			local lastE = engineState.lastSerpentErupt
			if lastE and (now - lastE.at) <= 0.48 and (lastE.pos - origin).Magnitude <= 14.0 then
				return
			end
			for oldK, th in pairs(ParryEngine.activeThreats) do
				if not th.canceled and (th.animId == "79138643787628" or (th.attName and th.attName:find("GreatSerpent", 1, true))) then
					local thPos = th.origin
					if not thPos and th.attacker then
						local r = GameAdapter.getModelRoot(th.attacker)
						thPos = r and r.Position or nil
					end
					if thPos and (thPos - origin).Magnitude <= 14.0 then
						if th.triggered and (now - (th.triggeredAt or 0)) <= 0.48 then
							return
						end
						ParryEngine.activeThreats[oldK] = nil
					end
				end
			end
		end

		-- Multi-phase same-skill deduplication (e.g. Katana:Heavy Start -> Step, Axe:Heavy Start -> Glint -> Step)
		-- Preserve multi-object subKeys (B1..Bn, Root1..n, FR1..n, CR1..n, CL1..n) and distinct replId instances.
		local isMultiObjSub = (subStr:match("^[A-Z]+%d+$") ~= nil) or (subStr:match("^Root%d+$") ~= nil)
		if attacker ~= nil and replId == nil and not isMultiObjSub then
			local lastTr = engineState.lastTriggeredBy[attacker]
			if lastTr and (now - lastTr.at) <= 0.35 and math.abs((lastTr.hitTime or now) - newHitTime) <= 0.28 then
				if lastTr.replKey == key or (spec.kind == "melee_tele" and (not isUnparry) and (not spec.isGrab)) then
					return
				end
			end
			for oldK, th in pairs(ParryEngine.activeThreats) do
				if oldK ~= tKey and not th.canceled and th.attacker == attacker and th.replKey == key and th.replId == nil then
					if th.triggered and (now - (th.triggeredAt or 0)) <= 0.38 then
						return
					end
					ParryEngine.activeThreats[oldK] = nil
				end
			end
		end

		ParryEngine.activeThreats[tKey] = {
			id                  = newThreatId(),
			key                 = tKey,
			replKey             = key,
			replId              = replId,
			channel             = "REPL_" .. string.upper(spec.kind or "AOE"),
			attacker            = attacker,
			attName             = attacker and attacker.Name or (spec.src or key),
			entityCat           = entityCat,
			origin              = origin,
			dir                 = dir,
			-- Face is who a sprint slash steers at: it lands from up to 19 studs (80 recorded, live v1328)
			lockedOnMe          = (forceLockedOnMe == true) or spec.lockedOnMe or (props.Face ~= nil and props.Face == GameAdapter.getLocalCharacter()) or nil,
			hitTime             = newHitTime,
			bornAt              = now,
			t0CompSec           = preElapsed,
			hitTimeLockedByRepl = true,
			aerialDive          = spec.aerialDive == true,
			lowYield            = spec.lowYield == true,
			groundOnly          = spec.groundOnly == true,
			src                 = (subKey or props.Index) and ((spec.src or key) .. ":" .. tostring(subKey or props.Index)) or (spec.src or key),
			reach               = reach,
			width               = width,
			shape               = shape,
			resp                = isUnparry and "dodge" or (spec.resp or "parry"),
			unparryable         = isUnparry,
			blockBypass         = isBb,
			guardbreak          = (spec.guardbreak == true) or (props.Heavy == true),
			isGrab              = spec.isGrab == true,
			preferLateral       = (spec.preferLateral == true) or (spec.kind == "beam" and isUnparry),
			jitterSec           = sampleJitterSec(),
		}
	end

	-- Specialized handlers for multi-object / non-uniform Replicator branches
	-- Returns true if the packet was completely handled by the special handler.
	local function handleSpecialBranch(key, spec, props, attacker, bodyModel, entityCat, myChar, myHrp, now)
		local sp = spec.special
		if not sp then return false end
		local idx = props.Index
		local preElapsed = computeT0PreElapsed(props)

		if sp == "reversal_red" then
			-- Index=5 HomingRed Shift ({Id, S, V}): update dir at current pos, decrement maxRange (NEVER teleport to caster!)
			if idx == 5 then
				local v = props.V
				for _, proj in pairs(ParryEngine.activeProjectiles) do
					if proj.replKey == key and (props.Id == nil or proj.replId == props.Id) and (not attacker or proj.attacker == attacker) then
						local el = math.max(0, now - proj.bornAt)
						local curP, tr = HitboxMath.getProjectilePos(proj, el)
						proj.origin = curP
						proj.maxRange = math.max(4, proj.maxRange - tr)
						if typeof(v) == "Vector3" and v.Magnitude > 0.5 then
							proj.dir = v.Unit
							proj.speed = math.clamp(v.Magnitude, 30, 320)
						end
						proj.bornAt = now
					end
				end
				return true
			elseif idx == 3 then
				-- Index=3 Burst: if Through=true -> delayed HollowPurple Through pop (~0.52s); else cancel matching projectile
				if props.Through == true and S.parry.parryAoE then
					local pos = props.Position or props.At or props.Origin
					if typeof(pos) == "Vector3" then
						spawnTimedThreat(key, { kind = "aoe", src = "Limitless:HollowThrough", resp = "dodge", unparryable = true, preferLateral = true },
							props, attacker, entityCat, pos, Vector3.new(0, 0, -1), 0.52, 24.0, 24.0, "circle", preElapsed, now, "Through")
					end
				else
					ParryEngine.cancelAttackerThreats(attacker, key, "ReversalRed Burst", { replId = props.Id, cancelByIdOnly = (props.Id ~= nil) })
				end
				return true
			elseif idx == 2 and props.Blast == true then
				-- Point-blank / Blast instant line burst (NOT 190st/s orb)
				local origin, dir = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
				if origin and dir then
					local sc = math.max(tonumber(props.Scale) or 1, 0.1)
					local reach = tonumber(props.Range) or (math.sqrt(sc) * 22)
					spawnTimedThreat(key, { kind = "beam", src = "Limitless:RedBlast", resp = "parry", guardbreak = true },
						props, attacker, entityCat, origin, dir, 0.06, reach, 9.0, "ray", preElapsed, now, "Blast")
				end
				return true
			end
			return false
		elseif sp == "hollow_purple" then
			if idx == 3 then
				if (props.Omni == true or props.Through == true) and S.parry.parryAoE then
					local pos = props.Position or props.At or props.Origin
					if typeof(pos) == "Vector3" then
						local rad = tonumber(props.Blast) or (tonumber(props.Radius) and tonumber(props.Radius) * 2) or 26.0
						local dly = (props.Through == true) and 0.52 or 0.08
						spawnTimedThreat(key, { kind = "aoe", src = "Limitless:HollowOmni", resp = "dodge", unparryable = true, preferLateral = true },
							props, attacker, entityCat, pos, Vector3.new(0, 0, -1), dly, rad, rad, "circle", preElapsed, now, "Omni")
					end
				else
					ParryEngine.cancelAttackerThreats(attacker, key, "HollowPurple Burst", { replId = props.Id, cancelByIdOnly = (props.Id ~= nil) })
				end
				return true
			end
			return false
		elseif sp == "volcanic_bombs" then
			if not S.parry.parryAoE or type(props.Bombs) ~= "table" then return true end
			for i, b in ipairs(props.Bombs) do
				if type(b) == "table" and typeof(b.To) == "Vector3" then
					local t = math.clamp(tonumber(b.T) or 1.2, 0.15, 3.0)
					local r = math.max((tonumber(b.B) or 4.6) * 1.9, 8.0)
					spawnTimedThreat(key, spec, props, attacker, entityCat, b.To, Vector3.new(0, 0, -1), t, r, r, "circle", preElapsed, now, "B" .. i)
				end
			end
			return true
		elseif sp == "meteor_ride" then
			if not S.parry.parryAoE then return true end
			local dest = typeof(props.To) == "Vector3" and props.To or nil
			if not dest then return true end
			local dly = math.clamp(tonumber(props.Time) or spec.delay or 0.85, 0.15, 3.0)
			local rad = tonumber(props.Wide) or ((tonumber(props.R) or 6) * 3)
			spawnTimedThreat(key, spec, props, attacker, entityCat, dest, Vector3.new(0, 0, -1), dly, rad, rad, "circle", preElapsed, now, idx)
			return true
		elseif sp == "plants_roots" then
			if not S.parry.parryAoE or type(props.Points) ~= "table" then return true end
			local tell = math.clamp(tonumber(props.Tell) or 0.40, 0.08, 1.8)
			local step = math.clamp(tonumber(props.Step) or 0.04, 0.01, 0.35)
			-- They run towards us one after the other and only the one below us hits. Answering all 17 took 64 casts about
			-- 1,000 presses, 27 of them met a hit
			local nearest, nearestAt, nearestDist = nil, nil, math.huge
			for i, pt in ipairs(props.Points) do
				local at = (typeof(pt) == "Vector3" and pt) or (type(pt) == "table" and typeof(pt.At) == "Vector3" and pt.At) or nil
				local dist = at and (at - myHrp.Position).Magnitude
				if dist and dist < nearestDist then nearest, nearestAt, nearestDist = i, at, dist end
			end
			if nearest then
				spawnTimedThreat(key, spec, props, attacker, entityCat, nearestAt, Vector3.new(0, 0, -1), tell + (nearest - 1) * step, 8.5, 8.5, "circle", preElapsed, now, "Root")
			end
			return true
		elseif sp == "plants_buds" then
			if not S.parry.parryProjectiles then return true end
			local from = typeof(props.From) == "Vector3" and props.From or (attacker and GameAdapter.getModelRoot(attacker) and GameAdapter.getModelRoot(attacker).Position)
			if not from or type(props.Dirs) ~= "table" then return true end
			local spd = tonumber(props.Speed) or 90
			local rngVal = tonumber(props.Range) or 70
			for bKey, bDir in pairs(props.Dirs) do
				if typeof(bDir) == "Vector3" and bDir.Magnitude > 1e-3 then
					spawnProjectileRecord(key, spec, props, attacker, entityCat, from, bDir.Unit, spd, rngVal, 5.5, preElapsed, now, bKey, 0)
				end
			end
			return true
		elseif sp == "web_strands" then
			if not S.parry.parryProjectiles then return true end
			local spd = tonumber(props.Speed) or 175
			local rngVal = tonumber(props.Range) or 120
			if type(props.Strands) == "table" and #props.Strands > 0 then
				for i, st in ipairs(props.Strands) do
					if type(st) == "table" and typeof(st.Origin) == "Vector3" and typeof(st.Direction) == "Vector3" and st.Direction.Magnitude > 1e-3 then
						spawnProjectileRecord(key, spec, props, attacker, entityCat, st.Origin, st.Direction.Unit, spd, rngVal, 8.5, preElapsed, now, props.Id or i, tonumber(st.Delay) or 0)
					end
				end
				return true
			end
			return false
		elseif sp == "fuga_rain" then
			if props.Stage ~= "fall" or not S.parry.parryAoE or type(props.Spots) ~= "table" then return true end
			local baseFall = tonumber(props.Fall) or 0.35
			for i, spot in ipairs(props.Spots) do
				local at = (typeof(spot) == "Vector3" and spot) or (type(spot) == "table" and typeof(spot.At or spot.Position) == "Vector3" and (spot.At or spot.Position)) or nil
				local extra = (type(spot) == "table" and tonumber(spot.Delay)) or 0
				if at then
					spawnTimedThreat(key, spec, props, attacker, entityCat, at, Vector3.new(0, 0, -1), baseFall + extra, 14.0, 14.0, "circle", preElapsed, now, "FR" .. i)
				end
			end
			return true
		elseif sp == "ced_ways" then
			if not S.parry.parryProjectiles or type(props.Ways) ~= "table" then return true end
			local origin = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if not origin then return true end
			local spd = tonumber(props.Speed) or 230
			local rngVal = tonumber(props.Range) or 34
			local gap = tonumber(props.Gap) or 0.035
			for i, w in ipairs(props.Ways) do
				if typeof(w) == "Vector3" and w.Magnitude > 1e-3 then
					spawnProjectileRecord(key, spec, props, attacker, entityCat, origin, w.Unit, spd, rngVal, 3.5, preElapsed, now, props.Id, (i - 1) * gap)
				end
			end
			return true
		elseif sp == "ced_rain" then
			if not S.parry.parryAoE or type(props.Curves) ~= "table" then return true end
			local gap = tonumber(props.Gap) or 0.06
			local rad = tonumber(props.Radius) or 7.0
			local n = math.floor(#props.Curves / 3)
			for i = 1, n do
				local dest = props.Curves[i * 3]
				if typeof(dest) == "Vector3" then
					spawnTimedThreat(key, spec, props, attacker, entityCat, dest, Vector3.new(0, 0, -1), 0.30 + (i - 1) * gap, rad, rad, "circle", preElapsed, now, "CR" .. i)
				end
			end
			return true
		elseif sp == "ced_cluster" then
			if not S.parry.parryAoE or type(props.Spots) ~= "table" then return true end
			local rad = math.max(tonumber(props.Radius) or 2.6, 4.0)
			for i, pt in ipairs(props.Spots) do
				if typeof(pt) == "Vector3" then
					local dly = (type(props.Delays) == "table" and tonumber(props.Delays[i])) or 0.12
					spawnTimedThreat(key, spec, props, attacker, entityCat, pt, Vector3.new(0, 0, -1), dly, rad, rad, "circle", preElapsed, now, "CL" .. i)
				end
			end
			return true
		elseif sp == "crosses_rain" then
			if not S.parry.parryAoE then return true end
			local at = typeof(props.At) == "Vector3" and props.At or nil
			if not at then return true end
			local sky = tonumber(props.Sky) or 120
			local fall = math.max(tonumber(props.Fall) or 260, 40)
			local rad = tonumber(props.Radius) or 16.0
			spawnTimedThreat(key, spec, props, attacker, entityCat, at, Vector3.new(0, 0, -1), sky / fall, rad, rad, "circle", preElapsed, now, "Rain")
			return true
		elseif sp == "crosses_rain_steer" then
			if typeof(props.At) == "Vector3" then
				for _, th in pairs(ParryEngine.activeThreats) do
					if th.replKey == key and (props.Id == nil or th.replId == props.Id) then
						th.origin = props.At
					end
				end
			end
			return true
		elseif sp == "jacobs_ladder" then
			if props.Rain == true or not S.parry.parryAoE then return true end
			local at = typeof(props.At) == "Vector3" and props.At or nil
			if not at then return true end
			local dly = (tonumber(props.Gather) or 0.45) + (tonumber(props.Array) or 0.30) + (tonumber(props.Fall) or 0.25)
			local rad = tonumber(props.Radius) or 16.0
			spawnTimedThreat(key, spec, props, attacker, entityCat, at, Vector3.new(0, 0, -1), math.clamp(dly, 0.20, 3.0), rad, rad, "circle", preElapsed, now, "Ladder")
			return true
		elseif sp == "jacobs_ladder_steer" then
			if typeof(props.At) == "Vector3" then
				for _, th in pairs(ParryEngine.activeThreats) do
					if th.replKey == key and (not attacker or th.attacker == attacker) then
						th.origin = props.At
					end
				end
			end
			return true
		elseif sp == "pack_throw" then
			if not S.parry.parryProjectiles then return true end
			local from = typeof(props.Origin) == "Vector3" and props.Origin or (typeof(props.From) == "Vector3" and props.From)
			local targ = typeof(props.Target) == "Vector3" and props.Target or (typeof(props.To) == "Vector3" and props.To)
			if from and targ and (targ - from).Magnitude > 0.5 then
				local dur = math.clamp(tonumber(props.Time) or 0.40, 0.08, 1.5)
				local dist = (targ - from).Magnitude
				spawnProjectileRecord(key, spec, props, attacker, entityCat, from, (targ - from).Unit, dist / dur, dist + 2, 5.0, preElapsed, now, props.Id, 0)
				if props.Id ~= nil then engineState.bloodPackPos[props.Id] = targ end
			end
			return true
		elseif sp == "pack_land" then
			local pos = typeof(props.Position) == "Vector3" and props.Position or (typeof(props.At) == "Vector3" and props.At)
			if props.Id ~= nil and pos then engineState.bloodPackPos[props.Id] = pos end
			return true
		elseif sp == "pack_clench" then
			if not S.parry.parryAoE then return true end
			local pos = (props.Id ~= nil and engineState.bloodPackPos[props.Id]) or (typeof(props.Position) == "Vector3" and props.Position)
			if pos then
				local dly = math.clamp(tonumber(props.Time) or 0.09, 0.04, 0.8)
				local rad = tonumber(props.Radius) or 9.0
				spawnTimedThreat(key, spec, props, attacker, entityCat, pos, Vector3.new(0, 0, -1), dly, rad, rad, "circle", preElapsed, now, "Clench")
			end
			return true
		elseif sp == "supernova_burst" then
			if not S.parry.parryAoE then return true end
			local origin = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if origin then
				local rad = tonumber(props.Reach or props.Radius) or 54.0
				local bb = (props.Inward == true) or (props.Wings == true)
				spawnTimedThreat(key, { kind = "aoe", src = "BloodManipulation:Supernova", resp = "parry", blockBypass = bb },
					props, attacker, entityCat, origin, Vector3.new(0, 0, -1), 0.06, rad, rad, "circle", preElapsed, now, "Burst")
			end
			return true
		elseif sp == "rika_roar" then
			local origin = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if attacker then
				local solo = attacker:FindFirstChild("RikaSoloBody")
				local soloRoot = solo and solo:IsA("ObjectValue") and solo.Value and GameAdapter.getModelRoot(solo.Value)
				if soloRoot then origin = soloRoot.Position end
			end
			if not origin then return true end
			if props.Mimic ~= nil then
				if not S.parry.parryProjectiles then return true end
				local roarDly = math.clamp(tonumber(props.Roar) or 0.55, 0.2, 1.5)
				local _, dir = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
				spawnTimedThreat(key, { kind = "beam", src = "Rika:Mimic", resp = "parry" }, props, attacker, entityCat, origin, dir or Vector3.new(0, 0, -1), roarDly, 55.0, 9.0, "ray", preElapsed, now, "Mimic")
			elseif S.parry.parryAoE then
				spawnTimedThreat(key, spec, props, attacker, entityCat, origin, Vector3.new(0, 0, -1), 0.28, 12.0, 12.0, "circle", preElapsed, now, "Roar")
			end
			return true
		elseif sp == "rika_megaphone" then
			if props.Phase ~= "Hand" then return true end
			local origin, dir = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if origin and dir then
				local dly = math.clamp(tonumber(props.Time) or 0.55, 0.15, 1.8)
				spawnTimedThreat(key, spec, props, attacker, entityCat, origin, dir, dly, 42.0, 18.0, "cone", preElapsed, now, "Megaphone")
			end
			return true
		elseif sp == "sg_double" then
			if ReplicatorCatalog.victimOf(props) ~= myChar then return true end
			local origin = typeof(props.At) == "Vector3" and props.At or myHrp.Position
			local dly = math.clamp((tonumber(props.Lag) or 0) + (tonumber(props.Strike) or 0.42), 0.08, 2.5)
			spawnTimedThreat(key, spec, props, attacker, entityCat, origin, Vector3.new(0, 0, -1), dly, 14.0, 14.0, "circle", preElapsed, now, "Double")
			return true
		elseif sp == "toad_anim" then
			local mRoot = bodyModel and GameAdapter.getModelRoot(bodyModel)
			local origin = (mRoot and mRoot.Position) or (attacker and GameAdapter.getModelRoot(attacker) and GameAdapter.getModelRoot(attacker).Position)
			local _, dir = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if origin and dir then
				local fromT = tonumber(props.From) or spec.defFrom or 0.16
				local spd = math.max(tonumber(props.Speed) or spec.defSpd or 1.2, 0.3)
				local dly = math.max(0.04, ((spec.animHit or 0.40) - fromT) / spd)
				local existing = findMatchingAnimThreat(attacker, bodyModel, dly, 1.0, now)
				if existing then
					existing.hitTime = now + math.max(0.01, dly - preElapsed)
					existing.hitTimeLockedByRepl = true
					return true
				end
				spawnTimedThreat(key, spec, props, attacker, entityCat, origin, dir, dly, spec.reach or 22.0, spec.width or 7.0, "ray", preElapsed, now, idx)
			end
			return true
		elseif sp == "newshadow_draw" then
			if attacker then ParryEngine.activeCounters[attacker] = nil end
			local origin = typeof(props.Center) == "Vector3" and props.Center or extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if origin then
				local fromT = tonumber(props.From) or 0.7
				local spd = math.max(tonumber(props.Speed) or 1.1, 0.3)
				local dly = math.max(0.05, (0.758 - fromT) / spd)
				local rad = tonumber(props.Radius) or spec.radius or 14.0
				spawnTimedThreat(key, spec, props, attacker, entityCat, origin, Vector3.new(0, 0, -1), dly, rad, rad, "circle", preElapsed, now, idx)
			end
			return true
		elseif sp == "katana_heavy" then
			local dly = (props.Variant == "Iai") and 0.600 or 0.510
			local width = (props.Variant == "Iai") and 13.0 or 11.0
			local reach = (props.Variant == "Iai") and 18.0 or 11.5
			local existing = findMatchingAnimThreat(attacker, bodyModel, dly, 1.0, now)
			if existing then
				existing.hitTime = now + math.max(0.01, dly - preElapsed)
				existing.t0CompSec = preElapsed
				existing.hitTimeLockedByRepl = true
				existing.replKey = key
				return true
			end
			local origin, dir = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if origin then
				spawnTimedThreat(key, spec, props, attacker, entityCat, origin, dir, dly, reach, width, "lane", preElapsed, now, "Start")
			end
			return true
		elseif sp == "thrown_tool" then
			if idx == "Out" then
				if not S.parry.parryProjectiles then return true end
				local from = typeof(props.From) == "Vector3" and props.From or extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
				local toPos = typeof(props.To) == "Vector3" and props.To or nil
				if not from then return true end
				local dir = (toPos and (toPos - from).Magnitude > 0.2) and (toPos - from).Unit or select(2, extractOriginAndDir(props, attacker, bodyModel, myHrp.Position))
				if dir then
					local maxR = (toPos and (toPos - from).Magnitude) or tonumber(props.Range) or 46
					local spd = tonumber(props.Speed) or 150
					spawnProjectileRecord(key, spec, props, attacker, entityCat, from, dir, spd, maxR, 2.6, preElapsed, now, props.Id, 0)
					if props.Id ~= nil and toPos then engineState.thrownToolPos[props.Id] = toPos end
				end
				return true
			elseif idx == "Back" then
				if not S.parry.parryProjectiles then return true end
				local from = (typeof(props.From) == "Vector3" and props.From) or (props.Id ~= nil and engineState.thrownToolPos[props.Id])
				local attRoot = attacker and GameAdapter.getModelRoot(attacker)
				if from and attRoot and (attRoot.Position - from).Magnitude > 1.0 then
					local d = attRoot.Position - from
					spawnProjectileRecord(key, spec, props, attacker, entityCat, from, d.Unit, tonumber(props.Speed) or 190, d.Magnitude, 2.6, preElapsed, now, props.Id, 0)
				end
				return true
			end
			return false
		elseif sp == "divergent_land" then
			if props.Landed == false then
				cancelConditionalFollowups(attacker)
			end
			return true
		elseif sp == "from_to_proj" then
			if not S.parry.parryProjectiles then return true end
			local from = typeof(props.From) == "Vector3" and props.From or nil
			local toPos = typeof(props.To) == "Vector3" and props.To or nil
			if from and toPos and (toPos - from).Magnitude > 0.5 then
				local dist = (toPos - from).Magnitude
				local dur = math.clamp(tonumber(props.Time) or 0.40, 0.08, 2.5)
				spawnProjectileRecord(key, spec, props, attacker, entityCat, from, (toPos - from).Unit, dist / dur, dist + 2, spec.radius or 4.0, preElapsed, now, props.Id, 0)
			end
			return true
		elseif sp == "len_time_proj" then
			if not S.parry.parryProjectiles then return true end
			local from, dir = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if from and dir then
				local len = tonumber(props.Len) or spec.range or 60
				local dur = math.max(tonumber(props.Time) or 0.8, 0.2)
				spawnProjectileRecord(key, spec, props, attacker, entityCat, from, dir, len / dur, len, spec.radius or 9.0, preElapsed, now, props.Id, 0)
			end
			return true
		elseif sp == "maho_ritual_begin" then
			local at = typeof(props.At) == "Vector3" and props.At or (attacker and GameAdapter.getModelRoot(attacker) and GameAdapter.getModelRoot(attacker).Position)
			if props.Id ~= nil and at then
				engineState.mahoRitualPos[props.Id] = { pos = at, radius = tonumber(props.Radius) or 34.0 }
			end
			return true
		elseif sp == "maho_ritual_break" then
			if not S.parry.parryAoE then return true end
			local saved = props.Id ~= nil and engineState.mahoRitualPos[props.Id]
			local pos = (saved and saved.pos) or extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			local rad = (saved and saved.radius) or 34.0
			if pos then
				spawnTimedThreat(key, spec, props, attacker, entityCat, pos, Vector3.new(0, 0, -1), 0.18, rad, rad, "circle", preElapsed, now, "Break")
			end
			return true
		elseif sp == "shadows_zone" then
			if not S.parry.parryAoE then return true end
			local origin, dir = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if origin then
				local dly = math.clamp(tonumber(props.Time) or 0.80, 0.12, 2.5)
				if props.Shape == "cone" then
					local len = tonumber(props.Length) or 40.0
					spawnTimedThreat(key, spec, props, attacker, entityCat, origin, dir, dly, len, math.max(len * 0.45, 12.0), "cone", preElapsed, now, "Zone")
				else
					local rad = tonumber(props.Radius) or 10.0
					spawnTimedThreat(key, spec, props, attacker, entityCat, origin, dir, dly, rad, rad, "circle", preElapsed, now, "Zone")
				end
			end
			return true
		elseif sp == "toji_swap" then
			if attacker then engineState.lastTojiSwap[attacker] = now end
			return true
		elseif sp == "thousand_miles_start" then
			local origin = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if attacker then
				engineState.lastTmStart[attacker] = { at = now, pos = origin }
			end
			-- Cancel any duplicate short PiercingOx:Lane strip (Len<=30) emitted 0-150ms earlier by Toji's ThousandMiles:Heavy!
			for tk, th in pairs(ParryEngine.activeThreats) do
				if th.replKey == "Abilities/Ten-Shadows/PiercingOx"
					and (th.reach or 90) <= 30
					and (now - (th.bornAt or 0)) <= 0.18
					and ((not origin) or (not th.origin) or (th.origin - origin).Magnitude <= 14)
				then
					th.canceled = true
					ParryEngine.activeThreats[tk] = nil
				end
			end
			return true
		elseif sp == "piercing_ox_lane" then
			-- Suppress Toji's short ThousandMiles:Heavy red floor strip (Len=20) reused from PiercingOx:Lane
			local laneLen = tonumber(props.Len or props.Range) or 90
			if laneLen <= 30 then
				local fromPos = typeof(props.From) == "Vector3" and props.From or nil
				for _, rec in pairs(engineState.lastTmStart) do
					if (now - (rec.at or 0)) <= 0.30 and ((not fromPos) or (not rec.pos) or (rec.pos - fromPos).Magnitude <= 14) then
						return true
					end
				end
				for _, th in pairs(ParryEngine.activeThreats) do
					if not th.canceled and th.animId == "81118066680964" then
						local aRoot = th.attacker and GameAdapter.getModelRoot(th.attacker)
						if (not fromPos) or (not aRoot) or (aRoot.Position - fromPos).Magnitude <= 14 then
							return true
						end
					end
				end
			end
			return false
		elseif sp == "insects_step" then
			-- Update live swarm positions from Props.Points if present
			if type(props.Points) == "table" and #props.Points > 0 then
				local pt = props.Points[1]
				local pos = (typeof(pt) == "Vector3" and pt) or (type(pt) == "table" and typeof(pt.V) == "Vector3" and pt.V)
				if pos then
					for _, proj in pairs(ParryEngine.activeProjectiles) do
						if proj.replKey == key and (props.Id == nil or proj.replId == props.Id) then
							proj.origin = pos
							local toMe = myHrp.Position - pos
							if toMe.Magnitude > 0.5 then proj.dir = toMe.Unit end
							proj.bornAt = now
						end
					end
				end
			end
			return true
		end
		return false
	end

	function ParryEngine.handleVisualPacket(packet)
		if type(packet) ~= "table" then return end
		local visualMod = packet.Visual
		local props = type(packet.Props) == "table" and packet.Props or {}
		local key = ReplicatorCatalog.keyOf(visualMod)
		if not key then return end

		local myChar, myHrp = GameAdapter.getLocalCharacter()
		local baseSpec = ReplicatorCatalog.SPECS[key]
		if not baseSpec or baseSpec.kind == "ignore" then return end
		if props.Index == "Summon" and myChar and props.Caster == myChar and type(props.Skill) == "string" then
			ParryEngine.ownSummonUntil[props.Skill:gsub(" ", ""):sub(1, 6)] = os.clock() + 8
		end

		-- 1. Server combat outcomes (Parry, GuardFX Perfect, PerfectDodge, Hits/Block/Guardbreak)
		if baseSpec.kind == "outcome" then
			if key == "Combat/Hits" or key == "Combat/Parry" then
				HitLearn.hitLanded(props.Attacker or props.Enemy, props.Character, os.clock())
			end
			if not myChar then return end
			if key == "Combat/GuardFX" then
				if props.Character == myChar and props.Index == "Perfect" then
					local enemyName = (typeof(props.Enemy) == "Instance" and props.Enemy.Name) or "?"
					recordServerOutcome("PERFECT_PARRY", enemyName, "VisualPacket Combat/GuardFX Perfect")
				end
			elseif key == "Combat/Parry" then
				if props.Character == myChar then
					local enemyInst = (typeof(props.Enemy) == "Instance" and props.Enemy) or nil
					if enemyInst then cancelConditionalFollowups(enemyInst) end
					recordServerOutcome("PARRY", enemyInst and enemyInst.Name or "?", "VisualPacket Combat/Parry")
					if enemyInst then ParryEngine.staggeredUntil[enemyInst] = os.clock() + 0.4 end
				end
			elseif key == "Combat/PerfectDodge" then
				if props.Character == myChar then
					recordServerOutcome("PERFECT_DODGE", "?", "VisualPacket Combat/PerfectDodge")
				end
			elseif key == "Combat/Hits" then
				if props.Character == myChar then
					local attInst = (typeof(props.Attacker) == "Instance" and props.Attacker) or nil
					local attName = attInst and attInst.Name or "?"
					local hType = tostring(props.Type or "Blunt")
					if hType == "BluntBlock" or hType == "SlashBlock" then
						if attInst then cancelConditionalFollowups(attInst) end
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
		if ReplicatorCatalog.isSelfAuthored(props, myChar, LocalPlayer.UserId) then return end

		local attacker = ReplicatorCatalog.attackerOf(props)
		local bodyModel = ReplicatorCatalog.bodyOf(props)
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
			if #rp > 16 then table.remove(rp, 1) end
		end

		local entityCat = "unknown"
		if attacker then
			local cat, allowed = ParryEngine.classifyEntity(attacker, true)
			if not allowed then return end
			entityCat = cat
		end

		-- 2. Feint handling
		if baseSpec.kind == "feint" or key == "Combat/Feint" then
			if attacker then
				ParryEngine.cancelAttackerThreats(attacker, nil, "Combat/Feint", { bornBefore = os.clock() - 0.06 })
			end
			return
		end

		-- Resolve per-Index branch or byKind spec
		local spec, fromBranch = resolveBranchSpec(baseSpec, props)
		local now = os.clock()
		local idx = props.Index

		-- Universal cancel / branch cancel / legacy endIdx
		if spec and spec.kind == "counter" then
			if attacker then
				if spec.clear then
					ParryEngine.activeCounters[attacker] = nil
				else
					ParryEngine.activeCounters[attacker] = now + (tonumber(props.Time) or spec.duration or 1.2)
				end
			end
			return
		end
		if spec and spec.clearCounter and attacker then
			ParryEngine.activeCounters[attacker] = nil
		end
		if key == "Combat/ChargedPunch" and attacker then
			ParryEngine.chargingUntil[attacker] = props.Index == "Charge" and now + 1.2 or nil
		end
		-- Ogi's first swing after Surge broke guard on every block (8 recorded, 0.4 to 3.7 s later), a parry works
		if key == "Bosses/Ogi" and attacker and (props.Index == "Surge" or props.Index == "SurgeHit") then
			ParryEngine.burningBladeUntil[attacker] = props.Index == "Surge" and now + 4.5 or nil
		end
		if spec and spec.kind == "ignore" then
			if spec.special then
				handleSpecialBranch(key, spec, props, attacker, bodyModel, entityCat, myChar, myHrp, now)
			end
			return
		end
		if spec and spec.kind == "cancel" then
			ParryEngine.cancelAttackerThreats(attacker, key, ("Branch Cancel=%s"):format(tostring(idx)), {
				replId = props.Id or props.Bud,
				cancelByIdOnly = spec.cancelByIdOnly == true,
				cancelWindupOnly = spec.cancelWindupOnly == true,
				cancelTrackFollowups = spec.cancelTrackFollowups == true,
			})
			return
		end
		if not fromBranch then
			if baseSpec.windupCancelIdx and idx ~= nil and baseSpec.windupCancelIdx[idx] == true then
				if attacker then
					ParryEngine.cancelAttackerThreats(attacker, key, ("WindupCancel=%s"):format(tostring(idx)), { cancelWindupOnly = true })
				end
				return
			end
			if ReplicatorCatalog.isUniversalCancel(props) or (baseSpec.endIdx and idx ~= nil and baseSpec.endIdx[idx] == true) then
				ParryEngine.cancelAttackerThreats(attacker, key, ("End/Cancel=%s"):format(tostring(idx)), {
					replId = props.Id or props.Bud,
					cancelByIdOnly = (props.Id ~= nil or props.Bud ~= nil) and (attacker == nil or key == "Weapons/Bow/Arrow" or key == "Weapons/ThrownTool"),
				})
				return
			end
		elseif ReplicatorCatalog.isUniversalCancel(props) then
			ParryEngine.cancelAttackerThreats(attacker, key, ("UniversalCancel=%s"):format(tostring(idx)), {
				replId = props.Id or props.Bud,
				cancelByIdOnly = (attacker == nil and (props.Id ~= nil or props.Bud ~= nil)),
			})
			return
		end

		if not spec then return end
		if spec.leave and attacker then
			ParryEngine.dangerZones[attacker] = { till = now + spec.leave, radius = spec.radius }
		end
		if spec.requirePropTrue and props[spec.requirePropTrue] ~= true then return end
		if spec.ignoreIfPropTrue and props[spec.ignoreIfPropTrue] == true then return end
		if spec.onlyIfVictim and ReplicatorCatalog.victimOf(props) ~= myChar then return end
		if spec.ignoreWallHit and props.Normal ~= nil and props.Body == nil and props.Victim ~= myChar then
			if spec.snapLockon and attacker then
				ParryEngine.activeThreats[("LOCK:%s:%s"):format(instUid(attacker), spec.snapLockon)] = nil
			end
			return
		end
		if spec.snapLockon and attacker then
			ParryEngine.activeThreats[("LOCK:%s:%s"):format(instUid(attacker), spec.snapLockon)] = nil
			-- The shot arrives together with the hit its aim announced (5 of 5 on Toji), so that one was answered already
			-- and another press would only waste the next parry
			if now - (engineState.lastLockonBy[attacker] or 0) < 0.7 then return end
		end

		-- Special multi-object / custom prop dispatch
		if spec.special and handleSpecialBranch(key, spec, props, attacker, bodyModel, entityCat, myChar, myHrp, now) then
			return
		end

		local preElapsed = computeT0PreElapsed(props)
		local runtimeUnparry = hasRuntimeUnparryable(attacker, props)

		-- 3. Ranged Target Lock-On (Bow/Target, Glock/Target)
		if spec.kind == "lockon" then
			if not S.parry.parryProjectiles then return end
			local targetsMe = (props.Victim == myChar) or (props.Target == myChar)
			if not targetsMe then
				local atPos = (typeof(props.At) == "Vector3" and props.At) or (typeof(props.At) == "Instance" and props.At:IsA("BasePart") and props.At.Position) or nil
				if atPos then targetsMe = ((atPos - myHrp.Position).Magnitude <= 6.5) end
			end
			if not targetsMe then return end

			local lockDelay = math.clamp(tonumber(props.Time) or spec.defaultTime or 0.25, 0.06, 2.0)
			if spec.flightSpeed and attacker then
				local attRoot = GameAdapter.getModelRoot(attacker)
				if attRoot then
					local d = (myHrp.Position - attRoot.Position).Magnitude
					lockDelay = lockDelay + math.clamp(d / spec.flightSpeed, 0, 1.2)
				end
			end
			-- NEVER merge Weapons/Glock/Target into a paused Glock ANIM track (spd=0 freezes skipPaused until eta=-14ms!).
			-- Instead, cancel & suppress any competing ranged ANIM track for this attacker and own timing cleanly via LOCKON!
			if attacker then
				engineState.lastLockonBy[attacker] = now
				for ak, ath in pairs(ParryEngine.activeThreats) do
					if not ath.canceled and ath.attacker == attacker and ath.channel == "ANIM"
						and (ath.cat == "weapon_ranged" or ath.cat == "skill_ranged" or (ath.src and (ath.src:find("Glock", 1, true) or ath.src:find("DualPistols", 1, true) or ath.src:find("Bow", 1, true))))
					then
						if ath.track and not ath.looped then
							local tm = engineState.triggeredTracks[ath.track]
							if not tm then tm = {}; engineState.triggeredTracks[ath.track] = tm end
							tm[ath.hitIndex or 1] = true
						end
						ath.canceled = true
						ParryEngine.activeThreats[ak] = nil
					end
				end
			end

			local tKey = ("LOCK:%s:%s"):format(instUid(attacker or key), key)
			ParryEngine.activeThreats[tKey] = {
				id                  = newThreatId(),
				key                 = tKey,
				replKey             = key,
				channel             = "LOCKON",
				attacker            = attacker,
				attName             = attacker and attacker.Name or spec.src,
				entityCat           = entityCat,
				hitTime             = now + lockDelay,
				bornAt              = now,
				hitTimeLockedByRepl = true,
				lockedOnMe          = true,
				src                 = spec.src or key,
				reach               = spec.range or 120,
				width               = (spec.radius or 4.5) * 2,
				shape               = "lockon",
				resp                = runtimeUnparry and "dodge" or (spec.resp or "parry"),
				unparryable         = (spec.unparryable == true) or runtimeUnparry,
				guardbreak          = (props.Heavy == true) or (props.Power == true),
				jitterSec           = sampleJitterSec(),
			}
			return
		end

		-- 4. 3D Moving Projectiles
		if spec.kind == "projectile" then
			if not S.parry.parryProjectiles then return end
			local isWindup = (spec.isWindup == true) or (spec.windupIdx and idx ~= nil and spec.windupIdx[idx] ~= nil)
			local isSteer  = (spec.isSteer == true) or (spec.steerIdx and idx ~= nil and spec.steerIdx[idx] == true)
			local isLaunch = (spec.isLaunch == true)
				or (spec.launchIdx and idx ~= nil and spec.launchIdx[idx] == true)
				or (idx == nil and spec.defaultLaunch == true)

			local origin, dir, velSpeed, live = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if not origin then return end

			if key == "Abilities/Technique-Extinguishment/Angel/Judgement" and idx == "Build" and attacker and tonumber(props.Scale) then
				engineState.judgementScale[attacker] = tonumber(props.Scale)
			end

			if isWindup and not isLaunch then
				local baseWindup = (spec.timeField and tonumber(props[spec.timeField]))
					or tonumber(props.Windup or props.Release or props.Blow or props.Charge or props.Build or props.Launch or props.Time)
					or (spec.windupIdx and idx ~= nil and tonumber(spec.windupIdx[idx]))
					or tonumber(spec.delay) or 0.40
				-- Flood Charge uses Clasp + Hold + Kick
				if props.Clasp or props.Hold or props.Kick then
					baseWindup = (tonumber(props.Clasp) or 0.36) + (tonumber(props.Hold) or 0.16) + (tonumber(props.Kick) or 0.06)
				end
				local wReach = tonumber(spec.windupReach) or 16
				local distNow = (origin - myHrp.Position).Magnitude
				if distNow <= wReach then
					local flightAdd = (distNow > 6) and (distNow / math.max(tonumber(spec.speed) or 165, 60)) or 0
					local wDelay = math.clamp(baseWindup + flightAdd - preElapsed, 0.05, 2.2)
					local tKey = ("PWIND:%s:%s"):format(instUid(attacker or origin), key)
					ParryEngine.activeThreats[tKey] = {
						id                  = newThreatId(),
						key                 = tKey,
						replKey             = key,
						channel             = "REPL_WINDUP",
						attacker            = attacker,
						attName             = attacker and attacker.Name or (spec.src or key),
						entityCat           = entityCat,
						origin              = not live and origin or nil,
						dir                 = not live and dir or nil,
						maxDy               = wReach > 24 and wReach or nil,
						hitTime             = now + wDelay,
						bornAt              = now,
						t0CompSec           = preElapsed,
						hitTimeLockedByRepl = true,
						-- casters turn to us while charging: two live hits began with their back to us
						lockedOnMe          = live and wReach > 24 and npcIsAfterMe(attacker),
						src                 = (spec.src or key) .. ":Charge",
						lowYield            = spec.lowYield == true,
						reach               = math.max(wReach, 14),
						width               = math.max((spec.radius or 4.5) * 2.2, 9.0),
						shape               = (wReach > 24) and "cone" or "ray",
						resp                = (spec.unparryable or runtimeUnparry) and "dodge" or (spec.resp or "parry"),
						unparryable         = (spec.unparryable == true) or runtimeUnparry,
						blockBypass         = (spec.blockBypass == true) or (spec.unparryable == true) or runtimeUnparry,
						guardbreak          = spec.guardbreak == true,
						preferLateral       = spec.preferLateral == true,
						jitterSec           = sampleJitterSec(),
					}
				end
				return
			end

			if isSteer then
				local updated = false
				for _, proj in pairs(ParryEngine.activeProjectiles) do
					if proj.replKey == key and (not attacker or proj.attacker == attacker)
						and (props.Id == nil or proj.replId == props.Id) and not proj.triggered
					then
						local el = math.max(0, now - proj.bornAt)
						local _, tr = HitboxMath.getProjectilePos(proj, el)
						if typeof(props.Origin) == "Vector3" then proj.origin = props.Origin end
						if typeof(props.Direction) == "Vector3" and props.Direction.Magnitude > 1e-3 then
							proj.dir = props.Direction.Unit
						elseif dir then
							proj.dir = dir
						end
						if tonumber(props.Range) then
							proj.maxRange = tonumber(props.Range)
						else
							proj.maxRange = math.max(4, proj.maxRange - tr)
						end
						if tonumber(props.Speed) and tonumber(props.Speed) > 1 then
							proj.speed = tonumber(props.Speed)
						end
						proj.bornAt = now
						updated = true
					end
				end
				if updated then return end
			end

			if (isLaunch or isSteer) and dir then
				if attacker then
					ParryEngine.activeThreats[("PWIND:%s:%s"):format(instUid(attacker), key)] = nil
				end
				local speed = tonumber(props.Speed) or velSpeed or spec.speed or 145
				local maxRange = tonumber(props.Range or props.Out or props.Distance or props.Len or props.Deep)
					or (typeof(props.To) == "Vector3" and (props.To - origin).Magnitude)
					or (tonumber(props.Life) and tonumber(props.Life) * speed)
					or spec.range or 140
				local radius = tonumber(props.Radius)
					or ((not spec.ignorePropSize) and tonumber(props.Size))
					or (tonumber(props.Width) and tonumber(props.Width) * 0.5)
					or (tonumber(props.Length) and tonumber(props.Length) * 0.5)
					or spec.radius or 4.5
				if key == "Abilities/Technique-Extinguishment/Angel/Judgement" and attacker and engineState.judgementScale[attacker] then
					local sc = engineState.judgementScale[attacker]
					if sc > 4.5 then radius = math.max(radius, 7.5) end
					engineState.judgementScale[attacker] = nil
				end
				spawnProjectileRecord(key, spec, props, attacker, entityCat, origin, dir, speed, maxRange, radius, preElapsed, now, props.Id or props.Bud, spec.delayOffset or 0)
			end
			return
		end

		-- 5. Combat/Indicator (Glint / Red Critical Flash)
		if spec.kind == "indicator" then
			if not attacker then return end
			local isCrit = (props.Spot == "Critical") or (props.Critical == true)
			local existing = findMatchingAnimThreat(attacker, nil, isCrit and 0.36 or 0.27, 0.75, now)
			if existing then
				if isCrit then existing.guardbreak = true end
				if runtimeUnparry then
					existing.unparryable = true
					existing.resp = "dodge"
				end
				return
			end
			-- If attacker ALREADY has a recently triggered threat (e.g. Tanto:M1_1 we just raised Block for!),
			-- do NOT spawn a phantom IND:* threat that would drop Block or burn Dash!
			if not runtimeUnparry then
				local lastTr = engineState.lastTriggeredBy[attacker]
				if lastTr and (now - lastTr.at) <= 0.48 then
					return
				end
				for _, th in pairs(ParryEngine.activeThreats) do
					if not th.canceled and th.attacker == attacker and th.triggered and (now - (th.triggeredAt or 0)) <= 0.48 then
						return
					end
				end
			end
			local delaySec = isCrit and (spec.critDelay or 0.36) or (spec.normalDelay or 0.27)
			local reach = isCrit and (spec.critReach or 12.0) or (spec.normalReach or 9.0)
			local tKey = ("IND:%s"):format(instUid(attacker))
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

		-- 6. Beams, AoEs & Phased Melee Telegraphs
		if spec.kind == "beam" or spec.kind == "aoe" or spec.kind == "melee_tele" then
			if spec.kind == "aoe" and not S.parry.parryAoE then return end
			if spec.kind == "beam" and not S.parry.parryProjectiles then return end

			local delaySec = nil
			if spec.paceBase then
				local pace = tonumber(props.Pace or props.Speed) or spec.defaultPace or 1.0
				delaySec = math.clamp(spec.paceBase / math.max(pace, 0.25), 0.04, 2.5)
			end
			if not delaySec and spec.usePropsTime then
				local rawT = (spec.timeField and tonumber(props[spec.timeField])) or tonumber(props.Time or props.In or props.Delay)
				if rawT then delaySec = math.clamp(rawT, 0.04, 2.5) end
			end
			if not delaySec then
				if spec.delay ~= nil then
					delaySec = tonumber(spec.delay)
				elseif spec.strikeIdx and idx ~= nil and spec.strikeIdx[idx] ~= nil then
					delaySec = tonumber(spec.strikeIdx[idx])
				elseif spec.windupIdx and idx ~= nil and spec.windupIdx[idx] ~= nil then
					delaySec = tonumber(spec.windupIdx[idx])
				elseif idx == nil or (not spec.strikeIdx and not spec.windupIdx) then
					delaySec = tonumber(props.Delay or props.Windup or props.Time) or spec.defaultStrike
				end
			end
			if not delaySec then return end

			local isUnparry = runtimeUnparry or (spec.unparryable == true)
			local isDirectVictim = (ReplicatorCatalog.victimOf(props) == myChar)
			local origin, dir, _, live = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if spec.usePropsToAsCenter then
				local impactPt = props.To or props.Strike or props.At or props.Target
				if typeof(impactPt) == "Vector3" then
					origin = impactPt
				end
			end
			-- Dynamic dive ETA for AirKick / FistAerialDown (Movers/AirKick DiveSpeed = 82 st/s)
			if spec.rushLead then
				local rushSpd = tonumber(spec.diveSpeed) or 75
				delaySec = spec.rushLead + math.max(0.03, ((myHrp.Position - (origin or myHrp.Position)).Magnitude - 6) / rushSpd)
			elseif spec.diveSpeed and origin then
				local diveDist = (myHrp.Position - origin).Magnitude
				local maxFly = math.clamp(tonumber(props.Fly or props.Flight) or delaySec or 0.32, 0.04, 0.80)
				delaySec = math.clamp(diveDist / spec.diveSpeed, 0.04, maxFly)
			end

			-- An air kick hangs first: 35 recorded ones landed 0.55-0.62 s after Spin at any distance
			if spec.kickDelay and props.Kick == true then delaySec = spec.kickDelay end

			local shape = spec.shape or (spec.kind == "aoe" and "circle") or (spec.kind == "beam" and "ray") or "lane"
			local reach = tonumber(props.Reach or props.Range or props.Length or props.Len or props.Half)
				or (spec.kind == "aoe" and tonumber(props.Radius))
				or spec.range or spec.reach or spec.radius or 12.0
			if spec.useToRange and typeof(props.To) == "Vector3" and origin then
				reach = math.clamp((props.To - origin).Magnitude, 3.0, math.max(reach, 40.0))
				if spec.backReach and dir then
					origin = origin - dir * spec.backReach
					reach = reach + spec.backReach + 4
				end
			end
			if spec.lockDir and tonumber(props.Speed) and tonumber(props.Time) then
				reach = props.Speed * props.Time + 4
			end
			if spec.isDomain then
				reach = math.max(reach, getLiveDomainRadius(attacker, reach))
			end
			-- Use explicit spec.width when provided (never double lane width by 2x!)
			local width = tonumber(props.Width)
				or spec.width
				or ((tonumber(props.Radius) or spec.radius or 5.0) * (shape == "circle" and 1 or 2))

			-- Deduplicate / sharpen existing ANIM threat from same attacker (or summon body)
			local existing = (attacker or bodyModel) and findMatchingAnimThreat(attacker, bodyModel, delaySec, 1.35, now) or nil
			if existing and math.abs(((existing.hitTime or now) - now) - delaySec) <= 0.30 then
				existing.hitTime = now + math.max(0.01, delaySec - preElapsed)
				existing.t0CompSec = preElapsed
				existing.hitTimeLockedByRepl = true
				existing.replKey = key
				if not live then
					existing.origin, existing.dir = origin or existing.origin, dir or existing.dir
				end
				if reach > (existing.reach or 0) then existing.reach = reach end
				if width > (existing.width or 0) then existing.width = width end
				if isDirectVictim then existing.lockedOnMe = true end
				if isUnparry then
					existing.unparryable = true
					existing.resp = "dodge"
				elseif spec.resp == "dodge" then
					existing.resp = "dodge"
				end
				if spec.blockBypass then existing.blockBypass = true end
				if spec.isGrab then existing.isGrab = true end
				if spec.preferLateral then existing.preferLateral = true end
				if spec.guardbreak then existing.guardbreak = true end
				if spec.aerialDive then existing.aerialDive = true end
				return
			end

			if live and not spec.lockDir then origin, dir = nil, nil end
			spawnTimedThreat(key, spec, props, attacker, entityCat, origin, dir, delaySec, reach, width, shape, preElapsed, now, idx, isDirectVictim)
		end
	end

	-- ========================================================================
	-- PER-FRAME EVALUATION & EXECUTION LOOP
	-- ========================================================================
	local function executeDefense(action, candidate, defState, fallbackNote, pingCompSec, windowSec, effParryWin, now)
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
				return false, "chance_skip"
			end
		elseif not ref.chancePassed then
			return false, "chance_skip"
		end

		local fired, status = false, nil
		local needFeint = (defState.swinging == true) and ((now - (GameAdapter.lastFeintFireAt or 0)) >= 0.24)
		if action == "Parry" or action == "Block" then
			local isGuardOnly = (action == "Block")
			-- Hold guard across server-remaining ETA + HitLength (0.08s) + tick margin (avoid high-ping over-holding!)
			local adjPing = math.max(0, (pingCompSec or 0) - math.min(ref.t0CompSec or 0, (pingCompSec or 0) * 0.55))
			local serverRem = math.max(0, (tonumber(candidate.eta) or 0) - adjPing * 0.5)
			local dynHold = serverRem + (isGuardOnly and 0.185 or 0.160)
			local maxCap = isGuardOnly and 0.50 or math.clamp((effParryWin or 0.25) + 0.09, 0.34, 0.46)
			local holdSec = math.clamp(math.max(dynHold, (tonumber(S.parry.holdMs) or 195) / 1000), 0.16, maxCap)
			-- These land over a long span (charged punch 0.10 to 0.40 s, sprint slash 0.20 to 0.49 s): keep guarding
			local longHit = ref.src == "Combat:ChargedPunch:Ready" or tostring(ref.src):find(":RunAttack$") ~= nil
			if longHit then holdSec = 0.46 end
			fired, status = GameAdapter.pressBlock(holdSec, needFeint, {
				blockBypass = ref.blockBypass == true,
				guardOnly   = isGuardOnly,
				maxHold     = longHit and holdSec or nil,
				-- A skill that lands later than planned still meets the guard. A parry lets go at the usual time
				extraHold   = (not ref.blockBypass and not ref.guardbreak and not tostring(ref.src):find(":M1_", 1, true)) and 0.22 or 0,
				wasSwinging = defState.swinging == true,
				hitEta      = candidate.eta,
				effParryWin = effParryWin,
			})
			if fired then
				ref.triggered = true
				ref.triggeredAt = now
				if ref.track and not ref.looped then
					local tm = engineState.triggeredTracks[ref.track]
					if not tm then tm = {}; engineState.triggeredTracks[ref.track] = tm end
					tm[ref.hitIndex or 1] = true
				end
				if ref.attacker then
					engineState.lastTriggeredBy[ref.attacker] = {
						at      = now,
						hitTime = ref.hitTime or now,
						replKey = ref.replKey,
						src     = ref.src,
					}
				end
				Telemetry.stats.defBlock = Telemetry.stats.defBlock + 1
				local seq = pushLog({
					kind          = "DEF_BLK",
					ev            = "DEF_BLK",
					stage         = "requested",
					sample        = "beforeAction",
					plannedAction = "Block",
					note          = fallbackNote or status or "Parry",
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
						doing     = defState.doing,
						feintCd   = defState.feintCd,
						ourGuard  = defState.ourBlockHeld,
						above     = candidate.above and round1(candidate.above) or nil,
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
			local rollDirArg = (ref.shape == "circle") and nil or candidate.dir
			local dirKey = GameAdapter.solveRollDirection(candidate.origin, rollDirArg, ref.preferLateral)
			fired, status = GameAdapter.fireDodge(dirKey, needFeint, { hitEta = candidate.eta, wasSwinging = defState.swinging == true })
			if fired then
				ref.triggered = true
				ref.triggeredAt = now
				if ref.track and not ref.looped then
					local tm = engineState.triggeredTracks[ref.track]
					if not tm then tm = {}; engineState.triggeredTracks[ref.track] = tm end
					tm[ref.hitIndex or 1] = true
				end
				if ref.attacker then
					engineState.lastTriggeredBy[ref.attacker] = {
						at      = now,
						hitTime = ref.hitTime or now,
						replKey = ref.replKey,
						src     = ref.src,
					}
				end
				if candidate.origin and (ref.animId == "79138643787628"
					or (ref.replKey == "Abilities/Ten-Shadows/Shadows" and ref.src and ref.src:find("Erupt", 1, true)))
				then
					engineState.lastSerpentErupt = { pos = candidate.origin, at = now, hitTime = ref.hitTime or now }
				end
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
						doing     = defState.doing,
						feintCd   = defState.feintCd,
						ourGuard  = defState.ourBlockHeld,
						above     = candidate.above and round1(candidate.above) or nil,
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
		return fired, status
	end

	-- Point we must look at right now for the guard to cover the next hit, or nil
	function ParryEngine.getFacePoint()
		local face = ParryEngine.face
		if not face or os.clock() > face.till then return nil end
		local root = face.attacker and GameAdapter.getModelRoot(face.attacker)
		return root and root.Position or face.origin
	end

	local function turnToThreat(myHrp)
		local point = ParryEngine.getFacePoint()
		local hum = myHrp.Parent:FindFirstChildOfClass("Humanoid")
		if not point then
			if engineState.heldRotation then
				engineState.heldRotation = nil
				if hum then hum.AutoRotate = true end
			end
			return
		end
		-- running turns the body back toward the move direction every frame
		if hum and hum.AutoRotate then
			hum.AutoRotate = false
			engineState.heldRotation = true
		end
		local flat = Vector3.new(point.X - myHrp.Position.X, 0, point.Z - myHrp.Position.Z)
		if flat.Magnitude < 0.5 or flat.Unit:Dot(myHrp.CFrame.LookVector) > 0.94 then return end
		myHrp.CFrame = CFrame.lookAt(myHrp.Position, myHrp.Position + flat)
	end

	local function stepEngine()
		local now = os.clock()
		local rawDt = math.clamp(now - engineState.lastStepClock, 0.001, 0.25)
		local frameDt = math.min(rawDt, 0.05)
		engineState.lastStepClock = now
		engineState.lagDt = (engineState.lagDt or 0.016) * 0.78 + math.min(rawDt, 0.085) * 0.22

		local effParryWin, _, hasPerfectParry = GameAdapter.getEffectiveParryWindows()
		GameAdapter.confirmRelease(now)

		-- Release expired virtual block cleanly ONLY if no safe parryable follow-up lands inside our parry window
		if GameAdapter.ourBlockHeld and now >= GameAdapter.ourBlockReleaseAt then
			local keepForFollowup = false
			if S.parry.enabled and not ClientCtx.StaffPaused then
				local heldAge = now - GameAdapter.ourBlockDownAt
				for _, th in pairs(ParryEngine.activeThreats) do
					if not th.triggered and not th.canceled and th.lastInBox
						and (not th.unparryable) and (not th.blockBypass) and (not th.isGrab)
					then
						local rem = (th.hitTime or 999) - now
						if rem >= -0.02 and rem <= 0.12 and (heldAge + math.max(rem, 0)) < (effParryWin - 0.045) then
							keepForFollowup = true
							break
						end
					end
				end
			end
			if not keepForFollowup then
				GameAdapter.releaseBlock("hold_complete")
			end
		end

		local myChar, myHrp = GameAdapter.getLocalCharacter()
		if not myChar or not myHrp then
			if S.parry.showHitboxes then pcall(HitboxMath.clearVisualizer) end
			return
		end

		local myPos = myHrp.Position
		local myVel = myHrp.AssemblyLinearVelocity
		-- The server judges a hit by where it last heard we were, about 0.1 s behind our screen
		local trail = engineState.posTrail
		trail[#trail + 1] = { at = now, pos = myPos }
		while trail[2] and now - trail[2].at >= 0.10 do table.remove(trail, 1) end
		local serverPos = trail[1].pos

		if ClientCtx.StaffPaused or (not S.parry.enabled and not S.parry.showHitboxes) then
			if engineState.heldRotation then
				engineState.heldRotation = nil
				local hum = myChar:FindFirstChildOfClass("Humanoid")
				if hum then hum.AutoRotate = true end
			end
			if S.parry.showHitboxes then pcall(HitboxMath.clearVisualizer) end
			return
		end

		local scanRadius = math.max((tonumber(S.parry.range) or 52) + 35, 95)

		-- Periodic track sweep (30ms) + lazy multi-Animator rebind for late Beast children or replaced Animators
		if (now - engineState.lastTrackSweepAt) >= 0.030 then
			engineState.lastTrackSweepAt = now
			for model, rec in pairs(ParryEngine.watchedEntities) do
				if not model.Parent or model == myChar then
					detachEntity(model)
				else
					local beastChild = model:FindFirstChild("Beast")
					if beastChild and beastChild:IsA("Model") and rec.watchNestedBeast and not rec.watchedContainers[beastChild] then
						rec.watchNestedBeast(beastChild)
					end
					if (not rec.animator or not rec.animator.Parent) and rec.bindAnimator then
						for _, found in ipairs(findAnimatorsInModel(model)) do
							rec.bindAnimator(found)
						end
					end
					local hrp = GameAdapter.getModelRoot(model)
					if hrp and (hrp.Position - myPos).Magnitude <= scanRadius and not isAttackerIncapacitated(model) then
						for animator in pairs(rec.animators) do
							if not animator or not animator.Parent then
								rec.animators[animator] = nil
							else
								local okT, tracks = pcall(animator.GetPlayingAnimationTracks, animator)
								if okT and type(tracks) == "table" then
									for _, tr in ipairs(tracks) do
										ingestAnimationTrack(model, tr, now, false)
									end
								end
							end
						end
					end
				end
			end
		end

		local pingMs = ClientCtx.getPingMs()
		local parryTrigSec, dodgeTrigSec, pingCompSec = ParryEngine.computeTriggerWindows(effParryWin, pingMs, S.parry, hasPerfectParry, engineState.lagDt)
		local extraPad = tonumber(S.parry.extraRange) or 2.2

		turnToThreat(myHrp)
		table.clear(ParryEngine.visualThreats)
		local candidates = engineState.candidates
		table.clear(candidates)

		-- 1. Evaluate active melee / lockon / AoE / beam threats
		for k, th in pairs(ParryEngine.activeThreats) do
			local att = th.attacker
			if th.canceled or (att and (att == myChar or isAttackerIncapacitated(att))) then
				ParryEngine.activeThreats[k] = nil
			else
				local skipPaused = false
				if th.track then
					local weightNow = tonumber(th.track.WeightCurrent) or 1
					local weightTgt = tonumber(th.track.WeightTarget) or 1
					local fadedOut = (weightNow <= 0.01) and (weightTgt <= 0.01) and ((now - th.bornAt) >= 0.08)
					if not th.track.IsPlaying or fadedOut then
						-- Only treat as feint if clip genuinely stopped BEFORE hitAtTrack (never on natural finish or Repl-locked threats!)
						if (not th.hitTimeLockedByRepl) and ((th.lastTrackPos or 0) < (th.hitAtTrack - 0.07)) and (((th.hitTime or now) - now) > 0.05) then
							ParryEngine.cancelAttackerThreats(att, nil, "Track stopped before hitAt", { onlyTrack = th.track })
						end
						ParryEngine.activeThreats[k] = nil
						th = nil
					else
						local rawSpd = math.abs(tonumber(th.track.Speed) or 1)
						local tPos = tonumber(th.track.TimePosition) or 0
						if rawSpd < 0.05 and (not th.hitTimeLockedByRepl) and (not th.lockedOnMe) then
							skipPaused = true
						elseif rawSpd >= 0.05 then
							-- Detect looped clip wrap so cycle 2+ re-arms cleanly
							if (th.looped or th.track.Looped) and tPos < ((th.lastTrackPos or 0) - 0.12) then
								th.triggered = false
								th.triggeredAt = nil
								th.chanceChecked = false
								th.chancePassed = nil
							end
							th.lastTrackPos = tPos
							if not th.hitTimeLockedByRepl then
								local rem = computeTrackRemainingSec(tPos, th.hitAtTrack, rawSpd, th.slowFrom, th.slowTo, th.slowRate)
								th.hitTime = now + rem
							end
						end
					end
				end

				if th and not skipPaused then
					local eta = (th.hitTime or now) - now
					if eta < -0.055 then
						if not th.triggered and not (th.chanceChecked and not th.chancePassed) then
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
						local attVel = attHrp and not th.origin and attHrp.AssemblyLinearVelocity or Vector3.zero
						th.turnsToMe = not th.origin and npcIsAfterMe(att)
						if att and now < (ParryEngine.burningBladeUntil[att] or 0) then th.blockBypass = true end

						if origin then
							local curDist = (myPos - origin).Magnitude
							local inBox, facingDeg = false, 0

							if th.lockedOnMe then
								inBox = curDist <= math.max((th.reach or 16) + extraPad + 4, 22)
							elseif th.shape == "lockon" then
								inBox = curDist <= (th.reach or 140) + extraPad
							elseif th.deferProjectile and curDist > 10 then
								inBox = false
							elseif th.deferFarProjectile and curDist > math.min(th.reach or 18, 22) then
								inBox = false
							elseif curDist <= math.max(tonumber(S.parry.range) or 52, (th.reach or 9) + 18) then
								inBox, curDist, facingDeg = HitboxMath.evaluateMeleeOrBeam(
									origin, dir, attVel, myPos, myVel, math.max(eta, 0), th, extraPad
								)
								if not inBox and (serverPos - myPos).Magnitude > 1.5 then
									inBox = HitboxMath.evaluateMeleeOrBeam(origin, dir, attVel, serverPos, Vector3.zero, 0, th, extraPad)
								end
							end

							-- A flying curse plays its bite while it still hovers 13 studs above. A parry spent on that costs 1.5 s of
							-- cooldown, so wait until it comes down: the dive has its own packet
							local above = origin.Y - myPos.Y
							-- The same for any swing from high up: 52 of 647 presses met a hit from 7 studs above, two of three level with us
							local tall = attHrp and math.max(1, attHrp.Size.Y / 2) or 1
							local maxUp = math.max((th.maxUp or 7) * tall, th.maxDy or 0)
							if inBox and th.shape == "lane" and not th.aerialDive and not th.lockedOnMe
								and (above > maxUp or th.maxUp and above < -maxUp)
							then
								inBox = false
							end
							th.above = above

							th.lastDist = curDist
							th.lastInBox = inBox

							if S.parry.showHitboxes and curDist <= 95 then
								ParryEngine.visualThreats[#ParryEngine.visualThreats + 1] = {
									origin      = origin,
									dir         = dir,
									reach       = (th.reach or 9) + extraPad,
									width       = (th.width or 7) + extraPad * 0.75,
									shape       = th.shape,
									unparryable = th.unparryable,
									triggered   = th.triggered,
								}
							end

							if inBox and not th.triggered and not (th.chanceChecked and not th.chancePassed) and eta >= -0.042 then
								candidates[#candidates + 1] = {
									ref       = th,
									eta       = eta,
									effEta    = eta + (th.jitterSec or 0),
									dist      = curDist,
									facingDeg = facingDeg,
									origin    = origin,
									dir       = dir,
									above     = above,
								}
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
				-- dt-scaled homing steering with maxRange decrement (never infinite range!)
				if proj.homing and proj.homingTarget == myChar and now >= proj.bornAt then
					local el = math.max(0, now - proj.bornAt)
					local curP, tr = HitboxMath.getProjectilePos(proj, el)
					local toMe = myPos - curP
					if toMe.Magnitude > 1.0 then
						local alpha = math.clamp(frameDt * 6.5, 0.03, 0.35)
						proj.origin = curP
						proj.maxRange = math.max(2, proj.maxRange - tr)
						local blended = proj.dir * (1 - alpha) + toMe.Unit * alpha
						if blended.Magnitude > 1e-4 then
							proj.dir = blended.Unit
						end
						proj.bornAt = now
					end
				end

				local willHit, tEnter, closestSep = HitboxMath.solveProjectileThreat(proj, myPos, myVel, now, extraPad * 0.6)
				local curPos = HitboxMath.getProjectilePos(proj, math.max(0, now - proj.bornAt))

				if S.parry.showHitboxes and (curPos - myPos).Magnitude <= 140 then
					ParryEngine.visualThreats[#ParryEngine.visualThreats + 1] = {
						curPos      = curPos,
						dir         = proj.dir,
						reach       = math.max((proj.radius or 4.5) * 2.2, 7),
						width       = (proj.radius or 4.5) * 2,
						shape       = "lane",
						keepPitch   = true,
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
				elseif willHit and not proj.triggered and not (proj.chanceChecked and not proj.chancePassed) and tEnter >= -0.042 then
					candidates[#candidates + 1] = {
						ref       = proj,
						eta       = tEnter,
						effEta    = tEnter + (proj.jitterSec or 0),
						dist      = (curPos - myPos).Magnitude,
						facingDeg = 0,
						origin    = curPos,
						dir       = proj.dir,
					}
				end
			end
		end

		-- 3. Evaluate all eligible candidates sorted by earliest effEta (prevents starvation & ParryChance deadlock!)
		if #candidates > 1 then
			table.sort(candidates, function(a, b) return a.effEta < b.effEta end)
		end

		if S.parry.enabled and #candidates > 0 then
			local defState = GameAdapter.getDefenseState()
			-- Parries during our own swing: 30%, once the feint has ended it 81%, with the feint still on its way 13%. So it goes
			-- out as soon as the attack is seen, and the wait for it never makes the press late
			local preFeintLead = math.clamp((pingMs / 1000) + 0.12, 0.18, 0.50)
			local feintWaitFloor = math.max(0.055, pingCompSec + 0.045)
			local turning = false
			for i = 1, #candidates do
				local bestCandidate = candidates[i]
				local ref = bestCandidate.ref
				local action, fallbackNote = ParryEngine.chooseAction(ref, defState, S.parry, bestCandidate.eta, effParryWin)
				-- Verified live v1328 (facingRule = "front_cone"): holding F while facing away takes full unblocked damage;
				-- if the threat origin is outside our front guard cone and Dodge is available, route cleanly to Dodge.
				if (action == "Parry" or action == "Block") and bestCandidate.origin and myHrp then
					local toThreat = Vector3.new(bestCandidate.origin.X - myPos.X, 0, bestCandidate.origin.Z - myPos.Z)
					local myFlatLook = Vector3.new(myHrp.CFrame.LookVector.X, 0, myHrp.CFrame.LookVector.Z)
					if toThreat.Magnitude > 1.5 and myFlatLook.Magnitude > 0.01 then
						local cosAngle = myFlatLook.Unit:Dot(toThreat.Unit)
						local minCos = (AC_LIMITS.guard and AC_LIMITS.guard.facingConeCos) or 0.4226
						if cosAngle < minCos then
							if S.parry.autoFace then
								fallbackNote = fallbackNote or "turning"
							elseif defState.canDodge and (S.parry.mode or "Smart (Parry+Dodge)") ~= "Parry Only" then
								action = "Dodge"
								fallbackNote = "facing_away_dodge"
							end
						end
					end
				end
				if action then
					local baseWin = (action == "Dodge") and dodgeTrigSec or ((action == "Block") and (parryTrigSec + 0.045) or parryTrigSec)
					-- Subtract already-applied T0 downlink compensation so T0 threats never double-compensate!
					local t0Adj = math.min(ref.t0CompSec or 0, pingCompSec * 0.55)
					local winSec = math.max(0.045, baseWin - t0Adj)
					-- The turn needs one ping to reach the server, like the press, plus a few frames
					if action ~= "Dodge" and S.parry.autoFace and not turning and bestCandidate.eta <= winSec + 0.10 then
						turning = true
						ParryEngine.face = { attacker = ref.attacker, origin = bestCandidate.origin, till = now + bestCandidate.eta + 0.05 }
						turnToThreat(myHrp)
					end
					-- Layer A Proactive Pre-Feint: cancel own M1 swing ~115-210ms BEFORE trigger window so server clears Swing first!
					-- While we charge cursed energy a guard is refused (17% parried), and letting go takes a round trip as well
					-- Crouched it is refused too (1 of 34)
					if bestCandidate.effEta <= (winSec + preFeintLead) and now - (engineState.chargeCutAt or 0) > 0.25 then
						local beh = GameAdapter.getLocalBehavior()
						local held = GameAdapter.castingState(beh) == "ChargingCE" and "Charge"
							or beh and beh:GetBehavior("Crouching") ~= nil and "Crouch"
						if held then
							engineState.chargeCutAt = now
							GameAdapter.letGo(held)
						end
					end
					if defState.swinging and S.parry.feintOwnSwing and bestCandidate.effEta <= (winSec + preFeintLead) and bestCandidate.eta >= -0.02 then
						if (now - (GameAdapter.lastFeintFireAt or 0)) >= 0.24 then
							GameAdapter.tapFeint()
						end
					end
					-- ArenaLab v7 + live v1328 server_hit late-floor guard: do not burn whiff cooldown on an already-past hit
					-- when our block isn't held and ping makes server arrival impossible.
					-- PV1353 ranked log: at 120-140ms ping, try Dodge instead of dropping defense completely when Dodge is ready.
					local lateFloorHit = (action == "Parry" or action == "Block") and (not GameAdapter.ourBlockHeld) and pingMs >= 50
						and bestCandidate.eta < math.max(-0.008, pingMs / 1000 - 0.12)
					if lateFloorHit and defState.canDodge and bestCandidate.eta >= -0.025
						and (S.parry.mode or "Smart (Parry+Dodge)") ~= "Parry Only"
					then
						action = "Dodge"
						fallbackNote = "late_floor_dodge"
						lateFloorHit = false
					end
					if lateFloorHit then
						ref.lastGateReason = "late_floor_skip"
					elseif bestCandidate.effEta <= winSec and bestCandidate.eta >= -0.042 then
						-- Wait briefly for in-flight Feint to replicate Swing=nil instead of burning a 0ms server-dropped Block/Dash
						if defState.swinging and S.parry.feintOwnSwing and (now - (GameAdapter.lastFeintFireAt or 0)) < 0.112 and bestCandidate.eta > feintWaitFloor then
							ref.lastGateReason = "feint_wait"
							break
						end
						local fired, reason = executeDefense(action, bestCandidate, defState, fallbackNote, pingCompSec, winSec, effParryWin, now)
						if fired then
							break
						elseif reason == "chance_skip" then
							ref.lastGateReason = "chance_skip"
						else
							ref.lastGateReason = reason or "adapter_busy"
							if reason == "refresh_drop" or reason == "dodge_drop_block" or reason == "flood_guard" then
								break
							end
						end
					end
				elseif ref then
					ref.lastGateReason = fallbackNote or (defState and defState.reason) or "gated"
					-- Never sit holding a stale static Block into a grab when Parry is on CD!
					if GameAdapter.ourBlockHeld and (ref.unparryable or ref.isGrab)
						and (not defState.canParry) and bestCandidate.eta <= (parryTrigSec + 0.04) and bestCandidate.eta >= -0.02
					then
						local heldAge = now - GameAdapter.ourBlockDownAt
						if heldAge >= (effParryWin - 0.045) then
							GameAdapter.releaseBlock("avoid_guardbreak")
						end
					end
				end
			end
		elseif (not S.parry.enabled) and #candidates > 0 then
			candidates[1].ref.lastGateReason = "ap_off"
		end

		-- Burst works through stun and nothing lands during it (28.9 s cooldown, live v1328). Use it on the second
		-- hit of a chain, a broken guard, or when a parried punch left us stunned with another hit coming
		if S.parry.enabled and S.parry.comboBreaker and now - (engineState.lastBurstAt or 0) > 0.5
			and GameAdapter.getDefenseState().stunned
			and ((engineState.comboHits or 0) >= 2 and now - engineState.lastHitAt < 0.6
				or candidates[1] and candidates[1].eta > 0.06 and candidates[1].eta < 0.6)
		then
			engineState.lastBurstAt = now
			if GameAdapter.fireHotbarMove("Burst") then
				engineState.comboHits = 0
				pushLog({ kind = "BURST", ev = "BURST", note = "Combo breaker" })
			end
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
								local wReach = AnimCatalog.WEAPON_REACH[wName] or AnimCatalog.WEAPON_RANGE[wName] or 8.0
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
	bindHollowNukeRemote()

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
					if drop <= 7.5 and (hasActiveDotAttribute(char) or (dtTick >= 0.42 and dtTick <= 0.62)) then
						return
					end
					task.delay(0.14, function()
						if not isAliveEpoch() then return end
						ClientCtx.elevateThread()
						local beh = GameAdapter.getLocalBehavior()
						local inCombat = (beh and beh:GetBehavior("InCombat") ~= nil) or next(ParryEngine.activeThreats) ~= nil or next(ParryEngine.activeProjectiles) ~= nil
						if inCombat and (os.clock() - engineState.lastOutcomeClock) > 0.22 then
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

	regConn(GameAdapter.connectVisualPacket(function(packet)
		if not isAliveEpoch() then return end
		-- NEVER call ClientCtx.elevateThread() here: VisualPacket runs on Networker.Task's coroutine pool,
		-- and leaving identity 8 breaks Replicator:OnQueue() require() calls across the entire game!
		local ok, err = pcall(ParryEngine.handleVisualPacket, packet)
		if not ok then
			warn("[Fluffy Calamity][VisualPacket] " .. tostring(err))
		end
	end))

	regCleanup(function()
		if engineState.heldRotation then
			engineState.heldRotation = nil
			local ch = LocalPlayer.Character
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			if hum then pcall(function() hum.AutoRotate = true end) end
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
		table.clear(engineState.bloodPackPos)
		table.clear(engineState.mahoRitualPos)
		table.clear(engineState.judgementScale)
		table.clear(engineState.thrownToolPos)
		engineState.lastSerpentErupt = nil
	end)

	if GameAdapter.Remotes then
		local cf = GameAdapter.Remotes:FindFirstChild("CombatFeedback")
		if cf and cf:IsA("RemoteEvent") then
			regConn(cf.OnClientEvent:Connect(function(state)
				if not isAliveEpoch() then return end
				if state == "parry" then
					GameAdapter.onParryOutcome(os.clock())
				elseif state == "block" then
					GameAdapter.serverParryReadyAt = 0
				elseif state == "guardbroken" then
					GameAdapter.onHitOutcome(os.clock())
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
