-- ============================================================================
-- FLUFFY (CALAMITY) — 09 UNIFIED PROGRESSION & AUTOMATION ENGINE
-- Defense-first state machine: yields 100% priority to Auto Parry & Auto QTE,
-- reuses zero-BodyMover speed-capped flight (<= 92 st/s), and enforces all
-- verified server preconditions (Shrine Kneeling, RaidZone, SafeZone, Networker).
-- ============================================================================
local Automation = {
	status          = "Idle",
	activeTask      = "None",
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

	local ShrineMod        = nil
	local RaidsMod         = nil
	local BountyMod        = nil
	local MissionMarkers   = nil
	local MissionPickupMod = nil

	pcall(function()
		local titan = ReplicatedStorage:FindFirstChild("Titan")
		if titan then
			if titan:FindFirstChild("Shrine") then ShrineMod = require(titan.Shrine) end
			if titan:FindFirstChild("Raids") then RaidsMod = require(titan.Raids) end
			if titan:FindFirstChild("Bounty") then BountyMod = require(titan.Bounty) end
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

	local function resetInstaKillState()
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
	local lastEatAt         = 0
	local lastSimpleDomAt   = 0

	local postKillLootUntil = 0
	local lowHpRetreating   = false
	local chargingCeNow     = false

	-- Phone / Raid / Bounty / Shrine state
	local lastPhoneClockAt  = 0
	local lastPhoneAnswerAt = 0
	local phoneRingPending  = false
	local lastMissionDoneAt = 0
	local lastRaidStartAt   = 0
	local lastRaidSkipAt    = 0
	local lastBountyPollAt  = 0
	local shrineKneelOwned  = false
	local shrineBusy        = false
	local shrineBackoffTo   = 0
	local cappedAtStatCap   = -1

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
			local shRem = getRemote("Shrine", "RemoteEvent")
			if shRem then
				pcall(function() shRem:FireServer("leave") end)
			end
		end
	end

	local function haltAllAutomation(statusMsg)
		stopChargingCe()
		leaveShrineIfOwned()
		resetInstaKillState()
		Movement.setFarmDriving(false)
		lowHpRetreating = false
		engagedTarget = nil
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

		-- Auto-confirm BossRoom invites & cutscenes (EC-087, EC-088)
		local bossRoomRem = getRemote("BossRoom", "RemoteEvent")
		if bossRoomRem then
			regConn(bossRoomRem.OnClientEvent:Connect(function(opts)
				if not isAliveEpoch() or ClientCtx.StaffPaused or type(opts) ~= "table" then return end
				if not S.farm.enabled then return end
				if opts.K == "Ask" and opts.Id ~= nil then
					task.delay(0.45, function()
						if isAliveEpoch() and S.farm.enabled and not ClientCtx.StaffPaused then
							pcall(function()
								bossRoomRem:FireServer({ K = "Answer", Id = opts.Id, Yes = true })
							end)
						end
					end)
				elseif opts.K == "Cutscene" and opts.Id ~= nil then
					task.delay(0.8, function()
						if isAliveEpoch() and S.farm.enabled and not ClientCtx.StaffPaused then
							pcall(function()
								bossRoomRem:FireServer({ K = "Done", Id = opts.Id })
							end)
						end
					end)
				end
			end))
		end

		-- Auto-ready Challenge Boss arena after floor raycast settles (EC-089)
		local challengeRem = getRemote("Challenge", "RemoteEvent")
		if challengeRem then
			regConn(challengeRem.OnClientEvent:Connect(function(opts)
				if not isAliveEpoch() or ClientCtx.StaffPaused or type(opts) ~= "table" then return end
				if not S.farm.enabled then return end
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
						if isAliveEpoch() and S.farm.enabled and not ClientCtx.StaffPaused then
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
				if not isAliveEpoch() or ClientCtx.StaffPaused or not S.farm.enabled then return end
				if type(token) == "string" and type(cards) == "table" and #cards > 0 then
					local first = cards[1]
					local pickId = type(first) == "table" and (first.id or first.Id) or first
					if pickId then
						task.delay(0.35, function()
							if isAliveEpoch() and S.farm.enabled and not ClientCtx.StaffPaused then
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

		-- Phone incoming call listener (EC-052, EC-053)
		local missionEv = getRemote("MissionEvent", "RemoteEvent")
		local missionAct = getRemote("MissionAction", "RemoteEvent")
		local function handlePhoneCall()
			if phoneRingPending or not S.farm.enabled or ClientCtx.StaffPaused then return end
			if not (S.farm.activities and S.farm.activities["Phone & Career Jobs"]) then return end
			local now = os.clock()
			if now - lastPhoneAnswerAt < 2.0 then return end
			phoneRingPending = true
			lastPhoneAnswerAt = now
			regTask(task.spawn(function()
				local lim = AC_LIMITS.automation
				local delaySec = lim.phoneAnswerMinSec + rng:NextNumber() * (lim.phoneAnswerMaxSec - lim.phoneAnswerMinSec)
				task.wait(delaySec)
				phoneRingPending = false
				if not isAliveEpoch() or not S.farm.enabled or ClientCtx.StaffPaused then return end
				if missionAct then
					pcall(function() missionAct:FireServer("answer") end)
					task.wait(0.35)
					if isAliveEpoch() and S.farm.enabled then
						pcall(function() missionAct:FireServer("go") end)
					end
					task.wait(0.65)
					if isAliveEpoch() and S.farm.enabled and LocalPlayer:GetAttribute("MissionCover") == true then
						pcall(function() missionAct:FireServer("black") end)
						task.wait(0.45)
						pcall(function() missionAct:FireServer("ready") end)
					end
				end
			end))
		end

		regConn(LocalPlayer:GetAttributeChangedSignal("MissionCall"):Connect(function()
			if isAliveEpoch() and LocalPlayer:GetAttribute("MissionCall") ~= nil then
				handlePhoneCall()
			end
		end))
		if missionEv then
			regConn(missionEv.OnClientEvent:Connect(function(evKind, data)
				if not isAliveEpoch() or not S.farm.enabled or ClientCtx.StaffPaused then return end
				local k = tostring(evKind or (type(data) == "table" and data.K) or ""):lower()
				if k:find("call", 1, true) or k:find("ring", 1, true) or LocalPlayer:GetAttribute("MissionCall") ~= nil then
					handlePhoneCall()
				elseif (k:find("travel", 1, true) or k:find("drive", 1, true) or k:find("cover", 1, true)) and missionAct then
					task.delay(0.45, function()
						if isAliveEpoch() and S.farm.enabled then
							pcall(function() missionAct:FireServer("black") end)
							task.wait(0.4)
							pcall(function() missionAct:FireServer("ready") end)
						end
					end)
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
		local pingExtra = (ClientCtx.getPingMs() * 0.00055)
		local yieldWindow = lim.parryYieldEtaSec + pingExtra
		for _, th in pairs(ParryEngine.threats or {}) do
			if type(th) == "table" and not th.defended and type(th.impactAt) == "number" then
				local eta = th.impactAt - now
				if eta >= -0.06 and eta <= yieldWindow then
					return true, (th.unparryable and "rolling" or "incoming_attack")
				end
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
		local exp = promptBlacklist[prompt]
		if exp and now < exp then return false end
		if (now - lastPromptAt) < AC_LIMITS.automation.promptCooldownSec then
			return false
		end

		local tries = (promptAttempts[prompt] or 0) + 1
		promptAttempts[prompt] = tries
		if tries > 3 then
			promptBlacklist[prompt] = now + 25.0
			return false
		end

		lastPromptAt = now
		if firePromptFn then
			local ok = pcall(firePromptFn, prompt)
			if ok then return true end
		end
		local holdDur = math.clamp(tonumber(prompt.HoldDuration) or 0, 0, 4.0)
		pcall(function()
			prompt:InputHoldBegin()
			task.delay(holdDur + 0.06, function()
				if prompt and prompt.Parent then
					pcall(function() prompt:InputHoldEnd() end)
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

		local ordered = { tostring(S.farm.focusStat or "Strength") }
		for _, st in ipairs(STAT_CASCADE_ORDER) do
			if st ~= ordered[1] then
				ordered[#ordered + 1] = st
			end
		end

		for _, statName in ipairs(ordered) do
			if not (noCe and (statName == "Intelligence" or statName == "Barrier")) then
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
		if Movement.isLocalInCombat(myChar) or LocalPlayer:GetAttribute("InRaid") == true then
			if shrineKneelOwned then leaveShrineIfOwned() end
			return false
		end

		local pts = tonumber(LocalPlayer:GetAttribute("InvestmentPoints")) or 0
		local minBatch = math.max(1, tonumber(S.farm.statBatch) or 3)
		local targetStat, chunk = pickSpendableStat()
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

	local function isDownedExecuteTarget(model, curHp)
		if not curHp or curHp <= 0 or model:GetAttribute("Died") == true then
			return false
		end
		return (model:GetAttribute("Limp") == true)
			or (model:GetAttribute("DownKill") == true)
			or (tostring(model:GetAttribute("state") or "") == "Knocked")
	end

	local function isHostilePvETarget(model, myChar, onlyBosses, now)
		if not model or model == myChar or not model:IsA("Model") or not model.Parent then
			return false
		end
		local exp = targetBlacklist[model]
		if exp and now < exp then return false end
		if Players:GetPlayerFromCharacter(model) ~= nil then return false end -- PvE farm never attacks players (EC-034)
		if model:GetAttribute("SpawnProtected") == true or model:GetAttribute("Died") == true then return false end

		local ownerId = model:GetAttribute("SummonOf") or model:GetAttribute("OwnerId") or model:GetAttribute("OwnerUserId")
		if ownerId == LocalPlayer.UserId or ownerId == myMissionRunId() then return false end -- EC-032

		if CollectionService:HasTag(model, "WeaponShop_Keeper")
			or CollectionService:HasTag(model, "FoodShop_Keeper")
			or CollectionService:HasTag(model, "Tailor_Keeper")
			or CollectionService:HasTag(model, "BM_Vendor")
		then
			return false
		end

		local isBoss = CollectionService:HasTag(model, "Boss")
			or model:GetAttribute("Boss") ~= nil
			or model:GetAttribute("BossId") ~= nil
			or model:GetAttribute("ChallengeBoss") ~= nil
			or model:GetAttribute("Mammoth") ~= nil
			or ((tonumber(model:GetAttribute("KaisenGrade")) or 0) >= 6)

		if onlyBosses and not isBoss then return false end

		if not isBoss and model:GetAttribute("KaisenFolk") == true and (tonumber(model:GetAttribute("KaisenAggro") or 0) == 0) then
			return false -- Peaceful townsfolk (EC-033)
		end

		local hrp = GameAdapter.getModelRoot(model)
		if not hrp or hrp.Position.Y < AC_LIMITS.automation.voidFloorY then return false end -- EC-029

		local curHp, maxHp = getEntityHealth(model)
		if not curHp or (curHp <= 0 and not isBoss) then return false end
		if curHp <= 0 then return false end

		return true, hrp, curHp, maxHp, isBoss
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

		for _, m in ipairs(candidates) do
			local ok, hrp, curHp, maxHp, isBoss = isHostilePvETarget(m, myChar, onlyBosses, now)
			if ok and hrp then
				local d = (hrp.Position - refPos).Magnitude
				local scoreDist = isBoss and (d * 0.65) or d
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
		local raw = tostring(model:GetAttribute("Boss") or model:GetAttribute("KaisenName") or model:GetAttribute("CursePersona") or model.Name)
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
		if hasIsNetOwner then
			local ok, owned = pcall(isnetworkowner, hrp)
			return ok and owned == true
		end
		local okAge, recAge = pcall(function() return hrp.ReceiveAge end)
		return okAge and recAge == 0 and not hrp.Anchored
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
				rec.backoffUntil = now + 0.35
			end
		end

		if not S.farm.instaKill then
			if next(ikPending) ~= nil then
				resetInstaKillState()
			else
				InstaKill.status = "Off"
				InstaKill.ownedNearby = 0
				InstaKill.totalNearby = 0
			end
			return
		end

		if not myChar or not myHrp then
			InstaKill.status = "Waiting for character..."
			return
		end

		claimSimulationRadius(now)

		local myPos = myHrp.Position
		local maxRange = math.clamp(tonumber(S.farm.instaKillRange) or 120, 15, 250)
		local rawThreshold = math.clamp(tonumber(S.farm.instaKillThreshold) or 85, 5, 100)

		local seen = {}
		local pool = {}
		local world = Workspace:FindFirstChild("World")
		for _, folder in ipairs({ world and world:FindFirstChild("Entities"), world and world:FindFirstChild("Missions") }) do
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

					local effThreshold = isBoss and math.min(rawThreshold, 92) or rawThreshold
					local hpPct = (curHp / math.max(maxHp, 1)) * 100
					local damaged = (curHp < maxHp - 0.5)
					local thresholdMet = (not isBoss and rawThreshold >= 100) or (damaged and hpPct <= effThreshold)
					local labelName = getPrettyEnemyName(m)

					-- Auto-finish downed Curse Users / Sorcerers when within Execute reach
					if isDownedExecuteTarget(m, curHp) and dist <= 7.5 and (now - lastExecuteAt) >= 0.65 then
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
						end
					elseif dist < closestWaitDist then
						closestWaitDist = dist
						if not thresholdMet then
							waitingLabel = ("Waiting %s <= %d%% (now %d%%)"):format(
								labelName, math.floor(effThreshold + 0.5), math.clamp(math.floor(hpPct + 0.5), 0, 100)
							)
						else
							waitingLabel = ("Hit %s closer to claim kill"):format(labelName)
						end
					end
				end
			end
		end

		InstaKill.totalNearby = totalNear
		InstaKill.ownedNearby = ownedNear
		InstaKill.status = activeActionLabel
			or waitingLabel
			or (("Ready · %d kills"):format(InstaKill.kills))
	end

	local function engageEnemy(myChar, myHrp, targetModel, targetHrp, curHp, maxHp, dt, now)
		local lim = AC_LIMITS.automation

		-- 12-second zero-damage anti-stuck watchdog (QoL #4, EC-039)
		if engagedTarget ~= targetModel then
			engagedTarget = targetModel
			engagedBestHp = curHp
			engagedLastDropAt = now
		elseif curHp < engagedBestHp - 0.5 then
			engagedBestHp = curHp
			engagedLastDropAt = now
		elseif (now - engagedLastDropAt) >= lim.stuckTimeoutSec and (targetHrp.Position - myHrp.Position).Magnitude <= 18 then
			targetBlacklist[targetModel] = now + lim.blacklistDurationSec
			engagedTarget = nil
			return false
		end

		stopChargingCe()
		local yieldDef, yieldReason = Automation.shouldYieldToDefense(now)

		-- Yield CFrame lock during directional dodge roll so we evade unblockables cleanly (EC-016)
		if yieldReason == "rolling" then
			Movement.setFarmDriving(false)
			Automation.status = "Evading unblockable attack..."
			return true
		end

		-- Downed enemy -> approach within 4.2st & Execute (B) (EC-041)
		local downed = isDownedExecuteTarget(targetModel, curHp)
		local distSetting = math.clamp(tonumber(S.farm.distance) or 6, 3, 14)
		local style = tostring(S.farm.style or "Stay Behind")
		local tCF = targetHrp.CFrame
		local tPos = tCF.Position

		local desiredPos
		if downed then
			desiredPos = tPos - (tCF.LookVector * 3.2) + Vector3.new(0, 0.5, 0)
		elseif style == "Hover Above" then
			desiredPos = tPos + Vector3.new(0, math.clamp(distSetting, 5.0, 7.5), 0) -- EC-040
		elseif style == "Circle Around" then
			local ang = now * 1.85
			desiredPos = tPos + Vector3.new(math.cos(ang) * distSetting, 0.6, math.sin(ang) * distSetting)
		else
			desiredPos = (tCF * CFrame.new(0, 0.4, distSetting)).Position
		end

		local rawDist = (tPos - myHrp.Position).Magnitude
		if not Movement.isLocalInCombat(myChar) or not (GameAdapter.SafeZone and GameAdapter.SafeZone.At and GameAdapter.SafeZone.At(desiredPos)) then
			Movement.setFarmDriving(true)
			local lift = (rawDist > 38) and 22 or 0
			Movement.stepTowardPoint(myChar, myHrp, desiredPos, S.move.tweenSpeed, dt, lift, tPos)
		end

		-- Aim camera gently toward target when Hover Above so server raycast Aim hits vertically (EC-040)
		local cam = Workspace.CurrentCamera
		if style == "Hover Above" and rawDist <= 16 and cam and cam.CameraType == Enum.CameraType.Custom then
			pcall(function()
				cam.CFrame = CFrame.lookAt(cam.CFrame.Position, tPos)
			end)
		end

		local enemyLabel = getPrettyEnemyName(targetModel)
		local hpPct = math.clamp(math.floor((curHp / math.max(maxHp, 1)) * 100 + 0.5), 0, 100)
		Automation.status = downed
			and ("Finishing %s..."):format(enemyLabel)
			or ("Fighting %s (%d%% HP)"):format(enemyLabel, hpPct)

		-- Offensive actions (only within melee/skill range & when defense-yield and counter-stance are clear)
		if rawDist > 16 then return true end
		if yieldDef then return true end
		if ParryEngine.isInCounterStance(targetModel, now) then -- EC-014
			Automation.status = ("Waiting out %s's counter..."):format(enemyLabel)
			return true
		end

		local defState = GameAdapter.getDefenseState()
		if not defState.ok then return true end

		-- Auto-unsheathe weapon (EC-036)
		local wpn = tostring(myChar:GetAttribute("Weapon") or "Fist")
		if wpn ~= "" and wpn ~= "Fist" and wpn ~= "Feral" and myChar:GetAttribute("HasWeapon") ~= true then
			if (now - lastUnsheatheAt) >= 1.3 then
				lastUnsheatheAt = now
				GameAdapter.tapAction("Weapon")
				return true
			end
		end

		if downed then
			if (now - lastExecuteAt) >= 0.65 and rawDist <= 7.5 then
				lastExecuteAt = now
				GameAdapter.tapAction("Execute")
			end
			return true
		end

		-- Guardbreak blocking foes with Heavy / Critical (R) (EC-037)
		local foeBlocking = (tostring(targetModel:GetAttribute("state") or "") == "Block")
			or (targetModel:GetAttribute("Blocking") == true)
		if (foeBlocking or (now - lastHeavyAt) >= 4.2) and (now - lastHeavyAt) >= lim.heavyCooldownSec and rawDist <= 10.5 then
			lastHeavyAt = now
			GameAdapter.tapAction("Critical")
			return true
		end

		-- Enabled Hotbar Skills (Slot 1..Slot 8) (EC-038)
		if type(S.farm.skills) == "table" and (now - lastSkillAt) >= lim.skillGapSec then
			for slotIdx = 1, 8 do
				if S.farm.skills["Slot " .. slotIdx] == true and now >= (slotCooldownUntil[slotIdx] or 0) then
					local fired = GameAdapter.fireHotbarSlot(slotIdx)
					slotCooldownUntil[slotIdx] = now + 2.6
					if fired then
						lastSkillAt = now
						return true
					end
				end
			end
		end

		-- Standard M1 Combo String
		if (now - lastM1At) >= lim.attackCadenceSec and rawDist <= 11.5 then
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

	local function stepWaveRaids(myChar, myHrp, myHum, dt, now)
		local raidsRem = getRemote("Raids", "RemoteEvent")
		if not raidsRem then return false end

		-- Inside active Raid Arena (EC-065..EC-070)
		if LocalPlayer:GetAttribute("InRaid") == true then
			if LocalPlayer:GetAttribute("RaidDown") == true then -- EC-068
				Movement.setFarmDriving(false)
				Automation.status = "Downed in Raid — waiting for revive..."
				return true
			end

			-- In Cursed Warehouse, measure proximity from arena center to protect cursed objects (EC-065)
			local refPos = myHrp.Position
			local enemy, eHrp, eHp, eMax = scanNearestEnemy(myChar, refPos, 450, false, now)
			if enemy and eHrp then
				return engageEnemy(myChar, myHrp, enemy, eHrp, eHp, eMax, dt, now)
			end

			-- Between waves: sweep loot & send Skip vote (EC-067)
			local lPr, lPos, lName, lDist = findNearestClaimableLoot(myHrp.Position, 120)
			if lPr and lPos then
				if lDist > 7.5 then
					Movement.setFarmDriving(true)
					Movement.stepTowardPoint(myChar, myHrp, lPos + Vector3.new(0, 2.5, 0), S.move.tweenSpeed, dt, 0)
				else
					Movement.setFarmDriving(false)
					if triggerPromptSafe(lPr, now) then Automation.stats.loots = Automation.stats.loots + 1 end
				end
				Automation.status = "Collecting Raid " .. tostring(lName)
				return true
			end

			Movement.setFarmDriving(false)
			if (now - lastRaidSkipAt) >= 4.0 then
				lastRaidSkipAt = now
				pcall(function() raidsRem:FireServer("Skip") end)
			end
			Automation.status = "Raid active — waiting for next wave..."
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
					if isAliveEpoch() and S.farm.enabled and LocalPlayer:GetAttribute("InRaid") ~= true then
						pcall(function() raidsRem:FireServer("Start") end)
					end
				end)
			end)
			Automation.status = "Starting Raid..."
		end
		return true
	end

	local function stepWorldAndMistBosses(myChar, myHrp, dt, now)
		-- 1. Live spawned Boss entity in Workspace
		local liveBoss, bHrp, bHp, bMax = scanNearestEnemy(myChar, myHrp.Position, 2500, true, now)
		if liveBoss and bHrp then
			return engageEnemy(myChar, myHrp, liveBoss, bHrp, bHp, bMax, dt, now)
		end

		-- 2. Global BossTimers check for ready Boss with full reward
		local bosses = Movement.getBossStatuses(false)
		local bestEntry, bestDist = nil, math.huge
		for _, b in ipairs(bosses) do
			if b.isUp and b.fullReward and typeof(b.pos) == "Vector3" then
				local d = (b.pos - myHrp.Position).Magnitude
				if d < bestDist then
					bestDist = d
					bestEntry = b
				end
			end
		end
		if not bestEntry then return false end

		if bestDist > 10.0 then
			Movement.setFarmDriving(true)
			Movement.stepTowardPoint(myChar, myHrp, bestEntry.pos + Vector3.new(0, 3.0, 0), S.move.tweenSpeed, dt, 26)
			Automation.status = ("Heading to %s (%dm)"):format(bestEntry.name, math.floor(bestDist + 0.5))
			return true
		end

		Movement.setFarmDriving(false)
		if bestEntry.gate then
			local pr = findFirstEnabledPrompt(bestEntry.gate, nil)
			if pr then
				triggerPromptSafe(pr, now)
				Automation.status = "Entering " .. bestEntry.name .. " mist gate..."
				return true
			end
		end
		return false
	end

	local function stepPhoneAndCareerJobs(myChar, myHrp, dt, now)
		-- 1. Check if MissionPickup car arrived to drive us (EC-054)
		if MissionPickupMod and type(MissionPickupMod.State) == "function" then
			local okCar, cars = pcall(MissionPickupMod.State)
			if okCar and type(cars) == "table" and next(cars) ~= nil then
				-- Car pickup pin appears in MissionMarkers or World
				if MissionMarkers and type(MissionMarkers.State) == "function" then
					local okM, st = pcall(MissionMarkers.State)
					if okM and type(st) == "table" and type(st.pins) == "table" then
						for _, pin in ipairs(st.pins) do
							local pPos = (typeof(pin.Model) == "Instance" and Movement.getModelPos(pin.Model))
								or (typeof(pin.At) == "Vector3" and pin.At)
							if pPos and tostring(pin.Name or ""):lower():find("car", 1, true) then
								Movement.setFarmDriving(true)
								Movement.stepTowardPoint(myChar, myHrp, pPos + Vector3.new(0, 2.5, 0), S.move.tweenSpeed, dt, 20)
								Automation.status = "Boarding mission car..."
								return true
							end
						end
					end
				end
			end
		end

		-- 2. Active Mission Objectives via MissionMarkers.State() (EC-055..EC-059)
		if MissionMarkers and type(MissionMarkers.State) == "function" then
			local okSt, st = pcall(MissionMarkers.State)
			if okSt and type(st) == "table" and st.on == true and type(st.pins) == "table" and #st.pins > 0 then
				local carrying = (myChar:GetAttribute("CarryBox") ~= nil)
					or (myChar:GetAttribute("MissionItem") ~= nil)
					or (myChar:GetAttribute("Carrying") ~= nil)

				local chosenPin, chosenPos = nil, nil
				for _, pin in ipairs(st.pins) do
					local kind = tostring(pin.Kind or "onward")
					local pPos = (typeof(pin.Model) == "Instance" and Movement.getModelPos(pin.Model))
						or (typeof(pin.At) == "Vector3" and pin.At)
					if pPos then
						if carrying and (kind == "exit" or kind == "onward") then
							chosenPin, chosenPos = pin, pPos
							break
						elseif not chosenPin then
							chosenPin, chosenPos = pin, pPos
						end
					end
				end

				if chosenPin and chosenPos then
					local kind = tostring(chosenPin.Kind or "onward")
					local dist = (chosenPos - myHrp.Position).Magnitude

					-- If we are NOT carrying an injured ally/item, fight nearby mission enemies first (EC-058)
					if not carrying then
						local foe, fHrp, fHp, fMax = scanNearestEnemy(myChar, chosenPos, 85, false, now)
						if foe and fHrp then
							return engageEnemy(myChar, myHrp, foe, fHrp, fHp, fMax, dt, now)
						end
					end

					if dist > 8.5 then
						Movement.setFarmDriving(true)
						Movement.stepTowardPoint(myChar, myHrp, chosenPos + Vector3.new(0, 2.8, 0), S.move.tweenSpeed, dt, 22)
						Automation.status = ("Mission: %s (%dm)"):format(tostring(chosenPin.Name or kind), math.floor(dist + 0.5))
						return true
					end

					Movement.setFarmDriving(false)
					if kind == "presence" and (now - lastSenseAt) >= 3.0 then -- EC-055
						lastSenseAt = now
						GameAdapter.tapAction("CursedSense")
						Automation.status = "Sensing hidden curse..."
						return true
					end

					-- Trigger nearby objective ProximityPrompt (clue / search / talk / carry / car)
					local targetInst = (typeof(chosenPin.Model) == "Instance" and chosenPin.Model) or nil
					local pr = targetInst and findFirstEnabledPrompt(targetInst, nil)
					if not pr then
						local world = Workspace:FindFirstChild("World")
						for _, folder in ipairs({ world and world:FindFirstChild("Missions"), world and world:FindFirstChild("Interactables") }) do
							if folder then
								for _, d in ipairs(folder:GetDescendants()) do
									if d:IsA("ProximityPrompt") and d.Enabled then
										local dp = Movement.getModelPos(d.Parent)
										if dp and (dp - chosenPos).Magnitude <= 16 then
											pr = d
											break
										end
									end
								end
							end
							if pr then break end
						end
					end
					if pr then
						triggerPromptSafe(pr, now)
					elseif (kind == "ally" or kind == "body" or kind == "item") and not carrying then
						GameAdapter.tapAction("Carry")
					elseif kind == "talk" then
						local mAct = getRemote("MissionAction", "RemoteEvent")
						if mAct and (now - lastPromptAt) >= 0.8 then
							lastPromptAt = now
							pcall(function() mAct:FireServer("talk", 1, tostring(chosenPin.Id or "1")) end)
						end
					end
					Automation.status = "Completing mission step: " .. tostring(chosenPin.Name or kind)
					return true
				end
			end
		end

		-- 3. Clock in on Jujutsu Tech phone app & farm nearby enemies while waiting for call (EC-051, EC-060)
		if (now - lastMissionDoneAt) >= 1.5 and (now - lastPhoneClockAt) >= 8.5 and LocalPlayer:GetAttribute("MissionCall") == nil then
			lastPhoneClockAt = now
			local phoneRem = getRemote("Phone", "RemoteEvent")
			if phoneRem then
				pcall(function() phoneRem:FireServer("In") end)
			end
		end

		local waitEnemy, wHrp, wHp, wMax = scanNearestEnemy(myChar, myHrp.Position, 160, false, now)
		if waitEnemy and wHrp then
			return engageEnemy(myChar, myHrp, waitEnemy, wHrp, wHp, wMax, dt, now)
		end
		Movement.setFarmDriving(false)
		Automation.status = "Clocked in — waiting for next phone job..."
		return true
	end

	local function stepWantedBounties(myChar, myHrp, dt, now)
		-- Poll BountyBoard & take highest paying bounty (EC-086)
		if BountyMod and type(BountyMod.Board) == "function" and (now - lastBountyPollAt) >= 10.0 then
			lastBountyPollAt = now
			local btRem = getRemote("BountyTake", "RemoteFunction")
			if btRem then
				local okB, board = pcall(BountyMod.Board)
				if okB and type(board) == "table" and #board > 0 then
					local bestId, bestPay = nil, -1
					for _, row in ipairs(board) do
						if type(row) == "table" then
							local id = row.id or row.Id
							local pay = tonumber(row.amount or row.Amount) or 0
							if id and pay > bestPay then
								bestPay = pay
								bestId = id
							end
						end
					end
					if bestId then
						task.spawn(function()
							pcall(btRem.InvokeServer, btRem, tostring(bestId), "me")
						end)
					end
				end
			end
		end

		-- Hunt active bounty NPC target in World.Entities
		local world = Workspace:FindFirstChild("World")
		local ents = world and world:FindFirstChild("Entities")
		if ents then
			for _, m in ipairs(ents:GetChildren()) do
				if m:GetAttribute("BountyOf") == LocalPlayer.UserId or m:GetAttribute("TargetOf") == LocalPlayer.UserId then
					local ok, hrp, hp, mx = isHostilePvETarget(m, myChar, false, now)
					if ok and hrp then
						return engageEnemy(myChar, myHrp, m, hrp, hp, mx, dt, now)
					end
				end
			end
		end
		return false
	end

	local function stepCursedGroundAndVeils(myChar, myHrp, dt, now)
		local titan = ReplicatedStorage:FindFirstChild("Titan")
		local negFolder = titan and titan:FindFirstChild("NegativityState")
		if not negFolder then return false end

		local bestAnchor, bestScore = nil, 0.25
		for _, place in ipairs(negFolder:GetChildren()) do
			local anc = place:GetAttribute("Anchor")
			local lvl = tonumber(place:GetAttribute("Negativity") or place:GetAttribute("Level") or place:GetAttribute("Heat")) or 0
			if typeof(anc) == "Vector3"
				and math.abs(anc.X) < 9000
				and math.abs(anc.Z) < 9000
				and anc.Y < 1500
				and lvl > bestScore
			then
				bestScore = lvl
				bestAnchor = anc
			end
		end
		if not bestAnchor then return false end

		local foe, fHrp, fHp, fMax = scanNearestEnemy(myChar, bestAnchor, 130, false, now)
		if foe and fHrp then
			return engageEnemy(myChar, myHrp, foe, fHrp, fHp, fMax, dt, now)
		end

		local d = (bestAnchor - myHrp.Position).Magnitude
		if d > 14 then
			Movement.setFarmDriving(true)
			Movement.stepTowardPoint(myChar, myHrp, bestAnchor + Vector3.new(0, 3.0, 0), S.move.tweenSpeed, dt, 24)
			Automation.status = ("Heading to Cursed Ground (%dm)"):format(math.floor(d + 0.5))
			return true
		end
		return false
	end

	local function stepCurrentQuestAndFinds(myChar, myHrp, dt, now)
		local pin = Movement.resolvePrimaryQuestPin(myHrp.Position)
		if not pin or typeof(pin.pos) ~= "Vector3" then return false end

		local carrying = (myChar:GetAttribute("CarryBox") ~= nil) or (myChar:GetAttribute("StoryCarry") ~= nil)
		if not carrying then
			local foe, fHrp, fHp, fMax = scanNearestEnemy(myChar, pin.pos, 65, false, now)
			if foe and fHrp then
				return engageEnemy(myChar, myHrp, foe, fHrp, fHp, fMax, dt, now)
			end
		end

		local d = (pin.pos - myHrp.Position).Magnitude
		if d > 8.0 then
			Movement.setFarmDriving(true)
			Movement.stepTowardPoint(myChar, myHrp, pin.pos + Vector3.new(0, 2.8, 0), S.move.tweenSpeed, dt, 22)
			Automation.status = ("Quest: %s (%dm)"):format(tostring(pin.title or "Objective"), math.floor(d + 0.5))
			return true
		end

		Movement.setFarmDriving(false)
		-- Trigger quest prop / carry / talk prompt within 16 studs (EC-083, EC-084)
		for _, container in ipairs({ Workspace:FindFirstChild("StoryCarry"), Workspace:FindFirstChild("StoryPeople"), Workspace:FindFirstChild("StoryClient"), Workspace:FindFirstChild("World") }) do
			if container then
				for _, desc in ipairs(container:GetDescendants()) do
					if desc:IsA("ProximityPrompt") and desc.Enabled
						and not desc:GetAttribute("ShopPrompt")
						and not desc:GetAttribute("ShrinePrompt")
					then
						local p = Movement.getModelPos(desc.Parent)
						if p and (p - pin.pos).Magnitude <= 16 then
							triggerPromptSafe(desc, now)
							Automation.status = "Interacting with " .. tostring(pin.title or "quest target")
							return true
						end
					end
				end
			end
		end
		return false
	end

	-- ========================================================================
	-- MAIN AUTOMATION HEARTBEAT COORDINATOR
	-- ========================================================================
	regConn(RunService.Heartbeat:Connect(function(dt)
		if not isAliveEpoch() then return end
		ClientCtx.elevateThread() -- EC-001

		local now = os.clock()
		local myChar, myHrp, myHum = GameAdapter.getLocalCharacter()

		-- Auto Simple Domain runs whenever Auto Parry or Auto Farm is active
		if myChar and myHrp and (S.parry.enabled or S.farm.enabled) and not ClientCtx.StaffPaused then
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

		if not S.farm.enabled and not S.farm.autoStats then
			if Movement.farmDriving or chargingCeNow or shrineKneelOwned then
				haltAllAutomation("Idle")
			end
			return
		end
		if not myChar or not myHrp or not myHum then -- EC-009, QoL #5
			Movement.setFarmDriving(false)
			stopChargingCe()
			Automation.status = "Waiting for character respawn..."
			return
		end

		-- Respect manual typing, dialogue, cutscenes & manual Fly / Fast Travel (QoL #3, QoL #6, EC-090, EC-094)
		if UserInputService:GetFocusedTextBox() ~= nil
			or LocalPlayer:GetAttribute("InDialogue") == true
			or LocalPlayer:GetAttribute("StoryScene") ~= nil
			or LocalPlayer:GetAttribute("InCutscene") == true
			or myChar:GetAttribute("HeldAt") ~= nil
			or Movement.isManualOverrideActive()
		then
			Movement.setFarmDriving(false)
			stopChargingCe()
			return
		end

		-- If attacked while kneeling at a Shrine, stand up immediately so Auto Parry can defend (EC-079)
		if LocalPlayer:GetAttribute("Kneeling") ~= nil and Movement.isLocalInCombat(myChar) then
			leaveShrineIfOwned()
		end

		-- 1. Low-HP Aerial Breather (< 25% -> 55% HP) + Auto Bandage (QoL #9)
		local hpPct = (myHum.Health / math.max(myHum.MaxHealth, 1)) * 100
		if S.farm.enabled then
			if hpPct < 25 then
				lowHpRetreating = true
			elseif hpPct >= 55 then
				lowHpRetreating = false
			end
			if lowHpRetreating then
				stopChargingCe()
				Movement.setFarmDriving(true)
				local safePos = Vector3.new(myHrp.Position.X, math.min(myHrp.Position.Y + 30 * math.min(dt, 0.05), 320), myHrp.Position.Z)
				myHrp.CFrame = myHrp.CFrame.Rotation + safePos
				myHrp.AssemblyLinearVelocity = Vector3.zero
				myHrp.AssemblyAngularVelocity = Vector3.zero
				Movement.armSoftLanding(0.5)

				if (now - lastBandageAt) >= 8.0 then
					lastBandageAt = now
					local bandRem = getRemote("Bandaging", "RemoteEvent")
					if bandRem then pcall(function() bandRem:FireServer("start") end) end
				end
				Automation.status = ("Low HP (%d%%) — hovering safely to recover..."):format(math.floor(hpPct + 0.5))
				return
			end
		end

		-- 2. Post-Kill / Nearby Loot, Cursed Orb & Yen Sweep (QoL #7, EC-043..EC-050)
		if S.farm.enabled then
			local lootRadius = (now < postKillLootUntil) and 110 or 26
			local lPrompt, lPos, lLabel, lDist = findNearestClaimableLoot(myHrp.Position, lootRadius)
			if lPrompt and lPos then
				stopChargingCe()
				local maxReach = math.min((tonumber(lPrompt.MaxActivationDistance) or 10) - 1.5, 7.5) -- EC-046
				if lDist > math.max(maxReach, 3.5) then
					Movement.setFarmDriving(true)
					Movement.stepTowardPoint(myChar, myHrp, lPos + Vector3.new(0, 2.4, 0), S.move.tweenSpeed, dt, 0)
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
		if S.farm.autoStats then
			if runShrineStatSession(myChar, myHrp, dt, now) then
				stopChargingCe()
				return
			end
		end

		if not S.farm.enabled then
			Movement.setFarmDriving(false)
			stopChargingCe()
			Automation.status = "Idle"
			return
		end

		-- 4. Out-of-combat Sustain: Auto Charge CE & Auto Eat
		local noCe = (LocalPlayer:GetAttribute("Energy") == "none")
		if not noCe then
			local curCe = tonumber(myChar:GetAttribute("CursedEnergy") or LocalPlayer:GetAttribute("CursedEnergy")) or 100
			local maxCe = math.max(tonumber(myChar:GetAttribute("MaxCursedEnergy") or LocalPlayer:GetAttribute("MaxCursedEnergy")) or 100, 1)
			local ceRatio = curCe / maxCe
			local yieldNow = Automation.shouldYieldToDefense(now)
			if yieldNow or ceRatio >= 0.78 then
				stopChargingCe()
			elseif ceRatio < 0.22 and not Movement.isLocalInCombat(myChar) then
				chargingCeNow = true
				Movement.setFarmDriving(false)
				GameAdapter.setHoldAction("Charge", true)
				Automation.status = ("Charging Cursed Energy (%d%%)..."):format(math.floor(ceRatio * 100))
				return
			end
		end

		local hunger = tonumber(LocalPlayer:GetAttribute("Hunger")) or 100
		if hunger < 25 and not Movement.isLocalInCombat(myChar) and (now - lastEatAt) >= 12.0 then
			lastEatAt = now
			local quRem = getRemote("QuickUse", "RemoteEvent")
			if quRem then
				pcall(function() quRem:FireServer("use", 1) end)
			end
		end

		-- 5. Multi-Priority Activity Queue Evaluation
		local acts = type(S.farm.activities) == "table" and S.farm.activities or {}

		if acts["World & Mist Bosses"] and stepWorldAndMistBosses(myChar, myHrp, dt, now) then
			return
		end
		if acts["Raids"] and stepWaveRaids(myChar, myHrp, myHum, dt, now) then
			return
		end
		if acts["Wanted Bounties"] and stepWantedBounties(myChar, myHrp, dt, now) then
			return
		end
		if acts["Cursed Ground & Veils"] and stepCursedGroundAndVeils(myChar, myHrp, dt, now) then
			return
		end
		if acts["Current Quest & Finds"] and stepCurrentQuestAndFinds(myChar, myHrp, dt, now) then
			return
		end
		if acts["Phone & Career Jobs"] and stepPhoneAndCareerJobs(myChar, myHrp, dt, now) then
			return
		end
		if acts["Nearby Enemies"] then
			local foe, fHrp, fHp, fMax = scanNearestEnemy(myChar, myHrp.Position, 750, false, now)
			if foe and fHrp then
				engageEnemy(myChar, myHrp, foe, fHrp, fHp, fMax, dt, now)
				return
			end
		end

		-- Fallback when selected activities have nothing spawned right now: clear any aggroed enemy nearby
		local aggroFoe, aHrp, aHp, aMax = scanNearestEnemy(myChar, myHrp.Position, 85, false, now)
		if aggroFoe and aHrp then
			engageEnemy(myChar, myHrp, aggroFoe, aHrp, aHp, aMax, dt, now)
			return
		end

		Movement.setFarmDriving(false)
		Automation.status = "Scanning for next activity target..."
	end))
end)() end
