-- ============================================================================
-- FLUFFY (CALAMITY) — 10 BUYER-GRADE CLEAN UI BUILDER (4 TABS, ZERO BLOAT)
-- ============================================================================
do (function()
	_G.__ClientPreUIId = type(getthreadidentity) == "function" and getthreadidentity() or -1
	if type(setthreadidentity) == "function" then
		pcall(setthreadidentity, 8)
	end
	_G.__ClientUIErr = nil

	local okUI, errUI = xpcall(function()
		local Library      = ClientCtx.Library
		local ThemeManager = ClientCtx.ThemeManager
		local SaveManager  = ClientCtx.SaveManager
		local GameAdapter  = ClientCtx.GameAdapter
		local ParryEngine  = ClientCtx.ParryEngine
		local Minigames    = ClientCtx.Minigames
		local Guards       = ClientCtx.Guards
		local Movement     = ClientCtx.Movement
		local notify       = ClientCtx.notify

		-- Always enforce built-in smart combat engine rules (no clutter toggles needed)
		S.parry.aimPerfectParry   = true
		S.parry.cancelOnFeint     = true
		S.parry.feintOwnSwing     = true
		S.parry.directionalRoll   = true
		S.parry.respectCounters   = true
		S.parry.pingComp          = true
		S.parry.pingWeight        = 0.92
		S.parry.humanizerJitterMs = 10
		S.parry.holdMs            = 195
		S.parry.extraRange        = 4.2
		S.parry.showHitboxes      = S.parry.showHitboxes == true
		S.qte.clashMinMs          = 145
		S.qte.clashMaxMs          = 205
		S.qte.veilMinMs           = 140
		S.qte.veilMaxMs           = 200
		S.qte.momentumOffsetMs    = 68

		local curFps = 60
		if ClientCtx.UIFpsConnection then ClientCtx.UIFpsConnection:Disconnect() end
		ClientCtx.UIFpsConnection = regConn(RunService.RenderStepped:Connect(function(dt)
			if dt > 0.001 then
				curFps = curFps * 0.9 + (1 / dt) * 0.1
			end
		end))

		local isFreeEdition = (ClientCtx.Edition == "Free")
		local editionBadge  = isFreeEdition and ("v" .. S.version .. " Free") or ("v" .. S.version)
		local brandLogo     = type(ClientCtx.resolveBrandLogo) == "function" and ClientCtx.resolveBrandLogo(false) or nil

		local Window = Library:CreateWindow({
			Title                  = "Fluffy",
			Icon                   = brandLogo,
			IconSize               = UDim2.fromOffset(22, 22),
			Version                = isFreeEdition and "Calamity Free" or "Calamity",
			TabLayout              = "Top",
			IconRail               = true,
			ExpandIconRail         = true,
			ModuleAccents          = true,
			AdaptiveColumns        = true,
			ShowProfile            = true,
			Username               = true,
			Badge                  = editionBadge,
			ScriptStatus           = true,
			ScriptHeartbeatTimeout = 12,
			GlobalSearch           = true,
			Footer                 = "",
			FooterLeft             = isFreeEdition and "Fluffy · Calamity Free" or "Fluffy · Calamity",
			FooterRight            = editionBadge,
			Size                   = UDim2.fromOffset(850, 495),
			SideTabsWidth          = 175,
			Center                 = true,
			AutoShow               = true,
			CornerRadius           = 10,
			ToggleButtonIcon       = brandLogo or "shield",
			Resizable              = true,
			NotifySide             = "Right",
			ToggleKeybind          = Enum.KeyCode.RightShift,
			Animations             = {
				ToggleWindow = false,
				TabSwitch    = false,
				Groupbox     = false,
				Dropdown     = true,
				KeyPicker    = false,
				ScriptPulse  = true,
			},
		})
		ClientCtx.Window = Window

		if type(ClientCtx.styleBrandLogoImages) == "function" then
			if brandLogo then
				ClientCtx.styleBrandLogoImages(brandLogo)
			elseif type(ClientCtx.resolveBrandLogo) == "function" then
				task.spawn(function()
					local fetched = ClientCtx.resolveBrandLogo(true)
					if fetched and isAliveEpoch() then ClientCtx.styleBrandLogoImages(fetched) end
				end)
			end
		end

		if Library.ScreenGui then
			pcall(function() Library.ScreenGui:SetAttribute("FluffyOwner", "Calamity") end)
		end
		if Library.OverlayScreenGui then
			pcall(function() Library.OverlayScreenGui:SetAttribute("FluffyOwner", "Calamity") end)
		end
		if type(Window.SetProfile) == "function" then
			pcall(Window.SetProfile, Window, {
				Name = S.ui.hideName and "Hidden" or LocalPlayer.DisplayName,
				Game = isFreeEdition and "Calamity Free" or "Calamity",
			})
		end
		pcall(function() Window:SetScriptStatus("Idle", "Calamity") end)

		if type(Library.OnUnload) == "function" then
			Library:OnUnload(function()
				if not ClientCtx.Unloaded and not ClientCtx.Unloading then
					pcall(ClientCtx.Unload)
				end
			end)
		end

		-- Stream Mode (Hide Username)
		local origNameLabels = {}
		local function applyHideName(on)
			S.ui.hideName = on and true or false
			if Window then
				if type(Window.SetUsername) == "function" then
					pcall(Window.SetUsername, Window, S.ui.hideName and "Hidden" or LocalPlayer.Name)
				end
				if type(Window.SetProfile) == "function" then
					pcall(Window.SetProfile, Window, {
						Name = S.ui.hideName and "Hidden" or LocalPlayer.DisplayName,
						Game = isFreeEdition and "Calamity Free" or "Calamity",
					})
				end
			end
			local gui = Library and Library.ScreenGui
			local pName = type(LocalPlayer.Name) == "string" and LocalPlayer.Name or ""
			local pDisp = type(LocalPlayer.DisplayName) == "string" and LocalPlayer.DisplayName or ""
			if (pName ~= "" or pDisp ~= "") and gui and type(gui.GetDescendants) == "function" then
				local ok, desc = pcall(gui.GetDescendants, gui)
				if ok and type(desc) == "table" then
					for _, obj in ipairs(desc) do
						if obj:IsA("TextLabel") then
							local cur = obj.Text
							if S.ui.hideName then
								if (pName ~= "" and cur:find(pName, 1, true)) or (pDisp ~= "" and cur:find(pDisp, 1, true)) then
									if origNameLabels[obj] == nil then origNameLabels[obj] = cur end
									local masked = cur
									if pDisp ~= "" then masked = masked:gsub(pDisp, "Hidden") end
									if pName ~= "" then masked = masked:gsub(pName, "Hidden") end
									obj.Text = masked
								end
							elseif origNameLabels[obj] ~= nil then
								obj.Text = origNameLabels[obj]
								origNameLabels[obj] = nil
							end
						end
					end
				end
			end
		end

		-- Minimized Top Pill visibility
		local islandBtnRef = nil
		local islandGuardHooked = false
		local function findIslandButton()
			if islandBtnRef and islandBtnRef.Parent then return islandBtnRef end
			local ov = Library and Library.OverlayScreenGui
			if not (ov and type(ov.GetChildren) == "function") then return nil end
			for _, ch in ipairs(ov:GetChildren()) do
				if ch:IsA("TextButton") and ch.ZIndex == 50 and ch:FindFirstChildOfClass("UICorner") then
					for _, d in ipairs(ch:GetChildren()) do
						if d:IsA("TextLabel") then
							local txt = tostring(d.Text or "")
							if txt:find("Fluffy", 1, true) or txt:find("restore", 1, true) then
								islandBtnRef = ch
								return ch
							end
						end
					end
				end
			end
			return nil
		end

		local function applyIslandVisibility(show)
			S.ui.showIsland = (show ~= false)
			local btn = findIslandButton()
			if not btn then return end
			if not islandGuardHooked then
				islandGuardHooked = true
				regConn(btn:GetPropertyChangedSignal("Visible"):Connect(function()
					if not isAliveEpoch() then return end
					if S.ui.showIsland == false and btn.Visible then
						btn.Visible = false
					end
				end))
			end
			if S.ui.showIsland == false then
				btn.Visible = false
			elseif Library and Library.Minimized then
				btn.Visible = true
			end
		end
		ClientCtx.applyIslandVisibility = applyIslandVisibility
		task.defer(function()
			if isAliveEpoch() then applyIslandVisibility(S.ui.showIsland ~= false) end
		end)

		-- Multi-select helper supporting 1-to-many field mappings cleanly
		local function bindGroupedFlags(box, id, text, targetTbl, specs, tooltip)
			local values, defaults = {}, {}
			for _, sp in ipairs(specs) do
				local label, fields = sp[1], sp[2]
				values[#values + 1] = label
				if targetTbl[fields[1]] == true then
					defaults[#defaults + 1] = label
				end
			end
			local ready = false
			local opt = box:AddDropdown(id, {
				Text = text, Values = values, Default = defaults, Multi = true, AllowNull = true, Tooltip = tooltip,
				Callback = function(selected)
					if not ready then return end
					local sel = type(selected) == "table" and selected or {}
					for _, sp in ipairs(specs) do
						local on = (sel[sp[1]] == true)
						for _, f in ipairs(sp[2]) do
							targetTbl[f] = on
						end
					end
				end,
			})
			ready = true
			return opt
		end

		local ui = {}

		-- ====================================================================
		-- 4 CLEAN TOP-LEVEL TABS (COMBAT · MOVEMENT · VISUALS · SETTINGS)
		-- ====================================================================
		local tabCombat   = Window:AddTab({ Name = "Combat",   Icon = "swords",     Description = "Smart Auto Parry, Dodge & Clash Minigames" })
		local tabMovement = Window:AddTab({ Name = "Movement", Icon = "navigation", Description = "Speed-Capped Fly, Noclip & World/NPC Tween" })
		local tabVisuals  = Window:AddTab({ Name = "Visuals",  Icon = "eye",        Description = "Quest Arrow, Tactical ESP & Lighting Boost" })
		local modSettings = Window:AddTab({ Name = "Settings", Icon = "settings",   Description = "Safety, Interface, Themes & Configs" })

		-- ====================================================================
		-- TAB 1: COMBAT (SINGLE-PAGE — LEFT: AUTO PARRY | RIGHT: AUTO MINIGAMES)
		-- ====================================================================
		do
			local gbParry = tabCombat:AddGroupbox({
				Side        = "Left",
				Name        = "Auto Parry",
				IconName    = "shield",
				Description = "Automatic parry, unblockable roll, feint & projectile defense",
			})
			local gbQte = tabCombat:AddGroupbox({
				Side        = "Right",
				Name        = "Auto Minigames",
				IconName    = "zap",
				Description = "Automatic clash, chant & timed combo prompts",
			})

			local tgParry = gbParry:AddToggle("ParryEnabled", {
				Text    = "Auto Parry",
				Default = S.parry.enabled,
				Tooltip = "Automatically defends against melee combos, ranged shots, and skills.",
				Callback = function(v)
					S.parry.enabled = v
					if not v then
						GameAdapter.releaseBlock("toggle_off")
					end
				end,
			})
			ClientCtx.Toggles.ParryEnabled = tgParry
			tgParry:AddKeyPicker("ParryKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Auto Parry" })

			gbParry:AddDropdown("ParryMode", {
				Text    = "Defense Style",
				Default = S.parry.mode,
				Values  = { "Smart (Parry+Dodge)", "Parry Only", "Dodge Only" },
				Tooltip = "Smart parries normal attacks and rolls away from unblockable skills or grabs.",
				Callback = function(v) S.parry.mode = v end,
			})

			gbParry:AddSlider("ParryChance", {
				Text     = "Parry Chance",
				Default  = S.parry.parryChance,
				Min      = 1,
				Max      = 100,
				Rounding = 0,
				Suffix   = "%",
				Tooltip  = "Lower slightly below 100% if you want occasional natural misses.",
				Callback = function(v) S.parry.parryChance = v end,
			})

			gbParry:AddSlider("ParryLeadMs", {
				Text     = "Timing Offset",
				Default  = S.parry.leadMs,
				Min      = -25,
				Max      = 60,
				Rounding = 0,
				Suffix   = "ms",
				Tooltip  = "Fine-tune reaction timing (increase slightly on unstable ping).",
				Callback = function(v) S.parry.leadMs = v end,
			})

			bindGroupedFlags(gbParry, "ParryTargets", "Defend Against", S.parry, {
				{ "Players",              { "parryPlayers" } },
				{ "Sorcerers & Bosses",   { "parryNpcs" } },
				{ "Curses & Summons",     { "parryCurses", "parryShikigami" } },
				{ "Projectiles & Skills", { "parryProjectiles", "parryAoE" } },
			}, "Select which enemy types and attacks trigger automatic defense.")

			gbParry:AddToggle("ParryShowHitboxes", {
				Text    = "Hitbox Visualizer",
				Default = S.parry.showHitboxes,
				Tooltip = "Renders 3D attack lanes, AoE rings, and projectile trajectories in real time.",
				Callback = function(v)
					S.parry.showHitboxes = v
					if not v and ClientCtx.HitboxMath then
						ClientCtx.HitboxMath.clearVisualizer()
					end
				end,
			})

			gbParry:AddToggle("ParryThreatHud", {
				Text    = "On-Screen Status Card",
				Default = S.parry.threatHud,
				Tooltip = "Displays a compact draggable status bar on screen.",
				Callback = function(v) S.parry.threatHud = v end,
			})

			if not ClientCtx.AllowAutoQTE then
				gbQte:AddLabel("Auto Minigames are available in Fluffy Premium.", true)
			end

			gbQte:AddToggle("QteAutoClash", {
				Text    = "Auto Clash",
				Default = S.qte.autoClash,
				Tooltip = "Automatically wins sword, fist, and beam clashes.",
				Callback = function(v)
					if v and not ClientCtx.AllowAutoQTE then
						S.qte.autoClash = false
						notify("Premium Feature", "Auto Clash is available in Fluffy Premium.", 3)
						return
					end
					S.qte.autoClash = v
				end,
			})

			gbQte:AddToggle("QteAutoVeil", {
				Text    = "Auto Barrier Chant",
				Default = S.qte.autoVeilChant,
				Tooltip = "Automatically completes barrier chants.",
				Callback = function(v)
					if v and not ClientCtx.AllowAutoQTE then
						S.qte.autoVeilChant = false
						notify("Premium Feature", "Auto Barrier Chant is available in Fluffy Premium.", 3)
						return
					end
					S.qte.autoVeilChant = v
				end,
			})

			gbQte:AddToggle("QteAutoMomentum", {
				Text    = "Auto Beat Combo",
				Default = S.qte.autoMomentum,
				Tooltip = "Automatically hits timed skill combo prompts.",
				Callback = function(v)
					if v and not ClientCtx.AllowAutoQTE then
						S.qte.autoMomentum = false
						notify("Premium Feature", "Auto Beat Combo is available in Fluffy Premium.", 3)
						return
					end
					S.qte.autoMomentum = v
				end,
			})

			local gbTelemetry = tabCombat:AddGroupbox({
				Side        = "Right",
				Name        = "Combat Telemetry & Logger",
				IconName    = "activity",
				Description = "Live defense metrics & forensic JSON log export",
			})

			ui.lblCombatStats = gbTelemetry:AddLabel("Parry: 0 · Dodge: 0 · Block: 0 · Hit: 0", true)
			ui.lblLastEvent   = gbTelemetry:AddLabel("Last: Idle — Watching threats", true)

			gbTelemetry:AddButton({
				Text    = "Copy Telemetry JSON",
				Tooltip = "Copies your session combat log JSON to clipboard.",
				Func    = function()
					local jsonStr, meta = ParryEngine.exportTelemetryJson(false)
					if jsonStr and meta and meta.copied then
						notify("Telemetry Copied", ("Copied %d combat log entries to clipboard."):format(meta.count or 0), 3)
					elseif jsonStr then
						notify("Clipboard Unavailable", "Executor does not expose setclipboard; use Save Telemetry File.", 3.5)
					else
						notify("Export Failed", "Could not encode telemetry JSON.", 3)
					end
				end,
			})

			gbTelemetry:AddButton({
				Text    = "Save Telemetry File",
				Tooltip = "Saves calamity_ap_telemetry.json into your executor workspace folder.",
				Func    = function()
					local jsonStr, meta = ParryEngine.exportTelemetryJson(true)
					if jsonStr and meta and meta.savedFile then
						notify("Telemetry Saved", ("Saved %d entries to calamity_ap_telemetry.json"):format(meta.count or 0), 3.5)
					elseif jsonStr and meta and meta.copied then
						notify("Telemetry Copied", "writefile unavailable — copied JSON to clipboard instead.", 3.5)
					else
						notify("Save Failed", "Could not write calamity_ap_telemetry.json.", 3)
					end
				end,
			})

			gbTelemetry:AddButton({
				Text    = "Reset Session Log",
				Tooltip = "Clears current session counters and retained telemetry entries.",
				Func    = function()
					ParryEngine.resetTelemetry()
					ParryEngine.lastHudSummary = "Idle — Session log reset"
					notify("Telemetry Reset", "Cleared combat counters and log buffer.", 2.5)
				end,
			})
		end

		-- ====================================================================
		-- TAB 2: MOVEMENT (LEFT: FLIGHT & MOBILITY | RIGHT: WORLD & NPC TWEEN)
		-- ====================================================================
		do
			local movLimits = AC_LIMITS.movement
			local gbMove = tabMovement:AddGroupbox({
				Side        = "Left",
				Name        = "Flight & Mobility",
				IconName    = "wind",
				Description = "Speed-capped to verified game physics bounds",
			})
			local gbTween = tabMovement:AddGroupbox({
				Side        = "Right",
				Name        = "World & NPC Tween",
				IconName    = "map-pin",
				Description = "Smooth speed-limited travel to quests, shops & NPCs",
			})

			local tgFly = gbMove:AddToggle("MoveFly", {
				Text    = "Fly",
				Default = S.move.flyEnabled,
				Tooltip = "Camera-guided flight (WASD + Space / LeftCtrl) with zero fall damage.",
				Callback = function(v)
					S.move.flyEnabled = v
				end,
			})
			ClientCtx.Toggles.MoveFly = tgFly
			tgFly:AddKeyPicker("MoveFlyKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Fly" })

			gbMove:AddSlider("MoveFlySpeed", {
				Text     = "Fly Speed",
				Default  = S.move.flySpeed,
				Min      = 20,
				Max      = movLimits.safeFlyMaxSpeed,
				Rounding = 0,
				Suffix   = " st/s",
				Tooltip  = "Capped within Calamity's legitimate Nue flight speed ceiling (95 st/s).",
				Callback = function(v) S.move.flySpeed = v end,
			})

			local tgNoclip = gbMove:AddToggle("MoveNoclip", {
				Text    = "Noclip",
				Default = S.move.noclipEnabled,
				Tooltip = "Walk or fly cleanly through walls, cliffs, and buildings.",
				Callback = function(v)
					S.move.noclipEnabled = v
				end,
			})
			ClientCtx.Toggles.MoveNoclip = tgNoclip
			tgNoclip:AddKeyPicker("MoveNoclipKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Noclip" })

			gbMove:AddDivider("Ground Mobility")

			local tgSpeed = gbMove:AddToggle("MoveSpeedBoost", {
				Text    = "Speed Boost",
				Default = S.move.speedEnabled,
				Tooltip = "Smooth ground speed boost compatible with Calamity's sprint controller.",
				Callback = function(v)
					S.move.speedEnabled = v
				end,
			})
			ClientCtx.Toggles.MoveSpeedBoost = tgSpeed
			tgSpeed:AddKeyPicker("MoveSpeedKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Speed Boost" })

			gbMove:AddSlider("MoveWalkSpeed", {
				Text     = "Walk / Sprint Speed",
				Default  = S.move.walkSpeed,
				Min      = 24,
				Max      = movLimits.safeWalkBoostMax,
				Rounding = 0,
				Suffix   = " st/s",
				Tooltip  = "Capped within legitimate FastRun / Agility sprint limits (65 st/s).",
				Callback = function(v) S.move.walkSpeed = v end,
			})

			local initDestList = (Movement and type(Movement.refreshDestinations) == "function")
				and Movement.refreshDestinations()
				or { "[Quest] Current Objective" }

			local ddDest = gbTween:AddDropdown("MoveTweenTarget", {
				Text       = "Destination",
				Values     = initDestList,
				Default    = S.move.tweenTarget,
				Searchable = true,
				Tooltip    = "Select your active quest, Black Market broker, shopkeeper, story NPC, or shrine.",
				Callback   = function(v)
					if type(v) == "string" and v ~= "" then
						S.move.tweenTarget = v
					end
				end,
			})

			gbTween:AddSlider("MoveTweenSpeed", {
				Text     = "Tween Speed",
				Default  = S.move.tweenSpeed,
				Min      = 30,
				Max      = movLimits.safeTweenMaxSpeed,
				Rounding = 0,
				Suffix   = " st/s",
				Tooltip  = "Speed-limited interpolation (capped <= 92 st/s to stay inside flight bounds).",
				Callback = function(v) S.move.tweenSpeed = v end,
			})

			gbTween:AddButton({
				Text    = "Travel to Destination",
				Tooltip = "Starts smooth speed-capped travel with automatic obstacle & Safe Zone checks.",
				Func    = function()
					if Movement and type(Movement.startTween) == "function" then
						Movement.startTween(S.move.tweenTarget)
					end
				end,
			})

			gbTween:AddButton({
				Text    = "Stop Travel",
				Tooltip = "Immediately stops active travel and restores normal collision.",
				Func    = function()
					if Movement and type(Movement.stopTween) == "function" then
						Movement.stopTween("Stopped")
					end
				end,
			})

			gbTween:AddButton({
				Text    = "Refresh Destinations",
				Tooltip = "Re-scans nearby story NPCs, townsfolk, shops, and shrines.",
				Func    = function()
					if Movement and type(Movement.refreshDestinations) == "function" then
						local updated = Movement.refreshDestinations()
						if ddDest and type(ddDest.SetValues) == "function" then
							pcall(ddDest.SetValues, ddDest, updated)
							if ddDest.Value == nil and updated[1] and type(ddDest.SetValue) == "function" then
								pcall(ddDest.SetValue, ddDest, updated[1])
							end
						end
						notify("Destinations Updated", ("Loaded %d world destinations."):format(#updated), 2.5)
					end
				end,
			})

			gbTween:AddDivider("Travel Status")
			ui.lblTweenStatus = gbTween:AddLabel("Status: Idle", true)
		end

		-- ====================================================================
		-- TAB 3: VISUALS (LEFT: QUEST & LIGHTING | RIGHT: ESP OVERLAY)
		-- ====================================================================
		do
			local gbQuest = tabVisuals:AddGroupbox({
				Side        = "Left",
				Name        = "Quest Navigator",
				IconName    = "compass",
				Description = "Directional quest arrow, footprint trails & destination beacon",
			})
			local gbEsp = tabVisuals:AddGroupbox({
				Side        = "Right",
				Name        = "ESP Overlay",
				IconName    = "eye",
				Description = "Clean 2D boxes, health/posture bars, loot & counter warnings",
			})

			local tgQuest = gbQuest:AddToggle("QuestArrowEnabled", {
				Text    = "Quest Arrow",
				Default = S.quest.enabled,
				Tooltip = "Points directly to your active quest, clue trail, search spot, or mission target.",
				Callback = function(v) S.quest.enabled = v end,
			})
			ClientCtx.Toggles.QuestArrowEnabled = tgQuest
			tgQuest:AddKeyPicker("QuestArrowKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Quest Arrow" })

			gbQuest:AddDropdown("QuestTrackMode", {
				Text    = "Track Target",
				Default = S.quest.mode,
				Values  = {
					"Active Quest & Mission",
					"Tracked Quest Only",
					"All Active Quests",
					"Nearby Quest Givers",
				},
				Tooltip = "Choose whether the arrow tracks your current objective, all active quests, or nearby quest NPCs.",
				Callback = function(v) S.quest.mode = v end,
			})

			gbQuest:AddToggle("QuestShowTrail", {
				Text    = "Show Trail Path",
				Default = S.quest.showTrail,
				Tooltip = "Lights up footprint and clue trails straight to the destination.",
				Callback = function(v) S.quest.showTrail = v end,
			})

			gbQuest:AddToggle("QuestShowBeacon", {
				Text    = "Show Destination Beacon",
				Default = S.quest.showBeacon,
				Tooltip = "Places a vertical light beam at your quest destination.",
				Callback = function(v) S.quest.showBeacon = v end,
			})

			gbQuest:AddDivider("Current Objective")
			ui.lblQuestTarget = gbQuest:AddLabel("Turn on Quest Arrow to track objectives", true)

			local gbLight = tabVisuals:AddGroupbox({
				Side        = "Left",
				Name        = "Lighting & FPS Boost",
				IconName    = "sun",
				Description = "Clear dark caves, snowstorms & heavy post-processing",
			})

			gbLight:AddToggle("WorldFullbright", {
				Text    = "Fullbright",
				Default = S.world.fullbright,
				Tooltip = "Brightens dark nights, caves, and indoor areas without flicker.",
				Callback = function(v) S.world.fullbright = v end,
			})

			gbLight:AddToggle("WorldNoFog", {
				Text    = "No Fog & Haze",
				Default = S.world.noFog,
				Tooltip = "Clears snow haze, mist, and distance atmosphere fog.",
				Callback = function(v) S.world.noFog = v end,
			})

			gbLight:AddToggle("WorldDisablePostFx", {
				Text    = "Disable Shadows & Post-FX",
				Default = S.world.disablePostFx,
				Tooltip = "Turns off global shadows, bloom, blur, and depth-of-field to boost FPS.",
				Callback = function(v) S.world.disablePostFx = v end,
			})

			local tgEsp = gbEsp:AddToggle("EspEnabled", {
				Text    = "Enable ESP",
				Default = S.esp.enabled,
				Tooltip = "Highlights nearby players, bosses, curses, shops, story NPCs, shrines, and loot.",
				Callback = function(v) S.esp.enabled = v end,
			})
			ClientCtx.Toggles.EspEnabled = tgEsp
			tgEsp:AddKeyPicker("EspKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "ESP" })

			bindGroupedFlags(gbEsp, "EspCategories", "Show Categories", S.esp, {
				{ "Players",            { "showPlayers" } },
				{ "Bosses & Sorcerers", { "showBosses" } },
				{ "Curse Spirits",      { "showCurses" } },
				{ "Shops & Story NPCs", { "showNpcs" } },
				{ "Loot & Drops",       { "showLoot" } },
				{ "Shrines",            { "showShrines" } },
			}, "Choose which entities, NPCs, and world items appear on ESP.")

			bindGroupedFlags(gbEsp, "EspDetails", "Visual Elements", S.esp, {
				{ "Bounding Box",            { "showBoxes" } },
				{ "Health & Posture Bars",   { "showBars" } },
				{ "Weapon, Grade & Clan",    { "showWeapon" } },
				{ "Counter & Stealth Alert", { "showAlerts" } },
				{ "Character Highlight",     { "showChams" } },
			}, "Customize how targets and their Grade/Technique/Clan details are displayed.")

			gbEsp:AddSlider("EspMaxDist", {
				Text     = "Max Distance",
				Default  = S.esp.maxDistance,
				Min      = 100,
				Max      = 1500,
				Rounding = 0,
				Suffix   = "m",
				Callback = function(v) S.esp.maxDistance = v end,
			})
		end

		-- ====================================================================
		-- TAB 3A: SETTINGS -> GENERAL
		-- ====================================================================
		do
			local tabGen = modSettings:AddSubTab("General", "sliders", "Moderator protection, stream privacy & performance")
			local gbSafe = tabGen:AddGroupbox({
				Side        = "Left",
				Name        = "Safety & Session",
				IconName    = "shield-alert",
				Description = "Moderator detection, Anti-AFK & automatic re-execute",
			})
			local gbPerf = tabGen:AddGroupbox({
				Side        = "Right",
				Name        = "Interface & Performance",
				IconName    = "cpu",
				Description = "Stream privacy, FPS controls & clean unload",
			})

			gbSafe:AddToggle("GuardStaff", {
				Text    = "Staff Protection",
				Default = S.guard.staffGuard,
				Tooltip = "Automatically reacts if a game moderator joins your server.",
				Callback = function(v)
					S.guard.staffGuard = v
					Guards.refreshStaffAction()
				end,
			})

			gbSafe:AddDropdown("GuardStaffAction", {
				Text    = "When Staff Joins",
				Default = S.guard.staffAction,
				Values  = { "Pause", "Notify", "Hop" },
				Callback = function(v)
					S.guard.staffAction = v
					Guards.refreshStaffAction()
				end,
			})

			gbSafe:AddToggle("GuardAntiAfk", {
				Text    = "Anti-AFK",
				Default = S.guard.antiAfk,
				Tooltip = "Prevents idle disconnection.",
				Callback = function(v) S.guard.antiAfk = v end,
			})

			gbSafe:AddToggle("UiAutoReexec", {
				Text    = "Auto Re-Execute on Teleport",
				Default = S.ui.autoReexec,
				Tooltip = "Reloads Fluffy automatically when switching servers or entering Ranked.",
				Callback = function(v)
					S.ui.autoReexec = v
					if v and type(ClientCtx.setupAutoReexec) == "function" then
						ClientCtx.setupAutoReexec()
					end
				end,
			})

			gbSafe:AddButton({
				Text = "Switch Server",
				Func = function() Guards.serverHop() end,
			})

			gbSafe:AddDivider("Server Status")
			ui.lblStaffStatus = gbSafe:AddLabel("Staff Protection: Clear", true)

			ui.lblProfileInfo = gbPerf:AddLabel("Character: Loading...", true)

			gbPerf:AddToggle("UiHideName", {
				Text    = "Stream Mode (Hide Name)",
				Default = S.ui.hideName,
				Callback = function(v) applyHideName(v) end,
			})

			gbPerf:AddToggle("UiShowIsland", {
				Text    = "Show Minimized Top Pill",
				Default = S.ui.showIsland,
				Callback = function(v) applyIslandVisibility(v) end,
			})

			gbPerf:AddToggle("PerfLowPower", {
				Text    = "Low-Power Mode (25 FPS)",
				Default = S.perf.lowPower,
				Callback = function(v)
					S.perf.lowPower = v
					ClientCtx.applyPerf()
				end,
			})

			gbPerf:AddSlider("PerfFpsCap", {
				Text     = "FPS Limit (0 = Uncapped)",
				Default  = S.perf.fpsCap,
				Min      = 0,
				Max      = 240,
				Rounding = 0,
				Suffix   = " fps",
				Callback = function(v)
					S.perf.fpsCap = v
					ClientCtx.applyPerf()
				end,
			})

			gbPerf:AddButton({
				Text  = "Unload Script",
				Risky = true,
				Func  = function() ClientCtx.Unload() end,
			})
		end

		-- ====================================================================
		-- TAB 3B: SETTINGS -> THEMES & CONFIGS
		-- ====================================================================
		do
			local subAppear = modSettings:AddSubTab("Themes & Configs", "palette", "Custom color themes & saved configurations")
			if ThemeManager then
				pcall(function()
					ThemeManager:SetLibrary(Library)
					ThemeManager:SetFolder("Fluffy")
					ThemeManager:ApplyToTab(subAppear, "palette")
				end)
			end
			if SaveManager then
				pcall(function()
					SaveManager:SetLibrary(Library)
					SaveManager:IgnoreThemeSettings()
					SaveManager:SetIgnoreIndexes({ "MenuKeybind", "KeybindMenuOpen" })
					SaveManager:SetFolder("Fluffy/Calamity")
					SaveManager:BuildConfigSection(subAppear, "folder-cog")
					if not ClientCtx.SkipUIAutoload then
						SaveManager:LoadAutoloadConfig()
					end
				end)
			end
		end

		applyHideName(S.ui.hideName)
		if type(ClientCtx.setupAutoReexec) == "function" then
			ClientCtx.setupAutoReexec()
		end

		-- ====================================================================
		-- LIVE UI HEARTBEAT
		-- ====================================================================
		local lastFooterRight = ""
		local lastPulseState = ""
		local lastPulseDetail = ""
		local lastBeatClock = 0
		local function setLbl(lbl, txt)
			if lbl and lbl.Text ~= txt then
				pcall(lbl.SetText, lbl, txt)
			end
		end

		ClientCtx.UIHeartbeatThread = spawnLoop("UIHeartbeat", function()
			if not isAliveEpoch() then return end
			local uiOpen = Library and Library.Toggled == true
			local pingMs = ClientCtx.getPingMs()
			local fpsInt = math.floor(curFps + 0.5)

			pcall(function()
				if uiOpen then
					local st = ParryEngine.Telemetry.stats
					local qteTotal = Minigames.stats.clashSolved + Minigames.stats.veilSolved + Minigames.stats.momentumSolved
					setLbl(ui.lblCombatStats, ("Parry: %d · Dodge: %d · Block: %d · Hit: %d (Miss: %d) · QTE: %d"):format(
						st.parry, st.perfectDodge, st.block, st.hit + st.guardbreak, st.unhandledHit or 0, qteTotal
					))
					setLbl(ui.lblLastEvent, ("Last: %s (%d logs)"):format(
						tostring(ParryEngine.lastHudSummary or "Idle"),
						#(ParryEngine.Telemetry.logs or {})
					))

					if S.quest.enabled then
						setLbl(ui.lblQuestTarget, tostring(ClientCtx.QuestState and ClientCtx.QuestState.summary or "Scanning..."))
					else
						setLbl(ui.lblQuestTarget, "Turn on Quest Arrow to track objectives")
					end

					if ui.lblTweenStatus then
						setLbl(ui.lblTweenStatus, "Status: " .. tostring(Movement and Movement.tweenStatus or "Idle"))
					end

					local staffNames = {}
					for _, label in pairs(ClientCtx.ActiveStaff) do
						staffNames[#staffNames + 1] = label
					end
					if #staffNames == 0 then
						setLbl(ui.lblStaffStatus, "Staff Protection: Clear")
					else
						setLbl(ui.lblStaffStatus, ("Moderator in Server: %s"):format(table.concat(staffNames, ", ")))
					end

					local clan = tostring(LocalPlayer:GetAttribute("Clan") or "-")
					local lv = tostring(LocalPlayer:GetAttribute("Level") or 1)
					local grade = tostring(LocalPlayer:GetAttribute("Grade") or "-")
					local myChar = LocalPlayer.Character
					local wpn = myChar and tostring(myChar:GetAttribute("Weapon") or "Fist") or "-"
					setLbl(ui.lblProfileInfo, ("Lv.%s · %s · Grade %s · %s"):format(lv, clan, grade, wpn))

					local footerStr = ("%s · %dfps · %dms"):format(editionBadge, fpsInt, pingMs)
					if footerStr ~= lastFooterRight then
						lastFooterRight = footerStr
						Window:SetFooterRight(footerStr)
					end
				end

				local activeTags = {}
				if ClientCtx.StaffPaused then
					activeTags[#activeTags + 1] = "Paused"
				else
					if S.parry.enabled then activeTags[#activeTags + 1] = "Parry" end
					if ClientCtx.AllowAutoQTE and (S.qte.autoClash or S.qte.autoVeilChant or S.qte.autoMomentum) then
						activeTags[#activeTags + 1] = "Clash"
					end
					if Movement and Movement.tweenActive then
						activeTags[#activeTags + 1] = "Tween"
					elseif S.move.flyEnabled then
						activeTags[#activeTags + 1] = "Fly"
					elseif S.move.speedEnabled then
						activeTags[#activeTags + 1] = "Speed"
					end
					if S.move.noclipEnabled then activeTags[#activeTags + 1] = "Noclip" end
					if S.quest.enabled then activeTags[#activeTags + 1] = "Quest" end
					if S.esp.enabled then activeTags[#activeTags + 1] = "ESP" end
				end

				local now = os.clock()
				if #activeTags > 0 then
					local summary = table.concat(activeTags, " + ") .. (" · %dfps · %dms"):format(fpsInt, pingMs)
					if lastPulseState ~= "Running" or summary ~= lastPulseDetail or (now - lastBeatClock) >= 1.8 then
						lastPulseState = "Running"
						lastPulseDetail = summary
						lastBeatClock = now
						if type(Window.ReportScriptHeartbeat) == "function" then
							Window:ReportScriptHeartbeat(summary)
						else
							Window:SetScriptStatus("Running", summary)
						end
					end
				else
					local detail = ("%dfps · %dms"):format(fpsInt, pingMs)
					if lastPulseState ~= "Idle" or detail ~= lastPulseDetail then
						lastPulseState = "Idle"
						lastPulseDetail = detail
						Window:SetScriptStatus("Idle", detail)
					end
				end
			end)
			task.wait(uiOpen and 0.5 or 1.0)
		end)

		ClientCtx.UIReady = true
	end, function(err)
		local tb = debug and debug.traceback and debug.traceback(tostring(err), 2) or tostring(err)
		return tb
	end)

	if not okUI then
		_G.__ClientUIErr = errUI
		warn("[Fluffy Calamity UI ERROR] " .. tostring(errUI))
	end
end)() end
