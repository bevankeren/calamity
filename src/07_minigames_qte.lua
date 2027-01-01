-- ============================================================================
-- FLUFFY (CALAMITY) — 07 COMBAT MINIGAMES & QTE SOLVER
-- Zero-hook native solvers for:
--   1. ClashChant (SwordClash, FistClash, BeamClash) — enforces >=135ms (>110ms server Least)
--   2. VeilChant  (Barrier chant sequence {Z, X, C})
--   3. MomentumQTE (Server-synced beat window via workspace:GetServerTimeNow())
-- ============================================================================
local Minigames = {
	activeChantToken   = nil,
	momentumPendingUntil = 0,
	lastMomentumSolved = 0,
	stats = {
		clashSolved    = 0,
		veilSolved     = 0,
		momentumSolved = 0,
	},
}
ClientCtx.Minigames = Minigames

function Minigames.isBusy(now)
	local t = now or os.clock()
	return (Minigames.activeChantToken ~= nil) or (t < (Minigames.momentumPendingUntil or 0))
end

do
	local GameAdapter = ClientCtx.GameAdapter
	local rng = Random.new()

	-- Pure timing helper: strictly enforces server Config.SwordClash.Least (110ms) safety floor
	function Minigames.computeChantDelaySec(isClash, windowSec, cfg, randUnit)
		cfg = cfg or S.qte
		local safeFloorMs = AC_LIMITS.qte.clashSafeMinMs -- 135ms (> 110ms server Least)
		local rawMin = tonumber(isClash and cfg.clashMinMs or cfg.veilMinMs) or 145
		local rawMax = tonumber(isClash and cfg.clashMaxMs or cfg.veilMaxMs) or 210
		local minMs = math.max(rawMin, safeFloorMs)
		local maxMs = math.max(rawMax, minMs + 8)

		local u = (type(randUnit) == "number") and math.clamp(randUnit, 0, 1) or rng:NextNumber()
		local chosenSec = (minMs + (maxMs - minMs) * u) / 1000

		-- Ensure delay fits comfortably inside server per-key window (0.80s Clash / 0.90s Veil)
		local win = tonumber(windowSec) or (isClash and AC_LIMITS.qte.clashKeyWindowSec or AC_LIMITS.qte.veilKeyWindowSec)
		local ceilingSec = math.max(safeFloorMs / 1000, win * 0.62)
		return math.clamp(chosenSec, safeFloorMs / 1000, ceilingSec)
	end

	-- Pure timing helper for MomentumQTE (server-synced timestamp)
	function Minigames.computeMomentumTriggerAt(atServerSec, forDurationSec, offsetMs, jitterMs)
		local dur = math.max(tonumber(forDurationSec) or AC_LIMITS.qte.momentumDefaultFor, 0.12)
		local rawOffsetSec = ((tonumber(offsetMs) or 68) + (tonumber(jitterMs) or 0)) / 1000
		local clampedOffset = math.clamp(rawOffsetSec, 0.048, math.max(0.055, dur * 0.65))
		return atServerSec + clampedOffset, clampedOffset
	end

	-- Trigger ChantUI slot button cleanly so CursedVeil updates UI, unbinds CAS & fires remote natively
	local MOCK_TOUCH_INPUT = {
		UserInputType  = Enum.UserInputType.Touch,
		UserInputState = Enum.UserInputState.Begin,
		KeyCode        = Enum.KeyCode.None,
		Position       = Vector3.zero,
		Delta          = Vector3.zero,
	}

	local function triggerChantSlot(index, keyName)
		local pg = LocalPlayer:FindFirstChild("PlayerGui")
		local chantGui = pg and pg:FindFirstChild("CursedChant")
		if not chantGui or not chantGui.Enabled then
			return false, "gui_closed"
		end

		local v2 = chantGui:FindFirstChild("ChantV2")
		local holder = v2 and v2:FindFirstChild("Chant")
		local slot = holder and holder:FindFirstChild("Key" .. tostring(index) .. "Slot")
		local tapBtn = slot and slot:FindFirstChild("Tap")

		if tapBtn and tapBtn:IsA("GuiButton") then
			if type(getconnections) == "function" then
				local ok, conns = pcall(getconnections, tapBtn.InputBegan)
				if ok and type(conns) == "table" and #conns > 0 then
					local firedCount = 0
					for _, conn in ipairs(conns) do
						local fn = conn.Function
						if type(fn) == "function" then
							local okCall = pcall(fn, MOCK_TOUCH_INPUT)
							if okCall then firedCount = firedCount + 1 end
						elseif type(conn.Fire) == "function" then
							local okFire = pcall(function() conn:Fire(MOCK_TOUCH_INPUT) end)
							if okFire then firedCount = firedCount + 1 end
						end
					end
					if firedCount > 0 then
						return true, "chantv2_tap"
					end
				end
			end
			if type(firesignal) == "function" then
				local okSig = pcall(firesignal, tapBtn.InputBegan, MOCK_TOUCH_INPUT)
				if okSig then
					return true, "firesignal_tap"
				end
			end
		end

		-- Fallback: VirtualInputManager key press into CursedVeil's ContextActionService binding
		local kc = keyName and Enum.KeyCode[tostring(keyName)]
		if kc then
			local okVim, vim = pcall(game.GetService, game, "VirtualInputManager")
			if okVim and vim then
				local okSend = pcall(function()
					vim:SendKeyEvent(true, kc, false, game)
					task.delay(0.035, function()
						pcall(function() vim:SendKeyEvent(false, kc, false, game) end)
					end)
				end)
				if okSend then
					return true, "vim_key"
				end
			end
		end

		return false, "no_dispatch"
	end

	local function handleChantEvent(isClash, token, keys, windowSec)
		if type(token) ~= "string" then return end

		-- Server sends keys == nil when clash/chant is broken or canceled
		if keys == nil then
			if Minigames.activeChantToken == token then
				Minigames.activeChantToken = nil
			end
			return
		end

		if type(keys) ~= "table" or #keys == 0 then return end
		if ClientCtx.StaffPaused then return end

		-- A quest that raises a veil needs its chant, whatever the toggle says
		local forQuest = not isClash and os.clock() - (Minigames.questVeilAt or -100) < 20
		local enabled = isClash and (S.qte.autoClash == true) or ((not isClash) and (forQuest or S.qte.autoVeilChant == true))
		if not enabled then return end

		Minigames.activeChantToken = token

		regTask(task.spawn(function()
			-- Yield one frame first so PlayerScripts/CursedVeil finishes building Key1Slot..KeyNSlot
			task.wait()
			for i = 1, #keys do
				local delaySec = Minigames.computeChantDelaySec(isClash, windowSec, S.qte)
				task.wait(delaySec)

				if not isAliveEpoch() or ClientCtx.StaffPaused then
					if Minigames.activeChantToken == token then Minigames.activeChantToken = nil end
					return
				end
				if Minigames.activeChantToken ~= token then
					return
				end
				local stillOn = isClash and (S.qte.autoClash == true) or ((not isClash) and (forQuest or S.qte.autoVeilChant == true))
				if not stillOn then
					if Minigames.activeChantToken == token then Minigames.activeChantToken = nil end
					return
				end

				local okTap = triggerChantSlot(i, keys[i])
				if not okTap then
					if Minigames.activeChantToken == token then Minigames.activeChantToken = nil end
					return
				end
			end

			if Minigames.activeChantToken == token then
				Minigames.activeChantToken = nil
				if isClash then
					Minigames.stats.clashSolved = Minigames.stats.clashSolved + 1
					ClientCtx.ParryEngine.lastHudSummary = ("Clash Won (%s)"):format(table.concat(keys))
				else
					Minigames.stats.veilSolved = Minigames.stats.veilSolved + 1
					ClientCtx.ParryEngine.lastHudSummary = ("Veil Chant Done (%s)"):format(table.concat(keys))
				end
			end
		end))
	end

	-- Bind ClashChant & VeilChant remotes
	local function bindChantRemotes()
		local remotes = GameAdapter.Remotes or (ReplicatedStorage:FindFirstChild("Titan") and ReplicatedStorage.Titan:FindFirstChild("Remotes"))
		if not remotes then return end

		local hooked = {}
		local function connectChant(name, isClash)
			local rem = remotes:FindFirstChild(name)
			if not rem or not rem:IsA("RemoteEvent") or hooked[rem] then return end
			hooked[rem] = true
			regConn(rem.OnClientEvent:Connect(function(token, keys, windowSec)
				if not isAliveEpoch() then return end
				handleChantEvent(isClash, token, keys, windowSec)
			end))
		end

		connectChant("ClashChant", true)
		connectChant("VeilChant", false)
		regConn(remotes.ChildAdded:Connect(function(ch)
			if not isAliveEpoch() then return end
			if ch.Name == "ClashChant" then
				connectChant("ClashChant", true)
			elseif ch.Name == "VeilChant" then
				connectChant("VeilChant", false)
			end
		end))
	end

	-- Bind MomentumQTE watcher on LocalPlayer.Character
	local charMomentumConn = nil
	local function attachCharacterMomentum(char)
		if charMomentumConn then
			pcall(function() charMomentumConn:Disconnect() end)
			charMomentumConn = nil
		end
		if not char then return end

		local function checkMomentum()
			if not isAliveEpoch() or ClientCtx.StaffPaused then return end
			if not S.qte.autoMomentum then return end

			local atTime = tonumber(char:GetAttribute("MomentumAt"))
			if not atTime or atTime <= 0 or atTime == Minigames.lastMomentumSolved then
				return
			end
			local dur = tonumber(char:GetAttribute("MomentumFor")) or AC_LIMITS.qte.momentumDefaultFor
			local moveName = tostring(char:GetAttribute("MomentumMove") or "")
			if moveName == "" then return end

			local nowSrv = Workspace:GetServerTimeNow()
			if nowSrv > atTime + dur then
				return
			end

			Minigames.lastMomentumSolved = atTime
			local jitterMs = rng:NextNumber(-8, 12)
			local targetSrv = Minigames.computeMomentumTriggerAt(atTime, dur, S.qte.momentumOffsetMs, jitterMs)
			Minigames.momentumPendingUntil = os.clock() + math.max(0.15, (targetSrv - nowSrv) + 0.08)

			regTask(task.spawn(function()
				while isAliveEpoch() do
					local curSrv = Workspace:GetServerTimeNow()
					local rem = targetSrv - curSrv
					if rem <= 0 then break end
					task.wait(math.min(rem, 0.015))
				end
				Minigames.momentumPendingUntil = 0
				if not isAliveEpoch() or ClientCtx.StaffPaused or not S.qte.autoMomentum then
					return
				end
				if LocalPlayer.Character ~= char or char:GetAttribute("MomentumAt") ~= atTime then
					return
				end
				local fired, firedName = GameAdapter.fireHotbarMove(moveName)
				if fired then
					Minigames.stats.momentumSolved = Minigames.stats.momentumSolved + 1
					ClientCtx.ParryEngine.lastHudSummary = ("Momentum Beat -> %s"):format(tostring(firedName or moveName))
				end
			end))
		end

		charMomentumConn = regConn(char:GetAttributeChangedSignal("MomentumAt"):Connect(checkMomentum))
		task.defer(checkMomentum)
	end

	bindChantRemotes()
	if LocalPlayer.Character then
		attachCharacterMomentum(LocalPlayer.Character)
	end
	regConn(LocalPlayer.CharacterAdded:Connect(function(ch)
		if isAliveEpoch() then
			attachCharacterMomentum(ch)
		end
	end))
end
