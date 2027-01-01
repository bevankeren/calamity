-- ============================================================================
-- FLUFFY (CALAMITY) — 02 GAME ADAPTERS, DEFENSE STATE GATES & SAFE INPUT
-- Zero-hook architecture: uses live ReplicatedStorage modules & signals only.
-- ============================================================================
local GameAdapter = {
	ready = false,
	EntityReplicator = nil,
	EntityPacket = nil,
	HealthPacket = nil,
	VisualPacket = nil,
	VirtualKeys = nil,
	Guard = nil,
	PerfectDodge = nil,
	WeaponStats = nil,
	SkillTree = nil,
	Flow = nil,
	SafeZone = nil,
	Remotes = nil,
	-- Local virtual defense state tracking
	ourBlockHeld = false,
	ourBlockDownAt = 0,
	ourBlockReleaseAt = 0,
	lastBlockFireAt = 0,
	lastDashFireAt = 0,
	lastFeintFireAt = 0,
	lastM1FireAt = 0,
	lastPerfectParryAt = 0,
	lastPerfectParryConsumed = true,
	lastHitOutcomeAt = 0,
	serverParryReadyAt = 0,
	serverDodgeReadyAt = 0,
	inputTimestamps = {},
	heldActions = {},
	frameSlotKey = 0,
	frameSlotCount = 0,
}
ClientCtx.GameAdapter = GameAdapter

do
	local function tryRequire(inst)
		if not inst or not inst:IsA("ModuleScript") then return nil end
		local ok, mod = pcall(require, inst)
		return ok and mod or nil
	end

	function GameAdapter.init()
		if GameAdapter.ready then return true end
		local networking = ReplicatedStorage:FindFirstChild("Networking")
		local packets = networking and networking:FindFirstChild("Packets")
		local entityDir = ReplicatedStorage:FindFirstChild("Entity")
		local replDir = entityDir and entityDir:FindFirstChild("Replicators")
		local utilDir = ReplicatedStorage:FindFirstChild("Utilities")
		local enumsDir = utilDir and utilDir:FindFirstChild("Enums")
		local titanDir = ReplicatedStorage:FindFirstChild("Titan")

		GameAdapter.EntityPacket     = packets and tryRequire(packets:FindFirstChild("EntityPacket")) or nil
		GameAdapter.HealthPacket     = packets and tryRequire(packets:FindFirstChild("HealthPacket")) or nil
		GameAdapter.VisualPacket     = packets and tryRequire(packets:FindFirstChild("VisualPacket")) or nil
		GameAdapter.EntityReplicator = replDir and tryRequire(replDir:FindFirstChild("EntityReplicator")) or nil
		GameAdapter.VirtualKeys      = enumsDir and tryRequire(enumsDir:FindFirstChild("VirtualKeys")) or nil
		GameAdapter.Guard            = titanDir and tryRequire(titanDir:FindFirstChild("Guard")) or nil
		GameAdapter.PerfectDodge     = titanDir and tryRequire(titanDir:FindFirstChild("PerfectDodge")) or nil
		GameAdapter.WeaponStats      = titanDir and tryRequire(titanDir:FindFirstChild("WeaponStats")) or nil
		GameAdapter.SkillTree        = titanDir and tryRequire(titanDir:FindFirstChild("SkillTree")) or nil
		GameAdapter.Flow             = titanDir and tryRequire(titanDir:FindFirstChild("Flow")) or nil
		GameAdapter.SafeZone         = titanDir and tryRequire(titanDir:FindFirstChild("SafeZone")) or nil
		GameAdapter.Remotes          = titanDir and titanDir:FindFirstChild("Remotes") or nil

		GameAdapter.ready = (GameAdapter.EntityPacket ~= nil and GameAdapter.VisualPacket ~= nil)
		return GameAdapter.ready
	end

	GameAdapter.init()

	-- Track player manual M1 presses so getDefenseState() knows Swing is in-flight during the 0..90ms RTT blind spot
	regConn(UserInputService.InputBegan:Connect(function(inp, gpe)
		if gpe or not isAliveEpoch() then return end
		if inp.UserInputType == Enum.UserInputType.MouseButton1 then
			GameAdapter.lastM1FireAt = os.clock()
		end
	end))

	-- Clean release of any held virtual block / charge / actions on script unload
	regCleanup(function()
		if GameAdapter.ourBlockHeld then
			GameAdapter.ourBlockHeld = false
			pcall(function()
				if GameAdapter.VirtualKeys and GameAdapter.VirtualKeys.IsDown("Block") then
					GameAdapter.VirtualKeys.Press("Block", false)
				elseif GameAdapter.EntityPacket and GameAdapter.EntityPacket.Input then
					GameAdapter.EntityPacket.Input:Fire("Block", false, {})
				end
			end)
		end
		for actName, isHeld in pairs(GameAdapter.heldActions) do
			if isHeld then
				GameAdapter.heldActions[actName] = false
				pcall(function()
					if GameAdapter.VirtualKeys and type(GameAdapter.VirtualKeys.Press) == "function" then
						GameAdapter.VirtualKeys.Press(actName, false)
					elseif GameAdapter.EntityPacket and GameAdapter.EntityPacket.Input then
						GameAdapter.EntityPacket.Input:Fire(actName, false, {})
					end
				end)
			end
		end
	end)

	-- Packet rate guard strictly below Networker "Flood" threshold (8000 virtual bytes/frame & <= 28/sec)
	local function allowPacketNow()
		local now = os.clock()
		local frameBucket = math.floor(now * 60)
		if frameBucket ~= GameAdapter.frameSlotKey then
			GameAdapter.frameSlotKey = frameBucket
			GameAdapter.frameSlotCount = 0
		end
		local maxPerFrame = (AC_LIMITS.automation and AC_LIMITS.automation.maxPacketsPerFrame) or 2
		if GameAdapter.frameSlotCount >= maxPerFrame then
			return false
		end
		local ts = GameAdapter.inputTimestamps
		for i = #ts, 1, -1 do
			if now - ts[i] > 1.0 then
				table.remove(ts, i)
			end
		end
		if #ts >= AC_LIMITS.networker.safeActionsPerSec then
			return false
		end
		GameAdapter.frameSlotCount = GameAdapter.frameSlotCount + 1
		ts[#ts + 1] = now
		return true
	end
	GameAdapter.allowPacketNow = allowPacketNow

	function GameAdapter.getLocalRig()
		local er = GameAdapter.EntityReplicator
		return er and er.Entity or nil
	end

	function GameAdapter.getLocalBehavior()
		local rig = GameAdapter.getLocalRig()
		return rig and rig.Behavior or nil
	end

	function GameAdapter.getModelRoot(model)
		if typeof(model) ~= "Instance" then return nil end
		if model:IsA("BasePart") then return model end
		if not model:IsA("Model") then return nil end
		local hrp = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
		if hrp and hrp:IsA("BasePart") then return hrp end
		for _, partName in ipairs({ "Root", "RootPart", "Chest", "Torso", "UpperTorso", "Body", "Head" }) do
			local p = model:FindFirstChild(partName)
			if p and p:IsA("BasePart") then
				return p
			end
		end
		return model:FindFirstChildWhichIsA("BasePart")
	end

	function GameAdapter.getLocalCharacter()
		local ch = LocalPlayer.Character
		if not ch or not ch.Parent then return nil, nil, nil end
		local hrp = ch:FindFirstChild("HumanoidRootPart") or ch.PrimaryPart
		local hum = ch:FindFirstChildOfClass("Humanoid")
		if not hrp or not hum or hum.Health <= 0 then return nil, nil, nil end
		return ch, hrp, hum
	end

	function GameAdapter.isMenuBlocked()
		if LocalPlayer:GetAttribute("InMenu") == true or LocalPlayer:GetAttribute("InDialogue") == true then
			return true
		end
		local ss = LocalPlayer:GetAttribute("StoryScene")
		if LocalPlayer:GetAttribute("InCutscene") == true or (ss ~= nil and ss ~= false and ss ~= "") then
			return true
		end
		return false
	end

	local INCAP_BEHAVIORS = {
		"Dead", "Knocked", "Ragdolled", "Ragdoll",
		"Gripped", "AssassinationGrabbed", "HookShotGrabbed", "RepressGrabbed",
		"LapseBlueHeld", "VoidStruck", "RikaBitten", "HeatedBurstHeld", "Spiked", "RitualHeld",
		"PlayingDead",
		"Guardbreak",
	}

	-- Seconds of stun left as seen on this client; math.huge when the server gave no end time
	local function stunSecondsLeft(beh)
		local left = 0
		for name, b in pairs(beh:GetAllBehaviors()) do
			local tags = type(b.Tags) == "table" and b.Tags or {}
			if name == "Stun" or name == "TrueStun" or table.find(tags, "Stun") or table.find(tags, "TrueStun") then
				left = math.max(left, tonumber(b.LifeTime) or math.huge)
			end
		end
		return left
	end

	local cachedOwnedNodes = nil
	local cachedOwnedAt = 0
	local function getOwnedSkillNodes()
		local now = os.clock()
		if cachedOwnedNodes and (now - cachedOwnedAt) < 0.75 then
			return cachedOwnedNodes
		end
		cachedOwnedAt = now
		local st = GameAdapter.SkillTree
		if st and type(st.OwnedOf) == "function" then
			local ok, owned = pcall(st.OwnedOf, LocalPlayer)
			if ok and type(owned) == "table" then
				cachedOwnedNodes = owned
				return owned
			end
		end
		return cachedOwnedNodes or {}
	end
	GameAdapter.getOwnedSkillNodes = getOwnedSkillNodes

	function GameAdapter.getDefenseState()
		local now = os.clock()
		local ch, hrp, hum = GameAdapter.getLocalCharacter()
		if not ch then
			return { ok = false, reason = "no_character" }
		end
		if ClientCtx.StaffPaused then
			return { ok = false, reason = "staff_paused" }
		end
		if GameAdapter.isMenuBlocked() then
			return { ok = false, reason = "in_menu" }
		end
		if ch:GetAttribute("Died")
			or ch:GetAttribute("Limp") == true
			or ch:GetAttribute("HeldAt") ~= nil
			or ch:GetAttribute("Kneeling")
			or LocalPlayer:GetAttribute("Kneeling") ~= nil
			or ch:GetAttribute("KnockedDown") == true
			or ch:GetAttribute("St_Frozen") == true
			or hum:GetAttribute("Held") ~= nil
		then
			return { ok = false, reason = "char_incapacitated" }
		end
		if ch:GetAttribute("SpawnProtected") == true then
			return { ok = false, reason = "spawn_protected" }
		end

		local owned = getOwnedSkillNodes()
		local hasGhostDash = owned["def_ghost"] == true
		local hasAirSlip   = owned["def_slip.air"] == true
		local exhausted    = (ch:GetAttribute("Exhausted") == true) or (ch:GetAttribute("St_TraitWinded") == true)

		local beh = GameAdapter.getLocalBehavior()
		local stunned = false
		local guardbroken = false
		local swinging = false
		local blocking = GameAdapter.ourBlockHeld
		local blockCd = false
		local parryCd = false
		local feintCd = false
		local dashCd = false
		local dashing = false
		local inAction = false
		local stunLeft = 0

		if beh then
			for _, bName in ipairs(INCAP_BEHAVIORS) do
				if beh:GetBehavior(bName) ~= nil then
					if bName == "Guardbreak" then
						guardbroken = true
					else
						stunned = true
					end
				end
			end
			if beh:HasTag("Ragdoll") then
				stunned = true
			end
			-- A press sent now arrives one round trip after the state we see, so in an M1 chain the guard
			-- can go up in the gap between the end of the stun and the next hit
			stunLeft = stunSecondsLeft(beh)
			if stunLeft > ClientCtx.getWireRttMs() / 1000 - 0.005 then
				stunned = true
			end
			-- The removal of "Dashing" sometimes never replicates; the game itself ignores it after 0.8 s (DynamicMovement AddOns)
			if beh:GetBehavior("Dashing") == nil then
				GameAdapter.dashSeenAt = nil
			else
				GameAdapter.dashSeenAt = GameAdapter.dashSeenAt or now
				dashing = (now - GameAdapter.dashSeenAt) < 0.8
			end
			if beh:GetBehavior("PerfectDodge") ~= nil then
				dashing = true
			end
			if beh:GetBehavior("Block") ~= nil or beh:GetBehavior("Blocking") ~= nil or beh:GetBehavior("Parry") ~= nil then
				blocking = true
			end
			if beh:GetBehavior("Swing") ~= nil or beh:HasTag("Swing") then
				swinging = true
			end
			if beh:GetBehavior("Action") ~= nil or beh:HasTag("Action") then
				inAction = true
			end
			blockCd = beh:HasCooldown("Block")
			parryCd = beh:HasCooldown("Parry")
			feintCd = beh:HasCooldown("Feint")
			local cdDashMain = beh:HasCooldown("Dash")
			local cdDash1    = beh:HasCooldown("Dash1")
			local cdDash2    = beh:HasCooldown("Dash2")
			local cdDashBack = beh:HasCooldown("DashBack")
			if hasGhostDash then
				dashCd = (cdDash1 and cdDash2) or (cdDashMain and not cdDash1 and not cdDash2)
			else
				dashCd = cdDashMain or cdDash1 or cdDashBack
			end
			if (not dashCd) and hum.FloorMaterial == Enum.Material.Air and (not hasAirSlip) and beh:HasCooldown("AirDash") then
				dashCd = true
			end
		end

		local stateAttr = tostring(ch:GetAttribute("state") or "")
		if (stateAttr == "Stun" and stunLeft == 0) or stateAttr == "Guardbreak" or stateAttr == "Ragdoll" then
			stunned = true
		elseif stateAttr == "Block" then
			blocking = true
		end

		-- Predict in-flight M1 swing during the 0..90ms RTT before server replicates Behavior("Swing"),
		-- strictly ONLY for M1s pressed AFTER our last Feint (prevents double-M2 Heavy bug!)
		if (not swinging)
			and (GameAdapter.lastM1FireAt or 0) > (GameAdapter.lastFeintFireAt or 0)
			and (now - (GameAdapter.lastM1FireAt or 0)) < 0.22
		then
			swinging = true
		end

		local canBlock = (not stunned) and (not guardbroken) and (not dashing) and (not blockCd)
		local canParry = canBlock and (not parryCd) and (now >= GameAdapter.serverParryReadyAt)
		local canDodge = (not stunned) and (not guardbroken) and (not dashing) and (not exhausted) and (not dashCd)
			and (now >= GameAdapter.serverDodgeReadyAt)

		return {
			ok          = (not stunned) and (not guardbroken),
			canParry    = canParry,
			canBlock    = canBlock,
			canDodge    = canDodge,
			blocking    = blocking,
			ourBlockHeld = GameAdapter.ourBlockHeld,
			ourBlockAge = GameAdapter.ourBlockHeld and (now - GameAdapter.ourBlockDownAt) or 999,
			swinging    = swinging,
			feintCd     = feintCd,
			dashing     = dashing,
			exhausted   = exhausted,
			inAction    = inAction,
			doing       = beh and GameAdapter.behaviorNames(beh) or nil,
			guardRefused = GameAdapter.guardRefused(beh),
			stunned     = stunned,
			stunLeft    = stunLeft,
			guardbroken = guardbroken,
			posture     = tonumber(ch:GetAttribute("Posture")) or 0,
			weapon      = tostring(ch:GetAttribute("Weapon") or "Fist"),
			hpPct       = math.floor((hum.Health / math.max(hum.MaxHealth, 1)) * 100 + 0.5),
			moveSpeed   = math.floor(Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z).Magnitude * 10 + 0.5) / 10,
		}
	end

	-- The technique we are in the middle of, by the game's own name ("ReversalRedState"), or nil
	function GameAdapter.castingState(beh)
		local ok, found = pcall(function()
			for name in pairs(beh and beh:GetAllBehaviors() or {}) do
				name = tostring(name)
				-- A guard works in these three: 91%, 98% and 83% parried
				if name == "ChargingCE" or name:sub(-5) == "State" and name ~= "SprintState" and name ~= "ReversedCursedState"
					and (name ~= "CriticalState" or beh:GetBehavior("Critical") ~= nil)
				then
					return name
				end
			end
		end)
		return ok and found or nil
	end

	-- A guard raised in the middle of a technique or a charged punch does nothing: about 65 of 2,800 parried, half of them hit us
	-- (logs 2026-12-29, 41 users), whether we feint first or not. A dash works there: one in six is hit
	function GameAdapter.guardRefused(beh)
		local casting = GameAdapter.castingState(beh)
		if casting and casting ~= "ChargingCE" then return casting end
		return beh and beh:GetBehavior("PunchCharge") ~= nil and "PunchCharge" or nil
	end

	-- Let go of a key the player may be holding down. VirtualKeys only knows the keys it pressed itself and ignores the rest
	function GameAdapter.letGo(actionName)
		GameAdapter.heldActions[actionName] = nil
		local vk = GameAdapter.VirtualKeys
		if vk and type(vk.IsDown) == "function" and vk.IsDown(actionName) then
			pcall(vk.Press, actionName, false)
			return true
		end
		local ep = GameAdapter.EntityPacket
		if not (ep and ep.Input) or not allowPacketNow() then return false end
		pcall(function() ep.Input:Fire(actionName, false, {}) end)
		return true
	end

	-- What we are doing, by the game's own names, for the log: a refused guard always has its reason here
	function GameAdapter.behaviorNames(beh)
		local ok, names = pcall(function()
			local list = {}
			for name in pairs(beh:GetAllBehaviors()) do list[#list + 1] = tostring(name) end
			table.sort(list)
			return table.concat(list, " ")
		end)
		return ok and names or nil
	end

	-- Compute effective Parry & Perfect Parry window for LocalPlayer based on owned SkillTree nodes & Heavenly Restriction
	function GameAdapter.getEffectiveParryWindows()
		local now = os.clock()
		local baseWin = AC_LIMITS.guard.baseParryWindowSec
		local perfWin = AC_LIMITS.guard.perfectParryWindowSec
		local owned = getOwnedSkillNodes()
		local hasPerfectParry = (owned["def_perfect"] == true)

		if owned["def_read"] == true then
			baseWin = baseWin * AC_LIMITS.guard.defReadScale
		else
			local treeParry = tonumber(LocalPlayer:GetAttribute("TreeParry"))
			if treeParry and treeParry > 0 then
				baseWin = baseWin * (1 + treeParry)
			end
		end
		-- Heavenly Restriction passive: +25% parry window (Config.Heavenly.Passives.Parry = 0.25)
		if LocalPlayer:GetAttribute("Energy") == "none" then
			baseWin = baseWin * (1 + (AC_LIMITS.guard.heavenlyParryBonus or 0.25))
		end
		-- Chain Read: 2.0x on NEXT single parry within 10s after a true Perfect Parry (Combat/GuardFX Index=="Perfect")
		if owned["def_perfect.chain"] == true
			and (not GameAdapter.lastPerfectParryConsumed)
			and (now - GameAdapter.lastPerfectParryAt) <= 10.0
		then
			baseWin = baseWin * AC_LIMITS.guard.chainReadScale
		end
		if LocalPlayer:GetAttribute("FlowClarity") == true then
			baseWin = baseWin * 2.0
		end
		-- Shaken (BlackFlashTree.K.Shaken.Parry = 0.6, 3s after a Black Flash lands on us):
		-- SkillTree bf_shaken text: "parry window is 40% shorter and guard wears down 30% faster".
		if LocalPlayer:GetAttribute("St_Shaken") == true then
			baseWin = baseWin * (AC_LIMITS.guard.shakenParryScale or 0.6)
		end
		return baseWin, perfWin, hasPerfectParry
	end

	function GameAdapter.markPerfectParry(now)
		local t = now or os.clock()
		GameAdapter.lastPerfectParryAt = t
		GameAdapter.lastPerfectParryConsumed = false
		GameAdapter.serverParryReadyAt = 0
		local owned = getOwnedSkillNodes()
		if owned["def_read.flow"] == true or owned["ks_counter"] == true then
			GameAdapter.serverDodgeReadyAt = 0
		end
	end

	function GameAdapter.onParryOutcome(_now)
		GameAdapter.serverParryReadyAt = 0
		if GameAdapter.ourBlockHeld and GameAdapter.ourBlockSoftReleaseAt then
			GameAdapter.ourBlockReleaseAt = math.min(GameAdapter.ourBlockReleaseAt, GameAdapter.ourBlockSoftReleaseAt)
		end
		GameAdapter.lastPerfectParryConsumed = true
		local owned = getOwnedSkillNodes()
		if owned["def_read.flow"] == true or owned["ks_counter"] == true then
			GameAdapter.serverDodgeReadyAt = 0
		end
	end

	function GameAdapter.onPerfectDodgeOutcome(_now)
		local owned = getOwnedSkillNodes()
		if owned["def_slip.rebound"] == true or owned["def_ghost"] == true then
			GameAdapter.serverDodgeReadyAt = 0
		end
	end

	function GameAdapter.onHitOutcome(now)
		GameAdapter.ourBlockHeld = false
		GameAdapter.ourBlockReleaseAt = 0
		GameAdapter.lastHitOutcomeAt = now or os.clock()
	end

	-- Feint own M1/Critical windup (M2) right before defensive action
	function GameAdapter.tapFeint()
		local now = os.clock()
		if now - GameAdapter.lastFeintFireAt < 0.24 then return false end
		if not allowPacketNow() then return false end
		GameAdapter.lastFeintFireAt = now
		GameAdapter.lastM1FireAt = 0
		local vk = GameAdapter.VirtualKeys
		if vk and type(vk.Tap) == "function" then
			pcall(vk.Tap, "M2")
			return true
		end
		local ep = GameAdapter.EntityPacket
		if ep and ep.Input then
			pcall(function()
				ep.Input:Fire("M2", true, {})
				task.delay(0.05, function()
					if isAliveEpoch() then pcall(function() ep.Input:Fire("M2", false, {}) end) end
				end)
			end)
			return true
		end
		return false
	end

	-- The game's packet signal is a plain linked list: disconnecting a node twice, or one that is already
	-- cut off, detaches every listener added later. Repair the tail before touching it, disconnect once.
	function GameAdapter.connectVisualPacket(fn)
		local signal = GameAdapter.VisualPacket and GameAdapter.VisualPacket.OnClientEvent
		if not signal then return nil end
		local function find(target)
			local node = signal
			for _ = 1, 256 do
				if node.Next == target then return node end
				node = node.Next
				if node == signal then return nil end
			end
		end
		signal.Previous = find(signal) or signal.Previous
		local mine = signal:Connect(fn)
		return {
			Disconnect = function()
				local before = mine and find(mine)
				if before then
					before.Next = mine.Next
					mine.Next.Previous = before
				end
				mine = nil
			end,
		}
	end

	-- A guard sent during our own swing: "raise" sends it again, "wait" looks again next frame, "stop" gives up.
	-- blocked: the swing was still running at the last try, so that one was lost. sinceSent, ping, left: seconds
	function GameAdapter.raiseAgain(tries, inSwing, blocked, sinceSent, ping, left)
		if tries == 0 then return "raise" end
		if tries >= 2 or not blocked or left < 0 then return "stop" end
		-- Until a round trip is over the last guard may still show up, and a second press would drop it
		if inSwing or sinceSent < math.max(0.105, ping + 0.03) then return "wait" end
		return "raise"
	end

	-- Edge-triggered Block Raise (Parry)
	function GameAdapter.pressBlock(holdSec, needFeintFirst, opts)
		GameAdapter.init()
		local now = os.clock()
		local effWin = (type(opts) == "table" and tonumber(opts.effParryWin)) or AC_LIMITS.guard.baseParryWindowSec
		local maxHoldCap = (type(opts) == "table" and opts.maxHold) or math.clamp(effWin + 0.08, 0.34, 0.52)
		local targetHold = math.clamp(tonumber(holdSec) or 0.20, 0.14, maxHoldCap)
		local isBlockBypass = (type(opts) == "table" and opts.blockBypass == true)
		local isGuardOnly   = (type(opts) == "table" and opts.guardOnly == true)
		local wasSwinging   = (type(opts) == "table" and opts.wasSwinging == true)
		local nextHitEta    = (type(opts) == "table" and tonumber(opts.hitEta)) or 0.08

		-- If our own block is still active and next hit lands strictly INSIDE our existing parry window
		-- (or we are holding a static guard fallback), extend smoothly without burning another packet!
		if GameAdapter.ourBlockHeld then
			local heldAge = now - GameAdapter.ourBlockDownAt
			if (not isBlockBypass) and (isGuardOnly or (heldAge + math.max(nextHitEta, 0)) < (effWin - 0.045)) then
				GameAdapter.ourBlockReleaseAt = math.max(GameAdapter.ourBlockReleaseAt, now + targetHold)
				return true, isGuardOnly and "guard_extended" or "extended_fresh"
			end
			-- Drop stale guard first; if we have > 25ms margin, let the next frame raise Block(true)
			-- in a distinct Networker flush so server clearly sees the falling + rising edge!
			GameAdapter.releaseBlock("refresh_parry")
			if nextHitEta > 0.025 then
				return false, "refresh_drop"
			end
		end

		if now - GameAdapter.lastBlockFireAt < AC_LIMITS.networker.minToggleGapSec then
			return false, "rate_gap"
		end

		if needFeintFirst and S.parry.feintOwnSwing then
			GameAdapter.tapFeint()
		end

		if not allowPacketNow() then
			return false, "flood_guard"
		end

		GameAdapter.lastBlockFireAt = now
		GameAdapter.ourBlockHeld = true
		GameAdapter.ourBlockDownAt = now
		GameAdapter.ourBlockSoftReleaseAt = now + targetHold
		GameAdapter.ourBlockReleaseAt = now + targetHold + (type(opts) == "table" and tonumber(opts.extraHold) or 0)

		local vk = GameAdapter.VirtualKeys
		if vk and type(vk.Press) == "function" then
			if type(vk.IsDown) == "function" and vk.IsDown("Block") then
				pcall(vk.Press, "Block", false)
			end
			pcall(vk.Press, "Block", true)
		elseif GameAdapter.EntityPacket and GameAdapter.EntityPacket.Input then
			pcall(function() GameAdapter.EntityPacket.Input:Fire("Block", true, {}) end)
		else
			GameAdapter.ourBlockHeld = false
			return false, "no_adapter"
		end

		local myBlockAt = GameAdapter.ourBlockDownAt
		-- While we cast or charge the server refuses a guard (Toji, 2 of 2 during Reversal Red). Stop the charge, and raise
		-- the guard again the moment the cast is over if the hit is still to come
		local casting = GameAdapter.castingState(GameAdapter.getLocalBehavior())
		if casting then
			if casting == "ChargingCE" then GameAdapter.letGo("Charge") end
			GameAdapter.ourBlockReleaseAt = math.max(GameAdapter.ourBlockReleaseAt, now + nextHitEta + 0.15)
			task.spawn(function()
				while isAliveEpoch() and GameAdapter.ourBlockHeld and GameAdapter.ourBlockDownAt == myBlockAt do
					task.wait()
					local beh = GameAdapter.getLocalBehavior()
					if not beh or beh:GetBehavior("Parry") ~= nil or beh:GetBehavior("Blocking") ~= nil then return end
					if not GameAdapter.castingState(beh) then
						if os.clock() - myBlockAt < 0.105 then continue end -- the first press may still be on its way
						if not allowPacketNow() then return end
						GameAdapter.ourBlockDownAt = os.clock()
						GameAdapter.ourBlockReleaseAt = math.max(GameAdapter.ourBlockReleaseAt, os.clock() + 0.18)
						if vk and type(vk.Press) == "function" then
							pcall(vk.Press, "Block", false)
							pcall(vk.Press, "Block", true)
						elseif GameAdapter.EntityPacket and GameAdapter.EntityPacket.Input then
							pcall(function()
								GameAdapter.EntityPacket.Input:Fire("Block", false, {})
								GameAdapter.EntityPacket.Input:Fire("Block", true, {})
							end)
						end
						return
					end
				end
			end)
		-- Server drops 0ms Feint+Block pulses while Swing is canceling (~100ms RTT); confirm & re-pulse once if dropped
		elseif (needFeintFirst or wasSwinging) and S.parry.feintOwnSwing then
			-- While Feint recharges the swing can't be cancelled and every guard inside it is lost (70% of those hits landed,
			-- 29% with Feint ready; logs of v5.0). So the guard goes up once more the moment the swing is over
			local hitAt = now + nextHitEta
			task.spawn(function()
				local sent, tries, blocked = myBlockAt, 0, false
				task.wait(0.105)
				while isAliveEpoch() and GameAdapter.ourBlockHeld and GameAdapter.ourBlockDownAt == sent do
					local behNow = GameAdapter.getLocalBehavior()
					if not behNow or behNow:GetBehavior("Parry") ~= nil or behNow:GetBehavior("Blocking") ~= nil or behNow:GetBehavior("Block") ~= nil
						or behNow:HasTag("Stun") or behNow:HasTag("TrueStun") or behNow:HasTag("Ragdoll") or behNow:GetBehavior("Guardbreak") ~= nil
					then
						return
					end
					local clk = os.clock()
					local inSwing = behNow:GetBehavior("Swing") ~= nil or behNow:HasTag("Swing")
					local again = GameAdapter.raiseAgain(tries, inSwing, blocked, clk - sent, ClientCtx.getPingMs() / 1000, hitAt - clk)
					if again == "stop" then return end
					if again == "raise" then
						if not allowPacketNow() then return end
						tries, blocked, sent = tries + 1, inSwing, clk
						GameAdapter.ourBlockDownAt = clk
						GameAdapter.ourBlockReleaseAt = math.max(GameAdapter.ourBlockReleaseAt, clk + 0.18)
						if vk and type(vk.Press) == "function" then
							pcall(vk.Press, "Block", false)
							pcall(vk.Press, "Block", true)
						elseif GameAdapter.EntityPacket and GameAdapter.EntityPacket.Input then
							pcall(function()
								GameAdapter.EntityPacket.Input:Fire("Block", false, {})
								GameAdapter.EntityPacket.Input:Fire("Block", true, {})
							end)
						end
					end
					task.wait()
				end
			end)
		end
		return true, isGuardOnly and "guard_raised" or "raised"
	end

	function GameAdapter.releaseBlock(reason)
		if not GameAdapter.ourBlockHeld then return false end
		local now = os.clock()
		GameAdapter.ourBlockHeld = false
		GameAdapter.ourBlockReleaseAt = 0

		-- Rely on live replicated Behavior:HasCooldown("Block"/"Parry") in getDefenseState(),
		-- applying only a tiny toggle debounce so we never self-lockout before follow-up swings.
		if reason == "feint_cancel" or reason == "expired" then
			GameAdapter.serverParryReadyAt = math.max(GameAdapter.serverParryReadyAt, now + 0.04)
		end

		local vk = GameAdapter.VirtualKeys
		if vk and type(vk.Press) == "function" then
			pcall(vk.Press, "Block", false)
		elseif GameAdapter.EntityPacket and GameAdapter.EntityPacket.Input then
			pcall(function() GameAdapter.EntityPacket.Input:Fire("Block", false, {}) end)
		end
		GameAdapter.releaseSentAt = now
		return true
	end

	-- The server drops a release that arrives while we are stunned and keeps us blocking, which blocks
	-- dodges and new parries. Send it again until the block is really gone.
	function GameAdapter.confirmRelease(now)
		if not GameAdapter.releaseSentAt or GameAdapter.ourBlockHeld then return end
		local beh = GameAdapter.getLocalBehavior()
		local since = now - GameAdapter.releaseSentAt
		if not beh or beh:GetBehavior("Blocking") == nil then
			-- a block of ours can still arrive after its release, so keep an eye on it for a while
			if since > 30 then GameAdapter.releaseSentAt = nil end
		elseif since > ClientCtx.getWireRttMs() / 1000 + 0.05
			and not UserInputService:IsKeyDown(Enum.KeyCode.F) and allowPacketNow()
		then
			GameAdapter.releaseSentAt = now
			local vk = GameAdapter.VirtualKeys
			if vk and type(vk.Press) == "function" and type(vk.IsDown) == "function" and vk.IsDown("Block") then
				pcall(vk.Press, "Block", false)
			elseif GameAdapter.EntityPacket and GameAdapter.EntityPacket.Input then
				pcall(function() GameAdapter.EntityPacket.Input:Fire("Block", false, {}) end)
			end
		end
	end

	-- A guard or a dash the server never ended keeps us "busy": no weapon change, no server change
	function GameAdapter.unstick()
		local beh, ep = GameAdapter.getLocalBehavior(), GameAdapter.EntityPacket
		if not beh or not ep or not ep.Input or GameAdapter.ourBlockHeld then return end
		if beh:GetBehavior("Blocking") ~= nil and not UserInputService:IsKeyDown(Enum.KeyCode.F) and allowPacketNow() then
			pcall(function() ep.Input:Fire("Block", false, {}) end)
		end
		if beh:GetBehavior("Dashing") ~= nil and allowPacketNow() then -- the next dash ends the old one
			pcall(function() ep.Input:Fire("Dash", true, "W") end)
			task.delay(0.06, function()
				if isAliveEpoch() then pcall(function() ep.Input:Fire("Dash", false, "W") end) end
			end)
		end
	end

	-- Wall-checked Directional Roll Solver ("A" | "D" | "S" | "W")
	-- Uses hrp.CollisionGroup + PerfectDodge exclusion filter so we never roll into solid walls or beams!
	function GameAdapter.solveRollDirection(threatOrigin, threatDir, preferLateral)
		local ch, hrp = GameAdapter.getLocalCharacter()
		if not ch or not hrp then return "S" end
		if not S.parry.directionalRoll then
			-- Mirror ClientInput/Dash.luau held WASD direction (and Mobile thumbstick MoveDirection)
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then return "S" end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) then return "A" end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) then return "D" end
			if UserInputService:IsKeyDown(Enum.KeyCode.W) then return "W" end
			local humM = ch:FindFirstChildOfClass("Humanoid")
			if humM and humM.MoveDirection.Magnitude > 0.25 then
				local md = Vector3.new(humM.MoveDirection.X, 0, humM.MoveDirection.Z).Unit
				local cfM = hrp.CFrame
				local fwdDot = md:Dot(Vector3.new(cfM.LookVector.X, 0, cfM.LookVector.Z).Unit)
				local rightDot = md:Dot(Vector3.new(cfM.RightVector.X, 0, cfM.RightVector.Z).Unit)
				if math.abs(fwdDot) >= math.abs(rightDot) then
					return fwdDot >= 0 and "W" or "S"
				else
					return rightDot >= 0 and "D" or "A"
				end
			end
			return nil
		end

		local cf = hrp.CFrame
		local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
		if look.Magnitude < 0.01 then look = Vector3.new(0, 0, -1) else look = look.Unit end
		if right.Magnitude < 0.01 then right = Vector3.new(1, 0, 0) else right = right.Unit end

		local lineVec = nil
		if typeof(threatDir) == "Vector3" then
			local flatDir = Vector3.new(threatDir.X, 0, threatDir.Z)
			if flatDir.Magnitude > 0.05 then lineVec = flatDir.Unit end
		end
		local awayVec = nil
		if typeof(threatOrigin) == "Vector3" then
			local d = hrp.Position - threatOrigin
			local flat = Vector3.new(d.X, 0, d.Z)
			if flat.Magnitude > 0.05 then awayVec = flat.Unit end
		end
		if not lineVec then lineVec = awayVec end
		if not awayVec then awayVec = lineVec end

		local dirMap = {
			{ key = "D", vec = right },
			{ key = "A", vec = -right },
			{ key = "S", vec = -look },
			{ key = "W", vec = look },
		}

		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		rayParams.RespectCanCollide = true
		pcall(function() rayParams.CollisionGroup = hrp.CollisionGroup end)
		local world = Workspace:FindFirstChild("World")
		local excl = { ch }
		if world then
			if world:FindFirstChild("Entities") then excl[#excl + 1] = world.Entities end
			if world:FindFirstChild("Debris") then excl[#excl + 1] = world.Debris end
		end
		rayParams.FilterDescendantsInstances = excl

		local hum = ch:FindFirstChildOfClass("Humanoid")
		local moveUnit = (hum and hum.MoveDirection.Magnitude > 0.2) and hum.MoveDirection.Unit or nil

		local bestKey = "D"
		local bestScore = -1e9
		for _, cand in ipairs(dirMap) do
			local hit = Workspace:Raycast(hrp.Position, cand.vec * 11, rayParams)
			local clearance = hit and (hit.Position - hrp.Position).Magnitude or 11
			local score = clearance * 2.0
			-- Hard-penalize tight walls (< 6 studs) so lateral bonus never forces rolling into solid geometry
			if clearance < 6.0 then
				score = score - (6.0 - clearance) * 8.0
			end

			if lineVec then
				local absDotLine = math.abs(cand.vec:Dot(lineVec))
				local dotAway = awayVec and cand.vec:Dot(awayVec) or 0
				if preferLateral then
					-- Beams / charges: get strictly perpendicular to line of fire first
					score = score + (1.0 - absDotLine) * 14.0 + dotAway * 3.0
				else
					-- Melee / AoE: favor moving away from origin + off-axis from lunge vector (never into beam line)
					score = score + dotAway * 8.0 + (1.0 - absDotLine) * 6.0
				end
			end

			if moveUnit then
				score = score + cand.vec:Dot(moveUnit) * 2.5
			end

			if score > bestScore then
				bestScore = score
				bestKey = cand.key
			end
		end
		return bestKey
	end

	function GameAdapter.fireDodge(dirKey, needFeintFirst, opts)
		GameAdapter.init()
		local now = os.clock()
		if now - GameAdapter.lastDashFireAt < 0.18 then
			return false, "dash_rate_gap"
		end

		if GameAdapter.ourBlockHeld then
			GameAdapter.releaseBlock("switch_to_dodge")
			-- When we have > 32ms before impact, let Block(false) flush on its own 1/60s Networker frame
			-- so the server clears guard state before receiving Dash(true) on the very next frame!
			local hitEta = (type(opts) == "table" and tonumber(opts.hitEta)) or 0
			if hitEta > 0.032 then
				return false, "dodge_drop_block"
			end
		end
		local wasSwinging = (type(opts) == "table" and opts.wasSwinging == true)
		if needFeintFirst and S.parry.feintOwnSwing then
			GameAdapter.tapFeint()
		end
		if not allowPacketNow() then
			return false, "flood_guard"
		end

		local owned = getOwnedSkillNodes()
		GameAdapter.lastDashFireAt = now
		GameAdapter.serverDodgeReadyAt = now + ((owned["def_ghost"] == true) and 0.22 or 0.55)

		local ep = GameAdapter.EntityPacket
		if ep and ep.Input then
			pcall(function()
				ep.Input:Fire("Dash", true, dirKey)
				task.delay(0.06, function()
					if isAliveEpoch() then
						pcall(function() ep.Input:Fire("Dash", false, dirKey) end)
					end
				end)
			end)
			if (needFeintFirst or wasSwinging) and S.parry.feintOwnSwing then
				local myDashAt = GameAdapter.lastDashFireAt
				task.delay(0.105, function()
					if not isAliveEpoch() or GameAdapter.lastDashFireAt ~= myDashAt then return end
					local behNow = GameAdapter.getLocalBehavior()
					local dashing = GameAdapter.dashSeenAt and os.clock() - GameAdapter.dashSeenAt < 0.8
					if behNow and not dashing and behNow:GetBehavior("PerfectDodge") == nil then
						if behNow:HasTag("Stun") or behNow:HasTag("TrueStun") or behNow:HasTag("Ragdoll") or behNow:GetBehavior("Guardbreak") ~= nil then
							return
						end
						if not allowPacketNow() then return end
						pcall(function()
							ep.Input:Fire("Dash", true, dirKey)
							task.delay(0.06, function()
								if isAliveEpoch() then pcall(function() ep.Input:Fire("Dash", false, dirKey) end) end
							end)
						end)
					end
				end)
			end
			return true, dirKey or "neutral"
		elseif GameAdapter.VirtualKeys then
			pcall(GameAdapter.VirtualKeys.Tap, "Dash")
			return true, "virtual_tap"
		end
		return false, "no_adapter"
	end

	-- Utility / non-offensive abilities skipped by offensive Auto Skill rotation
	-- (still castable explicitly via GameAdapter.fireHotbarMove("Veil" / "Simple Domain" / etc.))
	local NON_OFFENSIVE_SKILLS = {
		["Veil"]                      = true,
		["Simple Domain"]             = true,
		["Hollow Wicker Basket"]      = true,
		["Falling Blossom Emotion"]   = true,
		["Reversed Cursed Technique"] = true,
		["Angelic Flight"]            = true,
		["Teleport"]                  = true,
		["Learn"]                     = true,
		["Unseal"]                    = true,
		["Arsenal"]                   = true,
	}

	local cachedConfigCosts = nil
	local function getSkillCastCost(skillName)
		if cachedConfigCosts == nil then
			cachedConfigCosts = false
			pcall(function()
				local titan = ReplicatedStorage:FindFirstChild("Titan")
				local cfgMod = titan and titan:FindFirstChild("Config")
				local cfg = cfgMod and require(cfgMod)
				if type(cfg) == "table" and type(cfg.CursedEnergy) == "table" and type(cfg.CursedEnergy.Costs) == "table" then
					cachedConfigCosts = cfg.CursedEnergy.Costs
				end
			end)
		end
		local entry = type(cachedConfigCosts) == "table" and cachedConfigCosts[skillName]
		return (type(entry) == "table" and tonumber(entry.Cast)) or 0
	end

	local function isAbilityToolReady(tool, offensiveOnly)
		if not tool or not tool.Parent or not tool:IsA("Tool") then return false end
		if tool:GetAttribute("WeaponClass") == nil then return false end
		if offensiveOnly and NON_OFFENSIVE_SKILLS[tool.Name] then return false end

		-- 1. Real server cooldown check (TitanHUD/init.luau:620-622)
		local beh = GameAdapter.getLocalBehavior()
		if beh then
			-- HasCooldown adds "Cooldown" itself. With it in here too, no skill with a space in its name was ever cooling down
			local cdKey = string.gsub(string.gsub(tool.Name, " and ", "And"), "%s", "")
			if beh:HasCooldown(cdKey) or beh:HasCooldown(tool.Name) then
				return false
			end
		end

		-- 2. Real Cursed Energy affordability check (TitanHUD/init.luau:821-828)
		local castCost = getSkillCastCost(tool.Name)
		if castCost > 0 then
			local totalCe = (tonumber(LocalPlayer:GetAttribute("CursedEnergy")) or 0)
				+ (tonumber(LocalPlayer:GetAttribute("CursedReservoir")) or 0)
			if totalCe < castCost then
				return false
			end
		end

		-- 3. Zone / Vessel unlock gate (TitanHUD/init.luau:830-846, 903-911)
		local zoneNeed = tonumber(tool:GetAttribute("ZoneNeed"))
		if zoneNeed and (tonumber(LocalPlayer:GetAttribute("Zone")) or 0) + 0.001 < zoneNeed
			and LocalPlayer:GetAttribute("ZoneOverdrive") ~= true
		then
			return false
		end
		local vesselAt = tonumber(tool:GetAttribute("VesselAt"))
		if tool:GetAttribute("VesselKey") ~= nil and vesselAt then
			local _, _, hum = GameAdapter.getLocalCharacter()
			if hum and hum.Health > (hum.MaxHealth * vesselAt + 0.001) then
				return false
			end
		end
		return true
	end

	-- Fire an ability Tool through the exact ClientInput path (ClientInput/init.luau:49-57):
	-- Aim at targetPos -> EntityPacket.Input:Fire("Ability", true, tool) -> release HoldKey if applicable
	local function triggerAbilityTool(tool, targetPos)
		if not allowPacketNow() then return false end
		local ep = GameAdapter.EntityPacket
		if ep and ep.Input then
			pcall(function()
				if typeof(targetPos) == "Vector3" then
					ep.Input:Fire("Aim", true, targetPos)
				end
				ep.Input:Fire("Ability", true, tool)
				if tool:GetAttribute("HoldKey") == true then
					task.delay(0.18, function()
						if isAliveEpoch() and tool and tool.Parent then
							pcall(function() ep.Input:Fire("Ability", false, tool) end)
						end
					end)
				end
			end)
			return true
		end
		-- Fallback: TitanHUD EquipTool path triggers ClientInput.onChildAdded
		local _, _, hum = GameAdapter.getLocalCharacter()
		if hum then
			local ok = pcall(function() hum:EquipTool(tool) end)
			return ok
		end
		return false
	end

	function GameAdapter.fireHotbarMove(moveName, targetPos)
		GameAdapter.init()
		if not moveName or moveName == "" then return false end
		local foundTool = nil
		for _, container in ipairs({ LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character }) do
			local tool = container and container:FindFirstChild(moveName)
			if tool and tool:IsA("Tool") then
				foundTool = tool
				break
			end
		end
		if not foundTool or not isAbilityToolReady(foundTool, false) then return false end
		if triggerAbilityTool(foundTool, targetPos) then
			return true, foundTool.Name
		end
		return false
	end

	function GameAdapter.isMoveReady(moveName)
		for _, container in ipairs({ LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character }) do
			local tool = container and container:FindFirstChild(moveName)
			if tool then return isAbilityToolReady(tool, false) end
		end
		return false
	end

	-- Cooldown-aware, CE-checked, Aim-locked hotbar skill trigger (Slot 1..10, ClientInput/TitanHUD v1301)
	function GameAdapter.fireHotbarSlot(slotNum, targetPos)
		GameAdapter.init()
		local s = tonumber(slotNum)
		if not s or s < 1 or s > 10 then return false end
		s = math.floor(s)
		local barNow = LocalPlayer:GetAttribute("BarNow")
		local attrName = (barNow == 3 and "HotbarSlot3") or (barNow == 2 and "HotbarSlot2") or "HotbarSlot"
		local matchedTool = nil
		for _, container in ipairs({ LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character }) do
			if container then
				for _, ch in ipairs(container:GetChildren()) do
					if ch:IsA("Tool") and (ch:GetAttribute(attrName) == s or (barNow ~= 2 and barNow ~= 3 and ch:GetAttribute("BarPlaceNow") == s)) then
						matchedTool = ch
						break
					end
				end
			end
			if matchedTool then break end
		end
		if not matchedTool or not isAbilityToolReady(matchedTool, true) then return false end
		-- Not attacks: Veil eats the energy, and an untamed shikigami starts its taming boss fight
		if matchedTool.Name == "Veil" then return false end
		-- Burst is saved for the combo breaker
		if matchedTool.Name == "Burst" and S.parry.enabled and S.parry.comboBreaker then return false end
		if matchedTool:GetAttribute("WeaponClass") == "Ten Shadows"
			and not table.find(tostring(LocalPlayer:GetAttribute("TamedShadows") or ""):split(","), matchedTool.Name)
		then
			return false
		end
		if triggerAbilityTool(matchedTool, targetPos) then
			return true, matchedTool.Name
		end
		return false
	end

	-- Rate-guarded ClientInput action tap ("M1", "Critical", "Weapon", "Execute", "Carry", "CursedSense")
	function GameAdapter.tapAction(actionName, fallbackDownArg, fallbackUpArg)
		GameAdapter.init()
		if type(actionName) ~= "string" or actionName == "" then return false end
		if not allowPacketNow() then return false end
		if actionName == "M1" or actionName == "Critical" then
			GameAdapter.lastM1FireAt = os.clock()
		end
		local vk = GameAdapter.VirtualKeys
		if vk and type(vk.Tap) == "function" then
			local ok = pcall(vk.Tap, actionName)
			if ok then return true end
		end
		local ep = GameAdapter.EntityPacket
		if ep and ep.Input then
			local downArg = (fallbackDownArg ~= nil) and fallbackDownArg or {}
			local upArg = (fallbackUpArg ~= nil) and fallbackUpArg or {}
			pcall(function()
				ep.Input:Fire(actionName, true, downArg)
				task.delay(0.055, function()
					if isAliveEpoch() then
						pcall(function() ep.Input:Fire(actionName, false, upArg) end)
					end
				end)
			end)
			return true
		end
		return false
	end

	local RANGED_WEAPON_RANGES = {
		DualPistols = 78,
		Glock       = 72,
		Bow         = 140,
	}

	function GameAdapter.isRangedWeapon(ch)
		local c = ch or LocalPlayer.Character
		local w = c and tostring(c:GetAttribute("Weapon") or "") or ""
		local rng = RANGED_WEAPON_RANGES[w]
		return rng ~= nil, w, rng or 0
	end

	-- Sends a direct Aim target coordinate via EntityPacket.Input (PacketId = 3)
	function GameAdapter.fireAim(pos)
		if typeof(pos) ~= "Vector3" then return false end
		GameAdapter.init()
		local ep = GameAdapter.EntityPacket
		if not (ep and ep.Input) or not allowPacketNow() then return false end
		pcall(function() ep.Input:Fire("Aim", true, pos) end)
		return true
	end

	-- One aimed M1 shot/punch at a point, without moving the camera
	function GameAdapter.strikeAt(pos)
		GameAdapter.init()
		local ep = GameAdapter.EntityPacket
		local _, hrp = GameAdapter.getLocalCharacter()
		if not (ep and ep.Input) or not hrp or not allowPacketNow() then return false end
		GameAdapter.lastM1FireAt = os.clock()
		local dir = pos - hrp.Position
		pcall(function()
			ep.Input:Fire("Aim", true, pos)
			ep.Input:Fire("M1", true, "Default")
			task.delay(0.055, function()
				if isAliveEpoch() then pcall(function() ep.Input:Fire("M1", false, dir.Magnitude > 0.05 and dir.Unit or Vector3.zero) end) end
			end)
		end)
		return true
	end

	-- One aimed Critical (R) shot/heavy at a point (e.g. DualPistols double-shot heavy)
	function GameAdapter.criticalAt(pos)
		GameAdapter.init()
		local ep = GameAdapter.EntityPacket
		if not (ep and ep.Input) or not allowPacketNow() then return false end
		GameAdapter.lastM1FireAt = os.clock()
		pcall(function()
			if typeof(pos) == "Vector3" then ep.Input:Fire("Aim", true, pos) end
			ep.Input:Fire("Critical", true, {})
			task.delay(0.055, function()
				if isAliveEpoch() then pcall(function() ep.Input:Fire("Critical", false, {}) end) end
			end)
		end)
		return true
	end

	-- Rate-guarded continuous hold action (e.g. "Charge" Cursed Energy)
	function GameAdapter.setHoldAction(actionName, wantDown)
		GameAdapter.init()
		local cur = GameAdapter.heldActions[actionName] == true
		if cur == (wantDown == true) then return true end
		if wantDown and not allowPacketNow() then return false end
		GameAdapter.heldActions[actionName] = (wantDown == true)
		local vk = GameAdapter.VirtualKeys
		if vk and type(vk.Press) == "function" then
			pcall(vk.Press, actionName, wantDown == true)
			return true
		end
		local ep = GameAdapter.EntityPacket
		if ep and ep.Input then
			pcall(function() ep.Input:Fire(actionName, wantDown == true, {}) end)
			return true
		end
		return false
	end
end
