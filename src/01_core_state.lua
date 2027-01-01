-- ============================================================================
-- FLUFFY (CALAMITY) — 01 CORE STATE, VERSION GUARD, LIMITS & LIFECYCLE
-- Verified live on GameId = 10771959469, PlaceId = 92364864530407 (PlaceVersion 1325)
-- ============================================================================
if not game:IsLoaded() then
	pcall(function() game.Loaded:Wait() end)
end

-- Unload previous instance cleanly on re-execute
do
	if type(setthreadidentity) == "function" then pcall(setthreadidentity, 8) end -- without it the old menu can't be removed
	local e = type(getgenv) == "function" and getgenv() or _G
	local seenPrev = {}
	for _, envTbl in ipairs({ e, _G, shared }) do
		if type(envTbl) == "table" then
			-- not rawget: some executors hand out getgenv() as a proxy, and it looks empty then
			local okPrev, prev = pcall(function() return envTbl.__FluffyCalamityCtx end)
			if not okPrev then prev = nil end
			if type(prev) == "table" and not seenPrev[prev] then
				seenPrev[prev] = true
				local unloadFn = prev.Unload or prev.unload
				if type(unloadFn) == "function" and prev.Unloaded ~= true then
					pcall(unloadFn, { isReexec = true })
					task.wait(0.05)
				end
				if prev.Unloaded ~= true then
					prev.Unloading = true
					prev.Unloaded = true
					for _, th in ipairs(prev.Threads or {}) do pcall(task.cancel, th) end
					for _, fn in ipairs(prev.Cleanups or {}) do pcall(fn) end
					for _, conn in ipairs(prev.Connections or {}) do
						if type(conn) == "function" then
							pcall(conn)
						elseif conn then
							pcall(function() conn:Disconnect() end)
						end
					end
				end
				local prevLib = prev.Library
				if type(prevLib) == "table" then
					if prevLib.Unloaded ~= true and type(prevLib.Unload) == "function" then
						pcall(prevLib.Unload, prevLib)
					end
					if type(prevLib.Signals) == "table" then
						for i = #prevLib.Signals, 1, -1 do
							local c = prevLib.Signals[i]
							prevLib.Signals[i] = nil
							if c then pcall(function() c:Disconnect() end) end
						end
					end
				end
			end
		end
	end
end

local ENV = (type(getgenv) == "function" and getgenv()) or _G
local EPOCH = (tonumber(ENV.__FluffyCalamityEpoch) or 0) + 1
ENV.__FluffyCalamityEpoch = EPOCH
local setIdentityFn = (type(setthreadidentity) == "function" and setthreadidentity)
	or (syn and type(syn.set_thread_identity) == "function" and syn.set_thread_identity)
	or nil
local function elevateThread()
	if setIdentityFn then
		pcall(setIdentityFn, 8)
	end
end
elevateThread()

local Players               = game:GetService("Players")
local RunService            = game:GetService("RunService")
local Workspace             = game:GetService("Workspace")
local ReplicatedStorage     = game:GetService("ReplicatedStorage")
local UserInputService      = game:GetService("UserInputService")
local HttpService           = game:GetService("HttpService")
local CollectionService     = game:GetService("CollectionService")
local TeleportService       = game:GetService("TeleportService")
local Stats                 = game:GetService("Stats")
local CoreGui               = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	LocalPlayer = Players.LocalPlayer
end
if not LocalPlayer:FindFirstChild("PlayerGui") then
	pcall(function() LocalPlayer:WaitForChild("PlayerGui", 5) end)
end

-- Helper to obtain safe 2D ScreenGui root (strictly gethui() or CoreGui — NEVER PlayerGui,
-- respecting PlayerScripts/InputWatchdog.luau's 60s PlayerGui opaque cover check).
-- Always elevates thread identity first because Heartbeat/RenderStepped run at identity 2!
local function getOverlayParent()
	elevateThread()
	if type(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then return hui end
	end
	return CoreGui
end

-- Helper for 3D HandleAdornments & Highlights: MUST be CoreGui directly (NOT gethui(),
-- because gethui() is a 2D ScreenGui container which suppresses 3D HandleAdornments).
local function get3dOverlayParent()
	elevateThread()
	return CoreGui
end

-- Clean orphaned Fluffy / UI overlays across gethui(), CoreGui & PlayerGui
do
	local names = {
		CalamityThreatHud = true,
		CalamityThreatHud_ESP = true,
		CalamityEspOverlay = true,
		CalamityChamsFolder = true,
		CalamityInstaKillChams = true,
		CalamityQuestOverlay = true,
		CalamityQuestWorld = true,
		CalamityHitboxViz = true,
		CalamityCursorOverlay = true,
		CalamityLowPowerOverlay = true,
		FluffyVersionWarning = true,
	}
	local roots = {}
	if type(gethui) == "function" then
		local okH, hui = pcall(gethui)
		if okH and hui then roots[#roots + 1] = hui end
	end
	roots[#roots + 1] = CoreGui
	local pg = LocalPlayer:FindFirstChild("PlayerGui")
	if pg then roots[#roots + 1] = pg end
	for _, root in ipairs(roots) do
		if root then
			pcall(function()
				for _, ch in ipairs(root:GetChildren()) do
					pcall(function()
						if names[ch.Name] then
							ch:Destroy()
						elseif (ch:IsA("ScreenGui") or ch:IsA("Folder")) and (
							ch:GetAttribute("FluffyOwner") == "Calamity"
							or ch.Name == "BeverlyLib"
							or ch.Name == "Obsidian"
							or ch.Name == "ObsidianOverlay"
							or ch.Name == "ObsidianLoading"
						) then
							ch:Destroy()
						end
					end)
				end
			end)
		end
	end
end

-- ============================================================================
-- VERSION & UNIVERSE GUARD (VERIFIED BUILD PlaceVersion 1328)
-- Provenance: CALAMITY Universe 10771959469 (2026-12-22, Live MCP + ArenaLab v7 Verified v1328)
-- ============================================================================
local SUPPORTED_PLACES = {
	[92364864530407]  = { name = "CALAMITY (Game)",   gameId = 10771959469, minVersion = 1295, version = 1328, role = "gameplay" },
	[106602008843053] = { name = "CALAMITY (Ranked)", gameId = 10771959469, version = nil,  role = "ranked" },
	[113191753203169] = { name = "CALAMITY (Menu)",   gameId = 10771959469, version = 2404, role = "menu" },
}

local PLACE_ENTRY = SUPPORTED_PLACES[game.PlaceId]
local UNIVERSE_VERIFIED = (game.GameId == 10771959469)
local BUILD_VERIFIED = false
do
	if PLACE_ENTRY then
		if PLACE_ENTRY.version == nil then
			BUILD_VERIFIED = true
		elseif PLACE_ENTRY.minVersion then
			BUILD_VERIFIED = (game.PlaceVersion >= PLACE_ENTRY.minVersion) and (game.PlaceVersion <= PLACE_ENTRY.version)
		else
			BUILD_VERIFIED = (game.PlaceVersion == PLACE_ENTRY.version)
		end
	end
	if not UNIVERSE_VERIFIED then
		warn(("[Fluffy Calamity] Universe mismatch: GameId=%s PlaceId=%s (expected GameId=10771959469)"):format(
			tostring(game.GameId), tostring(game.PlaceId)
		))
	elseif not BUILD_VERIFIED then
		warn(("[Fluffy Calamity] PlaceVersion notice: PlaceId=%s PlaceVersion=%s (verified baseline v%s)"):format(
			tostring(game.PlaceId), tostring(game.PlaceVersion), tostring(PLACE_ENTRY and PLACE_ENTRY.version)
		))
	end
end

-- ============================================================================
-- VERIFIED SERVER LIMITS & STAFF METADATA (PlaceVersion 1321)
-- Provenance:
--   ReplicatedStorage.Networking.Networker (init.luau:408-441)
--   ReplicatedStorage.Titan.Config (SwordClash:1226-1264, Veil:463-472, Cooldowns:2153-2177)
--   ReplicatedStorage.Titan.Guard (Knobs:7-98) & Titan.PerfectDodge (4-16)
--   ReplicatedStorage.EarlyAccess.Team & GroupService(819859458)
-- ============================================================================
local AC_LIMITS = {
	gameId = 10771959469,
	gameplayPlaceId = 92364864530407,
	verifiedPlaceVersion = 1328,
	networker = {
		maxFrameVirtualBytes = 8000,
		minCallVirtualBytes  = 800, -- >10 raw FireServer calls/frame triggers "Flood"
		safeActionsPerSec    = 28,
		minToggleGapSec      = 0.025,
	},
	guard = {
		baseParryWindowSec    = 0.25,  -- Verified live v1308 Parry.LifeTime=0.25s & v1328 live bracket (0.093s < w < 0.356s)
		perfectParryWindowSec = 0.10,  -- Guard.Knobs.PerfectWindow (first 100ms = guardbreak)
		inputModel            = "hold_block_early_parry", -- Verified live v1328 (F holds 130008976858836; early hit -> parry 82976539199649)
		hitAuthority          = "server_hit",             -- Verified live v1328 (guard pose replicates ~1x RTT; late press hits unguarded)
		facingRule            = "front_cone",             -- Verified live v1328 (holding F while facing away takes full unblocked damage)
		facingConeCos         = math.cos(math.rad(65)),   -- 130 deg front guard cone; outside -> route to Dodge when available
		defReadScale          = 1.40,  -- SkillTree def_read (+40% parry window)
		heavenlyParryBonus    = 0.25,  -- Config.Heavenly.Passives.Parry (+25% when Energy == "none")
		chainReadScale        = 2.00,  -- Guard.Knobs.Chain (next parry within 10s after Perfect Parry)
		riposteMissScale      = 1.50,  -- Keystones ks_counter (50% longer miss lockout)
		parryMissCooldownSec  = 0.55,  -- Conservative post-drop/miss guard cooldown estimate
		minHoldSec            = 0.14,  -- Minimum block hold to cover server tick + HitLength (0.08s)
		shakenParryScale      = 0.60,  -- BlackFlashTree.K.Shaken.Parry (-40% parry window for 3s), PvP 0.75
	},
	dodge = {
		perfectWindowSec = 0.14, -- PerfectDodge.Window
		perfectAgainSec  = 1.20, -- PerfectDodge.Again
		perfectReach     = 16.0, -- PerfectDodge.Reach
		safeIFramesSec   = 0.40, -- Config Dodge IFrames (PerfectDodge.Safe = 0.45)
		combatCooldown   = 2.00, -- Config.InCombat.Dash (min 1.40s, 0.5x with def_slip.side)
	},
	qte = {
		clashServerMinSec  = 0.11,  -- Config.SwordClash.Least = 110ms (NEVER react faster!)
		clashSafeMinMs     = 135,   -- Safe human floor above 110ms
		clashSafeMaxMs     = 215,
		clashKeyWindowSec  = 0.80,  -- Config.SwordClash.KeyWindow
		veilKeyWindowSec   = 0.90,  -- Config.Veil.Window
		veilSafeMinMs      = 135,
		veilSafeMaxMs      = 210,
		momentumEarlySec   = 0.05,  -- MomentumQTE.Early
		momentumDefaultFor = 0.35,  -- MomentumQTE default MomentumFor
		momentumSafeMinMs  = 55,
		momentumSafeMaxMs  = 110,
	},
	unusedGuardedRemotes = {
		GiveYen = true,
		SetLevel = true,
		AdminCommand = true,
		AdminPanel = true,
	},
	-- Verified PlaceVersion 1295/1297 Movement & Physics Ceilings:
	--   Entity/Managers/Controller/init.luau:698,770,837 (Walk=16, Sprint=30, Traversal=40+)
	--   DynamicMovement/Configuration/Ground.luau:12-25 (BaseRun=27, FastRun=42, Slide=70..90)
	--   Titan/FlashStep.luau:28 (Dash=55)
	--   Abilities/Ten-Shadows/Nue/Fly.luau:5-6 (Sustained Fly=74, Fast=74*1.3=96.2 studs/s)
	--   Utilities/Common/WallSweep.luau:9 (MaxStep=60/frame)
	--   PlayerScripts/FallDamage.luau:73 (Arms fall impact when Velocity.Y < -40)
	--   PlayerScripts/SafeZoneBarrier.luau:92 (InCombat bounce within <= 300 studs)
	movement = {
		baseWalkSpeed        = 16.0,
		baseSprintSpeed      = 30.0,
		traversalSprintSpeed = 42.0,
		flashStepDashSpeed   = 55.0,
		nueNormalFlySpeed    = 74.0,
		nueFastFlyCeiling    = 96.2,
		safeFlyMaxSpeed      = 95.0,
		safeTweenMaxSpeed    = 92.0,
		safeWalkBoostMax     = 65.0,
		wallSweepMaxStep     = 60.0,
		fallDamageVelYFloor  = -40.0,
		safeZoneBounceRange  = 300.0,
		-- Measured live on v1328: single jumps of 61, 183 and 1926 studs were kept, and the server let us kneel at the far shrine
		teleportMinDist      = 40.0,  -- shorter trips are flown, so fights keep smooth positioning
		teleportMaxDist      = 350.0, -- default max single-hop TP radius; longer trips fly (Teleport) or chain (Chain TP)
		teleportMaxDistMin   = 50.0,
		teleportMaxDistMax   = 1500.0,
		teleportGapSec       = 0.60,
		teleportChainGapSec  = 0.45,  -- settle gap between intermediate Chain TP hops
		teleportChainLift    = 28.0,  -- altitude clearance on intermediate Chain TP hops to clear WallGuard
		teleportPinMinSec    = 0.35,  -- hold in place at least this long
		teleportPinMaxSec    = 4.00,  -- give up waiting for the ground to stream in
		teleportRetrySec     = 60.0,  -- fly for this long after the server refused two jumps in a row
	},
	automation = {
		maxPacketsPerFrame   = 2,
		attackCadenceSec     = 0.16,
		heavyCooldownSec     = 1.65,
		skillGapSec          = 0.28,
		promptCooldownSec    = 0.25,
		phoneAnswerMinSec    = 0.45,
		phoneAnswerMaxSec    = 0.75,
		shrineReach          = 9.0,
		stuckTimeoutSec      = 12.0,
		blacklistDurationSec = 20.0,
		postKillLootHoldSec  = 1.80,
		parryYieldEtaSec     = 0.36,
		dodgeYieldSec        = 0.36,
		voidFloorY           = -180.0,
	},
}

local STAFF_META = {
	groupId = 819859458, -- Sushi Deluxe Studios
	minStaffRank = 100,  -- Tester=100, Staff=199, Asset Dev/Calamity=249, TC Dev=250, Admin/Co-Owner=254, Owner=255
	knownDevs = {
		[1931322923] = "celestialclozy (Owner & Scripter)",
		[1738633046] = "Imnotgonnalikethis (Lead Scripter)",
		[955206640]  = "dragonmaster3906ALT (Project Manager)",
		[1043063009] = "DonHydraPlayz (Modeler)",
		[1782643]    = "irix (VFX Artist)",
		[3207108852] = "kixanimates (Animator)",
		[2679510600] = "AM9FT (Clothing Artist)",
		[3251335368] = "Javnaww (Building Contributor)",
		[1509653611] = "Kckylan (Sound Design)",
		[93430296]   = "jittabug (Map Design)",
	},
}

-- ============================================================================
-- LOAD BEVERLYLIB (OBSIDIAN-PLATINUM), THEMEMANAGER & SAVEMANAGER
-- ============================================================================
local Library, ThemeManager, SaveManager
do
	local LIB_REPO = "https://raw.githubusercontent.com/bevankeren/BeverlyLIB/refs/heads/main/"
	local LIB_PIN  = "https://raw.githubusercontent.com/bevankeren/BeverlyLIB/326e5a3/"
	local LIB_REV  = "326e5a3"
	local LIB_URL  = LIB_PIN .. "Library.lua"
	local TM_URL   = LIB_PIN .. "addons/ThemeManager.lua"
	local SM_URL   = LIB_PIN .. "addons/SaveManager.lua"

	if type(_G.__ClientUISrcCacheByUrl) ~= "table" then
		_G.__ClientUISrcCacheByUrl = {}
	end
	local urlCache = _G.__ClientUISrcCacheByUrl

	local function safeFetchCode(url, fallbackPath)
		if type(urlCache[url]) == "string" and #urlCache[url] > 200 then
			return urlCache[url]
		end
		local ok, src = pcall(function() return game:HttpGet(url) end)
		if ok and type(src) == "string" and #src > 200 then
			urlCache[url] = src
			return src
		end
		if fallbackPath and type(isfile) == "function" and type(readfile) == "function" then
			local okF, ex = pcall(isfile, fallbackPath)
			if okF and ex then
				local okR, raw = pcall(readfile, fallbackPath)
				if okR and type(raw) == "string" and #raw > 200 then
					return raw
				end
			end
		end
		return nil
	end

	local libSrc = safeFetchCode(LIB_URL, "ClientUI/Library.lua")
	if type(libSrc) == "string" and not libSrc:find("ObsidianOverlay", 1, true) then
		local pinSrc = safeFetchCode(LIB_PIN .. "Library.lua", nil)
		if type(pinSrc) == "string" and #pinSrc > 200 then
			libSrc = pinSrc
		end
	end
	assert(libSrc, "[Fluffy Calamity] Failed to load BeverlyLIB Library.lua")
	-- Run twice in a row, the second run can't see the first while that one is still downloading. The first gives way here
	if ENV.__FluffyCalamityEpoch ~= EPOCH then return end
	Library = loadstring(libSrc)()
	assert(type(Library) == "table", "[Fluffy Calamity] UI Library returned invalid table")

	local tmSrc = safeFetchCode(TM_URL, "ClientUI/addons/ThemeManager.lua")
	if tmSrc then
		local okTm, mod = pcall(function() return loadstring(tmSrc)() end)
		if okTm and type(mod) == "table" then ThemeManager = mod end
	end

	local smSrc = safeFetchCode(SM_URL, "ClientUI/addons/SaveManager.lua")
	if smSrc then
		local okSm, mod = pcall(function() return loadstring(smSrc)() end)
		if okSm and type(mod) == "table" then SaveManager = mod end
	end
end
if ENV.__FluffyCalamityEpoch ~= EPOCH then -- the same for the two add-ons, only now there is a menu to take along
	pcall(function() Library:Unload() end)
	return
end

-- ============================================================================
-- SHARED CLIENT CONTEXT & CONFIGURATION TABLE
-- ============================================================================
local ClientCtx = {
	Version            = "5.8",
	Edition            = "Premium", -- build.ps1 writes "Free" into main_free.lua and leaves out every [premium] part
	UniverseVerified   = UNIVERSE_VERIFIED,
	BuildVerified      = BUILD_VERIFIED,
	PlaceRole          = PLACE_ENTRY and PLACE_ENTRY.role or "unknown",
	Epoch              = EPOCH,
	Unloading          = false,
	Unloaded           = false,
	StaffPaused        = false,
	ActiveStaff        = {},
	Connections        = {},
	Threads            = {},
	Cleanups           = {},
	Toggles            = {},
	Library            = Library,
	ThemeManager       = ThemeManager,
	SaveManager        = SaveManager,
	Window             = nil,
	AC_LIMITS          = AC_LIMITS,
	STAFF_META         = STAFF_META,
	elevateThread      = elevateThread,
	getOverlayParent   = getOverlayParent,
	get3dOverlayParent = get3dOverlayParent,
}

local S = {
	version = ClientCtx.Version,
	parry = {
		enabled           = false,
		mode              = "Smart (Parry+Dodge)", -- "Smart (Parry+Dodge)" | "Parry Only" | "Dodge Only"
		parryChance       = 100,                   -- 1..100% activation chance
		leadMs            = 18,                    -- Timing offset (-25..+60ms)
		-- Built-in automatic combat intelligence (always enforced, no UI bloat)
		aimPerfectParry   = true,
		humanizerJitterMs = 10,
		feintOwnSwing     = true,
		directionalRoll   = true,
		cancelOnFeint     = true,
		comboBreaker      = true,                  -- Burst out of a hit chain when the skill is owned and ready
		autoFace          = true,                  -- guard only covers the front, so turn to the attacker
		respectCounters   = true,
		pingComp          = true,
		pingWeight        = 1, -- a press parries best when it arrives 60 to 160 ms early at any ping. At 0.92 it came later the higher the ping
		holdMs            = 195,
		extraRange        = 2.2,
		range             = 52,
		-- Clean buyer-friendly target groups
		parryPlayers      = true,
		parryNpcs         = true,
		parryCurses       = true,
		parryShikigami    = true,
		parryProjectiles  = true,
		parryAoE          = true,
		showHitboxes      = false,
		threatHud         = false,
		notifyResponse    = false,
	},
	qte = {
		autoClash        = false,
		clashMinMs       = 145,
		clashMaxMs       = 205,
		autoVeilChant    = false,
		veilMinMs        = 140,
		veilMaxMs        = 200,
		autoMomentum     = false,
		momentumOffsetMs = 68,
	},
	gunAim = {
		enabled      = false,
		showFov      = true,    -- Draws visual FOV ring + locked target label around cursor
		targetMode   = "All",   -- "All" | "NPCs / Bosses" | "Players"
		aimPart      = "Torso", -- "Torso" | "Head"
		fov          = 220,     -- Screen radius in pixels around cursor (40..600)
		maxRange     = 90,      -- Max lock distance in studs (20..200; Glock=72, DualPistols=78, Bow=140)
		cameraAssist = false,   -- false = pure silent Aim packet; true = also smoothly rotates camera
		smoothness   = 6,       -- Camera Assist smoothness (1 = instant snap, 2..20 = smoother tracking)
		prediction   = 0.12,    -- Velocity lead prediction in seconds (0..0.40s)
		pingPredict  = true,    -- Automatically adds half of live RTT (ping/2) to lead prediction
	},
	quest = {
		enabled      = false,                      -- Master Quest Arrow & Waypoint toggle
		mode         = "Active Quest & Mission",   -- "Active Quest & Mission" | "Tracked Quest Only" | "All Active Quests" | "Nearby Quest Givers"
		showTrail    = true,                       -- Renders 3D trail path steps & end goal for residue/footprint quests
		showBeacon   = true,                       -- Renders 3D world waypoint pillar at destination
	},
	move = {
		flyEnabled    = false,
		flySpeed      = 72,                        -- Capped <= 95 (Nue sustained flight ceiling 96.2)
		noclipEnabled = false,
		speedEnabled  = false,
		walkSpeed     = 42,                        -- Capped <= 65 (Ground FastRunSpeed=42, Sprint+Agility)
		tweenSpeed      = 74,                        -- Capped <= 92 (Nue sustained flight speed 74..96.2)
		travelMode      = "Teleport",                -- "Teleport" | "Chain TP" | "Fly"
		teleportMaxDist = 350,                       -- Max per-hop TP radius (50..1500 studs)
		tweenTarget     = "[Quest] Current Objective",
	},
	farm = {
		enabled            = false, -- Priority Queue Auto Farm (runs Priority 1..5 in order)
		autoBoss           = false, -- Dedicated Boss Farm toggle (standalone without Priority Queue)
		autoRaid           = false, -- Dedicated Auto Raid toggle (standalone without Priority Queue)
		autoPhoneJobs      = false, -- Dedicated Auto Phone Jobs toggle (standalone without Priority Queue)
		autoClanQuests     = false, -- Dedicated Auto Side Quests toggle (standalone without Priority Queue)
		autoHeavenly       = false, -- "Half a Restriction", the four chapters that finish a Heavenly Restriction
		lowHpSafe          = false, -- Aerial safe retreat on <25% HP + Bandage (OFF by default, toggleable)
		instaKill          = false,
		-- [premium]
		instaKillThreshold = 100, -- 5..100% HP threshold. Bosses need one hit of ours first, for the kill credit
		instaKillRange     = 120, -- 15..250m scan radius
		instaKillMethod    = "Auto", -- bosses: "Auto" | "Grab" | "Punch"
		-- [/premium]
		priority = {
			"Side Quests",
			"Phone Jobs",
			"Boss Farm",
			-- [premium]
			"Raids",
			-- [/premium]
			"Nearby Enemies",
		},
		bossTargets = {
			["Choso"]          = true,
			["Naoya Zenin"]    = true,
			["Jogo"]           = true,
			["Hanami"]         = true,
			["Toji Fushiguro"] = true,
			["Yuta Okkotsu"]   = true,
			["Mei Mei"]        = true,
			["Maki Zen'in"]    = true,
			["Hiromi Higuruma"]  = true,
			["Megumi Fushiguro"] = true,
			["Ryomen Sukuna"]    = true,
			["Satoru Gojo"]      = false, -- only starts by talking to him, from Curse 50
		},
		bossStyle        = "Hover Above", -- the same choices as style, for Boss Farm only ("Hover Gun" hovers high and shoots with pistol)
		gunHoverHeight   = 24,            -- Hover Gun height above boss (12..55 studs, safely above melee/AoE & >10st Long Range floor)
		fastRespawn      = true,  -- press Continue right away, and don't lie around knocked down during Boss Farm
		bossHop          = false, -- Optional: another server once every selected boss is down or taken
		bossHopVersion   = 0,     -- newest game version to hop to, 0 = any
		bossSkipRewardCd = false, -- Optional: skip bosses still on BossPaid reward cooldown
		rerollFarm        = false, -- One click: levels a character for special rerolls (09c)
		rerollReincarnate = false, -- Consent for the part that can't be undone: ending the life at Curse 60
		autoFood         = false, -- Optional: spend yen on food when hungry with nothing left to eat
		jobWaitEnemies   = false, -- Optional: clear nearby enemies while waiting for Ijichi's next call
		style            = "Hover Above", -- "Stay In Front" | "Stay Behind" | "Stay Below" | "Hover Above" | "Circle Around"
		distance         = 5,             -- 3..14 studs. Fist damage per second below a target on v1328: 4 = 3.9, 5 = 9.9, 6 = 5.0, 7 = 2.1, 8 = 1.9
		skills           = {
			["Slot 1"] = false,
			["Slot 2"] = false,
			["Slot 3"] = false,
			["Slot 4"] = false,
			["Slot 5"] = false,
			["Slot 6"] = false,
		},
		raidArena    = "Disciplinary Pit (Endless)", -- "Disciplinary Pit (Endless)" | "Cursed Warehouse" | "Ton Room"
		raidGrade    = "Auto Match My Power",
		raidAutoSkip = false,                      -- Optional: auto-vote Skip Wave during Raid rest phases
		autoStats  = false,
		focusStat  = "Strength",                   -- "Strength" | "Defense" | "Agility" | "Intelligence" | "Barrier"
		statBatch  = 3,                            -- 1..15 pts
	},
	guard = {
		staffGuard   = false,
		staffAction  = "Pause", -- "Pause" | "Notify" | "Hop"
		permaProtect = false,   -- OFF by default: emergency Sky-Evade + hop only for non-infinite Perma-life slots when opted in
		antiAfk      = false,
		autoStill    = true,    -- Answer the game's "Still there?" human check (Titan.Remotes.StillThere) for you
	},
	webhook = {
		enabled = false,
		url     = "",
	},
	esp = {
		enabled      = false,
		maxDistance  = 650,
		showPlayers  = true,
		showBosses   = true, -- Bosses, Sorcerers & Curse Users
		showCurses   = true, -- Curse Spirits & Summons
		showNpcs     = true, -- Shopkeepers, Black Market Broker, Tailor, Bathhouse & Story NPCs
		showLoot     = true, -- Loot Bags, Dropped Items/Yen, Cursed Tools, Domain Shards
		showShrines  = false,
		showBars     = true, -- Visual Health & Posture bars
		showWeapon   = true, -- Equipped Weapon + Grade, Technique & Clan metadata
		showAlerts   = true, -- [COUNTER] & [STEALTH] warnings
		showBoxes    = true, -- Crisp 2D bounding boxes
		showChams    = false, -- Subtle character Highlight chams
	},
	world = {
		fullbright    = false,
		noFog         = false,
		disablePostFx = false,
	},
	perf = {
		lowPower  = false,
		fpsCap    = 0,
		disable3d = false,
		ultra     = false,
	},
	ui = {
		hideName   = false,
		showIsland = true,
		autoReexec = false,
	},
}
-- [premium]
S.farm.bossHopVersion = 1347 -- the last version whose servers accept a boss kill, 1349 refuses it
S.farm.kaitun, S.farm.autoTutorial = false, false
-- [/premium]
ClientCtx.S = S
if ENV.__FluffyCalamityEpoch == EPOCH then
	ENV.__FluffyCalamityCtx = ClientCtx
end

-- ============================================================================
-- LIFECYCLE, PING, NOTIFICATIONS & CLEAN UNLOAD
-- ============================================================================
local function isAliveEpoch()
	return (not ClientCtx.Unloading) and (not ClientCtx.Unloaded) and ENV.__FluffyCalamityEpoch == EPOCH
end
ClientCtx.isAliveEpoch = isAliveEpoch

local function isConnStillAlive(c)
	if not c then return false end
	local t = type(c)
	if t == "function" then
		return true
	end
	if t == "table" then
		-- Custom Lua signals (e.g. VisualPacket.OnClientEvent) have :Disconnect() without a .Connected boolean!
		if c.Connected == false then return false end
		return type(c.Disconnect) == "function" or c.Connected == true
	end
	local ok, alive = pcall(function() return c.Connected == true end)
	return ok and alive
end

local function regConn(conn)
	if conn then
		local list = ClientCtx.Connections
		if #list >= 256 then
			local writeIdx = 0
			for i = 1, #list do
				local c = list[i]
				if isConnStillAlive(c) then
					writeIdx = writeIdx + 1
					list[writeIdx] = c
				end
			end
			for i = #list, writeIdx + 1, -1 do
				list[i] = nil
			end
		end
		list[#list + 1] = conn
	end
	return conn
end
ClientCtx.regConn = regConn

local function regTask(th)
	if th then
		local list = ClientCtx.Threads
		if #list >= 128 then
			local writeIdx = 0
			for i = 1, #list do
				local cur = list[i]
				if cur and coroutine.status(cur) ~= "dead" then
					writeIdx = writeIdx + 1
					list[writeIdx] = cur
				end
			end
			for i = #list, writeIdx + 1, -1 do
				list[i] = nil
			end
		end
		list[#list + 1] = th
	end
	return th
end
ClientCtx.regTask = regTask

local function regCleanup(fn)
	if type(fn) == "function" then table.insert(ClientCtx.Cleanups, fn) end
	return fn
end
ClientCtx.regCleanup = regCleanup

local function spawnLoop(name, fn)
	local th = task.spawn(function()
		while isAliveEpoch() do
			local ok, err = pcall(fn)
			if not ok then
				warn(("[Fluffy Calamity][%s] %s"):format(tostring(name), tostring(err)))
				task.wait(0.5)
			end
		end
	end)
	return regTask(th)
end
ClientCtx.spawnLoop = spawnLoop

local function notify(title, text, duration)
	if Library and type(Library.Notify) == "function" then
		pcall(Library.Notify, Library, {
			Title = tostring(title or "Fluffy"),
			Description = tostring(text or ""),
			Time = tonumber(duration) or 3,
		})
	end
end
ClientCtx.notify = notify

local smoothPingMs = 55
local smoothWireRttMs = 55
local pingInitialized = false
local lastPingRead = 0
local function refreshPingSamples()
	local t = os.clock()
	if (t - lastPingRead) < 0.25 and pingInitialized then
		return
	end
	lastPingRead = t
	local dataPingMs = nil
	local wireRttMs = nil
	pcall(function()
		local net = Stats:FindFirstChild("Network")
		local srv = net and net:FindFirstChild("ServerStatsItem")
		local dp = srv and srv:FindFirstChild("Data Ping")
		if dp and type(dp.GetValue) == "function" then
			local v = tonumber(dp:GetValue())
			if v and v > 0 and v < 2000 then dataPingMs = v end
		end
	end)
	pcall(function()
		-- LocalPlayer:GetNetworkPing() returns one-way latency in seconds -> RTT ms = v * 2000
		local v = LocalPlayer:GetNetworkPing()
		if type(v) == "number" and v > 0 and v < 2 then
			wireRttMs = v * 2000
		end
	end)

	local effectiveMs = nil
	if wireRttMs and dataPingMs then
		-- Clamp Data Ping replication-queue inflation against true wire RTT (+25% + 12ms server tick margin)
		effectiveMs = math.min(dataPingMs, wireRttMs * 1.25 + 12)
	elseif wireRttMs then
		effectiveMs = wireRttMs
	elseif dataPingMs then
		effectiveMs = dataPingMs
	end

	if effectiveMs then
		if not pingInitialized then
			smoothPingMs = effectiveMs
			smoothWireRttMs = wireRttMs or effectiveMs
			pingInitialized = true
		else
			smoothPingMs = smoothPingMs * 0.65 + effectiveMs * 0.35
			if wireRttMs then
				smoothWireRttMs = smoothWireRttMs * 0.65 + wireRttMs * 0.35
			else
				smoothWireRttMs = smoothPingMs
			end
		end
	end
end

local function getPingMs()
	refreshPingSamples()
	return math.clamp(math.floor(smoothPingMs + 0.5), 10, 800)
end
ClientCtx.getPingMs = getPingMs

local function getWireRttMs()
	refreshPingSamples()
	return math.clamp(math.floor(smoothWireRttMs + 0.5), 10, 800)
end
ClientCtx.getWireRttMs = getWireRttMs

local function getOneWayPingSec()
	refreshPingSamples()
	return math.clamp(smoothWireRttMs * 0.0005, 0.005, 0.40)
end
ClientCtx.getOneWayPingSec = getOneWayPingSec

-- A limit of 0 means "uncapped" on paper only: with it the game ran at 36 to 46 FPS, with 60 at 60 and with 240 at 142.
-- So nobody's limit is touched until they pick one, and afterwards the one from before comes back
local function limitFps(wanted)
	if type(setfpscap) ~= "function" then return end
	if wanted then
		if ENV.__FluffyFpsBefore == nil then
			local ok, now = pcall(function() return getfpscap() end)
			ENV.__FluffyFpsBefore = ok and tonumber(now) and now > 0 and now or 240
		end
		setfpscap(wanted)
	elseif ENV.__FluffyFpsBefore then
		setfpscap(ENV.__FluffyFpsBefore)
		ENV.__FluffyFpsBefore = nil
	end
end

function ClientCtx.applyPerf()
	local own = tonumber(S.perf.fpsCap) or 0
	pcall(limitFps, S.perf.lowPower and 25 or own > 0 and own or nil)
	pcall(function()
		RunService:Set3dRenderingEnabled(not S.perf.disable3d)
	end)
end

local lastWebhookAt = 0
function ClientCtx.sendWebhook(title, description, colorInt)
	if not S.webhook.enabled then return false end
	local url = tostring(S.webhook.url or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if url == "" or not url:find("^https://discord", 1, false) then return false end
	local reqFn = (type(request) == "function" and request)
		or (type(http_request) == "function" and http_request)
		or (syn and type(syn.request) == "function" and syn.request)
		or (fluxus and type(fluxus.request) == "function" and fluxus.request)
	if type(reqFn) ~= "function" then return false end
	local now = os.clock()
	if now - lastWebhookAt < 2.2 then return false end
	lastWebhookAt = now

	task.spawn(function()
		pcall(function()
			local payload = HttpService:JSONEncode({
				username = "Fluffy · Calamity",
				embeds = {
					{
						title = tostring(title or "Calamity Update"),
						description = tostring(description or ""),
						color = tonumber(colorInt) or 0xE8C882,
						footer = { text = ("Fluffy v%s · %s"):format(tostring(ClientCtx.Version), os.date("%H:%M:%S")) },
					},
				},
			})
			reqFn({
				Url = url,
				Method = "POST",
				Headers = { ["Content-Type"] = "application/json" },
				Body = payload,
			})
		end)
	end)
	return true
end

local autoReexecQueued = false
ClientCtx.reloadCode = ('loadstring(game:HttpGet("https://raw.githubusercontent.com/bevankeren/calamity/main/%s?t=" .. tostring(os.time()), true))()'):format(
	ClientCtx.Edition == "Free" and "loader_free.lua" or "loader.lua")
function ClientCtx.setupAutoReexec()
	if autoReexecQueued then return end
	local qot = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
	if type(qot) ~= "function" then return end
	autoReexecQueued = true
	local queued = false
	regConn(LocalPlayer.OnTeleport:Connect(function()
		-- A raid runs on its own server, so whatever starts one needs the hub there too
		if not S.ui.autoReexec and not S.farm.autoRaid and not S.farm.autoHeavenly and not S.farm.rerollFarm and not S.farm.kaitun and not (S.farm.autoBoss and S.farm.bossHop) then return end
		pcall(function() ClientCtx.SaveManager:Save("Teleport") end)
		if queued then return end -- this event fires several times per teleport
		queued = pcall(qot, "getgenv().__FluffyResume = true pcall(function() " .. ClientCtx.reloadCode .. " end)")
	end))
end

function ClientCtx.Unload(opts)
	if ClientCtx.Unloaded or ClientCtx.Unloading then return end
	ClientCtx.Unloading = true
	S.parry.enabled = false
	S.qte.autoClash = false
	S.qte.autoVeilChant = false
	S.qte.autoMomentum = false
	S.farm.enabled = false
	S.farm.rerollFarm = false
	S.farm.rerollReincarnate = false
	S.farm.autoBoss = false
	S.farm.autoRaid = false
	S.farm.autoPhoneJobs = false
	S.farm.autoClanQuests = false
	S.farm.autoHeavenly = false
	-- [premium]
	S.farm.kaitun, S.farm.autoTutorial = false, false
	-- [/premium]
	S.farm.instaKill = false
	S.farm.autoStats = false
	S.quest.enabled = false
	S.esp.enabled = false
	S.move.flyEnabled = false
	S.move.noclipEnabled = false
	S.move.speedEnabled = false
	S.world.fullbright = false
	S.world.noFog = false
	S.world.disablePostFx = false
	local isReexec = (type(opts) == "table" and opts.isReexec == true)
	pcall(function() RunService:Set3dRenderingEnabled(true) end)
	if not isReexec then
		pcall(limitFps)
	end
	for i = #ClientCtx.Cleanups, 1, -1 do
		pcall(ClientCtx.Cleanups[i])
	end
	for _, th in ipairs(ClientCtx.Threads) do
		pcall(task.cancel, th)
	end
	for _, conn in ipairs(ClientCtx.Connections) do
		if type(conn) == "function" then
			pcall(conn)
		elseif conn then
			pcall(function() conn:Disconnect() end)
		end
	end
	table.clear(ClientCtx.Cleanups)
	table.clear(ClientCtx.Threads)
	table.clear(ClientCtx.Connections)
	if Library then
		if Library.Unloaded ~= true and type(Library.Unload) == "function" then
			pcall(Library.Unload, Library)
		end
		if type(Library.Signals) == "table" then
			for i = #Library.Signals, 1, -1 do
				local c = Library.Signals[i]
				Library.Signals[i] = nil
				if c then pcall(function() c:Disconnect() end) end
			end
		end
	end
	ClientCtx.Library = nil
	ClientCtx.ThemeManager = nil
	ClientCtx.SaveManager = nil
	ClientCtx.Window = nil
	if ENV.__FluffyCalamityCtx == ClientCtx then
		ENV.__FluffyCalamityCtx = nil
	end
	if _G.__FluffyCalamityCtx == ClientCtx then
		_G.__FluffyCalamityCtx = nil
	end
	ClientCtx.Unloaded = true
	ClientCtx.Unloading = false
end
