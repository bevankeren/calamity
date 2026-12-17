-- ============================================================================
-- FLUFFY (CALAMITY) — 01 CORE STATE, VERSION GUARD, LIMITS & LIFECYCLE
-- Verified live on GameId = 10771959469, PlaceId = 92364864530407 (PlaceVersion 1295)
-- ============================================================================
if not game:IsLoaded() then
	pcall(function() game.Loaded:Wait() end)
end

-- Unload previous instance cleanly on re-execute
do
	local e = type(getgenv) == "function" and getgenv() or _G
	local seenPrev = {}
	for _, envTbl in ipairs({ e, _G, shared }) do
		if type(envTbl) == "table" then
			local prev = rawget(envTbl, "__FluffyCalamityCtx")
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
					for _, conn in ipairs(prev.Connections or {}) do pcall(function() conn:Disconnect() end) end
				end
			end
		end
	end
end

local ENV = (type(getgenv) == "function" and getgenv()) or _G
local EPOCH = (tonumber(ENV.__FluffyCalamityEpoch) or 0) + 1
ENV.__FluffyCalamityEpoch = EPOCH
if type(setthreadidentity) == "function" then
	pcall(setthreadidentity, 8)
end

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

-- Helper to obtain safe overlay root (strictly gethui() or CoreGui — NEVER PlayerGui,
-- respecting PlayerScripts/InputWatchdog.luau's 60s PlayerGui opaque cover check).
local function getOverlayParent()
	if type(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then return hui end
	end
	return CoreGui
end

-- Clean orphaned Fluffy / UI overlays across gethui(), CoreGui & PlayerGui
do
	local names = {
		CalamityThreatHud = true,
		CalamityHitboxViz = true,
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
			for _, ch in ipairs(root:GetChildren()) do
				if names[ch.Name] then
					pcall(function() ch:Destroy() end)
				elseif (ch:IsA("ScreenGui") or ch:IsA("Folder")) and (
					ch:GetAttribute("FluffyOwner") == "Calamity"
					or ch.Name == "BeverlyLib"
					or ch.Name == "Obsidian"
					or ch.Name == "ObsidianOverlay"
					or ch.Name == "ObsidianLoading"
				) then
					pcall(function() ch:Destroy() end)
				end
			end
		end
	end
end

-- ============================================================================
-- VERSION & UNIVERSE GUARD (VERIFIED BUILD PlaceVersion 1295)
-- Provenance: CALAMITY Universe 10771959469 (2026-12-17, Composite Dump v1295)
-- ============================================================================
local SUPPORTED_PLACES = {
	[92364864530407]  = { name = "CALAMITY (Game)",   gameId = 10771959469, version = 1295, role = "gameplay" },
	[106602008843053] = { name = "CALAMITY (Ranked)", gameId = 10771959469, version = nil,  role = "ranked" },
	[113191753203169] = { name = "CALAMITY (Menu)",   gameId = 10771959469, version = 2404, role = "menu" },
}

local PLACE_ENTRY = SUPPORTED_PLACES[game.PlaceId]
local UNIVERSE_VERIFIED = (game.GameId == 10771959469)
local BUILD_VERIFIED = false
do
	if PLACE_ENTRY then
		BUILD_VERIFIED = (PLACE_ENTRY.version == nil) or (game.PlaceVersion == PLACE_ENTRY.version)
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
-- VERIFIED SERVER LIMITS & STAFF METADATA (PlaceVersion 1295)
-- Provenance:
--   ReplicatedStorage.Networking.Networker (init.luau:408-441)
--   ReplicatedStorage.Titan.Config (SwordClash:1226-1264, Veil:463-472, Cooldowns:2153-2177)
--   ReplicatedStorage.Titan.Guard (Knobs:7-98) & Titan.PerfectDodge (4-16)
--   ReplicatedStorage.EarlyAccess.Team & GroupService(819859458)
-- ============================================================================
local AC_LIMITS = {
	gameId = 10771959469,
	gameplayPlaceId = 92364864530407,
	verifiedPlaceVersion = 1295,
	networker = {
		maxFrameVirtualBytes = 8000,
		minCallVirtualBytes  = 800, -- >10 raw FireServer calls/frame triggers "Flood"
		safeActionsPerSec    = 28,
		minToggleGapSec      = 0.025,
	},
	guard = {
		baseParryWindowSec    = 0.30,  -- Base raise-guard parry window
		perfectParryWindowSec = 0.10,  -- Guard.Knobs.PerfectWindow (first 100ms = guardbreak)
		defReadScale          = 1.40,  -- SkillTree def_read (+40% parry window)
		chainReadScale        = 2.00,  -- Guard.Knobs.Chain (10s after Perfect Parry)
		riposteMissScale      = 1.50,  -- Keystones ks_counter (50% longer miss lockout)
		parryMissCooldownSec  = 0.55,  -- Conservative post-drop/miss guard cooldown estimate
		minHoldSec            = 0.14,  -- Minimum block hold to cover server tick + HitLength (0.08s)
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
	local LIB_PIN  = "https://raw.githubusercontent.com/bevankeren/BeverlyLIB/b2dc65c/"
	local LIB_REV  = "b2dc65c"
	local LIB_URL  = LIB_REPO .. "Library.lua?v=" .. LIB_REV
	local TM_URL   = LIB_REPO .. "addons/ThemeManager.lua?v=" .. LIB_REV
	local SM_URL   = LIB_REPO .. "addons/SaveManager.lua?v=" .. LIB_REV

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

-- ============================================================================
-- SHARED CLIENT CONTEXT & CONFIGURATION TABLE
-- ============================================================================
local ClientCtx = {
	Version          = "1.1",
	Edition          = "Premium", -- "Premium" (main.lua) | "Free" (main_free.lua)
	AllowAutoQTE     = true,      -- Automatically forced false in main_free.lua
	UniverseVerified = UNIVERSE_VERIFIED,
	BuildVerified    = BUILD_VERIFIED,
	PlaceRole        = PLACE_ENTRY and PLACE_ENTRY.role or "unknown",
	Epoch            = EPOCH,
	Unloading        = false,
	Unloaded         = false,
	StaffPaused      = false,
	ActiveStaff      = {},
	Connections      = {},
	Threads          = {},
	Cleanups         = {},
	Toggles          = {},
	Library          = Library,
	ThemeManager     = ThemeManager,
	SaveManager      = SaveManager,
	Window           = nil,
	AC_LIMITS        = AC_LIMITS,
	STAFF_META       = STAFF_META,
	getOverlayParent = getOverlayParent,
}

local S = {
	version = ClientCtx.Version,
	parry = {
		enabled           = false,
		mode              = "Smart (Parry+Dodge)", -- "Smart (Parry+Dodge)" | "Parry Only" | "Dodge Only"
		parryChance       = 100,                   -- 1..100% per-threat activation roll
		aimPerfectParry   = true,                  -- Aim inside first 100ms PerfectWindow
		humanizerJitterMs = 12,                    -- 0..40ms random timing jitter
		feintOwnSwing     = true,                  -- Auto M2-feint own windup before emergency Parry/Dodge
		directionalRoll   = true,                  -- Roll laterally ("A"/"D") or back ("S") instead of neutral dash
		cancelOnFeint     = true,                  -- Drop guard immediately when attacker feints/cancels
		respectCounters   = true,                  -- Never false-parry CounterKick.Stance / MoonGuard.Pose
		parryPlayers      = true,
		parryNpcs         = true,                  -- Kaisen sorcerers, curse users, guards
		parryCurses       = true,                  -- Curse spirits & mammoth encounters
		parryShikigami    = true,                  -- Ten Shadows, Rika, Mahoraga
		parryProjectiles  = true,                  -- Arrows, bullets, slashes, beams, thrown tools
		parryAoE          = true,                  -- Domain/AoE bursts & ground eruptions
		range             = 45,                    -- Melee/midrange scan buffer (+projectile dynamic range up to 260)
		pingComp          = true,
		pingWeight        = 0.92,
		leadMs            = 18,                    -- Extra frame/dispatch lead in ms
		holdMs            = 165,                   -- Block hold duration in ms
		extraRange        = 2.5,                   -- Hitbox safety padding in studs
		showHitboxes      = false,                 -- 3D Hitbox Visualizer in CoreGui
		threatHud         = false,                 -- Compact floating threat & posture HUD
		notifyResponse    = false,                 -- Toast alerts on parry/dodge
	},
	qte = {
		autoClash       = false, -- ClashChant (SwordClash, FistClash, BeamClash)
		clashMinMs      = 145,   -- Clamped >= 135ms (server Least = 110ms)
		clashMaxMs      = 210,
		autoVeilChant   = false, -- VeilChant ({Z, X, C})
		veilMinMs       = 140,
		veilMaxMs       = 205,
		autoMomentum    = false, -- MomentumQTE (server-synced beat trigger)
		momentumOffsetMs = 68,   -- Offset inside MomentumFor window (default 350ms)
	},
	guard = {
		staffGuard  = true,
		staffAction = "Pause", -- "Pause" | "Notify" | "Hop"
		antiAfk     = true,
	},
	esp = {
		combatInfo   = false, -- Lightweight read-only Enemy Posture / Weapon / Unsensed / Counter tag
		maxDistance  = 350,
		showPlayers  = true,
		showBosses   = true,
		showUnsensed = true,  -- Highlights Toji / MakiAwakened (Energy == "none") invisible to in-game Sense
	},
	perf = {
		lowPower  = false,
		fpsCap    = 0,
		disable3d = false,
	},
	ui = {
		hideName   = false,
		showIsland = true,
		autoReexec = false,
	},
}
ClientCtx.S = S
ENV.__FluffyCalamityCtx = ClientCtx

-- ============================================================================
-- LIFECYCLE, PING, NOTIFICATIONS & CLEAN UNLOAD
-- ============================================================================
local function isAliveEpoch()
	return (not ClientCtx.Unloading) and (not ClientCtx.Unloaded) and ENV.__FluffyCalamityEpoch == EPOCH
end
ClientCtx.isAliveEpoch = isAliveEpoch

local function regConn(conn)
	if conn then table.insert(ClientCtx.Connections, conn) end
	return conn
end
ClientCtx.regConn = regConn

local function regTask(th)
	if th then table.insert(ClientCtx.Threads, th) end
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
local lastPingRead = 0
local function getPingMs()
	local t = os.clock()
	if t - lastPingRead >= 0.25 then
		lastPingRead = t
		local rawMs = nil
		pcall(function()
			local net = Stats:FindFirstChild("Network")
			local srv = net and net:FindFirstChild("ServerStatsItem")
			local dp = srv and srv:FindFirstChild("Data Ping")
			if dp and type(dp.GetValue) == "function" then
				local v = tonumber(dp:GetValue())
				if v and v > 0 and v < 2000 then rawMs = v end
			end
		end)
		if not rawMs then
			pcall(function()
				local v = LocalPlayer:GetNetworkPing()
				if type(v) == "number" and v > 0 and v < 2 then
					rawMs = v * 1000
				end
			end)
		end
		if rawMs then
			smoothPingMs = smoothPingMs * 0.7 + rawMs * 0.3
		end
	end
	return math.clamp(math.floor(smoothPingMs + 0.5), 10, 800)
end
ClientCtx.getPingMs = getPingMs

function ClientCtx.applyPerf()
	pcall(function()
		if type(setfpscap) == "function" then
			if S.perf.lowPower then
				setfpscap(25)
			elseif tonumber(S.perf.fpsCap) and S.perf.fpsCap > 0 then
				setfpscap(S.perf.fpsCap)
			else
				setfpscap(0)
			end
		end
	end)
	pcall(function()
		RunService:Set3dRenderingEnabled(not S.perf.disable3d)
	end)
end

local autoReexecQueued = false
function ClientCtx.setupAutoReexec()
	if autoReexecQueued then return end
	local qot = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
	if type(qot) ~= "function" then return end
	autoReexecQueued = true
	regConn(LocalPlayer.OnTeleport:Connect(function()
		if not S.ui.autoReexec then return end
		pcall(function()
			local targetFile = (ClientCtx.Edition == "Free") and "loader_free.lua" or "loader.lua"
			local url = "https://raw.githubusercontent.com/bevankeren/calamity/main/" .. targetFile
			qot(('pcall(function() loadstring(game:HttpGet(%q .. "?t=" .. tostring(os.time()), true))() end)'):format(url))
		end)
	end))
end

function ClientCtx.Unload(opts)
	if ClientCtx.Unloaded or ClientCtx.Unloading then return end
	ClientCtx.Unloading = true
	S.parry.enabled = false
	S.qte.autoClash = false
	S.qte.autoVeilChant = false
	S.qte.autoMomentum = false
	S.esp.combatInfo = false
	pcall(function() RunService:Set3dRenderingEnabled(true) end)
	pcall(function() if type(setfpscap) == "function" then setfpscap(0) end end)
	for i = #ClientCtx.Cleanups, 1, -1 do
		pcall(ClientCtx.Cleanups[i])
	end
	for _, th in ipairs(ClientCtx.Threads) do
		pcall(task.cancel, th)
	end
	for _, conn in ipairs(ClientCtx.Connections) do
		pcall(function() conn:Disconnect() end)
	end
	table.clear(ClientCtx.Cleanups)
	table.clear(ClientCtx.Threads)
	table.clear(ClientCtx.Connections)
	if not (opts and opts.isReexec) and Library and type(Library.Unload) == "function" then
		pcall(Library.Unload, Library)
	end
	ClientCtx.Unloaded = true
	ClientCtx.Unloading = false
end

-- ============================================================================
-- FLUFFY (CALAMITY) — 02 GAME ADAPTERS, DEFENSE STATE GATES & SAFE INPUT
-- Zero-hook architecture: uses live ReplicatedStorage modules & signals only.
-- ============================================================================
local GameAdapter = {
	ready = false,
	EntityReplicator = nil,
	EntityPacket = nil,
	VisualPacket = nil,
	VirtualKeys = nil,
	Guard = nil,
	PerfectDodge = nil,
	WeaponStats = nil,
	SkillTree = nil,
	Flow = nil,
	SafeZone = nil,
	Remotes = nil,
	-- Local virtual defense state tracking
	ourBlockHeld = false,
	ourBlockDownAt = 0,
	ourBlockReleaseAt = 0,
	lastBlockFireAt = 0,
	lastDashFireAt = 0,
	lastFeintFireAt = 0,
	lastPerfectParryAt = 0,
	serverParryReadyAt = 0,
	serverDodgeReadyAt = 0,
	inputTimestamps = {},
}
ClientCtx.GameAdapter = GameAdapter

do
	local function tryRequire(inst)
		if not inst or not inst:IsA("ModuleScript") then return nil end
		local ok, mod = pcall(require, inst)
		return ok and mod or nil
	end

	function GameAdapter.init()
		if GameAdapter.ready then return true end
		local networking = ReplicatedStorage:FindFirstChild("Networking")
		local packets = networking and networking:FindFirstChild("Packets")
		local entityDir = ReplicatedStorage:FindFirstChild("Entity")
		local replDir = entityDir and entityDir:FindFirstChild("Replicators")
		local utilDir = ReplicatedStorage:FindFirstChild("Utilities")
		local enumsDir = utilDir and utilDir:FindFirstChild("Enums")
		local titanDir = ReplicatedStorage:FindFirstChild("Titan")

		GameAdapter.EntityPacket     = packets and tryRequire(packets:FindFirstChild("EntityPacket")) or nil
		GameAdapter.VisualPacket     = packets and tryRequire(packets:FindFirstChild("VisualPacket")) or nil
		GameAdapter.EntityReplicator = replDir and tryRequire(replDir:FindFirstChild("EntityReplicator")) or nil
		GameAdapter.VirtualKeys      = enumsDir and tryRequire(enumsDir:FindFirstChild("VirtualKeys")) or nil
		GameAdapter.Guard            = titanDir and tryRequire(titanDir:FindFirstChild("Guard")) or nil
		GameAdapter.PerfectDodge     = titanDir and tryRequire(titanDir:FindFirstChild("PerfectDodge")) or nil
		GameAdapter.WeaponStats      = titanDir and tryRequire(titanDir:FindFirstChild("WeaponStats")) or nil
		GameAdapter.SkillTree        = titanDir and tryRequire(titanDir:FindFirstChild("SkillTree")) or nil
		GameAdapter.Flow             = titanDir and tryRequire(titanDir:FindFirstChild("Flow")) or nil
		GameAdapter.SafeZone         = titanDir and tryRequire(titanDir:FindFirstChild("SafeZone")) or nil
		GameAdapter.Remotes          = titanDir and titanDir:FindFirstChild("Remotes") or nil

		GameAdapter.ready = (GameAdapter.EntityPacket ~= nil and GameAdapter.VisualPacket ~= nil)
		return GameAdapter.ready
	end

	GameAdapter.init()

	-- Clean release of any held virtual block on script unload
	regCleanup(function()
		if GameAdapter.ourBlockHeld then
			GameAdapter.ourBlockHeld = false
			pcall(function()
				if GameAdapter.VirtualKeys and GameAdapter.VirtualKeys.IsDown("Block") then
					GameAdapter.VirtualKeys.Press("Block", false)
				elseif GameAdapter.EntityPacket and GameAdapter.EntityPacket.Input then
					GameAdapter.EntityPacket.Input:Fire("Block", false, {})
				end
			end)
		end
	end)

	-- Packet rate guard strictly below Networker "Flood" threshold (8000 virtual bytes/frame)
	local function allowPacketNow()
		local now = os.clock()
		local ts = GameAdapter.inputTimestamps
		for i = #ts, 1, -1 do
			if now - ts[i] > 1.0 then
				table.remove(ts, i)
			end
		end
		if #ts >= AC_LIMITS.networker.safeActionsPerSec then
			return false
		end
		ts[#ts + 1] = now
		return true
	end

	function GameAdapter.getLocalRig()
		local er = GameAdapter.EntityReplicator
		return er and er.Entity or nil
	end

	function GameAdapter.getLocalBehavior()
		local rig = GameAdapter.getLocalRig()
		return rig and rig.Behavior or nil
	end

	function GameAdapter.getLocalCharacter()
		local ch = LocalPlayer.Character
		if not ch or not ch.Parent then return nil, nil, nil end
		local hrp = ch:FindFirstChild("HumanoidRootPart") or ch.PrimaryPart
		local hum = ch:FindFirstChildOfClass("Humanoid")
		if not hrp or not hum or hum.Health <= 0 then return nil, nil, nil end
		return ch, hrp, hum
	end

	function GameAdapter.isMenuBlocked()
		if LocalPlayer:GetAttribute("InMenu") == true or LocalPlayer:GetAttribute("InDialogue") == true then
			return true
		end
		if LocalPlayer:GetAttribute("InCutscene") == true or LocalPlayer:GetAttribute("StoryScene") then
			return true
		end
		return false
	end

	local INCAP_BEHAVIORS = {
		"Dead", "Knocked", "Ragdolled", "Ragdoll",
		"Gripped", "AssassinationGrabbed", "HookShotGrabbed", "RepressGrabbed",
		"TrueStun", "Stun", "Guardbreak",
	}

	function GameAdapter.getDefenseState()
		local now = os.clock()
		local ch, hrp, hum = GameAdapter.getLocalCharacter()
		if not ch then
			return { ok = false, reason = "no_character" }
		end
		if ClientCtx.StaffPaused then
			return { ok = false, reason = "staff_paused" }
		end
		if GameAdapter.isMenuBlocked() then
			return { ok = false, reason = "in_menu" }
		end
		if ch:GetAttribute("Died") or ch:GetAttribute("Limp") == true or ch:GetAttribute("HeldAt") ~= nil or ch:GetAttribute("Kneeling") then
			return { ok = false, reason = "char_incapacitated" }
		end
		if ch:GetAttribute("SpawnProtected") == true then
			return { ok = false, reason = "spawn_protected" }
		end

		local beh = GameAdapter.getLocalBehavior()
		local stunned = false
		local guardbroken = false
		local swinging = false
		local blocking = GameAdapter.ourBlockHeld
		local blockCd = false
		local parryCd = false
		local dashCd = false
		local inAction = false

		if beh then
			for _, bName in ipairs(INCAP_BEHAVIORS) do
				if beh:GetBehavior(bName) ~= nil then
					if bName == "Guardbreak" then
						guardbroken = true
					else
						stunned = true
					end
				end
			end
			if beh:HasTag("Stun") or beh:HasTag("TrueStun") or beh:HasTag("Ragdoll") then
				stunned = true
			end
			if beh:GetBehavior("Block") ~= nil or beh:GetBehavior("Blocking") ~= nil or beh:GetBehavior("Parry") ~= nil then
				blocking = true
			end
			if beh:GetBehavior("Swing") ~= nil or beh:HasTag("Swing") then
				swinging = true
			end
			if beh:GetBehavior("Action") ~= nil or beh:HasTag("Action") then
				inAction = true
			end
			blockCd = beh:HasCooldown("Block")
			parryCd = beh:HasCooldown("Parry")
			dashCd  = beh:HasCooldown("Dash")
		end

		local stateAttr = tostring(ch:GetAttribute("state") or "")
		if stateAttr == "Stun" or stateAttr == "Guardbreak" or stateAttr == "Ragdoll" then
			stunned = true
		elseif stateAttr == "Block" then
			blocking = true
		end

		local canParry = (not stunned) and (not guardbroken) and (not blockCd) and (not parryCd)
			and (now >= GameAdapter.serverParryReadyAt)
		local canDodge = (not stunned) and (not guardbroken) and (not dashCd)
			and (now >= GameAdapter.serverDodgeReadyAt)

		return {
			ok          = (not stunned) and (not guardbroken),
			canParry    = canParry,
			canDodge    = canDodge,
			blocking    = blocking,
			swinging    = swinging,
			inAction    = inAction,
			stunned     = stunned,
			guardbroken = guardbroken,
			posture     = tonumber(ch:GetAttribute("Posture")) or 0,
			weapon      = tostring(ch:GetAttribute("Weapon") or "Fist"),
			hpPct       = math.floor((hum.Health / math.max(hum.MaxHealth, 1)) * 100 + 0.5),
			moveSpeed   = math.floor(Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z).Magnitude * 10 + 0.5) / 10,
		}
	end

	-- Compute effective Parry & Perfect Parry window for LocalPlayer based on owned SkillTree nodes
	function GameAdapter.getEffectiveParryWindows()
		local now = os.clock()
		local baseWin = AC_LIMITS.guard.baseParryWindowSec
		local perfWin = AC_LIMITS.guard.perfectParryWindowSec
		local st = GameAdapter.SkillTree
		if st and type(st.OwnedOf) == "function" then
			local ok, owned = pcall(st.OwnedOf, LocalPlayer)
			if ok and type(owned) == "table" then
				if owned["def_read"] == true then
					baseWin = baseWin * AC_LIMITS.guard.defReadScale
				end
				if owned["def_perfect.chain"] == true and (now - GameAdapter.lastPerfectParryAt) <= 10.0 then
					baseWin = baseWin * AC_LIMITS.guard.chainReadScale
				end
			end
		end
		if LocalPlayer:GetAttribute("FlowClarity") == true then
			baseWin = baseWin * 2.0
		end
		return baseWin, perfWin
	end

	function GameAdapter.hasRiposteKeystone()
		local st = GameAdapter.SkillTree
		if st and type(st.OwnedOf) == "function" then
			local ok, owned = pcall(st.OwnedOf, LocalPlayer)
			if ok and type(owned) == "table" then
				return owned["ks_counter"] == true
			end
		end
		return false
	end

	-- Feint own M1/Critical windup (M2) right before defensive action
	function GameAdapter.tapFeint()
		local now = os.clock()
		if now - GameAdapter.lastFeintFireAt < 0.12 then return false end
		if not allowPacketNow() then return false end
		GameAdapter.lastFeintFireAt = now
		local vk = GameAdapter.VirtualKeys
		if vk and type(vk.Tap) == "function" then
			pcall(vk.Tap, "M2")
			return true
		end
		local ep = GameAdapter.EntityPacket
		if ep and ep.Input then
			pcall(function()
				ep.Input:Fire("M2", true, {})
				task.delay(0.05, function()
					if isAliveEpoch() then pcall(function() ep.Input:Fire("M2", false, {}) end) end
				end)
			end)
			return true
		end
		return false
	end

	-- Edge-triggered Block Raise (Parry)
	function GameAdapter.pressBlock(holdSec, needFeintFirst)
		GameAdapter.init()
		local now = os.clock()
		if now - GameAdapter.lastBlockFireAt < AC_LIMITS.networker.minToggleGapSec then
			return false, "rate_gap"
		end
		if not allowPacketNow() then
			return false, "flood_guard"
		end

		if needFeintFirst and S.parry.feintOwnSwing then
			GameAdapter.tapFeint()
		end

		-- If player or script already holds Block, drop & re-raise on next sub-tick only if safe;
		-- if our own block is already fresh (< 75ms old), keep it!
		if GameAdapter.ourBlockHeld then
			if (now - GameAdapter.ourBlockDownAt) <= 0.075 then
				GameAdapter.ourBlockReleaseAt = math.max(GameAdapter.ourBlockReleaseAt, now + (holdSec or 0.165))
				return true, "extended_fresh"
			end
			GameAdapter.releaseBlock("refresh_parry")
		end

		GameAdapter.lastBlockFireAt = now
		GameAdapter.ourBlockHeld = true
		GameAdapter.ourBlockDownAt = now
		GameAdapter.ourBlockReleaseAt = now + math.clamp(tonumber(holdSec) or 0.165, 0.11, 0.45)

		local vk = GameAdapter.VirtualKeys
		if vk and type(vk.Press) == "function" then
			pcall(vk.Press, "Block", true)
		elseif GameAdapter.EntityPacket and GameAdapter.EntityPacket.Input then
			pcall(function() GameAdapter.EntityPacket.Input:Fire("Block", true, {}) end)
		else
			GameAdapter.ourBlockHeld = false
			return false, "no_adapter"
		end
		return true, "raised"
	end

	function GameAdapter.releaseBlock(reason)
		if not GameAdapter.ourBlockHeld then return false end
		local now = os.clock()
		GameAdapter.ourBlockHeld = false
		GameAdapter.ourBlockReleaseAt = 0

		-- If guard was dropped without landing a parry/block, record conservative miss cooldown
		if reason == "feint_cancel" or reason == "expired" then
			local cd = AC_LIMITS.guard.parryMissCooldownSec
			if GameAdapter.hasRiposteKeystone() then
				cd = cd * AC_LIMITS.guard.riposteMissScale
			end
			GameAdapter.serverParryReadyAt = math.max(GameAdapter.serverParryReadyAt, now + cd * 0.5)
		end

		local vk = GameAdapter.VirtualKeys
		if vk and type(vk.Press) == "function" then
			pcall(vk.Press, "Block", false)
		elseif GameAdapter.EntityPacket and GameAdapter.EntityPacket.Input then
			pcall(function() GameAdapter.EntityPacket.Input:Fire("Block", false, {}) end)
		end
		return true
	end

	-- Wall-checked Directional Roll Solver ("A" | "D" | "S" | "W")
	-- Uses PerfectDodge.Solid exclusion filter so we never roll into solid walls!
	function GameAdapter.solveRollDirection(threatOrigin, threatDir, preferLateral)
		local ch, hrp = GameAdapter.getLocalCharacter()
		if not ch or not hrp then return "S" end
		if not S.parry.directionalRoll then
			return nil
		end

		-- If player is actively holding a movement key, respect their natural roll direction
		-- UNLESS an unparryable linear beam requires a lateral dodge and they're walking straight into it!
		local cf = hrp.CFrame
		local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
		if look.Magnitude < 0.01 then look = Vector3.new(0, 0, -1) else look = look.Unit end
		if right.Magnitude < 0.01 then right = Vector3.new(1, 0, 0) else right = right.Unit end

		local candidates = {}
		local attackVec = nil
		if typeof(threatDir) == "Vector3" and Vector3.new(threatDir.X, 0, threatDir.Z).Magnitude > 0.05 then
			attackVec = Vector3.new(threatDir.X, 0, threatDir.Z).Unit
		elseif typeof(threatOrigin) == "Vector3" then
			local d = hrp.Position - threatOrigin
			local flat = Vector3.new(d.X, 0, d.Z)
			if flat.Magnitude > 0.05 then attackVec = flat.Unit end
		end

		local dirMap = {
			{ key = "D", vec = right },
			{ key = "A", vec = -right },
			{ key = "S", vec = -look },
			{ key = "W", vec = look },
		}

		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		rayParams.RespectCanCollide = true
		local world = Workspace:FindFirstChild("World")
		local excl = { ch }
		if world then
			if world:FindFirstChild("Entities") then excl[#excl + 1] = world.Entities end
			if world:FindFirstChild("Debris") then excl[#excl + 1] = world.Debris end
		end
		rayParams.FilterDescendantsInstances = excl

		local bestKey = "D"
		local bestScore = -1e9
		for _, cand in ipairs(dirMap) do
			local hit = Workspace:Raycast(hrp.Position, cand.vec * 11, rayParams)
			local clearance = hit and (hit.Position - hrp.Position).Magnitude or 11
			local score = clearance * 2.0

			if attackVec then
				-- Perpendicularity = 1 - |dot(cand.vec, attackVec)|
				local absDot = math.abs(cand.vec:Dot(attackVec))
				if preferLateral then
					score = score + (1.0 - absDot) * 14.0
				else
					-- Away from origin prefers positive dot with (me - origin)
					score = score + cand.vec:Dot(attackVec) * 8.0 + (1.0 - absDot) * 5.0
				end
			end

			-- Slight tie-breaker toward user's current MoveDirection if safe
			local hum = ch:FindFirstChildOfClass("Humanoid")
			if hum and hum.MoveDirection.Magnitude > 0.2 then
				score = score + cand.vec:Dot(hum.MoveDirection.Unit) * 2.5
			end

			if score > bestScore then
				bestScore = score
				bestKey = cand.key
			end
		end
		return bestKey
	end

	function GameAdapter.fireDodge(dirKey, needFeintFirst)
		GameAdapter.init()
		local now = os.clock()
		if now - GameAdapter.lastDashFireAt < 0.20 then
			return false, "dash_rate_gap"
		end
		if not allowPacketNow() then
			return false, "flood_guard"
		end

		if GameAdapter.ourBlockHeld then
			GameAdapter.releaseBlock("switch_to_dodge")
		end
		if needFeintFirst and S.parry.feintOwnSwing then
			GameAdapter.tapFeint()
		end

		GameAdapter.lastDashFireAt = now
		GameAdapter.serverDodgeReadyAt = now + 0.65 -- conservative re-fire lock; Behavior DashCooldown governs actual CD

		local ep = GameAdapter.EntityPacket
		if ep and ep.Input then
			pcall(function()
				ep.Input:Fire("Dash", true, dirKey)
				task.delay(0.06, function()
					if isAliveEpoch() then
						pcall(function() ep.Input:Fire("Dash", false, dirKey) end)
					end
				end)
			end)
			return true, dirKey or "neutral"
		elseif GameAdapter.VirtualKeys then
			pcall(GameAdapter.VirtualKeys.Tap, "Dash")
			return true, "virtual_tap"
		end
		return false, "no_adapter"
	end

	function GameAdapter.fireHotbarMove(moveName)
		GameAdapter.init()
		if not moveName or moveName == "" then return false end
		local barNow = LocalPlayer:GetAttribute("BarNow")
		local attrName = (barNow == 3 and "HotbarSlot3") or (barNow == 2 and "HotbarSlot2") or "HotbarSlot"
		local slotNum = nil
		for _, container in ipairs({ LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character }) do
			local tool = container and container:FindFirstChild(moveName)
			local s = tool and tool:GetAttribute(attrName)
			if type(s) == "number" and s >= 1 and s <= 10 then
				slotNum = math.floor(s)
				break
			end
		end
		if not slotNum then return false end
		if not allowPacketNow() then return false end
		local ep = GameAdapter.EntityPacket
		if ep and ep.HotbarAbility then
			pcall(function() ep.HotbarAbility:Fire(slotNum) end)
			return true, slotNum
		end
		return false
	end
end

-- ============================================================================
-- FLUFFY (CALAMITY) — 03 VERIFIED ANIMATION CATALOG (PlaceVersion 1295)
-- Auto-compiled from live DataModel (721 instances / 631 unique IDs + WeaponStats.K.HitAt)
-- Coverage: 258 Attack IDs | 4 Counter Stances | 373 Non-Threat IDs
-- ============================================================================
local AnimCatalog = {}
ClientCtx.AnimCatalog = AnimCatalog

AnimCatalog.WEAPON_REACH = {
	["Axe"] = 9.0,
	["Feral"] = 7.0,
	["Fist"] = 7.0,
	["InvertedSpear"] = 7.0,
	["Kamutoke"] = 8.5,
	["Katana"] = 8.0,
	["PlayfulCloud"] = 9.0,
	["Rapier"] = 8.5,
	["SplitSoul"] = 9.0,
	["Staff"] = 8.0,
	["Tanto"] = 7.0,
	["ThousandMiles"] = 9.8,
}

AnimCatalog.WEAPON_RANGE = {
	["Bow"] = 140.0,
	["DualPistols"] = 78.0,
	["Glock"] = 72.0,
}

AnimCatalog.COUNTER_STANCES = {
	["113368956609338"] = { src = "Strength:CounterKick_Stance", duration = 1.05 },
	["125443144372937"] = { src = "Mantis:Guard_Stance", duration = 0.9 },
	["138275599181329"] = { src = "Mahoraga:Brace_Stance", duration = 0.6 },
	["73194086690704"] = { src = "Katana:MoonGuard_Pose", duration = 0.85 },
}

AnimCatalog.ATTACKS = {
	["123140303330874"] = { src = "Axe:ClawSlam", cat = "weapon_skill", hitAt = 0.46, len = 1.7, reach = 12.0, width = 7.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["85179806198173"] = { src = "Axe:Critical", cat = "weapon_heavy", hitAt = 0.55, len = 1.3715, reach = 11.5, width = 9.0, shape = "lane", resp = "parry", guardbreak = true },
	["116313779610588"] = { src = "Axe:M1_1", cat = "weapon_m1", hitAt = 0.3833, len = 0.6667, reach = 9.0, width = 6.5, shape = "lane", resp = "parry" },
	["133885005498321"] = { src = "Axe:M1_2", cat = "weapon_m1", hitAt = 0.3667, len = 0.6667, reach = 9.0, width = 6.5, shape = "lane", resp = "parry" },
	["85837361060590"] = { src = "Axe:M1_3", cat = "weapon_m1", hitAt = 0.4167, len = 0.6667, reach = 9.0, width = 6.5, shape = "lane", resp = "parry" },
	["79203493319419"] = { src = "Axe:M1_4", cat = "weapon_m1", hitAt = 0.4167, len = 0.6667, reach = 9.0, width = 6.5, shape = "lane", resp = "parry", guardbreak = true },
	["81091404480589"] = { src = "BloodManipulation:BloodEdge", cat = "skill_melee", hitAt = 0.32, len = 1.4333, reach = 12.0, width = 7.5, shape = "lane", resp = "parry", multiHits = { 0.72 } },
	["97306678859152"] = { src = "BloodManipulation:CrimsonBinding_Squeeze", cat = "skill_ranged", hitAt = 0.45, len = 2.0667, reach = 22.0, width = 7.0, shape = "ray", resp = "parry" },
	["124525089567846"] = { src = "BloodManipulation:CrimsonBinding_Throw", cat = "skill_ranged", hitAt = 0.3, len = 1.7333, reach = 24.0, width = 7.0, shape = "ray", resp = "parry" },
	["85167536180124"] = { src = "BloodManipulation:PiercingBlood", cat = "skill_beam", hitAt = 0.96, len = 1.4667, reach = 95.0, width = 6.5, shape = "ray", resp = "dodge", unparryable = true, preferLateral = true },
	["87843886115166"] = { src = "BloodManipulation:TwinStreams", cat = "skill_ranged", hitAt = 0.367, len = 0.9667, reach = 18.0, width = 9.0, shape = "cone", resp = "parry" },
	["78143091779610"] = { src = "Bow:BowRain_Cast", cat = "weapon_ranged", hitAt = 0.55, len = 1.2333, reach = 20.0, width = 14.0, shape = "circle", resp = "parry", deferProjectile = true },
	["93580845880082"] = { src = "Bow:Shot", cat = "weapon_ranged", hitAt = 0.2333, len = 0.4833, reach = 18.0, width = 4.5, shape = "ray", resp = "parry", deferFarProjectile = true },
	["90620047760829"] = { src = "Combat:AirKick", cat = "weapon_aerial", hitAt = 0.65, len = 1.8333, reach = 11.0, width = 8.0, shape = "lane", resp = "parry", guardbreak = true },
	["96976454821893"] = { src = "Curse_Centipede:Bite", cat = "curse", hitAt = 0.44, len = 1.0, reach = 11.5, width = 7.5, shape = "lane", resp = "parry" },
	["93560530128633"] = { src = "Curse_Centipede:Rear", cat = "curse", hitAt = 0.52, len = 1.55, reach = 13.5, width = 12.0, shape = "circle", resp = "parry" },
	["131402032639334"] = { src = "Curse_Centipede:Thrash", cat = "curse", hitAt = 0.52, len = 1.4, reach = 13.5, width = 12.0, shape = "circle", resp = "parry" },
	["135198146086115"] = { src = "Curse_FlyHead:Bite", cat = "curse", hitAt = 0.44, len = 1.0, reach = 11.5, width = 7.5, shape = "lane", resp = "parry" },
	["109761146920747"] = { src = "Curse_Mantis:Charge", cat = "curse", hitAt = 0.22, len = 0.5, reach = 11.5, width = 7.5, shape = "lane", resp = "parry" },
	["97236356899841"] = { src = "Curse_Mantis:Combo", cat = "curse", hitAt = 0.52, len = 1.7, reach = 11.5, width = 7.5, shape = "lane", resp = "parry" },
	["104715325565871"] = { src = "Curse_Mantis:Hurl", cat = "curse", hitAt = 0.52, len = 2.2, reach = 26.0, width = 7.5, shape = "ray", resp = "parry" },
	["95708904260365"] = { src = "Curse_Mantis:Lunge", cat = "curse", hitAt = 0.52, len = 1.35, reach = 11.5, width = 7.5, shape = "lane", resp = "parry" },
	["110801630580031"] = { src = "Curse_Mantis:Reap", cat = "curse", hitAt = 0.52, len = 1.7, reach = 11.5, width = 7.5, shape = "lane", resp = "parry" },
	["105010360915094"] = { src = "Curse_Mantis:Slash", cat = "curse", hitAt = 0.484, len = 1.1, reach = 11.5, width = 7.5, shape = "lane", resp = "parry" },
	["76088161360647"] = { src = "Curse_Serpent:Bite", cat = "curse", hitAt = 0.506, len = 1.15, reach = 11.5, width = 7.5, shape = "lane", resp = "parry" },
	["72335489310804"] = { src = "Curse_Serpent:Coil", cat = "curse", hitAt = 0.52, len = 2.24, reach = 13.5, width = 12.0, shape = "circle", resp = "parry" },
	["121866472311028"] = { src = "Curse_Serpent:Spit", cat = "curse", hitAt = 0.484, len = 1.1, reach = 26.0, width = 7.5, shape = "ray", resp = "parry" },
	["80158729694011"] = { src = "Curse_Serpent:Whip", cat = "curse", hitAt = 0.52, len = 1.35, reach = 11.5, width = 7.5, shape = "lane", resp = "parry" },
	["74769367821449"] = { src = "Curse_Spider:Bite", cat = "curse", hitAt = 0.462, len = 1.05, reach = 11.5, width = 7.5, shape = "lane", resp = "parry" },
	["106802717844798"] = { src = "Curse_Spider:Pounce", cat = "curse", hitAt = 0.52, len = 1.35, reach = 11.5, width = 7.5, shape = "lane", resp = "parry" },
	["118900049975677"] = { src = "Curse_Spider:Slam", cat = "curse", hitAt = 0.52, len = 1.6, reach = 13.5, width = 12.0, shape = "circle", resp = "parry" },
	["80726661054920"] = { src = "Curse_Spider:Spray", cat = "curse", hitAt = 0.52, len = 2.0, reach = 26.0, width = 7.5, shape = "ray", resp = "parry" },
	["79639527463299"] = { src = "Curse_Spider:Web", cat = "curse", hitAt = 0.52, len = 1.3, reach = 26.0, width = 7.5, shape = "ray", resp = "parry" },
	["70670447622331"] = { src = "DisasterFlames:FireBlast_Cast", cat = "skill_ranged", hitAt = 0.45, len = 1.5, reach = 16.0, width = 8.0, shape = "cone", resp = "parry", deferFarProjectile = true },
	["105885520781405"] = { src = "DisasterFlames:HeatedBurst", cat = "skill_melee", hitAt = 0.36, len = 1.2333, reach = 14.0, width = 9.0, shape = "lane", resp = "parry" },
	["114956798738306"] = { src = "Domain:Disaster Flames:CoffinoftheIronMountain", cat = "domain", hitAt = 0.45, len = 0.8333, reach = 38.0, width = 38.0, shape = "circle", resp = "dodge", unparryable = true },
	["89124265115072"] = { src = "Domain:Limitless:UnlimitedVoid", cat = "domain", hitAt = 0.3667, len = 0.6667, reach = 38.0, width = 38.0, shape = "circle", resp = "dodge", unparryable = true },
	["88534068157670"] = { src = "Domain:Projection Sorcery:TimeCellMoonPalace", cat = "domain", hitAt = 0.1833, len = 0.3333, reach = 38.0, width = 38.0, shape = "circle", resp = "dodge", unparryable = true },
	["92331929606114"] = { src = "Domain:Rika:AuthenticMutualLove", cat = "domain", hitAt = 0.45, len = 1.6667, reach = 38.0, width = 38.0, shape = "circle", resp = "dodge", unparryable = true },
	["139865248758004"] = { src = "DualPistols:Critical", cat = "weapon_ranged", hitAt = 0.6, len = 1.25, reach = 78.0, width = 5.0, shape = "ray", resp = "parry", guardbreak = true },
	["109897397573410"] = { src = "DualPistols:M1_1", cat = "weapon_ranged", hitAt = 0.2, len = 0.85, reach = 78.0, width = 4.5, shape = "ray", resp = "parry" },
	["123941658087022"] = { src = "DualPistols:M1_2", cat = "weapon_ranged", hitAt = 0.2, len = 0.85, reach = 78.0, width = 4.5, shape = "ray", resp = "parry" },
	["132525400882417"] = { src = "DualPistols:M1_3", cat = "weapon_ranged", hitAt = 0.1, len = 0.7333, reach = 78.0, width = 4.5, shape = "ray", resp = "parry" },
	["95443048065332"] = { src = "DualPistols:M1_4", cat = "weapon_ranged", hitAt = 0.1, len = 0.7333, reach = 78.0, width = 4.5, shape = "ray", resp = "parry" },
	["97798826567533"] = { src = "Extinguishment:JacobsLadder", cat = "skill_aoe", hitAt = 0.84, len = 0.8833, reach = 22.0, width = 22.0, shape = "circle", resp = "dodge", unparryable = true },
	["98637520413602"] = { src = "Extinguishment:JudgementCross", cat = "skill_ranged", hitAt = 0.983, len = 1.4, reach = 22.0, width = 6.5, shape = "ray", resp = "parry", deferFarProjectile = true },
	["76738655875828"] = { src = "Feral:M1_1", cat = "weapon_m1", hitAt = 0.35, len = 0.8667, reach = 7.0, width = 6.5, shape = "lane", resp = "parry" },
	["131264225104702"] = { src = "Feral:M1_2", cat = "weapon_m1", hitAt = 0.35, len = 0.8667, reach = 7.0, width = 6.5, shape = "lane", resp = "parry" },
	["117263180337470"] = { src = "Feral:M1_3", cat = "weapon_m1", hitAt = 0.35, len = 0.8667, reach = 7.0, width = 6.5, shape = "lane", resp = "parry" },
	["79149957583697"] = { src = "Feral:M1_4", cat = "weapon_m1", hitAt = 0.35, len = 0.8667, reach = 7.0, width = 6.5, shape = "lane", resp = "parry" },
	["124516460444724"] = { src = "Fist:Critical", cat = "weapon_heavy", hitAt = 0.35, len = 0.8, reach = 9.5, width = 7.0, shape = "lane", resp = "parry", guardbreak = true },
	["122448811740656"] = { src = "Fist:M1_1", cat = "weapon_m1", hitAt = 0.35, len = 0.75, reach = 7.0, width = 6.5, shape = "lane", resp = "parry" },
	["90904254724634"] = { src = "Fist:M1_2", cat = "weapon_m1", hitAt = 0.35, len = 0.75, reach = 7.0, width = 6.5, shape = "lane", resp = "parry" },
	["134802543745542"] = { src = "Fist:M1_3", cat = "weapon_m1", hitAt = 0.35, len = 0.75, reach = 7.0, width = 6.5, shape = "lane", resp = "parry" },
	["84480899035485"] = { src = "Fist:M1_4", cat = "weapon_m1", hitAt = 0.35, len = 0.75, reach = 7.0, width = 6.5, shape = "lane", resp = "parry" },
	["76378206596976"] = { src = "General:Burst", cat = "skill_aoe", hitAt = 0.22, len = 1.0, reach = 13.0, width = 13.0, shape = "circle", resp = "parry" },
	["110223524557044"] = { src = "General:Rush", cat = "skill_melee", hitAt = 0.3, len = 1.2667, reach = 14.0, width = 7.5, shape = "lane", resp = "parry" },
	["98602345043730"] = { src = "General:TreeThrow", cat = "skill_ranged", hitAt = 0.75, len = 2.0833, reach = 30.0, width = 9.0, shape = "ray", resp = "parry" },
	["94006091041374"] = { src = "Glock:DoubleShot", cat = "weapon_ranged", hitAt = 0.14, len = 1.1667, reach = 72.0, width = 4.5, shape = "ray", resp = "parry", multiHits = { 0.28 } },
	["108196071946094"] = { src = "Glock:M1_1", cat = "weapon_ranged", hitAt = 0.2667, len = 0.4167, reach = 72.0, width = 4.5, shape = "ray", resp = "parry" },
	["99091954901506"] = { src = "Glock:M1_2", cat = "weapon_ranged", hitAt = 0.3167, len = 0.5, reach = 72.0, width = 4.5, shape = "ray", resp = "parry" },
	["72353314044400"] = { src = "Glock:M1_3", cat = "weapon_ranged", hitAt = 0.2167, len = 0.4667, reach = 72.0, width = 4.5, shape = "ray", resp = "parry" },
	["113098899713813"] = { src = "Glock:M1_4", cat = "weapon_ranged", hitAt = 0.35, len = 1.3167, reach = 72.0, width = 4.5, shape = "ray", resp = "parry" },
	["115817949566917"] = { src = "Kamutoke:Critical", cat = "weapon_heavy", hitAt = 0.48, len = 1.3333, reach = 12.0, width = 8.0, shape = "lane", resp = "parry", guardbreak = true },
	["87976492209737"] = { src = "Kamutoke:M1_1", cat = "weapon_m1", hitAt = 0.4, len = 0.6333, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["73468041872357"] = { src = "Kamutoke:M1_2", cat = "weapon_m1", hitAt = 0.4, len = 0.6667, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["113674790364890"] = { src = "Kamutoke:M1_3", cat = "weapon_m1", hitAt = 0.4167, len = 0.7333, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["87054292547448"] = { src = "Kamutoke:M1_4", cat = "weapon_m1", hitAt = 0.3167, len = 0.6667, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["134424916727567"] = { src = "Kamutoke:RainLightning", cat = "weapon_skill", hitAt = 0.25, len = 0.3333, reach = 18.0, width = 10.0, shape = "circle", resp = "parry", deferProjectile = true },
	["81261803191208"] = { src = "Katana:Aerial", cat = "weapon_aerial", hitAt = 0.42, len = 1.2333, reach = 9.5, width = 7.0, shape = "lane", resp = "parry" },
	["127944602337005"] = { src = "Katana:BattoDraw", cat = "skill_melee", hitAt = 0.34, len = 1.3, reach = 18.0, width = 8.0, shape = "lane", resp = "parry", multiHits = { 0.68 } },
	["123960549713219"] = { src = "Katana:Critical_Iai", cat = "weapon_heavy", hitAt = 0.617, len = 0.9333, reach = 13.0, width = 10.0, shape = "lane", resp = "parry", guardbreak = true },
	["120284508523689"] = { src = "Katana:EveningMoon", cat = "skill_melee", hitAt = 0.32, len = 0.7667, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["97698435476800"] = { src = "Katana:FullMoon", cat = "skill_melee", hitAt = 0.4, len = 2.7833, reach = 12.0, width = 9.0, shape = "cone", resp = "parry", multiHits = { 0.85, 1.3, 1.75 } },
	["133980024879316"] = { src = "Katana:M1_1", cat = "weapon_m1", hitAt = 0.35, len = 0.75, reach = 8.0, width = 6.5, shape = "lane", resp = "parry" },
	["138402579012853"] = { src = "Katana:M1_2", cat = "weapon_m1", hitAt = 0.35, len = 0.75, reach = 8.0, width = 6.5, shape = "lane", resp = "parry" },
	["106699847175089"] = { src = "Katana:M1_3", cat = "weapon_m1", hitAt = 0.35, len = 0.75, reach = 8.0, width = 6.5, shape = "lane", resp = "parry" },
	["114885965628069"] = { src = "Katana:M1_4", cat = "weapon_m1", hitAt = 0.3333, len = 0.75, reach = 8.0, width = 6.5, shape = "lane", resp = "parry" },
	["122844540249568"] = { src = "Katana:MoonGuard_Cut", cat = "skill_melee", hitAt = 0.24, len = 1.0167, reach = 11.0, width = 8.0, shape = "lane", resp = "parry" },
	["105859478049882"] = { src = "Katana:RendingMoon", cat = "skill_melee", hitAt = 0.45, len = 1.69, reach = 13.0, width = 8.5, shape = "lane", resp = "parry", guardbreak = true },
	["75988948523640"] = { src = "Katana:RisingCut_Down", cat = "skill_melee", hitAt = 0.3, len = 0.7833, reach = 10.5, width = 7.5, shape = "lane", resp = "parry" },
	["92985618493313"] = { src = "Katana:RisingCut_Up", cat = "skill_melee", hitAt = 0.35, len = 1.4833, reach = 10.5, width = 7.5, shape = "lane", resp = "parry" },
	["139248688742108"] = { src = "Katana:ThreeStroke", cat = "skill_melee", hitAt = 0.38, len = 2.2167, reach = 12.5, width = 8.0, shape = "lane", resp = "parry", guardbreak = true, multiHits = { 0.92, 1.48 } },
	["73294739111751"] = { src = "Katana:WhirlingCut", cat = "skill_aoe", hitAt = 0.38, len = 1.5333, reach = 11.5, width = 11.5, shape = "circle", resp = "parry" },
	["106425921163108"] = { src = "Limitless:LapseBlue_Cast", cat = "skill_ranged", hitAt = 0.38, len = 0.8333, reach = 22.0, width = 15.0, shape = "circle", resp = "parry", blockBypass = true },
	["109342123260986"] = { src = "Limitless:ReversalRed_Cast", cat = "skill_ranged", hitAt = 0.45, len = 1.1667, reach = 14.0, width = 8.0, shape = "lane", resp = "parry", deferFarProjectile = true },
	["130756703515500"] = { src = "Limitless:ReversalRed_PointBlank", cat = "skill_melee", hitAt = 0.767, len = 1.1667, reach = 11.0, width = 8.0, shape = "lane", resp = "parry", guardbreak = true },
	["71781271565367"] = { src = "Limitless:VoidSnatch", cat = "skill_grab", hitAt = 0.12, len = 0.2, reach = 9.5, width = 7.0, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["77073120802806"] = { src = "MahoragaBoss:MahoCut1", cat = "boss", hitAt = 0.225, len = 0.5, reach = 12.5, width = 10.0, shape = "lane", resp = "parry" },
	["123273141313804"] = { src = "MahoragaBoss:MahoCut2", cat = "boss", hitAt = 0.225, len = 0.5, reach = 12.5, width = 10.0, shape = "lane", resp = "parry" },
	["113219861686838"] = { src = "MahoragaBoss:MahoCut3", cat = "boss", hitAt = 0.225, len = 0.5, reach = 12.5, width = 10.0, shape = "lane", resp = "parry" },
	["121211124182369"] = { src = "MahoragaBoss:MahoHeavy", cat = "boss", hitAt = 0.4575, len = 1.0167, reach = 15.0, width = 10.0, shape = "cone", resp = "parry", guardbreak = true },
	["80941111839435"] = { src = "MahoragaBoss:MahoLunge", cat = "boss", hitAt = 0.3675, len = 0.8167, reach = 15.0, width = 10.0, shape = "cone", resp = "parry", guardbreak = true },
	["124437396182610"] = { src = "MahoragaBoss:MahoLungeHit", cat = "boss", hitAt = 0.15, len = 0.3333, reach = 15.0, width = 10.0, shape = "cone", resp = "parry", guardbreak = true },
	["104617469471946"] = { src = "MahoragaBoss:MahoPummel1", cat = "boss", hitAt = 0.27, len = 0.6, reach = 12.5, width = 10.0, shape = "lane", resp = "parry" },
	["114446753211494"] = { src = "MahoragaBoss:MahoPummel2", cat = "boss", hitAt = 0.27, len = 0.6, reach = 12.5, width = 10.0, shape = "lane", resp = "parry" },
	["102827930558795"] = { src = "MahoragaBoss:MahoPummel3", cat = "boss", hitAt = 0.27, len = 0.6, reach = 12.5, width = 10.0, shape = "lane", resp = "parry" },
	["121507358005351"] = { src = "MahoragaBoss:MahoStraight", cat = "boss", hitAt = 0.48, len = 1.2, reach = 15.0, width = 10.0, shape = "cone", resp = "parry", guardbreak = true },
	["76853936056137"] = { src = "MahoragaBoss:MahoTwoStrike", cat = "boss", hitAt = 0.48, len = 1.3333, reach = 15.0, width = 10.0, shape = "cone", resp = "parry", guardbreak = true },
	["136263104302095"] = { src = "PlayfulCloud:Cloudburst", cat = "weapon_skill", hitAt = 0.4, len = 0.997, reach = 14.0, width = 8.5, shape = "lane", resp = "parry", guardbreak = true },
	["81177407930567"] = { src = "PlayfulCloud:Critical", cat = "weapon_heavy", hitAt = 0.5, len = 1.3333, reach = 11.5, width = 8.5, shape = "lane", resp = "parry", guardbreak = true },
	["77614346729916"] = { src = "PlayfulCloud:M1_1", cat = "weapon_m1", hitAt = 0.4, len = 0.6333, reach = 9.0, width = 6.5, shape = "lane", resp = "parry" },
	["92432336078269"] = { src = "PlayfulCloud:M1_2", cat = "weapon_m1", hitAt = 0.4, len = 0.6667, reach = 9.0, width = 6.5, shape = "lane", resp = "parry" },
	["100221521555535"] = { src = "PlayfulCloud:M1_3", cat = "weapon_m1", hitAt = 0.4167, len = 0.7333, reach = 9.0, width = 6.5, shape = "lane", resp = "parry" },
	["113083274222386"] = { src = "PlayfulCloud:M1_4", cat = "weapon_m1", hitAt = 0.3167, len = 0.6667, reach = 9.0, width = 6.5, shape = "lane", resp = "parry", guardbreak = true },
	["110713960309043"] = { src = "Projection:FrameBarrage", cat = "skill_melee", hitAt = 0.26, len = 3.7667, reach = 10.0, width = 7.0, shape = "lane", resp = "parry", blockBypass = true },
	["92492392140504"] = { src = "Projection:FrameRush_Punch", cat = "skill_melee", hitAt = 0.28, len = 1.0167, reach = 10.5, width = 7.0, shape = "lane", resp = "parry", blockBypass = true },
	["128468810193450"] = { src = "Projection:FrameRush_Slide", cat = "skill_melee", hitAt = 0.26, len = 1.0, reach = 12.0, width = 7.0, shape = "lane", resp = "parry", blockBypass = true },
	["102943775686484"] = { src = "Rapier:Barrage", cat = "weapon_skill", hitAt = 0.25, len = 1.5, reach = 11.0, width = 6.0, shape = "lane", resp = "parry", multiHits = { 0.48, 0.72, 0.96, 1.24 } },
	["75398465664293"] = { src = "Rapier:Critical", cat = "weapon_heavy", hitAt = 0.35, len = 0.8333, reach = 11.0, width = 5.5, shape = "lane", resp = "parry", guardbreak = true },
	["116036214859348"] = { src = "Rapier:M1_1", cat = "weapon_m1", hitAt = 0.3667, len = 0.5833, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["123212570763147"] = { src = "Rapier:M1_2", cat = "weapon_m1", hitAt = 0.3667, len = 0.5833, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["113221060146609"] = { src = "Rapier:M1_3", cat = "weapon_m1", hitAt = 0.3833, len = 0.5833, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["72079164539979"] = { src = "Rapier:M1_4", cat = "weapon_m1", hitAt = 0.3833, len = 0.5833, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["85640313470286"] = { src = "Rika:Bite", cat = "shikigami", hitAt = 0.52, len = 1.7, reach = 14.0, width = 9.5, shape = "cone", resp = "parry" },
	["97024067286271"] = { src = "Rika:Catch", cat = "shikigami", hitAt = 0.52, len = 1.3, reach = 14.0, width = 9.5, shape = "cone", resp = "dodge" },
	["86563523273790"] = { src = "Rika:Crush", cat = "shikigami_grab", hitAt = 0.44, len = 4.0, reach = 12.5, width = 12.5, shape = "circle", resp = "dodge", unparryable = true, isGrab = true },
	["78808100073041"] = { src = "Rika:Deflect", cat = "shikigami", hitAt = 0.378, len = 0.9, reach = 14.0, width = 9.5, shape = "cone", resp = "parry" },
	["77659350431887"] = { src = "Rika:Punch", cat = "shikigami", hitAt = 0.52, len = 1.5, reach = 14.0, width = 9.5, shape = "cone", resp = "parry" },
	["116169272159352"] = { src = "Rika:PureLoveBlast", cat = "shikigami", hitAt = 0.504, len = 1.2, reach = 14.0, width = 9.5, shape = "cone", resp = "parry" },
	["103825188715510"] = { src = "Rika:PureLoveFire", cat = "shikigami", hitAt = 0.21, len = 0.5, reach = 14.0, width = 9.5, shape = "cone", resp = "parry" },
	["73723561001670"] = { src = "Rika:PureLoveHold", cat = "shikigami", hitAt = 0.52, len = 2.4, reach = 14.0, width = 9.5, shape = "cone", resp = "parry" },
	["101501543709383"] = { src = "Rika:PureLoveIn", cat = "shikigami", hitAt = 0.336, len = 0.8, reach = 14.0, width = 9.5, shape = "cone", resp = "parry" },
	["122809440545627"] = { src = "Shrine:Cleave", cat = "skill_melee", hitAt = 0.26, len = 0.6667, reach = 12.0, width = 9.0, shape = "cone", resp = "parry" },
	["96562267312965"] = { src = "Shrine:WorldCuttingSlash_Cut", cat = "skill_beam", hitAt = 0.14, len = 0.9333, reach = 110.0, width = 9.0, shape = "ray", resp = "dodge", unparryable = true, preferLateral = true },
	["81370721796051"] = { src = "Shrine:WorldCuttingSlash_Palm", cat = "skill_beam", hitAt = 0.18, len = 0.3667, reach = 110.0, width = 9.0, shape = "ray", resp = "dodge", unparryable = true, preferLateral = true },
	["128163394794005"] = { src = "Skill:Blood Manipulation:BloodMeteorite:Air", cat = "skill_melee", hitAt = 0.5, len = 1.2, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["126746562259797"] = { src = "Skill:Blood Manipulation:BloodMeteorite:Ground", cat = "skill_melee", hitAt = 0.5, len = 2.1333, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["91082787959647"] = { src = "Skill:Blood Manipulation:SlicingExorcism:Left", cat = "skill_melee", hitAt = 0.4253, len = 0.9667, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["112181677768985"] = { src = "Skill:Blood Manipulation:SlicingExorcism:Right", cat = "skill_melee", hitAt = 0.4253, len = 0.9667, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["117455428109461"] = { src = "Skill:Blood Manipulation:Supernova:Hold", cat = "skill_melee", hitAt = 0.1247, len = 0.2833, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["100503354532529"] = { src = "Skill:Blood Manipulation:Supernova:Release", cat = "skill_melee", hitAt = 0.308, len = 0.7, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["128761621812687"] = { src = "Skill:Blood Manipulation:Supernova:Start", cat = "skill_melee", hitAt = 0.242, len = 0.55, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["101621385074622"] = { src = "Skill:Blood:Clench", cat = "skill_melee", hitAt = 0.3667, len = 0.8333, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["87445390975509"] = { src = "Skill:BoogieWoogie:Slap", cat = "skill_melee", hitAt = 0.264, len = 0.6, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["99740522706102"] = { src = "Skill:BoogieWoogie:SlapMoving", cat = "skill_melee", hitAt = 0.264, len = 0.6, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["122318016378103"] = { src = "Skill:BoogieWoogie:Strike", cat = "skill_melee", hitAt = 0.3227, len = 0.7333, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["117344502741754"] = { src = "Skill:BoogieWoogie:StrikeMoving", cat = "skill_melee", hitAt = 0.3227, len = 0.7333, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["140243150264077"] = { src = "Skill:BoogieWoogie:Tap", cat = "skill_melee", hitAt = 0.176, len = 0.4, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["79047253754946"] = { src = "Skill:Carry:BoxCarry", cat = "skill_melee", hitAt = 0.5, len = 2.5, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["101033327997463"] = { src = "Skill:Cursed Energy Discharge:Forehead", cat = "skill_melee", hitAt = 0.1467, len = 0.3333, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["82320422270247"] = { src = "Skill:Cursed Energy Discharge:Point", cat = "skill_melee", hitAt = 0.1833, len = 0.4167, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["98544795997236"] = { src = "Skill:Discharge:ChargeCatch", cat = "skill_melee", hitAt = 0.2493, len = 0.5667, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["127539627394801"] = { src = "Skill:Discharge:ChargeGo", cat = "skill_melee", hitAt = 0.5, len = 1.3333, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["129748702049155"] = { src = "Skill:Discharge:ChargePunch", cat = "skill_melee", hitAt = 0.352, len = 0.8, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["85788109353002"] = { src = "Skill:Discharge:RecoilAir", cat = "skill_melee", hitAt = 0.264, len = 0.6, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["96224085020011"] = { src = "Skill:Discharge:RecoilKick", cat = "skill_melee", hitAt = 0.2347, len = 0.5333, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["84915786353783"] = { src = "Skill:Discharge:RecoilLand", cat = "skill_melee", hitAt = 0.3813, len = 0.8667, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["98618656145856"] = { src = "Skill:Discharge:SweepFire", cat = "skill_melee", hitAt = 0.352, len = 0.8, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["111465124584626"] = { src = "Skill:Discharge:SweepGather", cat = "skill_melee", hitAt = 0.5, len = 2.4333, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["75243844544764"] = { src = "Skill:Extinguishment:Break", cat = "skill_melee", hitAt = 0.3813, len = 0.8667, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["81923692725296"] = { src = "Skill:Extinguishment:Light", cat = "skill_melee", hitAt = 0.396, len = 0.9, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["126939571479375"] = { src = "Skill:Extinguishment:Palm", cat = "skill_melee", hitAt = 0.264, len = 0.6, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["129688440262110"] = { src = "Skill:Extinguishment:PalmMoving", cat = "skill_melee", hitAt = 0.264, len = 0.6, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["72451567385152"] = { src = "Skill:Extinguishment:Press", cat = "skill_melee", hitAt = 0.264, len = 0.6, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["70407922858251"] = { src = "Skill:Extinguishment:Strike", cat = "skill_melee", hitAt = 0.1467, len = 0.3333, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["74746847024017"] = { src = "Skill:Extinguishment:Touch", cat = "skill_melee", hitAt = 0.22, len = 0.5, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["84415753100361"] = { src = "Skill:FistStorm:Storm", cat = "skill_melee", hitAt = 0.22, len = 0.5, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["123508955708537"] = { src = "Skill:General:Rush:Hit", cat = "skill_melee", hitAt = 0.11, len = 0.25, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["118318963404802"] = { src = "Skill:HeavenlyForks:Throw", cat = "skill_melee", hitAt = 0.4033, len = 0.9167, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["119912045619505"] = { src = "Skill:Kusakabe:KneeSlide", cat = "skill_melee", hitAt = 0.3813, len = 0.8667, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["95145679768681"] = { src = "Skill:Meteor:MeteorCharge", cat = "skill_melee", hitAt = 0.3667, len = 0.8333, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["123771255221900"] = { src = "Skill:Meteor:MeteorStartup", cat = "skill_melee", hitAt = 0.3667, len = 0.8333, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["93198963426429"] = { src = "Skill:Meteor:MeteorThrow", cat = "skill_melee", hitAt = 0.374, len = 0.85, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["119348422363657"] = { src = "Skill:PureLove:Start", cat = "skill_melee", hitAt = 0.2713, len = 0.6167, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["77986657990940"] = { src = "Skill:Rush:RushDrive", cat = "skill_melee", hitAt = 0.1613, len = 0.3667, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["70410213927914"] = { src = "Skill:Rush:RushSkid", cat = "skill_melee", hitAt = 0.264, len = 0.6, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["76522996093114"] = { src = "Skill:Rush:RushSlam", cat = "skill_melee", hitAt = 0.2933, len = 0.6667, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["138490788522311"] = { src = "Skill:Rush:RushStart", cat = "skill_melee", hitAt = 0.1027, len = 0.2333, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["81577373761077"] = { src = "Skill:Shrine:Fuga", cat = "skill_melee", hitAt = 0.5, len = 10.5833, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["80406198356392"] = { src = "Skill:Strength:BarrageSlam:AirReach", cat = "skill_melee", hitAt = 0.33, len = 0.75, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["82316516945211"] = { src = "Skill:Strength:BarrageSlam:AirVictim", cat = "skill_melee", hitAt = 0.3667, len = 0.8333, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["94878328909543"] = { src = "Skill:Strength:DropKick:End", cat = "skill_melee", hitAt = 0.1833, len = 0.4167, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["87805866001437"] = { src = "Skill:Strength:DropKick:Loop", cat = "skill_melee", hitAt = 0.264, len = 0.6, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["136128444001420"] = { src = "Skill:Strength:Flurry:Attempt", cat = "skill_melee", hitAt = 0.3887, len = 0.8833, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["109986516526267"] = { src = "Skill:Strength:Piledriver:User", cat = "skill_melee", hitAt = 0.5, len = 1.7333, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["90932812706545"] = { src = "Skill:Strength:Skyfall:Cast", cat = "skill_melee", hitAt = 0.5, len = 1.3167, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["89078348819435"] = { src = "Skill:Strength:Snapback:Down", cat = "skill_melee", hitAt = 0.3007, len = 0.6833, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["77923759256198"] = { src = "Skill:Strength:Snapback:Up", cat = "skill_melee", hitAt = 0.5, len = 1.8833, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["120430629126992"] = { src = "Skill:Strength:StoneThrow:Air", cat = "skill_melee", hitAt = 0.4253, len = 0.9667, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["106543684004018"] = { src = "Skill:Strength:StoneThrow:Ground", cat = "skill_melee", hitAt = 0.5, len = 1.5167, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["79812812099470"] = { src = "Skill:Strength:Suplex:Slam", cat = "skill_melee", hitAt = 0.5, len = 2.0, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["79483357195706"] = { src = "Skill:Strength:Upkick:Attempt", cat = "skill_melee", hitAt = 0.2933, len = 0.6667, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["111428852379781"] = { src = "Skill:Technique Extinguishment:Flight", cat = "skill_melee", hitAt = 0.5, len = 1.2167, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["130370472974966"] = { src = "Skill:Weapons:Axe:ClawSlam:Rise", cat = "skill_melee", hitAt = 0.4547, len = 1.0333, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["122677797309770"] = { src = "SplitSoul:Critical", cat = "weapon_heavy", hitAt = 0.56, len = 1.6833, reach = 11.5, width = 9.0, shape = "lane", resp = "parry", guardbreak = true },
	["79550318979253"] = { src = "SplitSoul:M1_1", cat = "weapon_m1", hitAt = 0.3833, len = 0.5833, reach = 9.0, width = 6.5, shape = "lane", resp = "parry" },
	["95544096191559"] = { src = "SplitSoul:M1_2", cat = "weapon_m1", hitAt = 0.3833, len = 0.5833, reach = 9.0, width = 6.5, shape = "lane", resp = "parry" },
	["115384582499378"] = { src = "SplitSoul:M1_3", cat = "weapon_m1", hitAt = 0.3833, len = 0.5833, reach = 9.0, width = 6.5, shape = "lane", resp = "parry" },
	["139313562097224"] = { src = "SplitSoul:M1_4", cat = "weapon_m1", hitAt = 0.3667, len = 0.5833, reach = 9.0, width = 6.5, shape = "lane", resp = "parry" },
	["73729788843634"] = { src = "Staff:Aerial", cat = "weapon_aerial", hitAt = 0.3373, len = 0.7667, reach = 9.5, width = 7.0, shape = "lane", resp = "parry" },
	["139548950640534"] = { src = "Staff:Critical", cat = "weapon_heavy", hitAt = 0.529, len = 1.15, reach = 10.5, width = 8.0, shape = "lane", resp = "parry", guardbreak = true },
	["115682836985352"] = { src = "Staff:M1_1", cat = "weapon_m1", hitAt = 0.3, len = 0.8333, reach = 8.0, width = 6.5, shape = "lane", resp = "parry" },
	["76666617193590"] = { src = "Staff:M1_2", cat = "weapon_m1", hitAt = 0.3, len = 0.6667, reach = 8.0, width = 6.5, shape = "lane", resp = "parry" },
	["113845492952241"] = { src = "Staff:M1_3", cat = "weapon_m1", hitAt = 0.3167, len = 0.6667, reach = 8.0, width = 6.5, shape = "lane", resp = "parry" },
	["83079488772165"] = { src = "Staff:M1_4", cat = "weapon_m1", hitAt = 0.3667, len = 0.8333, reach = 8.0, width = 6.5, shape = "lane", resp = "parry" },
	["98239683829908"] = { src = "Strength:Aftershock", cat = "skill_aoe", hitAt = 0.42, len = 1.1, reach = 13.0, width = 13.0, shape = "circle", resp = "parry", blockBypass = true, guardbreak = true },
	["76277202144858"] = { src = "Strength:AxeKick", cat = "skill_melee", hitAt = 0.44, len = 1.1833, reach = 10.0, width = 7.5, shape = "lane", resp = "parry", guardbreak = true },
	["137618445661686"] = { src = "Strength:BarrageSlam_Air", cat = "skill_melee", hitAt = 0.3, len = 1.05, reach = 11.0, width = 8.0, shape = "lane", resp = "parry", guardbreak = true },
	["137317973840654"] = { src = "Strength:BarrageSlam_Ground", cat = "skill_melee", hitAt = 0.32, len = 1.3167, reach = 11.0, width = 8.0, shape = "lane", resp = "parry", guardbreak = true, multiHits = { 0.78 } },
	["97654122824200"] = { src = "Strength:BulletBarrage", cat = "skill_melee", hitAt = 0.28, len = 1.4667, reach = 10.0, width = 7.0, shape = "lane", resp = "parry", multiHits = { 0.58, 0.88 } },
	["119462565345744"] = { src = "Strength:CounterKick_Strike", cat = "skill_melee", hitAt = 0.25, len = 1.2667, reach = 10.0, width = 7.5, shape = "lane", resp = "parry" },
	["109360387499163"] = { src = "Strength:CycloneSweep", cat = "skill_aoe", hitAt = 0.36, len = 4.9333, reach = 11.0, width = 11.0, shape = "circle", resp = "parry", multiHits = { 0.85, 1.35, 1.85 } },
	["99551051517442"] = { src = "Strength:DivergentFist", cat = "skill_melee", hitAt = 0.36, len = 1.7833, reach = 10.5, width = 7.5, shape = "lane", resp = "parry", guardbreak = true, multiHits = { 0.78 } },
	["107106125342968"] = { src = "Strength:DropDownKick", cat = "skill_melee", hitAt = 0.3, len = 0.7333, reach = 10.5, width = 7.5, shape = "lane", resp = "parry", blockBypass = true },
	["121789281576826"] = { src = "Strength:DropDownKick_Reach", cat = "skill_melee", hitAt = 0.25, len = 0.5167, reach = 10.5, width = 7.5, shape = "lane", resp = "parry", blockBypass = true },
	["98255353956174"] = { src = "Strength:DropKick_Start", cat = "skill_melee", hitAt = 0.28, len = 0.3167, reach = 16.0, width = 7.5, shape = "lane", resp = "parry", guardbreak = true },
	["106690391433275"] = { src = "Strength:HookShot", cat = "skill_grab", hitAt = 0.38, len = 1.3713, reach = 26.0, width = 5.5, shape = "ray", resp = "parry", blockBypass = true, isGrab = true },
	["71587061894286"] = { src = "Strength:Piledriver_Grab", cat = "skill_grab", hitAt = 0.3, len = 0.7667, reach = 9.0, width = 6.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["120959111144107"] = { src = "Strength:RendingPalm", cat = "skill_melee", hitAt = 0.48, len = 1.4, reach = 13.0, width = 10.0, shape = "cone", resp = "parry", guardbreak = true },
	["129561981541982"] = { src = "Strength:Repress_Grab", cat = "skill_grab", hitAt = 0.26, len = 0.65, reach = 9.0, width = 6.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["135303168185321"] = { src = "Strength:Suplex_Grab", cat = "skill_grab", hitAt = 0.34, len = 0.9833, reach = 9.0, width = 6.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["129269403838253"] = { src = "Strength:TripleKick", cat = "skill_melee", hitAt = 0.32, len = 1.5833, reach = 10.0, width = 7.5, shape = "lane", resp = "parry", multiHits = { 0.68, 1.06 } },
	["118770947216425"] = { src = "Strength:TurboCombo_Grab", cat = "skill_grab", hitAt = 0.34, len = 0.95, reach = 9.5, width = 6.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["121027865171941"] = { src = "Tanto:Aerial", cat = "weapon_aerial", hitAt = 0.2493, len = 0.5667, reach = 8.5, width = 7.0, shape = "lane", resp = "parry" },
	["72773342431545"] = { src = "Tanto:BladeFlurry", cat = "skill_melee", hitAt = 0.28, len = 1.4833, reach = 9.5, width = 6.5, shape = "lane", resp = "parry", multiHits = { 0.56, 0.84, 1.12 } },
	["85365041191524"] = { src = "Tanto:Critical", cat = "weapon_heavy", hitAt = 0.45, len = 1.3833, reach = 9.5, width = 6.5, shape = "lane", resp = "parry", guardbreak = true },
	["88092119912221"] = { src = "Tanto:M1_1", cat = "weapon_m1", hitAt = 0.3333, len = 0.75, reach = 7.0, width = 6.5, shape = "lane", resp = "parry" },
	["97159266591450"] = { src = "Tanto:M1_2", cat = "weapon_m1", hitAt = 0.35, len = 0.75, reach = 7.0, width = 6.5, shape = "lane", resp = "parry" },
	["129219825970806"] = { src = "Tanto:M1_3", cat = "weapon_m1", hitAt = 0.35, len = 0.75, reach = 7.0, width = 6.5, shape = "lane", resp = "parry" },
	["97871419492813"] = { src = "Tanto:M1_4", cat = "weapon_m1", hitAt = 0.3667, len = 0.75, reach = 7.0, width = 6.5, shape = "lane", resp = "parry" },
	["111715596474174"] = { src = "Tanto:ShadeStep", cat = "skill_melee", hitAt = 0.38, len = 1.1667, reach = 13.0, width = 7.0, shape = "lane", resp = "parry" },
	["87354563021450"] = { src = "Tanto:ViperFang", cat = "skill_melee", hitAt = 0.34, len = 0.9167, reach = 11.5, width = 6.5, shape = "lane", resp = "parry" },
	["135819443788604"] = { src = "TenShadows_DivineDogWhite:Bite", cat = "shikigami", hitAt = 0.55, len = 1.45, reach = 11.0, width = 8.0, shape = "lane", resp = "parry" },
	["73108512174860"] = { src = "TenShadows_DivineDogWhite:Claw", cat = "shikigami", hitAt = 0.483, len = 1.15, reach = 11.0, width = 8.0, shape = "lane", resp = "parry" },
	["79138643787628"] = { src = "TenShadows_GreatSerpent:Emerge", cat = "shikigami", hitAt = 0.55, len = 1.8, reach = 11.0, width = 8.0, shape = "lane", resp = "parry" },
	["74491875660286"] = { src = "TenShadows_GreatSerpent:Grab", cat = "shikigami", hitAt = 0.357, len = 0.85, reach = 11.0, width = 8.0, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["71690179335431"] = { src = "TenShadows_GreatSerpent:Strike", cat = "shikigami", hitAt = 0.55, len = 1.56, reach = 11.0, width = 8.0, shape = "lane", resp = "parry" },
	["135499808834326"] = { src = "TenShadows_GreatSerpent:Thrash", cat = "shikigami", hitAt = 0.252, len = 0.6, reach = 11.0, width = 8.0, shape = "lane", resp = "parry" },
	["71658344728201"] = { src = "TenShadows_Mahoraga:Adapt", cat = "shikigami", hitAt = 0.546, len = 1.3, reach = 11.0, width = 8.0, shape = "lane", resp = "parry" },
	["124266843606231"] = { src = "TenShadows_Mahoraga:Combo", cat = "shikigami", hitAt = 0.357, len = 0.85, reach = 11.0, width = 8.0, shape = "lane", resp = "parry" },
	["99880351401811"] = { src = "TenShadows_Mahoraga:Punch", cat = "shikigami", hitAt = 0.55, len = 1.5, reach = 11.0, width = 8.0, shape = "lane", resp = "parry" },
	["111246535512635"] = { src = "TenShadows_Mahoraga:Slash", cat = "shikigami", hitAt = 0.357, len = 0.85, reach = 11.0, width = 8.0, shape = "lane", resp = "parry" },
	["97210036475701"] = { src = "TenShadows_MaxElephant:Fall", cat = "shikigami", hitAt = 0.55, len = 1.6, reach = 15.0, width = 14.0, shape = "circle", resp = "parry" },
	["73748227483477"] = { src = "TenShadows_MaxElephant:Spray", cat = "shikigami", hitAt = 0.55, len = 3.3, reach = 18.0, width = 8.0, shape = "lane", resp = "parry" },
	["71947828970155"] = { src = "TenShadows_MaxElephant:Stomp", cat = "shikigami", hitAt = 0.55, len = 2.75, reach = 15.0, width = 14.0, shape = "circle", resp = "parry" },
	["128335826941842"] = { src = "TenShadows_Nue:Carry", cat = "shikigami", hitAt = 0.55, len = 1.68, reach = 11.0, width = 8.0, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["120213390088274"] = { src = "TenShadows_Nue:Discharge", cat = "shikigami", hitAt = 0.55, len = 2.3, reach = 15.0, width = 14.0, shape = "circle", resp = "parry" },
	["122816426994403"] = { src = "TenShadows_Nue:Dive", cat = "shikigami", hitAt = 0.55, len = 2.1, reach = 18.0, width = 8.0, shape = "lane", resp = "parry" },
	["75274311223418"] = { src = "TenShadows_PiercingOx:Charge", cat = "shikigami", hitAt = 0.2856, len = 0.68, reach = 18.0, width = 8.0, shape = "lane", resp = "parry" },
	["123955995385106"] = { src = "TenShadows_PiercingOx:Paw", cat = "shikigami", hitAt = 0.55, len = 2.0, reach = 11.0, width = 8.0, shape = "lane", resp = "parry" },
	["70565915183174"] = { src = "TenShadows_PiercingOx:Ram", cat = "shikigami", hitAt = 0.55, len = 1.45, reach = 18.0, width = 8.0, shape = "lane", resp = "parry" },
	["116503661136017"] = { src = "TenShadows_Rabbit:Cling", cat = "shikigami", hitAt = 0.336, len = 0.8, reach = 11.0, width = 8.0, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["96309154337605"] = { src = "TenShadows_Rabbit:Kick", cat = "shikigami", hitAt = 0.231, len = 0.55, reach = 11.0, width = 8.0, shape = "lane", resp = "parry" },
	["132002833779057"] = { src = "TenShadows_Rabbit:Leap", cat = "shikigami", hitAt = 0.252, len = 0.6, reach = 11.0, width = 8.0, shape = "lane", resp = "parry" },
	["82525914579892"] = { src = "TenShadows_RoundDeer:Repel", cat = "shikigami", hitAt = 0.55, len = 2.2, reach = 15.0, width = 14.0, shape = "circle", resp = "parry" },
	["89780506142823"] = { src = "TenShadows_Toad:Grab", cat = "shikigami", hitAt = 0.55, len = 1.35, reach = 11.0, width = 8.0, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["92322175447312"] = { src = "TenShadows_Toad:Lash", cat = "shikigami", hitAt = 0.441, len = 1.05, reach = 18.0, width = 8.0, shape = "lane", resp = "parry" },
	["77951591304368"] = { src = "TenShadows_Toad:Spit", cat = "shikigami", hitAt = 0.483, len = 1.15, reach = 18.0, width = 8.0, shape = "lane", resp = "parry" },
	["81118066680964"] = { src = "ThousandMiles:Critical", cat = "weapon_heavy", hitAt = 0.44, len = 1.0833, reach = 14.5, width = 9.0, shape = "cone", resp = "parry", guardbreak = true },
	["91689246956989"] = { src = "ThousandMiles:M1_1", cat = "weapon_m1", hitAt = 0.3167, len = 0.5833, reach = 9.8, width = 6.5, shape = "lane", resp = "parry" },
	["125533154447488"] = { src = "ThousandMiles:M1_2", cat = "weapon_m1", hitAt = 0.3, len = 0.5833, reach = 9.8, width = 6.5, shape = "lane", resp = "parry" },
	["101881527397162"] = { src = "ThousandMiles:M1_3", cat = "weapon_m1", hitAt = 0.3167, len = 0.5833, reach = 9.8, width = 6.5, shape = "lane", resp = "parry" },
	["132824928477057"] = { src = "ThousandMiles:M1_4", cat = "weapon_m1", hitAt = 0.2833, len = 0.5833, reach = 9.8, width = 6.5, shape = "lane", resp = "parry" },
	["86316413570798"] = { src = "Weapon:Swing_0798", cat = "weapon_m1", hitAt = 0.4167, len = 0.7, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["135179130211230"] = { src = "Weapon:Swing_1230", cat = "weapon_m1", hitAt = 0.4, len = 0.7, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["80946242063844"] = { src = "Weapon:Swing_3844", cat = "weapon_m1", hitAt = 0.3167, len = 0.7, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["120771316739288"] = { src = "Weapon:Swing_9288", cat = "weapon_m1", hitAt = 0.4, len = 0.7, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
}

AnimCatalog.NON_THREATS = {
	["100269004539194"] = true, ["100530369380229"] = true, ["100545601744408"] = true, ["100612258077180"] = true, ["100717120906707"] = true, ["101431236295481"] = true,
	["101444907136166"] = true, ["101569656826584"] = true, ["101663743397002"] = true, ["101693337994491"] = true, ["102010880857797"] = true, ["102119050246024"] = true,
	["102153179924415"] = true, ["102381642349287"] = true, ["102486710112035"] = true, ["102761340251984"] = true, ["102858563366739"] = true, ["102885835145242"] = true,
	["103074731014569"] = true, ["103143836644784"] = true, ["103285661828663"] = true, ["103469325590665"] = true, ["103982517703822"] = true, ["104004929153300"] = true,
	["104728673857087"] = true, ["104825492151517"] = true, ["104827472901816"] = true, ["104974811399101"] = true, ["105356269938209"] = true, ["105672449793024"] = true,
	["105686687194041"] = true, ["105813829547459"] = true, ["105813934856903"] = true, ["106471716716626"] = true, ["106479636881492"] = true, ["106487120876757"] = true,
	["107191670783845"] = true, ["107478671298702"] = true, ["107501987671688"] = true, ["107530416764102"] = true, ["107673700241387"] = true, ["107705219331338"] = true,
	["107896533100855"] = true, ["107903817321448"] = true, ["107981609647343"] = true, ["108484082608609"] = true, ["108530289106945"] = true, ["109331073666215"] = true,
	["109926577898680"] = true, ["110089357436898"] = true, ["110216964535412"] = true, ["110752709489911"] = true, ["111026474913779"] = true, ["111413179977913"] = true,
	["112136198938450"] = true, ["112266621778968"] = true, ["112304446454886"] = true, ["112407883408215"] = true, ["112485258107228"] = true, ["112962909160983"] = true,
	["112973293622044"] = true, ["113097940919176"] = true, ["113345083247298"] = true, ["113500459167898"] = true, ["113596712607663"] = true, ["113710741620518"] = true,
	["114112922531206"] = true, ["114324525096011"] = true, ["114325805006744"] = true, ["114336529450363"] = true, ["114658676516813"] = true, ["114703275072884"] = true,
	["114777601636615"] = true, ["114890595019337"] = true, ["115222539355944"] = true, ["115249161379118"] = true, ["115405946141092"] = true, ["115571350561409"] = true,
	["116041758743250"] = true, ["116292581611588"] = true, ["116370420502282"] = true, ["116606079459552"] = true, ["117192478466832"] = true, ["117337659451272"] = true,
	["117417354064594"] = true, ["117653543856042"] = true, ["118028966790288"] = true, ["118711501248639"] = true, ["118791030740049"] = true, ["118829269047388"] = true,
	["118867591671225"] = true, ["118869594622349"] = true, ["119105382919692"] = true, ["119122498149106"] = true, ["119220356228137"] = true, ["119258021549712"] = true,
	["119663791507656"] = true, ["120071070452239"] = true, ["120241677694880"] = true, ["120525568312195"] = true, ["120671512402143"] = true, ["120926619536009"] = true,
	["121259932574169"] = true, ["121457605202280"] = true, ["122077815750244"] = true, ["122246199639572"] = true, ["122383869873409"] = true, ["122429883811000"] = true,
	["122953822358350"] = true, ["123137085530179"] = true, ["123234862157544"] = true, ["123670188744693"] = true, ["123794488233872"] = true, ["124153387411425"] = true,
	["124238685578112"] = true, ["124238820736527"] = true, ["124671988741370"] = true, ["124859002196023"] = true, ["125188794974665"] = true, ["125285908187042"] = true,
	["125373647306263"] = true, ["125448510015738"] = true, ["125558079661990"] = true, ["125750702"] = true, ["126433267428965"] = true, ["126531895016242"] = true,
	["126676868661234"] = true, ["126683632716299"] = true, ["126929719970131"] = true, ["127168349488891"] = true, ["127182424544565"] = true, ["127237560761562"] = true,
	["127511284728416"] = true, ["127608154735511"] = true, ["127667565817701"] = true, ["128446270571514"] = true, ["128651791660563"] = true, ["128735067433307"] = true,
	["128837933928838"] = true, ["128863971810497"] = true, ["128951628905364"] = true, ["129000457197925"] = true, ["129342698787460"] = true, ["129835446332642"] = true,
	["130008976858836"] = true, ["130385706162698"] = true, ["130436045740704"] = true, ["130554425206747"] = true, ["130740901213258"] = true, ["131352859485424"] = true,
	["131633233316490"] = true, ["131695487651885"] = true, ["131719995866421"] = true, ["131763981073730"] = true, ["131830779061263"] = true, ["132104409803780"] = true,
	["132374813082023"] = true, ["132410199485006"] = true, ["133187200749674"] = true, ["133479605733989"] = true, ["133812012308513"] = true, ["134348674008087"] = true,
	["134799690411107"] = true, ["134920144347293"] = true, ["135232962322373"] = true, ["135375169525786"] = true, ["135544960723629"] = true, ["135679017108326"] = true,
	["135732303674929"] = true, ["136054454188333"] = true, ["136237015170785"] = true, ["136439712286133"] = true, ["136447817346949"] = true, ["136675542359254"] = true,
	["136965506967755"] = true, ["137063077112136"] = true, ["137549113244819"] = true, ["137788053448623"] = true, ["137906063282057"] = true, ["137921134947301"] = true,
	["138100703653625"] = true, ["138118622688747"] = true, ["138454587869751"] = true, ["138638362222561"] = true, ["138692959809212"] = true, ["138794555133769"] = true,
	["138958340369198"] = true, ["139272583632242"] = true, ["139503710086460"] = true, ["139532254568755"] = true, ["139700320235631"] = true, ["140082182252230"] = true,
	["140419329377074"] = true, ["140613693876129"] = true, ["178130996"] = true, ["180435571"] = true, ["180435792"] = true, ["180436334"] = true,
	["182393478"] = true, ["70426971874495"] = true, ["70757391216916"] = true, ["71471008090973"] = true, ["71597558449829"] = true, ["71920311799966"] = true,
	["72127080749532"] = true, ["72130815124433"] = true, ["72414414771613"] = true, ["72567858413968"] = true, ["72652054530555"] = true, ["72658989817106"] = true,
	["72679704918800"] = true, ["72884106332819"] = true, ["73327517881347"] = true, ["73391271493495"] = true, ["73408097308194"] = true, ["73556261803582"] = true,
	["73801069401066"] = true, ["73850143904115"] = true, ["73907750769680"] = true, ["74219597315786"] = true, ["74766512385588"] = true, ["75216135481712"] = true,
	["75225935296436"] = true, ["75331713361605"] = true, ["75876393616546"] = true, ["76143040746420"] = true, ["76237752167611"] = true, ["76486070865896"] = true,
	["77166948730993"] = true, ["77199095980086"] = true, ["77247280381848"] = true, ["77311107577518"] = true, ["77396126484638"] = true, ["77752578653392"] = true,
	["78060339431733"] = true, ["78077552217835"] = true, ["78321845578481"] = true, ["78438174384512"] = true, ["78500234289424"] = true, ["78542892554104"] = true,
	["78545768859673"] = true, ["78658936538268"] = true, ["78779296338944"] = true, ["78789755698468"] = true, ["78992265832806"] = true, ["79247633024566"] = true,
	["79256709188535"] = true, ["79635741886060"] = true, ["79697924337517"] = true, ["80022839770862"] = true, ["80038282231457"] = true, ["80094788158867"] = true,
	["80452368756792"] = true, ["80567499086562"] = true, ["80711178094164"] = true, ["80837918324341"] = true, ["80867825335132"] = true, ["82051671325992"] = true,
	["82258550948777"] = true, ["82294863521911"] = true, ["82320347569738"] = true, ["82415332624459"] = true, ["82416919218535"] = true, ["82954847495000"] = true,
	["82976539199649"] = true, ["83056247231203"] = true, ["83209451666259"] = true, ["83231657657097"] = true, ["83345429457978"] = true, ["83353006459813"] = true,
	["83357116295868"] = true, ["83405281911211"] = true, ["83504401287283"] = true, ["83608383353481"] = true, ["83636799883997"] = true, ["84018839832389"] = true,
	["84021366917658"] = true, ["84057834271944"] = true, ["84560647004307"] = true, ["84670561623019"] = true, ["84795287566677"] = true, ["85370473295003"] = true,
	["85392798504124"] = true, ["85465448669222"] = true, ["85508361090568"] = true, ["85645665047200"] = true, ["85848388989248"] = true, ["86128271270418"] = true,
	["86167128700257"] = true, ["86658178559568"] = true, ["86768044063096"] = true, ["87018022141338"] = true, ["87038462737423"] = true, ["87181873073057"] = true,
	["87207182509972"] = true, ["87259159251266"] = true, ["87509608990378"] = true, ["87520473906888"] = true, ["87530198701970"] = true, ["87663477397524"] = true,
	["87854309430673"] = true, ["87888222994154"] = true, ["87995152547345"] = true, ["88096542524116"] = true, ["88116609123540"] = true, ["88219957745868"] = true,
	["88329405016931"] = true, ["88396214391803"] = true, ["88562662108424"] = true, ["88957272031510"] = true, ["89220896737959"] = true, ["89280642693589"] = true,
	["89531245786112"] = true, ["89561803045470"] = true, ["89671969982463"] = true, ["89684382666790"] = true, ["89989105577386"] = true, ["89996450440907"] = true,
	["90534581707621"] = true, ["90558356296323"] = true, ["90727788904801"] = true, ["90835234425225"] = true, ["90860672242410"] = true, ["91042732977904"] = true,
	["91054245077721"] = true, ["91122606180297"] = true, ["91190600675220"] = true, ["91811454074427"] = true, ["91901887583151"] = true, ["92030556390567"] = true,
	["92193341192402"] = true, ["92430818587899"] = true, ["92536123997056"] = true, ["92587040819267"] = true, ["92725747927087"] = true, ["93182199592574"] = true,
	["93195892213126"] = true, ["93267439774789"] = true, ["93387942142722"] = true, ["93677277462544"] = true, ["94049653739502"] = true, ["94124478577365"] = true,
	["94142665155859"] = true, ["94152850543407"] = true, ["94493950038319"] = true, ["94714333204722"] = true, ["94728672887478"] = true, ["95374094678404"] = true,
	["95533173964177"] = true, ["95808532067360"] = true, ["95812051825153"] = true, ["96327272806796"] = true, ["96370851696401"] = true, ["96633256762545"] = true,
	["97067259303164"] = true, ["97142409473056"] = true, ["97166322724397"] = true, ["97412861307652"] = true, ["97735399890563"] = true, ["97915014095554"] = true,
	["97945566647681"] = true, ["98121277123313"] = true, ["98148120499526"] = true, ["98331428617514"] = true, ["98489548837779"] = true, ["98561405445607"] = true,
	["98708007021294"] = true, ["98834975462297"] = true, ["98854823656789"] = true, ["99250154253323"] = true, ["99338593010325"] = true, ["99457644625425"] = true,
	["99512108767369"] = true,
}

function AnimCatalog.extractId(animIdStr)
	if type(animIdStr) ~= "string" then return nil end
	return string.match(animIdStr, "%d+")
end

function AnimCatalog.getAttack(numId)
	return numId and AnimCatalog.ATTACKS[numId] or nil
end

function AnimCatalog.getCounterStance(numId)
	return numId and AnimCatalog.COUNTER_STANCES[numId] or nil
end

function AnimCatalog.isNonThreat(numId)
	return numId ~= nil and AnimCatalog.NON_THREATS[numId] == true
end

-- ============================================================================
-- FLUFFY (CALAMITY) — 04 VISUALPACKET REPLICATOR & PROJECTILE CATALOG (v1295)
-- Maps ReplicatedStorage.Utilities.Visuals.Replicator.* modules & Props phases
-- to deterministic windups, 3D projectile trajectories, AoEs, and cancel signals.
-- ============================================================================
local ReplicatorCatalog = {}
ClientCtx.ReplicatorCatalog = ReplicatorCatalog

do
	-- Extract normalized key after "Replicator." (e.g. "Abilities/Shrine/Dismantle" or "Weapons/Bow/Arrow")
	local pathCache = setmetatable({}, { __mode = "k" })

	function ReplicatorCatalog.keyOf(visualModule)
		if typeof(visualModule) ~= "Instance" then return nil end
		local cached = pathCache[visualModule]
		if cached then return cached end
		local full = visualModule:GetFullName()
		local sub = full:match("Replicator%.(.+)$")
		if not sub then return nil end
		sub = sub:gsub("%.", "/")
		sub = sub:gsub("/init$", "")
		pathCache[visualModule] = sub
		return sub
	end

	-- Extract attacker/caster Model from standardized Silhouette.ByRoles fields
	function ReplicatorCatalog.attackerOf(props)
		if type(props) ~= "table" then return nil end
		for _, k in ipairs({ "Character", "Caster", "Attacker", "By", "Model", "Spirit" }) do
			local v = props[k]
			if typeof(v) == "Instance" and v:IsA("Model") then
				return v
			end
		end
		return nil
	end

	-- Universal cancel/fizzle/end check on Props
	local UNIVERSAL_CANCEL_IDX = {
		[0]         = true,
		["0"]       = true,
		["Off"]     = true,
		["Cancel"]  = true,
		["Fizzle"]  = true,
		["Feinted"] = true,
		["Whiff"]   = true,
		["Reset"]   = true,
		["Stop"]    = true,
		["Dud"]     = true,
	}

	function ReplicatorCatalog.isUniversalCancel(props)
		if type(props) ~= "table" then return false end
		if props.Cancel == true or props.Fizzled == true then return true end
		local idx = props.Index
		if idx ~= nil and UNIVERSAL_CANCEL_IDX[idx] == true then
			return true
		end
		return false
	end

	-- Verified Replicator Specifications (100% aligned with PlaceVersion 1295 Composite dump)
	-- kind:
	--   "feint"       -> cancels all active melee/windup threats from attacker
	--   "outcome"     -> server combat outcome signal (Parry, PerfectDodge, Hits)
	--   "lockon"      -> ranged target lock telegraph (Props.Victim, Props.Time)
	--   "indicator"   -> generic server glint / red critical flash
	--   "projectile"  -> 3D moving projectile / wave / beam with speed & radius
	--   "beam"        -> instant/delayed linear beam from Origin/From along Direction/To
	--   "aoe"         -> spherical / cylindrical burst around Center/At/To or Attacker
	--   "melee_tele"  -> phased melee/heavy/grab skill telegraph
	ReplicatorCatalog.SPECS = {
		-- Core Combat Signals
		["Combat/Feint"]        = { kind = "feint" },
		["Combat/Parry"]        = { kind = "outcome", outcome = "PARRY" },
		["Combat/PerfectDodge"] = { kind = "outcome", outcome = "PERFECT_DODGE" },
		["Combat/Hits"]         = { kind = "outcome", outcome = "HIT" },
		["Combat/Indicator"]    = { kind = "indicator", critDelay = 0.36, normalDelay = 0.27, critReach = 12.0, normalReach = 9.0 },
		["Combat/ChargedPunch"] = {
			kind = "melee_tele", src = "Combat:ChargedPunch",
			windupIdx = { Charge = 0.44 }, strikeIdx = { Release = 0.08 }, endIdx = { End = true, Hit = true },
			reach = 10.0, radius = 8.0, shape = "lane", resp = "parry", guardbreak = true,
		},

		-- Ranged Weapon Lock-Ons & Projectiles
		["Weapons/Bow/Target"] = {
			kind = "lockon", src = "Bow:AimLock", defaultTime = 0.25, range = 140, radius = 4.5, resp = "parry",
		},
		["Weapons/Glock/Target"] = {
			kind = "lockon", src = "Gun:AimLock", defaultTime = 0.25, range = 78, radius = 4.5, resp = "parry",
		},
		["Weapons/Glock/Shot"] = {
			kind = "beam", src = "Glock:Shot", defaultStrike = 0.06, range = 72, radius = 3.8, resp = "parry",
		},
		["Weapons/DualPistols/Shot"] = {
			kind = "beam", src = "DualPistols:Shot", defaultStrike = 0.06, range = 78, radius = 3.8, resp = "parry",
		},
		["Weapons/Bow/Arrow"] = {
			kind = "projectile", src = "Bow:Arrow",
			windupIdx = { Draw = 0.72 }, launchIdx = { Loose = true },
			endIdx = { Stick = true, Pierce = true, Glance = true, Cancel = true },
			speed = 190, range = 145, radius = 3.2, resp = "parry",
		},
		["Weapons/ThrownTool"] = {
			kind = "projectile", src = "Weapon:ThrownTool",
			endIdx = { Caught = true },
			speed = 150, range = 95, radius = 3.6, resp = "parry",
		},
		["Weapons/Kamutoke/Heavy"] = {
			kind = "beam", src = "Kamutoke:HeavyLightning",
			windupIdx = { Start = 0.32 }, strikeIdx = { Flash = 0.13, Strike = 0.06 }, endIdx = { Cancel = true },
			range = 42, radius = 5.5, resp = "parry", guardbreak = true,
		},
		["Weapons/Kamutoke/Rain"] = {
			kind = "aoe", src = "Kamutoke:RainBolt",
			windupIdx = { Raise = 0.30 }, strikeIdx = { Bolt = 0.14 },
			radius = 7.5, resp = "parry",
		},
		["Weapons/Axe/Heavy"] = {
			kind = "melee_tele", src = "Axe:Heavy",
			windupIdx = { Start = 0.48, Glint = 0.22 }, strikeIdx = { Step = 0.14 }, endIdx = { Impact = true, Struck = true },
			reach = 11.5, radius = 8.5, shape = "lane", resp = "parry", guardbreak = true,
		},
		["Weapons/Katana/Heavy"] = {
			kind = "melee_tele", src = "Katana:Heavy",
			windupIdx = { Start = 0.45 }, strikeIdx = { Step = 0.15 }, endIdx = { Struck = true },
			reach = 13.0, radius = 9.0, shape = "lane", resp = "parry", guardbreak = true,
		},
		["Weapons/PlayfulCloud/Cloudburst"] = {
			kind = "melee_tele", src = "PlayfulCloud:Cloudburst",
			windupIdx = { Start = 0.36 }, strikeIdx = { Flash = 0.12 }, endIdx = { Smack = true, Struck = true, Off = true },
			reach = 15.0, radius = 8.5, shape = "lane", resp = "parry", guardbreak = true,
		},
		["Weapons/PlayfulCloud/Heavy"] = {
			kind = "melee_tele", src = "PlayfulCloud:Heavy",
			windupIdx = { Start = 0.42 }, strikeIdx = { Crack = 0.14 }, endIdx = { Struck = true },
			reach = 13.5, radius = 8.5, shape = "lane", resp = "parry", guardbreak = true,
		},
		["Weapons/ThousandMiles/Heavy"] = {
			kind = "melee_tele", src = "ThousandMiles:Heavy",
			endIdx = { Miss = true }, defaultStrike = 0.38,
			reach = 22.0, radius = 8.5, shape = "ray", resp = "parry", guardbreak = true,
		},
		["Weapons/SplitSoul/Tear"] = {
			kind = "projectile", src = "SplitSoul:Tear",
			defaultLaunch = true, speed = 160, range = 65, radius = 5.5, resp = "parry", blockBypass = true,
		},
		["Weapons/Rapier/Heavy"] = {
			kind = "melee_tele", src = "Rapier:Heavy",
			windupIdx = { Start = 0.32 }, strikeIdx = { Step = 0.12 }, endIdx = { Struck = true },
			reach = 11.5, radius = 6.0, shape = "lane", resp = "parry", guardbreak = true,
		},
		["Weapons/Rapier/Barrage"] = {
			kind = "melee_tele", src = "Rapier:Barrage",
			windupIdx = { Start = 0.24 }, strikeIdx = { Step = 0.12 }, endIdx = { Struck = true },
			reach = 11.0, radius = 6.0, shape = "lane", resp = "parry",
		},
		["Weapons/SplitSoul/Heavy"] = {
			kind = "melee_tele", src = "SplitSoul:Heavy",
			windupIdx = { Start = 0.48 }, strikeIdx = { Step = 0.15, Cut = 0.08 }, endIdx = { Struck = true },
			reach = 12.0, radius = 8.5, shape = "lane", resp = "parry", guardbreak = true,
		},
		["Weapons/Tanto/Heavy"] = {
			kind = "melee_tele", src = "Tanto:Heavy",
			windupIdx = { Start = 0.38 }, strikeIdx = { Step = 0.14 }, endIdx = { Struck = true },
			reach = 10.5, radius = 6.5, shape = "lane", resp = "parry", guardbreak = true,
		},
		["Weapons/RunAttack"] = {
			kind = "melee_tele", src = "Weapon:RunAttack",
			windupIdx = { [1] = 0.24 }, strikeIdx = { [2] = 0.08 },
			reach = 11.0, radius = 7.5, shape = "lane", resp = "parry",
		},

		-- Limitless
		["Abilities/Limitless/ReversalRed"] = {
			kind = "projectile", src = "Limitless:ReversalRed",
			windupIdx = { [1] = 0.45 }, launchIdx = { [2] = true }, steerIdx = { [4] = true, [5] = true },
			endIdx = { [0] = true, [3] = true },
			speed = 190, range = 240, radius = 5.8, resp = "parry", guardbreak = true,
		},
		["Abilities/Limitless/HollowPurple"] = {
			kind = "projectile", src = "Limitless:HollowPurple",
			windupIdx = { [1] = 0.80 }, launchIdx = { [2] = true }, steerIdx = { [4] = true },
			endIdx = { [0] = true, [3] = true },
			speed = 120, range = 205, radius = 10.5, resp = "dodge", unparryable = true, preferLateral = true,
		},
		["Abilities/Limitless/LapseBlue"] = {
			kind = "aoe", src = "Limitless:LapseBlue",
			windupIdx = { [1] = 0.34, [8] = 0.55 }, strikeIdx = { [2] = 0.12, [5] = 0.08 },
			endIdx = { [0] = true, [3] = true },
			radius = 15.0, resp = "parry", blockBypass = true,
		},
		["Abilities/Limitless/UnlimitedVoid"] = {
			kind = "aoe", src = "Domain:UnlimitedVoid",
			windupIdx = { [1] = 0.38 }, strikeIdx = { [3] = 0.08 },
			radius = 40.0, resp = "dodge", unparryable = true,
		},
		["Abilities/Limitless/VoidRun"] = {
			kind = "melee_tele", src = "Limitless:VoidRun",
			windupIdx = { Run = 0.22 }, strikeIdx = { Snatch = 0.10 }, endIdx = { End = true },
			reach = 14.0, radius = 7.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true,
		},

		-- Shrine
		["Abilities/Shrine/Dismantle"] = {
			kind = "projectile", src = "Shrine:Dismantle",
			windupIdx = { [1] = 0.28 }, launchIdx = { [2] = true },
			endIdx = { [0] = true, [3] = true },
			speed = 185, range = 145, radius = 6.2, resp = "parry",
		},
		["Abilities/Shrine/WebDismantle"] = {
			kind = "projectile", src = "Shrine:WebDismantle",
			windupIdx = { [1] = 0.32 }, launchIdx = { [2] = true, [5] = true },
			endIdx = { [0] = true },
			speed = 175, range = 120, radius = 10.0, resp = "parry",
		},
		["Abilities/Shrine/Cleave"] = {
			kind = "aoe", src = "Shrine:Cleave",
			windupIdx = { [1] = 0.24 }, strikeIdx = { [2] = 0.10, [3] = 0.10, [5] = 0.12, [7] = 0.12, [8] = 0.16 },
			endIdx = { [0] = true },
			radius = 16.0, resp = "parry",
		},
		["Abilities/Shrine/Fuga"] = {
			kind = "projectile", src = "Shrine:Fuga",
			windupIdx = { [1] = 0.65 }, launchIdx = { [2] = true },
			endIdx = { [0] = true, [3] = true },
			speed = 185, range = 180, radius = 12.0, resp = "dodge", guardbreak = true, preferLateral = true,
		},
		["Abilities/Shrine/WorldCuttingSlash"] = {
			kind = "beam", src = "Shrine:WorldCuttingSlash",
			windupIdx = { [1] = 0.45 }, strikeIdx = { [3] = 0.30 }, endIdx = { [0] = true },
			range = 135, radius = 7.0, resp = "dodge", unparryable = true, preferLateral = true,
		},
		["Abilities/Shrine/MalevolentShrine"] = {
			kind = "aoe", src = "Domain:MalevolentShrine",
			windupIdx = { [1] = 0.45 },
			radius = 45.0, resp = "dodge", unparryable = true,
		},

		-- Blood Manipulation
		["Abilities/Blood-Manipulation/PiercingBlood"] = {
			kind = "beam", src = "BloodManipulation:PiercingBlood",
			windupIdx = { Gather = 0.95, Converge = 0.95 }, strikeIdx = { Fire = 0.08, Sweep = 0.10 },
			endIdx = { Off = true, Release = true },
			range = 105, radius = 4.8, resp = "dodge", unparryable = true, preferLateral = true,
		},
		["Abilities/Blood-Manipulation/SlicingExorcism"] = {
			kind = "projectile", src = "BloodManipulation:SlicingExorcism",
			endIdx = { Parried = true, Spent = true, Stop = true },
			defaultLaunch = true, speed = 175, range = 100, radius = 5.2, resp = "parry",
		},
		["Abilities/Blood-Manipulation/BloodMeteorite"] = {
			kind = "projectile", src = "BloodManipulation:BloodMeteorite",
			endIdx = { Land = true, Unorbit = true },
			defaultLaunch = true, speed = 135, range = 90, radius = 4.8, resp = "parry",
		},
		["Abilities/Blood-Manipulation/Supernova"] = {
			kind = "aoe", src = "BloodManipulation:Supernova",
			windupIdx = { Gather = 0.36 }, endIdx = { Off = true },
			defaultStrike = 0.16, radius = 16.0, resp = "parry", blockBypass = true,
		},
		["Abilities/Blood-Manipulation/CrimsonBinding"] = {
			kind = "aoe", src = "BloodManipulation:CrimsonBinding",
			defaultStrike = 0.36, radius = 7.5, resp = "dodge", blockBypass = true, isGrab = true,
		},
		["Abilities/Blood-Manipulation/BloodEdge"] = {
			kind = "melee_tele", src = "BloodManipulation:BloodEdge",
			strikeIdx = { Cut = 0.14 }, endIdx = { Stop = true },
			reach = 12.0, radius = 7.5, shape = "lane", resp = "parry",
		},

		-- Disaster Flames & Disaster Plants
		["Abilities/Disaster-Flames/FireBlast"] = {
			kind = "projectile", src = "DisasterFlames:FireBlast",
			launchIdx = { [1] = true }, endIdx = { [0] = true, [8] = true },
			speed = 135, range = 115, radius = 8.0, resp = "parry",
		},
		["Abilities/Disaster-Flames/EmberInsects"] = {
			kind = "projectile", src = "DisasterFlames:EmberInsects",
			windupIdx = { Cast = 0.34 }, launchIdx = { Loose = true },
			endIdx = { Fizzle = true, Dud = true, Boom = true },
			speed = 95, range = 90, radius = 5.5, resp = "parry",
		},
		["Abilities/Disaster-Flames/HeatedBurst"] = {
			kind = "melee_tele", src = "DisasterFlames:HeatedBurst",
			windupIdx = { [1] = 0.30, [2] = 0.18 }, strikeIdx = { [4] = 0.08 },
			reach = 15.0, radius = 9.0, shape = "lane", resp = "parry",
		},
		["Abilities/Disaster-Flames/VolcanicHail"] = {
			kind = "aoe", src = "DisasterFlames:VolcanicHail",
			windupIdx = { [1] = 0.45, [2] = 0.32 }, strikeIdx = { [3] = 0.18, [6] = 0.14 }, endIdx = { [0] = true, [5] = true },
			radius = 11.5, resp = "dodge",
		},
		["Abilities/Disaster-Flames/MeteorRide"] = {
			kind = "projectile", src = "DisasterFlames:MaximumMeteor",
			windupIdx = { [1] = 0.80 }, launchIdx = { [4] = true }, endIdx = { [0] = true },
			speed = 85, range = 160, radius = 22.0, resp = "dodge", guardbreak = true,
		},
		["Abilities/Disaster-Flames/CoffinoftheIronMountain"] = {
			kind = "aoe", src = "Domain:CoffinoftheIronMountain",
			windupIdx = { [1] = 0.45 }, strikeIdx = { [2] = 0.12 }, endIdx = { [0] = true },
			radius = 38.0, resp = "dodge", unparryable = true,
		},
		["Abilities/Disaster-Plants/Plants"] = {
			kind = "projectile", src = "DisasterPlants:Attack",
			windupIdx = { SeaCharge = 0.50 }, launchIdx = { Buds = true, Roots = true, SeaFire = true },
			endIdx = { BudsOff = true, FieldEnd = true, GuardEnd = true },
			speed = 90, range = 75, radius = 7.5, resp = "parry",
		},

		-- Cursed Energy Discharge
		["Abilities/Cursed-Energy-Discharge/Discharge"] = {
			kind = "projectile", src = "CEDischarge:Blast",
			windupIdx = { Gather = 0.44, SplitReady = 0.32 },
			launchIdx = { Fire = true, Shot = true, Split = true, SplitBarrage = true, SplitRain = true },
			endIdx = { Off = true, ShotHit = true, SplitOff = true },
			speed = 175, range = 130, radius = 6.0, resp = "parry", guardbreak = true,
		},
		["Abilities/Cursed-Energy-Discharge/Sweep"] = {
			kind = "projectile", src = "CEDischarge:GraniteSweep",
			windupIdx = { Gather = 0.44 }, launchIdx = { Wave = true }, endIdx = { Off = true },
			speed = 150, range = 95, radius = 9.5, resp = "parry", guardbreak = true,
		},
		["Abilities/Cursed-Energy-Discharge/Recoil"] = {
			kind = "projectile", src = "CEDischarge:Recoil",
			launchIdx = { Recoil = true },
			speed = 72, range = 48, radius = 5.5, resp = "parry",
		},
		["Abilities/Cursed-Energy-Discharge/Charge"] = {
			kind = "melee_tele", src = "CEDischarge:ShoulderCharge",
			windupIdx = { Go = 0.25 }, strikeIdx = { Punch = 0.10, Blow = 0.10 },
			reach = 16.0, radius = 8.0, shape = "lane", resp = "parry",
		},

		-- Cursed Spirit Manipulation
		["Abilities/Cursed-Spirit-Manipulation/Curses"] = {
			kind = "projectile", src = "CSM:SummonCurse",
			windupIdx = { Form = 0.40 }, launchIdx = { Portal = true, Uzumaki = true },
			endIdx = { Fade = true, Return = true },
			speed = 70, range = 160, radius = 8.0, resp = "parry",
		},
		["Abilities/Cursed-Spirit-Manipulation/Uzumaki"] = {
			kind = "projectile", src = "CSM:MaximumUzumaki",
			endIdx = { Fizzle = true },
			defaultLaunch = true, speed = 170, range = 120, radius = 13.0, resp = "dodge", guardbreak = true, preferLateral = true,
		},

		-- Technique Extinguishment (Angel)
		["Abilities/Technique-Extinguishment/Angel/Crosses"] = {
			kind = "projectile", src = "Extinguishment:CrossesOfLight",
			windupIdx = { Cast = 0.30 }, launchIdx = { Cross = true, Blow = true, Rain = true },
			endIdx = { End = true, Stick = true },
			speed = 162, range = 76, radius = 4.8, resp = "parry",
		},
		["Abilities/Technique-Extinguishment/Angel/Judgement"] = {
			kind = "projectile", src = "Extinguishment:JudgementCross",
			windupIdx = { Build = 0.80, Seize = 0.18 }, launchIdx = { Loose = true },
			endIdx = { End = true },
			speed = 150, range = 94, radius = 5.0, resp = "parry", guardbreak = true,
		},
		["Abilities/Technique-Extinguishment/Angel"] = {
			kind = "aoe", src = "Extinguishment:JacobsLadder",
			windupIdx = { Charge = 0.42 }, strikeIdx = { Unleash = 0.14, Flight = 0.18 },
			endIdx = { Cancel = true, Reset = true },
			radius = 12.0, resp = "dodge", unparryable = true,
		},
		["Abilities/Technique-Extinguishment/Angel/Unseal"] = {
			kind = "aoe", src = "Extinguishment:Unseal",
			windupIdx = { Light = 0.22 }, strikeIdx = { Palm = 0.14, Strike = 0.16 },
			radius = 9.0, resp = "parry",
		},

		-- Rika (includes RikaCrush [10] unparryable grab, Tree1126 & AuthenticMutualLove)
		["Abilities/Rika/PureLove"] = {
			kind = "projectile", src = "Rika:PureLoveBeam",
			windupIdx = { Gather = 0.58 }, launchIdx = { Fire = true },
			endIdx = { Off = true, BeamEnd = true },
			speed = 210, range = 155, radius = 9.0, resp = "dodge", unparryable = true, guardbreak = true, preferLateral = true,
		},
		["Abilities/Rika/Rika"] = {
			kind = "aoe", src = "Rika:CrushAndStrike",
			strikeIdx = { [3] = 0.22, [4] = 0.25, [10] = 0.26, [14] = 0.22 },
			radius = 12.0, resp = "dodge", unparryable = true, blockBypass = true, isGrab = true,
		},
		["Abilities/Rika/Rika/Tree1126"] = {
			kind = "aoe", src = "Rika:ManifestArsenal",
			strikeIdx = { [23] = 0.35, [24] = 0.35, [25] = 0.42, [26] = 0.45 },
			radius = 24.0, resp = "dodge", unparryable = true,
		},
		["Abilities/Rika/AuthenticMutualLove"] = {
			kind = "aoe", src = "Domain:AuthenticMutualLove",
			windupIdx = { [1] = 0.45 }, strikeIdx = { [2] = 0.14 }, endIdx = { [0] = true },
			radius = 38.0, resp = "dodge", unparryable = true,
		},

		-- Ten Shadows
		["Abilities/Ten-Shadows/Flood"] = {
			kind = "projectile", src = "TenShadows:PiercingWater",
			windupIdx = { Charge = 0.42 }, launchIdx = { Fire = true }, endIdx = { Hit = true },
			speed = 380, range = 110, radius = 4.8, resp = "parry",
		},
		["Abilities/Ten-Shadows/PiercingOx"] = {
			kind = "projectile", src = "TenShadows:PiercingOx",
			windupIdx = { Paw = 0.42, Lane = 0.38 }, launchIdx = { Charge = true },
			endIdx = { End = true, Wall = true, Hit = true },
			speed = 70, range = 95, radius = 6.5, resp = "dodge", guardbreak = true, preferLateral = true,
		},
		["Abilities/Ten-Shadows/Nue"] = {
			kind = "projectile", src = "TenShadows:Nue",
			windupIdx = { Charge = 0.34 }, launchIdx = { Dive = true, Swoop = true, Bolt = true, Discharge = true },
			endIdx = { Vanish = true, Land = true, Killed = true },
			speed = 95, range = 85, radius = 9.0, resp = "parry",
		},
		["Abilities/Ten-Shadows/Toad"] = {
			kind = "melee_tele", src = "TenShadows:ToadTongue",
			strikeIdx = { Grab = 0.20, Lash = 0.18 }, endIdx = { Release = true },
			reach = 28.0, radius = 5.5, shape = "ray", resp = "dodge", blockBypass = true, isGrab = true,
		},
		["Abilities/Ten-Shadows/Shadows"] = {
			kind = "aoe", src = "TenShadows:Shikigami",
			windupIdx = { Telegraph = 0.34, BurrowRun = 0.34 },
			strikeIdx = {
				Bite = 0.22, Rend = 0.22, Kick = 0.18, Erupt = 0.20, Drop = 0.26,
				Stomp = 0.28, Spray = 0.24, Quake = 0.26, Slice = 0.20, Crush = 0.26,
			},
			radius = 11.5, resp = "parry",
		},
		["Abilities/Ten-Shadows/Mahoraga"] = {
			kind = "aoe", src = "TenShadows:MahoragaSummon",
			windupIdx = { Begin = 0.50 }, strikeIdx = { Collapse = 0.20, Break = 0.18 },
			radius = 20.0, resp = "dodge",
		},
		["Abilities/Ten-Shadows/RoundDeer"] = {
			kind = "aoe", src = "TenShadows:RoundDeer",
			strikeIdx = { Sweep = 0.24, Crack = 0.22 }, endIdx = { Disperse = true },
			radius = 10.5, resp = "parry",
		},
		["Abilities/Ten-Shadows/ShadowGarden"] = {
			kind = "aoe", src = "Domain:ChimeraShadowGarden",
			windupIdx = { Sign = 0.42 },
			strikeIdx = { Flood = 0.25, Double = 0.22, Dive = 0.24, Overhead = 0.26 },
			endIdx = { Cancel = true, Fake = true },
			radius = 36.0, resp = "dodge", unparryable = true,
		},
		["Abilities/Ten-Shadows/ShadowSwim"] = {
			kind = "aoe", src = "TenShadows:ShadowSwim",
			strikeIdx = { Rise = 0.22, Geyser = 0.22 },
			radius = 8.5, resp = "parry",
		},
		["Abilities/Ten-Shadows/Upgrades"] = {
			kind = "aoe", src = "TenShadows:TotalityStrike",
			strikeIdx = { Totality = 0.24, BloodFalls = 0.26, ToadSlam = 0.26 },
			radius = 15.0, resp = "parry", guardbreak = true,
		},

		-- Axe, Cursed, Boogie Woogie, Projection, Katana, Strength & TreeSkills
		["Abilities/Axe/ClawSlam"] = {
			kind = "melee_tele", src = "Axe:ClawSlam",
			windupIdx = { Start = 0.44, Step = 0.18 }, endIdx = { Whiff = true, Off = true },
			reach = 12.0, radius = 7.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true,
		},
		["Abilities/Boogie-Woogie/Swap"] = {
			kind = "feint", src = "BoogieWoogie:Swap",
		},
		["Abilities/Cursed/NewShadow"] = {
			kind = "aoe", src = "Cursed:NewShadowDraw",
			windupIdx = { Sheathe = 0.30 }, defaultStrike = 0.22,
			radius = 14.0, resp = "parry",
		},
		["Abilities/TreeSkills"] = {
			kind = "melee_tele", src = "SkillTree:ActiveMove",
			windupIdx = { Gather = 0.34, Step = 0.18 },
			strikeIdx = { Strike = 0.14, Burst = 0.16, Loose = 0.16, Throw = 0.18, Pull = 0.18 },
			reach = 16.0, radius = 9.0, shape = "lane", resp = "parry",
		},
		["Abilities/Projection-Sorcery/TimeCellMoonPalace"] = {
			kind = "aoe", src = "Domain:TimeCellMoonPalace",
			windupIdx = { [1] = 0.22 }, strikeIdx = { [2] = 0.10 }, endIdx = { [0] = true },
			radius = 38.0, resp = "dodge", unparryable = true,
		},
		["Abilities/Projection-Sorcery/AirFrames"] = {
			kind = "melee_tele", src = "Projection:AirFrames",
			defaultStrike = 0.18, reach = 12.0, radius = 7.0, shape = "lane", resp = "parry",
		},
		["Abilities/Projection-Sorcery/FrameBarrage"] = {
			kind = "melee_tele", src = "Projection:FrameBarrage",
			defaultStrike = 0.14, reach = 10.0, radius = 7.0, shape = "lane", resp = "parry",
		},
		["Abilities/Katana/RendingMoon"] = {
			kind = "melee_tele", src = "Katana:RendingMoon",
			defaultStrike = 0.32, reach = 16.0, radius = 8.0, shape = "lane", resp = "parry", guardbreak = true,
		},
		["Abilities/Strength/DivergentFist"] = {
			kind = "melee_tele", src = "Strength:DivergentFist",
			windupIdx = { Gather = 0.30 }, endIdx = { Whiff = true, Off = true },
			reach = 10.0, radius = 7.0, shape = "lane", resp = "parry",
		},
		["Abilities/Strength/HookShot"] = {
			kind = "melee_tele", src = "Strength:HookShot",
			defaultStrike = 0.24, reach = 26.0, radius = 6.0, shape = "ray", resp = "dodge", blockBypass = true, isGrab = true,
		},
		["Abilities/Strength/Repress"] = {
			kind = "melee_tele", src = "Strength:Repress",
			defaultStrike = 0.28, reach = 11.0, radius = 7.0, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true,
		},
		["Abilities/Strength/DropKick"] = {
			kind = "melee_tele", src = "Strength:DropKick",
			endIdx = { Impact = true, Wall = true, Skid = true, End = true },
			defaultStrike = 0.26, reach = 18.0, radius = 7.5, shape = "lane", resp = "parry", guardbreak = true,
		},
		["CurseUsers/Tear"] = {
			kind = "projectile", src = "CurseUser:TearSlash",
			defaultLaunch = true, speed = 150, range = 75, radius = 5.5, resp = "parry",
		},
		["CurseUsers/Tell"] = {
			kind = "indicator", critDelay = 0.35, normalDelay = 0.30, critReach = 14.0, normalReach = 11.0,
		},

		-- Inverted Spear & Projection Sorcery & Strength Projectiles
		["Abilities/InvertedSpear/ChainsOfHeaven"] = {
			kind = "projectile", src = "InvertedSpear:ChainsOfHeaven",
			windupIdx = { Coil = 0.25 }, defaultLaunch = true,
			speed = 210, range = 85, radius = 4.2, resp = "parry", blockBypass = true,
		},
		["Abilities/Projection-Sorcery/FrameRush"] = {
			kind = "melee_tele", src = "Projection:FrameRush",
			windupIdx = { Start = 0.28 }, endIdx = { End = true },
			reach = 22.0, radius = 7.0, shape = "lane", resp = "parry", blockBypass = true,
		},
		["Abilities/Projection-Sorcery/AfterimageRing"] = {
			kind = "aoe", src = "Projection:AfterimageRing",
			defaultStrike = 0.14, radius = 9.0, resp = "parry", blockBypass = true,
		},
		["Abilities/Strength/StoneThrow"] = {
			kind = "projectile", src = "Strength:StoneThrow",
			endIdx = { Drop = true }, defaultLaunch = true,
			speed = 135, range = 85, radius = 4.5, resp = "parry",
		},
		["Abilities/Strength/Uproot"] = {
			kind = "projectile", src = "Strength:Uproot",
			defaultLaunch = true, speed = 125, range = 80, radius = 6.0, resp = "parry", guardbreak = true,
		},
		["Abilities/Katana/BattoDraw"] = {
			kind = "melee_tele", src = "Katana:BattoDraw",
			defaultStrike = 0.34, reach = 18.0, radius = 8.0, shape = "lane", resp = "parry",
		},
		["Abilities/Katana/EveningMoon"] = {
			kind = "projectile", src = "Katana:EveningMoon",
			endIdx = { End = true }, defaultLaunch = true,
			speed = 155, range = 65, radius = 5.5, resp = "parry",
		},
		["Abilities/General/Burst"] = {
			kind = "aoe", src = "General:Burst",
			defaultStrike = 0.18, radius = 14.0, resp = "parry",
		},
		["Abilities/General/Rush"] = {
			kind = "melee_tele", src = "General:Rush",
			defaultStrike = 0.26, reach = 16.0, radius = 7.5, shape = "lane", resp = "parry",
		},

		-- Bosses, Curses & Mammoth Encounters
		["Bosses/Ogi"] = {
			kind = "projectile", src = "Boss_Ogi:BlazeSlash",
			endIdx = { ExtendEnd = true }, defaultLaunch = true,
			speed = 75, range = 24, radius = 12.0, resp = "parry", guardbreak = true,
		},
		["Bosses/Toji"] = {
			kind = "melee_tele", src = "Boss_Toji:Blitz",
			windupIdx = { Vanish = 0.16, Phase = 0.16, Swap = 0.16 }, strikeIdx = { Stab = 0.10 },
			reach = 15.0, radius = 9.0, shape = "circle", resp = "parry", blockBypass = true,
		},
		["Bosses/Mahoraga"] = {
			kind = "aoe", src = "Boss_Mahoraga:Shockwave",
			defaultStrike = 0.32, radius = 18.0, resp = "parry", guardbreak = true,
		},
		["Curses/Beasts"] = {
			kind = "aoe", src = "Curse:BeastStrike",
			defaultStrike = 0.28, radius = 11.5, resp = "parry",
		},
		["Curses/Vengeful/Pillar"] = {
			kind = "aoe", src = "Vengeful:Pillar",
			defaultStrike = 0.35, radius = 12.0, resp = "dodge",
		},
		["Encounters/IceSerpent"] = {
			kind = "aoe", src = "Encounter_IceSerpent",
			windupIdx = { Crack = 0.45, Breach = 0.38 },
			strikeIdx = { Plunge = 0.22, Shard = 0.24, IceQuake = 0.28, Sweep = 0.25, Crash = 0.25 },
			radius = 22.0, resp = "dodge", guardbreak = true,
		},
		["Encounters/Mammoth"] = {
			kind = "aoe", src = "Encounter_Centipede",
			windupIdx = { Heave = 0.42, Rumble = 0.40 },
			strikeIdx = { Quake = 0.28, Dive = 0.25, Erupt = 0.24, Impact = 0.15 },
			radius = 22.0, resp = "dodge", guardbreak = true,
		},
		["Encounters/ReaperMantis"] = {
			kind = "aoe", src = "Encounter_ReaperMantis",
			windupIdx = { Windup = 0.42, Crouch = 0.36 },
			strikeIdx = { Reap = 0.22, Cut = 0.18, Scythe = 0.22, Charge = 0.20, Burst = 0.20, Throw = 0.24 },
			radius = 20.0, resp = "parry", guardbreak = true,
		},
		["Encounters/SpiderMother"] = {
			kind = "aoe", src = "Encounter_SpiderMother",
			windupIdx = { Tremble = 0.40, Leap = 0.42 },
			strikeIdx = { Glob = 0.26, Web = 0.24, Slam = 0.24, Drop = 0.22 },
			radius = 18.0, resp = "dodge", guardbreak = true,
		},
	}
end

-- ============================================================================
-- FLUFFY (CALAMITY) — 05 HITBOX GEOMETRY, TRAJECTORY SOLVER & 3D VISUALIZER
-- Pure math functions for OBB/Lane, Cone, Sphere/Circle, and Swept Projectile
-- Cylinder Time-To-Contact (TTC) with relative velocity & point-blank cross-up.
-- ============================================================================
local HitboxMath = {}
ClientCtx.HitboxMath = HitboxMath

do
	local function flatVec(v)
		return Vector3.new(v.X, 0, v.Z)
	end

	-- Closest point & distance from point P to segment [A, B], plus parameter t in [0, 1]
	function HitboxMath.pointToSegment(p, a, b)
		local ab = b - a
		local lenSq = ab:Dot(ab)
		if lenSq < 1e-6 then
			return (p - a).Magnitude, 0, a
		end
		local t = math.clamp((p - a):Dot(ab) / lenSq, 0, 1)
		local closest = a + ab * t
		return (p - closest).Magnitude, t, closest
	end

	-- Solve 3D moving projectile ETA & closest approach distance to local player
	-- proj: { origin, dir (unit), speed, maxRange, radius, bornAt }
	-- myPos, myVel: Vector3
	function HitboxMath.solveProjectileThreat(proj, myPos, myVel, now, extraPad)
		local elapsed = math.max(0, now - proj.bornAt)
		local speed = math.max(tonumber(proj.speed) or 150, 1)
		local dir = proj.dir
		if not dir or dir.Magnitude < 1e-4 then
			return false, 999, 999
		end
		dir = dir.Unit

		local traveled = elapsed * speed
		local maxRange = tonumber(proj.maxRange) or 160
		if traveled > maxRange + 8 then
			return false, -1, 999
		end

		local curPos = proj.origin + dir * traveled
		local projVel = dir * speed
		local relVel = projVel - (myVel or Vector3.zero) * 0.65
		local relSpeedSq = relVel:Dot(relVel)
		local toMe = myPos - curPos
		local effRadius = (tonumber(proj.radius) or 4.5) + 2.2 + (tonumber(extraPad) or 0)

		-- Already overlapping right now?
		local curDist = toMe.Magnitude
		if curDist <= effRadius then
			return true, 0.0, curDist
		end

		if relSpeedSq < 1.0 then
			return false, 999, curDist
		end

		-- Time of closest approach along relative velocity ray
		local tClosest = toMe:Dot(relVel) / relSpeedSq
		if tClosest < -0.04 then
			-- Already passed us!
			return false, -1, curDist
		end

		local tClamped = math.max(0, tClosest)
		local futureTravel = traveled + tClamped * speed
		if futureTravel > maxRange + effRadius then
			return false, 999, curDist
		end

		local closestSep = (toMe - relVel * tClamped).Magnitude
		if closestSep > effRadius then
			return false, tClamped, closestSep
		end

		-- Compute exact entry time into the sphere of radius `effRadius` (not center of sphere!)
		local halfChordSq = math.max(0, effRadius * effRadius - closestSep * closestSep)
		local dtBack = math.sqrt(halfChordSq / relSpeedSq)
		local tEnter = math.max(0, tClosest - dtBack)
		return true, tEnter, closestSep
	end

	-- Evaluate melee / AoE / linear beam hitbox containment at predicted impact time
	-- spec: { shape = "lane"|"cone"|"circle"|"ray", reach, width }
	function HitboxMath.evaluateMeleeOrBeam(attPos, attLook, attVel, myPos, myVel, etaSec, spec, extraPad)
		local dt = math.clamp(tonumber(etaSec) or 0, 0, 0.45)
		-- Project horizontal motion over remaining windup (bounded to avoid wild extrapolation)
		local aVelXZ = attVel and Vector3.new(attVel.X, 0, attVel.Z) or Vector3.zero
		local mVelXZ = myVel and Vector3.new(myVel.X, 0, myVel.Z) or Vector3.zero
		if aVelXZ.Magnitude > 55 then aVelXZ = aVelXZ.Unit * 55 end
		if mVelXZ.Magnitude > 55 then mVelXZ = mVelXZ.Unit * 55 end

		local predAtt = attPos + aVelXZ * (dt * 0.75)
		local predMe  = myPos + mVelXZ * (dt * 0.65)
		local curDelta = myPos - attPos
		local predDelta = predMe - predAtt

		local curDist = curDelta.Magnitude
		local predDist = predDelta.Magnitude
		local dy = math.abs(predDelta.Y)
		local pad = tonumber(extraPad) or 2.0
		local shape = spec.shape or "lane"
		local reach = (tonumber(spec.reach) or 9.0) + pad
		local width = (tonumber(spec.width) or 7.0) + pad * 0.85

		-- Vertical sanity gate for non-spherical ground attacks
		if shape ~= "circle" and shape ~= "ray" and dy > 12.5 + pad then
			return false, curDist, 180
		end

		local lookXZ = flatVec(attLook or Vector3.new(0, 0, -1))
		if lookXZ.Magnitude < 1e-3 then
			lookXZ = Vector3.new(0, 0, -1)
		else
			lookXZ = lookXZ.Unit
		end

		local toMeXZ = flatVec(predDelta)
		local distXZ = toMeXZ.Magnitude
		local facingDeg = 0
		if distXZ > 0.05 then
			local dot = math.clamp(lookXZ:Dot(toMeXZ / distXZ), -1, 1)
			facingDeg = math.deg(math.acos(dot))
		end

		-- Point-blank overlap (< 3.2 studs) hits regardless of facing jitter in PvP!
		if math.min(curDist, predDist) <= 3.2 + pad * 0.35 and dy <= 8.5 then
			return true, curDist, facingDeg
		end

		if shape == "circle" then
			local hit = (math.min(curDist, predDist) <= reach)
			return hit, curDist, facingDeg
		elseif shape == "cone" then
			local hit = (math.min(curDist, predDist) <= reach) and (facingDeg <= 82)
			return hit, curDist, facingDeg
		elseif shape == "ray" then
			local look3 = (attLook and attLook.Magnitude > 1e-3) and attLook.Unit or lookXZ
			local segEnd = predAtt + look3 * reach
			local perpDist = HitboxMath.pointToSegment(predMe, predAtt - look3 * 1.5, segEnd)
			local hit = (perpDist <= width * 0.5 + 1.4)
			return hit, curDist, facingDeg
		else
			-- Default "lane" (OBB forward box from attacker torso)
			local fwd = toMeXZ:Dot(lookXZ)
			local rightXZ = Vector3.new(-lookXZ.Z, 0, lookXZ.X)
			local lat = math.abs(toMeXZ:Dot(rightXZ))
			local hit = (fwd >= -2.4) and (fwd <= reach) and (lat <= width * 0.5 + 1.2)
			return hit, curDist, facingDeg
		end
	end

	-- ========================================================================
	-- 3D HITBOX VISUALIZER (Parented strictly in gethui()/CoreGui)
	-- ========================================================================
	local vizFolder = nil
	local vizPool = {}

	local function ensureVizFolder()
		if vizFolder and vizFolder.Parent then return vizFolder end
		vizFolder = Instance.new("Folder")
		vizFolder.Name = "CalamityHitboxViz"
		vizFolder:SetAttribute("FluffyOwner", "Calamity")
		vizFolder.Parent = ClientCtx.getOverlayParent()
		return vizFolder
	end

	regCleanup(function()
		if vizFolder then
			pcall(function() vizFolder:Destroy() end)
			vizFolder = nil
		end
		table.clear(vizPool)
	end)

	function HitboxMath.clearVisualizer()
		for _, item in ipairs(vizPool) do
			if item.adorn then item.adorn.Visible = false end
		end
	end

	function HitboxMath.renderThreats(threats)
		if not S.parry.showHitboxes or ClientCtx.Unloading or ClientCtx.Unloaded then
			HitboxMath.clearVisualizer()
			return
		end
		local folder = ensureVizFolder()
		local terrain = Workspace:FindFirstChildOfClass("Terrain") or Workspace
		local idx = 0

		for _, th in ipairs(threats) do
			if idx >= 10 then break end
			idx = idx + 1
			local slot = vizPool[idx]
			if not slot or not slot.adorn or not slot.adorn.Parent then
				local box = Instance.new("BoxHandleAdornment")
				box.Name = "ThreatBox" .. idx
				box.Adornee = terrain
				box.AlwaysOnTop = true
				box.ZIndex = 4
				box.Transparency = 0.62
				box.Parent = folder
				slot = { adorn = box }
				vizPool[idx] = slot
			end

			local box = slot.adorn
			local reach = tonumber(th.reach) or 9
			local width = tonumber(th.width) or 7
			local origin = th.curPos or th.origin
			local dir = th.dir or Vector3.new(0, 0, -1)
			if origin then
				if th.shape == "circle" then
					box.Size = Vector3.new(reach * 2, 5, reach * 2)
					box.CFrame = CFrame.new(origin)
				else
					local flat = Vector3.new(dir.X, 0, dir.Z)
					if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) else flat = flat.Unit end
					box.Size = Vector3.new(math.max(width, 2.5), 5.5, math.min(reach, 80))
					box.CFrame = CFrame.lookAt(origin + flat * (math.min(reach, 80) * 0.5), origin + flat * (math.min(reach, 80) + 1))
				end
				box.Color3 = th.unparryable and Color3.fromRGB(255, 75, 75)
					or (th.triggered and Color3.fromRGB(80, 255, 150) or Color3.fromRGB(255, 200, 70))
				box.Visible = true
			else
				box.Visible = false
			end
		end

		for j = idx + 1, #vizPool do
			if vizPool[j] and vizPool[j].adorn then
				vizPool[j].adorn.Visible = false
			end
		end
	end
end

-- ============================================================================
-- FLUFFY (CALAMITY) — 06 AUTO-PARRY, 3D PROJECTILE/SKILL DEFENSE & TELEMETRY v5
-- Zero-hook dual-channel engine:
--   Channel A: Animator.AnimationPlayed + per-frame PlayingTracks speed/cancel sync
--   Channel B: VisualPacket (Replicator.*) 3D projectiles, beams, lock-ons & feints
-- ============================================================================
local ParryEngine = {
	activeThreats     = {}, -- [threatKey] = threatRecord
	activeProjectiles = {}, -- [projId] = projRecord
	activeCounters    = {}, -- [Model] = expireClock
	watchedEntities   = {}, -- [Model] = { conns = {...}, animator = Animator? }
	visualThreats     = {}, -- array snapshot for 3D Hitbox Visualizer
	nextThreatId      = 0,
	lastAction        = nil, -- { seq, kind, threatId, attName, src, clk }
	lastHudSummary    = "Idle — Watching threats",
	Telemetry = {
		schemaVersion = 5,
		stats = {
			parry        = 0,
			perfectDodge = 0,
			block        = 0,
			hit          = 0,
			guardbreak   = 0,
			defBlock     = 0,
			defDodge     = 0,
			feintCancel  = 0,
			skip         = 0,
			deltaCount   = 0,
			deltaSumMs   = 0,
		},
		skipReasons = {},
		logs        = {},
		maxRetained = 350,
		seq         = 0,
		dropped     = 0,
	},
}
ClientCtx.ParryEngine = ParryEngine

do
	local GameAdapter       = ClientCtx.GameAdapter
	local AnimCatalog       = ClientCtx.AnimCatalog
	local ReplicatorCatalog = ClientCtx.ReplicatorCatalog
	local HitboxMath        = ClientCtx.HitboxMath
	local Telemetry         = ParryEngine.Telemetry
	local rng               = Random.new()

	local function round1(n)
		return math.floor((tonumber(n) or 0) * 10 + 0.5) / 10
	end

	local function roundMs(sec)
		return math.floor((tonumber(sec) or 0) * 1000 + 0.5)
	end

	local function pushLog(entry)
		Telemetry.seq = Telemetry.seq + 1
		entry.seq = Telemetry.seq
		entry.clk = math.floor(os.clock() * 1000 + 0.5) / 1000
		entry.ts  = os.date("%H:%M:%S")
		entry.ping = ClientCtx.getPingMs()
		local logs = Telemetry.logs
		logs[#logs + 1] = entry
		if #logs > Telemetry.maxRetained then
			table.remove(logs, 1)
			Telemetry.dropped = Telemetry.dropped + 1
		end
		return entry.seq
	end

	local function recordSkip(reason, detail)
		Telemetry.stats.skip = Telemetry.stats.skip + 1
		Telemetry.skipReasons[reason] = (Telemetry.skipReasons[reason] or 0) + 1
		if detail then
			detail.kind   = "SKIP"
			detail.ev     = "SKIP"
			detail.stage  = detail.stage or "expired"
			detail.sample = "event"
			detail.note   = reason
			pushLog(detail)
		end
	end

	function ParryEngine.resetTelemetry()
		for k in pairs(Telemetry.stats) do
			Telemetry.stats[k] = 0
		end
		table.clear(Telemetry.skipReasons)
		table.clear(Telemetry.logs)
		Telemetry.seq = 0
		Telemetry.dropped = 0
	end

	function ParryEngine.exportTelemetryJson(writeToDisk)
		local logs = Telemetry.logs
		local firstSeq = logs[1] and logs[1].seq or 0
		local lastSeq  = logs[#logs] and logs[#logs].seq or 0
		local payload = {
			schemaVersion = Telemetry.schemaVersion,
			game          = "CALAMITY",
			placeId       = game.PlaceId,
			placeVersion  = game.PlaceVersion,
			exportedAt    = os.date("%Y-%m-%d %H:%M:%S"),
			pingMs        = ClientCtx.getPingMs(),
			deltaBasis    = "same-actor or latest defense action to server outcome, max 850ms",
			statsBasis    = "session since reset; distant noise aggregated in skipReasons",
			retained      = #logs,
			dropped       = Telemetry.dropped,
			firstSeq      = firstSeq,
			lastSeq       = lastSeq,
			stats         = Telemetry.stats,
			skipReasons   = Telemetry.skipReasons,
			logs          = logs,
		}
		local ok, encoded = pcall(HttpService.JSONEncode, HttpService, payload)
		if not ok or type(encoded) ~= "string" then
			return nil, "json_encode_failed"
		end
		local clipFn = setclipboard or toclipboard or (Clipboard and Clipboard.set)
		local copied = false
		if type(clipFn) == "function" then
			copied = pcall(clipFn, encoded)
		end
		local savedFile = false
		if writeToDisk and type(writefile) == "function" then
			savedFile = pcall(writefile, "calamity_ap_telemetry.json", encoded)
		end
		return encoded, { copied = copied, savedFile = savedFile, count = #logs }
	end

	-- ========================================================================
	-- ENTITY CLASSIFICATION & COUNTER-STANCE TRACKING
	-- ========================================================================
	function ParryEngine.isInCounterStance(model, now)
		if not model then return false end
		local exp = ParryEngine.activeCounters[model]
		if not exp then return false end
		if (now or os.clock()) <= exp then
			return true
		end
		ParryEngine.activeCounters[model] = nil
		return false
	end

	function ParryEngine.classifyEntity(model)
		if typeof(model) ~= "Instance" or not model:IsA("Model") then
			return nil, false
		end
		local myChar = LocalPlayer.Character
		if model == myChar then
			return "self", false
		end

		-- Check if owned Shikigami / Rika belonging to LocalPlayer
		local ownerId = model:GetAttribute("OwnerId") or model:GetAttribute("OwnerUserId") or model:GetAttribute("Owner")
		local summoner = model:GetAttribute("Summoner")
		if ownerId == LocalPlayer.UserId or ownerId == LocalPlayer.Name or summoner == LocalPlayer.Name or summoner == LocalPlayer.UserId then
			return "ally_summon", false
		end
		if model.Name == ("Rika_" .. LocalPlayer.Name) then
			return "ally_summon", false
		end

		local plr = Players:GetPlayerFromCharacter(model)
		if plr then
			if plr == LocalPlayer then return "self", false end
			-- Party ally check (allow sparring!)
			local myParty = LocalPlayer:GetAttribute("PartyId") or LocalPlayer:GetAttribute("Party")
			local theirParty = plr:GetAttribute("PartyId") or plr:GetAttribute("Party") or model:GetAttribute("PartyId")
			local sparring = (myChar and myChar:GetAttribute("Sparring") == true) or (model:GetAttribute("Sparring") == true)
			if myParty and myParty ~= "" and myParty == theirParty and not sparring then
				return "party_ally", false
			end
			return "player", S.parry.parryPlayers == true
		end

		local mName = model.Name
		local parentName = model.Parent and model.Parent.Name or ""
		if parentName == "TenShadows"
			or mName:find("Rika", 1, true)
			or mName:find("Shadow", 1, true)
			or mName:find("Mahoraga", 1, true)
			or model:GetAttribute("Shikigami") == true
		then
			return "shikigami", S.parry.parryShikigami == true
		end

		if model:GetAttribute("CursePersona") ~= nil
			or model:GetAttribute("Curse") == true
			or model:GetAttribute("Mammoth") ~= nil
			or mName:find("Curse", 1, true)
		then
			return "curse", S.parry.parryCurses == true
		end

		-- Friendly townsfolk non-aggro filter (only ignore if non-hostile folk without weapon swing)
		return "npc", S.parry.parryNpcs == true
	end

	local function isAttackerIncapacitated(model)
		if not model or not model.Parent then return true end
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health <= 0 then return true end
		if model:GetAttribute("Died") or model:GetAttribute("Limp") == true or model:GetAttribute("Ragdolled") == true then
			return true
		end
		local st = tostring(model:GetAttribute("state") or "")
		if st == "Stun" or st == "Guardbreak" or st == "Ragdoll" or st == "Dead" then
			return true
		end
		return false
	end

	local function hasRuntimeUnparryable(model, props)
		if type(props) == "table" then
			if props.Unparryable == true or props.MUnparry == true or props.BlockBypass == true then
				return true
			end
		end
		if model then
			if model:GetAttribute("MUnparry") == true
				or model:GetAttribute("Unparryable") == true
				or model:GetAttribute("GhostUnblockable") == true
			then
				return true
			end
		end
		return false
	end

	-- ========================================================================
	-- PURE TIMING & DECISION FUNCTIONS (DIRECTLY UNIT-TESTABLE)
	-- ========================================================================
	function ParryEngine.computeTriggerWindows(effParryWin, pingMs, cfg)
		cfg = cfg or S.parry
		local pWin = tonumber(effParryWin) or AC_LIMITS.guard.baseParryWindowSec
		local pingSec = (math.clamp(tonumber(pingMs) or 55, 0, 650)) / 1000
		local pingCompSec = (cfg.pingComp ~= false) and (pingSec * (tonumber(cfg.pingWeight) or 0.92)) or 0
		local leadSec = (tonumber(cfg.leadMs) or 18) / 1000

		-- Perfect Parry is first 0.10s (100ms) of guard raise on server; regular Parry is 0.30s+.
		local coreParrySec
		if cfg.aimPerfectParry ~= false then
			coreParrySec = math.min(0.084, pWin * 0.80)
		else
			coreParrySec = math.min(0.195, pWin * 0.68)
		end
		-- Perfect Dodge is first 0.14s (140ms) of dash on server; total dodge i-frames = 0.40s.
		local coreDodgeSec = 0.108

		local parryTriggerSec = math.clamp(coreParrySec + leadSec + pingCompSec, 0.055, 0.52)
		local dodgeTriggerSec = math.clamp(coreDodgeSec + leadSec + pingCompSec, 0.075, 0.55)
		return parryTriggerSec, dodgeTriggerSec, pingCompSec
	end

	function ParryEngine.chooseAction(threat, defState, cfg)
		cfg = cfg or S.parry
		if not defState or not defState.ok then
			return nil, (defState and defState.reason) or "incapacitated"
		end

		local mode = cfg.mode or "Smart (Parry+Dodge)"
		local mustDodge = (threat.unparryable == true)
			or (threat.blockBypass == true)
			or (threat.isGrab == true)
			or (threat.resp == "dodge")

		if mode == "Dodge Only" then
			if defState.canDodge then
				return "Dodge", "Dodge Only mode"
			end
			return nil, "Dodge unavailable"
		elseif mode == "Parry Only" then
			if mustDodge and threat.unparryable then
				return nil, "Unparryable (Parry Only)"
			end
			if defState.canParry then
				return "Parry", nil
			end
			return nil, "Parry unavailable"
		else
			-- Smart (Parry+Dodge)
			if mustDodge then
				if defState.canDodge then
					return "Dodge", threat.unparryable and "Unparryable" or "Dodge preferred"
				elseif (not threat.unparryable) and defState.canParry then
					return "Parry", "Dodge CD fallback"
				end
				return nil, "Dodge unavailable for unparryable"
			else
				if defState.canParry then
					return "Parry", nil
				elseif defState.canDodge then
					return "Dodge", "Block unavailable"
				end
				return nil, "All defenses on cooldown"
			end
		end
	end

	-- ========================================================================
	-- THREAT CREATION, DEDUPLICATION & CANCELLATION
	-- ========================================================================
	local function newThreatId()
		ParryEngine.nextThreatId = ParryEngine.nextThreatId + 1
		return ParryEngine.nextThreatId
	end

	local function sampleJitterSec()
		local maxJ = math.clamp(tonumber(S.parry.humanizerJitterMs) or 0, 0, 45)
		if maxJ <= 0 then return 0 end
		return (rng:NextNumber(0, maxJ)) / 1000
	end

	local function findMatchingAnimThreat(attacker, withinSec, now)
		if not attacker then return nil end
		for _, th in pairs(ParryEngine.activeThreats) do
			if th.attacker == attacker and not th.triggered and not th.canceled then
				if math.abs((th.hitTime or now) - now) <= (withinSec or 0.65) then
					return th
				end
			end
		end
		return nil
	end

	function ParryEngine.cancelAttackerThreats(attacker, replKey, reason)
		local now = os.clock()
		local canceledOurTarget = false
		for k, th in pairs(ParryEngine.activeThreats) do
			if th.attacker == attacker and (replKey == nil or th.replKey == replKey) then
				if th.triggered and (now - (th.triggeredAt or 0)) <= 0.26 then
					canceledOurTarget = true
				end
				th.canceled = true
				ParryEngine.activeThreats[k] = nil
			end
		end
		if replKey then
			for pk, proj in pairs(ParryEngine.activeProjectiles) do
				if proj.attacker == attacker and proj.replKey == replKey then
					ParryEngine.activeProjectiles[pk] = nil
				end
			end
		end

		-- Drop guard immediately on feint if no other threat is imminent!
		if canceledOurTarget and S.parry.cancelOnFeint and GameAdapter.ourBlockHeld then
			local otherImminent = false
			for _, th in pairs(ParryEngine.activeThreats) do
				if not th.canceled and not th.triggered and ((th.hitTime or 999) - now) <= 0.24 then
					otherImminent = true
					break
				end
			end
			if not otherImminent then
				GameAdapter.releaseBlock("feint_cancel")
				Telemetry.stats.feintCancel = Telemetry.stats.feintCancel + 1
				ParryEngine.lastHudSummary = ("Feint Cancel (%s)"):format(attacker and attacker.Name or "Enemy")
				pushLog({
					kind   = "FEINT_CANCEL",
					ev     = "FEINT_CANCEL",
					sample = "event",
					att    = attacker and attacker.Name or "?",
					src    = replKey or "Combat/Feint",
					note   = reason or "Attacker feinted; dropped guard",
				})
			end
		end
	end

	-- Register tracks from an Animator
	local function ingestAnimationTrack(model, track, now)
		if not track or not model then return end
		local anim = track.Animation
		local rawId = anim and anim.AnimationId
		local numId = AnimCatalog.extractId(rawId)
		if not numId then return end

		-- 1. Counter-stance check: record active enemy counter & NEVER false-parry it
		local counterSpec = AnimCatalog.getCounterStance(numId)
		if counterSpec then
			ParryEngine.activeCounters[model] = now + (counterSpec.duration or 0.9)
			return
		end

		-- 2. Explicit non-threat filter (idle, walk, emote, hurt, block, UI pose, etc.)
		if AnimCatalog.isNonThreat(numId) then
			return
		end

		local entityCat, allowed = ParryEngine.classifyEntity(model)
		if not allowed then return end

		local spec = AnimCatalog.getAttack(numId)
		if not spec then
			-- Conservative dynamic fallback ONLY for unknown Action-priority combat clips
			local prio = track.Priority
			local isAction = (prio == Enum.AnimationPriority.Action)
				or (prio == Enum.AnimationPriority.Action2)
				or (prio == Enum.AnimationPriority.Action3)
				or (prio == Enum.AnimationPriority.Action4)
			local clipLen = tonumber(track.Length) or 0
			if not isAction or clipLen < 0.26 or clipLen > 2.40 then
				return
			end
			local wName = tostring(model:GetAttribute("Weapon") or "Fist")
			local wReach = AnimCatalog.WEAPON_REACH[wName] or 8.0
			spec = {
				src    = ("Dynamic:%s(%s)"):format(wName, numId),
				cat    = "dynamic_action",
				hitAt  = math.clamp(clipLen * 0.42, 0.22, 0.54),
				len    = clipLen,
				reach  = wReach + 1.5,
				width  = 7.0,
				shape  = "lane",
				resp   = "parry",
			}
		end

		if spec.cat == "skill_aoe" or spec.cat == "domain" then
			if not S.parry.parryAoE then return end
		end
		if (spec.cat == "weapon_ranged" or spec.cat == "skill_ranged" or spec.cat == "skill_beam") and not S.parry.parryProjectiles then
			return
		end

		local speed = math.max(math.abs(tonumber(track.Speed) or 1), 0.15)
		local tPos  = tonumber(track.TimePosition) or 0
		local runtimeUnparry = hasRuntimeUnparryable(model, nil)

		-- Build hit list: primary hitAt + any multiHits
		local hitTimes = { spec.hitAt }
		if type(spec.multiHits) == "table" then
			for _, mh in ipairs(spec.multiHits) do
				hitTimes[#hitTimes + 1] = mh
			end
		end

		for hitIdx, hitAtPos in ipairs(hitTimes) do
			local key = tostring(track) .. "#" .. tostring(hitIdx)
			if not ParryEngine.activeThreats[key] then
				local remSec = (hitAtPos - tPos) / speed
				if remSec >= -0.03 then
					ParryEngine.activeThreats[key] = {
						id                 = newThreatId(),
						key                = key,
						channel            = "ANIM",
						attacker           = model,
						attName            = model.Name,
						entityCat          = entityCat,
						track              = track,
						animId             = numId,
						hitIndex           = hitIdx,
						hitAtTrack         = hitAtPos,
						hitTime            = now + remSec,
						bornAt             = now,
						src                = hitIdx > 1 and (spec.src .. "#H" .. hitIdx) or spec.src,
						cat                = spec.cat,
						reach              = spec.reach or 8.5,
						width              = spec.width or 7.0,
						shape              = spec.shape or "lane",
						resp               = runtimeUnparry and "dodge" or (spec.resp or "parry"),
						unparryable        = (spec.unparryable == true) or runtimeUnparry,
						blockBypass        = (spec.blockBypass == true) or runtimeUnparry,
						guardbreak         = spec.guardbreak == true,
						isGrab             = spec.isGrab == true,
						preferLateral      = spec.preferLateral == true,
						deferProjectile    = spec.deferProjectile == true,
						deferFarProjectile = spec.deferFarProjectile == true,
						jitterSec          = sampleJitterSec(),
					}
				end
			end
		end
	end

	-- ========================================================================
	-- ENTITY WATCHER (Workspace.World.Entities +Workspace Summons)
	-- ========================================================================
	local function attachEntity(model)
		if not model or not model:IsA("Model") or ParryEngine.watchedEntities[model] then return end
		if model == LocalPlayer.Character then return end

		local rec = { conns = {}, animator = nil }
		ParryEngine.watchedEntities[model] = rec

		local function bindAnimator(animator)
			if not animator or rec.animator == animator then return end
			rec.animator = animator
			local c = animator.AnimationPlayed:Connect(function(track)
				if not isAliveEpoch() or not S.parry.enabled then return end
				ingestAnimationTrack(model, track, os.clock())
			end)
			rec.conns[#rec.conns + 1] = c
			regConn(c)
		end

		local hum = model:FindFirstChildOfClass("Humanoid")
		local ac  = model:FindFirstChildOfClass("AnimationController")
		local animObj = (hum and hum:FindFirstChildOfClass("Animator")) or (ac and ac:FindFirstChildOfClass("Animator"))
		if animObj then
			bindAnimator(animObj)
		end

		local descConn = model.DescendantAdded:Connect(function(desc)
			if not isAliveEpoch() then return end
			if desc:IsA("Animator") then
				bindAnimator(desc)
			end
		end)
		rec.conns[#rec.conns + 1] = descConn
		regConn(descConn)
	end

	local function detachEntity(model)
		local rec = ParryEngine.watchedEntities[model]
		if not rec then return end
		for _, c in ipairs(rec.conns) do
			pcall(function() c:Disconnect() end)
		end
		ParryEngine.watchedEntities[model] = nil
		ParryEngine.activeCounters[model] = nil
	end

	local function setupWorldEntityWatchers()
		local function watchFolder(folder)
			if not folder then return end
			for _, ch in ipairs(folder:GetChildren()) do
				if ch:IsA("Model") then attachEntity(ch) end
			end
			regConn(folder.ChildAdded:Connect(function(ch)
				if isAliveEpoch() and ch:IsA("Model") then
					attachEntity(ch)
				end
			end))
			regConn(folder.ChildRemoved:Connect(function(ch)
				detachEntity(ch)
			end))
		end

		local world = Workspace:FindFirstChild("World")
		if world then
			watchFolder(world:FindFirstChild("Entities"))
			regConn(world.ChildAdded:Connect(function(ch)
				if isAliveEpoch() and ch.Name == "Entities" then
					watchFolder(ch)
				end
			end))
		end
		watchFolder(Workspace:FindFirstChild("TenShadows"))
		regConn(Workspace.ChildAdded:Connect(function(ch)
			if not isAliveEpoch() then return end
			if ch.Name == "World" then
				local ent = ch:WaitForChild("Entities", 5)
				if ent then watchFolder(ent) end
			elseif ch.Name == "TenShadows" then
				watchFolder(ch)
			elseif ch:IsA("Model") and (ch.Name:find("Rika", 1, true) or ch.Name:find("Mahoraga", 1, true)) then
				attachEntity(ch)
			end
		end))
	end

	-- ========================================================================
	-- VISUALPACKET & COMBATFEEDBACK LISTENERS (Channel B + Ground-Truth Outcomes)
	-- ========================================================================
	local function extractOriginAndDir(props, attacker, myPos)
		local attHrp = attacker and (attacker:FindFirstChild("HumanoidRootPart") or attacker.PrimaryPart)
		local origin = nil
		for _, k in ipairs({ "Origin", "From", "Start", "Muzzle", "At", "Position", "Center", "Spot" }) do
			local v = props[k]
			if typeof(v) == "Vector3" then
				origin = v
				break
			elseif typeof(v) == "CFrame" then
				origin = v.Position
				break
			elseif typeof(v) == "Instance" and v:IsA("BasePart") then
				origin = v.Position
				break
			end
		end
		if not origin and typeof(props.CFrame) == "CFrame" then
			origin = props.CFrame.Position
		end
		if not origin and attHrp then
			origin = attHrp.Position
		end

		local dir = nil
		local inferredSpeed = nil
		for _, k in ipairs({ "Direction", "Dir", "Look", "Normal" }) do
			local v = props[k]
			if typeof(v) == "Vector3" and v.Magnitude > 1e-3 then
				dir = v.Unit
				break
			end
		end
		if not dir and typeof(props.Velocity) == "Vector3" and props.Velocity.Magnitude > 1e-3 then
			inferredSpeed = props.Velocity.Magnitude
			dir = props.Velocity.Unit
		end
		if not dir then
			for _, k in ipairs({ "To", "Goal", "End", "HitPos", "Aim" }) do
				local v = props[k]
				if typeof(v) == "Vector3" and origin and (v - origin).Magnitude > 0.2 then
					dir = (v - origin).Unit
					break
				end
			end
		end
		if not dir then
			local targ = props.Victim or props.Target
			if typeof(targ) == "Vector3" and origin and (targ - origin).Magnitude > 0.2 then
				dir = (targ - origin).Unit
			elseif typeof(targ) == "Instance" then
				local part = targ:IsA("Model") and (targ:FindFirstChild("HumanoidRootPart") or targ.PrimaryPart)
					or (targ:IsA("BasePart") and targ) or nil
				if part and origin and (part.Position - origin).Magnitude > 0.2 then
					dir = (part.Position - origin).Unit
				end
			end
		end
		if not dir and typeof(props.CFrame) == "CFrame" then
			dir = props.CFrame.LookVector
		end
		if not dir and attHrp then
			dir = attHrp.CFrame.LookVector
		end
		if not dir and origin and myPos and (myPos - origin).Magnitude > 0.2 then
			dir = (myPos - origin).Unit
		end
		return origin, dir, inferredSpeed
	end

	local function recordServerOutcome(kind, attName, note)
		local now = os.clock()
		if kind == "PARRY" then
			Telemetry.stats.parry = Telemetry.stats.parry + 1
			GameAdapter.lastPerfectParryAt = now
			GameAdapter.serverParryReadyAt = 0
		elseif kind == "PERFECT_DODGE" then
			Telemetry.stats.perfectDodge = Telemetry.stats.perfectDodge + 1
		elseif kind == "BLOCK" then
			Telemetry.stats.block = Telemetry.stats.block + 1
			GameAdapter.serverParryReadyAt = 0
		elseif kind == "GUARDBREAK" then
			Telemetry.stats.guardbreak = Telemetry.stats.guardbreak + 1
			GameAdapter.ourBlockHeld = false
		elseif kind == "HIT" then
			Telemetry.stats.hit = Telemetry.stats.hit + 1
		end

		local last = ParryEngine.lastAction
		local deltaMs = nil
		local defSeq = nil
		local matchedSrc = nil
		if last and (now - last.clk) <= 0.85 then
			deltaMs = roundMs(now - last.clk)
			defSeq = last.seq
			matchedSrc = last.src
			Telemetry.stats.deltaCount = Telemetry.stats.deltaCount + 1
			Telemetry.stats.deltaSumMs = Telemetry.stats.deltaSumMs + deltaMs
			if not attName or attName == "?" then
				attName = last.attName
			end
		end

		ParryEngine.lastHudSummary = ("%s vs %s%s"):format(
			kind,
			tostring(attName or "Enemy"),
			deltaMs and (" (" .. deltaMs .. "ms)") or ""
		)

		pushLog({
			kind       = kind,
			ev         = kind,
			stage      = "outcome",
			sample     = "event",
			att        = attName or "?",
			attack     = matchedSrc or "-",
			defenseSeq = defSeq,
			deltaMs    = deltaMs,
			note       = note,
		})
	end

	function ParryEngine.handleVisualPacket(packet)
		if type(packet) ~= "table" then return end
		local visualMod = packet.Visual
		local props = type(packet.Props) == "table" and packet.Props or {}
		local key = ReplicatorCatalog.keyOf(visualMod)
		if not key then return end

		local myChar, myHrp = GameAdapter.getLocalCharacter()
		local spec = ReplicatorCatalog.SPECS[key]

		-- 1. Server combat outcomes (Parry, PerfectDodge, Hits/Block/Guardbreak)
		if spec and spec.kind == "outcome" then
			if not myChar then return end
			if key == "Combat/Parry" then
				if props.Character == myChar then
					local enemyName = (typeof(props.Enemy) == "Instance" and props.Enemy.Name) or "?"
					recordServerOutcome("PARRY", enemyName, "VisualPacket Combat/Parry")
				end
			elseif key == "Combat/PerfectDodge" then
				if props.Character == myChar then
					recordServerOutcome("PERFECT_DODGE", "?", "VisualPacket Combat/PerfectDodge")
				end
			elseif key == "Combat/Hits" then
				if props.Character == myChar then
					local attName = (typeof(props.Attacker) == "Instance" and props.Attacker.Name) or "?"
					local hType = tostring(props.Type or "Blunt")
					if hType == "BluntBlock" or hType == "SlashBlock" then
						recordServerOutcome("BLOCK", attName, hType)
					elseif hType == "Guardbreak" then
						recordServerOutcome("GUARDBREAK", attName, "Guardbroken")
					else
						recordServerOutcome("HIT", attName, hType)
					end
				end
			end
			return
		end

		if not S.parry.enabled or not myChar or not myHrp then return end

		local attacker = ReplicatorCatalog.attackerOf(props)
		if attacker == myChar then return end

		-- Check entity category filter if attacker model is known
		local entityCat = "unknown"
		if attacker then
			local cat, allowed = ParryEngine.classifyEntity(attacker)
			if not allowed then return end
			entityCat = cat
		end

		-- 2. Feint & Universal Cancel handling
		if (spec and spec.kind == "feint") or key == "Combat/Feint" then
			if attacker then
				ParryEngine.cancelAttackerThreats(attacker, nil, "Combat/Feint")
			end
			return
		end

		local idx = props.Index
		if ReplicatorCatalog.isUniversalCancel(props) or (spec and spec.endIdx and idx ~= nil and spec.endIdx[idx] == true) then
			if attacker then
				ParryEngine.cancelAttackerThreats(attacker, key, ("End/Cancel Index=%s"):format(tostring(idx)))
			end
			return
		end

		if not spec then return end
		local now = os.clock()
		local runtimeUnparry = hasRuntimeUnparryable(attacker, props)

		-- 3. Ranged Target Lock-On (Bow/Target, Glock/Target)
		if spec.kind == "lockon" then
			if not S.parry.parryProjectiles then return end
			local targetsMe = (props.Victim == myChar) or (props.Target == myChar)
			if not targetsMe and typeof(props.At) == "Vector3" then
				targetsMe = ((props.At - myHrp.Position).Magnitude <= 6.5)
			end
			if not targetsMe then return end

			local lockDelay = tonumber(props.Time or props.Duration) or spec.defaultTime or 0.25
			local tKey = ("LOCK:%s:%s"):format(tostring(attacker or key), key)
			ParryEngine.activeThreats[tKey] = {
				id          = newThreatId(),
				key         = tKey,
				replKey     = key,
				channel     = "LOCKON",
				attacker    = attacker,
				attName     = attacker and attacker.Name or spec.src,
				entityCat   = entityCat,
				hitTime     = now + math.clamp(lockDelay, 0.06, 2.0),
				bornAt      = now,
				src         = spec.src or key,
				reach       = spec.range or 120,
				width       = (spec.radius or 4.5) * 2,
				shape       = "lockon",
				resp        = runtimeUnparry and "dodge" or (spec.resp or "parry"),
				unparryable = (spec.unparryable == true) or runtimeUnparry,
				jitterSec   = sampleJitterSec(),
			}
			return
		end

		-- 4. 3D Moving Projectiles (Arrows, Dismantle, Red, HollowPurple, FireArrow, Kunai, etc.)
		if spec.kind == "projectile" then
			if not S.parry.parryProjectiles then return end
			local isWindup = (spec.windupIdx and idx ~= nil and spec.windupIdx[idx] ~= nil)
			local isSteer  = (spec.steerIdx and idx ~= nil and spec.steerIdx[idx] == true)
			local isLaunch = (spec.launchIdx and idx ~= nil and spec.launchIdx[idx] == true)
				or (idx == nil and spec.defaultLaunch == true)
				or (not spec.windupIdx and not isSteer and not spec.launchIdx)

			local origin, dir, velSpeed = extractOriginAndDir(props, attacker, myHrp.Position)
			if not origin then return end

			if isWindup and not isLaunch then
				-- Close-quarters windup awareness while charging arrow/orb point-blank
				local wDelay = tonumber(spec.windupIdx[idx]) or 0.40
				if (origin - myHrp.Position).Magnitude <= 16 then
					local tKey = ("PWIND:%s:%s"):format(tostring(attacker or origin), key)
					ParryEngine.activeThreats[tKey] = {
						id            = newThreatId(),
						key           = tKey,
						replKey       = key,
						channel       = "REPL_WINDUP",
						attacker      = attacker,
						attName       = attacker and attacker.Name or (spec.src or key),
						entityCat     = entityCat,
						origin        = origin,
						dir           = dir,
						hitTime       = now + wDelay,
						bornAt        = now,
						src           = (spec.src or key) .. ":Charge",
						reach         = 14,
						width         = (spec.radius or 4.5) * 2,
						shape         = "ray",
						resp          = (spec.unparryable or runtimeUnparry) and "dodge" or (spec.resp or "parry"),
						unparryable   = (spec.unparryable == true) or runtimeUnparry,
						guardbreak    = spec.guardbreak == true,
						preferLateral = spec.preferLateral == true,
						jitterSec     = sampleJitterSec(),
					}
				end
				return
			end

			if isSteer and attacker then
				-- Update existing homing projectile trajectory (e.g. HomingRed Steer!)
				for _, proj in pairs(ParryEngine.activeProjectiles) do
					if proj.attacker == attacker and proj.replKey == key and not proj.triggered then
						proj.origin = origin
						if dir then proj.dir = dir end
						proj.bornAt = now
						return
					end
				end
			end

			if (isLaunch or isSteer) and dir then
				-- Remove any pre-launch windup placeholder from same skill
				if attacker then
					ParryEngine.activeThreats[("PWIND:%s:%s"):format(tostring(attacker), key)] = nil
				end
				local pId = newThreatId()
				local speed = tonumber(props.Speed) or velSpeed or spec.speed or 145
				local maxRange = tonumber(props.Range or props.Distance) or spec.range or 140
				local radius = tonumber(props.Radius or props.Size) or spec.radius or 4.5
				ParryEngine.activeProjectiles[pId] = {
					id            = pId,
					replKey       = key,
					attacker      = attacker,
					attName       = attacker and attacker.Name or (spec.src or key),
					entityCat     = entityCat,
					src           = spec.src or key,
					origin        = origin,
					dir           = dir.Unit,
					speed         = speed,
					maxRange      = maxRange,
					radius        = radius,
					bornAt        = now,
					expireAt      = now + math.clamp((maxRange / math.max(speed, 20)) + 0.45, 0.35, 4.5),
					resp          = (spec.unparryable or runtimeUnparry) and "dodge" or (spec.resp or "parry"),
					unparryable   = (spec.unparryable == true) or runtimeUnparry,
					guardbreak    = spec.guardbreak == true,
					preferLateral = (spec.preferLateral == true) or (spec.unparryable == true),
					homing        = spec.homing == true,
					homingTarget  = (spec.homing and (props.Target or props.Victim)) or nil,
					jitterSec     = sampleJitterSec(),
				}
			end
			return
		end

		-- 5. Combat/Indicator (Glint / Red Critical Flash) -> refines or creates melee threat
		if spec.kind == "indicator" then
			if not attacker then return end
			local isCrit = (props.Spot == "Critical") or (props.Critical == true)
			local existing = findMatchingAnimThreat(attacker, 0.70, now)
			if existing then
				if isCrit then existing.guardbreak = true end
				if runtimeUnparry then
					existing.unparryable = true
					existing.resp = "dodge"
				end
				return
			end
			local delaySec = isCrit and (spec.critDelay or 0.36) or (spec.normalDelay or 0.27)
			local reach = isCrit and (spec.critReach or 12.0) or (spec.normalReach or 9.0)
			local tKey = ("IND:%s:%d"):format(tostring(attacker), math.floor(now * 20))
			ParryEngine.activeThreats[tKey] = {
				id          = newThreatId(),
				key         = tKey,
				replKey     = key,
				channel     = "INDICATOR",
				attacker    = attacker,
				attName     = attacker.Name,
				entityCat   = entityCat,
				hitTime     = now + delaySec,
				bornAt      = now,
				src         = isCrit and "Indicator:Critical" or "Indicator:Glint",
				reach       = reach,
				width       = 8.0,
				shape       = "lane",
				resp        = runtimeUnparry and "dodge" or "parry",
				unparryable = runtimeUnparry,
				guardbreak  = isCrit,
				jitterSec   = sampleJitterSec(),
			}
			return
		end

		-- 6. Beams, AoEs & Phased Melee Telegraphs (PiercingBlood, JacobsLadder, Heavy weapons, Boss AoEs)
		if spec.kind == "beam" or spec.kind == "aoe" or spec.kind == "melee_tele" then
			if spec.kind == "aoe" and not S.parry.parryAoE then return end
			if spec.kind == "beam" and not S.parry.parryProjectiles then return end

			local delaySec = nil
			if spec.strikeIdx and idx ~= nil and spec.strikeIdx[idx] ~= nil then
				delaySec = tonumber(spec.strikeIdx[idx])
			elseif spec.windupIdx and idx ~= nil and spec.windupIdx[idx] ~= nil then
				delaySec = tonumber(spec.windupIdx[idx])
			elseif idx == nil or (not spec.strikeIdx and not spec.windupIdx) then
				delaySec = tonumber(props.Delay or props.Windup or props.Time) or spec.defaultStrike
			end
			if not delaySec then return end

			-- Deduplicate / sharpen existing animation threat from same attacker
			local existing = attacker and findMatchingAnimThreat(attacker, 0.55, now) or nil
			local origin, dir = extractOriginAndDir(props, attacker, myHrp.Position)
			if existing and math.abs((existing.hitTime - now) - delaySec) <= 0.18 then
				existing.hitTime = now + delaySec
				existing.replKey = key
				if origin then existing.origin = origin end
				if dir then existing.dir = dir end
				if spec.unparryable or runtimeUnparry then
					existing.unparryable = true
					existing.resp = "dodge"
				end
				if spec.preferLateral then existing.preferLateral = true end
				if spec.guardbreak then existing.guardbreak = true end
				return
			end

			local shape = spec.shape or (spec.kind == "aoe" and "circle") or (spec.kind == "beam" and "ray") or "lane"
			local reach = tonumber(props.Range or props.Radius) or spec.range or spec.reach or spec.radius or 12.0
			local width = (tonumber(props.Radius) or spec.radius or 5.0) * (shape == "circle" and 1 or 2)
			local tKey = ("REPL:%s:%s"):format(tostring(attacker or origin or key), key)
			ParryEngine.activeThreats[tKey] = {
				id            = newThreatId(),
				key           = tKey,
				replKey       = key,
				channel       = "REPL_" .. string.upper(spec.kind),
				attacker      = attacker,
				attName       = attacker and attacker.Name or (spec.src or key),
				entityCat     = entityCat,
				origin        = origin,
				dir           = dir,
				hitTime       = now + delaySec,
				bornAt        = now,
				src           = idx and ((spec.src or key) .. ":" .. tostring(idx)) or (spec.src or key),
				reach         = reach,
				width         = width,
				shape         = shape,
				resp          = (spec.unparryable or runtimeUnparry) and "dodge" or (spec.resp or "parry"),
				unparryable   = (spec.unparryable == true) or runtimeUnparry,
				blockBypass   = (spec.blockBypass == true) or runtimeUnparry,
				guardbreak    = spec.guardbreak == true,
				isGrab        = spec.isGrab == true,
				preferLateral = (spec.preferLateral == true) or (spec.kind == "beam" and spec.unparryable == true),
				jitterSec     = sampleJitterSec(),
			}
		end
	end

	-- ========================================================================
	-- PER-FRAME EVALUATION & EXECUTION LOOP
	-- ========================================================================
	local function executeDefense(action, candidate, defState, fallbackNote, pingCompSec, windowSec, now)
		-- Per-threat Parry Chance roll (1..100%)
		local ref = candidate.ref
		if not ref.chanceChecked then
			ref.chanceChecked = true
			local pct = math.clamp(tonumber(S.parry.parryChance) or 100, 1, 100)
			ref.chancePassed = (pct >= 100) or (rng:NextInteger(1, 100) <= pct)
			if not ref.chancePassed then
				recordSkip("ParryChance roll skipped", {
					threatId = ref.id,
					att      = ref.attName,
					src      = ref.src,
					dist     = round1(candidate.dist),
					etaMs    = roundMs(candidate.eta),
				})
				return false
			end
		elseif not ref.chancePassed then
			return false
		end

		local fired, status = false, nil
		if action == "Parry" then
			local holdSec = math.clamp((tonumber(S.parry.holdMs) or 165) / 1000, AC_LIMITS.guard.minHoldSec, 0.42)
			fired, status = GameAdapter.pressBlock(holdSec, defState.swinging)
			if fired then
				ref.triggered = true
				ref.triggeredAt = now
				Telemetry.stats.defBlock = Telemetry.stats.defBlock + 1
				local seq = pushLog({
					kind          = "DEF_BLK",
					ev            = "DEF_BLK",
					stage         = "requested",
					sample        = "beforeAction",
					plannedAction = "Block",
					note          = fallbackNote or "Parry",
					threatId      = ref.id,
					att           = ref.attName,
					src           = ref.src,
					hb            = ref.channel or "ANIM",
					animId        = ref.animId or "-",
					hitIndex      = ref.hitIndex or 1,
					dist          = round1(candidate.dist),
					facingDeg     = math.floor((candidate.facingDeg or 0) + 0.5),
					etaMs         = roundMs(candidate.eta),
					windowMs      = roundMs(windowSec),
					pingCompMs    = roundMs(pingCompSec),
					leadMs        = tonumber(S.parry.leadMs) or 18,
					range         = round1(ref.reach or ref.maxRange or 0),
					width         = round1(ref.width or ((ref.radius or 0) * 2)),
					shape         = ref.shape or "projectile",
					unblockable   = ref.unparryable or nil,
					state         = {
						hpPct     = defState.hpPct,
						posture   = defState.posture,
						weapon    = defState.weapon,
						moveSpeed = defState.moveSpeed,
						swinging  = defState.swinging,
					},
				})
				ParryEngine.lastAction = {
					seq      = seq,
					kind     = "DEF_BLK",
					threatId = ref.id,
					attName  = ref.attName,
					src      = ref.src,
					clk      = now,
				}
				ParryEngine.lastHudSummary = ("PARRY -> %s (%dms)"):format(tostring(ref.src), roundMs(candidate.eta))
				if S.parry.notifyResponse then
					ClientCtx.notify("Auto Parry", ("Parrying %s (%s)"):format(tostring(ref.src), tostring(ref.attName)), 1.4)
				end
			end
		elseif action == "Dodge" then
			local dirKey = GameAdapter.solveRollDirection(candidate.origin, candidate.dir, ref.preferLateral)
			fired, status = GameAdapter.fireDodge(dirKey, defState.swinging)
			if fired then
				ref.triggered = true
				ref.triggeredAt = now
				Telemetry.stats.defDodge = Telemetry.stats.defDodge + 1
				local seq = pushLog({
					kind          = "DEF_DDG",
					ev            = "DEF_DDG",
					stage         = "requested",
					sample        = "beforeAction",
					plannedAction = "Dodge",
					rollDir       = tostring(status),
					fallback      = fallbackNote,
					note          = "Dodge (" .. tostring(status) .. ")",
					threatId      = ref.id,
					att           = ref.attName,
					src           = ref.src,
					hb            = ref.channel or "PROJECTILE",
					animId        = ref.animId or "-",
					hitIndex      = ref.hitIndex or 1,
					dist          = round1(candidate.dist),
					facingDeg     = math.floor((candidate.facingDeg or 0) + 0.5),
					etaMs         = roundMs(candidate.eta),
					windowMs      = roundMs(windowSec),
					pingCompMs    = roundMs(pingCompSec),
					leadMs        = tonumber(S.parry.leadMs) or 18,
					unblockable   = ref.unparryable or nil,
					state         = {
						hpPct     = defState.hpPct,
						posture   = defState.posture,
						weapon    = defState.weapon,
						moveSpeed = defState.moveSpeed,
						swinging  = defState.swinging,
					},
				})
				ParryEngine.lastAction = {
					seq      = seq,
					kind     = "DEF_DDG",
					threatId = ref.id,
					attName  = ref.attName,
					src      = ref.src,
					clk      = now,
				}
				ParryEngine.lastHudSummary = ("DODGE [%s] -> %s"):format(tostring(status), tostring(ref.src))
				if S.parry.notifyResponse then
					ClientCtx.notify("Auto Dodge", ("Rolled [%s] vs %s"):format(tostring(status), tostring(ref.src)), 1.4)
				end
			end
		end
		return fired
	end

	local lastTrackSweepAt = 0
	local function stepEngine()
		local now = os.clock()

		-- Release expired virtual block cleanly if no follow-up multi-hit is imminent
		if GameAdapter.ourBlockHeld and now >= GameAdapter.ourBlockReleaseAt then
			local keepForFollowup = false
			if S.parry.enabled and not ClientCtx.StaffPaused then
				for _, th in pairs(ParryEngine.activeThreats) do
					if not th.triggered and not th.canceled and ((th.hitTime or 999) - now) <= 0.12 and ((th.hitTime or 999) - now) >= -0.02 then
						keepForFollowup = true
						break
					end
				end
			end
			if not keepForFollowup then
				GameAdapter.releaseBlock("hold_complete")
			end
		end

		if not S.parry.enabled or ClientCtx.StaffPaused then
			if S.parry.showHitboxes then HitboxMath.clearVisualizer() end
			return
		end

		local myChar, myHrp = GameAdapter.getLocalCharacter()
		if not myChar or not myHrp then
			if S.parry.showHitboxes then HitboxMath.clearVisualizer() end
			return
		end

		local myPos = myHrp.Position
		local myVel = myHrp.AssemblyLinearVelocity
		local scanRadius = math.max((tonumber(S.parry.range) or 45) + 35, 95)

		-- Periodic track sweep (60Hz / every 30ms) to catch mid-animation entries & speed changes
		if (now - lastTrackSweepAt) >= 0.030 then
			lastTrackSweepAt = now
			for model, rec in pairs(ParryEngine.watchedEntities) do
				if not model.Parent then
					detachEntity(model)
				else
					local hrp = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
					if hrp and (hrp.Position - myPos).Magnitude <= scanRadius and not isAttackerIncapacitated(model) then
						local animator = rec.animator
						if animator then
							local okT, tracks = pcall(animator.GetPlayingAnimationTracks, animator)
							if okT and type(tracks) == "table" then
								for _, tr in ipairs(tracks) do
									ingestAnimationTrack(model, tr, now)
								end
							end
						end
					end
				end
			end
		end

		local effParryWin = GameAdapter.getEffectiveParryWindows()
		local pingMs = ClientCtx.getPingMs()
		local parryTrigSec, dodgeTrigSec, pingCompSec = ParryEngine.computeTriggerWindows(effParryWin, pingMs, S.parry)
		local extraPad = tonumber(S.parry.extraRange) or 2.5

		table.clear(ParryEngine.visualThreats)
		local bestCandidate = nil

		-- 1. Evaluate active melee / lockon / AoE / beam threats
		for k, th in pairs(ParryEngine.activeThreats) do
			local att = th.attacker
			if th.canceled or (att and isAttackerIncapacitated(att)) then
				ParryEngine.activeThreats[k] = nil
			else
				-- Sync live AnimationTrack TimePosition & Speed, and detect early stop (feint/stun interrupt!)
				if th.track then
					if not th.track.IsPlaying or (tonumber(th.track.WeightCurrent) or 1) <= 0.01 then
						ParryEngine.cancelAttackerThreats(att, nil, "Track stopped before hitAt")
						ParryEngine.activeThreats[k] = nil
						th = nil
					else
						local spd = math.max(math.abs(tonumber(th.track.Speed) or 1), 0.15)
						local rem = (th.hitAtTrack - (tonumber(th.track.TimePosition) or 0)) / spd
						th.hitTime = now + rem
					end
				end

				if th then
					-- Respect enemy counter stances (never swing/false-parry a passive counter pose)
					if S.parry.respectCounters and att and ParryEngine.isInCounterStance(att, now) and th.channel == "ANIM" then
						ParryEngine.activeThreats[k] = nil
					else
						local eta = (th.hitTime or now) - now
						if eta < -0.055 then
							if not th.triggered then
								local closeEnough = (th.lastDist or 999) <= ((th.reach or 9) + 12)
								recordSkip(th.lastInBox and "Expired inside hitbox" or "Outside predicted hitbox", closeEnough and {
									threatId = th.id,
									att      = th.attName,
									src      = th.src,
									hb       = th.channel,
									dist     = round1(th.lastDist or 999),
									etaMs    = roundMs(eta),
									range    = round1(th.reach or 0),
									shape    = th.shape,
								} or nil)
							end
							ParryEngine.activeThreats[k] = nil
						else
							local attHrp = att and (att:FindFirstChild("HumanoidRootPart") or att.PrimaryPart)
							local origin = th.origin or (attHrp and attHrp.Position)
							local dir    = th.dir or (attHrp and attHrp.CFrame.LookVector) or Vector3.new(0, 0, -1)
							local attVel = attHrp and attHrp.AssemblyLinearVelocity or Vector3.zero

							if origin then
								local curDist = (myPos - origin).Magnitude
								local inBox, facingDeg = false, 0

								if th.shape == "lockon" then
									inBox = curDist <= (th.reach or 140) + extraPad
								elseif th.deferProjectile and curDist > 10 then
									inBox = false
								elseif th.deferFarProjectile and curDist > (th.reach or 18) + 2 then
									inBox = false
								elseif curDist <= math.max(tonumber(S.parry.range) or 45, (th.reach or 9) + 18) then
									inBox, curDist, facingDeg = HitboxMath.evaluateMeleeOrBeam(
										origin, dir, attVel, myPos, myVel, math.max(eta, 0), th, extraPad
									)
								end

								th.lastDist = curDist
								th.lastInBox = inBox

								if S.parry.showHitboxes and curDist <= 95 then
									ParryEngine.visualThreats[#ParryEngine.visualThreats + 1] = {
										origin      = origin,
										dir         = dir,
										reach       = th.reach,
										width       = th.width,
										shape       = th.shape,
										unparryable = th.unparryable,
										triggered   = th.triggered,
									}
								end

								if inBox and not th.triggered then
									local effEta = eta + (th.jitterSec or 0)
									if not bestCandidate or effEta < bestCandidate.effEta then
										bestCandidate = {
											ref       = th,
											eta       = eta,
											effEta    = effEta,
											dist      = curDist,
											facingDeg = facingDeg,
											origin    = origin,
											dir       = dir,
										}
									end
								end
							end
						end
					end
				end
			end
		end

		-- 2. Evaluate active 3D moving projectiles
		for pId, proj in pairs(ParryEngine.activeProjectiles) do
			if now > proj.expireAt or (proj.triggered and (now - (proj.triggeredAt or 0)) > 0.35) then
				ParryEngine.activeProjectiles[pId] = nil
			else
				-- Homing curve steering fallback toward locked target
				if proj.homing and proj.homingTarget == myChar then
					local elapsed = math.max(0, now - proj.bornAt)
					local curP = proj.origin + proj.dir * (elapsed * proj.speed)
					local toMe = myPos - curP
					if toMe.Magnitude > 1.0 then
						proj.origin = curP
						proj.dir = (proj.dir * 0.72 + toMe.Unit * 0.28).Unit
						proj.bornAt = now
					end
				end

				local willHit, tEnter, closestSep = HitboxMath.solveProjectileThreat(proj, myPos, myVel, now, extraPad * 0.6)
				local curPos = proj.origin + proj.dir * (math.max(0, now - proj.bornAt) * proj.speed)

				if S.parry.showHitboxes and (curPos - myPos).Magnitude <= 140 then
					ParryEngine.visualThreats[#ParryEngine.visualThreats + 1] = {
						curPos      = curPos,
						dir         = proj.dir,
						reach       = math.max((proj.radius or 4.5) * 2.2, 7),
						width       = (proj.radius or 4.5) * 2,
						shape       = "lane",
						unparryable = proj.unparryable,
						triggered   = proj.triggered,
					}
				end

				if tEnter < 0 and not willHit then
					if not proj.triggered and closestSep <= 18 then
						recordSkip("Projectile passed outside radius", {
							threatId = proj.id,
							att      = proj.attName,
							src      = proj.src,
							hb       = "PROJECTILE",
							dist     = round1(closestSep),
						})
					end
					ParryEngine.activeProjectiles[pId] = nil
				elseif willHit and not proj.triggered then
					local effEta = tEnter + (proj.jitterSec or 0)
					if not bestCandidate or effEta < bestCandidate.effEta then
						bestCandidate = {
							ref       = proj,
							eta       = tEnter,
							effEta    = effEta,
							dist      = (curPos - myPos).Magnitude,
							facingDeg = 0,
							origin    = curPos,
							dir       = proj.dir,
						}
					end
				end
			end
		end

		if S.parry.showHitboxes then
			HitboxMath.renderThreats(ParryEngine.visualThreats)
		end

		-- 3. Trigger earliest imminent threat if inside its calibrated window
		if bestCandidate then
			local defState = GameAdapter.getDefenseState()
			local action, fallbackNote = ParryEngine.chooseAction(bestCandidate.ref, defState, S.parry)
			if action then
				local winSec = (action == "Dodge") and dodgeTrigSec or parryTrigSec
				if bestCandidate.effEta <= winSec and bestCandidate.eta >= -0.038 then
					executeDefense(action, bestCandidate, defState, fallbackNote, pingCompSec, winSec, now)
				end
			end
		end
	end

	-- ========================================================================
	-- BIND SIGNALS & HEARTBEAT
	-- ========================================================================
	setupWorldEntityWatchers()

	if GameAdapter.VisualPacket and GameAdapter.VisualPacket.OnClientEvent then
		regConn(GameAdapter.VisualPacket.OnClientEvent:Connect(function(packet)
			if not isAliveEpoch() then return end
			local ok, err = pcall(ParryEngine.handleVisualPacket, packet)
			if not ok then
				warn("[Fluffy Calamity][VisualPacket] " .. tostring(err))
			end
		end))
	end

	if GameAdapter.Remotes then
		local cf = GameAdapter.Remotes:FindFirstChild("CombatFeedback")
		if cf and cf:IsA("RemoteEvent") then
			regConn(cf.OnClientEvent:Connect(function(state)
				if not isAliveEpoch() then return end
				-- Note: CombatFeedback("hit"/"crit"/"down"/"blocked"/"parried") are OUR offensive crosshair markers;
				-- ONLY "parry", "block", and "guardbroken" are OUR defensive outcomes!
				if state == "parry" then
					GameAdapter.lastPerfectParryAt = os.clock()
					GameAdapter.serverParryReadyAt = 0
				elseif state == "block" then
					GameAdapter.serverParryReadyAt = 0
				elseif state == "guardbroken" then
					GameAdapter.ourBlockHeld = false
				end
			end))
		end
	end

	regConn(RunService.Heartbeat:Connect(function()
		if not isAliveEpoch() then return end
		local ok, err = pcall(stepEngine)
		if not ok then
			warn("[Fluffy Calamity][ParryEngine] " .. tostring(err))
		end
	end))
end

-- ============================================================================
-- FLUFFY (CALAMITY) — 07 COMBAT MINIGAMES & QTE SOLVER
-- Zero-hook native solvers for:
--   1. ClashChant (SwordClash, FistClash, BeamClash) — enforces >=135ms (>110ms server Least)
--   2. VeilChant  (Barrier chant sequence {Z, X, C})
--   3. MomentumQTE (Server-synced beat window via workspace:GetServerTimeNow())
-- ============================================================================
local Minigames = {
	activeChantToken   = nil,
	lastMomentumSolved = 0,
	stats = {
		clashSolved    = 0,
		veilSolved     = 0,
		momentumSolved = 0,
	},
}
ClientCtx.Minigames = Minigames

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
		KeyCode        = Enum.KeyCode.Unknown,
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
		if not ClientCtx.AllowAutoQTE or ClientCtx.StaffPaused then return end

		local enabled = isClash and (S.qte.autoClash == true) or (S.qte.autoVeilChant == true)
		if not enabled then return end

		Minigames.activeChantToken = token

		regTask(task.spawn(function()
			-- Yield one frame first so PlayerScripts/CursedVeil finishes building Key1Slot..KeyNSlot
			task.wait()
			for i = 1, #keys do
				local delaySec = Minigames.computeChantDelaySec(isClash, windowSec, S.qte)
				task.wait(delaySec)

				if not isAliveEpoch() or ClientCtx.StaffPaused or not ClientCtx.AllowAutoQTE then
					return
				end
				if Minigames.activeChantToken ~= token then
					return
				end
				local stillOn = isClash and (S.qte.autoClash == true) or (S.qte.autoVeilChant == true)
				if not stillOn then return end

				local okTap = triggerChantSlot(i, keys[i])
				if not okTap then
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
			if not isAliveEpoch() or not ClientCtx.AllowAutoQTE or ClientCtx.StaffPaused then return end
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

			regTask(task.spawn(function()
				while isAliveEpoch() do
					local curSrv = Workspace:GetServerTimeNow()
					local rem = targetSrv - curSrv
					if rem <= 0 then break end
					task.wait(math.min(rem, 0.015))
				end
				if not isAliveEpoch() or ClientCtx.StaffPaused or not ClientCtx.AllowAutoQTE or not S.qte.autoMomentum then
					return
				end
				if LocalPlayer.Character ~= char or char:GetAttribute("MomentumAt") ~= atTime then
					return
				end
				local fired, slot = GameAdapter.fireHotbarMove(moveName)
				if fired then
					Minigames.stats.momentumSolved = Minigames.stats.momentumSolved + 1
					ClientCtx.ParryEngine.lastHudSummary = ("Momentum Beat -> %s [Slot %s]"):format(moveName, tostring(slot))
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

-- ============================================================================
-- FLUFFY (CALAMITY) — 09 BRAND LOGO ASSET LOADER
-- ============================================================================
do
	local branding = {
		asset = "assets/fluffy-logo-ui.png",
		url   = "https://raw.githubusercontent.com/bevankeren/eldforge/refs/heads/main/assets/fluffy-logo-ui.png",
		cache = "ClientBrandLogo-a15c144f340e.png",
		bytes = 49117,
		state = "UNRESOLVED",
	}
	ClientCtx.Branding = branding

	local function validLogo(data)
		return type(data) == "string" and #data == branding.bytes
			and data:sub(1, 8) == "\137PNG\r\n\26\n"
	end

	function ClientCtx.resolveBrandLogo(allowNetwork)
		if branding.image then return branding.image end
		local register = getcustomasset or getsynasset
		if type(register) ~= "function" then
			branding.state = "UNSUPPORTED_CUSTOM_ASSETS"
			return nil
		end
		local function loadFile(path)
			if type(isfile) == "function" then
				local ok, exists = pcall(isfile, path)
				if not ok or not exists then return nil end
			elseif type(readfile) ~= "function" then
				return nil
			end
			if type(readfile) == "function" then
				local okR, data = pcall(readfile, path)
				if not okR or not validLogo(data) then return nil end
			end
			local pub = path
			if path ~= branding.cache and type(readfile) == "function" and type(writefile) == "function" then
				local copied = pcall(function() writefile(branding.cache, readfile(path)) end)
				if copied then pub = branding.cache end
			end
			local okReg, img = pcall(register, pub)
			if okReg and type(img) == "string" and img ~= "" then
				branding.image, branding.state = img, "REGISTERED"
				return img
			end
			return nil
		end

		for _, path in ipairs({ branding.cache, branding.asset, "calamity/" .. branding.asset, "shinobiorigins/" .. branding.asset, "linkstart/" .. branding.asset, "eldforge/" .. branding.asset }) do
			local img = loadFile(path)
			if img then return img end
		end
		if allowNetwork == false or type(writefile) ~= "function" then return nil end
		local okNet, data = pcall(function() return game:HttpGet(branding.url) end)
		if okNet and validLogo(data) then
			pcall(writefile, branding.cache, data)
			return loadFile(branding.cache)
		end
		return nil
	end

	function ClientCtx.styleBrandLogoImages(img)
		if not img or not ClientCtx.Library or not ClientCtx.Library.ScreenGui then return end
		pcall(function()
			for _, desc in ipairs(ClientCtx.Library.ScreenGui:GetDescendants()) do
				if desc:IsA("ImageLabel") and desc.Image == img then
					desc.ScaleType = Enum.ScaleType.Fit
				end
			end
		end)
	end
end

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
