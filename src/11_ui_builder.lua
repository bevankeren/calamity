-- ============================================================================
-- FLUFFY (CALAMITY) — 11 HUMANIZED MINIMALIST UI BUILDER (5 TABS, ZERO BLOAT)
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

		local versionBadge = "v" .. tostring(S.version)
		local brandLogo    = type(ClientCtx.resolveBrandLogo) == "function" and ClientCtx.resolveBrandLogo(false) or nil

		local Window = Library:CreateWindow({
			Title                  = "Fluffy",
			Icon                   = brandLogo,
			IconSize               = UDim2.fromOffset(22, 22),
			Version                = "Calamity",
			TabLayout              = "Top",
			IconRail               = true,
			ExpandIconRail         = true,
			ModuleAccents          = true,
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
			Size                   = UDim2.fromOffset(860, 505),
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

		-- ====================================================================
		-- 5 CLEAN TOP-LEVEL TABS (COMBAT · AUTOMATION · MOVEMENT · VISUALS · SETTINGS)
		-- ====================================================================
		local tabCombat   = Window:AddTab({ Name = "Combat",     Icon = "swords",     Description = "Auto parry, insta kill & clash helpers" })
		local modAuto     = Window:AddTab({ Name = "Automation", Icon = "bot",        Description = "Priority queue, boss farm, raids, jobs & stat upgrades" })
		local tabMovement = Window:AddTab({ Name = "Movement",   Icon = "navigation", Description = "Safe flight, noclip, speed boost & fast travel" })
		local tabVisuals  = Window:AddTab({ Name = "Visuals",    Icon = "eye",        Description = "Quest arrow, player/enemy ESP & map brightness" })
		local modSettings = Window:AddTab({ Name = "Settings",   Icon = "settings",   Description = "Safety, Discord alerts, themes & saved configs" })

		-- ====================================================================
		-- TAB 1: COMBAT (LEFT: AUTO PARRY | RIGHT: AUTO MINIGAMES & COMBAT LOG)
		-- ====================================================================
		do
			local gbParry = tabCombat:AddGroupbox({
				Side        = "Left",
				Name        = "Auto Parry",
				IconName    = "shield",
				Description = "Automatic parry, unblockable roll, feint & ranged defense",
			})
			local gbInsta = tabCombat:AddGroupbox({
				Side        = "Right",
				Name        = "Insta Kill",
				IconName    = "skull",
				Description = "Instantly finishes nearby damaged enemies (PvE)",
			})
			local gbQte = tabCombat:AddGroupbox({
				Side        = "Right",
				Name        = "Auto Minigames",
				IconName    = "zap",
				Description = "Win clashes, barrier chants & timed skill prompts",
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

			local tgInsta = gbInsta:AddToggle("InstaKillEnabled", {
				Text    = "Insta Kill",
				Default = S.farm.instaKill,
				Tooltip = "Finishes nearby damaged enemies automatically. Nearby enemies glow green when ready to claim, or red until you move closer / hit them.",
				Callback = function(v)
					S.farm.instaKill = v
					if not v and InstaKill and type(InstaKill.reset) == "function" then
						InstaKill.reset()
					end
				end,
			})
			ClientCtx.Toggles.InstaKillEnabled = tgInsta
			tgInsta:AddKeyPicker("InstaKillKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Insta Kill" })

			gbInsta:AddSlider("InstaKillThreshold", {
				Text     = "HP Threshold",
				Default  = S.farm.instaKillThreshold,
				Min      = 5,
				Max      = 100,
				Rounding = 0,
				Suffix   = "%",
				Tooltip  = "Enemy HP percentage where Insta Kill finishes them off (bosses always require at least one hit for drop credit).",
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

			local gbLog = tabCombat:AddGroupbox({
				Side        = "Right",
				Name        = "Combat Log",
				IconName    = "activity",
				Description = "Session parry counter & combat log export",
			})

			ui.lblCombatStats = gbLog:AddLabel("Parry: 0 · Dodge: 0 · Block: 0 · Hit: 0", true)
			ui.lblLastEvent   = gbLog:AddLabel("Last: Idle — Ready", true)

			gbLog:AddButton({
				Text    = "Copy Combat Log",
				Tooltip = "Copies your current session combat log to clipboard.",
				Func    = function()
					local jsonStr, meta = ParryEngine.exportCombatLog(false)
					if jsonStr and meta and meta.copied then
						notify("Combat Log Copied", ("Copied %d log entries to clipboard."):format(meta.count or 0), 3)
					elseif jsonStr then
						notify("Clipboard Unavailable", "Use Save Log to File on this executor.", 3.5)
					else
						notify("Copy Failed", "Could not export combat log.", 3)
					end
				end,
			})

			gbLog:AddButton({
				Text    = "Save Log to File",
				Tooltip = "Saves your combat log into your workspace folder.",
				Func    = function()
					local jsonStr, meta = ParryEngine.exportCombatLog(true)
					if jsonStr and meta and meta.savedFile then
						notify("Combat Log Saved", ("Saved %d entries to file."):format(meta.count or 0), 3.5)
					elseif jsonStr and meta and meta.copied then
						notify("Combat Log Copied", "File write unavailable — copied to clipboard instead.", 3.5)
					else
						notify("Save Failed", "Could not write combat log file.", 3)
					end
				end,
			})

			gbLog:AddButton({
				Text    = "Clear Log",
				Tooltip = "Resets your session parry counter and log history.",
				Func    = function()
					ParryEngine.resetCombatLog()
					ParryEngine.lastHudSummary = "Idle — Log cleared"
					notify("Log Cleared", "Session counters and combat log reset.", 2.5)
				end,
			})
		end

		-- ====================================================================
		-- TAB 2: AUTOMATION (5 MODULAR SUB-TABS: PRIORITY QUEUE · BOSSES · RAIDS · JOBS · STATS)
		-- ====================================================================
		do
			local PRIORITY_OPTIONS = {
				"Boss Farm",
				"Phone Jobs",
				"Raids",
				"Wanted Bounties",
				"Clan & Quests",
				"Cursed Grounds",
				"Nearby Enemies",
				"None",
			}

			-- 2A. PRIORITY QUEUE
			local subQueue = modAuto:AddSubTab("Priority Queue", "list-ordered", "Run activities in order — automatically falls through while bosses are on cooldown")
			local gbQueue = subQueue:AddGroupbox({
				Side        = "Left",
				Name        = "Auto Farm & Order",
				IconName    = "flame",
				Description = "Runs top available priority first, then switches back when cooldowns finish",
			})
			local gbCombat = subQueue:AddGroupbox({
				Side        = "Right",
				Name        = "Combat & Live Progress",
				IconName    = "crosshair",
				Description = "Positioning style, skill weave & live queue readout",
			})

			local function syncFarmStopCleanup()
				local anyOn = (Automation and type(Automation.isFarmRunning) == "function" and Automation.isFarmRunning())
					or S.farm.enabled or S.farm.autoBoss or S.farm.autoRaid or S.farm.autoPhoneJobs or S.farm.autoClanQuests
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

			gbCombat:AddDropdown("FarmCombatStyle", {
				Text    = "Combat Style",
				Default = S.farm.style,
				Values  = { "Stay Behind", "Stay Below", "Hover Above", "Circle Around" },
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
				Tooltip  = "Preferred spacing or vertical offset from your target.",
				Callback = function(v) S.farm.distance = v end,
			})

			gbCombat:AddToggle("FarmLowHpSafe", {
				Text    = "Safe Retreat on Low HP",
				Default = S.farm.lowHpSafe == true,
				Tooltip = "Flies safely above combat and bandages when your HP drops under 25% until you recover above 55%. Off by default.",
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
			local subBoss = modAuto:AddSubTab("Boss Farm", "skull", "Choose target bosses & live spawn/reward cooldowns")
			local gbBossCfg = subBoss:AddGroupbox({
				Side        = "Left",
				Name        = "Boss Selection",
				IconName    = "target",
				Description = "Dedicated boss farming — runs directly without needing Priority Queue",
			})
			local gbBossLive = subBoss:AddGroupbox({
				Side        = "Right",
				Name        = "Live Boss Timers",
				IconName    = "clock",
				Description = "Real-time spawn & reward cooldowns across the server",
			})

			local tgAutoBoss = gbBossCfg:AddToggle("FarmAutoBoss", {
				Text    = "Auto Boss Farm",
				Default = S.farm.autoBoss == true,
				Tooltip = "Farms your selected bosses directly without needing Priority Queue enabled.",
				Callback = function(v)
					S.farm.autoBoss = v
					if not v then syncFarmStopCleanup() end
				end,
			})
			ClientCtx.Toggles.FarmAutoBoss = tgAutoBoss
			tgAutoBoss:AddKeyPicker("AutoBossKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Auto Boss Farm" })

			bindBooleanMap(gbBossCfg, "FarmBossTargets", "Target Bosses", S.farm.bossTargets, {
				"Choso",
				"Naoya Zenin",
				"Jogo",
				"Hanami",
				"Toji Fushiguro",
				"Yuta Okkotsu",
			}, "Select which bosses Boss Farm hunts. Unchecked bosses are skipped.")

			gbBossCfg:AddToggle("FarmBossSkipRewardCd", {
				Text    = "Skip Bosses on Reward Cooldown",
				Default = S.farm.bossSkipRewardCd ~= false,
				Tooltip = "Skips bosses whose reward cooldown is still ticking so Priority Queue moves on to your next activity.",
				Callback = function(v) S.farm.bossSkipRewardCd = v end,
			})

			ui.lblBossTimers = gbBossLive:AddLabel("Bosses: Checking timers...", true)
			gbBossLive:AddDivider("Per-Boss Status")
			ui.lblBossBoard  = gbBossLive:AddLabel("Scanning bosses...", true)

			-- 2C. RAIDS
			local subRaid = modAuto:AddSubTab("Raids", "swords", "Automatic wave raid arena & grade selection")
			local gbRaidCfg = subRaid:AddGroupbox({
				Side        = "Left",
				Name        = "Raid Setup",
				IconName    = "swords",
				Description = "Dedicated wave raids — runs directly without needing Priority Queue",
			})
			local gbRaidLive = subRaid:AddGroupbox({
				Side        = "Right",
				Name        = "Raid Status",
				IconName    = "activity",
				Description = "Live raid wave & readiness readout",
			})

			local tgAutoRaid = gbRaidCfg:AddToggle("FarmAutoRaid", {
				Text    = "Auto Raid",
				Default = S.farm.autoRaid == true,
				Tooltip = "Enters and clears your chosen raid arena directly without needing Priority Queue enabled.",
				Callback = function(v)
					S.farm.autoRaid = v
					if not v then syncFarmStopCleanup() end
				end,
			})
			ClientCtx.Toggles.FarmAutoRaid = tgAutoRaid
			tgAutoRaid:AddKeyPicker("AutoRaidKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Auto Raid" })

			gbRaidCfg:AddToggle("FarmRaidAutoSkip", {
				Text    = "Auto Skip Wave",
				Default = S.farm.raidAutoSkip ~= false,
				Tooltip = "Automatically votes to skip the rest timer between Raid waves (works even if Auto Raid is off).",
				Callback = function(v) S.farm.raidAutoSkip = v end,
			})

			gbRaidCfg:AddDropdown("FarmRaidArena", {
				Text    = "Raid Location",
				Default = S.farm.raidArena,
				Values  = { "Disciplinary Pit (Endless)", "Cursed Warehouse", "Ton Room" },
				Tooltip = "Which wave arena to enter when Raids runs (Ton Room requires Level 40+).",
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
				Tooltip = "Auto Match picks the safest difficulty for your current level and stats.",
				Callback = function(v) S.farm.raidGrade = v end,
			})

			ui.lblRaidStatus = gbRaidLive:AddLabel("Status: Outside raid", true)

			-- 2D. JOBS & QUESTS
			local subJobs = modAuto:AddSubTab("Jobs & Quests", "phone", "Phone missions, pickup car boarding, clan work & story quests")
			local gbJobsCfg = subJobs:AddGroupbox({
				Side        = "Left",
				Name        = "Mission & Quest Options",
				IconName    = "phone-call",
				Description = "Dedicated Phone Jobs & Clan/Story farming — runs directly without Priority Queue",
			})
			local gbJobsLive = subJobs:AddGroupbox({
				Side        = "Right",
				Name        = "Current Job & Ride",
				IconName    = "car",
				Description = "Live phone status, pickup ride & active mission objective",
			})

			local tgAutoJobs = gbJobsCfg:AddToggle("FarmAutoPhoneJobs", {
				Text    = "Auto Phone Jobs",
				Default = S.farm.autoPhoneJobs == true,
				Tooltip = "Clocks in, answers calls, boards your pickup car, takes lifts/doors into boss rooms, and completes phone jobs directly without Priority Queue.",
				Callback = function(v)
					S.farm.autoPhoneJobs = v
					if not v then syncFarmStopCleanup() end
				end,
			})
			ClientCtx.Toggles.FarmAutoPhoneJobs = tgAutoJobs
			tgAutoJobs:AddKeyPicker("AutoJobsKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Auto Phone Jobs" })

			local tgAutoQuests = gbJobsCfg:AddToggle("FarmAutoClanQuests", {
				Text    = "Auto Clan & Quests",
				Default = S.farm.autoClanQuests == true,
				Tooltip = "Completes active Clan Work trails and Story Quests directly without Priority Queue.",
				Callback = function(v)
					S.farm.autoClanQuests = v
					if not v then syncFarmStopCleanup() end
				end,
			})
			ClientCtx.Toggles.FarmAutoClanQuests = tgAutoQuests

			gbJobsCfg:AddDivider("Job Preferences")

			gbJobsCfg:AddToggle("FarmJobWaitEnemies", {
				Text    = "Fight Nearby While Waiting for Call",
				Default = S.farm.jobWaitEnemies ~= false,
				Tooltip = "Clears nearby enemies while clocked in waiting for your next phone call (stops immediately once your ride spawns).",
				Callback = function(v) S.farm.jobWaitEnemies = v end,
			})

			gbJobsCfg:AddToggle("FarmJobIncludeClan", {
				Text    = "Include Clan Work",
				Default = S.farm.jobIncludeClan ~= false,
				Tooltip = "Completes active Clan Work trails and objectives when Clan & Quests runs.",
				Callback = function(v) S.farm.jobIncludeClan = v end,
			})

			gbJobsCfg:AddToggle("FarmJobIncludeStory", {
				Text    = "Include Story Quests",
				Default = S.farm.jobIncludeStory ~= false,
				Tooltip = "Follows your active Story Quest pins, search spots, and Grade Trials when Clan & Quests runs.",
				Callback = function(v) S.farm.jobIncludeStory = v end,
			})

			ui.lblJobStatus = gbJobsLive:AddLabel("Clocked out — no active job", true)
			gbJobsLive:AddDivider("Built-In Handling")
			gbJobsLive:AddLabel("Automatically answers calls, boards your pickup car, uses lifts & mission doors, enters final boss rooms, talks to witnesses, carries objectives to exit, and avoids hurting civilians.", true)

			-- 2E. STATS & SHRINES
			local subStats = modAuto:AddSubTab("Stats & Shrines", "award", "Automatic Shrine stat spending & 1-click Shrine unlocker")
			local gbStatCfg = subStats:AddGroupbox({
				Side        = "Left",
				Name        = "Stat Upgrades",
				IconName    = "award",
				Description = "Visits a Shrine out of combat to spend your stat points",
			})
			local gbShrineUtil = subStats:AddGroupbox({
				Side        = "Right",
				Name        = "Shrines & Points",
				IconName    = "sparkles",
				Description = "Unspent stat points & fast-travel Shrine discovery",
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
		end

		-- ====================================================================
		-- TAB 3: MOVEMENT (LEFT: FLIGHT & SPEED | RIGHT: FAST TRAVEL)
		-- ====================================================================
		do
			local movLimits = AC_LIMITS.movement
			local gbMove = tabMovement:AddGroupbox({
				Side        = "Left",
				Name        = "Flight & Speed",
				IconName    = "wind",
				Description = "Smooth flight, noclip & sprint boost within safe game speeds",
			})
			local gbTravel = tabMovement:AddGroupbox({
				Side        = "Right",
				Name        = "Fast Travel",
				IconName    = "map-pin",
				Description = "Smooth travel to quests, shops, story NPCs & shrines",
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

			local initDestList = (Movement and type(Movement.refreshDestinations) == "function")
				and Movement.refreshDestinations()
				or { "[Quest] Current Objective" }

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

			gbTravel:AddSlider("MoveTravelSpeed", {
				Text     = "Travel Speed",
				Default  = Movement.getTravelSpeed(),
				Min      = 30,
				Max      = Movement.getTravelSpeedLimit(),
				Rounding = 0,
				Suffix   = " st/s",
				Tooltip  = "Travel speed kept safely inside normal flight limits.",
				Callback = function(v) Movement.setTravelSpeed(v) end,
			})

			gbTravel:AddButton({
				Text    = "Go There",
				Tooltip = "Starts smooth automatic travel to your chosen destination.",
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
				Tooltip = "Rescans nearby story NPCs, shops, townsfolk, and shrines.",
				Func    = function()
					if Movement and type(Movement.refreshDestinations) == "function" then
						local updated = Movement.refreshDestinations()
						if ddDest and type(ddDest.SetValues) == "function" then
							pcall(ddDest.SetValues, ddDest, updated)
							if ddDest.Value == nil and updated[1] and type(ddDest.SetValue) == "function" then
								pcall(ddDest.SetValue, ddDest, updated[1])
							end
						end
						notify("Destinations Updated", ("Found %d world destinations."):format(#updated), 2.5)
					end
				end,
			})

			gbTravel:AddButton({
				Text    = "Unlock All Shrines",
				Tooltip = "Visits every undiscovered Shrine once out of combat to unlock in-game Shrine travel.",
				Func    = function()
					if Automation and type(Automation.unlockAllShrines) == "function" then
						Automation.unlockAllShrines()
					end
				end,
			})

			gbTravel:AddDivider("Travel Status")
			ui.lblTravelStatus = gbTravel:AddLabel("Status: Idle", true)
		end

		-- ====================================================================
		-- TAB 4: VISUALS (LEFT: QUEST HELPER & BRIGHTNESS | RIGHT: ESP)
		-- ====================================================================
		do
			local gbQuest = tabVisuals:AddGroupbox({
				Side        = "Left",
				Name        = "Quest Helper",
				IconName    = "compass",
				Description = "On-screen quest arrow, footprint trail & goal beacon",
			})
			local gbEsp = tabVisuals:AddGroupbox({
				Side        = "Right",
				Name        = "ESP",
				IconName    = "eye",
				Description = "Clean player, boss, curse, shop & loot highlights",
			})

			local tgQuest = gbQuest:AddToggle("QuestArrowEnabled", {
				Text    = "Quest Arrow",
				Default = S.quest.enabled,
				Tooltip = "Points straight to your active quest, clue trail, search spot, or job target.",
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
				Tooltip = "Choose whether the arrow guides you to your current objective, all active quests, or nearby quest givers.",
				Callback = function(v) S.quest.mode = v end,
			})

			gbQuest:AddToggle("QuestShowTrail", {
				Text    = "Show Footprint Trail",
				Default = S.quest.showTrail,
				Tooltip = "Highlights footprint and clue steps along the ground.",
				Callback = function(v) S.quest.showTrail = v end,
			})

			gbQuest:AddToggle("QuestShowBeacon", {
				Text    = "Show Goal Beacon",
				Default = S.quest.showBeacon,
				Tooltip = "Places a clean light beam at your destination.",
				Callback = function(v) S.quest.showBeacon = v end,
			})

			gbQuest:AddDivider("Current Objective")
			ui.lblQuestTarget = gbQuest:AddLabel("Turn on Quest Arrow to track objectives", true)

			local gbLight = tabVisuals:AddGroupbox({
				Side        = "Left",
				Name        = "Map Brightness & FPS",
				IconName    = "sun",
				Description = "Brighten dark areas, clear fog & boost framerate",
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
		end

		-- ====================================================================
		-- TAB 5A: SETTINGS -> GENERAL
		-- ====================================================================
		do
			local tabGen = modSettings:AddSubTab("General", "sliders", "Safety, perma-life guard, Discord alerts & FPS")
			local gbSafe = tabGen:AddGroupbox({
				Side        = "Left",
				Name        = "Safety & Session",
				IconName    = "shield-alert",
				Description = "Mod protection, perma-life safety & Discord alerts",
			})
			local gbPerf = tabGen:AddGroupbox({
				Side        = "Right",
				Name        = "Menu & FPS",
				IconName    = "cpu",
				Description = "Name privacy, FPS cap & clean close",
			})

			gbSafe:AddToggle("GuardStaff", {
				Text    = "Mod Protection",
				Default = S.guard.staffGuard,
				Tooltip = "Automatically pauses or switches servers if a game moderator joins.",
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
				Default = S.guard.permaProtect == true,
				Tooltip = "OFF by default. For non-infinite Perma-Death slots only: evades upward in combat when critically low HP and switches servers once combat clears (disabled inside Raids).",
				Callback = function(v)
					S.guard.permaProtect = v
					if not v and Movement then
						Movement.permaEvading = false
					end
				end,
			})

			gbSafe:AddToggle("GuardAntiAfk", {
				Text    = "Anti-AFK",
				Default = S.guard.antiAfk,
				Tooltip = "Keeps you from getting kicked while idle.",
				Callback = function(v) S.guard.antiAfk = v end,
			})

			gbSafe:AddToggle("UiAutoReexec", {
				Text    = "Auto Reload on Teleport",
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

			gbSafe:AddDivider("Server Status")
			ui.lblStaffStatus = gbSafe:AddLabel("Mod Protection: Clear", true)

			ui.lblProfileInfo = gbPerf:AddLabel("Character: Loading...", true)

			gbPerf:AddToggle("UiHideName", {
				Text    = "Hide My Name",
				Default = S.ui.hideName,
				Tooltip = "Hides your Roblox username and display name on the menu.",
				Callback = function(v) applyHideName(v) end,
			})

			gbPerf:AddToggle("UiShowIsland", {
				Text    = "Show Top Bar When Minimized",
				Default = S.ui.showIsland,
				Callback = function(v) applyIslandVisibility(v) end,
			})

			gbPerf:AddToggle("PerfLowPower", {
				Text    = "Background Saver (25 FPS)",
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
				Text  = "Close Script",
				Risky = true,
				Func  = function() ClientCtx.Unload() end,
			})
		end

		-- ====================================================================
		-- TAB 5B: SETTINGS -> THEMES & CONFIGS
		-- ====================================================================
		do
			local subAppear = modSettings:AddSubTab("Themes & Configs", "palette", "Custom color themes & saved configs")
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

					if InstaKill then
						setLbl(ui.lblInstaKillStatus, "Status: " .. tostring(InstaKill.status or "Off"))
					end

					if Automation then
						setLbl(ui.lblFarmStatus, "Status: " .. tostring(Automation.status or "Idle"))
						setLbl(ui.lblQueueNote, "Queue: " .. tostring(Automation.queueNote or "Idle"))
						setLbl(ui.lblJobStatus, tostring(Automation.jobSummary or "Clocked out — no active job"))
						setLbl(ui.lblRaidStatus, "Status: " .. tostring(Automation.raidSummary or "Outside raid"))
						local ast = Automation.stats
						setLbl(ui.lblFarmStats, ("Session: %d Kills · %d Jobs · %d Loot · %d Pts"):format(
							ast.kills or 0, ast.missions or 0, ast.loots or 0, ast.statsSpent or 0
						))
					end
					if Movement and type(Movement.getBossStatuses) == "function" then
						Movement.getBossStatuses(false)
						setLbl(ui.lblBossTimers, tostring(Movement.bossSummary or "Bosses: Checking timers..."))
						setLbl(ui.lblBossBoard, tostring(Movement.bossDetailLines or "Scanning bosses..."))
					end
					setLbl(ui.lblStatPoints, ("Unspent Points: %d (Cap %d)"):format(
						tonumber(LocalPlayer:GetAttribute("InvestmentPoints")) or 0,
						tonumber(LocalPlayer:GetAttribute("StatCap")) or 100
					))

					if S.quest.enabled then
						setLbl(ui.lblQuestTarget, tostring(ClientCtx.QuestState and ClientCtx.QuestState.summary or "Scanning..."))
					else
						setLbl(ui.lblQuestTarget, "Turn on Quest Arrow to track objectives")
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
					setLbl(ui.lblProfileInfo, ("Lv.%s · %s · Grade %s · %s"):format(lv, clan, grade, wpn))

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
					if S.farm.instaKill then activeTags[#activeTags + 1] = "InstaKill" end
					if S.farm.enabled then
						activeTags[#activeTags + 1] = "Queue"
					else
						if S.farm.autoBoss then activeTags[#activeTags + 1] = "Boss" end
						if S.farm.autoRaid then activeTags[#activeTags + 1] = "Raid" end
						if S.farm.autoPhoneJobs then activeTags[#activeTags + 1] = "Jobs" end
						if S.farm.autoClanQuests then activeTags[#activeTags + 1] = "Quests" end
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
	end
end)() end
