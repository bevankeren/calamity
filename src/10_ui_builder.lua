-- ============================================================================
-- FLUFFY (CALAMITY) — 10 UI BUILDER (BEVERLYLIB OBSIDIAN-PLATINUM)
-- ============================================================================
do (function()
	_G.__ClientPreUIId = type(getthreadidentity) == "function" and getthreadidentity() or -1
	if type(setthreadidentity) == "function" then
		pcall(setthreadidentity, 8)
	end
	_G.__ClientUIErr = nil

	local okUI, errUI = xpcall(function()
		local Library        = ClientCtx.Library
		local ThemeManager   = ClientCtx.ThemeManager
		local SaveManager    = ClientCtx.SaveManager
		local GameAdapter    = ClientCtx.GameAdapter
		local ParryEngine    = ClientCtx.ParryEngine
		local Minigames      = ClientCtx.Minigames
		local Guards         = ClientCtx.Guards
		local AnimCatalog    = ClientCtx.AnimCatalog
		local ReplicatorCat  = ClientCtx.ReplicatorCatalog
		local notify         = ClientCtx.notify

		-- Count catalog entries for live status badge
		local attackAnimCount, counterAnimCount, nonThreatAnimCount, replSpecCount = 0, 0, 0, 0
		for _ in pairs(AnimCatalog.ATTACKS) do attackAnimCount = attackAnimCount + 1 end
		for _ in pairs(AnimCatalog.COUNTER_STANCES) do counterAnimCount = counterAnimCount + 1 end
		for _ in pairs(AnimCatalog.NON_THREATS) do nonThreatAnimCount = nonThreatAnimCount + 1 end
		for _ in pairs(ReplicatorCat.SPECS) do replSpecCount = replSpecCount + 1 end
		ClientCtx.CatalogMetrics = {
			attackAnims    = attackAnimCount,
			counterAnims   = counterAnimCount,
			nonThreatAnims = nonThreatAnimCount,
			replicators    = replSpecCount,
		}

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
			Size                   = UDim2.fromOffset(880, 515),
			SideTabsWidth          = 180,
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

		-- Hide Username helper for clean streaming / screenshots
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

		-- Island Pill visibility helper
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

		local function bindFlags(box, id, text, targetTbl, specs, tooltip)
			local values, defaults = {}, {}
			for _, sp in ipairs(specs) do
				local label, field = sp[1], sp[2]
				table.insert(values, label)
				if targetTbl[field] == true then table.insert(defaults, label) end
			end
			local ready = false
			local opt = box:AddDropdown(id, {
				Text = text, Values = values, Default = defaults, Multi = true, AllowNull = true, Tooltip = tooltip,
				Callback = function(selected)
					if not ready then return end
					local sel = type(selected) == "table" and selected or {}
					for _, sp in ipairs(specs) do
						targetTbl[sp[2]] = (sel[sp[1]] == true)
					end
				end,
			})
			ready = true
			return opt
		end

		local ui = {}

		-- ====================================================================
		-- ICON RAIL MODULES
		-- ====================================================================
		local modCombat   = Window:AddTab({ Name = "Combat",   Icon = "shield",   Description = "Auto-Parry, Projectile/Skill Defense, QTEs & Telemetry" })
		local modSafety   = Window:AddTab({ Name = "Safety",   Icon = "eye",      Description = "Staff Guard, Combat Info ESP & Counter/HR Tags" })
		local modSettings = Window:AddTab({ Name = "Settings", Icon = "settings", Description = "Interface, Low-Power, Themes & Saved Configs" })

		-- ====================================================================
		-- 1A. COMBAT -> AUTO PARRY & SKILL DEFENSE
		-- ====================================================================
		do
			local tab = modCombat:AddSubTab("Auto Parry", "shield", "Zero-hook M1, Skill, 3D Projectile, Beam & Unparryable Defense")
			local gbL = tab:AddGroupbox({ Side = "Left",  Name = "Auto Parry Core",     IconName = "shield",    Description = "Edge-triggered Perfect Parry & Directional Roll Dodge" })
			local gbR = tab:AddGroupbox({ Side = "Right", Name = "Calibration & Rules", IconName = "crosshair", Description = "Ping compensation, hitbox margin & target filters" })

			local tgParry = gbL:AddToggle("ParryEnabled", {
				Text = "Enable Auto Parry", Default = S.parry.enabled,
				Tooltip = "Zero-hook dual-channel defense across all 258 attack animations & VisualPacket projectiles/skills.",
				Callback = function(v)
					S.parry.enabled = v
					if not v then
						GameAdapter.releaseBlock("toggle_off")
						ClientCtx.HitboxMath.clearVisualizer()
					end
				end,
			})
			ClientCtx.Toggles.ParryEnabled = tgParry
			tgParry:AddKeyPicker("ParryKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Auto Parry" })

			gbL:AddDropdown("ParryMode", {
				Text = "Defense Mode",
				Default = S.parry.mode,
				Values = { "Smart (Parry+Dodge)", "Parry Only", "Dodge Only" },
				Tooltip = "Smart parries blockable attacks & rolls unparryables/grabs (Piercing Blood, WCS, Hollow Purple, Rika Crush) or when Block is on cooldown.",
				Callback = function(v) S.parry.mode = v end,
			})

			gbL:AddSlider("ParryChance", {
				Text = "Parry Chance",
				Default = S.parry.parryChance, Min = 1, Max = 100, Rounding = 0, Suffix = "%",
				Tooltip = "Per-threat activation probability (1-100%) for legit PvP humanization.",
				Callback = function(v) S.parry.parryChance = v end,
			})

			gbL:AddToggle("ParryPerfect", {
				Text = "Aim Perfect Parry (100ms)", Default = S.parry.aimPerfectParry,
				Tooltip = "Targets Guard.Knobs.PerfectWindow (first 100ms) to shatter attacker guard immediately.",
				Callback = function(v) S.parry.aimPerfectParry = v end,
			})

			gbL:AddToggle("ParryCancelFeint", {
				Text = "Drop Guard on Enemy Feint", Default = S.parry.cancelOnFeint,
				Tooltip = "Releases Block immediately on Combat/Feint or ability cancel to avoid Riposte (ks_counter) miss lockouts.",
				Callback = function(v) S.parry.cancelOnFeint = v end,
			})

			gbL:AddToggle("ParryFeintOwn", {
				Text = "Auto-Feint Own Swing (M2)", Default = S.parry.feintOwnSwing,
				Tooltip = "Taps M2 to cancel your own M1/Critical windup right before an incoming lethal hit.",
				Callback = function(v) S.parry.feintOwnSwing = v end,
			})

			gbL:AddToggle("ParryDirRoll", {
				Text = "Wall-Safe Directional Roll", Default = S.parry.directionalRoll,
				Tooltip = "Passes W/A/S/D into Dash (lateral A/D for beams, wall-checked via raycast) so real roll animations play.",
				Callback = function(v) S.parry.directionalRoll = v end,
			})

			gbL:AddToggle("ParryRespectCounters", {
				Text = "Ignore Enemy Counter Poses", Default = S.parry.respectCounters,
				Tooltip = "Never false-parries CounterKick, MoonGuard, Mantis Guard, or Mahoraga Brace stances.",
				Callback = function(v) S.parry.respectCounters = v end,
			})

			bindFlags(gbR, "ParryTargets", "Active Threat Sources", S.parry, {
				{ "Players (PvP)",        "parryPlayers" },
				{ "Sorcerers & NPCs",     "parryNpcs" },
				{ "Curse Spirits",        "parryCurses" },
				{ "Shikigami & Rika",     "parryShikigami" },
				{ "Projectiles & Beams",  "parryProjectiles" },
				{ "Domain & Burst AoEs",  "parryAoE" },
			}, "Choose which categories of attackers & projectiles trigger Auto-Defense.")

			gbR:AddToggle("ParryPingComp", {
				Text = "Dynamic Ping Compensation", Default = S.parry.pingComp,
				Callback = function(v) S.parry.pingComp = v end,
			})

			gbR:AddSlider("ParryPingWeight", {
				Text = "Ping Weight",
				Default = S.parry.pingWeight, Min = 0.40, Max = 1.35, Rounding = 2, Suffix = "x",
				Callback = function(v) S.parry.pingWeight = v end,
			})

			gbR:AddSlider("ParryLeadMs", {
				Text = "Reaction Lead",
				Default = S.parry.leadMs, Min = -25, Max = 75, Rounding = 0, Suffix = "ms",
				Tooltip = "Positive triggers slightly earlier; negative triggers closer to impact.",
				Callback = function(v) S.parry.leadMs = v end,
			})

			gbR:AddSlider("ParryJitterMs", {
				Text = "Humanizer Jitter",
				Default = S.parry.humanizerJitterMs, Min = 0, Max = 40, Rounding = 0, Suffix = "ms",
				Callback = function(v) S.parry.humanizerJitterMs = v end,
			})

			gbR:AddSlider("ParryHoldMs", {
				Text = "Block Hold Duration",
				Default = S.parry.holdMs, Min = 140, Max = 320, Rounding = 0, Suffix = "ms",
				Callback = function(v) S.parry.holdMs = v end,
			})

			gbR:AddSlider("ParryExtraPad", {
				Text = "Hitbox Safety Padding",
				Default = S.parry.extraRange, Min = 0.0, Max = 6.0, Rounding = 1, Suffix = " st",
				Callback = function(v) S.parry.extraRange = v end,
			})

			gbR:AddToggle("ParryThreatHud", {
				Text = "Floating Threat HUD", Default = S.parry.threatHud,
				Callback = function(v) S.parry.threatHud = v end,
			})

			gbR:AddToggle("ParryHitboxViz", {
				Text = "3D Hitbox Visualizer", Default = S.parry.showHitboxes,
				Callback = function(v)
					S.parry.showHitboxes = v
					if not v then ClientCtx.HitboxMath.clearVisualizer() end
				end,
			})

			gbR:AddToggle("ParryNotify", {
				Text = "Toast Alerts on Parry/Dodge", Default = S.parry.notifyResponse,
				Callback = function(v) S.parry.notifyResponse = v end,
			})
		end

		-- ====================================================================
		-- 1B. COMBAT -> MINIGAMES & QTE (ClashChant, VeilChant, MomentumQTE)
		-- ====================================================================
		do
			local tab = modCombat:AddSubTab("Minigames & QTE", "zap", "ClashChant (Sword/Fist/Beam), VeilChant & Momentum Beat QTE")
			local gbL = tab:AddGroupbox({ Side = "Left",  Name = "Clash & Veil Chant", IconName = "swords", Description = "Enforces >=135ms floor (above server 110ms Least check)" })
			local gbR = tab:AddGroupbox({ Side = "Right", Name = "Momentum Beat QTE",  IconName = "activity", Description = "Server-synced MomentumAt hotbar beat solver" })

			if not ClientCtx.AllowAutoQTE then
				gbL:AddLabel("Free Edition Notice: Auto-QTE solvers are locked to Premium (main.lua).", true)
			end

			gbL:AddToggle("QteAutoClash", {
				Text = "Auto Clash (Sword / Fist / Beam)",
				Default = S.qte.autoClash,
				Tooltip = "Solves ClashChant {Q,E,R,F,Z,X,C,V} via native ChantUI slot input with human delay >=135ms.",
				Callback = function(v)
					if v and not ClientCtx.AllowAutoQTE then
						S.qte.autoClash = false
						notify("Premium Feature", "Auto Clash QTE requires Premium edition.", 3)
						return
					end
					S.qte.autoClash = v
				end,
			})

			gbL:AddSlider("QteClashMin", {
				Text = "Clash Min Key Delay",
				Default = S.qte.clashMinMs, Min = 135, Max = 320, Rounding = 0, Suffix = "ms",
				Tooltip = "Hard-clamped >=135ms (server Config.SwordClash.Least = 110ms).",
				Callback = function(v) S.qte.clashMinMs = math.max(v, 135) end,
			})

			gbL:AddSlider("QteClashMax", {
				Text = "Clash Max Key Delay",
				Default = S.qte.clashMaxMs, Min = 145, Max = 380, Rounding = 0, Suffix = "ms",
				Callback = function(v) S.qte.clashMaxMs = math.max(v, 145) end,
			})

			gbL:AddDivider("Barrier Chant")

			gbL:AddToggle("QteAutoVeil", {
				Text = "Auto Veil Chant ({Z, X, C})",
				Default = S.qte.autoVeilChant,
				Callback = function(v)
					if v and not ClientCtx.AllowAutoQTE then
						S.qte.autoVeilChant = false
						notify("Premium Feature", "Auto Veil Chant requires Premium edition.", 3)
						return
					end
					S.qte.autoVeilChant = v
				end,
			})

			gbL:AddSlider("QteVeilMin", {
				Text = "Veil Min Key Delay",
				Default = S.qte.veilMinMs, Min = 135, Max = 320, Rounding = 0, Suffix = "ms",
				Callback = function(v) S.qte.veilMinMs = math.max(v, 135) end,
			})

			gbL:AddSlider("QteVeilMax", {
				Text = "Veil Max Key Delay",
				Default = S.qte.veilMaxMs, Min = 145, Max = 380, Rounding = 0, Suffix = "ms",
				Callback = function(v) S.qte.veilMaxMs = math.max(v, 145) end,
			})

			gbR:AddToggle("QteAutoMomentum", {
				Text = "Auto Momentum Beat QTE",
				Default = S.qte.autoMomentum,
				Tooltip = "Fires the prompted HotbarAbility inside Character MomentumAt..MomentumFor window using workspace:GetServerTimeNow().",
				Callback = function(v)
					if v and not ClientCtx.AllowAutoQTE then
						S.qte.autoMomentum = false
						notify("Premium Feature", "Auto Momentum QTE requires Premium edition.", 3)
						return
					end
					S.qte.autoMomentum = v
				end,
			})

			gbR:AddSlider("QteMomentumOffset", {
				Text = "Beat Trigger Offset",
				Default = S.qte.momentumOffsetMs, Min = 50, Max = 220, Rounding = 0, Suffix = "ms",
				Tooltip = "Target offset after MomentumAt (default server window is 350ms).",
				Callback = function(v) S.qte.momentumOffsetMs = v end,
			})

			gbR:AddDivider("Session QTE Stats")
			ui.lblQteStats = gbR:AddLabel("Clash: 0 | Veil: 0 | Momentum: 0", true)
		end

		-- ====================================================================
		-- 1C. COMBAT -> TELEMETRY & LOGS (SCHEMA v5 EXPORT)
		-- ====================================================================
		do
			local tab = modCombat:AddSubTab("Telemetry", "bar-chart-2", "Ground-truth Parry/Dodge/Feint telemetry & JSON v5 export")
			local gbL = tab:AddGroupbox({ Side = "Left",  Name = "Session Metrics",  IconName = "bar-chart-2", Description = "Verified via VisualPacket Combat/Parry, PerfectDodge & Hits" })
			local gbR = tab:AddGroupbox({ Side = "Right", Name = "Telemetry Export", IconName = "clipboard",   Description = "Copy Schema v5 JSON for tuning & replay audits" })

			ui.lblTeleOutcomes = gbL:AddLabel("Parry: 0 | PerfDodge: 0 | Block: 0 | Hit: 0", true)
			ui.lblTeleActions  = gbL:AddLabel("ReqBlock: 0 | ReqDodge: 0 | FeintCancel: 0 | Skip: 0", true)
			ui.lblTeleTiming   = gbL:AddLabel("Avg Outcome Delta: --ms | Retained Logs: 0/350", true)
			ui.lblTeleWindow   = gbL:AddLabel("Effective Parry Window: 300ms | Riposte: No", true)
			ui.lblTeleLast     = gbL:AddLabel("Last: Idle — Watching threats", true)

			gbR:AddButton({
				Text = "Copy Telemetry JSON (Clipboard)",
				Func = function()
					local json, meta = ParryEngine.exportTelemetryJson(false)
					if json and meta and meta.copied then
						notify("Telemetry v5", ("Copied %d log rows (%d bytes) to clipboard."):format(meta.count, #json), 3.5)
					elseif json then
						notify("Telemetry v5", "Encoded JSON, but clipboard API unavailable on this executor.", 3.5)
					else
						notify("Telemetry Error", tostring(meta), 3.5)
					end
				end,
			})

			gbR:AddButton({
				Text = "Save Telemetry JSON to Workspace",
				Func = function()
					local json, meta = ParryEngine.exportTelemetryJson(true)
					if json and meta and meta.savedFile then
						notify("Telemetry v5", ("Saved calamity_ap_telemetry.json (%d rows)."):format(meta.count), 3.5)
					else
						notify("Telemetry v5", "writefile unavailable or failed.", 3.5)
					end
				end,
			})

			gbR:AddButton({
				Text = "Reset Session Telemetry",
				Func = function()
					ParryEngine.resetTelemetry()
					notify("Telemetry v5", "Reset all session counters & retained logs.", 2.5)
				end,
			})
		end

		-- ====================================================================
		-- 2. SAFETY -> STAFF GUARD & READ-ONLY COMBAT ESP
		-- ====================================================================
		do
			local tab = modSafety:AddSubTab("Guards & ESP", "eye", "Sushi Deluxe Studios Staff Guard & Read-Only Combat Info ESP")
			local gbL = tab:AddGroupbox({ Side = "Left",  Name = "Staff Guard & AFK", IconName = "shield-alert", Description = "Monitors Group 819859458 (Rank >= 100) & 10 core devs" })
			local gbR = tab:AddGroupbox({ Side = "Right", Name = "Combat Info ESP",   IconName = "eye",          Description = "Read-only Posture, Weapon, Counter-Stance & HR/No-CE tags" })

			gbL:AddToggle("GuardStaff", {
				Text = "Enable Staff Guard", Default = S.guard.staffGuard,
				Callback = function(v)
					S.guard.staffGuard = v
					Guards.refreshStaffAction()
				end,
			})

			gbL:AddDropdown("GuardStaffAction", {
				Text = "On Staff Detected",
				Default = S.guard.staffAction,
				Values = { "Pause", "Notify", "Hop" },
				Callback = function(v)
					S.guard.staffAction = v
					Guards.refreshStaffAction()
				end,
			})

			gbL:AddToggle("GuardAntiAfk", {
				Text = "Anti-AFK Disconnect Guard", Default = S.guard.antiAfk,
				Callback = function(v) S.guard.antiAfk = v end,
			})

			gbL:AddButton({
				Text = "Server Hop Now",
				Func = function() Guards.serverHop() end,
			})

			gbL:AddDivider("Live Guard Status")
			ui.lblStaffStatus = gbL:AddLabel("Staff Guard: Clear (0 staff in server)", true)

			local tgEsp = gbR:AddToggle("EspCombatInfo", {
				Text = "Combat Info Overlay (CoreGui)", Default = S.esp.combatInfo,
				Tooltip = "Renders enemy HP%, Posture%, Weapon, active [COUNTER!] warning & [HR/NO-CE] Unsensed players.",
				Callback = function(v) S.esp.combatInfo = v end,
			})
			ClientCtx.Toggles.EspCombatInfo = tgEsp
			tgEsp:AddKeyPicker("EspCombatKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Combat Info ESP" })

			gbR:AddSlider("EspMaxDist", {
				Text = "Max Overlay Distance",
				Default = S.esp.maxDistance, Min = 60, Max = 600, Rounding = 0, Suffix = " st",
				Callback = function(v) S.esp.maxDistance = v end,
			})

			bindFlags(gbR, "EspTargets", "Overlay Targets", S.esp, {
				{ "Players",                        "showPlayers" },
				{ "Bosses & Grade-1/Special NPCs",  "showBosses" },
				{ "Unsensed / Heavenly Restriction", "showUnsensed" },
			}, "Select which entities display Combat Info tags.")
		end

		-- ====================================================================
		-- 3A. SETTINGS -> GENERAL & PERFORMANCE
		-- ====================================================================
		do
			local tab = modSettings:AddSubTab("General", "sliders", "Build verification, privacy, FPS cap & clean unload")
			local gbL = tab:AddGroupbox({ Side = "Left",  Name = "Build & Privacy", IconName = "info", Description = "PlaceVersion 1295 verification & stream-safe UI controls" })
			local gbR = tab:AddGroupbox({ Side = "Right", Name = "Performance",     IconName = "cpu",  Description = "Low-power mode & FPS cap" })

			ui.lblBuildInfo = gbL:AddLabel(
				("Place: %d (v%d) · Verified: %s"):format(
					game.PlaceId,
					game.PlaceVersion,
					ClientCtx.BuildVerified and "YES (v1295)" or ("Notice: v" .. tostring(game.PlaceVersion))
				),
				true
			)
			ui.lblCatalogInfo = gbL:AddLabel(
				("Catalog: %d Attacks · %d Counters · %d Safe · %d Replicators"):format(
					attackAnimCount, counterAnimCount, nonThreatAnimCount, replSpecCount
				),
				true
			)
			ui.lblProfileInfo = gbL:AddLabel("Character: Syncing...", true)

			gbL:AddToggle("UiHideName", {
				Text = "Hide Username (Stream Mode)", Default = S.ui.hideName,
				Callback = function(v) applyHideName(v) end,
			})

			gbL:AddToggle("UiShowIsland", {
				Text = "Show Minimized Top Island Pill", Default = S.ui.showIsland,
				Callback = function(v) applyIslandVisibility(v) end,
			})

			gbL:AddToggle("UiAutoReexec", {
				Text = "Auto Re-Execute on Teleport / Ranked", Default = S.ui.autoReexec,
				Tooltip = "Queues loader.lua via queue_on_teleport when hopping servers or entering Ranked matches.",
				Callback = function(v)
					S.ui.autoReexec = v
					if v and type(ClientCtx.setupAutoReexec) == "function" then
						ClientCtx.setupAutoReexec()
					end
				end,
			})

			gbL:AddButton({
				Text = "Unload Fluffy Calamity",
				Func = function() ClientCtx.Unload() end,
			})

			gbR:AddToggle("PerfLowPower", {
				Text = "Low-Power Cap (25 FPS)", Default = S.perf.lowPower,
				Callback = function(v)
					S.perf.lowPower = v
					ClientCtx.applyPerf()
				end,
			})

			gbR:AddSlider("PerfFpsCap", {
				Text = "Custom FPS Cap (0 = Uncapped)",
				Default = S.perf.fpsCap, Min = 0, Max = 240, Rounding = 0, Suffix = " fps",
				Callback = function(v)
					S.perf.fpsCap = v
					ClientCtx.applyPerf()
				end,
			})

			gbR:AddToggle("PerfDisable3d", {
				Text = "Disable 3D Rendering (AFK)", Default = S.perf.disable3d,
				Callback = function(v)
					S.perf.disable3d = v
					ClientCtx.applyPerf()
				end,
			})
		end

		-- ====================================================================
		-- 3B. SETTINGS -> THEMES & CONFIGS
		-- ====================================================================
		do
			local subAppear = modSettings:AddSubTab("Themes & Configs", "palette", "Obsidian-Platinum themes & saved configs")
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
					SaveManager:SetIgnoreIndexes({ "MenuKeybind", "KeybindMenuOpen", "PerfDisable3d" })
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
		-- LIVE UI HEARTBEAT & TELEMETRY REFRESH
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
					local avgDelta = st.deltaCount > 0 and (tostring(math.floor(st.deltaSumMs / st.deltaCount + 0.5)) .. "ms") or "--ms"
					local effWinMs = math.floor(GameAdapter.getEffectiveParryWindows() * 1000 + 0.5)
					local riposte = GameAdapter.hasRiposteKeystone() and "Yes (1.5x miss CD)" or "No"

					setLbl(ui.lblTeleOutcomes, ("Parry: %d | PerfDodge: %d | Block: %d | Guardbreak: %d | Hit: %d"):format(
						st.parry, st.perfectDodge, st.block, st.guardbreak, st.hit
					))
					setLbl(ui.lblTeleActions, ("ReqBlock: %d | ReqDodge: %d | FeintCancel: %d | Skip: %d"):format(
						st.defBlock, st.defDodge, st.feintCancel, st.skip
					))
					setLbl(ui.lblTeleTiming, ("Avg Outcome Delta: %s | Retained Logs: %d/%d"):format(
						avgDelta, #ParryEngine.Telemetry.logs, ParryEngine.Telemetry.maxRetained
					))
					setLbl(ui.lblTeleWindow, ("Effective Parry Window: %dms | Riposte: %s"):format(effWinMs, riposte))
					setLbl(ui.lblTeleLast, "Last: " .. tostring(ParryEngine.lastHudSummary or "Idle"))

					setLbl(ui.lblQteStats, ("Clash: %d | Veil: %d | Momentum: %d"):format(
						Minigames.stats.clashSolved, Minigames.stats.veilSolved, Minigames.stats.momentumSolved
					))

					local staffNames = {}
					for _, label in pairs(ClientCtx.ActiveStaff) do
						staffNames[#staffNames + 1] = label
					end
					if #staffNames == 0 then
						setLbl(ui.lblStaffStatus, "Staff Guard: Clear (0 staff in server)")
					else
						setLbl(ui.lblStaffStatus, ("Staff Detected (%d): %s"):format(#staffNames, table.concat(staffNames, ", ")))
					end

					local clan = tostring(LocalPlayer:GetAttribute("Clan") or "-")
					local lv = tostring(LocalPlayer:GetAttribute("Level") or 1)
					local grade = tostring(LocalPlayer:GetAttribute("Grade") or "-")
					local myChar = LocalPlayer.Character
					local wpn = myChar and tostring(myChar:GetAttribute("Weapon") or "Fist") or "-"
					setLbl(ui.lblProfileInfo, ("Lv.%s · Clan: %s · Grade: %s · Weapon: %s · Ping: %dms"):format(
						lv, clan, grade, wpn, pingMs
					))

					local footerStr = ("%s · %dfps · %dms"):format(editionBadge, fpsInt, pingMs)
					if footerStr ~= lastFooterRight then
						lastFooterRight = footerStr
						Window:SetFooterRight(footerStr)
					end
				end

				local activeTags = {}
				if ClientCtx.StaffPaused then
					activeTags[#activeTags + 1] = "StaffPaused"
				else
					if S.parry.enabled then activeTags[#activeTags + 1] = "AutoParry" end
					if ClientCtx.AllowAutoQTE and (S.qte.autoClash or S.qte.autoVeilChant or S.qte.autoMomentum) then
						activeTags[#activeTags + 1] = "QTE"
					end
					if S.esp.combatInfo then activeTags[#activeTags + 1] = "ESP" end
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
