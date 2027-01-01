-- ============================================================================
-- FLUFFY (CALAMITY) — 08 STAFF PROTECTION, MOVEMENT/TWEEN, QUEST ARROW & ESP
-- All visual layers live strictly inside gethui()/CoreGui (zero Workspace/PlayerGui edits).
-- ============================================================================
local Guards = {
	hopping = false,
}
ClientCtx.Guards = Guards

local Movement = {
	tweenActive      = false,
	farmDriving      = false,
	permaEvading     = false,
	tweenLabel       = "",
	tweenStatus      = "Idle",
	bossSummary      = "Scanning bosses...",
	bossDetailLines  = "Checking boss timers...",
	destinationNames = { "[Quest] Current Objective" },
	destinationMap   = {},
}
ClientCtx.Movement = Movement

ClientCtx.QuestState = {
	summary = "No active objective",
	count   = 0,
}

do (function()
	-- "Still there?": the game wants to know whether a person is playing, and pays nothing until somebody answers.
	-- Live v1353: ReplicatedStorage.Titan.Remotes.StillThere is a RemoteEvent. The server sends (lookup, wanted).
	-- The game's own client answers StillThere:FireServer(wanted) on F6/F7/F8 or the matching button; the gamepad
	-- path fires the wanted label itself. With S.guard.autoStill on, we answer it the same way after a short pause.
	-- Off: we never answer it, we make sure the player hears about it and the farm waits.
	local askedAt = nil
	local wantedLabel = nil
	local lastAnswerAt = 0
	local answerToken = 0

	local function stillRemote()
		local titan = ReplicatedStorage:FindFirstChild("Titan")
		local remotes = titan and titan:FindFirstChild("Remotes")
		local r = remotes and remotes:FindFirstChild("StillThere")
		if r and r:IsA("RemoteEvent") then return r end
		return nil
	end

	local function stillGui()
		local all = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		return all ~= nil and all:FindFirstChild("StillThere") or nil
	end

	local function wantedFromGui(gui)
		if not gui then return nil end
		for _, d in ipairs(gui:GetDescendants()) do
			if d:IsA("TextLabel") and d.Name == "Words" then
				local m = string.match(tostring(d.Text), "^Press (.-) to keep earning")
				if m and m ~= "" and m ~= "both sticks in together" then return m end
			end
		end
		return nil
	end

	local function answerStill(wanted)
		if type(wanted) ~= "string" or wanted == "" then return false end
		local remote = stillRemote()
		if not remote then return false end
		answerToken = answerToken + 1
		local token = answerToken
		lastAnswerAt = os.clock()
		task.delay(0.4 + math.random() * 0.5, function()
			if token ~= answerToken or not isAliveEpoch() or not S.guard.autoStill then return end
			if not stillGui() then return end
			pcall(function() remote:FireServer(wanted) end)
		end)
		return true
	end

	pcall(function()
		local remote = stillRemote()
		if remote then
			regConn(remote.OnClientEvent:Connect(function(lookup, wanted)
				if type(lookup) == "table" and type(wanted) == "string" then
					wantedLabel = wanted
					lastAnswerAt = 0
					if S.guard.autoStill and isAliveEpoch() then answerStill(wanted) end
				else
					wantedLabel = nil
					lastAnswerAt = 0
				end
			end))
		end
	end)

	function ClientCtx.PersonCheck()
		local gui = stillGui()
		if not gui then
			askedAt = nil
			wantedLabel = nil
			lastAnswerAt = 0
			return false
		end
		if S.guard.autoStill then
			if not wantedLabel then wantedLabel = wantedFromGui(gui) end
			if wantedLabel and os.clock() - lastAnswerAt > 2.5 then
				answerStill(wantedLabel)
			end
			return false
		end
		if not askedAt or os.clock() - askedAt > 30 then
			local first = askedAt == nil
			askedAt = os.clock()
			ClientCtx.notify("Still There?", "The game is checking for a player. Answer it on screen, the farm waits for you.", 25)
			pcall(function()
				local bell = Instance.new("Sound")
				bell.SoundId, bell.Volume, bell.PlayOnRemove = "rbxasset://sounds/electronicpingshort.wav", 2, true
				bell.Parent = game:GetService("SoundService")
				bell:Destroy()
			end)
			if first then ClientCtx.sendWebhook("Still There?", "The game is checking for a player. Open Roblox and answer it, the farm is paused.", 0xE26856) end
		end
		return true
	end

	local Lighting    = game:GetService("Lighting")
	local GameAdapter = ClientCtx.GameAdapter
	local ParryEngine = ClientCtx.ParryEngine
	local Minigames   = ClientCtx.Minigames

	local MissionMarkersMod = nil
	local MissionPickupMod = nil
	local StoryMod = nil
	local WallSweepMod = nil
	local FoodMod = nil
	local WeaponShopMod = nil
	local JournalMod = nil
	local BossWhereMod = nil
	pcall(function()
		local vis = ReplicatedStorage:FindFirstChild("Utilities")
			and ReplicatedStorage.Utilities:FindFirstChild("Visuals")
		if vis then
			if vis:FindFirstChild("MissionMarkers") then
				MissionMarkersMod = require(vis.MissionMarkers)
			end
			if vis:FindFirstChild("MissionPickup") then
				MissionPickupMod = require(vis.MissionPickup)
			end
		end
	end)
	pcall(function()
		local com = ReplicatedStorage:FindFirstChild("Utilities")
			and ReplicatedStorage.Utilities:FindFirstChild("Common")
		if com and com:FindFirstChild("WallSweep") then
			WallSweepMod = require(com.WallSweep)
		end
	end)
	pcall(function()
		local titan = ReplicatedStorage:FindFirstChild("Titan")
		if titan then
			if titan:FindFirstChild("Story") then StoryMod = require(titan.Story) end
			if titan:FindFirstChild("Food") then FoodMod = require(titan.Food) end
			if titan:FindFirstChild("WeaponShop") then WeaponShopMod = require(titan.WeaponShop) end
			if titan:FindFirstChild("Journal") then JournalMod = require(titan.Journal) end
			if titan:FindFirstChild("BossWhere") then BossWhereMod = require(titan.BossWhere) end
		end
	end)

	-- ========================================================================
	-- NATIVE CALAMITY ART DIRECTION (UIKit.luau + MomentumQTE + MissionMarkers.Art)
	-- ========================================================================
	local FONT_BOLD = Font.new("rbxasset://fonts/families/Sarpanch.json", Enum.FontWeight.Bold)
	local FONT_SEMI = Font.new("rbxasset://fonts/families/Sarpanch.json", Enum.FontWeight.SemiBold)

	local PAL = {
		Ink   = Color3.fromRGB(12, 11, 10),
		Plate = Color3.fromRGB(16, 15, 14),
		Bone  = Color3.fromRGB(246, 243, 236),
		Soft  = Color3.fromRGB(206, 200, 190),
		Dim   = Color3.fromRGB(176, 170, 160),
		Line  = Color3.fromRGB(222, 218, 210),
		Gold  = Color3.fromRGB(232, 200, 130),
		Ember = Color3.fromRGB(226, 104, 86),
		Slate = Color3.fromRGB(150, 192, 240),
		Curse = Color3.fromRGB(186, 152, 214),
		Sage  = Color3.fromRGB(164, 210, 176),
	}

	local MARKER_SHEET = "rbxassetid://93830898841247"
	local MARKER_RECTS = {
		pin        = { 0, 0, 21, 21 },
		pin_lit    = { 23, 0, 21, 21 },
		ico_talk   = { 46, 0, 15, 15 },
		ico_clue   = { 63, 0, 15, 15 },
		ico_curse  = { 80, 0, 15, 15 },
		ico_boss   = { 97, 0, 15, 15 },
		ico_onward = { 0, 23, 15, 15 },
		ico_seen   = { 68, 79, 15, 15 },
		ico_help   = { 85, 79, 15, 15 },
		ico_ally   = { 102, 79, 15, 15 },
		ico_exit   = { 0, 118, 15, 15 },
		ico_body   = { 17, 118, 15, 15 },
		ico_item   = { 34, 118, 15, 15 },
		up         = { 91, 23, 9, 8 },
		down       = { 102, 23, 9, 8 },
	}

	local KIND_TO_ICON = {
		boss     = "ico_boss",
		curse    = "ico_curse",
		presence = "ico_curse",
		clue     = "ico_clue",
		search   = "ico_clue",
		trail    = "ico_clue",
		seen     = "ico_seen",
		item     = "ico_item",
		body     = "ico_body",
		ally     = "ico_ally",
		help     = "ico_help",
		talk     = "ico_talk",
		offer    = "ico_talk",
		exit     = "ico_exit",
		onward   = "ico_onward",
	}

	local function applyMarkerRect(img, key)
		local r = MARKER_RECTS[key] or MARKER_RECTS.ico_onward
		img.Image = MARKER_SHEET
		img.ResampleMode = Enum.ResamplerMode.Pixelated
		img.ImageRectOffset = Vector2.new(r[1], r[2])
		img.ImageRectSize = Vector2.new(r[3], r[4])
	end

	local function addInkStroke(lbl, thickness, transparency)
		local st = Instance.new("UIStroke")
		st.Color = PAL.Ink
		st.Thickness = thickness or 1.6
		st.Transparency = transparency or 0.08
		st.LineJoinMode = Enum.LineJoinMode.Miter
		st.Parent = lbl
		return st
	end

	-- ========================================================================
	-- 0. UI CURSOR RESTORER (Defeats TitanCrosshair MouseIconEnabled = false)
	-- Renders a sub-pixel-accurate tactical pointer above CoreGui/gethui()
	-- AND unlocks ShiftLock/mouse-lock via Modal button ONLY while UI is open.
	-- ========================================================================
	local cursorGui, cursorModalBtn, cursorRoot
	local function ensureCursorOverlay()
		ClientCtx.elevateThread()
		if cursorGui and cursorGui.Parent then return cursorGui end
		cursorGui = Instance.new("ScreenGui")
		cursorGui.Name = "CalamityCursorOverlay"
		cursorGui.ResetOnSpawn = false
		cursorGui.IgnoreGuiInset = true
		cursorGui.DisplayOrder = 2147483645
		cursorGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		cursorGui:SetAttribute("FluffyOwner", "Calamity")
		cursorGui.Parent = ClientCtx.getOverlayParent()

		cursorModalBtn = Instance.new("TextButton")
		cursorModalBtn.Name = "ModalUnlock"
		cursorModalBtn.Size = UDim2.fromOffset(1, 1)
		cursorModalBtn.Position = UDim2.fromOffset(-10, -10)
		cursorModalBtn.BackgroundTransparency = 1
		cursorModalBtn.Text = ""
		cursorModalBtn.AutoButtonColor = false
		cursorModalBtn.Modal = true
		cursorModalBtn.Visible = false
		cursorModalBtn.Parent = cursorGui

		cursorRoot = Instance.new("ImageLabel")
		cursorRoot.Name = "Pointer"
		cursorRoot.Image = "rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png"
		cursorRoot.AnchorPoint = Vector2.new(0.5, 0.5)
		cursorRoot.Size = UDim2.fromOffset(64, 64)
		cursorRoot.BackgroundTransparency = 1
		cursorRoot.Active = false
		pcall(function() cursorRoot.Interactable = false end)
		cursorRoot.Visible = false
		cursorRoot.ZIndex = 100
		cursorRoot.Parent = cursorGui

		return cursorGui
	end

	-- ========================================================================
	-- 1. SERVER HOPPER & MODERATOR PROTECTION
	-- ========================================================================
	function Guards.serverHop()
		if Guards.hopping then return false end
		Guards.hopping = true
		ClientCtx.notify("Server Hop", "Finding a new public server...", 4)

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

			task.delay(6, function()
				Guards.hopping = false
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
		end)
		return true
	end

	-- Hop through the game's own server list, the only one that says which version a server runs. Returns what it is doing.
	-- maxVersion: the newest version we want, 0 for any
	local VISITED_FILE, vHop = "Fluffy/calamity/visited_servers.json", nil
	local function visitedServers()
		local ok, list = pcall(function() return HttpService:JSONDecode(readfile(VISITED_FILE)) end)
		local fresh = {}
		for job, at in pairs(ok and type(list) == "table" and list or {}) do
			if type(at) == "number" and os.time() - at < 420 then fresh[job] = at end -- most bosses are back after that
		end
		return fresh
	end
	function Guards.versionHop(maxVersion)
		local now = os.clock()
		if vHop then
			if now < vHop.till then return vHop.status end
			if vHop.conn then vHop.conn:Disconnect() end
			vHop = nil
		end
		local titan = ReplicatedStorage:FindFirstChild("Titan")
		local remotes = titan and titan:FindFirstChild("Remotes")
		local remote = remotes and remotes:FindFirstChild("Servers")
		if not remote then return "No server list here" end
		maxVersion = tonumber(maxVersion) or 0
		local hop = { status = "Looking for a server...", till = now + 12 }
		vHop = hop
		local queue, visited = nil, visitedServers()
		visited[game.JobId] = os.time() + (ClientCtx.getPingMs() > 250 and 3600 or 0) -- not back to a slow one for an hour

		local function joinNext()
			if not isAliveEpoch() or vHop ~= hop then return end
			local server = table.remove(queue, 1)
			if not server then
				hop.status, hop.till = "No free server found, trying again soon", os.clock() + 20
				return
			end
			hop.job, visited[server.Job] = server.Job, os.time()
			pcall(function()
				if not isfolder("Fluffy") then makefolder("Fluffy") end
				if not isfolder("Fluffy/calamity") then makefolder("Fluffy/calamity") end
				writefile(VISITED_FILE, HttpService:JSONEncode(visited))
			end)
			hop.status, hop.till = ("Joining a v%d server (%d/%d)"):format(server.Version, server.Players, server.Max), os.clock() + 30
			remote:FireServer("join", server.Job)
		end

		hop.conn = regConn(remote.OnClientEvent:Connect(function(kind, data)
			if vHop ~= hop or type(data) ~= "table" then return end
			if kind == "list" and not queue then
				queue = {}
				local mode, oldest
				for _, s in pairs(data.Servers or {}) do
					local version = tonumber(s.Version) or 0
					if s.Here then mode = s.Mode end
					if version > 0 then oldest = math.min(oldest or version, version) end
				end
				-- The last v1339 server closed in December 2026, and whoever still asks for one would wait forever
				if oldest and maxVersion > 0 and oldest > maxVersion then maxVersion, Guards.oldServersGone = 0, true end
				for _, s in pairs(data.Servers or {}) do
					local version, players = tonumber(s.Version) or 0, tonumber(s.Players) or 0
					if version > 0 and (maxVersion == 0 or version <= maxVersion) and not s.Private and not s.Here and not visited[s.Job]
						and players >= 1 and players < (tonumber(s.Max) or 25) - 1 and (mode == nil or s.Mode == mode)
					then
						queue[#queue + 1] = s
					end
				end
				table.sort(queue, function(a, b) return a.Players < b.Players end) -- fewer players, fewer bosses taken
				while #queue > 12 do table.remove(queue) end
				joinNext()
			elseif kind == "hop" and queue and (data.Kind == "refused" or data.Kind == "failed") then
				local why = tostring(data.Why)
				if why == "full" or why == "gone" or why == "failed" then -- the list lags behind, old servers close all the time
					hop.status, hop.till = "That server was " .. why .. ", next one...", os.clock() + 30
					task.delay(why == "gone" and 1.5 or 4, joinNext)
				else -- just out of a fight, or asked too soon: the server itself is fine
					visited[hop.job] = nil
					pcall(writefile, VISITED_FILE, HttpService:JSONEncode(visited))
					if why == "busy" then GameAdapter.unstick() end
					hop.status, hop.till = "Can't leave yet, trying again soon", os.clock() + (why == "busy" and 3 or 4)
				end
			end
		end))
		remote:FireServer("list")
		return hop.status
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
				ClientCtx.notify("Mod Protection", "Server is clear, resumed.", 3.5)
			end
			return
		end

		local action = S.guard.staffAction or "Pause"
		local joinedList = table.concat(names, ", ")
		if action == "Pause" then
			if not ClientCtx.StaffPaused then
				ClientCtx.StaffPaused = true
				GameAdapter.releaseBlock("staff_pause")
				if type(Movement.stopTween) == "function" then
					Movement.stopTween("Paused (Staff in server)")
				end
				if ClientCtx.Automation and type(ClientCtx.Automation.onStaffPause) == "function" then
					ClientCtx.Automation.onStaffPause()
				end
				ClientCtx.sendWebhook("Staff Alert", "Moderator joined: " .. joinedList .. " (paused).", 0xE26856)
				ClientCtx.notify("Mod Protection", "Moderator in server (" .. joinedList .. "), paused.", 6)
			end
		elseif action == "Hop" then
			ClientCtx.StaffPaused = true
			GameAdapter.releaseBlock("staff_hop")
			if type(Movement.stopTween) == "function" then
				Movement.stopTween("Switching servers")
			end
			if ClientCtx.Automation and type(ClientCtx.Automation.onStaffPause) == "function" then
				ClientCtx.Automation.onStaffPause()
			end
			ClientCtx.sendWebhook("Staff Hop", "Moderator joined: " .. joinedList .. " (switching server).", 0xE26856)
			ClientCtx.notify("Mod Protection", "Moderator detected (" .. joinedList .. "), switching server.", 6)
			Guards.serverHop()
		else
			ClientCtx.StaffPaused = false
			ClientCtx.notify("Staff Alert", "Moderator in server: " .. joinedList, 6)
		end
	end

	local function evaluatePlayerForStaff(plr)
		if not plr or plr == LocalPlayer then return end
		local uid = plr.UserId
		if STAFF_META.knownDevs[uid] then
			ClientCtx.ActiveStaff[uid] = plr.DisplayName
			Guards.refreshStaffAction()
			return
		end

		task.spawn(function()
			local ok, rank = pcall(plr.GetRankInGroup, plr, STAFF_META.groupId)
			if not isAliveEpoch() or not plr.Parent then return end
			if ok and type(rank) == "number" and rank >= STAFF_META.minStaffRank then
				ClientCtx.ActiveStaff[uid] = plr.DisplayName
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
	-- 2. ANTI-AFK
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
	-- 3. NATIVE TACTICAL STATUS BAR (SHARP 0PX CALAMITY HUD CARD)
	-- ========================================================================
	local hudGui, hudFrame, hudAccent, hudTitle, hudStats
	local function ensureStatusHud()
		ClientCtx.elevateThread()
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
		hudFrame.Size = UDim2.fromOffset(264, 48)
		hudFrame.Position = UDim2.new(0.5, -132, 0, 52)
		hudFrame.BackgroundColor3 = PAL.Ink
		hudFrame.BackgroundTransparency = 0.22
		hudFrame.BorderSizePixel = 0
		hudFrame.Active = true
		hudFrame.Parent = hudGui

		local stroke = Instance.new("UIStroke")
		stroke.Color = PAL.Line
		stroke.Thickness = 1
		stroke.Transparency = 0.62
		stroke.LineJoinMode = Enum.LineJoinMode.Miter
		stroke.Parent = hudFrame

		hudAccent = Instance.new("Frame")
		hudAccent.Name = "LeftRule"
		hudAccent.Size = UDim2.new(0, 2, 1, 0)
		hudAccent.BackgroundColor3 = PAL.Gold
		hudAccent.BorderSizePixel = 0
		hudAccent.Parent = hudFrame

		hudTitle = Instance.new("TextLabel")
		hudTitle.BackgroundTransparency = 1
		hudTitle.Position = UDim2.fromOffset(10, 5)
		hudTitle.Size = UDim2.new(1, -18, 0, 18)
		hudTitle.FontFace = FONT_BOLD
		hudTitle.TextSize = 13
		hudTitle.TextColor3 = PAL.Bone
		hudTitle.TextXAlignment = Enum.TextXAlignment.Left
		hudTitle.Text = "AUTO PARRY  //  READY"
		hudTitle.Parent = hudFrame
		addInkStroke(hudTitle, 1.5, 0.1)

		hudStats = Instance.new("TextLabel")
		hudStats.BackgroundTransparency = 1
		hudStats.Position = UDim2.fromOffset(10, 25)
		hudStats.Size = UDim2.new(1, -18, 0, 16)
		hudStats.FontFace = FONT_SEMI
		hudStats.TextSize = 11
		hudStats.TextColor3 = PAL.Dim
		hudStats.TextXAlignment = Enum.TextXAlignment.Left
		hudStats.Text = "PARRY 0   DODGE 0   CLASH 0"
		hudStats.Parent = hudFrame
		addInkStroke(hudStats, 1.3, 0.15)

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
	-- 4. QUEST ARROW & TRAIL NAVIGATOR (ZERO-HOOK LIVE QUEST/MISSION RESOLVER)
	-- ========================================================================
	local PRETTY_WEAPON = {
		SplitSoul     = "Split Soul",
		PlayfulCloud  = "Playful Cloud",
		InvertedSpear = "Inverted Spear",
		ThousandMiles = "Chain of 1000 Miles",
		DualPistols   = "Dual Pistols",
	}
	local function formatWeapon(w)
		if not w or w == "" then return "Fist" end
		return PRETTY_WEAPON[w] or w
	end

	local function vecFromArr(a)
		if type(a) == "table" and #a >= 3 then
			local x, y, z = tonumber(a[1]), tonumber(a[2]), tonumber(a[3])
			if x and y and z then return Vector3.new(x, y, z) end
		end
		return nil
	end

	local function getModelPos(inst)
		if not inst or not inst.Parent then return nil end
		if inst:IsA("BasePart") then return inst.Position end
		if inst:IsA("Attachment") then return inst.WorldPosition end
		if inst:IsA("Model") then
			local hrp = inst:FindFirstChild("HumanoidRootPart") or inst.PrimaryPart
			if hrp then return hrp.Position end
			local ok, cf = pcall(inst.GetPivot, inst)
			if ok and typeof(cf) == "CFrame" then return cf.Position end
		end
		return nil
	end

	local function findStoryPersonModel(personId)
		if type(personId) ~= "string" or personId == "" then return nil end
		local pInfo = StoryMod and StoryMod.People and StoryMod.People[personId]
		if pInfo and pInfo.Existing then
			for _, inst in ipairs(CollectionService:GetTagged(pInfo.Existing)) do
				if inst:IsDescendantOf(Workspace) and inst:IsA("Model") then
					return inst
				end
			end
		end
		local sp = Workspace:FindFirstChild("StoryPeople")
		if sp then
			local byName = pInfo and pInfo.Name and sp:FindFirstChild(pInfo.Name)
			if byName and byName:IsA("Model") then return byName end
			for _, ch in ipairs(sp:GetChildren()) do
				if ch:IsA("Model") and ch.Name:lower():find(personId:lower(), 1, true) then
					return ch
				end
			end
		end
		local sc = Workspace:FindFirstChild("StoryClient")
		if sc then
			local byId = sc:FindFirstChild("Person_" .. personId)
			if byId and byId:IsA("Model") then return byId end
		end
		return nil
	end

	local function findKaisenById(kId)
		local world = Workspace:FindFirstChild("World")
		local entities = world and world:FindFirstChild("Entities")
		if not entities then return nil end
		for _, m in ipairs(entities:GetChildren()) do
			if m:IsA("Model") then
				if tostring(m:GetAttribute("Kaisen") or "") == kId then
					return m
				end
				local hrp = m:FindFirstChild("HumanoidRootPart")
				local greet = hrp and hrp:FindFirstChild("KaisenGreet")
				if greet and tostring(greet:GetAttribute("Kaisen") or "") == kId then
					return m
				end
			end
		end
		return nil
	end

	local StoryHelper = {
		gatherCache   = {},
		gatherCacheAt = 0,
	}

	function StoryHelper.pointPos(markerName)
		if type(markerName) ~= "string" or markerName == "" then return nil end
		local titan = ReplicatedStorage:FindFirstChild("Titan")
		local stFolder = titan and titan:FindFirstChild("Story")
		local pts = stFolder and stFolder:FindFirstChild("Points")
		local ch = pts and pts:FindFirstChild(markerName)
		if ch then
			if ch:IsA("CFrameValue") then return ch.Value.Position end
			if ch:IsA("Vector3Value") then return ch.Value end
		end
		return nil
	end

	function StoryHelper.personPos(personId)
		if type(personId) ~= "string" or personId == "" then return nil, nil end
		local mdl = findStoryPersonModel(personId)
		local p = getModelPos(mdl)
		if p then return p, mdl end
		local pInfo = StoryMod and StoryMod.People and StoryMod.People[personId]
		if pInfo and type(pInfo.Marker) == "string" then
			return StoryHelper.pointPos(pInfo.Marker), nil
		end
		return nil, nil
	end

	function StoryHelper.regionAnchor(whereStr)
		if type(whereStr) ~= "string" or whereStr == "" then return nil end
		local wl = whereStr:lower()
		local titan = ReplicatedStorage:FindFirstChild("Titan")
		local neg = titan and titan:FindFirstChild("NegativityState")
		if neg then
			for _, pl in ipairs(neg:GetChildren()) do
				local nl = pl.Name:lower()
				if nl:find(wl, 1, true) or wl:find(nl, 1, true)
					or (wl:find("wood", 1, true) and (nl:find("wood", 1, true) or nl:find("forest", 1, true) or nl:find("kagenuma", 1, true)))
					or (wl:find("amber", 1, true) and (nl:find("amber", 1, true) or nl:find("kuchiba", 1, true)))
				then
					local anc = pl:GetAttribute("Anchor")
					if typeof(anc) == "Vector3" then return anc end
				end
			end
		end
		local stFolder = titan and titan:FindFirstChild("Story")
		local pts = stFolder and stFolder:FindFirstChild("Points")
		if pts then
			for _, pt in ipairs(pts:GetChildren()) do
				local nl = pt.Name:lower()
				if nl:find(wl, 1, true) or (wl:find("wood", 1, true) and (nl:find("wood", 1, true) or nl:find("forest", 1, true))) then
					if pt:IsA("CFrameValue") then return pt.Value.Position end
					if pt:IsA("Vector3Value") then return pt.Value end
				end
			end
		end
		return nil
	end

	function StoryHelper.refreshGatherCache(now)
		if (now - StoryHelper.gatherCacheAt) < 1.0 and #StoryHelper.gatherCache > 0 then
			return
		end
		StoryHelper.gatherCacheAt = now
		table.clear(StoryHelper.gatherCache)
		local mapFolder = Workspace:FindFirstChild("Map")
		if not mapFolder then return end
		for _, d in ipairs(mapFolder:GetDescendants()) do
			if d:IsA("ProximityPrompt") and d.Name == "Gather" then
				local p = getModelPos(d.Parent)
				if p then
					local gp = d.Parent and d.Parent.Parent
					StoryHelper.gatherCache[#StoryHelper.gatherCache + 1] = {
						prompt = d,
						pos    = p,
						act    = tostring(d.ActionText or ""):lower(),
						obj    = tostring(d.ObjectText or ""):lower(),
						gpName = gp and gp.Name:lower() or "",
					}
				end
			end
		end
	end

	function StoryHelper.findNearestGather(keywords, myPos, skipTable)
		local now = os.clock()
		StoryHelper.refreshGatherCache(now)
		local bestPr, bestPos, bestAct, bestDist = nil, nil, nil, math.huge
		for _, item in ipairs(StoryHelper.gatherCache) do
			local pr = item.prompt
			if pr and pr.Parent and pr.Enabled then
				local skipExp = skipTable and skipTable[pr]
				if not skipExp or now >= skipExp then
					local matched = false
					if not keywords or #keywords == 0 then
						matched = true
					else
						for _, kw in ipairs(keywords) do
							local kl = tostring(kw):lower()
							if item.act:find(kl, 1, true) or item.obj:find(kl, 1, true) or item.gpName:find(kl, 1, true)
								or (kl == "herb" and item.gpName:find("weed", 1, true))
								or (kl == "wood" and item.act:find("bamboo", 1, true))
							then
								matched = true
								break
							end
						end
					end
					if matched then
						local p = getModelPos(pr.Parent) or item.pos
						local d = (p - myPos).Magnitude
						if d < bestDist then
							bestDist = d
							bestPr = pr
							bestPos = p
							bestAct = pr.ActionText
						end
					end
				end
			end
		end
		return bestPr, bestPos, bestAct, bestDist
	end

	local MISSION_KIND_RANK = {
		boss     = 1,
		item     = 2,
		body     = 2,
		ally     = 2,
		help     = 2,
		curse    = 3,
		presence = 4,
		clue     = 5,
		search   = 5,
		seen     = 5,
		onward   = 6,
		exit     = 6,
		talk     = 7,
	}

	local KIND_COLORS = {
		boss   = PAL.Ember,
		curse  = PAL.Curse,
		clue   = PAL.Slate,
		search = PAL.Slate,
		trail  = PAL.Sage,
		item   = PAL.Gold,
		talk   = PAL.Gold,
		offer  = PAL.Bone,
		onward = PAL.Gold,
	}

	local cachedQuestBookRaw = nil
	local cachedQuestBook = nil
	local cachedGuideRaw = nil
	local cachedGuide = nil
	local cachedTrialRaw = nil
	local cachedTrial = nil

	local function getDecodedQuestBook()
		local raw = LocalPlayer:GetAttribute("QuestBook")
		if type(raw) ~= "string" or raw == "" then
			cachedQuestBookRaw, cachedQuestBook = nil, nil
			return nil
		end
		if raw ~= cachedQuestBookRaw then
			cachedQuestBookRaw = raw
			local ok, dec = pcall(HttpService.JSONDecode, HttpService, raw)
			cachedQuestBook = (ok and type(dec) == "table") and dec or nil
		end
		return cachedQuestBook
	end

	local function getDecodedGuideNext()
		local raw = LocalPlayer:GetAttribute("GuideNext")
		if type(raw) ~= "string" or raw == "" then
			cachedGuideRaw, cachedGuide = nil, nil
			return nil
		end
		if raw ~= cachedGuideRaw then
			cachedGuideRaw = raw
			local ok, dec = pcall(HttpService.JSONDecode, HttpService, raw)
			cachedGuide = (ok and type(dec) == "table") and dec or nil
		end
		return cachedGuide
	end

	local function getDecodedGradeTrial()
		local raw = LocalPlayer:GetAttribute("GradeTrial")
		if type(raw) ~= "string" or raw == "" then
			cachedTrialRaw, cachedTrial = nil, nil
			return nil
		end
		if raw ~= cachedTrialRaw then
			cachedTrialRaw = raw
			local ok, dec = pcall(HttpService.JSONDecode, HttpService, raw)
			cachedTrial = (ok and type(dec) == "table") and dec or nil
		end
		return cachedTrial
	end

	local activeQuestPins = {}   -- array of { pos, title, sub, kind, color, isPrimary }
	local activeTrailNodes = {}  -- array of Vector3 for 3D residue path

	-- onlyQuest limits the result to that one entry of the quest book
	local function resolveQuestTargets(myPos, modeOverride, onlyQuest)
		table.clear(activeQuestPins)
		table.clear(activeTrailNodes)

		local mode = modeOverride or S.quest.mode or "Active Quest & Mission"

		if onlyQuest then mode = "Active Quest & Mission" end

		-- 0. Waiting Mission Pickup Car (MissionPickup._cars -> exact Park.Position / PickupZone)
		if not onlyQuest and mode ~= "Nearby Quest Givers" and MissionPickupMod and type(MissionPickupMod._cars) == "table" then
			for _, car in pairs(MissionPickupMod._cars) do
				if type(car) == "table" and car.mine == true and not car.boardAt and not car.leaving and not car.gone then
					local parkPos = (car.pin and typeof(car.pin.base) == "Vector3" and car.pin.base)
						or (car.plan and typeof(car.plan.Park) == "CFrame" and car.plan.Park.Position)
					if parkPos then
						activeQuestPins[#activeQuestPins + 1] = {
							pos       = parkPos,
							title     = "Your Ride",
							sub       = "Step into pickup circle to depart",
							kind      = "onward",
							color     = KIND_COLORS.onward,
							isPrimary = true,
						}
						if mode ~= "All Active Quests" then
							return
						end
					end
				end
			end
		end

		-- 1. Active Mission / Dungeon Targets (MissionMarkers.State().targets — verified v1301 schema)
		if not onlyQuest and mode ~= "Nearby Quest Givers" and MissionMarkersMod and type(MissionMarkersMod.State) == "function" then
			local okSt, st = pcall(MissionMarkersMod.State)
			if okSt and type(st) == "table" and st.on == true and type(st.targets) == "table" then
				local missionCandidates = {}
				for _, t in ipairs(st.targets) do
					if type(t) == "table" and typeof(t.at) == "Vector3" and t.own == true then
						local kind = tostring(t.kind or "onward")
						missionCandidates[#missionCandidates + 1] = {
							pos     = t.at,
							title   = tostring((t.name and t.name ~= "" and t.name) or st.job or "Mission Target"),
							sub     = tostring((t.sub and t.sub ~= "" and t.sub) or kind:gsub("^%l", string.upper)),
							kind    = kind,
							tracked = (t.tracked == true),
							rank    = MISSION_KIND_RANK[kind] or 8,
							dist    = (t.at - myPos).Magnitude,
							color   = KIND_COLORS[kind] or KIND_COLORS.onward,
						}
					end
				end
				table.sort(missionCandidates, function(a, b)
					if a.tracked ~= b.tracked then return a.tracked end
					if a.rank ~= b.rank then return a.rank < b.rank end
					return a.dist < b.dist
				end)
				for i = 1, math.min(#missionCandidates, 4) do
					local c = missionCandidates[i]
					c.isPrimary = (#activeQuestPins == 0 and i == 1)
					activeQuestPins[#activeQuestPins + 1] = c
				end
				if #activeQuestPins > 0 and mode ~= "All Active Quests" then
					return
				end
			end
		end

		-- 1b. Active Clan Work objective / residue trail (PlayerScripts/ClanWork.luau)
		if not onlyQuest and mode ~= "Nearby Quest Givers" and LocalPlayer:GetAttribute("ClanJob") ~= nil then
			local clanExtra = MissionMarkersMod and type(MissionMarkersMod.Extra) == "table" and MissionMarkersMod.Extra["clan_work"] or nil
			local cPos = clanExtra and (getModelPos(clanExtra.model) or (typeof(clanExtra.base) == "Vector3" and clanExtra.base)) or nil
			if not cPos then
				local rawTrail = LocalPlayer:GetAttribute("ClanJobTrail")
				if type(rawTrail) == "string" and rawTrail ~= "" then
					local okT, pts = pcall(HttpService.JSONDecode, HttpService, rawTrail)
					local marks = okT and type(pts) == "table" and pts.marks
					if type(marks) == "table" and #marks > 0 then
						cPos = vecFromArr(marks[#marks])
					end
				end
			end
			if cPos then
				local kind = (clanExtra and tostring(clanExtra.kind or "search")) or "search"
				activeQuestPins[#activeQuestPins + 1] = {
					pos       = cPos,
					title     = tostring((clanExtra and clanExtra.name) or "Clan Work"),
					sub       = tostring((clanExtra and clanExtra.sub) or "Active clan task"),
					kind      = kind,
					color     = KIND_COLORS[kind] or KIND_COLORS.search,
					isPrimary = (#activeQuestPins == 0),
				}
				if mode ~= "All Active Quests" then
					return
				end
			end
		end

		-- 2. Carry Objectives owned by LocalPlayer
		local storyCarry = Workspace:FindFirstChild("StoryCarry")
		if mode ~= "Nearby Quest Givers" and storyCarry then
			for _, ch in ipairs(storyCarry:GetChildren()) do
				if ch:GetAttribute("StoryOwner") == LocalPlayer.UserId then
					local g = ch:GetAttribute("Ground")
					local cPos = (typeof(g) == "Vector3" and g) or getModelPos(ch)
					if cPos then
						activeQuestPins[#activeQuestPins + 1] = {
							pos       = cPos,
							title     = "Quest Item",
							sub       = "Pick up & carry objective",
							kind      = "item",
							color     = KIND_COLORS.item,
							isPrimary = (#activeQuestPins == 0),
						}
					end
				end
			end
		end

		local book = getDecodedQuestBook()
		local trackedId = tostring(LocalPlayer:GetAttribute("Quest") or (book and book.t) or "")

		-- 3. Nearby Quest Givers Mode
		if mode == "Nearby Quest Givers" then
			local offers = {}
			if book and type(book.o) == "table" then
				for _, pid in ipairs(book.o) do
					local mdl = findStoryPersonModel(tostring(pid))
					local pos = getModelPos(mdl)
					if pos then
						local pInfo = StoryMod and StoryMod.People and StoryMod.People[pid]
						offers[#offers + 1] = {
							pos   = pos,
							title = tostring((pInfo and pInfo.Name) or pid),
							sub   = "Available Quest",
							kind  = "offer",
							dist  = (pos - myPos).Magnitude,
							color = KIND_COLORS.offer,
						}
					end
				end
			end
			local gn = getDecodedGuideNext()
			for _, g in ipairs(gn or {}) do
				local gid = tostring(g.Id or "")
				if gid:sub(1, 11) == "questoffer_" or gid:sub(1, 9) == "questfar_" then
					local pPos = vecFromArr(g.Pin)
					if pPos then
						offers[#offers + 1] = {
							pos   = pPos,
							title = tostring(g.PinName or g.Text or "Quest Giver"),
							sub   = tostring(g.Sub or "Available Quest"),
							kind  = "offer",
							dist  = (pPos - myPos).Magnitude,
							color = KIND_COLORS.offer,
						}
					end
				end
			end
			table.sort(offers, function(a, b) return a.dist < b.dist end)
			for i = 1, math.min(#offers, 5) do
				offers[i].isPrimary = (i == 1)
				activeQuestPins[#activeQuestPins + 1] = offers[i]
			end
			return
		end

		-- 4. Accepted Quests from QuestBook (Direct Pins, Residue Trails, Search Props, Spawns, Kagemura)
		if book and type(book.q) == "table" then
			local orderedQuests = {}
			for _, q in ipairs(book.q) do
				if type(q) == "table" and (not onlyQuest or q.id == onlyQuest) then
					local isTracked = (tostring(q.id or "") == trackedId)
					if mode ~= "Tracked Quest Only" or isTracked or trackedId == "" then
						orderedQuests[#orderedQuests + 1] = { q = q, tracked = isTracked }
					end
				end
			end
			table.sort(orderedQuests, function(a, b)
				if a.tracked ~= b.tracked then return a.tracked end
				return false
			end)

			for idx, entry in ipairs(orderedQuests) do
				local q = entry.q
				local qTitle = tostring(q.ti or "Quest")
				local stepText = ""
				if type(q.rows) == "table" then
					for _, r in ipairs(q.rows) do
						if type(r) == "table" and not r.Done and type(r.Text) == "string" and r.Text ~= "" then
							stepText = r.Text
							break
						end
					end
				end
				if stepText == "" then
					stepText = tostring((type(q.p) == "table" and q.p.n) or q.w or q.li or "Objective")
				end

				local resolvedPos = nil
				local resolvedKind = tostring(q.k or "onward")
				local resolvedSub = stepText
				local resolvedPersonId = (type(q.p) == "table" and type(q.p.m) == "string") and q.p.m or nil
				local resolvedGatherPrompt = nil
				local qDef = StoryMod and StoryMod.Quests and StoryMod.Quests[q.id] or nil
				local giverId = (qDef and type(qDef.Giver) == "string") and qDef.Giver or nil

				-- A. Residue / Footprint Trail Quest (q.tr)
				if type(q.tr) == "table" and #q.tr > 0 then
					local pts = {}
					for _, node in ipairs(q.tr) do
						local v = vecFromArr(node)
						if v then pts[#pts + 1] = v end
					end
					if #pts > 0 then
						local closestIdx, closestDist = 1, math.huge
						for i, pt in ipairs(pts) do
							local d = (pt - myPos).Magnitude
							if d < closestDist then
								closestDist = d
								closestIdx = i
							end
						end
						local targetIdx
						if closestDist > 55 and closestIdx == 1 then
							targetIdx = 1
						elseif closestDist <= 18 then
							targetIdx = math.min(#pts, closestIdx + 2)
						else
							targetIdx = math.min(#pts, closestIdx + 1)
						end
						resolvedPos = pts[targetIdx]
						resolvedKind = "trail"
						resolvedSub = ("%s (Trail %d/%d)"):format(stepText, targetIdx, #pts)

						if #activeQuestPins == 0 and S.quest.showTrail then
							local startNode = math.max(1, targetIdx - 1)
							for i = startNode, math.min(#pts, startNode + 18) do
								activeTrailNodes[#activeTrailNodes + 1] = pts[i]
							end
							if pts[#pts] and activeTrailNodes[#activeTrailNodes] ~= pts[#pts] then
								activeTrailNodes[#activeTrailNodes + 1] = pts[#pts]
							end
						end
					end
				end

				-- B. Direct Pin / NPC (q.p) — preserves semantic step kind (veil, lower, hold, curse, lurk, talk, report, go, stay, boss, take)
				if not resolvedPos and type(q.p) == "table" then
					local npcPos = resolvedPersonId and StoryHelper.personPos(resolvedPersonId) or nil
					resolvedPos = npcPos or vecFromArr(q.p.a)
					local stepK = tostring(q.k or "")
					if stepK ~= "" then
						resolvedKind = stepK
					else
						resolvedKind = tostring(q.p.k or "onward")
					end
					if type(q.p.n) == "string" and q.p.n ~= "" then
						resolvedSub = q.p.n
					end
				end

				-- C. Search Prop (q.pr)
				if not resolvedPos and type(q.pr) == "table" then
					resolvedPos = vecFromArr(q.pr.a)
					resolvedKind = "search"
					resolvedSub = tostring(q.pr.pt or "Search area") .. " · " .. stepText
				end

				-- D. Spawned Encounter / People (q.sp)
				if not resolvedPos and type(q.sp) == "table" then
					resolvedPos = vecFromArr(q.sp.a)
					resolvedKind = (q.k == "curse" or q.k == "lurk" or q.k == "hold" or q.k == "boss") and q.k or "talk"
				end

				-- E. Kagemura Black Market objective (q.kg)
				if not resolvedPos and q.kg == true then
					resolvedPos = StoryHelper.personPos("kagemura")
					resolvedPersonId = "kagemura"
					resolvedKind = "talk"
					resolvedSub = "Talk to Kagemura (Black Market)"
				end

				-- F. Gather / Bring Material Quests (Short on Stock: Mushrooms/Herbs, Wood, Bamboo, Stone, Ice)
				if not resolvedPos and (q.k == "bring" or q.s == "gather") then
					local needWords = {}
					local progressParts = {}
					local allRowsDone = true
					if type(q.rows) == "table" and #q.rows > 0 then
						for _, r in ipairs(q.rows) do
							if type(r) == "table" and not r.Done then
								allRowsDone = false
								local rt = tostring(r.Text or ""):lower()
								if rt:find("mushroom", 1, true) then needWords[#needWords + 1] = "mushroom" end
								if rt:find("herb", 1, true) then needWords[#needWords + 1] = "herb" end
								if rt:find("bamboo", 1, true) then needWords[#needWords + 1] = "bamboo" end
								if rt:find("stone", 1, true) or rt:find("rock", 1, true) then needWords[#needWords + 1] = "stone" end
								if rt:find("ice", 1, true) then needWords[#needWords + 1] = "ice" end
								if rt:find("wood", 1, true) then needWords[#needWords + 1] = "wood" end
								progressParts[#progressParts + 1] = ("%s %d/%d"):format(tostring(r.Text or "Item"), tonumber(r.Count) or 0, tonumber(r.Of) or 1)
							end
						end
					end
					if not allRowsDone then
						local gPr, gPos, gAct = StoryHelper.findNearestGather(needWords, myPos, nil)
						if gPr and gPos then
							resolvedPos = gPos
							resolvedKind = "gather"
							resolvedGatherPrompt = gPr
							resolvedSub = (gAct and gAct ~= "" and gAct or "Gather") .. " · " .. table.concat(progressParts, ", ")
						else
							resolvedPos = StoryHelper.regionAnchor(q.w) or (giverId and StoryHelper.personPos(giverId))
							resolvedKind = "gather_stream"
							resolvedSub = "Go to " .. tostring(q.w or "woods") .. " · " .. table.concat(progressParts, ", ")
						end
					elseif giverId then
						resolvedPos = StoryHelper.personPos(giverId)
						resolvedPersonId = giverId
						resolvedKind = "report"
						resolvedSub = "Return to " .. tostring((StoryMod and StoryMod.People and StoryMod.People[giverId] and StoryMod.People[giverId].Name) or giverId)
					end
				end

				-- G. Fallback for Talk / Report / Hunt / Raid / Go / Stay / Curse without inline coordinates
				if not resolvedPos then
					if q.k == "raid" then
						resolvedPos = myPos
						resolvedKind = "raid"
						resolvedSub = stepText
					elseif (q.k == "report" or q.k == "talk") and giverId then
						resolvedPos = StoryHelper.personPos(giverId)
						resolvedPersonId = giverId
						resolvedKind = tostring(q.k)
					else
						resolvedPos = StoryHelper.regionAnchor(q.w) or (giverId and StoryHelper.personPos(giverId))
					end
				end

				if resolvedPos then
					activeQuestPins[#activeQuestPins + 1] = {
						pos          = resolvedPos,
						title        = qTitle,
						sub          = resolvedSub,
						kind         = resolvedKind,
						color        = KIND_COLORS[resolvedKind] or KIND_COLORS.onward,
						isPrimary    = (#activeQuestPins == 0),
						qData        = q,
						personId     = resolvedPersonId or giverId,
						gatherPrompt = resolvedGatherPrompt,
					}
					if mode ~= "All Active Quests" then
						return
					end
				end
			end
		end

		if onlyQuest or (#activeQuestPins > 0 and mode ~= "All Active Quests") then
			return
		end

		-- 5. Fallback / Guide Objectives (GradeTrial, GuideNext & MissionMarkers.Extra: Vouch, Gojo, Shrine, SensePlace)
		if mode ~= "Tracked Quest Only" then
			local trial = (LocalPlayer:GetAttribute("MissionCover") ~= true) and getDecodedGradeTrial() or nil
			if trial and type(trial.Pin) == "table" and #trial.Pin == 3 then
				local tPos = vecFromArr(trial.Pin)
				if tPos then
					local kind = type(trial.PinKind) == "string" and trial.PinKind or "search"
					activeQuestPins[#activeQuestPins + 1] = {
						pos       = tPos,
						title     = type(trial.PinName) == "string" and trial.PinName or "Grade Promotion Trial",
						sub       = type(trial.PinSub) == "string" and trial.PinSub or "Complete your next Grade trial",
						kind      = kind,
						color     = KIND_COLORS[kind] or KIND_COLORS.onward,
						isPrimary = (#activeQuestPins == 0),
					}
					if mode ~= "All Active Quests" then
						return
					end
				end
			end

			local gn = getDecodedGuideNext()
			for _, g in ipairs(gn or {}) do
				if type(g) == "table" then
					local gid = tostring(g.Id or "")
					local isOffer = (gid:sub(1, 11) == "questoffer_" or gid:sub(1, 9) == "questfar_")
					if not isOffer then
						local pPos = nil
						if type(g.PinModel) == "string" then
							if g.PinModel == "gojo" then
								pPos = getModelPos(findStoryPersonModel("gojo"))
							elseif g.PinModel:sub(1, 7) == "kaisen:" then
								pPos = getModelPos(findKaisenById(g.PinModel:sub(8)))
							end
						end
						if not pPos and type(g.SensePlace) == "string" then
							local titan = ReplicatedStorage:FindFirstChild("Titan")
							local neg = titan and titan:FindFirstChild("NegativityState")
							local pl = neg and neg:FindFirstChild(g.SensePlace)
							local anc = pl and pl:GetAttribute("Anchor")
							if typeof(anc) == "Vector3" then pPos = anc end
						end
						if not pPos then
							pPos = vecFromArr(g.Pin)
						end
						if pPos then
							local kind = tostring(g.PinKind or "onward")
							activeQuestPins[#activeQuestPins + 1] = {
								pos       = pPos,
								title     = tostring(g.PinName or g.Text or "Next Objective"),
								sub       = tostring(g.Sub or ""),
								kind      = kind,
								color     = KIND_COLORS[kind] or KIND_COLORS.onward,
								isPrimary = (#activeQuestPins == 0),
							}
							if mode ~= "All Active Quests" then
								return
							end
						end
					end
				end
			end

			if #activeQuestPins == 0 and MissionMarkersMod and type(MissionMarkersMod.Extra) == "table" then
				for k, ex in pairs(MissionMarkersMod.Extra) do
					if type(ex) == "table" and not tostring(k):find("offer", 1, true) then
						local pPos = getModelPos(ex.model) or (typeof(ex.base) == "Vector3" and ex.base) or (typeof(ex.anchor) == "Vector3" and ex.anchor)
						if pPos then
							local kind = tostring(ex.kind or "onward")
							activeQuestPins[#activeQuestPins + 1] = {
								pos       = pPos,
								title     = tostring(ex.name or "Objective"),
								sub       = tostring(ex.sub or ""),
								kind      = kind,
								color     = KIND_COLORS[kind] or KIND_COLORS.onward,
								isPrimary = true,
							}
							break
						end
					end
				end
			end
		end
	end

	-- Quest Arrow UI & 3D World Beacon Adornments (Native CALAMITY MissionMarkers.Art + Sarpanch)
	local questGui, arrowRoot, arrowChevronL, arrowChevronR, arrowTail, arrowCard, arrowRule, arrowTitle, arrowSub
	local questPinCards = {}
	local questWorldFolder = nil
	local beaconAdorn = nil
	local beaconRingAdorn = nil
	local trailAdorns = {}

	local function ensureQuestOverlay()
		ClientCtx.elevateThread()
		if questGui and questGui.Parent then
			if not questWorldFolder or not questWorldFolder.Parent then
				questWorldFolder = Instance.new("Folder")
				questWorldFolder.Name = "CalamityQuestWorld"
				questWorldFolder:SetAttribute("FluffyOwner", "Calamity")
				questWorldFolder.Parent = ClientCtx.get3dOverlayParent()
			end
			return
		end
		local parent = ClientCtx.getOverlayParent()

		questGui = Instance.new("ScreenGui")
		questGui.Name = "CalamityQuestOverlay"
		questGui.ResetOnSpawn = false
		questGui.IgnoreGuiInset = true
		questGui.DisplayOrder = 145
		questGui:SetAttribute("FluffyOwner", "Calamity")
		questGui.Parent = parent

		-- Razor-sharp 0px tactical directional reticle (no rounded capsule bars)
		arrowRoot = Instance.new("Frame")
		arrowRoot.Name = "CompassArrow"
		arrowRoot.Size = UDim2.fromOffset(32, 32)
		arrowRoot.AnchorPoint = Vector2.new(0.5, 0.5)
		arrowRoot.BackgroundTransparency = 1
		arrowRoot.Visible = false
		arrowRoot.ZIndex = 10
		arrowRoot.Parent = questGui

		arrowChevronL = Instance.new("Frame")
		arrowChevronL.Size = UDim2.fromOffset(2, 14)
		arrowChevronL.AnchorPoint = Vector2.new(0.5, 0.5)
		arrowChevronL.Position = UDim2.fromOffset(12, 12)
		arrowChevronL.Rotation = 32
		arrowChevronL.BackgroundColor3 = PAL.Gold
		arrowChevronL.BorderSizePixel = 0
		arrowChevronL.ZIndex = 12
		arrowChevronL.Parent = arrowRoot
		local stL = Instance.new("UIStroke", arrowChevronL)
		stL.Color = PAL.Ink
		stL.Thickness = 1.4
		stL.LineJoinMode = Enum.LineJoinMode.Miter

		arrowChevronR = Instance.new("Frame")
		arrowChevronR.Size = UDim2.fromOffset(2, 14)
		arrowChevronR.AnchorPoint = Vector2.new(0.5, 0.5)
		arrowChevronR.Position = UDim2.fromOffset(20, 12)
		arrowChevronR.Rotation = -32
		arrowChevronR.BackgroundColor3 = PAL.Gold
		arrowChevronR.BorderSizePixel = 0
		arrowChevronR.ZIndex = 12
		arrowChevronR.Parent = arrowRoot
		local stR = Instance.new("UIStroke", arrowChevronR)
		stR.Color = PAL.Ink
		stR.Thickness = 1.4
		stR.LineJoinMode = Enum.LineJoinMode.Miter

		arrowTail = Instance.new("Frame")
		arrowTail.Size = UDim2.fromOffset(4, 4)
		arrowTail.AnchorPoint = Vector2.new(0.5, 0.5)
		arrowTail.Position = UDim2.fromOffset(16, 18)
		arrowTail.Rotation = 45
		arrowTail.BackgroundColor3 = PAL.Bone
		arrowTail.BorderSizePixel = 0
		arrowTail.ZIndex = 11
		arrowTail.Parent = arrowRoot
		local stT = Instance.new("UIStroke", arrowTail)
		stT.Color = PAL.Ink
		stT.Thickness = 1.2
		stT.LineJoinMode = Enum.LineJoinMode.Miter

		-- Minimalist flat readout plate with 2px left rule (0px corners, Sarpanch font)
		arrowCard = Instance.new("Frame")
		arrowCard.Name = "QuestReadout"
		arrowCard.Size = UDim2.fromOffset(224, 36)
		arrowCard.AnchorPoint = Vector2.new(0.5, 0.5)
		arrowCard.BackgroundColor3 = PAL.Ink
		arrowCard.BackgroundTransparency = 0.28
		arrowCard.BorderSizePixel = 0
		arrowCard.Visible = false
		arrowCard.ZIndex = 10
		arrowCard.Parent = questGui

		local cardEdge = Instance.new("UIStroke", arrowCard)
		cardEdge.Color = PAL.Line
		cardEdge.Thickness = 1
		cardEdge.Transparency = 0.68
		cardEdge.LineJoinMode = Enum.LineJoinMode.Miter

		arrowRule = Instance.new("Frame")
		arrowRule.Name = "LeftRule"
		arrowRule.Size = UDim2.new(0, 2, 1, 0)
		arrowRule.BackgroundColor3 = PAL.Gold
		arrowRule.BorderSizePixel = 0
		arrowRule.ZIndex = 11
		arrowRule.Parent = arrowCard

		arrowTitle = Instance.new("TextLabel")
		arrowTitle.BackgroundTransparency = 1
		arrowTitle.Position = UDim2.fromOffset(9, 2)
		arrowTitle.Size = UDim2.new(1, -14, 0, 16)
		arrowTitle.FontFace = FONT_BOLD
		arrowTitle.TextSize = 12
		arrowTitle.TextColor3 = PAL.Bone
		arrowTitle.TextXAlignment = Enum.TextXAlignment.Left
		arrowTitle.TextTruncate = Enum.TextTruncate.AtEnd
		arrowTitle.ZIndex = 11
		arrowTitle.Parent = arrowCard
		addInkStroke(arrowTitle, 1.5, 0.1)

		arrowSub = Instance.new("TextLabel")
		arrowSub.BackgroundTransparency = 1
		arrowSub.Position = UDim2.fromOffset(9, 18)
		arrowSub.Size = UDim2.new(1, -14, 0, 14)
		arrowSub.FontFace = FONT_SEMI
		arrowSub.TextSize = 11
		arrowSub.TextColor3 = PAL.Dim
		arrowSub.TextXAlignment = Enum.TextXAlignment.Left
		arrowSub.TextTruncate = Enum.TextTruncate.AtEnd
		arrowSub.ZIndex = 11
		arrowSub.Parent = arrowCard
		addInkStroke(arrowSub, 1.3, 0.15)

		questWorldFolder = Instance.new("Folder")
		questWorldFolder.Name = "CalamityQuestWorld"
		questWorldFolder:SetAttribute("FluffyOwner", "Calamity")
		questWorldFolder.Parent = ClientCtx.get3dOverlayParent()
	end

	local function getQuestPinCard(idx)
		local slot = questPinCards[idx]
		if slot and slot.root and slot.root.Parent then return slot end

		local root = Instance.new("Frame")
		root.Name = "WorldPin" .. idx
		root.Size = UDim2.fromOffset(210, 62)
		root.AnchorPoint = Vector2.new(0.5, 1)
		root.BackgroundTransparency = 1
		root.Visible = false
		root.ZIndex = 8
		root.Parent = questGui

		-- Native CALAMITY pixel-art pin frame & icon from MissionMarkers/Art.luau
		local pinImg = Instance.new("ImageLabel")
		pinImg.Name = "PinFrame"
		pinImg.BackgroundTransparency = 1
		pinImg.AnchorPoint = Vector2.new(0.5, 1)
		pinImg.Position = UDim2.new(0.5, 0, 1, 0)
		pinImg.Size = UDim2.fromOffset(30, 30)
		applyMarkerRect(pinImg, "pin_lit")
		pinImg.ZIndex = 9
		pinImg.Parent = root

		local icoImg = Instance.new("ImageLabel")
		icoImg.Name = "PinIcon"
		icoImg.BackgroundTransparency = 1
		icoImg.AnchorPoint = Vector2.new(0.5, 0.5)
		icoImg.Position = UDim2.fromScale(0.5, 0.46)
		icoImg.Size = UDim2.fromOffset(16, 16)
		applyMarkerRect(icoImg, "ico_onward")
		icoImg.ZIndex = 10
		icoImg.Parent = pinImg

		local elevImg = Instance.new("ImageLabel")
		elevImg.Name = "ElevSprite"
		elevImg.BackgroundTransparency = 1
		elevImg.AnchorPoint = Vector2.new(0, 0.5)
		elevImg.Position = UDim2.new(1, 3, 0.45, 0)
		elevImg.Size = UDim2.fromOffset(9, 8)
		applyMarkerRect(elevImg, "up")
		elevImg.Visible = false
		elevImg.ZIndex = 10
		elevImg.Parent = pinImg

		local title = Instance.new("TextLabel")
		title.BackgroundTransparency = 1
		title.Position = UDim2.fromOffset(0, 0)
		title.Size = UDim2.new(1, 0, 0, 16)
		title.FontFace = FONT_BOLD
		title.TextSize = 12
		title.TextColor3 = PAL.Bone
		title.ZIndex = 9
		title.Parent = root
		addInkStroke(title, 1.6, 0.08)

		local sub = Instance.new("TextLabel")
		sub.BackgroundTransparency = 1
		sub.Position = UDim2.fromOffset(0, 15)
		sub.Size = UDim2.new(1, 0, 0, 14)
		sub.FontFace = FONT_SEMI
		sub.TextSize = 11
		sub.TextColor3 = PAL.Dim
		sub.ZIndex = 9
		sub.Parent = root
		addInkStroke(sub, 1.4, 0.12)

		slot = { root = root, pinImg = pinImg, icoImg = icoImg, elevImg = elevImg, title = title, sub = sub }
		questPinCards[idx] = slot
		return slot
	end

	local function hideAllQuestVisuals()
		if arrowRoot then arrowRoot.Visible = false end
		if arrowCard then arrowCard.Visible = false end
		for _, s in ipairs(questPinCards) do
			if s.root then s.root.Visible = false end
		end
		if beaconAdorn then beaconAdorn.Visible = false end
		if beaconRingAdorn then beaconRingAdorn.Visible = false end
		for _, a in ipairs(trailAdorns) do
			if a then a.Visible = false end
		end
	end

	-- ========================================================================
	-- 5. TACTICAL CALAMITY-NATIVE 2D L-BRACKET + CHAMS ESP (ZERO AI CLUTTER)
	-- ========================================================================
	local espGui = nil
	local chamsFolder = nil
	local espSlots = {}       -- pooled 2D viewport HUD slots
	local chamsPool = {}      -- pooled Highlight instances in CoreGui
	local trackedTargets = {} -- refreshed at 4 Hz

	local ESP_COLORS = {
		player   = PAL.Bone,
		boss     = PAL.Ember,
		sorcerer = PAL.Slate,
		curse    = PAL.Curse,
		npc      = PAL.Gold,
		loot     = PAL.Sage,
		drop     = PAL.Gold,
		shrine   = PAL.Slate,
	}

	-- ========================================================================
	-- 4B. WORLD / SHOPKEEPER / BROKER / STORY CATALOG & SPEED-CAPPED MOVEMENT
	-- Verified PlaceVersion 1295/1297 Limits:
	--   Fly <= 95 studs/s, Tween <= 92 studs/s (Nue Fast ceiling = 96.2 studs/s)
	--   Walk Boost <= 65 studs/s (Controller overwrites WalkSpeed on PreRender)
	--   Zero BodyMovers inserted (FloatFree.luau safe), Velocity.Y >= 0 (FallDamage.luau safe)
	-- ========================================================================
	local KAISEN_GRADES = { "Grade 4", "Grade 3", "Grade 2", "Semi-Grade 1", "Grade 1", "Special Grade" }

	local function formatShortGrade(g)
		if type(g) == "number" then
			g = KAISEN_GRADES[g]
		end
		if type(g) ~= "string" or g == "" then return nil end
		local low = g:lower()
		if low:find("special", 1, true) then return "SPECIAL" end
		if low:find("semi", 1, true) then return "SEMI-G1" end
		local num = g:match("(%d)")
		if num then return "G" .. num end
		return g:upper()
	end

	local function followWorkspacePath(pathList)
		local cur = Workspace
		for _, seg in ipairs(pathList) do
			cur = cur and cur:FindFirstChild(seg)
		end
		if not cur then return nil end
		if cur:IsA("Attachment") then return cur.WorldPosition end
		if cur:IsA("BasePart") then return cur.Position end
		return getModelPos(cur)
	end

	local function isLocalInCombat(ch)
		local beh = GameAdapter.getLocalBehavior()
		if beh then
			local ok, res = pcall(function() return beh:GetBehavior("InCombat") end)
			if ok and res ~= nil then
				if (ch and ch:GetAttribute("Sparring")) or LocalPlayer:GetAttribute("Sparring") then
					return false
				end
				return true
			end
		end
		return false
	end

	local cachedWorldPoints = {}
	local lastWorldPointsAt = 0

	function Movement.collectWorldPoints(myPos, forceRefresh)
		local now = os.clock()
		if not forceRefresh and (now - lastWorldPointsAt) < 1.2 and #cachedWorldPoints > 0 then
			return cachedWorldPoints
		end
		lastWorldPointsAt = now
		table.clear(cachedWorldPoints)

		local refPos = myPos or Vector3.zero
		local dedup = {}
		local function addPoint(order, label, espName, espRole, pos, liveFn, showInEsp)
			if typeof(pos) ~= "Vector3" then return end
			for _, ex in ipairs(dedup) do
				if ex.espRole == espRole and (ex.pos - pos).Magnitude < 26 then
					return
				end
			end
			local entry = {
				order     = order,
				label     = label,
				espName   = espName,
				espRole   = espRole,
				pos       = pos,
				liveFn    = liveFn,
				showInEsp = (showInEsp ~= false),
				dist      = (pos - refPos).Magnitude,
			}
			dedup[#dedup + 1] = entry
			cachedWorldPoints[#cachedWorldPoints + 1] = entry
		end

		-- 1. Black Market Broker (Kagemura)
		do
			local bmPos, bmModel = nil, nil
			for _, inst in ipairs(CollectionService:GetTagged("BM_Vendor")) do
				local p = getModelPos(inst)
				if p then bmPos, bmModel = p, inst; break end
			end
			if not bmPos then
				local kg = findStoryPersonModel("kagemura")
				local p = getModelPos(kg)
				if p then bmPos, bmModel = p, kg end
			end
			if bmPos then
				addPoint(2, "[Broker] Kagemura (Black Market)", "Kagemura", "Black Market Broker", bmPos, function()
					return (bmModel and bmModel.Parent and getModelPos(bmModel)) or bmPos
				end, true)
			end
		end

		-- 2. Weapon & Gear Shops (Live Keepers + ReplicatedStorage.ShopPins1129 + Fight Club Oda)
		for _, inst in ipairs(CollectionService:GetTagged("WeaponShop_Keeper")) do
			if inst:IsDescendantOf(Workspace) then
				local p = getModelPos(inst)
				if p then
					local kName = tostring(inst:GetAttribute("KaisenName") or inst:GetAttribute("Keeper") or inst.Name)
					if kName:match("^%x+%-%x+") or kName == "Model" then kName = "Armorer" end
					addPoint(3, "[Weapons] " .. kName, kName, "Weapon Shop", p, function()
						return (inst.Parent and getModelPos(inst)) or p
					end, true)
				end
			end
		end
		local shopPins1129 = ReplicatedStorage:FindFirstChild("ShopPins1129")
		if shopPins1129 then
			for attrName, v3 in pairs(shopPins1129:GetAttributes()) do
				if typeof(v3) == "Vector3" then
					local kind, townKey = string.match(attrName, "^(%a+)_(.+)$")
					local prettyTown = (townKey == "JujutsuHigh") and "Jujutsu High" or tostring(townKey or attrName)
					if kind == "weapon" then
						local shopMeta = WeaponShopMod and WeaponShopMod.Shops and WeaponShopMod.Shops[townKey]
						local keeper = shopMeta and shopMeta.Keeper and shopMeta.Keeper.Name or nil
						local lbl = keeper and ("[Weapons] %s (%s)"):format(prettyTown, keeper) or ("[Weapons] " .. prettyTown)
						local eName = keeper and ("%s (%s)"):format(keeper, prettyTown) or (prettyTown .. " Weapons")
						addPoint(3, lbl, eName, "Weapon Shop", v3, nil, true)
					elseif kind == "tailor" then
						addPoint(4, "[Tailor] " .. prettyTown, "Tailor (" .. prettyTown .. ")", "Tailor Shop", v3, nil, true)
					end
				end
			end
		end
		do
			local odaPos = followWorkspacePath({ "Map", "Setup", "CarPark", "Crowd", "Oda", "Head" })
				or Vector3.new(786.8, 3.8, 1174.7)
			addPoint(3, "[Fight Club] Oda", "Oda", "Fight Club Broker", odaPos, nil, true)
		end

		-- 3. Tailor (Tsumugi) & Bathhouses (ShopPins.luau verified coordinates)
		for _, inst in ipairs(CollectionService:GetTagged("Tailor_Keeper")) do
			if inst:IsDescendantOf(Workspace) then
				local p = getModelPos(inst)
				if p then
					addPoint(4, "[Tailor] Tsumugi", "Tsumugi", "Tailor Shop", p, function()
						return (inst.Parent and getModelPos(inst)) or p
					end, true)
				end
			end
		end
		do
			local tPos = followWorkspacePath({ "Map", "Setup", "Tailor", "Markers", "EntranceSouth" })
				or Vector3.new(242.9, 0.25, 1204.7)
			addPoint(4, "[Tailor] Tsumugi (Main)", "Tsumugi", "Tailor Shop", tPos, nil, true)
			addPoint(4, "[Bathhouse] Kagenuma", "Bathhouse (Kagenuma)", "Rest & Heal Bones", Vector3.new(84.2, 0.8, 798.4), nil, true)
			addPoint(4, "[Bathhouse] Shimonuma", "Bathhouse (Shimonuma)", "Rest & Heal Bones", Vector3.new(796, 23.6, -1663.8), nil, true)
		end

		-- 4. Food Shops (Live FoodShop_Keeper + ReplicatedStorage.FoodShopPins)
		for _, inst in ipairs(CollectionService:GetTagged("FoodShop_Keeper")) do
			if inst:IsDescendantOf(Workspace) then
				local p = getModelPos(inst)
				if p then
					local kName = tostring(inst:GetAttribute("KaisenName") or inst.Name)
					if kName:match("^%x+%-%x+") or kName == "Model" then kName = "Chef" end
					addPoint(5, "[Food] " .. kName, kName, "Food Shop", p, function()
						return (inst.Parent and getModelPos(inst)) or p
					end, true)
				end
			end
		end
		local foodPins = ReplicatedStorage:FindFirstChild("FoodShopPins")
		if foodPins then
			for key, v3 in pairs(foodPins:GetAttributes()) do
				if typeof(v3) == "Vector3" then
					local shop = FoodMod and FoodMod.Shops and FoodMod.Shops[key]
					local title = shop and shop.Keeper and shop.Keeper.Title or "Food Shop"
					local kName = shop and shop.Keeper and shop.Keeper.Name or tostring(key)
					addPoint(5, ("[Food] %s (%s)"):format(title, kName), ("%s (%s)"):format(kName, title), "Food Shop", v3, nil, true)
				end
			end
		end

		-- 5. Story People & Friendly Named Townsfolk / Quest NPCs
		if StoryMod and type(StoryMod.People) == "table" then
			for pid, pInfo in pairs(StoryMod.People) do
				if type(pInfo) == "table" and tostring(pid) ~= "kagemura" then
					local mdl = findStoryPersonModel(tostring(pid))
					local p = getModelPos(mdl)
					if p then
						local pName = tostring(pInfo.Name or pid)
						local role = tostring(pInfo.Role or "Story NPC")
						addPoint(6, ("[Story] %s (%s)"):format(pName, role), pName, role, p, function()
							local m = (mdl and mdl.Parent and mdl) or findStoryPersonModel(tostring(pid))
							return getModelPos(m) or p
						end, true)
					end
				end
			end
		end
		for _, containerName in ipairs({ "StoryPeople", "StoryClient" }) do
			local folder = Workspace:FindFirstChild(containerName)
			if folder then
				for _, ch in ipairs(folder:GetChildren()) do
					if ch:IsA("Model") then
						local p = getModelPos(ch)
						if p then
							local cleanName = ch.Name:gsub("^Person_", "")
							addPoint(6, "[Story] " .. cleanName, cleanName, "Story NPC", p, function()
								return (ch.Parent and getModelPos(ch)) or p
							end, true)
						end
					end
				end
			end
		end
		local world = Workspace:FindFirstChild("World")
		local entities = world and world:FindFirstChild("Entities")
		if entities then
			for _, m in ipairs(entities:GetChildren()) do
				if m:IsA("Model") and m:GetAttribute("KaisenFolk") == true and (tonumber(m:GetAttribute("KaisenAggro") or 0) == 0) then
					local kName = m:GetAttribute("KaisenName")
					if type(kName) == "string" and kName ~= "" and not kName:match("^%x+%-%x+") then
						local p = getModelPos(m)
						if p then
							local kTitle = tostring(m:GetAttribute("KaisenTitle") or "Townsfolk")
							addPoint(7, ("[NPC] %s (%s)"):format(kName, kTitle), kName, kTitle, p, function()
								return (m.Parent and getModelPos(m)) or nil
							end, true)
						end
					end
				end
			end
		end

		-- 6. Boss Entrances & Nearest Shrine (for Fast Travel dropdown convenience)
		if JournalMod and type(JournalMod.Bosses) == "table" then
			for _, b in ipairs(JournalMod.Bosses) do
				if typeof(b.Door) == "Vector3" then
					local bName = tostring(b.Name or b.Key or "Boss")
					addPoint(8, "[Boss] " .. bName, bName, "Boss Entrance", b.Door, nil, false)
				end
			end
		end
		do
			local bestShrine, bestDist = nil, math.huge
			for _, sh in ipairs(CollectionService:GetTagged("Shrine")) do
				local p = getModelPos(sh)
				if p then
					local d = (p - refPos).Magnitude
					if d < bestDist then
						bestDist = d
						bestShrine = p
					end
				end
			end
			if bestShrine then
				addPoint(8, "[Shrine] Nearest Upgrade Shrine", "Shrine", "Upgrade & Meditate", bestShrine, nil, false)
			end
		end

		table.sort(cachedWorldPoints, function(a, b)
			if a.order ~= b.order then return a.order < b.order end
			if math.abs(a.dist - b.dist) > 25 then return a.dist < b.dist end
			return a.label < b.label
		end)
		return cachedWorldPoints
	end

	function Movement.refreshDestinations()
		local _, myHrp = GameAdapter.getLocalCharacter()
		local myPos = myHrp and myHrp.Position or Vector3.zero
		local pts = Movement.collectWorldPoints(myPos, true)

		local names = { "[Quest] Current Objective" }
		local map = {}
		map["[Quest] Current Objective"] = {
			label  = "[Quest] Current Objective",
			short  = "Quest Objective",
			liveFn = function()
				local _, h = GameAdapter.getLocalCharacter()
				local p = h and h.Position or Vector3.zero
				resolveQuestTargets(p)
				return activeQuestPins[1] and activeQuestPins[1].pos or nil
			end,
		}

		for _, pt in ipairs(pts) do
			local lbl = pt.label
			if not map[lbl] then
				names[#names + 1] = lbl
				map[lbl] = {
					label  = lbl,
					short  = pt.espName or lbl,
					pos    = pt.pos,
					liveFn = pt.liveFn,
				}
			end
		end

		Movement.destinationNames = names
		Movement.destinationMap = map
		if not map[S.move.tweenTarget] then
			S.move.tweenTarget = names[1]
		end
		return names
	end

	-- Noclip & WallSweep state management (restores 100% cleanly on toggle-off / respawn / unload)
	local savedCanCollide = setmetatable({}, { __mode = "k" })
	local cachedChar = nil
	local cachedCharParts = {}
	local cachedCharConns = {}
	local noclipActiveNow = false
	local wallSweepOverridden = false
	local wallSweepOrigOn = true
	local softLandUntil = 0
	local tweenState = nil -- { targetEntry, shortLabel }

	local function bindCachedCharParts(ch)
		if cachedChar == ch then return end
		for _, c in ipairs(cachedCharConns) do pcall(function() c:Disconnect() end) end
		table.clear(cachedCharConns)
		table.clear(cachedCharParts)
		cachedChar = ch
		if not ch then return end
		for _, d in ipairs(ch:GetDescendants()) do
			if d:IsA("BasePart") then
				cachedCharParts[#cachedCharParts + 1] = d
			end
		end
		local cAdd = regConn(ch.DescendantAdded:Connect(function(d)
			if cachedChar == ch and d:IsA("BasePart") then
				cachedCharParts[#cachedCharParts + 1] = d
			end
		end))
		local cRem = regConn(ch.DescendantRemoving:Connect(function(d)
			if cachedChar == ch and d:IsA("BasePart") then
				local idx = table.find(cachedCharParts, d)
				if idx then table.remove(cachedCharParts, idx) end
				savedCanCollide[d] = nil
			end
		end))
		cachedCharConns[1] = cAdd
		cachedCharConns[2] = cRem
	end

	local function restoreCharacterCollision()
		for part, orig in pairs(savedCanCollide) do
			if typeof(part) == "Instance" and part.Parent then
				pcall(function() part.CanCollide = orig end)
			end
		end
		table.clear(savedCanCollide)
		if wallSweepOverridden and WallSweepMod and type(WallSweepMod.K) == "table" then
			WallSweepMod.K.On = wallSweepOrigOn
			wallSweepOverridden = false
		end
		noclipActiveNow = false
	end

	-- Safely lifts character back above terrain/floor after dismounting "Stay Below"
	function Movement.snapAboveFloor(ch, hrp, liftStuds)
		if not ch or not hrp then return end
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		local excl = { ch }
		local world = Workspace:FindFirstChild("World")
		if world then
			if world:FindFirstChild("Entities") then excl[#excl + 1] = world.Entities end
			if world:FindFirstChild("Debris") then excl[#excl + 1] = world.Debris end
		end
		rp.FilterDescendantsInstances = excl
		rp.RespectCanCollide = true
		local cur = hrp.Position
		local lift = math.max(tonumber(liftStuds) or 10, 8)
		local probeTop = cur + Vector3.new(0, lift + 4, 0)
		local res = Workspace:Raycast(probeTop, Vector3.new(0, -(lift + 10), 0), rp)
		-- Only snap upward when a solid floor/ceiling is actually above/around the player; never float upward in open air
		if res and (res.Position.Y + 3.4) > cur.Y then
			hrp.CFrame = CFrame.new(cur.X, res.Position.Y + 3.4, cur.Z) * (hrp.CFrame - hrp.CFrame.Position)
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
		end
		softLandUntil = math.max(softLandUntil, os.clock() + 0.65)
	end

	function Movement.stopTween(reason)
		local wasActive = Movement.tweenActive
		Movement.tweenActive = false
		tweenState = nil
		if Movement.teleport then
			Movement.teleport.pin = nil
			Movement.teleport.prep = nil
		end
		Movement.tweenStatus = tostring(reason or "Idle")
		softLandUntil = math.max(softLandUntil, os.clock() + 0.45)
		if not S.move.noclipEnabled then
			restoreCharacterCollision()
		end
		if wasActive and reason and reason:find("Arrived", 1, true) then
			ClientCtx.notify("Arrived", reason, 3)
		end
	end

	function Movement.startTween(targetKey)
		if ClientCtx.StaffPaused then
			ClientCtx.notify("Mod Protection", "Fast travel is paused while a moderator is in server.", 3.5)
			return false
		end
		local myChar, myHrp = GameAdapter.getLocalCharacter()
		if not myChar or not myHrp then
			ClientCtx.notify("Cannot Travel", "Spawn your character before starting fast travel.", 3)
			return false
		end

		if not next(Movement.destinationMap) then
			Movement.refreshDestinations()
		end
		local key = tostring(targetKey or S.move.tweenTarget or "[Quest] Current Objective")
		local entry = Movement.destinationMap[key]
		if not entry then
			Movement.refreshDestinations()
			entry = Movement.destinationMap[key]
		end
		if not entry then
			ClientCtx.notify("Destination Not Found", "Click Refresh Destinations and pick a valid target.", 3)
			return false
		end

		local destPos = (type(entry.liveFn) == "function" and entry.liveFn()) or entry.pos
		if typeof(destPos) ~= "Vector3" then
			ClientCtx.notify("No Target Position", (key == "[Quest] Current Objective")
				and "No active quest pin found right now."
				or "Target NPC is currently unloaded or unavailable.", 3.5)
			return false
		end

		-- SafeZoneBarrier.luau guard: prevent slamming into a SafeZone while InCombat
		if isLocalInCombat(myChar) and GameAdapter.SafeZone and type(GameAdapter.SafeZone.At) == "function" then
			local okSz, inSz = pcall(GameAdapter.SafeZone.At, destPos)
			if okSz and inSz == true then
				Movement.tweenStatus = "Blocked: Safe Zone while In Combat"
				ClientCtx.notify("Safe Zone Blocked", "Leave combat first before entering safe zones.", 4)
				return false
			end
		end

		tweenState = {
			entry = entry,
			short = tostring(entry.short or key),
		}
		Movement.tweenLabel = key
		Movement.tweenActive = true
		local d = math.floor((destPos - myHrp.Position).Magnitude + 0.5)
		Movement.tweenStatus = ("Moving to %s (%dm)"):format(tweenState.short, d)
		return true
	end

	Movement.startTravel         = Movement.startTween
	Movement.stopTravel          = Movement.stopTween
	Movement.isTraveling         = function() return Movement.tweenActive == true end
	Movement.getTravelStatus     = function() return Movement.tweenStatus or "Idle" end
	Movement.getTravelSpeedLimit = function() return AC_LIMITS.movement.safeTweenMaxSpeed end
	Movement.getTravelSpeed      = function() return S.move.tweenSpeed end
	Movement.setTravelSpeed      = function(v) S.move.tweenSpeed = v end
	Movement.getTeleportMaxDist  = function() return S.move.teleportMaxDist end
	Movement.setTeleportMaxDist  = function(v)
		local lim = AC_LIMITS.movement
		S.move.teleportMaxDist = math.clamp(tonumber(v) or lim.teleportMaxDist, lim.teleportMaxDistMin, lim.teleportMaxDistMax)
	end
	Movement.getTravelTarget     = function() return S.move.tweenTarget end
	Movement.setTravelTarget     = function(v) S.move.tweenTarget = v end

	local function isBlueFloatWindow(ch)
		local blueAt = ch and ch:GetAttribute("BlueLetAt")
		if type(blueAt) == "number" then
			local okT, srvNow = pcall(Workspace.GetServerTimeNow, Workspace)
			if okT and (srvNow - blueAt) >= -1 and (srvNow - blueAt) <= 15 then
				return true
			end
		end
		return false
	end

	Movement.isLocalInCombat = isLocalInCombat
	Movement.isBlueFloatWindow = isBlueFloatWindow
	Movement.getModelPos = getModelPos
	Movement.findStoryPersonModel = findStoryPersonModel

	function Movement.armSoftLanding(durationSec)
		softLandUntil = math.max(softLandUntil, os.clock() + (tonumber(durationSec) or 0.45))
	end

	function Movement.setFarmDriving(active)
		if Movement.farmDriving == (active == true) then return end
		Movement.farmDriving = (active == true)
		if not Movement.farmDriving then
			softLandUntil = math.max(softLandUntil, os.clock() + 0.45)
			if not S.move.noclipEnabled and not Movement.tweenActive and not Movement.permaEvading then
				restoreCharacterCollision()
			end
		end
	end

	function Movement.isManualOverrideActive()
		return (S.move.flyEnabled == true) or (Movement.tweenActive == true) or (Movement.permaEvading == true)
	end

	function Movement.resolvePrimaryQuestPin(myPos, mode, onlyQuest)
		resolveQuestTargets(myPos or Vector3.zero, mode, onlyQuest)
		return activeQuestPins[1], activeQuestPins, activeTrailNodes
	end

	Movement.findNearestGatherNode = StoryHelper.findNearestGather
	Movement.resolveStoryPersonPos = StoryHelper.personPos
	Movement.resolveStoryRegionPos = StoryHelper.regionAnchor
	Movement.getDecodedQuestBook   = getDecodedQuestBook

	-- Teleport travel: jump once (or chain hops within TP Radius Limit), then hold still until settled
	local teleport = { pin = nil, from = nil, startedAt = 0, checkUntil = 0, refused = 0, blockedUntil = 0, isChainHop = false }
	Movement.teleport = teleport
	local teleportRay = RaycastParams.new()
	teleportRay.FilterType = Enum.RaycastFilterType.Exclude

	function Movement.tryTeleport(ch, hrp, goalPos, walkOnly)
		if teleport.pin then return true end
		local limits = AC_LIMITS.movement
		local now = os.clock()
		local mode = S.move.travelMode
		if walkOnly or (mode ~= "Teleport" and mode ~= "Chain TP") or now < teleport.blockedUntil
			or goalPos.Y < AC_LIMITS.automation.voidFloorY
			or LocalPlayer:GetAttribute("InRaid") ~= nil
		then
			return false
		end
		local curPos = hrp.Position
		local totalDist = (goalPos - curPos).Magnitude
		if totalDist < limits.teleportMinDist then return false end

		local maxDist = math.clamp(
			tonumber(S.move.teleportMaxDist) or limits.teleportMaxDist,
			limits.teleportMaxDistMin,
			limits.teleportMaxDistMax
		)
		local isChainHop = false
		local hopPos = goalPos
		if totalDist > maxDist then
			if mode == "Teleport" then
				-- Beyond TP Radius Limit in single-hop mode: fall back to smooth Fly/Tween
				return false
			end
			-- Chain TP: break into elevated hops <= maxDist so each hop clears WallGuard and stays within server tolerance
			isChainHop = true
			local rawHop = curPos + (goalPos - curPos).Unit * maxDist
			local voidFloor = (AC_LIMITS.automation and AC_LIMITS.automation.voidFloorY) or -180
			local liftY = math.max(rawHop.Y, curPos.Y, goalPos.Y + (limits.teleportChainLift or 28.0))
			hopPos = Vector3.new(rawHop.X, math.max(liftY, voidFloor), rawHop.Z)
		end

		local gapSec = isChainHop and (limits.teleportChainGapSec or 0.45) or limits.teleportGapSec
		if (now - teleport.startedAt) < gapSec then
			-- Hold steady between chain hops instead of fighting with Fly
			if isChainHop then
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
				return true
			end
			return false
		end

		if isLocalInCombat(ch) and GameAdapter.SafeZone and type(GameAdapter.SafeZone.At) == "function" then
			local okSz, inSz = pcall(GameAdapter.SafeZone.At, hopPos)
			if okSz and inSz == true then return false end
		end
		-- Let the place load first. Jumping into an unloaded one freezes the whole game with "Gameplay Paused"
		local prep = teleport.prep
		if not prep or (prep.goal - hopPos).Magnitude > 40 or now - prep.at > 12 then
			prep = { goal = hopPos, at = now }
			teleport.prep = prep
			regTask(task.spawn(function()
				pcall(LocalPlayer.RequestStreamAroundAsync, LocalPlayer, hopPos, 2)
				prep.done = true
			end))
		end
		if not prep.done and now - prep.at < 2 then return true end
		teleport.prep = nil
		teleport.from = curPos
		teleport.pin = hopPos
		teleport.isChainHop = isChainHop
		teleport.startedAt = now
		hrp.CFrame = hrp.CFrame.Rotation + hopPos
		return true
	end

	-- Returns true while the jump still owns the character
	local function stepTeleportPin(ch, hrp, now)
		local limits = AC_LIMITS.movement
		if teleport.pin then
			local held = now - teleport.startedAt
			local done = false
			if teleport.isChainHop then
				done = held >= limits.teleportPinMinSec
			else
				teleportRay.FilterDescendantsInstances = { ch }
				local grounded = Workspace:Raycast(teleport.pin + Vector3.new(0, 3, 0), Vector3.new(0, -150, 0), teleportRay) ~= nil
				done = held >= limits.teleportPinMaxSec or (held >= limits.teleportPinMinSec and grounded)
			end
			if done then
				teleport.landed = teleport.pin
				teleport.pin = nil
				teleport.isChainHop = false
				teleport.checkUntil = now + 1.5
			else
				hrp.CFrame = hrp.CFrame.Rotation + teleport.pin
			end
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			softLandUntil = math.max(softLandUntil, now + 0.65)
			return true
		end
		if teleport.checkUntil > 0 then
			-- Back where we jumped from means the server refused it
			if (hrp.Position - teleport.from).Magnitude < 20 and (hrp.Position - teleport.landed).Magnitude > 25 then
				teleport.checkUntil = 0
				teleport.refused = teleport.refused + 1
				if teleport.refused >= 2 then
					teleport.refused = 0
					teleport.blockedUntil = now + limits.teleportRetrySec
					ClientCtx.notify("Teleport Refused", "The server sent us back twice. Flying for a minute.", 4)
				end
			elseif now >= teleport.checkUntil then
				teleport.checkUntil = 0
				teleport.refused = 0
			end
		end
		return false
	end

	-- Shared speed-clamped, void-floor-guarded CFrame stepper for Fast Travel & Auto Farm
	-- walkOnly keeps the trip on foot speed, for leading an ally who has to follow
	function Movement.stepTowardPoint(ch, hrp, goalPos, reqSpeed, dt, liftClearance, lookTarget, walkOnly)
		lookTarget = ParryEngine.getFacePoint() or lookTarget
		if not ch or not hrp or typeof(goalPos) ~= "Vector3" then return false, 999 end
		if isBlueFloatWindow(ch) or ch:GetAttribute("HeldAt") ~= nil then return false, 999 end
		if Movement.tryTeleport(ch, hrp, goalPos, walkOnly) then
			return false, (goalPos - hrp.Position).Magnitude
		end
		local voidFloor = (AC_LIMITS.automation and AC_LIMITS.automation.voidFloorY) or -180
		local safeGoal = Vector3.new(goalPos.X, math.max(goalPos.Y, voidFloor), goalPos.Z)

		local speed = math.clamp(tonumber(reqSpeed) or 74, 25, AC_LIMITS.movement.safeTweenMaxSpeed)
		local stepDt = math.clamp(tonumber(dt) or 0.016, 0.001, 0.05)
		local curPos = hrp.Position
		local flatVec = Vector3.new(safeGoal.X - curPos.X, 0, safeGoal.Z - curPos.Z)
		local flatDist = flatVec.Magnitude
		local totalDist = (safeGoal - curPos).Magnitude

		local lift = tonumber(liftClearance) or 0
		local waypoint = safeGoal
		if lift > 0 and flatDist > 28 then
			local cruiseY = math.max(curPos.Y, safeGoal.Y + lift)
			if curPos.Y < safeGoal.Y + (lift - 4) then
				waypoint = Vector3.new(curPos.X, safeGoal.Y + lift, curPos.Z) + (flatVec.Unit * math.min(flatDist, 10))
			else
				waypoint = Vector3.new(safeGoal.X, cruiseY, safeGoal.Z)
			end
		end

		local toWay = waypoint - curPos
		local maxStep = speed * stepDt
		local nextPos = (toWay.Magnitude <= maxStep) and waypoint or (curPos + toWay.Unit * maxStep)
		if typeof(lookTarget) == "Vector3" and (lookTarget - nextPos).Magnitude > 0.25 then
			hrp.CFrame = CFrame.lookAt(nextPos, lookTarget)
		else
			local lookFlat = (flatDist > 0.5) and flatVec.Unit or Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z)
			if lookFlat.Magnitude > 0.01 then
				hrp.CFrame = CFrame.lookAt(nextPos, nextPos + lookFlat.Unit)
			else
				hrp.CFrame = hrp.CFrame.Rotation + nextPos
			end
		end
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		softLandUntil = math.max(softLandUntil, os.clock() + 0.45)
		return (totalDist <= 3.4), totalDist
	end

	-- Global Boss Spawn & Reward Timer Resolver (BossTimers.luau without 150-stud line-of-sight hide)
	local cachedBossList = {}
	local lastBossScanAt = 0
	function Movement.getBossStatuses(forceRefresh)
		local now = os.clock()
		if not forceRefresh and (now - lastBossScanAt) < 1.0 and #cachedBossList > 0 then
			return cachedBossList
		end
		lastBossScanAt = now
		table.clear(cachedBossList)

		local okSrv, srvNow = pcall(Workspace.GetServerTimeNow, Workspace)
		if not okSrv then srvNow = os.time() end

		local bosses = (JournalMod and type(JournalMod.Bosses) == "table") and JournalMod.Bosses or {}
		local readyNames = {}
		local detailLines = {}
		local soonestText = nil
		local soonestSec = math.huge

		local function fmtClock(sec)
			local s = math.max(0, math.ceil(sec))
			return ("%d:%02d"):format(math.floor(s / 60), s % 60)
		end

		for _, b in ipairs(bosses) do
			local key = string.lower(tostring(b.Key or ""))
			if key ~= "" then
				local gate = (type(b.Gate) == "table") and followWorkspacePath(b.Gate) or nil
				local gateInst = nil
				if type(b.Gate) == "table" then
					local cur = Workspace
					for _, seg in ipairs(b.Gate) do cur = cur and cur:FindFirstChild(seg) end
					if cur and cur ~= Workspace then gateInst = cur end
				end

				local backAt = tonumber(ReplicatedStorage:GetAttribute("BossBack_" .. key))
					or (gateInst and tonumber(gateInst:GetAttribute("BackAt")))
				local openAt = gateInst and tonumber(gateInst:GetAttribute("OpenAt")) or nil
				local sealed = (gateInst ~= nil) and (gateInst:GetAttribute("Sealed") ~= nil) and (b.Kind ~= "WorldBoss")

				local payWait = 0
				for attrName, attrVal in pairs(LocalPlayer:GetAttributes()) do
					if attrName:sub(1, 9) == "BossPaid_"
						and attrName:sub(10):lower():find(key, 1, true)
						and type(attrVal) == "number"
						and srvNow < attrVal
					then
						payWait = math.max(payWait, attrVal - srvNow)
					end
				end

				local spot = nil
				-- A gate keeps its position in attributes even while unloaded. The arena is on its Out side and the
				-- mist only starts the fight from the other one. The journal's Door can be far off (Choso's is the cave entrance)
				local center, out = gateInst and gateInst:GetAttribute("Center"), gateInst and gateInst:GetAttribute("Out")
				if typeof(center) == "Vector3" and typeof(out) == "Vector3" then
					spot = center - out * 5.5
				elseif gateInst and gateInst:IsA("PVInstance") and b.Kind ~= "WorldBoss" then
					local okP, cf = pcall(gateInst.GetPivot, gateInst)
					-- A gate that isn't streamed in has no parts, and its pivot reads as the map origin
					if okP and typeof(cf) == "CFrame" and cf.Position.Magnitude > 1 then spot = cf.Position end
				end
				if not spot and BossWhereMod then
					local okW, res = pcall(BossWhereMod, b.Key)
					if okW and typeof(res) == "Vector3" then spot = res end
				end
				-- The journal only knows the cave entrance, Megumi sits 270 studs further in
				if not spot and key == "megumi" then
					local seat = followWorkspacePath({ "Map", "Setup", "ChallengeGrounds", "Megumi" })
					if typeof(seat) == "Vector3" then spot = seat end
				end
				if not spot and typeof(b.Door) == "Vector3" then spot = b.Door end
				if not spot and typeof(gate) == "Vector3" then spot = gate end

				local waitSec = 0
				if backAt and srvNow < backAt then
					waitSec = backAt - srvNow
				elseif openAt and srvNow < openAt then
					waitSec = openAt - srvNow
				end

				local isUp = (waitSec <= 0) and (not sealed)
				local fullReward = (payWait <= 0)
				local bName = tostring(b.Name or b.Key)

				cachedBossList[#cachedBossList + 1] = {
					key        = key,
					rawKey     = b.Key,
					name       = bName,
					kind       = tostring(b.Kind or "Boss"),
					pos        = spot,
					gate       = gateInst,
					isUp       = isUp,
					sealed     = sealed,
					waitSec    = waitSec,
					payWaitSec = payWait,
					fullReward = fullReward,
				}

				local statusTag
				if sealed then
					statusTag = "In Fight (Busy)"
				elseif waitSec > 0 then
					statusTag = "Respawn " .. fmtClock(waitSec)
				elseif not fullReward then
					statusTag = "Up · Reward CD " .. fmtClock(payWait)
				else
					statusTag = "READY"
				end
				detailLines[#detailLines + 1] = ("%s: %s"):format(bName, statusTag)

				if isUp and fullReward then
					readyNames[#readyNames + 1] = bName
				elseif waitSec > 0 and waitSec < soonestSec then
					soonestSec = waitSec
					soonestText = ("%s in %s"):format(bName, fmtClock(waitSec))
				elseif not fullReward and payWait > 0 and payWait < soonestSec then
					soonestSec = payWait
					soonestText = ("%s reward in %s"):format(bName, fmtClock(payWait))
				end
			end
		end

		Movement.bossDetailLines = (#detailLines > 0) and table.concat(detailLines, "\n") or "No boss data found."
		if #readyNames > 0 then
			Movement.bossSummary = "Boss Ready: " .. table.concat(readyNames, ", ")
		elseif soonestText then
			Movement.bossSummary = "Next Boss: " .. soonestText
		else
			Movement.bossSummary = "Bosses: Checking timers..."
		end
		return cachedBossList
	end

	-- PreSimulation: enforce Noclip CanCollide=false before physics step & prevent downward velocity fall-arming
	regConn(RunService.PreSimulation:Connect(function()
		if not isAliveEpoch() then return end
		local wantNoclip = (not ClientCtx.StaffPaused)
			and (S.move.noclipEnabled or Movement.tweenActive or Movement.farmDriving or Movement.permaEvading or teleport.pin ~= nil)
		local ch, hrp = GameAdapter.getLocalCharacter()

		if wantNoclip and ch then
			noclipActiveNow = true
			if not wallSweepOverridden and WallSweepMod and type(WallSweepMod.K) == "table" then
				wallSweepOrigOn = (WallSweepMod.K.On ~= false)
				WallSweepMod.K.On = false
				wallSweepOverridden = true
			end
			bindCachedCharParts(ch)
			for i = 1, #cachedCharParts do
				local part = cachedCharParts[i]
				if part and part.Parent then
					if savedCanCollide[part] == nil then
						savedCanCollide[part] = part.CanCollide
					end
					if part.CanCollide then
						part.CanCollide = false
					end
				end
			end
		elseif noclipActiveNow or wallSweepOverridden then
			restoreCharacterCollision()
		end

		local now = os.clock()
		local activeAirControl = (not ClientCtx.StaffPaused)
			and (S.move.flyEnabled or Movement.tweenActive or Movement.farmDriving or Movement.permaEvading or now < softLandUntil)
		if activeAirControl and ch and hrp and ch:GetAttribute("HeldAt") == nil and not isBlueFloatWindow(ch) then
			if S.move.flyEnabled or Movement.tweenActive or Movement.farmDriving or Movement.permaEvading then
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
			elseif hrp.AssemblyLinearVelocity.Y < -18 then
				-- Soft-landing cushion so FallDamage.luau (Y < -40) never triggers after dismount
				local v = hrp.AssemblyLinearVelocity
				hrp.AssemblyLinearVelocity = Vector3.new(v.X * 0.5, -12, v.Z * 0.5)
			end
		end
	end))

	-- Heartbeat: Speed-capped Fly (<= 95), World/NPC Tween (<= 92), and Controller-safe Speed Boost (<= 65)
	regConn(RunService.Heartbeat:Connect(function(dt)
		if not isAliveEpoch() then return end
		if ClientCtx.StaffPaused then
			if Movement.tweenActive then
				Movement.stopTween("Paused (Staff)")
			end
			return
		end

		local ch, hrp, hum = GameAdapter.getLocalCharacter()
		if not ch or not hrp or not hum then
			teleport.pin = nil
			teleport.checkUntil = 0
			if Movement.tweenActive then
				Movement.stopTween("Stopped (Respawning)")
			end
			return
		end
		if ch:GetAttribute("HeldAt") ~= nil or ch:GetAttribute("Died") or LocalPlayer:GetAttribute("InCutscene") == true then
			teleport.pin = nil
			return
		end

		local now = os.clock()
		if stepTeleportPin(ch, hrp, now) then return end
		local stepDt = math.clamp(dt, 0.001, 0.05)
		local limits = AC_LIMITS.movement

		-- 0. Perma-Death Slot Protection (Lives.luau + anti-combat-log Sky Evade -> safe Server Hop; OFF by default & skipped on Infinite slots / Raids)
		local lifeMode = tostring(LocalPlayer:GetAttribute("LifeMode") or ""):lower()
		if S.guard.permaProtect and lifeMode ~= "" and lifeMode ~= "infinite" and ClientCtx.PlaceRole == "gameplay" and not Guards.hopping then
			local hpRatio = hum.Health / math.max(hum.MaxHealth, 1)
			local isDownedRisk = (ch:GetAttribute("Limp") == true and hpRatio <= 0.30) or (hpRatio > 0 and hpRatio <= 0.16)
			local inCombatNow = isLocalInCombat(ch)

			if Movement.permaEvading then
				if hpRatio >= 0.62 and not isDownedRisk then
					Movement.permaEvading = false
					softLandUntil = now + 0.5
				elseif not inCombatNow then
					Movement.permaEvading = false
					ClientCtx.sendWebhook("Perma-Slot Saved", "Combat cleared during evade, switching server.", 0xE8C882)
					ClientCtx.notify("Slot Protected", "Out of combat, switching server.", 5)
					Guards.serverHop()
					return
				else
					-- Hold safely above danger while keeping velocity 0 so nobody can Grip/Execute us
					local capSkyY = 360
					local safeSkyPos = Vector3.new(hrp.Position.X, math.min(math.max(hrp.Position.Y, 40) + math.min(78 * stepDt, 3.5), capSkyY), hrp.Position.Z)
					hrp.CFrame = hrp.CFrame.Rotation + safeSkyPos
					hrp.AssemblyLinearVelocity = Vector3.zero
					hrp.AssemblyAngularVelocity = Vector3.zero
					softLandUntil = now + 0.5
					return
				end
			elseif isDownedRisk and (LocalPlayer:GetAttribute("InRaid") == nil or LocalPlayer:GetAttribute("InRaid") == false) then
				-- Confirm an active threat exists within 65 studs before triggering emergency escape
				local nearThreat = inCombatNow
				if not nearThreat then
					local world = Workspace:FindFirstChild("World")
					local ents = world and world:FindFirstChild("Entities")
					local myUid = LocalPlayer.UserId
					for _, m in ipairs(ents and ents:GetChildren() or {}) do
						if m ~= ch and m:IsA("Model")
							and not m:GetAttribute("Died")
							and m:GetAttribute("KaisenFolk") ~= true
							and m:GetAttribute("SummonOf") ~= myUid
							and m:GetAttribute("OwnerId") ~= myUid
							and m:GetAttribute("OwnerUserId") ~= myUid
						then
							local mHum = m:FindFirstChildOfClass("Humanoid")
							local r = GameAdapter.getModelRoot(m)
							if r and (not mHum or mHum.Health > 0) and (r.Position - hrp.Position).Magnitude <= 65 then
								nearThreat = true
								break
							end
						end
					end
				end
				if nearThreat then
					if Movement.tweenActive then Movement.stopTween("Emergency Slot Save") end
					if not inCombatNow then
						ClientCtx.sendWebhook("Perma-Slot Saved", ("Critical HP (%d%%), switching server."):format(math.floor(hpRatio * 100)), 0xE26856)
						ClientCtx.notify("Slot Protected", "Critical HP, switching server.", 5)
						Guards.serverHop()
						return
					else
						Movement.permaEvading = true
						ClientCtx.notify("Slot Protection", "Critical HP in combat, evading upward.", 5)
						return
					end
				end
			end
		elseif Movement.permaEvading then
			Movement.permaEvading = false
		end

		-- 1. World & NPC Speed-Capped Tween (<= 92 studs/s, Nue sustained flight envelope)
		if Movement.tweenActive and tweenState then
			if isBlueFloatWindow(ch) then return end
			local entry = tweenState.entry
			local destPos = (entry and type(entry.liveFn) == "function" and entry.liveFn()) or (entry and entry.pos)
			if typeof(destPos) ~= "Vector3" then
				Movement.stopTween("Target despawned")
				return
			end
			if isLocalInCombat(ch) and GameAdapter.SafeZone and type(GameAdapter.SafeZone.At) == "function" then
				local okSz, inSz = pcall(GameAdapter.SafeZone.At, destPos)
				if okSz and inSz == true then
					Movement.stopTween("Blocked: Safe Zone in Combat")
					ClientCtx.notify("Safe Zone Blocked", "Entered combat, stopped before safe zone.", 3.5)
					return
				end
			end

			local speed = math.clamp(tonumber(S.move.tweenSpeed) or 74, 30, limits.safeTweenMaxSpeed)
			local goalPos = destPos + Vector3.new(0, 3.0, 0)
			local curPos = hrp.Position
			local flatVec = Vector3.new(goalPos.X - curPos.X, 0, goalPos.Z - curPos.Z)
			local flatDist = flatVec.Magnitude
			local totalDist = (goalPos - curPos).Magnitude
			if Movement.tryTeleport(ch, hrp, goalPos) then return end

			if totalDist <= 3.2 then
				hrp.CFrame = hrp.CFrame.Rotation + goalPos
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
				Movement.stopTween("Arrived at " .. tweenState.short)
				return
			end

			-- Elevated cruise arc (+24 studs clearance) over obstacles when > 28 studs away
			local waypoint = goalPos
			if flatDist > 28 then
				local cruiseY = math.max(curPos.Y, goalPos.Y + 24)
				if curPos.Y < goalPos.Y + 20 then
					waypoint = Vector3.new(curPos.X, goalPos.Y + 24, curPos.Z) + (flatVec.Unit * math.min(flatDist, 10))
				else
					waypoint = Vector3.new(goalPos.X, cruiseY, goalPos.Z)
				end
			end

			local toWay = waypoint - curPos
			local maxStep = speed * stepDt
			local nextPos = (toWay.Magnitude <= maxStep) and waypoint or (curPos + toWay.Unit * maxStep)
			local lookFlat = (flatDist > 0.5) and flatVec.Unit or hrp.CFrame.LookVector
			lookFlat = Vector3.new(lookFlat.X, 0, lookFlat.Z)
			if lookFlat.Magnitude > 0.01 then
				hrp.CFrame = CFrame.lookAt(nextPos, nextPos + lookFlat.Unit)
			else
				hrp.CFrame = hrp.CFrame.Rotation + nextPos
			end
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			softLandUntil = now + 0.45

			local eta = totalDist / math.max(speed, 1)
			Movement.tweenStatus = ("Moving to %s (%dm · %.1fs)"):format(
				tweenState.short, math.floor(totalDist + 0.5), eta
			)
			return
		end

		-- 2. Zero-BodyMover Camera-Guided Fly (<= 95 studs/s, Nue Fast flight ceiling 96.2)
		if S.move.flyEnabled then
			if isBlueFloatWindow(ch) then return end
			local cam = Workspace.CurrentCamera
			if not cam then return end

			local fwd, right, up = 0, 0, 0
			local typing = (UserInputService:GetFocusedTextBox() ~= nil) or GameAdapter.isMenuBlocked()
			if not typing then
				if UserInputService:IsKeyDown(Enum.KeyCode.W) then fwd = fwd + 1 end
				if UserInputService:IsKeyDown(Enum.KeyCode.S) then fwd = fwd - 1 end
				if UserInputService:IsKeyDown(Enum.KeyCode.D) then right = right + 1 end
				if UserInputService:IsKeyDown(Enum.KeyCode.A) then right = right - 1 end
				if UserInputService:IsKeyDown(Enum.KeyCode.Space) then up = up + 1 end
				if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt) then
					up = up - 1
				end
			end

			local camCF = cam.CFrame
			local moveVec = (camCF.LookVector * fwd) + (camCF.RightVector * right) + Vector3.new(0, up, 0)
			if moveVec.Magnitude < 0.05 and not typing and hum.MoveDirection.Magnitude > 0.05 then
				-- Mobile / gamepad thumbstick fallback
				moveVec = hum.MoveDirection + Vector3.new(0, camCF.LookVector.Y * hum.MoveDirection.Magnitude, 0)
			end

			local flySpeed = math.clamp(tonumber(S.move.flySpeed) or 72, 20, limits.safeFlyMaxSpeed)
			local curPos = hrp.Position
			local nextPos = curPos
			if moveVec.Magnitude > 0.05 then
				nextPos = curPos + (moveVec.Unit * (flySpeed * stepDt))
				if not S.move.noclipEnabled and WallSweepMod and type(WallSweepMod.Clear) == "function" then
					local okCl, cleared = pcall(WallSweepMod.Clear, ch, hrp, curPos, nextPos)
					if okCl and typeof(cleared) == "Vector3" then
						nextPos = cleared
					end
				end
			end

			local flatLook = Vector3.new(camCF.LookVector.X, 0, camCF.LookVector.Z)
			if flatLook.Magnitude > 0.01 then
				hrp.CFrame = CFrame.lookAt(nextPos, nextPos + flatLook.Unit)
			else
				hrp.CFrame = hrp.CFrame.Rotation + nextPos
			end
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			softLandUntil = now + 0.45
			return
		end

		-- 3. Controller-Safe Ground Speed Boost (<= 65 studs/s; Controller resets WalkSpeed on PreRender)
		if S.move.speedEnabled and hum.MoveDirection.Magnitude > 0.05 then
			if not GameAdapter.isMenuBlocked()
				and not GameAdapter.ourBlockHeld
				and ch:GetAttribute("Limp") ~= true
				and ch:GetAttribute("Kneeling") ~= true
			then
				local wantSpeed = math.clamp(tonumber(S.move.walkSpeed) or 42, 20, limits.safeWalkBoostMax)
				local curWalk = math.max(tonumber(hum.WalkSpeed) or 16, 0)
				local extra = wantSpeed - curWalk
				if extra > 0.5 then
					local flatDir = Vector3.new(hum.MoveDirection.X, 0, hum.MoveDirection.Z)
					if flatDir.Magnitude > 0.05 then
						local curPos = hrp.Position
						local nextPos = curPos + (flatDir.Unit * (extra * stepDt))
						if not S.move.noclipEnabled and WallSweepMod and type(WallSweepMod.Clear) == "function" then
							local okCl, cleared = pcall(WallSweepMod.Clear, ch, hrp, curPos, nextPos)
							if okCl and typeof(cleared) == "Vector3" then
								nextPos = cleared
							end
						end
						hrp.CFrame = hrp.CFrame.Rotation + nextPos
					end
				end
			end
		end
	end))

	-- ========================================================================
	-- 4C. ZERO-FLICKER LIGHTING & FPS BOOSTER (Runs after WorldSky RenderPriority.First)
	-- ========================================================================
	local savedLightingState = {
		shadowsOverridden = false,
		origShadows       = true,
		cloudsOverridden  = false,
		origCloudsEnabled = true,
		postFxOverridden  = false,
		postFxStates      = {},
	}

	local function restoreWorldVisuals()
		if savedLightingState.shadowsOverridden then
			pcall(function() Lighting.GlobalShadows = savedLightingState.origShadows end)
			savedLightingState.shadowsOverridden = false
		end
		if savedLightingState.cloudsOverridden then
			local clouds = Workspace.Terrain and Workspace.Terrain:FindFirstChildOfClass("Clouds")
			if clouds then
				pcall(function() clouds.Enabled = savedLightingState.origCloudsEnabled end)
			end
			savedLightingState.cloudsOverridden = false
		end
		if savedLightingState.postFxOverridden then
			for inst, origEn in pairs(savedLightingState.postFxStates) do
				if typeof(inst) == "Instance" and inst.Parent then
					pcall(function() inst.Enabled = origEn end)
				end
			end
			table.clear(savedLightingState.postFxStates)
			savedLightingState.postFxOverridden = false
		end
	end

	local function applyWorldVisualsFrame()
		local fb = (S.world.fullbright == true)
		local ultra = (S.perf.ultra == true)
		local nf = (S.world.noFog == true) or ultra
		local dp = (S.world.disablePostFx == true) or ultra

		if fb or dp then
			if not savedLightingState.shadowsOverridden then
				savedLightingState.origShadows = Lighting.GlobalShadows
				savedLightingState.shadowsOverridden = true
			end
			if Lighting.GlobalShadows then
				Lighting.GlobalShadows = false
			end
		elseif savedLightingState.shadowsOverridden then
			pcall(function() Lighting.GlobalShadows = savedLightingState.origShadows end)
			savedLightingState.shadowsOverridden = false
		end

		if fb then
			Lighting.Brightness = 2.4
			Lighting.ClockTime = 13.5
			Lighting.ExposureCompensation = 0.22
			Lighting.Ambient = Color3.fromRGB(178, 180, 188)
			Lighting.OutdoorAmbient = Color3.fromRGB(178, 180, 188)
		end

		if nf then
			Lighting.FogStart = 100000
			Lighting.FogEnd = 100000
			local atmos = Lighting:FindFirstChildOfClass("Atmosphere")
			if atmos then
				atmos.Density = 0
				atmos.Haze = 0
				atmos.Glare = 0
			end
			local clouds = Workspace.Terrain and Workspace.Terrain:FindFirstChildOfClass("Clouds")
			if clouds then
				if not savedLightingState.cloudsOverridden then
					savedLightingState.origCloudsEnabled = clouds.Enabled
					savedLightingState.cloudsOverridden = true
				end
				if clouds.Enabled then clouds.Enabled = false end
			end
		elseif savedLightingState.cloudsOverridden then
			local clouds = Workspace.Terrain and Workspace.Terrain:FindFirstChildOfClass("Clouds")
			if clouds then
				pcall(function() clouds.Enabled = savedLightingState.origCloudsEnabled end)
			end
			savedLightingState.cloudsOverridden = false
		end

		if dp then
			savedLightingState.postFxOverridden = true
			for _, eff in ipairs(Lighting:GetChildren()) do
				if eff:IsA("BloomEffect") or eff:IsA("DepthOfFieldEffect") or eff:IsA("SunRaysEffect") or eff:IsA("BlurEffect")
					or ultra and eff:IsA("ColorCorrectionEffect")
				then
					if savedLightingState.postFxStates[eff] == nil then
						savedLightingState.postFxStates[eff] = eff.Enabled
					end
					if eff.Enabled then eff.Enabled = false end
				end
			end
		elseif savedLightingState.postFxOverridden then
			for inst, origEn in pairs(savedLightingState.postFxStates) do
				if typeof(inst) == "Instance" and inst.Parent then
					pcall(function() inst.Enabled = origEn end)
				end
			end
			table.clear(savedLightingState.postFxStates)
			savedLightingState.postFxOverridden = false
		end
	end

	local function ensureEspOverlay()
		ClientCtx.elevateThread()
		if not chamsFolder or not chamsFolder.Parent then
			chamsFolder = Instance.new("Folder")
			chamsFolder.Name = "CalamityChamsFolder"
			chamsFolder:SetAttribute("FluffyOwner", "Calamity")
			chamsFolder.Parent = ClientCtx.get3dOverlayParent()
		end
		if espGui and espGui.Parent then return end
		espGui = Instance.new("ScreenGui")
		espGui.Name = "CalamityEspOverlay"
		espGui.ResetOnSpawn = false
		espGui.IgnoreGuiInset = true
		espGui.DisplayOrder = 140
		espGui:SetAttribute("FluffyOwner", "Calamity")
		espGui.Parent = ClientCtx.getOverlayParent()
	end

	local CORNER_SIGNS = {
		{ ax = 0, ay = 0, px = 0, py = 0 }, -- Top-Left
		{ ax = 1, ay = 0, px = 1, py = 0 }, -- Top-Right
		{ ax = 0, ay = 1, px = 0, py = 1 }, -- Bottom-Left
		{ ax = 1, ay = 1, px = 1, py = 1 }, -- Bottom-Right
	}

	local function getEspSlot(idx)
		local slot = espSlots[idx]
		if slot and slot.holder and slot.holder.Parent then return slot end

		local holder = Instance.new("Frame")
		holder.Name = "EspSlot" .. idx
		holder.BackgroundTransparency = 1
		holder.Visible = false
		holder.ZIndex = 4
		holder.Parent = espGui

		-- 4 sharp L-shaped corner brackets (MomentumQTE tactical style, 0px corners)
		local box = Instance.new("Frame")
		box.Name = "CornerFrame"
		box.Size = UDim2.fromScale(1, 1)
		box.BackgroundTransparency = 1
		box.BorderSizePixel = 0
		box.ZIndex = 5
		box.Parent = holder

		local corners = {}
		for ci, cs in ipairs(CORNER_SIGNS) do
			local hArm = Instance.new("Frame")
			hArm.Name = "H" .. ci
			hArm.AnchorPoint = Vector2.new(cs.ax, cs.ay)
			hArm.Position = UDim2.fromScale(cs.px, cs.py)
			hArm.Size = UDim2.fromOffset(9, 2)
			hArm.BackgroundColor3 = PAL.Bone
			hArm.BorderSizePixel = 0
			hArm.ZIndex = 6
			hArm.Parent = box
			local hSt = Instance.new("UIStroke", hArm)
			hSt.Color = PAL.Ink
			hSt.Thickness = 1
			hSt.LineJoinMode = Enum.LineJoinMode.Miter

			local vArm = Instance.new("Frame")
			vArm.Name = "V" .. ci
			vArm.AnchorPoint = Vector2.new(cs.ax, cs.ay)
			vArm.Position = UDim2.fromScale(cs.px, cs.py)
			vArm.Size = UDim2.fromOffset(2, 9)
			vArm.BackgroundColor3 = PAL.Bone
			vArm.BorderSizePixel = 0
			vArm.ZIndex = 6
			vArm.Parent = box
			local vSt = Instance.new("UIStroke", vArm)
			vSt.Color = PAL.Ink
			vSt.Thickness = 1
			vSt.LineJoinMode = Enum.LineJoinMode.Miter

			corners[ci] = { h = hArm, v = vArm }
		end

		-- Sharp rotated 0px diamond tick for point items (Loot, Drops, Shrines)
		local pointTick = Instance.new("Frame")
		pointTick.Name = "PointTick"
		pointTick.AnchorPoint = Vector2.new(0.5, 0.5)
		pointTick.Position = UDim2.fromScale(0.5, 0.5)
		pointTick.Size = UDim2.fromOffset(7, 7)
		pointTick.Rotation = 45
		pointTick.BackgroundColor3 = PAL.Gold
		pointTick.BorderSizePixel = 0
		pointTick.Visible = false
		pointTick.ZIndex = 6
		pointTick.Parent = holder
		local ptSt = Instance.new("UIStroke", pointTick)
		ptSt.Color = PAL.Ink
		ptSt.Thickness = 1.4
		ptSt.LineJoinMode = Enum.LineJoinMode.Miter

		-- Vertical HP Micro-Bar (BossBar bone-white/gold/ember palette, 1px ink rim)
		local hpBg = Instance.new("Frame")
		hpBg.Size = UDim2.new(0, 2, 1, 0)
		hpBg.Position = UDim2.fromOffset(-6, 0)
		hpBg.BackgroundColor3 = PAL.Ink
		hpBg.BackgroundTransparency = 0.15
		hpBg.BorderSizePixel = 0
		hpBg.ZIndex = 5
		hpBg.Parent = holder
		local hpSt = Instance.new("UIStroke", hpBg)
		hpSt.Color = PAL.Ink
		hpSt.Thickness = 1

		local hpFill = Instance.new("Frame")
		hpFill.AnchorPoint = Vector2.new(0, 1)
		hpFill.Position = UDim2.fromScale(0, 1)
		hpFill.Size = UDim2.fromScale(1, 1)
		hpFill.BackgroundColor3 = PAL.Bone
		hpFill.BorderSizePixel = 0
		hpFill.ZIndex = 6
		hpFill.Parent = hpBg

		-- Horizontal Posture Micro-Bar (below frame)
		local posBg = Instance.new("Frame")
		posBg.Size = UDim2.new(1, 0, 0, 2)
		posBg.Position = UDim2.new(0, 0, 1, 3)
		posBg.BackgroundColor3 = PAL.Ink
		posBg.BackgroundTransparency = 0.15
		posBg.BorderSizePixel = 0
		posBg.ZIndex = 5
		posBg.Parent = holder
		local posSt = Instance.new("UIStroke", posBg)
		posSt.Color = PAL.Ink
		posSt.Thickness = 1

		local posFill = Instance.new("Frame")
		posFill.Size = UDim2.fromScale(0, 1)
		posFill.BackgroundColor3 = PAL.Slate
		posFill.BorderSizePixel = 0
		posFill.ZIndex = 6
		posFill.Parent = posBg

		-- Top Name + Distance + Tactical Tag Label (Sarpanch Bold)
		local topLbl = Instance.new("TextLabel")
		topLbl.BackgroundTransparency = 1
		topLbl.AnchorPoint = Vector2.new(0.5, 1)
		topLbl.Position = UDim2.new(0.5, 0, 0, -4)
		topLbl.Size = UDim2.fromOffset(250, 15)
		topLbl.FontFace = FONT_BOLD
		topLbl.TextSize = 12
		topLbl.TextColor3 = PAL.Bone
		topLbl.ZIndex = 7
		topLbl.Parent = holder
		addInkStroke(topLbl, 1.6, 0.08)

		-- Bottom Weapon / Metadata Sub-Readout Label (Sarpanch SemiBold)
		local botLbl = Instance.new("TextLabel")
		botLbl.BackgroundTransparency = 1
		botLbl.AnchorPoint = Vector2.new(0.5, 0)
		botLbl.Position = UDim2.new(0.5, 0, 1, 6)
		botLbl.Size = UDim2.fromOffset(300, 13)
		botLbl.FontFace = FONT_SEMI
		botLbl.TextSize = 11
		botLbl.TextColor3 = PAL.Dim
		botLbl.ZIndex = 7
		botLbl.Parent = holder
		addInkStroke(botLbl, 1.4, 0.12)

		slot = {
			holder    = holder,
			box       = box,
			corners   = corners,
			pointTick = pointTick,
			hpBg      = hpBg,
			hpFill    = hpFill,
			posBg     = posBg,
			posFill   = posFill,
			topLbl    = topLbl,
			botLbl    = botLbl,
		}
		espSlots[idx] = slot
		return slot
	end

	local function getChamSlot(idx)
		ClientCtx.elevateThread()
		local hl = chamsPool[idx]
		if hl and hl.Parent then return hl end
		if not chamsFolder or not chamsFolder.Parent then
			chamsFolder = Instance.new("Folder")
			chamsFolder.Name = "CalamityChamsFolder"
			chamsFolder:SetAttribute("FluffyOwner", "Calamity")
			chamsFolder.Parent = ClientCtx.get3dOverlayParent()
		end
		hl = Instance.new("Highlight")
		hl.Name = "EspCham" .. idx
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.FillTransparency = 0.74
		hl.OutlineTransparency = 0.20
		hl.Enabled = false
		hl.Parent = chamsFolder
		chamsPool[idx] = hl
		return hl
	end

	local function hideAllEspVisuals()
		for _, s in ipairs(espSlots) do
			if s.holder then s.holder.Visible = false end
		end
		for _, hl in ipairs(chamsPool) do
			if hl then
				hl.Enabled = false
				hl.Adornee = nil
			end
		end
	end

	regCleanup(function()
		ClientCtx.elevateThread()
		Movement.stopTween("Unloaded")
		restoreCharacterCollision()
		restoreWorldVisuals()
		hideAllQuestVisuals()
		hideAllEspVisuals()
		for _, g in ipairs({ cursorGui, hudGui, questGui, questWorldFolder, espGui, chamsFolder }) do
			if g then pcall(function() g:Destroy() end) end
		end
		cursorGui, hudGui, questGui, questWorldFolder, espGui, chamsFolder = nil, nil, nil, nil, nil, nil
	end)

	local function myMissionRunId()
		local mw = LocalPlayer:GetAttribute("MissionWith")
		return (type(mw) == "number") and mw or LocalPlayer.UserId
	end

	local function scanEspWorld(myChar, myPos)
		table.clear(trackedTargets)
		local maxDist = tonumber(S.esp.maxDistance) or 650
		local seenModels = {}

		local function considerModel(model)
			if not model or model == myChar or seenModels[model] or not model:IsA("Model") then return end
			seenModels[model] = true
			local hrp = GameAdapter.getModelRoot(model)
			local hum = model:FindFirstChildOfClass("Humanoid")
			local maxHp = hum and hum.MaxHealth or tonumber(model:GetAttribute("MaxHealth"))
			local curHp = hum and hum.Health or tonumber(model:GetAttribute("Health"))
			if not hrp then return end
			if hum and hum.Health <= 0 then return end
			if not hum and (not curHp or curHp <= 0) and not CollectionService:HasTag(model, "Boss") then return end

			local dist = (hrp.Position - myPos).Magnitude
			if dist > maxDist then return end

			local ownerId = model:GetAttribute("SummonOf") or model:GetAttribute("OwnerId") or model:GetAttribute("OwnerUserId")
			if ownerId == LocalPlayer.UserId then return end

			local plr = Players:GetPlayerFromCharacter(model)
			local kGradeIdx = tonumber(model:GetAttribute("KaisenGrade"))
			local isBoss = (not plr) and (
				CollectionService:HasTag(model, "Boss")
				or model:GetAttribute("Boss") ~= nil
				or model:GetAttribute("BossId") ~= nil
				or model:GetAttribute("ChallengeBoss") ~= nil
				or model:GetAttribute("Mammoth") ~= nil
				or (kGradeIdx ~= nil and kGradeIdx >= 6) -- 6 = Special Grade in Kaisen.luau:9
			)
			local isCurse = (not plr) and (not isBoss) and (
				model:GetAttribute("CursePersona") ~= nil
				or model:GetAttribute("Curse") == true
				or model.Name:find("Curse", 1, true) ~= nil
				or (model.Parent and model.Parent.Name == "TenShadows")
			)
			local isFriendlyFolk = (not plr) and (not isBoss) and (not isCurse)
				and (model:GetAttribute("KaisenFolk") == true)
				and (tonumber(model:GetAttribute("KaisenAggro") or 0) == 0)

			local category, allowed, rank = nil, false, 5
			if plr then
				category = "player"
				allowed = (S.esp.showPlayers == true)
				rank = 1
			elseif isBoss then
				category = "boss"
				allowed = (S.esp.showBosses == true)
				rank = 1
			elseif isCurse then
				category = "curse"
				allowed = (S.esp.showCurses == true)
				rank = 2
			elseif not isFriendlyFolk then
				category = "sorcerer"
				allowed = (S.esp.showBosses == true)
				rank = 3
			end

			if allowed then
				local dispName = plr and plr.DisplayName
					or tostring(model:GetAttribute("Boss") or model:GetAttribute("KaisenName") or model:GetAttribute("CursePersona") or model.Name)
				if dispName:match("^%x+%-%x+%-%x+") then
					dispName = isCurse and "Curse Spirit" or "Sorcerer"
				end
				local isStealth = (plr and plr:GetAttribute("Energy") == "none")
					or (model:GetAttribute("GuardUnseen") == true)

				-- Build rich tactical sub-label (Player: Grade · Technique · Clan · Weapon | NPC: Title · Grade · Weapon)
				local metaParts = {}
				if plr then
					local gShort = formatShortGrade(plr:GetAttribute("Grade"))
					if gShort then metaParts[#metaParts + 1] = gShort end
					local tech = plr:GetAttribute("Technique")
					if plr:GetAttribute("Energy") == "none" then
						metaParts[#metaParts + 1] = "HR"
					elseif type(tech) == "string" and tech ~= "" and tech:lower() ~= "none" then
						metaParts[#metaParts + 1] = tech
					end
					local clan = plr:GetAttribute("Clan")
					if type(clan) == "string" and clan ~= "" and clan:lower() ~= "none" then
						metaParts[#metaParts + 1] = clan
					end
					local wpn = formatWeapon(tostring(model:GetAttribute("Weapon") or "Fist"))
					metaParts[#metaParts + 1] = wpn
				else
					local kTitle = model:GetAttribute("KaisenTitle") or model:GetAttribute("Faction")
					local gFull = kGradeIdx and KAISEN_GRADES[kGradeIdx] or nil
					if isCurse then
						metaParts[#metaParts + 1] = gFull and (gFull .. " Curse") or "Curse Spirit"
					else
						if type(kTitle) == "string" and kTitle ~= "" then
							metaParts[#metaParts + 1] = kTitle
						end
						if gFull then
							metaParts[#metaParts + 1] = gFull
						end
						local kTech = model:GetAttribute("KaisenTechnique")
						if type(kTech) == "string" and kTech ~= "" then
							metaParts[#metaParts + 1] = kTech
						else
							local rawWpn = model:GetAttribute("Weapon")
							if type(rawWpn) == "string" and rawWpn ~= "" then
								metaParts[#metaParts + 1] = formatWeapon(rawWpn)
							end
						end
					end
				end

				trackedTargets[#trackedTargets + 1] = {
					isChar   = true,
					model    = model,
					hrp      = hrp,
					hum      = hum,
					curHp    = curHp or 100,
					maxHp    = maxHp or 100,
					name     = dispName,
					detail   = string.upper(table.concat(metaParts, " · ")),
					category = category,
					color    = ESP_COLORS[category] or ESP_COLORS.sorcerer,
					stealth  = isStealth,
					isBoss   = isBoss,
					dist     = dist,
					rank     = rank,
				}
			end
		end

		-- 1. Living Entities (World.Entities + Boss-tagged + TenShadows)
		local world = Workspace:FindFirstChild("World")
		local entities = world and world:FindFirstChild("Entities")
		if entities then
			for _, model in ipairs(entities:GetChildren()) do
				considerModel(model)
			end
		end
		for _, bossInst in ipairs(CollectionService:GetTagged("Boss")) do
			if bossInst:IsA("Model") then
				considerModel(bossInst)
			elseif bossInst.Parent and bossInst.Parent:IsA("Model") then
				considerModel(bossInst.Parent)
			end
		end
		local tsFolder = Workspace:FindFirstChild("TenShadows")
		if tsFolder then
			for _, model in ipairs(tsFolder:GetChildren()) do
				considerModel(model)
			end
		end

		-- 2. Loot Bags, Dropped Items/Yen, Cursed Tools, Domain Shards & Mission Pickups
		if S.esp.showLoot then
			local runId = myMissionRunId()
			for _, bag in ipairs(CollectionService:GetTagged("LootBag")) do
				local forAttr = bag:GetAttribute("For")
				if forAttr == nil or forAttr == runId then
					local pos = getModelPos(bag)
					if pos and (pos - myPos).Magnitude <= maxDist then
						trackedTargets[#trackedTargets + 1] = {
							isChar   = false,
							pos      = pos,
							name     = "Loot Bag",
							sub      = "Ready to claim",
							category = "loot",
							color    = ESP_COLORS.loot,
							dist     = (pos - myPos).Magnitude,
							rank     = 2,
						}
					end
				end
			end

			for _, drop in ipairs(CollectionService:GetTagged("Dropped")) do
				local pos = getModelPos(drop)
				if pos and (pos - myPos).Magnitude <= maxDist then
					local yen = drop:GetAttribute("Yen") or drop:GetAttribute("Amount")
					local itemName = drop:GetAttribute("Item") or drop:GetAttribute("Name")
					local label = (tonumber(yen) and ("¥" .. tostring(yen)))
						or (type(itemName) == "string" and itemName)
						or "Dropped Item"
					trackedTargets[#trackedTargets + 1] = {
						isChar   = false,
						pos      = pos,
						name     = label,
						sub      = "Drop",
						category = "drop",
						color    = ESP_COLORS.drop,
						dist     = (pos - myPos).Magnitude,
						rank     = 3,
					}
				end
			end

			for _, tagInfo in ipairs({
				{ "CursedTool",    "Cursed Tool" },
				{ "DomainShard",   "Domain Shard" },
				{ "MissionItem",   "Mission Item" },
				{ "MissionPickup", "Mission Pickup" },
			}) do
				for _, obj in ipairs(CollectionService:GetTagged(tagInfo[1])) do
					local pos = getModelPos(obj)
					if pos and (pos - myPos).Magnitude <= maxDist then
						trackedTargets[#trackedTargets + 1] = {
							isChar   = false,
							pos      = pos,
							name     = tostring(obj:GetAttribute("Name") or obj.Name or tagInfo[2]),
							sub      = tagInfo[2],
							category = "loot",
							color    = ESP_COLORS.loot,
							dist     = (pos - myPos).Magnitude,
							rank     = 2,
						}
					end
				end
			end
		end

		-- 3. Shops, Black Market Broker, Tailor, Bathhouse & Story NPCs
		if S.esp.showNpcs then
			local pts = Movement.collectWorldPoints(myPos, false)
			for _, pt in ipairs(pts) do
				if pt.showInEsp then
					local p = (type(pt.liveFn) == "function" and pt.liveFn()) or pt.pos
					if typeof(p) == "Vector3" then
						local d = (p - myPos).Magnitude
						if d <= maxDist then
							trackedTargets[#trackedTargets + 1] = {
								isChar   = false,
								pos      = p,
								name     = tostring(pt.espName or pt.label),
								sub      = tostring(pt.espRole or "NPC"),
								category = "npc",
								color    = ESP_COLORS.npc,
								dist     = d,
								rank     = 5,
							}
						end
					end
				end
			end
		end

		-- 4. Shrines
		if S.esp.showShrines then
			for _, sh in ipairs(CollectionService:GetTagged("Shrine")) do
				local pos = getModelPos(sh)
				if pos and (pos - myPos).Magnitude <= maxDist then
					trackedTargets[#trackedTargets + 1] = {
						isChar   = false,
						pos      = pos,
						name     = "Shrine",
						sub      = "Upgrade & Meditate",
						category = "shrine",
						color    = ESP_COLORS.shrine,
						dist     = (pos - myPos).Magnitude,
						rank     = 6,
					}
				end
			end
		end

		table.sort(trackedTargets, function(a, b)
			if a.rank ~= b.rank then return a.rank < b.rank end
			return a.dist < b.dist
		end)
	end

	-- ========================================================================
	-- 6. PERIODIC DATA SCAN (4 Hz) + SMOOTH 60 FPS VIEWPORT RENDERER
	-- ========================================================================
	local lastScanAt = 0
	regConn(RunService.Heartbeat:Connect(function()
		if not isAliveEpoch() then return end
		ClientCtx.elevateThread()
		local now = os.clock()
		if (now - lastScanAt) < 0.22 then return end
		lastScanAt = now

		-- Status Card (Native CALAMITY Sarpanch style)
		if S.parry.threatHud then
			ensureStatusHud()
			hudGui.Enabled = true
			local st = ParryEngine.Telemetry.stats
			local clashes = Minigames.stats.clashSolved + Minigames.stats.veilSolved + Minigames.stats.momentumSolved
			if ClientCtx.StaffPaused then
				hudTitle.Text = "AUTO PARRY  //  PAUSED (STAFF)"
				hudTitle.TextColor3 = PAL.Ember
				if hudAccent then hudAccent.BackgroundColor3 = PAL.Ember end
			elseif S.parry.enabled then
				hudTitle.Text = ("AUTO PARRY  //  ACTIVE %d%%"):format(tonumber(S.parry.parryChance) or 100)
				hudTitle.TextColor3 = PAL.Bone
				if hudAccent then hudAccent.BackgroundColor3 = PAL.Gold end
			else
				hudTitle.Text = "AUTO PARRY  //  STANDBY"
				hudTitle.TextColor3 = PAL.Dim
				if hudAccent then hudAccent.BackgroundColor3 = PAL.Dim end
			end
			hudStats.Text = ("PARRY %d   DODGE %d   CLASH %d"):format(
				st.parry + st.block, st.perfectDodge, clashes
			)
		elseif hudGui then
			hudGui.Enabled = false
		end

		local myChar, myHrp = GameAdapter.getLocalCharacter()
		if not myChar or not myHrp then
			ClientCtx.QuestState.summary = "Waiting for character..."
			ClientCtx.QuestState.count = 0
			table.clear(activeQuestPins)
			table.clear(activeTrailNodes)
			table.clear(trackedTargets)
			return
		end

		if S.quest.enabled then
			resolveQuestTargets(myHrp.Position)
			if #activeQuestPins > 0 then
				local p = activeQuestPins[1]
				local d = math.floor((p.pos - myHrp.Position).Magnitude + 0.5)
				ClientCtx.QuestState.summary = ("%s: %s (%dm)"):format(p.title, p.sub, d)
				ClientCtx.QuestState.count = #activeQuestPins
			else
				ClientCtx.QuestState.summary = "No active quest target found"
				ClientCtx.QuestState.count = 0
			end
		else
			table.clear(activeQuestPins)
			table.clear(activeTrailNodes)
		end

		if S.esp.enabled then
			scanEspWorld(myChar, myHrp.Position)
		else
			table.clear(trackedTargets)
		end
	end))

	regConn(RunService.RenderStepped:Connect(function()
		if not isAliveEpoch() then return end
		ClientCtx.elevateThread()

		-- 0. Render Custom UI Mouse Pointer & Modal Mouse-Unlock whenever Fluffy UI is visible
		do
			local lib = ClientCtx.Library
			local mPos = UserInputService:GetMouseLocation()
			local fullOpen = (lib ~= nil) and (lib.Toggled == true) and (lib.Minimized ~= true)
			local pillHover = (lib ~= nil) and (lib.Minimized == true) and (S.ui.showIsland ~= false) and (mPos.Y <= 74)
			if fullOpen or pillHover then
				ensureCursorOverlay()
				cursorGui.Enabled = true
				cursorModalBtn.Visible = fullOpen
				cursorRoot.Position = UDim2.fromOffset(mPos.X, mPos.Y)
				cursorRoot.Visible = true
			elseif cursorGui then
				cursorModalBtn.Visible = false
				cursorRoot.Visible = false
				cursorGui.Enabled = false
			end
		end

		local cam = Workspace.CurrentCamera
		local myChar, myHrp = GameAdapter.getLocalCharacter()
		if not cam or not myChar or not myHrp then
			hideAllQuestVisuals()
			hideAllEspVisuals()
			return
		end

		local vpSize = cam.ViewportSize
		if vpSize.X < 20 or vpSize.Y < 20 then return end
		local center = vpSize * 0.5
		local myPos = myHrp.Position
		local baseCF = myHrp.CFrame
		local now = os.clock()

		-- A. Render Quest Arrow, Native MissionMarkers.Art World Pins & 3D Trail Rings
		if S.quest.enabled and #activeQuestPins > 0 then
			ensureQuestOverlay()
			questGui.Enabled = true

			local primary = activeQuestPins[1]
			local pPos = primary.pos
			local dist = math.floor((pPos - myPos).Magnitude + 0.5)
			local dy = pPos.Y - myPos.Y
			local elevTag = (dy > 18 and "  //  UP") or (dy < -18 and "  //  DOWN") or ""

			local vp, onScreen = cam:WorldToViewportPoint(pPos + Vector3.new(0, 2.6, 0))
			local screenPt = Vector2.new(vp.X, vp.Y)
			local delta2D = screenPt - center
			local ringRadius = math.clamp(math.min(vpSize.X, vpSize.Y) * 0.21, 110, 168)

			local showCompassArrow = (vp.Z <= 0) or (not onScreen) or (delta2D.Magnitude > ringRadius * 0.85 and dist > 20)
			if showCompassArrow then
				local dir2D
				if vp.Z > 0 and delta2D.Magnitude > 1 then
					dir2D = delta2D.Unit
				else
					local rel = cam.CFrame:PointToObjectSpace(pPos)
					local proj = Vector2.new(rel.X, -rel.Y + 0.35 * math.abs(rel.Z))
					dir2D = (proj.Magnitude > 1e-3) and proj.Unit or Vector2.new(0, 1)
				end

				local arrowPos = center + dir2D * ringRadius
				local deg = math.deg(math.atan2(dir2D.Y, dir2D.X)) + 90
				arrowRoot.Position = UDim2.fromOffset(arrowPos.X, arrowPos.Y)
				arrowRoot.Rotation = deg
				arrowChevronL.BackgroundColor3 = primary.color
				arrowChevronR.BackgroundColor3 = primary.color
				if arrowTail then arrowTail.BackgroundColor3 = PAL.Bone end
				arrowRoot.Visible = true

				local cardPos = arrowPos + Vector2.new(0, (dir2D.Y > 0.35) and -34 or 34)
				cardPos = Vector2.new(
					math.clamp(cardPos.X, 122, vpSize.X - 122),
					math.clamp(cardPos.Y, 32, vpSize.Y - 32)
				)
				arrowCard.Position = UDim2.fromOffset(cardPos.X, cardPos.Y)
				if arrowRule then arrowRule.BackgroundColor3 = primary.color end
				arrowTitle.Text = ("%s   %dM%s"):format(string.upper(primary.title), dist, elevTag)
				arrowSub.Text = primary.sub
				arrowCard.Visible = true
			else
				arrowRoot.Visible = false
				arrowCard.Visible = false
			end

			-- Render on-screen native MissionMarkers.Art sprite pins
			local pinUsed = 0
			for i = 1, math.min(#activeQuestPins, 6) do
				local qPin = activeQuestPins[i]
				local qVp = cam:WorldToViewportPoint(qPin.pos + Vector3.new(0, 2.8, 0))
				if qVp.Z > 0 and qVp.X >= -40 and qVp.X <= vpSize.X + 40 and qVp.Y >= -40 and qVp.Y <= vpSize.Y + 40 then
					pinUsed = pinUsed + 1
					local card = getQuestPinCard(pinUsed)
					local qDist = math.floor((qPin.pos - myPos).Magnitude + 0.5)
					local qDy = qPin.pos.Y - myPos.Y
					card.root.Position = UDim2.fromOffset(qVp.X, qVp.Y)
					applyMarkerRect(card.pinImg, qPin.isPrimary and "pin_lit" or "pin")
					card.pinImg.ImageColor3 = qPin.color
					applyMarkerRect(card.icoImg, KIND_TO_ICON[qPin.kind] or "ico_onward")
					card.icoImg.ImageColor3 = PAL.Bone
					if math.abs(qDy) > 18 then
						applyMarkerRect(card.elevImg, qDy > 0 and "up" or "down")
						card.elevImg.ImageColor3 = qPin.color
						card.elevImg.Visible = true
					else
						card.elevImg.Visible = false
					end
					card.title.Text = ("%s   %dM"):format(string.upper(qPin.title), qDist)
					card.title.TextColor3 = qPin.isPrimary and PAL.Bone or PAL.Soft
					card.sub.Text = qPin.sub
					card.root.Visible = true
				end
			end
			for j = pinUsed + 1, #questPinCards do
				if questPinCards[j] and questPinCards[j].root then
					questPinCards[j].root.Visible = false
				end
			end

			-- 3D Destination Hairline Beacon + Ground Ring (Adorneed to myHrp so it renders 100% reliably!)
			if S.quest.showBeacon then
				if not beaconAdorn or not beaconAdorn.Parent then
					beaconAdorn = Instance.new("CylinderHandleAdornment")
					beaconAdorn.Name = "QuestBeacon"
					beaconAdorn.AlwaysOnTop = true
					beaconAdorn.Height = 24
					beaconAdorn.Radius = 0.16
					beaconAdorn.Transparency = 0.42
					beaconAdorn.ZIndex = 3
					beaconAdorn.Parent = questWorldFolder
				end
				if not beaconRingAdorn or not beaconRingAdorn.Parent then
					beaconRingAdorn = Instance.new("CylinderHandleAdornment")
					beaconRingAdorn.Name = "QuestRing"
					beaconRingAdorn.AlwaysOnTop = true
					beaconRingAdorn.Height = 0.14
					beaconRingAdorn.Radius = 2.2
					beaconRingAdorn.InnerRadius = 1.85
					beaconRingAdorn.Transparency = 0.28
					beaconRingAdorn.ZIndex = 4
					beaconRingAdorn.Parent = questWorldFolder
				end
				beaconAdorn.Adornee = myHrp
				beaconAdorn.Color3 = primary.color
				beaconAdorn.CFrame = baseCF:ToObjectSpace(CFrame.new(pPos + Vector3.new(0, 12, 0)) * CFrame.Angles(math.rad(90), 0, 0))
				beaconAdorn.Visible = (dist >= 12)

				beaconRingAdorn.Adornee = myHrp
				beaconRingAdorn.Color3 = primary.color
				beaconRingAdorn.CFrame = baseCF:ToObjectSpace(CFrame.new(pPos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(math.rad(90), 0, 0))
				beaconRingAdorn.Visible = (dist >= 6)
			else
				if beaconAdorn then beaconAdorn.Visible = false end
				if beaconRingAdorn then beaconRingAdorn.Visible = false end
			end

			-- 3D Flat Tactical Ground Ring Steps for residue/clue trails (Adorneed to myHrp)
			local trailUsed = 0
			if S.quest.showTrail and #activeTrailNodes > 0 then
				for i, pt in ipairs(activeTrailNodes) do
					trailUsed = trailUsed + 1
					local ring = trailAdorns[trailUsed]
					if not ring or not ring.Parent then
						ring = Instance.new("CylinderHandleAdornment")
						ring.Name = "TrailRing" .. trailUsed
						ring.AlwaysOnTop = true
						ring.Height = 0.12
						ring.ZIndex = 4
						ring.Parent = questWorldFolder
						trailAdorns[trailUsed] = ring
					end
					local isGoal = (i == #activeTrailNodes)
					ring.Adornee = myHrp
					ring.Radius = isGoal and 1.65 or 0.85
					ring.InnerRadius = isGoal and 1.25 or 0.58
					ring.Color3 = isGoal and PAL.Gold or PAL.Sage
					ring.Transparency = isGoal and 0.20 or 0.35
					ring.CFrame = baseCF:ToObjectSpace(CFrame.new(pt + Vector3.new(0, 0.25, 0)) * CFrame.Angles(math.rad(90), 0, 0))
					ring.Visible = true
				end
			end
			for j = trailUsed + 1, #trailAdorns do
				if trailAdorns[j] then trailAdorns[j].Visible = false end
			end
		else
			hideAllQuestVisuals()
		end

		-- B. Render Tactical CALAMITY L-Bracket + Chams ESP
		if S.esp.enabled and #trackedTargets > 0 then
			ensureEspOverlay()
			espGui.Enabled = true

			local slotUsed = 0
			local chamUsed = 0

			for i = 1, math.min(#trackedTargets, 36) do
				local t = trackedTargets[i]
				if t.isChar then
					local hrp = t.hrp
					local hum = t.hum
					local curHp = (hum and hum.Health) or t.curHp or 0
					local maxHp = (hum and hum.MaxHealth) or t.maxHp or 100
					if hrp and hrp.Parent and curHp > 0 then
						local wPos = hrp.Position
						local dist = math.floor((wPos - myPos).Magnitude + 0.5)

						-- Subtle muted character Highlight Chams (nearest 16 characters)
						if S.esp.showChams and chamUsed < 16 and t.model and t.model.Parent then
							chamUsed = chamUsed + 1
							local hl = getChamSlot(chamUsed)
							hl.Adornee = t.model
							hl.FillColor = t.color
							hl.OutlineColor = t.color
							hl.FillTransparency = 0.82
							hl.OutlineTransparency = 0.32
							hl.Enabled = true
						end

						local topVp = cam:WorldToViewportPoint(wPos + Vector3.new(0, 3.1, 0))
						local botVp = cam:WorldToViewportPoint(wPos - Vector3.new(0, 3.0, 0))
						if topVp.Z > 0 and botVp.Z > 0
							and topVp.X >= -80 and topVp.X <= vpSize.X + 80
							and botVp.Y >= -80 and topVp.Y <= vpSize.Y + 80
						then
							slotUsed = slotUsed + 1
							local slot = getEspSlot(slotUsed)
							local h = math.clamp(math.abs(botVp.Y - topVp.Y), 14, vpSize.Y * 0.75)
							local w = math.clamp(h * 0.58, 10, vpSize.X * 0.45)
							local x = math.floor((topVp.X + botVp.X) * 0.5 - w * 0.5 + 0.5)
							local y = math.floor(topVp.Y + 0.5)

							slot.holder.Position = UDim2.fromOffset(x, y)
							slot.holder.Size = UDim2.fromOffset(w, h)
							slot.pointTick.Visible = false

							local inCounter = S.esp.showAlerts and ParryEngine.isInCounterStance(t.model, now)
							local frameColor = inCounter and PAL.Ember or t.color

							local showBoxNow = S.esp.showBoxes and (dist <= 360) and (h >= 16)
							slot.box.Visible = showBoxNow
							if showBoxNow then
								local arm = math.clamp(math.floor(math.min(w, h) * 0.25), 4, 12)
								for _, c in ipairs(slot.corners) do
									c.h.Size = UDim2.fromOffset(arm, 2)
									c.v.Size = UDim2.fromOffset(2, arm)
									c.h.BackgroundColor3 = frameColor
									c.v.BackgroundColor3 = frameColor
								end
							end

							local stateTag = ""
							if inCounter then
								stateTag = "  //  COUNTER"
							elseif S.esp.showAlerts and t.stealth then
								stateTag = "  //  UNSEEN"
							elseif t.isBoss then
								stateTag = "  //  BOSS"
							end

							slot.topLbl.Text = ("%s   %dM%s"):format(t.name, dist, stateTag)
							slot.topLbl.TextColor3 = inCounter and PAL.Ember
								or (t.stealth and S.esp.showAlerts and PAL.Gold)
								or t.color

							if S.esp.showBars and h >= 18 then
								local hpRatio = math.clamp(curHp / math.max(maxHp, 1), 0, 1)
								slot.hpBg.Visible = true
								slot.hpFill.Size = UDim2.fromScale(1, hpRatio)
								slot.hpFill.BackgroundColor3 = (hpRatio <= 0.28 and PAL.Ember)
									or (hpRatio <= 0.58 and PAL.Gold)
									or PAL.Bone

								local posture = math.clamp((tonumber(t.model:GetAttribute("Posture")) or 0) / 100, 0, 1)
								if posture > 0.02 then
									slot.posBg.Visible = true
									slot.posFill.Size = UDim2.fromScale(posture, 1)
									slot.posFill.BackgroundColor3 = (posture >= 0.78 and PAL.Ember)
										or (posture >= 0.52 and PAL.Gold)
										or PAL.Slate
								else
									slot.posBg.Visible = false
								end
							else
								slot.hpBg.Visible = false
								slot.posBg.Visible = false
							end

							if S.esp.showWeapon then
								local detailTxt = t.detail
								if not detailTxt or detailTxt == "" then
									detailTxt = string.upper(formatWeapon(tostring(t.model:GetAttribute("Weapon") or "Fist")))
								end
								slot.botLbl.Text = detailTxt
								slot.botLbl.Visible = true
							else
								slot.botLbl.Visible = false
							end

							slot.holder.Visible = true
						end
					end
				elseif t.pos then
					-- World Item / Shop / Story NPC / Loot / Shrine Sharp Diamond Marker
					local pVp = cam:WorldToViewportPoint(t.pos + Vector3.new(0, 1.5, 0))
					if pVp.Z > 0 and pVp.X >= -40 and pVp.X <= vpSize.X + 40 and pVp.Y >= -40 and pVp.Y <= vpSize.Y + 40 then
						slotUsed = slotUsed + 1
						local slot = getEspSlot(slotUsed)
						local dist = math.floor((t.pos - myPos).Magnitude + 0.5)

						slot.holder.Position = UDim2.fromOffset(math.floor(pVp.X - 6 + 0.5), math.floor(pVp.Y - 6 + 0.5))
						slot.holder.Size = UDim2.fromOffset(12, 12)
						slot.box.Visible = false
						slot.pointTick.BackgroundColor3 = t.color
						slot.pointTick.Visible = true
						slot.hpBg.Visible = false
						slot.posBg.Visible = false
						slot.topLbl.Text = ("%s   %dM"):format(string.upper(t.name), dist)
						slot.topLbl.TextColor3 = t.color
						if type(t.sub) == "string" and t.sub ~= "" and S.esp.showWeapon then
							slot.botLbl.Text = string.upper(t.sub)
							slot.botLbl.Visible = true
						else
							slot.botLbl.Visible = false
						end
						slot.holder.Visible = true
					end
				end
			end

			for j = slotUsed + 1, #espSlots do
				if espSlots[j] and espSlots[j].holder then
					espSlots[j].holder.Visible = false
				end
			end
			for j = chamUsed + 1, #chamsPool do
				if chamsPool[j] then
					chamsPool[j].Enabled = false
					chamsPool[j].Adornee = nil
				end
			end
		else
			hideAllEspVisuals()
		end

		-- C. Apply Fullbright / No Fog / Post-FX Booster cleanly after WorldSky's RenderPriority.First step
		applyWorldVisualsFrame()
	end))

	-- [premium]
	-- ========================================================================
	-- 8. STANDALONE GUN AUTO AIM (GLOCK / DUAL PISTOLS / BOW — SILENT AIM)
	-- ========================================================================
	local GunAim = {}
	ClientCtx.GunAim = GunAim
	local FRIENDLY_AIM_TAGS = { "WeaponShop_Keeper", "FoodShop_Keeper", "Tailor_Keeper", "BM_Vendor", "StoryPerson" }
	local gunAimLastFireAt = 0
	local gunAimLockedTarget = nil

	-- Visual FOV Circle + Lock Indicator (CoreGui/gethui, zero Drawing dependency, cleaned on unload)
	local gunFovGui = Instance.new("ScreenGui")
	gunFovGui.Name = "FluffyGunAimFOV"
	gunFovGui:SetAttribute("FluffyOwner", "Calamity")
	gunFovGui.ResetOnSpawn = false
	gunFovGui.IgnoreGuiInset = true
	gunFovGui.DisplayOrder = 120
	gunFovGui.Enabled = false
	pcall(function() gunFovGui.Parent = ClientCtx.getOverlayParent() end)

	local gunFovRing = Instance.new("Frame")
	gunFovRing.Name = "FOVRing"
	gunFovRing.AnchorPoint = Vector2.new(0.5, 0.5)
	gunFovRing.BackgroundTransparency = 1
	gunFovRing.BorderSizePixel = 0
	gunFovRing.Size = UDim2.fromOffset(440, 440)
	gunFovRing.Parent = gunFovGui

	local gunFovCorner = Instance.new("UICorner")
	gunFovCorner.CornerRadius = UDim.new(1, 0)
	gunFovCorner.Parent = gunFovRing

	local gunFovStroke = Instance.new("UIStroke")
	gunFovStroke.Thickness = 1.6
	gunFovStroke.Color = Color3.fromRGB(235, 195, 205)
	gunFovStroke.Transparency = 0.4
	gunFovStroke.Parent = gunFovRing

	local gunFovLbl = Instance.new("TextLabel")
	gunFovLbl.Name = "LockLabel"
	gunFovLbl.AnchorPoint = Vector2.new(0.5, 0)
	gunFovLbl.Position = UDim2.new(0.5, 0, 1, 6)
	gunFovLbl.Size = UDim2.fromOffset(220, 18)
	gunFovLbl.BackgroundTransparency = 1
	gunFovLbl.Font = Enum.Font.GothamBold
	gunFovLbl.TextSize = 12
	gunFovLbl.TextColor3 = Color3.fromRGB(110, 245, 165)
	gunFovLbl.TextStrokeTransparency = 0.35
	gunFovLbl.Text = ""
	gunFovLbl.Visible = false
	gunFovLbl.Parent = gunFovRing

	regCleanup(function()
		pcall(function() gunFovGui:Destroy() end)
	end)

	local function isFriendlyAimModel(m)
		for _, tag in ipairs(FRIENDLY_AIM_TAGS) do
			if CollectionService:HasTag(m, tag) then return true end
		end
		return false
	end

	local function getGunAimCursor(cam)
		local lastType = UserInputService:GetLastInputType()
		if (UserInputService.TouchEnabled and not UserInputService.MouseEnabled)
			or lastType == Enum.UserInputType.Touch
			or tostring(lastType.Name):find("Gamepad", 1, true)
		then
			return cam.ViewportSize * 0.5
		end
		return UserInputService:GetMouseLocation()
	end

	local function predictGunAimPos(model, part)
		local pos = part.Position
		local lead = math.clamp(tonumber(S.gunAim.prediction) or 0, 0, 0.40)
		if S.gunAim.pingPredict then
			local pingMs = (type(ClientCtx.getPingMs) == "function" and tonumber(ClientCtx.getPingMs())) or 0
			lead = lead + math.clamp(pingMs / 2000, 0, 0.20)
		end
		if lead <= 0.001 then return pos end
		local velPart = model:FindFirstChild("HumanoidRootPart") or part
		if not (velPart and velPart:IsA("BasePart")) then return pos end
		local vel = velPart.AssemblyLinearVelocity
		if typeof(vel) ~= "Vector3" then return pos end
		-- Reject non-finite or absurd velocities, ignore tiny idle jitter
		if vel.X ~= vel.X or vel.Y ~= vel.Y or vel.Z ~= vel.Z then return pos end
		local mag = vel.Magnitude
		if mag < 1.5 or mag > 120 then return pos end
		-- Full horizontal lead, damped vertical lead so jumping targets don't overshoot
		return pos + Vector3.new(vel.X * lead, vel.Y * lead * 0.35, vel.Z * lead)
	end
	GunAim.predictPos = predictGunAimPos
	local function resolveGunAimPart(model)
		if S.gunAim.aimPart == "Head" then
			local h = model:FindFirstChild("Head")
			if h and h:IsA("BasePart") then return h end
		end
		local t = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso") or model:FindFirstChild("HumanoidRootPart")
		return (t and t:IsA("BasePart")) and t or nil
	end

	local function pickGunAimTarget(myChar, myHrp, cam)
		local mode = tostring(S.gunAim.targetMode or "All")
		local fovPx = math.clamp(tonumber(S.gunAim.fov) or 220, 40, 600)
		local maxDist = math.clamp(tonumber(S.gunAim.maxRange) or 90, 20, 200)
		local cursor = getGunAimCursor(cam)

		local candidates = {}
		local seen = {}
		local function addCand(m)
			if typeof(m) == "Instance" and m:IsA("Model") and m ~= myChar and not seen[m] then
				seen[m] = true
				candidates[#candidates + 1] = m
			end
		end
		local world = Workspace:FindFirstChild("World")
		local entities = world and world:FindFirstChild("Entities")
		if entities then
			for _, m in ipairs(entities:GetChildren()) do addCand(m) end
		end
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LocalPlayer and p.Character then addCand(p.Character) end
		end
		for _, b in ipairs(CollectionService:GetTagged("Boss")) do
			addCand(b:IsA("Model") and b or (b.Parent and b.Parent:IsA("Model") and b.Parent or nil))
		end

		local bestModel, bestPos, bestDist3D, bestScore = nil, nil, 0, math.huge
		local myPos = myHrp.Position
		local myUid = LocalPlayer.UserId
		for _, m in ipairs(candidates) do
			local hum = m:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0
				and not isFriendlyAimModel(m)
				and not m:GetAttribute("Died")
				and m:GetAttribute("Limp") ~= true
				and m:GetAttribute("SpawnProtected") ~= true
				and m:GetAttribute("SummonOf") ~= myUid
				and m:GetAttribute("OwnerId") ~= myUid
				and m:GetAttribute("OwnerUserId") ~= myUid
			then
				local isPlr = Players:GetPlayerFromCharacter(m) ~= nil
				local isFolk = m:GetAttribute("KaisenFolk") == true
				local okMode = (mode == "All")
					or (mode == "Players" and isPlr)
					or (mode == "NPCs / Bosses" and not isPlr and not isFolk)
				if okMode then
					local part = resolveGunAimPart(m)
					if part then
						local dist3D = (part.Position - myPos).Magnitude
						if dist3D <= maxDist then
							local vp, onScreen = cam:WorldToViewportPoint(part.Position)
							if onScreen and vp.Z > 0 then
								local pxDist = (Vector2.new(vp.X, vp.Y) - cursor).Magnitude
								if pxDist <= fovPx and pxDist < bestScore then
									bestScore = pxDist
									bestModel = m
									bestPos = predictGunAimPos(m, part)
									bestDist3D = dist3D
								end
							end
						end
					end
				end
			end
		end
		return bestModel, bestPos, bestDist3D
	end

	local function computeSmoothAlpha(dt)
		local smooth = math.clamp(tonumber(S.gunAim.smoothness) or 6, 1, 20)
		if smooth <= 1 then return 1 end
		local stepDt = math.clamp(tonumber(dt) or 0.016, 0.001, 0.05)
		return math.clamp(1 - math.exp(-stepDt * (28 / smooth)), 0.03, 1)
	end

	local gunAimReentry = false
	local function pushGunAim(myChar, myHrp, cam, aimPos, dt, skipPacket, skipCamera)
		if not skipPacket then
			gunAimReentry = true
			GameAdapter.fireAim(aimPos)
			gunAimReentry = false
		end
		local flat = Vector3.new(aimPos.X - myHrp.Position.X, 0, aimPos.Z - myHrp.Position.Z)
		if flat.Magnitude > 0.5 and myChar:GetAttribute("HeldAt") == nil then
			myHrp.CFrame = CFrame.lookAt(myHrp.Position, myHrp.Position + flat)
		end
		if (not skipCamera) and S.gunAim.cameraAssist and cam and cam.CameraType == Enum.CameraType.Custom then
			local targetCF = CFrame.lookAt(cam.CFrame.Position, aimPos)
			cam.CFrame = cam.CFrame:Lerp(targetCF, computeSmoothAlpha(dt))
		end
	end

	-- Synchronous EntityPacket.Input.Fire wrapper: intercepts ClientInput.aimGun("Aim", true, mousePos)
	-- IN-PLACE before ClientInput writes "M1"/"Critical" to the same Networker frame buffer.
	local function installGunAimHook()
		GameAdapter.init()
		local ep = GameAdapter.EntityPacket
		local inputObj = ep and ep.Input
		if type(inputObj) ~= "table" then return end
		if table.isfrozen and table.isfrozen(inputObj) then return end
		local mt = getmetatable(inputObj)
		local origFire = rawget(inputObj, "Fire") or (mt and type(mt.__index) == "table" and rawget(mt.__index, "Fire"))
		if type(origFire) ~= "function" then return end
		local hadRawFire = rawget(inputObj, "Fire") ~= nil
		local prevRawFire = rawget(inputObj, "Fire")

		rawset(inputObj, "Fire", function(self, actionName, isDown, arg, ...)
			local hoverGunOwns = (S.farm.bossStyle == "Hover Gun")
				and ClientCtx.Automation
				and ClientCtx.Automation.activeTask == "Boss Farm"
			if (not gunAimReentry) and (not hoverGunOwns) and isAliveEpoch() and S.gunAim and S.gunAim.enabled and isDown == true
				and (actionName == "Aim" or actionName == "M1" or actionName == "Critical")
			then
				local ch, hrp = GameAdapter.getLocalCharacter()
				if ch and hrp and ch:GetAttribute("HasWeapon") == true and GameAdapter.isRangedWeapon(ch) then
					local cam = Workspace.CurrentCamera
					if cam then
						local target, aimPos = pickGunAimTarget(ch, hrp, cam)
						gunAimLockedTarget = target
						if aimPos then
							if actionName == "Aim" then
								pushGunAim(ch, hrp, cam, aimPos, 0.016, true, true)
								return origFire(self, actionName, isDown, aimPos, ...)
							else
								-- Ensure Aim precedes M1/Critical in the exact same Networker buffer
								pushGunAim(ch, hrp, cam, aimPos, 0.016, true, true)
								origFire(self, "Aim", true, aimPos)
								return origFire(self, actionName, isDown, arg, ...)
							end
						end
					end
				end
			end
			return origFire(self, actionName, isDown, arg, ...)
		end)

		regCleanup(function()
			if type(inputObj) == "table" and not (table.isfrozen and table.isfrozen(inputObj)) then
				rawset(inputObj, "Fire", hadRawFire and prevRawFire or nil)
			end
		end)
	end
	pcall(installGunAimHook)

	regConn(RunService.RenderStepped:Connect(function(dt)
		if not isAliveEpoch() or not S.gunAim or not S.gunAim.enabled then
			gunAimLockedTarget = nil
			gunFovGui.Enabled = false
			return
		end
		local cam = Workspace.CurrentCamera
		local ch, hrp = GameAdapter.getLocalCharacter()
		local gunReady = (ch ~= nil and hrp ~= nil and ch:GetAttribute("HasWeapon") == true and GameAdapter.isRangedWeapon(ch))

		local target, aimPos, dist3D = nil, nil, 0
		if gunReady and cam then
			target, aimPos, dist3D = pickGunAimTarget(ch, hrp, cam)
		end
		gunAimLockedTarget = target

		-- Update visual FOV ring
		if S.gunAim.showFov ~= false and cam then
			local fovPx = math.clamp(tonumber(S.gunAim.fov) or 220, 40, 600)
			local cursor = getGunAimCursor(cam)
			gunFovGui.Enabled = true
			gunFovRing.Position = UDim2.fromOffset(cursor.X, cursor.Y)
			gunFovRing.Size = UDim2.fromOffset(fovPx * 2, fovPx * 2)
			if target and aimPos then
				gunFovStroke.Color = Color3.fromRGB(110, 245, 165)
				gunFovStroke.Transparency = 0.12
				local label = tostring(target:GetAttribute("KaisenName") or target:GetAttribute("Boss") or target:GetAttribute("BossName") or target.Name)
				if #label > 24 then label = label:sub(1, 21) .. "..." end
				gunFovLbl.Text = ("LOCK: %s (%dm)"):format(label, math.floor(dist3D + 0.5))
				gunFovLbl.Visible = true
			else
				gunFovStroke.Color = gunReady and Color3.fromRGB(235, 195, 205) or Color3.fromRGB(165, 150, 155)
				gunFovStroke.Transparency = gunReady and 0.42 or 0.72
				gunFovLbl.Visible = false
			end
		else
			gunFovGui.Enabled = false
		end

		if not gunReady or not aimPos or not cam then return end

		if S.gunAim.cameraAssist and cam.CameraType == Enum.CameraType.Custom then
			local targetCF = CFrame.lookAt(cam.CFrame.Position, aimPos)
			cam.CFrame = cam.CFrame:Lerp(targetCF, computeSmoothAlpha(dt))
		end

		local now = os.clock()
		if (now - gunAimLastFireAt) >= 0.05 then
			local holdingFire = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
				or (now - (GameAdapter.lastM1FireAt or 0)) < 0.35
			local beh = GameAdapter.getLocalBehavior()
			local aiming = holdingFire or (beh ~= nil and beh:GetBehavior("Aiming") ~= nil)
			if aiming then
				gunAimLastFireAt = now
				pushGunAim(ch, hrp, cam, aimPos, dt, false, true)
			end
		end
	end))
	-- [/premium]
end)() end
