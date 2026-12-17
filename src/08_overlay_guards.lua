-- ============================================================================
-- FLUFFY (CALAMITY) — 08 STAFF PROTECTION, QUEST ARROW NAVIGATOR & 2D/CHAMS ESP
-- All visual layers live strictly inside gethui()/CoreGui (zero Workspace/PlayerGui edits).
-- ============================================================================
local Guards = {
	hopping = false,
}
ClientCtx.Guards = Guards

ClientCtx.QuestState = {
	summary = "No active objective",
	count   = 0,
}

do
	local GameAdapter = ClientCtx.GameAdapter
	local ParryEngine = ClientCtx.ParryEngine
	local Minigames   = ClientCtx.Minigames

	local MissionMarkersMod = nil
	local StoryMod = nil
	pcall(function()
		local vis = ReplicatedStorage:FindFirstChild("Utilities")
			and ReplicatedStorage.Utilities:FindFirstChild("Visuals")
		if vis and vis:FindFirstChild("MissionMarkers") then
			MissionMarkersMod = require(vis.MissionMarkers)
		end
	end)
	pcall(function()
		local titan = ReplicatedStorage:FindFirstChild("Titan")
		if titan and titan:FindFirstChild("Story") then
			StoryMod = require(titan.Story)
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

		cursorRoot = Instance.new("Frame")
		cursorRoot.Name = "Pointer"
		cursorRoot.Size = UDim2.fromOffset(20, 20)
		cursorRoot.BackgroundTransparency = 1
		cursorRoot.Active = false
		pcall(function() cursorRoot.Interactable = false end)
		cursorRoot.Visible = false
		cursorRoot.ZIndex = 100
		cursorRoot.Parent = cursorGui

		local function makeBlade(name, x, y, w, h, rot, col, z)
			local f = Instance.new("Frame")
			f.Name = name
			f.AnchorPoint = Vector2.new(0, 0)
			f.Position = UDim2.fromOffset(x, y)
			f.Size = UDim2.fromOffset(w, h)
			f.Rotation = rot
			f.BackgroundColor3 = col
			f.BorderSizePixel = 0
			f.Active = false
			pcall(function() f.Interactable = false end)
			f.ZIndex = z
			f.Parent = cursorRoot
			local st = Instance.new("UIStroke")
			st.Color = PAL.Ink
			st.Thickness = 1.3
			st.LineJoinMode = Enum.LineJoinMode.Miter
			st.Parent = f
			return f
		end

		-- Sharp asymmetric tactical pointer arrow with exact (0, 0) hotspot tip
		makeBlade("LeftEdge",  1, 1, 2, 15, 0,   PAL.Bone, 102)
		makeBlade("TopDiag",   1, 1, 2, 14, -42, PAL.Bone, 102)
		makeBlade("InnerFill", 3, 4, 4, 8,  -21, PAL.Bone, 101)
		makeBlade("Stem",      5, 9, 2, 7,  -24, PAL.Gold, 102)

		local tip = Instance.new("Frame")
		tip.Name = "Hotspot"
		tip.Size = UDim2.fromOffset(2, 2)
		tip.Position = UDim2.fromOffset(0, 0)
		tip.BackgroundColor3 = PAL.Gold
		tip.BorderSizePixel = 0
		tip.Active = false
		pcall(function() tip.Interactable = false end)
		tip.ZIndex = 104
		tip.Parent = cursorRoot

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
				ClientCtx.notify("Staff Protection", "Server is clear — features resumed.", 3.5)
			end
			return
		end

		local action = S.guard.staffAction or "Pause"
		local joinedList = table.concat(names, ", ")
		if action == "Pause" then
			if not ClientCtx.StaffPaused then
				ClientCtx.StaffPaused = true
				GameAdapter.releaseBlock("staff_pause")
				ClientCtx.notify("Staff Protection", "Moderator in server (" .. joinedList .. ") — features paused.", 6)
			end
		elseif action == "Hop" then
			ClientCtx.StaffPaused = true
			GameAdapter.releaseBlock("staff_hop")
			ClientCtx.notify("Staff Protection", "Moderator detected (" .. joinedList .. ") — switching servers!", 6)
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

	local activeQuestPins = {}   -- array of { pos, title, sub, kind, color, isPrimary }
	local activeTrailNodes = {}  -- array of Vector3 for 3D residue path

	local function resolveQuestTargets(myPos)
		table.clear(activeQuestPins)
		table.clear(activeTrailNodes)

		local mode = S.quest.mode or "Active Quest & Mission"

		-- 1. Active Mission / Dungeon Pins (MissionMarkers.State())
		if mode ~= "Nearby Quest Givers" and MissionMarkersMod and type(MissionMarkersMod.State) == "function" then
			local okSt, st = pcall(MissionMarkersMod.State)
			if okSt and type(st) == "table" and st.on == true and type(st.pins) == "table" then
				local missionCandidates = {}
				for _, pin in ipairs(st.pins) do
					if type(pin) == "table" then
						local pPos = (typeof(pin.Model) == "Instance" and getModelPos(pin.Model))
							or (typeof(pin.At) == "Vector3" and pin.At)
							or nil
						if pPos then
							local kind = tostring(pin.Kind or "onward")
							missionCandidates[#missionCandidates + 1] = {
								pos   = pPos,
								title = tostring(pin.Name or (st.job and st.job.Title) or "Mission Target"),
								sub   = tostring(pin.Sub or kind:gsub("^%l", string.upper)),
								kind  = kind,
								rank  = MISSION_KIND_RANK[kind] or 8,
								dist  = (pPos - myPos).Magnitude,
								color = KIND_COLORS[kind] or KIND_COLORS.onward,
							}
						end
					end
				end
				table.sort(missionCandidates, function(a, b)
					if a.rank ~= b.rank then return a.rank < b.rank end
					return a.dist < b.dist
				end)
				for i = 1, math.min(#missionCandidates, 4) do
					local c = missionCandidates[i]
					c.isPrimary = (i == 1)
					activeQuestPins[#activeQuestPins + 1] = c
				end
				if #activeQuestPins > 0 and mode ~= "All Active Quests" then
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
				if type(q) == "table" then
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
				local resolvedKind = "onward"
				local resolvedSub = stepText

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
						-- If far from trail start (> 55 studs), guide to start; once on trail, lead 2 steps ahead toward final goal!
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

						-- Populate 3D trail path orbs for primary quest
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

				-- B. Direct Pin / NPC (q.p)
				if not resolvedPos and type(q.p) == "table" then
					local npcModel = q.p.m and findStoryPersonModel(tostring(q.p.m)) or nil
					resolvedPos = getModelPos(npcModel) or vecFromArr(q.p.a)
					resolvedKind = tostring(q.p.k or "onward")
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
					resolvedKind = "talk"
				end

				-- E. Kagemura Black Market objective (q.kg)
				if not resolvedPos and q.kg == true then
					local kg = findStoryPersonModel("kagemura")
					resolvedPos = getModelPos(kg)
					resolvedKind = "talk"
					resolvedSub = "Talk to Kagemura (Black Market)"
				end

				if resolvedPos then
					activeQuestPins[#activeQuestPins + 1] = {
						pos       = resolvedPos,
						title     = qTitle,
						sub       = resolvedSub,
						kind      = resolvedKind,
						color     = KIND_COLORS[resolvedKind] or KIND_COLORS.onward,
						isPrimary = (#activeQuestPins == 0),
					}
					if mode ~= "All Active Quests" then
						return
					end
				end
			end
		end

		if #activeQuestPins > 0 and mode ~= "All Active Quests" then
			return
		end

		-- 5. Fallback / Guide Objectives (GuideNext & MissionMarkers.Extra: Vouch, Gojo, Shrine, SensePlace)
		if mode ~= "Tracked Quest Only" then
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
		loot     = PAL.Sage,
		drop     = PAL.Gold,
		shrine   = PAL.Slate,
	}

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

		-- Bottom Weapon / Sub-Readout Label (Sarpanch SemiBold)
		local botLbl = Instance.new("TextLabel")
		botLbl.BackgroundTransparency = 1
		botLbl.AnchorPoint = Vector2.new(0.5, 0)
		botLbl.Position = UDim2.new(0.5, 0, 1, 6)
		botLbl.Size = UDim2.fromOffset(220, 13)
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
			local isBoss = (not plr) and (
				CollectionService:HasTag(model, "Boss")
				or model:GetAttribute("Boss") ~= nil
				or model:GetAttribute("BossId") ~= nil
				or model:GetAttribute("ChallengeBoss") ~= nil
				or model:GetAttribute("Mammoth") ~= nil
				or ((tonumber(model:GetAttribute("KaisenGrade")) or 99) <= 1)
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

				trackedTargets[#trackedTargets + 1] = {
					isChar   = true,
					model    = model,
					hrp      = hrp,
					hum      = hum,
					curHp    = curHp or 100,
					maxHp    = maxHp or 100,
					name     = dispName,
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

		-- 3. Shrines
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
				ClientCtx.QuestState.summary = ("%s — %s (%dm)"):format(p.title, p.sub, d)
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
								local wpn = formatWeapon(tostring(t.model:GetAttribute("Weapon") or "Fist"))
								slot.botLbl.Text = string.upper(wpn)
								slot.botLbl.Visible = true
							else
								slot.botLbl.Visible = false
							end

							slot.holder.Visible = true
						end
					end
				elseif t.pos then
					-- World Item / Loot / Shrine Sharp Diamond Marker (zero emojis)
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
						slot.botLbl.Visible = false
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
	end))
end
