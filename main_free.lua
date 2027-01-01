-- FLUFFY (CALAMITY)
if not game:IsLoaded() then
	pcall(function() game.Loaded:Wait() end)
end
do
	if type(setthreadidentity) == "function" then pcall(setthreadidentity, 8) end
	local e = type(getgenv) == "function" and getgenv() or _G
	local seenPrev = {}
	for _, envTbl in ipairs({ e, _G, shared }) do
		if type(envTbl) == "table" then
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
local function getOverlayParent()
	elevateThread()
	if type(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then return hui end
	end
	return CoreGui
end
local function get3dOverlayParent()
	elevateThread()
	return CoreGui
end
do
	local names = {
		CalamityThreatHud = true,
		CalamityThreatHud_ESP = true,
		CalamityEspOverlay = true,
		CalamityChamsFolder = true,
		CalamityAssistChams = true,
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
						if names[ch.Name] or ((ch:IsA("ScreenGui") or ch:IsA("Folder")) and (
							ch:GetAttribute("FluffyOwner") == "Calamity"
							or ch.Name == "BeverlyLib"
							or ch.Name == "Obsidian"
							or ch.Name == "ObsidianOverlay"
							or ch.Name == "ObsidianLoading"
							or ch.Name == "FluffyGunAimFOV"
						)) then
							ch:Destroy()
						end
					end)
				end
			end)
		end
	end
end
local SUPPORTED_PLACES = {
	[92364864530407]  = { name = "CALAMITY (Game)",   gameId = 10771959469, minVersion = 1295, version = 1360, role = "gameplay" },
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
local AC_LIMITS = {
	gameId = 10771959469,
	gameplayPlaceId = 92364864530407,
	verifiedPlaceVersion = 1353,
	networker = {
		maxFrameVirtualBytes = 8000,
		minCallVirtualBytes  = 800,
		safeActionsPerSec    = 28,
		minToggleGapSec      = 0.025,
	},
	guard = {
		baseParryWindowSec    = 0.25,
		perfectParryWindowSec = 0.10,
		inputModel            = "hold_block_early_parry",
		hitAuthority          = "server_hit",
		facingRule            = "front_cone",
		facingConeCos         = math.cos(math.rad(65)),
		defReadScale          = 1.40,
		heavenlyParryBonus    = 0.25,
		chainReadScale        = 2.00,
		riposteMissScale      = 1.50,
		parryMissCooldownSec  = 0.55,
		minHoldSec            = 0.14,
		shakenParryScale      = 0.60,
	},
	dodge = {
		perfectWindowSec = 0.14,
		perfectAgainSec  = 1.20,
		perfectReach     = 16.0,
		safeIFramesSec   = 0.40,
		combatCooldown   = 2.00,
	},
	qte = {
		clashServerMinSec  = 0.11,
		clashSafeMinMs     = 135,
		clashSafeMaxMs     = 215,
		clashKeyWindowSec  = 0.80,
		veilKeyWindowSec   = 0.90,
		veilSafeMinMs      = 135,
		veilSafeMaxMs      = 210,
		momentumEarlySec   = 0.05,
		momentumDefaultFor = 0.35,
		momentumSafeMinMs  = 55,
		momentumSafeMaxMs  = 110,
	},
	unusedGuardedRemotes = {
		GiveYen = true,
		SetLevel = true,
		AdminCommand = true,
		AdminPanel = true,
	},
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
		teleportMinDist      = 40.0,
		teleportMaxDist      = 350.0,
		teleportMaxDistMin   = 50.0,
		teleportMaxDistMax   = 1500.0,
		teleportGapSec       = 0.60,
		teleportChainGapSec  = 0.45,
		teleportChainLift    = 28.0,
		teleportPinMinSec    = 0.35,
		teleportPinMaxSec    = 4.00,
		teleportRetrySec     = 60.0,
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
	groupId = 819859458,
	minStaffRank = 100,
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
local Library, ThemeManager, SaveManager
do
	local LIB_PIN  = "https://raw.githubusercontent.com/bevankeren/BeverlyLIB/326e5a3/"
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
	assert(libSrc, "[Fluffy Calamity] Failed to load BeverlyLIB Library.lua")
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
if ENV.__FluffyCalamityEpoch ~= EPOCH then
	pcall(function() Library:Unload() end)
	return
end
local ClientCtx = {
	Version            = "6.2",
	Edition            = "Free",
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
		mode              = "Smart (Parry+Dodge)",
		parryChance       = 100,
		leadMs            = 18,
		aimPerfectParry   = true,
		humanizerJitterMs = 10,
		feintOwnSwing     = true,
		directionalRoll   = true,
		cancelOnFeint     = true,
		comboBreaker      = true,
		autoFace          = true,
		respectCounters   = true,
		pingComp          = true,
		pingWeight        = 1,
		holdMs            = 195,
		extraRange        = 2.2,
		range             = 52,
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
		showFov      = true,
		targetMode   = "All",
		aimPart      = "Torso",
		fov          = 220,
		maxRange     = 90,
		cameraAssist = false,
		smoothness   = 6,
		prediction   = 0.12,
		pingPredict  = true,
	},
	quest = {
		enabled      = false,
		mode         = "Active Quest & Mission",
		showTrail    = true,
		showBeacon   = true,
	},
	move = {
		flyEnabled    = false,
		flySpeed      = 72,
		noclipEnabled = false,
		speedEnabled  = false,
		walkSpeed     = 42,
		tweenSpeed      = 74,
		travelMode      = "Teleport",
		teleportMaxDist = 350,
		tweenTarget     = "[Quest] Current Objective",
	},
	farm = {
		enabled            = false,
		autoBoss           = false,
		autoRaid           = false,
		autoPhoneJobs      = false,
		autoClanQuests     = false,
		autoHeavenly       = false,
		lowHpSafe          = false,
		assist          = false,
		priority = {
			"Side Quests",
			"Phone Jobs",
			"Boss Farm",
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
			["Satoru Gojo"]      = false,
		},
		bossStyle        = "Hover Above",
		gunHoverHeight   = 24,
		fastRespawn      = true,
		bossHop          = false,
		bossHopVersion   = 0,
		bossSkipRewardCd = false,
		rerollFarm        = false,
		rerollReincarnate = false,
		autoFood         = false,
		jobWaitEnemies   = false,
		style            = "Hover Above",
		distance         = 5,
		skills           = {
			["Slot 1"] = false,
			["Slot 2"] = false,
			["Slot 3"] = false,
			["Slot 4"] = false,
			["Slot 5"] = false,
			["Slot 6"] = false,
		},
		raidArena    = "Disciplinary Pit (Endless)",
		raidGrade    = "Auto Match My Power",
		raidAutoSkip = false,
		autoStats  = false,
		focusStat  = "Strength",
		statBatch  = 3,
	},
	guard = {
		staffGuard   = false,
		staffAction  = "Pause",
		permaProtect = false,
		antiAfk      = false,
		autoStill    = true,
	},
	webhook = {
		enabled = false,
		url     = "",
	},
	esp = {
		enabled      = false,
		maxDistance  = 650,
		showPlayers  = true,
		showBosses   = true,
		showCurses   = true,
		showNpcs     = true,
		showLoot     = true,
		showShrines  = false,
		showBars     = true,
		showWeapon   = true,
		showAlerts   = true,
		showBoxes    = true,
		showChams    = false,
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
ClientCtx.S = S
if ENV.__FluffyCalamityEpoch == EPOCH then
	ENV.__FluffyCalamityCtx = ClientCtx
end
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
		local v = LocalPlayer:GetNetworkPing()
		if type(v) == "number" and v > 0 and v < 2 then
			wireRttMs = v * 2000
		end
	end)
	local effectiveMs = nil
	if wireRttMs and dataPingMs then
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
		if not S.ui.autoReexec and not S.farm.autoRaid and not S.farm.autoHeavenly and not S.farm.rerollFarm and not S.farm.kaitun and not (S.farm.autoBoss and S.farm.bossHop) then return end
		pcall(function() ClientCtx.SaveManager:Save("Teleport") end)
		if queued then return end
		queued = pcall(qot, "getgenv().__FluffyResume = true pcall(function() " .. ClientCtx.reloadCode .. " end)")
	end))
end
function ClientCtx.Unload(opts)
	if ClientCtx.Unloaded or ClientCtx.Unloading then return end
	ClientCtx.Unloading = true
	S.parry.enabled = false
	S.gunAim.enabled = false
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
	S.farm.assist = false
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
local GameAdapter = {
	ready = false,
	EntityReplicator = nil,
	EntityPacket = nil,
	HealthPacket = nil,
	VisualPacket = nil,
	VirtualKeys = nil,
	Guard = nil,
	PerfectDodge = nil,
	WeaponStats = nil,
	SkillTree = nil,
	Flow = nil,
	SafeZone = nil,
	Remotes = nil,
	ourBlockHeld = false,
	ourBlockDownAt = 0,
	ourBlockReleaseAt = 0,
	lastBlockFireAt = 0,
	lastDashFireAt = 0,
	lastFeintFireAt = 0,
	lastM1FireAt = 0,
	lastPerfectParryAt = 0,
	lastPerfectParryConsumed = true,
	lastHitOutcomeAt = 0,
	serverParryReadyAt = 0,
	serverDodgeReadyAt = 0,
	inputTimestamps = {},
	heldActions = {},
	frameSlotKey = 0,
	frameSlotCount = 0,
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
		GameAdapter.HealthPacket     = packets and tryRequire(packets:FindFirstChild("HealthPacket")) or nil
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
	regConn(UserInputService.InputBegan:Connect(function(inp, gpe)
		if gpe or not isAliveEpoch() then return end
		if inp.UserInputType == Enum.UserInputType.MouseButton1 then
			GameAdapter.lastM1FireAt = os.clock()
		end
	end))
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
		for actName, isHeld in pairs(GameAdapter.heldActions) do
			if isHeld then
				GameAdapter.heldActions[actName] = false
				pcall(function()
					if GameAdapter.VirtualKeys and type(GameAdapter.VirtualKeys.Press) == "function" then
						GameAdapter.VirtualKeys.Press(actName, false)
					elseif GameAdapter.EntityPacket and GameAdapter.EntityPacket.Input then
						GameAdapter.EntityPacket.Input:Fire(actName, false, {})
					end
				end)
			end
		end
	end)
	local function allowPacketNow()
		local now = os.clock()
		local frameBucket = math.floor(now * 60)
		if frameBucket ~= GameAdapter.frameSlotKey then
			GameAdapter.frameSlotKey = frameBucket
			GameAdapter.frameSlotCount = 0
		end
		local maxPerFrame = (AC_LIMITS.automation and AC_LIMITS.automation.maxPacketsPerFrame) or 2
		if GameAdapter.frameSlotCount >= maxPerFrame then
			return false
		end
		local ts = GameAdapter.inputTimestamps
		for i = #ts, 1, -1 do
			if now - ts[i] > 1.0 then
				table.remove(ts, i)
			end
		end
		if #ts >= AC_LIMITS.networker.safeActionsPerSec then
			return false
		end
		GameAdapter.frameSlotCount = GameAdapter.frameSlotCount + 1
		ts[#ts + 1] = now
		return true
	end
	GameAdapter.allowPacketNow = allowPacketNow
	function GameAdapter.getLocalRig()
		local er = GameAdapter.EntityReplicator
		return er and er.Entity or nil
	end
	function GameAdapter.getLocalBehavior()
		local rig = GameAdapter.getLocalRig()
		return rig and rig.Behavior or nil
	end
	function GameAdapter.getModelRoot(model)
		if typeof(model) ~= "Instance" then return nil end
		if model:IsA("BasePart") then return model end
		if not model:IsA("Model") then return nil end
		local hrp = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
		if hrp and hrp:IsA("BasePart") then return hrp end
		for _, partName in ipairs({ "Root", "RootPart", "Chest", "Torso", "UpperTorso", "Body", "Head" }) do
			local p = model:FindFirstChild(partName)
			if p and p:IsA("BasePart") then
				return p
			end
		end
		return model:FindFirstChildWhichIsA("BasePart")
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
		local ss = LocalPlayer:GetAttribute("StoryScene")
		if LocalPlayer:GetAttribute("InCutscene") == true or (ss ~= nil and ss ~= false and ss ~= "") then
			return true
		end
		return false
	end
	local INCAP_BEHAVIORS = {
		"Dead", "Knocked", "Ragdolled", "Ragdoll",
		"Gripped", "AssassinationGrabbed", "HookShotGrabbed", "RepressGrabbed",
		"LapseBlueHeld", "VoidStruck", "RikaBitten", "HeatedBurstHeld", "Spiked", "RitualHeld",
		"PlayingDead",
		"Guardbreak",
	}
	local function stunSecondsLeft(beh)
		local left = 0
		for name, b in pairs(beh:GetAllBehaviors()) do
			local tags = type(b.Tags) == "table" and b.Tags or {}
			if name == "Stun" or name == "TrueStun" or table.find(tags, "Stun") or table.find(tags, "TrueStun") then
				left = math.max(left, tonumber(b.LifeTime) or math.huge)
			end
		end
		return left
	end
	local cachedOwnedNodes = nil
	local cachedOwnedAt = 0
	local function getOwnedSkillNodes()
		local now = os.clock()
		if cachedOwnedNodes and (now - cachedOwnedAt) < 0.75 then
			return cachedOwnedNodes
		end
		cachedOwnedAt = now
		local st = GameAdapter.SkillTree
		if st and type(st.OwnedOf) == "function" then
			local ok, owned = pcall(st.OwnedOf, LocalPlayer)
			if ok and type(owned) == "table" then
				cachedOwnedNodes = owned
				return owned
			end
		end
		return cachedOwnedNodes or {}
	end
	GameAdapter.getOwnedSkillNodes = getOwnedSkillNodes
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
		if ch:GetAttribute("Died")
			or ch:GetAttribute("Limp") == true
			or ch:GetAttribute("HeldAt") ~= nil
			or ch:GetAttribute("Kneeling")
			or LocalPlayer:GetAttribute("Kneeling") ~= nil
			or ch:GetAttribute("KnockedDown") == true
			or ch:GetAttribute("St_Frozen") == true
			or hum:GetAttribute("Held") ~= nil
		then
			return { ok = false, reason = "char_incapacitated" }
		end
		if ch:GetAttribute("SpawnProtected") == true then
			return { ok = false, reason = "spawn_protected" }
		end
		local owned = getOwnedSkillNodes()
		local hasGhostDash = owned["def_ghost"] == true
		local hasAirSlip   = owned["def_slip.air"] == true
		local exhausted    = (ch:GetAttribute("Exhausted") == true) or (ch:GetAttribute("St_TraitWinded") == true)
		local beh = GameAdapter.getLocalBehavior()
		local stunned = false
		local guardbroken = false
		local swinging = false
		local blocking = GameAdapter.ourBlockHeld
		local blockCd = false
		local parryCd = false
		local feintCd = false
		local dashCd = false
		local dashing = false
		local inAction = false
		local stunLeft = 0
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
			if beh:HasTag("Ragdoll") then
				stunned = true
			end
			stunLeft = stunSecondsLeft(beh)
			if stunLeft > ClientCtx.getWireRttMs() / 1000 - 0.005 then
				stunned = true
			end
			if beh:GetBehavior("Dashing") == nil then
				GameAdapter.dashSeenAt = nil
			else
				GameAdapter.dashSeenAt = GameAdapter.dashSeenAt or now
				dashing = (now - GameAdapter.dashSeenAt) < 0.8
			end
			if beh:GetBehavior("PerfectDodge") ~= nil then
				dashing = true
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
			feintCd = beh:HasCooldown("Feint")
			local cdDashMain = beh:HasCooldown("Dash")
			local cdDash1    = beh:HasCooldown("Dash1")
			local cdDash2    = beh:HasCooldown("Dash2")
			local cdDashBack = beh:HasCooldown("DashBack")
			if hasGhostDash then
				dashCd = (cdDash1 and cdDash2) or (cdDashMain and not cdDash1 and not cdDash2)
			else
				dashCd = cdDashMain or cdDash1 or cdDashBack
			end
			if (not dashCd) and hum.FloorMaterial == Enum.Material.Air and (not hasAirSlip) and beh:HasCooldown("AirDash") then
				dashCd = true
			end
		end
		local stateAttr = tostring(ch:GetAttribute("state") or "")
		if (stateAttr == "Stun" and stunLeft == 0) or stateAttr == "Guardbreak" or stateAttr == "Ragdoll" then
			stunned = true
		elseif stateAttr == "Block" then
			blocking = true
		end
		if (not swinging)
			and (GameAdapter.lastM1FireAt or 0) > (GameAdapter.lastFeintFireAt or 0)
			and (now - (GameAdapter.lastM1FireAt or 0)) < 0.22
		then
			swinging = true
		end
		local canBlock = (not stunned) and (not guardbroken) and (not dashing) and (not blockCd)
		local canParry = canBlock and (not parryCd) and (now >= GameAdapter.serverParryReadyAt)
		local canDodge = (not stunned) and (not guardbroken) and (not dashing) and (not exhausted) and (not dashCd)
			and (now >= GameAdapter.serverDodgeReadyAt)
		return {
			ok          = (not stunned) and (not guardbroken),
			canParry    = canParry,
			canBlock    = canBlock,
			canDodge    = canDodge,
			blocking    = blocking,
			ourBlockHeld = GameAdapter.ourBlockHeld,
			ourBlockAge = GameAdapter.ourBlockHeld and (now - GameAdapter.ourBlockDownAt) or 999,
			swinging    = swinging,
			feintCd     = feintCd,
			dashing     = dashing,
			exhausted   = exhausted,
			inAction    = inAction,
			doing       = beh and GameAdapter.behaviorNames(beh) or nil,
			guardRefused = GameAdapter.guardRefused(beh),
			stunned     = stunned,
			stunLeft    = stunLeft,
			guardbroken = guardbroken,
			posture     = tonumber(ch:GetAttribute("Posture")) or 0,
			weapon      = tostring(ch:GetAttribute("Weapon") or "Fist"),
			hpPct       = math.floor((hum.Health / math.max(hum.MaxHealth, 1)) * 100 + 0.5),
			moveSpeed   = math.floor(Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z).Magnitude * 10 + 0.5) / 10,
		}
	end
	function GameAdapter.castingState(beh)
		local ok, found = pcall(function()
			for name in pairs(beh and beh:GetAllBehaviors() or {}) do
				name = tostring(name)
				if name == "ChargingCE" or name:sub(-5) == "State" and name ~= "SprintState" and name ~= "ReversedCursedState"
					and (name ~= "CriticalState" or beh:GetBehavior("Critical") ~= nil)
				then
					return name
				end
			end
		end)
		return ok and found or nil
	end
	function GameAdapter.guardRefused(beh)
		local casting = GameAdapter.castingState(beh)
		if casting and casting ~= "ChargingCE" then return casting end
		return beh and beh:GetBehavior("PunchCharge") ~= nil and "PunchCharge" or nil
	end
	function GameAdapter.letGo(actionName)
		GameAdapter.heldActions[actionName] = nil
		local vk = GameAdapter.VirtualKeys
		if vk and type(vk.IsDown) == "function" and vk.IsDown(actionName) then
			pcall(vk.Press, actionName, false)
			return true
		end
		local ep = GameAdapter.EntityPacket
		if not (ep and ep.Input) or not allowPacketNow() then return false end
		pcall(function() ep.Input:Fire(actionName, false, {}) end)
		return true
	end
	function GameAdapter.behaviorNames(beh)
		local ok, names = pcall(function()
			local list = {}
			for name in pairs(beh:GetAllBehaviors()) do list[#list + 1] = tostring(name) end
			table.sort(list)
			return table.concat(list, " ")
		end)
		return ok and names or nil
	end
	function GameAdapter.getEffectiveParryWindows()
		local now = os.clock()
		local baseWin = AC_LIMITS.guard.baseParryWindowSec
		local perfWin = AC_LIMITS.guard.perfectParryWindowSec
		local owned = getOwnedSkillNodes()
		local hasPerfectParry = (owned["def_perfect"] == true)
		if owned["def_read"] == true then
			baseWin = baseWin * AC_LIMITS.guard.defReadScale
		else
			local treeParry = tonumber(LocalPlayer:GetAttribute("TreeParry"))
			if treeParry and treeParry > 0 then
				baseWin = baseWin * (1 + treeParry)
			end
		end
		if LocalPlayer:GetAttribute("Energy") == "none" then
			baseWin = baseWin * (1 + (AC_LIMITS.guard.heavenlyParryBonus or 0.25))
		end
		if owned["def_perfect.chain"] == true
			and (not GameAdapter.lastPerfectParryConsumed)
			and (now - GameAdapter.lastPerfectParryAt) <= 10.0
		then
			baseWin = baseWin * AC_LIMITS.guard.chainReadScale
		end
		if LocalPlayer:GetAttribute("FlowClarity") == true then
			baseWin = baseWin * 2.0
		end
		if LocalPlayer:GetAttribute("St_Shaken") == true then
			baseWin = baseWin * (AC_LIMITS.guard.shakenParryScale or 0.6)
		end
		return baseWin, perfWin, hasPerfectParry
	end
	function GameAdapter.markPerfectParry(now)
		local t = now or os.clock()
		GameAdapter.lastPerfectParryAt = t
		GameAdapter.lastPerfectParryConsumed = false
		GameAdapter.serverParryReadyAt = 0
		local owned = getOwnedSkillNodes()
		if owned["def_read.flow"] == true or owned["ks_counter"] == true then
			GameAdapter.serverDodgeReadyAt = 0
		end
	end
	function GameAdapter.onParryOutcome(_now)
		GameAdapter.serverParryReadyAt = 0
		if GameAdapter.ourBlockHeld and GameAdapter.ourBlockSoftReleaseAt then
			GameAdapter.ourBlockReleaseAt = math.min(GameAdapter.ourBlockReleaseAt, GameAdapter.ourBlockSoftReleaseAt)
		end
		GameAdapter.lastPerfectParryConsumed = true
		local owned = getOwnedSkillNodes()
		if owned["def_read.flow"] == true or owned["ks_counter"] == true then
			GameAdapter.serverDodgeReadyAt = 0
		end
	end
	function GameAdapter.onPerfectDodgeOutcome(_now)
		local owned = getOwnedSkillNodes()
		if owned["def_slip.rebound"] == true or owned["def_ghost"] == true then
			GameAdapter.serverDodgeReadyAt = 0
		end
	end
	function GameAdapter.onHitOutcome(now)
		GameAdapter.ourBlockHeld = false
		GameAdapter.ourBlockReleaseAt = 0
		GameAdapter.lastHitOutcomeAt = now or os.clock()
	end
	function GameAdapter.tapFeint()
		local now = os.clock()
		if now - GameAdapter.lastFeintFireAt < 0.24 then return false end
		if not allowPacketNow() then return false end
		GameAdapter.lastFeintFireAt = now
		GameAdapter.lastM1FireAt = 0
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
	function GameAdapter.connectVisualPacket(fn)
		local signal = GameAdapter.VisualPacket and GameAdapter.VisualPacket.OnClientEvent
		if not signal then return nil end
		local function find(target)
			local node = signal
			for _ = 1, 256 do
				if node.Next == target then return node end
				node = node.Next
				if node == signal then return nil end
			end
		end
		signal.Previous = find(signal) or signal.Previous
		local mine = signal:Connect(fn)
		return {
			Disconnect = function()
				local before = mine and find(mine)
				if before then
					before.Next = mine.Next
					mine.Next.Previous = before
				end
				mine = nil
			end,
		}
	end
	function GameAdapter.raiseAgain(tries, inSwing, blocked, sinceSent, ping, left)
		if tries == 0 then return "raise" end
		if tries >= 2 or not blocked or left < 0 then return "stop" end
		if inSwing or sinceSent < math.max(0.105, ping + 0.03) then return "wait" end
		return "raise"
	end
	function GameAdapter.pressBlock(holdSec, needFeintFirst, opts)
		GameAdapter.init()
		local now = os.clock()
		local effWin = (type(opts) == "table" and tonumber(opts.effParryWin)) or AC_LIMITS.guard.baseParryWindowSec
		local maxHoldCap = (type(opts) == "table" and opts.maxHold) or math.clamp(effWin + 0.08, 0.34, 0.52)
		local targetHold = math.clamp(tonumber(holdSec) or 0.20, 0.14, maxHoldCap)
		local isBlockBypass = (type(opts) == "table" and opts.blockBypass == true)
		local isGuardOnly   = (type(opts) == "table" and opts.guardOnly == true)
		local wasSwinging   = (type(opts) == "table" and opts.wasSwinging == true)
		local nextHitEta    = (type(opts) == "table" and tonumber(opts.hitEta)) or 0.08
		if GameAdapter.ourBlockHeld then
			local heldAge = now - GameAdapter.ourBlockDownAt
			if (not isBlockBypass) and (isGuardOnly or (heldAge + math.max(nextHitEta, 0)) < (effWin - 0.045)) then
				GameAdapter.ourBlockReleaseAt = math.max(GameAdapter.ourBlockReleaseAt, now + targetHold)
				return true, isGuardOnly and "guard_extended" or "extended_fresh"
			end
			GameAdapter.releaseBlock("refresh_parry")
			if nextHitEta > 0.025 then
				return false, "refresh_drop"
			end
		end
		if now - GameAdapter.lastBlockFireAt < AC_LIMITS.networker.minToggleGapSec then
			return false, "rate_gap"
		end
		if needFeintFirst and S.parry.feintOwnSwing then
			GameAdapter.tapFeint()
		end
		if not allowPacketNow() then
			return false, "flood_guard"
		end
		GameAdapter.lastBlockFireAt = now
		GameAdapter.ourBlockHeld = true
		GameAdapter.ourBlockDownAt = now
		GameAdapter.ourBlockSoftReleaseAt = now + targetHold
		GameAdapter.ourBlockReleaseAt = now + targetHold + (type(opts) == "table" and tonumber(opts.extraHold) or 0)
		local vk = GameAdapter.VirtualKeys
		if vk and type(vk.Press) == "function" then
			if type(vk.IsDown) == "function" and vk.IsDown("Block") then
				pcall(vk.Press, "Block", false)
			end
			pcall(vk.Press, "Block", true)
		elseif GameAdapter.EntityPacket and GameAdapter.EntityPacket.Input then
			pcall(function() GameAdapter.EntityPacket.Input:Fire("Block", true, {}) end)
		else
			GameAdapter.ourBlockHeld = false
			return false, "no_adapter"
		end
		local myBlockAt = GameAdapter.ourBlockDownAt
		local casting = GameAdapter.castingState(GameAdapter.getLocalBehavior())
		if casting then
			if casting == "ChargingCE" then GameAdapter.letGo("Charge") end
			GameAdapter.ourBlockReleaseAt = math.max(GameAdapter.ourBlockReleaseAt, now + nextHitEta + 0.15)
			task.spawn(function()
				while isAliveEpoch() and GameAdapter.ourBlockHeld and GameAdapter.ourBlockDownAt == myBlockAt do
					task.wait()
					local beh = GameAdapter.getLocalBehavior()
					if not beh or beh:GetBehavior("Parry") ~= nil or beh:GetBehavior("Blocking") ~= nil then return end
					if not GameAdapter.castingState(beh) then
						if os.clock() - myBlockAt < 0.105 then continue end
						if not allowPacketNow() then return end
						GameAdapter.ourBlockDownAt = os.clock()
						GameAdapter.ourBlockReleaseAt = math.max(GameAdapter.ourBlockReleaseAt, os.clock() + 0.18)
						if vk and type(vk.Press) == "function" then
							pcall(vk.Press, "Block", false)
							pcall(vk.Press, "Block", true)
						elseif GameAdapter.EntityPacket and GameAdapter.EntityPacket.Input then
							pcall(function()
								GameAdapter.EntityPacket.Input:Fire("Block", false, {})
								GameAdapter.EntityPacket.Input:Fire("Block", true, {})
							end)
						end
						return
					end
				end
			end)
		elseif (needFeintFirst or wasSwinging) and S.parry.feintOwnSwing then
			local hitAt = now + nextHitEta
			task.spawn(function()
				local sent, tries, blocked = myBlockAt, 0, false
				task.wait(0.105)
				while isAliveEpoch() and GameAdapter.ourBlockHeld and GameAdapter.ourBlockDownAt == sent do
					local behNow = GameAdapter.getLocalBehavior()
					if not behNow or behNow:GetBehavior("Parry") ~= nil or behNow:GetBehavior("Blocking") ~= nil or behNow:GetBehavior("Block") ~= nil
						or behNow:HasTag("Stun") or behNow:HasTag("TrueStun") or behNow:HasTag("Ragdoll") or behNow:GetBehavior("Guardbreak") ~= nil
					then
						return
					end
					local clk = os.clock()
					local inSwing = behNow:GetBehavior("Swing") ~= nil or behNow:HasTag("Swing")
					local again = GameAdapter.raiseAgain(tries, inSwing, blocked, clk - sent, ClientCtx.getPingMs() / 1000, hitAt - clk)
					if again == "stop" then return end
					if again == "raise" then
						if not allowPacketNow() then return end
						tries, blocked, sent = tries + 1, inSwing, clk
						GameAdapter.ourBlockDownAt = clk
						GameAdapter.ourBlockReleaseAt = math.max(GameAdapter.ourBlockReleaseAt, clk + 0.18)
						if vk and type(vk.Press) == "function" then
							pcall(vk.Press, "Block", false)
							pcall(vk.Press, "Block", true)
						elseif GameAdapter.EntityPacket and GameAdapter.EntityPacket.Input then
							pcall(function()
								GameAdapter.EntityPacket.Input:Fire("Block", false, {})
								GameAdapter.EntityPacket.Input:Fire("Block", true, {})
							end)
						end
					end
					task.wait()
				end
			end)
		end
		return true, isGuardOnly and "guard_raised" or "raised"
	end
	function GameAdapter.releaseBlock(reason)
		if not GameAdapter.ourBlockHeld then return false end
		local now = os.clock()
		GameAdapter.ourBlockHeld = false
		GameAdapter.ourBlockReleaseAt = 0
		if reason == "feint_cancel" or reason == "expired" then
			GameAdapter.serverParryReadyAt = math.max(GameAdapter.serverParryReadyAt, now + 0.04)
		end
		local vk = GameAdapter.VirtualKeys
		if vk and type(vk.Press) == "function" then
			pcall(vk.Press, "Block", false)
		elseif GameAdapter.EntityPacket and GameAdapter.EntityPacket.Input then
			pcall(function() GameAdapter.EntityPacket.Input:Fire("Block", false, {}) end)
		end
		GameAdapter.releaseSentAt = now
		return true
	end
	function GameAdapter.confirmRelease(now)
		if not GameAdapter.releaseSentAt or GameAdapter.ourBlockHeld then return end
		local beh = GameAdapter.getLocalBehavior()
		local since = now - GameAdapter.releaseSentAt
		if not beh or beh:GetBehavior("Blocking") == nil then
			if since > 30 then GameAdapter.releaseSentAt = nil end
		elseif since > ClientCtx.getWireRttMs() / 1000 + 0.05
			and not UserInputService:IsKeyDown(Enum.KeyCode.F) and allowPacketNow()
		then
			GameAdapter.releaseSentAt = now
			local vk = GameAdapter.VirtualKeys
			if vk and type(vk.Press) == "function" and type(vk.IsDown) == "function" and vk.IsDown("Block") then
				pcall(vk.Press, "Block", false)
			elseif GameAdapter.EntityPacket and GameAdapter.EntityPacket.Input then
				pcall(function() GameAdapter.EntityPacket.Input:Fire("Block", false, {}) end)
			end
		end
	end
	function GameAdapter.unstick()
		local beh, ep = GameAdapter.getLocalBehavior(), GameAdapter.EntityPacket
		if not beh or not ep or not ep.Input or GameAdapter.ourBlockHeld then return end
		if beh:GetBehavior("Blocking") ~= nil and not UserInputService:IsKeyDown(Enum.KeyCode.F) and allowPacketNow() then
			pcall(function() ep.Input:Fire("Block", false, {}) end)
		end
		if beh:GetBehavior("Dashing") ~= nil and allowPacketNow() then
			pcall(function() ep.Input:Fire("Dash", true, "W") end)
			task.delay(0.06, function()
				if isAliveEpoch() then pcall(function() ep.Input:Fire("Dash", false, "W") end) end
			end)
		end
	end
	function GameAdapter.solveRollDirection(threatOrigin, threatDir, preferLateral)
		local ch, hrp = GameAdapter.getLocalCharacter()
		if not ch or not hrp then return "S" end
		if not S.parry.directionalRoll then
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then return "S" end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) then return "A" end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) then return "D" end
			if UserInputService:IsKeyDown(Enum.KeyCode.W) then return "W" end
			local humM = ch:FindFirstChildOfClass("Humanoid")
			if humM and humM.MoveDirection.Magnitude > 0.25 then
				local md = Vector3.new(humM.MoveDirection.X, 0, humM.MoveDirection.Z).Unit
				local cfM = hrp.CFrame
				local fwdDot = md:Dot(Vector3.new(cfM.LookVector.X, 0, cfM.LookVector.Z).Unit)
				local rightDot = md:Dot(Vector3.new(cfM.RightVector.X, 0, cfM.RightVector.Z).Unit)
				if math.abs(fwdDot) >= math.abs(rightDot) then
					return fwdDot >= 0 and "W" or "S"
				else
					return rightDot >= 0 and "D" or "A"
				end
			end
			return nil
		end
		local cf = hrp.CFrame
		local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
		if look.Magnitude < 0.01 then look = Vector3.new(0, 0, -1) else look = look.Unit end
		if right.Magnitude < 0.01 then right = Vector3.new(1, 0, 0) else right = right.Unit end
		local lineVec = nil
		if typeof(threatDir) == "Vector3" then
			local flatDir = Vector3.new(threatDir.X, 0, threatDir.Z)
			if flatDir.Magnitude > 0.05 then lineVec = flatDir.Unit end
		end
		local awayVec = nil
		if typeof(threatOrigin) == "Vector3" then
			local d = hrp.Position - threatOrigin
			local flat = Vector3.new(d.X, 0, d.Z)
			if flat.Magnitude > 0.05 then awayVec = flat.Unit end
		end
		if not lineVec then lineVec = awayVec end
		if not awayVec then awayVec = lineVec end
		local dirMap = {
			{ key = "D", vec = right },
			{ key = "A", vec = -right },
			{ key = "S", vec = -look },
			{ key = "W", vec = look },
		}
		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		rayParams.RespectCanCollide = true
		pcall(function() rayParams.CollisionGroup = hrp.CollisionGroup end)
		local world = Workspace:FindFirstChild("World")
		local excl = { ch }
		if world then
			if world:FindFirstChild("Entities") then excl[#excl + 1] = world.Entities end
			if world:FindFirstChild("Debris") then excl[#excl + 1] = world.Debris end
		end
		rayParams.FilterDescendantsInstances = excl
		local hum = ch:FindFirstChildOfClass("Humanoid")
		local moveUnit = (hum and hum.MoveDirection.Magnitude > 0.2) and hum.MoveDirection.Unit or nil
		local bestKey = "D"
		local bestScore = -1e9
		for _, cand in ipairs(dirMap) do
			local hit = Workspace:Raycast(hrp.Position, cand.vec * 11, rayParams)
			local clearance = hit and (hit.Position - hrp.Position).Magnitude or 11
			local score = clearance * 2.0
			if clearance < 6.0 then
				score = score - (6.0 - clearance) * 8.0
			end
			if lineVec then
				local absDotLine = math.abs(cand.vec:Dot(lineVec))
				local dotAway = awayVec and cand.vec:Dot(awayVec) or 0
				if preferLateral then
					score = score + (1.0 - absDotLine) * 14.0 + dotAway * 3.0
				else
					score = score + dotAway * 8.0 + (1.0 - absDotLine) * 6.0
				end
			end
			if moveUnit then
				score = score + cand.vec:Dot(moveUnit) * 2.5
			end
			if score > bestScore then
				bestScore = score
				bestKey = cand.key
			end
		end
		return bestKey
	end
	function GameAdapter.fireDodge(dirKey, needFeintFirst, opts)
		GameAdapter.init()
		local now = os.clock()
		if now - GameAdapter.lastDashFireAt < 0.18 then
			return false, "dash_rate_gap"
		end
		if GameAdapter.ourBlockHeld then
			GameAdapter.releaseBlock("switch_to_dodge")
			local hitEta = (type(opts) == "table" and tonumber(opts.hitEta)) or 0
			if hitEta > 0.032 then
				return false, "dodge_drop_block"
			end
		end
		local wasSwinging = (type(opts) == "table" and opts.wasSwinging == true)
		if needFeintFirst and S.parry.feintOwnSwing then
			GameAdapter.tapFeint()
		end
		if not allowPacketNow() then
			return false, "flood_guard"
		end
		local owned = getOwnedSkillNodes()
		GameAdapter.lastDashFireAt = now
		GameAdapter.serverDodgeReadyAt = now + ((owned["def_ghost"] == true) and 0.22 or 0.55)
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
			if (needFeintFirst or wasSwinging) and S.parry.feintOwnSwing then
				local myDashAt = GameAdapter.lastDashFireAt
				task.delay(0.105, function()
					if not isAliveEpoch() or GameAdapter.lastDashFireAt ~= myDashAt then return end
					local behNow = GameAdapter.getLocalBehavior()
					local dashing = GameAdapter.dashSeenAt and os.clock() - GameAdapter.dashSeenAt < 0.8
					if behNow and not dashing and behNow:GetBehavior("PerfectDodge") == nil then
						if behNow:HasTag("Stun") or behNow:HasTag("TrueStun") or behNow:HasTag("Ragdoll") or behNow:GetBehavior("Guardbreak") ~= nil then
							return
						end
						if not allowPacketNow() then return end
						pcall(function()
							ep.Input:Fire("Dash", true, dirKey)
							task.delay(0.06, function()
								if isAliveEpoch() then pcall(function() ep.Input:Fire("Dash", false, dirKey) end) end
							end)
						end)
					end
				end)
			end
			return true, dirKey or "neutral"
		elseif GameAdapter.VirtualKeys then
			pcall(GameAdapter.VirtualKeys.Tap, "Dash")
			return true, "virtual_tap"
		end
		return false, "no_adapter"
	end
	local NON_OFFENSIVE_SKILLS = {
		["Veil"]                      = true,
		["Simple Domain"]             = true,
		["Hollow Wicker Basket"]      = true,
		["Falling Blossom Emotion"]   = true,
		["Reversed Cursed Technique"] = true,
		["Angelic Flight"]            = true,
		["Teleport"]                  = true,
		["Learn"]                     = true,
		["Unseal"]                    = true,
		["Arsenal"]                   = true,
	}
	local cachedConfigCosts = nil
	local function getSkillCastCost(skillName)
		if cachedConfigCosts == nil then
			cachedConfigCosts = false
			pcall(function()
				local titan = ReplicatedStorage:FindFirstChild("Titan")
				local cfgMod = titan and titan:FindFirstChild("Config")
				local cfg = cfgMod and require(cfgMod)
				if type(cfg) == "table" and type(cfg.CursedEnergy) == "table" and type(cfg.CursedEnergy.Costs) == "table" then
					cachedConfigCosts = cfg.CursedEnergy.Costs
				end
			end)
		end
		local entry = type(cachedConfigCosts) == "table" and cachedConfigCosts[skillName]
		return (type(entry) == "table" and tonumber(entry.Cast)) or 0
	end
	local function isAbilityToolReady(tool, offensiveOnly)
		if not tool or not tool.Parent or not tool:IsA("Tool") then return false end
		if tool:GetAttribute("WeaponClass") == nil then return false end
		if offensiveOnly and NON_OFFENSIVE_SKILLS[tool.Name] then return false end
		local beh = GameAdapter.getLocalBehavior()
		if beh then
			local cdKey = string.gsub(string.gsub(tool.Name, " and ", "And"), "%s", "")
			if beh:HasCooldown(cdKey) or beh:HasCooldown(tool.Name) then
				return false
			end
		end
		local castCost = getSkillCastCost(tool.Name)
		if castCost > 0 then
			local totalCe = (tonumber(LocalPlayer:GetAttribute("CursedEnergy")) or 0)
				+ (tonumber(LocalPlayer:GetAttribute("CursedReservoir")) or 0)
			if totalCe < castCost then
				return false
			end
		end
		local zoneNeed = tonumber(tool:GetAttribute("ZoneNeed"))
		if zoneNeed and (tonumber(LocalPlayer:GetAttribute("Zone")) or 0) + 0.001 < zoneNeed
			and LocalPlayer:GetAttribute("ZoneOverdrive") ~= true
		then
			return false
		end
		local vesselAt = tonumber(tool:GetAttribute("VesselAt"))
		if tool:GetAttribute("VesselKey") ~= nil and vesselAt then
			local _, _, hum = GameAdapter.getLocalCharacter()
			if hum and hum.Health > (hum.MaxHealth * vesselAt + 0.001) then
				return false
			end
		end
		return true
	end
	local function triggerAbilityTool(tool, targetPos)
		if not allowPacketNow() then return false end
		local ep = GameAdapter.EntityPacket
		if ep and ep.Input then
			pcall(function()
				if typeof(targetPos) == "Vector3" then
					ep.Input:Fire("Aim", true, targetPos)
				end
				ep.Input:Fire("Ability", true, tool)
				if tool:GetAttribute("HoldKey") == true then
					task.delay(0.18, function()
						if isAliveEpoch() and tool and tool.Parent then
							pcall(function() ep.Input:Fire("Ability", false, tool) end)
						end
					end)
				end
			end)
			return true
		end
		local _, _, hum = GameAdapter.getLocalCharacter()
		if hum then
			local ok = pcall(function() hum:EquipTool(tool) end)
			return ok
		end
		return false
	end
	function GameAdapter.fireHotbarMove(moveName, targetPos)
		GameAdapter.init()
		if not moveName or moveName == "" then return false end
		local foundTool = nil
		for _, container in ipairs({ LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character }) do
			local tool = container and container:FindFirstChild(moveName)
			if tool and tool:IsA("Tool") then
				foundTool = tool
				break
			end
		end
		if not foundTool or not isAbilityToolReady(foundTool, false) then return false end
		if triggerAbilityTool(foundTool, targetPos) then
			return true, foundTool.Name
		end
		return false
	end
	function GameAdapter.isMoveReady(moveName)
		for _, container in ipairs({ LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character }) do
			local tool = container and container:FindFirstChild(moveName)
			if tool then return isAbilityToolReady(tool, false) end
		end
		return false
	end
	function GameAdapter.fireHotbarSlot(slotNum, targetPos)
		GameAdapter.init()
		local s = tonumber(slotNum)
		if not s or s < 1 or s > 10 then return false end
		s = math.floor(s)
		local barNow = LocalPlayer:GetAttribute("BarNow")
		local attrName = (barNow == 3 and "HotbarSlot3") or (barNow == 2 and "HotbarSlot2") or "HotbarSlot"
		local matchedTool = nil
		for _, container in ipairs({ LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character }) do
			if container then
				for _, ch in ipairs(container:GetChildren()) do
					if ch:IsA("Tool") and (ch:GetAttribute(attrName) == s or (barNow ~= 2 and barNow ~= 3 and ch:GetAttribute("BarPlaceNow") == s)) then
						matchedTool = ch
						break
					end
				end
			end
			if matchedTool then break end
		end
		if not matchedTool or not isAbilityToolReady(matchedTool, true) then return false end
		if matchedTool.Name == "Veil" then return false end
		if matchedTool.Name == "Burst" and S.parry.enabled and S.parry.comboBreaker then return false end
		if matchedTool:GetAttribute("WeaponClass") == "Ten Shadows"
			and not table.find(tostring(LocalPlayer:GetAttribute("TamedShadows") or ""):split(","), matchedTool.Name)
		then
			return false
		end
		if triggerAbilityTool(matchedTool, targetPos) then
			return true, matchedTool.Name
		end
		return false
	end
	function GameAdapter.tapAction(actionName, fallbackDownArg, fallbackUpArg)
		GameAdapter.init()
		if type(actionName) ~= "string" or actionName == "" then return false end
		if not allowPacketNow() then return false end
		if actionName == "M1" or actionName == "Critical" then
			GameAdapter.lastM1FireAt = os.clock()
		end
		local vk = GameAdapter.VirtualKeys
		if vk and type(vk.Tap) == "function" then
			local ok = pcall(vk.Tap, actionName)
			if ok then return true end
		end
		local ep = GameAdapter.EntityPacket
		if ep and ep.Input then
			local downArg = (fallbackDownArg ~= nil) and fallbackDownArg or {}
			local upArg = (fallbackUpArg ~= nil) and fallbackUpArg or {}
			pcall(function()
				ep.Input:Fire(actionName, true, downArg)
				task.delay(0.055, function()
					if isAliveEpoch() then
						pcall(function() ep.Input:Fire(actionName, false, upArg) end)
					end
				end)
			end)
			return true
		end
		return false
	end
	local RANGED_WEAPON_RANGES = {
		DualPistols = 78,
		Glock       = 72,
		Bow         = 140,
	}
	function GameAdapter.isRangedWeapon(ch)
		local c = ch or LocalPlayer.Character
		local w = c and tostring(c:GetAttribute("Weapon") or "") or ""
		local rng = RANGED_WEAPON_RANGES[w]
		return rng ~= nil, w, rng or 0
	end
	function GameAdapter.fireAim(pos)
		if typeof(pos) ~= "Vector3" then return false end
		GameAdapter.init()
		local ep = GameAdapter.EntityPacket
		if not (ep and ep.Input) or not allowPacketNow() then return false end
		pcall(function() ep.Input:Fire("Aim", true, pos) end)
		return true
	end
	function GameAdapter.strikeAt(pos)
		GameAdapter.init()
		local ep = GameAdapter.EntityPacket
		local _, hrp = GameAdapter.getLocalCharacter()
		if not (ep and ep.Input) or not hrp or not allowPacketNow() then return false end
		GameAdapter.lastM1FireAt = os.clock()
		local dir = pos - hrp.Position
		pcall(function()
			ep.Input:Fire("Aim", true, pos)
			ep.Input:Fire("M1", true, "Default")
			task.delay(0.055, function()
				if isAliveEpoch() then pcall(function() ep.Input:Fire("M1", false, dir.Magnitude > 0.05 and dir.Unit or Vector3.zero) end) end
			end)
		end)
		return true
	end
	function GameAdapter.criticalAt(pos)
		GameAdapter.init()
		local ep = GameAdapter.EntityPacket
		if not (ep and ep.Input) or not allowPacketNow() then return false end
		GameAdapter.lastM1FireAt = os.clock()
		pcall(function()
			if typeof(pos) == "Vector3" then ep.Input:Fire("Aim", true, pos) end
			ep.Input:Fire("Critical", true, {})
			task.delay(0.055, function()
				if isAliveEpoch() then pcall(function() ep.Input:Fire("Critical", false, {}) end) end
			end)
		end)
		return true
	end
	function GameAdapter.setHoldAction(actionName, wantDown)
		GameAdapter.init()
		local cur = GameAdapter.heldActions[actionName] == true
		if cur == (wantDown == true) then return true end
		if wantDown and not allowPacketNow() then return false end
		GameAdapter.heldActions[actionName] = (wantDown == true)
		local vk = GameAdapter.VirtualKeys
		if vk and type(vk.Press) == "function" then
			pcall(vk.Press, actionName, wantDown == true)
			return true
		end
		local ep = GameAdapter.EntityPacket
		if ep and ep.Input then
			pcall(function() ep.Input:Fire(actionName, wantDown == true, {}) end)
			return true
		end
		return false
	end
end
local AnimCatalog = {}
ClientCtx.AnimCatalog = AnimCatalog
AnimCatalog.WEAPON_REACH = {
	["Axe"] = 9.0,
	["ExecutionerSword"] = 9.5,
	["Feral"] = 7.0,
	["Fist"] = 7.0,
	["FleshGauntlets"] = 7.0,
	["Godslayer"] = 26.0,
	["HigurumaGavel"] = 9.0,
	["InvertedSpear"] = 7.0,
	["JetBlack"] = 7.5,
	["Kamutoke"] = 8.5,
	["Katana"] = 8.0,
	["PlayfulCloud"] = 9.0,
	["Rapier"] = 8.5,
	["SplitSoul"] = 14.5,
	["Staff"] = 8.0,
	["Tailless"] = 9.0,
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
	["97402316773511"] = { src = "Mantis:Guard_Stance", duration = 1.60 },
	["138275599181329"] = { src = "Mahoraga:Brace_Stance", duration = 0.5833 },
	["73194086690704"] = { src = "Katana:MoonGuard_Pose", duration = 0.85 },
}
AnimCatalog.ATTACKS = {
	["123140303330874"] = { src = "Axe:ClawSlam", cat = "weapon_skill", hitAt = 0.81, len = 1.7, reach = 12.0, width = 7.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["85179806198173"] = { src = "Axe:Critical", cat = "weapon_heavy", hitAt = 0.817, len = 1.3715, reach = 11.5, width = 9.0, shape = "lane", resp = "parry", guardbreak = true },
	["116313779610588"] = { src = "Axe:M1_1", cat = "weapon_m1", hitAt = 0.3833, len = 0.6667, reach = 9.0, width = 6.5, shape = "lane", resp = "parry" },
	["133885005498321"] = { src = "Axe:M1_2", cat = "weapon_m1", hitAt = 0.3667, len = 0.6667, reach = 9.0, width = 6.5, shape = "lane", resp = "parry" },
	["85837361060590"] = { src = "Axe:M1_3", cat = "weapon_m1", hitAt = 0.4167, len = 0.6667, reach = 9.0, width = 6.5, shape = "lane", resp = "parry" },
	["79203493319419"] = { src = "Axe:M1_4", cat = "weapon_m1", hitAt = 0.4167, len = 0.6667, reach = 9.0, width = 6.5, shape = "lane", resp = "parry", guardbreak = true },
	["81091404480589"] = { src = "BloodManipulation:BloodEdge", cat = "skill_melee", hitAt = 0.145, len = 1.4333, reach = 12.0, width = 7.5, shape = "lane", resp = "parry", multiHits = { 0.488, 0.905 } },
	["97306678859152"] = { src = "BloodManipulation:CrimsonBinding_Squeeze", cat = "skill_ranged", hitAt = 0.45, len = 2.0667, reach = 22.0, width = 7.0, shape = "ray", resp = "parry", deferProjectile = true },
	["124525089567846"] = { src = "BloodManipulation:CrimsonBinding_Throw", cat = "skill_ranged", hitAt = 0.3, len = 1.7333, reach = 24.0, width = 7.0, shape = "ray", resp = "parry", deferProjectile = true },
	["85167536180124"] = { src = "BloodManipulation:PiercingBlood", cat = "skill_beam", hitAt = 0.60, len = 1.4667, reach = 200.0, width = 6.5, shape = "ray", resp = "dodge", unparryable = true, preferLateral = true },
	["87843886115166"] = { src = "BloodManipulation:TwinStreams", cat = "skill_ranged", hitAt = 0.367, len = 0.9667, reach = 18.0, width = 9.0, shape = "cone", resp = "parry", deferFarProjectile = true },
	["93580845880082"] = { src = "Bow:Shot", cat = "weapon_ranged", hitAt = 0.2333, len = 0.4833, reach = 18.0, width = 4.5, shape = "ray", resp = "parry", deferFarProjectile = true },
	["90620047760829"] = { src = "Combat:AirKick", cat = "weapon_aerial", hitAt = 0.667, len = 1.8333, reach = 10.0, width = 8.0, shape = "lane", resp = "parry", aerialDive = true, deferFarProjectile = true },
	["97166322724397"] = { src = "Combat:AssassinateAttacker", cat = "skill_grab", hitAt = 0.3, len = 1.4333, reach = 9.5, width = 7.0, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["118869594622349"] = { src = "Combat:ChokeGrab", cat = "skill_grab", hitAt = 0.28, len = 0.8333, reach = 8.5, width = 6.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["96976454821893"] = { src = "Curse_Centipede:Bite", cat = "curse", hitAt = 0.4, len = 1, reach = 9.5, width = 6.5, shape = "lane", resp = "parry", maxUp = 4 },
	["93560530128633"] = { src = "Curse_Centipede:Rear", cat = "curse", hitAt = 0.95, len = 1.55, reach = 8.5, width = 8.5, shape = "circle", resp = "dodge" },
	["131402032639334"] = { src = "Curse_Centipede:Thrash", cat = "curse", hitAt = 0.36, len = 1.4, reach = 8.0, width = 8.0, shape = "circle", resp = "parry", multiHits = { 0.7, 1.04 }, maxUp = 4 },
	["135198146086115"] = { src = "Curse_FlyHead:Bite", cat = "curse", hitAt = 0.44, len = 1, reach = 11.5, width = 7.5, shape = "lane", resp = "parry", maxUp = 4 },
	["111670069922598"] = { src = "Curse_Mantis:Combo", cat = "curse", hitAt = 0.36, len = 1.7, reach = 11.5, width = 7.5, shape = "lane", resp = "parry", multiHits = { 0.76, 1.18 }, lowYield = true },
	["80170951145591"] = { src = "Curse_Mantis:Hurl", cat = "curse", hitAt = 0.4, len = 2.2, reach = 14.0, width = 7.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["119988279398477"] = { src = "Curse_Mantis:Lunge", cat = "curse", hitAt = 0.72, len = 1.35, reach = 21.0, width = 7.5, shape = "lane", resp = "parry" },
	["136115627456617"] = { src = "Curse_Mantis:Reap", cat = "curse", hitAt = 0.78, len = 1.7, reach = 18.0, width = 14.0, shape = "cone", resp = "parry", guardbreak = true },
	["117130273344805"] = { src = "Curse_Mantis:Slash", cat = "curse", hitAt = 0.5, len = 1.1, reach = 11.5, width = 7.5, shape = "lane", resp = "parry", lowYield = true },
	["80059071345192"] = { src = "Curse_Rat:Bite", cat = "curse", hitAt = 0.48, len = 1.15, reach = 4.5, width = 6.0, shape = "lane", resp = "parry", maxUp = 4 },
	["136151473774924"] = { src = "Curse_Rat:Pounce", cat = "curse", hitAt = 0.89, len = 1.5, reach = 5.3, width = 5.3, shape = "circle", resp = "parry" },
	["118324493442726"] = { src = "Curse_Rat:Breath", cat = "curse", hitAt = 0.75, len = 2.0, reach = 14.0, width = 11.172, shape = "cone", resp = "dodge", unparryable = true, multiHits = { 0.96, 1.18, 1.40 } },
	["122106435046245"] = { src = "Curse_Rat:Frenzy", cat = "curse", hitAt = 0.36, len = 1.8, reach = 4.0, width = 4.0, shape = "circle", resp = "parry", multiHits = { 0.72, 1.10 }, maxUp = 4 },
	["76088161360647"] = { src = "Curse_Serpent:Bite", cat = "curse", hitAt = 0.49, len = 1.15, reach = 15.0, width = 7.5, shape = "lane", resp = "parry" },
	["72335489310804"] = { src = "Curse_Serpent:Coil", cat = "curse", hitAt = 0.36, len = 2.24, reach = 11.5, width = 7.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["121866472311028"] = { src = "Curse_Serpent:Spit", cat = "skill_ranged", hitAt = 0.615, len = 1.1, reach = 26.0, width = 6.0, shape = "ray", resp = "parry", deferProjectile = true },
	["80158729694011"] = { src = "Curse_Serpent:Whip", cat = "curse", hitAt = 0.64, len = 1.35, reach = 18.0, width = 7.0, shape = "lane", resp = "block" },
	["74769367821449"] = { src = "Curse_Spider:Bite", cat = "curse", hitAt = 0.5, len = 1.05, reach = 11.5, width = 7.5, shape = "lane", resp = "parry" },
	["106802717844798"] = { src = "Curse_Spider:Pounce", cat = "curse", hitAt = 0.86, len = 1.35, reach = 8.5, width = 8.5, shape = "circle", resp = "block" },
	["118900049975677"] = { src = "Curse_Spider:Slam", cat = "curse", hitAt = 0.72, len = 1.6, reach = 15.0, width = 12.0, shape = "circle", resp = "parry", guardbreak = true },
	["80726661054920"] = { src = "Curse_Spider:Spray", cat = "skill_ranged", hitAt = 0.6, len = 2, reach = 26.0, width = 7.5, shape = "ray", resp = "parry", deferProjectile = true, multiHits = { 1, 1.4 } },
	["79639527463299"] = { src = "Curse_Spider:Web", cat = "skill_ranged", hitAt = 0.72, len = 1.3, reach = 34.0, width = 7.5, shape = "ray", resp = "parry", deferProjectile = true },
	["70670447622331"] = { src = "DisasterFlames:FireBlast_Cast", cat = "skill_ranged", hitAt = 0.84, len = 1.5, reach = 12.0, width = 8.5, shape = "cone", resp = "parry", deferProjectile = true, lowYield = true },
	["105885520781405"] = { src = "DisasterFlames:HeatedBurst", cat = "skill_melee", hitAt = 0.215, len = 1.2333, reach = 14.0, width = 9.0, shape = "lane", resp = "parry" },
	["114956798738306"] = { src = "Domain:Disaster Flames:CoffinoftheIronMountain", cat = "domain", hitAt = 0.45, len = 0.8333, reach = 65.0, width = 65.0, shape = "circle", resp = "dodge", unparryable = true },
	["89124265115072"] = { src = "Domain:Limitless:UnlimitedVoid", cat = "domain", hitAt = 0.3667, len = 0.6667, reach = 70.0, width = 70.0, shape = "circle", resp = "dodge", unparryable = true },
	["88534068157670"] = { src = "Domain:Projection Sorcery:TimeCellMoonPalace", cat = "domain", hitAt = 0.1833, len = 0.3333, reach = 65.0, width = 65.0, shape = "circle", resp = "dodge", unparryable = true },
	["92331929606114"] = { src = "Domain:Rika:AuthenticMutualLove", cat = "domain", hitAt = 0.45, len = 1.6667, reach = 65.0, width = 65.0, shape = "circle", resp = "dodge", unparryable = true },
	["139865248758004"] = { src = "DualPistols:Critical", cat = "weapon_ranged", hitAt = 0.6, len = 1.25, reach = 78.0, width = 5.0, shape = "ray", resp = "parry", guardbreak = true, deferFarProjectile = true },
	["109897397573410"] = { src = "DualPistols:M1_1", cat = "weapon_ranged", hitAt = 0.2, len = 0.85, reach = 78.0, width = 4.5, shape = "ray", resp = "parry", deferFarProjectile = true, lowYield = true },
	["123941658087022"] = { src = "DualPistols:M1_2", cat = "weapon_ranged", hitAt = 0.2, len = 0.85, reach = 78.0, width = 4.5, shape = "ray", resp = "parry", deferFarProjectile = true, lowYield = true },
	["132525400882417"] = { src = "DualPistols:M1_3", cat = "weapon_ranged", hitAt = 0.1, len = 0.7333, reach = 78.0, width = 4.5, shape = "ray", resp = "parry", deferFarProjectile = true, lowYield = true },
	["95443048065332"] = { src = "DualPistols:M1_4", cat = "weapon_ranged", hitAt = 0.1, len = 0.7333, reach = 78.0, width = 4.5, shape = "ray", resp = "parry", deferFarProjectile = true, lowYield = true },
	["98637520413602"] = { src = "Extinguishment:JudgementCross", cat = "skill_ranged", hitAt = 0.33, len = 1.4, reach = 22.0, width = 6.5, shape = "ray", resp = "parry", guardbreak = true, deferFarProjectile = true, multiHits = { 0.983 } },
	["76738655875828"] = { src = "Feral:M1_1", cat = "weapon_m1", hitAt = 0.35, len = 0.8667, reach = 7.5, width = 6.5, shape = "lane", resp = "parry" },
	["131264225104702"] = { src = "Feral:M1_2", cat = "weapon_m1", hitAt = 0.35, len = 0.8667, reach = 7.5, width = 6.5, shape = "lane", resp = "parry" },
	["117263180337470"] = { src = "Feral:M1_3", cat = "weapon_m1", hitAt = 0.35, len = 0.8667, reach = 7.5, width = 6.5, shape = "lane", resp = "parry" },
	["79149957583697"] = { src = "Feral:M1_4", cat = "weapon_m1", hitAt = 0.35, len = 0.8667, reach = 7.5, width = 6.5, shape = "lane", resp = "parry" },
	["124516460444724"] = { src = "Fist:Critical", cat = "weapon_heavy", hitAt = 0.45, len = 0.8, reach = 15.5, width = 7.5, shape = "lane", resp = "parry", guardbreak = true },
	["122448811740656"] = { src = "Fist:M1_1", cat = "weapon_m1", hitAt = 0.35, len = 0.75, reach = 14.5, width = 6.5, shape = "lane", resp = "parry" },
	["90904254724634"] = { src = "Fist:M1_2", cat = "weapon_m1", hitAt = 0.35, len = 0.75, reach = 14.5, width = 6.5, shape = "lane", resp = "parry" },
	["134802543745542"] = { src = "Fist:M1_3", cat = "weapon_m1", hitAt = 0.35, len = 0.75, reach = 14.5, width = 6.5, shape = "lane", resp = "parry" },
	["84480899035485"] = { src = "Fist:M1_4", cat = "weapon_m1", hitAt = 0.35, len = 0.75, reach = 14.5, width = 6.5, shape = "lane", resp = "parry" },
	["76378206596976"] = { src = "General:Burst", cat = "skill_aoe", hitAt = 0.40, len = 1, reach = 13.0, width = 13.0, shape = "circle", resp = "dodge", unparryable = true },
	["110223524557044"] = { src = "General:Rush", cat = "skill_melee", hitAt = 0.3, len = 1.2667, reach = 14.0, width = 7.5, shape = "lane", resp = "parry" },
	["98602345043730"] = { src = "General:TreeThrow", cat = "skill_ranged", hitAt = 1.25, len = 2.0833, reach = 18.0, width = 9.0, shape = "ray", resp = "parry", deferFarProjectile = true },
	["94006091041374"] = { src = "Glock:DoubleShot", cat = "weapon_ranged", hitAt = 0.017, len = 1.1667, reach = 72.0, width = 4.5, shape = "ray", resp = "parry", deferFarProjectile = true, multiHits = { 0.167 } },
	["108196071946094"] = { src = "Glock:M1_1", cat = "weapon_ranged", hitAt = 0.2667, len = 0.4167, reach = 72.0, width = 4.5, shape = "ray", resp = "parry", deferFarProjectile = true },
	["99091954901506"] = { src = "Glock:M1_2", cat = "weapon_ranged", hitAt = 0.3167, len = 0.5, reach = 72.0, width = 4.5, shape = "ray", resp = "parry", deferFarProjectile = true, lowYield = true },
	["72353314044400"] = { src = "Glock:M1_3", cat = "weapon_ranged", hitAt = 0.2167, len = 0.4667, reach = 72.0, width = 4.5, shape = "ray", resp = "parry", deferFarProjectile = true, lowYield = true },
	["113098899713813"] = { src = "Glock:M1_4", cat = "weapon_ranged", hitAt = 0.35, len = 1.3167, reach = 72.0, width = 4.5, shape = "ray", resp = "parry", deferFarProjectile = true },
	["120771316739288"] = { src = "InvertedSpear:M1_1", cat = "weapon_m1", hitAt = 0.4, len = 0.7, reach = 7.0, width = 6.5, shape = "lane", resp = "parry" },
	["135179130211230"] = { src = "InvertedSpear:M1_2", cat = "weapon_m1", hitAt = 0.4, len = 0.7, reach = 7.0, width = 6.5, shape = "lane", resp = "parry" },
	["86316413570798"] = { src = "InvertedSpear:M1_3", cat = "weapon_m1", hitAt = 0.4167, len = 0.7, reach = 7.0, width = 6.5, shape = "lane", resp = "parry" },
	["80946242063844"] = { src = "InvertedSpear:M1_4", cat = "weapon_m1", hitAt = 0.3167, len = 0.7, reach = 7.0, width = 6.5, shape = "lane", resp = "parry" },
	["115817949566917"] = { src = "Kamutoke:Critical", cat = "weapon_heavy", hitAt = 0.9, len = 1.3333, reach = 12.0, width = 8.0, shape = "lane", resp = "parry", guardbreak = true },
	["87976492209737"] = { src = "Kamutoke:M1_1", cat = "weapon_m1", hitAt = 0.4, len = 0.6333, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["73468041872357"] = { src = "Kamutoke:M1_2", cat = "weapon_m1", hitAt = 0.4, len = 0.6667, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["113674790364890"] = { src = "Kamutoke:M1_3", cat = "weapon_m1", hitAt = 0.4167, len = 0.7333, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["87054292547448"] = { src = "Kamutoke:M1_4", cat = "weapon_m1", hitAt = 0.3167, len = 0.6667, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["81261803191208"] = { src = "Katana/Fist/Feral:Aerial", cat = "weapon_aerial", hitAt = 0.583, len = 1.2333, reach = 9.5, width = 7.0, shape = "lane", resp = "parry", aerialDive = true },
	["127944602337005"] = { src = "Katana:BattoDraw", cat = "skill_melee", hitAt = 1.07, len = 1.3, reach = 18.0, width = 8.0, shape = "lane", resp = "dodge", guardbreak = true, ignorePaused = true },
	["123960549713219"] = { src = "Katana:Critical_Iai", cat = "weapon_heavy", hitAt = 0.645, len = 0.9333, reach = 18.0, width = 13.0, shape = "lane", resp = "parry", guardbreak = true },
	["120284508523689"] = { src = "Katana:EveningMoon", cat = "skill_ranged", hitAt = 0.40, len = 0.7667, reach = 12.0, width = 8.0, shape = "lane", resp = "parry", deferProjectile = true },
	["97698435476800"] = { src = "Katana:FullMoon", cat = "skill_melee", hitAt = 0.217, len = 2.7833, reach = 12.0, width = 9.0, shape = "cone", resp = "parry", multiHits = { 0.5, 0.833, 1.467, 1.833, 2.133, 2.533 } },
	["133980024879316"] = { src = "Katana:M1_1", cat = "weapon_m1", hitAt = 0.35, len = 0.75, reach = 8.2, width = 6.5, shape = "lane", resp = "parry" },
	["138402579012853"] = { src = "Katana:M1_2", cat = "weapon_m1", hitAt = 0.35, len = 0.75, reach = 8.2, width = 6.5, shape = "lane", resp = "parry" },
	["106699847175089"] = { src = "Katana:M1_3", cat = "weapon_m1", hitAt = 0.35, len = 0.75, reach = 8.2, width = 6.5, shape = "lane", resp = "parry" },
	["114885965628069"] = { src = "Katana:M1_4", cat = "weapon_m1", hitAt = 0.3333, len = 0.75, reach = 8.2, width = 6.5, shape = "lane", resp = "parry" },
	["122844540249568"] = { src = "Katana:MoonGuard_Cut", cat = "skill_melee", hitAt = 0.215, len = 1.0167, reach = 11.0, width = 8.0, shape = "lane", resp = "parry" },
	["105859478049882"] = { src = "Katana:RendingMoon", cat = "skill_melee", hitAt = 0.757, len = 1.69, reach = 13.0, width = 13.0, shape = "circle", resp = "parry" },
	["75988948523640"] = { src = "Katana:RisingCut_Down", cat = "skill_melee", hitAt = 0.583, len = 0.7833, reach = 10.5, width = 7.5, shape = "lane", resp = "parry" },
	["92985618493313"] = { src = "Katana:RisingCut_Up", cat = "skill_melee", hitAt = 0.533, len = 1.4833, reach = 10.5, width = 7.5, shape = "lane", resp = "parry" },
	["95374094678404"] = { src = "Katana:RunAttack", cat = "weapon_skill", hitAt = 0.206, len = 0.6667, reach = 12.5, width = 7.5, shape = "lane", resp = "parry" },
	["139248688742108"] = { src = "Katana:ThreeStroke", cat = "skill_melee", hitAt = 0.5, len = 2.2167, reach = 12.5, width = 8.0, shape = "lane", resp = "parry", gbHitIndex = 3, multiHits = { 1.15, 1.74 } },
	["73294739111751"] = { src = "Katana:WhirlingCut", cat = "skill_aoe", hitAt = 0.50, len = 1.5333, reach = 11.5, width = 11.5, shape = "circle", resp = "parry" },
	["106425921163108"] = { src = "Limitless:LapseBlue_Cast", cat = "skill_ranged", hitAt = 0.38, len = 0.8333, reach = 22.0, width = 15.0, shape = "circle", resp = "parry", blockBypass = true, deferProjectile = true },
	["109342123260986"] = { src = "Limitless:ReversalRed_Cast", cat = "skill_ranged", hitAt = 0.45, len = 1.1667, reach = 14.0, width = 8.0, shape = "lane", resp = "parry", deferFarProjectile = true },
	["130756703515500"] = { src = "Limitless:ReversalRed_PointBlank", cat = "skill_melee", hitAt = 0.767, len = 1.1667, reach = 11.0, width = 8.0, shape = "lane", resp = "parry", guardbreak = true },
	["71781271565367"] = { src = "Limitless:VoidSnatch", cat = "skill_grab", hitAt = 0.12, len = 0.2, reach = 9.5, width = 7.0, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["77073120802806"] = { src = "MahoragaBoss:MahoCut1", cat = "boss", hitAt = 0.225, len = 0.5, reach = 12.5, width = 10.0, shape = "lane", resp = "parry" },
	["123273141313804"] = { src = "MahoragaBoss:MahoCut2", cat = "boss", hitAt = 0.225, len = 0.5, reach = 12.5, width = 10.0, shape = "lane", resp = "parry" },
	["113219861686838"] = { src = "MahoragaBoss:MahoCut3", cat = "boss", hitAt = 0.225, len = 0.5, reach = 12.5, width = 10.0, shape = "lane", resp = "parry" },
	["121211124182369"] = { src = "MahoragaBoss:MahoHeavy", cat = "boss", hitAt = 0.7, len = 1.0167, reach = 15.0, width = 10.0, shape = "cone", resp = "parry", guardbreak = true },
	["80941111839435"] = { src = "MahoragaBoss:MahoLunge", cat = "boss", hitAt = 0.3675, len = 0.8167, reach = 15.0, width = 10.0, shape = "cone", resp = "parry", guardbreak = true },
	["124437396182610"] = { src = "MahoragaBoss:MahoLungeHit", cat = "boss", hitAt = 0.15, len = 0.3333, reach = 15.0, width = 10.0, shape = "cone", resp = "parry", guardbreak = true },
	["104617469471946"] = { src = "MahoragaBoss:MahoPummel1", cat = "boss", hitAt = 0.27, len = 0.6, reach = 12.5, width = 10.0, shape = "lane", resp = "parry" },
	["114446753211494"] = { src = "MahoragaBoss:MahoPummel2", cat = "boss", hitAt = 0.27, len = 0.6, reach = 12.5, width = 10.0, shape = "lane", resp = "parry" },
	["102827930558795"] = { src = "MahoragaBoss:MahoPummel3", cat = "boss", hitAt = 0.27, len = 0.6, reach = 12.5, width = 10.0, shape = "lane", resp = "parry" },
	["121507358005351"] = { src = "MahoragaBoss:MahoStraight", cat = "boss", hitAt = 0.85, len = 1.2, reach = 15.0, width = 10.0, shape = "cone", resp = "parry", guardbreak = true },
	["76853936056137"] = { src = "MahoragaBoss:MahoTwoStrike", cat = "boss", hitAt = 0.617, len = 1.3333, reach = 15.0, width = 10.0, shape = "cone", resp = "parry", guardbreak = true, multiHits = { 1 } },
	["136263104302095"] = { src = "PlayfulCloud:Cloudburst", cat = "weapon_skill", hitAt = 0.615, len = 0.997, reach = 14.0, width = 8.5, shape = "lane", resp = "parry" },
	["81177407930567"] = { src = "PlayfulCloud:Critical", cat = "weapon_heavy", hitAt = 0.9, len = 1.3333, reach = 11.5, width = 8.5, shape = "lane", resp = "parry", guardbreak = true },
	["77614346729916"] = { src = "PlayfulCloud:M1_1", cat = "weapon_m1", hitAt = 0.4, len = 0.6333, reach = 9.0, width = 6.5, shape = "lane", resp = "parry" },
	["92432336078269"] = { src = "PlayfulCloud:M1_2", cat = "weapon_m1", hitAt = 0.4, len = 0.6667, reach = 9.0, width = 6.5, shape = "lane", resp = "parry" },
	["100221521555535"] = { src = "PlayfulCloud:M1_3", cat = "weapon_m1", hitAt = 0.4167, len = 0.7333, reach = 9.0, width = 6.5, shape = "lane", resp = "parry" },
	["113083274222386"] = { src = "PlayfulCloud:M1_4", cat = "weapon_m1", hitAt = 0.3167, len = 0.6667, reach = 9.0, width = 6.5, shape = "lane", resp = "parry" },
	["92492392140504"] = { src = "Projection:FrameRush_Punch", cat = "skill_melee", hitAt = 0.37, len = 1.0167, reach = 10.5, width = 7.0, shape = "lane", resp = "parry", blockBypass = true },
	["102943775686484"] = { src = "Rapier:Barrage", cat = "weapon_skill", hitAt = 0.25, len = 1.5, reach = 11.0, width = 8.0, shape = "lane", resp = "parry", multiHits = { 0.35, 0.45, 0.55, 0.65, 0.783, 0.883, 0.983, 1.017 } },
	["75398465664293"] = { src = "Rapier:Critical", cat = "weapon_heavy", hitAt = 0.383, len = 0.8333, reach = 11.0, width = 9.0, shape = "lane", resp = "parry", guardbreak = true },
	["116036214859348"] = { src = "Rapier:M1_1", cat = "weapon_m1", hitAt = 0.3667, len = 0.5833, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["123212570763147"] = { src = "Rapier:M1_2", cat = "weapon_m1", hitAt = 0.3667, len = 0.5833, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["113221060146609"] = { src = "Rapier:M1_3", cat = "weapon_m1", hitAt = 0.3833, len = 0.5833, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["72079164539979"] = { src = "Rapier:M1_4", cat = "weapon_m1", hitAt = 0.3833, len = 0.5833, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["85640313470286"] = { src = "Rika:Bite", cat = "shikigami", hitAt = 0.42, len = 1.7, reach = 14.5, width = 10.5, shape = "cone", resp = "parry" },
	["86563523273790"] = { src = "Rika:Crush", cat = "shikigami_grab", hitAt = 0.58, len = 4, reach = 11.5, width = 11.5, shape = "circle", resp = "dodge", blockBypass = true, isGrab = true },
	["77659350431887"] = { src = "Rika:Punch", cat = "shikigami", hitAt = 0.55, len = 1.5, reach = 15.0, width = 10.5, shape = "cone", resp = "parry", guardbreak = true },
	["103825188715510"] = { src = "Rika:PureLoveFire", cat = "shikigami", hitAt = 0.2, len = 0.5, reach = 150.0, width = 14.0, shape = "ray", resp = "dodge", unparryable = true, preferLateral = true, deferProjectile = true },
	["122809440545627"] = { src = "Shrine:Cleave", cat = "skill_melee", hitAt = 0.43, len = 0.6667, reach = 30.0, width = 9.0, shape = "lane", resp = "parry" },
	["96562267312965"] = { src = "Shrine:WorldCuttingSlash_Cut", cat = "skill_beam", hitAt = 0.11, len = 0.9333, reach = 250.0, width = 9.0, shape = "ray", resp = "dodge", unparryable = true, preferLateral = true },
	["81370721796051"] = { src = "Shrine:WorldCuttingSlash_Palm", cat = "skill_beam", hitAt = 0.18, len = 0.3667, reach = 250.0, width = 9.0, shape = "ray", resp = "dodge", unparryable = true, preferLateral = true },
	["128163394794005"] = { src = "Skill:Blood Manipulation:BloodMeteorite:Air", cat = "skill_ranged", hitAt = 0.5, len = 1.2, reach = 12.0, width = 8.0, shape = "ray", resp = "parry", deferProjectile = true },
	["126746562259797"] = { src = "Skill:Blood Manipulation:BloodMeteorite:Ground", cat = "skill_ranged", hitAt = 0.5, len = 2.1333, reach = 12.0, width = 8.0, shape = "ray", resp = "parry", deferProjectile = true },
	["91082787959647"] = { src = "Skill:Blood Manipulation:SlicingExorcism:Left", cat = "skill_ranged", hitAt = 0.367, len = 0.9667, reach = 12.0, width = 8.0, shape = "cone", resp = "parry", deferProjectile = true },
	["112181677768985"] = { src = "Skill:Blood Manipulation:SlicingExorcism:Right", cat = "skill_ranged", hitAt = 0.367, len = 0.9667, reach = 12.0, width = 8.0, shape = "cone", resp = "parry", deferProjectile = true },
	["100503354532529"] = { src = "Skill:Blood Manipulation:Supernova:Release", cat = "skill_aoe", hitAt = 0.308, len = 0.7, reach = 54.0, width = 54.0, shape = "circle", resp = "parry", deferProjectile = true },
	["101621385074622"] = { src = "Skill:Blood:Clench", cat = "skill_aoe", hitAt = 0.09, len = 0.8333, reach = 14.0, width = 14.0, shape = "circle", resp = "parry", deferProjectile = true },
	["127539627394801"] = { src = "Skill:Discharge:ChargeGo", cat = "skill_melee", hitAt = 0.5, len = 1.3333, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["129748702049155"] = { src = "Skill:Discharge:ChargePunch", cat = "skill_melee", hitAt = 0.352, len = 0.8, reach = 10.0, width = 7.5, shape = "lane", resp = "parry", guardbreak = true },
	["98618656145856"] = { src = "Skill:Discharge:SweepFire", cat = "skill_ranged", hitAt = 0.352, len = 0.8, reach = 12.0, width = 8.0, shape = "cone", resp = "parry", deferProjectile = true },
	["84415753100361"] = { src = "Skill:FistStorm:Storm", cat = "skill_melee", hitAt = 0.08, len = 0.5, reach = 12.0, width = 8.0, shape = "lane", resp = "parry", looped = true, multiHits = { 0.2, 0.32, 0.44 } },
	["118318963404802"] = { src = "Skill:HeavenlyForks:Throw", cat = "skill_ranged", hitAt = 0.4, len = 0.9167, reach = 18.0, width = 5.2, shape = "ray", resp = "parry", deferFarProjectile = true, lowYield = true },
	["80406198356392"] = { src = "Skill:Strength:BarrageSlam:AirReach", cat = "skill_grab", hitAt = 0.217, len = 0.75, reach = 12.0, width = 8.0, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["136128444001420"] = { src = "Skill:Strength:Flurry:Attempt", cat = "skill_melee", hitAt = 0.3887, len = 0.8833, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["90932812706545"] = { src = "Skill:Strength:Skyfall:Cast", cat = "skill_grab", hitAt = 0.44, len = 1.3167, reach = 16.0, width = 8.0, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["89078348819435"] = { src = "Skill:Strength:Snapback:Down", cat = "skill_melee", hitAt = 0.3007, len = 0.6833, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["77923759256198"] = { src = "Skill:Strength:Snapback:Up", cat = "skill_melee", hitAt = 0.717, len = 1.8833, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["120430629126992"] = { src = "Skill:Strength:StoneThrow:Air", cat = "skill_ranged", hitAt = 0.4253, len = 0.9667, reach = 14.0, width = 8.0, shape = "ray", resp = "parry", deferFarProjectile = true },
	["106543684004018"] = { src = "Skill:Strength:StoneThrow:Ground", cat = "skill_ranged", hitAt = 1.483, len = 1.5167, reach = 14.0, width = 8.0, shape = "ray", resp = "parry", deferFarProjectile = true },
	["79483357195706"] = { src = "Skill:Strength:Upkick:Attempt", cat = "skill_melee", hitAt = 0.35, len = 0.6667, reach = 12.0, width = 8.0, shape = "lane", resp = "parry" },
	["111428852379781"] = { src = "Skill:Technique Extinguishment:Flight", cat = "skill_melee", hitAt = 0.17, len = 1.2167, reach = 14.0, width = 8.0, shape = "lane", resp = "parry" },
	["122677797309770"] = { src = "SplitSoul:Critical", cat = "weapon_heavy", hitAt = 0.5, len = 1.6833, reach = 15.0, width = 9.0, shape = "lane", resp = "parry", piercesBlock = true, gbHitIndex = 2, multiHits = { 1.25 } },
	["79550318979253"] = { src = "SplitSoul:M1_1", cat = "weapon_m1", hitAt = 0.3833, len = 0.5833, reach = 14.5, width = 6.5, shape = "lane", resp = "parry", piercesBlock = true },
	["95544096191559"] = { src = "SplitSoul:M1_2", cat = "weapon_m1", hitAt = 0.3833, len = 0.5833, reach = 14.5, width = 6.5, shape = "lane", resp = "parry", piercesBlock = true },
	["115384582499378"] = { src = "SplitSoul:M1_3", cat = "weapon_m1", hitAt = 0.3833, len = 0.5833, reach = 14.5, width = 6.5, shape = "lane", resp = "parry", piercesBlock = true },
	["139313562097224"] = { src = "SplitSoul:M1_4", cat = "weapon_m1", hitAt = 0.3667, len = 0.5833, reach = 14.5, width = 6.5, shape = "lane", resp = "parry", piercesBlock = true },
	["73729788843634"] = { src = "Staff:Aerial", cat = "weapon_aerial", hitAt = 0.65, len = 0.7667, reach = 9.5, width = 7.0, shape = "lane", resp = "parry" },
	["139548950640534"] = { src = "Staff:Critical", cat = "weapon_heavy", hitAt = 0.467, len = 1.15, reach = 10.5, width = 8.0, shape = "lane", resp = "parry", guardbreak = true, multiHits = { 0.917 } },
	["115682836985352"] = { src = "Staff:M1_1", cat = "weapon_m1", hitAt = 0.3, len = 0.8333, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["76666617193590"] = { src = "Staff:M1_2", cat = "weapon_m1", hitAt = 0.3, len = 0.6667, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["113845492952241"] = { src = "Staff:M1_3", cat = "weapon_m1", hitAt = 0.3167, len = 0.6667, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["83079488772165"] = { src = "Staff:M1_4", cat = "weapon_m1", hitAt = 0.3667, len = 0.8333, reach = 8.5, width = 6.5, shape = "lane", resp = "parry" },
	["98239683829908"] = { src = "Strength:Aftershock", cat = "skill_aoe", hitAt = 0.42, len = 1.1, reach = 13.0, width = 13.0, shape = "circle", resp = "parry", blockBypass = true, guardbreak = true },
	["76277202144858"] = { src = "Strength:AxeKick", cat = "skill_melee", hitAt = 0.62, len = 1.1833, reach = 10.0, width = 7.5, shape = "lane", resp = "parry", guardbreak = true },
	["137317973840654"] = { src = "Strength:BarrageSlam_Ground", cat = "skill_melee", hitAt = 0.34, len = 1.3167, reach = 11.0, width = 8.0, shape = "lane", resp = "parry", guardbreak = true, condFollowup = true, multiHits = { 0.60, 0.98 } },
	["97654122824200"] = { src = "Strength:BulletBarrage", cat = "skill_melee", hitAt = 0.46, len = 1.4667, reach = 11.0, width = 7.5, shape = "lane", resp = "parry", multiHits = { 0.62, 0.75, 0.86, 1.0 }, lowYield = true },
	["119462565345744"] = { src = "Strength:CounterKick_Strike", cat = "skill_melee", hitAt = 0.25, len = 1.2667, reach = 10.0, width = 7.5, shape = "lane", resp = "parry" },
	["109360387499163"] = { src = "Strength:CycloneSweep", cat = "skill_aoe", hitAt = 0.36, len = 4.9333, reach = 11.0, width = 11.0, shape = "circle", resp = "parry", multiHits = { 0.85, 1.35, 1.85 } },
	["99551051517442"] = { src = "Strength:DivergentFist", cat = "skill_melee", hitAt = 0.87, len = 1.7833, reach = 10.5, width = 7.5, shape = "lane", resp = "parry", gbHitIndex = 2, condFollowup = true, multiHits = { 1.20 } },
	["121789281576826"] = { src = "Strength:DropDownKick_Reach", cat = "skill_grab", hitAt = 0.167, len = 0.5167, reach = 10.5, width = 7.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["106690391433275"] = { src = "Strength:HookShot", cat = "skill_grab", hitAt = 0.38, len = 1.3713, reach = 26.0, width = 5.5, shape = "ray", resp = "dodge", blockBypass = true, isGrab = true },
	["71587061894286"] = { src = "Strength:Piledriver_Grab", cat = "skill_grab", hitAt = 0.3, len = 0.7667, reach = 9.0, width = 6.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["120959111144107"] = { src = "Strength:RendingPalm", cat = "skill_melee", hitAt = 0.98, len = 1.4, reach = 22.0, width = 8.0, shape = "lane", resp = "parry", guardbreak = true },
	["129561981541982"] = { src = "Strength:Repress_Grab", cat = "skill_grab", hitAt = 0.433, len = 0.65, reach = 9.0, width = 6.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["135303168185321"] = { src = "Strength:Suplex_Grab", cat = "skill_grab", hitAt = 0.583, len = 0.9833, reach = 9.0, width = 6.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["129269403838253"] = { src = "Strength:TripleKick", cat = "skill_melee", hitAt = 0.45, len = 1.5833, reach = 11.0, width = 7.5, shape = "lane", resp = "parry", multiHits = { 0.7, 1.24 } },
	["118770947216425"] = { src = "Strength:TurboCombo_Grab", cat = "skill_grab", hitAt = 0.34, len = 0.95, reach = 9.5, width = 6.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["121027865171941"] = { src = "Tanto:Aerial", cat = "weapon_aerial", hitAt = 0.15, len = 0.5667, reach = 8.5, width = 7.0, shape = "lane", resp = "parry" },
	["72773342431545"] = { src = "Tanto:BladeFlurry", cat = "skill_melee", hitAt = 0.083, len = 1.4833, reach = 9.5, width = 6.5, shape = "lane", resp = "parry", multiHits = { 0.233, 0.35, 0.454, 0.583, 0.683, 0.797, 0.915, 1.031 } },
	["85365041191524"] = { src = "Tanto:Critical", cat = "weapon_heavy", hitAt = 0.99, len = 1.3833, reach = 9.5, width = 6.5, shape = "lane", resp = "parry", guardbreak = true },
	["88092119912221"] = { src = "Tanto:M1_1", cat = "weapon_m1", hitAt = 0.3333, len = 0.75, reach = 7.0, width = 6.5, shape = "lane", resp = "parry" },
	["97159266591450"] = { src = "Tanto:M1_2", cat = "weapon_m1", hitAt = 0.35, len = 0.75, reach = 7.0, width = 6.5, shape = "lane", resp = "parry" },
	["129219825970806"] = { src = "Tanto:M1_3", cat = "weapon_m1", hitAt = 0.35, len = 0.75, reach = 7.0, width = 6.5, shape = "lane", resp = "parry" },
	["97871419492813"] = { src = "Tanto:M1_4", cat = "weapon_m1", hitAt = 0.3667, len = 0.75, reach = 7.0, width = 6.5, shape = "lane", resp = "parry" },
	["91054245077721"] = { src = "Tanto:RunAttack", cat = "weapon_skill", hitAt = 0.3, len = 0.9, reach = 11.5, width = 7.0, shape = "lane", resp = "parry" },
	["111715596474174"] = { src = "Tanto:ShadeStep", cat = "skill_melee", hitAt = 0.617, len = 1.1667, reach = 13.0, width = 13.0, shape = "circle", resp = "parry", blockBypass = true },
	["87354563021450"] = { src = "Tanto:ViperFang", cat = "skill_melee", hitAt = 0.667, len = 0.9167, reach = 15.0, width = 6.5, shape = "lane", resp = "parry" },
	["135819443788604"] = { src = "TenShadows_DivineDogWhite:Bite", cat = "shikigami", hitAt = 0.4, len = 1.45, reach = 11.0, width = 8.0, shape = "lane", resp = "parry" },
	["73108512174860"] = { src = "TenShadows_DivineDogWhite:Claw", cat = "shikigami", hitAt = 0.38, len = 1.15, reach = 11.0, width = 8.0, shape = "lane", resp = "parry" },
	["79138643787628"] = { src = "TenShadows_GreatSerpent:Emerge", cat = "shikigami", hitAt = 0.42, len = 1.8, reach = 7.0, width = 7.0, shape = "circle", resp = "dodge", blockBypass = true, isGrab = true },
	["74491875660286"] = { src = "TenShadows_GreatSerpent:Grab", cat = "shikigami", hitAt = 0.8, len = 3.06, reach = 12.0, width = 8.0, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["71690179335431"] = { src = "TenShadows_GreatSerpent:Strike", cat = "shikigami", hitAt = 0.8, len = 1.56, reach = 22.0, width = 9.0, shape = "lane", resp = "parry" },
	["124266843606231"] = { src = "TenShadows_Mahoraga:Combo", cat = "shikigami", hitAt = 0.47, len = 2.5, reach = 14.5, width = 10.0, shape = "lane", resp = "parry", multiHits = { 1.07, 1.73 } },
	["99880351401811"] = { src = "TenShadows_Mahoraga:Punch", cat = "shikigami", hitAt = 0.67, len = 1.5, reach = 14.5, width = 10.0, shape = "lane", resp = "parry", guardbreak = true },
	["111246535512635"] = { src = "TenShadows_Mahoraga:Slash", cat = "shikigami", hitAt = 0.63, len = 1.7, reach = 15.0, width = 10.0, shape = "lane", resp = "parry" },
	["73748227483477"] = { src = "TenShadows_MaxElephant:Spray", cat = "shikigami", hitAt = 0.85, len = 3.3, reach = 46.0, width = 16.0, shape = "cone", resp = "parry", multiHits = { 1.1, 1.35, 1.6, 1.85, 2.1, 2.35 } },
	["71947828970155"] = { src = "TenShadows_MaxElephant:Stomp", cat = "shikigami", hitAt = 1.3, len = 2.75, reach = 13.5, width = 13.5, shape = "circle", resp = "parry", guardbreak = true },
	["120213390088274"] = { src = "TenShadows_Nue:Discharge", cat = "shikigami", hitAt = 1.25, len = 2.3, reach = 17.5, width = 17.5, shape = "circle", resp = "parry" },
	["122816426994403"] = { src = "TenShadows_Nue:Dive", cat = "shikigami", hitAt = 1.12, len = 2.1, reach = 20.0, width = 11.0, shape = "cone", resp = "parry", aerialDive = true },
	["70565915183174"] = { src = "TenShadows_PiercingOx:Ram", cat = "shikigami", hitAt = 0.34, len = 1.45, reach = 18.0, width = 8.0, shape = "lane", resp = "dodge", guardbreak = true, preferLateral = true },
	["96309154337605"] = { src = "TenShadows_Rabbit:Kick", cat = "shikigami", hitAt = 0.2, len = 0.55, reach = 6.5, width = 5.5, shape = "lane", resp = "parry" },
	["82525914579892"] = { src = "TenShadows_RoundDeer:Repel", cat = "shikigami", hitAt = 1.14, len = 2.2, reach = 15.0, width = 14.0, shape = "circle", resp = "parry" },
	["89780506142823"] = { src = "TenShadows_Toad:Grab", cat = "shikigami", hitAt = 0.48, len = 1.35, reach = 20.0, width = 6.5, shape = "ray", resp = "dodge", blockBypass = true, isGrab = true },
	["92322175447312"] = { src = "TenShadows_Toad:Lash", cat = "shikigami", hitAt = 0.36, len = 1.05, reach = 20.0, width = 8.0, shape = "lane", resp = "parry" },
	["77951591304368"] = { src = "TenShadows_Toad:Spit", cat = "shikigami", hitAt = 0.4, len = 1.15, reach = 22.0, width = 8.0, shape = "lane", resp = "parry" },
	["81118066680964"] = { src = "ThousandMiles:Critical", cat = "weapon_heavy", hitAt = 0.44, len = 1.0833, reach = 21.0, width = 7.5, shape = "ray", resp = "parry", guardbreak = true, condFollowup = true, multiHits = { 0.817 } },
	["91689246956989"] = { src = "ThousandMiles:M1_1", cat = "weapon_m1", hitAt = 0.3167, len = 0.5833, reach = 9.8, width = 6.5, shape = "lane", resp = "parry" },
	["125533154447488"] = { src = "ThousandMiles:M1_2", cat = "weapon_m1", hitAt = 0.3, len = 0.5833, reach = 9.8, width = 6.5, shape = "lane", resp = "parry" },
	["101881527397162"] = { src = "ThousandMiles:M1_3", cat = "weapon_m1", hitAt = 0.3167, len = 0.5833, reach = 9.8, width = 6.5, shape = "lane", resp = "parry" },
	["132824928477057"] = { src = "ThousandMiles:M1_4", cat = "weapon_m1", hitAt = 0.2833, len = 0.5833, reach = 9.8, width = 6.5, shape = "lane", resp = "parry" },
	["121373331353410"] = { src = "Gavel:M1_1", cat = "weapon_m1", hitAt = 0.378, len = 0.67, reach = 9.0, width = 6.5, shape = "lane", resp = "parry" },
	["84764100490738"] = { src = "Gavel:M1_2", cat = "weapon_m1", hitAt = 0.356, len = 0.67, reach = 9.0, width = 6.5, shape = "lane", resp = "parry" },
	["106215025571590"] = { src = "Gavel:M1_3", cat = "weapon_m1", hitAt = 0.378, len = 0.67, reach = 9.0, width = 6.5, shape = "lane", resp = "parry" },
	["91134168872129"] = { src = "Gavel:M1_4", cat = "weapon_m1", hitAt = 0.356, len = 0.67, reach = 9.0, width = 6.5, shape = "lane", resp = "parry" },
	["75177506750807"] = { src = "Gavel:Critical", cat = "weapon_heavy", hitAt = 0.517, len = 1.3, reach = 11.0, width = 7.5, shape = "lane", resp = "parry", guardbreak = true },
	["100143195675005"] = { src = "Curse_Oculus:Pound", cat = "curse", hitAt = 1.1, len = 2.3, reach = 16.0, width = 16.0, shape = "circle", resp = "parry" },
	["74939389957038"] = { src = "Curse_Oculus:Stomp", cat = "curse", hitAt = 1.033, len = 2, reach = 14.0, width = 14.0, shape = "circle", resp = "parry" },
	["113988498931346"] = { src = "Curse_Oculus:Sweep", cat = "curse", hitAt = 0.933, len = 2.1, reach = 18.0, width = 16.0, shape = "cone", resp = "parry" },
	["138867252148684"] = { src = "Curse_Oculus:Grab", cat = "curse", hitAt = 0.833, len = 3, reach = 14.0, width = 8.0, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
	["123555454260336"] = { src = "Curse_Wish:Slam", cat = "curse", hitAt = 1, len = 2.8, reach = 13.0, width = 13.0, shape = "circle", resp = "parry" },
	["131959733520579"] = { src = "Curse_Wish:Drop", cat = "curse", hitAt = 1, len = 2, reach = 12.0, width = 12.0, shape = "circle", resp = "parry" },
	["102313950471357"] = { src = "Curse_Wish:Hop", cat = "curse", hitAt = 1, len = 1.75, reach = 9.0, width = 9.0, shape = "circle", resp = "parry" },
	["85264139010972"] = { src = "Curse_Wish:Spin", cat = "curse", hitAt = 0.5, len = 2.5, reach = 10.0, width = 10.0, shape = "circle", resp = "parry" },
}
AnimCatalog.NON_THREATS = {
	["124924534617148"] = true, ["82234268300392"] = true, ["109738321681706"] = true, ["80716234630050"] = true, ["104783582220834"] = true, ["139392092466314"] = true,
	["100269004539194"] = true, ["100530369380229"] = true, ["100534411949165"] = true, ["100545601744408"] = true, ["100612258077180"] = true, ["100717120906707"] = true,
	["100741727713421"] = true, ["101006444082186"] = true, ["101033327997463"] = true, ["101431236295481"] = true, ["101444907136166"] = true, ["101454193355298"] = true,
	["101501543709383"] = true, ["101569656826584"] = true, ["101586349445957"] = true, ["101663743397002"] = true, ["101693337994491"] = true, ["101838871126905"] = true,
	["102010880857797"] = true, ["102073752127411"] = true, ["102119050246024"] = true, ["102153179924415"] = true, ["102381642349287"] = true, ["102486710112035"] = true,
	["102760289692405"] = true, ["102761340251984"] = true, ["102858563366739"] = true, ["102885835145242"] = true, ["103070551833849"] = true, ["103074731014569"] = true,
	["103105073684347"] = true, ["103143836644784"] = true, ["103285661828663"] = true, ["103469325590665"] = true, ["103781175567840"] = true, ["103982517703822"] = true,
	["104004929153300"] = true, ["104061510562066"] = true, ["104452043726989"] = true, ["104529141151589"] = true, ["104723255450851"] = true, ["104728673857087"] = true,
	["104825492151517"] = true, ["104827472901816"] = true, ["104974811399101"] = true, ["105252886982652"] = true, ["105345488881947"] = true, ["105356269938209"] = true,
	["105672449793024"] = true, ["105686687194041"] = true, ["105746844890752"] = true, ["105813829547459"] = true, ["105813934856903"] = true, ["105925196919825"] = true,
	["106471716716626"] = true, ["106479636881492"] = true, ["106487120876757"] = true, ["106630794892563"] = true, ["106838818442866"] = true, ["107106125342968"] = true,
	["107191670783845"] = true, ["107216218322119"] = true, ["107377626852742"] = true, ["107478671298702"] = true, ["107501987671688"] = true, ["107530416764102"] = true,
	["107673700241387"] = true, ["107705219331338"] = true, ["107896533100855"] = true, ["107903817321448"] = true, ["107981609647343"] = true, ["108343748836085"] = true,
	["108484082608609"] = true, ["108530289106945"] = true, ["108664552380991"] = true, ["109166792477890"] = true, ["109331073666215"] = true, ["109554979668131"] = true,
	["109664905776123"] = true, ["109926577898680"] = true, ["109986516526267"] = true, ["110089357436898"] = true, ["110216964535412"] = true, ["110620568748549"] = true,
	["110713960309043"] = true, ["110752709489911"] = true, ["111026474913779"] = true, ["111215050014920"] = true, ["111347491143060"] = true, ["111413179977913"] = true,
	["111465124584626"] = true, ["111660256075053"] = true, ["112004300705915"] = true, ["112136198938450"] = true, ["112266621778968"] = true, ["112304446454886"] = true,
	["112485258107228"] = true, ["112962909160983"] = true, ["112973293622044"] = true, ["113097940919176"] = true, ["113345083247298"] = true, ["113500459167898"] = true,
	["113596712607663"] = true, ["113641258693581"] = true, ["113710741620518"] = true, ["114112922531206"] = true, ["114324525096011"] = true, ["114325805006744"] = true,
	["114336529450363"] = true, ["114616953127710"] = true, ["114622578232749"] = true, ["114658676516813"] = true, ["114703275072884"] = true, ["114777601636615"] = true,
	["114890595019337"] = true, ["115180932454847"] = true, ["115222539355944"] = true, ["115249161379118"] = true, ["115405946141092"] = true, ["115571350561409"] = true,
	["115733446979961"] = true, ["115733560371548"] = true, ["115818754920365"] = true, ["116041758743250"] = true, ["116071574020855"] = true, ["116123331343971"] = true,
	["116169272159352"] = true, ["116292581611588"] = true, ["116370420502282"] = true, ["116503661136017"] = true, ["116606079459552"] = true, ["116886457051553"] = true,
	["117192478466832"] = true, ["117337659451272"] = true, ["117344502741754"] = true, ["117417354064594"] = true, ["117455428109461"] = true, ["117653543856042"] = true,
	["118028966790288"] = true, ["118602772186579"] = true, ["118711501248639"] = true, ["118791030740049"] = true, ["118829269047388"] = true, ["118867591671225"] = true,
	["119105382919692"] = true, ["119122498149106"] = true, ["119155169467479"] = true, ["119220356228137"] = true, ["119258021549712"] = true, ["119348422363657"] = true,
	["119663791507656"] = true, ["119912045619505"] = true, ["120071070452239"] = true, ["120241677694880"] = true, ["120525568312195"] = true, ["120656823606496"] = true,
	["120671512402143"] = true, ["120836831197273"] = true, ["120926619536009"] = true, ["121078989048383"] = true, ["121259932574169"] = true, ["121457605202280"] = true,
	["121555916763047"] = true, ["122077815750244"] = true, ["122175515064103"] = true, ["122246199639572"] = true, ["122318016378103"] = true, ["122383869873409"] = true,
	["122429883811000"] = true, ["122953822358350"] = true, ["123137085530179"] = true, ["123234862157544"] = true, ["123382033258785"] = true, ["123508955708537"] = true,
	["123561966359605"] = true, ["123670188744693"] = true, ["123771255221900"] = true, ["123794488233872"] = true, ["123955995385106"] = true, ["124153387411425"] = true,
	["124238685578112"] = true, ["124238820736527"] = true, ["124671988741370"] = true, ["124859002196023"] = true, ["125188794974665"] = true, ["125285908187042"] = true,
	["125347999417010"] = true, ["125373647306263"] = true, ["125426156538275"] = true, ["125448510015738"] = true, ["125558079661990"] = true, ["125750702"] = true,
	["126219281007263"] = true, ["126274576250162"] = true, ["126405319055599"] = true, ["126433267428965"] = true, ["126676868661234"] = true, ["126683632716299"] = true,
	["126929719970131"] = true, ["126939571479375"] = true, ["126946112836056"] = true, ["126987553655207"] = true, ["127071821314105"] = true, ["127168349488891"] = true,
	["127182424544565"] = true, ["127207042754112"] = true, ["127237560761562"] = true, ["127511284728416"] = true, ["127608154735511"] = true, ["127628430639174"] = true,
	["127648708720168"] = true, ["127667565817701"] = true, ["128293568767146"] = true, ["128335826941842"] = true, ["128446270571514"] = true, ["128468810193450"] = true,
	["128651791660563"] = true, ["128735067433307"] = true, ["128761621812687"] = true, ["128837933928838"] = true, ["128863971810497"] = true, ["128951628905364"] = true,
	["129000457197925"] = true, ["129342698787460"] = true, ["129688440262110"] = true, ["129835446332642"] = true, ["129989669189295"] = true, ["130008976858836"] = true,
	["130368461436494"] = true, ["130370472974966"] = true, ["130371561762211"] = true, ["130385706162698"] = true, ["130436045740704"] = true, ["130554425206747"] = true,
	["130740901213258"] = true, ["130941508388943"] = true, ["131352859485424"] = true, ["131633233316490"] = true, ["131695487651885"] = true, ["131719995866421"] = true,
	["131763981073730"] = true, ["131830779061263"] = true, ["131844316470479"] = true, ["132002833779057"] = true, ["132090067070418"] = true, ["132104409803780"] = true,
	["132374813082023"] = true, ["132410199485006"] = true, ["132644771560628"] = true, ["132802777969228"] = true, ["132970770512359"] = true, ["133187200749674"] = true,
	["133252755812980"] = true, ["133473466363640"] = true, ["133479605733989"] = true, ["133571223511084"] = true, ["133812012308513"] = true, ["134348674008087"] = true,
	["134424916727567"] = true, ["134515826539619"] = true, ["134799690411107"] = true, ["134920144347293"] = true, ["135232962322373"] = true, ["135375169525786"] = true,
	["135488276340869"] = true, ["135499808834326"] = true, ["135544960723629"] = true, ["135679017108326"] = true, ["135732303674929"] = true, ["135855674216504"] = true,
	["136008768369164"] = true, ["136054454188333"] = true, ["136237015170785"] = true, ["136439712286133"] = true, ["136447817346949"] = true, ["136675542359254"] = true,
	["136965506967755"] = true, ["137063077112136"] = true, ["137074449188661"] = true, ["137436886889195"] = true, ["137549113244819"] = true, ["137618445661686"] = true,
	["137788053448623"] = true, ["137859586778281"] = true, ["137906063282057"] = true, ["137921134947301"] = true, ["138100703653625"] = true, ["138118622688747"] = true,
	["138142931184608"] = true, ["138191653830525"] = true, ["138454587869751"] = true, ["138490788522311"] = true, ["138638362222561"] = true, ["138784663964585"] = true,
	["138794555133769"] = true, ["138958340369198"] = true, ["139094537790782"] = true, ["139205563225219"] = true, ["139272583632242"] = true, ["139368683892643"] = true,
	["139503710086460"] = true, ["139532254568755"] = true, ["139700320235631"] = true, ["140082182252230"] = true, ["140243150264077"] = true, ["140419329377074"] = true,
	["140613693876129"] = true, ["140721789789132"] = true, ["178130996"] = true, ["180435571"] = true, ["180435792"] = true, ["180436334"] = true,
	["182393478"] = true, ["70407922858251"] = true, ["70410213927914"] = true, ["70426971874495"] = true, ["70727795236169"] = true, ["70757391216916"] = true,
	["70769960383235"] = true, ["71175833835228"] = true, ["71434476256019"] = true, ["71471008090973"] = true, ["71597558449829"] = true, ["71658344728201"] = true,
	["71920311799966"] = true, ["72127080749532"] = true, ["72130815124433"] = true, ["72149313900643"] = true, ["72414414771613"] = true, ["72434655131118"] = true,
	["72451567385152"] = true, ["72567858413968"] = true, ["72658989817106"] = true, ["72679704918800"] = true, ["72884106332819"] = true, ["73327517881347"] = true,
	["73391271493495"] = true, ["73408097308194"] = true, ["73528631045107"] = true, ["73556261803582"] = true, ["73661528883126"] = true, ["73723561001670"] = true,
	["73801069401066"] = true, ["73850143904115"] = true, ["73907750769680"] = true, ["74219597315786"] = true, ["74314323554597"] = true, ["74390020801157"] = true,
	["74746847024017"] = true, ["74766512385588"] = true, ["74835347633773"] = true, ["75225935296436"] = true, ["75243844544764"] = true, ["75274311223418"] = true,
	["75331713361605"] = true, ["75445622060747"] = true, ["75765098568510"] = true, ["75876393616546"] = true, ["75888844346788"] = true, ["76018646038602"] = true,
	["76143040746420"] = true, ["76237752167611"] = true, ["76486070865896"] = true, ["76522996093114"] = true, ["76636080114011"] = true, ["77166948730993"] = true,
	["77199095980086"] = true, ["77247280381848"] = true, ["77311107577518"] = true, ["77396126484638"] = true, ["77732522953273"] = true, ["77752578653392"] = true,
	["77986657990940"] = true, ["78060339431733"] = true, ["78077552217835"] = true, ["78143091779610"] = true, ["78321845578481"] = true, ["78438174384512"] = true,
	["78500234289424"] = true, ["78542892554104"] = true, ["78545768859673"] = true, ["78559498552337"] = true, ["78658936538268"] = true, ["78714117144630"] = true,
	["78779296338944"] = true, ["78789755698468"] = true, ["78808100073041"] = true, ["78992265832806"] = true, ["79047253754946"] = true, ["79242670891192"] = true,
	["79247633024566"] = true, ["79256709188535"] = true, ["79635741886060"] = true, ["79697924337517"] = true, ["79812812099470"] = true, ["79990722337000"] = true,
	["80022839770862"] = true, ["80038282231457"] = true, ["80094788158867"] = true, ["80452368756792"] = true, ["80567499086562"] = true, ["80662325634132"] = true,
	["80711178094164"] = true, ["80718576745439"] = true, ["80837918324341"] = true, ["80867825335132"] = true, ["81075355238440"] = true, ["81500908540160"] = true,
	["81577373761077"] = true, ["81613384119927"] = true, ["81719532648454"] = true, ["81923692725296"] = true, ["81966985453439"] = true, ["82051671325992"] = true,
	["82249833181529"] = true, ["82258550948777"] = true, ["82294863521911"] = true, ["82316516945211"] = true, ["82320347569738"] = true, ["82320422270247"] = true,
	["82415332624459"] = true, ["82416919218535"] = true, ["82443936081813"] = true, ["82954847495000"] = true, ["82976539199649"] = true, ["83056247231203"] = true,
	["83209451666259"] = true, ["83231657657097"] = true, ["83345429457978"] = true, ["83353006459813"] = true, ["83357116295868"] = true, ["83405281911211"] = true,
	["83504401287283"] = true, ["83608383353481"] = true, ["83636799883997"] = true, ["84018839832389"] = true, ["84021366917658"] = true, ["84057834271944"] = true,
	["84560647004307"] = true, ["84650850068128"] = true, ["84670561623019"] = true, ["84795287566677"] = true, ["84915786353783"] = true, ["85185256959860"] = true,
	["85370473295003"] = true, ["85392798504124"] = true, ["85465448669222"] = true, ["85508361090568"] = true, ["85645665047200"] = true, ["85788109353002"] = true,
	["85848388989248"] = true, ["85972965094060"] = true, ["86128271270418"] = true, ["86167128700257"] = true, ["86658178559568"] = true, ["86768044063096"] = true,
	["87018022141338"] = true, ["87038462737423"] = true, ["87128851582502"] = true, ["87181873073057"] = true, ["87207182509972"] = true, ["87259159251266"] = true,
	["87401951263825"] = true, ["87445390975509"] = true, ["87509608990378"] = true, ["87520473906888"] = true, ["87530198701970"] = true, ["87645178163680"] = true,
	["87663477397524"] = true, ["87787377176428"] = true, ["87805866001437"] = true, ["87854309430673"] = true, ["87888222994154"] = true, ["87897455609582"] = true,
	["87995152547345"] = true, ["88096542524116"] = true, ["88116609123540"] = true, ["88219957745868"] = true, ["88329405016931"] = true, ["88396214391803"] = true,
	["88562662108424"] = true, ["88820057906509"] = true, ["88868547401704"] = true, ["88870234530372"] = true, ["88957272031510"] = true, ["89220896737959"] = true,
	["89280642693589"] = true, ["89531245786112"] = true, ["89561803045470"] = true, ["89671969982463"] = true, ["89684382666790"] = true, ["89769684629820"] = true,
	["89989105577386"] = true, ["89996450440907"] = true, ["90534581707621"] = true, ["90558356296323"] = true, ["90727788904801"] = true, ["90738854069202"] = true,
	["90835234425225"] = true, ["90860672242410"] = true, ["90971471295897"] = true, ["91042732977904"] = true, ["91122606180297"] = true, ["91190600675220"] = true,
	["91244772088209"] = true, ["91496046644265"] = true, ["91669435205395"] = true, ["91811454074427"] = true, ["91901887583151"] = true, ["91951709799688"] = true,
	["92030556390567"] = true, ["92137835403796"] = true, ["92193341192402"] = true, ["92430818587899"] = true, ["92536123997056"] = true, ["92587040819267"] = true,
	["92725747927087"] = true, ["92845024752827"] = true, ["93182199592574"] = true, ["93195892213126"] = true, ["93198963426429"] = true, ["93267439774789"] = true,
	["93387942142722"] = true, ["93677277462544"] = true, ["94049653739502"] = true, ["94124478577365"] = true, ["94152850543407"] = true, ["94493950038319"] = true,
	["94714333204722"] = true, ["94728672887478"] = true, ["94878328909543"] = true, ["95145679768681"] = true, ["95451885340933"] = true, ["95533173964177"] = true,
	["95559005452659"] = true, ["95808532067360"] = true, ["95812051825153"] = true, ["95844985875810"] = true, ["96148175453639"] = true, ["96187811849117"] = true,
	["96224085020011"] = true, ["96370851696401"] = true, ["96517919829074"] = true, ["96633256762545"] = true, ["97024067286271"] = true, ["97053945072874"] = true,
	["97055603548285"] = true, ["97067259303164"] = true, ["97142409473056"] = true, ["97210036475701"] = true, ["97224979063538"] = true, ["97412861307652"] = true,
	["97735399890563"] = true, ["97798826567533"] = true, ["97915014095554"] = true, ["97945566647681"] = true, ["98121277123313"] = true, ["98148120499526"] = true,
	["98255353956174"] = true, ["98331428617514"] = true, ["98489548837779"] = true, ["98544795997236"] = true, ["98561405445607"] = true, ["98708007021294"] = true,
	["98834975462297"] = true, ["98852706971446"] = true, ["98854823656789"] = true, ["99099237199931"] = true, ["99208209344131"] = true, ["99250154253323"] = true,
	["99328007375744"] = true, ["99338593010325"] = true, ["99457644625425"] = true, ["99512108767369"] = true, ["99740522706102"] = true,
	["100083610002239"] = true, ["100540167691447"] = true, ["105010725251647"] = true, ["105750062509293"] = true, ["106388094769166"] = true, ["107759469951937"] = true,
	["108501015768143"] = true, ["109731832625953"] = true, ["110850308156884"] = true, ["111490161903636"] = true, ["112029124730990"] = true, ["113051644627179"] = true,
	["113562151948939"] = true, ["113926947188806"] = true, ["114956147070181"] = true, ["115083036187409"] = true, ["115328204198008"] = true, ["116873345223369"] = true,
	["118960220255498"] = true, ["119006081929895"] = true, ["119202177131675"] = true, ["119438175767147"] = true, ["121497384088837"] = true, ["121517086959173"] = true,
	["122434178356447"] = true, ["125526854698884"] = true, ["126365694746161"] = true, ["126522348751643"] = true, ["128242221411264"] = true, ["128743869311316"] = true,
	["132837560256816"] = true, ["135549493356426"] = true, ["136710432141612"] = true, ["136727729014108"] = true, ["137510011484127"] = true, ["138212997089966"] = true,
	["138410454079438"] = true, ["139866748085059"] = true, ["70421053379747"] = true, ["70805508401414"] = true, ["74589330870720"] = true, ["76265454944795"] = true,
	["76667579037819"] = true, ["78058629067549"] = true, ["79664273660601"] = true, ["79846558123535"] = true, ["81156685152203"] = true, ["82364541615484"] = true,
	["83394922102192"] = true, ["83441354683902"] = true, ["84290153879298"] = true, ["86249951541234"] = true, ["86322674677087"] = true, ["86892051422140"] = true,
	["87262303543614"] = true, ["88953590447216"] = true, ["90493585988504"] = true, ["91789939051904"] = true, ["92535308864260"] = true, ["93438116931809"] = true,
	["94295958054473"] = true, ["94590125601488"] = true, ["95188068232202"] = true, ["96251168002393"] = true, ["96984163637634"] = true,
}
do (function()
	local ClientCtx = ClientCtx or rawget(_G, "__ClientCtxNS")
	local CONFIG = {
		script = "Calamity",
		folder = "Fluffy/Calamity",
		endpoint = "https://fluffy-diagnostics.bevanalqa.workers.dev",
	}
	local Diag = { enabled = true, sent = 0, failed = 0, pending = 0 }
	ClientCtx.Diag = Diag
	local Players, HttpService = game:GetService("Players"), game:GetService("HttpService")
	local RunService, UserInputService = game:GetService("RunService"), game:GetService("UserInputService")
	local LocalPlayer = Players.LocalPlayer
	local alive = ClientCtx.isAliveEpoch or ClientCtx.isAlive
	local EVERY, CHECKPOINT, MAX_EVENTS, MAX_BYTES, KEEP_FILES, KEEP_UNSENT, PER_SECOND = 120, 30, 1500, 1800000, 30, 20, 40
	local function allow(rates, name, now, limit)
		local rate = rates[name]
		if not rate or now - rate.at >= 1 then
			rates[name] = { at = now, count = 1 }
			return true
		end
		rate.count = rate.count + 1
		return rate.count <= limit
	end
	local function multipart(boundary, message, filename, content)
		return table.concat({
			"--" .. boundary,
			"Content-Disposition: form-data; name=\"payload_json\"",
			"Content-Type: application/json",
			"",
			message,
			"--" .. boundary,
			"Content-Disposition: form-data; name=\"files[0]\"; filename=\"" .. filename .. "\"",
			"Content-Type: application/json",
			"",
			content,
			"--" .. boundary .. "--",
			"",
		}, "\r\n")
	end
	local function mask(text, names, shown)
		if shown[text] then return "player" end
		return (text:gsub("[%w_]+", names))
	end
	local function tidy(value, depth, names, shown)
		local kind = type(value)
		if kind == "number" then
			if value ~= value or value == math.huge or value == -math.huge then return nil end
			return math.floor(value * 1000 + 0.5) / 1000
		end
		if kind == "boolean" then return value end
		if kind == "string" then
			if not utf8.len(value) then value = value:gsub("[\128-\255]", "?") end
			if #value > 600 then value = value:sub(1, 600):gsub("[\128-\255]+$", "") end
			return names and mask(value, names, shown) or value
		end
		if kind ~= "table" then return value ~= nil and tostring(value) or nil end
		depth = (depth or 0) + 1
		if depth > 9 then return "..." end
		local count, out = 0, {}
		for _ in pairs(value) do count = count + 1 end
		local list = count == #value
		for k, v in pairs(value) do
			if not list then
				k = tostring(k)
				if names then k = mask(k, names, shown) end
			end
			out[k] = tidy(v, depth, names, shown)
		end
		return out
	end
	local buffer, bytes, dropped, suppressed, part, worth, dirty = {}, 0, 0, 0, 0, false, false
	local spent = 0
	local rates, tallies, inFlight = {}, {}, {}
	local session = HttpService:GenerateGUID(false):sub(1, 8)
	local started = os.clock()
	local send = request or http_request
	local prefs = CONFIG.folder .. "/diagnostics.json"
	pcall(function() Diag.enabled = HttpService:JSONDecode(readfile(prefs)).off ~= true end)
	Diag.hasEndpoint = CONFIG.endpoint:find("^https://") ~= nil
	local names, shown = {}, {}
	local function anonymous(player)
		if player == LocalPlayer then return end
		names[player.Name], names[tostring(player.UserId)], shown[player.DisplayName] = "player", "player", true
	end
	for _, player in ipairs(Players:GetPlayers()) do anonymous(player) end
	ClientCtx.regConn(Players.PlayerAdded:Connect(anonymous))
	shown[LocalPlayer.DisplayName] = nil
	local dir, outbox = CONFIG.folder .. "/diag", CONFIG.folder .. "/outbox"
	local canFile = type(writefile) == "function" and type(makefolder) == "function" and type(isfolder) == "function"
	local canList = canFile and type(listfiles) == "function" and type(delfile) == "function" and type(isfile) == "function"
	local function files(folder)
		local list = {}
		if canList and isfolder(folder) then
			for _, path in ipairs(listfiles(folder)) do
				local name = tostring(path):match("[^/\\]+$")
				if name then list[#list + 1] = name end
			end
		end
		table.sort(list)
		return list
	end
	local function remove(folder, name)
		if canList and isfile(folder .. "/" .. name) then delfile(folder .. "/" .. name) end
	end
	local function keep(folder, name, content, limit)
		if not canFile then return end
		pcall(function()
			if not isfolder("Fluffy") then makefolder("Fluffy") end
			if not isfolder(CONFIG.folder) then makefolder(CONFIG.folder) end
			if not isfolder(folder) then makefolder(folder) end
			writefile(folder .. "/" .. name, content)
			local list = files(folder)
			for i = 1, #list - limit do remove(folder, list[i]) end
		end)
	end
	local function header(number)
		local executor
		if type(identifyexecutor) == "function" then pcall(function() executor = identifyexecutor() end) end
		local camera = workspace.CurrentCamera
		return {
			script = CONFIG.script, version = ClientCtx.Version, session = session, part = number,
			user = { name = LocalPlayer.Name, display = LocalPlayer.DisplayName, id = LocalPlayer.UserId, age = LocalPlayer.AccountAge },
			executor = executor, universe = game.GameId, place = game.PlaceId, placeVersion = game.PlaceVersion,
			touch = UserInputService.TouchEnabled, keyboard = UserInputService.KeyboardEnabled,
			viewport = camera and { camera.ViewportSize.X, camera.ViewportSize.Y },
			utc = os.date("!%Y-%m-%dT%H:%M:%SZ"), uptime = os.clock() - started,
		}
	end
	local function encode(number)
		local ok, head = pcall(HttpService.JSONEncode, HttpService, tidy(header(number)))
		if not ok then Diag.lastError = tostring(head) return nil end
		return ('{"header":%s,"dropped":%d,"suppressed":%d,"events":[%s]}'):format(head, dropped, suppressed, table.concat(buffer, ","))
	end
	function Diag.log(event, data, important)
		if not Diag.enabled or ClientCtx.Unloaded then return end
		local now = os.clock()
		if not allow(rates, event, now, PER_SECOND) then suppressed += 1 return end
		data = data or {}
		data.e, data.t = event, now - started
		local ok, text = pcall(function() return HttpService:JSONEncode(tidy(data, 0, names, shown)) end)
		if ok then
			bytes += #text + 1
			buffer[#buffer + 1] = text
			if #buffer > MAX_EVENTS or bytes > MAX_BYTES then
				local gone = math.max(#buffer // 10, 1)
				for i = 1, gone do bytes -= #buffer[i] + 1 end
				buffer = table.move(buffer, gone + 1, #buffer, 1, table.create(#buffer - gone))
				dropped += gone
			end
			Diag.pending, dirty = #buffer, true
			if important then worth = true end
		else
			Diag.lastError = tostring(text)
		end
		spent += os.clock() - now
	end
	function Diag.tally(name, amount)
		tallies[name] = (tallies[name] or 0) + (amount or 1)
	end
	local function post(name, content, note)
		if not Diag.hasEndpoint or not send or inFlight[name] then return end
		inFlight[name] = true
		local boundary = "fluffy" .. session .. tostring(math.random(1000, 9999))
		local message = HttpService:JSONEncode({
			content = ("%s v%s, %s (%d), %s"):format(CONFIG.script, ClientCtx.Version, LocalPlayer.Name, LocalPlayer.UserId, note),
		})
		task.spawn(function()
			local ok, reply = pcall(send, {
				Url = CONFIG.endpoint, Method = "POST",
				Headers = { ["Content-Type"] = "multipart/form-data; boundary=" .. boundary },
				Body = multipart(boundary, message, CONFIG.script .. "_" .. LocalPlayer.Name .. "_" .. name, content),
			})
			local status = ok and type(reply) == "table" and tonumber(reply.StatusCode) or 0
			inFlight[name] = nil
			if status >= 200 and status < 300 then
				Diag.sent += 1
				pcall(remove, outbox, name)
			else
				Diag.failed += 1
			end
		end)
	end
	local function resend()
		if not Diag.enabled or not Diag.hasEndpoint or not canList or type(readfile) ~= "function" then return end
		local tried = 0
		for _, name in ipairs(files(outbox)) do
			if tried >= 2 then return end
			if not inFlight[name] and not name:find(session, 1, true) then
				tried += 1
				local ok, content = pcall(readfile, outbox .. "/" .. name)
				if ok and content then post(name, content, "resent") end
			end
		end
	end
	function Diag.flush()
		if not Diag.enabled or #buffer == 0 or not worth then return end
		part += 1
		local content = encode(part)
		if not content then return end
		local events = #buffer
		buffer, bytes, dropped, suppressed, worth, dirty, Diag.pending = {}, 0, 0, 0, false, false, 0
		local name = ("%s_%s_%03d.json"):format(os.date("!%Y%m%d-%H%M%S"), session, part)
		keep(dir, name, content, KEEP_FILES)
		if Diag.hasEndpoint then
			keep(outbox, name, content, KEEP_UNSENT)
			post(name, content, events .. " events")
		end
		pcall(remove, outbox, "partial_" .. session .. ".json")
	end
	local function checkpoint()
		if not Diag.enabled or not Diag.hasEndpoint or not dirty or not worth then return end
		dirty = false
		local content = encode(part + 1)
		if content then keep(outbox, "partial_" .. session .. ".json", content, KEEP_UNSENT) end
	end
	function Diag.setEnabled(on)
		Diag.enabled = on
		if not on then
			buffer, bytes, worth, dirty, Diag.pending = {}, 0, false, false, 0
			pcall(function() for _, name in ipairs(files(outbox)) do remove(outbox, name) end end)
		end
		pcall(function()
			if not isfolder("Fluffy") then makefolder("Fluffy") end
			if not isfolder(CONFIG.folder) then makefolder(CONFIG.folder) end
			writefile(prefs, HttpService:JSONEncode({ off = not on }))
		end)
	end
	function Diag.describe()
		if not Diag.enabled then return "Diagnostics off" end
		if not Diag.hasEndpoint then return ("Saved on this device, %d waiting"):format(Diag.pending) end
		return ("Sent %d, failed %d, %d waiting"):format(Diag.sent, Diag.failed, Diag.pending)
	end
	local reported = {}
	function Diag.error(where, text)
		text = tostring(text)
		if reported[where] == text then return end
		reported[where] = text
		Diag.log("error", { where = tostring(where), text = text }, true)
	end
	local function every(seconds, fn)
		ClientCtx.regTask(task.spawn(function()
			while alive() do
				task.wait(seconds)
				if not alive() then return end
				local ok, err = pcall(fn)
				if not ok then Diag.lastError = tostring(err) end
			end
		end))
	end
	function Diag.show(label)
		every(5, function()
			local text = Diag.describe()
			if label.Text ~= text then label:SetText(text) end
		end)
	end
	local frames, total, worst = 0, 0, 0
	ClientCtx.regConn(RunService.Heartbeat:Connect(function(dt)
		frames, total, worst = frames + 1, total + dt, math.max(worst, dt)
	end))
	local function ping()
		local ok, value = pcall(function() return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue() end)
		return ok and value or nil
	end
	local RADIUS, MAX_ATTACKERS, MAX_CLIPS, FLAT = 45, 6, 4, Vector3.new(1, 0, 1)
	local quiet = { [Enum.AnimationPriority.Core] = true, [Enum.AnimationPriority.Idle] = true, [Enum.AnimationPriority.Movement] = true }
	local cards, lastSample, lastLook, lastPress, lastHit, minGap = {}, -10, -10, nil, -10, 0.05
	local function sincePress(now) return lastPress and now - lastPress end
	local function card(id, track)
		local found = cards[id]
		if found then return found end
		local ok, entry = pcall(function() return ClientCtx.catalogEntry and ClientCtx.catalogEntry(id) end)
		found = { hits = {} }
		if ok and type(entry) == "table" then
			found.known = { hitAt = entry.hitAt, multiHits = entry.multiHits, reach = entry.reach, width = entry.width, shape = entry.shape, name = entry.name or entry.src }
			found.hits[1] = entry.hitAt
			for _, at in ipairs(entry.multiHits or {}) do found.hits[#found.hits + 1] = at end
		elseif ok then
			found.known = entry
		end
		cards[id] = found
		Diag.log("clip", { id = id, name = track.Animation:GetFullName(), len = track.Length, looped = track.Looped, priority = track.Priority.Name, known = found.known })
		return found
	end
	local trails = setmetatable({}, { __mode = "k" })
	local function clips(animator)
		local loud, soft = {}, {}
		for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
			local id = track.WeightCurrent > 0.05 and track.Animation and tostring(track.Animation.AnimationId):match("%d+")
			if id then
				local list = (quiet[track.Priority] or track.Looped) and soft or loud
				if #list < MAX_CLIPS then
					list[#list + 1] = { id = id, at = track.TimePosition, speed = track.Speed, len = track.Length, known = card(id, track).known, trail = trails[track] }
				end
			end
		end
		return #loud > 0 and loud or soft, #loud > 0
	end
	local near, nearAt = {}, -10
	local homes = setmetatable({}, { __mode = "k" })
	local function attackers(root)
		if os.clock() - nearAt < (os.clock() - lastSample < 12 and 0.5 or 2) then return near end
		nearAt = os.clock()
		local params = OverlapParams.new()
		params.FilterType, params.FilterDescendantsInstances, params.MaxParts = Enum.RaycastFilterType.Exclude, { LocalPlayer.Character }, 400
		local seen, list = {}, {}
		local function add(model)
			seen[model] = true
			local body = model:IsA("Model") and (model:FindFirstChildOfClass("Humanoid") or model:FindFirstChildOfClass("AnimationController"))
			if not body or model.Name == LocalPlayer.Name then return false end
			local animator, base = body:FindFirstChildOfClass("Animator"), model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
			if animator and base and #list < 24 then
				list[#list + 1] = { who = Players:GetPlayerFromCharacter(model) and "player" or model.Name, model = model, body = body, animator = animator, base = base, scale = model:GetScale(), size = base.Size }
				homes[model.Parent] = true
			end
			return true
		end
		for _, part in ipairs(workspace:GetPartBoundsInRadius(root.Position, RADIUS, params)) do
			local model = part.Parent
			while model and model ~= workspace and not seen[model] do
				if add(model) then break end
				model = model.Parent
			end
		end
		homes[LocalPlayer.Character.Parent] = true
		for home in pairs(homes) do
			local members = home:GetChildren()
			for _, member in ipairs(#members <= 300 and members or {}) do
				local base = member:IsA("Model") and member ~= LocalPlayer.Character and (member:FindFirstChild("HumanoidRootPart") or member.PrimaryPart)
				if base and (base.Position - root.Position).Magnitude < RADIUS then
					if not seen[member] then add(member) end
					for _, inner in ipairs(member:GetDescendants()) do
						if inner:IsA("Model") and not seen[inner] then add(inner) end
					end
				end
			end
		end
		near = list
		return near
	end
	local PHASE = { "phase", "stage", "enrag", "rage", "awaken", "mode", "form" }
	local function condition(foe)
		if not foe.model then return nil end
		local out = {}
		if foe.body:IsA("Humanoid") and foe.body.MaxHealth > 0 then out.hp = foe.body.Health / foe.body.MaxHealth end
		if foe.who ~= "player" then
			local boss = foe.model:GetAttribute("Boss") or foe.model:GetAttribute("BossId")
			if type(boss) == "string" then out.boss = boss end
		end
		for name, value in pairs(foe.model:GetAttributes()) do
			local lower = name:lower()
			for _, word in ipairs(PHASE) do
				if lower:find(word, 1, true) and type(value) ~= "table" then out[name] = value break end
			end
		end
		return out
	end
	local function space(foe, root)
		local base = foe.base
		local at, apart = base.CFrame:PointToObjectSpace(root.Position), (base.Position - root.Position) * FLAT
		local drift = base.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity - base.AssemblyLinearVelocity)
		return {
			who = foe.who, scale = foe.scale, size = foe.size, dist = at.Magnitude, ahead = -at.Z, side = at.X, up = at.Y,
			driftAhead = -drift.Z, driftSide = drift.X,
			facing = apart.Magnitude > 0.1 and math.deg(math.acos(math.clamp((root.CFrame.LookVector * FLAT).Unit:Dot(apart.Unit), -1, 1))) or 0,
		}
	end
	local function suspects(root)
		local params = OverlapParams.new()
		params.FilterType, params.FilterDescendantsInstances, params.MaxParts = Enum.RaycastFilterType.Exclude, { LocalPlayer.Character }, 150
		local list = {}
		for _, part in ipairs(workspace:GetPartBoundsInRadius(root.Position, 14, params)) do
			local speed = part.AssemblyLinearVelocity.Magnitude
			if (speed > 5 or not part.CanCollide) and #list < 6 and part.Size.Magnitude < 200 then
				list[#list + 1] = { name = part:GetFullName(), size = part.Size, dist = (part.Position - root.Position).Magnitude, speed = speed, anchored = part.Anchored }
			end
		end
		return list
	end
	local function ourRoot()
		local char = LocalPlayer.Character
		return char and char:FindFirstChild("HumanoidRootPart")
	end
	function Diag.sample(outcome, extra)
		local now = os.clock()
		if not Diag.enabled or now - lastSample < minGap then return end
		if outcome == "hit" then
			if now - lastHit < 0.15 then return end
			lastHit = now
		end
		lastSample = now
		local ok, err = pcall(function()
			local root = ourRoot()
			if not root then return end
			local list = {}
			for _, foe in ipairs(attackers(root)) do
				if foe.base.Parent and foe.animator.Parent then
					local one = space(foe, root)
					one.clips, one.attacking = clips(foe.animator)
					one.state = condition(foe)
					list[#list + 1] = one
				end
			end
			table.sort(list, function(a, b)
				if a.attacking ~= b.attacking then return a.attacking end
				return a.dist < b.dist
			end)
			for i = #list, MAX_ATTACKERS + 1, -1 do list[i] = nil end
			local record = { outcome = outcome, attackers = list, ping = ping(), size = root.Size, sincePress = sincePress(now) }
			if outcome == "hit" and not (list[1] and list[1].attacking) then record.parts = suspects(root) end
			for key, value in pairs(extra or {}) do record[key] = value end
			Diag.log("sample", record, true)
		end)
		if not ok then Diag.lastError = tostring(err) end
		spent += os.clock() - now
	end
	local waiting, lastClip = {}, setmetatable({}, { __mode = "k" })
	local function inside(known, one)
		if type(known) ~= "table" or not known.reach then return nil end
		if one.dist > known.reach + 1 then return false end
		return known.shape == "circle" or one.ahead > -1 and math.abs(one.side) <= (known.width or known.reach) / 2 + 1
	end
	local function follow(foe, track, id, root, now)
		local about, at, trail = card(id, track), track.TimePosition, trails[track]
		if not trail or at < trail.last - 0.05 then
			local before = lastClip[foe.animator]
			trail = { id = id, who = foe.who, last = at, began = now - at / math.max(track.Speed, 0.05), held = 0, path = {}, slow = track.Speed, fast = track.Speed, after = before and now - before.when < 2 and before.id or nil }
			trails[track], lastClip[foe.animator] = trail, { id = id, when = now }
		end
		if trail.seen and at - trail.last < (now - trail.seen) * 0.1 then trail.held += now - trail.seen end
		trail.took = now - trail.began
		local one = space(foe, root)
		local within = inside(about.known, one)
		if not trail.cast then trail.cast = { at = at, dist = one.dist, ahead = one.ahead, side = one.side, inside = within } end
		if within and not trail.within then trail.entered = at elseif trail.within and within == false then trail.left = at end
		trail.within, trail.slow, trail.fast = within, math.min(trail.slow, track.Speed), math.max(trail.fast, track.Speed)
		if #trail.path < 24 and at - (trail.path[#trail.path - 2] or -1) >= 0.1 then
			trail.path[#trail.path + 1], trail.path[#trail.path + 2], trail.path[#trail.path + 3] = at, one.ahead, one.side
		end
		for n, hit in ipairs(about.hits) do
			if trail.last < hit and at >= hit and at - hit < 0.15 and #waiting < 12 then
				one.id, one.at, one.hit, one.seenAt, one.sincePress, one.inside = id, at, n, now, sincePress(now), within
				waiting[#waiting + 1] = one
			end
		end
		trail.last, trail.seen = at, now
	end
	local running = {}
	local function look()
		local now = os.clock()
		if not Diag.enabled or now - lastLook < minGap * 0.9 then return end
		lastLook = now
		local root = ourRoot()
		if not root then return end
		for i = #waiting, 1, -1 do
			local one = waiting[i]
			if math.abs(lastSample - one.seenAt) < 0.35 then table.remove(waiting, i)
			elseif now - one.seenAt > 0.35 then
				table.remove(waiting, i)
				one.seenAt = nil
				Diag.log("clear", one)
			end
		end
		for track, trail in pairs(running) do
			if now - trail.seen > 0.12 then
				running[track] = nil
				local first = cards[trail.id] and cards[trail.id].hits[1]
				if first and trail.last < first - 0.06 and not track.IsPlaying then
					Diag.log("cut", { id = trail.id, who = trail.who, at = trail.last, hit = first, cast = trail.cast })
				end
			end
		end
		for _, foe in ipairs(attackers(root)) do
			if foe.base.Parent and foe.animator.Parent and (foe.base.Position - root.Position).Magnitude < RADIUS then
				for _, track in ipairs(foe.animator:GetPlayingAnimationTracks()) do
					local id = not quiet[track.Priority] and not track.Looped and track.Animation and tostring(track.Animation.AnimationId):match("%d+")
					if id and cards[id] and cards[id].known == "NON_THREATS" then id = nil end
					if id then
						follow(foe, track, id, root, now)
						running[track] = trails[track]
					end
				end
			end
		end
	end
	function Diag.pressed()
		lastPress = os.clock()
	end
	local DEFENDED = { PARRY = "parry", PERFECT_PARRY = "parry", PERFECT_BLOCK = "parry", BLOCK = "block", PERFECT_DODGE = "dodge", EVADE = "dodge",
		HIT = "hit", UNHANDLED_HIT = "hit", GUARD_BREAK = "hit", GUARDBREAK = "hit" }
	function Diag.verdict(name)
		name = tostring(name)
		if name:sub(1, 4) == "DEF_" then Diag.pressed() end
		if DEFENDED[name] then Diag.sample(DEFENDED[name]) end
	end
	local function watch(char)
		local hum = char:WaitForChild("Humanoid", 10)
		if not hum or not alive() then return end
		local health = hum.Health
		ClientCtx.regConn(hum.HealthChanged:Connect(function(new)
			local lost = health - new
			health = new
			if lost > math.max(hum.MaxHealth * 0.015, 1) then Diag.sample("hit", { lost = lost, left = new, max = hum.MaxHealth }) end
		end))
	end
	if LocalPlayer.Character then task.spawn(watch, LocalPlayer.Character) end
	ClientCtx.regConn(LocalPlayer.CharacterAdded:Connect(watch))
	every(15, function()
		if frames > 0 and total > 0 then
			local share = spent / total
			minGap = share > 0.01 and math.min(minGap * 2, 1) or math.max(minGap / 2, 0.05)
			local record = { fps = frames / total, worstMs = worst * 1000, ping = ping(), combatRtt = tonumber(LocalPlayer:GetAttribute("CombatRTT")), loggerMs = spent * 1000, loggerPct = share * 100 }
			spent = 0
			if next(tallies) then record.tallies, tallies = tallies, {} end
			Diag.log("env", record)
			frames, total, worst = 0, 0, 0
		end
		for name, text in pairs(ClientCtx.errors or {}) do Diag.error(name, text) end
	end)
	every(0.05, function()
		local from = os.clock()
		look()
		spent += os.clock() - from
	end)
	every(CHECKPOINT, checkpoint)
	every(EVERY, function()
		Diag.flush()
		resend()
	end)
	task.delay(8, function() if alive() then pcall(resend) end end)
	ClientCtx.regConn(LocalPlayer.OnTeleport:Connect(function() Diag.flush() end))
	ClientCtx.regCleanup(Diag.flush)
end)() end
local ReplicatorCatalog = {}
ClientCtx.ReplicatorCatalog = ReplicatorCatalog
do
	ReplicatorCatalog.SPECS = {
		["Combat/Feint"]        = { kind = "feint" },
		["Combat/Parry"]        = { kind = "outcome", outcome = "PARRY" },
		["Combat/GuardFX"]      = { kind = "outcome", outcome = "GUARD_FX" },
		["Combat/PerfectDodge"] = { kind = "outcome", outcome = "PERFECT_DODGE" },
		["Combat/Hits"]         = { kind = "outcome", outcome = "HIT" },
		["Combat/SpearPierce"]  = { kind = "ignore" },
		["Combat/BeamClash"]    = { kind = "ignore" },
		["Combat/Indicator"]    = { kind = "indicator", critDelay = 0.36, normalDelay = 0.27, critReach = 12.0, normalReach = 9.0 },
		["Combat/ChargedPunch"] = {
			kind = "melee_tele", src = "Combat:ChargedPunch",
			branches = {
				Charge  = { kind = "ignore" },
				Ready   = { kind = "melee_tele", delay = 0.27,
					 reach = 10.0, width = 7.5, shape = "lane", resp = "parry" },
				Release = { kind = "melee_tele", delay = 0.30, diveSpeed = 90, reach = 22.0, width = 7.5, shape = "lane", resp = "parry" },
				End     = { kind = "cancel" },
				Hit     = { kind = "cancel" },
			},
		},
		["Combat/AirCombo"] = {
			kind = "melee_tele", src = "Combat:AirCombo",
			branches = {
				Kick   = { kind = "melee_tele", delay = 0.24, reach = 14.0, width = 7.5, shape = "lane", resp = "parry", aerialDive = true },
				Spike  = { kind = "melee_tele", delay = 0.22, reach = 16.0, width = 8.0, shape = "lane", resp = "parry", guardbreak = true, aerialDive = true },
				Launch = { kind = "ignore" },
				Follow = { kind = "ignore" },
				Dash   = { kind = "ignore" },
				Land   = { kind = "cancel" },
				End    = { kind = "cancel" },
			},
		},
		["Weapons/Bow/Target"] = {
			kind = "lockon", src = "Bow:AimLock", defaultTime = 0.25, range = 210, radius = 4.5, resp = "parry",
			flightSpeed = 190,
		},
		["Weapons/Glock/Target"] = {
			kind = "lockon", src = "Gun:AimLock", defaultTime = 0.29, range = 78, radius = 4.5, resp = "parry",
		},
		["Weapons/Glock/Shot"] = {
			kind = "beam", src = "Glock:Shot", defaultStrike = 0.05, range = 72, width = 4.5, resp = "parry",
			snapLockon = "Weapons/Glock/Target", ignoreWallHit = true, useToRange = true,
		},
		["Weapons/DualPistols/Shot"] = {
			kind = "beam", src = "DualPistols:Shot", defaultStrike = 0.05, range = 78, width = 4.5, resp = "parry",
			snapLockon = "Weapons/Glock/Target", ignoreWallHit = true, useToRange = true,
		},
		["Weapons/Bow/Arrow"] = {
			kind = "projectile", src = "Bow:Arrow",
			windupIdx = { Draw = 0.72 }, launchIdx = { Loose = true },
			endIdx = { Stick = true, Glance = true },
			windupCancelIdx = { Cancel = true },
			snapLockon = "Weapons/Bow/Target",
			speed = 190, range = 145, radius = 3.2, gravity = 14, resp = "parry",
		},
		["Weapons/ThrownTool"] = {
			kind = "projectile", src = "Weapon:ThrownTool",
			launchIdx = { Out = true, Back = true },
			endIdx = { Caught = true, Off = true },
			speed = 150, range = 46, radius = 2.6, resp = "parry",
			special = "thrown_tool",
		},
		["Weapons/Kamutoke/Heavy"] = {
			kind = "beam", src = "Kamutoke:HeavyLightning",
			branches = {
				Start   = { kind = "beam", delay = 0.48, timeField = "FlashAt", usePropsTime = true, range = 42, width = 6.5, resp = "parry", guardbreak = true },
				Flash   = { kind = "beam", delay = 0.13, usePropsTime = true, useToRange = true, range = 42, width = 6.5, resp = "parry", guardbreak = true },
				Strike  = { kind = "ignore" },
				Pass    = { kind = "ignore" },
				Parried = { kind = "cancel" },
				Whiff   = { kind = "cancel" },
				Cancel  = { kind = "cancel" },
			},
		},
		["Weapons/Kamutoke/Rain"] = {
			kind = "aoe", src = "Kamutoke:RainBolt",
			branches = {
				Raise = { kind = "ignore" },
				Bolt  = { kind = "aoe", delay = 0.12, usePropsToAsCenter = true, radius = 7.5, resp = "dodge", blockBypass = true },
			},
		},
		["Weapons/Axe/Heavy"] = {
			kind = "melee_tele", src = "Axe:Heavy",
			branches = {
				Start  = { kind = "melee_tele", delay = 0.817, reach = 11.5, width = 9.0, shape = "lane", resp = "parry", guardbreak = true },
				Glint  = { kind = "melee_tele", delay = 0.117, reach = 11.5, width = 9.0, shape = "lane", resp = "parry", guardbreak = true },
				Step   = { kind = "melee_tele", delay = 0.14,  reach = 11.5, width = 9.0, shape = "lane", resp = "parry", guardbreak = true },
				Impact = { kind = "ignore" },
				Struck = { kind = "ignore" },
			},
		},
		["Weapons/Katana/Heavy"] = {
			kind = "melee_tele", src = "Katana:Heavy",
			branches = {
				Start  = { kind = "melee_tele", delay = 0.59, special = "katana_heavy", reach = 18.0, width = 11.0, shape = "lane", resp = "parry", guardbreak = true },
				Step   = { kind = "melee_tele", delay = 0.19,  reach = 18.0, width = 11.0, shape = "lane", resp = "parry", guardbreak = true },
				Struck = { kind = "ignore" },
			},
		},
		["Weapons/PlayfulCloud/Cloudburst"] = {
			kind = "melee_tele", src = "PlayfulCloud:Cloudburst",
			branches = {
				Start  = { kind = "melee_tele", delay = 0.60, timeField = "Hit", usePropsTime = true, reach = 14.5, width = 8.5, shape = "lane", resp = "parry" },
				Flash  = { kind = "melee_tele", delay = 0.14, usePropsTime = true, usePropsToAsCenter = true, reach = 14.5, width = 8.5, shape = "lane", resp = "parry" },
				Smack  = { kind = "ignore" },
				Struck = { kind = "ignore" },
				Off    = { kind = "cancel" },
			},
		},
		["Weapons/PlayfulCloud/Heavy"] = {
			kind = "melee_tele", src = "PlayfulCloud:Heavy",
			branches = {
				Start  = { kind = "melee_tele", delay = 0.90, paceBase = 0.90, reach = 12.5, width = 8.5, shape = "lane", resp = "parry", guardbreak = true },
				Crack  = { kind = "ignore" },
				Struck = { kind = "ignore" },
			},
		},
		["Weapons/ThousandMiles/Heavy"] = {
			kind = "melee_tele", src = "ThousandMiles:Heavy",
			branches = {
				Start   = { kind = "ignore", special = "thousand_miles_start" },
				Lash    = { kind = "melee_tele", delay = 0.11, timeField = "T", usePropsTime = true, reach = 21.5, width = 7.5, shape = "ray", resp = "parry", guardbreak = true },
				Caught  = { kind = "ignore" },
				Cut     = { kind = "ignore" },
				Struck  = { kind = "ignore" },
				Miss    = { kind = "cancel", cancelTrackFollowups = true },
				Release = { kind = "cancel", cancelTrackFollowups = true },
			},
		},
		["Weapons/Rapier/Heavy"] = {
			kind = "melee_tele", src = "Rapier:Heavy",
			branches = {
				Start  = { kind = "melee_tele", delay = 0.484, paceBase = 0.383, reach = 11.5, width = 9.0, shape = "lane", resp = "parry", guardbreak = true },
				Step   = { kind = "melee_tele", delay = 0.083, reach = 11.5, width = 9.0, shape = "lane", resp = "parry", guardbreak = true },
				Struck = { kind = "ignore" },
			},
		},
		["Weapons/Rapier/Barrage"] = {
			kind = "melee_tele", src = "Rapier:Barrage",
			branches = {
				Start  = { kind = "melee_tele", delay = 0.25, reach = 11.0, width = 8.0, shape = "lane", resp = "parry" },
				Step   = { kind = "melee_tele", delay = 0.12, reach = 11.0, width = 8.0, shape = "lane", resp = "parry" },
				Struck = { kind = "ignore" },
			},
		},
		["Weapons/SplitSoul/Heavy"] = {
			kind = "melee_tele", src = "SplitSoul:Heavy",
			branches = {
				Start  = { kind = "melee_tele", delay = 0.625, paceBase = 0.50, reach = 12.0, width = 9.0, shape = "lane", resp = "parry" },
				Step   = { kind = "melee_tele", delay = 0.15,  reach = 12.0, width = 9.0, shape = "lane", resp = "parry" },
				Cut    = { kind = "ignore" },
				Struck = { kind = "ignore" },
			},
		},
		["Weapons/Tanto/Heavy"] = {
			kind = "melee_tele", src = "Tanto:Heavy",
			branches = {
				Start  = { kind = "melee_tele", delay = 0.825, paceBase = 0.99, defaultPace = 1.2, reach = 10.5, width = 6.5, shape = "lane", resp = "parry", guardbreak = true },
				Step   = { kind = "melee_tele", delay = 0.14,  reach = 10.5, width = 6.5, shape = "lane", resp = "parry", guardbreak = true },
				Struck = { kind = "ignore" },
			},
		},
		["Weapons/RunAttack"] = {
			kind = "melee_tele", src = "Weapon:RunAttack",
			branches = {
				[1]      = { kind = "melee_tele", delay = 0.22, reach = 13.5, width = 7.5, shape = "lane", resp = "parry" },
				_default = { kind = "melee_tele", delay = 0.22, reach = 13.5, width = 7.5, shape = "lane", resp = "parry" },
				[2]      = { kind = "ignore" },
			},
		},
		["Weapons/Fist/FistRun"] = {
			kind = "melee_tele", src = "Fist:RunAttack",
			branches = {
				[1]      = { kind = "melee_tele", delay = 0.22, reach = 13.5, width = 7.5, shape = "lane", resp = "parry" },
				_default = { kind = "melee_tele", delay = 0.22, reach = 13.5, width = 7.5, shape = "lane", resp = "parry" },
				[2]      = { kind = "ignore" },
			},
		},
		["Weapons/Feral/FistRun"] = {
			kind = "melee_tele", src = "Feral:RunAttack",
			branches = {
				[1]      = { kind = "melee_tele", delay = 0.22, reach = 13.5, width = 7.5, shape = "lane", resp = "parry" },
				_default = { kind = "melee_tele", delay = 0.22, reach = 13.5, width = 7.5, shape = "lane", resp = "parry" },
				[2]      = { kind = "ignore" },
			},
		},
		["Weapons/Fist/FistAerial"] = {
			kind = "melee_tele", src = "Fist:Aerial",
			branches = {
				Start    = { kind = "ignore" },
				Spin     = { kind = "melee_tele", delay = 0.28, timeField = "Flight", usePropsTime = true, diveSpeed = 82, kickDelay = 0.57, reach = 22.0, width = 8.0, shape = "lane", resp = "parry", aerialDive = true },
				_default = { kind = "melee_tele", delay = 0.28, timeField = "Flight", usePropsTime = true, diveSpeed = 82, kickDelay = 0.57, reach = 22.0, width = 8.0, shape = "lane", resp = "parry", aerialDive = true },
				Hit      = { kind = "cancel" },
				Whiff    = { kind = "cancel" },
			},
		},
		["Weapons/Fist/FistAerialDown"] = {
			kind = "melee_tele", src = "Fist:AerialDown",
			branches = {
				Start    = { kind = "ignore" },
				Spin2    = { kind = "melee_tele", delay = 0.26, timeField = "Fly", usePropsTime = true, diveSpeed = 82, reach = 24.0, width = 8.0, shape = "lane", resp = "parry", aerialDive = true },
				_default = { kind = "melee_tele", delay = 0.26, timeField = "Fly", usePropsTime = true, diveSpeed = 82, reach = 24.0, width = 8.0, shape = "lane", resp = "parry", aerialDive = true },
				Hit      = { kind = "cancel" },
				Whiff    = { kind = "cancel" },
			},
		},
		["Weapons/Feral/FistAerial"] = {
			kind = "melee_tele", src = "Feral:Aerial",
			branches = {
				Start    = { kind = "ignore" },
				Spin     = { kind = "melee_tele", delay = 0.28, timeField = "Flight", usePropsTime = true, diveSpeed = 82, reach = 22.0, width = 8.0, shape = "lane", resp = "parry", aerialDive = true },
				_default = { kind = "melee_tele", delay = 0.28, timeField = "Flight", usePropsTime = true, diveSpeed = 82, reach = 22.0, width = 8.0, shape = "lane", resp = "parry", aerialDive = true },
				Hit      = { kind = "cancel" },
				Whiff    = { kind = "cancel" },
			},
		},
		["Weapons/Feral/FistAerialDown"] = {
			kind = "melee_tele", src = "Feral:AerialDown",
			branches = {
				Start    = { kind = "ignore" },
				Spin2    = { kind = "melee_tele", delay = 0.26, timeField = "Fly", usePropsTime = true, diveSpeed = 82, reach = 24.0, width = 8.0, shape = "lane", resp = "parry", aerialDive = true },
				_default = { kind = "melee_tele", delay = 0.26, timeField = "Fly", usePropsTime = true, diveSpeed = 82, reach = 24.0, width = 8.0, shape = "lane", resp = "parry", aerialDive = true },
				Hit      = { kind = "cancel" },
				Whiff    = { kind = "cancel" },
			},
		},
		["Weapons/Fist/FistCritical"]  = { kind = "ignore" },
		["Weapons/Feral/FistCritical"] = { kind = "ignore" },
		["Weapons/SplitSoul/Tear"]     = { kind = "ignore" },
		["World/Trees"] = {
			kind = "projectile", src = "World:TreeThrow",
			branches = {
				Hold           = { kind = "ignore" },
				Throw          = { kind = "projectile", isLaunch = true, speed = 120, range = 140, radius = 6.5, gravity = 55, resp = "parry" },
				Fling          = { kind = "projectile", isLaunch = true, speed = 120, range = 160, radius = 6.5, gravity = 62, resp = "parry" },
				Hit            = { kind = "ignore" },
				Fall           = { kind = "ignore" },
				Break          = { kind = "ignore" },
				Shatter        = { kind = "ignore" },
				ContainerBreak = { kind = "ignore" },
			},
		},
		["Abilities/Limitless/ReversalRed"] = {
			kind = "projectile", src = "Limitless:ReversalRed",
			windupIdx = { [1] = 0.77 }, launchIdx = { [2] = true }, steerIdx = { [4] = true },
			endIdx = { [0] = true },
			special = "reversal_red",
			speed = 190, range = 240, radius = 5.8, resp = "parry", guardbreak = true,
		},
		["Abilities/Limitless/HollowPurple"] = {
			kind = "projectile", src = "Limitless:HollowPurple",
			windupIdx = { [1] = 1.00 }, launchIdx = { [2] = true }, steerIdx = { [4] = true },
			endIdx = { [0] = true },
			special = "hollow_purple",
			speed = 120, range = 205, radius = 10.5, resp = "dodge", unparryable = true, preferLateral = true,
		},
		["Abilities/Limitless/LapseBlue"] = {
			kind = "aoe", src = "Limitless:LapseBlue",
			branches = {
				[0]  = { kind = "cancel" },
				[1]  = { kind = "ignore" },
				[2]  = { kind = "aoe", delay = 0.14, radius = 15.0, resp = "parry", blockBypass = true },
				[3]  = { kind = "aoe", delay = 0.08, radius = 15.0, resp = "parry", blockBypass = true, guardbreak = true },
				[4]  = { kind = "ignore" },
				[5]  = { kind = "ignore" },
				[6]  = { kind = "aoe", delay = 0.34, timeField = "Pull", usePropsTime = true, radius = 15.0, resp = "parry", blockBypass = true },
				[7]  = { kind = "ignore" },
				[8]  = { kind = "aoe", delay = 0.60, usePropsTime = true, radius = 15.0, resp = "parry", blockBypass = true },
				[9]  = { kind = "aoe", delay = 0.30, usePropsTime = true, radius = 10.0, onlyIfVictim = true, resp = "parry" },
				[10] = { kind = "cancel" },
			},
		},
		["Abilities/Limitless/UnlimitedVoid"] = {
			kind = "aoe", src = "Domain:UnlimitedVoid",
			branches = {
				[0] = { kind = "cancel" },
				[1] = { kind = "aoe", delay = 0.40, timeField = "Expand", usePropsTime = true, radius = 70.0, resp = "dodge", unparryable = true, isDomain = true },
				[2] = { kind = "ignore" },
				[3] = { kind = "aoe", delay = 0.08, radius = 40.0, resp = "dodge", unparryable = true },
			},
		},
		["Abilities/Limitless/VoidRun"] = {
			kind = "melee_tele", src = "Limitless:VoidRun",
			branches = {
				Run    = { kind = "ignore" },
				Snatch = { kind = "melee_tele", delay = 0.09, timeField = "Blink", usePropsTime = true, reach = 14.0, width = 7.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
				End    = { kind = "cancel" },
			},
		},
		["Abilities/Limitless/Infinity"] = {
			kind = "aoe", src = "Limitless:InfinityPush",
			branches = {
				[0] = { kind = "cancel" },
				[1] = { kind = "aoe", delay = 0.16, radius = 14.0, requirePropTrue = "Wide", resp = "dodge" },
				[2] = { kind = "ignore" },
				[3] = { kind = "ignore" },
				[4] = { kind = "ignore" },
			},
		},
		["Abilities/Limitless/Teleport"]  = { kind = "ignore" },
		["Abilities/Limitless/RedBubble"] = { kind = "ignore" },
		["Abilities/Shrine/Dismantle"] = {
			kind = "projectile", src = "Shrine:Dismantle",
			windupIdx = { [1] = 0.26 }, windupReach = 92, launchIdx = { [2] = true },
			endIdx = { [0] = true, [3] = true },
			speed = 900, range = 95, radius = 7.2, resp = "parry",
		},
		["Abilities/Shrine/WebDismantle"] = {
			kind = "projectile", src = "Shrine:WebDismantle",
			branches = {
				[0] = { kind = "cancel" },
				[1] = { kind = "projectile", isWindup = true, delay = 0.63, timeField = "Launch", windupReach = 92, speed = 175, range = 120, radius = 9.0, resp = "parry" },
				[2] = { kind = "projectile", isLaunch = true, special = "web_strands", speed = 175, range = 120, radius = 9.0, resp = "parry" },
				[3] = { kind = "cancel" },
				[4] = { kind = "ignore" },
				[5] = { kind = "aoe", delay = 0.16, radius = 10.0, resp = "parry" },
			},
		},
		["Abilities/Shrine/Cleave"] = {
			kind = "aoe", src = "Shrine:Cleave",
			branches = {
				[0] = { kind = "cancel" },
				[1] = { kind = "melee_tele", delay = 0.43, reach = 30.0, width = 9.0, shape = "lane", resp = "parry" },
				[2] = { kind = "melee_tele", delay = 0.15, usePropsTime = true, usePropsToAsCenter = true, reach = 14.0, width = 8.0, shape = "lane", resp = "parry" },
				[3] = { kind = "aoe", delay = 0.2667, timeField = "Final", usePropsTime = true, radius = 12.0, onlyIfVictim = true, resp = "parry", guardbreak = true },
				[5] = { kind = "ignore" },
				[6] = { kind = "cancel" },
				[7] = { kind = "aoe", delay = 0.2667, radius = 12.0, onlyIfVictim = true, resp = "parry", guardbreak = true },
				[8] = { kind = "aoe", delay = 0.36, timeField = "At", radius = 24.0, resp = "parry", groundOnly = true },
				[9] = { kind = "ignore" },
			},
		},
		["Abilities/Shrine/Fuga"] = {
			kind = "projectile", src = "Shrine:Fuga",
			branches = {
				[0]  = { kind = "cancel" },
				[1]  = { kind = "ignore" },
				[2]  = { kind = "projectile", isLaunch = true, speed = 170, range = 280, radius = 12.0, resp = "dodge", guardbreak = true, preferLateral = true },
				[3]  = { kind = "cancel" },
				[6]  = { kind = "ignore" },
				[8]  = { kind = "ignore" },
				[9]  = { kind = "aoe", special = "fuga_rain", delay = 0.35, radius = 14.0, resp = "dodge", guardbreak = true },
				[10] = { kind = "aoe", delay = 0.14, radius = 12.0, resp = "dodge", guardbreak = true },
				[11] = { kind = "aoe", delay = 0.14, radius = 20.0, resp = "dodge", guardbreak = true },
				[12] = { kind = "aoe", delay = 0.12, radius = 16.0, resp = "dodge", guardbreak = true },
			},
		},
		["Abilities/Shrine/WorldCuttingSlash"] = {
			kind = "beam", src = "Shrine:WorldCuttingSlash",
			branches = {
				[0] = { kind = "cancel" },
				[1] = { kind = "ignore" },
				[2] = { kind = "beam", delay = 0.05, useToRange = true, range = 250, width = 12.0, resp = "dodge", unparryable = true, preferLateral = true },
				[3] = { kind = "ignore" },
			},
		},
		["Abilities/Shrine/MalevolentShrine"] = {
			kind = "aoe", src = "Domain:MalevolentShrine",
			branches = {
				[0] = { kind = "cancel" },
				[1] = { kind = "aoe", delay = 0.50, timeField = "Expand", usePropsTime = true, radius = 132.0, resp = "dodge", unparryable = true, isDomain = true },
				[2] = { kind = "ignore" },
			},
		},
		["Abilities/Blood-Manipulation/PiercingBlood"] = {
			kind = "beam", src = "BloodManipulation:PiercingBlood",
			branches = {
				Gather  = { kind = "beam", delay = 0.97, usePropsTime = true, range = 200, width = 8.0, resp = "dodge", unparryable = true, preferLateral = true },
				Fire    = { kind = "beam", delay = 0.04, range = 200, width = 8.0, resp = "dodge", unparryable = true, preferLateral = true },
				Bend    = { kind = "beam", delay = 0.04, range = 200, width = 8.0, resp = "dodge", unparryable = true, preferLateral = true },
				Cross   = { kind = "ignore" },
				Off     = { kind = "cancel" },
				Release = { kind = "cancel" },
			},
		},
		["Abilities/Blood-Manipulation/SlicingExorcism"] = {
			kind = "projectile", src = "BloodManipulation:SlicingExorcism",
			branches = {
				Wind    = { kind = "ignore" },
				Whip    = { kind = "projectile", isWindup = true, delay = 0.067, windupReach = 18, speed = 175, range = 100, radius = 5.2, resp = "parry" },
				Blade   = { kind = "projectile", isLaunch = true, speed = 175, range = 100, radius = 5.2, resp = "parry" },
				Turn    = { kind = "projectile", isSteer = true,  speed = 175, range = 100, radius = 5.2, resp = "parry" },
				Cut     = { kind = "ignore" },
				Stop    = { kind = "cancel", cancelByIdOnly = true },
				Parried = { kind = "cancel", cancelByIdOnly = true },
				Spent   = { kind = "cancel", cancelByIdOnly = true },
			},
		},
		["Abilities/Blood-Manipulation/BloodMeteorite"] = {
			kind = "projectile", src = "BloodManipulation:BloodMeteorite",
			branches = {
				Start   = { kind = "ignore" },
				Orbit   = { kind = "ignore" },
				Unorbit = { kind = "ignore" },
				Shot    = { kind = "projectile", isLaunch = true, speed = 135, range = 90, radius = 4.8, resp = "parry" },
				Steer   = { kind = "projectile", isSteer = true,  speed = 135, range = 90, radius = 4.8, resp = "parry" },
				Land    = { kind = "cancel", cancelByIdOnly = true },
				End     = { kind = "cancel" },
			},
		},
		["Abilities/Blood-Manipulation/Supernova"] = {
			kind = "aoe", src = "BloodManipulation:Supernova",
			branches = {
				Gather = { kind = "ignore" },
				King   = { kind = "aoe", delay = 0.38, usePropsToAsCenter = true, radius = 54.0, resp = "parry", blockBypass = true },
				Burst  = { kind = "aoe", delay = 0.06, radius = 54.0, resp = "parry", special = "supernova_burst" },
				Off    = { kind = "cancel" },
			},
		},
		["Abilities/Blood-Manipulation/CrimsonBinding"] = {
			kind = "aoe", src = "BloodManipulation:CrimsonBinding",
			branches = {
				Wind    = { kind = "ignore" },
				Throw   = { kind = "projectile", isLaunch = true, special = "pack_throw", speed = 95, range = 60, radius = 5.5, resp = "parry" },
				Land    = { kind = "ignore", special = "pack_land" },
				Clench  = { kind = "aoe", delay = 0.09, usePropsTime = true, special = "pack_clench", radius = 9.0, resp = "parry" },
				Burst   = { kind = "aoe", delay = 0.05, radius = 9.0, resp = "parry" },
				Parried = { kind = "cancel", cancelByIdOnly = true },
				Held    = { kind = "ignore" },
				Torn    = { kind = "ignore" },
				Barb    = { kind = "ignore" },
				Free    = { kind = "ignore" },
				Off     = { kind = "cancel" },
			},
		},
		["Abilities/Blood-Manipulation/BloodEdge"] = {
			kind = "melee_tele", src = "BloodManipulation:BloodEdge",
			branches = {
				Start = { kind = "melee_tele", delay = 0.145, paceBase = 0.145, defaultPace = 1.1, reach = 12.0, width = 7.5, shape = "lane", resp = "parry" },
				Cut   = { kind = "ignore" },
				Stop  = { kind = "cancel" },
				End   = { kind = "cancel" },
			},
		},
		["Abilities/Disaster-Flames/FireBlast"] = {
			kind = "projectile", src = "DisasterFlames:FireBlast",
			windupIdx = { [1] = 0.84 }, windupReach = 24, launchIdx = { [2] = true },
			endIdx = { [0] = true, [3] = true },
			speed = 135, range = 110, radius = 8.5, resp = "block",
		},
		["Abilities/Disaster-Flames/EmberInsects"] = {
			kind = "projectile", src = "DisasterFlames:EmberInsects",
			branches = {
				Cast   = { kind = "ignore" },
				Loose  = { kind = "projectile", isLaunch = true, speed = 95, range = 90, radius = 5.5, resp = "dodge", homing = true },
				Step   = { kind = "ignore", special = "insects_step" },
				Scream = { kind = "aoe", delay = 0.18, radius = 10.0, resp = "dodge" },
				Boom   = { kind = "aoe", delay = 0.06, radius = 10.0, resp = "dodge" },
				Sting  = { kind = "ignore" },
				Fizzle = { kind = "cancel", cancelByIdOnly = true },
				Dud    = { kind = "cancel", cancelByIdOnly = true },
			},
		},
		["Abilities/Disaster-Flames/HeatedBurst"] = {
			kind = "melee_tele", src = "DisasterFlames:HeatedBurst",
			branches = {
				[0] = { kind = "cancel" },
				[1] = { kind = "melee_tele", delay = 0.30, reach = 15.0, width = 9.0, shape = "lane", resp = "parry" },
				[2] = { kind = "melee_tele", delay = 0.13, usePropsTime = true, useToRange = true, reach = 18.0, width = 9.0, shape = "lane", resp = "parry" },
				[3] = { kind = "ignore" },
				[4] = { kind = "ignore" },
				[5] = { kind = "cancel" },
				[6] = { kind = "cancel" },
			},
		},
		["Abilities/Disaster-Flames/VolcanicHail"] = {
			kind = "aoe", src = "DisasterFlames:VolcanicHail",
			branches = {
				[0] = { kind = "cancel", cancelByIdOnly = true },
				[1] = { kind = "ignore" },
				[2] = { kind = "aoe", delay = 0.42, usePropsTime = true, radius = 11.5, resp = "dodge" },
				[3] = { kind = "aoe", special = "volcanic_bombs", delay = 1.20, radius = 9.0, resp = "dodge" },
				[5] = { kind = "ignore" },
				[6] = { kind = "aoe", delay = 0.04, radius = 8.0, resp = "dodge" },
				[7] = { kind = "beam", delay = 0.12, useToRange = true, range = 40, width = 8.0, resp = "dodge" },
			},
		},
		["Abilities/Disaster-Flames/MeteorRide"] = {
			kind = "projectile", src = "DisasterFlames:MaximumMeteor",
			branches = {
				[0] = { kind = "cancel", cancelByIdOnly = true },
				[1] = { kind = "ignore" },
				[2] = { kind = "aoe", delay = 1.0, usePropsTime = true, usePropsToAsCenter = true, special = "meteor_ride", radius = 18.0, resp = "dodge", guardbreak = true },
				[3] = { kind = "ignore" },
				[4] = { kind = "aoe", delay = 0.8, usePropsTime = true, usePropsToAsCenter = true, special = "meteor_ride", radius = 18.0, resp = "dodge", guardbreak = true },
			},
		},
		["Abilities/Disaster-Flames/CoffinoftheIronMountain"] = {
			kind = "aoe", src = "Domain:CoffinoftheIronMountain",
			branches = {
				[0] = { kind = "cancel" },
				[1] = { kind = "aoe", delay = 0.40, timeField = "Expand", usePropsTime = true, radius = 65.0, resp = "dodge", unparryable = true, isDomain = true },
				[2] = { kind = "ignore" },
			},
		},
		["Abilities/Disaster-Plants/Plants"] = {
			kind = "aoe", src = "DisasterPlants:Attack",
			branches = {
				Preload   = { kind = "ignore" },
				Roots     = { kind = "aoe", special = "plants_roots", delay = 0.40, radius = 8.5, resp = "parry" },
				Buds      = { kind = "projectile", special = "plants_buds", speed = 90, range = 70, radius = 5.5, resp = "parry" },
				BudHit    = { kind = "cancel", cancelByIdOnly = true },
				Latch     = { kind = "ignore" },
				BudOff    = { kind = "ignore" },
				BudsOff   = { kind = "ignore" },
				Field     = { kind = "ignore" },
				FieldEnd  = { kind = "ignore" },
				Seed      = { kind = "aoe", delay = 0.50, usePropsTime = true, usePropsToAsCenter = true, radius = 8.0, resp = "parry" },
				Guard     = { kind = "counter", duration = 1.4 },
				GuardEnd  = { kind = "counter", clear = true },
				Answer    = { kind = "aoe", delay = 0.15, radius = 9.0, resp = "block" },
				SeaCharge = { kind = "ignore" },
				SeaLock   = { kind = "beam", delay = 0.60, range = 100, width = 7.5, resp = "dodge", preferLateral = true },
				SeaFire   = { kind = "beam", delay = 0.05, range = 100, width = 7.2, resp = "dodge", preferLateral = true },
				Tear      = { kind = "ignore" },
				Flare     = { kind = "ignore" },
				Awaken    = { kind = "ignore" },
			},
		},
		["Abilities/Cursed-Energy-Discharge/Discharge"] = {
			kind = "projectile", src = "CEDischarge:Blast",
			branches = {
				Gather         = { kind = "ignore" },
				SplitReady     = { kind = "ignore" },
				SplitHold      = { kind = "ignore" },
				Press          = { kind = "ignore" },
				Stored         = { kind = "ignore" },
				Unpressed      = { kind = "ignore" },
				Spent          = { kind = "ignore" },
				PunchReady     = { kind = "ignore" },
				Pressure       = { kind = "ignore" },
				PunchSpent     = { kind = "ignore" },
				Struck         = { kind = "ignore" },
				SplitHit       = { kind = "ignore" },
				SplitAim       = { kind = "ignore" },
				SplitBend      = { kind = "ignore" },
				Shot           = { kind = "projectile", isLaunch = true, speed = 175, range = 130, radius = 5.5, resp = "parry", homing = true },
				Fire           = { kind = "beam", delay = 0.05, useToRange = true, range = 140, width = 7.0, resp = "parry", guardbreak = true },
				Split          = { kind = "projectile", isLaunch = true, speed = 190, range = 120, radius = 4.5, resp = "parry" },
				SplitBarrage   = { kind = "projectile", special = "ced_ways", speed = 230, range = 34, radius = 3.5, resp = "parry" },
				SplitRain      = { kind = "aoe", special = "ced_rain", delay = 0.36, radius = 7.0, resp = "parry" },
				SplitRainSweep = { kind = "aoe", special = "ced_rain", delay = 0.30, radius = 7.0, resp = "parry" },
				Cluster        = { kind = "aoe", special = "ced_cluster", delay = 0.15, radius = 4.0, resp = "parry" },
				ShotHit        = { kind = "cancel", cancelByIdOnly = true },
				BeamEnd        = { kind = "cancel", cancelByIdOnly = true },
				SplitBeamEnd   = { kind = "cancel", cancelByIdOnly = true },
				SplitCut       = { kind = "cancel" },
				SplitOff       = { kind = "cancel" },
				Off            = { kind = "cancel" },
			},
		},
		["Abilities/Cursed-Energy-Discharge/Sweep"] = {
			kind = "projectile", src = "CEDischarge:GraniteSweep",
			branches = {
				Gather = { kind = "ignore" },
				Wave   = { kind = "projectile", isLaunch = true, speed = 150, range = 70, radius = 10.5, resp = "parry" },
				Struck = { kind = "ignore" },
				Off    = { kind = "cancel" },
			},
		},
		["Abilities/Cursed-Energy-Discharge/Recoil"] = { kind = "ignore" },
		["Abilities/Cursed-Energy-Discharge/Charge"] = {
			kind = "melee_tele", src = "CEDischarge:ShoulderCharge",
			branches = {
				Go    = { kind = "melee_tele", delay = 0.25, usePropsTime = true, reach = 16.0, width = 8.0, shape = "lane", resp = "parry" },
				Punch = { kind = "melee_tele", delay = 0.12, usePropsTime = true, reach = 11.0, width = 7.5, shape = "lane", resp = "parry", guardbreak = true },
				Blow  = { kind = "ignore" },
				Catch = { kind = "ignore" },
				Clash = { kind = "ignore" },
				Hit   = { kind = "cancel" },
				End   = { kind = "cancel" },
			},
		},
		["Abilities/Cursed-Spirit-Manipulation/Curses"] = {
			kind = "projectile", src = "CSM:MiniUzumaki",
			branches = {
				Uzumaki      = { kind = "projectile", isLaunch = true, delayOffset = 0.45, speed = 70, range = 160, radius = 8.0, ignorePropSize = true, resp = "parry" },
				UzumakiBurst = { kind = "cancel", cancelByIdOnly = true },
				Form         = { kind = "ignore" },
				Portal       = { kind = "ignore" },
				Fade         = { kind = "ignore" },
				Return       = { kind = "ignore" },
				Swallow      = { kind = "ignore" },
				Drop         = { kind = "ignore" },
				Burst        = { kind = "ignore" },
				Land         = { kind = "ignore" },
				Dust         = { kind = "ignore" },
			},
		},
		["Abilities/Cursed-Spirit-Manipulation/MiniUzumaki"] = {
			kind = "projectile", src = "CSM:MiniUzumakiSkill",
			branches = {
				Coil   = { kind = "ignore" },
				Loose  = { kind = "projectile", isLaunch = true, speed = 170, range = 45, radius = 3.0, resp = "parry", preferLateral = true },
				Hit    = { kind = "cancel", cancelByIdOnly = true },
				End    = { kind = "cancel", cancelByIdOnly = true },
				Fizzle = { kind = "cancel" },
			},
		},
		["Abilities/Cursed-Spirit-Manipulation/Uzumaki"] = {
			kind = "projectile", src = "CSM:MaximumUzumaki",
			branches = {
				Form   = { kind = "ignore" },
				Loose  = { kind = "projectile", isLaunch = true, speed = 170, range = 120, radius = 9.0, resp = "dodge", guardbreak = true, preferLateral = true },
				Burst  = { kind = "cancel", cancelByIdOnly = true },
				Fizzle = { kind = "cancel" },
			},
		},
		["Abilities/Boogie-Woogie/Swap"]    = { kind = "ignore" },
		["Abilities/Boogie-Woogie/Revised"] = { kind = "ignore" },
		["Abilities/Technique-Extinguishment/Angel/Crosses"] = {
			kind = "projectile", src = "Extinguishment:CrossesOfLight",
			branches = {
				Cast   = { kind = "projectile", isWindup = true, delay = 0.44, windupReach = 46, speed = 165, range = 74, radius = 3.5, tallCylinder = true, resp = "parry" },
				Cross  = { kind = "projectile", isLaunch = true, speed = 165, range = 74, radius = 3.5, tallCylinder = true, resp = "parry" },
				Rain   = { kind = "aoe", special = "crosses_rain", delay = 0.46, radius = 16.0, resp = "dodge", unparryable = true },
				RainAt = { kind = "ignore", special = "crosses_rain_steer" },
				Stick  = { kind = "cancel", cancelByIdOnly = true },
				End    = { kind = "cancel", cancelByIdOnly = true },
				Cancel = { kind = "cancel", cancelWindupOnly = true },
			},
		},
		["Abilities/Technique-Extinguishment/Angel/Judgement"] = {
			kind = "projectile", src = "Extinguishment:JudgementCross",
			windupIdx = { Build = 0.80, Seize = 0.18 }, launchIdx = { Loose = true },
			endIdx = { Cancel = true },
			windupCancelIdx = { Release = true },
			speed = 150, range = 95, radius = 4.2, resp = "parry", guardbreak = true,
		},
		["Abilities/Technique-Extinguishment/Angel"] = {
			kind = "aoe", src = "Extinguishment:JacobsLadder",
			branches = {
				Charge    = { kind = "ignore" },
				Unleash   = { kind = "aoe", special = "jacobs_ladder", delay = 1.00, usePropsToAsCenter = true, radius = 16.0, resp = "dodge", unparryable = true },
				Steer     = { kind = "ignore", special = "jacobs_ladder_steer" },
				Flight    = { kind = "melee_tele", delay = 0.20, usePropsTime = true, reach = 16.0, width = 7.5, shape = "lane", resp = "parry", ignoreIfPropTrue = "Quiet" },
				Cruise    = { kind = "ignore" },
				Ready     = { kind = "ignore" },
				Feathers  = { kind = "ignore" },
				Erase     = { kind = "ignore" },
				Lock      = { kind = "ignore" },
				FlightHit = { kind = "ignore" },
				Cancel    = { kind = "cancel" },
				Reset     = { kind = "cancel" },
			},
		},
		["Abilities/Rika/PureLove"] = {
			kind = "beam", src = "Rika:PureLoveBeam",
			branches = {
				Gather  = { kind = "ignore" },
				Fire    = { kind = "beam", delay = 0.08, useToRange = true, range = 160, width = 9.0, resp = "dodge", unparryable = true, guardbreak = true, preferLateral = true },
				Dust    = { kind = "ignore" },
				Struck  = { kind = "ignore" },
				Off     = { kind = "cancel", cancelByIdOnly = true },
				BeamEnd = { kind = "cancel", cancelByIdOnly = true },
			},
		},
		["Abilities/Rika/Rika"] = {
			kind = "aoe", src = "Rika:Strike",
			branches = {
				[0]  = { kind = "cancel" },
				[2]  = { kind = "aoe", delay = 0.28, special = "rika_roar", radius = 12.0, resp = "parry" },
				[3]  = { kind = "melee_tele", delay = 0.42, reach = 15.0, width = 10.5, shape = "cone", resp = "parry", guardbreak = true },
				[4]  = { kind = "melee_tele", delay = 0.42, reach = 12.5, width = 9.5, shape = "cone", resp = "parry" },
				[10] = { kind = "aoe", delay = 0.58, radius = 11.0, resp = "dodge", blockBypass = true, isGrab = true },
				[11] = { kind = "cancel" },
				[13] = { kind = "cancel" },
				[14] = { kind = "cancel" },
				[15] = { kind = "cancel" },
				[25] = { kind = "melee_tele", special = "rika_megaphone", delay = 0.55, reach = 42.0, width = 16.0, shape = "cone", resp = "dodge", unparryable = true },
			},
		},
		["Abilities/Rika/AuthenticMutualLove"] = {
			kind = "aoe", src = "Domain:AuthenticMutualLove",
			branches = {
				[0] = { kind = "cancel" },
				[1] = { kind = "aoe", delay = 0.40, timeField = "Expand", usePropsTime = true, radius = 65.0, resp = "dodge", unparryable = true, isDomain = true },
				[2] = { kind = "ignore" },
			},
		},
		["Abilities/Ten-Shadows/Flood"] = {
			kind = "projectile", src = "TenShadows:PiercingWater",
			windupIdx = { Charge = 0.58 }, windupReach = 70, launchIdx = { Fire = true },
			endIdx = { Cut = true, Off = true },
			speed = 380, range = 110, radius = 4.8, resp = "parry",
		},
		["Abilities/Ten-Shadows/PiercingOx"] = {
			kind = "projectile", src = "TenShadows:PiercingOx",
			branches = {
				Paw    = { kind = "ignore" },
				Lane   = { kind = "melee_tele", special = "piercing_ox_lane", delay = 0.80, usePropsTime = true, reach = 90.0, width = 12.0, shape = "lane", resp = "dodge", guardbreak = true, preferLateral = true },
				Charge = { kind = "projectile", isLaunch = true, speed = 78, range = 90, radius = 6.5, accel = 0.25, accelStart = 0.35, resp = "dodge", guardbreak = true, preferLateral = true },
				Hit    = { kind = "ignore" },
				Wall   = { kind = "ignore" },
				End    = { kind = "cancel", cancelByIdOnly = true },
				Dazed  = { kind = "cancel", cancelByIdOnly = true },
			},
		},
		["Abilities/Ten-Shadows/Nue"] = {
			kind = "aoe", src = "TenShadows:Nue",
			branches = {
				Out       = { kind = "ignore" },
				Swoop     = { kind = "ignore" },
				Charge    = { kind = "aoe", delay = 0.70, usePropsTime = true, radius = 16.5, resp = "parry" },
				Dive      = { kind = "aoe", delay = 0.28, usePropsTime = true, usePropsToAsCenter = true, radius = 16.0, resp = "parry", aerialDive = true },
				Gust      = { kind = "melee_tele", delay = 0.16, reach = 36.0, width = 14.0, shape = "cone", resp = "parry" },
				Sky       = { kind = "aoe", delay = 0.16, radius = 14.0, resp = "parry" },
				Bolt      = { kind = "beam", delay = 0.06, useToRange = true, range = 160, width = 6.0, resp = "parry" },
				Discharge = { kind = "ignore" },
				Vanish    = { kind = "cancel" },
				Killed    = { kind = "cancel" },
				Land      = { kind = "ignore" },
				Release   = { kind = "ignore" },
			},
		},
		["Abilities/Ten-Shadows/Toad"] = {
			kind = "melee_tele", src = "TenShadows:ToadTongue",
			branches = {
				Grab    = { kind = "melee_tele", delay = 0.231, special = "toad_anim", animHit = 0.48, defFrom = 0.18, defSpd = 1.3, reach = 22.0, width = 6.5, shape = "ray", resp = "dodge", blockBypass = true, isGrab = true },
				Lash    = { kind = "melee_tele", delay = 0.167, special = "toad_anim", animHit = 0.36, defFrom = 0.16, defSpd = 1.2, reach = 22.0, width = 7.5, shape = "ray", resp = "parry" },
				Release = { kind = "cancel" },
				Rise    = { kind = "ignore" },
				Held    = { kind = "ignore" },
				Snap    = { kind = "ignore" },
				Yank    = { kind = "ignore" },
				Croak   = { kind = "ignore" },
				Land    = { kind = "ignore" },
			},
		},
		["Abilities/Ten-Shadows/Shadows"] = {
			kind = "aoe", src = "TenShadows:Shikigami",
			branches = {
				Telegraph = { kind = "aoe", delay = 0.55, usePropsTime = true, radius = 7.5, resp = "dodge", blockBypass = true, isGrab = true },
				BurrowRun = { kind = "aoe", delay = 0.34, usePropsTime = true, usePropsToAsCenter = true, radius = 10.0, resp = "parry" },
				Dash      = { kind = "melee_tele", delay = 0.20, usePropsTime = true, usePropsToAsCenter = true, reach = 12.0, width = 7.5, shape = "lane", resp = "parry" },
				Erupt     = { kind = "aoe", delay = 0.20, radius = 7.0, resp = "dodge", blockBypass = true, isGrab = true },
				Drop      = { kind = "aoe", delay = 0.80, usePropsTime = true, radius = 26.0, resp = "parry", guardbreak = true },
				Spray     = { kind = "melee_tele", delay = 0.24, reach = 46.0, width = 16.0, shape = "cone", resp = "parry" },
				Zone      = { kind = "aoe", delay = 0.80, usePropsTime = true, special = "shadows_zone", radius = 12.0, resp = "parry", lowYield = true },
				Lane      = { kind = "melee_tele", delay = 0.80, usePropsTime = true, reach = 90.0, width = 12.0, shape = "lane", resp = "dodge", guardbreak = true, preferLateral = true },
				Launch    = { kind = "projectile", isLaunch = true, speed = 150, range = 80, radius = 5.0, resp = "parry" },
				Sink      = { kind = "cancel" },
				Die       = { kind = "cancel" },
				Bite      = { kind = "ignore" },
				Rend      = { kind = "ignore" },
				Claw      = { kind = "ignore" },
				Kick      = { kind = "ignore" },
				Stomp     = { kind = "ignore" },
				Quake     = { kind = "ignore" },
				Slice     = { kind = "ignore" },
				Crush     = { kind = "ignore" },
				Clamp     = { kind = "ignore" },
				Devour    = { kind = "ignore" },
				Shake     = { kind = "ignore" },
				Throw     = { kind = "ignore" },
				Burrow    = { kind = "ignore" },
				Stir      = { kind = "ignore" },
				StirEnd   = { kind = "ignore" },
			},
		},
		["Abilities/Ten-Shadows/Mahoraga"] = {
			kind = "aoe", src = "TenShadows:MahoragaSummon",
			branches = {
				Begin    = { kind = "ignore", special = "maho_ritual_begin" },
				Break    = { kind = "aoe", delay = 0.18, special = "maho_ritual_break", radius = 34.0, resp = "dodge" },
				Collapse = { kind = "cancel" },
				End      = { kind = "cancel" },
				Rise     = { kind = "ignore" },
				Sink     = { kind = "ignore" },
			},
		},
		["Abilities/Ten-Shadows/RoundDeer"] = {
			kind = "aoe", src = "TenShadows:RoundDeer",
			branches = {
				Sweep    = { kind = "melee_tele", delay = 0.24, reach = 13.0, width = 10.0, shape = "cone", resp = "parry" },
				Crack    = { kind = "aoe", delay = 0.22, radius = 7.0, resp = "parry" },
				Disperse = { kind = "ignore" },
				Brace    = { kind = "ignore" },
				Channel  = { kind = "ignore" },
			},
		},
		["Abilities/Ten-Shadows/ShadowGarden"] = {
			kind = "aoe", src = "Domain:ChimeraShadowGarden",
			branches = {
				Sign     = { kind = "ignore" },
				Flood    = { kind = "aoe", delay = 0.25, radius = 50.0, resp = "dodge", unparryable = true },
				Double   = { kind = "aoe", special = "sg_double", delay = 0.42, radius = 12.0, onlyIfVictim = true, resp = "parry" },
				Rise     = { kind = "aoe", delay = 0.22, radius = 10.0, onlyIfVictim = true, resp = "parry" },
				Dive     = { kind = "ignore" },
				Overhead = { kind = "ignore" },
				Fake     = { kind = "ignore" },
				Cancel   = { kind = "cancel" },
			},
		},
		["Abilities/Ten-Shadows/ShadowSwim"] = {
			kind = "aoe", src = "TenShadows:ShadowSwim",
			branches = {
				Rise   = { kind = "ignore" },
				Geyser = { kind = "aoe", delay = 0.22, radius = 7.0, resp = "parry" },
			},
		},
		["Abilities/Ten-Shadows/Upgrades"] = {
			kind = "aoe", src = "TenShadows:TotalityStrike",
			branches = {
				Totality   = { kind = "aoe", delay = 0.15, radius = 14.0, resp = "parry", guardbreak = true },
				BloodFalls = { kind = "ignore" },
				ToadSlam   = { kind = "ignore" },
				ToadRescue = { kind = "ignore" },
				Splash     = { kind = "ignore" },
			},
		},
		["Abilities/Axe/ClawSlam"] = {
			kind = "melee_tele", src = "Axe:ClawSlam",
			branches = {
				Start  = { kind = "melee_tele", delay = 0.81, reach = 12.0, width = 7.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
				Step   = { kind = "melee_tele", delay = 0.14, reach = 12.0, width = 7.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
				Catch  = { kind = "cancel" },
				Ground = { kind = "cancel" },
				Drag   = { kind = "cancel" },
				Slam   = { kind = "cancel" },
				Rise   = { kind = "cancel" },
				Whiff  = { kind = "cancel" },
				Off    = { kind = "cancel" },
			},
		},
		["Abilities/InvertedSpear/ChainsOfHeaven"] = {
			kind = "projectile", src = "InvertedSpear:ChainsOfHeaven",
			windupIdx = { Coil = 0.25 }, windupReach = 34, launchIdx = { Throw = true },
			endIdx = { Catch = true, Turn = true, Release = true },
			speed = 210, range = 30, radius = 4.2, resp = "parry", blockBypass = true,
		},
		["Abilities/Cursed/NewShadow"] = {
			kind = "aoe", src = "Cursed:NewShadowDraw",
			branches = {
				Form     = { kind = "counter", duration = 1.8 },
				HazyForm = { kind = "counter", duration = 1.8 },
				Tell     = { kind = "aoe", delay = 0.22, radius = 14.0, resp = "parry" },
				Reflex   = { kind = "aoe", delay = 0.14, radius = 14.0, resp = "parry" },
				Draw     = { kind = "aoe", special = "newshadow_draw", delay = 0.08, radius = 14.0, resp = "parry" },
				Evening  = { kind = "aoe", special = "newshadow_draw", delay = 0.08, radius = 16.0, resp = "parry" },
				Forward  = { kind = "melee_tele", delay = 0.12, useToRange = true, reach = 16.0, width = 8.0, shape = "lane", resp = "parry" },
				Hazy     = { kind = "melee_tele", delay = 0.12, useToRange = true, reach = 16.0, width = 8.0, shape = "lane", resp = "parry" },
				Cut      = { kind = "ignore" },
				Settle   = { kind = "ignore" },
				Sheathe  = { kind = "counter", clear = true },
				Stand    = { kind = "counter", clear = true },
				Narrow   = { kind = "counter", clear = true },
				Reform   = { kind = "counter", clear = true },
				Off      = { kind = "cancel" },
			},
		},
		["Abilities/Projection-Sorcery/TimeCellMoonPalace"] = {
			kind = "aoe", src = "Domain:TimeCellMoonPalace",
			branches = {
				[0] = { kind = "cancel", cancelByIdOnly = true },
				[1] = { kind = "aoe", delay = 0.40, timeField = "Expand", usePropsTime = true, radius = 65.0, resp = "dodge", unparryable = true, isDomain = true },
				[2] = { kind = "ignore" },
			},
		},
		["Abilities/Projection-Sorcery/FrameRush"] = {
			kind = "melee_tele", src = "Projection:FrameRush",
			branches = {
				Start = { kind = "ignore" },
				Ghost = { kind = "melee_tele", delay = 0.30, usePropsTime = true, reach = 12.0, width = 7.0, shape = "lane", resp = "parry", blockBypass = true },
				Boom  = { kind = "aoe", delay = 0.10, radius = 9.0, resp = "parry", blockBypass = true },
				Stack = { kind = "ignore" },
				Turn  = { kind = "ignore" },
				Break = { kind = "ignore" },
				Slide = { kind = "cancel" },
				Crash = { kind = "cancel" },
				Pass  = { kind = "cancel" },
				Lock  = { kind = "cancel" },
				Rule  = { kind = "cancel" },
				End   = { kind = "cancel" },
			},
		},
		["Abilities/Projection-Sorcery/FrameBarrage"] = {
			kind = "melee_tele", src = "Projection:FrameBarrage",
			branches = {
				Lunge  = { kind = "ignore" },
				Reach  = { kind = "melee_tele", delay = 0.14, usePropsTime = true, reach = 10.5, width = 7.0, shape = "lane", resp = "parry", blockBypass = true },
				Begin  = { kind = "cancel" },
				Blow   = { kind = "ignore" },
				Freeze = { kind = "ignore" },
				Break  = { kind = "ignore" },
				Whiff  = { kind = "cancel" },
				End    = { kind = "cancel" },
			},
		},
		["Abilities/Projection-Sorcery/AfterimageRing"] = {
			kind = "melee_tele", src = "Projection:AfterimageRing",
			branches = {
				Lunge  = { kind = "ignore" },
				Reach  = { kind = "melee_tele", delay = 0.14, usePropsTime = true, reach = 10.5, width = 7.0, shape = "lane", resp = "parry", blockBypass = true },
				Begin  = { kind = "cancel" },
				Blow   = { kind = "ignore" },
				Freeze = { kind = "ignore" },
				Break  = { kind = "ignore" },
				Swap   = { kind = "ignore" },
				Whiff  = { kind = "cancel" },
				End    = { kind = "cancel" },
			},
		},
		["Abilities/Projection-Sorcery/AirFrames"] = {
			kind = "melee_tele", src = "Projection:AirFrames",
			branches = {
				Wind  = { kind = "ignore" },
				Dash  = { kind = "ignore" },
				Gone  = { kind = "ignore" },
				Burst = { kind = "ignore" },
				Punch = { kind = "melee_tele", delay = 0.14, reach = 8.0, width = 6.5, shape = "lane", resp = "parry" },
			},
		},
		["Abilities/Katana/BattoDraw"] = {
			kind = "melee_tele", src = "Katana:BattoDraw",
			branches = {
				Stance = { kind = "ignore" },
				Set    = { kind = "ignore" },
				Draw   = { kind = "melee_tele", delay = 0.30, useToRange = true, backReach = 11.0, reach = 20.0, width = 19.0, shape = "lane", resp = "parry" },
				Open   = { kind = "ignore" },
				Slide  = { kind = "cancel" },
				Off    = { kind = "cancel" },
			},
		},
		["Abilities/Katana/EveningMoon"] = {
			kind = "projectile", src = "Katana:EveningMoon",
			branches = {
				Start = { kind = "projectile", isWindup = true, delay = 0.40, windupReach = 26, speed = 155, range = 65, radius = 5.5, resp = "parry", lowYield = true },
				Wave  = { kind = "projectile", isLaunch = true, speed = 155, range = 65, radius = 5.5, resp = "parry" },
				Cut   = { kind = "ignore" },
				End   = { kind = "cancel", cancelByIdOnly = true },
				Off   = { kind = "cancel" },
			},
		},
		["Abilities/Katana/RendingMoon"] = {
			kind = "melee_tele", src = "Katana:RendingMoon",
			branches = {
				Coil   = { kind = "melee_tele", delay = 0.80, usePropsTime = true, reach = 13.0, width = 13.0, shape = "circle", resp = "parry" },
				Set    = { kind = "melee_tele", delay = 0.66,
					 reach = 13.0, width = 13.0, shape = "circle", resp = "parry" },
				Sweep  = { kind = "melee_tele", delay = 0.19, reach = 13.0, width = 13.0, shape = "circle", resp = "parry" },
				Hit    = { kind = "aoe", delay = 0.06, radius = 13.0, resp = "parry" },
				Gash   = { kind = "melee_tele", delay = 0.14, reach = 18.0, width = 7.5, shape = "lane", resp = "parry" },
				Struck = { kind = "ignore" },
				Open   = { kind = "ignore" },
				Off    = { kind = "cancel" },
			},
		},
		["Abilities/Katana/MoonGuard"] = {
			kind = "counter", src = "Katana:MoonGuard",
			branches = {
				Stance = { kind = "counter", duration = 0.85 },
				Turn   = { kind = "melee_tele", delay = 0.22, reach = 12.0, width = 8.0, shape = "lane", resp = "parry", clearCounter = true },
				Cut    = { kind = "ignore" },
				Off    = { kind = "counter", clear = true },
			},
		},
		["Abilities/Katana/FullMoon"] = {
			kind = "melee_tele", src = "Katana:FullMoon",
			branches = {
				Start = { kind = "melee_tele", delay = 0.36, reach = 12.0, width = 9.0, shape = "cone", resp = "parry" },
				Catch = { kind = "ignore" },
				Cut   = { kind = "ignore" },
				Off   = { kind = "cancel" },
			},
		},
		["Abilities/Katana/RisingCut"] = {
			kind = "melee_tele", src = "Katana:RisingCut",
			branches = {
				Start = { kind = "melee_tele", delay = 0.533, reach = 10.5, width = 7.5, shape = "lane", resp = "parry" },
				Swing = { kind = "ignore" },
				Rise  = { kind = "ignore" },
				Over  = { kind = "ignore" },
				Cut   = { kind = "ignore" },
				Crash = { kind = "aoe", delay = 0.14, radius = 10.0, resp = "parry" },
				Off   = { kind = "cancel" },
			},
		},
		["Abilities/Katana/ThreeStroke"] = {
			kind = "melee_tele", src = "Katana:ThreeStroke",
			branches = {
				Start  = { kind = "melee_tele", delay = 0.50, reach = 12.5, width = 8.0, shape = "lane", resp = "parry" },
				Stroke = { kind = "ignore" },
				Struck = { kind = "ignore" },
				Off    = { kind = "cancel" },
			},
		},
		["Abilities/Katana/WhirlingCut"] = {
			kind = "aoe", src = "Katana:WhirlingCut",
			branches = {
				Start  = { kind = "aoe", delay = 0.50, radius = 11.5, resp = "parry" },
				Cut    = { kind = "ignore" },
				Struck = { kind = "ignore" },
				Off    = { kind = "cancel" },
			},
		},
		["Abilities/Tanto/ViperFang"] = {
			kind = "melee_tele", src = "Tanto:ViperFang",
			branches = {
				Start  = { kind = "melee_tele", delay = 0.68, reach = 15.0, width = 6.5, shape = "lane", resp = "parry" },
				Lunge  = { kind = "melee_tele", delay = 0.17, reach = 18.0, width = 6.5, shape = "lane", resp = "parry" },
				Thrust = { kind = "ignore" },
				Bite   = { kind = "ignore" },
				Off    = { kind = "cancel" },
			},
		},
		["Abilities/Tanto/ShadeStep"] = {
			kind = "melee_tele", src = "Tanto:ShadeStep",
			branches = {
				Start = { kind = "ignore" },
				Step  = { kind = "melee_tele", delay = 0.15, reach = 14.0, width = 14.0, shape = "circle", resp = "parry", blockBypass = true },
				Stab  = { kind = "ignore" },
				Off   = { kind = "cancel" },
			},
		},
		["Abilities/Tanto/BladeFlurry"] = {
			kind = "melee_tele", src = "Tanto:BladeFlurry",
			branches = {
				Start = { kind = "melee_tele", delay = 0.085, reach = 10.5, width = 6.5, shape = "lane", resp = "parry" },
				Blink = { kind = "melee_tele", delay = 0.015, reach = 10.5, width = 6.5, shape = "lane", resp = "parry" },
				Cut   = { kind = "ignore" },
				Off   = { kind = "cancel" },
			},
		},
		["Abilities/Strength/DivergentFist"] = {
			kind = "melee_tele", src = "Strength:DivergentFist",
			branches = {
				Gather = { kind = "melee_tele", delay = 0.88, reach = 10.5, width = 7.5, shape = "lane", resp = "parry" },
				Whip   = { kind = "melee_tele", delay = 0.12, reach = 10.5, width = 7.5, shape = "lane", resp = "parry" },
				Land   = { kind = "ignore", special = "divergent_land" },
				Second = { kind = "melee_tele", delay = 0.10, reach = 10.5, width = 7.5, shape = "lane", resp = "parry", blockBypass = true, guardbreak = true },
				Whiff  = { kind = "cancel" },
				Off    = { kind = "cancel" },
			},
		},
		["Abilities/Strength/HookShot"] = {
			kind = "melee_tele", src = "Strength:HookShot",
			branches = {
				[1] = { kind = "melee_tele", delay = 0.24, reach = 26.0, width = 6.0, shape = "ray", resp = "dodge", blockBypass = true, isGrab = true },
				[2] = { kind = "cancel" },
				[3] = { kind = "ignore" },
				[4] = { kind = "ignore" },
				[5] = { kind = "ignore" },
			},
		},
		["Abilities/Strength/Repress"] = {
			kind = "ignore", src = "Strength:Repress",
			branches = {
				[1]  = { kind = "cancel" },
				[-1] = { kind = "ignore" },
				[-2] = { kind = "ignore" },
				[2]  = { kind = "ignore" },
				[3]  = { kind = "ignore" },
				[4]  = { kind = "cancel" },
			},
		},
		["Abilities/Strength/DropKick"] = {
			kind = "melee_tele", src = "Strength:DropKick",
			branches = {
				Crouch = { kind = "melee_tele", delay = 0.34, rushLead = 0.30, reach = 14.0, width = 7.5, shape = "lane", resp = "parry", guardbreak = true },
				Launch = { kind = "melee_tele", delay = 0.36, diveSpeed = 95, reach = 55.0, width = 8.0, shape = "lane", resp = "parry", guardbreak = true },
				Impact = { kind = "cancel" },
				Wall   = { kind = "cancel" },
				Skid   = { kind = "cancel" },
				End    = { kind = "cancel" },
			},
		},
		["Abilities/Strength/TripleKick"] = {
			kind = "melee_tele", src = "Strength:TripleKick",
			branches = {
				Start = { kind = "melee_tele", delay = 0.44, reach = 11.5, width = 7.5, shape = "lane", resp = "parry" },
				Kick  = { kind = "ignore" },
				Off   = { kind = "cancel" },
			},
		},
		["Abilities/Strength/BulletBarrage"] = {
			kind = "melee_tele", src = "Strength:BulletBarrage",
			branches = {
				[0] = { kind = "melee_tele", delay = 0.45, reach = 11.5, width = 7.5, shape = "lane", resp = "parry" },
				[1] = { kind = "ignore" },
			},
		},
		["Abilities/Strength/Upkick"] = {
			kind = "melee_tele", src = "Strength:Upkick",
			branches = {
				[0]  = { kind = "ignore" },
				[1]  = { kind = "melee_tele", delay = 0.34, reach = 12.0, width = 7.5, shape = "lane", resp = "parry" },
				[2]  = { kind = "ignore" },
				[-2] = { kind = "ignore" },
				[3]  = { kind = "ignore" },
				[4]  = { kind = "ignore" },
			},
		},
		["Abilities/Strength/StoneThrow"] = {
			kind = "projectile", src = "Strength:StoneThrow",
			windupIdx = { Start = 0.32, Kick = 0.18 }, launchIdx = { Throw = true },
			endIdx = { Drop = true, Land = true, Taken = true },
			speed = 140, range = 90, radius = 5.5, gravity = 40, resp = "parry",
		},
		["Abilities/Strength/Uproot"] = {
			kind = "projectile", src = "Strength:Uproot",
			windupIdx = { Tear = 0.32 }, launchIdx = { Throw = true },
			endIdx = { Crash = true, Drop = true },
			speed = 125, range = 150, radius = 6.0, gravity = 45, resp = "parry", guardbreak = true,
		},
		["Abilities/Strength/Aftershock"] = {
			kind = "aoe", src = "Strength:Aftershock",
			branches = {
				Start = { kind = "aoe", delay = 0.42, radius = 13.0, resp = "parry", blockBypass = true, guardbreak = true },
				Dash  = { kind = "ignore" },
				Land  = { kind = "ignore" },
				Pulse = { kind = "aoe", delay = 0.16, radius = 13.0, resp = "parry", blockBypass = true },
				Off   = { kind = "cancel" },
			},
		},
		["Abilities/Strength/CounterKick"] = {
			kind = "counter", src = "Strength:CounterKick",
			branches = {
				Stance = { kind = "counter", duration = 1.05 },
				Turn   = { kind = "melee_tele", delay = 0.22, reach = 10.5, width = 7.5, shape = "lane", resp = "parry", clearCounter = true, onlyIfVictim = true },
				Blow   = { kind = "melee_tele", delay = 0.14, reach = 10.5, width = 7.5, shape = "lane", resp = "parry", onlyIfVictim = true },
				Off    = { kind = "counter", clear = true },
			},
		},
		["Abilities/Strength/AxeKick"] = {
			kind = "melee_tele", src = "Strength:AxeKick",
			branches = {
				Start = { kind = "melee_tele", delay = 0.62, reach = 10.5, width = 7.5, shape = "lane", resp = "parry", guardbreak = true },
				Rise  = { kind = "ignore" },
				Hit   = { kind = "cancel" },
				Off   = { kind = "cancel" },
			},
		},
		["Abilities/Strength/BarrageSlam"] = {
			kind = "melee_tele", src = "Strength:BarrageSlam",
			branches = {
				Start    = { kind = "melee_tele", delay = 0.32, reach = 11.0, width = 8.0, shape = "lane", resp = "parry" },
				AirStart = { kind = "melee_tele", delay = 0.30, reach = 11.5, width = 8.0, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
				Step     = { kind = "ignore" },
				Blow     = { kind = "ignore" },
				Final    = { kind = "aoe", delay = 0.10, radius = 11.0, resp = "parry", guardbreak = true },
				AirGrab  = { kind = "cancel" },
				AirSlam  = { kind = "ignore" },
				AirLand  = { kind = "ignore" },
				Off      = { kind = "cancel" },
			},
		},
		["Abilities/Strength/CycloneSweep"] = {
			kind = "aoe", src = "Strength:CycloneSweep",
			branches = {
				Start = { kind = "aoe", delay = 0.36, radius = 11.0, resp = "parry" },
				Spin  = { kind = "ignore" },
				Tick  = { kind = "aoe", delay = 0.14, radius = 11.0, resp = "parry" },
				End   = { kind = "cancel" },
				Off   = { kind = "cancel" },
			},
		},
		["Abilities/Strength/DropDownKick"] = {
			kind = "melee_tele", src = "Strength:DropDownKick",
			branches = {
				Start = { kind = "melee_tele", delay = 0.25, reach = 10.5, width = 7.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
				Flip  = { kind = "cancel" },
				Heel  = { kind = "ignore" },
				Whiff = { kind = "cancel" },
				Off   = { kind = "cancel" },
			},
		},
		["Abilities/Strength/FistStorm"] = {
			kind = "melee_tele", src = "Strength:FistStorm",
			branches = {
				Start = { kind = "melee_tele", delay = 0.14, reach = 11.5, width = 7.5, shape = "lane", resp = "parry" },
				Punch = { kind = "ignore" },
				Pop   = { kind = "ignore" },
				Off   = { kind = "cancel" },
			},
		},
		["Abilities/Strength/Flurry"] = {
			kind = "melee_tele", src = "Strength:Flurry",
			branches = {
				Start  = { kind = "melee_tele", delay = 0.35, reach = 11.0, width = 7.5, shape = "lane", resp = "parry" },
				Grab   = { kind = "cancel" },
				Beat   = { kind = "ignore" },
				Launch = { kind = "ignore" },
				Final  = { kind = "ignore" },
			},
		},
		["Abilities/Strength/Piledriver"] = {
			kind = "melee_tele", src = "Strength:Piledriver",
			branches = {
				Start = { kind = "melee_tele", delay = 0.30, reach = 9.5, width = 6.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
				Grab  = { kind = "cancel" },
				Pause = { kind = "ignore" },
				Slam  = { kind = "ignore" },
				Whiff = { kind = "cancel" },
				Done  = { kind = "cancel" },
				Off   = { kind = "cancel" },
			},
		},
		["Abilities/Strength/RendingPalm"] = {
			kind = "melee_tele", src = "Strength:RendingPalm",
			branches = {
				Charge = { kind = "melee_tele", delay = 0.98, reach = 22.0, width = 8.0, shape = "lane", resp = "parry", guardbreak = true },
				Dash   = { kind = "ignore" },
				Blast  = { kind = "ignore" },
				Off    = { kind = "cancel" },
			},
		},
		["Abilities/Strength/Skyfall"] = {
			kind = "melee_tele", src = "Strength:Skyfall",
			branches = {
				Start = { kind = "melee_tele", delay = 0.44, reach = 24.0, width = 8.0, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
				Blink = { kind = "melee_tele", delay = 0.13, reach = 16.0, width = 8.0, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
				Grab  = { kind = "cancel" },
				Slam  = { kind = "ignore" },
				Whiff = { kind = "cancel" },
				Off   = { kind = "cancel" },
			},
		},
		["Abilities/Strength/Snapback"] = {
			kind = "melee_tele", src = "Strength:Snapback",
			branches = {
				Start  = { kind = "melee_tele", delay = 0.36, reach = 11.5, width = 7.5, shape = "lane", resp = "parry" },
				Swing  = { kind = "ignore" },
				Launch = { kind = "ignore" },
				Yank   = { kind = "ignore" },
				Slam   = { kind = "ignore" },
				Off    = { kind = "cancel" },
			},
		},
		["Abilities/Strength/Suplex"] = {
			kind = "melee_tele", src = "Strength:Suplex",
			branches = {
				Start = { kind = "melee_tele", delay = 0.34, reach = 9.5, width = 6.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
				Grab  = { kind = "cancel" },
				Pause = { kind = "ignore" },
				Slam  = { kind = "ignore" },
				Whiff = { kind = "cancel" },
				Done  = { kind = "cancel" },
				Off   = { kind = "cancel" },
			},
		},
		["Abilities/Strength/TurboCombo"] = {
			kind = "melee_tele", src = "Strength:TurboCombo",
			branches = {
				Start = { kind = "melee_tele", delay = 0.34, reach = 9.5, width = 6.5, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
				Grab  = { kind = "cancel" },
				Beat  = { kind = "ignore" },
				Slam  = { kind = "ignore" },
				Final = { kind = "ignore" },
				Off   = { kind = "cancel" },
			},
		},
		["Abilities/General/Burst"] = {
			kind = "aoe", src = "General:Burst",
			branches = {
				Start = { kind = "aoe", delay = 0.40, usePropsTime = true, radius = 13.0, resp = "dodge", unparryable = true, leave = 0.45 },
				Wave  = { kind = "cancel" },
			},
		},
		["Abilities/General/Rush"] = {
			kind = "melee_tele", src = "General:Rush",
			branches = {
				Start = { kind = "melee_tele", delay = 0.22, rushLead = 0.185, diveSpeed = 70, reach = 45.0, width = 7.5, shape = "lane", resp = "parry" },
				Go    = { kind = "melee_tele", delay = 0.18, rushLead = 0.01, diveSpeed = 70, lockDir = true, reach = 45.0, width = 7.5, shape = "lane", resp = "parry" },
				Catch = { kind = "cancel" },
				Throw = { kind = "cancel" },
				Wall  = { kind = "cancel" },
				Guard = { kind = "cancel" },
				Skid  = { kind = "cancel" },
				End   = { kind = "cancel" },
			},
		},
		["Abilities/TreeSkills"] = {
			kind = "melee_tele", src = "SkillTree:ActiveMove",
			byKind = {
				Meteor = {
					kind = "aoe", src = "TreeSkill:Meteor",
					branches = {
						Throw = { kind = "aoe", delay = 1.40, usePropsTime = true, radius = 18.0, resp = "dodge", guardbreak = true },
						Land  = { kind = "cancel" },
					},
				},
				Insects = {
					kind = "projectile", src = "TreeSkill:Insects",
					branches = {
						Loose  = { kind = "projectile", isLaunch = true, speed = 95, range = 90, radius = 5.5, resp = "dodge", homing = true },
						Step   = { kind = "ignore" },
						Strike = { kind = "cancel", cancelByIdOnly = true },
					},
				},
				Uzumaki = {
					kind = "projectile", src = "TreeSkill:Uzumaki",
					branches = {
						Gather = { kind = "ignore" },
						Loose  = { kind = "projectile", isLaunch = true, speed = 170, range = 120, radius = 9.0, resp = "dodge", guardbreak = true, preferLateral = true },
						Burst  = { kind = "cancel", cancelByIdOnly = true },
					},
				},
				Leap = {
					kind = "aoe", src = "TreeSkill:Leap",
					branches = {
						Pull = { kind = "aoe", delay = 0.80, usePropsTime = true, usePropsToAsCenter = true, radius = 14.0, resp = "parry" },
						Land = { kind = "ignore" },
					},
				},
				Queen   = { kind = "ignore" },
				Binding = { kind = "ignore" },
			},
		},
		["Combat/DummyHit"] = { kind = "ignore" },
		["Bosses/Ogi"] = {
			kind = "melee_tele", src = "Boss_Ogi",
			branches = {
				DrawSet     = { kind = "melee_tele", delay = 0.34, usePropsTime = true, reach = 16.0, width = 8.0, shape = "lane", resp = "parry" },
				Draw        = { kind = "melee_tele", delay = 0.14, useToRange = true, reach = 18.0, width = 8.0, shape = "lane", resp = "parry" },
				ThrustSet   = { kind = "melee_tele", delay = 1.00, reach = 18.0, width = 7.0, shape = "lane", resp = "parry" },
				ThrustGlint = { kind = "melee_tele", delay = 0.69, reach = 18.0, width = 7.0, shape = "lane", resp = "parry" },
				Thrust      = { kind = "melee_tele", delay = 0.12, useToRange = true, reach = 18.0, width = 7.0, shape = "lane", resp = "parry" },
				ExtendSet   = { kind = "melee_tele", delay = 0.51, usePropsTime = true, reach = 20.0, width = 13.0, shape = "lane", resp = "parry" },
				Extend      = { kind = "projectile", isLaunch = true, speed = 75, range = 17, radius = 6.5, resp = "parry", guardbreak = true },
				ExtendEnd   = { kind = "cancel", cancelByIdOnly = true },
				SurgeSet    = { kind = "aoe", delay = 1.05, usePropsTime = true, radius = 8.5, resp = "dodge", leave = 2.6 },
				Surge       = { kind = "aoe", delay = 0.10, radius = 8.5, resp = "dodge" },
				FullSet     = { kind = "aoe", delay = 0.80, usePropsTime = true, radius = 15.0, resp = "parry" },
				Full        = { kind = "aoe", delay = 0.10, radius = 15.0, resp = "parry" },
				Open        = { kind = "ignore" },
				ExtendCut   = { kind = "ignore" },
				SurgeHit    = { kind = "ignore" },
				Struck      = { kind = "ignore" },
				Snap        = { kind = "ignore" },
				Wall        = { kind = "ignore" },
			},
		},
		["Bosses/Toji"] = {
			kind = "melee_tele", src = "Boss_Toji:Blitz",
			branches = {
				Vanish = { kind = "melee_tele", delay = 0.12, usePropsToAsCenter = true, reach = 14.0, width = 14.0, shape = "circle", resp = "parry" },
				Swap   = { kind = "ignore", special = "toji_swap" },
				Phase  = { kind = "ignore" },
				Stab   = { kind = "ignore" },
			},
		},
		["Bosses/FingerBearer"] = {
			kind = "aoe", src = "Boss_FingerBearer",
			branches = {
				Gather = { kind = "ignore" },
				Swell  = { kind = "aoe", delay = 1.0, usePropsTime = true, radius = 14.0, resp = "parry" },
				Spears = { kind = "ignore" },
				Blast  = { kind = "ignore" },
				Claw   = { kind = "ignore" },
			},
		},
		["Bosses/Yaga"] = {
			kind = "aoe", src = "Boss_Yaga",
			branches = {
				Lob  = { kind = "aoe", delay = 0.6, usePropsTime = true, radius = 8.0, resp = "parry" },
				Toss = { kind = "ignore" },
			},
		},
		["Curses/Oculus"] = {
			kind = "aoe", src = "Curse_Oculus",
			branches = {
				Hurl     = { kind = "aoe", delay = 0.8, usePropsTime = true, usePropsToAsCenter = true, radius = 9.0, resp = "parry" },
				Gaze     = { kind = "ignore" },
				Shut     = { kind = "ignore" },
				Burnt    = { kind = "ignore" },
				Rip      = { kind = "ignore" },
				DropRock = { kind = "ignore" },
				Swept    = { kind = "ignore" },
			},
		},
		["Bosses/Mahoraga"] = {
			kind = "aoe", src = "Boss_Mahoraga:Strike",
			branches = {
				Draw    = { kind = "melee_tele", delay = 0.21, reach = 15.0, width = 10.0, shape = "cone", resp = "parry" },
				Raise   = { kind = "aoe", delay = 0.40, usePropsTime = true, radius = 16.0, resp = "parry", guardbreak = true },
				Lunge   = { kind = "melee_tele", delay = 0.34, usePropsTime = true, reach = 18.0, width = 10.0, shape = "lane", resp = "parry", guardbreak = true },
				Slash   = { kind = "melee_tele", delay = 0.16, usePropsTime = true, reach = 15.0, width = 10.0, shape = "cone", resp = "parry" },
				Cut     = { kind = "melee_tele", delay = 0.16, reach = 14.0, width = 10.0, shape = "lane", resp = "parry" },
				Wave    = { kind = "projectile", isLaunch = true, speed = 122, range = 30, radius = 6.0, resp = "parry", guardbreak = true },
				Stamp   = { kind = "aoe", delay = 0.18, radius = 16.0, resp = "parry", guardbreak = true },
				Smash   = { kind = "ignore" },
				Deflect = { kind = "ignore" },
				Catch   = { kind = "ignore" },
				Rise    = { kind = "ignore" },
				Fall    = { kind = "ignore" },
				Skid    = { kind = "ignore" },
				Pursue  = { kind = "ignore" },
			},
		},
		["Abilities/Bird-Manipulation/Crows"] = {
			kind = "aoe", src = "BirdManipulation:Crows",
			branches = {
				Strike = { kind = "projectile", isLaunch = true, special = "from_to_proj", speed = 170, range = 60, radius = 2.0, resp = "parry" },
				Swarm  = { kind = "aoe", delay = 1.0, timeField = "Tell", usePropsTime = true, usePropsToAsCenter = true, radius = 9.0, resp = "parry" },
				Dive   = { kind = "aoe", delay = 0.9, timeField = "Tell", usePropsTime = true, usePropsToAsCenter = true, radius = 6.0, resp = "parry" },
				Preload    = { kind = "ignore" },
				Perch      = { kind = "ignore" },
				Burst      = { kind = "ignore" },
				Cancel     = { kind = "cancel" },
				Watch      = { kind = "ignore" },
				Rustle     = { kind = "ignore" },
				Scatter    = { kind = "ignore" },
				Murder     = { kind = "ignore" },
				MurderEnd  = { kind = "cancel" },
			},
		},
		["Curses/Rat"] = {
			kind = "aoe", src = "Curse:Rat",
			branches = {
				Breath = { kind = "aoe", delay = 0.20, reach = 11.0, width = 11.172, shape = "cone", resp = "parry" },
			},
		},
		["Curses/Beasts"] = {
			kind = "aoe", src = "Curse:Beast",
			branches = {
				Rear    = { kind = "aoe", delay = 0.42, radius = 9.0, resp = "dodge" },
				Lunge   = { kind = "melee_tele", delay = 0.35,
					 reach = 13.0, width = 7.0, shape = "lane", resp = "parry" },
				Dive    = { kind = "melee_tele", delay = 0.12, reach = 13.0, width = 7.0, shape = "lane", resp = "parry", aerialDive = true },
				Crouch  = { kind = "aoe", delay = 0.76, radius = 8.5, resp = "parry" },
				Leap    = { kind = "aoe", delay = 0.44, radius = 8.5, resp = "parry", aerialDive = true },
				Windup  = { kind = "melee_tele", delay = 0.40,
					 reach = 12.0, width = 7.5, shape = "lane", resp = "parry" },
				Rush    = { kind = "ignore" },
				Spit    = { kind = "projectile", isLaunch = true, special = "from_to_proj", speed = 70, range = 45, radius = 3.5, resp = "parry" },
				Web     = { kind = "projectile", isLaunch = true, special = "from_to_proj", speed = 80, range = 34, radius = 3.5, resp = "parry" },
				Wave    = { kind = "projectile", isLaunch = true, special = "from_to_proj", speed = 100, range = 35, radius = 6.0, resp = "parry" },
				Charge  = { kind = "melee_tele", delay = 0.24, reach = 18.0, width = 9.0, shape = "lane", resp = "parry" },
				Guard   = { kind = "counter", duration = 1.60 },
				Down    = { kind = "cancel" },
				Break   = { kind = "ignore" },
				Screech = { kind = "ignore" },
				Pool    = { kind = "ignore" },
				Bite    = { kind = "ignore" },
				Nip     = { kind = "ignore" },
				Slash   = { kind = "ignore" },
				Slam    = { kind = "ignore" },
				Thrash  = { kind = "ignore" },
				Pounce  = { kind = "ignore" },
				Whip    = { kind = "ignore" },
				Splat   = { kind = "ignore" },
				WebHit  = { kind = "ignore" },
				Webbed  = { kind = "ignore" },
				Coil    = { kind = "ignore" },
				Squeeze = { kind = "ignore" },
				Release = { kind = "ignore" },
				Deflect = { kind = "ignore" },
				Turn    = { kind = "ignore" },
				Phase   = { kind = "ignore" },
				Rise    = { kind = "ignore" },
				Fall    = { kind = "ignore" },
				Draw    = { kind = "ignore" },
				Punch   = { kind = "ignore" },
				Hook    = { kind = "ignore" },
				Upper   = { kind = "ignore" },
				Hammer  = { kind = "ignore" },
				Sword   = { kind = "ignore" },
				Burst   = { kind = "ignore" },
			},
		},
		["Encounters/IceSerpent"] = {
			kind = "aoe", src = "Encounter_IceSerpent",
			branches = {
				Crack    = { kind = "aoe", delay = 1.00, usePropsTime = true, radius = 24.0, resp = "dodge", guardbreak = true },
				Hole     = { kind = "aoe", delay = 1.00, usePropsTime = true, radius = 16.0, resp = "dodge", guardbreak = true },
				Shard    = { kind = "aoe", delay = 0.70, usePropsTime = true, usePropsToAsCenter = true, radius = 10.0, resp = "dodge" },
				IceQuake = { kind = "aoe", delay = 0.24, radius = 40.0, resp = "dodge", guardbreak = true },
				Crash    = { kind = "melee_tele", delay = 0.22, useToRange = true, reach = 40.0, width = 26.0, shape = "lane", resp = "dodge", guardbreak = true },
				Floes    = { kind = "aoe", delay = 1.00, usePropsTime = true, radius = 85.0, resp = "dodge", guardbreak = true },
				Plunge   = { kind = "aoe", delay = 0.20, radius = 14.0, resp = "dodge" },
				Sweep    = { kind = "aoe", delay = 0.22, radius = 14.0, resp = "dodge" },
				Breach   = { kind = "ignore" },
				ShardHit = { kind = "ignore" },
				Path     = { kind = "ignore" },
			},
		},
		["Encounters/Mammoth"] = {
			kind = "aoe", src = "Encounter_Centipede",
			branches = {
				Rumble = { kind = "aoe", delay = 1.40, usePropsTime = true, radius = 22.0, resp = "dodge", guardbreak = true },
				Heave  = { kind = "aoe", delay = 0.24, radius = 30.0, resp = "dodge", guardbreak = true },
				Dive   = { kind = "aoe", delay = 0.20, radius = 14.0, resp = "dodge", guardbreak = true },
				Erupt  = { kind = "aoe", delay = 0.16, radius = 16.0, resp = "dodge", guardbreak = true },
				Impact = { kind = "aoe", delay = 0.12, radius = 12.0, resp = "dodge", ignoreIfPropTrue = "Small" },
				Quake  = { kind = "ignore" },
				Fly    = { kind = "ignore" },
				Roar   = { kind = "ignore" },
				Enrage = { kind = "ignore" },
				Breath = { kind = "ignore" },
				Mend   = { kind = "ignore" },
				Sound  = { kind = "ignore" },
			},
		},
		["Encounters/ReaperMantis"] = {
			kind = "aoe", src = "Encounter_ReaperMantis",
			branches = {
				Windup = { kind = "aoe", delay = 0.42, radius = 28.0, resp = "parry" },
				Crouch = { kind = "melee_tele", delay = 0.36, reach = 60.0, width = 14.0, shape = "lane", resp = "parry", guardbreak = true },
				Charge = { kind = "projectile", isLaunch = true, special = "len_time_proj", speed = 75, range = 60, radius = 9.0, resp = "parry", guardbreak = true },
				Reap   = { kind = "melee_tele", delay = 0.18, reach = 36.0, width = 26.0, shape = "cone", resp = "parry", guardbreak = true },
				Scythe = { kind = "melee_tele", delay = 0.16, useToRange = true, reach = 30.0, width = 10.0, shape = "ray", resp = "parry", guardbreak = true },
				Uproot = { kind = "aoe", delay = 0.16, radius = 18.0, resp = "parry", guardbreak = true },
				Skid   = { kind = "cancel" },
				Rustle = { kind = "ignore" },
				Cut    = { kind = "ignore" },
				Burst  = { kind = "ignore" },
				Throw  = { kind = "ignore" },
			},
		},
		["Encounters/SpiderMother"] = {
			kind = "aoe", src = "Encounter_SpiderMother",
			branches = {
				Tremble = { kind = "aoe", delay = 1.00, usePropsTime = true, radius = 18.0, resp = "dodge", guardbreak = true },
				Glob    = { kind = "aoe", delay = 0.70, usePropsTime = true, usePropsToAsCenter = true, radius = 12.0, resp = "dodge" },
				Leap    = { kind = "ignore" },
				Slam    = { kind = "ignore" },
				Drop    = { kind = "ignore" },
				Web     = { kind = "ignore" },
				Silk    = { kind = "ignore" },
				Out     = { kind = "ignore" },
				Rooted  = { kind = "ignore" },
				Sac     = { kind = "ignore" },
				Hatch   = { kind = "ignore" },
				Wall    = { kind = "ignore" },
				Shriek  = { kind = "ignore" },
			},
		},
		["Abilities/Deadly-Sentencing/DeadlySentencing"] = {
			kind = "aoe", src = "Domain:DeadlySentencing",
			branches = {
				[1] = { kind = "aoe", delay = 1.27, usePropsTime = true, timeField = "Expand", radius = 60.0, isDomain = true, shape = "circle", resp = "dodge", unparryable = true },
				[0] = { kind = "cancel" },
				[2] = { kind = "ignore" },
			},
		},
		["Abilities/Cursed-Spirit-Manipulation/SkillCurse"] = {
			kind = "aoe", src = "CSM:SkillCurse",
			branches = {
				Drop = { kind = "aoe", delay = 0.95, usePropsTime = true, timeField = "Time", radius = 8.0, shape = "circle", resp = "dodge", guardbreak = true },
			},
		},
		["Abilities/Disaster-Flames/MoltenRipple"] = {
			kind = "projectile", src = "DisasterFlames:MoltenRipple",
			branches = {
				[1] = { kind = "ignore" },
				[2] = { kind = "projectile", isLaunch = true, speed = 46, range = 60, radius = 6.0, resp = "dodge", guardbreak = true, preferLateral = true },
				[4] = { kind = "ignore" },
				[0] = { kind = "cancel" },
			},
		},
		["Abilities/Limitless/RedFlip"] = {
			kind = "melee_tele", src = "Limitless:RedFlip",
			branches = {
				[1] = { kind = "melee_tele", delay = 0.40, usePropsTime = true, timeField = "Left", reach = 14.0, width = 8.0, shape = "lane", resp = "parry" },
				[2] = { kind = "ignore" },
			},
		},
		["Abilities/Shrine/KaiOver"] = {
			kind = "melee_tele", src = "Shrine:KaiOver",
			delay = 0.26, usePropsTime = true, timeField = "Cut", reach = 14.0, width = 8.0, shape = "lane", resp = "parry",
		},
	}
end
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
function ClientCtx.catalogEntry(id)
	return AnimCatalog.ATTACKS[id] or AnimCatalog.COUNTER_STANCES[id] and "COUNTER_STANCES" or AnimCatalog.NON_THREATS[id] and "NON_THREATS" or nil
end
do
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
		if not ReplicatorCatalog.SPECS[sub] then
			local hyph = sub:gsub("%s+", "-")
			if ReplicatorCatalog.SPECS[hyph] then
				sub = hyph
			end
		end
		pathCache[visualModule] = sub
		return sub
	end
	function ReplicatorCatalog.attackerOf(props)
		if type(props) ~= "table" then return nil end
		for _, k in ipairs({ "Caster", "Attacker", "Owner", "Character" }) do
			local v = props[k]
			if typeof(v) == "Instance" and v:IsA("Model") then
				return v
			end
		end
		local by = props.By
		if typeof(by) == "Instance" and by:IsA("Model") then
			return by
		elseif type(by) == "number" then
			local plr = Players:GetPlayerByUserId(by)
			if plr and plr.Character then
				return plr.Character
			end
		end
		for _, k in ipairs({ "Body", "Model" }) do
			local v = props[k]
			if typeof(v) == "Instance" and v:IsA("Model") and v ~= props.Victim and v ~= props.Target then
				return v
			end
		end
		return nil
	end
	function ReplicatorCatalog.bodyOf(props)
		if type(props) ~= "table" then return nil end
		for _, k in ipairs({ "Body", "Model" }) do
			local v = props[k]
			if typeof(v) == "Instance" and v:IsA("Model") and v ~= props.Victim and v ~= props.Target then
				return v
			end
		end
		return nil
	end
	function ReplicatorCatalog.victimOf(props)
		if type(props) ~= "table" then return nil end
		for _, k in ipairs({ "Victim", "Target" }) do
			local v = props[k]
			if typeof(v) == "Instance" and v:IsA("Model") then
				return v
			end
		end
		if (props.Caster ~= nil or props.Attacker ~= nil) and typeof(props.Character) == "Instance" and props.Character:IsA("Model") then
			if props.Character ~= props.Caster and props.Character ~= props.Attacker then
				return props.Character
			end
		end
		return nil
	end
	function ReplicatorCatalog.isSelfAuthored(props, myChar, myUserId)
		if type(props) ~= "table" then return false end
		if type(props.By) == "number" and myUserId and props.By == myUserId then
			return true
		end
		if props.Caster ~= nil or props.Attacker ~= nil or props.Owner ~= nil then
			for _, k in ipairs({ "Caster", "Attacker", "Owner" }) do
				if props[k] ~= nil and myChar and props[k] == myChar then
					return true
				end
			end
			return false
		end
		if props.Character ~= nil and myChar and props.Character == myChar then
			return true
		end
		for _, k in ipairs({ "Body", "Model" }) do
			local m = props[k]
			if typeof(m) == "Instance" and m:IsA("Model") and myUserId then
				if m:GetAttribute("SummonOf") == myUserId or m:GetAttribute("FullOf") == myUserId then
					return true
				end
			end
		end
		return false
	end
	local UNIVERSAL_CANCEL_IDX = {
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
		if props.Cancel == true or props.Fizzled == true or props.Fizzle == true then return true end
		local idx = props.Index
		if idx ~= nil and UNIVERSAL_CANCEL_IDX[idx] == true then
			return true
		end
		return false
	end
end
local HitboxMath = {}
ClientCtx.HitboxMath = HitboxMath
do
	local function flatVec(v)
		return Vector3.new(v.X, 0, v.Z)
	end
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
	function HitboxMath.getProjectilePos(proj, elapsed)
		local t = math.max(0, tonumber(elapsed) or 0)
		local speed = math.max(tonumber(proj.speed) or 150, 1)
		local dir = proj.dir
		if not dir or dir.Magnitude < 1e-4 then
			return proj.origin, 0, speed
		end
		dir = dir.Unit
		local traveled
		local instSpeed = speed
		local accel = tonumber(proj.accel) or 0
		if accel > 0 then
			local startFrac = math.clamp(tonumber(proj.accelStart) or 0.35, 0.05, 1.0)
			if t <= accel then
				traveled = speed * (startFrac * t + 0.5 * (1 - startFrac) * (t * t / accel))
				instSpeed = speed * (startFrac + (1 - startFrac) * (t / accel))
			else
				traveled = speed * (0.5 * (1 + startFrac) * accel + (t - accel))
			end
		else
			traveled = t * speed
		end
		local pos = proj.origin + dir * traveled
		local grav = tonumber(proj.gravity) or 0
		if grav > 0 then
			pos = pos + Vector3.new(0, -0.5 * grav * t * t, 0)
		end
		return pos, traveled, instSpeed
	end
	function HitboxMath.solveProjectileThreat(proj, myPos, myVel, now, extraPad)
		local elapsed = math.max(0, now - proj.bornAt)
		local speed = math.max(tonumber(proj.speed) or 150, 1)
		local dir = proj.dir
		if not dir or dir.Magnitude < 1e-4 then
			return false, 999, 999
		end
		dir = dir.Unit
		local curPos, traveled, instSpeed = HitboxMath.getProjectilePos(proj, elapsed)
		local maxRange = tonumber(proj.maxRange) or 160
		if traveled > maxRange + 8 then
			return false, -1, 999
		end
		local grav = tonumber(proj.gravity) or 0
		local projVel = dir * instSpeed + ((grav > 0) and Vector3.new(0, -grav * elapsed, 0) or Vector3.zero)
		local relVel = projVel - (myVel or Vector3.zero) * 0.65
		local yScale = proj.tallCylinder and 0.38 or 0.62
		local relVelScaled = Vector3.new(relVel.X, relVel.Y * yScale, relVel.Z)
		local relSpeedSq = relVelScaled:Dot(relVelScaled)
		local rawToMe = myPos - curPos
		local toMe = Vector3.new(rawToMe.X, rawToMe.Y * yScale, rawToMe.Z)
		local effRadius = (tonumber(proj.radius) or 4.5) + 2.2 + (tonumber(extraPad) or 0)
		local curDist = toMe.Magnitude
		if curDist <= effRadius then
			return true, 0.0, curDist
		end
		local worldAlong = rawToMe:Dot(dir)
		if worldAlong < -effRadius then
			return false, -1, curDist
		end
		if relSpeedSq < 1.0 then
			return false, 999, curDist
		end
		local tClosest = toMe:Dot(relVelScaled) / relSpeedSq
		if tClosest < -0.04 then
			return false, 999, curDist
		end
		local tClamped = math.max(0, tClosest)
		local closestSep = (toMe - relVelScaled * tClamped).Magnitude
		if grav > 0 and tClamped > 0.06 and tClamped <= 2.5 then
			local predProj = HitboxMath.getProjectilePos(proj, elapsed + tClamped)
			local predMe = myPos + (myVel or Vector3.zero) * (tClamped * 0.65)
			local pDelta = predMe - predProj
			local pSep = Vector3.new(pDelta.X, pDelta.Y * yScale, pDelta.Z).Magnitude
			closestSep = math.min(closestSep, pSep)
		end
		if closestSep > effRadius then
			return false, tClamped, closestSep
		end
		local halfChordSq = math.max(0, effRadius * effRadius - closestSep * closestSep)
		local dtBack = math.sqrt(halfChordSq / relSpeedSq)
		local tEnter = math.max(0, tClosest - dtBack)
		if traveled + tEnter * speed > maxRange + effRadius then
			return false, 999, curDist
		end
		return true, tEnter, closestSep
	end
	function HitboxMath.evaluateMeleeOrBeam(attPos, attLook, attVel, myPos, myVel, etaSec, spec, extraPad)
		local dt = math.clamp(tonumber(etaSec) or 0, 0, 0.45)
		local isDive = (spec and spec.aerialDive == true)
		local maxAttSpd = isDive and 85 or 55
		local aVelXZ = attVel and Vector3.new(attVel.X, 0, attVel.Z) or Vector3.zero
		local mVelXZ = myVel and Vector3.new(myVel.X, 0, myVel.Z) or Vector3.zero
		if aVelXZ.Magnitude > maxAttSpd then aVelXZ = aVelXZ.Unit * maxAttSpd end
		if mVelXZ.Magnitude > 55 then mVelXZ = mVelXZ.Unit * 55 end
		local aVelY = (isDive and attVel) and math.clamp(attVel.Y, -90, 40) or 0
		local predAtt = attPos + Vector3.new(aVelXZ.X, aVelY, aVelXZ.Z) * (dt * 0.75)
		local predMe  = myPos + mVelXZ * (dt * 0.65)
		local curDelta = myPos - attPos
		local predDelta = predMe - predAtt
		local curDist = curDelta.Magnitude
		local predDist = predDelta.Magnitude
		local dy = math.abs(predDelta.Y)
		local pad = tonumber(extraPad) or 2.0
		local shape = spec.shape or "lane"
		local reach = (tonumber(spec.reach) or 9.0) + pad
		local width = (tonumber(spec.width) or 7.0) + pad * 0.75
		if spec.groundOnly and (myPos.Y - attPos.Y) > 6.5 then
			return false, curDist, 180
		end
		if shape == "circle" then
			local circleMaxDy = tonumber(spec.maxDy) or math.max(reach * 0.95, 14.0)
			if dy > circleMaxDy then
				return false, curDist, 180
			end
		elseif shape ~= "ray" then
			local maxDy = tonumber(spec.maxDy) or (isDive and 34.0 or (11.5 + pad))
			if dy > maxDy then
				return false, curDist, 180
			end
		end
		local lookXZ = flatVec(attLook or Vector3.new(0, 0, -1))
		if lookXZ.Magnitude < 1e-3 then
			lookXZ = Vector3.new(0, 0, -1)
		else
			lookXZ = lookXZ.Unit
		end
		local toMeXZ = flatVec(predDelta)
		local distXZ = toMeXZ.Magnitude
		local curDistXZ = flatVec(curDelta).Magnitude
		local facingDeg = 0
		if distXZ > 0.05 then
			local dot = math.clamp(lookXZ:Dot(toMeXZ / distXZ), -1, 1)
			facingDeg = math.deg(math.acos(dot))
		end
		if math.min(curDistXZ, distXZ) <= 2.6 + pad * 0.25 and dy <= 7.5 then
			return true, curDist, facingDeg
		end
		if shape == "circle" then
			local hit = (math.min(curDistXZ, distXZ) <= reach)
			return hit, curDist, facingDeg
		elseif shape == "cone" then
			local halfAngle = math.clamp(math.deg(math.atan2(width * 0.5, math.max(reach * 0.65, 2.0))), 28, 75)
			local hit = (math.min(curDist, predDist) <= reach) and (facingDeg <= halfAngle)
			return hit, curDist, facingDeg
		elseif shape == "ray" then
			local look3 = (attLook and attLook.Magnitude > 1e-3) and attLook.Unit or lookXZ
			local segEnd = predAtt + look3 * reach
			local perpDist = HitboxMath.pointToSegment(predMe, predAtt - look3 * 1.5, segEnd)
			local hit = (perpDist <= width * 0.5 + 1.2)
			return hit, curDist, facingDeg
		else
			local closeMelee = (math.min(curDistXZ, distXZ) <= (spec.turnsToMe and reach or math.clamp(reach, 5.8, 9.0)))
			local maxDeg = closeMelee and (spec.turnsToMe and 180 or 150) or 105
			if facingDeg > maxDeg then
				return false, curDist, facingDeg
			end
			if closeMelee then
				return true, curDist, facingDeg
			end
			local curToMeXZ = flatVec(curDelta)
			local fwdPred = toMeXZ:Dot(lookXZ)
			local fwdCur = curToMeXZ:Dot(lookXZ)
			local rightXZ = Vector3.new(-lookXZ.Z, 0, lookXZ.X)
			local latPred = math.abs(toMeXZ:Dot(rightXZ))
			local latCur = math.abs(curToMeXZ:Dot(rightXZ))
			local halfW = width * 0.5 + 0.9
			local minFwd = -1.2
			local hitPred = (fwdPred >= minFwd) and (fwdPred <= reach) and (latPred <= halfW)
			local hitCur  = (fwdCur >= minFwd) and (fwdCur <= reach) and (latCur <= halfW)
			return (hitPred or hitCur), curDist, facingDeg
		end
	end
	local vizFolder = nil
	local vizPool = {}
	local function ensureVizFolder()
		ClientCtx.elevateThread()
		if vizFolder and vizFolder.Parent then return vizFolder end
		vizFolder = Instance.new("Folder")
		vizFolder.Name = "CalamityHitboxViz"
		vizFolder:SetAttribute("FluffyOwner", "Calamity")
		vizFolder.Parent = ClientCtx.get3dOverlayParent()
		return vizFolder
	end
	regCleanup(function()
		ClientCtx.elevateThread()
		if vizFolder then
			pcall(function() vizFolder:Destroy() end)
			vizFolder = nil
		end
		table.clear(vizPool)
	end)
	function HitboxMath.clearVisualizer()
		ClientCtx.elevateThread()
		for _, item in ipairs(vizPool) do
			if item.box then item.box.Visible = false end
			if item.cyl then item.cyl.Visible = false end
			if item.line then item.line.Visible = false end
		end
	end
	function HitboxMath.renderThreats(threats, anchorPart)
		ClientCtx.elevateThread()
		if not S.parry.showHitboxes or ClientCtx.Unloading or ClientCtx.Unloaded then
			HitboxMath.clearVisualizer()
			return
		end
		local myHrp = anchorPart
		if not myHrp or not myHrp.Parent then
			local ch = LocalPlayer.Character
			myHrp = ch and (ch:FindFirstChild("HumanoidRootPart") or ch.PrimaryPart)
		end
		if not myHrp or not myHrp:IsA("BasePart") then
			HitboxMath.clearVisualizer()
			return
		end
		local folder = ensureVizFolder()
		local baseCF = myHrp.CFrame
		local idx = 0
		for _, th in ipairs(threats) do
			if idx >= 14 then break end
			local origin = th.curPos or th.origin
			if origin then
				idx = idx + 1
				local slot = vizPool[idx]
				if not slot or not slot.box or not slot.box.Parent then
					local box = Instance.new("BoxHandleAdornment")
					box.Name = "ThreatBox" .. idx
					box.AlwaysOnTop = true
					box.ZIndex = 4
					box.Transparency = 0.62
					box.Parent = folder
					local cyl = Instance.new("CylinderHandleAdornment")
					cyl.Name = "ThreatDisc" .. idx
					cyl.AlwaysOnTop = true
					cyl.ZIndex = 4
					cyl.Transparency = 0.60
					cyl.Height = 0.35
					cyl.Parent = folder
					local line = Instance.new("LineHandleAdornment")
					line.Name = "ThreatAxis" .. idx
					line.AlwaysOnTop = true
					line.ZIndex = 5
					line.Thickness = 3
					line.Transparency = 0.15
					line.Parent = folder
					slot = { box = box, cyl = cyl, line = line }
					vizPool[idx] = slot
				end
				local reach = math.clamp(tonumber(th.reach) or 9, 2, 110)
				local width = math.clamp(tonumber(th.width) or 7, 2, 60)
				local dir = th.dir or Vector3.new(0, 0, -1)
				local col = th.idlePreview and Color3.fromRGB(176, 170, 160)
					or (th.unparryable and Color3.fromRGB(226, 104, 86))
					or (th.triggered and Color3.fromRGB(130, 228, 162))
					or Color3.fromRGB(232, 200, 130)
				slot.box.Adornee = myHrp
				slot.cyl.Adornee = myHrp
				slot.line.Adornee = myHrp
				if th.shape == "circle" or th.shape == "lockon" then
					local discPos = (th.shape == "lockon") and myHrp.Position or origin
					local worldDiscCF = CFrame.new(discPos - Vector3.new(0, 2.2, 0)) * CFrame.Angles(math.rad(90), 0, 0)
					slot.cyl.Radius = (th.shape == "lockon") and 4.5 or reach
					slot.cyl.Height = th.idlePreview and 0.18 or 0.45
					slot.cyl.Color3 = col
					slot.cyl.Transparency = th.idlePreview and 0.80 or 0.60
					slot.cyl.CFrame = baseCF:ToObjectSpace(worldDiscCF)
					slot.cyl.Visible = true
					slot.box.Visible = false
					slot.line.Visible = false
				else
					local axis
					if th.shape == "ray" or th.keepPitch then
						axis = (dir.Magnitude > 1e-3) and dir.Unit or Vector3.new(0, 0, -1)
					else
						local flat = Vector3.new(dir.X, 0, dir.Z)
						axis = (flat.Magnitude < 0.01) and Vector3.new(0, 0, -1) or flat.Unit
					end
					local len = math.min(reach, 85)
					local worldBoxCF = CFrame.lookAt(origin + axis * (len * 0.5), origin + axis * (len + 1))
					local worldLineCF = CFrame.lookAt(origin, origin + axis * len)
					slot.box.Size = Vector3.new(math.max(width, 2.4), th.idlePreview and 0.25 or 4.8, len)
					slot.box.Color3 = col
					slot.box.Transparency = th.idlePreview and 0.82 or 0.64
					slot.box.CFrame = baseCF:ToObjectSpace(worldBoxCF)
					slot.box.Visible = true
					slot.line.Length = len
					slot.line.Color3 = col
					slot.line.Transparency = th.idlePreview and 0.55 or 0.15
					slot.line.CFrame = baseCF:ToObjectSpace(worldLineCF)
					slot.line.Visible = true
					slot.cyl.Visible = false
				end
			end
		end
		for j = idx + 1, #vizPool do
			local s = vizPool[j]
			if s then
				if s.box then s.box.Visible = false end
				if s.cyl then s.cyl.Visible = false end
				if s.line then s.line.Visible = false end
			end
		end
	end
end
local HitLearn = { accepted = 0 }
ClientCtx.HitLearn = HitLearn
do
	local HttpService = game:GetService("HttpService")
	local EARLIEST     = 0.08
	local SAME_HIT     = 0.05
	local CLUSTER_HALF = 0.05
	local MIN_AGREE    = 3
	local MIN_SHARE    = 0.25
	local MAX_HITS     = 6
	local RING_SIZE    = 24
	local MAX_SHIFT    = 0.18
	local MAX_STRETCH  = 3
	local SAVE_EVERY   = 30
	local DIR          = "Fluffy"
	local SUBDIR       = "Fluffy/calamity"
	local FILE         = ("%s/hit_times_%d.json"):format(SUBDIR, game.PlaceVersion)
	local swings  = setmetatable({}, { __mode = "k" })
	local samples = {}
	local learned = {}
	local reaches = {}
	local dirty, lastSaveAt = false, os.clock()
	local function findHits(ring)
		local rest = table.clone(ring)
		table.sort(rest)
		local need = math.max(MIN_AGREE, #ring * MIN_SHARE)
		local found = {}
		while #found < MAX_HITS do
			local bestFrom, bestCount = 0, 0
			for i = 1, #rest do
				local j = i
				while rest[j + 1] and rest[j + 1] - rest[i] <= CLUSTER_HALF * 2 do j = j + 1 end
				if j - i + 1 > bestCount then bestFrom, bestCount = i, j - i + 1 end
			end
			if bestCount < need then break end
			local center = rest[bestFrom + math.floor(bestCount / 2)]
			found[#found + 1] = center
			local left = {}
			for _, v in ipairs(rest) do
				if math.abs(v - center) > CLUSTER_HALF * 2 then left[#left + 1] = v end
			end
			rest = left
		end
		table.sort(found)
		return #found > 0 and found or nil
	end
	local function rebuild(animId)
		local s = samples[animId]
		learned[animId] = findHits(s.t)
		local far = table.clone(s.d)
		table.sort(far)
		reaches[animId] = #far >= MIN_AGREE and far[math.ceil(#far * 0.75)] or nil
	end
	function HitLearn.addSample(animId, position, studs)
		local s = samples[animId]
		if not s then
			s = { t = {}, d = {} }
			samples[animId] = s
		end
		s.t[#s.t + 1] = position
		s.d[#s.d + 1] = studs
		if #s.t > RING_SIZE then
			table.remove(s.t, 1)
			table.remove(s.d, 1)
		end
		rebuild(animId)
		HitLearn.accepted = HitLearn.accepted + 1
		dirty = true
	end
	function HitLearn.watch(model, track, animId)
		local cur = swings[model]
		if cur and cur.track == track then return end
		local spd = math.max(math.abs(tonumber(track.Speed) or 1), 0.1)
		swings[model] = { track = track, animId = animId, lastHitAt = 0, startedAt = os.clock() - (track.TimePosition / spd), speed = spd }
	end
	function HitLearn.hitLanded(attacker, victim, now)
		local swing = attacker and swings[attacker]
		if not swing or now - swing.lastHitAt < SAME_HIT then return end
		local track = swing.track
		local pos = track.IsPlaying and track.TimePosition or ((now - swing.startedAt) * (swing.speed or 1))
		if pos > track.Length - 0.04 then return end
		local a, v = attacker:FindFirstChild("HumanoidRootPart"), victim and victim:FindFirstChild("HumanoidRootPart")
		if pos < EARLIEST or not a or not v then return end
		swing.lastHitAt = now
		HitLearn.addSample(swing.animId, pos, Vector3.new(a.Position.X - v.Position.X, 0, a.Position.Z - v.Position.Z).Magnitude)
	end
	local HIT_MARKERS = { Hit = true, HitFrame = true, AttackFrame = true, FinalHit = true }
	local clipHits = {}
	function HitLearn.clipHitTimes(animId)
		if clipHits[animId] ~= nil then
			local known = clipHits[animId]
			if type(known) ~= "number" then return known end
			if os.clock() - known < 0.4 then return nil end
			return false
		end
		clipHits[animId] = os.clock()
		task.spawn(function()
			ClientCtx.elevateThread()
			local ok, clip = pcall(function()
				return game:GetService("AnimationClipProvider"):GetAnimationClipAsync("rbxassetid://" .. animId)
			end)
			local times, any = {}, false
			if ok and clip and clip:IsA("KeyframeSequence") then
				for _, frame in ipairs(clip:GetKeyframes()) do
					for _, marker in ipairs(frame:GetMarkers()) do
						any = true
						if HIT_MARKERS[marker.Name:match("^%a+")] then times[#times + 1] = frame.Time end
					end
				end
				table.sort(times)
			end
			clipHits[animId] = any and times or false
		end)
		return nil
	end
	function HitLearn.hitTimes(animId, listed, single)
		local seen = learned[animId]
		if not seen or not listed then return seen or listed end
		local out, used = {}, {}
		for i, t in ipairs(listed) do
			local best, gap = nil, MAX_SHIFT
			for j, s in ipairs(seen) do
				if not used[j] and math.abs(s - t) <= gap then best, gap = j, math.abs(s - t) end
			end
			if best then used[best] = true end
			out[i] = best and seen[best] or t
		end
		for j, s in ipairs(seen) do
			if not used[j] and not single then out[#out + 1] = s end
		end
		table.sort(out)
		return out
	end
	function HitLearn.reach(animId, listed)
		return math.clamp(reaches[animId] or 0, listed, listed + MAX_STRETCH)
	end
	function HitLearn.save()
		if not dirty or type(writefile) ~= "function" then return end
		dirty, lastSaveAt = false, os.clock()
		pcall(function()
			if not isfolder(DIR) then makefolder(DIR) end
			if not isfolder(SUBDIR) then makefolder(SUBDIR) end
			writefile(FILE, HttpService:JSONEncode(samples))
		end)
	end
	local ok, stored = pcall(function()
		local files, all = {}, {}
		for _, path in ipairs(type(listfiles) == "function" and isfolder(SUBDIR) and listfiles(SUBDIR) or { isfile(FILE) and FILE or nil }) do
			local version = tonumber(tostring(path):match("hit_times_(%d+)%.json$"))
			if version and version <= game.PlaceVersion then files[#files + 1] = { version = version, path = path } end
		end
		table.sort(files, function(a, b) return a.version > b.version end)
		for _, file in ipairs(files) do
			local read, old = pcall(function() return HttpService:JSONDecode(readfile(file.path)) end)
			for animId, s in pairs(read and type(old) == "table" and old or {}) do
				if type(s) == "table" and type(s.t) == "table" and (not all[animId] or #all[animId].t < MIN_AGREE) then all[animId] = s end
			end
		end
		return all
	end)
	for animId, s in pairs(ok and type(stored) == "table" and stored or {}) do
		if type(s) == "table" and type(s.t) == "table" and type(s.d) == "table" and #s.t == #s.d then
			local clean = { t = {}, d = {} }
			for i, t in ipairs(s.t) do
				if type(t) == "number" and type(s.d[i]) == "number" then
					clean.t[#clean.t + 1], clean.d[#clean.d + 1] = t, s.d[i]
				end
			end
			if #clean.t > 0 then
				samples[animId] = clean
				rebuild(animId)
			end
		end
	end
	regConn(RunService.Heartbeat:Connect(function()
		if dirty and os.clock() - lastSaveAt >= SAVE_EVERY then HitLearn.save() end
	end))
	regCleanup(HitLearn.save)
end
local ParryEngine = {
	activeThreats     = {},
	activeProjectiles = {},
	activeCounters    = {},
	ownSummonUntil    = {},
	staggeredUntil    = setmetatable({}, { __mode = "k" }),
	chargingUntil     = setmetatable({}, { __mode = "k" }),
	burningBladeUntil = setmetatable({}, { __mode = "k" }),
	dangerZones       = setmetatable({}, { __mode = "k" }),
	watchedEntities   = {},
	visualThreats     = {},
	nextThreatId      = 0,
	lastAction        = nil,
	lastHudSummary    = "Idle",
	Telemetry = {
		schemaVersion = 5,
		stats = {
			parry        = 0,
			perfectParry = 0,
			perfectDodge = 0,
			block        = 0,
			hit          = 0,
			guardbreak   = 0,
			defBlock     = 0,
			defDodge     = 0,
			feintCancel  = 0,
			unhandledHit = 0,
			skip         = 0,
			deltaCount   = 0,
			deltaSumMs   = 0,
		},
		skipReasons   = {},
		recentPackets = {},
		logs          = {},
		maxRetained   = 350,
		seq           = 0,
		dropped       = 0,
	},
}
ClientCtx.ParryEngine = ParryEngine
do
	local GameAdapter       = ClientCtx.GameAdapter
	local AnimCatalog       = ClientCtx.AnimCatalog
	local ReplicatorCatalog = ClientCtx.ReplicatorCatalog
	local HitboxMath        = ClientCtx.HitboxMath
	local HitLearn          = ClientCtx.HitLearn
	local Telemetry         = ParryEngine.Telemetry
	local rng               = Random.new()
	local engineState = {
		lastOutcomeClock = 0,
		lastTrackSweepAt = 0,
		lastStepClock    = os.clock(),
		lagDt            = 0.016,
		candidates       = {},
		posTrail         = {},
		bloodPackPos     = {},
		mahoRitualPos    = {},
		judgementScale   = {},
		thrownToolPos    = {},
		didLoopTracks    = setmetatable({}, { __mode = "k" }),
		triggeredTracks  = setmetatable({}, { __mode = "k" }),
		lastTriggeredBy  = setmetatable({}, { __mode = "k" }),
		instanceIds      = setmetatable({}, { __mode = "k" }),
		lastTojiSwap     = setmetatable({}, { __mode = "k" }),
		lastTmStart      = setmetatable({}, { __mode = "k" }),
		lastLockonBy     = setmetatable({}, { __mode = "k" }),
		nextInstId       = 0,
		lastSerpentErupt = nil,
	}
	local function instUid(obj)
		if obj == nil then return "nil" end
		if typeof(obj) == "Instance" then
			local uid = engineState.instanceIds[obj]
			if not uid then
				engineState.nextInstId = engineState.nextInstId + 1
				uid = "I" .. tostring(engineState.nextInstId)
				engineState.instanceIds[obj] = uid
			end
			return uid
		end
		return tostring(obj)
	end
	local FRIENDLY_TAGS = { "WeaponShop_Keeper", "FoodShop_Keeper", "Tailor_Keeper", "BM_Vendor" }
	local WATCH_TAGS    = { "Boss", "Entity", "Beast", "MahoragaBoss", "OgiBoss" }
	local SHIKIGAMI_PATTERNS = { "Nue", "Rika", "Shadow", "Mahoraga", "DivineDog", "GreatSerpent", "MaxElephant", "PiercingOx", "RoundDeer", "Toad", "Rabbit" }
	local function round1(n)
		return math.floor((tonumber(n) or 0) * 10 + 0.5) / 10
	end
	local function roundMs(sec)
		return math.floor((tonumber(sec) or 0) * 1000 + 0.5)
	end
	local function pushLog(entry)
		Telemetry.seq = Telemetry.seq + 1
		entry.seq  = Telemetry.seq
		entry.clk  = math.floor(os.clock() * 1000 + 0.5) / 1000
		entry.ts   = os.date("%H:%M:%S")
		entry.ping = ClientCtx.getPingMs()
		local Diag = ClientCtx.Diag
		if Diag and Diag.enabled then
			local copy, skipped = table.clone(entry), entry.kind == "SKIP"
			copy.clk, copy.ts = nil, nil
			Diag.log(skipped and "skip" or "defense", copy, not skipped)
			Diag.verdict(entry.ev or entry.kind)
		end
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
		table.clear(Telemetry.recentPackets)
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
			wireRttMs     = ClientCtx.getWireRttMs and ClientCtx.getWireRttMs() or ClientCtx.getPingMs(),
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
	ParryEngine.CombatLog       = Telemetry
	ParryEngine.resetCombatLog  = ParryEngine.resetTelemetry
	ParryEngine.exportCombatLog = ParryEngine.exportTelemetryJson
	function ParryEngine.isInCounterStance(model, now)
		if not model then return false end
		if model:GetAttribute("ShadowStance") == true then
			return true
		end
		local exp = ParryEngine.activeCounters[model]
		if not exp then return false end
		if (now or os.clock()) <= exp then
			return true
		end
		ParryEngine.activeCounters[model] = nil
		return false
	end
	local function isTruthyAttr(v)
		return v ~= nil and v ~= false and v ~= ""
	end
	local function isPartyAllyOwner(ownerVal, myChar)
		if ownerVal == nil then return false end
		local myParty = LocalPlayer:GetAttribute("PartyId") or LocalPlayer:GetAttribute("Party")
		if not isTruthyAttr(myParty) then return false end
		if myChar and isTruthyAttr(myChar:GetAttribute("Sparring")) then return false end
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and (ownerVal == plr.UserId or ownerVal == plr.Name) then
				local pChar = plr.Character
				local theirParty = plr:GetAttribute("PartyId") or plr:GetAttribute("Party") or (pChar and pChar:GetAttribute("PartyId"))
				local sparring = pChar and isTruthyAttr(pChar:GetAttribute("Sparring"))
				if theirParty == myParty and not sparring then
					return true
				end
			end
		end
		return false
	end
	local function isLocalPlayersRikaClone(model, myChar)
		if not myChar or myChar:GetAttribute("RikaDrawn") ~= true then return false end
		if model.Name ~= "Rika" then return false end
		local rRoot = GameAdapter.getModelRoot(model)
		local myRoot = GameAdapter.getModelRoot(myChar)
		if not rRoot or not myRoot then return true end
		local myDist = (rRoot.Position - myRoot.Position).Magnitude
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and plr.Character and plr.Character:GetAttribute("RikaDrawn") == true then
				local oRoot = GameAdapter.getModelRoot(plr.Character)
				if oRoot and (rRoot.Position - oRoot.Position).Magnitude + 2.0 < myDist then
					return false
				end
			end
		end
		return myDist <= 42
	end
	local function npcIsAfterMe(npc)
		local root = npc and GameAdapter.getModelRoot(npc)
		if not root or Players:GetPlayerFromCharacter(npc) then return false end
		local mine, closest = nil, math.huge
		for _, p in ipairs(Players:GetPlayers()) do
			local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			local d = r and (r.Position - root.Position).Magnitude
			if d and p == LocalPlayer then mine = d end
			if d and d < closest then closest = d end
		end
		return mine ~= nil and mine <= closest
	end
	local function getModelScaleFactor(model)
		if not model then return 1.0 end
		if model:GetAttribute("Mammoth") == nil and model:GetAttribute("SpecialEncounter") == nil then
			return 1.0
		end
		local ok, sc = pcall(function() return model:GetScale() end)
		local s = (ok and type(sc) == "number" and sc > 1.2) and math.clamp(sc, 1.0, 5.5) or 4.2
		return 1.0 + (s - 1.0) * 0.55
	end
	function ParryEngine.classifyEntity(model, isAttacking)
		if typeof(model) ~= "Instance" or not model:IsA("Model") then
			return nil, false
		end
		local mName = model.Name
		if mName == "MammothCopy" or mName == "MammothFlight" then
			return "visual_clone", false
		end
		local myChar = LocalPlayer.Character
		if model == myChar then
			return "self", false
		end
		if myChar then
			local myFight = myChar:GetAttribute("InBossFight")
			local theirFight = model:GetAttribute("InBossFight")
			if (myFight ~= nil or theirFight ~= nil) and myFight ~= theirFight then
				return "other_instance", false
			end
		end
		local ownerId = model:GetAttribute("SummonOf")
			or model:GetAttribute("FullOf")
			or model:GetAttribute("OwnerId")
			or model:GetAttribute("OwnerUserId")
			or model:GetAttribute("Owner")
		local summoner = model:GetAttribute("Summoner")
		if ownerId == LocalPlayer.UserId or ownerId == LocalPlayer.Name or summoner == LocalPlayer.Name or summoner == LocalPlayer.UserId then
			return "ally_summon", false
		end
		if mName == ("Rika_" .. LocalPlayer.Name) or isLocalPlayersRikaClone(model, myChar) then
			return "ally_summon", false
		end
		if isPartyAllyOwner(ownerId, myChar) or isPartyAllyOwner(summoner, myChar) then
			return "ally_summon", false
		end
		local plr = Players:GetPlayerFromCharacter(model)
		if plr then
			if plr == LocalPlayer then return "self", false end
			local myParty = LocalPlayer:GetAttribute("PartyId") or LocalPlayer:GetAttribute("Party")
			local theirParty = plr:GetAttribute("PartyId") or plr:GetAttribute("Party") or model:GetAttribute("PartyId")
			local sparring = (myChar and isTruthyAttr(myChar:GetAttribute("Sparring"))) or isTruthyAttr(model:GetAttribute("Sparring"))
			if isTruthyAttr(myParty) and myParty == theirParty and not sparring then
				return "party_ally", false
			end
			return "player", S.parry.parryPlayers == true
		end
		for _, tag in ipairs(FRIENDLY_TAGS) do
			if CollectionService:HasTag(model, tag) then
				return "friendly_npc", false
			end
		end
		local faction = tostring(model:GetAttribute("Faction") or "")
		if faction == "Ally" or faction == "Civilian" or faction == "Friendly"
			or model:GetAttribute("Ally") == true
			or model:GetAttribute("Friendly") == true
			or model:GetAttribute("EscortAlly") == true
			or model:GetAttribute("Escort") ~= nil
			or model:GetAttribute("EscortOf") ~= nil
			or model:GetAttribute("MissionEscort") ~= nil
			or model:GetAttribute("Witness") == true
			or model:GetAttribute("StoryPerson") ~= nil
			or model:GetAttribute("Assessor") ~= nil
		then
			return "friendly_npc", false
		end
		if model:GetAttribute("Civilian") == true
			and model:GetAttribute("Disguised") ~= true
			and model:GetAttribute("CurseUser") ~= true
		then
			return "friendly_npc", false
		end
		if model:GetAttribute("KaisenFolk") == true or faction == "Kaisen" then
			local kState = tostring(model:GetAttribute("KaisenState") or "")
			if kState == "escort" then
				return "friendly_npc", false
			end
			if not isAttacking then
				local kAggro = model:GetAttribute("KaisenAggro")
				local isHostileKaisen = (kState == "fight")
					or (kAggro ~= nil and kAggro ~= 0 and kAggro ~= false)
					or (model:GetAttribute("InCombat") == true)
					or (model:GetAttribute("HasWeapon") == true)
				if not isHostileKaisen then
					return "friendly_npc", false
				end
			end
		end
		local isBossModel = CollectionService:HasTag(model, "Boss")
			or CollectionService:HasTag(model, "MahoragaBoss")
			or CollectionService:HasTag(model, "OgiBoss")
			or model:GetAttribute("Boss") ~= nil
			or model:GetAttribute("BossId") ~= nil
			or model:GetAttribute("ChallengeBoss") ~= nil
		if model:GetAttribute("CurseUser") == true
			or model:GetAttribute("CurseUserGrade") ~= nil
			or faction == "CurseUser"
			or model:GetAttribute("RaidFoe") ~= nil
		then
			return "npc", S.parry.parryNpcs == true
		end
		local parentName = model.Parent and model.Parent.Name or ""
		local isShikigami = (parentName == "TenShadows")
			or (model:GetAttribute("Shikigami") ~= nil and model:GetAttribute("Shikigami") ~= false)
			or (model:GetAttribute("FullSummon") ~= nil)
		if not isShikigami then
			for _, pat in ipairs(SHIKIGAMI_PATTERNS) do
				if mName:find(pat, 1, true) then
					isShikigami = true
					break
				end
			end
		end
		if isShikigami and os.clock() < (ParryEngine.ownSummonUntil[mName:sub(1, 6)] or 0) then
			return "ally_summon", false
		end
		if isShikigami then
			return "shikigami", (S.parry.parryShikigami == true) or (isBossModel and S.parry.parryNpcs == true)
		end
		if CollectionService:HasTag(model, "Beast")
			or model:GetAttribute("Beast") ~= nil
			or model:GetAttribute("CurseGrade") ~= nil
			or model:GetAttribute("Vengeful") == "Spirit"
			or model:GetAttribute("SpecialEncounter") ~= nil
			or model:GetAttribute("CursePersona") ~= nil
			or model:GetAttribute("Curse") == true
			or model:GetAttribute("Mammoth") ~= nil
			or mName:find("Curse", 1, true)
		then
			return "curse", (S.parry.parryCurses == true) or (isBossModel and S.parry.parryNpcs == true)
		end
		return "npc", S.parry.parryNpcs == true
	end
	local function isAttackerIncapacitated(model)
		if not model or not model.Parent then return true end
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health <= 0 then return true end
		if model:GetAttribute("Died") or model:GetAttribute("Ragdolled") == true then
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
			if props.Unparryable == true or props.MUnparry == true then
				return true
			end
		end
		if model then
			if model:GetAttribute("MUnparry") == true or model:GetAttribute("Unparryable") == true then
				return true
			end
		end
		return false
	end
	function ParryEngine.computeTriggerWindows(effParryWin, pingMs, cfg, hasPerfectParry, lagDt)
		cfg = cfg or S.parry
		local pWin = tonumber(effParryWin) or AC_LIMITS.guard.baseParryWindowSec
		local pingSec = (math.clamp(tonumber(pingMs) or 55, 0, 650)) / 1000
		local pingCompSec = (cfg.pingComp ~= false) and (pingSec * (tonumber(cfg.pingWeight) or 1)) or 0
		local leadSec = (tonumber(cfg.leadMs) or 18) / 1000
		local dtPad = math.clamp(math.max(0, (tonumber(lagDt) or 0) - 0.022) * 0.90, 0, 0.045)
		local coreParrySec
		if (cfg.aimPerfectParry ~= false) and (hasPerfectParry ~= false) then
			coreParrySec = math.min(0.068, pWin * 0.68)
		else
			coreParrySec = math.min(0.085, pWin * 0.34)
		end
		local coreDodgeSec = 0.070
		local parryTriggerSec = math.clamp(coreParrySec + leadSec + pingCompSec + dtPad, 0.050, 0.52)
		local dodgeTriggerSec = math.clamp(coreDodgeSec + leadSec + pingCompSec + dtPad, 0.075, 0.55)
		return parryTriggerSec, dodgeTriggerSec, pingCompSec
	end
	function ParryEngine.chooseAction(threat, defState, cfg, eta, effParryWin)
		cfg = cfg or S.parry
		if not defState or not defState.ok then
			return nil, (defState and defState.reason) or "incapacitated"
		end
		local mode = cfg.mode or "Smart (Parry+Dodge)"
		local mustDodge = (threat.unparryable == true)
			or (threat.isGrab == true)
			or (threat.resp == "dodge")
		if threat.lowYield and not mustDodge and defState.canParry and not defState.ourBlockHeld then
			return nil, "rarely lands"
		end
		if defState.guardRefused and mode ~= "Parry Only" and defState.canDodge then
			return "Dodge", "Guard refused: " .. tostring(defState.guardRefused)
		end
		local canGuardBlock = (defState.canBlock == true)
			and (not threat.unparryable)
			and (not threat.isGrab)
			and (not threat.blockBypass)
			and (not threat.guardbreak)
			and ((tonumber(defState.posture) or 0) < 82)
		if mode == "Dodge Only" then
			if defState.canDodge then
				return "Dodge", "Dodge Only mode"
			end
			return nil, "Dodge unavailable"
		elseif mode == "Parry Only" then
			if threat.unparryable then
				return nil, "Unparryable (Parry Only)"
			end
			if defState.canParry then
				return "Parry", nil
			elseif canGuardBlock then
				return "Block", "Parry CD guard fallback"
			end
			return nil, "Parry unavailable"
		else
			if threat.resp == "block" and not mustDodge then
				if canGuardBlock then
					return "Block", "Can only be blocked"
				elseif defState.canDodge then
					return "Dodge", "Block unavailable"
				end
				return defState.canBlock and "Block" or nil, "Last resort guard"
			elseif mustDodge then
				if defState.canDodge then
					return "Dodge", threat.unparryable and "Unparryable" or "Dodge preferred"
				elseif (not threat.unparryable) and defState.canParry then
					return "Parry", "Dodge CD fallback"
				elseif canGuardBlock then
					return "Block", "Dodge CD guard fallback"
				end
				return nil, "Dodge unavailable for unparryable"
			else
				if defState.ourBlockHeld == true and (threat.blockBypass ~= true) then
					local effWin = tonumber(effParryWin) or AC_LIMITS.guard.baseParryWindowSec
					local heldAge = tonumber(defState.ourBlockAge) or 999
					local hitEta = math.max(tonumber(eta) or 0, 0)
					if (heldAge + hitEta) < (effWin - 0.045) then
						return "Parry", "held_cover"
					end
					if (not defState.canParry) and canGuardBlock then
						return "Block", "guard_hold_extend"
					end
					if (not defState.canParry) and (not threat.guardbreak) and heldAge < effWin then
						return nil, "already_blocking"
					end
				end
				if defState.canParry then
					return "Parry", nil
				elseif threat.piercesBlock and defState.canDodge then
					return "Dodge", "Parry CD pierce dodge"
				elseif canGuardBlock then
					return "Block", "Parry CD guard fallback"
				elseif defState.canDodge then
					return "Dodge", "Block unavailable"
				elseif defState.canBlock and not threat.blockBypass then
					return "Block", "Last resort guard"
				end
				return nil, "All defenses on cooldown"
			end
		end
	end
	local function computeTrackRemainingSec(tPos, hitAtTrack, curSpd, slowFrom, slowTo, slowRate)
		if tPos >= hitAtTrack then
			return (hitAtTrack - tPos) / curSpd
		end
		if slowFrom and slowTo and slowRate and slowRate > 0 and slowRate < 0.99 and tPos < slowTo and hitAtTrack > slowFrom then
			local segStart = math.max(tPos, slowFrom)
			local segEnd   = math.min(hitAtTrack, slowTo)
			if segEnd > segStart then
				local pre    = math.max(0, segStart - tPos) / curSpd
				local slowed = (segEnd - segStart) / (curSpd * slowRate)
				local post   = math.max(0, hitAtTrack - segEnd) / curSpd
				return pre + slowed + post
			end
		end
		return (hitAtTrack - tPos) / curSpd
	end
	local function newThreatId()
		ParryEngine.nextThreatId = ParryEngine.nextThreatId + 1
		return ParryEngine.nextThreatId
	end
	local function sampleJitterSec()
		local maxJ = math.clamp(tonumber(S.parry.humanizerJitterMs) or 0, 0, 45)
		if maxJ <= 0 then return 0 end
		return (rng:NextNumber(0, maxJ)) / 1000
	end
	local function computeT0PreElapsed(props)
		if type(props) ~= "table" then return 0 end
		local ts = props.T0 or props.T or props.Start or props.Now
		if type(ts) ~= "number" or ts < 1e6 then return 0 end
		local okSrv, srvNow = pcall(Workspace.GetServerTimeNow, Workspace)
		if okSrv and type(srvNow) == "number" then
			return math.clamp(srvNow - ts, 0, 0.30)
		end
		return 0
	end
	local function findMatchingAnimThreat(attacker, bodyModel, targetDelay, withinSec, now)
		if not attacker and not bodyModel then return nil end
		local best, bestDiff = nil, withinSec or 1.35
		for _, th in pairs(ParryEngine.activeThreats) do
			if not th.triggered and not th.canceled
				and (th.attacker == attacker or (bodyModel and th.attacker == bodyModel))
			then
				local rem = (th.hitTime or now) - now
				local diff = targetDelay and math.abs(rem - targetDelay) or math.abs(rem)
				if diff <= bestDiff then
					best = th
					bestDiff = diff
				end
			end
		end
		return best
	end
	local function hasOtherImminentThreat(now, myPos, myVel)
		for _, th in pairs(ParryEngine.activeThreats) do
			if not th.canceled and not th.triggered and th.lastInBox then
				local eta = (th.hitTime or 999) - now
				if eta >= -0.02 and eta <= 0.24 then
					return true
				end
			end
		end
		if myPos then
			for _, proj in pairs(ParryEngine.activeProjectiles) do
				if not proj.triggered then
					local willHit, tEnter = HitboxMath.solveProjectileThreat(proj, myPos, myVel or Vector3.zero, now, 1.5)
					if willHit and tEnter <= 0.24 then
						return true
					end
				end
			end
		end
		return false
	end
	function ParryEngine.cancelAttackerThreats(attacker, replKey, reason, opts)
		local now = os.clock()
		local replId = opts and opts.replId
		local byIdOnly = opts and opts.cancelByIdOnly == true
		local windupOnly = opts and opts.cancelWindupOnly == true
		local onlyTrack = opts and opts.onlyTrack
		local cancelFollowups = opts and opts.cancelTrackFollowups == true
		if byIdOnly and replId == nil and not attacker then
			return
		end
		local canceledOurTarget = false
		for k, th in pairs(ParryEngine.activeThreats) do
			local match = false
			if onlyTrack then
				match = (th.track == onlyTrack)
			elseif byIdOnly and replId ~= nil then
				match = (th.replId == replId) and (replKey == nil or th.replKey == replKey)
			elseif windupOnly then
				match = (th.attacker == attacker) and (th.channel == "REPL_WINDUP") and (replKey == nil or th.replKey == replKey)
			elseif cancelFollowups then
				match = (th.attacker == attacker) and ((th.replKey == replKey) or (th.condFollowup == true and (th.hitIndex or 1) > 1))
			else
				match = (attacker ~= nil and th.attacker == attacker) and (replKey == nil or th.replKey == replKey)
				if (not match) and replId ~= nil and th.replId == replId and (replKey == nil or th.replKey == replKey) then
					match = true
				end
			end
			if match and not (opts and opts.bornBefore and th.bornAt > opts.bornBefore) then
				if th.triggered and (now - (th.triggeredAt or 0)) <= 0.26 then
					canceledOurTarget = true
				end
				th.canceled = true
				ParryEngine.activeThreats[k] = nil
			end
		end
		if (not onlyTrack) and (not windupOnly) then
			for pk, proj in pairs(ParryEngine.activeProjectiles) do
				local match = false
				if replId ~= nil and proj.replId ~= nil then
					match = (proj.replId == replId) and (replKey == nil or proj.replKey == replKey)
				elseif byIdOnly then
					match = (replId ~= nil and proj.replId == replId)
				elseif replKey and attacker then
					match = (proj.attacker == attacker and proj.replKey == replKey)
				end
				if match then
					ParryEngine.activeProjectiles[pk] = nil
				end
			end
		end
		if canceledOurTarget and S.parry.cancelOnFeint and GameAdapter.ourBlockHeld then
			local _, myHrp = GameAdapter.getLocalCharacter()
			local myPos = myHrp and myHrp.Position or nil
			local myVel = myHrp and myHrp.AssemblyLinearVelocity or nil
			if not hasOtherImminentThreat(now, myPos, myVel) then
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
	local function cancelConditionalFollowups(attacker)
		if not attacker then return end
		for k, th in pairs(ParryEngine.activeThreats) do
			if th.attacker == attacker and th.condFollowup and (th.hitIndex or 1) > 1 then
				th.canceled = true
				ParryEngine.activeThreats[k] = nil
			end
		end
	end
	local function ingestAnimationTrack(model, track, now, forceReingest)
		if not track or not model or model == LocalPlayer.Character then return end
		local anim = track.Animation
		local rawId = anim and anim.AnimationId
		local numId = AnimCatalog.extractId(rawId)
		if not numId then return end
		local counterSpec = AnimCatalog.getCounterStance(numId)
		if counterSpec then
			ParryEngine.activeCounters[model] = now + (counterSpec.duration or 0.9)
			return
		end
		if AnimCatalog.isNonThreat(numId) then
			return
		end
		local spec = AnimCatalog.getAttack(numId)
		if not spec or not (spec.looped or spec.cat == "weapon_ranged" or spec.cat == "skill_ranged" or spec.cat == "skill_beam") then
			HitLearn.watch(model, track, numId)
		end
		local entityCat, allowed = ParryEngine.classifyEntity(model, spec ~= nil)
		if not allowed then return end
		if not spec then
			local swapAt = engineState.lastTojiSwap[model]
			if swapAt and (now - swapAt) <= 0.30 then
				return
			end
			local prio = track.Priority
			local isAction = (prio == Enum.AnimationPriority.Action)
				or (prio == Enum.AnimationPriority.Action2)
				or (prio == Enum.AnimationPriority.Action3)
				or (prio == Enum.AnimationPriority.Action4)
			local clipLen = tonumber(track.Length) or 0
			local seen = HitLearn.hitTimes(numId)
			if not seen and (not isAction or clipLen < 0.26 or clipLen > 2.40) then
				return
			end
			local marked = not seen and HitLearn.clipHitTimes(numId)
			if not seen and (marked == nil or marked and #marked == 0) then return end
			local wName = tostring(model:GetAttribute("Weapon") or "Fist")
			local wReach = AnimCatalog.WEAPON_REACH[wName] or 8.5
			spec = {
				src    = ("Dynamic:%s(%s)"):format(wName, numId),
				cat    = "dynamic_action",
				hitAt  = seen and seen[1] or marked and marked[1] or math.clamp(clipLen * 0.42, 0.22, 0.54),
				len    = clipLen,
				multiHits = marked and #marked > 1 and { table.unpack(marked, 2, 6) } or nil,
				reach  = wReach + 1.5,
				width  = 7.0,
				shape  = "lane",
				resp   = "parry",
			}
		end
		if ParryEngine.activeCounters[model] then
			ParryEngine.activeCounters[model] = nil
		end
		if (spec.cat == "skill_aoe" or spec.cat == "domain") and not S.parry.parryAoE then return end
		if (spec.cat == "weapon_ranged" or spec.cat == "skill_ranged" or spec.cat == "skill_beam") and not S.parry.parryProjectiles then
			return
		end
		local rawSpeed = math.abs(tonumber(track.Speed) or 1)
		local tPos     = tonumber(track.TimePosition) or 0
		if rawSpeed < 0.05 then
			if spec.ignorePaused or spec.cat == "weapon_ranged" or track.Priority == Enum.AnimationPriority.Movement then
				return
			end
		end
		if spec.cat == "weapon_ranged" then
			local lockAt = engineState.lastLockonBy[model]
			if lockAt and (now - lockAt) <= 0.45 then
				return
			end
		end
		local speed = (rawSpeed >= 0.05) and rawSpeed or 1.0
		local runtimeUnparry = hasRuntimeUnparryable(model, nil)
		local scaleMult = getModelScaleFactor(model)
		local isLooped = (spec.looped == true) or (track.Looped == true)
		if isLooped and not engineState.didLoopTracks[track] then
			engineState.didLoopTracks[track] = true
			pcall(function()
				regConn(track.DidLoop:Connect(function()
					if not isAliveEpoch() then return end
					local tNow = os.clock()
					engineState.triggeredTracks[track] = nil
					for _, th in pairs(ParryEngine.activeThreats) do
						if th.track == track then
							th.triggered = false
							th.triggeredAt = nil
							th.chanceChecked = false
							th.chancePassed = nil
							th.lastTrackPos = 0
						end
					end
					ingestAnimationTrack(model, track, tNow, true)
				end))
			end)
		end
		if numId == "79138643787628" then
			local serpRoot = GameAdapter.getModelRoot(model)
			local serpPos = serpRoot and serpRoot.Position or nil
			if serpPos then
				local lastE = engineState.lastSerpentErupt
				if lastE and (now - lastE.at) <= 0.48 and (lastE.pos - serpPos).Magnitude <= 14.0 then
					return
				end
				for _, th in pairs(ParryEngine.activeThreats) do
					if not th.canceled and th.replKey == "Abilities/Ten-Shadows/Shadows"
						and th.src and th.src:find("Erupt", 1, true)
						and th.origin and (th.origin - serpPos).Magnitude <= 14.0
					then
						if th.triggered and (now - (th.triggeredAt or 0)) <= 0.48 then
							return
						end
						local remE = computeTrackRemainingSec(tPos, spec.hitAt, speed, spec.slowFrom, spec.slowTo, spec.slowRate)
						if remE > 0 then
							th.hitTime = math.min(th.hitTime or (now + remE), now + remE)
						end
						th.attacker = model
						th.attName = model.Name
						th.animId = numId
						return
					end
				end
			end
		end
		local hitTimes = { spec.hitAt }
		if type(spec.multiHits) == "table" then
			for _, mh in ipairs(spec.multiHits) do
				hitTimes[#hitTimes + 1] = mh
			end
		end
		hitTimes = HitLearn.hitTimes(numId, hitTimes, spec.cat == "weapon_m1")
		local trigMap = (not isLooped) and engineState.triggeredTracks[track] or nil
		local trackUid = instUid(track)
		for hitIdx, hitAtPos in ipairs(hitTimes) do
			local key = "ANIM:" .. trackUid .. "#" .. tostring(hitIdx)
			if (not forceReingest) and trigMap and trigMap[hitIdx] then
			elseif forceReingest or not ParryEngine.activeThreats[key] then
				local remSec = computeTrackRemainingSec(tPos, hitAtPos, speed, spec.slowFrom, spec.slowTo, spec.slowRate)
				if remSec >= -0.03 then
					local isGb = (spec.guardbreak == true) or (spec.gbHitIndex ~= nil and spec.gbHitIndex == hitIdx)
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
						lastTrackPos       = tPos,
						slowFrom           = spec.slowFrom,
						slowTo             = spec.slowTo,
						slowRate           = spec.slowRate,
						looped             = (spec.looped == true) or (track.Looped == true),
						condFollowup       = spec.condFollowup == true,
						aerialDive         = spec.aerialDive == true,
						lowYield           = spec.lowYield == true,
						maxUp              = spec.maxUp,
						hitTime            = now + remSec,
						bornAt             = now,
						src                = hitIdx > 1 and (spec.src .. "#H" .. hitIdx) or spec.src,
						cat                = spec.cat,
						reach              = HitLearn.reach(numId, (spec.reach or 8.5) * scaleMult),
						width              = (spec.width or 7.0) * math.max(1.0, scaleMult * 0.85),
						maxDy              = (scaleMult > 1.2) and (14.0 * scaleMult) or nil,
						shape              = spec.shape or "lane",
						resp               = runtimeUnparry and "dodge" or (spec.resp or "parry"),
						unparryable        = (spec.unparryable == true) or runtimeUnparry,
						blockBypass        = (spec.blockBypass == true) or runtimeUnparry,
						piercesBlock       = spec.piercesBlock == true,
						guardbreak         = isGb,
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
	local function findAnimatorsInModel(model)
		local found = {}
		local seen = {}
		local function add(a)
			if a and a:IsA("Animator") and not seen[a] then
				seen[a] = true
				found[#found + 1] = a
			end
		end
		local beastChild = model:FindFirstChild("Beast")
		if beastChild then
			local bAc = beastChild:FindFirstChildOfClass("AnimationController")
			local bHum = beastChild:FindFirstChildOfClass("Humanoid")
			if bAc then add(bAc:FindFirstChildOfClass("Animator")) end
			if bHum then add(bHum:FindFirstChildOfClass("Animator")) end
			add(beastChild:FindFirstChildOfClass("Animator"))
		end
		local hum = model:FindFirstChildOfClass("Humanoid")
		local ac  = model:FindFirstChildOfClass("AnimationController")
		if hum then add(hum:FindFirstChildOfClass("Animator")) end
		if ac then add(ac:FindFirstChildOfClass("Animator")) end
		add(model:FindFirstChildOfClass("Animator"))
		for _, ch in ipairs(model:GetChildren()) do
			if ch:IsA("Model") and ch ~= beastChild then
				local cAc = ch:FindFirstChildOfClass("AnimationController")
				if cAc then add(cAc:FindFirstChildOfClass("Animator")) end
			end
		end
		if #found == 0 then
			add(model:FindFirstChildWhichIsA("Animator", true))
		end
		return found
	end
	local detachEntity
	local function attachEntity(model)
		if not model or not model:IsA("Model") or ParryEngine.watchedEntities[model] then return end
		if model == LocalPlayer.Character then return end
		if model.Name == "MammothCopy" or model.Name == "MammothFlight" then return end
		local rec = { conns = {}, animator = nil, animators = {}, watchedContainers = {}, soloModel = nil }
		ParryEngine.watchedEntities[model] = rec
		local function bindAnimator(animator)
			if not animator or rec.animators[animator] then return end
			rec.animators[animator] = true
			rec.animator = animator
			local c = animator.AnimationPlayed:Connect(function(track)
				if not isAliveEpoch() or (not S.parry.enabled and not S.parry.showHitboxes) then return end
				engineState.triggeredTracks[track] = nil
				local answered = {}
				for k, th in pairs(ParryEngine.activeThreats) do
					if th.track == track then
						ParryEngine.activeThreats[k] = nil
						if th.triggered then
							th.track = nil
							answered[#answered + 1] = th
						end
					end
				end
				ingestAnimationTrack(model, track, os.clock(), false)
				for _, th in ipairs(answered) do
					th.key = th.key .. "@replayed"
					ParryEngine.activeThreats[th.key] = th
				end
			end)
			rec.conns[#rec.conns + 1] = c
		end
		local function watchAnimatorContainer(container)
			if not container or rec.watchedContainers[container] then return end
			rec.watchedContainers[container] = true
			local existing = container:FindFirstChildOfClass("Animator")
			if existing then
				bindAnimator(existing)
			end
			local acConn
			acConn = container.ChildAdded:Connect(function(ch)
				if not isAliveEpoch() then return end
				if ch:IsA("Animator") then
					bindAnimator(ch)
				end
			end)
			rec.conns[#rec.conns + 1] = acConn
		end
		local function watchNestedBeast(subModel)
			if not subModel or not subModel:IsA("Model") or rec.watchedContainers[subModel] then return end
			rec.watchedContainers[subModel] = true
			local subAc = subModel:FindFirstChildOfClass("AnimationController")
			local subHum = subModel:FindFirstChildOfClass("Humanoid")
			local directAnim = subModel:FindFirstChildOfClass("Animator")
			if subAc then watchAnimatorContainer(subAc) end
			if subHum then watchAnimatorContainer(subHum) end
			if directAnim then bindAnimator(directAnim) end
			local subConn = subModel.ChildAdded:Connect(function(ch)
				if not isAliveEpoch() then return end
				if ch:IsA("Animator") then
					bindAnimator(ch)
				elseif ch:IsA("AnimationController") or ch:IsA("Humanoid") then
					watchAnimatorContainer(ch)
				end
			end)
			rec.conns[#rec.conns + 1] = subConn
		end
		local function watchSoloBody(objVal)
			if not objVal or not objVal:IsA("ObjectValue") then return end
			local function syncSolo()
				local prev = rec.soloModel
				local cur = (objVal.Value and objVal.Value:IsA("Model")) and objVal.Value or nil
				if prev and prev ~= cur then
					detachEntity(prev)
				end
				rec.soloModel = cur
				if cur then attachEntity(cur) end
			end
			syncSolo()
			local vc = objVal:GetPropertyChangedSignal("Value"):Connect(function()
				if isAliveEpoch() then syncSolo() end
			end)
			rec.conns[#rec.conns + 1] = vc
		end
		for _, a in ipairs(findAnimatorsInModel(model)) do
			bindAnimator(a)
		end
		local hum = model:FindFirstChildOfClass("Humanoid")
		local ac  = model:FindFirstChildOfClass("AnimationController")
		if hum then watchAnimatorContainer(hum) end
		if ac then watchAnimatorContainer(ac) end
		local beastChild = model:FindFirstChild("Beast")
		if beastChild and beastChild:IsA("Model") then
			watchNestedBeast(beastChild)
		end
		watchSoloBody(model:FindFirstChild("RikaSoloBody"))
		local childConn = model.ChildAdded:Connect(function(ch)
			if not isAliveEpoch() then return end
			if ch:IsA("Animator") then
				bindAnimator(ch)
			elseif ch:IsA("Humanoid") or ch:IsA("AnimationController") then
				watchAnimatorContainer(ch)
			elseif ch:IsA("Model") and (ch.Name == "Beast" or ch:FindFirstChildOfClass("AnimationController") ~= nil) then
				watchNestedBeast(ch)
			end
			if ch.Name == "RikaSoloBody" and ch:IsA("ObjectValue") then
				watchSoloBody(ch)
			end
		end)
		rec.conns[#rec.conns + 1] = childConn
		rec.bindAnimator = bindAnimator
		rec.watchNestedBeast = watchNestedBeast
	end
	detachEntity = function(model)
		local rec = ParryEngine.watchedEntities[model]
		if not rec then return end
		for _, c in ipairs(rec.conns) do
			pcall(function() c:Disconnect() end)
		end
		ParryEngine.watchedEntities[model] = nil
		ParryEngine.activeCounters[model] = nil
	end
	local function setupWorldEntityWatchers()
		local function watchFolder(folder, watchDeepModels)
			if not folder then return end
			for _, ch in ipairs(folder:GetChildren()) do
				if ch:IsA("Model") then attachEntity(ch) end
			end
			if watchDeepModels then
				for _, d in ipairs(folder:GetDescendants()) do
					if d:IsA("Model") and (d:FindFirstChildOfClass("Humanoid") or d:FindFirstChildOfClass("AnimationController")) then
						attachEntity(d)
					end
				end
				regConn(folder.DescendantAdded:Connect(function(d)
					if not isAliveEpoch() then return end
					if d:IsA("Animator") then
						local mdl = d:FindFirstAncestorOfClass("Model")
						if mdl then attachEntity(mdl) end
					elseif d:IsA("Model") and (d:FindFirstChildOfClass("Humanoid") or d:FindFirstChildOfClass("AnimationController")) then
						attachEntity(d)
					end
				end))
				regConn(folder.DescendantRemoving:Connect(function(d)
					if d:IsA("Model") and ParryEngine.watchedEntities[d] then
						detachEntity(d)
					end
				end))
			else
				regConn(folder.ChildAdded:Connect(function(ch)
					if isAliveEpoch() and ch:IsA("Model") then
						attachEntity(ch)
					end
				end))
			end
			regConn(folder.ChildRemoved:Connect(function(ch)
				detachEntity(ch)
			end))
		end
		for _, tagName in ipairs(WATCH_TAGS) do
			for _, inst in ipairs(CollectionService:GetTagged(tagName)) do
				if inst:IsA("Model") then
					attachEntity(inst)
				elseif inst:IsA("BasePart") and inst.Parent and inst.Parent:IsA("Model") then
					attachEntity(inst.Parent)
				end
			end
			regConn(CollectionService:GetInstanceAddedSignal(tagName):Connect(function(inst)
				if not isAliveEpoch() then return end
				if inst:IsA("Model") then
					attachEntity(inst)
				elseif inst:IsA("BasePart") and inst.Parent and inst.Parent:IsA("Model") then
					attachEntity(inst.Parent)
				end
			end))
			regConn(CollectionService:GetInstanceRemovedSignal(tagName):Connect(function(inst)
				if inst:IsA("Model") and not inst.Parent then
					detachEntity(inst)
				end
			end))
		end
		local world = Workspace:FindFirstChild("World")
		if world then
			watchFolder(world:FindFirstChild("Entities"), false)
			watchFolder(world:FindFirstChild("Missions"), true)
			regConn(world.ChildAdded:Connect(function(ch)
				if not isAliveEpoch() then return end
				if ch.Name == "Entities" then
					watchFolder(ch, false)
				elseif ch.Name == "Missions" then
					watchFolder(ch, true)
				end
			end))
		end
		watchFolder(Workspace:FindFirstChild("TenShadows"), true)
		local function maybeAttachWorkspaceModel(ch)
			if not ch:IsA("Model") or ch == LocalPlayer.Character then return end
			if ch.Name == "MammothCopy" or ch.Name == "MammothFlight" then return end
			if ch.Name:find("Rika", 1, true)
				or ch.Name:find("Mahoraga", 1, true)
				or ch.Name:find("Nue", 1, true)
				or ch:FindFirstChildOfClass("Humanoid")
				or ch:FindFirstChildOfClass("AnimationController")
			then
				attachEntity(ch)
			end
		end
		for _, ch in ipairs(Workspace:GetChildren()) do
			maybeAttachWorkspaceModel(ch)
		end
		regConn(Workspace.ChildAdded:Connect(function(ch)
			if not isAliveEpoch() then return end
			if ch.Name == "World" then
				task.defer(function()
					if not isAliveEpoch() then return end
					local ent = ch:FindFirstChild("Entities")
					if ent then watchFolder(ent, false) end
					local mis = ch:FindFirstChild("Missions")
					if mis then watchFolder(mis, true) end
				end)
			elseif ch.Name == "TenShadows" then
				watchFolder(ch, true)
			else
				maybeAttachWorkspaceModel(ch)
			end
		end))
		regConn(Workspace.ChildRemoved:Connect(function(ch)
			if ch:IsA("Model") and ParryEngine.watchedEntities[ch] then
				detachEntity(ch)
			end
		end))
	end
	local function getLiveDomainRadius(attacker, fallbackRadius)
		local world = Workspace:FindFirstChild("World")
		local domains = world and world:FindFirstChild("Domains")
		if not domains then return fallbackRadius end
		local attRoot = attacker and GameAdapter.getModelRoot(attacker)
		local attPos = attRoot and attRoot.Position
		for _, dom in ipairs(domains:GetChildren()) do
			local r = tonumber(dom:GetAttribute("Radius"))
			if r and r > 10 then
				local center = dom:GetAttribute("Center")
				if (not attPos) or (typeof(center) == "Vector3" and (center - attPos).Magnitude <= 35) then
					return r
				end
			end
		end
		return fallbackRadius
	end
	local function bindHollowNukeRemote()
		local rem = ReplicatedStorage:FindFirstChild("HollowNukeFX")
		if not rem or not rem:IsA("RemoteEvent") then return end
		regConn(rem.OnClientEvent:Connect(function(action, payload)
			if not isAliveEpoch() or (not S.parry.enabled and not S.parry.showHitboxes) then return end
			ClientCtx.elevateThread()
			if action == "Stop" then
				ParryEngine.activeThreats["HOLLOW_NUKE"] = nil
				return
			end
			if action ~= "Cast" or type(payload) ~= "table" or not S.parry.parryAoE then return end
			local myChar = LocalPlayer.Character
			if payload.Caster == myChar or payload.Character == myChar then return end
			local center = payload.Center or payload.Origin
			if typeof(center) ~= "Vector3" then return end
			local timing = type(payload.Timing) == "table" and payload.Timing or nil
			local boomAt = timing and tonumber(timing.BoomAt) or 2.2
			local radius = tonumber(payload.Radius) or 65.0
			local now = os.clock()
			ParryEngine.activeThreats["HOLLOW_NUKE"] = {
				id                 = newThreatId(),
				key                = "HOLLOW_NUKE",
				replKey            = "HollowNukeFX",
				channel            = "REPL_AOE",
				attacker           = payload.Caster or payload.Character,
				attName            = (payload.Caster and payload.Caster.Name) or "Limitless",
				entityCat          = "unknown",
				origin             = center,
				dir                = Vector3.new(0, 0, -1),
				hitTime            = now + math.clamp(boomAt, 0.25, 6.0),
				bornAt             = now,
				hitTimeLockedByRepl = true,
				src                = "Limitless:HollowNuke",
				reach              = radius,
				width              = radius,
				shape              = "circle",
				resp               = "dodge",
				unparryable        = true,
				blockBypass        = true,
				preferLateral      = true,
				jitterSec          = sampleJitterSec(),
			}
		end))
	end
	local function extractOriginAndDir(props, attacker, bodyModel, myPos)
		local attRoot = (bodyModel and GameAdapter.getModelRoot(bodyModel))
			or (attacker and GameAdapter.getModelRoot(attacker))
		if (not bodyModel) and attacker then
			local soloVal = attacker:FindFirstChild("RikaSoloBody")
			if soloVal and soloVal:IsA("ObjectValue") and soloVal.Value and soloVal.Value:IsA("Model") then
			end
		end
		local origin, live = nil, false
		for _, k in ipairs({ "Origin", "From", "Start", "Muzzle", "At", "Position", "Center", "Spot", "C" }) do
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
		if not origin and attRoot then
			origin = attRoot.Position
			live = attacker ~= nil and attRoot == GameAdapter.getModelRoot(attacker)
		end
		local dir = nil
		local inferredSpeed = nil
		for _, k in ipairs({ "Direction", "Dir", "Look", "Normal", "Way" }) do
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
			for _, k in ipairs({ "To", "Strike", "Goal", "End", "HitPos", "Aim" }) do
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
				local part = GameAdapter.getModelRoot(targ)
				if part and origin and (part.Position - origin).Magnitude > 0.2 then
					dir = (part.Position - origin).Unit
				end
			end
		end
		if not dir and typeof(props.CFrame) == "CFrame" then
			dir = props.CFrame.LookVector
		end
		live = live and dir == nil
		if not dir and attRoot then
			dir = attRoot.CFrame.LookVector
		end
		if not dir and origin and myPos and (myPos - origin).Magnitude > 0.2 then
			dir = (myPos - origin).Unit
		end
		return origin, dir, inferredSpeed, live
	end
	local function captureForensicSnapshot(myPos)
		local snap = { nearbyAnims = {}, recentPackets = {} }
		if myPos then
			for model, rec in pairs(ParryEngine.watchedEntities) do
				if model and model.Parent and rec.animators then
					local root = GameAdapter.getModelRoot(model)
					local d = root and (root.Position - myPos).Magnitude or 999
					if d <= 58 then
						for animator in pairs(rec.animators) do
							if animator and animator.Parent then
								local okT, tracks = pcall(animator.GetPlayingAnimationTracks, animator)
								if okT and type(tracks) == "table" then
									for _, tr in ipairs(tracks) do
										local aid = AnimCatalog.extractId(tr.Animation and tr.Animation.AnimationId)
										if aid and not AnimCatalog.isNonThreat(aid) then
											local sp = AnimCatalog.getAttack(aid)
											local pName = tostring(tr.Priority and tr.Priority.Name or "")
											local isAmbient = (sp == nil) and (pName == "Idle" or pName == "Core" or pName == "Movement")
											if not isAmbient then
												snap.nearbyAnims[#snap.nearbyAnims + 1] = {
													att  = model.Name,
													dist = round1(d),
													id   = aid,
													src  = sp and sp.src or "unknown",
													tPos = math.floor((tonumber(tr.TimePosition) or 0) * 1000 + 0.5) / 1000,
													len  = math.floor((tonumber(tr.Length) or 0) * 1000 + 0.5) / 1000,
													spd  = round1(tonumber(tr.Speed) or 1),
													prio = pName,
												}
												if #snap.nearbyAnims >= 8 then break end
											end
										end
									end
								end
							end
							if #snap.nearbyAnims >= 8 then break end
						end
					end
				end
				if #snap.nearbyAnims >= 8 then break end
			end
		end
		local rp = Telemetry.recentPackets
		local now = os.clock()
		for i = math.max(1, #rp - 5), #rp do
			local p = rp[i]
			if p and (now - p.clk) <= 2.2 then
				snap.recentPackets[#snap.recentPackets + 1] = {
					key   = p.key,
					idx   = p.idx,
					att   = p.att,
					ageMs = roundMs(now - p.clk),
				}
			end
		end
		return snap
	end
	local function recordServerOutcome(kind, attName, note)
		local now = os.clock()
		engineState.lastOutcomeClock = now
		if kind == "PERFECT_PARRY" then
			Telemetry.stats.perfectParry = (Telemetry.stats.perfectParry or 0) + 1
			GameAdapter.markPerfectParry(now)
		elseif kind == "PARRY" then
			Telemetry.stats.parry = Telemetry.stats.parry + 1
			GameAdapter.onParryOutcome(now)
		elseif kind == "PERFECT_DODGE" then
			Telemetry.stats.perfectDodge = Telemetry.stats.perfectDodge + 1
			GameAdapter.onPerfectDodgeOutcome(now)
		elseif kind == "BLOCK" then
			Telemetry.stats.block = Telemetry.stats.block + 1
			GameAdapter.serverParryReadyAt = 0
		elseif kind == "GUARDBREAK" then
			Telemetry.stats.guardbreak = Telemetry.stats.guardbreak + 1
			engineState.comboHits, engineState.lastHitAt = 2, now
			GameAdapter.onHitOutcome(now)
		elseif kind == "HIT" then
			Telemetry.stats.hit = Telemetry.stats.hit + 1
			engineState.comboHits = (now - (engineState.lastHitAt or 0)) < 1.2 and (engineState.comboHits or 0) + 1 or 1
			engineState.lastHitAt = now
			GameAdapter.onHitOutcome(now)
		end
		local last = ParryEngine.lastAction
		local deltaMs, defSeq, matchedSrc = nil, nil, nil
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
		local isUnhandled = (kind == "HIT" or kind == "GUARDBREAK") and (deltaMs == nil or deltaMs > 480)
		local forensic = nil
		if kind == "HIT" or kind == "GUARDBREAK" then
			if isUnhandled then
				Telemetry.stats.unhandledHit = Telemetry.stats.unhandledHit + 1
				for _, th in pairs(ParryEngine.activeThreats) do
					if th.attName == attName then
						note = ("%s, %s: %s"):format(tostring(note), tostring(th.src), th.triggered and "triggered" or tostring(th.lastGateReason or "no candidate"))
					end
				end
			end
			local _, myHrp = GameAdapter.getLocalCharacter()
			forensic = captureForensicSnapshot(myHrp and myHrp.Position or nil)
		end
		ParryEngine.lastHudSummary = ("%s vs %s%s"):format(
			kind,
			tostring(attName or "Enemy"),
			deltaMs and (" (" .. deltaMs .. "ms)") or (isUnhandled and " [UNHANDLED]" or "")
		)
		pushLog({
			kind       = kind,
			ev         = isUnhandled and "UNHANDLED_HIT" or kind,
			stage      = "outcome",
			sample     = "event",
			att        = attName or "?",
			attack     = matchedSrc or "-",
			defenseSeq = defSeq,
			deltaMs    = deltaMs,
			unhandled  = isUnhandled or nil,
			note       = note,
			forensic   = forensic,
		})
	end
	local function resolveBranchSpec(baseSpec, props)
		local cur = baseSpec
		if cur.byKind then
			cur = props.Kind and cur.byKind[props.Kind] or nil
			if not cur then return nil end
		end
		if not cur.branches then
			return cur, false
		end
		local idx = props.Index
		local br = (idx ~= nil and cur.branches[idx]) or cur.branches._default
		if not br then
			return nil, true
		end
		if br.kind == "ignore" or br.kind == "cancel" or br.kind == "counter" then
			return br, true
		end
		local merged = {}
		for k, v in pairs(cur) do
			if k ~= "branches" and k ~= "byKind" then
				merged[k] = v
			end
		end
		for k, v in pairs(br) do
			merged[k] = v
		end
		return merged, true
	end
	local function spawnProjectileRecord(key, spec, props, attacker, entityCat, origin, dir, speed, maxRange, radius, preElapsed, now, replId, delayOffset)
		local pId = newThreatId()
		local runtimeUnparry = hasRuntimeUnparryable(attacker, props)
		local isUnparry = (spec.unparryable == true) or runtimeUnparry
		local isGb = (spec.guardbreak == true) or (props.Heavy == true) or (props.Power == true)
		local isBb = (spec.blockBypass == true) or isUnparry or (props.Chain == true) or (props.BlockBypass == true)
		local grav = tonumber(props.Gravity) or spec.gravity or 0
		local bornOffset = (tonumber(delayOffset) or 0) - preElapsed
		ParryEngine.activeProjectiles[pId] = {
			id            = pId,
			replKey       = key,
			replId        = replId,
			attacker      = attacker,
			attName       = attacker and attacker.Name or (spec.src or key),
			entityCat     = entityCat,
			src           = spec.src or key,
			origin        = origin,
			dir           = dir.Unit,
			speed         = math.max(tonumber(speed) or 145, 5),
			maxRange      = math.max(tonumber(maxRange) or 120, 4),
			radius        = math.max(tonumber(radius) or 4.5, 1.5),
			gravity       = grav,
			accel         = spec.accel,
			accelStart    = spec.accelStart,
			tallCylinder  = spec.tallCylinder == true,
			t0CompSec     = preElapsed,
			bornAt        = now + bornOffset,
			expireAt      = now + math.max(0, bornOffset) + math.clamp((maxRange / math.max(speed, 20)) + 0.55, 0.40, 5.0),
			resp          = isUnparry and "dodge" or (spec.resp or "parry"),
			unparryable   = isUnparry,
			blockBypass   = isBb,
			guardbreak    = isGb,
			preferLateral = (spec.preferLateral == true) or isUnparry,
			homing        = (spec.homing == true) or (props.Seek ~= nil),
			homingTarget  = props.Seek or props.Target or props.Victim or nil,
			jitterSec     = sampleJitterSec(),
		}
		return pId
	end
	local function spawnTimedThreat(key, spec, props, attacker, entityCat, origin, dir, delaySec, reach, width, shape, preElapsed, now, subKey, forceLockedOnMe)
		local runtimeUnparry = hasRuntimeUnparryable(attacker, props)
		local isUnparry = (spec.unparryable == true) or runtimeUnparry
		local isBb = (spec.blockBypass == true) or isUnparry or (props.BlockBypass == true)
		local replId = props.Id or props.Bud
		local idPart = (replId ~= nil) and (":" .. tostring(replId)) or ""
		local subStr = tostring(subKey or props.Index or "0")
		local tKey = ("REPL:%s:%s:%s%s"):format(instUid(attacker or origin or key), key, subStr, idPart)
		local adjDelay = math.max(0.01, (tonumber(delaySec) or 0.15) - preElapsed)
		local newHitTime = now + adjDelay
		if spec.rushLead then
			tKey = ("REPL:%s:%s%s"):format(instUid(attacker or key), key, idPart)
			local old = ParryEngine.activeThreats[tKey]
			if old and old.triggered and (now - (old.triggeredAt or 0)) <= 0.38 then return end
		end
		if key == "Abilities/Ten-Shadows/Shadows" and subStr == "Erupt" and origin then
			local lastE = engineState.lastSerpentErupt
			if lastE and (now - lastE.at) <= 0.48 and (lastE.pos - origin).Magnitude <= 14.0 then
				return
			end
			for oldK, th in pairs(ParryEngine.activeThreats) do
				if not th.canceled and (th.animId == "79138643787628" or (th.attName and th.attName:find("GreatSerpent", 1, true))) then
					local thPos = th.origin
					if not thPos and th.attacker then
						local r = GameAdapter.getModelRoot(th.attacker)
						thPos = r and r.Position or nil
					end
					if thPos and (thPos - origin).Magnitude <= 14.0 then
						if th.triggered and (now - (th.triggeredAt or 0)) <= 0.48 then
							return
						end
						ParryEngine.activeThreats[oldK] = nil
					end
				end
			end
		end
		local isMultiObjSub = (subStr:match("^[A-Z]+%d+$") ~= nil) or (subStr:match("^Root%d+$") ~= nil)
		if attacker ~= nil and replId == nil and not isMultiObjSub then
			local lastTr = engineState.lastTriggeredBy[attacker]
			if lastTr and (now - lastTr.at) <= 0.35 and math.abs((lastTr.hitTime or now) - newHitTime) <= 0.28 then
				if lastTr.replKey == key or (spec.kind == "melee_tele" and (not isUnparry) and (not spec.isGrab)) then
					return
				end
			end
			for oldK, th in pairs(ParryEngine.activeThreats) do
				if oldK ~= tKey and not th.canceled and th.attacker == attacker and th.replKey == key and th.replId == nil then
					if th.triggered and (now - (th.triggeredAt or 0)) <= 0.38 then
						return
					end
					ParryEngine.activeThreats[oldK] = nil
				end
			end
		end
		ParryEngine.activeThreats[tKey] = {
			id                  = newThreatId(),
			key                 = tKey,
			replKey             = key,
			replId              = replId,
			channel             = "REPL_" .. string.upper(spec.kind or "AOE"),
			attacker            = attacker,
			attName             = attacker and attacker.Name or (spec.src or key),
			entityCat           = entityCat,
			origin              = origin,
			dir                 = dir,
			lockedOnMe          = (forceLockedOnMe == true) or spec.lockedOnMe or (props.Face ~= nil and props.Face == GameAdapter.getLocalCharacter()) or nil,
			hitTime             = newHitTime,
			bornAt              = now,
			t0CompSec           = preElapsed,
			hitTimeLockedByRepl = true,
			aerialDive          = spec.aerialDive == true,
			lowYield            = spec.lowYield == true,
			groundOnly          = spec.groundOnly == true,
			src                 = (subKey or props.Index) and ((spec.src or key) .. ":" .. tostring(subKey or props.Index)) or (spec.src or key),
			reach               = reach,
			width               = width,
			shape               = shape,
			resp                = isUnparry and "dodge" or (spec.resp or "parry"),
			unparryable         = isUnparry,
			blockBypass         = isBb,
			guardbreak          = (spec.guardbreak == true) or (props.Heavy == true),
			isGrab              = spec.isGrab == true,
			preferLateral       = (spec.preferLateral == true) or (spec.kind == "beam" and isUnparry),
			jitterSec           = sampleJitterSec(),
		}
	end
	local function handleSpecialBranch(key, spec, props, attacker, bodyModel, entityCat, myChar, myHrp, now)
		local sp = spec.special
		if not sp then return false end
		local idx = props.Index
		local preElapsed = computeT0PreElapsed(props)
		if sp == "reversal_red" then
			if idx == 5 then
				local v = props.V
				for _, proj in pairs(ParryEngine.activeProjectiles) do
					if proj.replKey == key and (props.Id == nil or proj.replId == props.Id) and (not attacker or proj.attacker == attacker) then
						local el = math.max(0, now - proj.bornAt)
						local curP, tr = HitboxMath.getProjectilePos(proj, el)
						proj.origin = curP
						proj.maxRange = math.max(4, proj.maxRange - tr)
						if typeof(v) == "Vector3" and v.Magnitude > 0.5 then
							proj.dir = v.Unit
							proj.speed = math.clamp(v.Magnitude, 30, 320)
						end
						proj.bornAt = now
					end
				end
				return true
			elseif idx == 3 then
				if props.Through == true and S.parry.parryAoE then
					local pos = props.Position or props.At or props.Origin
					if typeof(pos) == "Vector3" then
						spawnTimedThreat(key, { kind = "aoe", src = "Limitless:HollowThrough", resp = "dodge", unparryable = true, preferLateral = true },
							props, attacker, entityCat, pos, Vector3.new(0, 0, -1), 0.52, 24.0, 24.0, "circle", preElapsed, now, "Through")
					end
				else
					ParryEngine.cancelAttackerThreats(attacker, key, "ReversalRed Burst", { replId = props.Id, cancelByIdOnly = (props.Id ~= nil) })
				end
				return true
			elseif idx == 2 and props.Blast == true then
				local origin, dir = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
				if origin and dir then
					local sc = math.max(tonumber(props.Scale) or 1, 0.1)
					local reach = tonumber(props.Range) or (math.sqrt(sc) * 22)
					spawnTimedThreat(key, { kind = "beam", src = "Limitless:RedBlast", resp = "parry", guardbreak = true },
						props, attacker, entityCat, origin, dir, 0.06, reach, 9.0, "ray", preElapsed, now, "Blast")
				end
				return true
			end
			return false
		elseif sp == "hollow_purple" then
			if idx == 3 then
				if (props.Omni == true or props.Through == true) and S.parry.parryAoE then
					local pos = props.Position or props.At or props.Origin
					if typeof(pos) == "Vector3" then
						local rad = tonumber(props.Blast) or (tonumber(props.Radius) and tonumber(props.Radius) * 2) or 26.0
						local dly = (props.Through == true) and 0.52 or 0.08
						spawnTimedThreat(key, { kind = "aoe", src = "Limitless:HollowOmni", resp = "dodge", unparryable = true, preferLateral = true },
							props, attacker, entityCat, pos, Vector3.new(0, 0, -1), dly, rad, rad, "circle", preElapsed, now, "Omni")
					end
				else
					ParryEngine.cancelAttackerThreats(attacker, key, "HollowPurple Burst", { replId = props.Id, cancelByIdOnly = (props.Id ~= nil) })
				end
				return true
			end
			return false
		elseif sp == "volcanic_bombs" then
			if not S.parry.parryAoE or type(props.Bombs) ~= "table" then return true end
			for i, b in ipairs(props.Bombs) do
				if type(b) == "table" and typeof(b.To) == "Vector3" then
					local t = math.clamp(tonumber(b.T) or 1.2, 0.15, 3.0)
					local r = math.max((tonumber(b.B) or 4.6) * 1.9, 8.0)
					spawnTimedThreat(key, spec, props, attacker, entityCat, b.To, Vector3.new(0, 0, -1), t, r, r, "circle", preElapsed, now, "B" .. i)
				end
			end
			return true
		elseif sp == "meteor_ride" then
			if not S.parry.parryAoE then return true end
			local dest = typeof(props.To) == "Vector3" and props.To or nil
			if not dest then return true end
			local dly = math.clamp(tonumber(props.Time) or spec.delay or 0.85, 0.15, 3.0)
			local rad = tonumber(props.Wide) or ((tonumber(props.R) or 6) * 3)
			spawnTimedThreat(key, spec, props, attacker, entityCat, dest, Vector3.new(0, 0, -1), dly, rad, rad, "circle", preElapsed, now, idx)
			return true
		elseif sp == "plants_roots" then
			if not S.parry.parryAoE or type(props.Points) ~= "table" then return true end
			local tell = math.clamp(tonumber(props.Tell) or 0.40, 0.08, 1.8)
			local step = math.clamp(tonumber(props.Step) or 0.04, 0.01, 0.35)
			local nearest, nearestAt, nearestDist = nil, nil, math.huge
			for i, pt in ipairs(props.Points) do
				local at = (typeof(pt) == "Vector3" and pt) or (type(pt) == "table" and typeof(pt.At) == "Vector3" and pt.At) or nil
				local dist = at and (at - myHrp.Position).Magnitude
				if dist and dist < nearestDist then nearest, nearestAt, nearestDist = i, at, dist end
			end
			if nearest then
				spawnTimedThreat(key, spec, props, attacker, entityCat, nearestAt, Vector3.new(0, 0, -1), tell + (nearest - 1) * step, 8.5, 8.5, "circle", preElapsed, now, "Root")
			end
			return true
		elseif sp == "plants_buds" then
			if not S.parry.parryProjectiles then return true end
			local from = typeof(props.From) == "Vector3" and props.From or (attacker and GameAdapter.getModelRoot(attacker) and GameAdapter.getModelRoot(attacker).Position)
			if not from or type(props.Dirs) ~= "table" then return true end
			local spd = tonumber(props.Speed) or 90
			local rngVal = tonumber(props.Range) or 70
			for bKey, bDir in pairs(props.Dirs) do
				if typeof(bDir) == "Vector3" and bDir.Magnitude > 1e-3 then
					spawnProjectileRecord(key, spec, props, attacker, entityCat, from, bDir.Unit, spd, rngVal, 5.5, preElapsed, now, bKey, 0)
				end
			end
			return true
		elseif sp == "web_strands" then
			if not S.parry.parryProjectiles then return true end
			local spd = tonumber(props.Speed) or 175
			local rngVal = tonumber(props.Range) or 120
			if type(props.Strands) == "table" and #props.Strands > 0 then
				for i, st in ipairs(props.Strands) do
					if type(st) == "table" and typeof(st.Origin) == "Vector3" and typeof(st.Direction) == "Vector3" and st.Direction.Magnitude > 1e-3 then
						spawnProjectileRecord(key, spec, props, attacker, entityCat, st.Origin, st.Direction.Unit, spd, rngVal, 8.5, preElapsed, now, props.Id or i, tonumber(st.Delay) or 0)
					end
				end
				return true
			end
			return false
		elseif sp == "fuga_rain" then
			if props.Stage ~= "fall" or not S.parry.parryAoE or type(props.Spots) ~= "table" then return true end
			local baseFall = tonumber(props.Fall) or 0.35
			for i, spot in ipairs(props.Spots) do
				local at = (typeof(spot) == "Vector3" and spot) or (type(spot) == "table" and typeof(spot.At or spot.Position) == "Vector3" and (spot.At or spot.Position)) or nil
				local extra = (type(spot) == "table" and tonumber(spot.Delay)) or 0
				if at then
					spawnTimedThreat(key, spec, props, attacker, entityCat, at, Vector3.new(0, 0, -1), baseFall + extra, 14.0, 14.0, "circle", preElapsed, now, "FR" .. i)
				end
			end
			return true
		elseif sp == "ced_ways" then
			if not S.parry.parryProjectiles or type(props.Ways) ~= "table" then return true end
			local origin = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if not origin then return true end
			local spd = tonumber(props.Speed) or 230
			local rngVal = tonumber(props.Range) or 34
			local gap = tonumber(props.Gap) or 0.035
			for i, w in ipairs(props.Ways) do
				if typeof(w) == "Vector3" and w.Magnitude > 1e-3 then
					spawnProjectileRecord(key, spec, props, attacker, entityCat, origin, w.Unit, spd, rngVal, 3.5, preElapsed, now, props.Id, (i - 1) * gap)
				end
			end
			return true
		elseif sp == "ced_rain" then
			if not S.parry.parryAoE or type(props.Curves) ~= "table" then return true end
			local gap = tonumber(props.Gap) or 0.06
			local rad = tonumber(props.Radius) or 7.0
			local n = math.floor(#props.Curves / 3)
			for i = 1, n do
				local dest = props.Curves[i * 3]
				if typeof(dest) == "Vector3" then
					spawnTimedThreat(key, spec, props, attacker, entityCat, dest, Vector3.new(0, 0, -1), 0.30 + (i - 1) * gap, rad, rad, "circle", preElapsed, now, "CR" .. i)
				end
			end
			return true
		elseif sp == "ced_cluster" then
			if not S.parry.parryAoE or type(props.Spots) ~= "table" then return true end
			local rad = math.max(tonumber(props.Radius) or 2.6, 4.0)
			for i, pt in ipairs(props.Spots) do
				if typeof(pt) == "Vector3" then
					local dly = (type(props.Delays) == "table" and tonumber(props.Delays[i])) or 0.12
					spawnTimedThreat(key, spec, props, attacker, entityCat, pt, Vector3.new(0, 0, -1), dly, rad, rad, "circle", preElapsed, now, "CL" .. i)
				end
			end
			return true
		elseif sp == "crosses_rain" then
			if not S.parry.parryAoE then return true end
			local at = typeof(props.At) == "Vector3" and props.At or nil
			if not at then return true end
			local sky = tonumber(props.Sky) or 120
			local fall = math.max(tonumber(props.Fall) or 260, 40)
			local rad = tonumber(props.Radius) or 16.0
			spawnTimedThreat(key, spec, props, attacker, entityCat, at, Vector3.new(0, 0, -1), sky / fall, rad, rad, "circle", preElapsed, now, "Rain")
			return true
		elseif sp == "crosses_rain_steer" then
			if typeof(props.At) == "Vector3" then
				for _, th in pairs(ParryEngine.activeThreats) do
					if th.replKey == key and (props.Id == nil or th.replId == props.Id) then
						th.origin = props.At
					end
				end
			end
			return true
		elseif sp == "jacobs_ladder" then
			if props.Rain == true or not S.parry.parryAoE then return true end
			local at = typeof(props.At) == "Vector3" and props.At or nil
			if not at then return true end
			local dly = (tonumber(props.Gather) or 0.45) + (tonumber(props.Array) or 0.30) + (tonumber(props.Fall) or 0.25)
			local rad = tonumber(props.Radius) or 16.0
			spawnTimedThreat(key, spec, props, attacker, entityCat, at, Vector3.new(0, 0, -1), math.clamp(dly, 0.20, 3.0), rad, rad, "circle", preElapsed, now, "Ladder")
			return true
		elseif sp == "jacobs_ladder_steer" then
			if typeof(props.At) == "Vector3" then
				for _, th in pairs(ParryEngine.activeThreats) do
					if th.replKey == key and (not attacker or th.attacker == attacker) then
						th.origin = props.At
					end
				end
			end
			return true
		elseif sp == "pack_throw" then
			if not S.parry.parryProjectiles then return true end
			local from = typeof(props.Origin) == "Vector3" and props.Origin or (typeof(props.From) == "Vector3" and props.From)
			local targ = typeof(props.Target) == "Vector3" and props.Target or (typeof(props.To) == "Vector3" and props.To)
			if from and targ and (targ - from).Magnitude > 0.5 then
				local dur = math.clamp(tonumber(props.Time) or 0.40, 0.08, 1.5)
				local dist = (targ - from).Magnitude
				spawnProjectileRecord(key, spec, props, attacker, entityCat, from, (targ - from).Unit, dist / dur, dist + 2, 5.0, preElapsed, now, props.Id, 0)
				if props.Id ~= nil then engineState.bloodPackPos[props.Id] = targ end
			end
			return true
		elseif sp == "pack_land" then
			local pos = typeof(props.Position) == "Vector3" and props.Position or (typeof(props.At) == "Vector3" and props.At)
			if props.Id ~= nil and pos then engineState.bloodPackPos[props.Id] = pos end
			return true
		elseif sp == "pack_clench" then
			if not S.parry.parryAoE then return true end
			local pos = (props.Id ~= nil and engineState.bloodPackPos[props.Id]) or (typeof(props.Position) == "Vector3" and props.Position)
			if pos then
				local dly = math.clamp(tonumber(props.Time) or 0.09, 0.04, 0.8)
				local rad = tonumber(props.Radius) or 9.0
				spawnTimedThreat(key, spec, props, attacker, entityCat, pos, Vector3.new(0, 0, -1), dly, rad, rad, "circle", preElapsed, now, "Clench")
			end
			return true
		elseif sp == "supernova_burst" then
			if not S.parry.parryAoE then return true end
			local origin = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if origin then
				local rad = tonumber(props.Reach or props.Radius) or 54.0
				local bb = (props.Inward == true) or (props.Wings == true)
				spawnTimedThreat(key, { kind = "aoe", src = "BloodManipulation:Supernova", resp = "parry", blockBypass = bb },
					props, attacker, entityCat, origin, Vector3.new(0, 0, -1), 0.06, rad, rad, "circle", preElapsed, now, "Burst")
			end
			return true
		elseif sp == "rika_roar" then
			local origin = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if attacker then
				local solo = attacker:FindFirstChild("RikaSoloBody")
				local soloRoot = solo and solo:IsA("ObjectValue") and solo.Value and GameAdapter.getModelRoot(solo.Value)
				if soloRoot then origin = soloRoot.Position end
			end
			if not origin then return true end
			if props.Mimic ~= nil then
				if not S.parry.parryProjectiles then return true end
				local roarDly = math.clamp(tonumber(props.Roar) or 0.55, 0.2, 1.5)
				local _, dir = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
				spawnTimedThreat(key, { kind = "beam", src = "Rika:Mimic", resp = "parry" }, props, attacker, entityCat, origin, dir or Vector3.new(0, 0, -1), roarDly, 55.0, 9.0, "ray", preElapsed, now, "Mimic")
			elseif S.parry.parryAoE then
				spawnTimedThreat(key, spec, props, attacker, entityCat, origin, Vector3.new(0, 0, -1), 0.28, 12.0, 12.0, "circle", preElapsed, now, "Roar")
			end
			return true
		elseif sp == "rika_megaphone" then
			if props.Phase ~= "Hand" then return true end
			local origin, dir = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if origin and dir then
				local dly = math.clamp(tonumber(props.Time) or 0.55, 0.15, 1.8)
				spawnTimedThreat(key, spec, props, attacker, entityCat, origin, dir, dly, 42.0, 18.0, "cone", preElapsed, now, "Megaphone")
			end
			return true
		elseif sp == "sg_double" then
			if ReplicatorCatalog.victimOf(props) ~= myChar then return true end
			local origin = typeof(props.At) == "Vector3" and props.At or myHrp.Position
			local dly = math.clamp((tonumber(props.Lag) or 0) + (tonumber(props.Strike) or 0.42), 0.08, 2.5)
			spawnTimedThreat(key, spec, props, attacker, entityCat, origin, Vector3.new(0, 0, -1), dly, 14.0, 14.0, "circle", preElapsed, now, "Double")
			return true
		elseif sp == "toad_anim" then
			local mRoot = bodyModel and GameAdapter.getModelRoot(bodyModel)
			local origin = (mRoot and mRoot.Position) or (attacker and GameAdapter.getModelRoot(attacker) and GameAdapter.getModelRoot(attacker).Position)
			local _, dir = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if origin and dir then
				local fromT = tonumber(props.From) or spec.defFrom or 0.16
				local spd = math.max(tonumber(props.Speed) or spec.defSpd or 1.2, 0.3)
				local dly = math.max(0.04, ((spec.animHit or 0.40) - fromT) / spd)
				local existing = findMatchingAnimThreat(attacker, bodyModel, dly, 1.0, now)
				if existing then
					existing.hitTime = now + math.max(0.01, dly - preElapsed)
					existing.hitTimeLockedByRepl = true
					return true
				end
				spawnTimedThreat(key, spec, props, attacker, entityCat, origin, dir, dly, spec.reach or 22.0, spec.width or 7.0, "ray", preElapsed, now, idx)
			end
			return true
		elseif sp == "newshadow_draw" then
			if attacker then ParryEngine.activeCounters[attacker] = nil end
			local origin = typeof(props.Center) == "Vector3" and props.Center or extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if origin then
				local fromT = tonumber(props.From) or 0.7
				local spd = math.max(tonumber(props.Speed) or 1.1, 0.3)
				local dly = math.max(0.05, (0.758 - fromT) / spd)
				local rad = tonumber(props.Radius) or spec.radius or 14.0
				spawnTimedThreat(key, spec, props, attacker, entityCat, origin, Vector3.new(0, 0, -1), dly, rad, rad, "circle", preElapsed, now, idx)
			end
			return true
		elseif sp == "katana_heavy" then
			local dly = (props.Variant == "Iai") and 0.600 or 0.510
			local width = (props.Variant == "Iai") and 13.0 or 11.0
			local reach = (props.Variant == "Iai") and 18.0 or 11.5
			local existing = findMatchingAnimThreat(attacker, bodyModel, dly, 1.0, now)
			if existing then
				existing.hitTime = now + math.max(0.01, dly - preElapsed)
				existing.t0CompSec = preElapsed
				existing.hitTimeLockedByRepl = true
				existing.replKey = key
				return true
			end
			local origin, dir = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if origin then
				spawnTimedThreat(key, spec, props, attacker, entityCat, origin, dir, dly, reach, width, "lane", preElapsed, now, "Start")
			end
			return true
		elseif sp == "thrown_tool" then
			if idx == "Out" then
				if not S.parry.parryProjectiles then return true end
				local from = typeof(props.From) == "Vector3" and props.From or extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
				local toPos = typeof(props.To) == "Vector3" and props.To or nil
				if not from then return true end
				local dir = (toPos and (toPos - from).Magnitude > 0.2) and (toPos - from).Unit or select(2, extractOriginAndDir(props, attacker, bodyModel, myHrp.Position))
				if dir then
					local maxR = (toPos and (toPos - from).Magnitude) or tonumber(props.Range) or 46
					local spd = tonumber(props.Speed) or 150
					spawnProjectileRecord(key, spec, props, attacker, entityCat, from, dir, spd, maxR, 2.6, preElapsed, now, props.Id, 0)
					if props.Id ~= nil and toPos then engineState.thrownToolPos[props.Id] = toPos end
				end
				return true
			elseif idx == "Back" then
				if not S.parry.parryProjectiles then return true end
				local from = (typeof(props.From) == "Vector3" and props.From) or (props.Id ~= nil and engineState.thrownToolPos[props.Id])
				local attRoot = attacker and GameAdapter.getModelRoot(attacker)
				if from and attRoot and (attRoot.Position - from).Magnitude > 1.0 then
					local d = attRoot.Position - from
					spawnProjectileRecord(key, spec, props, attacker, entityCat, from, d.Unit, tonumber(props.Speed) or 190, d.Magnitude, 2.6, preElapsed, now, props.Id, 0)
				end
				return true
			end
			return false
		elseif sp == "divergent_land" then
			if props.Landed == false then
				cancelConditionalFollowups(attacker)
			end
			return true
		elseif sp == "from_to_proj" then
			if not S.parry.parryProjectiles then return true end
			local from = typeof(props.From) == "Vector3" and props.From or nil
			local toPos = typeof(props.To) == "Vector3" and props.To or nil
			if from and toPos and (toPos - from).Magnitude > 0.5 then
				local dist = (toPos - from).Magnitude
				local dur = math.clamp(tonumber(props.Time) or 0.40, 0.08, 2.5)
				spawnProjectileRecord(key, spec, props, attacker, entityCat, from, (toPos - from).Unit, dist / dur, dist + 2, spec.radius or 4.0, preElapsed, now, props.Id, 0)
			end
			return true
		elseif sp == "len_time_proj" then
			if not S.parry.parryProjectiles then return true end
			local from, dir = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if from and dir then
				local len = tonumber(props.Len) or spec.range or 60
				local dur = math.max(tonumber(props.Time) or 0.8, 0.2)
				spawnProjectileRecord(key, spec, props, attacker, entityCat, from, dir, len / dur, len, spec.radius or 9.0, preElapsed, now, props.Id, 0)
			end
			return true
		elseif sp == "maho_ritual_begin" then
			local at = typeof(props.At) == "Vector3" and props.At or (attacker and GameAdapter.getModelRoot(attacker) and GameAdapter.getModelRoot(attacker).Position)
			if props.Id ~= nil and at then
				engineState.mahoRitualPos[props.Id] = { pos = at, radius = tonumber(props.Radius) or 34.0 }
			end
			return true
		elseif sp == "maho_ritual_break" then
			if not S.parry.parryAoE then return true end
			local saved = props.Id ~= nil and engineState.mahoRitualPos[props.Id]
			local pos = (saved and saved.pos) or extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			local rad = (saved and saved.radius) or 34.0
			if pos then
				spawnTimedThreat(key, spec, props, attacker, entityCat, pos, Vector3.new(0, 0, -1), 0.18, rad, rad, "circle", preElapsed, now, "Break")
			end
			return true
		elseif sp == "shadows_zone" then
			if not S.parry.parryAoE then return true end
			local origin, dir = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if origin then
				local dly = math.clamp(tonumber(props.Time) or 0.80, 0.12, 2.5)
				if props.Shape == "cone" then
					local len = tonumber(props.Length) or 40.0
					spawnTimedThreat(key, spec, props, attacker, entityCat, origin, dir, dly, len, math.max(len * 0.45, 12.0), "cone", preElapsed, now, "Zone")
				else
					local rad = tonumber(props.Radius) or 10.0
					spawnTimedThreat(key, spec, props, attacker, entityCat, origin, dir, dly, rad, rad, "circle", preElapsed, now, "Zone")
				end
			end
			return true
		elseif sp == "toji_swap" then
			if attacker then engineState.lastTojiSwap[attacker] = now end
			return true
		elseif sp == "thousand_miles_start" then
			local origin = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if attacker then
				engineState.lastTmStart[attacker] = { at = now, pos = origin }
			end
			for tk, th in pairs(ParryEngine.activeThreats) do
				if th.replKey == "Abilities/Ten-Shadows/PiercingOx"
					and (th.reach or 90) <= 30
					and (now - (th.bornAt or 0)) <= 0.18
					and ((not origin) or (not th.origin) or (th.origin - origin).Magnitude <= 14)
				then
					th.canceled = true
					ParryEngine.activeThreats[tk] = nil
				end
			end
			return true
		elseif sp == "piercing_ox_lane" then
			local laneLen = tonumber(props.Len or props.Range) or 90
			if laneLen <= 30 then
				local fromPos = typeof(props.From) == "Vector3" and props.From or nil
				for _, rec in pairs(engineState.lastTmStart) do
					if (now - (rec.at or 0)) <= 0.30 and ((not fromPos) or (not rec.pos) or (rec.pos - fromPos).Magnitude <= 14) then
						return true
					end
				end
				for _, th in pairs(ParryEngine.activeThreats) do
					if not th.canceled and th.animId == "81118066680964" then
						local aRoot = th.attacker and GameAdapter.getModelRoot(th.attacker)
						if (not fromPos) or (not aRoot) or (aRoot.Position - fromPos).Magnitude <= 14 then
							return true
						end
					end
				end
			end
			return false
		elseif sp == "insects_step" then
			if type(props.Points) == "table" and #props.Points > 0 then
				local pt = props.Points[1]
				local pos = (typeof(pt) == "Vector3" and pt) or (type(pt) == "table" and typeof(pt.V) == "Vector3" and pt.V)
				if pos then
					for _, proj in pairs(ParryEngine.activeProjectiles) do
						if proj.replKey == key and (props.Id == nil or proj.replId == props.Id) then
							proj.origin = pos
							local toMe = myHrp.Position - pos
							if toMe.Magnitude > 0.5 then proj.dir = toMe.Unit end
							proj.bornAt = now
						end
					end
				end
			end
			return true
		end
		return false
	end
	function ParryEngine.handleVisualPacket(packet)
		if type(packet) ~= "table" then return end
		local visualMod = packet.Visual
		local props = type(packet.Props) == "table" and packet.Props or {}
		local key = ReplicatorCatalog.keyOf(visualMod)
		if not key then return end
		local myChar, myHrp = GameAdapter.getLocalCharacter()
		local baseSpec = ReplicatorCatalog.SPECS[key]
		if not baseSpec or baseSpec.kind == "ignore" then return end
		if props.Index == "Summon" and myChar and props.Caster == myChar and type(props.Skill) == "string" then
			ParryEngine.ownSummonUntil[props.Skill:gsub(" ", ""):sub(1, 6)] = os.clock() + 8
		end
		if baseSpec.kind == "outcome" then
			if key == "Combat/Hits" or key == "Combat/Parry" then
				HitLearn.hitLanded(props.Attacker or props.Enemy, props.Character, os.clock())
			end
			if not myChar then return end
			if key == "Combat/GuardFX" then
				if props.Character == myChar and props.Index == "Perfect" then
					local enemyName = (typeof(props.Enemy) == "Instance" and props.Enemy.Name) or "?"
					recordServerOutcome("PERFECT_PARRY", enemyName, "VisualPacket Combat/GuardFX Perfect")
				end
			elseif key == "Combat/Parry" then
				if props.Character == myChar then
					local enemyInst = (typeof(props.Enemy) == "Instance" and props.Enemy) or nil
					if enemyInst then cancelConditionalFollowups(enemyInst) end
					recordServerOutcome("PARRY", enemyInst and enemyInst.Name or "?", "VisualPacket Combat/Parry")
					if enemyInst then ParryEngine.staggeredUntil[enemyInst] = os.clock() + 0.4 end
				end
			elseif key == "Combat/PerfectDodge" then
				if props.Character == myChar then
					recordServerOutcome("PERFECT_DODGE", "?", "VisualPacket Combat/PerfectDodge")
				end
			elseif key == "Combat/Hits" then
				if props.Character == myChar then
					local attInst = (typeof(props.Attacker) == "Instance" and props.Attacker) or nil
					local attName = attInst and attInst.Name or "?"
					local hType = tostring(props.Type or "Blunt")
					if hType == "BluntBlock" or hType == "SlashBlock" then
						if attInst then cancelConditionalFollowups(attInst) end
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
		if (not S.parry.enabled and not S.parry.showHitboxes) or not myChar or not myHrp then return end
		if ReplicatorCatalog.isSelfAuthored(props, myChar, LocalPlayer.UserId) then return end
		local attacker = ReplicatorCatalog.attackerOf(props)
		local bodyModel = ReplicatorCatalog.bodyOf(props)
		if attacker == myChar then return end
		do
			local rp = Telemetry.recentPackets
			rp[#rp + 1] = {
				key = key,
				idx = tostring(props.Index or "-"),
				att = attacker and attacker.Name or "-",
				clk = os.clock(),
			}
			if #rp > 16 then table.remove(rp, 1) end
		end
		local entityCat = "unknown"
		if attacker then
			local cat, allowed = ParryEngine.classifyEntity(attacker, true)
			if not allowed then return end
			entityCat = cat
		end
		if baseSpec.kind == "feint" or key == "Combat/Feint" then
			if attacker then
				ParryEngine.cancelAttackerThreats(attacker, nil, "Combat/Feint", { bornBefore = os.clock() - 0.06 })
			end
			return
		end
		local spec, fromBranch = resolveBranchSpec(baseSpec, props)
		local now = os.clock()
		local idx = props.Index
		if spec and spec.kind == "counter" then
			if attacker then
				if spec.clear then
					ParryEngine.activeCounters[attacker] = nil
				else
					ParryEngine.activeCounters[attacker] = now + (tonumber(props.Time) or spec.duration or 1.2)
				end
			end
			return
		end
		if spec and spec.clearCounter and attacker then
			ParryEngine.activeCounters[attacker] = nil
		end
		if key == "Combat/ChargedPunch" and attacker then
			ParryEngine.chargingUntil[attacker] = props.Index == "Charge" and now + 1.2 or nil
		end
		if key == "Bosses/Ogi" and attacker and (props.Index == "Surge" or props.Index == "SurgeHit") then
			ParryEngine.burningBladeUntil[attacker] = props.Index == "Surge" and now + 4.5 or nil
		end
		if spec and spec.kind == "ignore" then
			if spec.special then
				handleSpecialBranch(key, spec, props, attacker, bodyModel, entityCat, myChar, myHrp, now)
			end
			return
		end
		if spec and spec.kind == "cancel" then
			ParryEngine.cancelAttackerThreats(attacker, key, ("Branch Cancel=%s"):format(tostring(idx)), {
				replId = props.Id or props.Bud,
				cancelByIdOnly = spec.cancelByIdOnly == true,
				cancelWindupOnly = spec.cancelWindupOnly == true,
				cancelTrackFollowups = spec.cancelTrackFollowups == true,
			})
			return
		end
		if not fromBranch then
			if baseSpec.windupCancelIdx and idx ~= nil and baseSpec.windupCancelIdx[idx] == true then
				if attacker then
					ParryEngine.cancelAttackerThreats(attacker, key, ("WindupCancel=%s"):format(tostring(idx)), { cancelWindupOnly = true })
				end
				return
			end
			if ReplicatorCatalog.isUniversalCancel(props) or (baseSpec.endIdx and idx ~= nil and baseSpec.endIdx[idx] == true) then
				ParryEngine.cancelAttackerThreats(attacker, key, ("End/Cancel=%s"):format(tostring(idx)), {
					replId = props.Id or props.Bud,
					cancelByIdOnly = (props.Id ~= nil or props.Bud ~= nil) and (attacker == nil or key == "Weapons/Bow/Arrow" or key == "Weapons/ThrownTool"),
				})
				return
			end
		elseif ReplicatorCatalog.isUniversalCancel(props) then
			ParryEngine.cancelAttackerThreats(attacker, key, ("UniversalCancel=%s"):format(tostring(idx)), {
				replId = props.Id or props.Bud,
				cancelByIdOnly = (attacker == nil and (props.Id ~= nil or props.Bud ~= nil)),
			})
			return
		end
		if not spec then return end
		if spec.leave and attacker then
			ParryEngine.dangerZones[attacker] = { till = now + spec.leave, radius = spec.radius }
		end
		if spec.requirePropTrue and props[spec.requirePropTrue] ~= true then return end
		if spec.ignoreIfPropTrue and props[spec.ignoreIfPropTrue] == true then return end
		if spec.onlyIfVictim and ReplicatorCatalog.victimOf(props) ~= myChar then return end
		if spec.ignoreWallHit and props.Normal ~= nil and props.Body == nil and props.Victim ~= myChar then
			if spec.snapLockon and attacker then
				ParryEngine.activeThreats[("LOCK:%s:%s"):format(instUid(attacker), spec.snapLockon)] = nil
			end
			return
		end
		if spec.snapLockon and attacker then
			ParryEngine.activeThreats[("LOCK:%s:%s"):format(instUid(attacker), spec.snapLockon)] = nil
			if now - (engineState.lastLockonBy[attacker] or 0) < 0.7 then return end
		end
		if spec.special and handleSpecialBranch(key, spec, props, attacker, bodyModel, entityCat, myChar, myHrp, now) then
			return
		end
		local preElapsed = computeT0PreElapsed(props)
		local runtimeUnparry = hasRuntimeUnparryable(attacker, props)
		if spec.kind == "lockon" then
			if not S.parry.parryProjectiles then return end
			local targetsMe = (props.Victim == myChar) or (props.Target == myChar)
			if not targetsMe then
				local atPos = (typeof(props.At) == "Vector3" and props.At) or (typeof(props.At) == "Instance" and props.At:IsA("BasePart") and props.At.Position) or nil
				if atPos then targetsMe = ((atPos - myHrp.Position).Magnitude <= 6.5) end
			end
			if not targetsMe then return end
			local lockDelay = math.clamp(tonumber(props.Time) or spec.defaultTime or 0.25, 0.06, 2.0)
			if spec.flightSpeed and attacker then
				local attRoot = GameAdapter.getModelRoot(attacker)
				if attRoot then
					local d = (myHrp.Position - attRoot.Position).Magnitude
					lockDelay = lockDelay + math.clamp(d / spec.flightSpeed, 0, 1.2)
				end
			end
			if attacker then
				engineState.lastLockonBy[attacker] = now
				for ak, ath in pairs(ParryEngine.activeThreats) do
					if not ath.canceled and ath.attacker == attacker and ath.channel == "ANIM"
						and (ath.cat == "weapon_ranged" or ath.cat == "skill_ranged" or (ath.src and (ath.src:find("Glock", 1, true) or ath.src:find("DualPistols", 1, true) or ath.src:find("Bow", 1, true))))
					then
						if ath.track and not ath.looped then
							local tm = engineState.triggeredTracks[ath.track]
							if not tm then tm = {}; engineState.triggeredTracks[ath.track] = tm end
							tm[ath.hitIndex or 1] = true
						end
						ath.canceled = true
						ParryEngine.activeThreats[ak] = nil
					end
				end
			end
			local tKey = ("LOCK:%s:%s"):format(instUid(attacker or key), key)
			ParryEngine.activeThreats[tKey] = {
				id                  = newThreatId(),
				key                 = tKey,
				replKey             = key,
				channel             = "LOCKON",
				attacker            = attacker,
				attName             = attacker and attacker.Name or spec.src,
				entityCat           = entityCat,
				hitTime             = now + lockDelay,
				bornAt              = now,
				hitTimeLockedByRepl = true,
				lockedOnMe          = true,
				src                 = spec.src or key,
				reach               = spec.range or 120,
				width               = (spec.radius or 4.5) * 2,
				shape               = "lockon",
				resp                = runtimeUnparry and "dodge" or (spec.resp or "parry"),
				unparryable         = (spec.unparryable == true) or runtimeUnparry,
				guardbreak          = (props.Heavy == true) or (props.Power == true),
				jitterSec           = sampleJitterSec(),
			}
			return
		end
		if spec.kind == "projectile" then
			if not S.parry.parryProjectiles then return end
			local isWindup = (spec.isWindup == true) or (spec.windupIdx and idx ~= nil and spec.windupIdx[idx] ~= nil)
			local isSteer  = (spec.isSteer == true) or (spec.steerIdx and idx ~= nil and spec.steerIdx[idx] == true)
			local isLaunch = (spec.isLaunch == true)
				or (spec.launchIdx and idx ~= nil and spec.launchIdx[idx] == true)
				or (idx == nil and spec.defaultLaunch == true)
			local origin, dir, velSpeed, live = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if not origin then return end
			if key == "Abilities/Technique-Extinguishment/Angel/Judgement" and idx == "Build" and attacker and tonumber(props.Scale) then
				engineState.judgementScale[attacker] = tonumber(props.Scale)
			end
			if isWindup and not isLaunch then
				local baseWindup = (spec.timeField and tonumber(props[spec.timeField]))
					or tonumber(props.Windup or props.Release or props.Blow or props.Charge or props.Build or props.Launch or props.Time)
					or (spec.windupIdx and idx ~= nil and tonumber(spec.windupIdx[idx]))
					or tonumber(spec.delay) or 0.40
				if props.Clasp or props.Hold or props.Kick then
					baseWindup = (tonumber(props.Clasp) or 0.36) + (tonumber(props.Hold) or 0.16) + (tonumber(props.Kick) or 0.06)
				end
				local wReach = tonumber(spec.windupReach) or 16
				local distNow = (origin - myHrp.Position).Magnitude
				if distNow <= wReach then
					local flightAdd = (distNow > 6) and (distNow / math.max(tonumber(spec.speed) or 165, 60)) or 0
					local wDelay = math.clamp(baseWindup + flightAdd - preElapsed, 0.05, 2.2)
					local tKey = ("PWIND:%s:%s"):format(instUid(attacker or origin), key)
					ParryEngine.activeThreats[tKey] = {
						id                  = newThreatId(),
						key                 = tKey,
						replKey             = key,
						channel             = "REPL_WINDUP",
						attacker            = attacker,
						attName             = attacker and attacker.Name or (spec.src or key),
						entityCat           = entityCat,
						origin              = not live and origin or nil,
						dir                 = not live and dir or nil,
						maxDy               = wReach > 24 and wReach or nil,
						hitTime             = now + wDelay,
						bornAt              = now,
						t0CompSec           = preElapsed,
						hitTimeLockedByRepl = true,
						lockedOnMe          = live and wReach > 24 and npcIsAfterMe(attacker),
						src                 = (spec.src or key) .. ":Charge",
						lowYield            = spec.lowYield == true,
						reach               = math.max(wReach, 14),
						width               = math.max((spec.radius or 4.5) * 2.2, 9.0),
						shape               = (wReach > 24) and "cone" or "ray",
						resp                = (spec.unparryable or runtimeUnparry) and "dodge" or (spec.resp or "parry"),
						unparryable         = (spec.unparryable == true) or runtimeUnparry,
						blockBypass         = (spec.blockBypass == true) or (spec.unparryable == true) or runtimeUnparry,
						guardbreak          = spec.guardbreak == true,
						preferLateral       = spec.preferLateral == true,
						jitterSec           = sampleJitterSec(),
					}
				end
				return
			end
			if isSteer then
				local updated = false
				for _, proj in pairs(ParryEngine.activeProjectiles) do
					if proj.replKey == key and (not attacker or proj.attacker == attacker)
						and (props.Id == nil or proj.replId == props.Id) and not proj.triggered
					then
						local el = math.max(0, now - proj.bornAt)
						local _, tr = HitboxMath.getProjectilePos(proj, el)
						if typeof(props.Origin) == "Vector3" then proj.origin = props.Origin end
						if typeof(props.Direction) == "Vector3" and props.Direction.Magnitude > 1e-3 then
							proj.dir = props.Direction.Unit
						elseif dir then
							proj.dir = dir
						end
						if tonumber(props.Range) then
							proj.maxRange = tonumber(props.Range)
						else
							proj.maxRange = math.max(4, proj.maxRange - tr)
						end
						if tonumber(props.Speed) and tonumber(props.Speed) > 1 then
							proj.speed = tonumber(props.Speed)
						end
						proj.bornAt = now
						updated = true
					end
				end
				if updated then return end
			end
			if (isLaunch or isSteer) and dir then
				if attacker then
					ParryEngine.activeThreats[("PWIND:%s:%s"):format(instUid(attacker), key)] = nil
				end
				local speed = tonumber(props.Speed) or velSpeed or spec.speed or 145
				local maxRange = tonumber(props.Range or props.Out or props.Distance or props.Len or props.Deep)
					or (typeof(props.To) == "Vector3" and (props.To - origin).Magnitude)
					or (tonumber(props.Life) and tonumber(props.Life) * speed)
					or spec.range or 140
				local radius = tonumber(props.Radius)
					or ((not spec.ignorePropSize) and tonumber(props.Size))
					or (tonumber(props.Width) and tonumber(props.Width) * 0.5)
					or (tonumber(props.Length) and tonumber(props.Length) * 0.5)
					or spec.radius or 4.5
				if key == "Abilities/Technique-Extinguishment/Angel/Judgement" and attacker and engineState.judgementScale[attacker] then
					local sc = engineState.judgementScale[attacker]
					if sc > 4.5 then radius = math.max(radius, 7.5) end
					engineState.judgementScale[attacker] = nil
				end
				spawnProjectileRecord(key, spec, props, attacker, entityCat, origin, dir, speed, maxRange, radius, preElapsed, now, props.Id or props.Bud, spec.delayOffset or 0)
			end
			return
		end
		if spec.kind == "indicator" then
			if not attacker then return end
			local isCrit = (props.Spot == "Critical") or (props.Critical == true)
			local existing = findMatchingAnimThreat(attacker, nil, isCrit and 0.36 or 0.27, 0.75, now)
			if existing then
				if isCrit then existing.guardbreak = true end
				if runtimeUnparry then
					existing.unparryable = true
					existing.resp = "dodge"
				end
				return
			end
			if not runtimeUnparry then
				local lastTr = engineState.lastTriggeredBy[attacker]
				if lastTr and (now - lastTr.at) <= 0.48 then
					return
				end
				for _, th in pairs(ParryEngine.activeThreats) do
					if not th.canceled and th.attacker == attacker and th.triggered and (now - (th.triggeredAt or 0)) <= 0.48 then
						return
					end
				end
			end
			local delaySec = isCrit and (spec.critDelay or 0.36) or (spec.normalDelay or 0.27)
			local reach = isCrit and (spec.critReach or 12.0) or (spec.normalReach or 9.0)
			local tKey = ("IND:%s"):format(instUid(attacker))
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
		if spec.kind == "beam" or spec.kind == "aoe" or spec.kind == "melee_tele" then
			if spec.kind == "aoe" and not S.parry.parryAoE then return end
			if spec.kind == "beam" and not S.parry.parryProjectiles then return end
			local delaySec = nil
			if spec.paceBase then
				local pace = tonumber(props.Pace or props.Speed) or spec.defaultPace or 1.0
				delaySec = math.clamp(spec.paceBase / math.max(pace, 0.25), 0.04, 2.5)
			end
			if not delaySec and spec.usePropsTime then
				local rawT = (spec.timeField and tonumber(props[spec.timeField])) or tonumber(props.Time or props.In or props.Delay)
				if rawT then delaySec = math.clamp(rawT, 0.04, 2.5) end
			end
			if not delaySec then
				if spec.delay ~= nil then
					delaySec = tonumber(spec.delay)
				elseif spec.strikeIdx and idx ~= nil and spec.strikeIdx[idx] ~= nil then
					delaySec = tonumber(spec.strikeIdx[idx])
				elseif spec.windupIdx and idx ~= nil and spec.windupIdx[idx] ~= nil then
					delaySec = tonumber(spec.windupIdx[idx])
				elseif idx == nil or (not spec.strikeIdx and not spec.windupIdx) then
					delaySec = tonumber(props.Delay or props.Windup or props.Time) or spec.defaultStrike
				end
			end
			if not delaySec then return end
			local isUnparry = runtimeUnparry or (spec.unparryable == true)
			local isDirectVictim = (ReplicatorCatalog.victimOf(props) == myChar)
			local origin, dir, _, live = extractOriginAndDir(props, attacker, bodyModel, myHrp.Position)
			if spec.usePropsToAsCenter then
				local impactPt = props.To or props.Strike or props.At or props.Target
				if typeof(impactPt) == "Vector3" then
					origin = impactPt
				end
			end
			if spec.rushLead then
				local rushSpd = tonumber(spec.diveSpeed) or 75
				delaySec = spec.rushLead + math.max(0.03, ((myHrp.Position - (origin or myHrp.Position)).Magnitude - 6) / rushSpd)
			elseif spec.diveSpeed and origin then
				local diveDist = (myHrp.Position - origin).Magnitude
				local maxFly = math.clamp(tonumber(props.Fly or props.Flight) or delaySec or 0.32, 0.04, 0.80)
				delaySec = math.clamp(diveDist / spec.diveSpeed, 0.04, maxFly)
			end
			if spec.kickDelay and props.Kick == true then delaySec = spec.kickDelay end
			local shape = spec.shape or (spec.kind == "aoe" and "circle") or (spec.kind == "beam" and "ray") or "lane"
			local reach = tonumber(props.Reach or props.Range or props.Length or props.Len or props.Half)
				or (spec.kind == "aoe" and tonumber(props.Radius))
				or spec.range or spec.reach or spec.radius or 12.0
			if spec.useToRange and typeof(props.To) == "Vector3" and origin then
				reach = math.clamp((props.To - origin).Magnitude, 3.0, math.max(reach, 40.0))
				if spec.backReach and dir then
					origin = origin - dir * spec.backReach
					reach = reach + spec.backReach + 4
				end
			end
			if spec.lockDir and tonumber(props.Speed) and tonumber(props.Time) then
				reach = props.Speed * props.Time + 4
			end
			if spec.isDomain then
				reach = math.max(reach, getLiveDomainRadius(attacker, reach))
			end
			local width = tonumber(props.Width)
				or spec.width
				or ((tonumber(props.Radius) or spec.radius or 5.0) * (shape == "circle" and 1 or 2))
			local existing = (attacker or bodyModel) and findMatchingAnimThreat(attacker, bodyModel, delaySec, 1.35, now) or nil
			if existing and math.abs(((existing.hitTime or now) - now) - delaySec) <= 0.30 then
				existing.hitTime = now + math.max(0.01, delaySec - preElapsed)
				existing.t0CompSec = preElapsed
				existing.hitTimeLockedByRepl = true
				existing.replKey = key
				if not live then
					existing.origin, existing.dir = origin or existing.origin, dir or existing.dir
				end
				if reach > (existing.reach or 0) then existing.reach = reach end
				if width > (existing.width or 0) then existing.width = width end
				if isDirectVictim then existing.lockedOnMe = true end
				if isUnparry then
					existing.unparryable = true
					existing.resp = "dodge"
				elseif spec.resp == "dodge" then
					existing.resp = "dodge"
				end
				if spec.blockBypass then existing.blockBypass = true end
				if spec.isGrab then existing.isGrab = true end
				if spec.preferLateral then existing.preferLateral = true end
				if spec.guardbreak then existing.guardbreak = true end
				if spec.aerialDive then existing.aerialDive = true end
				return
			end
			if live and not spec.lockDir then origin, dir = nil, nil end
			spawnTimedThreat(key, spec, props, attacker, entityCat, origin, dir, delaySec, reach, width, shape, preElapsed, now, idx, isDirectVictim)
		end
	end
	local function executeDefense(action, candidate, defState, fallbackNote, pingCompSec, windowSec, effParryWin, now)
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
				return false, "chance_skip"
			end
		elseif not ref.chancePassed then
			return false, "chance_skip"
		end
		local fired, status = false, nil
		local needFeint = (defState.swinging == true) and ((now - (GameAdapter.lastFeintFireAt or 0)) >= 0.24)
		if action == "Parry" or action == "Block" then
			local isGuardOnly = (action == "Block")
			local adjPing = math.max(0, (pingCompSec or 0) - math.min(ref.t0CompSec or 0, (pingCompSec or 0) * 0.55))
			local serverRem = math.max(0, (tonumber(candidate.eta) or 0) - adjPing * 0.5)
			local dynHold = serverRem + (isGuardOnly and 0.185 or 0.160)
			local maxCap = isGuardOnly and 0.50 or math.clamp((effParryWin or 0.25) + 0.09, 0.34, 0.46)
			local holdSec = math.clamp(math.max(dynHold, (tonumber(S.parry.holdMs) or 195) / 1000), 0.16, maxCap)
			local longHit = ref.src == "Combat:ChargedPunch:Ready" or tostring(ref.src):find(":RunAttack$") ~= nil
			if longHit then holdSec = 0.46 end
			fired, status = GameAdapter.pressBlock(holdSec, needFeint, {
				blockBypass = ref.blockBypass == true,
				guardOnly   = isGuardOnly,
				maxHold     = longHit and holdSec or nil,
				extraHold   = (not ref.blockBypass and not ref.guardbreak and not tostring(ref.src):find(":M1_", 1, true)) and 0.22 or 0,
				wasSwinging = defState.swinging == true,
				hitEta      = candidate.eta,
				effParryWin = effParryWin,
			})
			if fired then
				ref.triggered = true
				ref.triggeredAt = now
				if ref.track and not ref.looped then
					local tm = engineState.triggeredTracks[ref.track]
					if not tm then tm = {}; engineState.triggeredTracks[ref.track] = tm end
					tm[ref.hitIndex or 1] = true
				end
				if ref.attacker then
					engineState.lastTriggeredBy[ref.attacker] = {
						at      = now,
						hitTime = ref.hitTime or now,
						replKey = ref.replKey,
						src     = ref.src,
					}
				end
				Telemetry.stats.defBlock = Telemetry.stats.defBlock + 1
				local seq = pushLog({
					kind          = "DEF_BLK",
					ev            = "DEF_BLK",
					stage         = "requested",
					sample        = "beforeAction",
					plannedAction = "Block",
					note          = fallbackNote or status or "Parry",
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
						doing     = defState.doing,
						feintCd   = defState.feintCd,
						ourGuard  = defState.ourBlockHeld,
						above     = candidate.above and round1(candidate.above) or nil,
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
			local rollDirArg = (ref.shape == "circle") and nil or candidate.dir
			local dirKey = GameAdapter.solveRollDirection(candidate.origin, rollDirArg, ref.preferLateral)
			fired, status = GameAdapter.fireDodge(dirKey, needFeint, { hitEta = candidate.eta, wasSwinging = defState.swinging == true })
			if fired then
				ref.triggered = true
				ref.triggeredAt = now
				if ref.track and not ref.looped then
					local tm = engineState.triggeredTracks[ref.track]
					if not tm then tm = {}; engineState.triggeredTracks[ref.track] = tm end
					tm[ref.hitIndex or 1] = true
				end
				if ref.attacker then
					engineState.lastTriggeredBy[ref.attacker] = {
						at      = now,
						hitTime = ref.hitTime or now,
						replKey = ref.replKey,
						src     = ref.src,
					}
				end
				if candidate.origin and (ref.animId == "79138643787628"
					or (ref.replKey == "Abilities/Ten-Shadows/Shadows" and ref.src and ref.src:find("Erupt", 1, true)))
				then
					engineState.lastSerpentErupt = { pos = candidate.origin, at = now, hitTime = ref.hitTime or now }
				end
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
						doing     = defState.doing,
						feintCd   = defState.feintCd,
						ourGuard  = defState.ourBlockHeld,
						above     = candidate.above and round1(candidate.above) or nil,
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
		return fired, status
	end
	function ParryEngine.getFacePoint()
		local face = ParryEngine.face
		if not face or os.clock() > face.till then return nil end
		local root = face.attacker and GameAdapter.getModelRoot(face.attacker)
		return root and root.Position or face.origin
	end
	local function turnToThreat(myHrp)
		local point = ParryEngine.getFacePoint()
		local hum = myHrp.Parent:FindFirstChildOfClass("Humanoid")
		if not point then
			if engineState.heldRotation then
				engineState.heldRotation = nil
				if hum then hum.AutoRotate = true end
			end
			return
		end
		if hum and hum.AutoRotate then
			hum.AutoRotate = false
			engineState.heldRotation = true
		end
		local flat = Vector3.new(point.X - myHrp.Position.X, 0, point.Z - myHrp.Position.Z)
		if flat.Magnitude < 0.5 or flat.Unit:Dot(myHrp.CFrame.LookVector) > 0.94 then return end
		myHrp.CFrame = CFrame.lookAt(myHrp.Position, myHrp.Position + flat)
	end
	local function stepEngine()
		local now = os.clock()
		local rawDt = math.clamp(now - engineState.lastStepClock, 0.001, 0.25)
		local frameDt = math.min(rawDt, 0.05)
		engineState.lastStepClock = now
		engineState.lagDt = (engineState.lagDt or 0.016) * 0.78 + math.min(rawDt, 0.085) * 0.22
		local effParryWin, _, hasPerfectParry = GameAdapter.getEffectiveParryWindows()
		GameAdapter.confirmRelease(now)
		if GameAdapter.ourBlockHeld and now >= GameAdapter.ourBlockReleaseAt then
			local keepForFollowup = false
			if S.parry.enabled and not ClientCtx.StaffPaused then
				local heldAge = now - GameAdapter.ourBlockDownAt
				for _, th in pairs(ParryEngine.activeThreats) do
					if not th.triggered and not th.canceled and th.lastInBox
						and (not th.unparryable) and (not th.blockBypass) and (not th.isGrab)
					then
						local rem = (th.hitTime or 999) - now
						if rem >= -0.02 and rem <= 0.12 and (heldAge + math.max(rem, 0)) < (effParryWin - 0.045) then
							keepForFollowup = true
							break
						end
					end
				end
			end
			if not keepForFollowup then
				GameAdapter.releaseBlock("hold_complete")
			end
		end
		local myChar, myHrp = GameAdapter.getLocalCharacter()
		if not myChar or not myHrp then
			if S.parry.showHitboxes then pcall(HitboxMath.clearVisualizer) end
			return
		end
		local myPos = myHrp.Position
		local myVel = myHrp.AssemblyLinearVelocity
		local trail = engineState.posTrail
		trail[#trail + 1] = { at = now, pos = myPos }
		while trail[2] and now - trail[2].at >= 0.10 do table.remove(trail, 1) end
		local serverPos = trail[1].pos
		if ClientCtx.StaffPaused or (not S.parry.enabled and not S.parry.showHitboxes) then
			if engineState.heldRotation then
				engineState.heldRotation = nil
				local hum = myChar:FindFirstChildOfClass("Humanoid")
				if hum then hum.AutoRotate = true end
			end
			if S.parry.showHitboxes then pcall(HitboxMath.clearVisualizer) end
			return
		end
		local scanRadius = math.max((tonumber(S.parry.range) or 52) + 35, 95)
		if (now - engineState.lastTrackSweepAt) >= 0.030 then
			engineState.lastTrackSweepAt = now
			for model, rec in pairs(ParryEngine.watchedEntities) do
				if not model.Parent or model == myChar then
					detachEntity(model)
				else
					local beastChild = model:FindFirstChild("Beast")
					if beastChild and beastChild:IsA("Model") and rec.watchNestedBeast and not rec.watchedContainers[beastChild] then
						rec.watchNestedBeast(beastChild)
					end
					if (not rec.animator or not rec.animator.Parent) and rec.bindAnimator then
						for _, found in ipairs(findAnimatorsInModel(model)) do
							rec.bindAnimator(found)
						end
					end
					local hrp = GameAdapter.getModelRoot(model)
					if hrp and (hrp.Position - myPos).Magnitude <= scanRadius and not isAttackerIncapacitated(model) then
						for animator in pairs(rec.animators) do
							if not animator or not animator.Parent then
								rec.animators[animator] = nil
							else
								local okT, tracks = pcall(animator.GetPlayingAnimationTracks, animator)
								if okT and type(tracks) == "table" then
									for _, tr in ipairs(tracks) do
										ingestAnimationTrack(model, tr, now, false)
									end
								end
							end
						end
					end
				end
			end
		end
		local pingMs = ClientCtx.getPingMs()
		local parryTrigSec, dodgeTrigSec, pingCompSec = ParryEngine.computeTriggerWindows(effParryWin, pingMs, S.parry, hasPerfectParry, engineState.lagDt)
		local extraPad = tonumber(S.parry.extraRange) or 2.2
		turnToThreat(myHrp)
		table.clear(ParryEngine.visualThreats)
		local candidates = engineState.candidates
		table.clear(candidates)
		for k, th in pairs(ParryEngine.activeThreats) do
			local att = th.attacker
			if th.canceled or (att and (att == myChar or isAttackerIncapacitated(att))) then
				ParryEngine.activeThreats[k] = nil
			else
				local skipPaused = false
				if th.track then
					local weightNow = tonumber(th.track.WeightCurrent) or 1
					local weightTgt = tonumber(th.track.WeightTarget) or 1
					local fadedOut = (weightNow <= 0.01) and (weightTgt <= 0.01) and ((now - th.bornAt) >= 0.08)
					if not th.track.IsPlaying or fadedOut then
						if (not th.hitTimeLockedByRepl) and ((th.lastTrackPos or 0) < (th.hitAtTrack - 0.07)) and (((th.hitTime or now) - now) > 0.05) then
							ParryEngine.cancelAttackerThreats(att, nil, "Track stopped before hitAt", { onlyTrack = th.track })
						end
						ParryEngine.activeThreats[k] = nil
						th = nil
					else
						local rawSpd = math.abs(tonumber(th.track.Speed) or 1)
						local tPos = tonumber(th.track.TimePosition) or 0
						if rawSpd < 0.05 and (not th.hitTimeLockedByRepl) and (not th.lockedOnMe) then
							skipPaused = true
						elseif rawSpd >= 0.05 then
							if (th.looped or th.track.Looped) and tPos < ((th.lastTrackPos or 0) - 0.12) then
								th.triggered = false
								th.triggeredAt = nil
								th.chanceChecked = false
								th.chancePassed = nil
							end
							th.lastTrackPos = tPos
							if not th.hitTimeLockedByRepl then
								local rem = computeTrackRemainingSec(tPos, th.hitAtTrack, rawSpd, th.slowFrom, th.slowTo, th.slowRate)
								th.hitTime = now + rem
							end
						end
					end
				end
				if th and not skipPaused then
					local eta = (th.hitTime or now) - now
					if eta < -0.055 then
						if not th.triggered and not (th.chanceChecked and not th.chancePassed) then
							local closeEnough = (th.lastDist or 999) <= ((th.reach or 9) + 12)
							local skipReason = "Outside predicted hitbox"
							if th.lastInBox then
								skipReason = th.lastGateReason
									and ("Expired inside hitbox (" .. tostring(th.lastGateReason) .. ")")
									or "Expired inside hitbox"
							end
							recordSkip(skipReason, closeEnough and {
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
						local attHrp = att and GameAdapter.getModelRoot(att)
						local origin = th.origin or (attHrp and attHrp.Position)
						local dir    = th.dir or (attHrp and attHrp.CFrame.LookVector) or Vector3.new(0, 0, -1)
						local attVel = attHrp and not th.origin and attHrp.AssemblyLinearVelocity or Vector3.zero
						th.turnsToMe = not th.origin and npcIsAfterMe(att)
						if att and now < (ParryEngine.burningBladeUntil[att] or 0) then th.blockBypass = true end
						if origin then
							local curDist = (myPos - origin).Magnitude
							local inBox, facingDeg = false, 0
							if th.lockedOnMe then
								inBox = curDist <= math.max((th.reach or 16) + extraPad + 4, 22)
							elseif th.shape == "lockon" then
								inBox = curDist <= (th.reach or 140) + extraPad
							elseif th.deferProjectile and curDist > 10 then
								inBox = false
							elseif th.deferFarProjectile and curDist > math.min(th.reach or 18, 22) then
								inBox = false
							elseif curDist <= math.max(tonumber(S.parry.range) or 52, (th.reach or 9) + 18) then
								inBox, curDist, facingDeg = HitboxMath.evaluateMeleeOrBeam(
									origin, dir, attVel, myPos, myVel, math.max(eta, 0), th, extraPad
								)
								if not inBox and (serverPos - myPos).Magnitude > 1.5 then
									inBox = HitboxMath.evaluateMeleeOrBeam(origin, dir, attVel, serverPos, Vector3.zero, 0, th, extraPad)
								end
							end
							local above = origin.Y - myPos.Y
							local tall = attHrp and math.max(1, attHrp.Size.Y / 2) or 1
							local maxUp = math.max((th.maxUp or 7) * tall, th.maxDy or 0)
							if inBox and th.shape == "lane" and not th.aerialDive and not th.lockedOnMe
								and (above > maxUp or th.maxUp and above < -maxUp)
							then
								inBox = false
							end
							th.above = above
							th.lastDist = curDist
							th.lastInBox = inBox
							if S.parry.showHitboxes and curDist <= 95 then
								ParryEngine.visualThreats[#ParryEngine.visualThreats + 1] = {
									origin      = origin,
									dir         = dir,
									reach       = (th.reach or 9) + extraPad,
									width       = (th.width or 7) + extraPad * 0.75,
									shape       = th.shape,
									unparryable = th.unparryable,
									triggered   = th.triggered,
								}
							end
							if inBox and not th.triggered and not (th.chanceChecked and not th.chancePassed) and eta >= -0.042 then
								candidates[#candidates + 1] = {
									ref       = th,
									eta       = eta,
									effEta    = eta + (th.jitterSec or 0),
									dist      = curDist,
									facingDeg = facingDeg,
									origin    = origin,
									dir       = dir,
									above     = above,
								}
							end
						end
					end
				end
			end
		end
		for pId, proj in pairs(ParryEngine.activeProjectiles) do
			if now > proj.expireAt or (proj.triggered and (now - (proj.triggeredAt or 0)) > 0.35) then
				ParryEngine.activeProjectiles[pId] = nil
			else
				if proj.homing and proj.homingTarget == myChar and now >= proj.bornAt then
					local el = math.max(0, now - proj.bornAt)
					local curP, tr = HitboxMath.getProjectilePos(proj, el)
					local toMe = myPos - curP
					if toMe.Magnitude > 1.0 then
						local alpha = math.clamp(frameDt * 6.5, 0.03, 0.35)
						proj.origin = curP
						proj.maxRange = math.max(2, proj.maxRange - tr)
						local blended = proj.dir * (1 - alpha) + toMe.Unit * alpha
						if blended.Magnitude > 1e-4 then
							proj.dir = blended.Unit
						end
						proj.bornAt = now
					end
				end
				local willHit, tEnter, closestSep = HitboxMath.solveProjectileThreat(proj, myPos, myVel, now, extraPad * 0.6)
				local curPos = HitboxMath.getProjectilePos(proj, math.max(0, now - proj.bornAt))
				if S.parry.showHitboxes and (curPos - myPos).Magnitude <= 140 then
					ParryEngine.visualThreats[#ParryEngine.visualThreats + 1] = {
						curPos      = curPos,
						dir         = proj.dir,
						reach       = math.max((proj.radius or 4.5) * 2.2, 7),
						width       = (proj.radius or 4.5) * 2,
						shape       = "lane",
						keepPitch   = true,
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
				elseif willHit and not proj.triggered and not (proj.chanceChecked and not proj.chancePassed) and tEnter >= -0.042 then
					candidates[#candidates + 1] = {
						ref       = proj,
						eta       = tEnter,
						effEta    = tEnter + (proj.jitterSec or 0),
						dist      = (curPos - myPos).Magnitude,
						facingDeg = 0,
						origin    = curPos,
						dir       = proj.dir,
					}
				end
			end
		end
		if #candidates > 1 then
			table.sort(candidates, function(a, b) return a.effEta < b.effEta end)
		end
		if S.parry.enabled and #candidates > 0 then
			local defState = GameAdapter.getDefenseState()
			local preFeintLead = math.clamp((pingMs / 1000) + 0.12, 0.18, 0.50)
			local feintWaitFloor = math.max(0.055, pingCompSec + 0.045)
			local turning = false
			for i = 1, #candidates do
				local bestCandidate = candidates[i]
				local ref = bestCandidate.ref
				local action, fallbackNote = ParryEngine.chooseAction(ref, defState, S.parry, bestCandidate.eta, effParryWin)
				if (action == "Parry" or action == "Block") and bestCandidate.origin and myHrp then
					local toThreat = Vector3.new(bestCandidate.origin.X - myPos.X, 0, bestCandidate.origin.Z - myPos.Z)
					local myFlatLook = Vector3.new(myHrp.CFrame.LookVector.X, 0, myHrp.CFrame.LookVector.Z)
					if toThreat.Magnitude > 1.5 and myFlatLook.Magnitude > 0.01 then
						local cosAngle = myFlatLook.Unit:Dot(toThreat.Unit)
						local minCos = (AC_LIMITS.guard and AC_LIMITS.guard.facingConeCos) or 0.4226
						if cosAngle < minCos then
							if S.parry.autoFace then
								fallbackNote = fallbackNote or "turning"
							elseif defState.canDodge and (S.parry.mode or "Smart (Parry+Dodge)") ~= "Parry Only" then
								action = "Dodge"
								fallbackNote = "facing_away_dodge"
							end
						end
					end
				end
				if action then
					local baseWin = (action == "Dodge") and dodgeTrigSec or ((action == "Block") and (parryTrigSec + 0.045) or parryTrigSec)
					local t0Adj = math.min(ref.t0CompSec or 0, pingCompSec * 0.55)
					local winSec = math.max(0.045, baseWin - t0Adj)
					if action ~= "Dodge" and S.parry.autoFace and not turning and bestCandidate.eta <= winSec + 0.10 then
						turning = true
						ParryEngine.face = { attacker = ref.attacker, origin = bestCandidate.origin, till = now + bestCandidate.eta + 0.05 }
						turnToThreat(myHrp)
					end
					if bestCandidate.effEta <= (winSec + preFeintLead) and now - (engineState.chargeCutAt or 0) > 0.25 then
						local beh = GameAdapter.getLocalBehavior()
						local held = GameAdapter.castingState(beh) == "ChargingCE" and "Charge"
							or beh and beh:GetBehavior("Crouching") ~= nil and "Crouch"
						if held then
							engineState.chargeCutAt = now
							GameAdapter.letGo(held)
						end
					end
					if defState.swinging and S.parry.feintOwnSwing and bestCandidate.effEta <= (winSec + preFeintLead) and bestCandidate.eta >= -0.02 then
						if (now - (GameAdapter.lastFeintFireAt or 0)) >= 0.24 then
							GameAdapter.tapFeint()
						end
					end
					local lateFloorHit = (action == "Parry" or action == "Block") and (not GameAdapter.ourBlockHeld) and pingMs >= 50
						and bestCandidate.eta < math.max(-0.008, pingMs / 1000 - 0.12)
					if lateFloorHit and defState.canDodge and bestCandidate.eta >= -0.025
						and (S.parry.mode or "Smart (Parry+Dodge)") ~= "Parry Only"
					then
						action = "Dodge"
						fallbackNote = "late_floor_dodge"
						lateFloorHit = false
					end
					if lateFloorHit then
						ref.lastGateReason = "late_floor_skip"
					elseif bestCandidate.effEta <= winSec and bestCandidate.eta >= -0.042 then
						if defState.swinging and S.parry.feintOwnSwing and (now - (GameAdapter.lastFeintFireAt or 0)) < 0.112 and bestCandidate.eta > feintWaitFloor then
							ref.lastGateReason = "feint_wait"
							break
						end
						local fired, reason = executeDefense(action, bestCandidate, defState, fallbackNote, pingCompSec, winSec, effParryWin, now)
						if fired then
							break
						elseif reason == "chance_skip" then
							ref.lastGateReason = "chance_skip"
						else
							ref.lastGateReason = reason or "adapter_busy"
							if reason == "refresh_drop" or reason == "dodge_drop_block" or reason == "flood_guard" then
								break
							end
						end
					end
				elseif ref then
					ref.lastGateReason = fallbackNote or (defState and defState.reason) or "gated"
					if GameAdapter.ourBlockHeld and (ref.unparryable or ref.isGrab)
						and (not defState.canParry) and bestCandidate.eta <= (parryTrigSec + 0.04) and bestCandidate.eta >= -0.02
					then
						local heldAge = now - GameAdapter.ourBlockDownAt
						if heldAge >= (effParryWin - 0.045) then
							GameAdapter.releaseBlock("avoid_guardbreak")
						end
					end
				end
			end
		elseif (not S.parry.enabled) and #candidates > 0 then
			candidates[1].ref.lastGateReason = "ap_off"
		end
		if S.parry.enabled and S.parry.comboBreaker and now - (engineState.lastBurstAt or 0) > 0.5
			and GameAdapter.getDefenseState().stunned
			and ((engineState.comboHits or 0) >= 2 and now - engineState.lastHitAt < 0.6
				or candidates[1] and candidates[1].eta > 0.06 and candidates[1].eta < 0.6)
		then
			engineState.lastBurstAt = now
			if GameAdapter.fireHotbarMove("Burst") then
				engineState.comboHits = 0
				pushLog({ kind = "BURST", ev = "BURST", note = "Combo breaker" })
			end
		end
		if S.parry.showHitboxes then
			if #ParryEngine.visualThreats == 0 then
				for model in pairs(ParryEngine.watchedEntities) do
					if model and model.Parent and not isAttackerIncapacitated(model) then
						local _, allowed = ParryEngine.classifyEntity(model)
						if allowed then
							local root = GameAdapter.getModelRoot(model)
							if root and (root.Position - myPos).Magnitude <= 34 then
								local wName = tostring(model:GetAttribute("Weapon") or "Fist")
								local wReach = AnimCatalog.WEAPON_REACH[wName] or AnimCatalog.WEAPON_RANGE[wName] or 8.0
								ParryEngine.visualThreats[#ParryEngine.visualThreats + 1] = {
									origin      = root.Position,
									dir         = root.CFrame.LookVector,
									reach       = wReach + extraPad,
									width       = 6.8,
									shape       = "lane",
									idlePreview = true,
								}
								if #ParryEngine.visualThreats >= 5 then break end
							end
						end
					end
				end
			end
			pcall(HitboxMath.renderThreats, ParryEngine.visualThreats, myHrp)
		end
	end
	setupWorldEntityWatchers()
	bindHollowNukeRemote()
	local function hasActiveDotAttribute(char)
		if not char then return false end
		for k, v in pairs(char:GetAttributes()) do
			if type(k) == "string" and v ~= nil and v ~= false and v ~= "" then
				if k:find("Burn", 1, true) or k:find("Bleed", 1, true) or k:find("Poison", 1, true) or k == "LightCrosses" then
					return true
				end
			end
		end
		return false
	end
	local function hookLocalHealthDiagnostics(char)
		if not char then return end
		task.spawn(function()
			local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
			if not hum or not isAliveEpoch() then return end
			local prevHp = hum.Health
			local lastTickAt = 0
			regConn(hum.HealthChanged:Connect(function(newHp)
				if not isAliveEpoch() then return end
				ClientCtx.elevateThread()
				local drop = prevHp - newHp
				prevHp = newHp
				if drop >= 1.5 and S.parry.enabled then
					local now = os.clock()
					local dtTick = now - lastTickAt
					lastTickAt = now
					if drop <= 7.5 and (hasActiveDotAttribute(char) or (dtTick >= 0.42 and dtTick <= 0.62)) then
						return
					end
					task.delay(0.14, function()
						if not isAliveEpoch() then return end
						ClientCtx.elevateThread()
						local beh = GameAdapter.getLocalBehavior()
						local inCombat = (beh and beh:GetBehavior("InCombat") ~= nil) or next(ParryEngine.activeThreats) ~= nil or next(ParryEngine.activeProjectiles) ~= nil
						if inCombat and (os.clock() - engineState.lastOutcomeClock) > 0.22 then
							recordServerOutcome("HIT", "?", ("HealthDrop(-%.1f)"):format(drop))
						end
					end)
				end
			end))
		end)
	end
	if LocalPlayer.Character then
		hookLocalHealthDiagnostics(LocalPlayer.Character)
	end
	regConn(LocalPlayer.CharacterAdded:Connect(function(ch)
		if isAliveEpoch() then hookLocalHealthDiagnostics(ch) end
	end))
	regConn(GameAdapter.connectVisualPacket(function(packet)
		if not isAliveEpoch() then return end
		local ok, err = pcall(ParryEngine.handleVisualPacket, packet)
		if not ok then
			warn("[Fluffy Calamity][VisualPacket] " .. tostring(err))
		end
	end))
	regCleanup(function()
		if engineState.heldRotation then
			engineState.heldRotation = nil
			local ch = LocalPlayer.Character
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			if hum then pcall(function() hum.AutoRotate = true end) end
		end
		local toDetach = {}
		for model in pairs(ParryEngine.watchedEntities) do
			toDetach[#toDetach + 1] = model
		end
		for _, model in ipairs(toDetach) do
			detachEntity(model)
		end
		table.clear(ParryEngine.watchedEntities)
		table.clear(ParryEngine.activeThreats)
		table.clear(ParryEngine.activeProjectiles)
		table.clear(ParryEngine.activeCounters)
		table.clear(ParryEngine.visualThreats)
		table.clear(Telemetry.recentPackets)
		table.clear(engineState.bloodPackPos)
		table.clear(engineState.mahoRitualPos)
		table.clear(engineState.judgementScale)
		table.clear(engineState.thrownToolPos)
		engineState.lastSerpentErupt = nil
	end)
	if GameAdapter.Remotes then
		local cf = GameAdapter.Remotes:FindFirstChild("CombatFeedback")
		if cf and cf:IsA("RemoteEvent") then
			regConn(cf.OnClientEvent:Connect(function(state)
				if not isAliveEpoch() then return end
				if state == "parry" then
					GameAdapter.onParryOutcome(os.clock())
				elseif state == "block" then
					GameAdapter.serverParryReadyAt = 0
				elseif state == "guardbroken" then
					GameAdapter.onHitOutcome(os.clock())
				end
			end))
		end
	end
	regConn(RunService.Heartbeat:Connect(function()
		if not isAliveEpoch() then return end
		ClientCtx.elevateThread()
		local ok, err = pcall(stepEngine)
		if not ok then
			warn("[Fluffy Calamity][ParryEngine] " .. tostring(err))
		end
	end))
end
local Minigames = {
	activeChantToken   = nil,
	momentumPendingUntil = 0,
	lastMomentumSolved = 0,
	stats = {
		clashSolved    = 0,
		veilSolved     = 0,
		momentumSolved = 0,
	},
}
ClientCtx.Minigames = Minigames
function Minigames.isBusy(now)
	local t = now or os.clock()
	return (Minigames.activeChantToken ~= nil) or (t < (Minigames.momentumPendingUntil or 0))
end
do
	local GameAdapter = ClientCtx.GameAdapter
	local rng = Random.new()
	function Minigames.computeChantDelaySec(isClash, windowSec, cfg, randUnit)
		cfg = cfg or S.qte
		local safeFloorMs = AC_LIMITS.qte.clashSafeMinMs
		local rawMin = tonumber(isClash and cfg.clashMinMs or cfg.veilMinMs) or 145
		local rawMax = tonumber(isClash and cfg.clashMaxMs or cfg.veilMaxMs) or 210
		local minMs = math.max(rawMin, safeFloorMs)
		local maxMs = math.max(rawMax, minMs + 8)
		local u = (type(randUnit) == "number") and math.clamp(randUnit, 0, 1) or rng:NextNumber()
		local chosenSec = (minMs + (maxMs - minMs) * u) / 1000
		local win = tonumber(windowSec) or (isClash and AC_LIMITS.qte.clashKeyWindowSec or AC_LIMITS.qte.veilKeyWindowSec)
		local ceilingSec = math.max(safeFloorMs / 1000, win * 0.62)
		return math.clamp(chosenSec, safeFloorMs / 1000, ceilingSec)
	end
	function Minigames.computeMomentumTriggerAt(atServerSec, forDurationSec, offsetMs, jitterMs)
		local dur = math.max(tonumber(forDurationSec) or AC_LIMITS.qte.momentumDefaultFor, 0.12)
		local rawOffsetSec = ((tonumber(offsetMs) or 68) + (tonumber(jitterMs) or 0)) / 1000
		local clampedOffset = math.clamp(rawOffsetSec, 0.048, math.max(0.055, dur * 0.65))
		return atServerSec + clampedOffset, clampedOffset
	end
	local MOCK_TOUCH_INPUT = {
		UserInputType  = Enum.UserInputType.Touch,
		UserInputState = Enum.UserInputState.Begin,
		KeyCode        = Enum.KeyCode.None,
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
		if keys == nil then
			if Minigames.activeChantToken == token then
				Minigames.activeChantToken = nil
			end
			return
		end
		if type(keys) ~= "table" or #keys == 0 then return end
		if ClientCtx.StaffPaused then return end
		local forQuest = not isClash and os.clock() - (Minigames.questVeilAt or -100) < 20
		local enabled = isClash and (S.qte.autoClash == true) or ((not isClash) and (forQuest or S.qte.autoVeilChant == true))
		if not enabled then return end
		Minigames.activeChantToken = token
		regTask(task.spawn(function()
			task.wait()
			for i = 1, #keys do
				local delaySec = Minigames.computeChantDelaySec(isClash, windowSec, S.qte)
				task.wait(delaySec)
				if not isAliveEpoch() or ClientCtx.StaffPaused then
					if Minigames.activeChantToken == token then Minigames.activeChantToken = nil end
					return
				end
				if Minigames.activeChantToken ~= token then
					return
				end
				local stillOn = isClash and (S.qte.autoClash == true) or ((not isClash) and (forQuest or S.qte.autoVeilChant == true))
				if not stillOn then
					if Minigames.activeChantToken == token then Minigames.activeChantToken = nil end
					return
				end
				local okTap = triggerChantSlot(i, keys[i])
				if not okTap then
					if Minigames.activeChantToken == token then Minigames.activeChantToken = nil end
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
	local charMomentumConn = nil
	local function attachCharacterMomentum(char)
		if charMomentumConn then
			pcall(function() charMomentumConn:Disconnect() end)
			charMomentumConn = nil
		end
		if not char then return end
		local function checkMomentum()
			if not isAliveEpoch() or ClientCtx.StaffPaused then return end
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
			Minigames.momentumPendingUntil = os.clock() + math.max(0.15, (targetSrv - nowSrv) + 0.08)
			regTask(task.spawn(function()
				while isAliveEpoch() do
					local curSrv = Workspace:GetServerTimeNow()
					local rem = targetSrv - curSrv
					if rem <= 0 then break end
					task.wait(math.min(rem, 0.015))
				end
				Minigames.momentumPendingUntil = 0
				if not isAliveEpoch() or ClientCtx.StaffPaused or not S.qte.autoMomentum then
					return
				end
				if LocalPlayer.Character ~= char or char:GetAttribute("MomentumAt") ~= atTime then
					return
				end
				local fired, firedName = GameAdapter.fireHotbarMove(moveName)
				if fired then
					Minigames.stats.momentumSolved = Minigames.stats.momentumSolved + 1
					ClientCtx.ParryEngine.lastHudSummary = ("Momentum Beat -> %s"):format(tostring(firedName or moveName))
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
	local VISITED_FILE, vHop = "Fluffy/calamity/visited_servers.json", nil
	local function visitedServers()
		local ok, list = pcall(function() return HttpService:JSONDecode(readfile(VISITED_FILE)) end)
		local fresh = {}
		for job, at in pairs(ok and type(list) == "table" and list or {}) do
			if type(at) == "number" and os.time() - at < 420 then fresh[job] = at end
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
		visited[game.JobId] = os.time() + (ClientCtx.getPingMs() > 250 and 3600 or 0)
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
				if oldest and maxVersion > 0 and oldest > maxVersion then maxVersion, Guards.oldServersGone = 0, true end
				for _, s in pairs(data.Servers or {}) do
					local version, players = tonumber(s.Version) or 0, tonumber(s.Players) or 0
					if version > 0 and (maxVersion == 0 or version <= maxVersion) and not s.Private and not s.Here and not visited[s.Job]
						and players >= 1 and players < (tonumber(s.Max) or 25) - 1 and (mode == nil or s.Mode == mode)
					then
						queue[#queue + 1] = s
					end
				end
				table.sort(queue, function(a, b) return a.Players < b.Players end)
				while #queue > 12 do table.remove(queue) end
				joinNext()
			elseif kind == "hop" and queue and (data.Kind == "refused" or data.Kind == "failed") then
				local why = tostring(data.Why)
				if why == "full" or why == "gone" or why == "failed" then
					hop.status, hop.till = "That server was " .. why .. ", next one...", os.clock() + 30
					task.delay(why == "gone" and 1.5 or 4, joinNext)
				else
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
	regConn(LocalPlayer.Idled:Connect(function()
		if not isAliveEpoch() or not S.guard.antiAfk then return end
		pcall(function()
			local vu = game:GetService("VirtualUser")
			vu:CaptureController()
			vu:ClickButton2(Vector2.zero)
		end)
	end))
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
	local activeQuestPins = {}
	local activeTrailNodes = {}
	local function resolveQuestTargets(myPos, modeOverride, onlyQuest)
		table.clear(activeQuestPins)
		table.clear(activeTrailNodes)
		local mode = modeOverride or S.quest.mode or "Active Quest & Mission"
		if onlyQuest then mode = "Active Quest & Mission" end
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
				if not resolvedPos and type(q.pr) == "table" then
					resolvedPos = vecFromArr(q.pr.a)
					resolvedKind = "search"
					resolvedSub = tostring(q.pr.pt or "Search area") .. " · " .. stepText
				end
				if not resolvedPos and type(q.sp) == "table" then
					resolvedPos = vecFromArr(q.sp.a)
					resolvedKind = (q.k == "curse" or q.k == "lurk" or q.k == "hold" or q.k == "boss") and q.k or "talk"
				end
				if not resolvedPos and q.kg == true then
					resolvedPos = StoryHelper.personPos("kagemura")
					resolvedPersonId = "kagemura"
					resolvedKind = "talk"
					resolvedSub = "Talk to Kagemura (Black Market)"
				end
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
	local espGui = nil
	local chamsFolder = nil
	local espSlots = {}
	local chamsPool = {}
	local trackedTargets = {}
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
	local savedCanCollide = setmetatable({}, { __mode = "k" })
	local cachedChar = nil
	local cachedCharParts = {}
	local cachedCharConns = {}
	local noclipActiveNow = false
	local wallSweepOverridden = false
	local wallSweepOrigOn = true
	local softLandUntil = 0
	local tweenState = nil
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
				return false
			end
			isChainHop = true
			local rawHop = curPos + (goalPos - curPos).Unit * maxDist
			local voidFloor = (AC_LIMITS.automation and AC_LIMITS.automation.voidFloorY) or -180
			local liftY = math.max(rawHop.Y, curPos.Y, goalPos.Y + (limits.teleportChainLift or 28.0))
			hopPos = Vector3.new(rawHop.X, math.max(liftY, voidFloor), rawHop.Z)
		end
		local gapSec = isChainHop and (limits.teleportChainGapSec or 0.45) or limits.teleportGapSec
		if (now - teleport.startedAt) < gapSec then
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
				local center, out = gateInst and gateInst:GetAttribute("Center"), gateInst and gateInst:GetAttribute("Out")
				if typeof(center) == "Vector3" and typeof(out) == "Vector3" then
					spot = center - out * 5.5
				elseif gateInst and gateInst:IsA("PVInstance") and b.Kind ~= "WorldBoss" then
					local okP, cf = pcall(gateInst.GetPivot, gateInst)
					if okP and typeof(cf) == "CFrame" and cf.Position.Magnitude > 1 then spot = cf.Position end
				end
				if not spot and BossWhereMod then
					local okW, res = pcall(BossWhereMod, b.Key)
					if okW and typeof(res) == "Vector3" then spot = res end
				end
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
				local v = hrp.AssemblyLinearVelocity
				hrp.AssemblyLinearVelocity = Vector3.new(v.X * 0.5, -12, v.Z * 0.5)
			end
		end
	end))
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
					local capSkyY = 360
					local safeSkyPos = Vector3.new(hrp.Position.X, math.min(math.max(hrp.Position.Y, 40) + math.min(78 * stepDt, 3.5), capSkyY), hrp.Position.Z)
					hrp.CFrame = hrp.CFrame.Rotation + safeSkyPos
					hrp.AssemblyLinearVelocity = Vector3.zero
					hrp.AssemblyAngularVelocity = Vector3.zero
					softLandUntil = now + 0.5
					return
				end
			elseif isDownedRisk and (LocalPlayer:GetAttribute("InRaid") == nil or LocalPlayer:GetAttribute("InRaid") == false) then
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
		{ ax = 0, ay = 0, px = 0, py = 0 },
		{ ax = 1, ay = 0, px = 1, py = 0 },
		{ ax = 0, ay = 1, px = 0, py = 1 },
		{ ax = 1, ay = 1, px = 1, py = 1 },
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
				or (kGradeIdx ~= nil and kGradeIdx >= 6)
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
	local lastScanAt = 0
	regConn(RunService.Heartbeat:Connect(function()
		if not isAliveEpoch() then return end
		ClientCtx.elevateThread()
		local now = os.clock()
		if (now - lastScanAt) < 0.22 then return end
		lastScanAt = now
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
		applyWorldVisualsFrame()
	end))
	local GunAim = {}
	ClientCtx.GunAim = GunAim
	local FRIENDLY_AIM_TAGS = { "WeaponShop_Keeper", "FoodShop_Keeper", "Tailor_Keeper", "BM_Vendor", "StoryPerson" }
	local gunAimLastFireAt = 0
	local gunAimLockedTarget = nil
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
		if vel.X ~= vel.X or vel.Y ~= vel.Y or vel.Z ~= vel.Z then return pos end
		local mag = vel.Magnitude
		if mag < 1.5 or mag > 120 then return pos end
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
end)() end
do (function()
	local Boost = { on = false, done = 0 }
	ClientCtx.FpsBoost = Boost
	local BUDGET_SEC = 0.002
	local Material = Enum.Material.SmoothPlastic
	local queue, first, last = {}, 1, 0
	local connections = {}
	local function add(inst)
		last = last + 1
		queue[last] = inst
	end
	local function isPin(gui)
		return gui:IsA("ScreenGui") and (gui.Name:find("Hold$") or gui.Name:find("Pin$") or gui.Name:find("Preload$")) ~= nil
	end
	local map
	local strip = {
		Decal = function(d) d.Texture = "" end,
		ParticleEmitter = function(d) d.Enabled, d.Texture = false, "" end,
		Trail = function(d) d.Enabled, d.Texture = false, "" end,
		SurfaceAppearance = function(d) d:Destroy() end,
		SpecialMesh = function(d) d.TextureId = "" end,
		Shirt = function(d) d.ShirtTemplate = "" end,
		Pants = function(d) d.PantsTemplate = "" end,
		ShirtGraphic = function(d) d.Graphic = "" end,
		MaterialVariant = function(d) d.ColorMap, d.NormalMap, d.RoughnessMap, d.MetalnessMap = "", "", "", "" end,
		Sky = function(d)
			d.CelestialBodiesShown, d.StarCount = false, 0
			for _, side in ipairs({ "Bk", "Dn", "Ft", "Lf", "Rt", "Up" }) do d["Skybox" .. side] = "" end
		end,
	}
	strip.Texture, strip.Beam = strip.Decal, strip.Trail
	strip.ImageLabel = function(d)
		local gui = d:FindFirstAncestorOfClass("ScreenGui")
		if gui and isPin(gui) then d.Image = "" end
	end
	local function off(d) d.Enabled = false end
	for _, class in ipairs({ "PointLight", "SpotLight", "SurfaceLight", "Fire", "Smoke", "Sparkles" }) do strip[class] = off end
	local function stripPart(part)
		part.CastShadow = false
		if part:IsA("MeshPart") and part.TextureID ~= "" then part.TextureID = "" end
		if not (map and part:IsDescendantOf(map)) then return end
		if part.Material ~= Material then part.Material = Material end
		part.Reflectance = 0
		if not part.CanCollide and part.Transparency < 1 then part.Transparency = 1 end
	end
	local function stripOne(inst)
		local fn = strip[inst.ClassName] or inst:IsA("BasePart") and not inst:IsA("Terrain") and stripPart
		if fn then
			fn(inst)
			Boost.done = Boost.done + 1
		end
	end
	local function work()
		local stop = os.clock() + BUDGET_SEC
		while first <= last do
			local inst = queue[first]
			queue[first] = nil
			first = first + 1
			pcall(stripOne, inst)
			if os.clock() >= stop then return end
		end
		first, last = 1, 0
	end
	local function stop()
		Boost.on = false
		for _, con in ipairs(connections) do con:Disconnect() end
		table.clear(connections)
		table.clear(queue)
		first, last = 1, 0
	end
	function Boost.set(on)
		if (on == true) == Boost.on then return end
		if not on then return stop() end
		Boost.on = true
		map = Workspace:FindFirstChild("Map")
		pcall(function()
			local terrain = Workspace.Terrain
			terrain.WaterWaveSize, terrain.WaterWaveSpeed, terrain.WaterReflectance = 0, 0, 0
			if type(sethiddenproperty) == "function" then sethiddenproperty(terrain, "Decoration", false) end
		end)
		local roots = { game:GetService("MaterialService"), game:GetService("Lighting"), Workspace, ReplicatedStorage }
		for _, root in ipairs(roots) do
			connections[#connections + 1] = regConn(root.DescendantAdded:Connect(add))
			for _, inst in ipairs(root:GetDescendants()) do add(inst) end
		end
		local menus = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local function pin(gui)
			if not isPin(gui) then return end
			connections[#connections + 1] = regConn(gui.DescendantAdded:Connect(add))
			for _, inst in ipairs(gui:GetDescendants()) do add(inst) end
		end
		if menus then
			connections[#connections + 1] = regConn(menus.ChildAdded:Connect(pin))
			for _, gui in ipairs(menus:GetChildren()) do pin(gui) end
		end
		connections[#connections + 1] = regConn(RunService.Heartbeat:Connect(work))
	end
	function Boost.left() return last - first + 1 end
	table.insert(ClientCtx.Cleanups, stop)
end)() end
local Automation = {
	status          = "Idle",
	activeTask      = "None",
	queueNote       = "Queue idle",
	jobSummary      = "No active job",
	raidSummary     = "Outside raid",
	unlockingShrine = false,
	stats = {
		kills       = 0,
		loots       = 0,
		missions    = 0,
		raidWaves   = 0,
		statsSpent  = 0,
	},
}
ClientCtx.Automation = Automation
local Assist = {
	status      = "Off",
}
ClientCtx.Assist = Assist
do (function()
	local GameAdapter = ClientCtx.GameAdapter
	local ParryEngine = ClientCtx.ParryEngine
	local Minigames   = ClientCtx.Minigames
	local Movement    = ClientCtx.Movement
	local rng         = Random.new()
	local okVim, VIM  = pcall(function() return game:GetService("VirtualInputManager") end)
	if not okVim then VIM = nil end
	local function tapKeyCodeSafe(kc)
		if not VIM or not kc then return false end
		local ok = pcall(function()
			VIM:SendKeyEvent(true, kc, false, game)
			task.delay(0.05, function()
				pcall(function() VIM:SendKeyEvent(false, kc, false, game) end)
			end)
		end)
		return ok
	end
	local ShrineMod        = nil
	local RaidsMod         = nil
	local MissionsMod      = nil
	local MissionMarkers   = nil
	local MissionPickupMod = nil
	pcall(function()
		local titan = ReplicatedStorage:FindFirstChild("Titan")
		if titan then
			if titan:FindFirstChild("Shrine") then ShrineMod = require(titan.Shrine) end
			if titan:FindFirstChild("Raids") then RaidsMod = require(titan.Raids) end
			if titan:FindFirstChild("Missions") then MissionsMod = require(titan.Missions) end
		end
	end)
	pcall(function()
		local vis = ReplicatedStorage:FindFirstChild("Utilities")
			and ReplicatedStorage.Utilities:FindFirstChild("Visuals")
		if vis then
			if vis:FindFirstChild("MissionMarkers") then MissionMarkers = require(vis.MissionMarkers) end
			if vis:FindFirstChild("MissionPickup") then MissionPickupMod = require(vis.MissionPickup) end
		end
	end)
	local function present(...)
		local list = {}
		for i = 1, select("#", ...) do
			local value = select(i, ...)
			if value then list[#list + 1] = value end
		end
		return list
	end
	local function getRemotes()
		return GameAdapter.Remotes
			or (ReplicatedStorage:FindFirstChild("Titan") and ReplicatedStorage.Titan:FindFirstChild("Remotes"))
	end
	local function getRemote(name, className)
		local remFolder = getRemotes()
		local r = remFolder and remFolder:FindFirstChild(name)
		if r and (not className or r:IsA(className)) then
			return r
		end
		return nil
	end
	local function myMissionRunId()
		local mw = LocalPlayer:GetAttribute("MissionWith")
		return (type(mw) == "number") and mw or LocalPlayer.UserId
	end
	local targetBlacklist   = setmetatable({}, { __mode = "k" })
	local promptAttempts    = setmetatable({}, { __mode = "k" })
	local promptBlacklist   = setmetatable({}, { __mode = "k" })
	local function isFarmRunning()
		return (S.farm.enabled == true)
			or (S.farm.autoBoss == true)
			or (S.farm.autoRaid == true)
			or (S.farm.autoPhoneJobs == true)
			or (S.farm.autoClanQuests == true)
			or (S.farm.autoHeavenly == true)
	end
	Automation.isFarmRunning = isFarmRunning
	local function isPriorityActivityConfigured(name)
		local prio = type(S.farm.priority) == "table" and S.farm.priority or {}
		for i = 1, 6 do
			if prio[i] == name then return true end
		end
		return false
	end
	local function isPhoneJobsRequested()
		return (S.farm.autoPhoneJobs == true)
			or ((S.farm.enabled == true) and isPriorityActivityConfigured("Phone Jobs"))
	end
	local engagedTarget     = nil
	local engagedBestHp     = math.huge
	local engagedLastDropAt = 0
	local lastM1At          = 0
	local lastHeavyAt       = 0
	local lastSkillAt       = 0
	local slotCooldownUntil = {}
	local lastUnsheatheAt   = 0
	local lastExecuteAt     = 0
	local lastGunEquipAt    = 0
	local lastGunAimAt      = 0
	local lastPromptAt      = 0
	local lastSenseAt       = 0
	local lastBandageAt     = 0
	local lastSimpleDomAt   = 0
	local postKillLootUntil  = 0
	local lowHpRetreating    = false
	local chargingCeNow      = false
	local underneathActive   = false
	local activePromptHoldTo = 0
	local lastPhoneClockAt  = 0
	local lastPhoneAnswerAt = 0
	local phoneRingPending  = false
	local lastMissionDoneAt = 0
	local lastRaidStartAt   = 0
	local lastRaidSkipAt    = 0
	local shrineKneelOwned  = false
	local shrineBusy        = false
	local shrineBackoffTo   = 0
	local cappedAtStatCap   = -1
	local RaidHelper = {
		restSince     = 0,
		votedWave     = nil,
		arenaCache    = nil,
		arenaCachedAt = 0,
	}
	function RaidHelper.getActiveId()
		local v = LocalPlayer:GetAttribute("InRaid")
		if type(v) == "string" and v ~= "" then return v end
		if v == true then return "raid" end
		return nil
	end
	function RaidHelper.isActive()
		return RaidHelper.getActiveId() ~= nil
	end
	function RaidHelper.getArenaBounds(now)
		local arena = Workspace:FindFirstChild("RaidArena")
		if not arena then
			RaidHelper.arenaCache = nil
			return nil
		end
		local cached = RaidHelper.arenaCache
		if cached and cached.arena == arena and (now - (RaidHelper.arenaCachedAt or 0)) < 0.75 then
			return cached
		end
		local markers = arena:FindFirstChild("Markers")
		local midPart = markers and markers:FindFirstChild("Middle")
		local floorM  = arena:FindFirstChild("Floor")
		local floorCf, floorSz = nil, nil
		if floorM and floorM:IsA("Model") then
			local okF, cf, sz = pcall(floorM.GetBoundingBox, floorM)
			if okF and cf and sz and sz.Magnitude > 1 then
				floorCf, floorSz = cf, sz
			end
		elseif floorM and floorM:IsA("BasePart") then
			floorCf, floorSz = floorM.CFrame, floorM.Size
		end
		local center = nil
		if midPart and midPart:IsA("BasePart") then
			center = midPart.Position
		elseif floorCf then
			center = floorCf.Position + Vector3.new(0, (floorSz.Y * 0.5) + 3, 0)
		else
			local okP, piv = pcall(function() return arena:GetPivot().Position end)
			if okP and piv then center = piv end
		end
		if not center then return nil end
		local floorY = floorCf and (floorCf.Position.Y + floorSz.Y * 0.5) or (center.Y - 3)
		local floorHalfX = floorSz and (floorSz.X * 0.5) or nil
		local floorHalfZ = floorSz and (floorSz.Z * 0.5) or nil
		local halfX = tonumber(arena:GetAttribute("HalfX")) or floorHalfX or 115
		local halfZ = tonumber(arena:GetAttribute("HalfZ")) or floorHalfZ or 115
		local bounds = {
			arena     = arena,
			center    = center,
			floorY    = floorY,
			halfX     = halfX,
			halfZ     = halfZ,
			scanHalfX = math.max(halfX + 60, (floorHalfX or halfX) + 35),
			scanHalfZ = math.max(halfZ + 75, (floorHalfZ or halfZ) + 45),
			moveHalfX = math.max(halfX + 18, (floorHalfX or halfX) - 2),
			moveHalfZ = math.max(halfZ + 18, (floorHalfZ or halfZ) - 2),
			minY      = floorY - 6.5,
			maxY      = floorY + 18.0,
		}
		RaidHelper.arenaCache = bounds
		RaidHelper.arenaCachedAt = now
		return bounds
	end
	function RaidHelper.isPointInArena(pos, forScan, now)
		if not pos then return false end
		local b = RaidHelper.getArenaBounds(now)
		if not b then return true end
		local limX = forScan and b.scanHalfX or (b.moveHalfX + 8)
		local limZ = forScan and b.scanHalfZ or (b.moveHalfZ + 8)
		return math.abs(pos.X - b.center.X) <= limX
			and math.abs(pos.Z - b.center.Z) <= limZ
			and pos.Y >= (b.floorY - 18)
			and pos.Y <= (b.floorY + 60)
	end
	function RaidHelper.clampPos(pos, now)
		if not pos then return pos end
		local b = RaidHelper.getArenaBounds(now)
		if not b then return pos end
		return Vector3.new(
			math.clamp(pos.X, b.center.X - b.moveHalfX, b.center.X + b.moveHalfX),
			math.clamp(pos.Y, b.minY, b.maxY),
			math.clamp(pos.Z, b.center.Z - b.moveHalfZ, b.center.Z + b.moveHalfZ)
		)
	end
	function RaidHelper.stepAutoSkip(now)
		if S.farm.raidAutoSkip ~= true or not RaidHelper.isActive() then
			RaidHelper.restSince = 0
			RaidHelper.votedWave = nil
			return false
		end
		local rl = ReplicatedStorage:FindFirstChild("RaidLive")
		local rState = (rl and tostring(rl:GetAttribute("State") or "")) or ""
		if rState ~= "rest" then
			RaidHelper.restSince = 0
			RaidHelper.votedWave = nil
			return false
		end
		if RaidHelper.restSince == 0 then
			RaidHelper.restSince = now
		end
		if (now - RaidHelper.restSince) < 0.35 then
			return false
		end
		local wave = tonumber(rl:GetAttribute("Wave")) or 0
		local votes = tonumber(rl:GetAttribute("Votes")) or 0
		local votesNeed = math.max(1, tonumber(rl:GetAttribute("VotesNeed")) or 1)
		if votes >= votesNeed then
			RaidHelper.votedWave = wave
			return true
		end
		if RaidHelper.votedWave ~= wave or (now - lastRaidSkipAt) >= 2.5 then
			local raidsRem = getRemote("Raids", "RemoteEvent")
			if raidsRem then
				RaidHelper.votedWave = wave
				lastRaidSkipAt = now
				pcall(function() raidsRem:FireServer("Skip") end)
				return true
			end
		end
		return false
	end
	function RaidHelper.formatSummary()
		local activeId = RaidHelper.getActiveId()
		if not activeId then
			return ("Ready · %s (%s)"):format(tostring(S.farm.raidArena or "Disciplinary Pit"), tostring(S.farm.raidGrade or "Auto"))
		end
		local prettyArena = (activeId == "vault" and "Cursed Warehouse")
			or (activeId == "ton" and "Ton Room")
			or (activeId == "pit" and "Disciplinary Pit")
			or tostring(S.farm.raidArena or activeId)
		local rl = ReplicatedStorage:FindFirstChild("RaidLive")
		if rl then
			local wave = tonumber(rl:GetAttribute("Wave")) or 1
			local ofW  = tonumber(rl:GetAttribute("Of"))
			local left = tonumber(rl:GetAttribute("Left")) or 0
			local st   = tostring(rl:GetAttribute("State") or "wave")
			local wStr = ofW and ("Wave %d/%d"):format(wave, ofW) or ("Wave %d"):format(wave)
			if st == "rest" then
				return ("%s · %s · Rest%s"):format(prettyArena, wStr, S.farm.raidAutoSkip == true and " (Auto Skip)" or "")
			elseif st == "won" or st == "lost" then
				return ("%s · %s · Finished (%s)"):format(prettyArena, wStr, st)
			elseif st == "boss" then
				return ("%s · %s · Boss Wave"):format(prettyArena, wStr)
			end
			return ("%s · %s · %d left"):format(prettyArena, wStr, left)
		end
		return ("Inside Raid (%s)"):format(prettyArena)
	end
	local missionState = {
		active           = false,
		traveling        = false,
		travelingSince   = 0,
		returning        = false,
		completePending  = false,
		completeSince    = 0,
		arriveAt         = 0,
		jobId            = nil,
		place            = nil,
		phase            = "investigate",
		stage            = 1,
		rows             = {},
		rawPins          = {},
		route            = nil,
		doorFadeUntil    = 0,
		bossSpotArrived  = 0,
		friendlyModels   = setmetatable({}, { __mode = "k" }),
		doorUseCooldown  = setmetatable({}, { __mode = "k" }),
		pendingTalk      = nil,
		askedTalks       = {},
		pickupCar        = nil,
		lastTalkAdvance  = 0,
		activeHoldPrompt = nil,
		activeHoldKey    = nil,
		escortPath       = { wps = nil, idx = 1, at = 0, computing = false, fails = 0 },
		phoneState       = nil,
		phoneNote        = nil,
		rbTrack          = nil,
		fsm              = {
			state        = "IDLE",
			objKind      = nil,
			objKey       = nil,
			since        = 0,
			lastProgress = 0,
			bestDist     = math.huge,
			stuckStage   = 0,
		},
	}
	Automation.missionFsm = missionState.fsm
	local sustainState = {
		kneelSeenAt     = 0,
		retreatAnchor   = nil,
		chargeStartedAt = 0,
		chargeStartCe   = 0,
		chargeBackoffTo = 0,
		emptyGrounds    = {},
		skillCursor     = 0,
		lastStoryDiagAt = 0,
		lastVeilCastAt  = 0,
	}
	local vouchState = {
		promoCache     = nil,
		promoCheckedAt = 0,
		promoFetching  = false,
		vouchTried     = {},
		arrivedAt      = nil,
	}
	local function releaseActivePromptHold()
		if missionState.activeHoldPrompt then
			local pr = missionState.activeHoldPrompt
			missionState.activeHoldPrompt = nil
			pcall(function()
				if pr and pr.Parent then pr:InputHoldEnd() end
			end)
		end
		if missionState.activeHoldKey and VIM then
			local kc = missionState.activeHoldKey
			missionState.activeHoldKey = nil
			pcall(function() VIM:SendKeyEvent(false, kc, false, game) end)
		end
		activePromptHoldTo = 0
	end
	local function dismountUnderneathIfNeeded(myChar, myHrp)
		if underneathActive then
			underneathActive = false
			local ch, hrp = myChar, myHrp
			if not ch or not hrp then
				ch, hrp = GameAdapter.getLocalCharacter()
			end
			if ch and hrp and type(Movement.snapAboveFloor) == "function" then
				Movement.snapAboveFloor(ch, hrp, math.clamp(tonumber(S.farm.distance) or 7, 5, 10) + 3)
			end
		end
	end
	local function stopChargingCe()
		if chargingCeNow then
			chargingCeNow = false
			GameAdapter.setHoldAction("Charge", false)
		end
	end
	local function leaveShrineIfOwned()
		if shrineKneelOwned or (shrineBusy and LocalPlayer:GetAttribute("Kneeling") ~= nil) then
			shrineKneelOwned = false
			shrineBusy = false
			local ps = LocalPlayer:FindFirstChild("PlayerScripts")
			local cm = ps and ps:FindFirstChild("CursedMenu")
			local shEv = cm and cm:FindFirstChild("Shrine")
			if shEv and shEv:IsA("BindableEvent") then
				pcall(function() shEv:Fire("close") end)
			end
			local shRem = getRemote("Shrine", "RemoteEvent")
			if shRem then
				pcall(function() shRem:FireServer("leave") end)
			end
		end
	end
	local function haltAllAutomation(statusMsg)
		stopChargingCe()
		leaveShrineIfOwned()
		dismountUnderneathIfNeeded()
		releaseActivePromptHold()
		Movement.setFarmDriving(false)
		lowHpRetreating = false
		engagedTarget = nil
		activePromptHoldTo = 0
		if statusMsg then
			Automation.status = statusMsg
		end
	end
	function Automation.onStaffPause()
		haltAllAutomation("Paused (Moderator in server)")
	end
	regCleanup(function()
		Automation.unlockingShrine = false
		haltAllAutomation("Unloaded")
	end)
	do
		local prevLevel = tonumber(LocalPlayer:GetAttribute("Level")) or 1
		local prevGrade = tostring(LocalPlayer:GetAttribute("Grade") or "")
		regConn(LocalPlayer:GetAttributeChangedSignal("Level"):Connect(function()
			if not isAliveEpoch() then return end
			local lv = tonumber(LocalPlayer:GetAttribute("Level")) or prevLevel
			if lv > prevLevel then
				prevLevel = lv
				cappedAtStatCap = -1
				ClientCtx.sendWebhook("Level Up!", ("Reached **Level %d** (`InvestmentPoints: %d`)."):format(
					lv, tonumber(LocalPlayer:GetAttribute("InvestmentPoints")) or 0
				), 0xE8C882)
			end
		end))
		regConn(LocalPlayer:GetAttributeChangedSignal("Grade"):Connect(function()
			if not isAliveEpoch() then return end
			local gr = tostring(LocalPlayer:GetAttribute("Grade") or "")
			if gr ~= "" and gr ~= prevGrade then
				prevGrade = gr
				cappedAtStatCap = -1
				ClientCtx.sendWebhook("Grade Promoted!", ("Promoted to **%s**!"):format(gr), 0xA4D2B0)
			end
		end))
		local bossRoomRem = getRemote("BossRoom", "RemoteEvent")
		if bossRoomRem then
			regConn(bossRoomRem.OnClientEvent:Connect(function(opts)
				if not isAliveEpoch() or ClientCtx.StaffPaused or type(opts) ~= "table" then return end
				if not isFarmRunning() then return end
				if opts.K == "Ask" and opts.Id ~= nil then
					task.delay(0.45, function()
						if isAliveEpoch() and isFarmRunning() and not ClientCtx.StaffPaused then
							pcall(function()
								bossRoomRem:FireServer({ K = "Answer", Id = opts.Id, Yes = true })
							end)
						end
					end)
				end
			end))
		end
		local challengeRem = getRemote("Challenge", "RemoteEvent")
		if challengeRem then
			regConn(challengeRem.OnClientEvent:Connect(function(opts)
				if not isAliveEpoch() or ClientCtx.StaffPaused or type(opts) ~= "table" then return end
				if not isFarmRunning() then return end
				if opts.K == "There" and typeof(opts.At) == "Vector3" then
					regTask(task.spawn(function()
						local t0 = os.clock()
						local rp = RaycastParams.new()
						rp.FilterType = Enum.RaycastFilterType.Exclude
						while isAliveEpoch() and (os.clock() - t0) < 5.0 do
							local ch, hrp = GameAdapter.getLocalCharacter()
							if ch and hrp then
								rp.FilterDescendantsInstances = { ch }
								if (hrp.Position - opts.At).Magnitude < 12
									and Workspace:Raycast(opts.At + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), rp)
								then
									break
								end
							end
							task.wait(0.08)
						end
						if isAliveEpoch() and isFarmRunning() and not ClientCtx.StaffPaused then
							pcall(function() challengeRem:FireServer("Ready") end)
						end
					end))
				end
			end))
		end
		local csRem = getRemote("CursedSpirits", "RemoteEvent")
		if csRem then
			regConn(csRem.OnClientEvent:Connect(function(kind, token, cards)
				if not isAliveEpoch() or ClientCtx.StaffPaused or not isFarmRunning() then return end
				if type(token) == "string" and type(cards) == "table" and #cards > 0 then
					local first = cards[1]
					local pickId = type(first) == "table" and (first.id or first.Id) or first
					if pickId then
						task.delay(0.35, function()
							if isAliveEpoch() and isFarmRunning() and not ClientCtx.StaffPaused then
								pcall(function() csRem:FireServer("Pick", token, pickId) end)
							end
						end)
					end
				end
			end))
		end
		local compRem = getRemote("Completion", "RemoteEvent")
		if compRem then
			regConn(compRem.OnClientEvent:Connect(function(payload)
				if not isAliveEpoch() then return end
				Automation.stats.missions = Automation.stats.missions + 1
				lastMissionDoneAt = os.clock()
				postKillLootUntil = math.max(postKillLootUntil, os.clock() + AC_LIMITS.automation.postKillLootHoldSec)
				local title = (type(payload) == "table" and tostring(payload.Title or payload.Name or "Job Completed")) or "Job Completed"
				ClientCtx.sendWebhook("Job Completed", ("Finished **%s** (Session total: %d)."):format(title, Automation.stats.missions), 0xA4D2B0)
			end))
		end
		local phoneListen = getRemote("Phone", "RemoteEvent")
		if phoneListen then
			regConn(phoneListen.OnClientEvent:Connect(function(kind, payload)
				if not isAliveEpoch() then return end
				if kind == "State" and type(payload) == "table" then
					if type(payload.State) == "string" then
						missionState.phoneState = payload.State
					end
					if type(payload.Note) == "string" and payload.Note ~= "" then
						missionState.phoneNote = payload.Note
					elseif payload.State == "waiting" then
						missionState.phoneNote = nil
					end
				end
			end))
		end
		local exorciseRem = getRemote("CurseExorcised", "RemoteEvent")
		if exorciseRem then
			regConn(exorciseRem.OnClientEvent:Connect(function(info)
				if not isAliveEpoch() then return end
				Automation.stats.kills = Automation.stats.kills + 1
				postKillLootUntil = math.max(postKillLootUntil, os.clock() + AC_LIMITS.automation.postKillLootHoldSec)
				if type(info) == "table" and (info.Boss or info.Kind == "Boss") then
					ClientCtx.sendWebhook("Boss Exorcised", ("Defeated **%s**!"):format(tostring(info.Name or info.Boss or "Boss")), 0xE26856)
				end
			end))
		end
		local function rebuildMissionFriendlies(pins)
			table.clear(missionState.friendlyModels)
			if type(pins) ~= "table" then return end
			for _, pin in ipairs(pins) do
				if type(pin) == "table" and typeof(pin.Model) == "Instance" and pin.Model:IsA("Model") then
					local k = tostring(pin.Kind or "")
					if k == "talk" or k == "ally" or k == "help" or k == "body" then
						missionState.friendlyModels[pin.Model] = true
					end
				end
			end
		end
		local missionEv  = getRemote("MissionEvent", "RemoteEvent")
		local missionAct = getRemote("MissionAction", "RemoteEvent")
		local pickupEv   = getRemote("PickupEvent", "RemoteEvent")
		local function scheduleMissionTalkResponse(ev)
			if not isFarmRunning() or ClientCtx.StaffPaused or not missionAct then return end
			local askId = (type(ev.Ask) == "string" and ev.Ask ~= "") and ev.Ask or nil
			local choices = (type(ev.Choices) == "table" and #ev.Choices > 0) and ev.Choices or nil
			local npcName = tostring(ev.Name or "witness")
			local talkStamp = os.clock()
			missionState.pendingTalk = { ask = askId, choices = choices, name = npcName, at = talkStamp }
			regTask(task.spawn(function()
				task.wait(0.38 + rng:NextNumber() * 0.22)
				if not isAliveEpoch() or not isFarmRunning() or ClientCtx.StaffPaused then return end
				if not missionState.pendingTalk or missionState.pendingTalk.at ~= talkStamp then return end
				if askId and choices then
					local bestChoice = nil
					local bestScore = -999
					for _, ch in ipairs(choices) do
						if type(ch) == "table" and ch.Id ~= nil then
							local cid = tostring(ch.Id)
							local low = cid:lower()
							local wordLow = tostring(ch.Word or ""):lower()
							local seenKey = npcName .. ":" .. cid
							local already = (missionState.askedTalks[seenKey] == true)
							local score = 0
							if low == "leave" or low == "back" or low == "no" then
								score = -100
							elseif low == "noproof" or wordLow:find("no proof", 1, true) then
								score = -50
							elseif low == "accuse" or low == "yes" then
								score = already and -30 or 5
							elseif low == "more" then
								score = already and -20 or 15
							else
								score = already and -10 or 50
							end
							if score > bestScore then
								bestScore = score
								bestChoice = ch
							end
						end
					end
					if bestChoice and tostring(bestChoice.Id):lower() ~= "leave" and bestScore > -80 then
						local cid = tostring(bestChoice.Id)
						missionState.askedTalks[npcName .. ":" .. cid] = true
						pcall(function() missionAct:FireServer("talk", askId, cid) end)
						return
					end
				end
				if LocalPlayer:GetAttribute("InDialogue") == true then
					tapKeyCodeSafe(Enum.KeyCode.Q)
					task.wait(0.18)
					if LocalPlayer:GetAttribute("InDialogue") == true then
						tapKeyCodeSafe(Enum.KeyCode.E)
					end
				end
				missionState.pendingTalk = nil
			end))
		end
		local function handlePhoneCall()
			if phoneRingPending or not isPhoneJobsRequested() or ClientCtx.StaffPaused then return end
			local callState = LocalPlayer:GetAttribute("MissionCall")
			if callState ~= "ringing" and callState ~= "talking" then return end
			local now = os.clock()
			if now - lastPhoneAnswerAt < 1.8 then return end
			phoneRingPending = true
			lastPhoneAnswerAt = now
			regTask(task.spawn(function()
				local lim = AC_LIMITS.automation
				if LocalPlayer:GetAttribute("MissionCall") == "ringing" then
					local delaySec = lim.phoneAnswerMinSec + rng:NextNumber() * (lim.phoneAnswerMaxSec - lim.phoneAnswerMinSec)
					task.wait(delaySec)
					if not isAliveEpoch() or not isPhoneJobsRequested() or ClientCtx.StaffPaused then
						phoneRingPending = false
						return
					end
					local ps = LocalPlayer:FindFirstChild("PlayerScripts")
					local mScript = ps and ps:FindFirstChild("Missions")
					local callAction = mScript and mScript:FindFirstChild("CallAction")
					if callAction and callAction:IsA("BindableEvent") then
						pcall(function() callAction:Fire("answer") end)
					elseif missionAct then
						pcall(function() missionAct:FireServer("answer") end)
					end
					local waitTalk = os.clock()
					while isAliveEpoch() and isPhoneJobsRequested() and not ClientCtx.StaffPaused
						and LocalPlayer:GetAttribute("MissionCall") == "ringing"
						and (os.clock() - waitTalk) < 1.5
					do
						task.wait(0.1)
					end
				end
				if VIM then
					local talkStart = os.clock()
					local taps = 0
					while isAliveEpoch() and isPhoneJobsRequested() and not ClientCtx.StaffPaused
						and LocalPlayer:GetAttribute("MissionCall") == "talking"
						and (os.clock() - talkStart) < 4.5
						and taps < 12
					do
						taps = taps + 1
						tapKeyCodeSafe(Enum.KeyCode.E)
						task.wait(0.28)
					end
				end
				if isAliveEpoch() and isPhoneJobsRequested() and LocalPlayer:GetAttribute("MissionCall") == "talking" and missionAct then
					pcall(function() missionAct:FireServer("go") end)
				end
				phoneRingPending = false
			end))
		end
		regConn(LocalPlayer:GetAttributeChangedSignal("MissionCall"):Connect(function()
			if not isAliveEpoch() then return end
			local st = LocalPlayer:GetAttribute("MissionCall")
			if st == "ringing" or st == "talking" then
				handlePhoneCall()
			end
		end))
		if missionEv then
			regConn(missionEv.OnClientEvent:Connect(function(ev)
				if not isAliveEpoch() or type(ev) ~= "table" then return end
				local kind = tostring(ev.Kind or "")
				if kind == "Call" then
					task.delay(0.15, function()
						if isAliveEpoch() then handlePhoneCall() end
					end)
				elseif kind == "Drive" or kind == "Depart" or kind == "Return" then
					local nowT = os.clock()
					local isBack = (kind == "Return") or (kind == "Drive" and ev.Back == true)
					if isBack then
						missionState.returning = true
						missionState.traveling = true
						missionState.travelingSince = nowT
						missionState.active = false
						missionState.rawPins = {}
						table.clear(missionState.friendlyModels)
					else
						local alreadyHere = missionState.active
							and LocalPlayer:GetAttribute("MissionCover") ~= true
							and (nowT - (missionState.arriveAt or 0)) < 12.0
						if not alreadyHere then
							missionState.traveling = true
							missionState.travelingSince = nowT
							missionState.returning = false
						end
						if kind == "Depart" then
							missionState.rawPins = {}
							table.clear(missionState.friendlyModels)
						end
					end
					missionState.pendingTalk = nil
					missionState.route = nil
				elseif kind == "Arrive" then
					missionState.active = true
					missionState.traveling = false
					missionState.travelingSince = 0
					missionState.returning = false
					missionState.completePending = false
					missionState.completeSince = 0
					missionState.arriveAt = os.clock()
					missionState.jobId = ev.Id or missionState.jobId
					missionState.place = ev.Place or missionState.place
					missionState.phase = tostring(ev.Stage or "investigate")
					missionState.stage = 1
					missionState.rows = type(ev.List) == "table" and ev.List or {}
					missionState.rawPins = type(ev.Pins) == "table" and ev.Pins or {}
					missionState.route = nil
					missionState.bossSpotArrived = 0
					missionState.pendingTalk = nil
					table.clear(missionState.askedTalks)
					table.clear(missionState.doorUseCooldown)
					missionState.fsm.state = "OBJECTIVE"
					missionState.fsm.objKind = nil
					missionState.fsm.objKey = nil
					missionState.fsm.stuckStage = 0
					missionState.fsm.bestDist = math.huge
					rebuildMissionFriendlies(missionState.rawPins)
				elseif kind == "Objectives" then
					missionState.active = true
					if LocalPlayer:GetAttribute("MissionCover") ~= true then
						missionState.traveling = false
					end
					if type(ev.List) == "table" then missionState.rows = ev.List end
					if type(ev.Pins) == "table" then
						missionState.rawPins = ev.Pins
						rebuildMissionFriendlies(missionState.rawPins)
					end
					if type(ev.Stage) == "string" then missionState.phase = ev.Stage end
				elseif kind == "Stage" then
					if type(ev.Stage) == "number" then missionState.stage = ev.Stage end
					missionState.route = nil
				elseif kind == "Route" then
					missionState.route = {
						key    = ev.Key,
						ok     = ev.Ok == true,
						via    = ev.Via,
						points = type(ev.Points) == "table" and ev.Points or nil,
						walk   = ev.Walk,
						at     = os.clock(),
					}
				elseif kind == "Door" then
					missionState.doorFadeUntil = os.clock() + (tonumber(ev.In) or 0.22) + 0.65
					missionState.route = nil
				elseif kind == "Talk" then
					scheduleMissionTalkResponse(ev)
				elseif kind == "Complete" then
					missionState.completePending = true
					missionState.completeSince = os.clock()
					missionState.rawPins = {}
					missionState.route = nil
					missionState.pendingTalk = nil
					table.clear(missionState.friendlyModels)
					lastMissionDoneAt = os.clock()
				elseif kind == "Failed" or kind == "Home" then
					missionState.active = false
					missionState.traveling = false
					missionState.travelingSince = 0
					missionState.returning = false
					missionState.completePending = false
					missionState.completeSince = 0
					missionState.rawPins = {}
					missionState.rows = {}
					missionState.route = nil
					missionState.bossSpotArrived = 0
					missionState.pendingTalk = nil
					missionState.pickupCar = nil
					table.clear(missionState.friendlyModels)
					table.clear(missionState.askedTalks)
					table.clear(missionState.doorUseCooldown)
					missionState.fsm.state = "IDLE"
					missionState.fsm.objKind = nil
					missionState.fsm.objKey = nil
					missionState.fsm.stuckStage = 0
					missionState.fsm.bestDist = math.huge
				end
			end))
		end
		if pickupEv then
			regConn(pickupEv.OnClientEvent:Connect(function(ev)
				if not isAliveEpoch() or type(ev) ~= "table" then return end
				if ev.K == "Come" and type(ev.Plan) == "table" and ev.Plan.Lead == LocalPlayer.UserId then
					missionState.pickupCar = {
						id      = ev.Plan.Id,
						plan    = ev.Plan,
						mine    = true,
						boardAt = nil,
						leaving = false,
						gone    = false,
					}
				elseif ev.K == "Board" and missionState.pickupCar and missionState.pickupCar.id == ev.Id then
					missionState.pickupCar.boardAt = ev.At or os.clock()
				elseif (ev.K == "Leave" or ev.K == "Gone") and missionState.pickupCar and missionState.pickupCar.id == ev.Id then
					missionState.pickupCar = nil
				end
			end))
		end
	end
	function Automation.shouldYieldToDefense(now)
		if GameAdapter.ourBlockHeld then
			return true, "blocking"
		end
		if Minigames and Minigames.isBusy(now) then
			return true, "qte"
		end
		local lim = AC_LIMITS.automation
		if (now - (GameAdapter.lastDashFireAt or 0)) < lim.dodgeYieldSec then
			return true, "rolling"
		end
		local pingExtra = (ClientCtx.getPingMs() * 0.001) + 0.12
		local yieldWindow = lim.parryYieldEtaSec + pingExtra
		for _, th in pairs(ParryEngine.activeThreats or {}) do
			if type(th) == "table" and not th.triggered and type(th.hitTime) == "number" then
				local eta = th.hitTime - now
				if eta >= -0.06 and eta <= yieldWindow and (th.lastDist or 0) <= (th.reach or 9) + 14 then
					return true, (th.unparryable and "rolling" or "incoming_attack")
				end
			end
		end
		local _, myHrp = GameAdapter.getLocalCharacter()
		for model, till in pairs(ParryEngine.chargingUntil) do
			local root = now < till and model.Parent and GameAdapter.getModelRoot(model)
			if root and myHrp and (root.Position - myHrp.Position).Magnitude <= 16 then
				return true, "incoming_attack"
			end
		end
		return false, nil
	end
	local DOMAIN_KEYWORDS = {
		"MalevolentShrine", "UnlimitedVoid", "ChimeraShadowGarden",
		"CoffinoftheIronMountain", "TimeCellMoonPalace", "AuthenticMutualLove",
	}
	local function checkAutoSimpleDomain(myChar, myPos, now)
		if (now - lastSimpleDomAt) < 6.0 then return end
		if myChar:GetAttribute("SimpleDomain") == true then return end
		local domainNear = false
		for _, kw in ipairs(DOMAIN_KEYWORDS) do
			if LocalPlayer:GetAttribute(kw) ~= nil or myChar:GetAttribute(kw) ~= nil then
				domainNear = true
				break
			end
		end
		if not domainNear then
			local world = Workspace:FindFirstChild("World")
			local veils = world and world:FindFirstChild("Veils")
			for _, v in ipairs(veils and veils:GetChildren() or {}) do
				if v:GetAttribute("Domain") == true and v:GetAttribute("OwnerUserId") ~= LocalPlayer.UserId then
					local p = Movement.getModelPos(v)
					if p and (p - myPos).Magnitude <= 85 then
						domainNear = true
						break
					end
				end
			end
		end
		if domainNear then
			for _, sdName in ipairs({ "Simple Domain", "Hollow Wicker Basket", "Falling Blossom Emotion" }) do
				local ok = GameAdapter.fireHotbarMove(sdName)
				if ok then
					lastSimpleDomAt = now
					return
				end
			end
		end
	end
	local firePromptFn = (type(fireproximityprompt) == "function" and fireproximityprompt) or nil
	local function triggerPromptSafe(prompt, now)
		if not prompt or not prompt.Parent or not prompt:IsA("ProximityPrompt") or not prompt.Enabled then
			return false
		end
		if missionState.activeHoldPrompt == prompt and now < activePromptHoldTo then
			return true
		end
		local exp = promptBlacklist[prompt]
		if exp and now < exp then return false end
		if (now - lastPromptAt) < AC_LIMITS.automation.promptCooldownSec then
			return false
		end
		local isCritical = (prompt:GetAttribute("MissionPrompt") == true)
			or (prompt:GetAttribute("StoryPrompt") == true)
			or (prompt.Name == "Door")
			or (prompt.Name == "ItemPrompt")
			or (prompt.Name == "Gather")
			or (prompt.Name == "EscortUp")
		local tries = (promptAttempts[prompt] or 0) + 1
		promptAttempts[prompt] = tries
		if not isCritical then
			if tries > 3 then
				promptBlacklist[prompt] = now + 25.0
				return false
			end
		elseif tries > 6 then
			promptAttempts[prompt] = 0
			promptBlacklist[prompt] = now + 2.5
			return false
		end
		lastPromptAt = now
		local holdDur = math.clamp(tonumber(prompt.HoldDuration) or 0, 0, 6.0)
		if firePromptFn and (holdDur <= 0.15 or tries == 1) then
			local ok = pcall(firePromptFn, prompt)
			if ok then
				if holdDur > 0.15 then
					activePromptHoldTo = now + 0.22
				end
				return true
			end
		end
		if holdDur > 0.05 then
			releaseActivePromptHold()
			activePromptHoldTo = now + holdDur + 0.30
			missionState.activeHoldPrompt = prompt
		end
		local kc = prompt.KeyboardKeyCode
		if kc == Enum.KeyCode.None then kc = Enum.KeyCode.E end
		pcall(function()
			prompt:InputHoldBegin()
			if holdDur > 0.15 and VIM and kc then
				missionState.activeHoldKey = kc
				VIM:SendKeyEvent(true, kc, false, game)
			end
			task.delay(holdDur + 0.18, function()
				if not isAliveEpoch() then return end
				local stillOurs = (missionState.activeHoldPrompt == prompt)
				if prompt and prompt.Parent then
					pcall(function() prompt:InputHoldEnd() end)
				end
				if stillOurs then
					if VIM and kc and missionState.activeHoldKey == kc then
						missionState.activeHoldKey = nil
						pcall(function() VIM:SendKeyEvent(false, kc, false, game) end)
					end
					missionState.activeHoldPrompt = nil
				end
				if holdDur > 0.15 and firePromptFn and prompt and prompt.Parent and prompt.Enabled then
					pcall(firePromptFn, prompt)
				end
			end)
		end)
		return true
	end
	local function findFirstEnabledPrompt(rootInst, requiredAttr)
		if not rootInst then return nil end
		for _, d in ipairs(rootInst:GetDescendants()) do
			if d:IsA("ProximityPrompt") and d.Enabled then
				if not requiredAttr or d:GetAttribute(requiredAttr) == true then
					local exp = promptBlacklist[d]
					if not exp or os.clock() >= exp then
						return d
					end
				end
			end
		end
		return nil
	end
	local function findNearestClaimableLoot(myPos, maxRadius)
		local now = os.clock()
		local runId = myMissionRunId()
		local bestPrompt, bestPos, bestLabel, bestDist = nil, nil, nil, maxRadius or 95
		local function considerContainer(inst, prompt, label)
			if not prompt then return end
			local p = Movement.getModelPos(prompt.Parent) or Movement.getModelPos(inst)
			if not p or p.Y < AC_LIMITS.automation.voidFloorY then return end
			local d = (p - myPos).Magnitude
			if d < bestDist then
				bestDist = d
				bestPrompt = prompt
				bestPos = p
				bestLabel = label
			end
		end
		for _, bag in ipairs(CollectionService:GetTagged("LootBag")) do
			local forAttr = bag:GetAttribute("For")
			if forAttr == nil or forAttr == runId then
				local pr = findFirstEnabledPrompt(bag, "LootPrompt") or findFirstEnabledPrompt(bag, nil)
				considerContainer(bag, pr, "Loot Bag")
			end
		end
		for _, orb in ipairs(CollectionService:GetTagged("CursedOrb")) do
			if orb:GetAttribute("OrbFor") == LocalPlayer.UserId then
				local pr = findFirstEnabledPrompt(orb, nil)
				considerContainer(orb, pr, "Cursed Orb")
			end
		end
		for _, drop in ipairs(CollectionService:GetTagged("Dropped")) do
			if not drop:GetAttribute("Taken") and not drop:GetAttribute("Gone") then
				local pr = findFirstEnabledPrompt(drop, nil)
				if pr and not pr:GetAttribute("ShopPrompt") and not pr:GetAttribute("BountyPrompt") and not pr:GetAttribute("ShrinePrompt") then
					considerContainer(drop, pr, "Dropped Loot")
				end
			end
		end
		for _, head in ipairs(CollectionService:GetTagged("SeveredHeadCopy")) do
			local pr = findFirstEnabledPrompt(head, nil)
			considerContainer(head, pr, "Bounty Head")
		end
		return bestPrompt, bestPos, bestLabel, bestDist
	end
	local STAT_CASCADE_ORDER = { "Strength", "Defense", "Agility", "Intelligence", "Barrier" }
	local function pickSpendableStat()
		local pts = tonumber(LocalPlayer:GetAttribute("InvestmentPoints")) or 0
		if pts <= 0 then return nil, 0 end
		local globalCap = tonumber(LocalPlayer:GetAttribute("StatCap")) or 100
		if cappedAtStatCap == globalCap then
			return nil, 0
		end
		local noCe = (LocalPlayer:GetAttribute("Energy") == "none")
		local ordered = { S.farm.rerollFarm and "Intelligence" or tostring(S.farm.focusStat or "Strength") }
		for _, st in ipairs(STAT_CASCADE_ORDER) do
			if st ~= ordered[1] then
				ordered[#ordered + 1] = st
			end
		end
		for _, statName in ipairs(ordered) do
			if not (noCe and statName == "Barrier") then
				local curVal = tonumber(LocalPlayer:GetAttribute(statName)) or 0
				local thisCap = tonumber(LocalPlayer:GetAttribute(statName .. "Cap")) or globalCap
				if thisCap > 0 and curVal < thisCap then
					local room = thisCap - curVal
					local chunk = (pts >= 10 and room >= 10) and 10 or 1
					return statName, chunk
				end
			end
		end
		cappedAtStatCap = globalCap
		return nil, 0
	end
	local function findNearestShrine(myPos)
		local bestModel, bestKneelPos, bestDist = nil, nil, math.huge
		for _, sh in ipairs(CollectionService:GetTagged("Shrine")) do
			if sh:IsDescendantOf(Workspace) then
				local kneelCF = (ShrineMod and type(ShrineMod.KneelOf) == "function" and ShrineMod.KneelOf(sh)) or nil
				local p = (typeof(kneelCF) == "CFrame" and kneelCF.Position) or Movement.getModelPos(sh)
				if p then
					local d = (p - myPos).Magnitude
					if d < bestDist then
						bestDist = d
						bestModel = sh
						bestKneelPos = p
					end
				end
			end
		end
		return bestModel, bestKneelPos, bestDist
	end
	local function runShrineStatSession(myChar, myHrp, dt, now)
		if now < shrineBackoffTo then return false end
		if Movement.isLocalInCombat(myChar) or RaidHelper.isActive() then
			if shrineKneelOwned then leaveShrineIfOwned() end
			return false
		end
		local pts = tonumber(LocalPlayer:GetAttribute("InvestmentPoints")) or 0
		local minBatch = math.max(1, tonumber(S.farm.statBatch) or 3)
		local targetStat, chunk = pickSpendableStat()
		local meetAina = LocalPlayer:GetAttribute("AinaNext") == 1
		if meetAina then
			targetStat, minBatch = targetStat or "skills", 0
		end
		if not targetStat or (not shrineKneelOwned and pts < minBatch) then
			if shrineKneelOwned then leaveShrineIfOwned() end
			return false
		end
		local shrineModel, kneelPos, dist = findNearestShrine(myHrp.Position)
		if not shrineModel or not kneelPos then return false end
		if dist > AC_LIMITS.automation.shrineReach then
			Movement.setFarmDriving(true)
			Movement.stepTowardPoint(myChar, myHrp, kneelPos + Vector3.new(0, 2.5, 0), S.move.tweenSpeed, dt, 22)
			Automation.status = ("Visiting Shrine to upgrade %s (%dm)"):format(targetStat, math.floor(dist + 0.5))
			return true
		end
		if LocalPlayer:GetAttribute("Kneeling") == nil then
			Movement.setFarmDriving(false)
			local pr = findFirstEnabledPrompt(shrineModel, "ShrinePrompt") or findFirstEnabledPrompt(shrineModel, nil)
			if pr then
				shrineKneelOwned = true
				triggerPromptSafe(pr, now)
				Automation.status = "Kneeling at Shrine..."
			else
				shrineBackoffTo = now + 10.0
			end
			return true
		end
		if not shrineBusy then
			shrineBusy = true
			shrineKneelOwned = true
			regTask(task.spawn(function()
				task.wait(0.35)
				local invRem = getRemote("InvestStat", "RemoteFunction")
				while isAliveEpoch() and S.farm.autoStats and not ClientCtx.StaffPaused do
					local curCh = LocalPlayer.Character
					if not curCh or Movement.isLocalInCombat(curCh) or LocalPlayer:GetAttribute("Kneeling") == nil then
						break
					end
					local stName, amt = pickSpendableStat()
					if not stName or amt <= 0 or not invRem then break end
					Automation.status = ("Upgrading %s (+%d)..."):format(stName, amt)
					local beforeVal = tonumber(LocalPlayer:GetAttribute(stName)) or 0
					local okInv = pcall(function() invRem:InvokeServer(stName, amt) end)
					task.wait(0.28)
					local afterVal = tonumber(LocalPlayer:GetAttribute(stName)) or beforeVal
					if not okInv or afterVal <= beforeVal then
						shrineBackoffTo = os.clock() + 15.0
						break
					end
					Automation.stats.statsSpent = Automation.stats.statsSpent + (afterVal - beforeVal)
				end
				if meetAina and isAliveEpoch() then
					Automation.status = "Meeting Aina"
					local since = os.clock()
					while os.clock() - since < 7 and LocalPlayer:GetAttribute("Kneeling") ~= nil do task.wait(0.2) end
					local story = getRemote("StoryAct", "RemoteFunction")
					if story and LocalPlayer:GetAttribute("Kneeling") ~= nil then pcall(story.InvokeServer, story, "aina", "1") end
					shrineBackoffTo = os.clock() + 15
				end
				leaveShrineIfOwned()
				shrineBusy = false
			end))
		end
		return true
	end
	function Automation.unlockAllShrines()
		if Automation.unlockingShrine then
			ClientCtx.notify("Shrine Unlocker", "Already unlocking shrines...", 2.5)
			return
		end
		if ClientCtx.StaffPaused then
			ClientCtx.notify("Paused", "Paused while a moderator is in the server.", 3)
			return
		end
		local ch, hrp = GameAdapter.getLocalCharacter()
		if not ch or not hrp or Movement.isLocalInCombat(ch) then
			ClientCtx.notify("Cannot Start", "Leave combat and spawn your character first.", 3.5)
			return
		end
		local shrines = {}
		local knownStr = tostring(LocalPlayer:GetAttribute("ShrinesKnown") or "")
		for _, sh in ipairs(CollectionService:GetTagged("Shrine")) do
			if sh:IsDescendantOf(Workspace) then
				local shId = (ShrineMod and type(ShrineMod.IdOf) == "function" and ShrineMod.IdOf(sh)) or tostring(sh:GetAttribute("ShrineId") or "")
				if shId == "" or not knownStr:find(shId, 1, true) then
					local kcf = (ShrineMod and type(ShrineMod.KneelOf) == "function" and ShrineMod.KneelOf(sh)) or nil
					local pos = (typeof(kcf) == "CFrame" and kcf.Position) or Movement.getModelPos(sh)
					if pos then
						shrines[#shrines + 1] = { model = sh, pos = pos, title = (ShrineMod and ShrineMod.TitleOf and ShrineMod.TitleOf(sh)) or "Shrine" }
					end
				end
			end
		end
		if #shrines == 0 then
			ClientCtx.notify("All Shrines Unlocked", "Every Shrine in this area is already unlocked!", 3.5)
			return
		end
		Automation.unlockingShrine = true
		ClientCtx.notify("Unlocking Shrines", ("Visiting %d undiscovered shrines..."):format(#shrines), 3.5)
		regTask(task.spawn(function()
			local unlocked = 0
			for idx, item in ipairs(shrines) do
				if not isAliveEpoch() or not Automation.unlockingShrine or ClientCtx.StaffPaused then break end
				local t0 = os.clock()
				while isAliveEpoch() and Automation.unlockingShrine and (os.clock() - t0) < 35 do
					local c, h = GameAdapter.getLocalCharacter()
					if not c or not h or Movement.isLocalInCombat(c) then break end
					Movement.setFarmDriving(true)
					local arrived = Movement.stepTowardPoint(c, h, item.pos + Vector3.new(0, 2.5, 0), S.move.tweenSpeed, 0.03, 24)
					Automation.status = ("Unlocking %s (%d/%d)"):format(item.title, idx, #shrines)
					if arrived then break end
					task.wait(0.03)
				end
				Movement.setFarmDriving(false)
				local pr = findFirstEnabledPrompt(item.model, "ShrinePrompt") or findFirstEnabledPrompt(item.model, nil)
				if pr then
					shrineKneelOwned = true
					triggerPromptSafe(pr, os.clock())
					local waitK = os.clock()
					while isAliveEpoch() and LocalPlayer:GetAttribute("Kneeling") == nil and (os.clock() - waitK) < 2.6 do
						task.wait(0.1)
					end
					if LocalPlayer:GetAttribute("Kneeling") ~= nil then
						unlocked = unlocked + 1
						task.wait(0.45)
						leaveShrineIfOwned()
						task.wait(0.7)
					else
						shrineKneelOwned = false
					end
				end
			end
			Movement.setFarmDriving(false)
			Automation.unlockingShrine = false
			Automation.status = "Idle"
			ClientCtx.notify("Shrines Unlocked", ("Unlocked %d shrines for fast travel."):format(unlocked), 4)
		end))
	end
	local function getEntityHealth(model)
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum then
			local cur = hum.Health
			return cur, math.max(hum.MaxHealth, 1), hum
		end
		local cur = tonumber(model:GetAttribute("Health"))
		local mx  = tonumber(model:GetAttribute("MaxHealth")) or 100
		return cur, math.max(mx, 1), nil
	end
	local EXECUTE_REACH = 5.2
	local function isDownedExecuteTarget(model, curHp)
		if not curHp or curHp <= 0 or model:GetAttribute("Died") == true then
			return false
		end
		return model:GetAttribute("KnockedDown") == true
	end
	local function isHostilePvETarget(model, myChar, onlyBosses, now)
		if not model or model == myChar or not model:IsA("Model") or not model.Parent then
			return false
		end
		local exp = targetBlacklist[model]
		if exp and now < exp then return false end
		local questOf = model:GetAttribute("StoryQuestFoe")
		if questOf ~= nil and questOf ~= LocalPlayer.UserId then return false end
		if Players:GetPlayerFromCharacter(model) ~= nil then return false end
		if model:GetAttribute("SpawnProtected") == true
			or model:GetAttribute("Died") == true
			or model:GetAttribute("Dead") == true
		then
			return false
		end
		local faction = tostring(model:GetAttribute("Faction") or "")
		if faction == "Ally"
			or faction == "Civilian"
			or faction == "Friendly"
			or model:GetAttribute("Civilian") == true
			or model:GetAttribute("Witness") == true
			or model:GetAttribute("Ally") == true
			or model:GetAttribute("Escort") == true
			or model:GetAttribute("EscortAlly") == true
			or model:GetAttribute("EscortOf") ~= nil
			or model:GetAttribute("MissionEscort") ~= nil
			or model:GetAttribute("EscortKind") ~= nil
			or model:GetAttribute("Assessor") ~= nil
			or model:GetAttribute("Friendly") == true
			or model:GetAttribute("StoryPerson") ~= nil
			or model:GetAttribute("Disguised") == true
			or missionState.friendlyModels[model] == true
		then
			return false
		end
		local ownerId = model:GetAttribute("SummonOf") or model:GetAttribute("OwnerId") or model:GetAttribute("OwnerUserId")
		if ownerId == LocalPlayer.UserId or ownerId == myMissionRunId() then return false end
		if CollectionService:HasTag(model, "WeaponShop_Keeper")
			or CollectionService:HasTag(model, "FoodShop_Keeper")
			or CollectionService:HasTag(model, "Tailor_Keeper")
			or CollectionService:HasTag(model, "BM_Vendor")
		then
			return false
		end
		local isRaidFoe = (model:GetAttribute("RaidFoe") ~= nil)
		local isBoss = CollectionService:HasTag(model, "Boss")
			or model:GetAttribute("Boss") ~= nil
			or model:GetAttribute("BossId") ~= nil
			or model:GetAttribute("MissionBoss") == true
			or model:GetAttribute("ChallengeBoss") ~= nil
			or model:GetAttribute("Mammoth") ~= nil
			or ((tonumber(model:GetAttribute("KaisenGrade")) or 0) >= 6 and (tonumber(model:GetAttribute("KaisenAggro") or 0) > 0))
		if onlyBosses == "none" and model:GetAttribute("ChallengeBoss") ~= nil then return false end
		if onlyBosses == true and not isBoss then return false end
		if not isBoss and not isRaidFoe then
			if model:GetAttribute("KaisenFolk") == true and (tonumber(model:GetAttribute("KaisenAggro") or 0) == 0) then
				return false
			end
			if (faction == "Kaisen" or model:GetAttribute("Kaisen") ~= nil)
				and (tonumber(model:GetAttribute("KaisenAggro") or 0) == 0 or tostring(model:GetAttribute("KaisenState") or "") == "escort")
			then
				return false
			end
			if model:GetAttribute("NoReward") == true
				and faction ~= "Curse"
				and faction ~= "CurseUser"
				and model:GetAttribute("Curse") ~= true
				and model:GetAttribute("CurseUser") ~= true
			then
				return false
			end
		end
		local hrp = GameAdapter.getModelRoot(model)
		if not hrp or hrp.Position.Y < AC_LIMITS.automation.voidFloorY then return false end
		local curHp, maxHp = getEntityHealth(model)
		if not curHp or (curHp <= 0 and not isBoss) then return false end
		if curHp <= 0 then return false end
		return true, hrp, curHp, maxHp, isBoss
	end
	local function isBlockedByMissionVeil(fromPos, toPos)
		if typeof(fromPos) ~= "Vector3" or typeof(toPos) ~= "Vector3" then return false end
		local world = Workspace:FindFirstChild("World")
		local missions = world and world:FindFirstChild("Missions")
		if not missions then return false end
		local callId = tostring(LocalPlayer:GetAttribute("MissionCallId") or "")
		for _, mFolder in ipairs(missions:GetChildren()) do
			if callId == "" or mFolder.Name:find(callId, 1, true) then
				local veils = mFolder:FindFirstChild("Veils")
				if veils then
					for _, wall in ipairs(veils:GetChildren()) do
						if wall:IsA("BasePart") and wall.CanCollide then
							local hs = wall.Size * 0.5
							local p1 = wall.CFrame:PointToObjectSpace(fromPos)
							local p2 = wall.CFrame:PointToObjectSpace(toPos)
							local crossesZ = (p1.Z * p2.Z < 0)
								or (math.abs(p1.Z) <= hs.Z + 2.0 and math.abs(p2.Z) > hs.Z + 4.0 and (p1.Z == 0 or (p1.Z > 0) ~= (p2.Z > 0)))
							if crossesZ then
								local t = (p1.Z ~= p2.Z) and math.clamp(p1.Z / (p1.Z - p2.Z), 0, 1) or 0.5
								local hitX = p1.X + (p2.X - p1.X) * t
								local hitY = p1.Y + (p2.Y - p1.Y) * t
								if math.abs(hitX) <= hs.X + 4.0 and math.abs(hitY) <= hs.Y + 4.0 then
									return true
								end
							end
						end
					end
				end
			end
		end
		return false
	end
	local function scanNearestEnemy(myChar, refPos, maxRadius, onlyBosses, now)
		local bestModel, bestHrp, bestHp, bestMaxHp, bestDist = nil, nil, 0, 100, maxRadius or 900
		local candidates = {}
		local world = Workspace:FindFirstChild("World")
		local entities = world and world:FindFirstChild("Entities")
		if entities then
			for _, m in ipairs(entities:GetChildren()) do
				candidates[#candidates + 1] = m
			end
		end
		for _, b in ipairs(CollectionService:GetTagged("Boss")) do
			if b:IsA("Model") then
				candidates[#candidates + 1] = b
			elseif b.Parent and b.Parent:IsA("Model") then
				candidates[#candidates + 1] = b.Parent
			end
		end
		local checkVeil = (LocalPlayer:GetAttribute("MissionCallId") ~= nil and tostring(LocalPlayer:GetAttribute("MissionCallId")) ~= "")
		for _, m in ipairs(candidates) do
			local ok, hrp, curHp, maxHp, isBoss = isHostilePvETarget(m, myChar, onlyBosses, now)
			if ok and hrp then
				if checkVeil and isBlockedByMissionVeil(refPos, hrp.Position) then
					continue
				end
				local d = (hrp.Position - refPos).Magnitude
				local scoreDist = isBoss and (d * 0.65) or d
				if m == engagedTarget then scoreDist = d <= 45 and 0 or scoreDist * 0.45 end
				if scoreDist < bestDist then
					bestDist = scoreDist
					bestModel = m
					bestHrp = hrp
					bestHp = curHp
					bestMaxHp = maxHp
				end
			end
		end
		return bestModel, bestHrp, bestHp, bestMaxHp
	end
	local function getPrettyEnemyName(model)
		local raw = tostring(model:GetAttribute("CurseName") or model:GetAttribute("CurseUserName") or model:GetAttribute("Boss") or model:GetAttribute("KaisenName") or model:GetAttribute("CursePersona") or model.Name)
		if raw:match("^%x+%-%x+%-%x+") then
			return (model:GetAttribute("Curse") or model:GetAttribute("CursePersona")) and "Curse Spirit" or "Sorcerer"
		end
		return raw
	end
	local function bossWord(s) return (tostring(s or ""):lower():gsub("[^%a]", "")) end
	function Assist.handsReady(char)
		return char:GetAttribute("HasWeapon") == true
	end
	local function frontOf(root, studs)
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		look = look.Magnitude > 0.05 and look.Unit or Vector3.new(0, 0, -1)
		return root.Position + look * studs + Vector3.new(0, 0.4, 0)
	end
	local function engageEnemy(myChar, myHrp, targetModel, targetHrp, curHp, maxHp, dt, now)
		local lim = AC_LIMITS.automation
		local yieldDef, yieldReason = Automation.shouldYieldToDefense(now)
		if yieldDef then engagedLastDropAt = engagedLastDropAt + dt end
		local stuckMaxDist = (Automation.activeTask == "Boss Farm" and S.farm.bossStyle == "Hover Gun")
			and math.max(18, (tonumber(S.farm.gunHoverHeight) or 24) + 12)
			or 18
		if engagedTarget ~= targetModel then
			engagedTarget = targetModel
			engagedBestHp = curHp
			engagedLastDropAt = now
		elseif curHp < engagedBestHp - 0.5 then
			engagedBestHp = curHp
			engagedLastDropAt = now
		elseif (now - engagedLastDropAt) >= (lim.stuckTimeoutSec * 0.5) and (now - lastUnsheatheAt) >= 4.0 and (targetHrp.Position - myHrp.Position).Magnitude <= stuckMaxDist then
			lastUnsheatheAt = now
			GameAdapter.tapAction("Weapon")
		elseif (now - engagedLastDropAt) >= lim.stuckTimeoutSec and (targetHrp.Position - myHrp.Position).Magnitude <= stuckMaxDist then
			targetBlacklist[targetModel] = now + math.min(lim.blacklistDurationSec, 8.0)
			engagedTarget = nil
			return false
		end
		stopChargingCe()
		local zone = ParryEngine.dangerZones[targetModel]
		if zone and now < zone.till and (now - (GameAdapter.lastDashFireAt or 0)) >= lim.dodgeYieldSec then
			local away = (myHrp.Position - targetHrp.Position) * Vector3.new(1, 0, 1)
			away = (away.Magnitude > 0.1) and away.Unit or -targetHrp.CFrame.LookVector
			local out = targetHrp.Position + away * (zone.radius + 3)
			if RaidHelper.isActive() then out = RaidHelper.clampPos(out, now) end
			Movement.setFarmDriving(true)
			Movement.stepTowardPoint(myChar, myHrp, out, S.move.tweenSpeed, dt, 0, targetHrp.Position)
			Automation.status = "Stepping out of danger..."
			return true
		end
		if yieldReason == "rolling" then
			Movement.setFarmDriving(false)
			Automation.status = "Evading unblockable attack..."
			return true
		end
		local downed = isDownedExecuteTarget(targetModel, curHp)
		if downed and sustainState.spareDowned then
			targetBlacklist[targetModel] = now + 30.0
			engagedTarget = nil
			return false
		end
		local distSetting = math.clamp(tonumber(S.farm.distance) or 6, 3, 14)
		local bossFight = Automation.activeTask == "Boss Farm" and not S.farm.rerollFarm
		local style = tostring(bossFight and S.farm.bossStyle or S.farm.style or "Hover Above")
		local tCF = targetHrp.CFrame
		local tPos = tCF.Position
		local desiredPos
		if downed then
			dismountUnderneathIfNeeded(myChar, myHrp)
			desiredPos = tPos - (tCF.LookVector * 3.2) + Vector3.new(0, 0.5, 0)
		elseif style == "Stay Below" then
			local backFlat = Vector3.new(tCF.LookVector.X, 0, tCF.LookVector.Z)
			backFlat = (backFlat.Magnitude > 0.01) and backFlat.Unit or Vector3.new(0, 0, -1)
			local yOff = math.clamp(distSetting, 3.0, 8.0)
			local floorMin = (AC_LIMITS.automation.voidFloorY or -180) + 6
			desiredPos = Vector3.new(
				tPos.X - backFlat.X * 0.45,
				math.max(tPos.Y - yOff, floorMin),
				tPos.Z - backFlat.Z * 0.45
			)
			underneathActive = ((tPos - myHrp.Position).Magnitude <= distSetting + 10)
		elseif style == "Stay In Front" then
			dismountUnderneathIfNeeded(myChar, myHrp)
			desiredPos = frontOf(targetHrp, math.min(distSetting, 4.5))
		elseif style == "Hover Above" then
			dismountUnderneathIfNeeded(myChar, myHrp)
			desiredPos = tPos + Vector3.new(0, math.clamp(distSetting, 5.0, 7.5), 0)
		elseif style == "Hover Gun" then
			dismountUnderneathIfNeeded(myChar, myHrp)
			local hoverH = math.clamp(tonumber(S.farm.gunHoverHeight) or 24, 12, 55)
			desiredPos = tPos + Vector3.new(1.2, hoverH, 0)
		elseif style == "Circle Around" then
			dismountUnderneathIfNeeded(myChar, myHrp)
			local ang = now * 1.85
			desiredPos = tPos + Vector3.new(math.cos(ang) * distSetting, 0.6, math.sin(ang) * distSetting)
		else
			dismountUnderneathIfNeeded(myChar, myHrp)
			desiredPos = (tCF * CFrame.new(0, 0.4, distSetting)).Position
		end
		local inRaidNow = RaidHelper.isActive()
		if inRaidNow then
			desiredPos = RaidHelper.clampPos(desiredPos, now)
		end
		local rawDist = (tPos - myHrp.Position).Magnitude
		local rb = missionState.rbTrack
		if not rb or rb.target ~= targetModel or (now - (rb.at or 0)) > 4.0 then
			rb = { target = targetModel, lastDist = rawDist, count = 0, at = now }
			missionState.rbTrack = rb
		else
			if Movement.farmDriving and rawDist > 18 and (rawDist - rb.lastDist) >= 14.0 then
				rb.count = rb.count + 1
				rb.at = now
				if rb.count >= 3 then
					targetBlacklist[targetModel] = now + 20.0
					missionState.rbTrack = nil
					Movement.setFarmDriving(false)
					Automation.status = "Skipping unreachable target..."
					return false
				end
			end
			rb.lastDist = rawDist
		end
		if not Movement.isLocalInCombat(myChar) or not (GameAdapter.SafeZone and GameAdapter.SafeZone.At and GameAdapter.SafeZone.At(desiredPos)) then
			Movement.setFarmDriving(true)
			local lift = (rawDist > 38 and style ~= "Stay Below" and not missionState.active and not inRaidNow) and 22 or 0
			Movement.stepTowardPoint(myChar, myHrp, desiredPos, S.move.tweenSpeed, dt, lift, tPos)
		end
		local cam = Workspace.CurrentCamera
		if (style == "Hover Above" or style == "Stay Below") and rawDist <= 16 and cam and cam.CameraType == Enum.CameraType.Custom then
			pcall(function()
				cam.CFrame = CFrame.lookAt(cam.CFrame.Position, tPos)
			end)
		end
		local enemyLabel = getPrettyEnemyName(targetModel)
		local hpPct = math.clamp(math.floor((curHp / math.max(maxHp, 1)) * 100 + 0.5), 0, 100)
		Automation.status = downed
			and ("Finishing %s..."):format(enemyLabel)
			or (style == "Hover Gun" and ("Gun Hover: %s (%d%% HP)"):format(enemyLabel, hpPct) or ("Fighting %s (%d%% HP)"):format(enemyLabel, hpPct))
		local isHoverGun = (style == "Hover Gun") and not downed
		local isRangedNow, _, rangedMax = GameAdapter.isRangedWeapon(myChar)
		if isHoverGun and not isRangedNow and (now - lastGunEquipAt) >= 3.0 then
			local inv = LocalPlayer:FindFirstChild("Inventory")
			local pickId = (inv and (tonumber(inv:GetAttribute("dual_pistols")) or 0) > 0 and "dual_pistols")
				or (inv and (tonumber(inv:GetAttribute("glock")) or 0) > 0 and "glock")
				or nil
			if pickId then
				lastGunEquipAt = now
				regTask(task.spawn(function()
					local titan = ReplicatedStorage:FindFirstChild("Titan")
					local rem = titan and titan:FindFirstChild("Remotes")
					local useRf = rem and rem:FindFirstChild("UseItem")
					if useRf and useRf:IsA("RemoteFunction") then pcall(useRf.InvokeServer, useRf, pickId) end
				end))
			end
		end
		local unsheatheRange = isHoverGun and math.max(45, rangedMax) or 45
		if rawDist <= unsheatheRange and myChar:GetAttribute("HasWeapon") ~= true and not yieldDef then
			if (now - lastUnsheatheAt) >= 0.85 then
				lastUnsheatheAt = now
				GameAdapter.tapAction("Weapon")
			end
		end
		local engageMaxDist = isHoverGun and math.max(66, rangedMax - 4) or 26
		if rawDist > engageMaxDist then return true end
		if yieldDef then return true end
		if ParryEngine.isInCounterStance(targetModel, now) then
			Automation.status = ("Waiting out %s's counter..."):format(enemyLabel)
			return true
		end
		local defState = GameAdapter.getDefenseState()
		if not defState.ok then return true end
		if myChar:GetAttribute("HasWeapon") ~= true then
			if (now - lastUnsheatheAt) >= 0.85 then
				lastUnsheatheAt = now
				GameAdapter.tapAction("Weapon")
			end
			return true
		end
		if downed then
			if (now - lastExecuteAt) >= 0.65 and rawDist <= EXECUTE_REACH then
				lastExecuteAt = now
				GameAdapter.tapAction("Execute")
			end
			return true
		end
		if isHoverGun and isRangedNow then
			local aimPart = targetModel:FindFirstChild("UpperTorso") or targetModel:FindFirstChild("Torso") or targetHrp
			local aimPos = (aimPart and aimPart:IsA("BasePart"))
				and ((ClientCtx.GunAim and type(ClientCtx.GunAim.predictPos) == "function" and ClientCtx.GunAim.predictPos(targetModel, aimPart)) or aimPart.Position)
				or tPos
			if (now - lastGunAimAt) >= 0.066 then
				lastGunAimAt = now
				GameAdapter.fireAim(aimPos)
			end
			if (now - lastHeavyAt) >= 2.2 then
				lastHeavyAt = now
				GameAdapter.criticalAt(aimPos)
				return true
			end
			if (now - lastM1At) >= 0.24 then
				lastM1At = now
				GameAdapter.strikeAt(aimPos)
			end
			return true
		end
		local staggered = now < (ParryEngine.staggeredUntil[targetModel] or 0)
		if staggered and (now - lastHeavyAt) >= lim.heavyCooldownSec and rawDist <= 10.5 then
			lastHeavyAt = now
			GameAdapter.tapAction("Critical")
			return true
		end
		if type(S.farm.skills) == "table" and not defState.inAction and (now - lastSkillAt) >= lim.skillGapSec then
			local startIdx = ((sustainState.skillCursor or 0) % 8) + 1
			for offset = 0, 7 do
				local slotIdx = ((startIdx + offset - 1) % 8) + 1
				if S.farm.skills["Slot " .. slotIdx] == true and now >= (slotCooldownUntil[slotIdx] or 0) then
					local fired = GameAdapter.fireHotbarSlot(slotIdx, tPos)
					if fired then
						slotCooldownUntil[slotIdx] = now + 0.85
						sustainState.skillCursor = slotIdx
						lastSkillAt = now
						return true
					end
				end
			end
		end
		local clear = true
		if (staggered or not defState.feintCd) and (now - lastM1At) >= lim.attackCadenceSec and rawDist <= 11.5 and clear then
			lastM1At = now
			local lookDir = (tPos - myHrp.Position)
			lookDir = (lookDir.Magnitude > 0.05) and lookDir.Unit or myHrp.CFrame.LookVector
			GameAdapter.tapAction("M1", "Default", lookDir)
		end
		return true
	end
	local RAID_NAME_TO_ID = {
		["Disciplinary Pit (Endless)"] = "pit",
		["Cursed Warehouse"]           = "vault",
		["Ton Room"]                   = "ton",
	}
	local RAID_STREAM_ANCHORS = {
		pit   = Vector3.new(1170, 140, -646),
		ton   = Vector3.new(1170, 140, -646),
		vault = Vector3.new(-1540, 30, 660),
	}
	local function scanRaidEnemy(myChar, activeRaidId, myPos, now)
		local bounds = RaidHelper.getArenaBounds(now)
		local refCenter = (bounds and bounds.center) or myPos
		local bestModel, bestHrp, bestHp, bestMaxHp, bestScore = nil, nil, 0, 100, math.huge
		local candidates = {}
		local world = Workspace:FindFirstChild("World")
		local entities = world and world:FindFirstChild("Entities")
		if entities then
			for _, m in ipairs(entities:GetChildren()) do
				candidates[#candidates + 1] = m
			end
		end
		for _, b in ipairs(CollectionService:GetTagged("Boss")) do
			if b:IsA("Model") then
				candidates[#candidates + 1] = b
			elseif b.Parent and b.Parent:IsA("Model") then
				candidates[#candidates + 1] = b.Parent
			end
		end
		for _, m in ipairs(candidates) do
			local ok, hrp, curHp, maxHp, isBoss = isHostilePvETarget(m, myChar, false, now)
			if ok and hrp and RaidHelper.isPointInArena(hrp.Position, true, now) then
				local rf = m:GetAttribute("RaidFoe")
				local isOurRaidFoe = (rf ~= nil and (type(rf) ~= "string" or rf == activeRaidId))
				if isOurRaidFoe or rf ~= nil or (bounds and math.abs(hrp.Position.X - bounds.center.X) <= bounds.halfX and math.abs(hrp.Position.Z - bounds.center.Z) <= bounds.halfZ) then
					local dSelf = (hrp.Position - myPos).Magnitude
					local dCenter = (hrp.Position - refCenter).Magnitude
					local score = (activeRaidId == "vault") and (dSelf * 0.65 + dCenter * 0.35) or dSelf
					if isBoss then score = score * 0.72 end
					if not isOurRaidFoe then score = score + (rf ~= nil and 80 or 350) end
					if score < bestScore then
						bestScore = score
						bestModel = m
						bestHrp = hrp
						bestHp = curHp
						bestMaxHp = maxHp
					end
				end
			end
		end
		return bestModel, bestHrp, bestHp, bestMaxHp
	end
	local function stepWaveRaids(myChar, myHrp, myHum, dt, now, questRaid)
		local raidsRem = getRemote("Raids", "RemoteEvent")
		if not raidsRem then return false end
		local activeRaidId = RaidHelper.getActiveId()
		if activeRaidId ~= nil then
			if LocalPlayer:GetAttribute("RaidDown") == true then
				dismountUnderneathIfNeeded(myChar, myHrp)
				Movement.setFarmDriving(false)
				Automation.status = "Downed in raid, waiting for revive"
				return true
			end
			local rl = ReplicatedStorage:FindFirstChild("RaidLive")
			local rState = (rl and tostring(rl:GetAttribute("State") or "")) or ""
			if rState == "won" or rState == "lost" then
				dismountUnderneathIfNeeded(myChar, myHrp)
				Movement.setFarmDriving(false)
				Automation.status = ("Raid finished (%s)"):format(rState)
				return true
			end
			if myChar:GetAttribute("HasWeapon") ~= true and (now - lastUnsheatheAt) >= 0.85 then
				lastUnsheatheAt = now
				GameAdapter.tapAction("Weapon")
			end
			local enemy, eHrp, eHp, eMax = scanRaidEnemy(myChar, activeRaidId, myHrp.Position, now)
			if enemy and eHrp then
				return engageEnemy(myChar, myHrp, enemy, eHrp, eHp, eMax, dt, now)
			end
			local lPr, lPos, lName, lDist = findNearestClaimableLoot(myHrp.Position, 95)
			if lPr and lPos and RaidHelper.isPointInArena(lPos, false, now) then
				dismountUnderneathIfNeeded(myChar, myHrp)
				if lDist > 7.5 then
					Movement.setFarmDriving(true)
					local targetLootPos = RaidHelper.clampPos(lPos + Vector3.new(0, 2.5, 0), now)
					Movement.stepTowardPoint(myChar, myHrp, targetLootPos, S.move.tweenSpeed, dt, 0)
				else
					Movement.setFarmDriving(false)
					if triggerPromptSafe(lPr, now) then Automation.stats.loots = Automation.stats.loots + 1 end
				end
				Automation.status = "Collecting Raid " .. tostring(lName)
				return true
			end
			if rState == "rest" then
				RaidHelper.stepAutoSkip(now)
			end
			local bounds = RaidHelper.getArenaBounds(now)
			if bounds then
				local homePos = Vector3.new(bounds.center.X, bounds.floorY + 3.0, bounds.center.Z)
				local driftDist = (homePos - myHrp.Position).Magnitude
				if driftDist > 36 or not RaidHelper.isPointInArena(myHrp.Position, false, now) then
					dismountUnderneathIfNeeded(myChar, myHrp)
					Movement.setFarmDriving(true)
					Movement.stepTowardPoint(myChar, myHrp, homePos, S.move.tweenSpeed, dt, 0)
					Automation.status = "Returning to Raid arena center..."
					return true
				end
			end
			dismountUnderneathIfNeeded(myChar, myHrp)
			Movement.setFarmDriving(false)
			if rState == "rest" then
				Automation.status = (S.farm.raidAutoSkip == true) and "Wave cleared, skipping wait" or "Wave cleared"
			else
				Automation.status = "Waiting for next wave"
			end
			return true
		end
		if Movement.isLocalInCombat(myChar) then
			local nearFoe, fHrp, fHp, fMax = scanNearestEnemy(myChar, myHrp.Position, 55, false, now)
			if nearFoe and fHrp then
				return engageEnemy(myChar, myHrp, nearFoe, fHrp, fHp, fMax, dt, now)
			end
			Automation.status = "Waiting to leave combat before entering Raid..."
			return true
		end
		local wantId = questRaid or RAID_NAME_TO_ID[tostring(S.farm.raidArena or "")] or "pit"
		local myLv = tonumber(LocalPlayer:GetAttribute("Level")) or 1
		if wantId == "ton" and myLv < 40 then
			wantId = "pit"
		end
		local bestZonePos, bestDist = nil, math.huge
		for _, z in ipairs(CollectionService:GetTagged("RaidZone")) do
			if z:IsDescendantOf(Workspace) then
				local zId = tostring(z:GetAttribute("Raid") or z:GetAttribute("RaidId") or z.Name):lower()
				if zId:find(wantId, 1, true) then
					local p = Movement.getModelPos(z)
					if p then
						local dist = (p - myHrp.Position).Magnitude
						if dist < bestDist then
							bestDist = dist
							bestZonePos = p
						end
					end
				end
			end
		end
		if not bestZonePos then
			local streamAnchor = RAID_STREAM_ANCHORS[wantId]
			if not streamAnchor then return false end
			local streamDist = (streamAnchor - myHrp.Position).Magnitude
			if streamDist > 18.0 then
				Movement.setFarmDriving(true)
				Movement.stepTowardPoint(myChar, myHrp, streamAnchor + Vector3.new(0, 4.0, 0), S.move.tweenSpeed, dt, 26)
				Automation.status = ("Heading to Raid compound (%dm)"):format(math.floor(streamDist + 0.5))
				return true
			end
			return false
		end
		local rawDist = (bestZonePos - myHrp.Position).Magnitude
		if rawDist > 7.0 then
			Movement.setFarmDriving(true)
			Movement.stepTowardPoint(myChar, myHrp, bestZonePos + Vector3.new(0, 2.5, 0), S.move.tweenSpeed, dt, 24)
			Automation.status = ("Heading to Raid (%dm)"):format(math.floor(rawDist + 0.5))
			return true
		end
		Movement.setFarmDriving(false)
		if (now - lastRaidStartAt) >= 3.8 then
			lastRaidStartAt = now
			local pickIdx = 1
			if RaidsMod and type(RaidsMod.Power) == "function" and type(RaidsMod.Recommend) == "function" then
				local gChoice = tostring(S.farm.raidGrade or "Auto Match My Power")
				local explicitIdx = RaidsMod.Grades and table.find(RaidsMod.Grades, gChoice)
				if explicitIdx then
					pickIdx = explicitIdx
				else
					local okP, pwr = pcall(RaidsMod.Power, LocalPlayer)
					if okP and type(pwr) == "number" then
						local okR, rec = pcall(RaidsMod.Recommend, pwr)
						if okR and type(rec) == "number" then pickIdx = rec end
					end
				end
			end
			pcall(function()
				raidsRem:FireServer("Grade", pickIdx)
				task.delay(0.35, function()
					if isAliveEpoch() and isFarmRunning() and not RaidHelper.isActive() then
						pcall(function() raidsRem:FireServer("Start") end)
					end
				end)
			end)
			Automation.status = "Starting Raid..."
		end
		return true
	end
	Automation.dismountUnderneath = dismountUnderneathIfNeeded
	local function isBossTargetEnabled(nameOrKey)
		if Automation.questBoss then return tostring(nameOrKey or ""):lower():find(Automation.questBoss, 1, true) ~= nil end
		local bt = type(S.farm.bossTargets) == "table" and S.farm.bossTargets or nil
		if not bt then return true end
		local low = tostring(nameOrKey or ""):lower()
		if low == "" then return false end
		if low:find("gojo", 1, true) and (tonumber(LocalPlayer:GetAttribute("Level")) or 1) < 50 then return false end
		for label, on in pairs(bt) do
			if on == true then
				local lLow = tostring(label):lower()
				if lLow == low or lLow:find(low, 1, true) or low:find(lLow, 1, true) then
					return true
				end
				local firstWord = lLow:match("^(%S+)")
				if firstWord and #firstWord >= 3 and low:find(firstWord, 1, true) then
					return true
				end
			end
		end
		return false
	end
	local BOSS_REST_SEC = 240
	local bossState = { skipUntil = {}, restUntil = {}, restKey = nil, refused = 0, losses = {}, beaten = {}, opener = nil, last = nil, killedAt = -100, endedAt = -100, started = nil, fight = nil }
	local function bossKeyOf(m)
		return tostring(m:GetAttribute("BossId") or m:GetAttribute("ChallengeBoss") or ""):lower()
	end
	local cutscene = { short = { EndEarly = 99, Lead = 0, SoundWait = 0 }, knobs = nil, was = nil }
	local function setShortCutscenes(on)
		if on == (cutscene.was ~= nil) then return end
		if not on then
			for name, value in pairs(cutscene.was) do cutscene.knobs[name] = value end
			cutscene.was = nil
			return
		end
		if cutscene.knobs == nil then
			cutscene.knobs = false
			pcall(function()
				local knobs = require(ReplicatedStorage.Utilities.Visuals.BossCutscene).Knobs
				if type(knobs) == "table" and not table.isfrozen(knobs) and type(knobs.EndEarly) == "number" then cutscene.knobs = knobs end
			end)
		end
		if not cutscene.knobs then return end
		local room = not cutscene.listening and getRemote("BossRoom", "RemoteEvent")
		if room then
			cutscene.listening = regConn(room.OnClientEvent:Connect(function(scene)
				if type(scene) == "table" and scene.K == "Cutscene" and typeof(scene.BossSpot) == "CFrame" then
				end
			end))
		end
		cutscene.was = {}
		for name, value in pairs(cutscene.short) do cutscene.was[name], cutscene.knobs[name] = cutscene.knobs[name], value end
	end
	ClientCtx.Cleanups[#ClientCtx.Cleanups + 1] = function() setShortCutscenes(false) end
	local respawnState = { char = nil, deadAt = -100, sentAt = -100, resetAt = -100 }
	local function stepFastRespawn(now)
		local ch = LocalPlayer.Character
		if not S.farm.fastRespawn or not ch or LocalPlayer:GetAttribute("LifeMode") ~= "infinite"
			or LocalPlayer:GetAttribute("InGoodwill") == true or LocalPlayer:GetAttribute("InCrucible") == true
		then
			return false
		end
		local hum = ch:FindFirstChildOfClass("Humanoid")
		if ch:GetAttribute("Dead") == true or ch:GetAttribute("Died") or (hum and hum.Health <= 0) then
			if respawnState.char ~= ch then
				respawnState.char, respawnState.deadAt, respawnState.sentAt = ch, now, -100
				local key = bossState.last and bossKeyOf(bossState.last)
				if key then
					bossState.losses[key] = (bossState.losses[key] or 0) + 1
					if bossState.losses[key] >= 2 then
						bossState.beaten[key] = (bossState.beaten[key] or 0) + 1
						bossState.losses[key], bossState.skipUntil[key] = nil, now + (bossState.beaten[key] > 1 and 1200 or 300)
					end
				end
			end
			if now - respawnState.deadAt > 0.3 and now - respawnState.sentAt > 2 then
				respawnState.sentAt = now
				local card = getRemote("DeathCard", "RemoteEvent")
				if card then pcall(card.FireServer, card, "continue") end
			end
			return true, "Respawning..."
		end
		local giveUp = now - (sustainState.giveUpAt or -100) < 0.5
		if S.farm.autoBoss and (giveUp or ch:GetAttribute("KnockedDown") == true) and not RaidHelper.isActive() then
			if now - respawnState.resetAt > 1.5 then
				respawnState.resetAt = now
				local packet = GameAdapter.HealthPacket
				if packet and packet.ResetRequest then pcall(function() packet.ResetRequest:Fire() end) end
				if hum then
					pcall(hum.ChangeState, hum, Enum.HumanoidStateType.Dead)
					hum.Health = 0
				end
			end
			return true, giveUp and "Not winning this one, starting over..." or "Knocked down, respawning..."
		end
		return false
	end
	local function isOurBossFight(m, now)
		if bossState.fight == m.Name then return true end
		local started = bossState.started
		local ours = started and now < started.till and (started.key == bossKeyOf(m) or started.key == "megumi" and tostring(m:GetAttribute("Boss")) == "Mahoraga")
		local fight = LocalPlayer:GetAttribute("InBossFight")
		if not ours and fight ~= nil then ours = bossWord(fight) == bossWord(m:GetAttribute("Boss")) end
		if ours then bossState.fight = m.Name end
		return ours == true
	end
	local function isBossBusy(key, name, now)
		if bossWord(LocalPlayer:GetAttribute("InBossFight")) == bossWord(name) then return false end
		local world = Workspace:FindFirstChild("World")
		local ents = world and world:FindFirstChild("Entities")
		for _, m in ipairs(ents and ents:GetChildren() or {}) do
			if m:IsA("Model") and bossKeyOf(m) == key and m:GetAttribute("BossHeld") ~= true and m:GetAttribute("Slain") ~= true
				and not isOurBossFight(m, now)
			then
				return true
			end
		end
		for _, p in ipairs(Players:GetPlayers()) do
			local fight = p ~= LocalPlayer and p:GetAttribute("InBossFight")
			if fight and bossWord(fight) == bossWord(name) then return true end
		end
		return false
	end
	local function findLiveSelectedBoss(myChar, refPos, now)
		local bestModel, bestHrp, bestHp, bestMaxHp, bestDist = nil, nil, 0, 100, 2600
		local candidates = {}
		local world = Workspace:FindFirstChild("World")
		local entities = world and world:FindFirstChild("Entities")
		if entities then
			for _, m in ipairs(entities:GetChildren()) do candidates[#candidates + 1] = m end
		end
		for _, b in ipairs(CollectionService:GetTagged("Boss")) do
			local bm = b:IsA("Model") and b or (b.Parent and b.Parent:IsA("Model") and b.Parent or nil)
			if bm then candidates[#candidates + 1] = bm end
		end
		for _, m in ipairs(candidates) do
			local ok, hrp, curHp, maxHp, isBoss = isHostilePvETarget(m, myChar, true, now)
			if ok and hrp and isBoss and m:GetAttribute("BossHeld") ~= true then
				local tag = tostring(m:GetAttribute("Boss") or m:GetAttribute("BossId") or m:GetAttribute("ChallengeBoss") or m.Name)
				if (isBossTargetEnabled(tag) or tag == "Mahoraga") and isOurBossFight(m, now) then
					local d = (hrp.Position - refPos).Magnitude
					if d < bestDist then
						bestDist = d
						bestModel = m
						bestHrp = hrp
						bestHp = curHp
						bestMaxHp = maxHp
					end
				end
			end
		end
		return bestModel, bestHrp, bestHp, bestMaxHp
	end
	local function findWaitingBoss(key)
		local world = Workspace:FindFirstChild("World")
		local ents = world and world:FindFirstChild("Entities")
		for _, m in ipairs(ents and ents:GetChildren() or {}) do
			if m:IsA("Model") and m:GetAttribute("BossHeld") == true
				and tostring(m:GetAttribute("ChallengeBoss") or ""):lower() == key
			then
				local root = GameAdapter.getModelRoot(m)
				if root then return m, root end
			end
		end
	end
	local function findBossPrompt(entry, waiting, myPos)
		local pr = findFirstEnabledPrompt(waiting, nil) or findFirstEnabledPrompt(entry.gate, nil)
		if pr then return pr end
		local world, map = Workspace:FindFirstChild("World"), Workspace:FindFirstChild("Map")
		local setup = map and map:FindFirstChild("Setup")
		local grounds = setup and setup:FindFirstChild("ChallengeGrounds")
		local best, bestDist = nil, 16
		for _, root in ipairs(present(world and world:FindFirstChild("Entities"), grounds)) do
			for _, d in ipairs(root:GetDescendants()) do
				if d:IsA("ProximityPrompt") and d.Enabled and d.ActionText:lower():find("challenge", 1, true) then
					local at = Movement.getModelPos(d.Parent)
					local dist = at and (at - myPos).Magnitude or math.huge
					if dist < bestDist and os.clock() >= (promptBlacklist[d] or 0) then best, bestDist = d, dist end
				end
			end
		end
		return best
	end
	local function findRemnant(myPos, radius)
		local best, bestPrompt, bestPos, bestDist, taken = nil, nil, nil, radius, 0
		for _, m in ipairs(CollectionService:GetTagged("BossRemnant")) do
			if m:GetAttribute("Took_" .. LocalPlayer.UserId) == true then taken = taken + 1 end
			if m:GetAttribute("Took_" .. LocalPlayer.UserId) ~= true and m:GetAttribute("Breaking") ~= true and m:GetAttribute("Fading") ~= true then
				local pr = findFirstEnabledPrompt(m, nil)
				local at = pr and (Movement.getModelPos(pr.Parent) or Movement.getModelPos(m))
				local dist = at and (at - myPos).Magnitude or math.huge
				if dist < bestDist then best, bestPrompt, bestPos, bestDist = m, pr, at, dist end
			end
		end
		return best, bestPrompt, bestPos, bestDist, taken
	end
	local function paidFor(m) return LocalPlayer:GetAttribute("BossPaid_" .. bossWord(m:GetAttribute("Boss"))) end
	local function stepRemnant(myChar, myHrp, dt, now)
		local last = bossState.last
		local slain = last and last:GetAttribute("Slain") == true
			and (now - respawnState.deadAt > 15 or paidFor(last) ~= bossState.paidBefore)
		if last and (not last.Parent or slain or last:GetAttribute("Slain") == true or last:GetAttribute("Dead") == true) then
			bossState.last, bossState.killedAt, bossState.fight = nil, slain and now or bossState.killedAt, nil
			bossState.endedAt = now
			if bossState.restKey then bossState.restUntil[bossState.restKey], bossState.restKey = now + BOSS_REST_SEC, nil end
			if slain then
				bossState.losses[bossKeyOf(last)] = nil
				bossState.wonAt, bossState.stalled = now, nil
			end
			local body = slain and GameAdapter.getModelRoot(last)
			bossState.lootPos = body and body.Position or nil
			if not bossState.started or bossState.started.key ~= "megumi" then bossState.started = nil end
		end
		local remnant, prompt, at, dist, taken = findRemnant(myHrp.Position, 160)
		if taken > 0 then bossState.killedAt, bossState.lootPos = -100, nil end
		if taken > (bossState.taken or 0) then
			bossState.wonAt, bossState.stalled = now, nil
			if bossState.refusedKey then bossState.losses[bossState.refusedKey], bossState.beaten[bossState.refusedKey] = nil, nil end
		end
		bossState.taken = taken
		if remnant and bossState.remnant ~= remnant then bossState.remnant, bossState.remnantAt = remnant, now end
		if remnant and now - bossState.remnantAt < 10 then
			Automation.activeTask = "Boss Farm"
			dismountUnderneathIfNeeded(myChar, myHrp)
			if dist > 7 then
				Movement.setFarmDriving(true)
				Movement.stepTowardPoint(myChar, myHrp, at + Vector3.new(0, 1.5, 3), S.move.tweenSpeed, dt, 0, at)
			else
				Movement.setFarmDriving(false)
				triggerPromptSafe(prompt, now)
			end
			Automation.status = "Opening the boss remnant..."
			return true
		end
		if bossState.lootPos and ((bossState.lootPos - myHrp.Position).Magnitude <= 60 or now - bossState.endedAt > 40) then
			bossState.lootPos = nil
		elseif bossState.lootPos and respawnState.deadAt > bossState.endedAt - 3 then
			Automation.activeTask = "Boss Farm"
			bossState.killedAt = now
			Movement.setFarmDriving(true)
			Movement.stepTowardPoint(myChar, myHrp, bossState.lootPos + Vector3.new(0, 3, 0), S.move.tweenSpeed, dt, 0)
			Automation.status = "Going back for the boss remnant..."
			return true
		end
		if now - bossState.killedAt < 5 then
			Automation.activeTask = "Boss Farm"
			Movement.setFarmDriving(false)
			Automation.status = "Waiting for the boss remnant..."
			return true
		end
		return false
	end
	function bossState.soonest(now)
		local soonest, name = math.huge, nil
		for _, b in ipairs(Movement.getBossStatuses(false)) do
			local wait = math.max(b.waitSec, (bossState.restUntil[b.key] or 0) - now)
			if wait > 0 and (isBossTargetEnabled(b.name) or isBossTargetEnabled(b.key)) and wait < soonest then
				soonest, name = wait, b.name
			end
		end
		return soonest, name
	end
	function bossState.waitSafely(myChar, myHrp, dt, now)
		local zone = GameAdapter.SafeZone
		if not (zone and type(zone.At) == "function") or Movement.isLocalInCombat(myChar) or now < (bossState.noSafeTill or 0) then return false end
		local soonest, name = bossState.soonest(now)
		local back = name and ("%s is back in %ds"):format(name, math.ceil(soonest)) or "every boss is taken"
		if zone.At(myHrp.Position) then
			bossState.safeSince = nil
			Movement.setFarmDriving(false)
			Automation.status = "Waiting in a safe place, " .. back
			return true
		end
		if soonest < 20 then return false end
		bossState.safeSince = bossState.safeSince or now
		if now - bossState.safeSince > 40 then
			bossState.safeSince, bossState.noSafeTill = nil, now + 300
			return false
		end
		local best, bestDist = nil, math.huge
		local places = ReplicatedStorage.Titan:FindFirstChild("NegativityState")
		for _, place in ipairs(places and places:GetChildren() or {}) do
			local at = place:GetAttribute("Kind") == "safe" and place:GetAttribute("Site") == "overworld" and place:GetAttribute("Anchor")
			if typeof(at) == "Vector3" and (at - myHrp.Position).Magnitude < bestDist then best, bestDist = at, (at - myHrp.Position).Magnitude end
		end
		if not best then return false end
		Movement.setFarmDriving(true)
		Movement.stepTowardPoint(myChar, myHrp, best + Vector3.new(0, 4, 0), S.move.tweenSpeed, dt, 26)
		Automation.status = "Going to a safe place, " .. back
		return true
	end
	function bossState.keepClear(myChar, myHrp, dt, now)
		if Movement.isLocalInCombat(myChar) then
			bossState.clearAt = bossState.clearAt or myHrp.Position + Vector3.new(0, 150, 0)
			bossState.clearTill = now + 12
		end
		if not bossState.clearAt then return false end
		if now > bossState.clearTill then
			bossState.clearAt = nil
			return false
		end
		Movement.setFarmDriving(true)
		Movement.stepTowardPoint(myChar, myHrp, bossState.clearAt, S.move.tweenSpeed, dt, 0)
		return true
	end
	local gojoAsk = { busy = false, nextAt = 0, misses = 0, seenAt = -100 }
	local function askGojo(now)
		local remote = getRemote("StoryAct", "RemoteFunction")
		if gojoAsk.busy or now < gojoAsk.nextAt or not remote then return end
		gojoAsk.busy = true
		regTask(task.spawn(function()
			local ok, reply = pcall(remote.InvokeServer, remote, "talk", "gojo")
			local extra = ok and type(reply) == "table" and type(reply.extra) == "table" and reply.extra or {}
			local offered = false
			for _, node in pairs(type(extra.nodes) == "table" and extra.nodes or {}) do
				if type(node) == "table" and node.Then == "task:duel" then offered = true end
			end
			if offered then
				task.wait(1)
				if isAliveEpoch() and S.farm.autoBoss then
					pcall(remote.InvokeServer, remote, "task", "gojo|duel")
					local at = os.clock()
					bossState.opener = { key = "gojo", name = "Satoru Gojo", at = at, slow = true }
					bossState.started, bossState.fight = { key = "gojo", till = at + 60 }, nil
				end
			end
			gojoAsk.misses = gojoAsk.misses + 1
			gojoAsk.nextAt = os.clock() + (offered and 12 or 3)
			gojoAsk.busy = false
		end))
	end
	local function stepStallGuard(now, on)
		if not on or RaidHelper.isActive() then
			bossState.wonAt = nil
			return nil
		end
		bossState.wonAt = bossState.wonAt or now
		if now - bossState.wonAt < 150 or bossState.remnantAt and now - bossState.remnantAt < 10 then return nil end
		if LocalPlayer:GetAttribute("InBossFight") ~= nil then
			if now - bossState.wonAt > 240 then sustainState.giveUpAt = now end
			return nil
		end
		if not bossState.stalled then
			bossState.stalled = true
			bossState.opener, bossState.last, bossState.started, bossState.swing, bossState.lootPos = nil, nil, nil, nil, nil
			table.clear(targetBlacklist)
			GameAdapter.unstick()
			if S.farm.bossHop and ClientCtx.Diag then ClientCtx.Diag.log("stall", { status = tostring(Automation.status) }, true) end
		end
		if S.farm.bossHop then return Guards.versionHop(S.farm.bossHopVersion) end
		bossState.wonAt, bossState.stalled = now, nil
		return nil
	end
	local function stepBossFarm(myChar, myHrp, dt, now)
		local liveBoss, bHrp, bHp, bMax = findLiveSelectedBoss(myChar, myHrp.Position, now)
		if liveBoss and bHrp then
			Automation.activeTask = "Boss Farm"
			bossState.refused = 0
			if bossState.last ~= liveBoss then bossState.paidBefore = paidFor(liveBoss) end
			bossState.last, bossState.opener = liveBoss, nil
			gojoAsk.misses = 0
			return engageEnemy(myChar, myHrp, liveBoss, bHrp, bHp, bMax, dt, now)
		end
		if stepRemnant(myChar, myHrp, dt, now) then return true end
		local pressed = bossState.opener
		if pressed and (LocalPlayer:GetAttribute("BossHold") == true and now - pressed.at < 40
			and bossWord(LocalPlayer:GetAttribute("InBossFight")) == bossWord(pressed.name)
			or pressed.slow and now - pressed.at < 15)
		then
			Automation.status = "Starting the fight with " .. pressed.name .. "..."
			Automation.activeTask = "Boss Farm"
			Movement.setFarmDriving(false)
			return true
		end
		if S.farm.bossHop and not Guards.oldServersGone and not Automation.questBoss and S.farm.bossHopVersion > 0 and game.PlaceVersion > S.farm.bossHopVersion then
			local hopping = Guards.versionHop(S.farm.bossHopVersion)
			if not hopping:find("^No ") then
				Automation.activeTask = "Boss Farm"
				if not bossState.keepClear(myChar, myHrp, dt, now) then Movement.setFarmDriving(false) end
				Automation.status = hopping
				return true
			end
		end
		local bosses = Movement.getBossStatuses(false)
		local skipRewardCd = S.farm.bossSkipRewardCd == true and not Automation.questBoss
		local bestEntry, bestDist = nil, math.huge
		local anySelected = false
		local inCombat = Movement.isLocalInCombat(myChar)
		for _, b in ipairs(bosses) do
			if isBossTargetEnabled(b.name) or isBossTargetEnabled(b.key) then
				anySelected = true
				local rewardOk = (not skipRewardCd) or b.fullReward
				if b.isUp and rewardOk and typeof(b.pos) == "Vector3" and b.pos.Magnitude >= 25 and now >= math.max(bossState.skipUntil[b.key] or 0, bossState.restUntil[b.key] or 0)
					and not isBossBusy(b.key, b.name, now)
				then
					local d = (b.pos - myHrp.Position).Magnitude
					if b.key == "gojo" and inCombat then d = d + 1e6 end
					if d < bestDist then
						bestDist = d
						bestEntry = b
					end
				end
			end
		end
		if not bestEntry then
			return false, anySelected and "Bosses busy or on cooldown" or "No bosses selected", anySelected
		end
		bossState.emptySince = nil
		if bossState.refusedKey ~= bestEntry.key then bossState.refusedKey, bossState.refused = bestEntry.key, 0 end
		Automation.activeTask = "Boss Farm"
		if bestEntry.key ~= "gojo" or not inCombat then
			bossState.calmSince = nil
		else
			bossState.calmSince = bossState.calmSince or now
			if now - bossState.calmSince < 30 then
				Movement.setFarmDriving(false)
				Automation.status = "Waiting to be out of combat for Gojo..."
				return true
			end
		end
		local waiting, wRoot = findWaitingBoss(bestEntry.key)
		local goal = wRoot and frontOf(wRoot, 3.2) or bestEntry.pos + Vector3.new(0, 3.0, 0)
		if wRoot then bestDist = (goal - myHrp.Position).Magnitude end
		if bestDist > (wRoot and 2.5 or 9.5) then
			sustainState.bossArrivedAt = nil
			dismountUnderneathIfNeeded(myChar, myHrp)
			Movement.setFarmDriving(true)
			Movement.stepTowardPoint(myChar, myHrp, goal, S.move.tweenSpeed, dt, (wRoot and bestDist < 38) and 0 or 26, wRoot and wRoot.Position or nil)
			Automation.status = ("Heading to %s (%dm)"):format(bestEntry.name, math.floor(bestDist + 0.5))
			return true
		end
		dismountUnderneathIfNeeded(myChar, myHrp)
		Movement.setFarmDriving(wRoot ~= nil)
		if wRoot then Movement.stepTowardPoint(myChar, myHrp, goal, S.move.tweenSpeed, dt, 0, wRoot.Position) end
		local sheathed = not Assist.handsReady(myChar)
		bossState.sheathedAt = sheathed and (bossState.sheathedAt or now) or nil
		if sheathed and now - bossState.sheathedAt < 8 then
			if now - lastUnsheatheAt >= 1.4 then
				lastUnsheatheAt = now
				if now - bossState.sheathedAt > 3 then GameAdapter.unstick() end
				GameAdapter.tapAction("Weapon")
			end
			Automation.status = "Getting ready for " .. bestEntry.name .. "..."
			return true
		end
		local opener = bossState.opener
		local accepted = bossWord(LocalPlayer:GetAttribute("InBossFight")) == bossWord(bestEntry.name)
		if opener and opener.key == bestEntry.key and now < opener.at + ((accepted or opener.slow) and 15 or math.max(1, 0.6 + ClientCtx.getPingMs() / 1000)) then
			Automation.status = "Starting the fight with " .. bestEntry.name .. "..."
			return true
		end
		local stillOn = not accepted and (LocalPlayer:GetAttribute("InBossFight") ~= nil or LocalPlayer:GetAttribute("CombatTheme") == "ThemeBoss")
		bossState.stillOnAt = stillOn and (bossState.stillOnAt or now) or nil
		if stillOn and now - bossState.stillOnAt < 12 then
			bossState.swing = nil
			Automation.status = "Waiting for the last fight to end..."
			return true
		end
		if bestEntry.key == "gojo" and gojoAsk.misses < 3 then
			if now - gojoAsk.seenAt > 2 then gojoAsk.nextAt = math.max(gojoAsk.nextAt, now + 0.6) end
			gojoAsk.seenAt = now
			askGojo(now)
			Automation.status = "Asking Gojo for a fight..."
			return true
		end
		local pr = findBossPrompt(bestEntry, waiting, myHrp.Position)
		local myHum = myChar:FindFirstChildOfClass("Humanoid")
		local hurt = pr and not accepted and myHum and myHum.Health < myHum.MaxHealth * 0.5
		bossState.hurtAt = hurt and (bossState.hurtAt or now) or nil
		if hurt and now - bossState.hurtAt < 30 then
			bossState.swing = nil
			Automation.status = "Healing up for " .. bestEntry.name .. "..."
			return true
		end
		if pr then
			promptAttempts[pr] = nil
			if triggerPromptSafe(pr, now) then
				bossState.swing, bossState.settleKey = nil, nil
				bossState.restKey = wRoot and bestEntry.key or nil
				bossState.refused = bossState.refused + 1
				if bossState.refused > 4 then
					bossState.refused, bossState.restKey, bossState.skipUntil[bestEntry.key] = 0, nil, now + 20
					GameAdapter.unstick()
					return true
				end
				bossState.opener = { key = bestEntry.key, name = bestEntry.name, at = now }
				bossState.started, bossState.fight = { key = bestEntry.key, till = now + 40 }, nil
			end
			Automation.status = "Challenging " .. bestEntry.name .. "..."
			return true
		end
		sustainState.bossArrivedAt = sustainState.bossArrivedAt or now
		if now - sustainState.bossArrivedAt < 6 then
			Automation.status = "Waiting for " .. bestEntry.name
			return true
		end
		bossState.skipUntil[bestEntry.key] = now + 60
		sustainState.bossArrivedAt = nil
		gojoAsk.misses = 0
		return false, bestEntry.name .. " can't be started now"
	end
	local MISSION_KIND_PRIORITY = {
		help     = 1,
		exit     = 2,
		presence = 3,
		body     = 4,
		item     = 4,
		ally     = 4,
		clue     = 5,
		search   = 5,
		talk     = 6,
		onward   = 7,
		boss     = 8,
		seen     = 8,
		vengeful = 9,
		curse    = 9,
	}
	local function getActivePickupCar()
		if MissionPickupMod and type(MissionPickupMod._cars) == "table" then
			for _, car in pairs(MissionPickupMod._cars) do
				if type(car) == "table" and car.mine == true and not car.leaving and not car.gone then
					return car
				end
			end
		end
		if missionState.pickupCar and not missionState.pickupCar.leaving and not missionState.pickupCar.gone then
			return missionState.pickupCar
		end
		return nil
	end
	local function reconcileMissionTransitState(now)
		local coverOn = (LocalPlayer:GetAttribute("MissionCover") == true)
		local hasRun = (LocalPlayer:GetAttribute("MissionWith") ~= nil)
		local mmOn, mmHasOwn = false, false
		if MissionMarkers and type(MissionMarkers.State) == "function" then
			local ok, st = pcall(MissionMarkers.State)
			if ok and type(st) == "table" and st.on == true and not st.quiet then
				mmOn = true
				if type(st.targets) == "table" then
					for _, t in ipairs(st.targets) do
						if type(t) == "table" and t.own == true then
							mmHasOwn = true
							break
						end
					end
				end
			end
		end
		if missionState.traveling and not coverOn then
			local elapsed = now - (missionState.travelingSince or 0)
			if mmHasOwn or (not missionState.returning and mmOn and elapsed >= 1.2) or elapsed >= 2.2 then
				missionState.traveling = false
				missionState.travelingSince = 0
				if missionState.returning and not mmOn and not hasRun then
					missionState.returning = false
					missionState.active = false
					missionState.completePending = false
					missionState.completeSince = 0
					missionState.rawPins = {}
				end
			end
		end
		if missionState.completePending and not coverOn then
			local cElapsed = now - (missionState.completeSince or 0)
			if (not mmOn and not hasRun and cElapsed >= 2.5) or cElapsed >= 18.0 then
				missionState.completePending = false
				missionState.completeSince = 0
				missionState.traveling = false
				missionState.returning = false
				if not mmOn and not hasRun then
					missionState.active = false
					missionState.rawPins = {}
				end
			end
		end
		if missionState.active and not coverOn and not mmOn and not hasRun and getActivePickupCar() == nil then
			if (now - (missionState.arriveAt or 0)) >= 4.0 then
				missionState.active = false
				missionState.rawPins = {}
				missionState.route = nil
				table.clear(missionState.friendlyModels)
			end
		end
	end
	local function isInActiveMission()
		reconcileMissionTransitState(os.clock())
		if LocalPlayer:GetAttribute("MissionCover") == true or missionState.traveling or missionState.completePending then
			return true
		end
		if MissionMarkers and type(MissionMarkers.State) == "function" then
			local ok, st = pcall(MissionMarkers.State)
			if ok and type(st) == "table" and st.on == true and not st.quiet then
				return true
			end
		end
		if missionState.active and LocalPlayer:GetAttribute("MissionWith") ~= nil then
			return true
		end
		return false
	end
	local function resolveActiveMissionKit()
		local job = nil
		if MissionsMod then
			local jId = missionState.jobId
			if (type(jId) ~= "string" or jId == "") and MissionMarkers and type(MissionMarkers.State) == "function" then
				local okS, st = pcall(MissionMarkers.State)
				if okS and type(st) == "table" and type(st.job) == "string" then
					jId = st.job
				end
			end
			if type(jId) == "string" and jId ~= "" and type(MissionsMod.Find) == "function" then
				local okF, found = pcall(MissionsMod.Find, jId)
				if okF and type(found) == "table" then job = found end
			end
			if not job then
				local world = Workspace:FindFirstChild("World")
				local missions = world and world:FindFirstChild("Missions")
				local suffix = "_" .. tostring(myMissionRunId())
				if missions and type(MissionsMod.Find) == "function" then
					for _, ch in ipairs(missions:GetChildren()) do
						if ch.Name:sub(-#suffix) == suffix then
							local okF, found = pcall(MissionsMod.Find, ch.Name:sub(1, #ch.Name - #suffix))
							if okF and type(found) == "table" then
								job = found
								break
							end
						end
					end
				end
			end
			if job and type(MissionsMod.PlaceOf) == "function" then
				local okP, place = pcall(MissionsMod.PlaceOf, job)
				if okP and type(place) == "table" and type(place.Path) == "table" then
					local cur = Workspace
					for _, seg in ipairs(place.Path) do
						cur = cur and cur:FindFirstChild(seg)
					end
					if cur then
						return cur:FindFirstChild(place.Kit or "MissionKit"), cur, job
					end
				end
			end
		end
		return nil, nil, job
	end
	local function findMissionBossRoomPos(kit)
		if not kit then return nil end
		local bossSpots = kit:FindFirstChild("BossSpots")
		if bossSpots then
			for _, d in ipairs(bossSpots:GetDescendants()) do
				if d:IsA("BasePart") then
					return d.Position
				end
			end
		end
		local areas = kit:FindFirstChild("Areas")
		if areas then
			local bestZone, bestPos = -1, nil
			for _, d in ipairs(areas:GetDescendants()) do
				if d:IsA("BasePart") then
					local z = tonumber(d:GetAttribute("Zone")) or 0
					if z > bestZone then
						bestZone = z
						bestPos = d.Position
					end
				end
			end
			if bestPos then return bestPos end
		end
		return nil
	end
	local function findMissionPromptNear(targetModel, targetPos, maxRadius)
		local runId = myMissionRunId()
		local contractRun = LocalPlayer:GetAttribute("ContractRun")
		local now = os.clock()
		local bestPrompt, bestDist = nil, maxRadius or 18
		local function considerPrompt(pr)
			if not pr or not pr:IsA("ProximityPrompt") or not pr.Enabled then return end
			if pr:GetAttribute("ShopPrompt") or pr:GetAttribute("ShrinePrompt") or pr:GetAttribute("BountyPrompt") then return end
			local exp = promptBlacklist[pr]
			if exp and now < exp then return end
			local doorExp = missionState.doorUseCooldown[pr]
			if doorExp and now < doorExp then return end
			local forAttr = pr:GetAttribute("For")
			if forAttr ~= nil and forAttr ~= runId and not (pr.Name == "Door" and contractRun == forAttr) then
				return
			end
			local p = Movement.getModelPos(pr.Parent)
			if not p then return end
			local d = (p - targetPos).Magnitude
			local isMissionTagged = (pr:GetAttribute("MissionPrompt") == true) or (pr.Name == "Door")
			local effD = isMissionTagged and (d * 0.45) or d
			if d <= (maxRadius or 18) and effD < bestDist then
				bestDist = effD
				bestPrompt = pr
			end
		end
		if targetModel and targetModel.Parent then
			for _, d in ipairs(targetModel:GetDescendants()) do considerPrompt(d) end
			if bestPrompt then return bestPrompt end
		end
		local kit, placeFolder = resolveActiveMissionKit()
		local world = Workspace:FindFirstChild("World")
		for _, folder in ipairs(present(
			world and world:FindFirstChild("Missions"),
			kit and kit:FindFirstChild("Doors"),
			kit,
			placeFolder,
			world and world:FindFirstChild("Entities"),
			world and world:FindFirstChild("Interactables"),
			Workspace:FindFirstChild("Locations"),
			Workspace:FindFirstChild("Map")
		)) do
			do
				for _, d in ipairs(folder:GetDescendants()) do
					if d:IsA("ProximityPrompt") then
						considerPrompt(d)
					end
				end
				if bestPrompt then return bestPrompt end
			end
		end
		return bestPrompt
	end
	local function findForwardMissionDoor(kit, placeFolder, myPos, preferNearPos)
		local runId = myMissionRunId()
		local contractRun = LocalPlayer:GetAttribute("ContractRun")
		local now = os.clock()
		local bestPr, bestPos, bestScore = nil, nil, math.huge
		local function scanContainer(container)
			if not container then return end
			for _, d in ipairs(container:GetDescendants()) do
				if d:IsA("ProximityPrompt") and d.Enabled then
					local isDoor = (d.Name == "Door")
						or (d:GetAttribute("MissionPrompt") == true and (
							tostring(d.ActionText or ""):lower():find("enter", 1, true)
							or tostring(d.ActionText or ""):lower():find("open", 1, true)
							or tostring(d.ActionText or ""):lower():find("ride", 1, true)
							or tostring(d.ActionText or ""):lower():find("lift", 1, true)
							or tostring(d.ActionText or ""):lower():find("elevator", 1, true)
							or tostring(d.ObjectText or ""):lower():find("door", 1, true)
							or tostring(d.ObjectText or ""):lower():find("elevator", 1, true)
							or tostring(d.ObjectText or ""):lower():find("lift", 1, true)
						))
					if isDoor then
						local parentPart = d.Parent
						local isBack = (parentPart and (parentPart:GetAttribute("Back") == true or parentPart:GetAttribute("OneWay") == true))
							or (d:GetAttribute("Back") == true) or (d:GetAttribute("OneWay") == true)
						local exp = promptBlacklist[d]
						local doorExp = missionState.doorUseCooldown[d]
						local forAttr = d:GetAttribute("For")
						local forOk = (forAttr == nil or forAttr == runId or (d.Name == "Door" and contractRun == forAttr))
						if not isBack and forOk and (not exp or now >= exp) and (not doorExp or now >= doorExp) then
							local p = Movement.getModelPos(parentPart)
							if p then
								local ref = preferNearPos or myPos
								local score = (p - ref).Magnitude
								if score < bestScore then
									bestScore = score
									bestPr = d
									bestPos = p
								end
							end
						end
					end
				end
			end
		end
		scanContainer(kit and kit:FindFirstChild("Doors"))
		if not bestPr then scanContainer(placeFolder) end
		if not bestPr then
			local world = Workspace:FindFirstChild("World")
			scanContainer(world and world:FindFirstChild("Missions"))
		end
		return bestPr, bestPos
	end
	local MISSION_CFG = {
		DOOR_COOLDOWN_SEC   = 18.0,
		ROUTE_MAX_AGE_SEC   = 18.0,
		FLOOR_DY_MAX        = 22.0,
		CARRY_SAFE_LIFT     = 24.0,
		CARRY_LIFT_MIN_DIST = 36.0,
		STUCK_STAGE1_SEC    = 5.5,
		STUCK_STAGE2_SEC    = 10.5,
		PROGRESS_DIST_DELTA = 2.5,
	}
	local MissionNav = {}
	function MissionNav.resetFsm(stateName, now)
		local f = missionState.fsm
		f.state = stateName or "IDLE"
		f.objKind = nil
		f.objKey = nil
		f.since = now or os.clock()
		f.lastProgress = f.since
		f.bestDist = math.huge
		f.stuckStage = 0
	end
	function MissionNav.trackFsm(stateName, objKind, objKey, dist, now)
		local f = missionState.fsm
		local keyChanged = (f.state ~= stateName) or (f.objKind ~= objKind) or (f.objKey ~= objKey)
		if keyChanged then
			f.state = stateName
			f.objKind = objKind
			f.objKey = objKey
			f.since = now
			f.lastProgress = now
			f.bestDist = dist or math.huge
			f.stuckStage = 0
			return 0
		end
		if dist and dist + MISSION_CFG.PROGRESS_DIST_DELTA < (f.bestDist or math.huge) then
			f.bestDist = dist
			f.lastProgress = now
			f.stuckStage = 0
			return 0
		end
		local stalled = now - (f.lastProgress or now)
		if stalled >= MISSION_CFG.STUCK_STAGE2_SEC then
			f.stuckStage = 2
		elseif stalled >= MISSION_CFG.STUCK_STAGE1_SEC then
			f.stuckStage = 1
		end
		return f.stuckStage
	end
	function MissionNav.travelTo(myChar, myHrp, destPos, dt, opts)
		dismountUnderneathIfNeeded(myChar, myHrp)
		Movement.setFarmDriving(true)
		local spd = (opts and opts.speed) or S.move.tweenSpeed
		local lift = (opts and opts.lift) or 0
		local yOff = (opts and opts.yOffset) or 2.0
		Movement.stepTowardPoint(myChar, myHrp, destPos + Vector3.new(0, yOff, 0), spd, dt, lift, nil, opts and opts.walk)
	end
	function MissionNav.stopAndLand(myChar, myHrp, softLand)
		dismountUnderneathIfNeeded(myChar, myHrp)
		Movement.setFarmDriving(false)
		if softLand then
			Movement.armSoftLanding(0.5)
		end
	end
	function MissionNav.activateDoor(myChar, myHrp, doorPr, doorPos, dt, now, statusPrefix, speedOverride)
		if not doorPr or not doorPos then return false end
		local dDoor = (doorPos - myHrp.Position).Magnitude
		if dDoor > 6.0 then
			MissionNav.travelTo(myChar, myHrp, doorPos, dt, {
				speed = speedOverride or S.move.tweenSpeed,
				walk = speedOverride ~= nil,
				lift = 0,
				yOffset = 2.0,
			})
			Automation.status = ("%s (%dm)"):format(statusPrefix or "Heading to lift / door", math.floor(dDoor + 0.5))
			Automation.jobSummary = ("Job: Taking door/lift (%dm)"):format(math.floor(dDoor + 0.5))
			return true
		end
		MissionNav.stopAndLand(myChar, myHrp, false)
		if triggerPromptSafe(doorPr, now) then
			missionState.doorUseCooldown[doorPr] = now + MISSION_CFG.DOOR_COOLDOWN_SEC
			missionState.route = nil
		end
		Automation.status = "Using lift / door to enter next room..."
		Automation.jobSummary = "Job: Riding lift / entering room..."
		return true
	end
	local INVASION_RANGE = 1500
	function MissionNav.findInvasionBossPin()
		local _, root = GameAdapter.getLocalCharacter()
		if not MissionMarkers or type(MissionMarkers.Extra) ~= "table" then return nil, nil end
		for kEx, vEx in pairs(MissionMarkers.Extra) do
			if kEx ~= "story_quest" and type(vEx) == "table"
				and (kEx == "invasion" or vEx.kind == "boss")
				and typeof(vEx.anchor) == "Vector3" and vEx.anchor.Magnitude >= 25
				and root and (vEx.anchor - root.Position).Magnitude <= INVASION_RANGE
			then
				return vEx.anchor, tostring(vEx.name or "Mission Boss")
			end
		end
		return nil, nil
	end
	local SWEEP_STAY_SEC = 1.4
	local function sweepMissionSpots(myChar, myHrp, dt, now)
		local kit, _, job = resolveActiveMissionKit()
		if not kit then return false end
		local stage = job and type(job.Stages) == "table" and job.Stages[missionState.stage]
		local zones = stage and type(stage.Zones) == "table" and stage.Zones or nil
		local sweep = missionState.sweep
		local key = tostring(missionState.jobId) .. ":" .. tostring(missionState.stage)
		if not sweep or sweep.key ~= key then
			sweep = { key = key, visited = {}, at = nil }
			missionState.sweep = sweep
		end
		local best, bestScore, total = nil, math.huge, 0
		for _, folderName in ipairs({ "Spots", "BossSpots" }) do
			local folder = kit:FindFirstChild(folderName)
			for _, part in ipairs(folder and folder:GetDescendants() or {}) do
				if part:IsA("BasePart") and (not zones or table.find(zones, part:GetAttribute("Zone"))) then
					total = total + 1
					if not sweep.visited[part] then
						local score = (part.Position - myHrp.Position).Magnitude + (folderName == "BossSpots" and 1e5 or 0)
						if part == sweep.spot then score = -1 end
						if score < bestScore then best, bestScore = part, score end
					end
				end
			end
		end
		if total == 0 then return false end
		if not best then
			table.clear(sweep.visited)
			return true
		end
		if sweep.spot ~= best then sweep.spot, sweep.at = best, nil end
		local dist = (best.Position - myHrp.Position).Magnitude
		if dist > 8 then
			MissionNav.travelTo(myChar, myHrp, best.Position, dt, { lift = 0, yOffset = 2.5 })
		else
			MissionNav.stopAndLand(myChar, myHrp, true)
			sweep.at = sweep.at or now
			if (now - lastSenseAt) >= 3.0 then
				lastSenseAt = now
				GameAdapter.tapAction("CursedSense")
			end
			if now - sweep.at >= SWEEP_STAY_SEC then sweep.visited[best] = true end
		end
		Automation.activeTask = "Phone Jobs"
		Automation.status = "Searching hiding spots"
		Automation.jobSummary = "Job: Searching " .. tostring(stage and stage.Name or "the area")
		return true
	end
	local function stepMissionRouteDoor(myChar, myHrp, dt, now)
		if S.move.travelMode == "Teleport" then return false end
		local floorFoe, floorHrp = scanNearestEnemy(myChar, myHrp.Position, 180, false, now)
		if floorFoe and floorHrp and math.abs(floorHrp.Position.Y - myHrp.Position.Y) <= MISSION_CFG.FLOOR_DY_MAX then
			return false
		end
		local route = missionState.route
		local viaFromMarkers = false
		if (not route or not route.ok or not route.via or (now - (route.at or 0)) > MISSION_CFG.ROUTE_MAX_AGE_SEC)
			and MissionMarkers and type(MissionMarkers.State) == "function"
		then
			local okS, st = pcall(MissionMarkers.State)
			if okS and type(st) == "table" and type(st.route) == "table" and st.route.ok and st.route.via then
				route = { ok = true, via = st.route.via, points = nil, at = now }
				viaFromMarkers = true
			end
		end
		if not route or not route.ok or not route.via then return false end
		if not viaFromMarkers and (now - (route.at or 0)) > MISSION_CFG.ROUTE_MAX_AGE_SEC then return false end
		local doorPos = nil
		if typeof(route.via) == "Vector3" then
			doorPos = route.via
		else
			local kit, placeFolder = resolveActiveMissionKit()
			local doors = kit and kit:FindFirstChild("Doors")
			if doors and type(route.via) == "string" then
				local namedDoor = doors:FindFirstChild(route.via)
				if namedDoor then
					doorPos = Movement.getModelPos(namedDoor)
				end
			end
			if not doorPos and type(route.points) == "table" and #route.points > 0 then
				local lastPt = route.points[#route.points]
				if typeof(lastPt) == "Vector3" then
					doorPos = lastPt
				end
			end
			if not doorPos then
				local _, fwdPos = findForwardMissionDoor(kit, placeFolder, myHrp.Position, nil)
				doorPos = fwdPos
			end
		end
		if not doorPos then return false end
		local dist = (doorPos - myHrp.Position).Magnitude
		if dist > 6.0 then
			MissionNav.travelTo(myChar, myHrp, doorPos, dt, { lift = 0, yOffset = 2.0 })
			Automation.status = ("Heading to lift / door (%dm)"):format(math.floor(dist + 0.5))
			Automation.jobSummary = ("Job: Taking door/lift (%dm)"):format(math.floor(dist + 0.5))
			return true
		end
		local pr = findMissionPromptNear(nil, doorPos, 20)
		if not pr then
			local kit, placeFolder = resolveActiveMissionKit()
			pr = findForwardMissionDoor(kit, placeFolder, myHrp.Position, doorPos)
		end
		if pr then
			return MissionNav.activateDoor(myChar, myHrp, pr, doorPos, dt, now, "Heading to lift / door")
		end
		return false
	end
	local function collectMissionTargets(myPos)
		local merged = {}
		local function addEntry(kind, name, sub, pos, model, sense, tracked, own)
			if typeof(pos) ~= "Vector3" then return end
			for _, ex in ipairs(merged) do
				if ex.kind == kind and (ex.pos - pos).Magnitude < 4.5 then
					if model and not ex.model then ex.model = model end
					if sense then ex.sense = true end
					if tracked then ex.tracked = true end
					return
				end
			end
			merged[#merged + 1] = {
				kind    = kind,
				name    = tostring(name or kind),
				sub     = tostring(sub or ""),
				pos     = pos,
				model   = model,
				sense   = (sense == true),
				tracked = (tracked == true),
				own     = (own ~= false),
				dist    = (pos - myPos).Magnitude,
			}
		end
		local okSrv, srvNow = pcall(Workspace.GetServerTimeNow, Workspace)
		if not okSrv then srvNow = os.time() end
		for _, pin in ipairs(missionState.rawPins or {}) do
			if type(pin) == "table" and type(pin.Kind) == "string" then
				local expired = (type(pin.Since) == "number" and type(pin.For) == "number" and (srvNow - pin.Since) > pin.For)
				if not expired then
					local mdl = (typeof(pin.Model) == "Instance" and pin.Model.Parent and pin.Model:IsA("Model")) and pin.Model or nil
					local pPos = (mdl and Movement.getModelPos(mdl)) or (typeof(pin.At) == "Vector3" and pin.At) or nil
					addEntry(pin.Kind, pin.Name, pin.Sub, pPos, mdl, pin.Sense == true, false, true)
				end
			end
		end
		if MissionMarkers and type(MissionMarkers.State) == "function" then
			local okSt, st = pcall(MissionMarkers.State)
			if okSt and type(st) == "table" and st.on == true and type(st.targets) == "table" then
				missionState.active = true
				missionState.phase = tostring(st.phase or missionState.phase)
				missionState.stage = tonumber(st.stage) or missionState.stage
				for _, t in ipairs(st.targets) do
					if type(t) == "table" and t.own == true and typeof(t.at) == "Vector3" then
						addEntry(tostring(t.kind or "onward"), t.name, t.sub, t.at, nil, false, t.tracked == true, true)
					end
				end
			end
		end
		local world = Workspace:FindFirstChild("World")
		local ents = world and world:FindFirstChild("Entities")
		if ents and missionState.active then
			for _, m in ipairs(ents:GetChildren()) do
				if m:IsA("Model") and m:GetAttribute("Disguised") == true and m:GetAttribute("Died") ~= true then
					local p = Movement.getModelPos(m)
					if p then
						addEntry("presence", "Masked Curse User", "Sense (J) to expose", p, m, true, true, true)
					end
				end
			end
		end
		return merged
	end
	local function stepPickupCar(myChar, myHrp, dt, now)
		local car = getActivePickupCar()
		if not car then return false end
		Automation.activeTask = "Phone Jobs"
		dismountUnderneathIfNeeded(myChar, myHrp)
		if car.boardAt ~= nil then
			Movement.setFarmDriving(false)
			Automation.status = "Boarding ride to mission..."
			Automation.jobSummary = "Ride: Boarding & departing..."
			return true
		end
		local parkPos = (car.pin and typeof(car.pin.base) == "Vector3" and car.pin.base)
			or (car.plan and typeof(car.plan.Park) == "CFrame" and car.plan.Park.Position)
		if not parkPos then return false end
		local dist = (parkPos - myHrp.Position).Magnitude
		if dist > 4.8 then
			Movement.setFarmDriving(true)
			local lift = (dist > 36) and 20 or 0
			Movement.stepTowardPoint(myChar, myHrp, parkPos + Vector3.new(0, 2.2, 0), S.move.tweenSpeed, dt, lift)
			Automation.status = ("Walking to pickup car (%dm)"):format(math.floor(dist + 0.5))
			Automation.jobSummary = ("Pickup car %dm away"):format(math.floor(dist + 0.5))
			return true
		end
		Movement.setFarmDriving(false)
		Movement.armSoftLanding(0.5)
		Automation.status = "Standing in pickup circle, departing"
		Automation.jobSummary = "Inside pickup circle, waiting"
		return true
	end
	local function handleMissionScanFallback(myChar, myHrp, dt, now)
		MissionNav.trackFsm("SCAN_FALLBACK", "NONE", "scan", nil, now)
		local foe, fHrp, fHp, fMax = scanNearestEnemy(myChar, myHrp.Position, 260, false, now)
		if foe and fHrp and math.abs(fHrp.Position.Y - myHrp.Position.Y) > MISSION_CFG.FLOOR_DY_MAX then
			foe = nil
		end
		if not foe then
			foe, fHrp, fHp, fMax = scanNearestEnemy(myChar, myHrp.Position, 1000, false, now)
		end
		if foe and fHrp then
			Automation.activeTask = "Phone Jobs"
			Automation.jobSummary = "Job: Clearing area curses"
			return engageEnemy(myChar, myHrp, foe, fHrp, fHp, fMax, dt, now)
		end
		local invPos, invName = MissionNav.findInvasionBossPin()
		if invPos then
			local dInv = (invPos - myHrp.Position).Magnitude
			if dInv > 8.0 then
				MissionNav.travelTo(myChar, myHrp, invPos, dt, { lift = 16, yOffset = 2.5 })
				Automation.activeTask = "Phone Jobs"
				Automation.status = ("Chasing %s (%dm)"):format(invName, math.floor(dInv + 0.5))
				Automation.jobSummary = ("Job: Chasing %s (%dm)"):format(invName, math.floor(dInv + 0.5))
				return true
			end
		end
		if S.move.travelMode == "Teleport" and sweepMissionSpots(myChar, myHrp, dt, now) then return true end
		local kit, placeFolder = resolveActiveMissionKit()
		local bossRoomPos = findMissionBossRoomPos(kit)
		local doorPr, doorPos = findForwardMissionDoor(kit, placeFolder, myHrp.Position, nil)
		if doorPr and doorPos and (not bossRoomPos or (bossRoomPos - myHrp.Position).Magnitude > 55) then
			Automation.activeTask = "Phone Jobs"
			return MissionNav.activateDoor(myChar, myHrp, doorPr, doorPos, dt, now, "Heading to lift / boss door")
		end
		if bossRoomPos then
			local dBoss = (bossRoomPos - myHrp.Position).Magnitude
			if dBoss > 5.0 then
				MissionNav.travelTo(myChar, myHrp, bossRoomPos, dt, { lift = 0, yOffset = 1.8 })
				Automation.activeTask = "Phone Jobs"
				Automation.status = ("Entering final boss room (%dm)"):format(math.floor(dBoss + 0.5))
				Automation.jobSummary = ("Job: Entering boss room (%dm)"):format(math.floor(dBoss + 0.5))
				return true
			end
			MissionNav.stopAndLand(myChar, myHrp, true)
			if (now - lastSenseAt) >= 3.5 then
				lastSenseAt = now
				GameAdapter.tapAction("CursedSense")
			end
			Automation.activeTask = "Phone Jobs"
			Automation.status = "Triggering final boss"
			Automation.jobSummary = "Triggering final boss"
			return true
		end
		if (now - lastSenseAt) >= 4.0 then
			lastSenseAt = now
			GameAdapter.tapAction("CursedSense")
		end
		MissionNav.stopAndLand(myChar, myHrp, false)
		Automation.activeTask = "Phone Jobs"
		Automation.status = "Scanning mission area (Cursed Sense)..."
		Automation.jobSummary = "Job: Scanning area for objective..."
		return true
	end
	local function handleMissionCarryExtract(myChar, myHrp, target, dist, dt, now)
		MissionNav.trackFsm("OBJECTIVE", "CARRY_EXTRACT", "exit:" .. target.name, dist, now)
		if dist > 5.2 then
			local lift = (dist > MISSION_CFG.CARRY_LIFT_MIN_DIST) and MISSION_CFG.CARRY_SAFE_LIFT or 0
			MissionNav.travelTo(myChar, myHrp, target.pos, dt, { lift = lift, yOffset = 2.2 })
			Automation.status = ("Delivering to van/exit (%dm)"):format(math.floor(dist + 0.5))
			return true
		end
		MissionNav.stopAndLand(myChar, myHrp, true)
		local pr = findMissionPromptNear(target.model, target.pos, 14) or findMissionPromptNear(target.model, target.pos, 32)
		if pr then triggerPromptSafe(pr, now) end
		Automation.status = "Delivering objective at exit..."
		return true
	end
	local function handleMissionSenseHidden(myChar, myHrp, target, dist, dt, now)
		MissionNav.trackFsm("OBJECTIVE", "SENSE_HIDDEN", target.kind .. ":" .. target.name, dist, now)
		local foe, fHrp, fHp, fMax = scanNearestEnemy(myChar, target.pos, 60, false, now)
		if foe and fHrp then return engageEnemy(myChar, myHrp, foe, fHrp, fHp, fMax, dt, now) end
		if dist > 14.0 then
			MissionNav.travelTo(myChar, myHrp, target.pos, dt, { lift = 0, yOffset = 2.4 })
			Automation.status = ("Approaching signal: %s (%dm)"):format(target.name, math.floor(dist + 0.5))
			return true
		end
		MissionNav.stopAndLand(myChar, myHrp, false)
		if LocalPlayer:GetAttribute("CursedSensing") ~= true and (now - lastSenseAt) >= 2.2 then
			lastSenseAt = now
			GameAdapter.tapAction("CursedSense")
		end
		local pr = findMissionPromptNear(target.model, target.pos, 16)
		if pr then triggerPromptSafe(pr, now) end
		Automation.status = "Sensing hidden target: " .. target.name
		return true
	end
	local function handleMissionCombatObjective(myChar, myHrp, target, dist, dt, now)
		local kind = target.kind
		local tPos = target.pos
		if target.model and target.model.Parent then
			local okT, tHrp, tHp, tMax = isHostilePvETarget(target.model, myChar, false, now)
			if okT and tHrp then
				missionState.bossSpotArrived = 0
				MissionNav.trackFsm("OBJECTIVE", "COMBAT", kind .. ":" .. target.name, (tHrp.Position - myHrp.Position).Magnitude, now)
				return engageEnemy(myChar, myHrp, target.model, tHrp, tHp, tMax, dt, now)
			end
		end
		local foe, fHrp, fHp, fMax = scanNearestEnemy(myChar, tPos, 110, false, now)
		if foe and fHrp then
			missionState.bossSpotArrived = 0
			MissionNav.trackFsm("OBJECTIVE", "COMBAT", kind .. ":" .. target.name, (fHrp.Position - myHrp.Position).Magnitude, now)
			return engageEnemy(myChar, myHrp, foe, fHrp, fHp, fMax, dt, now)
		end
		local stuckStage = MissionNav.trackFsm("OBJECTIVE", "BOSS_WAKE", kind .. ":" .. target.name, dist, now)
		if kind == "boss" then
			if stuckStage >= 1 then
				local invPos, invName = MissionNav.findInvasionBossPin()
				if invPos and (invPos - myHrp.Position).Magnitude > 10.0 then
					MissionNav.travelTo(myChar, myHrp, invPos, dt, { lift = 16, yOffset = 2.5 })
					Automation.status = ("Chasing %s (%dm)"):format(invName, math.floor((invPos - myHrp.Position).Magnitude + 0.5))
					return true
				end
			end
			if S.move.travelMode ~= "Teleport" and (dist > 40.0 or stuckStage >= 1) then
				local kit, placeFolder = resolveActiveMissionKit()
				local doorPr, doorPos = findForwardMissionDoor(kit, placeFolder, myHrp.Position, nil)
				if doorPr and doorPos and ((doorPos - myHrp.Position).Magnitude < dist or stuckStage >= 1) then
					return MissionNav.activateDoor(myChar, myHrp, doorPr, doorPos, dt, now, "Taking lift / door to boss")
				end
			end
		end
		local enterDist = (kind == "boss") and 4.5 or 7.5
		if dist > enterDist then
			MissionNav.travelTo(myChar, myHrp, tPos, dt, { lift = 0, yOffset = 1.8 })
			Automation.status = (kind == "boss")
				and ("Entering boss room (%dm)"):format(math.floor(dist + 0.5))
				or ("Hunting %s (%dm)"):format(target.name, math.floor(dist + 0.5))
			return true
		end
		MissionNav.stopAndLand(myChar, myHrp, true)
		local nearDoor = findMissionPromptNear(target.model, tPos, 18)
		if nearDoor then
			if triggerPromptSafe(nearDoor, now) and nearDoor.Name == "Door" then
				missionState.doorUseCooldown[nearDoor] = now + MISSION_CFG.DOOR_COOLDOWN_SEC
				missionState.route = nil
			end
		end
		if (now - lastSenseAt) >= 3.0 then
			lastSenseAt = now
			GameAdapter.tapAction("CursedSense")
		end
		if kind == "boss" then
			if missionState.bossSpotArrived == 0 then
				missionState.bossSpotArrived = now
			elseif (now - missionState.bossSpotArrived) >= 2.8 then
				local kit = resolveActiveMissionKit()
				local spotPos = findMissionBossRoomPos(kit)
				if spotPos and (spotPos - myHrp.Position).Magnitude > 6.0 then
					MissionNav.travelTo(myChar, myHrp, spotPos, dt, { lift = 0, yOffset = 1.8 })
					Automation.status = "Stepping into boss arena center..."
					return true
				end
			end
		end
		Automation.status = (kind == "boss")
			and "Triggering final boss..."
			or ("Searching for " .. target.name .. "...")
		return true
	end
	local function detectMissionEscort(myHrp, targets)
		local escortAlly, escortModel = nil, nil
		local myRun = myMissionRunId()
		local world = Workspace:FindFirstChild("World")
		local ents = world and world:FindFirstChild("Entities")
		if ents then
			for _, m in ipairs(ents:GetChildren()) do
				if m:IsA("Model") and (
					m:GetAttribute("MissionEscort") == myRun
					or m:GetAttribute("Faction") == "Ally"
					or m:GetAttribute("EscortKind") ~= nil
					or m:GetAttribute("Ally") == true
					or m:GetAttribute("Escort") == true
					or m:GetAttribute("EscortOf") == myRun
				) then
					escortModel = m
					local p = Movement.getModelPos(m)
					if p then
						escortAlly = { kind = "ally", pos = p, model = m, dist = (p - myHrp.Position).Magnitude }
					end
					break
				end
			end
		end
		if not escortAlly then
			for _, tOther in ipairs(targets) do
				if tOther.kind == "ally" or tOther.kind == "help" then
					escortAlly = tOther
					if tOther.model then escortModel = tOther.model end
					break
				end
			end
		end
		local escortUpPrompt = nil
		if escortModel and escortModel.Parent then
			for _, d in ipairs(escortModel:GetDescendants()) do
				if d:IsA("ProximityPrompt") and d.Enabled and (d.Name == "EscortUp" or d:GetAttribute("MissionPrompt") == true) then
					escortUpPrompt = d
					break
				end
			end
		end
		return escortAlly, escortUpPrompt
	end
	local ESCORT = {
		LEG         = 150,
		LEG_SEC     = 12,
		SPEED       = 38,
		GAP_WAIT    = 42,
		GAP_OK      = 22,
		GAP_FETCH   = 90,
		WAIT_SEC    = 8,
	}
	local escortRay = RaycastParams.new()
	escortRay.FilterType = Enum.RaycastFilterType.Exclude
	local function escortLegGoal(myChar, from, exit, fails)
		local flat = (exit - from) * Vector3.new(1, 0, 1)
		if flat.Magnitude <= ESCORT.LEG then return exit end
		local turn = ({ 0, 30, -30, 60, -60 })[fails + 1]
		local goal = from + CFrame.Angles(0, math.rad(turn), 0):VectorToWorldSpace(flat.Unit) * ESCORT.LEG
		escortRay.FilterDescendantsInstances = { myChar, Workspace:FindFirstChild("World") }
		local hit = Workspace:Raycast(goal + Vector3.new(0, 200, 0), Vector3.new(0, -500, 0), escortRay)
		return hit and hit.Position or goal
	end
	local function handleMissionEscort(myChar, myHrp, target, dist, escortAlly, escortUpPrompt, dt, now)
		local kind = target.kind
		local tPos = target.pos
		MissionNav.trackFsm("OBJECTIVE", "ESCORT_ALLY", kind .. ":" .. target.name, dist, now)
		local allyNeedsUp = (kind == "help" or escortUpPrompt ~= nil)
		local allyScanR = allyNeedsUp and 26 or 32
		local allyFoe, afHrp, afHp, afMax = scanNearestEnemy(myChar, escortAlly.pos, allyScanR, false, now)
		if allyFoe and afHrp and math.abs(afHrp.Position.Y - escortAlly.pos.Y) > 14 then
			allyFoe = nil
		end
		if not allyFoe and not allyNeedsUp then
			allyFoe, afHrp, afHp, afMax = scanNearestEnemy(myChar, myHrp.Position, 24, false, now)
			if allyFoe and afHrp and math.abs(afHrp.Position.Y - myHrp.Position.Y) > 14 then
				allyFoe = nil
			end
		end
		if allyFoe and afHrp then
			Automation.jobSummary = "Escort: clearing nearby threat"
			return true, engageEnemy(myChar, myHrp, allyFoe, afHrp, afHp, afMax, dt, now)
		end
		if escortUpPrompt then
			local upPos = Movement.getModelPos(escortUpPrompt.Parent) or escortAlly.pos
			local upDist = (upPos - myHrp.Position).Magnitude
			if upDist > 4.2 then
				MissionNav.travelTo(myChar, myHrp, upPos, dt, { lift = 0, yOffset = 2.0 })
				Automation.status = ("Helping ally get up (%dm)"):format(math.floor(upDist + 0.5))
				return true, true
			end
			MissionNav.stopAndLand(myChar, myHrp, true)
			triggerPromptSafe(escortUpPrompt, now)
			Automation.status = "Getting ally back up..."
			return true, true
		end
		if kind ~= "exit" then
			return false, false
		end
		dismountUnderneathIfNeeded(myChar, myHrp)
		local ep = missionState.escortPath
		local gap = escortAlly.dist
		if dist <= 9.5 then
			MissionNav.stopAndLand(myChar, myHrp, true)
			Automation.status = ("At exit, waiting for ally (%dm)"):format(math.floor(gap + 0.5))
			Automation.jobSummary = "Escort: waiting at exit"
			return true, true
		end
		ep.waiting = gap > (ep.waiting and ESCORT.GAP_OK or ESCORT.GAP_WAIT)
		if ep.waiting then
			ep.waitSince = ep.waitSince or now
			if gap > ESCORT.GAP_FETCH or now - ep.waitSince > ESCORT.WAIT_SEC then
				ep.wps = nil
				MissionNav.travelTo(myChar, myHrp, escortAlly.pos, dt, { lift = 0, yOffset = 2.2 })
				Automation.status = ("Going back for the ally (%dm)"):format(math.floor(gap + 0.5))
			else
				MissionNav.stopAndLand(myChar, myHrp, true)
				Automation.status = ("Waiting for the ally (%dm)"):format(math.floor(gap + 0.5))
			end
			Automation.jobSummary = ("Escort: ally %dm behind"):format(math.floor(gap + 0.5))
			return true, true
		end
		ep.waitSince = nil
		if not ep.computing and (not ep.wps or ep.idx > #ep.wps or now - ep.at > ESCORT.LEG_SEC) then
			ep.computing = true
			ep.at = now
			local from, to = myHrp.Position, escortLegGoal(myChar, myHrp.Position, tPos, ep.fails or 0)
			regTask(task.spawn(function()
				local path = game:GetService("PathfindingService"):CreatePath({
					AgentRadius = 2.5, AgentHeight = 5.0, AgentCanJump = true, WaypointSpacing = 10,
				})
				local okP = pcall(path.ComputeAsync, path, from, to)
				if okP and path.Status == Enum.PathStatus.Success then
					ep.wps, ep.idx, ep.fails = path:GetWaypoints(), 2, 0
				else
					ep.wps, ep.idx = { { Position = from }, { Position = to } }, 2
					ep.fails = ((ep.fails or 0) + 1) % 5
				end
				ep.computing = false
			end))
		end
		while ep.wps and ep.wps[ep.idx] and ((ep.wps[ep.idx].Position - myHrp.Position) * Vector3.new(1, 0, 1)).Magnitude <= 4.5 do
			ep.idx = ep.idx + 1
		end
		local waypoint = ep.wps and ep.wps[ep.idx]
		if waypoint then
			MissionNav.travelTo(myChar, myHrp, waypoint.Position, dt, { speed = ESCORT.SPEED, lift = 0, yOffset = 3.0, walk = true })
		else
			MissionNav.stopAndLand(myChar, myHrp, false)
		end
		Automation.status = ("Leading the ally to the exit (%dm)"):format(math.floor(dist + 0.5))
		Automation.jobSummary = ("Escort: %dm to go, ally %dm behind"):format(math.floor(dist + 0.5), math.floor(gap + 0.5))
		return true, true
	end
	local function handleMissionInteract(myChar, myHrp, target, carrying, dt, now)
		local kind = target.kind
		local tPos = target.pos
		local pr = findMissionPromptNear(target.model, tPos, 24) or findMissionPromptNear(target.model, tPos, 55)
		local prPos = (pr and Movement.getModelPos(pr.Parent)) or tPos
		local prHold = (pr and tonumber(pr.HoldDuration)) or 0
		if not carrying and kind ~= "help" then
			local clearRadius = (prHold > 0.15 or kind == "item" or kind == "body") and 52 or 22
			local clearAnchor = (prHold > 0.15) and prPos or myHrp.Position
			local closeFoe, cfHrp, cfHp, cfMax = scanNearestEnemy(myChar, clearAnchor, clearRadius, false, now)
			if closeFoe and cfHrp then
				return engageEnemy(myChar, myHrp, closeFoe, cfHrp, cfHp, cfMax, dt, now)
			end
		end
		local goalPos = (pr and prPos) or tPos
		local goalDist = (goalPos - myHrp.Position).Magnitude
		local stuckStage = MissionNav.trackFsm("OBJECTIVE", "INTERACT", kind .. ":" .. target.name, goalDist, now)
		if not pr and stuckStage >= 1 then
			if (now - lastSenseAt) >= 3.0 then
				lastSenseAt = now
				GameAdapter.tapAction("CursedSense")
			end
			if stuckStage >= 2 then
				local kit, placeFolder = resolveActiveMissionKit()
				local doorPr, doorPos = findForwardMissionDoor(kit, placeFolder, myHrp.Position, nil)
				if doorPr and doorPos then
					return MissionNav.activateDoor(myChar, myHrp, doorPr, doorPos, dt, now, "Stuck recovery: taking door")
				end
			end
		end
		local maxReach = pr and math.min((tonumber(pr.MaxActivationDistance) or 8) - 2.0, 4.2)
			or ((kind == "onward" or kind == "exit") and 4.5 or 5.5)
		local arriveDist = math.max(maxReach, 3.2)
		if goalDist > arriveDist then
			local travelSpd = (kind == "exit" and not carrying) and math.min(S.move.tweenSpeed, 44) or S.move.tweenSpeed
			local travelLift = (carrying and goalDist > MISSION_CFG.CARRY_LIFT_MIN_DIST) and MISSION_CFG.CARRY_SAFE_LIFT or 0
			MissionNav.travelTo(myChar, myHrp, goalPos, dt, { speed = travelSpd, lift = travelLift, yOffset = 2.0 })
			Automation.status = ("Mission: %s (%dm)"):format(target.name, math.floor(goalDist + 0.5))
			return true
		end
		MissionNav.stopAndLand(myChar, myHrp, kind == "onward" or kind == "exit" or prHold > 0.15)
		if not pr then
			pr = findMissionPromptNear(target.model, tPos, 24) or findMissionPromptNear(target.model, tPos, 55)
		end
		if pr then
			local pressed = triggerPromptSafe(pr, now)
			if pressed and not carrying then missionState.liftedAt = now + prHold end
			if pressed and pr.Name == "Door" then
				missionState.doorUseCooldown[pr] = now + MISSION_CFG.DOOR_COOLDOWN_SEC
				missionState.route = nil
			end
			Automation.status = (prHold > 0.15)
				and ("Holding %s (%ds)..."):format(tostring(pr.ActionText or target.name), math.ceil(prHold))
				or ("Interacting: " .. target.name)
			return true
		end
		if (kind == "body" or kind == "item" or kind == "ally") and not carrying and now - (missionState.liftedAt or 0) > 2.5 then
			GameAdapter.tapAction("Carry")
		end
		Automation.status = "Completing objective: " .. target.name
		return true
	end
	local function stepActiveMission(myChar, myHrp, dt, now)
		reconcileMissionTransitState(now)
		if LocalPlayer:GetAttribute("MissionCover") == true or missionState.traveling then
			MissionNav.trackFsm("TRANSIT", nil, missionState.returning and "return" or "depart", nil, now)
			releaseActivePromptHold()
			MissionNav.stopAndLand(myChar, myHrp, false)
			Automation.activeTask = "Phone Jobs"
			Automation.status = missionState.returning and "Returning from mission..." or "Riding to mission site..."
			Automation.jobSummary = missionState.returning and "In transit back to town..." or "In transit to mission..."
			return true
		end
		if missionState.completePending then
			MissionNav.trackFsm("COMPLETE", nil, "complete", nil, now)
			releaseActivePromptHold()
			MissionNav.stopAndLand(myChar, myHrp, false)
			Automation.activeTask = "Phone Jobs"
			Automation.status = "Job complete, riding back"
			Automation.jobSummary = "Job complete, returning"
			return true
		end
		if now < (missionState.doorFadeUntil or 0) then
			MissionNav.trackFsm("DOOR_FADE", nil, "door_fade", nil, now)
			releaseActivePromptHold()
			MissionNav.stopAndLand(myChar, myHrp, false)
			Automation.activeTask = "Phone Jobs"
			Automation.status = "Using lift / door transition..."
			Automation.jobSummary = "Job: Entering next area..."
			return true
		end
		if now < activePromptHoldTo then
			local hpPr = missionState.activeHoldPrompt
			if Automation.shouldYieldToDefense(now) or (hpPr and (not hpPr.Parent or not hpPr.Enabled)) then
				releaseActivePromptHold()
			else
				MissionNav.trackFsm("HOLD_PROMPT", nil, "hold", nil, now)
				Movement.setFarmDriving(false)
				Automation.activeTask = "Phone Jobs"
				Automation.status = "Holding mission interaction..."
				return true
			end
		end
		if stepMissionRouteDoor(myChar, myHrp, dt, now) then
			MissionNav.trackFsm("ROUTE_DOOR", nil, "route_via", nil, now)
			Automation.activeTask = "Phone Jobs"
			return true
		end
		local targets = collectMissionTargets(myHrp.Position)
		if #targets == 0 then
			if not isInActiveMission() then
				MissionNav.resetFsm("IDLE", now)
				return false
			end
			return handleMissionScanFallback(myChar, myHrp, dt, now)
		end
		Automation.activeTask = "Phone Jobs"
		local carrying = (myChar:GetAttribute("CarryBox") ~= nil)
			or (myChar:GetAttribute("MissionItem") ~= nil)
			or (myChar:GetAttribute("Carrying") ~= nil)
		local bodyDropped = false
		for _, t in ipairs(targets) do
			if t.kind == "body" and t.own and not carrying then bodyDropped = true end
		end
		table.sort(targets, function(a, b)
			local pa = MISSION_KIND_PRIORITY[a.kind] or 10
			local pb = MISSION_KIND_PRIORITY[b.kind] or 10
			if carrying then
				if a.kind == "exit" then pa = 0 end
				if b.kind == "exit" then pb = 0 end
			elseif bodyDropped then
				if a.kind == "exit" then pa = 99 end
				if b.kind == "exit" then pb = 99 end
			end
			if pa ~= pb then return pa < pb end
			if a.tracked ~= b.tracked then return a.tracked end
			return a.dist < b.dist
		end)
		local target = targets[1]
		local kind = target.kind
		local dist = (target.pos - myHrp.Position).Magnitude
		Automation.jobSummary = ("%s (%dm)"):format(target.name, math.floor(dist + 0.5))
		if carrying and kind == "exit" then
			return handleMissionCarryExtract(myChar, myHrp, target, dist, dt, now)
		end
		if kind == "presence" or target.sense then
			return handleMissionSenseHidden(myChar, myHrp, target, dist, dt, now)
		end
		if kind == "boss" or kind == "curse" or kind == "vengeful" or kind == "seen" then
			return handleMissionCombatObjective(myChar, myHrp, target, dist, dt, now)
		end
		if not carrying then
			local escortAlly, escortUpPrompt = detectMissionEscort(myHrp, targets)
			if escortAlly then
				local handled, res = handleMissionEscort(myChar, myHrp, target, dist, escortAlly, escortUpPrompt, dt, now)
				if handled then return res end
			end
		end
		return handleMissionInteract(myChar, myHrp, target, carrying, dt, now)
	end
	local function stepPhoneJobs(myChar, myHrp, dt, now, allowWaitingFallback)
		if stepPickupCar(myChar, myHrp, dt, now) then
			MissionNav.trackFsm("PICKUP_CAR", nil, "pickup", nil, now)
			return true
		end
		if isInActiveMission() then
			return stepActiveMission(myChar, myHrp, dt, now)
		end
		local callState = LocalPlayer:GetAttribute("MissionCall")
		if callState == "ringing" or callState == "talking" then
			MissionNav.trackFsm("RINGING", nil, tostring(callState), nil, now)
			MissionNav.stopAndLand(myChar, myHrp, false)
			Automation.activeTask = "Phone Jobs"
			Automation.status = (callState == "ringing") and "Answering Ijichi's call..." or "Listening to job briefing..."
			Automation.jobSummary = "Phone: " .. tostring(callState)
			return true
		end
		local realPhoneState = tostring(LocalPlayer:GetAttribute("PhoneState") or missionState.phoneState or "off")
		local phoneNote = tostring(missionState.phoneNote or "")
		if realPhoneState == "off" and phoneNote:lower():find("vouch", 1, true) then
			MissionNav.resetFsm("IDLE", now)
			Automation.jobSummary = "Phone blocked: needs Grade vouch"
			return false, "Grade vouch required before Phone Jobs"
		end
		if realPhoneState ~= "waiting" and (now - lastMissionDoneAt) >= 1.8 and (now - lastPhoneClockAt) >= 8.5 then
			lastPhoneClockAt = now
			local phoneRem = getRemote("Phone", "RemoteEvent")
			if phoneRem then
				pcall(function() phoneRem:FireServer("In") end)
			end
		end
		MissionNav.trackFsm("CLOCK_IN", nil, realPhoneState, nil, now)
		Automation.jobSummary = (realPhoneState == "waiting") and "Clocked in, waiting for call"
			or ((phoneNote ~= "") and ("Phone: " .. phoneNote:sub(1, 44)) or "Clocking in on phone...")
		if not allowWaitingFallback then
			return false, "Waiting for phone call"
		end
		if S.farm.jobWaitEnemies == true then
			local waitEnemy, wHrp, wHp, wMax = scanNearestEnemy(myChar, myHrp.Position, 160, false, now)
			if waitEnemy and wHrp then
				Automation.activeTask = "Phone Jobs"
				return engageEnemy(myChar, myHrp, waitEnemy, wHrp, wHp, wMax, dt, now)
			end
		end
		MissionNav.stopAndLand(myChar, myHrp, false)
		Automation.activeTask = "Phone Jobs"
		Automation.status = "Waiting for next call"
		return true
	end
	local LAIRS = {
		["The Depths"] = true, ["The Great Stair"] = true, ["The Throne"] = true, ["The Deep Seam"] = true,
		["The Cave"] = true, ["The Old Mine"] = true, ["The Black Market"] = true,
	}
	local GROUND_WAIT_SEC = 6.0
	local function pickCursedGround(myPos, now)
		local titan = ReplicatedStorage:FindFirstChild("Titan")
		local negFolder = titan and titan:FindFirstChild("NegativityState")
		if not negFolder then return nil, nil end
		local lowLevel = (tonumber(LocalPlayer:GetAttribute("Level")) or 1) < 25
		local bestName, bestAnchor, bestScore = nil, nil, -math.huge
		for _, place in ipairs(negFolder:GetChildren()) do
			local anchor = place:GetAttribute("Anchor")
			local level = tonumber(place:GetAttribute("Level")) or 0
			if place:GetAttribute("Site") == "overworld" and level > 0.25 and typeof(anchor) == "Vector3"
				and math.abs(anchor.X) < 4000 and math.abs(anchor.Z) < 4000 and anchor.Y < 1500
				and not LAIRS[place.Name] and now >= (sustainState.emptyGrounds[place.Name] or 0)
			then
				local heat = lowLevel and -math.abs(level - 0.6) or level
				local score = heat - (anchor - myPos).Magnitude / 20000
				if score > bestScore then
					bestName, bestAnchor, bestScore = place.Name, anchor, score
				end
			end
		end
		return bestName, bestAnchor
	end
	local function stepCursedGrounds(myChar, myHrp, dt, now)
		local foe, fHrp, fHp, fMax = scanNearestEnemy(myChar, myHrp.Position, 220, "none", now)
		if foe and fHrp then
			sustainState.groundSince = nil
			return engageEnemy(myChar, myHrp, foe, fHrp, fHp, fMax, dt, now)
		end
		local name, anchor = sustainState.groundName, sustainState.groundAnchor
		if not name or now < (sustainState.emptyGrounds[name] or 0) then
			name, anchor = pickCursedGround(myHrp.Position, now)
			sustainState.groundName, sustainState.groundAnchor, sustainState.groundSince = name, anchor, nil
		end
		if not name then return false, "No high-heat cursed ground" end
		local flat = Vector3.new(anchor.X - myHrp.Position.X, 0, anchor.Z - myHrp.Position.Z).Magnitude
		if flat > 60 then
			dismountUnderneathIfNeeded(myChar, myHrp)
			Movement.setFarmDriving(true)
			Movement.stepTowardPoint(myChar, myHrp, anchor + Vector3.new(0, 3.0, 0), S.move.tweenSpeed, dt, 24)
			Automation.status = ("Going to %s (%dm)"):format(name, math.floor(flat + 0.5))
			return true
		end
		MissionNav.stopAndLand(myChar, myHrp, true)
		sustainState.groundSince = sustainState.groundSince or now
		if now - sustainState.groundSince < GROUND_WAIT_SEC then
			Automation.status = "Looking for curses at " .. name
			return true
		end
		sustainState.emptyGrounds[name] = now + 90.0
		sustainState.groundName = nil
		return true
	end
	local function stepStoryQuest(myChar, myHrp, myHum, dt, now, questId)
		if now < activePromptHoldTo then
			local hpPr = missionState.activeHoldPrompt
			if Automation.shouldYieldToDefense(now) or (hpPr and (not hpPr.Parent or not hpPr.Enabled)) then
				releaseActivePromptHold()
			else
				Movement.setFarmDriving(false)
				Automation.activeTask = "Side Quests"
				Automation.status = "Gathering / interacting..."
				return true
			end
		end
		local pin = Movement.resolvePrimaryQuestPin(myHrp.Position, "Active Quest & Mission", questId)
		if not pin or typeof(pin.pos) ~= "Vector3" then
			return false, "No active quest pin"
		end
		local qKind = tostring(pin.kind or "onward")
		local qData = type(pin.qData) == "table" and pin.qData or nil
		local carrying = (myChar:GetAttribute("CarryBox") ~= nil) or (myChar:GetAttribute("StoryCarry") ~= nil)
		local bossFilter = (qKind ~= "boss") and "none" or false
		if qKind == "raid" then
			return stepWaveRaids(myChar, myHrp, myHum, dt, now, questId == "awk4" and "ton" or nil)
		end
		if qKind == "boss" and questId == "awk4" then
			Automation.questBoss = "naoya"
			local ok, ran, why = pcall(stepBossFarm, myChar, myHrp, dt, now)
			Automation.questBoss = nil
			if not ok then error(ran, 0) end
			return ran, why
		end
		if qKind == "hunt" then
			return stepCursedGrounds(myChar, myHrp, dt, now)
		end
		if qKind == "gather" or qKind == "gather_stream" then
			local gPr = (pin.gatherPrompt and pin.gatherPrompt.Parent and pin.gatherPrompt.Enabled) and pin.gatherPrompt or nil
			local gPos = (gPr and Movement.getModelPos(gPr.Parent)) or pin.pos
			local distG = (gPos - myHrp.Position).Magnitude
			local nearFoe, nfHrp, nfHp, nfMax = scanNearestEnemy(myChar, myHrp.Position, 22, bossFilter, now)
			if nearFoe and nfHrp then
				return engageEnemy(myChar, myHrp, nearFoe, nfHrp, nfHp, nfMax, dt, now)
			end
			local reachG = gPr and math.min((tonumber(gPr.MaxActivationDistance) or 10) - 2.0, 4.5) or 18.0
			if distG > math.max(reachG, 3.5) then
				dismountUnderneathIfNeeded(myChar, myHrp)
				Movement.setFarmDriving(true)
				Movement.stepTowardPoint(myChar, myHrp, gPos + Vector3.new(0, 2.2, 0), S.move.tweenSpeed, dt, distG > 40 and 20 or 0)
				Automation.status = ("%s (%dm)"):format(tostring(pin.sub or pin.title or "Gathering"), math.floor(distG + 0.5))
				return true
			end
			dismountUnderneathIfNeeded(myChar, myHrp)
			Movement.setFarmDriving(false)
			if gPr then
				triggerPromptSafe(gPr, now)
				Automation.status = "Gathering: " .. tostring(gPr.ActionText or pin.sub or "material")
				return true
			end
			Automation.status = "Scanning " .. tostring((qData and qData.w) or "woods") .. " for materials..."
			return true
		end
		if qKind == "veil" or qKind == "lower" then
			local dV = (pin.pos - myHrp.Position).Magnitude
			if qKind == "veil" and dV > 12.0 then
				dismountUnderneathIfNeeded(myChar, myHrp)
				Movement.setFarmDriving(true)
				Movement.stepTowardPoint(myChar, myHrp, pin.pos + Vector3.new(0, 2.5, 0), S.move.tweenSpeed, dt, 20)
				Automation.status = ("Going to raise Veil (%dm)"):format(math.floor(dV + 0.5))
				return true
			end
			dismountUnderneathIfNeeded(myChar, myHrp)
			Movement.setFarmDriving(false)
			local curCe = tonumber(myChar:GetAttribute("CursedEnergy") or LocalPlayer:GetAttribute("CursedEnergy")) or 100
			if qKind == "veil" and LocalPlayer:GetAttribute("CursedSensing") == true then
				stopChargingCe()
				if now - lastSenseAt >= 1.5 then
					lastSenseAt = now
					GameAdapter.tapAction("CursedSense")
				end
				Automation.status = "Turning Cursed Sense off for the Veil..."
				return true
			end
			if qKind == "veil" then
				Minigames.questVeilAt = now
				local chanting = Minigames.activeChantToken ~= nil or LocalPlayer:GetAttribute("InVeilChant") ~= nil
				sustainState.chantSince = chanting and (sustainState.chantSince or now) or nil
				if chanting and now - sustainState.chantSince < 15 then sustainState.chantAt = now end
				if now - (sustainState.chantAt or -100) < 3 or now - (sustainState.lastVeilCastAt or 0) < 2.2 then
					stopChargingCe()
					Automation.status = "Raising the Veil..."
					return true
				end
			end
			if qKind == "veil" and LocalPlayer:GetAttribute("Energy") ~= "none" and curCe < 42 then
				if LocalPlayer:GetAttribute("CursedCharging") == true or not chargingCeNow then
					sustainState.veilChargeAt = now
				elseif now - (sustainState.veilChargeAt or now) > 1.5 then
					sustainState.veilChargeAt = now
					stopChargingCe()
					return true
				end
				chargingCeNow = true
				GameAdapter.setHoldAction("Charge", true)
				Automation.status = ("Charging CE for Veil (%d/42)..."):format(math.floor(curCe))
				return true
			end
			stopChargingCe()
			if (now - (sustainState.lastVeilCastAt or 0)) >= 2.2 then
				sustainState.lastVeilCastAt = now
				GameAdapter.fireHotbarMove("Veil")
			end
			Automation.status = (qKind == "veil") and "Casting Veil..." or "Lowering Veil..."
			return true
		end
		if qKind == "trail" or qKind == "residue" then
			if LocalPlayer:GetAttribute("CursedSensing") ~= true and (now - lastSenseAt) >= 2.5 then
				lastSenseAt = now
				GameAdapter.tapAction("CursedSense")
			end
			local last = S.move.travelMode == "Teleport" and qData and type(qData.tr) == "table" and qData.tr[#qData.tr]
			if last then pin.pos = Vector3.new(last[1], last[2], last[3]) end
		end
		local isCombatStep = (qKind == "curse" or qKind == "lurk" or qKind == "hold" or qKind == "boss" or qKind == "hunt")
		local d = (pin.pos - myHrp.Position).Magnitude
		if not carrying then
			if isCombatStep then
				local scanR = (qKind == "hunt") and 160 or 95
				local foe, fHrp, fHp, fMax = scanNearestEnemy(myChar, (d <= 85) and pin.pos or myHrp.Position, (d <= 85) and scanR or 35, bossFilter, now)
				if foe and fHrp then
					return engageEnemy(myChar, myHrp, foe, fHrp, fHp, fMax, dt, now)
				end
			elseif d <= 45 or S.move.travelMode ~= "Teleport" then
				local closeR = (qKind == "go" or qKind == "stay") and 42 or 20
				local foe, fHrp, fHp, fMax = scanNearestEnemy(myChar, myHrp.Position, closeR, bossFilter, now)
				if foe and fHrp then
					return engageEnemy(myChar, myHrp, foe, fHrp, fHp, fMax, dt, now)
				end
			end
		end
		local arriveDist = (qKind == "talk" or qKind == "report" or qKind == "lead" or qKind == "search" or qKind == "take" or qKind == "item") and 5.2 or 8.0
		if d > arriveDist then
			dismountUnderneathIfNeeded(myChar, myHrp)
			Movement.setFarmDriving(true)
			Movement.stepTowardPoint(myChar, myHrp, pin.pos + Vector3.new(0, 2.4, 0), S.move.tweenSpeed, dt, d > 42 and 22 or 0)
			Automation.status = ("Quest: %s (%dm)"):format(tostring(pin.title or "Objective"), math.floor(d + 0.5))
			return true
		end
		dismountUnderneathIfNeeded(myChar, myHrp)
		Movement.setFarmDriving(false)
		Movement.armSoftLanding(0.5)
		if (qKind == "talk" or qKind == "report" or qKind == "lead") and pin.personId then
			Automation.status = "Talking to " .. tostring(pin.title or "quest target")
			ClientCtx.SideQuests.talk(pin.personId)
			return true
		end
		local searchId = qKind == "search" and qData and type(qData.pr) == "table" and qData.pr.sid or nil
		local items = Workspace:FindFirstChild("StoryCarry")
		for _, item in ipairs(items and items:GetChildren() or {}) do
			local itemPos = item:GetAttribute("StoryOwner") == LocalPlayer.UserId and Movement.getModelPos(item)
			if itemPos and (itemPos - pin.pos).Magnitude <= 16 then
				searchId = item:GetAttribute("StorySid") or searchId
			end
		end
		if type(searchId) == "string" then
			local stAct = getRemote("StoryAct", "RemoteFunction")
			if stAct and (now - lastPromptAt) >= 1.2 then
				lastPromptAt = now
				task.spawn(function()
					pcall(stAct.InvokeServer, stAct, "search", searchId)
				end)
				Automation.status = "Searching: " .. tostring(pin.title or "quest clue")
				return true
			end
		end
		for _, container in ipairs(present(Workspace:FindFirstChild("StoryCarry"), Workspace:FindFirstChild("StoryPeople"), Workspace:FindFirstChild("StoryClient"), Workspace:FindFirstChild("World"))) do
			if container then
				for _, desc in ipairs(container:GetDescendants()) do
					if desc:IsA("ProximityPrompt") and desc.Enabled
						and not desc:GetAttribute("ShopPrompt")
						and not desc:GetAttribute("ShrinePrompt")
					then
						local p = Movement.getModelPos(desc.Parent)
						if p and (p - pin.pos).Magnitude <= 16 then
							triggerPromptSafe(desc, now)
							Automation.status = "Interacting: " .. tostring(pin.title or "quest target")
							return true
						end
					end
				end
			end
		end
		if isCombatStep or qKind == "go" or qKind == "stay" then
			Automation.status = (qKind == "hold" or qKind == "stay")
				and ("Holding area: " .. tostring(pin.title or "Quest"))
				or ("Waiting for quest enemies: " .. tostring(pin.title or "Quest"))
			return true
		end
		return false, "Quest objective waiting"
	end
	Automation.kit = {
		remote    = getRemote,
		running   = function() return isFarmRunning() and not ClientCtx.StaffPaused end,
		dismount  = dismountUnderneathIfNeeded,
		engage    = engageEnemy,
		scan      = scanNearestEnemy,
		prompt    = triggerPromptSafe,
		stepStory = stepStoryQuest,
		setStatus = function(text) Automation.status = text end,
		setTask   = function(name) Automation.activeTask = name end,
		setSpare  = function(on) sustainState.spareDowned = on end,
		sense     = function(now)
			if LocalPlayer:GetAttribute("CursedSensing") ~= true and (now - lastSenseAt) >= 3.0 then
				lastSenseAt = now
				GameAdapter.tapAction("CursedSense")
			end
		end,
		holding   = function(now)
			if now >= activePromptHoldTo then return false end
			local prompt = missionState.activeHoldPrompt
			if Automation.shouldYieldToDefense(now) or (prompt and (not prompt.Parent or not prompt.Enabled)) then
				releaseActivePromptHold()
				return false
			end
			return true
		end,
	}
	regConn(RunService.Heartbeat:Connect(function(dt)
		if not isAliveEpoch() then return end
		ClientCtx.elevateThread()
		local now = os.clock()
		local myChar, myHrp, myHum = GameAdapter.getLocalCharacter()
		Automation.raidSummary = RaidHelper.formatSummary()
		if not ClientCtx.StaffPaused and ClientCtx.PlaceRole ~= "menu" then
			RaidHelper.stepAutoSkip(now)
		end
		local farmOn = isFarmRunning()
		if myChar and myHrp and (S.parry.enabled or farmOn) and not ClientCtx.StaffPaused then
			checkAutoSimpleDomain(myChar, myHrp.Position, now)
		end
		if Automation.unlockingShrine then
			return
		end
		if ClientCtx.PersonCheck() and not Movement.isLocalInCombat(myChar) then
			haltAllAutomation("Paused: answer \"Still there?\" on screen")
			return
		end
		if ClientCtx.StaffPaused then
			haltAllAutomation("Paused (Moderator in server)")
			Assist.status = "Paused (Moderator in server)"
			return
		end
		if ClientCtx.PlaceRole == "menu" then
			haltAllAutomation("Waiting to enter game...")
			Assist.status = "Waiting to enter game..."
			return
		end
		if ClientCtx.PlaceRole == "ranked" then
			haltAllAutomation("Disabled in Ranked PvP")
			Assist.status = "Disabled in Ranked PvP"
			return
		end
		setShortCutscenes(farmOn and S.farm.autoBoss == true)
		local stalled = stepStallGuard(now, farmOn and S.farm.autoBoss == true)
		if stalled then
			if not (myChar and myHrp and bossState.keepClear(myChar, myHrp, dt, now)) then Movement.setFarmDriving(false) end
			stopChargingCe()
			Automation.status = stalled
			return
		end
		if farmOn then
			local gone, goneStatus = stepFastRespawn(now)
			if gone then
				Movement.setFarmDriving(false)
				stopChargingCe()
				underneathActive = false
				Automation.status = goneStatus
				return
			end
		end
		if not farmOn and not S.farm.autoStats then
			if Movement.farmDriving or chargingCeNow or shrineKneelOwned or underneathActive then
				haltAllAutomation("Idle")
			end
			Automation.activeTask = "None"
			Automation.queueNote = "Auto Farm off"
			return
		end
		if not myChar or not myHrp or not myHum then
			Movement.setFarmDriving(false)
			stopChargingCe()
			underneathActive = false
			Automation.status = "Waiting for character respawn..."
			return
		end
		local ainaTalking = LocalPlayer:GetAttribute("Kneeling") ~= nil and LocalPlayer:GetAttribute("StoryScene") == "aina"
		if UserInputService:GetFocusedTextBox() ~= nil
			or (LocalPlayer:GetAttribute("StoryScene") ~= nil and not ainaTalking)
			or LocalPlayer:GetAttribute("InCutscene") == true
			or (myChar:GetAttribute("HeldAt") ~= nil and LocalPlayer:GetAttribute("Kneeling") == nil)
			or Movement.isManualOverrideActive()
		then
			Movement.setFarmDriving(false)
			stopChargingCe()
			return
		end
		if LocalPlayer:GetAttribute("InDialogue") == true and not ainaTalking then
			Movement.setFarmDriving(false)
			stopChargingCe()
			if farmOn and not ClientCtx.SideQuests.holdDialogue then
				if isInActiveMission() then
					Automation.status = "Answering mission witness..."
					if (now - missionState.lastTalkAdvance) >= 1.8 and (not missionState.pendingTalk or (now - missionState.pendingTalk.at) >= 1.8) then
						missionState.lastTalkAdvance = now
						tapKeyCodeSafe(Enum.KeyCode.E)
					end
				else
					Automation.status = "Closing dialogue..."
					if (now - (sustainState.lastStoryDiagAt or 0)) >= 0.45 then
						sustainState.lastStoryDiagAt = now
						sustainState.dialogTaps = (sustainState.dialogTaps or 0) + 1
						tapKeyCodeSafe((sustainState.dialogTaps % 3 == 0) and Enum.KeyCode.One or Enum.KeyCode.Q)
					end
				end
			end
			return
		end
		reconcileMissionTransitState(now)
		if LocalPlayer:GetAttribute("MissionCover") == true then
			releaseActivePromptHold()
			dismountUnderneathIfNeeded(myChar, myHrp)
			Movement.setFarmDriving(false)
			stopChargingCe()
			Automation.status = missionState.returning and "Returning from mission..." or "Traveling to mission..."
			Automation.jobSummary = "In transit (MissionCover active)"
			return
		end
		if LocalPlayer:GetAttribute("Kneeling") ~= nil then
			if sustainState.kneelSeenAt == 0 then
				sustainState.kneelSeenAt = now
			end
			if Movement.isLocalInCombat(myChar) then
				leaveShrineIfOwned()
				local shRem = getRemote("Shrine", "RemoteEvent")
				if shRem then pcall(function() shRem:FireServer("leave") end) end
				sustainState.kneelSeenAt = 0
			elseif not shrineBusy then
				local maxWait = S.farm.autoStats and 7.5 or 1.6
				if (now - sustainState.kneelSeenAt) >= maxWait then
					leaveShrineIfOwned()
					local shRem = getRemote("Shrine", "RemoteEvent")
					if shRem then pcall(function() shRem:FireServer("leave") end) end
					if S.farm.autoStats then shrineBackoffTo = now + 12.0 end
					sustainState.kneelSeenAt = 0
				end
			end
		else
			sustainState.kneelSeenAt = 0
		end
		local hpPct = (myHum.Health / math.max(myHum.MaxHealth, 1)) * 100
		if farmOn and S.farm.lowHpSafe == true and myHum.Health > 0 then
			if hpPct < 35 then
				if not lowHpRetreating then
					lowHpRetreating = true
					local tAnchor = nil
					if engagedTarget and engagedTarget.Parent then
						tAnchor = Movement.getModelPos(engagedTarget)
					end
					sustainState.retreatAnchor = tAnchor or myHrp.Position
				end
			elseif hpPct >= 70 then
				lowHpRetreating = false
				sustainState.retreatAnchor = nil
			end
			if lowHpRetreating then
				stopChargingCe()
				Movement.setFarmDriving(true)
				local anchor = sustainState.retreatAnchor or myHrp.Position
				if engagedTarget and engagedTarget.Parent then
					local liveAnchor = Movement.getModelPos(engagedTarget)
					if liveAnchor and (liveAnchor - anchor).Magnitude > 14 then
						anchor = liveAnchor
						sustainState.retreatAnchor = liveAnchor
					end
				end
				local away = Vector3.new(myHrp.Position.X - anchor.X, 0, myHrp.Position.Z - anchor.Z)
				away = (away.Magnitude > 0.25) and away.Unit or Vector3.new(1, 0, 0)
				local floorMin = (AC_LIMITS.automation.voidFloorY or -180) + 14
				local raidBounds = RaidHelper.isActive() and RaidHelper.getArenaBounds(now) or nil
				local safePos = Vector3.new(
					anchor.X + away.X * 24,
					math.max(anchor.Y - 14, floorMin),
					anchor.Z + away.Z * 24
				)
				if raidBounds then safePos = RaidHelper.clampPos(safePos, now) end
				underneathActive = true
				if (safePos - myHrp.Position).Magnitude > 2.5 then
					Movement.stepTowardPoint(myChar, myHrp, safePos, 54, dt, 0)
				else
					myHrp.CFrame = myHrp.CFrame.Rotation + safePos
				end
				myHrp.AssemblyLinearVelocity = Vector3.zero
				myHrp.AssemblyAngularVelocity = Vector3.zero
				Movement.armSoftLanding(0.5)
				local knocked = (myChar:GetAttribute("KnockedDown") == true)
				if not knocked and (now - lastBandageAt) >= 8.0 then
					lastBandageAt = now
					local bandRem = getRemote("Bandaging", "RemoteEvent")
					if bandRem then pcall(function() bandRem:FireServer("start") end) end
				end
				Automation.status = knocked
					and ("Knocked (%d%%), recovering underground"):format(math.floor(hpPct + 0.5))
					or ("Low HP (%d%%), healing underground"):format(math.floor(hpPct + 0.5))
				return
			end
		else
			lowHpRetreating = false
			sustainState.retreatAnchor = nil
		end
		local carryingNow = (myChar:GetAttribute("CarryBox") ~= nil)
			or (myChar:GetAttribute("MissionItem") ~= nil)
			or (myChar:GetAttribute("Carrying") ~= nil)
		if farmOn and not carryingNow and getActivePickupCar() == nil then
			local inRaidLoot = RaidHelper.isActive()
			local lootRadius = inRaidLoot and 85 or ((now < postKillLootUntil) and 110 or 26)
			local lPrompt, lPos, lLabel, lDist = findNearestClaimableLoot(myHrp.Position, lootRadius)
			if lPrompt and lPos and (not inRaidLoot or RaidHelper.isPointInArena(lPos, false, now)) then
				stopChargingCe()
				dismountUnderneathIfNeeded(myChar, myHrp)
				local maxReach = math.min((tonumber(lPrompt.MaxActivationDistance) or 10) - 1.5, 7.5)
				if lDist > math.max(maxReach, 3.5) then
					Movement.setFarmDriving(true)
					local targetLootPos = lPos + Vector3.new(0, 2.4, 0)
					if inRaidLoot then targetLootPos = RaidHelper.clampPos(targetLootPos, now) end
					Movement.stepTowardPoint(myChar, myHrp, targetLootPos, S.move.tweenSpeed, dt, 0)
				else
					Movement.setFarmDriving(false)
					if triggerPromptSafe(lPrompt, now) then
						Automation.stats.loots = Automation.stats.loots + 1
					end
				end
				Automation.status = ("Claiming %s (%dm)"):format(tostring(lLabel), math.floor(lDist + 0.5))
				return
			end
		end
		if S.farm.autoStats and not RaidHelper.isActive() and not isInActiveMission() and getActivePickupCar() == nil then
			if runShrineStatSession(myChar, myHrp, dt, now) then
				stopChargingCe()
				return
			end
		end
		local phoneVouchBlocked = tostring(missionState.phoneNote or ""):lower():find("vouch", 1, true) ~= nil
		if farmOn and not S.farm.autoHeavenly and not RaidHelper.isActive() and not isInActiveMission() and getActivePickupCar() == nil
			and (phoneVouchBlocked or not Movement.isLocalInCombat(myChar))
		then
			local gExp = tonumber(LocalPlayer:GetAttribute("GradeExp")) or 0
			local gNext = tonumber(LocalPlayer:GetAttribute("GradeExpNext")) or 0
			if (gNext > 0 and gExp >= gNext) or phoneVouchBlocked then
				if (not vouchState.promoFetching) and ((now - vouchState.promoCheckedAt) >= 25.0 or not vouchState.promoCache) then
					vouchState.promoFetching = true
					vouchState.promoCheckedAt = now
					regTask(task.spawn(function()
						local jRem = getRemote("Job", "RemoteFunction")
						if jRem then
							local okJ, resJ = pcall(function() return jRem:InvokeServer("Info") end)
							if okJ and type(resJ) == "table" then
								vouchState.promoCache = resJ.Promo
							end
						end
						vouchState.promoFetching = false
					end))
				end
				local prm = vouchState.promoCache
				local needVouch = type(prm) == "table" and prm.Route == "school" and prm.Full and (not prm.Ready) and (not prm.Assessing)
					and (tonumber(prm.Have) or 0) < (tonumber(prm.Count) or 1)
				if type(prm) == "table" and not needVouch then missionState.phoneNote = nil end
				if needVouch then
					local bestId, bestPos, bestD, bestLabel = nil, nil, math.huge, "Sorcerer"
					local rawGuide = LocalPlayer:GetAttribute("GuideNext")
					if type(rawGuide) == "string" and rawGuide ~= "" then
						local okG, decG = pcall(HttpService.JSONDecode, HttpService, rawGuide)
						if okG and type(decG) == "table" then
							for _, entry in ipairs(decG) do
								if type(entry) == "table" then
									local txt = (tostring(entry.Text or "") .. " " .. tostring(entry.Sub or "") .. " " .. tostring(entry.Id or "")):lower()
									local pm = tostring(entry.PinModel or "")
									if txt:find("vouch", 1, true) and type(entry.Pin) == "table" and #entry.Pin == 3 then
										local kId = (pm:sub(1, 7) == "kaisen:") and pm:sub(8) or nil
										local triedExp = kId and vouchState.vouchTried[kId]
										if not triedExp or now >= triedExp then
											local p = Vector3.new(tonumber(entry.Pin[1]) or 0, tonumber(entry.Pin[2]) or 0, tonumber(entry.Pin[3]) or 0)
											bestId = kId
											bestPos = p
											bestD = (p - myHrp.Position).Magnitude
											bestLabel = tostring(entry.PinName or entry.Text or "Grade Vouch NPC")
											break
										end
									end
								end
							end
						end
					end
					local gradeNumMap = { ["Grade 4"] = 1, ["Grade 3"] = 2, ["Grade 2"] = 3, ["Semi-Grade 1"] = 4, ["Grade 1"] = 5, ["Special Grade"] = 6 }
					local minG = gradeNumMap[tostring(type(prm) == "table" and prm.Min or "")] or 4
					local world = Workspace:FindFirstChild("World")
					local ents = world and world:FindFirstChild("Entities")
					if ents then
						for _, m in ipairs(ents:GetChildren()) do
							if m:IsA("Model") and m:GetAttribute("Kaisen") ~= nil then
								local kId = tostring(m:GetAttribute("Kaisen"))
								local g = tonumber(m:GetAttribute("KaisenGrade")) or 0
								local st = tostring(m:GetAttribute("KaisenState") or "")
								local triedExp = vouchState.vouchTried[kId]
								if (bestId and kId == bestId) or (not bestPos and g >= minG and st ~= "dead" and st ~= "fight" and (not triedExp or now >= triedExp)) then
									local p = Movement.getModelPos(m)
									if p then
										local d = (p - myHrp.Position).Magnitude
										if (bestId and kId == bestId) or d < bestD then
											bestId, bestPos, bestD = kId, p, d
											bestLabel = tostring(m:GetAttribute("KaisenName") or bestLabel)
										end
									end
								end
							end
						end
					end
					if bestPos then
						dismountUnderneathIfNeeded(myChar, myHrp)
						if bestD > 9.5 then
							vouchState.arrivedAt = nil
							Movement.setFarmDriving(true)
							Movement.stepTowardPoint(myChar, myHrp, bestPos + Vector3.new(0, 2.0, 0), S.move.tweenSpeed, dt, 16)
							Automation.status = ("Seeking Grade vouch: %s (%dm)"):format(bestLabel, math.floor(bestD + 0.5))
							return
						elseif bestId then
							Movement.setFarmDriving(false)
							Automation.status = "Requesting Grade vouch..."
							vouchState.arrivedAt = vouchState.arrivedAt or now
							if now - vouchState.arrivedAt >= 0.6 then
								ClientCtx.SideQuests.askKaisen(bestId, function(choices, picked)
									for _, choice in ipairs(choices) do
										if choice.Option == "vouch" and not picked.vouch then return "vouch" end
									end
								end, function(picked)
									vouchState.arrivedAt = nil
									vouchState.vouchTried[bestId] = os.clock() + (picked.vouch and 300 or 60)
									if picked.vouch then
										vouchState.promoCheckedAt = 0
										vouchState.promoCache = nil
										missionState.phoneNote = nil
									end
								end)
							end
							return
						end
					end
				end
			else
				vouchState.promoCache = nil
			end
		end
		if not farmOn then
			dismountUnderneathIfNeeded(myChar, myHrp)
			Movement.setFarmDriving(false)
			stopChargingCe()
			Automation.status = "Idle"
			Automation.activeTask = "None"
			Automation.queueNote = "Auto Farm off"
			return
		end
		local usesCe = false
		for _, on in pairs(S.farm.skills) do usesCe = usesCe or on == true end
		if usesCe and LocalPlayer:GetAttribute("Energy") ~= "none" and getActivePickupCar() == nil then
			local curCe = tonumber(myChar:GetAttribute("CursedEnergy") or LocalPlayer:GetAttribute("CursedEnergy")) or 100
			local maxCe = math.max(tonumber(myChar:GetAttribute("MaxCursedEnergy") or LocalPlayer:GetAttribute("MaxCursedEnergy")) or 100, 1)
			local ceRatio = curCe / maxCe
			local yieldNow = Automation.shouldYieldToDefense(now)
			if yieldNow or ceRatio >= 0.78 then
				stopChargingCe()
				sustainState.chargeStartedAt = 0
			elseif (chargingCeNow or ceRatio < 0.22) and not Movement.isLocalInCombat(myChar) and now >= (sustainState.chargeBackoffTo or 0) then
				if not chargingCeNow or (sustainState.chargeStartedAt or 0) == 0 then
					sustainState.chargeStartedAt = now
					sustainState.chargeStartCe = curCe
				end
				local elapsed = now - sustainState.chargeStartedAt
				if (elapsed >= 3.5 and curCe <= (sustainState.chargeStartCe or 0) + 2) or elapsed >= 7.0 then
					stopChargingCe()
					sustainState.chargeStartedAt = 0
					sustainState.chargeBackoffTo = now + 22.0
				else
					chargingCeNow = true
					dismountUnderneathIfNeeded(myChar, myHrp)
					Movement.setFarmDriving(false)
					GameAdapter.setHoldAction("Charge", true)
					Automation.status = ("Charging Cursed Energy (%d%%)..."):format(math.floor(ceRatio * 100))
					return
				end
			else
				if chargingCeNow then
					stopChargingCe()
					sustainState.chargeStartedAt = 0
				end
			end
		end
		if ClientCtx.SideQuests.stepFood(myChar, myHrp, dt, now, not RaidHelper.isActive() and not isInActiveMission() and getActivePickupCar() == nil) then
			return
		end
		if RaidHelper.isActive() then
			local ours = S.farm.autoHeavenly
			if not ours then
				Movement.setFarmDriving(false)
				Automation.status = "Waiting until the raid is over"
				return
			end
			Automation.activeTask = "Raids"
			Automation.queueNote = "Sticky: Finishing active Raid"
			stepWaveRaids(myChar, myHrp, myHum, dt, now)
			return
		end
		if getActivePickupCar() ~= nil or isInActiveMission() then
			Automation.activeTask = "Phone Jobs"
			Automation.queueNote = "Sticky: Finishing active Phone Job"
			stepPhoneJobs(myChar, myHrp, dt, now, true)
			return
		end
		local heavenlyWait = nil
		if S.farm.autoHeavenly then
			local ranH, whyH = ClientCtx.SideQuests.stepHeavenly(myChar, myHrp, myHum, dt, now)
			if ranH then
				Automation.queueNote = "Direct: Heavenly Restriction"
				return
			end
			heavenlyWait = whyH
		end
		if not S.farm.enabled then
			local skippedDirect = { heavenlyWait }
			bossState.allDown = false
			if S.farm.autoBoss then
				local ranB, rsn, allDown = stepBossFarm(myChar, myHrp, dt, now)
				if ranB then
					Automation.queueNote = "Direct: Boss Farm"
					return
				elseif rsn then
					bossState.allDown = allDown == true
					skippedDirect[#skippedDirect + 1] = rsn
				end
			end
			if S.farm.autoPhoneJobs then
				if stepPhoneJobs(myChar, myHrp, dt, now, not S.farm.autoClanQuests) then
					Automation.queueNote = "Direct: Phone Jobs"
					return
				end
			end
			if S.farm.autoClanQuests then
				local ranQ, rsn = ClientCtx.SideQuests.step(myChar, myHrp, myHum, dt, now)
				if ranQ then
					Automation.queueNote = "Direct: Side Quests"
					return
				elseif rsn then
					skippedDirect[#skippedDirect + 1] = rsn
				end
			end
			if bossState.allDown and #skippedDirect == 1 and bossState.waitSafely(myChar, myHrp, dt, now) then
				Automation.activeTask = "Boss Farm"
				Automation.queueNote = "Direct: Boss Farm"
				return
			end
			local aggroFoe, aHrp, aHp, aMax = scanNearestEnemy(myChar, myHrp.Position, 85, "none", now)
			if aggroFoe and aHrp then
				Automation.activeTask = "Self-Defense"
				Automation.queueNote = (#skippedDirect > 0) and (skippedDirect[1] .. " -> Clearing nearby foe") or "Direct: Clearing nearby foe"
				engageEnemy(myChar, myHrp, aggroFoe, aHrp, aHp, aMax, dt, now)
				return
			end
			dismountUnderneathIfNeeded(myChar, myHrp)
			Movement.setFarmDriving(false)
			Automation.activeTask = "Idle"
			Automation.queueNote = (#skippedDirect > 0) and ("Direct: " .. table.concat(skippedDirect, " · ")) or "Direct farm waiting..."
			Automation.status = (#skippedDirect > 0) and ("Waiting (" .. skippedDirect[1] .. ")...") or "Waiting for next target..."
			return
		end
		local prioList = type(S.farm.priority) == "table" and S.farm.priority or { "Boss Farm", "Phone Jobs" }
		local skippedNotes = {}
		local phoneFallbackIndex = nil
		for idx = 1, 5 do
			local taskName = tostring(prioList[idx] or "None")
			if taskName ~= "None" and taskName ~= "" then
				local ran, skipReason = false, nil
				if taskName == "Boss Farm" then
					ran, skipReason = stepBossFarm(myChar, myHrp, dt, now)
				elseif taskName == "Phone Jobs" then
					ran, skipReason = stepPhoneJobs(myChar, myHrp, dt, now, false)
					if not ran then
						phoneFallbackIndex = phoneFallbackIndex or idx
					end
				elseif taskName == "Wanted Bounties" then
					ran, skipReason = ClientCtx.SideQuests.stepBounty(myChar, myHrp, myHum, dt, now)
				elseif taskName == "Side Quests" or taskName == "Clan & Quests" then
					ran, skipReason = ClientCtx.SideQuests.step(myChar, myHrp, myHum, dt, now)
				elseif taskName == "Cursed Grounds" then
					Automation.activeTask = "Cursed Grounds"
					ran, skipReason = stepCursedGrounds(myChar, myHrp, dt, now)
				elseif taskName == "Nearby Enemies" then
					local foe, fHrp, fHp, fMax = scanNearestEnemy(myChar, myHrp.Position, 750, "none", now)
					if foe and fHrp then
						Automation.activeTask = "Nearby Enemies"
						ran = engageEnemy(myChar, myHrp, foe, fHrp, fHp, fMax, dt, now)
					else
						skipReason = "No enemies nearby"
					end
				end
				if ran then
					if #skippedNotes > 0 then
						Automation.queueNote = ("%s -> P%d: %s"):format(skippedNotes[1], idx, taskName)
					else
						Automation.queueNote = ("P%d: %s"):format(idx, taskName)
					end
					return
				elseif skipReason then
					skippedNotes[#skippedNotes + 1] = skipReason
				end
			end
		end
		if phoneFallbackIndex ~= nil then
			if stepPhoneJobs(myChar, myHrp, dt, now, true) then
				Automation.queueNote = (#skippedNotes > 0)
					and ("%s -> P%d: Phone Jobs (Waiting)"):format(skippedNotes[1], phoneFallbackIndex)
					or ("P%d: Phone Jobs (Waiting)"):format(phoneFallbackIndex)
				return
			end
		end
		local aggroFoe, aHrp, aHp, aMax = scanNearestEnemy(myChar, myHrp.Position, 85, "none", now)
		if aggroFoe and aHrp then
			Automation.activeTask = "Self-Defense"
			Automation.queueNote = (#skippedNotes > 0) and (skippedNotes[1] .. " -> Clearing nearby foe") or "Clearing nearby foe"
			engageEnemy(myChar, myHrp, aggroFoe, aHrp, aHp, aMax, dt, now)
			return
		end
		dismountUnderneathIfNeeded(myChar, myHrp)
		Movement.setFarmDriving(false)
		Automation.activeTask = "Idle"
		Automation.queueNote = (#skippedNotes > 0) and table.concat(skippedNotes, " · ") or "Queue idle"
		Automation.status = (#skippedNotes > 0) and ("Waiting (" .. skippedNotes[1] .. ")...") or "Scanning for next activity target..."
	end))
end)() end
local Side = { status = "Idle", done = 0, xp = 0, startedAt = os.clock() }
ClientCtx.SideQuests = Side
do (function()
	local Movement = ClientCtx.Movement
	local kit      = ClientCtx.Automation.kit
	local TALK_REACH  = 6.0
	local LINE_SEC    = 0.45
	local SKIP_SEC    = 300
	local CLAN_AGAIN  = 95
	local CLAN_SEATS  = { Zenin = Vector3.new(942, 103, -665) }
	local StoryMod, ClansMod
	pcall(function() StoryMod = require(ReplicatedStorage.Titan.Story) end)
	pcall(function() ClansMod = require(ReplicatedStorage.Titan.Kaisen.Clans) end)
	local skipUntil  = {}
	local failures   = {}
	local busy       = false
	local nextTalkAt = 0
	local clanAt     = 0
	local arrivedAt  = nil
	local postIndex  = 1
	local lastTakeAt = 0
	local shopSince  = nil
	local function decode(attribute)
		local raw = LocalPlayer:GetAttribute(attribute)
		if type(raw) ~= "string" or raw == "" then return nil end
		local ok, value = pcall(HttpService.JSONDecode, HttpService, raw)
		return ok and type(value) == "table" and value or nil
	end
	do
		local function read()
			return tonumber(LocalPlayer:GetAttribute("Level")) or 1, tonumber(LocalPlayer:GetAttribute("Exp")) or 0,
				tonumber(LocalPlayer:GetAttribute("ExpNext")) or 0
		end
		local level, exp, need = read()
		local waiting = false
		local function changed()
			if waiting then return end
			waiting = true
			task.delay(0.2, function()
				waiting = false
				local newLevel, newExp, newNeed = read()
				local gained = newExp - exp + math.max(newLevel - level, 0) * need
				Side.xp = Side.xp + math.max(gained, 0)
				level, exp, need = newLevel, newExp, newNeed
			end)
		end
		regConn(LocalPlayer:GetAttributeChangedSignal("Exp"):Connect(changed))
		regConn(LocalPlayer:GetAttributeChangedSignal("Level"):Connect(changed))
	end
	function Side.xpPerHour()
		return Side.xp / math.max(os.clock() - Side.startedAt, 60) * 3600
	end
	local function findAction(nodes, start, extraChoices)
		local queue, seen = { { start, 1 } }, { [start] = true }
		while #queue > 0 do
			local name, depth = table.unpack(table.remove(queue, 1))
			local node = nodes[name]
			if type(node) == "table" then
				local act = node.Then
				if act == "follow" then return "accept", nil, depth end
				if act == "reward" then return "reward", nil, depth end
				if type(act) == "string" and act:sub(1, 6) == "quest:" then return "quest", act:sub(7), depth end
				local choices = {}
				for _, c in ipairs(name == start and extraChoices or {}) do choices[#choices + 1] = c end
				for _, c in ipairs(node.Choices or {}) do choices[#choices + 1] = c end
				for _, c in ipairs(choices) do
					if type(c.Go) == "string" and not seen[c.Go] then
						seen[c.Go] = true
						queue[#queue + 1] = { c.Go, depth + 1 }
					end
				end
			end
		end
		return nil
	end
	Side.findAction = findAction
	function Side.talk(who, onResult)
		local remote = kit.remote("StoryAct", "RemoteFunction")
		if busy or os.clock() < nextTalkAt or not remote then return false end
		busy = true
		regTask(task.spawn(function()
			local sent = false
			local ok, reply = pcall(remote.InvokeServer, remote, "talk", who)
			if ok and type(reply) == "table" and type(reply.node) == "string" then
				local person = StoryMod and StoryMod.People[who]
				local talk = person and StoryMod.Talks[person.Talk]
				local extra = type(reply.extra) == "table" and reply.extra or {}
				local nodes = table.clone(talk and talk.Nodes or {})
				for name, node in pairs(extra.nodes or {}) do nodes[name] = node end
				local verb, arg, lines = findAction(nodes, reply.node, extra.choices)
				if verb then
					task.wait(LINE_SEC * lines)
					if isAliveEpoch() and kit.running() then
						sent = pcall(remote.InvokeServer, remote, verb, arg and (who .. "|" .. arg) or who)
					end
				end
			end
			nextTalkAt = os.clock() + 1.2
			busy = false
			if onResult then onResult(sent) end
		end))
		return true
	end
	function Side.askKaisen(id, choose, onResult)
		local remote = kit.remote("KaisenTalk", "RemoteFunction")
		if busy or os.clock() < nextTalkAt or not remote then return false end
		busy = true
		regTask(task.spawn(function()
			local picked = {}
			local ok, reply = pcall(remote.InvokeServer, remote, "greet", id)
			for _ = 1, 4 do
				if not ok or type(reply) ~= "table" or type(reply.choices) ~= "table" then break end
				local option = choose(reply.choices, picked)
				if not option then break end
				picked[option] = true
				picked[#picked + 1] = option
				task.wait(LINE_SEC * math.max(#(reply.lines or {}), 1))
				if not isAliveEpoch() or not kit.running() then break end
				ok, reply = pcall(remote.InvokeServer, remote, "option", id, option)
			end
			nextTalkAt = os.clock() + 1.2
			busy = false
			if onResult then onResult(picked) end
		end))
		return true
	end
	local SETTLE_SEC = 0.6
	local reachedAt = nil
	local function goTo(myChar, myHrp, pos, reach, dt, label)
		local dist = (pos - myHrp.Position).Magnitude
		kit.dismount(myChar, myHrp)
		if dist <= reach then
			Movement.setFarmDriving(false)
			Movement.armSoftLanding(0.5)
			reachedAt = reachedAt or os.clock()
			return os.clock() - reachedAt >= SETTLE_SEC
		end
		reachedAt = nil
		Movement.setFarmDriving(true)
		Movement.stepTowardPoint(myChar, myHrp, pos + Vector3.new(0, 2.2, 0), S.move.tweenSpeed, dt, dist > 40 and 20 or 0)
		kit.setStatus(("%s (%dm)"):format(label, math.floor(dist + 0.5)))
		return false
	end
	Side.goTo = goTo
	local function kaisenModel(match)
		local world = Workspace:FindFirstChild("World")
		local entities = world and world:FindFirstChild("Entities")
		for _, m in ipairs(entities and entities:GetChildren() or {}) do
			if m:GetAttribute("Kaisen") ~= nil and match(m) then return m end
		end
		return nil
	end
	local function offerValue(who)
		local best = 0
		for _, quest in pairs(StoryMod.Quests) do
			if quest.Giver == who and type(quest.Reward) == "table" then
				best = math.max(best, (tonumber(quest.Reward.Exp) or 0) / math.max(#quest.Steps, 1))
			end
		end
		return best
	end
	local function pickOffer(offers, now)
		local bestWho, bestPos, bestValue = nil, nil, 0
		for _, who in ipairs(offers) do
			if now >= (skipUntil[who] or 0) then
				local pos = Movement.resolveStoryPersonPos(who)
				local value = pos and offerValue(who) or 0
				if value > bestValue then
					bestWho, bestPos, bestValue = who, pos, value
				end
			end
		end
		return bestWho, bestPos
	end
	local function stepOffer(myChar, myHrp, offers, dt, now)
		if not StoryMod then return false end
		local who, pos = pickOffer(offers, now)
		if not who then return false end
		local name = StoryMod.People[who] and StoryMod.People[who].Name or who
		if goTo(myChar, myHrp, pos, TALK_REACH, dt, "Quest from " .. name) then
			kit.setStatus("Taking the quest from " .. name)
			Side.talk(who, function(sent)
				failures[who] = sent and 0 or (failures[who] or 0) + 1
				skipUntil[who] = os.clock() + (sent and 20 or failures[who] >= 2 and SKIP_SEC or 5)
			end)
		end
		return true
	end
	local STUCK_SEC = 150
	local progress = { key = nil, since = 0 }
	local setAside = {}
	local lastTrackAt = 0
	local function pickQuest(quests, now)
		local hunt
		for _, quest in ipairs(quests) do
			if type(quest) == "table" and now >= (setAside[quest.id] or 0) then
				if quest.k ~= "hunt" then return quest, hunt end
				hunt = hunt or quest
			end
		end
		return nil, hunt
	end
	local function trackQuest(book, quest, now)
		local remote = kit.remote("StoryAct", "RemoteFunction")
		if book.t == quest.id or now - lastTrackAt < 3 or not remote then return end
		lastTrackAt = now
		regTask(task.spawn(function() pcall(remote.InvokeServer, remote, "track", quest.id) end))
	end
	local function stepQuest(myChar, myHrp, myHum, quest, dt, now)
		local counts = {}
		for _, row in ipairs(quest.rows or {}) do counts[#counts + 1] = tostring(row.Count) end
		local key = ("%s:%s:%s"):format(quest.id, tostring(quest.s), table.concat(counts, ","))
		if progress.key ~= key then
			if progress.key and progress.key:match("^[^:]+") ~= quest.id then Side.done = Side.done + 1 end
			progress.key, progress.since = key, now
		elseif now - progress.since > STUCK_SEC then
			setAside[quest.id] = now + SKIP_SEC
			progress.key = nil
			ClientCtx.notify("Quest Set Aside", ("No progress on %s, trying something else."):format(tostring(quest.ti)), 4)
			return true
		end
		if not kit.stepStory(myChar, myHrp, myHum, dt, now, quest.id) then
			kit.setStatus("Waiting on " .. tostring(quest.ti))
		end
		return true
	end
	local function clanPosts(clan)
		local posts = { CLAN_SEATS[clan] }
		for _, stop in ipairs(ClansMod.Stops[clan] or {}) do
			posts[#posts + 1] = Vector3.new(stop.At[1], 110, stop.At[2])
		end
		return posts
	end
	local function chooseWork(choices, picked)
		local function first(pattern)
			for _, choice in ipairs(choices) do
				local option = tostring(choice.Option)
				if option:find(pattern) and not picked[option] then return option end
			end
		end
		return first(":take$") or first("^zo_") or first("^cw_work$")
	end
	local function stepClanOffer(myChar, myHrp, dt, now)
		if now < clanAt then return false end
		local clan = LocalPlayer:GetAttribute("Clan")
		if not (ClansMod and ClansMod.Data[clan]) then return false end
		local giver = kaisenModel(function(m)
			local state = m:GetAttribute("KaisenState")
			return m:GetAttribute("KaisenClan") == clan and state ~= "fight" and state ~= "dead"
				and now >= (skipUntil[m:GetAttribute("Kaisen")] or 0)
		end)
		if giver then
			arrivedAt = nil
			if goTo(myChar, myHrp, giver:GetPivot().Position, TALK_REACH, dt, "Asking the clan for work") then
				kit.setStatus("Asking the clan for work")
				local id = giver:GetAttribute("Kaisen")
				Side.askKaisen(id, chooseWork, function(picked)
					local took = false
					for _, option in ipairs(picked) do took = took or option:find(":take$") ~= nil end
					if not took then
						skipUntil[id] = os.clock() + CLAN_AGAIN
						clanAt = os.clock() + CLAN_AGAIN / 3
					end
				end)
			end
			return true
		end
		local posts = clanPosts(clan)
		local post = posts[postIndex]
		if not post then
			postIndex, clanAt = 1, now + CLAN_AGAIN
			return false
		end
		if goTo(myChar, myHrp, post, 60, dt, "Looking for the clan") then
			arrivedAt = arrivedAt or now
			kit.setStatus("Looking for someone from the clan")
			if now - arrivedAt > 6 then
				arrivedAt, postIndex = nil, postIndex + 1
			end
		end
		return true
	end
	local CLAN_STUCK_SEC = 120
	local clanProgress = { key = nil, since = 0 }
	local function chooseClanTalk(choices, picked)
		local giveUp = clanProgress.stuck
		for _, choice in ipairs(choices) do
			local option = tostring(choice.Option)
			if option:find("^cw_") and option ~= "cw_work" and not picked[option]
				and (option:find("drop") ~= nil) == (giveUp == true)
			then
				return option
			end
		end
	end
	local function stepClanJob(myChar, myHrp, job, dt, now)
		local title = tostring(job.Title or "Clan work")
		local key = tostring(job.Id) .. tostring(job.State) .. tostring(LocalPlayer:GetAttribute("ClanJob"))
		if clanProgress.key ~= key then
			clanProgress.key, clanProgress.since, clanProgress.stuck = key, now, nil
		elseif now - clanProgress.since > CLAN_STUCK_SEC then
			clanProgress.stuck = true
			if job.PinKaisen then
				local person = kaisenModel(function(m) return m:GetAttribute("Kaisen") == job.PinKaisen end)
				local pin = type(job.Pin) == "table" and #job.Pin == 3 and Vector3.new(job.Pin[1], job.Pin[2], job.Pin[3]) or nil
				local pos = (person and person:GetPivot().Position) or pin
				if pos then
					if goTo(myChar, myHrp, pos, person and TALK_REACH or 12, dt, "Dropping stuck clan work") and person then
						kit.setStatus("Dropping stuck clan work: " .. title)
						Side.askKaisen(job.PinKaisen, chooseClanTalk)
					end
					return true
				end
			end
			return false, "Clan work is stuck: " .. title
		end
		kit.setSpare(tostring(LocalPlayer:GetAttribute("ClanJob")):find('"scouts', 1, true) ~= nil)
		local things = Workspace:FindFirstChild("ClanWork")
		local thing = things and job.Item and things:FindFirstChild(job.Item)
		if thing and thing:GetAttribute("ClanWorkOwner") == LocalPlayer.UserId then
			if goTo(myChar, myHrp, thing:GetPivot().Position, TALK_REACH, dt, title) and now - lastTakeAt > 1.5 then
				lastTakeAt = now
				local remote = kit.remote("ClanWork", "RemoteEvent")
				if remote then pcall(remote.FireServer, remote, "take", thing:GetAttribute("ClanWork")) end
				kit.setStatus("Picking it up")
			end
			return true
		end
		local pin = type(job.Pin) == "table" and #job.Pin == 3 and Vector3.new(job.Pin[1], job.Pin[2], job.Pin[3]) or nil
		local trail = decode("ClanJobTrail")
		local mark = trail and type(trail.marks) == "table" and trail.marks[#trail.marks]
		if mark and job.PinKind ~= "talk" and job.PinKind ~= "curse" then pin = Vector3.new(mark[1], mark[2], mark[3]) end
		if not pin then
			kit.setStatus(title .. ": no place given yet")
			return true
		end
		if job.PinKaisen then
			local person = kaisenModel(function(m) return m:GetAttribute("Kaisen") == job.PinKaisen end)
			local pos = person and person:GetPivot().Position or pin
			if job.PinKind == "talk" then
				if goTo(myChar, myHrp, pos, person and TALK_REACH or 12, dt, title) and person then
					kit.setStatus("Talking to " .. tostring(job.PinName))
					Side.askKaisen(job.PinKaisen, chooseClanTalk)
				end
				return true
			end
		end
		if (pin - myHrp.Position).Magnitude <= 70 then
			local foe, root, hp, maxHp = kit.scan(myChar, pin, 60, "none", now)
			if foe then return kit.engage(myChar, myHrp, foe, root, hp, maxHp, dt, now) end
		end
		if goTo(myChar, myHrp, pin, 8, dt, title) then
			kit.sense(now)
			kit.setStatus(title .. ": waiting")
		end
		return true
	end
	local BROKER = Vector3.new(415, 16.5, -2495.5)
	local brokerTalk = nil
	local promptScanAt, nearPrompt = 0, nil
	do
		local remote = kit.remote("Standing", "RemoteEvent")
		if remote then
			regConn(remote.OnClientEvent:Connect(function(kind, talk)
				if kind == "Talk" and type(talk) == "table" and talk.Name == "Kagemura" then brokerTalk = talk end
			end))
		end
	end
	local function promptNear(pos, radius, now)
		if now < promptScanAt and nearPrompt and nearPrompt.Parent then return nearPrompt end
		if now < promptScanAt then return nil end
		promptScanAt, nearPrompt = now + 0.5, nil
		for _, part in ipairs(Workspace:GetPartBoundsInRadius(pos, radius)) do
			for _, d in ipairs(part:GetDescendants()) do
				if d:IsA("ProximityPrompt") and d.Enabled then nearPrompt = d return d end
			end
		end
		return nil
	end
	local function askBroker(myChar, myHrp, dt, now, label)
		if not goTo(myChar, myHrp, BROKER, 5, dt, label) or busy or now < nextTalkAt then return end
		local prompt
		for _, vendor in ipairs(CollectionService:GetTagged("BM_Vendor")) do
			if vendor:GetAttribute("Name") == "Kagemura" then prompt = vendor:FindFirstChild("StandingTalk", true) end
		end
		if not prompt then return end
		kit.setStatus(label)
		busy, brokerTalk = true, nil
		Side.holdDialogue = true
		kit.prompt(prompt, now)
		regTask(task.spawn(function()
			local waited = os.clock()
			while not brokerTalk and os.clock() - waited < 4 do task.wait(0.1) end
			local talk = brokerTalk
			local remote = kit.remote("Standing", "RemoteEvent")
			for _, want in ipairs({ "It's done.", "Got any work?" }) do
				for _, choice in ipairs(talk and type(talk.Choices) == "table" and talk.Choices or {}) do
					if choice.Word == want and remote then
						task.wait(LINE_SEC * math.max(#(talk.Lines or {}), 1))
						pcall(remote.FireServer, remote, "Pick", tostring(talk.Id), tostring(choice.Key))
						task.wait(1.5)
						talk = nil
						break
					end
				end
				if not talk then break end
			end
			nextTalkAt = os.clock() + 2
			Side.holdDialogue = false
			busy = false
		end))
	end
	local function chooseErrand(choices, picked)
		for _, choice in ipairs(choices) do
			local option = tostring(choice.Option)
			local text = tostring(choice.Word or choice.Text or choice.Ask or "")
			if not picked[option] and (text:find("Kagemura", 1, true) or text:find("Pay it yourself", 1, true)) then return option end
		end
	end
	local function stepBrokerJob(myChar, myHrp, dt, now)
		local job = decode("UnderworldJob")
		if not job or job.State == "over" then
			askBroker(myChar, myHrp, dt, now, "Getting work from Kagemura")
			return true
		end
		local title = tostring(job.Title or "Kagemura's job")
		local person = job.PinKaisen and kaisenModel(function(m) return m:GetAttribute("Kaisen") == job.PinKaisen end)
		local pin = person and person:GetPivot().Position
			or type(job.Pin) == "table" and #job.Pin == 3 and Vector3.new(job.Pin[1], job.Pin[2], job.Pin[3]) or nil
		if not pin or (pin - BROKER).Magnitude < 25 then
			askBroker(myChar, myHrp, dt, now, "Reporting to Kagemura")
			return true
		end
		if person and job.Kind == "hit" then
			local root, hum = person:FindFirstChild("HumanoidRootPart"), person:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 then return kit.engage(myChar, myHrp, person, root, hum.Health, hum.MaxHealth, dt, now) end
		end
		if job.PinKaisen then
			if goTo(myChar, myHrp, pin, person and TALK_REACH or 12, dt, title) and person then
				kit.setStatus("Talking to " .. tostring(job.PinName))
				Side.askKaisen(job.PinKaisen, chooseErrand)
			end
			return true
		end
		if (pin - myHrp.Position).Magnitude <= 70 then
			local foe, root, hp, maxHp = kit.scan(myChar, pin, 60, "none", now)
			if foe then return kit.engage(myChar, myHrp, foe, root, hp, maxHp, dt, now) end
		end
		if goTo(myChar, myHrp, pin, 6, dt, title) then
			local prompt = promptNear(pin, 14, now)
			if prompt then kit.prompt(prompt, now) end
			kit.setStatus(title .. (prompt and ": taking it" or ": waiting"))
		end
		return true
	end
	local REST_BELOW, REST_UNTIL = 0.45, 0.85
	local resting, lastBandageAt = false, 0
	local function rest(myChar, myHrp, ratio, now)
		kit.dismount(myChar, myHrp)
		Movement.setFarmDriving(false)
		local remote = kit.remote("Bandaging", "RemoteEvent")
		if remote and now - lastBandageAt >= 8 then
			lastBandageAt = now
			pcall(remote.FireServer, remote, "start")
		end
		kit.setStatus(("Resting (%d%% HP)"):format(math.floor(ratio * 100 + 0.5)))
	end
	local function stepRest(myChar, myHrp, myHum, now)
		local ratio = myHum.Health / math.max(myHum.MaxHealth, 1)
		resting = not Movement.isLocalInCombat(myChar) and ratio < (resting and REST_UNTIL or REST_BELOW)
		if resting then rest(myChar, myHrp, ratio, now) end
		return resting
	end
	local FoodMod
	pcall(function() FoodMod = require(ReplicatedStorage.Titan.Food) end)
	local HUNGRY      = 35
	local BUY_COUNT   = 5
	local eatAt       = 0
	local bagEmpty    = false
	local eating      = false
	local buyingAt    = nil
	local function eatFromBag()
		local remote = kit.remote("UseItem", "RemoteFunction")
		if not remote or eating then return end
		eating = true
		regTask(task.spawn(function()
			local ids = { "onigiri" }
			for id in pairs(FoodMod and FoodMod.Dishes or {}) do
				if id ~= "onigiri" then ids[#ids + 1] = id end
			end
			local ate, blocked = false, false
			for _, id in ipairs(ids) do
				local ok, used, why = pcall(remote.InvokeServer, remote, id)
				if ok and used == true then ate = true break end
				if ok and why ~= "none" then blocked = true break end
				task.wait(0.15)
			end
			bagEmpty = not ate and not blocked
			eating = false
		end))
	end
	local function nearestShop(pos)
		local pins = ReplicatedStorage:FindFirstChild("FoodShopPins")
		local best, bestPos, bestDist = nil, nil, math.huge
		for shop, at in pairs(pins and pins:GetAttributes() or {}) do
			if typeof(at) == "Vector3" and os.clock() >= (skipUntil["food:" .. shop] or 0) and (at - pos).Magnitude < bestDist then
				best, bestPos, bestDist = shop, at, (at - pos).Magnitude
			end
		end
		return best, bestPos
	end
	function Side.stepFood(myChar, myHrp, dt, now, free)
		if (tonumber(LocalPlayer:GetAttribute("Hunger")) or 100) >= HUNGRY then return false end
		if Movement.isLocalInCombat(myChar) then return false end
		if now >= eatAt then
			eatAt = now + 45
			eatFromBag()
		end
		if busy and buyingAt and now - buyingAt < 5 then return true end
		if not (bagEmpty and free and S.farm.autoFood) or eating or busy then return false end
		if (tonumber(LocalPlayer:GetAttribute("Yen")) or 0) < BUY_COUNT * 50 then return false end
		local shop, pin = nearestShop(myHrp.Position)
		if not shop then return false end
		local keeper
		for _, m in ipairs(CollectionService:GetTagged("FoodShop_Keeper")) do
			if m:GetAttribute("Shop") == shop and m:IsDescendantOf(Workspace) then keeper = m end
		end
		if not keeper then
			if goTo(myChar, myHrp, pin, 18, dt, "Getting food") then
				shopSince = shopSince or now
				if now - shopSince > 8 then
					shopSince = nil
					skipUntil["food:" .. shop] = now + SKIP_SEC
				end
			end
			return true
		end
		shopSince = nil
		local counter = keeper:GetPivot()
		if goTo(myChar, myHrp, counter.Position + counter.LookVector * 5, 4, dt, "Getting food") then
			local remote = kit.remote("FoodShop", "RemoteFunction")
			if not remote then return false end
			kit.setStatus("Buying food")
			busy, buyingAt = true, now
			regTask(task.spawn(function()
				task.wait(1.5)
				local ok, reply = pcall(remote.InvokeServer, remote, "buy", shop, "onigiri", BUY_COUNT)
				if ok and type(reply) == "table" and reply.Ok then
					bagEmpty, eatAt = false, 0
				else
					skipUntil["food:" .. shop] = os.clock() + 30
				end
				busy = false
			end))
		end
		return true
	end
	local ESCAPE_HP    = 0.35
	local BOSS_NEAR    = 70
	local BOSS_BACKOFF = 120
	local refuge, refugeUntil = nil, 0
	local function worldBossNear(pos)
		for _, m in ipairs(CollectionService:GetTagged("Boss")) do
			if m:IsA("Model") and m:IsDescendantOf(Workspace) and m:GetAttribute("ChallengeBoss") ~= nil and m:GetAttribute("Died") ~= true
				and (m:GetPivot().Position - pos).Magnitude <= BOSS_NEAR
			then
				return true
			end
		end
		return false
	end
	local function findRefuge(pos)
		local best, bestDist = nil, math.huge
		local places = ReplicatedStorage.Titan:FindFirstChild("NegativityState")
		for _, place in ipairs(places and places:GetChildren() or {}) do
			local anchor = place:GetAttribute("Anchor")
			if place:GetAttribute("Site") == "overworld" and place:GetAttribute("Kind") ~= "safe"
				and (tonumber(place:GetAttribute("Level")) or 1) < 0.35 and typeof(anchor) == "Vector3"
				and math.abs(anchor.X) < 4000 and math.abs(anchor.Z) < 4000 and anchor.Y > 0 and anchor.Y < 200
			then
				local dist = (anchor - pos).Magnitude
				if dist > 450 and dist < bestDist then best, bestDist = anchor, dist end
			end
		end
		return best
	end
	local function stepEscape(myChar, myHrp, myHum, dt, now)
		local ratio = myHum.Health / math.max(myHum.MaxHealth, 1)
		if not refuge and Movement.isLocalInCombat(myChar) then
			local boss = worldBossNear(myHrp.Position)
			if (boss and ratio < 0.8) or ratio < ESCAPE_HP then
				refuge, refugeUntil = findRefuge(myHrp.Position), now + 45
				if boss and progress.key then setAside[progress.key:match("^[^:]+")] = now + BOSS_BACKOFF end
			end
		end
		if not refuge then return false end
		if ratio >= REST_UNTIL or now > refugeUntil then
			refuge = nil
			return false
		end
		if goTo(myChar, myHrp, refuge, 30, dt, "Getting away") then rest(myChar, myHrp, ratio, now) end
		return true
	end
	local JOURNAL_EVERY = 20
	local CLAIM_EVERY   = 600
	local journal = { entries = {}, askedAt = -math.huge, claimedAt = -math.huge }
	do
		local remote = kit.remote("Journal", "RemoteEvent")
		if remote then
			regConn(remote.OnClientEvent:Connect(function(kind, payload)
				if kind ~= "list" or type(payload) ~= "string" then return end
				local ok, data = pcall(HttpService.JSONDecode, HttpService, payload)
				if not ok or type(data) ~= "table" then return end
				journal.entries = type(data.Entries) == "table" and data.Entries or {}
				local ready = type(data.Codex) == "table" and tonumber(data.Codex.ReadyExp) or 0
				if ready > 0 and kit.running() and os.clock() - journal.claimedAt > 5 then
					journal.claimedAt = os.clock()
					pcall(remote.FireServer, remote, "claimall")
				end
			end))
		end
	end
	local function askJournal(now, every)
		local remote = kit.remote("Journal", "RemoteEvent")
		if not remote or now - journal.askedAt < every then return end
		journal.askedAt = now
		pcall(remote.FireServer, remote, "open")
		task.delay(1.5, function() pcall(remote.FireServer, remote, "close") end)
	end
	local HEAVENLY_GATES = { 25, 30, 35, 40 }
	local ACT_EVERY      = 6
	local actAt          = -math.huge
	Side.lastChapter     = 4
	local function pressJournal(now)
		askJournal(now, ACT_EVERY)
		if now - actAt < ACT_EVERY then return false end
		for _, entry in ipairs(journal.entries) do
			local act = type(entry) == "table" and entry.Act
			local chapter = act and tonumber(tostring(entry.Id):match("awk([1-4])$"))
			if type(act) == "table" and type(act.Verb) == "string" and chapter and chapter <= Side.lastChapter then
				local remote = kit.remote("Journal", "RemoteEvent")
				if not remote then return false end
				actAt = now
				pcall(remote.FireServer, remote, "act", act.Verb, entry.Id)
				journal.entries = {}
				return true
			end
		end
		return false
	end
	function Side.stepHeavenly(myChar, myHrp, myHum, dt, now)
		if LocalPlayer:GetAttribute("Awakened") == true then
			local toggle = ClientCtx.Toggles.FarmAutoHeavenly
			if toggle then toggle:SetValue(false) end
			ClientCtx.notify("Heavenly Restriction", "It's complete.", 6)
			return false, "Heavenly Restriction complete"
		end
		if LocalPlayer:GetAttribute("Path") ~= "Maki" then return false, "Heavenly Restriction needs the Maki path" end
		if kit.holding(now) then
			Movement.setFarmDriving(false)
			return true
		end
		kit.setTask("Heavenly Restriction")
		if LocalPlayer:GetAttribute("InBossFight") == nil
			and (stepEscape(myChar, myHrp, myHum, dt, now) or stepRest(myChar, myHrp, myHum, now))
		then
			return true
		end
		if busy then return true end
		local book = decode("QuestBook") or {}
		for _, quest in ipairs(book.q or {}) do
			local chapter = type(quest) == "table" and tonumber(tostring(quest.id):match("^awk([1-4])$"))
			if chapter and chapter <= Side.lastChapter then
				if quest.k == "report" then
					Movement.setFarmDriving(false)
					kit.setStatus("Sending word to the Zen'in")
					pressJournal(now)
					return true
				end
				trackQuest(book, quest, now)
				local ran, why = kit.stepStory(myChar, myHrp, myHum, dt, now, quest.id)
				if not ran then kit.setStatus(why or ("Waiting on " .. tostring(quest.ti))) end
				return true
			end
		end
		Movement.setFarmDriving(false)
		if pressJournal(now) then
			kit.setStatus("Taking the next chapter")
			return true
		end
		local level = tonumber(LocalPlayer:GetAttribute("Level")) or 1
		if level < HEAVENLY_GATES[1] then return false, "Heavenly Restriction starts at level 25" end
		return false, level < HEAVENLY_GATES[4] and "The next Heavenly Restriction chapter needs a higher level (30, 35, 40)"
			or "Waiting for the next Heavenly Restriction chapter"
	end
	local BountyMod
	pcall(function() BountyMod = require(ReplicatedStorage.Titan.Bounty) end)
	local NOTICEBOARD = Vector3.new(134.5, 0.2, 1177.5)
	local LOST_SEC    = 60
	local searchingSince = nil
	function Side.stepBounty(myChar, myHrp, myHum, dt, now)
		local ok, board = pcall(function() return BountyMod.Board() end)
		if not ok or type(board) ~= "table" then return false, "No bounty board" end
		local taken = "," .. tostring(LocalPlayer:GetAttribute("BountiesTaken") or "") .. ","
		local row, held
		for _, r in ipairs(board) do
			if r.kind == "npc" and type(r.key) == "string" and now >= (skipUntil[r.key] or 0) then
				local mine = taken:find("," .. r.key .. ",", 1, true) ~= nil
				if not row or (mine and not held) or (mine == held and (r.amount or 0) > (row.amount or 0)) then
					row, held = r, mine
				end
			end
		end
		if not row then return false, "No NPC bounty" end
		kit.setTask("Wanted Bounties")
		if stepEscape(myChar, myHrp, myHum, dt, now) or stepRest(myChar, myHrp, myHum, now) then return true end
		local name = tostring(row.name or "the target")
		if not held then
			if goTo(myChar, myHrp, NOTICEBOARD, 8, dt, "Going to the noticeboard") and not busy then
				kit.setStatus("Taking the poster of " .. name)
				local remote = kit.remote("BountyTake", "RemoteFunction")
				if not remote then return false, "No bounty remote" end
				busy = true
				regTask(task.spawn(function()
					local sent, reply = pcall(remote.InvokeServer, remote, "take", row.key)
					if not (sent and type(reply) == "table" and reply.ok) then skipUntil[row.key] = os.clock() + SKIP_SEC end
					task.wait(1)
					busy = false
				end))
			end
			return true
		end
		local target = kaisenModel(function(m)
			return tostring(m:GetAttribute("Kaisen")) == tostring(row.soulId) and m:GetAttribute("KaisenState") ~= "dead"
		end)
		local root = target and target:FindFirstChild("HumanoidRootPart")
		local hum = target and target:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then
			searchingSince = nil
			return kit.engage(myChar, myHrp, target, root, hum.Health, hum.MaxHealth, dt, now)
		end
		askJournal(now, JOURNAL_EVERY)
		searchingSince = searchingSince or now
		if now - searchingSince > LOST_SEC then
			searchingSince = nil
			skipUntil[row.key] = now + SKIP_SEC
			return false, "Lost track of " .. name
		end
		for _, entry in ipairs(journal.entries) do
			if entry.Id == "bounty:taken:" .. row.key and type(entry.At) == "table" then
				if goTo(myChar, myHrp, Vector3.new(entry.At[1], entry.At[2], entry.At[3]), 15, dt, "Tracking " .. name) then
					kit.setStatus("Looking around for " .. name)
				end
				return true
			end
		end
		kit.setStatus("Waiting for a lead on " .. name)
		return true
	end
	function Side.step(myChar, myHrp, myHum, dt, now)
		if kit.holding(now) then
			Movement.setFarmDriving(false)
			return true
		end
		kit.setTask("Side Quests")
		if stepEscape(myChar, myHrp, myHum, dt, now) or stepRest(myChar, myHrp, myHum, now) then return true end
		local job = decode("ClanJob")
		if job and job.State ~= "over" then
			local ran, reason = stepClanJob(myChar, myHrp, job, dt, now)
			if ran then return true end
			kit.setSpare(false)
			return false, reason
		end
		kit.setSpare(false)
		if busy then return true end
		askJournal(now, CLAIM_EVERY)
		local book = decode("QuestBook") or {}
		local quest, hunt = pickQuest(book.q or {}, now)
		if quest then
			trackQuest(book, quest, now)
			return stepQuest(myChar, myHrp, myHum, quest, dt, now)
		end
		if stepOffer(myChar, myHrp, book.o or {}, dt, now) then return true end
		if S.farm.rerollFarm and #(book.o or {}) == 0 and LocalPlayer:GetAttribute("Job") == "killer"
			and tostring(LocalPlayer:GetAttribute("UWRankNext")):find("(0 of", 1, true) then
			return stepBrokerJob(myChar, myHrp, dt, now)
		end
		if not S.farm.rerollFarm and Side.stepBounty(myChar, myHrp, myHum, dt, now) then return true end
		kit.setTask("Side Quests")
		if hunt then
			trackQuest(book, hunt, now)
			return kit.stepStory(myChar, myHrp, myHum, dt, now, hunt.id)
		end
		if not S.farm.rerollFarm and stepClanOffer(myChar, myHrp, dt, now) then return true end
		return false, "No side quest on offer"
	end
end)() end
do
	local branding = {
		asset = "assets/fluffy-logo-ui.png",
		url   = "https://raw.githubusercontent.com/bevankeren/eldforge/refs/heads/main/assets/fluffy-logo-ui.png",
		cache = "ClientBrandLogo-a15c144f340e.png",
		bytes = 49117,
		state = "UNRESOLVED",
	}
	ClientCtx.Branding = branding
	ClientCtx.AccentHex = "E8799B"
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
do (function()
	_G.__ClientPreUIId = type(getthreadidentity) == "function" and getthreadidentity() or -1
	if type(setthreadidentity) == "function" then
		pcall(setthreadidentity, 8)
	end
	_G.__ClientUIErr = nil
	if not isAliveEpoch() then return end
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
		local Assist    = ClientCtx.Assist
		local notify       = ClientCtx.notify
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
		local failedParts = {}
		local function section(name, build)
			ClientCtx.elevateThread()
			local ok, err = xpcall(build, function(e)
				return debug and debug.traceback and debug.traceback(tostring(e), 2) or tostring(e)
			end)
			if ok then return end
			failedParts[#failedParts + 1] = name
			warn("[Fluffy Calamity UI ERROR] " .. name .. ": " .. tostring(err))
			pcall(function() ClientCtx.Diag.error("menu: " .. name, err) end)
		end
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
		section("Combat", function()
			local gbParry = tabCombat:AddGroupbox({
				Side        = "Left",
				Name        = "Auto Parry",
				IconName    = "shield",
			})
			local gbGunAim = tabCombat:AddGroupbox({
				Side        = "Left",
				Name        = "Gun Auto Aim",
				IconName    = "crosshair",
			})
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
		section("Automation", function()
			local PRIORITY_OPTIONS = {
				"Boss Farm",
				"Phone Jobs",
				"Wanted Bounties",
				"Side Quests",
				"Cursed Grounds",
				"Nearby Enemies",
				"None",
			}
			local subQueue = modAuto:AddSubTab("Priority Queue", "list-ordered", "Run selected farms in order")
			local gbQueue = subQueue:AddGroupbox({
				Side        = "Left",
				Name        = "Auto Farm & Order",
				IconName    = "flame",
			})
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
			section("Boss Farm", function()
			local subBoss = modAuto:AddSubTab("Boss Farm", "skull", "Boss farming and server timers")
			local gbBossCfg = subBoss:AddGroupbox({
				Side        = "Left",
				Name        = "Boss Selection",
				IconName    = "target",
			})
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
			local bossNames = {
				"Choso", "Naoya Zenin", "Hanami", "Jogo", "Toji Fushiguro", "Mei Mei", "Maki Zen'in", "Hiromi Higuruma",
				"Megumi Fushiguro", "Yuta Okkotsu", "Ryomen Sukuna", "Satoru Gojo",
			}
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
			ClientCtx.Toggles.FarmAutoHeavenly = gbJobsCfg:AddToggle("FarmAutoHeavenly", {
				Text    = "Auto Heavenly Restriction",
				Default = false,
				Tooltip = "Plays all 4 Half a Restriction chapters. Maki path, level 25 to 40. Ends with the Ton Room and Naoya, so fill your stats first. When it's done your cursed energy is gone for good.",
				Callback = function(v)
					S.farm.autoHeavenly = v
					if not v then syncFarmStopCleanup() end
				end,
			})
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
			end)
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
				Default = false,
				Tooltip = "Hides your username on the menu.",
				Callback = function(v) applyHideName(v) end,
			})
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
					if Automation then
						setLbl(ui.lblFarmStatus, "Status: " .. tostring(Automation.status or "Idle"))
						setLbl(ui.lblQueueNote, "Queue: " .. tostring(Automation.queueNote or "Idle"))
						setLbl(ui.lblJobStatus, tostring(Automation.jobSummary or "No active job"))
						local side = ClientCtx.SideQuests
						setLbl(ui.lblXpRate, ("XP: %d earned · %dk per hour · %d quests"):format(side.xp, math.floor(side.xpPerHour() / 1000 + 0.5), side.done))
						local ast = Automation.stats
						setLbl(ui.lblFarmStats, ("Session: %d Kills · %d Jobs · %d Loot · %d Pts"):format(
							ast.kills or 0, ast.missions or 0, ast.loots or 0, ast.statsSpent or 0
						))
					end
					if Movement and type(Movement.getBossStatuses) == "function" then
						task.spawn(pcall, Movement.getBossStatuses, false)
						ClientCtx.elevateThread()
						setLbl(ui.lblBossTimers, tostring(Movement.bossSummary or "Checking timers..."))
						setLbl(ui.lblBossBoard, tostring(Movement.bossDetailLines or "Scanning..."))
					end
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
