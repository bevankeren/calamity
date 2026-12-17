-- ============================================================================
-- FLUFFY (CALAMITY) — 08 STAFF GUARD, ANTI-AFK, THREAT HUD & COMBAT INFO ESP
-- Strictly parented in gethui()/CoreGui (never PlayerGui or Workspace characters).
-- ============================================================================
local Guards = {
	hopping = false,
}
ClientCtx.Guards = Guards

do
	local GameAdapter = ClientCtx.GameAdapter
	local ParryEngine = ClientCtx.ParryEngine
	local Minigames   = ClientCtx.Minigames

	-- ========================================================================
	-- 1. SERVER HOPPER & STAFF GUARD (Sushi Deluxe Studios GroupId = 819859458)
	-- ========================================================================
	function Guards.serverHop()
		if Guards.hopping then return false end
		Guards.hopping = true
		ClientCtx.notify("Server Hop", "Searching for a clean public server...", 4)

		task.spawn(function()
			local targetJob = nil
			pcall(function()
				local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(game.PlaceId)
				local raw = game:HttpGet(url)
				local decoded = HttpService:JSONDecode(raw)
				if type(decoded) == "table" and type(decoded.data) == "table" then
					for _, srv in ipairs(decoded.data) do
						if type(srv) == "table"
							and type(srv.id) == "string"
							and srv.id ~= game.JobId
							and tonumber(srv.playing or 0) < tonumber(srv.maxPlayers or 16) - 1
							and tonumber(srv.playing or 0) >= 1
						then
							targetJob = srv.id
							break
						end
					end
				end
			end)

			if targetJob then
				local ok = pcall(function()
					TeleportService:TeleportToPlaceInstance(game.PlaceId, targetJob, LocalPlayer)
				end)
				if ok then return end
			end
			pcall(function()
				TeleportService:Teleport(game.PlaceId, LocalPlayer)
			end)
			task.delay(6, function()
				Guards.hopping = false
			end)
		end)
		return true
	end

	function Guards.refreshStaffAction()
		local count = 0
		local names = {}
		for _, label in pairs(ClientCtx.ActiveStaff) do
			count = count + 1
			names[#names + 1] = label
		end

		if not S.guard.staffGuard or count == 0 then
			if ClientCtx.StaffPaused then
				ClientCtx.StaffPaused = false
				ClientCtx.notify("Staff Guard", "Server clear — Auto-Defense resumed.", 3.5)
			end
			return
		end

		local action = S.guard.staffAction or "Pause"
		local joinedList = table.concat(names, ", ")
		if action == "Pause" then
			if not ClientCtx.StaffPaused then
				ClientCtx.StaffPaused = true
				GameAdapter.releaseBlock("staff_pause")
				ClientCtx.notify("Staff Guard (Paused)", "Paused all combat inputs: " .. joinedList, 6)
			end
		elseif action == "Hop" then
			ClientCtx.StaffPaused = true
			GameAdapter.releaseBlock("staff_hop")
			ClientCtx.notify("Staff Guard (Hopping)", "Staff detected (" .. joinedList .. ") — hopping!", 6)
			Guards.serverHop()
		else
			-- "Notify"
			ClientCtx.StaffPaused = false
			ClientCtx.notify("Staff Alert", "Staff in server: " .. joinedList, 6)
		end
	end

	local function evaluatePlayerForStaff(plr)
		if not plr or plr == LocalPlayer then return end
		local uid = plr.UserId
		local devTitle = STAFF_META.knownDevs[uid]
		if devTitle then
			ClientCtx.ActiveStaff[uid] = ("%s [%s]"):format(plr.Name, devTitle)
			Guards.refreshStaffAction()
			return
		end

		task.spawn(function()
			local ok, rank = pcall(plr.GetRankInGroup, plr, STAFF_META.groupId)
			if not isAliveEpoch() or not plr.Parent then return end
			if ok and type(rank) == "number" and rank >= STAFF_META.minStaffRank then
				local role = "Staff"
				pcall(function() role = plr:GetRoleInGroup(STAFF_META.groupId) end)
				ClientCtx.ActiveStaff[uid] = ("%s [%s #%d]"):format(plr.Name, tostring(role), rank)
				Guards.refreshStaffAction()
			end
		end)
	end

	for _, plr in ipairs(Players:GetPlayers()) do
		evaluatePlayerForStaff(plr)
	end
	regConn(Players.PlayerAdded:Connect(function(plr)
		if isAliveEpoch() then evaluatePlayerForStaff(plr) end
	end))
	regConn(Players.PlayerRemoving:Connect(function(plr)
		if not isAliveEpoch() or not plr then return end
		if ClientCtx.ActiveStaff[plr.UserId] then
			ClientCtx.ActiveStaff[plr.UserId] = nil
			Guards.refreshStaffAction()
		end
	end))

	-- ========================================================================
	-- 2. ANTI-AFK GUARD
	-- ========================================================================
	regConn(LocalPlayer.Idled:Connect(function()
		if not isAliveEpoch() or not S.guard.antiAfk then return end
		pcall(function()
			local vu = game:GetService("VirtualUser")
			vu:CaptureController()
			vu:ClickButton2(Vector2.zero)
		end)
	end))

	-- ========================================================================
	-- 3. COMPACT FLOATING THREAT HUD (gethui()/CoreGui)
	-- ========================================================================
	local hudGui, hudFrame, hudTitle, hudStats, hudEvent
	local function ensureThreatHud()
		if hudGui and hudGui.Parent then return hudGui end
		hudGui = Instance.new("ScreenGui")
		hudGui.Name = "CalamityThreatHud"
		hudGui.ResetOnSpawn = false
		hudGui.IgnoreGuiInset = true
		hudGui.DisplayOrder = 150
		hudGui:SetAttribute("FluffyOwner", "Calamity")
		hudGui.Parent = ClientCtx.getOverlayParent()

		hudFrame = Instance.new("Frame")
		hudFrame.Name = "Card"
		hudFrame.Size = UDim2.fromOffset(286, 76)
		hudFrame.Position = UDim2.new(0.5, -143, 0, 54)
		hudFrame.BackgroundColor3 = Color3.fromRGB(16, 17, 22)
		hudFrame.BackgroundTransparency = 0.14
		hudFrame.BorderSizePixel = 0
		hudFrame.Active = true
		hudFrame.Parent = hudGui

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = hudFrame

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(115, 95, 220)
		stroke.Thickness = 1.2
		stroke.Transparency = 0.25
		stroke.Parent = hudFrame

		hudTitle = Instance.new("TextLabel")
		hudTitle.BackgroundTransparency = 1
		hudTitle.Position = UDim2.fromOffset(10, 6)
		hudTitle.Size = UDim2.new(1, -20, 0, 18)
		hudTitle.Font = Enum.Font.GothamBold
		hudTitle.TextSize = 12
		hudTitle.TextColor3 = Color3.fromRGB(235, 238, 255)
		hudTitle.TextXAlignment = Enum.TextXAlignment.Left
		hudTitle.Text = "FLUFFY AP · IDLE"
		hudTitle.Parent = hudFrame

		hudStats = Instance.new("TextLabel")
		hudStats.BackgroundTransparency = 1
		hudStats.Position = UDim2.fromOffset(10, 26)
		hudStats.Size = UDim2.new(1, -20, 0, 18)
		hudStats.Font = Enum.Font.GothamMedium
		hudStats.TextSize = 11
		hudStats.TextColor3 = Color3.fromRGB(175, 182, 205)
		hudStats.TextXAlignment = Enum.TextXAlignment.Left
		hudStats.Text = "Ping: --ms | Posture: 0% | Win: 300ms"
		hudStats.Parent = hudFrame

		hudEvent = Instance.new("TextLabel")
		hudEvent.BackgroundTransparency = 1
		hudEvent.Position = UDim2.fromOffset(10, 46)
		hudEvent.Size = UDim2.new(1, -20, 0, 20)
		hudEvent.Font = Enum.Font.Code
		hudEvent.TextSize = 11
		hudEvent.TextColor3 = Color3.fromRGB(130, 230, 175)
		hudEvent.TextXAlignment = Enum.TextXAlignment.Left
		hudEvent.TextTruncate = Enum.TextTruncate.AtEnd
		hudEvent.Text = "Idle — Watching threats"
		hudEvent.Parent = hudFrame

		-- Simple drag support
		local dragging, dragStart, startPos = false, nil, nil
		regConn(hudFrame.InputBegan:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = inp.Position
				startPos = hudFrame.Position
			end
		end))
		regConn(UserInputService.InputEnded:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end))
		regConn(UserInputService.InputChanged:Connect(function(inp)
			if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
				local delta = inp.Position - dragStart
				hudFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			end
		end))

		return hudGui
	end

	-- ========================================================================
	-- 4. READ-ONLY COMBAT INFO ESP (Posture / Weapon / Counter / Unsensed HR)
	-- ========================================================================
	local espFolder = nil
	local espTags = {} -- [Model] = { gui = BillboardGui, line1 = TextLabel, line2 = TextLabel }

	local function clearCombatEsp()
		for m, entry in pairs(espTags) do
			if entry.gui then pcall(function() entry.gui:Destroy() end) end
			espTags[m] = nil
		end
	end

	local function ensureEspFolder()
		if espFolder and espFolder.Parent then return espFolder end
		espFolder = Instance.new("Folder")
		espFolder.Name = "CalamityThreatHud_ESP"
		espFolder:SetAttribute("FluffyOwner", "Calamity")
		espFolder.Parent = ClientCtx.getOverlayParent()
		return espFolder
	end

	regCleanup(function()
		clearCombatEsp()
		if espFolder then
			pcall(function() espFolder:Destroy() end)
			espFolder = nil
		end
		if hudGui then
			pcall(function() hudGui:Destroy() end)
			hudGui = nil
		end
	end)

	local function getOrCreateEspTag(model, adornee)
		local entry = espTags[model]
		if entry and entry.gui and entry.gui.Parent then
			entry.gui.Adornee = adornee
			return entry
		end
		local bb = Instance.new("BillboardGui")
		bb.Name = "CombatTag"
		bb.Adornee = adornee
		bb.AlwaysOnTop = true
		bb.Size = UDim2.fromOffset(200, 38)
		bb.StudsOffset = Vector3.new(0, 3.4, 0)
		bb.MaxDistance = 600
		bb.ResetOnSpawn = false
		bb.Parent = ensureEspFolder()

		local l1 = Instance.new("TextLabel")
		l1.BackgroundTransparency = 1
		l1.Size = UDim2.new(1, 0, 0, 18)
		l1.Font = Enum.Font.GothamBold
		l1.TextSize = 12
		l1.TextStrokeTransparency = 0.25
		l1.TextColor3 = Color3.fromRGB(240, 244, 255)
		l1.Parent = bb

		local l2 = Instance.new("TextLabel")
		l2.BackgroundTransparency = 1
		l2.Position = UDim2.fromOffset(0, 17)
		l2.Size = UDim2.new(1, 0, 0, 16)
		l2.Font = Enum.Font.Code
		l2.TextSize = 11
		l2.TextStrokeTransparency = 0.25
		l2.TextColor3 = Color3.fromRGB(190, 205, 230)
		l2.Parent = bb

		entry = { gui = bb, line1 = l1, line2 = l2 }
		espTags[model] = entry
		return entry
	end

	-- Periodic UI & ESP refresh (12 Hz — zero frame overhead)
	local lastOverlayTick = 0
	regConn(RunService.Heartbeat:Connect(function()
		if not isAliveEpoch() then return end
		local now = os.clock()
		if (now - lastOverlayTick) < 0.085 then return end
		lastOverlayTick = now

		-- Update Threat HUD
		if S.parry.threatHud then
			ensureThreatHud()
			hudGui.Enabled = true
			local st = ParryEngine.Telemetry.stats
			local statusStr = ClientCtx.StaffPaused and "PAUSED (STAFF)"
				or (S.parry.enabled and ("ON · " .. tostring(S.parry.parryChance) .. "%") or "OFF")
			hudTitle.Text = ("FLUFFY AP [%s]  P:%d  PD:%d  B:%d  F:%d"):format(
				statusStr, st.parry, st.perfectDodge, st.block, st.feintCancel
			)
			hudTitle.TextColor3 = ClientCtx.StaffPaused and Color3.fromRGB(255, 110, 95)
				or (S.parry.enabled and Color3.fromRGB(145, 245, 180) or Color3.fromRGB(190, 195, 210))

			local myChar = LocalPlayer.Character
			local posture = myChar and (tonumber(myChar:GetAttribute("Posture")) or 0) or 0
			local weapon = myChar and tostring(myChar:GetAttribute("Weapon") or "Fist") or "-"
			local effWin = math.floor(GameAdapter.getEffectiveParryWindows() * 1000 + 0.5)
			hudStats.Text = ("Ping: %dms | Posture: %d%% | %s | Win: %dms | QTE: %d"):format(
				ClientCtx.getPingMs(),
				math.floor(posture + 0.5),
				weapon,
				effWin,
				Minigames.stats.clashSolved + Minigames.stats.veilSolved + Minigames.stats.momentumSolved
			)
			hudEvent.Text = tostring(ParryEngine.lastHudSummary or "Idle")
		elseif hudGui then
			hudGui.Enabled = false
		end

		-- Update Read-Only Combat Info ESP
		if not S.esp.combatInfo then
			if next(espTags) ~= nil then clearCombatEsp() end
			return
		end

		local myChar, myHrp = GameAdapter.getLocalCharacter()
		if not myChar or not myHrp then
			clearCombatEsp()
			return
		end

		local myPos = myHrp.Position
		local maxDist = tonumber(S.esp.maxDistance) or 350
		local seen = {}
		local world = Workspace:FindFirstChild("World")
		local entities = world and world:FindFirstChild("Entities")

		if entities then
			for _, model in ipairs(entities:GetChildren()) do
				if model ~= myChar and model:IsA("Model") then
					local hrp = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
					local hum = model:FindFirstChildOfClass("Humanoid")
					if hrp and hum and hum.Health > 0 then
						local dist = (hrp.Position - myPos).Magnitude
						if dist <= maxDist then
							local plr = Players:GetPlayerFromCharacter(model)
							local isBoss = (model:GetAttribute("Boss") ~= nil)
								or (model:GetAttribute("BossId") ~= nil)
								or (model:GetAttribute("Mammoth") ~= nil)
								or ((tonumber(model:GetAttribute("KaisenGrade")) or 99) <= 1)
							local isUnsensed = (plr and plr:GetAttribute("Energy") == "none")
								or (model:GetAttribute("NoCE") == true)
								or (model:GetAttribute("GuardUnseen") == true)

							local show = (plr and S.esp.showPlayers)
								or ((not plr) and isBoss and S.esp.showBosses)
								or (isUnsensed and S.esp.showUnsensed)

							if show then
								seen[model] = true
								local head = model:FindFirstChild("Head") or hrp
								local tag = getOrCreateEspTag(model, head)
								local inCounter = ParryEngine.isInCounterStance(model, now)
								local displayName = plr and plr.DisplayName
									or tostring(model:GetAttribute("KaisenName") or model:GetAttribute("CursePersona") or model.Name)

								local badges = ""
								if inCounter then
									badges = badges .. " [COUNTER!]"
								end
								if isUnsensed and S.esp.showUnsensed then
									badges = badges .. " [HR/NO-CE]"
								end

								tag.line1.Text = ("%s (%dm)%s"):format(displayName, math.floor(dist + 0.5), badges)
								if inCounter then
									tag.line1.TextColor3 = Color3.fromRGB(255, 95, 85)
								elseif isUnsensed then
									tag.line1.TextColor3 = Color3.fromRGB(255, 210, 105)
								else
									tag.line1.TextColor3 = Color3.fromRGB(238, 242, 255)
								end

								local hpPct = math.floor((hum.Health / math.max(hum.MaxHealth, 1)) * 100 + 0.5)
								local posture = math.floor((tonumber(model:GetAttribute("Posture")) or 0) + 0.5)
								local wpn = tostring(model:GetAttribute("Weapon") or "Fist")
								tag.line2.Text = ("HP %d%% · Posture %d%% · %s"):format(hpPct, posture, wpn)
								if posture >= 85 then
									tag.line2.TextColor3 = Color3.fromRGB(255, 100, 90)
								elseif posture >= 65 then
									tag.line2.TextColor3 = Color3.fromRGB(255, 208, 120)
								else
									tag.line2.TextColor3 = Color3.fromRGB(185, 205, 230)
								end
								tag.gui.Enabled = true
							end
						end
					end
				end
			end
		end

		for m, entry in pairs(espTags) do
			if not seen[m] then
				if entry.gui then pcall(function() entry.gui:Destroy() end) end
				espTags[m] = nil
			end
		end
	end))
end
