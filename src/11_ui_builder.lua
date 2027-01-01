-- ============================================================================
-- FLUFFY (CALAMITY) — 11 HUMANIZED MINIMALIST UI BUILDER (5 TABS, ZERO BLOAT)
-- ============================================================================
do (function()
	_G.__ClientPreUIId = type(getthreadidentity) == "function" and getthreadidentity() or -1
	if type(setthreadidentity) == "function" then
		pcall(setthreadidentity, 8)
	end
	_G.__ClientUIErr = nil

	if not isAliveEpoch() then return end -- run again in the meantime
	local okUI, errUI = xpcall(function()
		local Library      = ClientCtx.Library
		local ThemeManager = ClientCtx.ThemeManager
		local SaveManager  = ClientCtx.SaveManager
		local GameAdapter  = ClientCtx.GameAdapter
		local ParryEngine  = ClientCtx.ParryEngine
		local Minigames    = ClientCtx.Minigames
		local Guards       = ClientCtx.Guards
		local Movement     = ClientCtx.Movement
		local Automation   = ClientCtx.Automation
		local InstaKill    = ClientCtx.InstaKill
		local notify       = ClientCtx.notify

		-- Always enforce built-in smart combat rules (no clutter toggles needed)
		S.parry.aimPerfectParry   = true
		S.parry.cancelOnFeint     = true
		S.parry.feintOwnSwing     = true
		S.parry.directionalRoll   = true
		S.parry.respectCounters   = true
		S.parry.pingComp          = true
		S.parry.pingWeight        = 1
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

		local versionBadge = "v" .. tostring(S.version)
		local brandLogo    = type(ClientCtx.resolveBrandLogo) == "function" and ClientCtx.resolveBrandLogo(false) or nil

		local Window = Library:CreateWindow({
			Title                  = "Fluffy",
			Icon                   = brandLogo,
			IconSize               = UDim2.fromOffset(22, 22),
			Version                = "Calamity",
			TabLayout              = "Side",
			SideTabsWidth          = 172,
			IconRail               = false,
			ExpandIconRail         = false,
			ModuleAccents          = false,
			AdaptiveColumns        = true,
			ShowProfile            = true,
			Username               = true,
			Badge                  = versionBadge,
			ScriptStatus           = true,
			ScriptHeartbeatTimeout = 12,
			GlobalSearch           = true,
			Footer                 = "",
			FooterLeft             = "Fluffy · Calamity",
			FooterRight            = versionBadge,
			Size                   = UDim2.fromOffset(740, 540),
			Center                 = true,
			AutoShow               = true,
			CornerRadius           = 10,
			ToggleButtonIcon       = brandLogo or "shield",
			Resizable              = true,
			NotifySide             = "Right",
			ToggleKeybind          = Enum.KeyCode.RightShift,
			Animations             = {
				ToggleWindow = true,
				TabSwitch    = true,
				Groupbox     = true,
				Dropdown     = true,
				KeyPicker    = true,
				ScriptPulse  = false,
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
				Game = "Calamity",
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

		-- Hide My Name (Stream Privacy)
		local origNameLabels = {}
		local function escapeLuaPattern(str)
			return (str:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"))
		end
		local function applyHideName(on)
			S.ui.hideName = on and true or false
			if Window then
				if type(Window.SetUsername) == "function" then
					pcall(Window.SetUsername, Window, S.ui.hideName and "Hidden" or LocalPlayer.Name)
				end
				if type(Window.SetProfile) == "function" then
					pcall(Window.SetProfile, Window, {
						Name = S.ui.hideName and "Hidden" or LocalPlayer.DisplayName,
						Game = "Calamity",
					})
				end
			end
			local gui = Library and Library.ScreenGui
			local pName = type(LocalPlayer.Name) == "string" and LocalPlayer.Name or ""
			local pDisp = type(LocalPlayer.DisplayName) == "string" and LocalPlayer.DisplayName or ""
			local patDisp = pDisp ~= "" and escapeLuaPattern(pDisp) or ""
			local patName = pName ~= "" and escapeLuaPattern(pName) or ""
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
									if patDisp ~= "" then masked = masked:gsub(patDisp, "Hidden") end
									if patName ~= "" then masked = masked:gsub(patName, "Hidden") end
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

		-- Minimized Top Bar visibility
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

		-- Multi-select helper binding directly to a boolean key map (e.g. S.farm.activities / S.farm.skills)
		local function bindBooleanMap(box, id, text, targetMap, orderedValues, tooltip)
			local defaults = {}
			for _, label in ipairs(orderedValues) do
				if targetMap[label] == true then
					defaults[#defaults + 1] = label
				end
			end
			local ready = false
			local opt = box:AddDropdown(id, {
				Text = text, Values = orderedValues, Default = defaults, Multi = true, AllowNull = true, Tooltip = tooltip,
				Callback = function(selected)
					if not ready then return end
					local sel = type(selected) == "table" and selected or {}
					for _, label in ipairs(orderedValues) do
						targetMap[label] = (sel[label] == true)
					end
				end,
			})
			ready = true
			return opt
		end

		local ui = {}

		-- Every part of the menu is built on its own: one that fails used to leave all the tabs after it empty,
		-- and only the console knew why
		local failedParts = {}
		local function section(name, build)
			-- In some executors (seen in Potassium) calling a function of the game takes our access to the menu away,
			-- and everything built after it failed. So every part asks for it again
			ClientCtx.elevateThread()
			local ok, err = xpcall(build, function(e)
				return debug and debug.traceback and debug.traceback(tostring(e), 2) or tostring(e)
			end)
			if ok then return end
			failedParts[#failedParts + 1] = name
			warn("[Fluffy Calamity UI ERROR] " .. name .. ": " .. tostring(err))
			pcall(function() ClientCtx.Diag.error("menu: " .. name, err) end)
		end

		-- ====================================================================
		-- 5 CLEAN TOP-LEVEL TABS (COMBAT · AUTOMATION · MOVEMENT · VISUALS · SETTINGS)
		-- ====================================================================
		local catMain  = (type(Window.AddCategory) == "function") and Window:AddCategory({ Name = "Main",  Order = 1 }) or Window
		local catOther = (type(Window.AddCategory) == "function") and Window:AddCategory({ Name = "Other", Order = 2 }) or Window

		if type(Window.AddHomeTemplate) == "function" then
			Window:AddHomeTemplate({
				Name     = "Home",
				Icon     = "home",
				Order    = 0,
				Category = catMain,
				Version  = versionBadge,
				Edition  = (ClientCtx.Edition == "Free") and "Free" or "Premium",
				Stats    = false,
				Changes  = {
					"Dusty Rose warm velvet redesign",
					"172px sidebar and 740x540 canvas",
					"Same modules, same option ids",
				},
			})
		end

		local tabCombat   = catMain:AddTab({ Name = "Combat",     Icon = "swords",     Description = "Parry, dodges, clashes" })
		local modAuto     = catMain:AddTab({ Name = "Automation", Icon = "bot",        Description = "Farms, bosses, raids, jobs" })
		local tabMovement = catMain:AddTab({ Name = "Movement",   Icon = "navigation", Description = "Fly, speed, fast travel" })
		local tabVisuals  = catMain:AddTab({ Name = "Visuals",    Icon = "eye",        Description = "Quest arrow, ESP, lighting" })
		local modSettings = catOther:AddTab({ Name = "Settings",   Icon = "settings",   Description = "Safety, themes, configs" })

		-- ====================================================================
		-- TAB 1: COMBAT (LEFT: AUTO PARRY | RIGHT: AUTO MINIGAMES & COMBAT LOG)
		-- ====================================================================
		section("Combat", function()
			local gbParry = tabCombat:AddGroupbox({
				Side        = "Left",
				Name        = "Auto Parry",
				IconName    = "shield",
				
			})
			-- [premium]
			local gbGunAim = tabCombat:AddGroupbox({
				Side        = "Left",
				Name        = "Gun Auto Aim",
				IconName    = "crosshair",
			})
			local gbInsta = tabCombat:AddGroupbox({
				Side        = "Right",
				Name        = "Insta Kill",
				IconName    = "skull",
				
			})
			-- [/premium]
			local gbQte = tabCombat:AddGroupbox({
				Side        = "Right",
				Name        = "Auto Minigames",
				IconName    = "zap",
				
			})

			local tgParry = gbParry:AddToggle("ParryEnabled", {
				Text    = "Auto Parry",
				Default = S.parry.enabled,
				Tooltip = "Automatically blocks, parries, and dodges incoming swings, ranged shots, and skills.",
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
				Tooltip = "Smart parries normal swings and rolls away from unblockable skills or grabs.",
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
				Text     = "Timing Adjustment",
				Default  = S.parry.leadMs,
				Min      = -25,
				Max      = 60,
				Rounding = 0,
				Suffix   = "ms",
				Tooltip  = "Fine-tune reaction timing (raise slightly if your ping fluctuates).",
				Callback = function(v) S.parry.leadMs = v end,
			})

			bindGroupedFlags(gbParry, "ParryTargets", "Block Attacks From", S.parry, {
				{ "Players",              { "parryPlayers" } },
				{ "Sorcerers & Bosses",   { "parryNpcs" } },
				{ "Curses & Summons",     { "parryCurses", "parryShikigami" } },
				{ "Projectiles & Skills", { "parryProjectiles", "parryAoE" } },
			}, "Choose which enemies and attack types trigger automatic defense.")

			gbParry:AddToggle("ParryAutoFace", {
				Text    = "Face Attacker",
				Default = S.parry.autoFace,
				Tooltip = "Guard only covers the front, so this turns you toward the attack first.",
				Callback = function(v) S.parry.autoFace = v end,
			})

			gbParry:AddToggle("ParryComboBreaker", {
				Text    = "Combo Breaker",
				Default = S.parry.comboBreaker,
				Tooltip = "Uses Burst when you are stuck in a combo or your guard breaks. Needs the Burst skill, rejoin after learning it.",
				Callback = function(v) S.parry.comboBreaker = v end,
			})

			gbParry:AddToggle("ParryShowHitboxes", {
				Text    = "Show Attack Ranges",
				Default = S.parry.showHitboxes,
				Tooltip = "Draws live 3D attack lanes, rings, and incoming shots around your character.",
				Callback = function(v)
					S.parry.showHitboxes = v
					if not v and ClientCtx.HitboxMath then
						ClientCtx.HitboxMath.clearVisualizer()
					end
				end,
			})

			gbParry:AddToggle("ParryThreatHud", {
				Text    = "On-Screen Status Bar",
				Default = S.parry.threatHud,
				Tooltip = "Shows a compact draggable defense bar on screen.",
				Callback = function(v) S.parry.threatHud = v end,
			})

			-- [premium]
			local tgInsta = gbInsta:AddToggle("InstaKillEnabled", {
				Text    = "Insta Kill",
				Default = S.farm.instaKill,
				Tooltip = "Kills damaged enemies your game controls (green). Red ones are run by the server, so they get finished once they're down. Bosses: own Hook Shot and fight with your fists for the best result.",
				Callback = function(v)
					S.farm.instaKill = v
					if not v and InstaKill and type(InstaKill.reset) == "function" then
						InstaKill.reset()
					end
				end,
			})
			ClientCtx.Toggles.InstaKillEnabled = tgInsta
			tgInsta:AddKeyPicker("InstaKillKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Insta Kill" })

			gbInsta:AddDropdown("InstaKillMethod", {
				Text     = "Boss Method",
				Values   = { "Auto", "Grab", "Punch" },
				Default  = S.farm.instaKillMethod,
				Tooltip  = "Grab holds the boss so a high ping matters less, it needs Hook Shot and your fists. Punch works with any weapon. Auto picks the better one.",
				Callback = function(v) S.farm.instaKillMethod = v end,
			})

			gbInsta:AddSlider("InstaKillThreshold", {
				Text     = "HP Threshold",
				Default  = S.farm.instaKillThreshold,
				Min      = 5,
				Max      = 100,
				Rounding = 0,
				Suffix   = "%",
				Tooltip  = "Finishes enemies below this HP. At 100% a boss dies after your first hit, stand right next to it.",
				Callback = function(v) S.farm.instaKillThreshold = v end,
			})

			gbInsta:AddSlider("InstaKillRange", {
				Text     = "Kill Range",
				Default  = S.farm.instaKillRange,
				Min      = 15,
				Max      = 250,
				Rounding = 0,
				Suffix   = "m",
				Tooltip  = "Maximum distance around your character to finish damaged enemies.",
				Callback = function(v) S.farm.instaKillRange = v end,
			})

			ui.lblInstaKillStatus = gbInsta:AddLabel("Status: Off", true)
			-- [/premium]

			gbQte:AddToggle("QteAutoClash", {
				Text    = "Auto Clash",
				Default = S.qte.autoClash,
				Tooltip = "Automatically presses the screen keys to win weapon and fist clashes.",
				Callback = function(v) S.qte.autoClash = v end,
			})

			gbQte:AddToggle("QteAutoVeil", {
				Text    = "Auto Barrier Chant",
				Default = S.qte.autoVeilChant,
				Tooltip = "Automatically presses the chant keys when raising a barrier.",
				Callback = function(v) S.qte.autoVeilChant = v end,
			})

			gbQte:AddToggle("QteAutoMomentum", {
				Text    = "Auto Beat Combo",
				Default = S.qte.autoMomentum,
				Tooltip = "Automatically hits timed skill combo rings.",
				Callback = function(v) S.qte.autoMomentum = v end,
			})

			-- [premium]
			local tgGunAim = gbGunAim:AddToggle("GunAimEnabled", {
				Text    = "Gun Auto Aim",
				Default = S.gunAim.enabled,
				Tooltip = "Locks Glock, Dual Pistols, and Bow shots onto the closest enemy inside FOV using EntityPacket Aim.",
				Callback = function(v) S.gunAim.enabled = v end,
			})
			ClientCtx.Toggles.GunAimEnabled = tgGunAim
			tgGunAim:AddKeyPicker("GunAimKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Gun Auto Aim" })

			gbGunAim:AddDropdown("GunAimTargetMode", {
				Text     = "Targets",
				Default  = S.gunAim.targetMode,
				Values   = { "All", "NPCs / Bosses", "Players" },
				Tooltip  = "Which targets Gun Auto Aim can lock onto.",
				Callback = function(v) S.gunAim.targetMode = v end,
			})

			gbGunAim:AddDropdown("GunAimPart", {
				Text     = "Aim Part",
				Default  = S.gunAim.aimPart,
				Values   = { "Torso", "Head" },
				Tooltip  = "Body part targeted by Gun Auto Aim.",
				Callback = function(v) S.gunAim.aimPart = v end,
			})

			gbGunAim:AddSlider("GunAimFov", {
				Text     = "Aim FOV",
				Default  = S.gunAim.fov,
				Min      = 40,
				Max      = 600,
				Rounding = 0,
				Suffix   = " px",
				Tooltip  = "Screen radius around your cursor to search for targets.",
				Callback = function(v) S.gunAim.fov = v end,
			})

			gbGunAim:AddSlider("GunAimRange", {
				Text     = "Max Range",
				Default  = S.gunAim.maxRange,
				Min      = 20,
				Max      = 200,
				Rounding = 0,
				Suffix   = " studs",
				Tooltip  = "Maximum lock distance (Glock = 72, Dual Pistols = 78, Bow = 140).",
				Callback = function(v) S.gunAim.maxRange = v end,
			})

			gbGunAim:AddToggle("GunAimShowFov", {
				Text    = "Show FOV Circle",
				Default = S.gunAim.showFov,
				Tooltip = "Draws the aim FOV circle around your cursor and highlights locked targets.",
				Callback = function(v) S.gunAim.showFov = v end,
			})

			gbGunAim:AddToggle("GunAimCamera", {
				Text    = "Camera Assist",
				Default = S.gunAim.cameraAssist,
				Tooltip = "Off = silent Aim packet only. On = also smoothly rotates camera toward the locked target.",
				Callback = function(v) S.gunAim.cameraAssist = v end,
			})

			gbGunAim:AddSlider("GunAimSmoothness", {
				Text     = "Smoothness",
				Default  = S.gunAim.smoothness,
				Min      = 1,
				Max      = 20,
				Rounding = 0,
				Tooltip  = "Camera Assist smoothness (1 = instant snap, higher = smoother tracking).",
				Callback = function(v) S.gunAim.smoothness = v end,
			})

			gbGunAim:AddSlider("GunAimPrediction", {
				Text     = "Lead Prediction",
				Default  = S.gunAim.prediction,
				Min      = 0,
				Max      = 0.40,
				Rounding = 2,
				Suffix   = "s",
				Tooltip  = "Leads running targets ahead by their velocity × lead time.",
				Callback = function(v) S.gunAim.prediction = v end,
			})

			gbGunAim:AddToggle("GunAimPingPredict", {
				Text    = "Auto Ping Lead",
				Default = S.gunAim.pingPredict,
				Tooltip = "Automatically adds half your live ping (RTT/2) to lead prediction.",
				Callback = function(v) S.gunAim.pingPredict = v end,
			})
			-- [/premium]

			-- Combat Log moved to its own page: Combat stays at three cards.
			local tabLog = (type(tabCombat.AddSubTab) == "function")
				and tabCombat:AddSubTab("Combat Log", "activity", "Session parry, dodge, block and hit counters")
				or tabCombat
			local gbLog = tabLog:AddGroupbox({
				Side        = "Left",
				Name        = "Combat Log",
				IconName    = "activity",
			})

			ui.lblCombatStats = gbLog:AddLabel("Parry: 0 · Dodge: 0 · Block: 0 · Hit: 0", true)
			ui.lblLastEvent   = gbLog:AddLabel("Last: Idle", true)

			gbLog:AddButton({
				Text    = "Copy Combat Log",
				Tooltip = "Copy session combat log to clipboard.",
				Func    = function()
					local jsonStr, meta = ParryEngine.exportCombatLog(false)
					if jsonStr and meta and meta.copied then
						notify("Combat Log Copied", ("Copied %d entries to clipboard."):format(meta.count or 0), 3)
					elseif jsonStr then
						notify("Clipboard Unavailable", "Use Save Log to File on this executor.", 3.5)
					else
						notify("Copy Failed", "Could not export combat log.", 3)
					end
				end,
			})

			gbLog:AddButton({
				Text    = "Save Log to File",
				Tooltip = "Save combat log to your workspace folder.",
				Func    = function()
					local jsonStr, meta = ParryEngine.exportCombatLog(true)
					if jsonStr and meta and meta.savedFile then
						notify("Combat Log Saved", ("Saved %d entries to file."):format(meta.count or 0), 3.5)
					elseif jsonStr and meta and meta.copied then
						notify("Combat Log Copied", "File write unavailable, copied to clipboard instead.", 3.5)
					else
						notify("Save Failed", "Could not write combat log file.", 3)
					end
				end,
			})

			gbLog:AddButton({
				Text    = "Clear Log",
				Tooltip = "Reset session counters and log history.",
				Func    = function()
					ParryEngine.resetCombatLog()
					ParryEngine.lastHudSummary = "Log cleared"
					notify("Log Cleared", "Session counters and combat log reset.", 2.5)
				end,
			})
		end)

		-- ====================================================================
		-- TAB 2: AUTOMATION (5 MODULAR SUB-TABS: PRIORITY QUEUE · BOSSES · RAIDS · JOBS · STATS)
		-- ====================================================================
		section("Automation", function()
			local PRIORITY_OPTIONS = {
				"Boss Farm",
				"Phone Jobs",
				-- [premium]
				"Raids",
				-- [/premium]
				"Wanted Bounties",
				"Side Quests",
				"Cursed Grounds",
				"Nearby Enemies",
				"None",
			}

			-- 2A. PRIORITY QUEUE / FARM COMBAT
			local subQueue = modAuto:AddSubTab("Farm Setup", "list-ordered", "Combat style, skills, and priority order")
			-- [premium]
			local gbQueue = subQueue:AddGroupbox({
				Side        = "Left",
				Name        = "Auto Farm & Order",
				IconName    = "flame",
				
			})
			-- [/premium]
			local gbCombat = subQueue:AddGroupbox({
				Side        = "Right",
				Name        = "Combat & Status",
				IconName    = "crosshair",
				
			})

			local function syncFarmStopCleanup()
				local anyOn = (Automation and type(Automation.isFarmRunning) == "function" and Automation.isFarmRunning())
					or S.farm.enabled or S.farm.autoBoss or S.farm.autoRaid or S.farm.autoPhoneJobs or S.farm.autoClanQuests or S.farm.autoHeavenly
				if not anyOn then
					if Automation and type(Automation.dismountUnderneath) == "function" then
						Automation.dismountUnderneath()
					end
					Movement.setFarmDriving(false)
					GameAdapter.setHoldAction("Charge", false)
					if Automation then
						Automation.status = "Idle"
						Automation.activeTask = "None"
						Automation.queueNote = "Auto Farm off"
					end
				end
			end

			-- [premium]
			local tgFarm = gbQueue:AddToggle("FarmEnabled", {
				Text    = "Priority Queue Auto Farm",
				Default = S.farm.enabled,
				Tooltip = "Runs Priority 1 to 5 in order (automatically falls through when bosses are on cooldown). Leave off if you prefer using a single tab's dedicated Auto toggle.",
				Callback = function(v)
					S.farm.enabled = v
					if not v then syncFarmStopCleanup() end
				end,
			})
			ClientCtx.Toggles.FarmEnabled = tgFarm
			tgFarm:AddKeyPicker("FarmKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Priority Queue" })

			for slotIdx = 1, 5 do
				local idxCopy = slotIdx
				gbQueue:AddDropdown("FarmPriority" .. idxCopy, {
					Text    = "Priority " .. idxCopy,
					Default = (type(S.farm.priority) == "table" and S.farm.priority[idxCopy]) or "None",
					Values  = PRIORITY_OPTIONS,
					Tooltip = (idxCopy == 1)
						and "Highest priority activity. If all selected bosses are on cooldown, Priority Queue runs Priority 2 automatically."
						or ("Fallback activity #" .. idxCopy .. " when higher priorities are on cooldown or unavailable."),
					Callback = function(v)
						if type(S.farm.priority) ~= "table" then S.farm.priority = {} end
						S.farm.priority[idxCopy] = v
					end,
				})
			end
			-- [/premium]

			gbCombat:AddDropdown("FarmCombatStyle", {
				Text    = "Combat Style",
				Default = S.farm.style,
				Values  = { "Stay In Front", "Stay Behind", "Stay Below", "Hover Above", "Circle Around" },
				Tooltip = "Choose how your character positions during fights (Stay Below keeps you underneath enemies out of frontal swings).",
				Callback = function(v)
					S.farm.style = v
					if v ~= "Stay Below" and Automation and type(Automation.dismountUnderneath) == "function" then
						Automation.dismountUnderneath()
					end
				end,
			})

			gbCombat:AddSlider("FarmDistance", {
				Text     = "Keep Distance",
				Default  = S.farm.distance,
				Min      = 3,
				Max      = 14,
				Rounding = 0,
				Suffix   = "m",
				Tooltip  = "Distance to your target. 5 hits fastest with Stay Below.",
				Callback = function(v) S.farm.distance = v end,
			})

			gbCombat:AddToggle("FarmLowHpSafe", {
				Text    = "Safe Retreat on Low HP",
				Default = S.farm.lowHpSafe == true,
				Tooltip = "Hides underground below 35% HP and bandages until 70%. Side quests always retreat on their own.",
				Callback = function(v) S.farm.lowHpSafe = v end,
			})

			bindBooleanMap(gbCombat, "FarmSkills", "Use Skills", S.farm.skills, {
				"Slot 1",
				"Slot 2",
				"Slot 3",
				"Slot 4",
				"Slot 5",
				"Slot 6",
				"Slot 7",
				"Slot 8",
			}, "Choose which hotbar skill slots Auto Farm weaves between weapon combos.")

			gbCombat:AddDivider("Live Progress")
			ui.lblFarmStatus = gbCombat:AddLabel("Status: Idle", true)
			ui.lblQueueNote  = gbCombat:AddLabel("Queue: Auto Farm off", true)
			ui.lblFarmStats  = gbCombat:AddLabel("Session: 0 Kills · 0 Jobs · 0 Loot · 0 Pts", true)

			-- 2B. BOSS FARM
			-- [premium]
			section("Boss Farm", function()
			local subBoss = modAuto:AddSubTab("Boss Farm", "skull", "Boss farming and server timers")
			local gbBossCfg = subBoss:AddGroupbox({
				Side        = "Left",
				Name        = "Boss Selection",
				IconName    = "target",
				
			})
			local gbKaitun = subBoss:AddGroupbox({ Side = "Right", Name = "Kaitun", IconName = "rocket" })
			ClientCtx.Toggles.Kaitun = gbKaitun:AddToggle("Kaitun", {
				Text = "Auto Kaitun", Default = false,
				Tooltip = "Turn it on in the menu or in game. Makes a No Cursed Energy character in an empty slot if you have none, then tutorial, level 3, Hook Shot and Boss Farm with Insta Kill. The build is permanent. Never wipes or buys a slot. Infinite lives only.",
				Callback = function(v) ClientCtx.Kaitun.set(v) end,
			})
			gbKaitun:AddToggle("AutoTutorial", {
				Text = "Auto Tutorial", Default = false,
				Tooltip = "Plays the tutorial of a new character and leaves before the last fight.",
				Callback = function(v) ClientCtx.Tutor.set(v) end,
			})
			ui.lblKaitun = gbKaitun:AddLabel("Status: Off", true)
			local gbBossLive = subBoss:AddGroupbox({
				Side        = "Right",
				Name        = "Live Boss Timers",
				IconName    = "clock",
				
			})

			local tgAutoBoss = gbBossCfg:AddToggle("FarmAutoBoss", {
				Text    = "Auto Boss Farm",
				Default = false,
				Tooltip = "Farm selected bosses directly.",
				Callback = function(v)
					S.farm.autoBoss = v
					if not v then syncFarmStopCleanup() end
				end,
			})
			ClientCtx.Toggles.FarmAutoBoss = tgAutoBoss
			tgAutoBoss:AddKeyPicker("AutoBossKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Auto Boss Farm" })

			-- By recommended level, then whatever the game's journal adds in a later update
			local bossNames = {
				"Choso", "Naoya Zenin", "Hanami", "Jogo", "Toji Fushiguro", "Mei Mei", "Maki Zen'in", "Hiromi Higuruma",
				"Megumi Fushiguro", "Yuta Okkotsu", "Ryomen Sukuna", "Satoru Gojo",
			}
			-- On a thread of its own: this calls into the game, see section()
			task.spawn(pcall, function()
				for _, b in ipairs(Movement.getBossStatuses(true)) do
					if not table.find(bossNames, b.name) then bossNames[#bossNames + 1] = b.name end
				end
			end)
			ClientCtx.elevateThread()
			bindBooleanMap(gbBossCfg, "FarmBossTargets", "Target Bosses", S.farm.bossTargets, bossNames,
				"Select which bosses to farm. Satoru Gojo is skipped below level 50.")

			gbBossCfg:AddDropdown("FarmBossStyle", {
				Text    = "Boss Position",
				Default = S.farm.bossStyle,
				Values  = { "Stay In Front", "Stay Behind", "Stay Below", "Hover Above", "Hover Gun", "Circle Around" },
				Tooltip = "Where to stand in boss fights. Hover Gun hovers safely above and auto-aim shoots with Dual Pistols / Glock.",
				Callback = function(v) S.farm.bossStyle = v end,
			})

			gbBossCfg:AddSlider("FarmGunHoverHeight", {
				Text     = "Hover Gun Height",
				Default  = S.farm.gunHoverHeight,
				Min      = 12,
				Max      = 55,
				Rounding = 0,
				Suffix   = " studs",
				Tooltip  = "Height above the boss in Hover Gun mode (keeps you above melee/AoE and >10st Long Range penalty).",
				Callback = function(v) S.farm.gunHoverHeight = v end,
			})

			gbBossCfg:AddToggle("FarmFastRespawn", {
				Text    = "Fast Respawn",
				Default = S.farm.fastRespawn,
				Tooltip = "Presses Continue as soon as you die, and respawns right away when a boss knocks you down. Only with infinite lives.",
				Callback = function(v) S.farm.fastRespawn = v end,
			})
			gbBossCfg:AddToggle("FarmBossHop", {
				Text    = "Hop When All Are Down",
				Default = S.farm.bossHop,
				Tooltip = "Joins another server once every selected boss is down or taken, and keeps farming there.",
				Callback = function(v)
					S.farm.bossHop = v
					if v then ClientCtx.setupAutoReexec() end
				end,
			})
			gbBossCfg:AddInput("FarmBossHopVersion", {
				Text = "Newest Server Version", Default = tostring(S.farm.bossHopVersion), Numeric = true, Finished = true, Placeholder = "0 = any",
				Tooltip = "Only joins servers on this game version or older. 0 joins any, and so does a version with no servers left.",
				Callback = function(v) S.farm.bossHopVersion = tonumber(v) or 0 end,
			})

			gbBossCfg:AddToggle("FarmBossSkipRewardCd", {
				Text    = "Skip Reward Cooldown",
				Default = false,
				Tooltip = "Skip bosses while their reward cooldown is active.",
				Callback = function(v) S.farm.bossSkipRewardCd = v end,
			})

			ui.lblBossTimers = gbBossLive:AddLabel("Checking timers...", true)
			gbBossLive:AddDivider("Bosses")
			ui.lblBossBoard  = gbBossLive:AddLabel("Scanning...", true)
			end)
			-- [/premium]

			-- 2C. RAIDS
			-- [premium]
			section("Raids", function()
			local subRaid = modAuto:AddSubTab("Raids", "swords", "Wave raids and auto skip")
			local gbRaidCfg = subRaid:AddGroupbox({
				Side        = "Left",
				Name        = "Raid Setup",
				IconName    = "swords",
				
			})
			local gbRaidLive = subRaid:AddGroupbox({
				Side        = "Right",
				Name        = "Raid Status",
				IconName    = "activity",
				
			})

			local tgAutoRaid = gbRaidCfg:AddToggle("FarmAutoRaid", {
				Text    = "Auto Raid",
				Default = false,
				Tooltip = "Enter and clear your selected raid arena.",
				Callback = function(v)
					S.farm.autoRaid = v
					if not v then syncFarmStopCleanup() end
				end,
			})
			ClientCtx.Toggles.FarmAutoRaid = tgAutoRaid
			tgAutoRaid:AddKeyPicker("AutoRaidKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Auto Raid" })

			gbRaidCfg:AddToggle("FarmRaidAutoSkip", {
				Text    = "Auto Skip Wave",
				Default = false,
				Tooltip = "Auto vote skip during the rest timer between raid waves.",
				Callback = function(v) S.farm.raidAutoSkip = v end,
			})

			gbRaidCfg:AddDropdown("FarmRaidArena", {
				Text    = "Raid Location",
				Default = S.farm.raidArena,
				Values  = { "Disciplinary Pit (Endless)", "Cursed Warehouse", "Ton Room" },
				Tooltip = "Choose which raid arena to run (Ton Room requires Lv.40+).",
				Callback = function(v) S.farm.raidArena = v end,
			})

			gbRaidCfg:AddDropdown("FarmRaidGrade", {
				Text    = "Raid Grade",
				Default = S.farm.raidGrade,
				Values  = {
					"Auto Match My Power",
					"Grade 4",
					"Grade 3",
					"Grade 2",
					"Semi-Grade 1",
					"Grade 1",
					"Special Grade",
				},
				Tooltip = "Auto Match picks a safe difficulty for your stats.",
				Callback = function(v) S.farm.raidGrade = v end,
			})

			ui.lblRaidStatus = gbRaidLive:AddLabel("Status: Outside raid", true)
			end)
			-- [/premium]

			-- 2D. JOBS & QUESTS
			section("Jobs & Quests", function()
			local subJobs = modAuto:AddSubTab("Jobs & Quests", "phone", "Phone jobs, clan work, quests")
			local gbJobsCfg = subJobs:AddGroupbox({
				Side        = "Left",
				Name        = "Jobs & Quests",
				IconName    = "phone-call",
				
			})
			local gbJobsLive = subJobs:AddGroupbox({
				Side        = "Right",
				Name        = "Current Job",
				IconName    = "car",
				
			})

			local tgAutoJobs = gbJobsCfg:AddToggle("FarmAutoPhoneJobs", {
				Text    = "Auto Phone Jobs",
				Default = false,
				Tooltip = "Clock in, answer calls, board pickup car, and finish phone jobs.",
				Callback = function(v)
					S.farm.autoPhoneJobs = v
					if not v then syncFarmStopCleanup() end
				end,
			})
			ClientCtx.Toggles.FarmAutoPhoneJobs = tgAutoJobs
			tgAutoJobs:AddKeyPicker("AutoJobsKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Auto Phone Jobs" })

			local tgAutoQuests = gbJobsCfg:AddToggle("FarmAutoClanQuests", {
				Text    = "Auto Side Quests",
				Default = false,
				Tooltip = "Takes the best paid side quests, then bounties and clan work. Fastest XP.",
				Callback = function(v)
					S.farm.autoClanQuests = v
					if not v then syncFarmStopCleanup() end
				end,
			})
			ClientCtx.Toggles.FarmAutoClanQuests = tgAutoQuests
			tgAutoQuests:AddKeyPicker("AutoQuestsKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Auto Side Quests" })

			-- [premium]
			ClientCtx.Toggles.FarmAutoHeavenly = gbJobsCfg:AddToggle("FarmAutoHeavenly", {
				Text    = "Auto Heavenly Restriction",
				Default = false,
				Tooltip = "Plays all 4 Half a Restriction chapters. Maki path, level 25 to 40. Ends with the Ton Room and Naoya, so fill your stats first. When it's done your cursed energy is gone for good.",
				Callback = function(v)
					S.farm.autoHeavenly = v
					if not v then syncFarmStopCleanup() end
				end,
			})
			-- [/premium]

			ClientCtx.Toggles.FarmAutoFood = gbJobsCfg:AddToggle("FarmAutoFood", {
				Text    = "Auto Buy Food",
				Default = false,
				Tooltip = "Buys rice balls (50 yen each) when you're hungry and have nothing left to eat. Food you carry is eaten either way.",
				Callback = function(v) S.farm.autoFood = v end,
			})

			gbJobsCfg:AddToggle("FarmJobWaitEnemies", {
				Text    = "Clear Nearby While Waiting",
				Default = false,
				Tooltip = "Fight nearby enemies while clocked in waiting for a call.",
				Callback = function(v) S.farm.jobWaitEnemies = v end,
			})

			ui.lblJobStatus = gbJobsLive:AddLabel("No active job", true)
			ui.lblXpRate    = gbJobsLive:AddLabel("XP: 0", true)

			-- [premium]
			local gbReroll = subJobs:AddGroupbox({
				Side        = "Right",
				Name        = "Reroll Farm",
				IconName    = "refresh-cw",
			})
			local tgReroll = gbReroll:AddToggle("FarmReroll", {
				Text    = "Reroll Farm",
				Default = false,
				Tooltip = "One click. Map side quests to 40, Ton Room raid to 50, side quests to 60. Fills Intelligence first, learns Heavenly Restriction skills and buys a katana. A special reroll comes every 20 Curse levels.",
				Callback = function(v) S.farm.rerollFarm = v end,
			})
			ClientCtx.Toggles.FarmReroll = tgReroll
			tgReroll:AddKeyPicker("RerollKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Reroll Farm" })
			gbReroll:AddToggle("FarmRerollReincarnate", {
				Text    = "Auto Reincarnate at 60",
				Default = false,
				Tooltip = "Can't be undone. Uses up every life at Curse 60 with 250,000 yen saved, then starts over at level 1. You lose your level and skill tree, and keep yen and items.",
				Callback = function(v) S.farm.rerollReincarnate = v end,
			})
			ui.lblReroll = gbReroll:AddLabel("Status: Off", true)
			-- [/premium]
			end)

			-- 2E. STATS & SHRINES
			section("Stats & Shrines", function()
			local subStats = modAuto:AddSubTab("Stats & Shrines", "award", "Stat upgrades and shrines")
			local gbStatCfg = subStats:AddGroupbox({
				Side        = "Left",
				Name        = "Stat Upgrades",
				IconName    = "award",
				
			})
			local gbShrineUtil = subStats:AddGroupbox({
				Side        = "Right",
				Name        = "Shrines & Points",
				IconName    = "sparkles",
				
			})

			local tgStats = gbStatCfg:AddToggle("FarmAutoStats", {
				Text    = "Auto Spend Stat Points",
				Default = S.farm.autoStats,
				Tooltip = "Visits the nearest Shrine out of combat, kneels, upgrades your chosen stat, and stands back up automatically.",
				Callback = function(v) S.farm.autoStats = v end,
			})
			ClientCtx.Toggles.FarmAutoStats = tgStats

			gbStatCfg:AddDropdown("FarmFocusStat", {
				Text    = "Focus Stat",
				Default = S.farm.focusStat,
				Values  = { "Strength", "Defense", "Agility", "Intelligence", "Barrier" },
				Tooltip = "Primary stat to level up first (automatically rolls into backup stats when capped).",
				Callback = function(v) S.farm.focusStat = v end,
			})

			gbStatCfg:AddSlider("FarmStatBatch", {
				Text     = "Visit Shrine At",
				Default  = S.farm.statBatch,
				Min      = 1,
				Max      = 15,
				Rounding = 0,
				Suffix   = " pts",
				Tooltip  = "Waits until you have at least this many unspent points before visiting a Shrine.",
				Callback = function(v) S.farm.statBatch = v end,
			})

			ui.lblStatPoints = gbShrineUtil:AddLabel("Unspent Points: 0", true)
			gbShrineUtil:AddButton({
				Text    = "Unlock All Shrines",
				Tooltip = "Visits every undiscovered Shrine once out of combat to unlock in-game Shrine travel.",
				Func    = function()
					if Automation and type(Automation.unlockAllShrines) == "function" then
						Automation.unlockAllShrines()
					end
				end,
			})
			end)
		end)

		-- ====================================================================
		-- TAB 3: MOVEMENT (LEFT: FLIGHT & SPEED | RIGHT: FAST TRAVEL)
		-- ====================================================================
		section("Movement", function()
			local movLimits = AC_LIMITS.movement
			local gbMove = tabMovement:AddGroupbox({
				Side        = "Left",
				Name        = "Flight & Speed",
				IconName    = "wind",
				
			})
			local gbTravel = tabMovement:AddGroupbox({
				Side        = "Right",
				Name        = "Fast Travel",
				IconName    = "map-pin",
				
			})

			local tgFly = gbMove:AddToggle("MoveFly", {
				Text    = "Fly",
				Default = S.move.flyEnabled,
				Tooltip = "Camera-guided flight (WASD + Space / LeftCtrl) with soft landing.",
				Callback = function(v) S.move.flyEnabled = v end,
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
				Tooltip  = "Capped within safe in-game flight speed limits.",
				Callback = function(v) S.move.flySpeed = v end,
			})

			local tgNoclip = gbMove:AddToggle("MoveNoclip", {
				Text    = "Noclip",
				Default = S.move.noclipEnabled,
				Tooltip = "Walk or fly cleanly through walls, cliffs, and buildings.",
				Callback = function(v) S.move.noclipEnabled = v end,
			})
			ClientCtx.Toggles.MoveNoclip = tgNoclip
			tgNoclip:AddKeyPicker("MoveNoclipKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Noclip" })

			gbMove:AddDivider("Ground Speed")

			local tgSpeed = gbMove:AddToggle("MoveSpeedBoost", {
				Text    = "Speed Boost",
				Default = S.move.speedEnabled,
				Tooltip = "Smooth running speed boost while moving on foot.",
				Callback = function(v) S.move.speedEnabled = v end,
			})
			ClientCtx.Toggles.MoveSpeedBoost = tgSpeed
			tgSpeed:AddKeyPicker("MoveSpeedKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Speed Boost" })

			gbMove:AddSlider("MoveWalkSpeed", {
				Text     = "Run Speed",
				Default  = S.move.walkSpeed,
				Min      = 24,
				Max      = movLimits.safeWalkBoostMax,
				Rounding = 0,
				Suffix   = " st/s",
				Tooltip  = "Capped within safe sprint speed limits.",
				Callback = function(v) S.move.walkSpeed = v end,
			})

			local okDest, initDestList = pcall(Movement.refreshDestinations)
			if not okDest then
				pcall(function() ClientCtx.Diag.error("destinations", initDestList) end)
				initDestList = { "[Quest] Current Objective" }
			end

			local ddDest = gbTravel:AddDropdown("MoveTravelTarget", {
				Text       = "Destination",
				Values     = initDestList,
				Default    = Movement.getTravelTarget(),
				Searchable = true,
				Tooltip    = "Pick your current quest, Black Market broker, shopkeeper, story NPC, or shrine.",
				Callback   = function(v)
					if type(v) == "string" and v ~= "" then
						Movement.setTravelTarget(v)
					end
				end,
			})

			gbTravel:AddDropdown("MoveTravelMode", {
				Text     = "Travel Mode",
				Default  = S.move.travelMode,
				Values   = { "Teleport", "Chain TP", "Fly" },
				Tooltip  = "Teleport jumps within TP Radius Limit (else flies). Chain TP hops in safe steps up to the limit. Fly tweens smoothly.",
				Callback = function(v) S.move.travelMode = v end,
			})

			gbTravel:AddSlider("MoveTeleportMaxDist", {
				Text     = "TP Radius Limit",
				Default  = Movement.getTeleportMaxDist(),
				Min      = 50,
				Max      = 1500,
				Rounding = 0,
				Suffix   = " studs",
				Tooltip  = "Max distance per teleport hop. Beyond this: Teleport flies smoothly, Chain TP chains elevated hops.",
				Callback = function(v) Movement.setTeleportMaxDist(v) end,
			})

			gbTravel:AddSlider("MoveTravelSpeed", {
				Text     = "Travel Speed",
				Default  = Movement.getTravelSpeed(),
				Min      = 30,
				Max      = Movement.getTravelSpeedLimit(),
				Rounding = 0,
				Suffix   = " st/s",
				Tooltip  = "Used for short trips and when Travel Mode is Fly.",
				Callback = function(v) Movement.setTravelSpeed(v) end,
			})

			gbTravel:AddButton({
				Text    = "Go There",
				Tooltip = "Travels to the chosen destination.",
				Func    = function()
					if Movement and type(Movement.startTravel) == "function" then
						Movement.startTravel(Movement.getTravelTarget())
					end
				end,
			})

			gbTravel:AddButton({
				Text    = "Stop",
				Tooltip = "Stops travel immediately and restores normal movement.",
				Func    = function()
					if Movement and type(Movement.stopTravel) == "function" then
						Movement.stopTravel("Stopped")
					end
				end,
			})

			gbTravel:AddButton({
				Text    = "Refresh List",
				Tooltip = "Rescan nearby NPCs, shops, and shrines.",
				Func    = function()
					if Movement and type(Movement.refreshDestinations) == "function" then
						local updated = Movement.refreshDestinations()
						if ddDest and type(ddDest.SetValues) == "function" then
							pcall(ddDest.SetValues, ddDest, updated)
							if ddDest.Value == nil and updated[1] and type(ddDest.SetValue) == "function" then
								pcall(ddDest.SetValue, ddDest, updated[1])
							end
						end
						notify("Destinations Updated", ("Found %d destinations."):format(#updated), 2.5)
					end
				end,
			})

			gbTravel:AddDivider("Travel Status")
			ui.lblTravelStatus = gbTravel:AddLabel("Status: Idle", true)
		end)

		-- ====================================================================
		-- TAB 4: VISUALS (LEFT: QUEST HELPER & BRIGHTNESS | RIGHT: ESP)
		-- ====================================================================
		section("Visuals", function()
			local gbQuest = tabVisuals:AddGroupbox({
				Side        = "Left",
				Name        = "Quest Helper",
				IconName    = "compass",
				
			})
			local gbEsp = tabVisuals:AddGroupbox({
				Side        = "Right",
				Name        = "ESP",
				IconName    = "eye",
				
			})

			local tgQuest = gbQuest:AddToggle("QuestArrowEnabled", {
				Text    = "Quest Arrow",
				Default = false,
				Tooltip = "Points to your active quest or job target.",
				Callback = function(v) S.quest.enabled = v end,
			})
			ClientCtx.Toggles.QuestArrowEnabled = tgQuest
			tgQuest:AddKeyPicker("QuestArrowKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Quest Arrow" })

			gbQuest:AddDropdown("QuestTrackMode", {
				Text    = "Track",
				Default = S.quest.mode,
				Values  = {
					"Active Quest & Mission",
					"Tracked Quest Only",
					"All Active Quests",
					"Nearby Quest Givers",
				},
				Tooltip = "Pick which objectives the arrow tracks.",
				Callback = function(v) S.quest.mode = v end,
			})

			bindGroupedFlags(gbQuest, "QuestDisplay", "Display", S.quest, {
				{ "Footprint Trail", { "showTrail" } },
				{ "Goal Beacon",     { "showBeacon" } },
			}, "Choose which quest markers appear in world.")

			gbQuest:AddDivider("Current Objective")
			ui.lblQuestTarget = gbQuest:AddLabel("Off", true)

			local gbLight = tabVisuals:AddGroupbox({
				Side        = "Left",
				Name        = "Lighting & FPS",
				IconName    = "sun",
				
			})

			gbLight:AddToggle("WorldFullbright", {
				Text    = "Bright Map",
				Default = S.world.fullbright,
				Tooltip = "Makes dark nights, caves, and indoor rooms easy to see.",
				Callback = function(v) S.world.fullbright = v end,
			})

			gbLight:AddToggle("WorldNoFog", {
				Text    = "Clear Fog & Snow",
				Default = S.world.noFog,
				Tooltip = "Removes thick mist, snow haze, and distance fog.",
				Callback = function(v) S.world.noFog = v end,
			})

			gbLight:AddToggle("WorldDisablePostFx", {
				Text    = "Boost FPS (Low Effects)",
				Default = S.world.disablePostFx,
				Tooltip = "Turns off heavy shadows, blur, and glare for smoother FPS.",
				Callback = function(v) S.world.disablePostFx = v end,
			})

			local tgEsp = gbEsp:AddToggle("EspEnabled", {
				Text    = "Show ESP",
				Default = S.esp.enabled,
				Tooltip = "Highlights players, bosses, curses, shops, story NPCs, shrines, and loot.",
				Callback = function(v) S.esp.enabled = v end,
			})
			ClientCtx.Toggles.EspEnabled = tgEsp
			tgEsp:AddKeyPicker("EspKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Show ESP" })

			bindGroupedFlags(gbEsp, "EspCategories", "Show On Screen", S.esp, {
				{ "Players",            { "showPlayers" } },
				{ "Bosses & Sorcerers", { "showBosses" } },
				{ "Curse Spirits",      { "showCurses" } },
				{ "Shops & Story NPCs", { "showNpcs" } },
				{ "Loot & Drops",       { "showLoot" } },
				{ "Shrines",            { "showShrines" } },
			}, "Pick which characters, NPCs, and items show up on screen.")

			bindGroupedFlags(gbEsp, "EspDetails", "Details", S.esp, {
				{ "Corner Box",              { "showBoxes" } },
				{ "Health & Posture Bars",   { "showBars" } },
				{ "Weapon, Grade & Clan",    { "showWeapon" } },
				{ "Counter & Hidden Alerts", { "showAlerts" } },
				{ "Character Glow",          { "showChams" } },
			}, "Customize boxes, bars, and player build info.")

			gbEsp:AddSlider("EspMaxDist", {
				Text     = "Max View Distance",
				Default  = S.esp.maxDistance,
				Min      = 100,
				Max      = 1500,
				Rounding = 0,
				Suffix   = "m",
				Callback = function(v) S.esp.maxDistance = v end,
			})
		end)

		-- ====================================================================
		-- TAB 5A: SETTINGS -> GENERAL
		-- ====================================================================
		section("Settings", function()
			local tabGen = modSettings:AddSubTab("General", "sliders", "Safety, alerts, FPS")
			local gbSafe = tabGen:AddGroupbox({
				Side        = "Left",
				Name        = "Safety & Alerts",
				IconName    = "shield-alert",
				
			})
			local gbPerf = tabGen:AddGroupbox({
				Side        = "Right",
				Name        = "Menu & FPS",
				IconName    = "cpu",
				
			})

			gbSafe:AddToggle("GuardStaff", {
				Text    = "Mod Protection",
				Default = false,
				Tooltip = "Pause or switch servers when a game mod joins.",
				Callback = function(v)
					S.guard.staffGuard = v
					Guards.refreshStaffAction()
				end,
			})

			gbSafe:AddDropdown("GuardStaffAction", {
				Text    = "If Mod Joins",
				Default = S.guard.staffAction,
				Values  = { "Pause", "Notify", "Hop" },
				Callback = function(v)
					S.guard.staffAction = v
					Guards.refreshStaffAction()
				end,
			})

			gbSafe:AddToggle("GuardPermaProtect", {
				Text    = "Protect Perma-Death Slot",
				Default = false,
				Tooltip = "Sky-evade and server hop on low HP (perma-death slots only).",
				Callback = function(v)
					S.guard.permaProtect = v
					if not v and Movement then
						Movement.permaEvading = false
					end
				end,
			})

			gbSafe:AddToggle("GuardAntiAfk", {
				Text    = "Anti-AFK",
				Default = false,
				Tooltip = "Prevents idle kick.",
				Callback = function(v) S.guard.antiAfk = v end,
			})

			gbSafe:AddToggle("GuardAutoStill", {
				Text    = "Auto Answer \"Still there?\"",
				Default = S.guard.autoStill,
				Tooltip = "Answers the game's human check (F6/F7/F8 prompt) after a short pause.",
				Callback = function(v) S.guard.autoStill = v end,
			})

			-- [premium]
			gbSafe:AddToggle("UiAutoReexec", {
				Text    = "Auto Reload on Teleport",
				Default = S.ui.autoReexec,
				Tooltip = "Reloads Fluffy with your settings when switching servers or entering Ranked. Always on for raids.",
				Callback = function(v)
					S.ui.autoReexec = v
					if v and type(ClientCtx.setupAutoReexec) == "function" then
						ClientCtx.setupAutoReexec()
					end
				end,
			})
			-- [/premium]

			gbSafe:AddButton({
				Text = "Switch Server",
				Func = function() Guards.serverHop() end,
			})

			-- [premium]
			gbSafe:AddDivider("Discord Alerts")

			gbSafe:AddToggle("WebhookEnabled", {
				Text    = "Discord Alerts",
				Default = S.webhook.enabled,
				Tooltip = "Sends Discord updates on level ups, grade promotions, boss kills, job completions, and emergency saves.",
				Callback = function(v) S.webhook.enabled = v end,
			})

			gbSafe:AddInput("WebhookUrl", {
				Text        = "Discord Webhook URL",
				Default     = S.webhook.url,
				Placeholder = "https://discord.com/api/webhooks/...",
				Finished    = false,
				AllowEmpty  = true,
				Tooltip     = "Paste your Discord channel webhook link.",
				Callback    = function(v)
					S.webhook.url = tostring(v or "")
				end,
			})

			gbSafe:AddButton({
				Text    = "Send Test Alert",
				Tooltip = "Sends a quick test message to your Discord webhook.",
				Func    = function()
					local prevEn = S.webhook.enabled
					S.webhook.enabled = true
					local okSend = ClientCtx.sendWebhook("Webhook Connected", "Fluffy Calamity alerts are active for this session.", 0xA4D2B0)
					S.webhook.enabled = prevEn
					if okSend then
						notify("Alert Sent", "Check your Discord channel for the test alert.", 3)
					else
						notify("Check Webhook URL", "Paste a valid https://discord.com/api/webhooks/... link first.", 3.5)
					end
				end,
			})
			-- [/premium]

			-- The key stays out of saved configs, people share those
			-- [premium]
			local track = ClientCtx.Trackstat
			if track.ready then
				gbSafe:AddDivider("Trackstat")
				gbSafe:AddToggle("TrackstatOn", {
					Text = "Trackstat", Default = track.on,
					Tooltip = "Shows this account on your own dashboard. Sends your username, level, yen and what the farm is doing, once a minute.",
					Callback = function(v) track.set(v) end,
				})
				gbSafe:AddInput("TrackstatKey", {
					Text = "Trackstat Key", Default = track.key, Placeholder = "flk_...", Finished = true, AllowEmpty = true,
					Tooltip = "Make it on the website after signing in with Discord. Don't share it.",
					Callback = function(v) track.setKey(v) end,
				})
				ui.lblTrackstat = gbSafe:AddLabel("Status: " .. track.state, true)
			end
			-- [/premium]

			gbSafe:AddDivider("Server Status")
			ui.lblStaffStatus = gbSafe:AddLabel("Mod Protection: Clear", true)

			ui.lblProfileInfo = gbPerf:AddLabel("Character: Loading...", true)

			gbPerf:AddToggle("UiHideName", {
				Text    = "Hide My Name",
				Default = false,
				Tooltip = "Hides your username on the menu.",
				Callback = function(v) applyHideName(v) end,
			})

			-- [premium]
			gbPerf:AddToggle("PerfLowPower", {
				Text    = "Background Saver (25 FPS)",
				Default = false,
				Callback = function(v)
					S.perf.lowPower = v
					ClientCtx.applyPerf()
				end,
			})

			gbPerf:AddToggle("PerfUltra", {
				Text    = "Ultra FPS Boost",
				Default = false,
				Tooltip = "For AFK farming. Removes textures, effects, plants and lights, farms and Auto Parry keep working. Rejoin to get them back.",
				Callback = function(v)
					local was = S.perf.ultra
					S.perf.ultra = v
					ClientCtx.FpsBoost.set(v)
					if was and not v then notify("Ultra FPS Boost Off", "Rejoin to get the textures back.", 4) end
				end,
			})

			gbPerf:AddToggle("PerfDisable3d", {
				Text    = "Turn Off 3D Rendering",
				Default = false,
				Tooltip = "Stops drawing the world. Much smoother on a slow PC while you're away.",
				Callback = function(v)
					S.perf.disable3d = v
					ClientCtx.applyPerf()
				end,
			})

			gbPerf:AddSlider("PerfFpsCap", {
				Text     = "FPS Limit (0 = Off)",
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
			-- [/premium]

			gbPerf:AddToggle("SendDiagnostics", {
				Text = "Send Diagnostics", Default = ClientCtx.Diag.enabled,
				Tooltip = "Combat timing, your username and device info, to fix parry timings. No chat, no other players' names.",
				Callback = function(v) ClientCtx.Diag.setEnabled(v) end,
			})
			ClientCtx.Diag.show(gbPerf:AddLabel(ClientCtx.Diag.describe(), true))
			gbPerf:AddButton({
				Text  = "Close Script",
				Risky = true,
				Func  = function() ClientCtx.Unload() end,
			})
		end)

		-- ====================================================================
		-- TAB 5B: SETTINGS -> THEMES & CONFIGS
		-- ====================================================================
		section("Themes & Configs", function()
			local subAppear = modSettings:AddSubTab("Themes & Configs", "palette", "Themes and saved configs")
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
					SaveManager:SetIgnoreIndexes({ "MenuKeybind", "KeybindMenuOpen", "SendDiagnostics", "TrackstatOn", "TrackstatKey" })
					SaveManager:SetFolder("Fluffy/Calamity")
					SaveManager:BuildConfigSection(subAppear, "folder-cog")
				end)
			end
		end)

		ClientCtx.elevateThread()
		-- After a teleport the settings from before it, else the config picked as autoload, else a fresh start
		if SaveManager then
			local ok, err = pcall(function()
				local resumed = getgenv().__FluffyResume and SaveManager:Load("Teleport")
				getgenv().__FluffyResume = nil
				if not resumed then SaveManager:LoadAutoloadConfig() end
			end)
			if not ok then pcall(function() ClientCtx.Diag.error("autoload", err) end) end
		end
		if #failedParts > 0 then
			notify("Menu Incomplete", "These parts didn't load: " .. table.concat(failedParts, ", ") .. ". Close the script and run it again.", 10)
		end

		applyHideName(S.ui.hideName)
		if type(ClientCtx.setupAutoReexec) == "function" then
			ClientCtx.setupAutoReexec()
		end

		-- ====================================================================
		-- LIVE UI HEARTBEAT
		-- ====================================================================
		local lastFooterRight = ""
		local lastPulseState  = ""
		local lastPulseDetail = ""
		local lastBeatClock   = 0
		local function setLbl(lbl, txt)
			if lbl and lbl.Text ~= txt then
				pcall(lbl.SetText, lbl, txt)
			end
		end

		ClientCtx.UIHeartbeatThread = spawnLoop("UIHeartbeat", function()
			if not isAliveEpoch() then return end
			ClientCtx.elevateThread()
			local uiOpen = Library and Library.Toggled == true
			local pingMs = ClientCtx.getPingMs()
			local fpsInt = math.floor(curFps + 0.5)

			pcall(function()
				if uiOpen then
					local logTbl = ParryEngine.CombatLog
					local st = logTbl.stats
					local qteTotal = Minigames.stats.clashSolved + Minigames.stats.veilSolved + Minigames.stats.momentumSolved
					setLbl(ui.lblCombatStats, ("Parry: %d · Dodge: %d · Block: %d · Hit: %d (Miss: %d) · Clash: %d"):format(
						st.parry, st.perfectDodge, st.block, st.hit + st.guardbreak, st.unhandledHit or 0, qteTotal
					))
					setLbl(ui.lblLastEvent, ("Last: %s (%d logs)"):format(
						tostring(ParryEngine.lastHudSummary or "Idle"),
						#(logTbl.logs or {})
					))

					-- [premium]
					setLbl(ui.lblKaitun, "Status: " .. ClientCtx.Kaitun.line())
					-- [/premium]
					-- [premium]
					setLbl(ui.lblTrackstat, "Status: " .. ClientCtx.Trackstat.state)
					-- [/premium]
					-- [premium]
					if InstaKill then
						setLbl(ui.lblInstaKillStatus, "Status: " .. tostring(InstaKill.status or "Off"))
					end
					-- [/premium]

					if Automation then
						setLbl(ui.lblFarmStatus, "Status: " .. tostring(Automation.status or "Idle"))
						setLbl(ui.lblQueueNote, "Queue: " .. tostring(Automation.queueNote or "Idle"))
						setLbl(ui.lblJobStatus, tostring(Automation.jobSummary or "No active job"))
						local side = ClientCtx.SideQuests
						setLbl(ui.lblXpRate, ("XP: %d earned · %dk per hour · %d quests"):format(side.xp, math.floor(side.xpPerHour() / 1000 + 0.5), side.done))
						-- [premium]
						setLbl(ui.lblReroll, "Status: " .. ClientCtx.RerollFarm.status)
						-- [/premium]
						-- [premium]
						setLbl(ui.lblRaidStatus, "Status: " .. tostring(Automation.raidSummary or "Outside raid"))
						-- [/premium]
						local ast = Automation.stats
						setLbl(ui.lblFarmStats, ("Session: %d Kills · %d Jobs · %d Loot · %d Pts"):format(
							ast.kills or 0, ast.missions or 0, ast.loots or 0, ast.statsSpent or 0
						))
					end
					-- [premium]
					if Movement and type(Movement.getBossStatuses) == "function" then
						task.spawn(pcall, Movement.getBossStatuses, false) -- it calls into the game, see section()
						ClientCtx.elevateThread()
						setLbl(ui.lblBossTimers, tostring(Movement.bossSummary or "Checking timers..."))
						setLbl(ui.lblBossBoard, tostring(Movement.bossDetailLines or "Scanning..."))
					end
					-- [/premium]
					setLbl(ui.lblStatPoints, ("Unspent Points: %d (Cap %d)"):format(
						tonumber(LocalPlayer:GetAttribute("InvestmentPoints")) or 0,
						tonumber(LocalPlayer:GetAttribute("StatCap")) or 100
					))

					if S.quest.enabled then
						setLbl(ui.lblQuestTarget, tostring(ClientCtx.QuestState and ClientCtx.QuestState.summary or "Scanning..."))
					else
						setLbl(ui.lblQuestTarget, "Off")
					end

					if ui.lblTravelStatus and Movement and type(Movement.getTravelStatus) == "function" then
						setLbl(ui.lblTravelStatus, "Status: " .. tostring(Movement.getTravelStatus()))
					end

					local staffNames = {}
					for _, label in pairs(ClientCtx.ActiveStaff) do
						staffNames[#staffNames + 1] = label
					end
					if #staffNames == 0 then
						setLbl(ui.lblStaffStatus, "Mod Protection: Clear")
					else
						setLbl(ui.lblStaffStatus, ("Moderator in Server: %s"):format(table.concat(staffNames, ", ")))
					end

					local clan = tostring(LocalPlayer:GetAttribute("Clan") or "-")
					local lv = tostring(LocalPlayer:GetAttribute("Level") or 1)
					local grade = tostring(LocalPlayer:GetAttribute("Grade") or "-")
					local myChar = LocalPlayer.Character
					local wpn = myChar and tostring(myChar:GetAttribute("Weapon") or "Fist") or "-"
					setLbl(ui.lblProfileInfo, ("Lv.%s · %s · %s · %s"):format(lv, clan, grade, wpn))

					local footerStr = ("%s · %dfps · %dms"):format(versionBadge, fpsInt, pingMs)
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
					-- [premium]
					if S.farm.instaKill then activeTags[#activeTags + 1] = "InstaKill" end
					-- [/premium]
					if S.farm.enabled then
						activeTags[#activeTags + 1] = "Queue"
					else
						if S.farm.autoBoss then activeTags[#activeTags + 1] = "Boss" end
						if S.farm.autoRaid then activeTags[#activeTags + 1] = "Raid" end
						if S.farm.autoPhoneJobs then activeTags[#activeTags + 1] = "Jobs" end
						if S.farm.autoClanQuests then activeTags[#activeTags + 1] = "Quests" end
						if S.farm.autoHeavenly then activeTags[#activeTags + 1] = "Heavenly" end
					end
					if S.qte.autoClash or S.qte.autoVeilChant or S.qte.autoMomentum then
						activeTags[#activeTags + 1] = "Clash"
					end
					if Movement and Movement.isTraveling and Movement.isTraveling() then
						activeTags[#activeTags + 1] = "Travel"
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
		pcall(function() ClientCtx.Diag.error("menu", errUI) end)
	end
end)() end
