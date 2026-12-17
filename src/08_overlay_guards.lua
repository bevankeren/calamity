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
	-- 3. CLEAN ON-SCREEN STATUS PILL (OPTIONAL FLOATING COMBAT CARD)
	-- ========================================================================
	local hudGui, hudFrame, hudTitle, hudStats
	local function ensureStatusHud()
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
		hudFrame.Size = UDim2.fromOffset(250, 54)
		hudFrame.Position = UDim2.new(0.5, -125, 0, 52)
		hudFrame.BackgroundColor3 = Color3.fromRGB(14, 15, 20)
		hudFrame.BackgroundTransparency = 0.16
		hudFrame.BorderSizePixel = 0
		hudFrame.Active = true
		hudFrame.Parent = hudGui

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = hudFrame

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(120, 105, 235)
		stroke.Thickness = 1.2
		stroke.Transparency = 0.28
		stroke.Parent = hudFrame

		hudTitle = Instance.new("TextLabel")
		hudTitle.BackgroundTransparency = 1
		hudTitle.Position = UDim2.fromOffset(12, 7)
		hudTitle.Size = UDim2.new(1, -24, 0, 18)
		hudTitle.Font = Enum.Font.GothamBold
		hudTitle.TextSize = 12
		hudTitle.TextColor3 = Color3.fromRGB(235, 240, 255)
		hudTitle.TextXAlignment = Enum.TextXAlignment.Left
		hudTitle.Text = "Auto Parry · Ready"
		hudTitle.Parent = hudFrame

		hudStats = Instance.new("TextLabel")
		hudStats.BackgroundTransparency = 1
		hudStats.Position = UDim2.fromOffset(12, 27)
		hudStats.Size = UDim2.new(1, -24, 0, 18)
		hudStats.Font = Enum.Font.GothamMedium
		hudStats.TextSize = 11
		hudStats.TextColor3 = Color3.fromRGB(170, 180, 205)
		hudStats.TextXAlignment = Enum.TextXAlignment.Left
		hudStats.Text = "Parries: 0 · Dodges: 0 · Clashes: 0"
		hudStats.Parent = hudFrame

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
		boss   = Color3.fromRGB(255, 95, 95),
		curse  = Color3.fromRGB(205, 125, 255),
		clue   = Color3.fromRGB(120, 225, 255),
		search = Color3.fromRGB(120, 225, 255),
		trail  = Color3.fromRGB(150, 240, 185),
		item   = Color3.fromRGB(255, 220, 105),
		talk   = Color3.fromRGB(255, 215, 125),
		offer  = Color3.fromRGB(175, 220, 255),
		onward = Color3.fromRGB(255, 210, 110),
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

	-- Quest Arrow UI & 3D World Beacon Adornments
	local questGui, arrowRoot, arrowChevronL, arrowChevronR, arrowCard, arrowTitle, arrowSub
	local questPinCards = {}
	local questWorldFolder = nil
	local beaconAdorn = nil
	local trailAdorns = {}

	local function ensureQuestOverlay()
		if questGui and questGui.Parent then return end
		local parent = ClientCtx.getOverlayParent()

		questGui = Instance.new("ScreenGui")
		questGui.Name = "CalamityQuestOverlay"
		questGui.ResetOnSpawn = false
		questGui.IgnoreGuiInset = true
		questGui.DisplayOrder = 145
		questGui:SetAttribute("FluffyOwner", "Calamity")
		questGui.Parent = parent

		-- Rotating directional chevron container
		arrowRoot = Instance.new("Frame")
		arrowRoot.Name = "CompassArrow"
		arrowRoot.Size = UDim2.fromOffset(36, 36)
		arrowRoot.AnchorPoint = Vector2.new(0.5, 0.5)
		arrowRoot.BackgroundTransparency = 1
		arrowRoot.Visible = false
		arrowRoot.ZIndex = 10
		arrowRoot.Parent = questGui

		-- Crisp geometric chevron (two angled blades forming a sharp pointer pointing UP at Rotation = 0)
		arrowChevronL = Instance.new("Frame")
		arrowChevronL.Size = UDim2.fromOffset(5, 18)
		arrowChevronL.AnchorPoint = Vector2.new(0.5, 0.5)
		arrowChevronL.Position = UDim2.fromOffset(13, 16)
		arrowChevronL.Rotation = 34
		arrowChevronL.BackgroundColor3 = Color3.fromRGB(255, 215, 105)
		arrowChevronL.BorderSizePixel = 0
		arrowChevronL.ZIndex = 11
		arrowChevronL.Parent = arrowRoot
		Instance.new("UICorner", arrowChevronL).CornerRadius = UDim.new(1, 0)
		local stL = Instance.new("UIStroke", arrowChevronL)
		stL.Color = Color3.fromRGB(10, 12, 16)
		stL.Thickness = 1.6

		arrowChevronR = Instance.new("Frame")
		arrowChevronR.Size = UDim2.fromOffset(5, 18)
		arrowChevronR.AnchorPoint = Vector2.new(0.5, 0.5)
		arrowChevronR.Position = UDim2.fromOffset(23, 16)
		arrowChevronR.Rotation = -34
		arrowChevronR.BackgroundColor3 = Color3.fromRGB(255, 215, 105)
		arrowChevronR.BorderSizePixel = 0
		arrowChevronR.ZIndex = 11
		arrowChevronR.Parent = arrowRoot
		Instance.new("UICorner", arrowChevronR).CornerRadius = UDim.new(1, 0)
		local stR = Instance.new("UIStroke", arrowChevronR)
		stR.Color = Color3.fromRGB(10, 12, 16)
		stR.Thickness = 1.6

		-- Floating label pill beside directional arrow
		arrowCard = Instance.new("Frame")
		arrowCard.Name = "QuestBadge"
		arrowCard.Size = UDim2.fromOffset(220, 40)
		arrowCard.AnchorPoint = Vector2.new(0.5, 0.5)
		arrowCard.BackgroundColor3 = Color3.fromRGB(14, 16, 22)
		arrowCard.BackgroundTransparency = 0.18
		arrowCard.BorderSizePixel = 0
		arrowCard.Visible = false
		arrowCard.ZIndex = 10
		arrowCard.Parent = questGui
		Instance.new("UICorner", arrowCard).CornerRadius = UDim.new(0, 7)
		local cardSt = Instance.new("UIStroke", arrowCard)
		cardSt.Name = "AccentStroke"
		cardSt.Color = Color3.fromRGB(255, 215, 105)
		cardSt.Thickness = 1.2
		cardSt.Transparency = 0.25

		arrowTitle = Instance.new("TextLabel")
		arrowTitle.BackgroundTransparency = 1
		arrowTitle.Position = UDim2.fromOffset(9, 4)
		arrowTitle.Size = UDim2.new(1, -18, 0, 16)
		arrowTitle.Font = Enum.Font.GothamBold
		arrowTitle.TextSize = 12
		arrowTitle.TextColor3 = Color3.fromRGB(255, 238, 185)
		arrowTitle.TextXAlignment = Enum.TextXAlignment.Left
		arrowTitle.TextTruncate = Enum.TextTruncate.AtEnd
		arrowTitle.ZIndex = 11
		arrowTitle.Parent = arrowCard

		arrowSub = Instance.new("TextLabel")
		arrowSub.BackgroundTransparency = 1
		arrowSub.Position = UDim2.fromOffset(9, 20)
		arrowSub.Size = UDim2.new(1, -18, 0, 15)
		arrowSub.Font = Enum.Font.GothamMedium
		arrowSub.TextSize = 11
		arrowSub.TextColor3 = Color3.fromRGB(185, 198, 220)
		arrowSub.TextXAlignment = Enum.TextXAlignment.Left
		arrowSub.TextTruncate = Enum.TextTruncate.AtEnd
		arrowSub.ZIndex = 11
		arrowSub.Parent = arrowCard

		questWorldFolder = Instance.new("Folder")
		questWorldFolder.Name = "CalamityQuestWorld"
		questWorldFolder:SetAttribute("FluffyOwner", "Calamity")
		questWorldFolder.Parent = parent
	end

	local function getQuestPinCard(idx)
		local slot = questPinCards[idx]
		if slot and slot.root and slot.root.Parent then return slot end

		local root = Instance.new("Frame")
		root.Name = "WorldPin" .. idx
		root.Size = UDim2.fromOffset(180, 44)
		root.AnchorPoint = Vector2.new(0.5, 1)
		root.BackgroundTransparency = 1
		root.Visible = false
		root.ZIndex = 8
		root.Parent = questGui

		local diamond = Instance.new("Frame")
		diamond.Size = UDim2.fromOffset(12, 12)
		diamond.AnchorPoint = Vector2.new(0.5, 0.5)
		diamond.Position = UDim2.new(0.5, 0, 1, -6)
		diamond.Rotation = 45
		diamond.BackgroundColor3 = Color3.fromRGB(255, 215, 105)
		diamond.BorderSizePixel = 0
		diamond.ZIndex = 9
		diamond.Parent = root
		local dSt = Instance.new("UIStroke", diamond)
		dSt.Color = Color3.fromRGB(10, 12, 16)
		dSt.Thickness = 1.8

		local title = Instance.new("TextLabel")
		title.BackgroundTransparency = 1
		title.Position = UDim2.fromOffset(0, 0)
		title.Size = UDim2.new(1, 0, 0, 16)
		title.Font = Enum.Font.GothamBold
		title.TextSize = 12
		title.TextStrokeTransparency = 0.2
		title.TextColor3 = Color3.fromRGB(255, 240, 195)
		title.ZIndex = 9
		title.Parent = root

		local sub = Instance.new("TextLabel")
		sub.BackgroundTransparency = 1
		sub.Position = UDim2.fromOffset(0, 15)
		sub.Size = UDim2.new(1, 0, 0, 14)
		sub.Font = Enum.Font.GothamMedium
		sub.TextSize = 11
		sub.TextStrokeTransparency = 0.25
		sub.TextColor3 = Color3.fromRGB(200, 215, 238)
		sub.ZIndex = 9
		sub.Parent = root

		slot = { root = root, diamond = diamond, title = title, sub = sub }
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
		for _, a in ipairs(trailAdorns) do
			if a then a.Visible = false end
		end
	end

	-- ========================================================================
	-- 5. UPGRADED 2D VIEWPORT + CHAMS ESP (PLAYERS, BOSSES, CURSES, LOOT, SHRINES)
	-- ========================================================================
	local espGui = nil
	local espSlots = {}     -- pooled 2D viewport HUD slots
	local chamsPool = {}    -- pooled Highlight instances in CoreGui
	local trackedTargets = {} -- refreshed at 4 Hz

	local ESP_COLORS = {
		player   = Color3.fromRGB(120, 215, 255),
		boss     = Color3.fromRGB(255, 105, 95),
		sorcerer = Color3.fromRGB(255, 195, 110),
		curse    = Color3.fromRGB(200, 125, 255),
		loot     = Color3.fromRGB(95, 245, 165),
		drop     = Color3.fromRGB(255, 222, 95),
		shrine   = Color3.fromRGB(130, 235, 225),
	}

	local function ensureEspOverlay()
		if espGui and espGui.Parent then return end
		espGui = Instance.new("ScreenGui")
		espGui.Name = "CalamityEspOverlay"
		espGui.ResetOnSpawn = false
		espGui.IgnoreGuiInset = true
		espGui.DisplayOrder = 140
		espGui:SetAttribute("FluffyOwner", "Calamity")
		espGui.Parent = ClientCtx.getOverlayParent()
	end

	local function getEspSlot(idx)
		local slot = espSlots[idx]
		if slot and slot.holder and slot.holder.Parent then return slot end

		local holder = Instance.new("Frame")
		holder.Name = "EspSlot" .. idx
		holder.BackgroundTransparency = 1
		holder.Visible = false
		holder.ZIndex = 4
		holder.Parent = espGui

		local box = Instance.new("Frame")
		box.Name = "Box"
		box.Size = UDim2.fromScale(1, 1)
		box.BackgroundTransparency = 1
		box.BorderSizePixel = 0
		box.ZIndex = 5
		box.Parent = holder

		local boxOuter = Instance.new("UIStroke", box)
		boxOuter.Color = Color3.fromRGB(12, 14, 18)
		boxOuter.Thickness = 2.2
		boxOuter.Transparency = 0.25

		local boxInner = Instance.new("Frame")
		boxInner.Size = UDim2.new(1, -2, 1, -2)
		boxInner.Position = UDim2.fromOffset(1, 1)
		boxInner.BackgroundTransparency = 1
		boxInner.ZIndex = 6
		boxInner.Parent = box
		local boxStroke = Instance.new("UIStroke", boxInner)
		boxStroke.Thickness = 1.1

		-- Vertical HP Bar (left of box)
		local hpBg = Instance.new("Frame")
		hpBg.Size = UDim2.new(0, 4, 1, 0)
		hpBg.Position = UDim2.fromOffset(-7, 0)
		hpBg.BackgroundColor3 = Color3.fromRGB(15, 17, 22)
		hpBg.BorderSizePixel = 0
		hpBg.ZIndex = 5
		hpBg.Parent = holder

		local hpFill = Instance.new("Frame")
		hpFill.AnchorPoint = Vector2.new(0, 1)
		hpFill.Position = UDim2.fromScale(0, 1)
		hpFill.Size = UDim2.fromScale(1, 1)
		hpFill.BackgroundColor3 = Color3.fromRGB(95, 240, 145)
		hpFill.BorderSizePixel = 0
		hpFill.ZIndex = 6
		hpFill.Parent = hpBg

		-- Horizontal Posture Bar (below box)
		local posBg = Instance.new("Frame")
		posBg.Size = UDim2.new(1, 0, 0, 3)
		posBg.Position = UDim2.new(0, 0, 1, 3)
		posBg.BackgroundColor3 = Color3.fromRGB(15, 17, 22)
		posBg.BorderSizePixel = 0
		posBg.ZIndex = 5
		posBg.Parent = holder

		local posFill = Instance.new("Frame")
		posFill.Size = UDim2.fromScale(0, 1)
		posFill.BackgroundColor3 = Color3.fromRGB(120, 210, 255)
		posFill.BorderSizePixel = 0
		posFill.ZIndex = 6
		posFill.Parent = posBg

		-- Top Name + Alert Label
		local topLbl = Instance.new("TextLabel")
		topLbl.BackgroundTransparency = 1
		topLbl.AnchorPoint = Vector2.new(0.5, 1)
		topLbl.Position = UDim2.new(0.5, 0, 0, -3)
		topLbl.Size = UDim2.fromOffset(240, 16)
		topLbl.Font = Enum.Font.GothamBold
		topLbl.TextSize = 12
		topLbl.TextStrokeTransparency = 0.2
		topLbl.TextColor3 = Color3.fromRGB(240, 244, 255)
		topLbl.ZIndex = 7
		topLbl.Parent = holder

		-- Bottom Weapon / Detail Label
		local botLbl = Instance.new("TextLabel")
		botLbl.BackgroundTransparency = 1
		botLbl.AnchorPoint = Vector2.new(0.5, 0)
		botLbl.Position = UDim2.new(0.5, 0, 1, 7)
		botLbl.Size = UDim2.fromOffset(220, 14)
		botLbl.Font = Enum.Font.GothamMedium
		botLbl.TextSize = 11
		botLbl.TextStrokeTransparency = 0.25
		botLbl.TextColor3 = Color3.fromRGB(190, 205, 228)
		botLbl.ZIndex = 7
		botLbl.Parent = holder

		slot = {
			holder    = holder,
			box       = box,
			boxStroke = boxStroke,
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
		local hl = chamsPool[idx]
		if hl and hl.Parent then return hl end
		hl = Instance.new("Highlight")
		hl.Name = "EspCham" .. idx
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.FillTransparency = 0.74
		hl.OutlineTransparency = 0.20
		hl.Enabled = false
		hl.Parent = espGui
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
		hideAllQuestVisuals()
		hideAllEspVisuals()
		for _, g in ipairs({ hudGui, questGui, questWorldFolder, espGui }) do
			if g then pcall(function() g:Destroy() end) end
		end
		hudGui, questGui, questWorldFolder, espGui = nil, nil, nil, nil
	end)

	local function myMissionRunId()
		local mw = LocalPlayer:GetAttribute("MissionWith")
		return (type(mw) == "number") and mw or LocalPlayer.UserId
	end

	local function scanEspWorld(myChar, myPos)
		table.clear(trackedTargets)
		local maxDist = tonumber(S.esp.maxDistance) or 650

		-- 1. Living Entities (Players, Bosses, Sorcerers, Curse Spirits)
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
							local isCurse = (not plr) and (
								model:GetAttribute("CursePersona") ~= nil
								or model:GetAttribute("Curse") == true
								or model.Name:find("Curse", 1, true) ~= nil
							)
							local isBoss = (not plr) and (
								model:GetAttribute("Boss") ~= nil
								or model:GetAttribute("BossId") ~= nil
								or model:GetAttribute("Mammoth") ~= nil
								or ((tonumber(model:GetAttribute("KaisenGrade")) or 99) <= 1)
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
									or tostring(model:GetAttribute("KaisenName") or model:GetAttribute("CursePersona") or model.Name)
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
					end
				end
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
		local now = os.clock()
		if (now - lastScanAt) < 0.22 then return end
		lastScanAt = now

		-- Status Pill
		if S.parry.threatHud then
			ensureStatusHud()
			hudGui.Enabled = true
			local st = ParryEngine.Telemetry.stats
			local clashes = Minigames.stats.clashSolved + Minigames.stats.veilSolved + Minigames.stats.momentumSolved
			if ClientCtx.StaffPaused then
				hudTitle.Text = "Auto Parry · Paused (Staff)"
				hudTitle.TextColor3 = Color3.fromRGB(255, 115, 100)
			elseif S.parry.enabled then
				hudTitle.Text = ("Auto Parry · Active (%d%%)"):format(tonumber(S.parry.parryChance) or 100)
				hudTitle.TextColor3 = Color3.fromRGB(135, 245, 175)
			else
				hudTitle.Text = "Auto Parry · Off"
				hudTitle.TextColor3 = Color3.fromRGB(185, 195, 215)
			end
			hudStats.Text = ("Parries: %d · Dodges: %d · Clashes: %d"):format(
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
		local now = os.clock()

		-- A. Render Quest Arrow, World Waypoint Pins & 3D Trail Path
		if S.quest.enabled and #activeQuestPins > 0 then
			ensureQuestOverlay()
			questGui.Enabled = true
			local terrain = Workspace:FindFirstChildOfClass("Terrain") or Workspace

			local primary = activeQuestPins[1]
			local pPos = primary.pos
			local dist = math.floor((pPos - myPos).Magnitude + 0.5)
			local dy = pPos.Y - myPos.Y
			local elevTag = (dy > 18 and " ▲ Above") or (dy < -18 and " ▼ Below") or ""

			local vp, onScreen = cam:WorldToViewportPoint(pPos + Vector3.new(0, 2.5, 0))
			local screenPt = Vector2.new(vp.X, vp.Y)
			local delta2D = screenPt - center
			local ringRadius = math.clamp(math.min(vpSize.X, vpSize.Y) * 0.22, 115, 175)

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
				arrowRoot.Visible = true

				local cardPos = arrowPos + Vector2.new(0, (dir2D.Y > 0.35) and -38 or 38)
				cardPos = Vector2.new(
					math.clamp(cardPos.X, 125, vpSize.X - 125),
					math.clamp(cardPos.Y, 36, vpSize.Y - 36)
				)
				arrowCard.Position = UDim2.fromOffset(cardPos.X, cardPos.Y)
				local st = arrowCard:FindFirstChild("AccentStroke")
				if st then st.Color = primary.color end
				arrowTitle.Text = ("%s · %dm%s"):format(primary.title, dist, elevTag)
				arrowSub.Text = primary.sub
				arrowCard.Visible = true
			else
				arrowRoot.Visible = false
				arrowCard.Visible = false
			end

			-- Render on-screen world diamond pins (primary + secondary quests)
			local pinUsed = 0
			for i = 1, math.min(#activeQuestPins, 6) do
				local qPin = activeQuestPins[i]
				local qVp = cam:WorldToViewportPoint(qPin.pos + Vector3.new(0, 2.8, 0))
				if qVp.Z > 0 and qVp.X >= -40 and qVp.X <= vpSize.X + 40 and qVp.Y >= -40 and qVp.Y <= vpSize.Y + 40 then
					pinUsed = pinUsed + 1
					local card = getQuestPinCard(pinUsed)
					local qDist = math.floor((qPin.pos - myPos).Magnitude + 0.5)
					card.root.Position = UDim2.fromOffset(qVp.X, qVp.Y)
					card.diamond.BackgroundColor3 = qPin.color
					card.title.Text = ("%s [%dm]"):format(qPin.title, qDist)
					card.title.TextColor3 = qPin.color
					card.sub.Text = qPin.sub
					card.root.Visible = true
				end
			end
			for j = pinUsed + 1, #questPinCards do
				if questPinCards[j] and questPinCards[j].root then
					questPinCards[j].root.Visible = false
				end
			end

			-- 3D Destination Beacon Pillar
			if S.quest.showBeacon then
				if not beaconAdorn or not beaconAdorn.Parent then
					beaconAdorn = Instance.new("CylinderHandleAdornment")
					beaconAdorn.Name = "QuestBeacon"
					beaconAdorn.Adornee = terrain
					beaconAdorn.AlwaysOnTop = true
					beaconAdorn.Height = 28
					beaconAdorn.Radius = 0.65
					beaconAdorn.Transparency = 0.45
					beaconAdorn.ZIndex = 3
					beaconAdorn.Parent = questWorldFolder
				end
				beaconAdorn.Color3 = primary.color
				beaconAdorn.CFrame = CFrame.new(pPos + Vector3.new(0, 14, 0)) * CFrame.Angles(math.rad(90), 0, 0)
				beaconAdorn.Visible = (dist >= 12)
			elseif beaconAdorn then
				beaconAdorn.Visible = false
			end

			-- 3D glowing trail path orbs for residue quests
			local trailUsed = 0
			if S.quest.showTrail and #activeTrailNodes > 0 then
				for i, pt in ipairs(activeTrailNodes) do
					trailUsed = trailUsed + 1
					local orb = trailAdorns[trailUsed]
					if not orb or not orb.Parent then
						orb = Instance.new("SphereHandleAdornment")
						orb.Name = "TrailStep" .. trailUsed
						orb.Adornee = terrain
						orb.AlwaysOnTop = true
						orb.ZIndex = 4
						orb.Parent = questWorldFolder
						trailAdorns[trailUsed] = orb
					end
					local isGoal = (i == #activeTrailNodes)
					orb.Radius = isGoal and 1.35 or 0.72
					orb.Color3 = isGoal and Color3.fromRGB(255, 215, 95) or Color3.fromRGB(130, 245, 185)
					orb.Transparency = isGoal and 0.20 or 0.35
					orb.CFrame = CFrame.new(pt + Vector3.new(0, 1.4, 0))
					orb.Visible = true
				end
			end
			for j = trailUsed + 1, #trailAdorns do
				if trailAdorns[j] then trailAdorns[j].Visible = false end
			end
		else
			hideAllQuestVisuals()
		end

		-- B. Render 2D Viewport + Chams ESP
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
					if hrp and hrp.Parent and hum and hum.Health > 0 then
						local wPos = hrp.Position
						local dist = math.floor((wPos - myPos).Magnitude + 0.5)

						-- Optional Highlight Chams (nearest 16 characters)
						if S.esp.showChams and chamUsed < 16 and t.model and t.model.Parent then
							chamUsed = chamUsed + 1
							local hl = getChamSlot(chamUsed)
							hl.Adornee = t.model
							hl.FillColor = t.color
							hl.OutlineColor = t.color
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
							local w = math.clamp(h * 0.60, 10, vpSize.X * 0.45)
							local x = (topVp.X + botVp.X) * 0.5 - w * 0.5
							local y = topVp.Y

							slot.holder.Position = UDim2.fromOffset(x, y)
							slot.holder.Size = UDim2.fromOffset(w, h)

							local showBoxNow = S.esp.showBoxes and (dist <= 340) and (h >= 18)
							slot.box.Visible = showBoxNow
							if showBoxNow then
								slot.boxStroke.Color = t.color
							end

							local inCounter = S.esp.showAlerts and ParryEngine.isInCounterStance(t.model, now)
							local badges = ""
							if inCounter then
								badges = " [COUNTER]"
							elseif S.esp.showAlerts and t.stealth then
								badges = " [STEALTH]"
							elseif t.isBoss then
								badges = " [BOSS]"
							end

							slot.topLbl.Text = ("%s [%dm]%s"):format(t.name, dist, badges)
							slot.topLbl.TextColor3 = inCounter and Color3.fromRGB(255, 85, 85)
								or (t.stealth and S.esp.showAlerts and Color3.fromRGB(255, 220, 105))
								or t.color

							if S.esp.showBars and h >= 20 then
								local hpRatio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
								slot.hpBg.Visible = true
								slot.hpFill.Size = UDim2.fromScale(1, hpRatio)
								slot.hpFill.BackgroundColor3 = Color3.fromHSV(hpRatio * 0.33, 0.82, 0.96)

								local posture = math.clamp((tonumber(t.model:GetAttribute("Posture")) or 0) / 100, 0, 1)
								if posture > 0.02 then
									slot.posBg.Visible = true
									slot.posFill.Size = UDim2.fromScale(posture, 1)
									slot.posFill.BackgroundColor3 = (posture >= 0.80 and Color3.fromRGB(255, 90, 85))
										or (posture >= 0.55 and Color3.fromRGB(255, 195, 95))
										or Color3.fromRGB(115, 210, 255)
								else
									slot.posBg.Visible = false
								end
							else
								slot.hpBg.Visible = false
								slot.posBg.Visible = false
							end

							if S.esp.showWeapon then
								local wpn = formatWeapon(tostring(t.model:GetAttribute("Weapon") or "Fist"))
								slot.botLbl.Text = wpn
								slot.botLbl.Visible = true
							else
								slot.botLbl.Visible = false
							end

							slot.holder.Visible = true
						end
					end
				elseif t.pos then
					-- World Item / Loot / Shrine Point Marker
					local pVp = cam:WorldToViewportPoint(t.pos + Vector3.new(0, 1.6, 0))
					if pVp.Z > 0 and pVp.X >= -40 and pVp.X <= vpSize.X + 40 and pVp.Y >= -40 and pVp.Y <= vpSize.Y + 40 then
						slotUsed = slotUsed + 1
						local slot = getEspSlot(slotUsed)
						local dist = math.floor((t.pos - myPos).Magnitude + 0.5)

						slot.holder.Position = UDim2.fromOffset(pVp.X - 6, pVp.Y - 6)
						slot.holder.Size = UDim2.fromOffset(12, 12)
						slot.box.Visible = true
						slot.boxStroke.Color = t.color
						slot.hpBg.Visible = false
						slot.posBg.Visible = false
						slot.topLbl.Text = ("◆ %s [%dm]"):format(t.name, dist)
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
