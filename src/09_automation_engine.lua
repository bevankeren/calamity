-- ============================================================================
-- FLUFFY (CALAMITY) — 09 UNIFIED PROGRESSION & AUTOMATION ENGINE
-- Defense-first state machine: yields 100% priority to Auto Parry & Auto QTE,
-- reuses zero-BodyMover speed-capped flight (<= 92 st/s), and enforces all
-- verified server preconditions (Shrine Kneeling, RaidZone, SafeZone, Networker).
-- ============================================================================
local Automation = {
	status          = "Idle",
	activeTask      = "None",
	queueNote       = "Queue idle",
	jobSummary      = "No active job",
	raidSummary     = "Outside raid",
	unlockingShrine = false,
	stats = {
		kills       = 0,
		loots       = 0,
		missions    = 0,
		raidWaves   = 0,
		statsSpent  = 0,
	},
}
ClientCtx.Automation = Automation

local InstaKill = {
	status      = "Off",
	ownedNearby = 0,
	totalNearby = 0,
	kills       = 0,
	attempts    = 0,
}
ClientCtx.InstaKill = InstaKill

do (function()
	local GameAdapter = ClientCtx.GameAdapter
	local ParryEngine = ClientCtx.ParryEngine
	local Minigames   = ClientCtx.Minigames
	local Movement    = ClientCtx.Movement
	local rng         = Random.new()
	local okVim, VIM  = pcall(function() return game:GetService("VirtualInputManager") end)
	if not okVim then VIM = nil end

	local function tapKeyCodeSafe(kc)
		if not VIM or not kc then return false end
		local ok = pcall(function()
			VIM:SendKeyEvent(true, kc, false, game)
			task.delay(0.05, function()
				pcall(function() VIM:SendKeyEvent(false, kc, false, game) end)
			end)
		end)
		return ok
	end

	local ShrineMod        = nil
	local RaidsMod         = nil
	local MissionsMod      = nil
	local MissionMarkers   = nil
	local MissionPickupMod = nil

	pcall(function()
		local titan = ReplicatedStorage:FindFirstChild("Titan")
		if titan then
			if titan:FindFirstChild("Shrine") then ShrineMod = require(titan.Shrine) end
			if titan:FindFirstChild("Raids") then RaidsMod = require(titan.Raids) end
			if titan:FindFirstChild("Missions") then MissionsMod = require(titan.Missions) end
		end
	end)
	pcall(function()
		local vis = ReplicatedStorage:FindFirstChild("Utilities")
			and ReplicatedStorage.Utilities:FindFirstChild("Visuals")
		if vis then
			if vis:FindFirstChild("MissionMarkers") then MissionMarkers = require(vis.MissionMarkers) end
			if vis:FindFirstChild("MissionPickup") then MissionPickupMod = require(vis.MissionPickup) end
		end
	end)

	-- List without the missing entries; ipairs would stop at the first one
	local function present(...)
		local list = {}
		for i = 1, select("#", ...) do
			local value = select(i, ...)
			if value then list[#list + 1] = value end
		end
		return list
	end

	local function getRemotes()
		return GameAdapter.Remotes
			or (ReplicatedStorage:FindFirstChild("Titan") and ReplicatedStorage.Titan:FindFirstChild("Remotes"))
	end

	local function getRemote(name, className)
		local remFolder = getRemotes()
		local r = remFolder and remFolder:FindFirstChild(name)
		if r and (not className or r:IsA(className)) then
			return r
		end
		return nil
	end

	local function myMissionRunId()
		local mw = LocalPlayer:GetAttribute("MissionWith")
		return (type(mw) == "number") and mw or LocalPlayer.UserId
	end

	-- ========================================================================
	-- RUNTIME STATE, ANTI-STUCK BLACKLIST & CLEANUP
	-- ========================================================================
	local targetBlacklist   = setmetatable({}, { __mode = "k" }) -- [Instance] = expireClock
	local promptAttempts    = setmetatable({}, { __mode = "k" }) -- [ProximityPrompt] = count
	local promptBlacklist   = setmetatable({}, { __mode = "k" }) -- [ProximityPrompt] = expireClock
	local ikPending         = setmetatable({}, { __mode = "k" }) -- [Model] = { hum, beforeHp, tries, nextTryAt, restoreAt, backoffUntil }
	local lastSimPulseAt    = 0

	-- Insta Kill Network-Ownership Glow (Green = owned by us, Red = not owned)
	local IK_COL_OWNED      = Color3.fromRGB(88, 232, 136)
	local IK_COL_UNOWNED    = Color3.fromRGB(238, 82, 82)
	local ikChamsFolder     = nil
	local ikChamsPool       = {}

	local function ensureIkChamsFolder()
		ClientCtx.elevateThread()
		if ikChamsFolder and ikChamsFolder.Parent then return ikChamsFolder end
		ikChamsFolder = Instance.new("Folder")
		ikChamsFolder.Name = "CalamityInstaKillChams"
		ikChamsFolder:SetAttribute("FluffyOwner", "Calamity")
		ikChamsFolder.Parent = ClientCtx.get3dOverlayParent()
		return ikChamsFolder
	end

	local function getIkChamSlot(idx)
		local hl = ikChamsPool[idx]
		if hl and hl.Parent then return hl end
		hl = Instance.new("Highlight")
		hl.Name = "IkOwnerGlow" .. idx
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.FillTransparency = 0.72
		hl.OutlineTransparency = 0.12
		hl.Enabled = false
		hl.Parent = ensureIkChamsFolder()
		ikChamsPool[idx] = hl
		return hl
	end

	local function clearIkChams(destroyFolder)
		ClientCtx.elevateThread()
		for i = 1, #ikChamsPool do
			local hl = ikChamsPool[i]
			if hl then
				pcall(function()
					hl.Enabled = false
					hl.Adornee = nil
				end)
			end
		end
		if destroyFolder then
			if ikChamsFolder then
				pcall(function() ikChamsFolder:Destroy() end)
				ikChamsFolder = nil
			end
			table.clear(ikChamsPool)
		end
	end

	local function resetInstaKillState()
		clearIkChams(false)
		for model, rec in pairs(ikPending) do
			if type(rec) == "table" and rec.hum and rec.hum.Parent
				and model and model.Parent and model:GetAttribute("Died") ~= true
				and rec.hum.Health <= 0 and (tonumber(rec.beforeHp) or 0) > 0
			then
				pcall(function() rec.hum.Health = rec.beforeHp end)
			end
			ikPending[model] = nil
		end
		InstaKill.ownedNearby = 0
		InstaKill.totalNearby = 0
		if not S.farm.instaKill then
			InstaKill.status = "Off"
		end
	end
	InstaKill.reset = resetInstaKillState

	-- Unified active-farm predicates supporting BOTH Priority Queue AND dedicated per-tab toggles
	local function isFarmRunning()
		return (S.farm.enabled == true)
			or (S.farm.autoBoss == true)
			or (S.farm.autoRaid == true)
			or (S.farm.autoPhoneJobs == true)
			or (S.farm.autoClanQuests == true)
	end
	Automation.isFarmRunning = isFarmRunning

	local function isPriorityActivityConfigured(name)
		local prio = type(S.farm.priority) == "table" and S.farm.priority or {}
		for i = 1, 6 do
			if prio[i] == name then return true end
		end
		return false
	end

	local function isPhoneJobsRequested()
		return (S.farm.autoPhoneJobs == true)
			or ((S.farm.enabled == true) and isPriorityActivityConfigured("Phone Jobs"))
	end

	local engagedTarget     = nil
	local engagedBestHp     = math.huge
	local engagedLastDropAt = 0

	local lastM1At          = 0
	local lastHeavyAt       = 0
	local lastSkillAt       = 0
	local slotCooldownUntil = {}
	local lastUnsheatheAt   = 0
	local lastExecuteAt     = 0
	local lastPromptAt      = 0
	local lastSenseAt       = 0
	local lastBandageAt     = 0
	local lastSimpleDomAt   = 0

	local postKillLootUntil  = 0
	local lowHpRetreating    = false
	local chargingCeNow      = false
	local underneathActive   = false
	local activePromptHoldTo = 0

	-- Phone / Pickup Car / Mission / Raid / Bounty / Shrine state
	local lastPhoneClockAt  = 0
	local lastPhoneAnswerAt = 0
	local phoneRingPending  = false
	local lastMissionDoneAt = 0
	local lastRaidStartAt   = 0
	local lastRaidSkipAt    = 0
	local shrineKneelOwned  = false
	local shrineBusy        = false
	local shrineBackoffTo   = 0
	local cappedAtStatCap   = -1

	-- Raid instance state & strict RaidArena bounds helper (InRaid attribute is a string: "pit" | "vault" | "ton")
	local RaidHelper = {
		restSince     = 0,
		votedWave     = nil,
		arenaCache    = nil,
		arenaCachedAt = 0,
	}

	function RaidHelper.getActiveId()
		local v = LocalPlayer:GetAttribute("InRaid")
		if type(v) == "string" and v ~= "" then return v end
		if v == true then return "raid" end
		return nil
	end

	function RaidHelper.isActive()
		return RaidHelper.getActiveId() ~= nil
	end

	function RaidHelper.getArenaBounds(now)
		local arena = Workspace:FindFirstChild("RaidArena")
		if not arena then
			RaidHelper.arenaCache = nil
			return nil
		end
		local cached = RaidHelper.arenaCache
		if cached and cached.arena == arena and (now - (RaidHelper.arenaCachedAt or 0)) < 0.75 then
			return cached
		end

		local markers = arena:FindFirstChild("Markers")
		local midPart = markers and markers:FindFirstChild("Middle")
		local floorM  = arena:FindFirstChild("Floor")
		local floorCf, floorSz = nil, nil
		if floorM and floorM:IsA("Model") then
			local okF, cf, sz = pcall(floorM.GetBoundingBox, floorM)
			if okF and cf and sz and sz.Magnitude > 1 then
				floorCf, floorSz = cf, sz
			end
		elseif floorM and floorM:IsA("BasePart") then
			floorCf, floorSz = floorM.CFrame, floorM.Size
		end

		local center = nil
		if midPart and midPart:IsA("BasePart") then
			center = midPart.Position
		elseif floorCf then
			center = floorCf.Position + Vector3.new(0, (floorSz.Y * 0.5) + 3, 0)
		else
			local okP, piv = pcall(function() return arena:GetPivot().Position end)
			if okP and piv then center = piv end
		end
		if not center then return nil end

		local floorY = floorCf and (floorCf.Position.Y + floorSz.Y * 0.5) or (center.Y - 3)
		local floorHalfX = floorSz and (floorSz.X * 0.5) or nil
		local floorHalfZ = floorSz and (floorSz.Z * 0.5) or nil
		local halfX = tonumber(arena:GetAttribute("HalfX")) or floorHalfX or 115
		local halfZ = tonumber(arena:GetAttribute("HalfZ")) or floorHalfZ or 115

		local bounds = {
			arena     = arena,
			center    = center,
			floorY    = floorY,
			halfX     = halfX,
			halfZ     = halfZ,
			scanHalfX = math.max(halfX + 60, (floorHalfX or halfX) + 35),
			scanHalfZ = math.max(halfZ + 75, (floorHalfZ or halfZ) + 45),
			moveHalfX = math.max(halfX + 18, (floorHalfX or halfX) - 2),
			moveHalfZ = math.max(halfZ + 18, (floorHalfZ or halfZ) - 2),
			minY      = floorY - 6.5,
			maxY      = floorY + 18.0,
		}
		RaidHelper.arenaCache = bounds
		RaidHelper.arenaCachedAt = now
		return bounds
	end

	function RaidHelper.isPointInArena(pos, forScan, now)
		if not pos then return false end
		local b = RaidHelper.getArenaBounds(now)
		if not b then return true end
		local limX = forScan and b.scanHalfX or (b.moveHalfX + 8)
		local limZ = forScan and b.scanHalfZ or (b.moveHalfZ + 8)
		return math.abs(pos.X - b.center.X) <= limX
			and math.abs(pos.Z - b.center.Z) <= limZ
			and pos.Y >= (b.floorY - 18)
			and pos.Y <= (b.floorY + 60)
	end

	function RaidHelper.clampPos(pos, now)
		if not pos then return pos end
		local b = RaidHelper.getArenaBounds(now)
		if not b then return pos end
		return Vector3.new(
			math.clamp(pos.X, b.center.X - b.moveHalfX, b.center.X + b.moveHalfX),
			math.clamp(pos.Y, b.minY, b.maxY),
			math.clamp(pos.Z, b.center.Z - b.moveHalfZ, b.center.Z + b.moveHalfZ)
		)
	end

	function RaidHelper.stepAutoSkip(now)
		if S.farm.raidAutoSkip ~= true or not RaidHelper.isActive() then
			RaidHelper.restSince = 0
			RaidHelper.votedWave = nil
			return false
		end
		local rl = ReplicatedStorage:FindFirstChild("RaidLive")
		local rState = (rl and tostring(rl:GetAttribute("State") or "")) or ""
		if rState ~= "rest" then
			RaidHelper.restSince = 0
			RaidHelper.votedWave = nil
			return false
		end
		if RaidHelper.restSince == 0 then
			RaidHelper.restSince = now
		end
		if (now - RaidHelper.restSince) < 0.35 then
			return false
		end
		local wave = tonumber(rl:GetAttribute("Wave")) or 0
		local votes = tonumber(rl:GetAttribute("Votes")) or 0
		local votesNeed = math.max(1, tonumber(rl:GetAttribute("VotesNeed")) or 1)
		if votes >= votesNeed then
			RaidHelper.votedWave = wave
			return true
		end
		if RaidHelper.votedWave ~= wave or (now - lastRaidSkipAt) >= 2.5 then
			local raidsRem = getRemote("Raids", "RemoteEvent")
			if raidsRem then
				RaidHelper.votedWave = wave
				lastRaidSkipAt = now
				pcall(function() raidsRem:FireServer("Skip") end)
				return true
			end
		end
		return false
	end

	function RaidHelper.formatSummary()
		local activeId = RaidHelper.getActiveId()
		if not activeId then
			return ("Ready · %s (%s)"):format(tostring(S.farm.raidArena or "Disciplinary Pit"), tostring(S.farm.raidGrade or "Auto"))
		end
		local prettyArena = (activeId == "vault" and "Cursed Warehouse")
			or (activeId == "ton" and "Ton Room")
			or (activeId == "pit" and "Disciplinary Pit")
			or tostring(S.farm.raidArena or activeId)
		local rl = ReplicatedStorage:FindFirstChild("RaidLive")
		if rl then
			local wave = tonumber(rl:GetAttribute("Wave")) or 1
			local ofW  = tonumber(rl:GetAttribute("Of"))
			local left = tonumber(rl:GetAttribute("Left")) or 0
			local st   = tostring(rl:GetAttribute("State") or "wave")
			local wStr = ofW and ("Wave %d/%d"):format(wave, ofW) or ("Wave %d"):format(wave)
			if st == "rest" then
				return ("%s · %s · Rest%s"):format(prettyArena, wStr, S.farm.raidAutoSkip == true and " (Auto Skip)" or "")
			elseif st == "won" or st == "lost" then
				return ("%s · %s · Finished (%s)"):format(prettyArena, wStr, st)
			elseif st == "boss" then
				return ("%s · %s · Boss Wave"):format(prettyArena, wStr)
			end
			return ("%s · %s · %d left"):format(prettyArena, wStr, left)
		end
		return ("Inside Raid (%s)"):format(prettyArena)
	end

	local missionState = {
		active           = false,
		traveling        = false,
		travelingSince   = 0,
		returning        = false,
		completePending  = false,
		completeSince    = 0,
		arriveAt         = 0,
		jobId            = nil,
		place            = nil,
		phase            = "investigate",
		stage            = 1,
		rows             = {},
		rawPins          = {},
		route            = nil, -- { key, ok, via, points, walk, at }
		doorFadeUntil    = 0,
		bossSpotArrived  = 0,
		friendlyModels   = setmetatable({}, { __mode = "k" }),
		doorUseCooldown  = setmetatable({}, { __mode = "k" }), -- [ProximityPrompt] = expireClock
		pendingTalk      = nil,
		askedTalks       = {},
		pickupCar        = nil,
		lastTalkAdvance  = 0,
		activeHoldPrompt = nil,
		activeHoldKey    = nil,
		escortPath       = { wps = nil, idx = 1, at = 0, computing = false, fails = 0 },
		phoneState       = nil,
		phoneNote        = nil,
		rbTrack          = nil,
		fsm              = {
			state        = "IDLE",
			objKind      = nil,
			objKey       = nil,
			since        = 0,
			lastProgress = 0,
			bestDist     = math.huge,
			stuckStage   = 0,
		},
	}
	Automation.missionFsm = missionState.fsm

	local sustainState = {
		kneelSeenAt     = 0,
		retreatAnchor   = nil,
		chargeStartedAt = 0,
		chargeStartCe   = 0,
		chargeBackoffTo = 0,
		emptyGrounds    = {},
		skillCursor     = 0,
		lastStoryDiagAt = 0,
		lastVeilCastAt  = 0,
	}

	local vouchState = {
		promoCache     = nil,
		promoCheckedAt = 0,
		promoFetching  = false,
		vouchTried     = {},
		arrivedAt      = nil,
	}

	local function releaseActivePromptHold()
		if missionState.activeHoldPrompt then
			local pr = missionState.activeHoldPrompt
			missionState.activeHoldPrompt = nil
			pcall(function()
				if pr and pr.Parent then pr:InputHoldEnd() end
			end)
		end
		if missionState.activeHoldKey and VIM then
			local kc = missionState.activeHoldKey
			missionState.activeHoldKey = nil
			pcall(function() VIM:SendKeyEvent(false, kc, false, game) end)
		end
		activePromptHoldTo = 0
	end

	local function dismountUnderneathIfNeeded(myChar, myHrp)
		if underneathActive then
			underneathActive = false
			local ch, hrp = myChar, myHrp
			if not ch or not hrp then
				ch, hrp = GameAdapter.getLocalCharacter()
			end
			if ch and hrp and type(Movement.snapAboveFloor) == "function" then
				Movement.snapAboveFloor(ch, hrp, math.clamp(tonumber(S.farm.distance) or 7, 5, 10) + 3)
			end
		end
	end

	local function stopChargingCe()
		if chargingCeNow then
			chargingCeNow = false
			GameAdapter.setHoldAction("Charge", false)
		end
	end

	local function leaveShrineIfOwned()
		if shrineKneelOwned or (shrineBusy and LocalPlayer:GetAttribute("Kneeling") ~= nil) then
			shrineKneelOwned = false
			shrineBusy = false
			local ps = LocalPlayer:FindFirstChild("PlayerScripts")
			local cm = ps and ps:FindFirstChild("CursedMenu")
			local shEv = cm and cm:FindFirstChild("Shrine")
			if shEv and shEv:IsA("BindableEvent") then
				pcall(function() shEv:Fire("close") end)
			end
			local shRem = getRemote("Shrine", "RemoteEvent")
			if shRem then
				pcall(function() shRem:FireServer("leave") end)
			end
		end
	end

	local function haltAllAutomation(statusMsg)
		stopChargingCe()
		leaveShrineIfOwned()
		dismountUnderneathIfNeeded()
		releaseActivePromptHold()
		resetInstaKillState()
		Movement.setFarmDriving(false)
		lowHpRetreating = false
		engagedTarget = nil
		activePromptHoldTo = 0
		if statusMsg then
			Automation.status = statusMsg
		end
	end

	function Automation.onStaffPause()
		haltAllAutomation("Paused (Moderator in server)")
	end

	regCleanup(function()
		Automation.unlockingShrine = false
		haltAllAutomation("Unloaded")
		clearIkChams(true)
	end)

	-- ========================================================================
	-- PROGRESSION & BOSS ROOM / CHALLENGE / MISSION EVENT LISTENERS
	-- ========================================================================
	do
		-- Level & Grade Up Discord Webhook Alerts
		local prevLevel = tonumber(LocalPlayer:GetAttribute("Level")) or 1
		local prevGrade = tostring(LocalPlayer:GetAttribute("Grade") or "")

		regConn(LocalPlayer:GetAttributeChangedSignal("Level"):Connect(function()
			if not isAliveEpoch() then return end
			local lv = tonumber(LocalPlayer:GetAttribute("Level")) or prevLevel
			if lv > prevLevel then
				prevLevel = lv
				cappedAtStatCap = -1
				ClientCtx.sendWebhook("Level Up!", ("Reached **Level %d** (`InvestmentPoints: %d`)."):format(
					lv, tonumber(LocalPlayer:GetAttribute("InvestmentPoints")) or 0
				), 0xE8C882)
			end
		end))

		regConn(LocalPlayer:GetAttributeChangedSignal("Grade"):Connect(function()
			if not isAliveEpoch() then return end
			local gr = tostring(LocalPlayer:GetAttribute("Grade") or "")
			if gr ~= "" and gr ~= prevGrade then
				prevGrade = gr
				cappedAtStatCap = -1
				ClientCtx.sendWebhook("Grade Promoted!", ("Promoted to **%s**!"):format(gr), 0xA4D2B0)
			end
		end))

		-- Auto-confirm BossRoom invites (EC-087)
		local bossRoomRem = getRemote("BossRoom", "RemoteEvent")
		if bossRoomRem then
			regConn(bossRoomRem.OnClientEvent:Connect(function(opts)
				if not isAliveEpoch() or ClientCtx.StaffPaused or type(opts) ~= "table" then return end
				if not isFarmRunning() then return end
				if opts.K == "Ask" and opts.Id ~= nil then
					task.delay(0.45, function()
						if isAliveEpoch() and isFarmRunning() and not ClientCtx.StaffPaused then
							pcall(function()
								bossRoomRem:FireServer({ K = "Answer", Id = opts.Id, Yes = true })
							end)
						end
					end)
				end
				-- Never answer "Done" to a cutscene for the game: that starts the fight while the cutscene still holds us
				-- for 4 s, exactly the seconds the boss's body is ours. The game says it itself once we can move
			end))
		end

		-- Auto-ready Challenge Boss arena after floor raycast settles (EC-089)
		local challengeRem = getRemote("Challenge", "RemoteEvent")
		if challengeRem then
			regConn(challengeRem.OnClientEvent:Connect(function(opts)
				if not isAliveEpoch() or ClientCtx.StaffPaused or type(opts) ~= "table" then return end
				if not isFarmRunning() then return end
				if opts.K == "There" and typeof(opts.At) == "Vector3" then
					regTask(task.spawn(function()
						local t0 = os.clock()
						local rp = RaycastParams.new()
						rp.FilterType = Enum.RaycastFilterType.Exclude
						while isAliveEpoch() and (os.clock() - t0) < 5.0 do
							local ch, hrp = GameAdapter.getLocalCharacter()
							if ch and hrp then
								rp.FilterDescendantsInstances = { ch }
								if (hrp.Position - opts.At).Magnitude < 12
									and Workspace:Raycast(opts.At + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), rp)
								then
									break
								end
							end
							task.wait(0.08)
						end
						if isAliveEpoch() and isFarmRunning() and not ClientCtx.StaffPaused then
							pcall(function() challengeRem:FireServer("Ready") end)
						end
					end))
				end
			end))
		end

		-- Auto-pick Cursed Spirit Manipulation absorption cards & track Mission Completion
		local csRem = getRemote("CursedSpirits", "RemoteEvent")
		if csRem then
			regConn(csRem.OnClientEvent:Connect(function(kind, token, cards)
				if not isAliveEpoch() or ClientCtx.StaffPaused or not isFarmRunning() then return end
				if type(token) == "string" and type(cards) == "table" and #cards > 0 then
					local first = cards[1]
					local pickId = type(first) == "table" and (first.id or first.Id) or first
					if pickId then
						task.delay(0.35, function()
							if isAliveEpoch() and isFarmRunning() and not ClientCtx.StaffPaused then
								pcall(function() csRem:FireServer("Pick", token, pickId) end)
							end
						end)
					end
				end
			end))
		end

		local compRem = getRemote("Completion", "RemoteEvent")
		if compRem then
			regConn(compRem.OnClientEvent:Connect(function(payload)
				if not isAliveEpoch() then return end
				Automation.stats.missions = Automation.stats.missions + 1
				lastMissionDoneAt = os.clock()
				postKillLootUntil = math.max(postKillLootUntil, os.clock() + AC_LIMITS.automation.postKillLootHoldSec)
				local title = (type(payload) == "table" and tostring(payload.Title or payload.Name or "Job Completed")) or "Job Completed"
				ClientCtx.sendWebhook("Job Completed", ("Finished **%s** (Session total: %d)."):format(title, Automation.stats.missions), 0xA4D2B0)
			end))
		end

		local phoneListen = getRemote("Phone", "RemoteEvent")
		if phoneListen then
			regConn(phoneListen.OnClientEvent:Connect(function(kind, payload)
				if not isAliveEpoch() then return end
				if kind == "State" and type(payload) == "table" then
					if type(payload.State) == "string" then
						missionState.phoneState = payload.State
					end
					if type(payload.Note) == "string" and payload.Note ~= "" then
						missionState.phoneNote = payload.Note
					elseif payload.State == "waiting" then
						missionState.phoneNote = nil
					end
				end
			end))
		end

		local exorciseRem = getRemote("CurseExorcised", "RemoteEvent")
		if exorciseRem then
			regConn(exorciseRem.OnClientEvent:Connect(function(info)
				if not isAliveEpoch() then return end
				Automation.stats.kills = Automation.stats.kills + 1
				postKillLootUntil = math.max(postKillLootUntil, os.clock() + AC_LIMITS.automation.postKillLootHoldSec)
				if type(info) == "table" and (info.Boss or info.Kind == "Boss") then
					ClientCtx.sendWebhook("Boss Exorcised", ("Defeated **%s**!"):format(tostring(info.Name or info.Boss or "Boss")), 0xE26856)
				end
			end))
		end

		-- Rebuild friendly NPC lookup from server mission pins (never swing at witnesses/allies/bodies!)
		local function rebuildMissionFriendlies(pins)
			table.clear(missionState.friendlyModels)
			if type(pins) ~= "table" then return end
			for _, pin in ipairs(pins) do
				if type(pin) == "table" and typeof(pin.Model) == "Instance" and pin.Model:IsA("Model") then
					local k = tostring(pin.Kind or "")
					if k == "talk" or k == "ally" or k == "help" or k == "body" then
						missionState.friendlyModels[pin.Model] = true
					end
				end
			end
		end

		-- Smart Witness / Case dialogue responder (Missions.luau:781-888, Crowd/Case.luau)
		local missionEv  = getRemote("MissionEvent", "RemoteEvent")
		local missionAct = getRemote("MissionAction", "RemoteEvent")
		local pickupEv   = getRemote("PickupEvent", "RemoteEvent")

		local function scheduleMissionTalkResponse(ev)
			if not isFarmRunning() or ClientCtx.StaffPaused or not missionAct then return end
			local askId = (type(ev.Ask) == "string" and ev.Ask ~= "") and ev.Ask or nil
			local choices = (type(ev.Choices) == "table" and #ev.Choices > 0) and ev.Choices or nil
			local npcName = tostring(ev.Name or "witness")
			local talkStamp = os.clock()
			missionState.pendingTalk = { ask = askId, choices = choices, name = npcName, at = talkStamp }

			regTask(task.spawn(function()
				task.wait(0.38 + rng:NextNumber() * 0.22)
				if not isAliveEpoch() or not isFarmRunning() or ClientCtx.StaffPaused then return end
				if not missionState.pendingTalk or missionState.pendingTalk.at ~= talkStamp then return end

				if askId and choices then
					local bestChoice = nil
					local bestScore = -999
					for _, ch in ipairs(choices) do
						if type(ch) == "table" and ch.Id ~= nil then
							local cid = tostring(ch.Id)
							local low = cid:lower()
							local wordLow = tostring(ch.Word or ""):lower()
							local seenKey = npcName .. ":" .. cid
							local already = (missionState.askedTalks[seenKey] == true)
							local score = 0
							if low == "leave" or low == "back" or low == "no" then
								score = -100
							elseif low == "noproof" or wordLow:find("no proof", 1, true) then
								score = -50
							elseif low == "accuse" or low == "yes" then
								score = already and -30 or 5 -- Gather clues/stories first before accusing
							elseif low == "more" then
								score = already and -20 or 15
							else
								score = already and -10 or 50 -- Investigative / proof choices first
							end
							if score > bestScore then
								bestScore = score
								bestChoice = ch
							end
						end
					end

					if bestChoice and tostring(bestChoice.Id):lower() ~= "leave" and bestScore > -80 then
						local cid = tostring(bestChoice.Id)
						missionState.askedTalks[npcName .. ":" .. cid] = true
						pcall(function() missionAct:FireServer("talk", askId, cid) end)
						return
					end
				end

				-- Pure text dialogue or only "leave" left -> advance/close cleanly so ProximityPrompts re-enable
				if LocalPlayer:GetAttribute("InDialogue") == true then
					tapKeyCodeSafe(Enum.KeyCode.Q)
					task.wait(0.18)
					if LocalPlayer:GetAttribute("InDialogue") == true then
						tapKeyCodeSafe(Enum.KeyCode.E)
					end
				end
				missionState.pendingTalk = nil
			end))
		end

		-- Phone incoming call handler (PlayerScripts/Missions.luau:175-306 -> CallAction:Fire("answer"))
		local function handlePhoneCall()
			if phoneRingPending or not isPhoneJobsRequested() or ClientCtx.StaffPaused then return end
			local callState = LocalPlayer:GetAttribute("MissionCall")
			if callState ~= "ringing" and callState ~= "talking" then return end
			local now = os.clock()
			if now - lastPhoneAnswerAt < 1.8 then return end
			phoneRingPending = true
			lastPhoneAnswerAt = now

			regTask(task.spawn(function()
				local lim = AC_LIMITS.automation
				if LocalPlayer:GetAttribute("MissionCall") == "ringing" then
					local delaySec = lim.phoneAnswerMinSec + rng:NextNumber() * (lim.phoneAnswerMaxSec - lim.phoneAnswerMinSec)
					task.wait(delaySec)
					if not isAliveEpoch() or not isPhoneJobsRequested() or ClientCtx.StaffPaused then
						phoneRingPending = false
						return
					end
					-- Prefer Missions.luau's own CallAction BindableEvent so ringtone & UI state sync cleanly!
					local ps = LocalPlayer:FindFirstChild("PlayerScripts")
					local mScript = ps and ps:FindFirstChild("Missions")
					local callAction = mScript and mScript:FindFirstChild("CallAction")
					if callAction and callAction:IsA("BindableEvent") then
						pcall(function() callAction:Fire("answer") end)
					elseif missionAct then
						pcall(function() missionAct:FireServer("answer") end)
					end
					task.wait(0.35)
				end

				-- While talking, step through lines cleanly via E (Missions.luau MissionPhone binding)
				-- so Missions.luau itself sends MissionAction("go") and hides the phone UI!
				local talkStart = os.clock()
				local taps = 0
				while isAliveEpoch() and isPhoneJobsRequested() and not ClientCtx.StaffPaused
					and LocalPlayer:GetAttribute("MissionCall") == "talking"
					and (os.clock() - talkStart) < 4.5
					and taps < 12
				do
					taps = taps + 1
					tapKeyCodeSafe(Enum.KeyCode.E)
					task.wait(0.28)
				end

				-- Fallback only if VIM wasn't available and call is still open in talking state
				if isAliveEpoch() and isPhoneJobsRequested() and LocalPlayer:GetAttribute("MissionCall") == "talking" and missionAct then
					pcall(function() missionAct:FireServer("go") end)
				end
				phoneRingPending = false
			end))
		end

		regConn(LocalPlayer:GetAttributeChangedSignal("MissionCall"):Connect(function()
			if not isAliveEpoch() then return end
			local st = LocalPlayer:GetAttribute("MissionCall")
			if st == "ringing" or st == "talking" then
				handlePhoneCall()
			end
		end))

		-- MissionEvent.OnClientEvent sends a SINGLE table argument `ev` with `ev.Kind` (verified v1301)
		if missionEv then
			regConn(missionEv.OnClientEvent:Connect(function(ev)
				if not isAliveEpoch() or type(ev) ~= "table" then return end
				local kind = tostring(ev.Kind or "")
				if kind == "Call" then
					task.delay(0.15, function()
						if isAliveEpoch() then handlePhoneCall() end
					end)
				elseif kind == "Drive" or kind == "Depart" or kind == "Return" then
					local nowT = os.clock()
					local isBack = (kind == "Return") or (kind == "Drive" and ev.Back == true)
					if isBack then
						missionState.returning = true
						missionState.traveling = true
						missionState.travelingSince = nowT
						missionState.active = false
						missionState.rawPins = {}
						table.clear(missionState.friendlyModels)
					else
						local alreadyHere = missionState.active
							and LocalPlayer:GetAttribute("MissionCover") ~= true
							and (nowT - (missionState.arriveAt or 0)) < 12.0
						if not alreadyHere then
							missionState.traveling = true
							missionState.travelingSince = nowT
							missionState.returning = false
						end
						if kind == "Depart" then
							missionState.rawPins = {}
							table.clear(missionState.friendlyModels)
						end
					end
					missionState.pendingTalk = nil
					missionState.route = nil
				elseif kind == "Arrive" then
					missionState.active = true
					missionState.traveling = false
					missionState.travelingSince = 0
					missionState.returning = false
					missionState.completePending = false
					missionState.completeSince = 0
					missionState.arriveAt = os.clock()
					missionState.jobId = ev.Id or missionState.jobId
					missionState.place = ev.Place or missionState.place
					missionState.phase = tostring(ev.Stage or "investigate")
					missionState.stage = 1
					missionState.rows = type(ev.List) == "table" and ev.List or {}
					missionState.rawPins = type(ev.Pins) == "table" and ev.Pins or {}
					missionState.route = nil
					missionState.bossSpotArrived = 0
					missionState.pendingTalk = nil
					table.clear(missionState.askedTalks)
					table.clear(missionState.doorUseCooldown)
					missionState.fsm.state = "OBJECTIVE"
					missionState.fsm.objKind = nil
					missionState.fsm.objKey = nil
					missionState.fsm.stuckStage = 0
					missionState.fsm.bestDist = math.huge
					rebuildMissionFriendlies(missionState.rawPins)
				elseif kind == "Objectives" then
					missionState.active = true
					if LocalPlayer:GetAttribute("MissionCover") ~= true then
						missionState.traveling = false
					end
					if type(ev.List) == "table" then missionState.rows = ev.List end
					if type(ev.Pins) == "table" then
						missionState.rawPins = ev.Pins
						rebuildMissionFriendlies(missionState.rawPins)
					end
					if type(ev.Stage) == "string" then missionState.phase = ev.Stage end
				elseif kind == "Stage" then
					if type(ev.Stage) == "number" then missionState.stage = ev.Stage end
					missionState.route = nil
				elseif kind == "Route" then
					missionState.route = {
						key    = ev.Key,
						ok     = ev.Ok == true,
						via    = ev.Via,
						points = type(ev.Points) == "table" and ev.Points or nil,
						walk   = ev.Walk,
						at     = os.clock(),
					}
				elseif kind == "Door" then
					-- Server teleporting us through a mission door / freight elevator (Missions.luau:1873 doorFade)
					missionState.doorFadeUntil = os.clock() + (tonumber(ev.In) or 0.22) + 0.65
					missionState.route = nil
				elseif kind == "Talk" then
					scheduleMissionTalkResponse(ev)
				elseif kind == "Complete" then
					missionState.completePending = true
					missionState.completeSince = os.clock()
					missionState.rawPins = {}
					missionState.route = nil
					missionState.pendingTalk = nil
					table.clear(missionState.friendlyModels)
					lastMissionDoneAt = os.clock()
				elseif kind == "Failed" or kind == "Home" then
					missionState.active = false
					missionState.traveling = false
					missionState.travelingSince = 0
					missionState.returning = false
					missionState.completePending = false
					missionState.completeSince = 0
					missionState.rawPins = {}
					missionState.rows = {}
					missionState.route = nil
					missionState.bossSpotArrived = 0
					missionState.pendingTalk = nil
					missionState.pickupCar = nil
					table.clear(missionState.friendlyModels)
					table.clear(missionState.askedTalks)
					table.clear(missionState.doorUseCooldown)
					missionState.fsm.state = "IDLE"
					missionState.fsm.objKind = nil
					missionState.fsm.objKey = nil
					missionState.fsm.stuckStage = 0
					missionState.fsm.bestDist = math.huge
				end
			end))
		end

		-- PickupEvent.OnClientEvent mirrors MissionPickup._cars so we ALWAYS catch our ride (verified v1301)
		if pickupEv then
			regConn(pickupEv.OnClientEvent:Connect(function(ev)
				if not isAliveEpoch() or type(ev) ~= "table" then return end
				if ev.K == "Come" and type(ev.Plan) == "table" and ev.Plan.Lead == LocalPlayer.UserId then
					missionState.pickupCar = {
						id      = ev.Plan.Id,
						plan    = ev.Plan,
						mine    = true,
						boardAt = nil,
						leaving = false,
						gone    = false,
					}
				elseif ev.K == "Board" and missionState.pickupCar and missionState.pickupCar.id == ev.Id then
					missionState.pickupCar.boardAt = ev.At or os.clock()
				elseif (ev.K == "Leave" or ev.K == "Gone") and missionState.pickupCar and missionState.pickupCar.id == ev.Id then
					missionState.pickupCar = nil
				end
			end))
		end
	end

	-- ========================================================================
	-- DEFENSE-FIRST YIELD & AUTO SIMPLE DOMAIN (EC-011..EC-020)
	-- ========================================================================
	function Automation.shouldYieldToDefense(now)
		if GameAdapter.ourBlockHeld then
			return true, "blocking"
		end
		if Minigames and Minigames.isBusy(now) then
			return true, "qte"
		end
		local lim = AC_LIMITS.automation
		if (now - (GameAdapter.lastDashFireAt or 0)) < lim.dodgeYieldSec then
			return true, "rolling"
		end
		local pingExtra = (ClientCtx.getPingMs() * 0.001) + 0.12
		local yieldWindow = lim.parryYieldEtaSec + pingExtra
		for _, th in pairs(ParryEngine.activeThreats or {}) do
			if type(th) == "table" and not th.triggered and type(th.hitTime) == "number" then
				local eta = th.hitTime - now
				if eta >= -0.06 and eta <= yieldWindow and (th.lastDist or 0) <= (th.reach or 9) + 14 then
					return true, (th.unparryable and "rolling" or "incoming_attack")
				end
			end
		end
		-- A charged hit can land any moment, and our own punch would leave us open for it
		local _, myHrp = GameAdapter.getLocalCharacter()
		for model, till in pairs(ParryEngine.chargingUntil) do
			local root = now < till and model.Parent and GameAdapter.getModelRoot(model)
			if root and myHrp and (root.Position - myHrp.Position).Magnitude <= 16 then
				return true, "incoming_attack"
			end
		end
		return false, nil
	end

	local DOMAIN_KEYWORDS = {
		"MalevolentShrine", "UnlimitedVoid", "ChimeraShadowGarden",
		"CoffinoftheIronMountain", "TimeCellMoonPalace", "AuthenticMutualLove",
	}
	local function checkAutoSimpleDomain(myChar, myPos, now)
		if (now - lastSimpleDomAt) < 6.0 then return end
		if myChar:GetAttribute("SimpleDomain") == true then return end
		local domainNear = false
		for _, kw in ipairs(DOMAIN_KEYWORDS) do
			if LocalPlayer:GetAttribute(kw) ~= nil or myChar:GetAttribute(kw) ~= nil then
				domainNear = true
				break
			end
		end
		if not domainNear then
			local world = Workspace:FindFirstChild("World")
			local veils = world and world:FindFirstChild("Veils")
			for _, v in ipairs(veils and veils:GetChildren() or {}) do
				if v:GetAttribute("Domain") == true and v:GetAttribute("OwnerUserId") ~= LocalPlayer.UserId then
					local p = Movement.getModelPos(v)
					if p and (p - myPos).Magnitude <= 85 then
						domainNear = true
						break
					end
				end
			end
		end
		if domainNear then
			for _, sdName in ipairs({ "Simple Domain", "Hollow Wicker Basket", "Falling Blossom Emotion" }) do
				local ok = GameAdapter.fireHotbarMove(sdName)
				if ok then
					lastSimpleDomAt = now
					return
				end
			end
		end
	end

	-- ========================================================================
	-- UNIVERSAL PROXIMITYPROMPT & LOOT / CURSED ORB HARVESTER (EC-043..EC-050)
	-- ========================================================================
	local firePromptFn = (type(fireproximityprompt) == "function" and fireproximityprompt) or nil

	local function triggerPromptSafe(prompt, now)
		if not prompt or not prompt.Parent or not prompt:IsA("ProximityPrompt") or not prompt.Enabled then
			return false
		end
		-- Never cancel or restart our own in-progress hold prompt!
		if missionState.activeHoldPrompt == prompt and now < activePromptHoldTo then
			return true
		end
		local exp = promptBlacklist[prompt]
		if exp and now < exp then return false end
		if (now - lastPromptAt) < AC_LIMITS.automation.promptCooldownSec then
			return false
		end

		local isCritical = (prompt:GetAttribute("MissionPrompt") == true)
			or (prompt:GetAttribute("StoryPrompt") == true)
			or (prompt.Name == "Door")
			or (prompt.Name == "ItemPrompt")
			or (prompt.Name == "Gather")
			or (prompt.Name == "EscortUp")

		local tries = (promptAttempts[prompt] or 0) + 1
		promptAttempts[prompt] = tries
		if not isCritical then
			if tries > 3 then
				promptBlacklist[prompt] = now + 25.0
				return false
			end
		elseif tries > 6 then
			promptAttempts[prompt] = 0
			promptBlacklist[prompt] = now + 2.5
			return false
		end

		lastPromptAt = now
		local holdDur = math.clamp(tonumber(prompt.HoldDuration) or 0, 0, 6.0)

		-- Fast-path: try fireproximityprompt on attempt 1 (works instantly even for HoldDuration=1.0 ItemPrompt!)
		if firePromptFn and (holdDur <= 0.15 or tries == 1) then
			local ok = pcall(firePromptFn, prompt)
			if ok then
				if holdDur > 0.15 then
					activePromptHoldTo = now + 0.22
					missionState.activeHoldPrompt = prompt
				end
				return true
			end
		end

		-- Fallback / real hold prompts (e.g. Lacquered box Seal it = 3.0s, Gather = 0.4..1.6s, Revive):
		-- Perform an authentic locked InputHoldBegin + VIM key hold so the server accepts the full hold!
		if holdDur > 0.05 then
			releaseActivePromptHold()
			activePromptHoldTo = now + holdDur + 0.30
			missionState.activeHoldPrompt = prompt
		end
		local kc = prompt.KeyboardKeyCode
		if kc == Enum.KeyCode.Unknown then kc = Enum.KeyCode.E end
		pcall(function()
			prompt:InputHoldBegin()
			if holdDur > 0.15 and VIM and kc then
				missionState.activeHoldKey = kc
				VIM:SendKeyEvent(true, kc, false, game)
			end
			task.delay(holdDur + 0.18, function()
				if prompt and prompt.Parent then
					pcall(function() prompt:InputHoldEnd() end)
				end
				if VIM and kc and missionState.activeHoldKey == kc then
					missionState.activeHoldKey = nil
					pcall(function() VIM:SendKeyEvent(false, kc, false, game) end)
				end
				if missionState.activeHoldPrompt == prompt then
					missionState.activeHoldPrompt = nil
				end
				if holdDur > 0.15 and firePromptFn and prompt and prompt.Parent and prompt.Enabled then
					pcall(firePromptFn, prompt)
				end
			end)
		end)
		return true
	end

	local function findFirstEnabledPrompt(rootInst, requiredAttr)
		if not rootInst then return nil end
		for _, d in ipairs(rootInst:GetDescendants()) do
			if d:IsA("ProximityPrompt") and d.Enabled then
				if not requiredAttr or d:GetAttribute(requiredAttr) == true then
					local exp = promptBlacklist[d]
					if not exp or os.clock() >= exp then
						return d
					end
				end
			end
		end
		return nil
	end

	local function findNearestClaimableLoot(myPos, maxRadius)
		local now = os.clock()
		local runId = myMissionRunId()
		local bestPrompt, bestPos, bestLabel, bestDist = nil, nil, nil, maxRadius or 95

		local function considerContainer(inst, prompt, label)
			if not prompt then return end
			local p = Movement.getModelPos(prompt.Parent) or Movement.getModelPos(inst)
			if not p or p.Y < AC_LIMITS.automation.voidFloorY then return end
			local d = (p - myPos).Magnitude
			if d < bestDist then
				bestDist = d
				bestPrompt = prompt
				bestPos = p
				bestLabel = label
			end
		end

		-- 1. Owned LootBags (EC-043)
		for _, bag in ipairs(CollectionService:GetTagged("LootBag")) do
			local forAttr = bag:GetAttribute("For")
			if forAttr == nil or forAttr == runId then
				local pr = findFirstEnabledPrompt(bag, "LootPrompt") or findFirstEnabledPrompt(bag, nil)
				considerContainer(bag, pr, "Loot Bag")
			end
		end

		-- 2. Cursed Spirit Manipulation Orbs owned by LocalPlayer
		for _, orb in ipairs(CollectionService:GetTagged("CursedOrb")) do
			if orb:GetAttribute("OrbFor") == LocalPlayer.UserId then
				local pr = findFirstEnabledPrompt(orb, nil)
				considerContainer(orb, pr, "Cursed Orb")
			end
		end

		-- 3. Dropped Yen / Items / Heads not yet Taken or Gone (EC-044)
		for _, drop in ipairs(CollectionService:GetTagged("Dropped")) do
			if not drop:GetAttribute("Taken") and not drop:GetAttribute("Gone") then
				local pr = findFirstEnabledPrompt(drop, nil)
				if pr and not pr:GetAttribute("ShopPrompt") and not pr:GetAttribute("BountyPrompt") and not pr:GetAttribute("ShrinePrompt") then
					considerContainer(drop, pr, "Dropped Loot")
				end
			end
		end

		-- 4. Severed Head Bounties
		for _, head in ipairs(CollectionService:GetTagged("SeveredHeadCopy")) do
			local pr = findFirstEnabledPrompt(head, nil)
			considerContainer(head, pr, "Bounty Head")
		end

		return bestPrompt, bestPos, bestLabel, bestDist
	end

	-- ========================================================================
	-- SHRINE AUTO-STATS & 1-CLICK SHRINE UNLOCKER (EC-071..EC-080)
	-- ========================================================================
	local STAT_CASCADE_ORDER = { "Strength", "Defense", "Agility", "Intelligence", "Barrier" }

	local function pickSpendableStat()
		local pts = tonumber(LocalPlayer:GetAttribute("InvestmentPoints")) or 0
		if pts <= 0 then return nil, 0 end

		local globalCap = tonumber(LocalPlayer:GetAttribute("StatCap")) or 100
		if cappedAtStatCap == globalCap then
			return nil, 0
		end
		local noCe = (LocalPlayer:GetAttribute("Energy") == "none")

		-- Intelligence adds 0.4% EXP per point (Stats.ExpGain), so the reroll farm fills it first
		local ordered = { S.farm.rerollFarm and "Intelligence" or tostring(S.farm.focusStat or "Strength") }
		for _, st in ipairs(STAT_CASCADE_ORDER) do
			if st ~= ordered[1] then
				ordered[#ordered + 1] = st
			end
		end

		for _, statName in ipairs(ordered) do
			if not (noCe and statName == "Barrier") then
				local curVal = tonumber(LocalPlayer:GetAttribute(statName)) or 0
				local thisCap = tonumber(LocalPlayer:GetAttribute(statName .. "Cap")) or globalCap
				if thisCap > 0 and curVal < thisCap then
					local room = thisCap - curVal
					local chunk = (pts >= 10 and room >= 10) and 10 or 1
					return statName, chunk
				end
			end
		end

		cappedAtStatCap = globalCap
		return nil, 0
	end

	local function findNearestShrine(myPos)
		local bestModel, bestKneelPos, bestDist = nil, nil, math.huge
		for _, sh in ipairs(CollectionService:GetTagged("Shrine")) do
			if sh:IsDescendantOf(Workspace) then
				local kneelCF = (ShrineMod and type(ShrineMod.KneelOf) == "function" and ShrineMod.KneelOf(sh)) or nil
				local p = (typeof(kneelCF) == "CFrame" and kneelCF.Position) or Movement.getModelPos(sh)
				if p then
					local d = (p - myPos).Magnitude
					if d < bestDist then
						bestDist = d
						bestModel = sh
						bestKneelPos = p
					end
				end
			end
		end
		return bestModel, bestKneelPos, bestDist
	end

	local function runShrineStatSession(myChar, myHrp, dt, now)
		if now < shrineBackoffTo then return false end
		if Movement.isLocalInCombat(myChar) or RaidHelper.isActive() then
			if shrineKneelOwned then leaveShrineIfOwned() end
			return false
		end

		local pts = tonumber(LocalPlayer:GetAttribute("InvestmentPoints")) or 0
		local minBatch = math.max(1, tonumber(S.farm.statBatch) or 3)
		local targetStat, chunk = pickSpendableStat()
		-- Map quests stay closed until Aina's first scene was seen to the end
		local meetAina = LocalPlayer:GetAttribute("AinaNext") == 1
		if meetAina then
			targetStat, minBatch = targetStat or "skills", 0
		end
		if not targetStat or (not shrineKneelOwned and pts < minBatch) then
			if shrineKneelOwned then leaveShrineIfOwned() end
			return false
		end

		local shrineModel, kneelPos, dist = findNearestShrine(myHrp.Position)
		if not shrineModel or not kneelPos then return false end

		-- Travel to exact Shrine.KneelOf position (EC-073)
		if dist > AC_LIMITS.automation.shrineReach then
			Movement.setFarmDriving(true)
			Movement.stepTowardPoint(myChar, myHrp, kneelPos + Vector3.new(0, 2.5, 0), S.move.tweenSpeed, dt, 22)
			Automation.status = ("Visiting Shrine to upgrade %s (%dm)"):format(targetStat, math.floor(dist + 0.5))
			return true
		end

		-- Trigger ShrinePrompt & wait for server Kneeling attribute (EC-071)
		if LocalPlayer:GetAttribute("Kneeling") == nil then
			Movement.setFarmDriving(false)
			local pr = findFirstEnabledPrompt(shrineModel, "ShrinePrompt") or findFirstEnabledPrompt(shrineModel, nil)
			if pr then
				shrineKneelOwned = true
				triggerPromptSafe(pr, now)
				Automation.status = "Kneeling at Shrine..."
			else
				shrineBackoffTo = now + 10.0
			end
			return true
		end

		-- Server confirmed Kneeling ~= nil -> safe to invoke InvestStat (EC-071, EC-075)
		if not shrineBusy then
			shrineBusy = true
			shrineKneelOwned = true
			regTask(task.spawn(function()
				task.wait(0.35)
				local invRem = getRemote("InvestStat", "RemoteFunction")
				while isAliveEpoch() and S.farm.autoStats and not ClientCtx.StaffPaused do
					local curCh = LocalPlayer.Character
					if not curCh or Movement.isLocalInCombat(curCh) or LocalPlayer:GetAttribute("Kneeling") == nil then
						break
					end
					local stName, amt = pickSpendableStat()
					if not stName or amt <= 0 or not invRem then break end
					Automation.status = ("Upgrading %s (+%d)..."):format(stName, amt)
					local beforeVal = tonumber(LocalPlayer:GetAttribute(stName)) or 0
					local okInv = pcall(function() invRem:InvokeServer(stName, amt) end)
					task.wait(0.28)
					local afterVal = tonumber(LocalPlayer:GetAttribute(stName)) or beforeVal
					if not okInv or afterVal <= beforeVal then
						shrineBackoffTo = os.clock() + 15.0
						break
					end
					Automation.stats.statsSpent = Automation.stats.statsSpent + (afterVal - beforeVal)
				end
				if ClientCtx.RerollFarm then ClientCtx.RerollFarm.learn() end
				if meetAina and isAliveEpoch() then
					Automation.status = "Meeting Aina"
					local since = os.clock()
					while os.clock() - since < 7 and LocalPlayer:GetAttribute("Kneeling") ~= nil do task.wait(0.2) end
					local story = getRemote("StoryAct", "RemoteFunction")
					if story and LocalPlayer:GetAttribute("Kneeling") ~= nil then pcall(story.InvokeServer, story, "aina", "1") end
					shrineBackoffTo = os.clock() + 15 -- the attribute needs a moment
				end
				leaveShrineIfOwned()
				shrineBusy = false
			end))
		end
		return true
	end

	-- 1-Click Unlock All Shrines utility button action
	function Automation.unlockAllShrines()
		if Automation.unlockingShrine then
			ClientCtx.notify("Shrine Unlocker", "Already unlocking shrines...", 2.5)
			return
		end
		if ClientCtx.StaffPaused then
			ClientCtx.notify("Paused", "Paused while a moderator is in the server.", 3)
			return
		end
		local ch, hrp = GameAdapter.getLocalCharacter()
		if not ch or not hrp or Movement.isLocalInCombat(ch) then
			ClientCtx.notify("Cannot Start", "Leave combat and spawn your character first.", 3.5)
			return
		end

		local shrines = {}
		local knownStr = tostring(LocalPlayer:GetAttribute("ShrinesKnown") or "")
		for _, sh in ipairs(CollectionService:GetTagged("Shrine")) do
			if sh:IsDescendantOf(Workspace) then
				local shId = (ShrineMod and type(ShrineMod.IdOf) == "function" and ShrineMod.IdOf(sh)) or tostring(sh:GetAttribute("ShrineId") or "")
				if shId == "" or not knownStr:find(shId, 1, true) then
					local kcf = (ShrineMod and type(ShrineMod.KneelOf) == "function" and ShrineMod.KneelOf(sh)) or nil
					local pos = (typeof(kcf) == "CFrame" and kcf.Position) or Movement.getModelPos(sh)
					if pos then
						shrines[#shrines + 1] = { model = sh, pos = pos, title = (ShrineMod and ShrineMod.TitleOf and ShrineMod.TitleOf(sh)) or "Shrine" }
					end
				end
			end
		end
		if #shrines == 0 then
			ClientCtx.notify("All Shrines Unlocked", "Every Shrine in this area is already unlocked!", 3.5)
			return
		end

		Automation.unlockingShrine = true
		ClientCtx.notify("Unlocking Shrines", ("Visiting %d undiscovered shrines..."):format(#shrines), 3.5)
		regTask(task.spawn(function()
			local unlocked = 0
			for idx, item in ipairs(shrines) do
				if not isAliveEpoch() or not Automation.unlockingShrine or ClientCtx.StaffPaused then break end
				local t0 = os.clock()
				while isAliveEpoch() and Automation.unlockingShrine and (os.clock() - t0) < 35 do
					local c, h = GameAdapter.getLocalCharacter()
					if not c or not h or Movement.isLocalInCombat(c) then break end
					Movement.setFarmDriving(true)
					local arrived = Movement.stepTowardPoint(c, h, item.pos + Vector3.new(0, 2.5, 0), S.move.tweenSpeed, 0.03, 24)
					Automation.status = ("Unlocking %s (%d/%d)"):format(item.title, idx, #shrines)
					if arrived then break end
					task.wait(0.03)
				end
				Movement.setFarmDriving(false)
				local pr = findFirstEnabledPrompt(item.model, "ShrinePrompt") or findFirstEnabledPrompt(item.model, nil)
				if pr then
					shrineKneelOwned = true
					triggerPromptSafe(pr, os.clock())
					local waitK = os.clock()
					while isAliveEpoch() and LocalPlayer:GetAttribute("Kneeling") == nil and (os.clock() - waitK) < 2.6 do
						task.wait(0.1)
					end
					if LocalPlayer:GetAttribute("Kneeling") ~= nil then
						unlocked = unlocked + 1
						task.wait(0.45)
						leaveShrineIfOwned()
						task.wait(0.7)
					else
						shrineKneelOwned = false
					end
				end
			end
			Movement.setFarmDriving(false)
			Automation.unlockingShrine = false
			Automation.status = "Idle"
			ClientCtx.notify("Shrines Unlocked", ("Unlocked %d shrines for fast travel."):format(unlocked), 4)
		end))
	end

	-- ========================================================================
	-- TARGET FILTERING, COMBAT POSITIONING & OFFENSIVES (EC-031..EC-042)
	-- ========================================================================
	local function getEntityHealth(model)
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum then
			local cur = hum.Health
			local rec = ikPending[model]
			if cur <= 0 and rec and (rec.tries or 0) > 0 and model:GetAttribute("Died") ~= true and (tonumber(rec.beforeHp) or 0) > 0 then
				cur = rec.beforeHp
			end
			return cur, math.max(hum.MaxHealth, 1), hum
		end
		local cur = tonumber(model:GetAttribute("Health"))
		local mx  = tonumber(model:GetAttribute("MaxHealth")) or 100
		return cur, math.max(mx, 1), nil
	end

	local EXECUTE_REACH = 5.2 -- GripPrompt.luau

	local function isDownedExecuteTarget(model, curHp)
		if not curHp or curHp <= 0 or model:GetAttribute("Died") == true then
			return false
		end
		-- All the game's own Grip prompt checks. Limp is only the ragdoll of a heavy hit, on healthy enemies too
		return model:GetAttribute("KnockedDown") == true
	end

	-- onlyBosses: true = bosses only, "none" = no world bosses, false = anything hostile
	local function isHostilePvETarget(model, myChar, onlyBosses, now)
		if not model or model == myChar or not model:IsA("Model") or not model.Parent then
			return false
		end
		local exp = targetBlacklist[model]
		if exp and now < exp then return false end
		local questOf = model:GetAttribute("StoryQuestFoe")
		if questOf ~= nil and questOf ~= LocalPlayer.UserId then return false end -- someone else's quest, pays us nothing
		if Players:GetPlayerFromCharacter(model) ~= nil then return false end -- PvE farm never attacks players (EC-034)
		if model:GetAttribute("SpawnProtected") == true
			or model:GetAttribute("Died") == true
			or model:GetAttribute("Dead") == true
		then
			return false
		end

		-- Strict Mission Civilian / Witness / Escort Ally / Assessor / Peaceful Kaisen / Story NPC protection (live verified v1304)
		local faction = tostring(model:GetAttribute("Faction") or "")
		if faction == "Ally"
			or faction == "Civilian"
			or faction == "Friendly"
			or model:GetAttribute("Civilian") == true
			or model:GetAttribute("Witness") == true
			or model:GetAttribute("Ally") == true
			or model:GetAttribute("Escort") == true
			or model:GetAttribute("EscortAlly") == true
			or model:GetAttribute("EscortOf") ~= nil
			or model:GetAttribute("MissionEscort") ~= nil
			or model:GetAttribute("EscortKind") ~= nil
			or model:GetAttribute("Assessor") ~= nil
			or model:GetAttribute("Friendly") == true
			or model:GetAttribute("StoryPerson") ~= nil
			or model:GetAttribute("Disguised") == true
			or missionState.friendlyModels[model] == true
		then
			return false
		end

		local ownerId = model:GetAttribute("SummonOf") or model:GetAttribute("OwnerId") or model:GetAttribute("OwnerUserId")
		if ownerId == LocalPlayer.UserId or ownerId == myMissionRunId() then return false end -- EC-032

		if CollectionService:HasTag(model, "WeaponShop_Keeper")
			or CollectionService:HasTag(model, "FoodShop_Keeper")
			or CollectionService:HasTag(model, "Tailor_Keeper")
			or CollectionService:HasTag(model, "BM_Vendor")
		then
			return false
		end

		local isRaidFoe = (model:GetAttribute("RaidFoe") ~= nil)
		local isBoss = CollectionService:HasTag(model, "Boss")
			or model:GetAttribute("Boss") ~= nil
			or model:GetAttribute("BossId") ~= nil
			or model:GetAttribute("MissionBoss") == true
			or model:GetAttribute("ChallengeBoss") ~= nil
			or model:GetAttribute("Mammoth") ~= nil
			or ((tonumber(model:GetAttribute("KaisenGrade")) or 0) >= 6 and (tonumber(model:GetAttribute("KaisenAggro") or 0) > 0))

		if onlyBosses == "none" and model:GetAttribute("ChallengeBoss") ~= nil then return false end
		if onlyBosses == true and not isBoss then return false end

		-- Peaceful townsfolk, Jujutsu Tech Instructors & passive Kaisen NPCs (EC-033 + live v1304 Kaisen/Assessor fix)
		-- Note: RaidFoe enemies (Kukuru Unit, Warehouse Intruders, Raid Curses) carry NoReward=true and are always hostile!
		if not isBoss and not isRaidFoe then
			if model:GetAttribute("KaisenFolk") == true and (tonumber(model:GetAttribute("KaisenAggro") or 0) == 0) then
				return false
			end
			if (faction == "Kaisen" or model:GetAttribute("Kaisen") ~= nil)
				and (tonumber(model:GetAttribute("KaisenAggro") or 0) == 0 or tostring(model:GetAttribute("KaisenState") or "") == "escort")
			then
				return false
			end
			if model:GetAttribute("NoReward") == true
				and faction ~= "Curse"
				and faction ~= "CurseUser"
				and model:GetAttribute("Curse") ~= true
				and model:GetAttribute("CurseUser") ~= true
			then
				return false
			end
		end

		local hrp = GameAdapter.getModelRoot(model)
		if not hrp or hrp.Position.Y < AC_LIMITS.automation.voidFloorY then return false end -- EC-029

		local curHp, maxHp = getEntityHealth(model)
		if not curHp or (curHp <= 0 and not isBoss) then return false end
		if curHp <= 0 then return false end

		return true, hrp, curHp, maxHp, isBoss
	end

	local function isBlockedByMissionVeil(fromPos, toPos)
		if typeof(fromPos) ~= "Vector3" or typeof(toPos) ~= "Vector3" then return false end
		local world = Workspace:FindFirstChild("World")
		local missions = world and world:FindFirstChild("Missions")
		if not missions then return false end
		local callId = tostring(LocalPlayer:GetAttribute("MissionCallId") or "")
		for _, mFolder in ipairs(missions:GetChildren()) do
			if callId == "" or mFolder.Name:find(callId, 1, true) then
				local veils = mFolder:FindFirstChild("Veils")
				if veils then
					for _, wall in ipairs(veils:GetChildren()) do
						if wall:IsA("BasePart") and wall.CanCollide then
							local hs = wall.Size * 0.5
							local p1 = wall.CFrame:PointToObjectSpace(fromPos)
							local p2 = wall.CFrame:PointToObjectSpace(toPos)
							local crossesZ = (p1.Z * p2.Z < 0)
								or (math.abs(p1.Z) <= hs.Z + 2.0 and math.abs(p2.Z) > hs.Z + 4.0 and (p1.Z == 0 or (p1.Z > 0) ~= (p2.Z > 0)))
							if crossesZ then
								local t = (p1.Z ~= p2.Z) and math.clamp(p1.Z / (p1.Z - p2.Z), 0, 1) or 0.5
								local hitX = p1.X + (p2.X - p1.X) * t
								local hitY = p1.Y + (p2.Y - p1.Y) * t
								if math.abs(hitX) <= hs.X + 4.0 and math.abs(hitY) <= hs.Y + 4.0 then
									return true
								end
							end
						end
					end
				end
			end
		end
		return false
	end

	local function scanNearestEnemy(myChar, refPos, maxRadius, onlyBosses, now)
		local bestModel, bestHrp, bestHp, bestMaxHp, bestDist = nil, nil, 0, 100, maxRadius or 900
		local candidates = {}

		local world = Workspace:FindFirstChild("World")
		local entities = world and world:FindFirstChild("Entities")
		if entities then
			for _, m in ipairs(entities:GetChildren()) do
				candidates[#candidates + 1] = m
			end
		end
		for _, b in ipairs(CollectionService:GetTagged("Boss")) do
			if b:IsA("Model") then
				candidates[#candidates + 1] = b
			elseif b.Parent and b.Parent:IsA("Model") then
				candidates[#candidates + 1] = b.Parent
			end
		end

		local checkVeil = (LocalPlayer:GetAttribute("MissionCallId") ~= nil and tostring(LocalPlayer:GetAttribute("MissionCallId")) ~= "")
		for _, m in ipairs(candidates) do
			local ok, hrp, curHp, maxHp, isBoss = isHostilePvETarget(m, myChar, onlyBosses, now)
			if ok and hrp then
				if checkVeil and isBlockedByMissionVeil(refPos, hrp.Position) then
					continue
				end
				local d = (hrp.Position - refPos).Magnitude
				local scoreDist = isBoss and (d * 0.65) or d
				-- Finish one before starting the next. In a group the others stand closer to us than the one we knocked back
				if m == engagedTarget then scoreDist = d <= 45 and 0 or scoreDist * 0.45 end
				if scoreDist < bestDist then
					bestDist = scoreDist
					bestModel = m
					bestHrp = hrp
					bestHp = curHp
					bestMaxHp = maxHp
				end
			end
		end
		return bestModel, bestHrp, bestHp, bestMaxHp
	end

	local function getPrettyEnemyName(model)
		local raw = tostring(model:GetAttribute("CurseName") or model:GetAttribute("CurseUserName") or model:GetAttribute("Boss") or model:GetAttribute("KaisenName") or model:GetAttribute("CursePersona") or model.Name)
		if raw:match("^%x+%-%x+%-%x+") then
			return (model:GetAttribute("Curse") or model:GetAttribute("CursePersona")) and "Curse Spirit" or "Sorcerer"
		end
		return raw
	end

	-- ========================================================================
	-- NETWORK-OWNERSHIP INSTA KILL ENGINE (ANTI-POISONING & RECOVERY-AWARE)
	-- ========================================================================
	local hasIsNetOwner    = (type(isnetworkowner) == "function")
	local hasSetSimRadius  = (type(setsimulationradius) == "function")
	local hasSetHiddenProp = (type(sethiddenproperty) == "function")

	local function isEntityNetworkOwned(hrp)
		if not hrp or not hrp.Parent or hrp.Anchored then
			return false
		end
		-- isnetworkowner alone also says yes to other players; a body we really simulate is never received
		local okAge, recAge = pcall(function() return hrp.ReceiveAge end)
		if not okAge or recAge ~= 0 then return false end
		if hasIsNetOwner then
			local ok, owned = pcall(isnetworkowner, hrp)
			return ok and owned == true
		end
		return true
	end
	InstaKill.isEntityNetworkOwned = isEntityNetworkOwned

	local function claimSimulationRadius(now)
		if (now - lastSimPulseAt) < 0.15 then return end
		lastSimPulseAt = now
		if hasSetHiddenProp then
			pcall(sethiddenproperty, LocalPlayer, "MaximumSimulationRadius", 1000)
			pcall(sethiddenproperty, LocalPlayer, "SimulationRadius", 1000)
		end
		if hasSetSimRadius then
			pcall(setsimulationradius, 1000, 1000)
		end
	end

	local function stepInstaKill(myChar, myHrp, now)
		-- 1. Poll pending kill confirmations & restore local HP if server rejected after 0.95s
		for model, rec in pairs(ikPending) do
			local attrHp = model and model.Parent and tonumber(model:GetAttribute("Health")) or nil
			if not model or not model.Parent or model:GetAttribute("Died") == true or (attrHp ~= nil and attrHp <= 0) then
				if (rec.tries or 0) > 0 then
					InstaKill.kills = InstaKill.kills + 1
					postKillLootUntil = math.max(postKillLootUntil, now + AC_LIMITS.automation.postKillLootHoldSec)
				end
				ikPending[model] = nil
			elseif (rec.tries or 0) > 0 and now >= (rec.restoreAt or 0) then
				if rec.hum and rec.hum.Parent and rec.hum.Health <= 0 and (tonumber(rec.beforeHp) or 0) > 0 then
					pcall(function() rec.hum.Health = rec.beforeHp end)
				end
				rec.tries = 0
				rec.refused = (rec.refused or 0) + 1
				rec.backoffUntil = rec.refused >= 3 and math.huge or now + 0.35 -- three refusals: leave this enemy to Execute
			end
		end

		if not S.farm.instaKill then
			if next(ikPending) ~= nil then
				resetInstaKillState()
			else
				clearIkChams(false)
				InstaKill.status = "Off"
				InstaKill.ownedNearby = 0
				InstaKill.totalNearby = 0
			end
			return
		end

		if not myChar or not myHrp then
			clearIkChams(false)
			InstaKill.status = "Waiting for character..."
			return
		end

		claimSimulationRadius(now)

		local myPos = myHrp.Position
		local maxRange = math.clamp(tonumber(S.farm.instaKillRange) or 120, 15, 250)
		local rawThreshold = math.clamp(tonumber(S.farm.instaKillThreshold) or 100, 5, 100)

		local seen = {}
		local pool = {}
		local world = Workspace:FindFirstChild("World")
		for _, folder in ipairs(present(world and world:FindFirstChild("Entities"), world and world:FindFirstChild("Missions"))) do
			if folder then
				for _, m in ipairs(folder:GetChildren()) do
					if m:IsA("Model") and not seen[m] then
						seen[m] = true
						pool[#pool + 1] = m
					end
				end
			end
		end
		for _, b in ipairs(CollectionService:GetTagged("Boss")) do
			local bm = b:IsA("Model") and b or (b.Parent and b.Parent:IsA("Model") and b.Parent or nil)
			if bm and not seen[bm] then
				seen[bm] = true
				pool[#pool + 1] = bm
			end
		end

		local totalNear, ownedNear = 0, 0
		local activeActionLabel = nil
		local waitingLabel = nil
		local closestWaitDist = math.huge
		local glowCandidates = {}

		for _, m in ipairs(pool) do
			local okT, hrp, curHp, maxHp, isBoss = isHostilePvETarget(m, myChar, false, now)
			local hum = okT and m:FindFirstChildOfClass("Humanoid") or nil
			if okT and hrp and hum then
				local dist = (hrp.Position - myPos).Magnitude
				if dist <= maxRange then
					totalNear = totalNear + 1
					local owned = isEntityNetworkOwned(hrp)
					if owned then
						ownedNear = ownedNear + 1
					end
					glowCandidates[#glowCandidates + 1] = { model = m, owned = owned, dist = dist }

					-- A boss is anchored until the fight starts. Then whoever stands next to it runs its body, and one hit is
					-- enough: Toji, Hanami and Maki died at 99.6 to 99.8% health, 15 to 40 ms after we owned and hurt them (v1339)
					local effThreshold = rawThreshold
					local hpPct = (curHp / math.max(maxHp, 1)) * 100
					local damaged = (curHp < maxHp - 0.1)
					local thresholdMet = (not isBoss and rawThreshold >= 100) or (damaged and hpPct <= effThreshold)
					local labelName = getPrettyEnemyName(m)

					-- Auto-finish downed Curse Users / Sorcerers when within Execute reach
					if isDownedExecuteTarget(m, curHp) and dist <= EXECUTE_REACH and (now - lastExecuteAt) >= 0.65 then
						if not Automation.shouldYieldToDefense(now) then
							lastExecuteAt = now
							GameAdapter.tapAction("Execute")
							activeActionLabel = ("Finishing %s..."):format(labelName)
						end
					end

					if thresholdMet and owned then
						local rec = ikPending[m]
						if not rec then
							rec = { hum = hum, beforeHp = curHp, tries = 0, nextTryAt = 0, restoreAt = 0, backoffUntil = 0 }
							ikPending[m] = rec
						else
							rec.hum = hum
						end

						if now >= (rec.backoffUntil or 0) then
							if rec.tries < 8 and now >= (rec.nextTryAt or 0) then
								if rec.tries == 0 and hum.Health > 0 then
									rec.beforeHp = hum.Health
									rec.restoreAt = now + 0.95
								end
								rec.tries = rec.tries + 1
								rec.nextTryAt = now + 0.08
								InstaKill.attempts = InstaKill.attempts + 1
								pcall(function()
									hum:ChangeState(Enum.HumanoidStateType.Dead)
									hum.Health = 0
								end)
							end
							activeActionLabel = ("Killing %s (%d%% HP)"):format(labelName, math.clamp(math.floor(hpPct + 0.5), 0, 100))
						elseif rec.refused and rec.refused >= 3 then
							waitingLabel = ("Skipped %s, the server refused 3 times"):format(labelName)
						end
					elseif dist < closestWaitDist then
						closestWaitDist = dist
						if not thresholdMet then
							waitingLabel = ("Waiting %s <= %d%% (now %d%%)"):format(
								labelName, math.floor(effThreshold + 0.5), math.clamp(math.floor(hpPct + 0.5), 0, 100)
							)
						else
							waitingLabel = ("The server runs %s, finishing it once it's down"):format(labelName)
						end
					end
				end
			end
		end

		-- Render ownership Highlight chams on nearest 12 hostile enemies (Green = ours, Red = not ours)
		if #glowCandidates > 1 then
			table.sort(glowCandidates, function(a, b) return a.dist < b.dist end)
		end
		local glowUsed = math.min(#glowCandidates, 12)
		for i = 1, glowUsed do
			local g = glowCandidates[i]
			local hl = getIkChamSlot(i)
			local col = g.owned and IK_COL_OWNED or IK_COL_UNOWNED
			hl.Adornee = g.model
			hl.FillColor = col
			hl.OutlineColor = col
			hl.Enabled = true
		end
		for j = glowUsed + 1, #ikChamsPool do
			local hl = ikChamsPool[j]
			if hl then
				hl.Enabled = false
				hl.Adornee = nil
			end
		end

		InstaKill.totalNearby = totalNear
		InstaKill.ownedNearby = ownedNear
		InstaKill.status = activeActionLabel
			or waitingLabel
			or (("Ready · %d/%d owned · %d kills"):format(ownedNear, totalNear, InstaKill.kills))
	end

	-- A flat step in front of somebody, whatever way the body leans
	local function frontOf(root, studs)
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		look = look.Magnitude > 0.05 and look.Unit or Vector3.new(0, 0, -1)
		return root.Position + look * studs + Vector3.new(0, 0.4, 0)
	end

	-- We run a boss's body only at the start of the fight, for 0.55 s on Naoya and about 3 s on Toji, and Insta Kill needs
	-- one hit inside that time. So punch without a pause until the first one lands, already while the fight is starting
	local lastOpenerAt = 0
	local function swingOpener(myHrp, targetPos, now)
		if now - lastOpenerAt < 0.16 then return end
		lastOpenerAt, lastM1At = now, now
		local dir = targetPos - myHrp.Position
		GameAdapter.tapAction("M1", "Default", dir.Magnitude > 0.05 and dir.Unit or myHrp.CFrame.LookVector)
	end

	-- When the first punch of the weapon in hand lands, by our own catalog
	local firstHitAt = {}
	local function firstPunchSec(myChar)
		local weapon = tostring(myChar:GetAttribute("Weapon") or "Fist")
		if firstHitAt[weapon] == nil then
			firstHitAt[weapon] = 0.35
			for _, spec in pairs(ClientCtx.AnimCatalog.ATTACKS) do
				if spec.src == weapon .. ":M1_1" then firstHitAt[weapon] = spec.hitAt end
			end
		end
		return firstHitAt[weapon]
	end

	local function engageEnemy(myChar, myHrp, targetModel, targetHrp, curHp, maxHp, dt, now)
		local lim = AC_LIMITS.automation

		-- 12-second zero-damage anti-stuck watchdog (QoL #4, EC-039). Time spent defending doesn't count
		local yieldDef, yieldReason = Automation.shouldYieldToDefense(now)
		if yieldDef then engagedLastDropAt = engagedLastDropAt + dt end
		if engagedTarget ~= targetModel then
			engagedTarget = targetModel
			engagedBestHp = curHp
			engagedLastDropAt = now
		elseif curHp < engagedBestHp - 0.5 then
			engagedBestHp = curHp
			engagedLastDropAt = now
		elseif (now - engagedLastDropAt) >= (lim.stuckTimeoutSec * 0.5) and (now - lastUnsheatheAt) >= 4.0 and (targetHrp.Position - myHrp.Position).Magnitude <= 18 then
			lastUnsheatheAt = now
			GameAdapter.tapAction("Weapon")
		elseif (now - engagedLastDropAt) >= lim.stuckTimeoutSec and (targetHrp.Position - myHrp.Position).Magnitude <= 18 then
			targetBlacklist[targetModel] = now + math.min(lim.blacklistDurationSec, 8.0)
			engagedTarget = nil
			return false
		end

		stopChargingCe()

		-- The first seconds of a boss fight belong to the first punch, before dodging or guarding
		local opening = sustainState.bossOpening
		if S.farm.instaKill and Automation.activeTask == "Boss Farm" and curHp >= maxHp - 0.1 and myChar:GetAttribute("HasWeapon") == true
			and (targetHrp.Position - myHrp.Position).Magnitude <= 11.5
		then
			local myHum = myChar:FindFirstChildOfClass("Humanoid")
			local myHp = myHum and myHum.Health or 0
			if not opening or opening.name ~= targetModel.Name or now - opening.at > 30 then
				opening = { name = targetModel.Name, at = now, hp = myHp }
				sustainState.bossOpening = opening
			end
			-- Only until its first hit on us: from then on guarding matters more than the first punch
			-- A body that is still ours can still be finished, for up to 4.5 s after a cutscene
			local long = isEntityNetworkOwned(targetHrp) and 5 or 1.5 + ClientCtx.getPingMs() / 1000
			if now - opening.at < long and myHp >= opening.hp - 0.5 then
				swingOpener(myHrp, targetHrp.Position, now)
				Movement.setFarmDriving(true)
				Movement.stepTowardPoint(myChar, myHrp, frontOf(targetHrp, 3.2), S.move.tweenSpeed, dt, 0, targetHrp.Position)
				Automation.status = ("Opening on %s..."):format(getPrettyEnemyName(targetModel))
				return true
			end
		end
		-- Of 23 fights Insta Kill hadn't won after 8 s, 20 ended with us dead, up to a minute later. Unless the boss is
		-- really losing health, starting over is faster
		if S.farm.instaKill and Automation.activeTask == "Boss Farm" and opening and opening.name == targetModel.Name
			and now - opening.at > 9 and now - opening.at < 30 and curHp > maxHp * 0.9 and not isEntityNetworkOwned(targetHrp)
		then
			sustainState.giveUpAt = now
		end

		-- Step out of a burst or burning ground; guard and dash keep working on the way
		local zone = ParryEngine.dangerZones[targetModel]
		if zone and now < zone.till and (now - (GameAdapter.lastDashFireAt or 0)) >= lim.dodgeYieldSec then
			local away = (myHrp.Position - targetHrp.Position) * Vector3.new(1, 0, 1)
			away = (away.Magnitude > 0.1) and away.Unit or -targetHrp.CFrame.LookVector
			local out = targetHrp.Position + away * (zone.radius + 3)
			if RaidHelper.isActive() then out = RaidHelper.clampPos(out, now) end
			Movement.setFarmDriving(true)
			Movement.stepTowardPoint(myChar, myHrp, out, S.move.tweenSpeed, dt, 0, targetHrp.Position)
			Automation.status = "Stepping out of danger..."
			return true
		end

		-- Yield CFrame lock during directional dodge roll so we evade unblockables cleanly (EC-016)
		if yieldReason == "rolling" then
			Movement.setFarmDriving(false)
			Automation.status = "Evading unblockable attack..."
			return true
		end

		-- Downed enemy -> approach within 4.2st & Execute (B) (EC-041)
		local downed = isDownedExecuteTarget(targetModel, curHp)
		if downed and sustainState.spareDowned then
			targetBlacklist[targetModel] = now + 30.0
			engagedTarget = nil
			return false
		end
		local distSetting = math.clamp(tonumber(S.farm.distance) or 6, 3, 14)
		local bossFight = Automation.activeTask == "Boss Farm" and not S.farm.rerollFarm
		local style = tostring(bossFight and S.farm.bossStyle or S.farm.style or "Stay Below")
		local tCF = targetHrp.CFrame
		local tPos = tCF.Position

		local desiredPos
		if downed then
			dismountUnderneathIfNeeded(myChar, myHrp)
			desiredPos = tPos - (tCF.LookVector * 3.2) + Vector3.new(0, 0.5, 0)
		elseif style == "Stay Below" then
			local backFlat = Vector3.new(tCF.LookVector.X, 0, tCF.LookVector.Z)
			backFlat = (backFlat.Magnitude > 0.01) and backFlat.Unit or Vector3.new(0, 0, -1)
			local yOff = math.clamp(distSetting, 3.0, 8.0)
			local floorMin = (AC_LIMITS.automation.voidFloorY or -180) + 6
			-- Tiny 0.45-stud horizontal offset prevents CFrame.lookAt vertical singularity while keeping us directly beneath target
			desiredPos = Vector3.new(
				tPos.X - backFlat.X * 0.45,
				math.max(tPos.Y - yOff, floorMin),
				tPos.Z - backFlat.Z * 0.45
			)
			underneathActive = ((tPos - myHrp.Position).Magnitude <= distSetting + 10)
		elseif style == "Stay In Front" then
			dismountUnderneathIfNeeded(myChar, myHrp)
			desiredPos = frontOf(targetHrp, math.min(distSetting, 4.5))
		elseif style == "Hover Above" then
			dismountUnderneathIfNeeded(myChar, myHrp)
			desiredPos = tPos + Vector3.new(0, math.clamp(distSetting, 5.0, 7.5), 0) -- EC-040
		elseif style == "Circle Around" then
			dismountUnderneathIfNeeded(myChar, myHrp)
			local ang = now * 1.85
			desiredPos = tPos + Vector3.new(math.cos(ang) * distSetting, 0.6, math.sin(ang) * distSetting)
		else
			dismountUnderneathIfNeeded(myChar, myHrp)
			desiredPos = (tCF * CFrame.new(0, 0.4, distSetting)).Position
		end

		local inRaidNow = RaidHelper.isActive()
		if inRaidNow then
			desiredPos = RaidHelper.clampPos(desiredPos, now)
		end

		local rawDist = (tPos - myHrp.Position).Magnitude
		-- Server rubberband guard: if moving toward target snaps us backward >=14 studs repeatedly, blacklist target
		local rb = missionState.rbTrack
		if not rb or rb.target ~= targetModel or (now - (rb.at or 0)) > 4.0 then
			rb = { target = targetModel, lastDist = rawDist, count = 0, at = now }
			missionState.rbTrack = rb
		else
			if Movement.farmDriving and rawDist > 18 and (rawDist - rb.lastDist) >= 14.0 then
				rb.count = rb.count + 1
				rb.at = now
				if rb.count >= 3 then
					targetBlacklist[targetModel] = now + 20.0
					missionState.rbTrack = nil
					Movement.setFarmDriving(false)
					Automation.status = "Skipping unreachable target..."
					return false
				end
			end
			rb.lastDist = rawDist
		end
		if not Movement.isLocalInCombat(myChar) or not (GameAdapter.SafeZone and GameAdapter.SafeZone.At and GameAdapter.SafeZone.At(desiredPos)) then
			Movement.setFarmDriving(true)
			local lift = (rawDist > 38 and style ~= "Stay Below" and not missionState.active and not inRaidNow) and 22 or 0
			Movement.stepTowardPoint(myChar, myHrp, desiredPos, S.move.tweenSpeed, dt, lift, tPos)
		end

		-- Aim camera toward target when Hover Above or Stay Below so vertical M1 & skill raycasts connect cleanly
		local cam = Workspace.CurrentCamera
		if (style == "Hover Above" or style == "Stay Below") and rawDist <= 16 and cam and cam.CameraType == Enum.CameraType.Custom then
			pcall(function()
				cam.CFrame = CFrame.lookAt(cam.CFrame.Position, tPos)
			end)
		end

		local enemyLabel = getPrettyEnemyName(targetModel)
		local hpPct = math.clamp(math.floor((curHp / math.max(maxHp, 1)) * 100 + 0.5), 0, 100)
		Automation.status = downed
			and ("Finishing %s..."):format(enemyLabel)
			or ("Fighting %s (%d%% HP)"):format(enemyLabel, hpPct)

		-- Auto-equip combat stance / unsheathe weapon (Z) early on approach — applies to ALL weapons including Fist & Feral (EC-036, ChargedPunch:166)
		if rawDist <= 45 and myChar:GetAttribute("HasWeapon") ~= true and not yieldDef then
			if (now - lastUnsheatheAt) >= 0.85 then
				lastUnsheatheAt = now
				GameAdapter.tapAction("Weapon")
			end
		end

		-- Offensive actions (skills up to 26st, melee M1/Critical inside close range; clear of defense-yield and counter-stance)
		if rawDist > 26 then return true end
		if bossFight and S.farm.instaKill and curHp >= maxHp - 0.1 and rawDist <= 11.5 and myChar:GetAttribute("HasWeapon") == true then
			swingOpener(myHrp, tPos, now)
			return true
		end
		if yieldDef then return true end
		if ParryEngine.isInCounterStance(targetModel, now) then -- EC-014
			Automation.status = ("Waiting out %s's counter..."):format(enemyLabel)
			return true
		end

		local defState = GameAdapter.getDefenseState()
		if not defState.ok then return true end

		-- Ensure combat stance / weapon (Z) is drawn before swinging
		if myChar:GetAttribute("HasWeapon") ~= true then
			if (now - lastUnsheatheAt) >= 0.85 then
				lastUnsheatheAt = now
				GameAdapter.tapAction("Weapon")
			end
			return true
		end

		if downed then
			if (now - lastExecuteAt) >= 0.65 and rawDist <= EXECUTE_REACH then
				lastExecuteAt = now
				GameAdapter.tapAction("Execute")
			end
			return true
		end

		-- Critical (R) only on an enemy we just parried: it can't be cancelled, and otherwise 8 of 43 got parried back (EC-037)
		local staggered = now < (ParryEngine.staggeredUntil[targetModel] or 0)
		if staggered and (now - lastHeavyAt) >= lim.heavyCooldownSec and rawDist <= 10.5 then
			lastHeavyAt = now
			GameAdapter.tapAction("Critical")
			return true
		end

		-- Optimized round-robin Hotbar Skill Rotation (Slot 1..Slot 8, real CD/CE check & target Aim lock) (EC-038)
		if type(S.farm.skills) == "table" and not defState.inAction and (now - lastSkillAt) >= lim.skillGapSec then
			local startIdx = ((sustainState.skillCursor or 0) % 8) + 1
			for offset = 0, 7 do
				local slotIdx = ((startIdx + offset - 1) % 8) + 1
				if S.farm.skills["Slot " .. slotIdx] == true and now >= (slotCooldownUntil[slotIdx] or 0) then
					local fired = GameAdapter.fireHotbarSlot(slotIdx, tPos)
					if fired then
						slotCooldownUntil[slotIdx] = now + 0.85
						sustainState.skillCursor = slotIdx
						lastSkillAt = now
						return true
					end
				end
			end
		end

		-- Standard M1 Combo String. Without Feint (1.48 s cooldown) a punch can't be cancelled into a block, so wait for it
		if (staggered or not defState.feintCd) and (now - lastM1At) >= lim.attackCadenceSec and rawDist <= 11.5 then
			lastM1At = now
			local lookDir = (tPos - myHrp.Position)
			lookDir = (lookDir.Magnitude > 0.05) and lookDir.Unit or myHrp.CFrame.LookVector
			GameAdapter.tapAction("M1", "Default", lookDir)
		end

		return true
	end

	-- ========================================================================
	-- ACTIVITY SOLVERS (BOSSES, RAIDS, PHONE JOBS, BOUNTIES, VEILS, QUESTS)
	-- ========================================================================
	local RAID_NAME_TO_ID = {
		["Disciplinary Pit (Endless)"] = "pit",
		["Cursed Warehouse"]           = "vault",
		["Ton Room"]                   = "ton",
	}

	-- Verified overworld compound anchors (PlaceVersion 1299 NegativityState) so StreamingEnabled
	-- streams Workspace.Map.Setup.RaidZones in when approaching from across the map:
	local RAID_STREAM_ANCHORS = {
		pit   = Vector3.new(1170, 140, -646), -- The Zen'in Estate
		ton   = Vector3.new(1170, 140, -646), -- The Zen'in Estate
		vault = Vector3.new(-1540, 30, 660),  -- Jujutsu High Main Hall
	}

	local function scanRaidEnemy(myChar, activeRaidId, myPos, now)
		local bounds = RaidHelper.getArenaBounds(now)
		local refCenter = (bounds and bounds.center) or myPos
		local bestModel, bestHrp, bestHp, bestMaxHp, bestScore = nil, nil, 0, 100, math.huge
		local candidates = {}

		local world = Workspace:FindFirstChild("World")
		local entities = world and world:FindFirstChild("Entities")
		if entities then
			for _, m in ipairs(entities:GetChildren()) do
				candidates[#candidates + 1] = m
			end
		end
		for _, b in ipairs(CollectionService:GetTagged("Boss")) do
			if b:IsA("Model") then
				candidates[#candidates + 1] = b
			elseif b.Parent and b.Parent:IsA("Model") then
				candidates[#candidates + 1] = b.Parent
			end
		end

		for _, m in ipairs(candidates) do
			local ok, hrp, curHp, maxHp, isBoss = isHostilePvETarget(m, myChar, false, now)
			if ok and hrp and RaidHelper.isPointInArena(hrp.Position, true, now) then
				local rf = m:GetAttribute("RaidFoe")
				local isOurRaidFoe = (rf ~= nil and (type(rf) ~= "string" or rf == activeRaidId))
				-- If no RaidFoe tag, require strictly inside tight inner arena so we never lock onto outside/other-room NPCs
				if isOurRaidFoe or rf ~= nil or (bounds and math.abs(hrp.Position.X - bounds.center.X) <= bounds.halfX and math.abs(hrp.Position.Z - bounds.center.Z) <= bounds.halfZ) then
					local dSelf = (hrp.Position - myPos).Magnitude
					local dCenter = (hrp.Position - refCenter).Magnitude
					-- In Cursed Warehouse ("vault"), blend proximity to center vault so thieves near cursed objects are prioritized
					local score = (activeRaidId == "vault") and (dSelf * 0.65 + dCenter * 0.35) or dSelf
					if isBoss then score = score * 0.72 end
					if not isOurRaidFoe then score = score + (rf ~= nil and 80 or 350) end
					if score < bestScore then
						bestScore = score
						bestModel = m
						bestHrp = hrp
						bestHp = curHp
						bestMaxHp = maxHp
					end
				end
			end
		end
		return bestModel, bestHrp, bestHp, bestMaxHp
	end

	local function stepWaveRaids(myChar, myHrp, myHum, dt, now)
		local raidsRem = getRemote("Raids", "RemoteEvent")
		if not raidsRem then return false end

		-- Inside active Raid Arena (InRaid is a string: "pit" | "vault" | "ton"; live verified v1304)
		local activeRaidId = RaidHelper.getActiveId()
		if activeRaidId ~= nil then
			if LocalPlayer:GetAttribute("RaidDown") == true then -- EC-068
				dismountUnderneathIfNeeded(myChar, myHrp)
				Movement.setFarmDriving(false)
				Automation.status = "Downed in raid, waiting for revive"
				return true
			end

			local rl = ReplicatedStorage:FindFirstChild("RaidLive")
			local rState = (rl and tostring(rl:GetAttribute("State") or "")) or ""
			if rState == "won" or rState == "lost" then
				dismountUnderneathIfNeeded(myChar, myHrp)
				Movement.setFarmDriving(false)
				Automation.status = ("Raid finished (%s)"):format(rState)
				return true
			end

			-- Immediately draw weapon / combat stance (Z) upon entering Raid so first wave starts fighting instantly
			if myChar:GetAttribute("HasWeapon") ~= true and (now - lastUnsheatheAt) >= 0.85 then
				lastUnsheatheAt = now
				GameAdapter.tapAction("Weapon")
			end

			-- Strictly scan enemies INSIDE the current RaidArena bounds only (never tween to another room!)
			local enemy, eHrp, eHp, eMax = scanRaidEnemy(myChar, activeRaidId, myHrp.Position, now)
			if enemy and eHrp then
				return engageEnemy(myChar, myHrp, enemy, eHrp, eHp, eMax, dt, now)
			end

			-- Between waves: sweep loot strictly inside RaidArena bounds
			local lPr, lPos, lName, lDist = findNearestClaimableLoot(myHrp.Position, 95)
			if lPr and lPos and RaidHelper.isPointInArena(lPos, false, now) then
				dismountUnderneathIfNeeded(myChar, myHrp)
				if lDist > 7.5 then
					Movement.setFarmDriving(true)
					local targetLootPos = RaidHelper.clampPos(lPos + Vector3.new(0, 2.5, 0), now)
					Movement.stepTowardPoint(myChar, myHrp, targetLootPos, S.move.tweenSpeed, dt, 0)
				else
					Movement.setFarmDriving(false)
					if triggerPromptSafe(lPr, now) then Automation.stats.loots = Automation.stats.loots + 1 end
				end
				Automation.status = "Collecting Raid " .. tostring(lName)
				return true
			end

			-- Auto Skip Wave during rest phase (if enabled)
			if rState == "rest" then
				RaidHelper.stepAutoSkip(now)
			end

			-- Stay anchored inside current RaidArena center if we drifted near walls/breaches; never leave room
			local bounds = RaidHelper.getArenaBounds(now)
			if bounds then
				local homePos = Vector3.new(bounds.center.X, bounds.floorY + 3.0, bounds.center.Z)
				local driftDist = (homePos - myHrp.Position).Magnitude
				if driftDist > 36 or not RaidHelper.isPointInArena(myHrp.Position, false, now) then
					dismountUnderneathIfNeeded(myChar, myHrp)
					Movement.setFarmDriving(true)
					Movement.stepTowardPoint(myChar, myHrp, homePos, S.move.tweenSpeed, dt, 0)
					Automation.status = "Returning to Raid arena center..."
					return true
				end
			end

			dismountUnderneathIfNeeded(myChar, myHrp)
			Movement.setFarmDriving(false)
			if rState == "rest" then
				Automation.status = (S.farm.raidAutoSkip == true) and "Wave cleared, skipping wait" or "Wave cleared"
			else
				Automation.status = "Waiting for next wave"
			end
			return true
		end

		-- Outside Raid: cannot enter lobby while InCombat (EC-061)
		if Movement.isLocalInCombat(myChar) then
			local nearFoe, fHrp, fHp, fMax = scanNearestEnemy(myChar, myHrp.Position, 55, false, now)
			if nearFoe and fHrp then
				return engageEnemy(myChar, myHrp, nearFoe, fHrp, fHp, fMax, dt, now)
			end
			Automation.status = "Waiting to leave combat before entering Raid..."
			return true
		end

		local wantId = RAID_NAME_TO_ID[tostring(S.farm.raidArena or "")] or "pit"
		local myLv = tonumber(LocalPlayer:GetAttribute("Level")) or 1
		if wantId == "ton" and myLv < 40 then -- EC-063
			wantId = "pit"
		end

		local bestZone, bestZonePos, bestDist = nil, nil, math.huge
		for _, z in ipairs(CollectionService:GetTagged("RaidZone")) do
			if z:IsDescendantOf(Workspace) then
				local zId = tostring(z:GetAttribute("Raid") or z:GetAttribute("RaidId") or z.Name):lower()
				if zId:find(wantId, 1, true) or bestZone == nil then
					local p = Movement.getModelPos(z)
					if p then
						local matchScore = zId:find(wantId, 1, true) and (p - myHrp.Position).Magnitude or ((p - myHrp.Position).Magnitude + 10000)
						if matchScore < bestDist then
							bestDist = matchScore
							bestZone = z
							bestZonePos = p
						end
					end
				end
			end
		end
		if not bestZonePos then
			local streamAnchor = RAID_STREAM_ANCHORS[wantId]
			if not streamAnchor then return false end
			local streamDist = (streamAnchor - myHrp.Position).Magnitude
			if streamDist > 18.0 then
				Movement.setFarmDriving(true)
				Movement.stepTowardPoint(myChar, myHrp, streamAnchor + Vector3.new(0, 4.0, 0), S.move.tweenSpeed, dt, 26)
				Automation.status = ("Heading to Raid compound (%dm)"):format(math.floor(streamDist + 0.5))
				return true
			end
			return false
		end

		local rawDist = (bestZonePos - myHrp.Position).Magnitude
		if rawDist > 7.0 then
			Movement.setFarmDriving(true)
			Movement.stepTowardPoint(myChar, myHrp, bestZonePos + Vector3.new(0, 2.5, 0), S.move.tweenSpeed, dt, 24)
			Automation.status = ("Heading to Raid (%dm)"):format(math.floor(rawDist + 0.5))
			return true
		end

		Movement.setFarmDriving(false)
		if (now - lastRaidStartAt) >= 3.8 then -- EC-064
			lastRaidStartAt = now
			local pickIdx = 1
			if RaidsMod and type(RaidsMod.Power) == "function" and type(RaidsMod.Recommend) == "function" then
				local gChoice = tostring(S.farm.raidGrade or "Auto Match My Power")
				local explicitIdx = RaidsMod.Grades and table.find(RaidsMod.Grades, gChoice)
				if explicitIdx then
					pickIdx = explicitIdx
				else
					local okP, pwr = pcall(RaidsMod.Power, LocalPlayer)
					if okP and type(pwr) == "number" then
						local okR, rec = pcall(RaidsMod.Recommend, pwr)
						if okR and type(rec) == "number" then pickIdx = rec end
					end
				end
			end
			pcall(function()
				raidsRem:FireServer("Grade", pickIdx)
				task.delay(0.35, function()
					if isAliveEpoch() and isFarmRunning() and not RaidHelper.isActive() then
						pcall(function() raidsRem:FireServer("Start") end)
					end
				end)
			end)
			Automation.status = "Starting Raid..."
		end
		return true
	end

	Automation.dismountUnderneath = dismountUnderneathIfNeeded

	-- ========================================================================
	-- BOSS FARM (PER-BOSS FILTER + REWARD COOLDOWN CHECK + WORLD/MIST GATES)
	-- ========================================================================
	local function isBossTargetEnabled(nameOrKey)
		local bt = type(S.farm.bossTargets) == "table" and S.farm.bossTargets or nil
		if not bt then return true end
		local low = tostring(nameOrKey or ""):lower()
		if low == "" then return false end
		-- Gojo only takes a fight from level 50
		if low:find("gojo", 1, true) and (tonumber(LocalPlayer:GetAttribute("Level")) or 1) < 50 then return false end
		for label, on in pairs(bt) do
			if on == true then
				local lLow = tostring(label):lower()
				if lLow == low or lLow:find(low, 1, true) or low:find(lLow, 1, true) then
					return true
				end
				local firstWord = lLow:match("^(%S+)")
				if firstWord and #firstWord >= 3 and low:find(firstWord, 1, true) then
					return true
				end
			end
		end
		return false
	end

	local BOSS_REST_SEC = 240 -- a boss we challenged stands there again sooner, but turns us down until then, won or lost
	local bossState = { skipUntil = {}, restUntil = {}, restKey = nil, refused = 0, losses = {}, opener = nil, last = nil, killedAt = -100, endedAt = -100, started = nil, fight = nil }

	local function bossKeyOf(m)
		return tostring(m:GetAttribute("BossId") or m:GetAttribute("ChallengeBoss") or ""):lower()
	end

	-- Boss cutscenes take 6 to 10 s each. The game ends one once its camera clip has less than EndEarly left, so with a big
	-- EndEarly it ends on its first frame, frees us and starts the fight the normal way
	local cutscene = { short = { EndEarly = 99, Lead = 0, SoundWait = 0 }, knobs = nil, was = nil }
	local function setShortCutscenes(on)
		if on == (cutscene.was ~= nil) then return end
		if not on then
			for name, value in pairs(cutscene.was) do cutscene.knobs[name] = value end
			cutscene.was = nil
			return
		end
		if cutscene.knobs == nil then
			cutscene.knobs = false
			pcall(function()
				local knobs = require(ReplicatedStorage.Utilities.Visuals.BossCutscene).Knobs
				if type(knobs) == "table" and not table.isfrozen(knobs) and type(knobs.EndEarly) == "number" then cutscene.knobs = knobs end
			end)
		end
		if not cutscene.knobs then return end
		cutscene.was = {}
		for name, value in pairs(cutscene.short) do cutscene.was[name], cutscene.knobs[name] = cutscene.knobs[name], value end
	end
	ClientCtx.Cleanups[#ClientCtx.Cleanups + 1] = function() setShortCutscenes(false) end

	-- The death screen waits for Continue, and a knockdown leaves us lying for 9 s to get up with 1 HP. Both are cut short
	-- with the game's own buttons. Only with endless lives, and the reset only while farming bosses
	local respawnState = { char = nil, deadAt = -100, sentAt = -100, resetAt = -100 }
	local function stepFastRespawn(now)
		local ch = LocalPlayer.Character
		if not S.farm.fastRespawn or not ch or LocalPlayer:GetAttribute("LifeMode") ~= "infinite"
			or LocalPlayer:GetAttribute("InGoodwill") == true or LocalPlayer:GetAttribute("InCrucible") == true
		then
			return false
		end
		local hum = ch:FindFirstChildOfClass("Humanoid")
		if ch:GetAttribute("Dead") == true or ch:GetAttribute("Died") or (hum and hum.Health <= 0) then
			if respawnState.char ~= ch then
				respawnState.char, respawnState.deadAt, respawnState.sentAt = ch, now, -100
				local key = bossState.last and bossKeyOf(bossState.last)
				if key then
					bossState.losses[key] = (bossState.losses[key] or 0) + 1
					if bossState.losses[key] >= 2 then -- twice in a row is enough, the others come first
						bossState.losses[key], bossState.skipUntil[key] = nil, now + 180
					end
				end
			end
			if now - respawnState.deadAt > 0.3 and now - respawnState.sentAt > 2 then
				respawnState.sentAt = now
				local card = getRemote("DeathCard", "RemoteEvent")
				if card then pcall(card.FireServer, card, "continue") end
			end
			return true, "Respawning..."
		end
		local giveUp = now - (sustainState.giveUpAt or -100) < 0.5
		if S.farm.autoBoss and (giveUp or ch:GetAttribute("KnockedDown") == true) and not RaidHelper.isActive() then
			if now - respawnState.resetAt > 1.5 then
				respawnState.resetAt = now
				local packet = GameAdapter.HealthPacket
				if packet and packet.ResetRequest then pcall(function() packet.ResetRequest:Fire() end) end
				-- turned down while in combat, so our own body ends it
				if hum then
					pcall(hum.ChangeState, hum, Enum.HumanoidStateType.Dead)
					hum.Health = 0
				end
			end
			return true, giveUp and "Not winning this one, starting over..." or "Knocked down, respawning..."
		end
		return false
	end

	-- "Mei Mei" and "meimei" are the same boss
	local function bossWord(s) return (tostring(s or ""):lower():gsub("[^%a]", "")) end

	-- A boss belongs to whoever challenged it, and only their party gets paid. Ours: the game wrote its name on us
	-- (InBossFight = "Hanami"), or we just pressed the prompt for it. The body can stream out and back in, its name stays
	local function isOurBossFight(m, now)
		if bossState.fight == m.Name then return true end
		local started = bossState.started
		local ours = started and now < started.till and (started.key == bossKeyOf(m) or started.key == "megumi" and tostring(m:GetAttribute("Boss")) == "Mahoraga")
		local fight = LocalPlayer:GetAttribute("InBossFight")
		if not ours and fight ~= nil then ours = bossWord(fight) == bossWord(m:GetAttribute("Boss")) end
		if ours then bossState.fight = m.Name end
		return ours == true
	end

	-- Somebody else is on it: their InBossFight carries its name, which we see from anywhere, or its body is up and fighting
	local function isBossBusy(key, name, now)
		if bossWord(LocalPlayer:GetAttribute("InBossFight")) == bossWord(name) then return false end
		local world = Workspace:FindFirstChild("World")
		local ents = world and world:FindFirstChild("Entities")
		for _, m in ipairs(ents and ents:GetChildren() or {}) do
			if m:IsA("Model") and bossKeyOf(m) == key and m:GetAttribute("BossHeld") ~= true and m:GetAttribute("Slain") ~= true
				and not isOurBossFight(m, now)
			then
				return true
			end
		end
		for _, p in ipairs(Players:GetPlayers()) do
			local fight = p ~= LocalPlayer and p:GetAttribute("InBossFight")
			if fight and bossWord(fight) == bossWord(name) then return true end
		end
		return false
	end

	local function findLiveSelectedBoss(myChar, refPos, now)
		local bestModel, bestHrp, bestHp, bestMaxHp, bestDist = nil, nil, 0, 100, 2600
		local candidates = {}
		local world = Workspace:FindFirstChild("World")
		local entities = world and world:FindFirstChild("Entities")
		if entities then
			for _, m in ipairs(entities:GetChildren()) do candidates[#candidates + 1] = m end
		end
		for _, b in ipairs(CollectionService:GetTagged("Boss")) do
			local bm = b:IsA("Model") and b or (b.Parent and b.Parent:IsA("Model") and b.Parent or nil)
			if bm then candidates[#candidates + 1] = bm end
		end
		for _, m in ipairs(candidates) do
			local ok, hrp, curHp, maxHp, isBoss = isHostilePvETarget(m, myChar, true, now)
			-- BossHeld: still waiting to be challenged, or behind the mist
			if ok and hrp and isBoss and m:GetAttribute("BossHeld") ~= true then
				local tag = tostring(m:GetAttribute("Boss") or m:GetAttribute("BossId") or m:GetAttribute("ChallengeBoss") or m.Name)
				-- Roaming monsters (Ice Serpent, Reaper Mantis) count as bosses too, but nobody picked them and one took 6 minutes
				if (isBossTargetEnabled(tag) or tag == "Mahoraga") and isOurBossFight(m, now) then
					local d = (hrp.Position - refPos).Magnitude
					if d < bestDist then
						bestDist = d
						bestModel = m
						bestHrp = hrp
						bestHp = curHp
						bestMaxHp = maxHp
					end
				end
			end
		end
		return bestModel, bestHrp, bestHp, bestMaxHp
	end

	-- The boss that stands around until somebody challenges it
	local function findWaitingBoss(key)
		local world = Workspace:FindFirstChild("World")
		local ents = world and world:FindFirstChild("Entities")
		for _, m in ipairs(ents and ents:GetChildren() or {}) do
			if m:IsA("Model") and m:GetAttribute("BossHeld") == true
				and tostring(m:GetAttribute("ChallengeBoss") or ""):lower() == key
			then
				local root = GameAdapter.getModelRoot(m)
				if root then return m, root end
			end
		end
	end

	-- What starts the fight: the boss's own prompt, the one on its gate or seat, else a challenge right next to us
	local function findBossPrompt(entry, waiting, myPos)
		local pr = findFirstEnabledPrompt(waiting, nil) or findFirstEnabledPrompt(entry.gate, nil)
		if pr then return pr end
		local world, map = Workspace:FindFirstChild("World"), Workspace:FindFirstChild("Map")
		local setup = map and map:FindFirstChild("Setup")
		local grounds = setup and setup:FindFirstChild("ChallengeGrounds")
		local best, bestDist = nil, 16
		for _, root in ipairs(present(world and world:FindFirstChild("Entities"), grounds)) do
			for _, d in ipairs(root:GetDescendants()) do
				if d:IsA("ProximityPrompt") and d.Enabled and d.ActionText:lower():find("challenge", 1, true) then
					local at = Movement.getModelPos(d.Parent)
					local dist = at and (at - myPos).Magnitude or math.huge
					if dist < bestDist and os.clock() >= (promptBlacklist[d] or 0) then best, bestDist = d, dist end
				end
			end
		end
		return best
	end

	-- A beaten boss leaves a sealed remnant with the reward in it ("Break the seal", held for 1.2 s)
	local function findRemnant(myPos, radius)
		local best, bestPrompt, bestPos, bestDist, taken = nil, nil, nil, radius, false
		for _, m in ipairs(CollectionService:GetTagged("BossRemnant")) do
			taken = taken or m:GetAttribute("Took_" .. LocalPlayer.UserId) == true
			if m:GetAttribute("Took_" .. LocalPlayer.UserId) ~= true and m:GetAttribute("Breaking") ~= true and m:GetAttribute("Fading") ~= true then
				local pr = findFirstEnabledPrompt(m, nil)
				local at = pr and (Movement.getModelPos(pr.Parent) or Movement.getModelPos(m))
				local dist = at and (at - myPos).Magnitude or math.huge
				if dist < bestDist then best, bestPrompt, bestPos, bestDist = m, pr, at, dist end
			end
		end
		return best, bestPrompt, bestPos, bestDist, taken
	end

	-- Until when the game counts us as paid for this boss, a new value after every win
	local function paidFor(m) return LocalPlayer:GetAttribute("BossPaid_" .. bossWord(m:GetAttribute("Boss"))) end

	local function stepRemnant(myChar, myHrp, dt, now)
		local last = bossState.last
		-- "Slain" also marks a boss that beat us and left. Only a fight we were paid for has a remnant
		local slain = last and last:GetAttribute("Slain") == true
			and (now - respawnState.deadAt > 15 or paidFor(last) ~= bossState.paidBefore)
		if last and (not last.Parent or slain or last:GetAttribute("Slain") == true or last:GetAttribute("Dead") == true) then
			-- a body that is simply gone (we died, or it streamed out) leaves no remnant to wait for
			bossState.last, bossState.killedAt, bossState.fight = nil, slain and now or bossState.killedAt, nil
			bossState.endedAt = now
			if bossState.restKey then bossState.restUntil[bossState.restKey], bossState.restKey = now + BOSS_REST_SEC, nil end
			if slain then
				bossState.losses[bossKeyOf(last)] = nil
				bossState.wonAt, bossState.stalled = now, nil
			end
			local body = slain and GameAdapter.getModelRoot(last)
			bossState.lootPos = body and body.Position or nil
			if not bossState.started or bossState.started.key ~= "megumi" then bossState.started = nil end
		end
		local remnant, prompt, at, dist, taken = findRemnant(myHrp.Position, 160)
		if taken then bossState.killedAt, bossState.lootPos = -100, nil end
		-- One that won't open within 10 s isn't for us
		if remnant and bossState.remnant ~= remnant then bossState.remnant, bossState.remnantAt = remnant, now end
		if remnant and now - bossState.remnantAt < 10 then
			Automation.activeTask = "Boss Farm"
			dismountUnderneathIfNeeded(myChar, myHrp)
			if dist > 7 then
				Movement.setFarmDriving(true)
				Movement.stepTowardPoint(myChar, myHrp, at + Vector3.new(0, 1.5, 3), S.move.tweenSpeed, dt, 0, at)
			else
				Movement.setFarmDriving(false)
				triggerPromptSafe(prompt, now)
			end
			Automation.status = "Opening the boss remnant..."
			return true
		end
		-- We went down with the boss: back from the respawn point for what it dropped
		if bossState.lootPos and ((bossState.lootPos - myHrp.Position).Magnitude <= 60 or now - bossState.endedAt > 40) then
			bossState.lootPos = nil -- one trip, no more
		elseif bossState.lootPos and respawnState.deadAt > bossState.endedAt - 3 then
			Automation.activeTask = "Boss Farm"
			bossState.killedAt = now
			Movement.setFarmDriving(true)
			Movement.stepTowardPoint(myChar, myHrp, bossState.lootPos + Vector3.new(0, 3, 0), S.move.tweenSpeed, dt, 0)
			Automation.status = "Going back for the boss remnant..."
			return true
		end
		if now - bossState.killedAt < 5 then -- it takes a moment to appear
			Automation.activeTask = "Boss Farm"
			Movement.setFarmDriving(false)
			Automation.status = "Waiting for the boss remnant..."
			return true
		end
		return false
	end

	-- Every selected boss is down or taken: on to another server, unless one is back within 20 s
	local function stepBossHop(now)
		bossState.emptySince = bossState.emptySince or now
		local soonest, name = math.huge, nil
		for _, b in ipairs(Movement.getBossStatuses(false)) do
			local wait = math.max(b.waitSec, (bossState.restUntil[b.key] or 0) - now)
			if wait > 0 and (isBossTargetEnabled(b.name) or isBossTargetEnabled(b.key)) and wait < soonest then
				soonest, name = wait, b.name
			end
		end
		if soonest <= 20 then
			bossState.emptySince = nil
			return ("%s is back in %ds"):format(name, math.ceil(soonest))
		end
		if now - bossState.emptySince < 5 then return "Nothing left here, switching server soon" end
		return Guards.versionHop(S.farm.bossHopVersion)
	end

	-- Gojo has no prompt to press, he wants to be asked: "Fight me for real." Nothing else he offers is ever answered,
	-- one of his lines makes us leave the school
	local gojoAsk = { busy = false, nextAt = 0, misses = 0, seenAt = -100 }
	local function askGojo(now)
		local remote = getRemote("StoryAct", "RemoteFunction")
		if gojoAsk.busy or now < gojoAsk.nextAt or not remote then return end
		gojoAsk.busy = true
		regTask(task.spawn(function()
			local ok, reply = pcall(remote.InvokeServer, remote, "talk", "gojo")
			local extra = ok and type(reply) == "table" and type(reply.extra) == "table" and reply.extra or {}
			local offered = false
			for _, node in pairs(type(extra.nodes) == "table" and extra.nodes or {}) do
				if type(node) == "table" and node.Then == "task:duel" then offered = true end
			end
			if offered then
				task.wait(1)
				if isAliveEpoch() and S.farm.autoBoss then
					pcall(remote.InvokeServer, remote, "task", "gojo|duel")
					local at = os.clock()
					bossState.opener = { key = "gojo", name = "Satoru Gojo", at = at, slow = true }
					bossState.started, bossState.fight = { key = "gojo", till = at + 60 }, nil
				end
			end
			gojoAsk.misses = gojoAsk.misses + 1
			gojoAsk.nextAt = os.clock() + (offered and 12 or 3)
			gojoAsk.busy = false
		end))
	end

	-- Whatever holds the farm up, it doesn't hold it for long: no win in 150 s means letting go of everything and moving on.
	-- Returns a status while it is changing servers
	local function stepStallGuard(now, on)
		if not on or RaidHelper.isActive() then
			bossState.wonAt = nil
			return nil
		end
		bossState.wonAt = bossState.wonAt or now
		if now - bossState.wonAt < 150 then return nil end
		if LocalPlayer:GetAttribute("InBossFight") ~= nil then
			if now - bossState.wonAt > 240 then sustainState.giveUpAt = now end -- no fight lasts this long, a fresh body ends it
			return nil
		end
		if not bossState.stalled then
			bossState.stalled = true
			bossState.opener, bossState.last, bossState.started, bossState.swing, bossState.lootPos = nil, nil, nil, nil, nil
			table.clear(targetBlacklist)
			GameAdapter.unstick()
			if S.farm.bossHop and ClientCtx.Diag then ClientCtx.Diag.log("stall", { status = tostring(Automation.status) }, true) end
		end
		if S.farm.bossHop then return Guards.versionHop(S.farm.bossHopVersion) end
		bossState.wonAt, bossState.stalled = now, nil
		return nil
	end

	local function stepBossFarm(myChar, myHrp, dt, now)
		-- 1. Live spawned matching Boss entity in Workspace
		local liveBoss, bHrp, bHp, bMax = findLiveSelectedBoss(myChar, myHrp.Position, now)
		if liveBoss and bHrp then
			Automation.activeTask = "Boss Farm"
			bossState.refused = 0
			if bossState.last ~= liveBoss then bossState.paidBefore = paidFor(liveBoss) end
			bossState.last, bossState.opener = liveBoss, nil
			gojoAsk.misses = 0
			return engageEnemy(myChar, myHrp, liveBoss, bHrp, bHp, bMax, dt, now)
		end
		if stepRemnant(myChar, myHrp, dt, now) then return true end

		-- Accepted, but the cutscene or the arena still holds the boss: don't wander off to the next one
		local pressed = bossState.opener
		if pressed and (LocalPlayer:GetAttribute("BossHold") == true and now - pressed.at < 40
			and bossWord(LocalPlayer:GetAttribute("InBossFight")) == bossWord(pressed.name)
			or pressed.slow and now - pressed.at < 15) -- Gojo takes us to his own place first
		then
			Automation.status = "Starting the fight with " .. pressed.name .. "..."
			Automation.activeTask = "Boss Farm"
			Movement.setFarmDriving(false)
			return true
		end

		-- Started on a newer server than we want: leave first. With none to go to, the bosses here will do
		if S.farm.bossHop and S.farm.bossHopVersion > 0 and game.PlaceVersion > S.farm.bossHopVersion then
			local hopping = Guards.versionHop(S.farm.bossHopVersion)
			if not hopping:find("^No ") then
				Automation.activeTask = "Boss Farm"
				Movement.setFarmDriving(false)
				Automation.status = hopping
				return true
			end
		end

		-- 2. Global BossTimers check filtered by S.farm.bossTargets & S.farm.bossSkipRewardCd
		local bosses = Movement.getBossStatuses(false)
		local skipRewardCd = (S.farm.bossSkipRewardCd == true)
		local bestEntry, bestDist = nil, math.huge
		local anySelected = false
		local inCombat = Movement.isLocalInCombat(myChar)
		for _, b in ipairs(bosses) do
			if isBossTargetEnabled(b.name) or isBossTargetEnabled(b.key) then
				anySelected = true
				local rewardOk = (not skipRewardCd) or b.fullReward
				if b.isUp and rewardOk and typeof(b.pos) == "Vector3" and b.pos.Magnitude >= 25 and now >= math.max(bossState.skipUntil[b.key] or 0, bossState.restUntil[b.key] or 0)
					and not isBossBusy(b.key, b.name, now)
				then
					local d = (b.pos - myHrp.Position).Magnitude
					-- Gojo turns down anybody still in combat, and we can't jump into his safe zone then either
					if b.key == "gojo" and inCombat then d = d + 1e6 end
					if d < bestDist then
						bestDist = d
						bestEntry = b
					end
				end
			end
		end
		if not bestEntry then
			return false, anySelected and "Bosses busy or on cooldown" or "No bosses selected", anySelected
		end
		bossState.emptySince = nil

		Automation.activeTask = "Boss Farm"
		if bestEntry.key ~= "gojo" or not inCombat then
			bossState.calmSince = nil
		else
			bossState.calmSince = bossState.calmSince or now
			if now - bossState.calmSince < 30 then
				Movement.setFarmDriving(false)
				Automation.status = "Waiting to be out of combat for Gojo..."
				return true
			end
		end
		-- Stand right in front of a boss that waits: whoever is closest when the fight starts gets to run its body
		local waiting, wRoot = findWaitingBoss(bestEntry.key)
		local goal = wRoot and frontOf(wRoot, 3.2) or bestEntry.pos + Vector3.new(0, 3.0, 0)
		if wRoot then bestDist = (goal - myHrp.Position).Magnitude end
		if bestDist > (wRoot and 2.5 or 9.5) then
			sustainState.bossArrivedAt = nil
			dismountUnderneathIfNeeded(myChar, myHrp)
			Movement.setFarmDriving(true)
			Movement.stepTowardPoint(myChar, myHrp, goal, S.move.tweenSpeed, dt, (wRoot and bestDist < 38) and 0 or 26, wRoot and wRoot.Position or nil)
			Automation.status = ("Heading to %s (%dm)"):format(bestEntry.name, math.floor(bestDist + 0.5))
			return true
		end

		dismountUnderneathIfNeeded(myChar, myHrp)
		-- Every swing carries us forward, past the boss, and the first punch of the fight went by its side. So stay put
		-- right in front, facing it, until the fight starts
		Movement.setFarmDriving(wRoot ~= nil)
		if wRoot then Movement.stepTowardPoint(myChar, myHrp, goal, S.move.tweenSpeed, dt, 0, wRoot.Position) end
		-- The weapon comes out before the fight, so the first punch isn't spent on drawing it
		-- A guard or dash that never ended keeps it sheathed (103 s once): let go of those, and after 8 s fight without it
		local sheathed = wRoot and myChar:GetAttribute("HasWeapon") ~= true
		bossState.sheathedAt = sheathed and (bossState.sheathedAt or now) or nil
		if sheathed and now - bossState.sheathedAt < 8 then
			if now - lastUnsheatheAt >= 0.85 then
				lastUnsheatheAt = now
				if now - bossState.sheathedAt > 2 then GameAdapter.unstick() end
				GameAdapter.tapAction("Weapon")
			end
			Automation.status = "Getting ready for " .. bestEntry.name .. "..."
			return true
		end
		-- Accepted: the game wrote the boss's name on us. Some move to an arena first (Naoya, 3.5 s). No punch in between, a
		-- swing still running when its body comes free would be the one that arrives too late
		local opener = bossState.opener
		local accepted = bossWord(LocalPlayer:GetAttribute("InBossFight")) == bossWord(bestEntry.name)
		if opener and opener.key == bestEntry.key and now < opener.at + ((accepted or opener.slow) and 15 or math.max(1, 0.6 + ClientCtx.getPingMs() / 1000)) then
			if opener.tapAt and now >= opener.tapAt and wRoot then -- a slow server: pressed first, the punch follows
				opener.tapAt, lastM1At = nil, now
				GameAdapter.tapAction("M1", "Default", (wRoot.Position - myHrp.Position).Unit)
			end
			Automation.status = "Starting the fight with " .. bestEntry.name .. "..."
			return true
		end
		-- The server turns down a challenge while the last fight is still on us, up to 6 s after the kill
		local stillOn = not accepted and (LocalPlayer:GetAttribute("InBossFight") ~= nil or LocalPlayer:GetAttribute("CombatTheme") == "ThemeBoss")
		bossState.stillOnAt = stillOn and (bossState.stillOnAt or now) or nil
		if stillOn and now - bossState.stillOnAt < 12 then
			bossState.swing = nil
			Automation.status = "Waiting for the last fight to end..."
			return true
		end
		if bestEntry.key == "gojo" and gojoAsk.misses < 3 then
			if now - gojoAsk.seenAt > 2 then gojoAsk.nextAt = math.max(gojoAsk.nextAt, now + 0.6) end -- too soon after a jump is "too far"
			gojoAsk.seenAt = now
			askGojo(now)
			Automation.status = "Asking Gojo for a fight..."
			return true
		end
		local pr = findBossPrompt(bestEntry, waiting, myHrp.Position)
		if pr then
			-- Swing first and press while the punch is on its way, so it lands just after the fight has started
			-- The answer takes a round trip, so the slower the server the earlier the press
			local pressAfter = firstPunchSec(myChar) - 0.08 - ClientCtx.getPingMs() / 1000
			if wRoot and S.farm.instaKill and pressAfter > 0 then
				local swing = bossState.swing
				if not swing or swing.key ~= bestEntry.key or now - swing.at > 1.2 then
					if now - lastM1At < 1 then return true end -- a fresh combo, so it is the first punch again
					lastM1At = now
					bossState.swing = { key = bestEntry.key, at = now }
					GameAdapter.tapAction("M1", "Default", (wRoot.Position - myHrp.Position).Unit)
					return true
				elseif now - swing.at < pressAfter then
					return true
				end
			end
			promptAttempts[pr] = nil -- the same prompt comes back with every respawn
			if triggerPromptSafe(pr, now) then
				bossState.swing = nil
				bossState.restKey = wRoot and bestEntry.key or nil
				bossState.refused = bossState.refused + 1
				if bossState.refused > 4 then -- it won't have us now: let go of whatever holds us, and try the others first
					bossState.refused, bossState.restKey, bossState.skipUntil[bestEntry.key] = 0, nil, now + 20
					GameAdapter.unstick()
					return true
				end
				bossState.opener = { key = bestEntry.key, name = bestEntry.name, at = now, tapAt = wRoot and S.farm.instaKill and pressAfter <= 0 and now - pressAfter or nil }
				bossState.started, bossState.fight = { key = bestEntry.key, till = now + 40 }, nil -- a cutscene can come first
			end
			Automation.status = "Challenging " .. bestEntry.name .. "..."
			return true
		end
		sustainState.bossArrivedAt = sustainState.bossArrivedAt or now
		if now - sustainState.bossArrivedAt < 6 then -- the gate or the challenger loads in after we arrive
			Automation.status = "Waiting for " .. bestEntry.name
			return true
		end
		-- Nothing to press here: on to the next one, and look again later
		bossState.skipUntil[bestEntry.key] = now + 60
		sustainState.bossArrivedAt = nil
		gojoAsk.misses = 0
		return false, bestEntry.name .. " can't be started now"
	end

	-- ========================================================================
	-- PHONE JOBS, PICKUP CAR BOARDING & FULL 6-KIND MISSION BRAIN (v1301)
	-- ========================================================================
	local MISSION_KIND_PRIORITY = {
		help     = 1,
		exit     = 2,
		presence = 3,
		body     = 4,
		item     = 4,
		ally     = 4,
		clue     = 5,
		search   = 5,
		talk     = 6,
		onward   = 7,
		boss     = 8,
		seen     = 8,
		vengeful = 9,
		curse    = 9,
	}

	local function getActivePickupCar()
		if MissionPickupMod and type(MissionPickupMod._cars) == "table" then
			for _, car in pairs(MissionPickupMod._cars) do
				if type(car) == "table" and car.mine == true and not car.leaving and not car.gone then
					return car
				end
			end
		end
		if missionState.pickupCar and not missionState.pickupCar.leaving and not missionState.pickupCar.gone then
			return missionState.pickupCar
		end
		return nil
	end

	-- Reconcile client-side transit / completion flags against authoritative MissionCover, MissionMarkers & MissionWith
	-- so we NEVER remain stuck on "In transit" after arriving in a job OR after returning to town!
	local function reconcileMissionTransitState(now)
		local coverOn = (LocalPlayer:GetAttribute("MissionCover") == true)
		local hasRun = (LocalPlayer:GetAttribute("MissionWith") ~= nil)
		local mmOn, mmHasOwn = false, false
		if MissionMarkers and type(MissionMarkers.State) == "function" then
			local ok, st = pcall(MissionMarkers.State)
			if ok and type(st) == "table" and st.on == true and not st.quiet then
				mmOn = true
				if type(st.targets) == "table" then
					for _, t in ipairs(st.targets) do
						if type(t) == "table" and t.own == true then
							mmHasOwn = true
							break
						end
					end
				end
			end
		end

		if missionState.traveling and not coverOn then
			local elapsed = now - (missionState.travelingSince or 0)
			if mmHasOwn or (not missionState.returning and mmOn and elapsed >= 1.2) or elapsed >= 2.2 then
				missionState.traveling = false
				missionState.travelingSince = 0
				if missionState.returning and not mmOn and not hasRun then
					missionState.returning = false
					missionState.active = false
					missionState.completePending = false
					missionState.completeSince = 0
					missionState.rawPins = {}
				end
			end
		end

		if missionState.completePending and not coverOn then
			local cElapsed = now - (missionState.completeSince or 0)
			if (not mmOn and not hasRun and cElapsed >= 2.5) or cElapsed >= 18.0 then
				missionState.completePending = false
				missionState.completeSince = 0
				missionState.traveling = false
				missionState.returning = false
				if not mmOn and not hasRun then
					missionState.active = false
					missionState.rawPins = {}
				end
			end
		end

		if missionState.active and not coverOn and not mmOn and not hasRun and getActivePickupCar() == nil then
			if (now - (missionState.arriveAt or 0)) >= 4.0 then
				missionState.active = false
				missionState.rawPins = {}
				missionState.route = nil
				table.clear(missionState.friendlyModels)
			end
		end
	end

	local function isInActiveMission()
		reconcileMissionTransitState(os.clock())
		if LocalPlayer:GetAttribute("MissionCover") == true or missionState.traveling or missionState.completePending then
			return true
		end
		if MissionMarkers and type(MissionMarkers.State) == "function" then
			local ok, st = pcall(MissionMarkers.State)
			if ok and type(st) == "table" and st.on == true and not st.quiet then
				return true
			end
		end
		if missionState.active and LocalPlayer:GetAttribute("MissionWith") ~= nil then
			return true
		end
		return false
	end

	-- Resolve the active MissionKit folder inside Workspace.Locations.<Place> (verified 8/8 Places v1301)
	local function resolveActiveMissionKit()
		local job = nil
		if MissionsMod then
			local jId = missionState.jobId
			if (type(jId) ~= "string" or jId == "") and MissionMarkers and type(MissionMarkers.State) == "function" then
				local okS, st = pcall(MissionMarkers.State)
				if okS and type(st) == "table" and type(st.job) == "string" then
					jId = st.job
				end
			end
			if type(jId) == "string" and jId ~= "" and type(MissionsMod.Find) == "function" then
				local okF, found = pcall(MissionsMod.Find, jId)
				if okF and type(found) == "table" then job = found end
			end
			if not job then
				local world = Workspace:FindFirstChild("World")
				local missions = world and world:FindFirstChild("Missions")
				local suffix = "_" .. tostring(myMissionRunId())
				if missions and type(MissionsMod.Find) == "function" then
					for _, ch in ipairs(missions:GetChildren()) do
						if ch.Name:sub(-#suffix) == suffix then
							local okF, found = pcall(MissionsMod.Find, ch.Name:sub(1, #ch.Name - #suffix))
							if okF and type(found) == "table" then
								job = found
								break
							end
						end
					end
				end
			end
			if job and type(MissionsMod.PlaceOf) == "function" then
				local okP, place = pcall(MissionsMod.PlaceOf, job)
				if okP and type(place) == "table" and type(place.Path) == "table" then
					local cur = Workspace
					for _, seg in ipairs(place.Path) do
						cur = cur and cur:FindFirstChild(seg)
					end
					if cur then
						return cur:FindFirstChild(place.Kit or "MissionKit"), cur, job
					end
				end
			end
		end
		return nil, nil, job
	end

	local function findMissionBossRoomPos(kit)
		if not kit then return nil end
		local bossSpots = kit:FindFirstChild("BossSpots")
		if bossSpots then
			for _, d in ipairs(bossSpots:GetDescendants()) do
				if d:IsA("BasePart") then
					return d.Position
				end
			end
		end
		-- Fallback: highest Zone box inside MissionKit.Areas (boss arena is always the final zone)
		local areas = kit:FindFirstChild("Areas")
		if areas then
			local bestZone, bestPos = -1, nil
			for _, d in ipairs(areas:GetDescendants()) do
				if d:IsA("BasePart") then
					local z = tonumber(d:GetAttribute("Zone")) or 0
					if z > bestZone then
						bestZone = z
						bestPos = d.Position
					end
				end
			end
			if bestPos then return bestPos end
		end
		return nil
	end

	local function findMissionPromptNear(targetModel, targetPos, maxRadius)
		local runId = myMissionRunId()
		local contractRun = LocalPlayer:GetAttribute("ContractRun")
		local now = os.clock()
		local bestPrompt, bestDist = nil, maxRadius or 18

		local function considerPrompt(pr)
			if not pr or not pr:IsA("ProximityPrompt") or not pr.Enabled then return end
			if pr:GetAttribute("ShopPrompt") or pr:GetAttribute("ShrinePrompt") or pr:GetAttribute("BountyPrompt") then return end
			local exp = promptBlacklist[pr]
			if exp and now < exp then return end
			local doorExp = missionState.doorUseCooldown[pr]
			if doorExp and now < doorExp then return end
			local forAttr = pr:GetAttribute("For")
			if forAttr ~= nil and forAttr ~= runId and not (pr.Name == "Door" and contractRun == forAttr) then
				return
			end
			local p = Movement.getModelPos(pr.Parent)
			if not p then return end
			local d = (p - targetPos).Magnitude
			local isMissionTagged = (pr:GetAttribute("MissionPrompt") == true) or (pr.Name == "Door")
			local effD = isMissionTagged and (d * 0.45) or d
			if d <= (maxRadius or 18) and effD < bestDist then
				bestDist = effD
				bestPrompt = pr
			end
		end

		if targetModel and targetModel.Parent then
			for _, d in ipairs(targetModel:GetDescendants()) do considerPrompt(d) end
			if bestPrompt then return bestPrompt end
		end

		local kit, placeFolder = resolveActiveMissionKit()
		local world = Workspace:FindFirstChild("World")
		for _, folder in ipairs(present(
			world and world:FindFirstChild("Missions"), -- items, bodies and people of this very job
			kit and kit:FindFirstChild("Doors"),
			kit,
			placeFolder,
			world and world:FindFirstChild("Entities"),
			world and world:FindFirstChild("Interactables"),
			Workspace:FindFirstChild("Locations"),
			Workspace:FindFirstChild("Map")
		)) do
			do
				for _, d in ipairs(folder:GetDescendants()) do
					if d:IsA("ProximityPrompt") then
						considerPrompt(d)
					end
				end
				if bestPrompt then return bestPrompt end
			end
		end
		return bestPrompt
	end

	-- Find an enabled forward Mission Door / Freight Elevator prompt in the active MissionKit or Locations
	local function findForwardMissionDoor(kit, placeFolder, myPos, preferNearPos)
		local runId = myMissionRunId()
		local contractRun = LocalPlayer:GetAttribute("ContractRun")
		local now = os.clock()
		local bestPr, bestPos, bestScore = nil, nil, math.huge

		local function scanContainer(container)
			if not container then return end
			for _, d in ipairs(container:GetDescendants()) do
				if d:IsA("ProximityPrompt") and d.Enabled then
					local isDoor = (d.Name == "Door")
						or (d:GetAttribute("MissionPrompt") == true and (
							tostring(d.ActionText or ""):lower():find("enter", 1, true)
							or tostring(d.ActionText or ""):lower():find("open", 1, true)
							or tostring(d.ActionText or ""):lower():find("ride", 1, true)
							or tostring(d.ActionText or ""):lower():find("lift", 1, true)
							or tostring(d.ActionText or ""):lower():find("elevator", 1, true)
							or tostring(d.ObjectText or ""):lower():find("door", 1, true)
							or tostring(d.ObjectText or ""):lower():find("elevator", 1, true)
							or tostring(d.ObjectText or ""):lower():find("lift", 1, true)
						))
					if isDoor then
						local parentPart = d.Parent
						local isBack = (parentPart and (parentPart:GetAttribute("Back") == true or parentPart:GetAttribute("OneWay") == true))
							or (d:GetAttribute("Back") == true) or (d:GetAttribute("OneWay") == true)
						local exp = promptBlacklist[d]
						local doorExp = missionState.doorUseCooldown[d]
						local forAttr = d:GetAttribute("For")
						local forOk = (forAttr == nil or forAttr == runId or (d.Name == "Door" and contractRun == forAttr))
						if not isBack and forOk and (not exp or now >= exp) and (not doorExp or now >= doorExp) then
							local p = Movement.getModelPos(parentPart)
							if p then
								local ref = preferNearPos or myPos
								local score = (p - ref).Magnitude
								if score < bestScore then
									bestScore = score
									bestPr = d
									bestPos = p
								end
							end
						end
					end
				end
			end
		end

		scanContainer(kit and kit:FindFirstChild("Doors"))
		if not bestPr then scanContainer(placeFolder) end
		if not bestPr then
			local world = Workspace:FindFirstChild("World")
			scanContainer(world and world:FindFirstChild("Missions"))
		end
		return bestPr, bestPos
	end

	-- ========================================================================
	-- UNIFIED MISSION NAVIGATOR, FSM & OBJECTIVE HANDLERS (v3.1 Rework)
	-- Single door cooldown (18s), unified carry safe-lift, explicit FSM states,
	-- and centralized objective progress watchdog.
	-- ========================================================================
	local MISSION_CFG = {
		DOOR_COOLDOWN_SEC   = 18.0,
		ROUTE_MAX_AGE_SEC   = 18.0,
		FLOOR_DY_MAX        = 22.0,
		CARRY_SAFE_LIFT     = 24.0,
		CARRY_LIFT_MIN_DIST = 36.0,
		STUCK_STAGE1_SEC    = 5.5,
		STUCK_STAGE2_SEC    = 10.5,
		PROGRESS_DIST_DELTA = 2.5,
	}

	local MissionNav = {}

	function MissionNav.resetFsm(stateName, now)
		local f = missionState.fsm
		f.state = stateName or "IDLE"
		f.objKind = nil
		f.objKey = nil
		f.since = now or os.clock()
		f.lastProgress = f.since
		f.bestDist = math.huge
		f.stuckStage = 0
	end

	function MissionNav.trackFsm(stateName, objKind, objKey, dist, now)
		local f = missionState.fsm
		local keyChanged = (f.state ~= stateName) or (f.objKind ~= objKind) or (f.objKey ~= objKey)
		if keyChanged then
			f.state = stateName
			f.objKind = objKind
			f.objKey = objKey
			f.since = now
			f.lastProgress = now
			f.bestDist = dist or math.huge
			f.stuckStage = 0
			return 0
		end
		if dist and dist + MISSION_CFG.PROGRESS_DIST_DELTA < (f.bestDist or math.huge) then
			f.bestDist = dist
			f.lastProgress = now
			f.stuckStage = 0
			return 0
		end
		local stalled = now - (f.lastProgress or now)
		if stalled >= MISSION_CFG.STUCK_STAGE2_SEC then
			f.stuckStage = 2
		elseif stalled >= MISSION_CFG.STUCK_STAGE1_SEC then
			f.stuckStage = 1
		end
		return f.stuckStage
	end

	function MissionNav.travelTo(myChar, myHrp, destPos, dt, opts)
		dismountUnderneathIfNeeded(myChar, myHrp)
		Movement.setFarmDriving(true)
		local spd = (opts and opts.speed) or S.move.tweenSpeed
		local lift = (opts and opts.lift) or 0
		local yOff = (opts and opts.yOffset) or 2.0
		Movement.stepTowardPoint(myChar, myHrp, destPos + Vector3.new(0, yOff, 0), spd, dt, lift, nil, opts and opts.walk)
	end

	function MissionNav.stopAndLand(myChar, myHrp, softLand)
		dismountUnderneathIfNeeded(myChar, myHrp)
		Movement.setFarmDriving(false)
		if softLand then
			Movement.armSoftLanding(0.5)
		end
	end

	function MissionNav.activateDoor(myChar, myHrp, doorPr, doorPos, dt, now, statusPrefix, speedOverride)
		if not doorPr or not doorPos then return false end
		local dDoor = (doorPos - myHrp.Position).Magnitude
		if dDoor > 6.0 then
			MissionNav.travelTo(myChar, myHrp, doorPos, dt, {
				speed = speedOverride or S.move.tweenSpeed,
				walk = speedOverride ~= nil,
				lift = 0,
				yOffset = 2.0,
			})
			Automation.status = ("%s (%dm)"):format(statusPrefix or "Heading to lift / door", math.floor(dDoor + 0.5))
			Automation.jobSummary = ("Job: Taking door/lift (%dm)"):format(math.floor(dDoor + 0.5))
			return true
		end
		MissionNav.stopAndLand(myChar, myHrp, false)
		if triggerPromptSafe(doorPr, now) then
			missionState.doorUseCooldown[doorPr] = now + MISSION_CFG.DOOR_COOLDOWN_SEC
			missionState.route = nil
		end
		Automation.status = "Using lift / door to enter next room..."
		Automation.jobSummary = "Job: Riding lift / entering room..."
		return true
	end

	local INVASION_RANGE = 1500 -- raid rings and world bosses in town have boss pins too, thousands of studs away
	function MissionNav.findInvasionBossPin()
		local _, root = GameAdapter.getLocalCharacter()
		if not MissionMarkers or type(MissionMarkers.Extra) ~= "table" then return nil, nil end
		for kEx, vEx in pairs(MissionMarkers.Extra) do
			if kEx ~= "story_quest" and type(vEx) == "table"
				and (kEx == "invasion" or vEx.kind == "boss")
				and typeof(vEx.anchor) == "Vector3" and vEx.anchor.Magnitude >= 25
				and root and (vEx.anchor - root.Position).Magnitude <= INVASION_RANGE
			then
				return vEx.anchor, tostring(vEx.name or "Mission Boss")
			end
		end
		return nil, nil
	end

	-- With teleport the doors don't matter. The place lists every spot something can hide in, and the job
	-- says which zones belong to this stage, so visit those one by one until something shows itself
	local SWEEP_STAY_SEC = 1.4
	local function sweepMissionSpots(myChar, myHrp, dt, now)
		local kit, _, job = resolveActiveMissionKit()
		if not kit then return false end
		local stage = job and type(job.Stages) == "table" and job.Stages[missionState.stage]
		local zones = stage and type(stage.Zones) == "table" and stage.Zones or nil

		local sweep = missionState.sweep
		local key = tostring(missionState.jobId) .. ":" .. tostring(missionState.stage)
		if not sweep or sweep.key ~= key then
			sweep = { key = key, visited = {}, at = nil }
			missionState.sweep = sweep
		end

		local best, bestScore, total = nil, math.huge, 0
		for _, folderName in ipairs({ "Spots", "BossSpots" }) do
			local folder = kit:FindFirstChild(folderName)
			for _, part in ipairs(folder and folder:GetDescendants() or {}) do
				if part:IsA("BasePart") and (not zones or table.find(zones, part:GetAttribute("Zone"))) then
					total = total + 1
					if not sweep.visited[part] then
						local score = (part.Position - myHrp.Position).Magnitude + (folderName == "BossSpots" and 1e5 or 0)
						if part == sweep.spot then score = -1 end
						if score < bestScore then best, bestScore = part, score end
					end
				end
			end
		end
		if total == 0 then return false end
		if not best then
			table.clear(sweep.visited)
			return true
		end
		if sweep.spot ~= best then sweep.spot, sweep.at = best, nil end

		local dist = (best.Position - myHrp.Position).Magnitude
		if dist > 8 then
			MissionNav.travelTo(myChar, myHrp, best.Position, dt, { lift = 0, yOffset = 2.5 })
		else
			MissionNav.stopAndLand(myChar, myHrp, true)
			sweep.at = sweep.at or now
			if (now - lastSenseAt) >= 3.0 then
				lastSenseAt = now
				GameAdapter.tapAction("CursedSense")
			end
			if now - sweep.at >= SWEEP_STAY_SEC then sweep.visited[best] = true end
		end
		Automation.activeTask = "Phone Jobs"
		Automation.status = "Searching hiding spots"
		Automation.jobSummary = "Job: Searching " .. tostring(stage and stage.Name or "the area")
		return true
	end

	-- Navigate to and activate a Mission Door / Freight Elevator when server Route.Via requires room transition
	local function stepMissionRouteDoor(myChar, myHrp, dt, now)
		if S.move.travelMode == "Teleport" then return false end
		-- Never abandon a live curse/boss on our current floor to ride a lift/door (prevents Main City/Undercity lift ping-pong)
		local floorFoe, floorHrp = scanNearestEnemy(myChar, myHrp.Position, 180, false, now)
		if floorFoe and floorHrp and math.abs(floorHrp.Position.Y - myHrp.Position.Y) <= MISSION_CFG.FLOOR_DY_MAX then
			return false
		end

		local route = missionState.route
		local viaFromMarkers = false
		if (not route or not route.ok or not route.via or (now - (route.at or 0)) > MISSION_CFG.ROUTE_MAX_AGE_SEC)
			and MissionMarkers and type(MissionMarkers.State) == "function"
		then
			local okS, st = pcall(MissionMarkers.State)
			if okS and type(st) == "table" and type(st.route) == "table" and st.route.ok and st.route.via then
				route = { ok = true, via = st.route.via, points = nil, at = now }
				viaFromMarkers = true
			end
		end
		if not route or not route.ok or not route.via then return false end
		if not viaFromMarkers and (now - (route.at or 0)) > MISSION_CFG.ROUTE_MAX_AGE_SEC then return false end

		local doorPos = nil
		if typeof(route.via) == "Vector3" then
			doorPos = route.via
		else
			local kit, placeFolder = resolveActiveMissionKit()
			local doors = kit and kit:FindFirstChild("Doors")
			if doors and type(route.via) == "string" then
				local namedDoor = doors:FindFirstChild(route.via)
				if namedDoor then
					doorPos = Movement.getModelPos(namedDoor)
				end
			end
			if not doorPos and type(route.points) == "table" and #route.points > 0 then
				local lastPt = route.points[#route.points]
				if typeof(lastPt) == "Vector3" then
					doorPos = lastPt
				end
			end
			if not doorPos then
				local _, fwdPos = findForwardMissionDoor(kit, placeFolder, myHrp.Position, nil)
				doorPos = fwdPos
			end
		end
		if not doorPos then return false end

		local dist = (doorPos - myHrp.Position).Magnitude
		if dist > 6.0 then
			MissionNav.travelTo(myChar, myHrp, doorPos, dt, { lift = 0, yOffset = 2.0 })
			Automation.status = ("Heading to lift / door (%dm)"):format(math.floor(dist + 0.5))
			Automation.jobSummary = ("Job: Taking door/lift (%dm)"):format(math.floor(dist + 0.5))
			return true
		end

		local pr = findMissionPromptNear(nil, doorPos, 20)
		if not pr then
			local kit, placeFolder = resolveActiveMissionKit()
			pr = findForwardMissionDoor(kit, placeFolder, myHrp.Position, doorPos)
		end
		if pr then
			return MissionNav.activateDoor(myChar, myHrp, pr, doorPos, dt, now, "Heading to lift / door")
		end
		return false
	end

	local function collectMissionTargets(myPos)
		local merged = {}
		local function addEntry(kind, name, sub, pos, model, sense, tracked, own)
			if typeof(pos) ~= "Vector3" then return end
			-- Deduplicate entries pointing to the same spot & kind
			for _, ex in ipairs(merged) do
				if ex.kind == kind and (ex.pos - pos).Magnitude < 4.5 then
					if model and not ex.model then ex.model = model end
					if sense then ex.sense = true end
					if tracked then ex.tracked = true end
					return
				end
			end
			merged[#merged + 1] = {
				kind    = kind,
				name    = tostring(name or kind),
				sub     = tostring(sub or ""),
				pos     = pos,
				model   = model,
				sense   = (sense == true),
				tracked = (tracked == true),
				own     = (own ~= false),
				dist    = (pos - myPos).Magnitude,
			}
		end

		-- 1. Raw server pins from MissionEvent (includes hidden pin.Sense == true pins & live Model refs!)
		local okSrv, srvNow = pcall(Workspace.GetServerTimeNow, Workspace)
		if not okSrv then srvNow = os.time() end
		for _, pin in ipairs(missionState.rawPins or {}) do
			if type(pin) == "table" and type(pin.Kind) == "string" then
				local expired = (type(pin.Since) == "number" and type(pin.For) == "number" and (srvNow - pin.Since) > pin.For)
				if not expired then
					local mdl = (typeof(pin.Model) == "Instance" and pin.Model.Parent and pin.Model:IsA("Model")) and pin.Model or nil
					local pPos = (mdl and Movement.getModelPos(mdl)) or (typeof(pin.At) == "Vector3" and pin.At) or nil
					addEntry(pin.Kind, pin.Name, pin.Sub, pPos, mdl, pin.Sense == true, false, true)
				end
			end
		end

		-- 2. Live computed targets from MissionMarkers.State().targets (includes `onward` veil crossings & tracked pin!)
		if MissionMarkers and type(MissionMarkers.State) == "function" then
			local okSt, st = pcall(MissionMarkers.State)
			if okSt and type(st) == "table" and st.on == true and type(st.targets) == "table" then
				missionState.active = true
				missionState.phase = tostring(st.phase or missionState.phase)
				missionState.stage = tonumber(st.stage) or missionState.stage
				for _, t in ipairs(st.targets) do
					if type(t) == "table" and t.own == true and typeof(t.at) == "Vector3" then
						addEntry(tostring(t.kind or "onward"), t.name, t.sub, t.at, nil, false, t.tracked == true, true)
					end
				end
			end
		end

		-- 3. CrowdFight disguised Curse User detection (Missions.luau:1214 -> Disguised == true in World.Entities)
		local world = Workspace:FindFirstChild("World")
		local ents = world and world:FindFirstChild("Entities")
		if ents and missionState.active then
			for _, m in ipairs(ents:GetChildren()) do
				if m:IsA("Model") and m:GetAttribute("Disguised") == true and m:GetAttribute("Died") ~= true then
					local p = Movement.getModelPos(m)
					if p then
						addEntry("presence", "Masked Curse User", "Sense (J) to expose", p, m, true, true, true)
					end
				end
			end
		end

		return merged
	end

	local function stepPickupCar(myChar, myHrp, dt, now)
		local car = getActivePickupCar()
		if not car then return false end

		Automation.activeTask = "Phone Jobs"
		dismountUnderneathIfNeeded(myChar, myHrp)

		if car.boardAt ~= nil then
			Movement.setFarmDriving(false)
			Automation.status = "Boarding ride to mission..."
			Automation.jobSummary = "Ride: Boarding & departing..."
			return true
		end

		local parkPos = (car.pin and typeof(car.pin.base) == "Vector3" and car.pin.base)
			or (car.plan and typeof(car.plan.Park) == "CFrame" and car.plan.Park.Position)
		if not parkPos then return false end

		local dist = (parkPos - myHrp.Position).Magnitude
		if dist > 4.8 then
			Movement.setFarmDriving(true)
			local lift = (dist > 36) and 20 or 0
			Movement.stepTowardPoint(myChar, myHrp, parkPos + Vector3.new(0, 2.2, 0), S.move.tweenSpeed, dt, lift)
			Automation.status = ("Walking to pickup car (%dm)"):format(math.floor(dist + 0.5))
			Automation.jobSummary = ("Pickup car %dm away"):format(math.floor(dist + 0.5))
			return true
		end

		-- Stand cleanly on the ground inside PickupZone so the server fires PickupEvent("Board") & teleports us!
		Movement.setFarmDriving(false)
		Movement.armSoftLanding(0.5)
		Automation.status = "Standing in pickup circle, departing"
		Automation.jobSummary = "Inside pickup circle, waiting"
		return true
	end

	-- Handler 0: No visible pins while inside an active mission -> floor combat -> roaming boss -> door/lift -> boss room -> sense
	local function handleMissionScanFallback(myChar, myHrp, dt, now)
		MissionNav.trackFsm("SCAN_FALLBACK", "NONE", "scan", nil, now)

		-- 1. Prioritize same-floor curse first (260st, |dy| <= 22), then wide Veil-filtered mission scan (1000st)
		local foe, fHrp, fHp, fMax = scanNearestEnemy(myChar, myHrp.Position, 260, false, now)
		if foe and fHrp and math.abs(fHrp.Position.Y - myHrp.Position.Y) > MISSION_CFG.FLOOR_DY_MAX then
			foe = nil
		end
		if not foe then
			foe, fHrp, fHp, fMax = scanNearestEnemy(myChar, myHrp.Position, 1000, false, now)
		end
		if foe and fHrp then
			Automation.activeTask = "Phone Jobs"
			Automation.jobSummary = "Job: Clearing area curses"
			return engageEnemy(myChar, myHrp, foe, fHrp, fHp, fMax, dt, now)
		end

		-- 2. Track roaming Curse User / Invasion boss pins in MissionMarkers.Extra (e.g. Natsu Ogura)
		local invPos, invName = MissionNav.findInvasionBossPin()
		if invPos then
			local dInv = (invPos - myHrp.Position).Magnitude
			if dInv > 8.0 then
				MissionNav.travelTo(myChar, myHrp, invPos, dt, { lift = 16, yOffset = 2.5 })
				Automation.activeTask = "Phone Jobs"
				Automation.status = ("Chasing %s (%dm)"):format(invName, math.floor(dInv + 0.5))
				Automation.jobSummary = ("Job: Chasing %s (%dm)"):format(invName, math.floor(dInv + 0.5))
				return true
			end
		end

		if S.move.travelMode == "Teleport" and sweepMissionSpots(myChar, myHrp, dt, now) then return true end

		-- 3. Forward MissionKit Door/Lift OR enter BossSpots room to wake the Final Boss
		local kit, placeFolder = resolveActiveMissionKit()
		local bossRoomPos = findMissionBossRoomPos(kit)
		local doorPr, doorPos = findForwardMissionDoor(kit, placeFolder, myHrp.Position, nil)
		if doorPr and doorPos and (not bossRoomPos or (bossRoomPos - myHrp.Position).Magnitude > 55) then
			Automation.activeTask = "Phone Jobs"
			return MissionNav.activateDoor(myChar, myHrp, doorPr, doorPos, dt, now, "Heading to lift / boss door")
		end

		if bossRoomPos then
			local dBoss = (bossRoomPos - myHrp.Position).Magnitude
			if dBoss > 5.0 then
				MissionNav.travelTo(myChar, myHrp, bossRoomPos, dt, { lift = 0, yOffset = 1.8 })
				Automation.activeTask = "Phone Jobs"
				Automation.status = ("Entering final boss room (%dm)"):format(math.floor(dBoss + 0.5))
				Automation.jobSummary = ("Job: Entering boss room (%dm)"):format(math.floor(dBoss + 0.5))
				return true
			end
			MissionNav.stopAndLand(myChar, myHrp, true)
			if (now - lastSenseAt) >= 3.5 then
				lastSenseAt = now
				GameAdapter.tapAction("CursedSense")
			end
			Automation.activeTask = "Phone Jobs"
			Automation.status = "Triggering final boss"
			Automation.jobSummary = "Triggering final boss"
			return true
		end

		if (now - lastSenseAt) >= 4.0 then
			lastSenseAt = now
			GameAdapter.tapAction("CursedSense")
		end
		MissionNav.stopAndLand(myChar, myHrp, false)
		Automation.activeTask = "Phone Jobs"
		Automation.status = "Scanning mission area (Cursed Sense)..."
		Automation.jobSummary = "Job: Scanning area for objective..."
		return true
	end

	-- Handler A: Carrying item/body -> fly cleanly over obstacles (lift=24 when >36st) straight to exit van
	local function handleMissionCarryExtract(myChar, myHrp, target, dist, dt, now)
		MissionNav.trackFsm("OBJECTIVE", "CARRY_EXTRACT", "exit:" .. target.name, dist, now)
		if dist > 5.2 then
			local lift = (dist > MISSION_CFG.CARRY_LIFT_MIN_DIST) and MISSION_CFG.CARRY_SAFE_LIFT or 0
			MissionNav.travelTo(myChar, myHrp, target.pos, dt, { lift = lift, yOffset = 2.2 })
			Automation.status = ("Delivering to van/exit (%dm)"):format(math.floor(dist + 0.5))
			return true
		end
		MissionNav.stopAndLand(myChar, myHrp, true)
		local pr = findMissionPromptNear(target.model, target.pos, 14) or findMissionPromptNear(target.model, target.pos, 32)
		if pr then triggerPromptSafe(pr, now) end
		Automation.status = "Delivering objective at exit..."
		return true
	end

	-- Handler B: Hidden / Masked / Presence target -> approach & tap CursedSense (J)
	local function handleMissionSenseHidden(myChar, myHrp, target, dist, dt, now)
		MissionNav.trackFsm("OBJECTIVE", "SENSE_HIDDEN", target.kind .. ":" .. target.name, dist, now)
		local foe, fHrp, fHp, fMax = scanNearestEnemy(myChar, target.pos, 60, false, now)
		if foe and fHrp then return engageEnemy(myChar, myHrp, foe, fHrp, fHp, fMax, dt, now) end
		if dist > 14.0 then
			MissionNav.travelTo(myChar, myHrp, target.pos, dt, { lift = 0, yOffset = 2.4 })
			Automation.status = ("Approaching signal: %s (%dm)"):format(target.name, math.floor(dist + 0.5))
			return true
		end
		MissionNav.stopAndLand(myChar, myHrp, false)
		if LocalPlayer:GetAttribute("CursedSensing") ~= true and (now - lastSenseAt) >= 2.2 then
			lastSenseAt = now
			GameAdapter.tapAction("CursedSense")
		end
		local pr = findMissionPromptNear(target.model, target.pos, 16)
		if pr then triggerPromptSafe(pr, now) end
		Automation.status = "Sensing hidden target: " .. target.name
		return true
	end

	-- Handler C: Combat & Boss Wake objectives (`boss`, `curse`, `vengeful`, `seen`)
	local function handleMissionCombatObjective(myChar, myHrp, target, dist, dt, now)
		local kind = target.kind
		local tPos = target.pos
		if target.model and target.model.Parent then
			local okT, tHrp, tHp, tMax = isHostilePvETarget(target.model, myChar, false, now)
			if okT and tHrp then
				missionState.bossSpotArrived = 0
				MissionNav.trackFsm("OBJECTIVE", "COMBAT", kind .. ":" .. target.name, (tHrp.Position - myHrp.Position).Magnitude, now)
				return engageEnemy(myChar, myHrp, target.model, tHrp, tHp, tMax, dt, now)
			end
		end
		local foe, fHrp, fHp, fMax = scanNearestEnemy(myChar, tPos, 110, false, now)
		if foe and fHrp then
			missionState.bossSpotArrived = 0
			MissionNav.trackFsm("OBJECTIVE", "COMBAT", kind .. ":" .. target.name, (fHrp.Position - myHrp.Position).Magnitude, now)
			return engageEnemy(myChar, myHrp, foe, fHrp, fHp, fMax, dt, now)
		end

		local stuckStage = MissionNav.trackFsm("OBJECTIVE", "BOSS_WAKE", kind .. ":" .. target.name, dist, now)
		if kind == "boss" then
			-- If stalled waking a boss, check roaming invasion pin before staying glued to static pin
			if stuckStage >= 1 then
				local invPos, invName = MissionNav.findInvasionBossPin()
				if invPos and (invPos - myHrp.Position).Magnitude > 10.0 then
					MissionNav.travelTo(myChar, myHrp, invPos, dt, { lift = 16, yOffset = 2.5 })
					Automation.status = ("Chasing %s (%dm)"):format(invName, math.floor((invPos - myHrp.Position).Magnitude + 0.5))
					return true
				end
			end
			if S.move.travelMode ~= "Teleport" and (dist > 40.0 or stuckStage >= 1) then
				local kit, placeFolder = resolveActiveMissionKit()
				local doorPr, doorPos = findForwardMissionDoor(kit, placeFolder, myHrp.Position, nil)
				if doorPr and doorPos and ((doorPos - myHrp.Position).Magnitude < dist or stuckStage >= 1) then
					return MissionNav.activateDoor(myChar, myHrp, doorPr, doorPos, dt, now, "Taking lift / door to boss")
				end
			end
		end

		local enterDist = (kind == "boss") and 4.5 or 7.5
		if dist > enterDist then
			MissionNav.travelTo(myChar, myHrp, tPos, dt, { lift = 0, yOffset = 1.8 })
			Automation.status = (kind == "boss")
				and ("Entering boss room (%dm)"):format(math.floor(dist + 0.5))
				or ("Hunting %s (%dm)"):format(target.name, math.floor(dist + 0.5))
			return true
		end

		-- Touch down on the Boss/Room floor so server room-entry trigger activates the Boss
		MissionNav.stopAndLand(myChar, myHrp, true)
		local nearDoor = findMissionPromptNear(target.model, tPos, 18)
		if nearDoor then
			if triggerPromptSafe(nearDoor, now) and nearDoor.Name == "Door" then
				missionState.doorUseCooldown[nearDoor] = now + MISSION_CFG.DOOR_COOLDOWN_SEC
				missionState.route = nil
			end
		end
		if (now - lastSenseAt) >= 3.0 then
			lastSenseAt = now
			GameAdapter.tapAction("CursedSense")
		end
		if kind == "boss" then
			if missionState.bossSpotArrived == 0 then
				missionState.bossSpotArrived = now
			elseif (now - missionState.bossSpotArrived) >= 2.8 then
				local kit = resolveActiveMissionKit()
				local spotPos = findMissionBossRoomPos(kit)
				if spotPos and (spotPos - myHrp.Position).Magnitude > 6.0 then
					MissionNav.travelTo(myChar, myHrp, spotPos, dt, { lift = 0, yOffset = 1.8 })
					Automation.status = "Stepping into boss arena center..."
					return true
				end
			end
		end
		Automation.status = (kind == "boss")
			and "Triggering final boss..."
			or ("Searching for " .. target.name .. "...")
		return true
	end

	-- Handler D1: Escort Ally detection, protection, revive (`EscortUp`), and PathfindingService guidance
	local function detectMissionEscort(myHrp, targets)
		local escortAlly, escortModel = nil, nil
		local myRun = myMissionRunId()
		local world = Workspace:FindFirstChild("World")
		local ents = world and world:FindFirstChild("Entities")
		if ents then
			for _, m in ipairs(ents:GetChildren()) do
				if m:IsA("Model") and (
					m:GetAttribute("MissionEscort") == myRun
					or m:GetAttribute("Faction") == "Ally"
					or m:GetAttribute("EscortKind") ~= nil
					or m:GetAttribute("Ally") == true
					or m:GetAttribute("Escort") == true
					or m:GetAttribute("EscortOf") == myRun
				) then
					escortModel = m
					local p = Movement.getModelPos(m)
					if p then
						escortAlly = { kind = "ally", pos = p, model = m, dist = (p - myHrp.Position).Magnitude }
					end
					break
				end
			end
		end
		if not escortAlly then
			for _, tOther in ipairs(targets) do
				if tOther.kind == "ally" or tOther.kind == "help" then
					escortAlly = tOther
					if tOther.model then escortModel = tOther.model end
					break
				end
			end
		end
		local escortUpPrompt = nil
		if escortModel and escortModel.Parent then
			for _, d in ipairs(escortModel:GetDescendants()) do
				if d:IsA("ProximityPrompt") and d.Enabled and (d.Name == "EscortUp" or d:GetAttribute("MissionPrompt") == true) then
					escortUpPrompt = d
					break
				end
			end
		end
		return escortAlly, escortUpPrompt
	end

	local ESCORT = {
		LEG         = 150, -- studs planned at once
		LEG_SEC     = 12,
		SPEED       = 38,  -- allies run at up to 46 (Escort.Follow.RunMost)
		GAP_WAIT    = 42,
		GAP_OK      = 22,
		GAP_FETCH   = 90,
		WAIT_SEC    = 8,
	}

	-- Ground point one leg closer to the exit; every failed path turns it a little
	local escortRay = RaycastParams.new()
	escortRay.FilterType = Enum.RaycastFilterType.Exclude
	local function escortLegGoal(myChar, from, exit, fails)
		local flat = (exit - from) * Vector3.new(1, 0, 1)
		if flat.Magnitude <= ESCORT.LEG then return exit end
		local turn = ({ 0, 30, -30, 60, -60 })[fails + 1]
		local goal = from + CFrame.Angles(0, math.rad(turn), 0):VectorToWorldSpace(flat.Unit) * ESCORT.LEG
		escortRay.FilterDescendantsInstances = { myChar, Workspace:FindFirstChild("World") }
		local hit = Workspace:Raycast(goal + Vector3.new(0, 200, 0), Vector3.new(0, -500, 0), escortRay)
		return hit and hit.Position or goal
	end

	local function handleMissionEscort(myChar, myHrp, target, dist, escortAlly, escortUpPrompt, dt, now)
		local kind = target.kind
		local tPos = target.pos
		MissionNav.trackFsm("OBJECTIVE", "ESCORT_ALLY", kind .. ":" .. target.name, dist, now)

		-- 1. Clear only enemies genuinely threatening the ally or blocking our floor (|dy| <= 14)
		local allyNeedsUp = (kind == "help" or escortUpPrompt ~= nil)
		local allyScanR = allyNeedsUp and 26 or 32
		local allyFoe, afHrp, afHp, afMax = scanNearestEnemy(myChar, escortAlly.pos, allyScanR, false, now)
		if allyFoe and afHrp and math.abs(afHrp.Position.Y - escortAlly.pos.Y) > 14 then
			allyFoe = nil
		end
		if not allyFoe and not allyNeedsUp then
			allyFoe, afHrp, afHp, afMax = scanNearestEnemy(myChar, myHrp.Position, 24, false, now)
			if allyFoe and afHrp and math.abs(afHrp.Position.Y - myHrp.Position.Y) > 14 then
				allyFoe = nil
			end
		end
		if allyFoe and afHrp then
			Automation.jobSummary = "Escort: clearing nearby threat"
			return true, engageEnemy(myChar, myHrp, allyFoe, afHrp, afHp, afMax, dt, now)
		end

		-- 2. Revive / get ally up (`EscortUp` / `HelpHold`)
		if escortUpPrompt then
			local upPos = Movement.getModelPos(escortUpPrompt.Parent) or escortAlly.pos
			local upDist = (upPos - myHrp.Position).Magnitude
			if upDist > 4.2 then
				MissionNav.travelTo(myChar, myHrp, upPos, dt, { lift = 0, yOffset = 2.0 })
				Automation.status = ("Helping ally get up (%dm)"):format(math.floor(upDist + 0.5))
				return true, true
			end
			MissionNav.stopAndLand(myChar, myHrp, true)
			triggerPromptSafe(escortUpPrompt, now)
			Automation.status = "Getting ally back up..."
			return true, true
		end

		-- 3. Smooth Ground Pathfinding Escort Guidance when leading ally to exit
		if kind ~= "exit" then
			return false, false
		end

		dismountUnderneathIfNeeded(myChar, myHrp)
		local ep = missionState.escortPath
		local gap = escortAlly.dist

		if dist <= 9.5 then
			MissionNav.stopAndLand(myChar, myHrp, true)
			Automation.status = ("At exit, waiting for ally (%dm)"):format(math.floor(gap + 0.5))
			Automation.jobSummary = "Escort: waiting at exit"
			return true, true
		end

		-- The ally runs after us but is never pulled along, so wait when they drop back and fetch them if that takes long
		ep.waiting = gap > (ep.waiting and ESCORT.GAP_OK or ESCORT.GAP_WAIT)
		if ep.waiting then
			ep.waitSince = ep.waitSince or now
			if gap > ESCORT.GAP_FETCH or now - ep.waitSince > ESCORT.WAIT_SEC then
				ep.wps = nil
				MissionNav.travelTo(myChar, myHrp, escortAlly.pos, dt, { lift = 0, yOffset = 2.2 })
				Automation.status = ("Going back for the ally (%dm)"):format(math.floor(gap + 0.5))
			else
				MissionNav.stopAndLand(myChar, myHrp, true)
				Automation.status = ("Waiting for the ally (%dm)"):format(math.floor(gap + 0.5))
			end
			Automation.jobSummary = ("Escort: ally %dm behind"):format(math.floor(gap + 0.5))
			return true, true
		end
		ep.waitSince = nil

		-- Plan one leg at a time: a path across the whole map fails
		if not ep.computing and (not ep.wps or ep.idx > #ep.wps or now - ep.at > ESCORT.LEG_SEC) then
			ep.computing = true
			ep.at = now
			local from, to = myHrp.Position, escortLegGoal(myChar, myHrp.Position, tPos, ep.fails or 0)
			regTask(task.spawn(function()
				local path = game:GetService("PathfindingService"):CreatePath({
					AgentRadius = 2.5, AgentHeight = 5.0, AgentCanJump = true, WaypointSpacing = 10,
				})
				local okP = pcall(path.ComputeAsync, path, from, to)
				if okP and path.Status == Enum.PathStatus.Success then
					ep.wps, ep.idx, ep.fails = path:GetWaypoints(), 2, 0
				else
					ep.wps, ep.idx = { { Position = from }, { Position = to } }, 2
					ep.fails = ((ep.fails or 0) + 1) % 5 -- try another direction next time
				end
				ep.computing = false
			end))
		end

		while ep.wps and ep.wps[ep.idx] and ((ep.wps[ep.idx].Position - myHrp.Position) * Vector3.new(1, 0, 1)).Magnitude <= 4.5 do
			ep.idx = ep.idx + 1
		end
		local waypoint = ep.wps and ep.wps[ep.idx]
		if waypoint then
			MissionNav.travelTo(myChar, myHrp, waypoint.Position, dt, { speed = ESCORT.SPEED, lift = 0, yOffset = 3.0, walk = true })
		else
			MissionNav.stopAndLand(myChar, myHrp, false)
		end
		Automation.status = ("Leading the ally to the exit (%dm)"):format(math.floor(dist + 0.5))
		Automation.jobSummary = ("Escort: %dm to go, ally %dm behind"):format(math.floor(dist + 0.5), math.floor(gap + 0.5))
		return true, true
	end

	-- Handler D2: Generic interactive objectives (`help`, `body`, `item`, `ally`, `clue`, `search`, `talk`, `onward`, `exit`)
	local function handleMissionInteract(myChar, myHrp, target, carrying, dt, now)
		local kind = target.kind
		local tPos = target.pos
		local pr = findMissionPromptNear(target.model, tPos, 24) or findMissionPromptNear(target.model, tPos, 55)
		local prPos = (pr and Movement.getModelPos(pr.Parent)) or tPos
		local prHold = (pr and tonumber(pr.HoldDuration)) or 0

		-- Clear close attackers before Hold-E interactions (`Seal it`, `BodyLift`, `ItemPrompt`)
		if not carrying and kind ~= "help" then
			local clearRadius = (prHold > 0.15 or kind == "item" or kind == "body") and 52 or 22
			local clearAnchor = (prHold > 0.15) and prPos or myHrp.Position
			local closeFoe, cfHrp, cfHp, cfMax = scanNearestEnemy(myChar, clearAnchor, clearRadius, false, now)
			if closeFoe and cfHrp then
				return engageEnemy(myChar, myHrp, closeFoe, cfHrp, cfHp, cfMax, dt, now)
			end
		end

		local goalPos = (pr and prPos) or tPos
		local goalDist = (goalPos - myHrp.Position).Magnitude
		local stuckStage = MissionNav.trackFsm("OBJECTIVE", "INTERACT", kind .. ":" .. target.name, goalDist, now)

		-- Stuck watchdog escalation: if no prompt & stalled >= 5.5s, re-sense & check forward door/lift
		if not pr and stuckStage >= 1 then
			if (now - lastSenseAt) >= 3.0 then
				lastSenseAt = now
				GameAdapter.tapAction("CursedSense")
			end
			if stuckStage >= 2 then
				local kit, placeFolder = resolveActiveMissionKit()
				local doorPr, doorPos = findForwardMissionDoor(kit, placeFolder, myHrp.Position, nil)
				if doorPr and doorPos then
					return MissionNav.activateDoor(myChar, myHrp, doorPr, doorPos, dt, now, "Stuck recovery: taking door")
				end
			end
		end

		local maxReach = pr and math.min((tonumber(pr.MaxActivationDistance) or 8) - 2.0, 4.2)
			or ((kind == "onward" or kind == "exit") and 4.5 or 5.5)
		local arriveDist = math.max(maxReach, 3.2)

		if goalDist > arriveDist then
			local travelSpd = (kind == "exit" and not carrying) and math.min(S.move.tweenSpeed, 44) or S.move.tweenSpeed
			local travelLift = (carrying and goalDist > MISSION_CFG.CARRY_LIFT_MIN_DIST) and MISSION_CFG.CARRY_SAFE_LIFT or 0
			MissionNav.travelTo(myChar, myHrp, goalPos, dt, { speed = travelSpd, lift = travelLift, yOffset = 2.0 })
			Automation.status = ("Mission: %s (%dm)"):format(target.name, math.floor(goalDist + 0.5))
			return true
		end

		MissionNav.stopAndLand(myChar, myHrp, kind == "onward" or kind == "exit" or prHold > 0.15)
		if not pr then
			pr = findMissionPromptNear(target.model, tPos, 24) or findMissionPromptNear(target.model, tPos, 55)
		end
		if pr then
			if triggerPromptSafe(pr, now) and pr.Name == "Door" then
				missionState.doorUseCooldown[pr] = now + MISSION_CFG.DOOR_COOLDOWN_SEC
				missionState.route = nil
			end
			Automation.status = (prHold > 0.15)
				and ("Holding %s (%ds)..."):format(tostring(pr.ActionText or target.name), math.ceil(prHold))
				or ("Interacting: " .. target.name)
			return true
		end

		if (kind == "body" or kind == "item" or kind == "ally") and not carrying then
			GameAdapter.tapAction("Carry")
		end
		Automation.status = "Completing objective: " .. target.name
		return true
	end

	-- Explicit FSM Dispatcher for Active Phone Missions
	local function stepActiveMission(myChar, myHrp, dt, now)
		reconcileMissionTransitState(now)

		-- Gate 1: Transit / MissionCover
		if LocalPlayer:GetAttribute("MissionCover") == true or missionState.traveling then
			MissionNav.trackFsm("TRANSIT", nil, missionState.returning and "return" or "depart", nil, now)
			releaseActivePromptHold()
			MissionNav.stopAndLand(myChar, myHrp, false)
			Automation.activeTask = "Phone Jobs"
			Automation.status = missionState.returning and "Returning from mission..." or "Riding to mission site..."
			Automation.jobSummary = missionState.returning and "In transit back to town..." or "In transit to mission..."
			return true
		end

		-- Gate 2: Job Complete Pending Return
		if missionState.completePending then
			MissionNav.trackFsm("COMPLETE", nil, "complete", nil, now)
			releaseActivePromptHold()
			MissionNav.stopAndLand(myChar, myHrp, false)
			Automation.activeTask = "Phone Jobs"
			Automation.status = "Job complete, riding back"
			Automation.jobSummary = "Job complete, returning"
			return true
		end

		-- Gate 3: Door / Elevator Fade Transition
		if now < (missionState.doorFadeUntil or 0) then
			MissionNav.trackFsm("DOOR_FADE", nil, "door_fade", nil, now)
			releaseActivePromptHold()
			MissionNav.stopAndLand(myChar, myHrp, false)
			Automation.activeTask = "Phone Jobs"
			Automation.status = "Using lift / door transition..."
			Automation.jobSummary = "Job: Entering next area..."
			return true
		end

		-- Gate 4: Active Hold-E Prompt Lock
		if now < activePromptHoldTo then
			local hpPr = missionState.activeHoldPrompt
			if Automation.shouldYieldToDefense(now) or (hpPr and (not hpPr.Parent or not hpPr.Enabled)) then
				releaseActivePromptHold()
			else
				MissionNav.trackFsm("HOLD_PROMPT", nil, "hold", nil, now)
				Movement.setFarmDriving(false)
				Automation.activeTask = "Phone Jobs"
				Automation.status = "Holding mission interaction..."
				return true
			end
		end

		-- Gate 5: Server Route.Via Door / Freight Elevator
		if stepMissionRouteDoor(myChar, myHrp, dt, now) then
			MissionNav.trackFsm("ROUTE_DOOR", nil, "route_via", nil, now)
			Automation.activeTask = "Phone Jobs"
			return true
		end

		-- Gate 6: Collect & Prioritize Authoritative Mission Targets
		local targets = collectMissionTargets(myHrp.Position)
		if #targets == 0 then
			if not isInActiveMission() then
				MissionNav.resetFsm("IDLE", now)
				return false
			end
			return handleMissionScanFallback(myChar, myHrp, dt, now)
		end

		Automation.activeTask = "Phone Jobs"
		local carrying = (myChar:GetAttribute("CarryBox") ~= nil)
			or (myChar:GetAttribute("MissionItem") ~= nil)
			or (myChar:GetAttribute("Carrying") ~= nil)
		-- The van stays marked after the body was dropped on the way, so the body comes first again
		local bodyDropped = false
		for _, t in ipairs(targets) do
			if t.kind == "body" and t.own and not carrying then bodyDropped = true end
		end

		table.sort(targets, function(a, b)
			local pa = MISSION_KIND_PRIORITY[a.kind] or 10
			local pb = MISSION_KIND_PRIORITY[b.kind] or 10
			if carrying then
				if a.kind == "exit" then pa = 0 end
				if b.kind == "exit" then pb = 0 end
			elseif bodyDropped then
				if a.kind == "exit" then pa = 99 end
				if b.kind == "exit" then pb = 99 end
			end
			if pa ~= pb then return pa < pb end
			if a.tracked ~= b.tracked then return a.tracked end
			return a.dist < b.dist
		end)

		local target = targets[1]
		local kind = target.kind
		local dist = (target.pos - myHrp.Position).Magnitude
		Automation.jobSummary = ("%s (%dm)"):format(target.name, math.floor(dist + 0.5))

		if carrying and kind == "exit" then
			return handleMissionCarryExtract(myChar, myHrp, target, dist, dt, now)
		end
		if kind == "presence" or target.sense then
			return handleMissionSenseHidden(myChar, myHrp, target, dist, dt, now)
		end
		if kind == "boss" or kind == "curse" or kind == "vengeful" or kind == "seen" then
			return handleMissionCombatObjective(myChar, myHrp, target, dist, dt, now)
		end

		if not carrying then
			local escortAlly, escortUpPrompt = detectMissionEscort(myHrp, targets)
			if escortAlly then
				local handled, res = handleMissionEscort(myChar, myHrp, target, dist, escortAlly, escortUpPrompt, dt, now)
				if handled then return res end
			end
		end

		return handleMissionInteract(myChar, myHrp, target, carrying, dt, now)
	end

	local function stepPhoneJobs(myChar, myHrp, dt, now, allowWaitingFallback)
		-- 1. Waiting / boarding MissionPickup car takes absolute priority!
		if stepPickupCar(myChar, myHrp, dt, now) then
			MissionNav.trackFsm("PICKUP_CAR", nil, "pickup", nil, now)
			return true
		end

		-- 2. Active mission (transit, objectives, dialogue, extraction)
		if isInActiveMission() then
			return stepActiveMission(myChar, myHrp, dt, now)
		end

		-- 3. Phone ringing / talking right now -> yield briefly while CallAction answers
		local callState = LocalPlayer:GetAttribute("MissionCall")
		if callState == "ringing" or callState == "talking" then
			MissionNav.trackFsm("RINGING", nil, tostring(callState), nil, now)
			MissionNav.stopAndLand(myChar, myHrp, false)
			Automation.activeTask = "Phone Jobs"
			Automation.status = (callState == "ringing") and "Answering Ijichi's call..." or "Listening to job briefing..."
			Automation.jobSummary = "Phone: " .. tostring(callState)
			return true
		end

		-- 4. Clock in on Jujutsu Tech phone app so Ijichi dispatches a job (Phone.luau)
		local realPhoneState = tostring(LocalPlayer:GetAttribute("PhoneState") or missionState.phoneState or "off")
		local phoneNote = tostring(missionState.phoneNote or "")
		if realPhoneState == "off" and phoneNote:lower():find("vouch", 1, true) then
			MissionNav.resetFsm("IDLE", now)
			Automation.jobSummary = "Phone blocked: needs Grade vouch"
			return false, "Grade vouch required before Phone Jobs"
		end

		if realPhoneState ~= "waiting" and (now - lastMissionDoneAt) >= 1.8 and (now - lastPhoneClockAt) >= 8.5 then
			lastPhoneClockAt = now
			local phoneRem = getRemote("Phone", "RemoteEvent")
			if phoneRem then
				pcall(function() phoneRem:FireServer("In") end)
			end
		end
		MissionNav.trackFsm("CLOCK_IN", nil, realPhoneState, nil, now)
		Automation.jobSummary = (realPhoneState == "waiting") and "Clocked in, waiting for call"
			or ((phoneNote ~= "") and ("Phone: " .. phoneNote:sub(1, 44)) or "Clocking in on phone...")

		if not allowWaitingFallback then
			return false, "Waiting for phone call"
		end

		if S.farm.jobWaitEnemies == true then
			local waitEnemy, wHrp, wHp, wMax = scanNearestEnemy(myChar, myHrp.Position, 160, false, now)
			if waitEnemy and wHrp then
				Automation.activeTask = "Phone Jobs"
				return engageEnemy(myChar, myHrp, waitEnemy, wHrp, wHp, wMax, dt, now)
			end
		end
		MissionNav.stopAndLand(myChar, myHrp, false)
		Automation.activeTask = "Phone Jobs"
		Automation.status = "Waiting for next call"
		return true
	end

	-- Boss lairs, which also count as heavy ground
	local LAIRS = {
		["The Depths"] = true, ["The Great Stair"] = true, ["The Throne"] = true, ["The Deep Seam"] = true,
		["The Cave"] = true, ["The Old Mine"] = true, ["The Black Market"] = true,
	}
	local GROUND_WAIT_SEC = 6.0 -- curses appear a few seconds after we arrive

	-- Highest negativity first. Low levels stay near 0.6, where Grade 4 to 3 curses live
	local function pickCursedGround(myPos, now)
		local titan = ReplicatedStorage:FindFirstChild("Titan")
		local negFolder = titan and titan:FindFirstChild("NegativityState")
		if not negFolder then return nil, nil end
		local lowLevel = (tonumber(LocalPlayer:GetAttribute("Level")) or 1) < 25
		local bestName, bestAnchor, bestScore = nil, nil, -math.huge
		for _, place in ipairs(negFolder:GetChildren()) do
			local anchor = place:GetAttribute("Anchor")
			local level = tonumber(place:GetAttribute("Level")) or 0
			if place:GetAttribute("Site") == "overworld" and level > 0.25 and typeof(anchor) == "Vector3"
				and math.abs(anchor.X) < 4000 and math.abs(anchor.Z) < 4000 and anchor.Y < 1500
				and not LAIRS[place.Name] and now >= (sustainState.emptyGrounds[place.Name] or 0)
			then
				local heat = lowLevel and -math.abs(level - 0.6) or level
				local score = heat - (anchor - myPos).Magnitude / 20000
				if score > bestScore then
					bestName, bestAnchor, bestScore = place.Name, anchor, score
				end
			end
		end
		return bestName, bestAnchor
	end

	local function stepCursedGrounds(myChar, myHrp, dt, now)
		-- Kill any live curse already close to us before moving on
		local foe, fHrp, fHp, fMax = scanNearestEnemy(myChar, myHrp.Position, 220, "none", now)
		if foe and fHrp then
			sustainState.groundSince = nil
			return engageEnemy(myChar, myHrp, foe, fHrp, fHp, fMax, dt, now)
		end

		local name, anchor = sustainState.groundName, sustainState.groundAnchor
		if not name or now < (sustainState.emptyGrounds[name] or 0) then
			name, anchor = pickCursedGround(myHrp.Position, now)
			sustainState.groundName, sustainState.groundAnchor, sustainState.groundSince = name, anchor, nil
		end
		if not name then return false, "No high-heat cursed ground" end

		local flat = Vector3.new(anchor.X - myHrp.Position.X, 0, anchor.Z - myHrp.Position.Z).Magnitude
		if flat > 60 then
			dismountUnderneathIfNeeded(myChar, myHrp)
			Movement.setFarmDriving(true)
			Movement.stepTowardPoint(myChar, myHrp, anchor + Vector3.new(0, 3.0, 0), S.move.tweenSpeed, dt, 24)
			Automation.status = ("Going to %s (%dm)"):format(name, math.floor(flat + 0.5))
			return true
		end
		MissionNav.stopAndLand(myChar, myHrp, true)
		sustainState.groundSince = sustainState.groundSince or now
		if now - sustainState.groundSince < GROUND_WAIT_SEC then
			Automation.status = "Looking for curses at " .. name
			return true
		end
		sustainState.emptyGrounds[name] = now + 90.0
		sustainState.groundName = nil
		return true
	end

	-- All 16 story quest step kinds and grade trials (Story/Quests.luau). Clan work and new offers live in 09b
	local function stepStoryQuest(myChar, myHrp, myHum, dt, now, questId)
		if now < activePromptHoldTo then
			local hpPr = missionState.activeHoldPrompt
			if Automation.shouldYieldToDefense(now) or (hpPr and (not hpPr.Parent or not hpPr.Enabled)) then
				releaseActivePromptHold()
			else
				Movement.setFarmDriving(false)
				Automation.activeTask = "Side Quests"
				Automation.status = "Gathering / interacting..."
				return true
			end
		end

		-- 2. Active Story Quests & Grade Trials (ALL 16 step kinds: bring/gather, search, residue, talk, report, veil, lower, take, go, stay, curse, lurk, hold, boss, hunt, raid)
		-- Never the arrow's own mode setting, which can point at quest givers instead
		local pin = Movement.resolvePrimaryQuestPin(myHrp.Position, "Active Quest & Mission", questId)
		if not pin or typeof(pin.pos) ~= "Vector3" then
			return false, "No active quest pin"
		end

		local qKind = tostring(pin.kind or "onward")
		local qData = type(pin.qData) == "table" and pin.qData or nil
		local carrying = (myChar:GetAttribute("CarryBox") ~= nil) or (myChar:GetAttribute("StoryCarry") ~= nil)

		-- World bosses wander into quest areas; only fight one when the step asks for it
		local bossFilter = (qKind ~= "boss") and "none" or false

		-- 2A. Raid Quest Step
		if qKind == "raid" then
			return stepWaveRaids(myChar, myHrp, myHum, dt, now)
		end

		-- 2A2. Exorcise curses anywhere: the step has no place of its own
		if qKind == "hunt" then
			return stepCursedGrounds(myChar, myHrp, dt, now)
		end

		-- 2B. Gather / Bring Materials (Mushrooms, Herbs, Bamboo, Stone, Ice, Wood)
		if qKind == "gather" or qKind == "gather_stream" then
			local gPr = (pin.gatherPrompt and pin.gatherPrompt.Parent and pin.gatherPrompt.Enabled) and pin.gatherPrompt or nil
			local gPos = (gPr and Movement.getModelPos(gPr.Parent)) or pin.pos
			local distG = (gPos - myHrp.Position).Magnitude

			-- Self-defend only if an enemy is right on top of us
			local nearFoe, nfHrp, nfHp, nfMax = scanNearestEnemy(myChar, myHrp.Position, 22, bossFilter, now)
			if nearFoe and nfHrp then
				return engageEnemy(myChar, myHrp, nearFoe, nfHrp, nfHp, nfMax, dt, now)
			end

			local reachG = gPr and math.min((tonumber(gPr.MaxActivationDistance) or 10) - 2.0, 4.5) or 18.0
			if distG > math.max(reachG, 3.5) then
				dismountUnderneathIfNeeded(myChar, myHrp)
				Movement.setFarmDriving(true)
				Movement.stepTowardPoint(myChar, myHrp, gPos + Vector3.new(0, 2.2, 0), S.move.tweenSpeed, dt, distG > 40 and 20 or 0)
				Automation.status = ("%s (%dm)"):format(tostring(pin.sub or pin.title or "Gathering"), math.floor(distG + 0.5))
				return true
			end

			dismountUnderneathIfNeeded(myChar, myHrp)
			Movement.setFarmDriving(false)
			if gPr then
				triggerPromptSafe(gPr, now)
				Automation.status = "Gathering: " .. tostring(gPr.ActionText or pin.sub or "material")
				return true
			end
			Automation.status = "Scanning " .. tostring((qData and qData.w) or "woods") .. " for materials..."
			return true
		end

		-- 2C. Veil Raise / Lower Quest Steps (Story/Quests.luau:295-331)
		if qKind == "veil" or qKind == "lower" then
			local dV = (pin.pos - myHrp.Position).Magnitude
			if qKind == "veil" and dV > 12.0 then
				dismountUnderneathIfNeeded(myChar, myHrp)
				Movement.setFarmDriving(true)
				Movement.stepTowardPoint(myChar, myHrp, pin.pos + Vector3.new(0, 2.5, 0), S.move.tweenSpeed, dt, 20)
				Automation.status = ("Going to raise Veil (%dm)"):format(math.floor(dV + 0.5))
				return true
			end
			dismountUnderneathIfNeeded(myChar, myHrp)
			Movement.setFarmDriving(false)
			local curCe = tonumber(myChar:GetAttribute("CursedEnergy") or LocalPlayer:GetAttribute("CursedEnergy")) or 100
			if qKind == "veil" and LocalPlayer:GetAttribute("Energy") ~= "none" and curCe < 42 then
				chargingCeNow = true
				GameAdapter.setHoldAction("Charge", true)
				Automation.status = ("Charging CE for Veil (%d/42)..."):format(math.floor(curCe))
				return true
			end
			stopChargingCe()
			if (now - (sustainState.lastVeilCastAt or 0)) >= 2.2 then
				sustainState.lastVeilCastAt = now
				GameAdapter.fireHotbarMove("Veil")
			end
			Automation.status = (qKind == "veil") and "Casting Veil..." or "Lowering Veil..."
			return true
		end

		-- 2D. Residue / Footprint Trail Step -> Keep CursedSense (J) active while following trail!
		if qKind == "trail" or qKind == "residue" then
			if LocalPlayer:GetAttribute("CursedSensing") ~= true and (now - lastSenseAt) >= 2.5 then
				lastSenseAt = now
				GameAdapter.tapAction("CursedSense")
			end
			-- Standing at the last mark finishes the step, seen live on v1328
			local last = S.move.travelMode == "Teleport" and qData and type(qData.tr) == "table" and qData.tr[#qData.tr]
			if last then pin.pos = Vector3.new(last[1], last[2], last[3]) end
		end

		-- 2E. Combat Quest Steps (`curse`, `lurk`, `hold`, `boss`, `hunt`)
		local isCombatStep = (qKind == "curse" or qKind == "lurk" or qKind == "hold" or qKind == "boss" or qKind == "hunt")
		local d = (pin.pos - myHrp.Position).Magnitude
		if not carrying then
			if isCombatStep then
				local scanR = (qKind == "hunt") and 160 or 95
				local foe, fHrp, fHp, fMax = scanNearestEnemy(myChar, (d <= 85) and pin.pos or myHrp.Position, (d <= 85) and scanR or 35, bossFilter, now)
				if foe and fHrp then
					return engageEnemy(myChar, myHrp, foe, fHrp, fHp, fMax, dt, now)
				end
			elseif d <= 45 or S.move.travelMode ~= "Teleport" then -- further away, leaving is quicker than fighting
				local closeR = (qKind == "go" or qKind == "stay") and 42 or 20
				local foe, fHrp, fHp, fMax = scanNearestEnemy(myChar, myHrp.Position, closeR, bossFilter, now)
				if foe and fHrp then
					return engageEnemy(myChar, myHrp, foe, fHrp, fHp, fMax, dt, now)
				end
			end
		end

		local arriveDist = (qKind == "talk" or qKind == "report" or qKind == "lead" or qKind == "search" or qKind == "take" or qKind == "item") and 5.2 or 8.0
		if d > arriveDist then
			dismountUnderneathIfNeeded(myChar, myHrp)
			Movement.setFarmDriving(true)
			Movement.stepTowardPoint(myChar, myHrp, pin.pos + Vector3.new(0, 2.4, 0), S.move.tweenSpeed, dt, d > 42 and 22 or 0)
			Automation.status = ("Quest: %s (%dm)"):format(tostring(pin.title or "Objective"), math.floor(d + 0.5))
			return true
		end

		dismountUnderneathIfNeeded(myChar, myHrp)
		Movement.setFarmDriving(false)
		Movement.armSoftLanding(0.5)

		if (qKind == "talk" or qKind == "report" or qKind == "lead") and pin.personId then
			Automation.status = "Talking to " .. tostring(pin.title or "quest target")
			ClientCtx.SideQuests.talk(pin.personId)
			return true
		end

		-- 2F. Clues and quest items are both taken with "search"; an item lying around carries its id itself
		local searchId = qKind == "search" and qData and type(qData.pr) == "table" and qData.pr.sid or nil
		local items = Workspace:FindFirstChild("StoryCarry")
		for _, item in ipairs(items and items:GetChildren() or {}) do
			local itemPos = item:GetAttribute("StoryOwner") == LocalPlayer.UserId and Movement.getModelPos(item)
			if itemPos and (itemPos - pin.pos).Magnitude <= 16 then
				searchId = item:GetAttribute("StorySid") or searchId
			end
		end
		if type(searchId) == "string" then
			local stAct = getRemote("StoryAct", "RemoteFunction")
			if stAct and (now - lastPromptAt) >= 1.2 then
				lastPromptAt = now
				task.spawn(function()
					pcall(stAct.InvokeServer, stAct, "search", searchId)
				end)
				Automation.status = "Searching: " .. tostring(pin.title or "quest clue")
				return true
			end
		end

		-- 2G. Trigger StorySearch / StoryTalk / StoryQuestTalk / StoryCarry prompts
		for _, container in ipairs(present(Workspace:FindFirstChild("StoryCarry"), Workspace:FindFirstChild("StoryPeople"), Workspace:FindFirstChild("StoryClient"), Workspace:FindFirstChild("World"))) do
			if container then
				for _, desc in ipairs(container:GetDescendants()) do
					if desc:IsA("ProximityPrompt") and desc.Enabled
						and not desc:GetAttribute("ShopPrompt")
						and not desc:GetAttribute("ShrinePrompt")
					then
						local p = Movement.getModelPos(desc.Parent)
						if p and (p - pin.pos).Magnitude <= 16 then
							triggerPromptSafe(desc, now)
							Automation.status = "Interacting: " .. tostring(pin.title or "quest target")
							return true
						end
					end
				end
			end
		end

		if isCombatStep or qKind == "go" or qKind == "stay" then
			Automation.status = (qKind == "hold" or qKind == "stay")
				and ("Holding area: " .. tostring(pin.title or "Quest"))
				or ("Waiting for quest enemies: " .. tostring(pin.title or "Quest"))
			return true
		end
		return false, "Quest objective waiting"
	end

	-- What 09b needs from this file
	Automation.kit = {
		remote    = getRemote,
		running   = function() return isFarmRunning() and not ClientCtx.StaffPaused end,
		dismount  = dismountUnderneathIfNeeded,
		engage    = engageEnemy,
		scan      = scanNearestEnemy,
		prompt    = triggerPromptSafe,
		stepStory = stepStoryQuest,
		setStatus = function(text) Automation.status = text end,
		setTask   = function(name) Automation.activeTask = name end,
		setSpare  = function(on) sustainState.spareDowned = on end,
		sense     = function(now)
			if LocalPlayer:GetAttribute("CursedSensing") ~= true and (now - lastSenseAt) >= 3.0 then
				lastSenseAt = now
				GameAdapter.tapAction("CursedSense")
			end
		end,
		holding   = function(now)
			if now >= activePromptHoldTo then return false end
			local prompt = missionState.activeHoldPrompt
			if Automation.shouldYieldToDefense(now) or (prompt and (not prompt.Parent or not prompt.Enabled)) then
				releaseActivePromptHold()
				return false
			end
			return true
		end,
	}

	-- ========================================================================
	-- MAIN AUTOMATION HEARTBEAT COORDINATOR (ORDERED COOLDOWN PRIORITY QUEUE)
	-- ========================================================================
	regConn(RunService.Heartbeat:Connect(function(dt)
		if not isAliveEpoch() then return end
		ClientCtx.elevateThread() -- EC-001

		local now = os.clock()
		local myChar, myHrp, myHum = GameAdapter.getLocalCharacter()

		-- Keep Raid sub-tab status fresh & run independent Auto Skip Wave during Raid rest phases
		Automation.raidSummary = RaidHelper.formatSummary()
		if not ClientCtx.StaffPaused and ClientCtx.PlaceRole ~= "menu" then
			RaidHelper.stepAutoSkip(now)
		end

		-- Auto Simple Domain runs whenever Auto Parry or any Auto Farm is active
		local farmOn = isFarmRunning()
		if myChar and myHrp and (S.parry.enabled or farmOn) and not ClientCtx.StaffPaused then
			checkAutoSimpleDomain(myChar, myHrp.Position, now)
		end

		if Automation.unlockingShrine then
			return
		end

		if ClientCtx.StaffPaused then -- EC-093
			haltAllAutomation("Paused (Moderator in server)")
			InstaKill.status = "Paused (Moderator in server)"
			return
		end
		if ClientCtx.PlaceRole == "menu" then -- EC-007
			haltAllAutomation("Waiting to enter game...")
			InstaKill.status = "Waiting to enter game..."
			return
		end
		if ClientCtx.PlaceRole == "ranked" then -- EC-008
			haltAllAutomation("Disabled in Ranked PvP")
			InstaKill.status = "Disabled in Ranked PvP"
			return
		end

		-- Standalone + Auto Farm Insta Kill runs every Heartbeat in PvE gameplay
		if S.farm.instaKill or next(ikPending) ~= nil then
			stepInstaKill(myChar, myHrp, now)
		end

		setShortCutscenes(farmOn and S.farm.autoBoss == true)
		local stalled = stepStallGuard(now, farmOn and S.farm.autoBoss == true)
		if stalled then
			Movement.setFarmDriving(false)
			stopChargingCe()
			Automation.status = stalled
			return
		end
		local gone, goneStatus = stepFastRespawn(now)
		if gone and farmOn then
			Movement.setFarmDriving(false)
			stopChargingCe()
			underneathActive = false
			Automation.status = goneStatus
			return
		end

		if not farmOn and not S.farm.autoStats then
			if Movement.farmDriving or chargingCeNow or shrineKneelOwned or underneathActive then
				haltAllAutomation("Idle")
			end
			Automation.activeTask = "None"
			Automation.queueNote = "Auto Farm off"
			return
		end
		if not myChar or not myHrp or not myHum then -- EC-009, QoL #5
			Movement.setFarmDriving(false)
			stopChargingCe()
			underneathActive = false
			Automation.status = "Waiting for character respawn..."
			return
		end

		-- Respect manual typing, dialogue, cutscenes, MissionCover car rides & manual Fly/Fast Travel
		-- Aina talks whenever there's news at a shrine. Points can be spent meanwhile, and standing up ends her scene
		local ainaTalking = LocalPlayer:GetAttribute("Kneeling") ~= nil and LocalPlayer:GetAttribute("StoryScene") == "aina"
		if UserInputService:GetFocusedTextBox() ~= nil
			or (LocalPlayer:GetAttribute("StoryScene") ~= nil and not ainaTalking)
			or LocalPlayer:GetAttribute("InCutscene") == true
			or (myChar:GetAttribute("HeldAt") ~= nil and LocalPlayer:GetAttribute("Kneeling") == nil) -- a shrine holds us too
			or Movement.isManualOverrideActive()
		then
			Movement.setFarmDriving(false)
			stopChargingCe()
			return
		end

		if LocalPlayer:GetAttribute("InDialogue") == true and not ainaTalking then
			Movement.setFarmDriving(false)
			stopChargingCe()
			if farmOn and not ClientCtx.SideQuests.holdDialogue then
				if isInActiveMission() then
					Automation.status = "Answering mission witness..."
					if (now - missionState.lastTalkAdvance) >= 1.8 and (not missionState.pendingTalk or (now - missionState.pendingTalk.at) >= 1.8) then
						missionState.lastTalkAdvance = now
						tapKeyCodeSafe(Enum.KeyCode.E)
					end
				else
					-- Quests talk without this window, so whatever opened only needs closing.
					-- Q closes it, except on a menu where something has to be asked first
					Automation.status = "Closing dialogue..."
					if (now - (sustainState.lastStoryDiagAt or 0)) >= 0.45 then
						sustainState.lastStoryDiagAt = now
						sustainState.dialogTaps = (sustainState.dialogTaps or 0) + 1
						tapKeyCodeSafe((sustainState.dialogTaps % 3 == 0) and Enum.KeyCode.One or Enum.KeyCode.Q)
					end
				end
			end
			return
		end

		reconcileMissionTransitState(now)

		if LocalPlayer:GetAttribute("MissionCover") == true then
			releaseActivePromptHold()
			dismountUnderneathIfNeeded(myChar, myHrp)
			Movement.setFarmDriving(false)
			stopChargingCe()
			Automation.status = missionState.returning and "Returning from mission..." or "Traveling to mission..."
			Automation.jobSummary = "In transit (MissionCover active)"
			return
		end

		-- If attacked while kneeling at a Shrine, stand up immediately so Auto Parry can defend (EC-079).
		-- Also auto-exit Shrine if stuck kneeling after a "Kneel at a shrine" quest or stalled AutoStats session!
		if LocalPlayer:GetAttribute("Kneeling") ~= nil then
			if sustainState.kneelSeenAt == 0 then
				sustainState.kneelSeenAt = now
			end
			if Movement.isLocalInCombat(myChar) then
				leaveShrineIfOwned()
				local shRem = getRemote("Shrine", "RemoteEvent")
				if shRem then pcall(function() shRem:FireServer("leave") end) end
				sustainState.kneelSeenAt = 0
			elseif not shrineBusy then
				local maxWait = S.farm.autoStats and 7.5 or 1.6
				if (now - sustainState.kneelSeenAt) >= maxWait then
					leaveShrineIfOwned()
					local shRem = getRemote("Shrine", "RemoteEvent")
					if shRem then pcall(function() shRem:FireServer("leave") end) end
					if S.farm.autoStats then shrineBackoffTo = now + 12.0 end
					sustainState.kneelSeenAt = 0
				end
			end
		else
			sustainState.kneelSeenAt = 0
		end

		-- 1. Optional Low-HP Underground Breather (< 35% -> 70% HP) + Auto Bandage (S.farm.lowHpSafe)
		--    Stays ~14 studs underground and ~24 studs offset (~28st total): unreachable by melee/AoE/poison
		--    while remaining WELL INSIDE boss aggro/leash radius so boss HP never resets, and holds still
		--    at the pocket so Bandaging & natural HP regen are never interrupted!
		local hpPct = (myHum.Health / math.max(myHum.MaxHealth, 1)) * 100
		if farmOn and S.farm.lowHpSafe == true and myHum.Health > 0 then
			if hpPct < 35 then
				if not lowHpRetreating then
					lowHpRetreating = true
					local tAnchor = nil
					if engagedTarget and engagedTarget.Parent then
						tAnchor = Movement.getModelPos(engagedTarget)
					end
					sustainState.retreatAnchor = tAnchor or myHrp.Position
				end
			elseif hpPct >= 70 then
				lowHpRetreating = false
				sustainState.retreatAnchor = nil
			end
			if lowHpRetreating then
				stopChargingCe()
				Movement.setFarmDriving(true)
				local anchor = sustainState.retreatAnchor or myHrp.Position
				if engagedTarget and engagedTarget.Parent then
					local liveAnchor = Movement.getModelPos(engagedTarget)
					if liveAnchor and (liveAnchor - anchor).Magnitude > 14 then
						anchor = liveAnchor
						sustainState.retreatAnchor = liveAnchor
					end
				end
				local away = Vector3.new(myHrp.Position.X - anchor.X, 0, myHrp.Position.Z - anchor.Z)
				away = (away.Magnitude > 0.25) and away.Unit or Vector3.new(1, 0, 0)
				local floorMin = (AC_LIMITS.automation.voidFloorY or -180) + 14
				local raidBounds = RaidHelper.isActive() and RaidHelper.getArenaBounds(now) or nil
				local safePos = Vector3.new(
					anchor.X + away.X * 24,
					math.max(anchor.Y - 14, floorMin),
					anchor.Z + away.Z * 24
				)
				if raidBounds then safePos = RaidHelper.clampPos(safePos, now) end
				underneathActive = true
				if (safePos - myHrp.Position).Magnitude > 2.5 then
					Movement.stepTowardPoint(myChar, myHrp, safePos, 54, dt, 0)
				else
					myHrp.CFrame = myHrp.CFrame.Rotation + safePos
				end
				myHrp.AssemblyLinearVelocity = Vector3.zero
				myHrp.AssemblyAngularVelocity = Vector3.zero
				Movement.armSoftLanding(0.5)

				local knocked = (myChar:GetAttribute("KnockedDown") == true)
				if not knocked and (now - lastBandageAt) >= 8.0 then
					lastBandageAt = now
					local bandRem = getRemote("Bandaging", "RemoteEvent")
					if bandRem then pcall(function() bandRem:FireServer("start") end) end
				end
				Automation.status = knocked
					and ("Knocked (%d%%), recovering underground"):format(math.floor(hpPct + 0.5))
					or ("Low HP (%d%%), healing underground"):format(math.floor(hpPct + 0.5))
				return
			end
		else
			lowHpRetreating = false
			sustainState.retreatAnchor = nil
		end

		-- 2. Post-Kill / Nearby Loot, Cursed Orb & Yen Sweep (skipped if carrying mission item/body!)
		local carryingNow = (myChar:GetAttribute("CarryBox") ~= nil)
			or (myChar:GetAttribute("MissionItem") ~= nil)
			or (myChar:GetAttribute("Carrying") ~= nil)
		if farmOn and not carryingNow and getActivePickupCar() == nil then
			local inRaidLoot = RaidHelper.isActive()
			local lootRadius = inRaidLoot and 85 or ((now < postKillLootUntil) and 110 or 26)
			local lPrompt, lPos, lLabel, lDist = findNearestClaimableLoot(myHrp.Position, lootRadius)
			if lPrompt and lPos and (not inRaidLoot or RaidHelper.isPointInArena(lPos, false, now)) then
				stopChargingCe()
				dismountUnderneathIfNeeded(myChar, myHrp)
				local maxReach = math.min((tonumber(lPrompt.MaxActivationDistance) or 10) - 1.5, 7.5) -- EC-046
				if lDist > math.max(maxReach, 3.5) then
					Movement.setFarmDriving(true)
					local targetLootPos = lPos + Vector3.new(0, 2.4, 0)
					if inRaidLoot then targetLootPos = RaidHelper.clampPos(targetLootPos, now) end
					Movement.stepTowardPoint(myChar, myHrp, targetLootPos, S.move.tweenSpeed, dt, 0)
				else
					Movement.setFarmDriving(false)
					if triggerPromptSafe(lPrompt, now) then
						Automation.stats.loots = Automation.stats.loots + 1
					end
				end
				Automation.status = ("Claiming %s (%dm)"):format(tostring(lLabel), math.floor(lDist + 0.5))
				return
			end
		end

		-- 3. Shrine Auto-Stats when out of combat & threshold met (EC-071..EC-080)
		if S.farm.autoStats and not RaidHelper.isActive() and not isInActiveMission() and getActivePickupCar() == nil then
			if runShrineStatSession(myChar, myHrp, dt, now) then
				stopChargingCe()
				return
			end
		end

		-- 3B. Auto-Vouch for School-Route Grade Promotion when GradeExp is 100% full
		--     Uses GuideNext JSON pin first (works even when the marked Kaisen NPC is streamed out!),
		--     falling back to live Workspace.World.Entities scan.
		local phoneVouchBlocked = tostring(missionState.phoneNote or ""):lower():find("vouch", 1, true) ~= nil
		if farmOn and not RaidHelper.isActive() and not isInActiveMission() and getActivePickupCar() == nil
			and (phoneVouchBlocked or not Movement.isLocalInCombat(myChar))
		then
			local gExp = tonumber(LocalPlayer:GetAttribute("GradeExp")) or 0
			local gNext = tonumber(LocalPlayer:GetAttribute("GradeExpNext")) or 0
			if (gNext > 0 and gExp >= gNext) or phoneVouchBlocked then
				if (not vouchState.promoFetching) and ((now - vouchState.promoCheckedAt) >= 25.0 or not vouchState.promoCache) then
					vouchState.promoFetching = true
					vouchState.promoCheckedAt = now
					regTask(task.spawn(function()
						local jRem = getRemote("Job", "RemoteFunction")
						if jRem then
							local okJ, resJ = pcall(function() return jRem:InvokeServer("Info") end)
							if okJ and type(resJ) == "table" then
								vouchState.promoCache = resJ.Promo
							end
						end
						vouchState.promoFetching = false
					end))
				end
				local prm = vouchState.promoCache
				local needVouch = type(prm) == "table" and prm.Route == "school" and prm.Full and (not prm.Ready) and (not prm.Assessing)
					and (tonumber(prm.Have) or 0) < (tonumber(prm.Count) or 1)
				if type(prm) == "table" and not needVouch then missionState.phoneNote = nil end
				if needVouch then
					local bestId, bestPos, bestD, bestLabel = nil, nil, math.huge, "Sorcerer"
					-- Priority 1: GuideNext JSON pin (exact world Vector3 + kaisenId even when streamed out!)
					local rawGuide = LocalPlayer:GetAttribute("GuideNext")
					if type(rawGuide) == "string" and rawGuide ~= "" then
						local okG, decG = pcall(HttpService.JSONDecode, HttpService, rawGuide)
						if okG and type(decG) == "table" then
							for _, entry in ipairs(decG) do
								if type(entry) == "table" then
									local txt = (tostring(entry.Text or "") .. " " .. tostring(entry.Sub or "") .. " " .. tostring(entry.Id or "")):lower()
									local pm = tostring(entry.PinModel or "")
									if txt:find("vouch", 1, true) and type(entry.Pin) == "table" and #entry.Pin == 3 then
										local kId = (pm:sub(1, 7) == "kaisen:") and pm:sub(8) or nil
										local triedExp = kId and vouchState.vouchTried[kId]
										if not triedExp or now >= triedExp then
											local p = Vector3.new(tonumber(entry.Pin[1]) or 0, tonumber(entry.Pin[2]) or 0, tonumber(entry.Pin[3]) or 0)
											bestId = kId
											bestPos = p
											bestD = (p - myHrp.Position).Magnitude
											bestLabel = tostring(entry.PinName or entry.Text or "Grade Vouch NPC")
											break
										end
									end
								end
							end
						end
					end

					-- Priority 2: Streamed-in Kaisen NPC in Workspace.World.Entities
					local gradeNumMap = { ["Grade 4"] = 1, ["Grade 3"] = 2, ["Grade 2"] = 3, ["Semi-Grade 1"] = 4, ["Grade 1"] = 5, ["Special Grade"] = 6 }
					local minG = gradeNumMap[tostring(type(prm) == "table" and prm.Min or "")] or 4
					local world = Workspace:FindFirstChild("World")
					local ents = world and world:FindFirstChild("Entities")
					if ents then
						for _, m in ipairs(ents:GetChildren()) do
							if m:IsA("Model") and m:GetAttribute("Kaisen") ~= nil then
								local kId = tostring(m:GetAttribute("Kaisen"))
								local g = tonumber(m:GetAttribute("KaisenGrade")) or 0
								local st = tostring(m:GetAttribute("KaisenState") or "")
								local triedExp = vouchState.vouchTried[kId]
								if (bestId and kId == bestId) or (not bestPos and g >= minG and st ~= "dead" and st ~= "fight" and (not triedExp or now >= triedExp)) then
									local p = Movement.getModelPos(m)
									if p then
										local d = (p - myHrp.Position).Magnitude
										if (bestId and kId == bestId) or d < bestD then
											bestId, bestPos, bestD = kId, p, d
											bestLabel = tostring(m:GetAttribute("KaisenName") or bestLabel)
										end
									end
								end
							end
						end
					end

					if bestPos then
						dismountUnderneathIfNeeded(myChar, myHrp)
						if bestD > 9.5 then
							vouchState.arrivedAt = nil
							Movement.setFarmDriving(true)
							Movement.stepTowardPoint(myChar, myHrp, bestPos + Vector3.new(0, 2.0, 0), S.move.tweenSpeed, dt, 16)
							Automation.status = ("Seeking Grade vouch: %s (%dm)"):format(bestLabel, math.floor(bestD + 0.5))
							return
						elseif bestId then
							Movement.setFarmDriving(false)
							Automation.status = "Requesting Grade vouch..."
							vouchState.arrivedAt = vouchState.arrivedAt or now
							if now - vouchState.arrivedAt >= 0.6 then -- the server needs to see us standing there
								ClientCtx.SideQuests.askKaisen(bestId, function(choices, picked)
									for _, choice in ipairs(choices) do
										if choice.Option == "vouch" and not picked.vouch then return "vouch" end
									end
								end, function(picked)
									vouchState.arrivedAt = nil
									vouchState.vouchTried[bestId] = os.clock() + (picked.vouch and 300 or 60)
									if picked.vouch then
										vouchState.promoCheckedAt = 0
										vouchState.promoCache = nil
										missionState.phoneNote = nil
									end
								end)
							end
							return
						end
					end
				end
			else
				vouchState.promoCache = nil
			end
		end

		if not farmOn then
			dismountUnderneathIfNeeded(myChar, myHrp)
			Movement.setFarmDriving(false)
			stopChargingCe()
			Automation.status = "Idle"
			Automation.activeTask = "None"
			Automation.queueNote = "Auto Farm off"
			return
		end

		-- 4. Out-of-combat Sustain: Auto Charge CE (with anti-stall timeout) & Auto Eat
		-- Only skills spend it; quests that need a veil charge on their own
		local usesCe = false
		for _, on in pairs(S.farm.skills) do usesCe = usesCe or on == true end
		if usesCe and LocalPlayer:GetAttribute("Energy") ~= "none" and getActivePickupCar() == nil then
			local curCe = tonumber(myChar:GetAttribute("CursedEnergy") or LocalPlayer:GetAttribute("CursedEnergy")) or 100
			local maxCe = math.max(tonumber(myChar:GetAttribute("MaxCursedEnergy") or LocalPlayer:GetAttribute("MaxCursedEnergy")) or 100, 1)
			local ceRatio = curCe / maxCe
			local yieldNow = Automation.shouldYieldToDefense(now)
			if yieldNow or ceRatio >= 0.78 then
				stopChargingCe()
				sustainState.chargeStartedAt = 0
			elseif (chargingCeNow or ceRatio < 0.22) and not Movement.isLocalInCombat(myChar) and now >= (sustainState.chargeBackoffTo or 0) then
				if not chargingCeNow or (sustainState.chargeStartedAt or 0) == 0 then
					sustainState.chargeStartedAt = now
					sustainState.chargeStartCe = curCe
				end
				local elapsed = now - sustainState.chargeStartedAt
				if (elapsed >= 3.5 and curCe <= (sustainState.chargeStartCe or 0) + 2) or elapsed >= 7.0 then
					stopChargingCe()
					sustainState.chargeStartedAt = 0
					sustainState.chargeBackoffTo = now + 22.0
				else
					chargingCeNow = true
					dismountUnderneathIfNeeded(myChar, myHrp)
					Movement.setFarmDriving(false)
					GameAdapter.setHoldAction("Charge", true)
					Automation.status = ("Charging Cursed Energy (%d%%)..."):format(math.floor(ceRatio * 100))
					return
				end
			else
				if chargingCeNow then
					stopChargingCe()
					sustainState.chargeStartedAt = 0
				end
			end
		end

		if ClientCtx.SideQuests.stepFood(myChar, myHrp, dt, now, not RaidHelper.isActive() and not isInActiveMission() and getActivePickupCar() == nil) then
			return
		end
		if not RaidHelper.isActive() and not isInActiveMission() and ClientCtx.RerollFarm.errand(myChar, myHrp, dt, now) then
			return
		end

		-- 5. Sticky Instance Commitment (never abandon an active Raid, Pickup Car, or Phone Mission!)
		if RaidHelper.isActive() then
			Automation.activeTask = "Raids"
			Automation.queueNote = "Sticky: Finishing active Raid"
			stepWaveRaids(myChar, myHrp, myHum, dt, now)
			return
		end
		if getActivePickupCar() ~= nil or isInActiveMission() then
			Automation.activeTask = "Phone Jobs"
			Automation.queueNote = "Sticky: Finishing active Phone Job"
			stepPhoneJobs(myChar, myHrp, dt, now, true)
			return
		end

		-- 6A. Dedicated Standalone Mode (when Priority Queue toggle is OFF, run dedicated tab toggles directly!)
		if not S.farm.enabled then
			local skippedDirect = {}
			if S.farm.autoBoss then
				local ranB, rsn, allDown = stepBossFarm(myChar, myHrp, dt, now)
				if ranB then
					Automation.queueNote = "Direct: Boss Farm"
					return
				elseif allDown and S.farm.bossHop then
					Automation.activeTask = "Boss Farm"
					Automation.status = stepBossHop(now)
					Automation.queueNote = "Direct: Boss Farm"
					return
				elseif rsn then
					skippedDirect[#skippedDirect + 1] = rsn
				end
			end
			if S.farm.autoRaid then
				Automation.activeTask = "Raids"
				if stepWaveRaids(myChar, myHrp, myHum, dt, now) then
					Automation.queueNote = "Direct: Auto Raid"
					return
				end
			end
			if S.farm.autoPhoneJobs then
				-- Stay clocked in and do side quests until the phone rings
				if stepPhoneJobs(myChar, myHrp, dt, now, not S.farm.autoClanQuests) then
					Automation.queueNote = "Direct: Phone Jobs"
					return
				end
			end
			if S.farm.autoClanQuests then
				local ranQ, rsn = ClientCtx.SideQuests.step(myChar, myHrp, myHum, dt, now)
				if ranQ then
					Automation.queueNote = "Direct: Side Quests"
					return
				elseif rsn then
					skippedDirect[#skippedDirect + 1] = rsn
				end
			end

			local aggroFoe, aHrp, aHp, aMax = scanNearestEnemy(myChar, myHrp.Position, 85, "none", now)
			if aggroFoe and aHrp then
				Automation.activeTask = "Self-Defense"
				Automation.queueNote = (#skippedDirect > 0) and (skippedDirect[1] .. " -> Clearing nearby foe") or "Direct: Clearing nearby foe"
				engageEnemy(myChar, myHrp, aggroFoe, aHrp, aHp, aMax, dt, now)
				return
			end
			dismountUnderneathIfNeeded(myChar, myHrp)
			Movement.setFarmDriving(false)
			Automation.activeTask = "Idle"
			Automation.queueNote = (#skippedDirect > 0) and ("Direct: " .. table.concat(skippedDirect, " · ")) or "Direct farm waiting..."
			Automation.status = (#skippedDirect > 0) and ("Waiting (" .. skippedDirect[1] .. ")...") or "Waiting for next target..."
			return
		end

		-- 6B. Ordered Cooldown-Aware Priority Queue (Priority 1 -> Priority 5)
		local prioList = type(S.farm.priority) == "table" and S.farm.priority or { "Boss Farm", "Phone Jobs", "Raids" }
		local skippedNotes = {}
		local phoneFallbackIndex = nil

		for idx = 1, 5 do
			local taskName = tostring(prioList[idx] or "None")
			if taskName ~= "None" and taskName ~= "" then
				local ran, skipReason = false, nil
				if taskName == "Boss Farm" then
					ran, skipReason = stepBossFarm(myChar, myHrp, dt, now)
				elseif taskName == "Phone Jobs" then
					-- Pass allowWaitingFallback=false on first pass so lower-priority instant tasks can run while waiting for a call!
					ran, skipReason = stepPhoneJobs(myChar, myHrp, dt, now, false)
					if not ran then
						phoneFallbackIndex = phoneFallbackIndex or idx
					end
				elseif taskName == "Raids" then
					Automation.activeTask = "Raids"
					ran = stepWaveRaids(myChar, myHrp, myHum, dt, now)
					if not ran then skipReason = "Raid not ready" end
				elseif taskName == "Wanted Bounties" then
					ran, skipReason = ClientCtx.SideQuests.stepBounty(myChar, myHrp, myHum, dt, now)
				elseif taskName == "Side Quests" or taskName == "Clan & Quests" then -- the old name lives on in saved configs
					ran, skipReason = ClientCtx.SideQuests.step(myChar, myHrp, myHum, dt, now)
				elseif taskName == "Cursed Grounds" then
					Automation.activeTask = "Cursed Grounds"
					ran, skipReason = stepCursedGrounds(myChar, myHrp, dt, now)
				elseif taskName == "Nearby Enemies" then
					local foe, fHrp, fHp, fMax = scanNearestEnemy(myChar, myHrp.Position, 750, "none", now)
					if foe and fHrp then
						Automation.activeTask = "Nearby Enemies"
						ran = engageEnemy(myChar, myHrp, foe, fHrp, fHp, fMax, dt, now)
					else
						skipReason = "No enemies nearby"
					end
				end

				if ran then
					if #skippedNotes > 0 then
						Automation.queueNote = ("%s -> P%d: %s"):format(skippedNotes[1], idx, taskName)
					else
						Automation.queueNote = ("P%d: %s"):format(idx, taskName)
					end
					return
				elseif skipReason then
					skippedNotes[#skippedNotes + 1] = skipReason
				end
			end
		end

		-- If Phone Jobs is in the queue and clocked in, run its waiting-for-call loop cleanly
		if phoneFallbackIndex ~= nil then
			if stepPhoneJobs(myChar, myHrp, dt, now, true) then
				Automation.queueNote = (#skippedNotes > 0)
					and ("%s -> P%d: Phone Jobs (Waiting)"):format(skippedNotes[1], phoneFallbackIndex)
					or ("P%d: Phone Jobs (Waiting)"):format(phoneFallbackIndex)
				return
			end
		end

		-- Self-defense fallback: clear any aggroed enemy nearby while all queued tasks are on cooldown
		local aggroFoe, aHrp, aHp, aMax = scanNearestEnemy(myChar, myHrp.Position, 85, "none", now)
		if aggroFoe and aHrp then
			Automation.activeTask = "Self-Defense"
			Automation.queueNote = (#skippedNotes > 0) and (skippedNotes[1] .. " -> Clearing nearby foe") or "Clearing nearby foe"
			engageEnemy(myChar, myHrp, aggroFoe, aHrp, aHp, aMax, dt, now)
			return
		end

		dismountUnderneathIfNeeded(myChar, myHrp)
		Movement.setFarmDriving(false)
		Automation.activeTask = "Idle"
		Automation.queueNote = (#skippedNotes > 0) and table.concat(skippedNotes, " · ") or "Queue idle"
		Automation.status = (#skippedNotes > 0) and ("Waiting (" .. skippedNotes[1] .. ")...") or "Scanning for next activity target..."
	end))
end)() end
