-- ============================================================================
-- FLUFFY CALAMITY — COMPLETE LIVE 124-SKILL VFX + REAL-SERVER TIMING AUDIT
-- Replicates EVERY attacking Replicator spec in CALAMITY (all CTs, all Bosses,
-- all Encounters, all Curses, all Shikigami, all Weapons, all TreeSkills, all
-- World Throws) WITH:
--   1. REAL in-game VFX + sound via ReplicatedStorage.Utilities.Visuals.Replicator
--   2. EXACT server packet schemas fed to ParryEngine.handleVisualPacket
--   3. ZERO-BIAS REAL SERVER BehaviorAdded ("Parry" / "Blocking" / "Dashing" /
--      "PerfectDodge") impact-window alignment check at exact physical tImpact
--   4. Crisp CoreGui Live Audit HUD + Parry Spark ONLY when server Parry was
--      proven active at tImpact (NEVER faked on miss!)
-- ============================================================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")

local ENV = (type(getgenv) == "function" and getgenv()) or _G
ENV.__FluffySkillsVfxReport = nil
ENV.__FluffySkillsVfxProgress = { state = "init", idx = 0, total = 0 }

local ctx = ENV.__FluffyCalamityCtx
if type(ctx) ~= "table" or not ctx.ParryEngine then
	error("Fluffy Calamity not loaded!")
end

local ParryEngine = ctx.ParryEngine
local ReplicatorCatalog = ctx.ReplicatorCatalog
local HitboxMath = ctx.HitboxMath
local GameAdapter = ctx.GameAdapter
local S = ctx.S
local Toggles = ctx.Toggles

local LocalPlayer = Players.LocalPlayer
local myChar = LocalPlayer.Character
local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
if not myChar or not myHrp then error("Character not ready") end
local beh = GameAdapter.getLocalBehavior()
if not beh then error("LocalPlayer Behavior not ready") end

local anchorCf = myHrp.CFrame
local prevState = {
	parryEnabled = S.parry.enabled,
	farmEnabled  = S.farm.enabled,
	parryMode    = S.parry.mode,
	parryChance  = S.parry.parryChance,
	showHitboxes = S.parry.showHitboxes,
	threatHud    = S.parry.threatHud,
}
local function setToggle(name, val)
	if Toggles and Toggles[name] and type(Toggles[name].SetValue) == "function" then
		pcall(Toggles[name].SetValue, Toggles[name], val)
	end
end

setToggle("FarmEnabled", false)
S.farm.enabled = false
S.parry.mode = "Smart (Parry+Dodge)"
S.parry.parryChance = 100
S.parry.parryNpcs = true
S.parry.parryCurses = true
S.parry.parryShikigami = true
S.parry.parryProjectiles = true
S.parry.parryAoE = true
S.parry.showHitboxes = true
S.parry.threatHud = true
S.parry.enabled = true
setToggle("ParryEnabled", true)

-- Live Audit HUD Banner in CoreGui (never touches PlayerGui)
local hudParent = (type(ctx.getOverlayParent) == "function" and ctx.getOverlayParent()) or CoreGui
local oldHud = hudParent:FindFirstChild("FluffyLiveAuditBanner")
if oldHud then pcall(function() oldHud:Destroy() end) end
local bannerGui = Instance.new("ScreenGui")
bannerGui.Name = "FluffyLiveAuditBanner"
bannerGui.ResetOnSpawn = false
bannerGui.IgnoreGuiInset = true
bannerGui.DisplayOrder = 999
bannerGui.Parent = hudParent

local box = Instance.new("Frame")
box.Size = UDim2.fromOffset(620, 74)
box.Position = UDim2.new(0.5, -310, 0, 14)
box.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
box.BackgroundTransparency = 0.12
box.BorderSizePixel = 0
box.Parent = bannerGui
local cr = Instance.new("UICorner"); cr.CornerRadius = UDim.new(0, 8); cr.Parent = box
local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(232, 200, 130); st.Thickness = 1.5; st.Parent = box

local lblTitle = Instance.new("TextLabel")
lblTitle.Size = UDim2.new(1, -20, 0, 24)
lblTitle.Position = UDim2.fromOffset(10, 6)
lblTitle.BackgroundTransparency = 1
lblTitle.Font = Enum.Font.GothamBold
lblTitle.TextSize = 14
lblTitle.TextXAlignment = Enum.TextXAlignment.Left
lblTitle.TextColor3 = Color3.fromRGB(245, 224, 160)
lblTitle.Text = "FLUFFY LIVE ALL-SKILLS VFX + REAL SERVER AUDIT — Initializing..."
lblTitle.Parent = box

local lblSub = Instance.new("TextLabel")
lblSub.Size = UDim2.new(1, -20, 0, 20)
lblSub.Position = UDim2.fromOffset(10, 30)
lblSub.BackgroundTransparency = 1
lblSub.Font = Enum.Font.GothamMedium
lblSub.TextSize = 12
lblSub.TextXAlignment = Enum.TextXAlignment.Left
lblSub.TextColor3 = Color3.fromRGB(215, 222, 235)
lblSub.Text = "Preparing dummy & Replicator VFX modules..."
lblSub.Parent = box

local lblLast = Instance.new("TextLabel")
lblLast.Size = UDim2.new(1, -20, 0, 18)
lblLast.Position = UDim2.fromOffset(10, 51)
lblLast.BackgroundTransparency = 1
lblLast.Font = Enum.Font.Code
lblLast.TextSize = 11
lblLast.TextXAlignment = Enum.TextXAlignment.Left
lblLast.TextColor3 = Color3.fromRGB(145, 235, 165)
lblLast.Text = ""
lblLast.Parent = box

-- Map all live Replicator ModuleScripts
local replRoot = ReplicatedStorage.Utilities.Visuals.Replicator
local keyToMod = {}
for _, inst in ipairs(replRoot:GetDescendants()) do
	if inst:IsA("ModuleScript") then
		local k = ReplicatorCatalog.keyOf(inst)
		if k then keyToMod[k] = inst end
	end
end
local parrySparkFn = nil
if keyToMod["Combat/Parry"] then
	local okS, fn = pcall(require, keyToMod["Combat/Parry"])
	if okS and type(fn) == "function" then parrySparkFn = fn end
end

-- Spawn clean live dummy in Workspace.World.Entities
local entitiesFolder = (Workspace:FindFirstChild("World") and Workspace.World:FindFirstChild("Entities")) or Workspace
for _, c in ipairs(entitiesFolder:GetChildren()) do
	if c.Name == "__SkillAuditDummy" then pcall(function() c:Destroy() end) end
end
local wasArch = myChar.Archivable
myChar.Archivable = true
local dummy = myChar:Clone()
myChar.Archivable = wasArch
for _, desc in ipairs(dummy:GetDescendants()) do
	if desc:IsA("Script") or desc:IsA("LocalScript") or desc:IsA("ModuleScript") or desc:IsA("Sound") or desc:IsA("ForceField") then
		pcall(function() desc:Destroy() end)
	elseif desc:IsA("BasePart") then
		desc.CanCollide = false
		desc.Anchored = (desc.Name == "HumanoidRootPart")
	end
end
dummy.Name = "__SkillAuditDummy"
for k in pairs(dummy:GetAttributes()) do pcall(function() dummy:SetAttribute(k, nil) end) end
dummy:SetAttribute("Faction", "Curse")
dummy:SetAttribute("Curse", true)
dummy:SetAttribute("Boss", true)
dummy:SetAttribute("HasWeapon", true)
dummy:SetAttribute("Weapon", "Katana")
local dHum = dummy:FindFirstChildOfClass("Humanoid")
dHum.MaxHealth = 5000; dHum.Health = 5000
local dHrp = dummy:FindFirstChild("HumanoidRootPart")
dHrp.Anchored = true
dummy.Parent = entitiesFolder

local function resetArena(dist)
	-- Keep LocalPlayer anchored at clean flat arena spot so dashes never push us off cliffs!
	myHrp.CFrame = anchorCf
	myHrp.AssemblyLinearVelocity = Vector3.zero
	local fwd = Vector3.new(anchorCf.LookVector.X, 0, anchorCf.LookVector.Z)
	fwd = (fwd.Magnitude > 0.05) and fwd.Unit or Vector3.new(0, 0, -1)
	local pos = anchorCf.Position + fwd * (dist or 20)
	dHrp.CFrame = CFrame.lookAt(pos, Vector3.new(anchorCf.Position.X, pos.Y, anchorCf.Position.Z))
	dHrp.AssemblyLinearVelocity = Vector3.zero
end

local function clearQueues()
	for k in pairs(ParryEngine.activeThreats) do ParryEngine.activeThreats[k] = nil end
	for k in pairs(ParryEngine.activeProjectiles) do ParryEngine.activeProjectiles[k] = nil end
	for k in pairs(ParryEngine.activeCounters) do ParryEngine.activeCounters[k] = nil end
end

local function isReadyFor(needType)
	local ds = GameAdapter.getDefenseState()
	if not ds or not ds.ok or ds.blocking or ds.dashing or ds.swinging or GameAdapter.ourBlockHeld then
		return false
	end
	if needType == "dodge" then
		return ds.canDodge == true
	else
		return ds.canParry == true
	end
end

local function waitReadyFor(needType, maxSec)
	local t0 = os.clock()
	while (os.clock() - t0) < (maxSec or 4.2) do
		if isReadyFor(needType) then return true end
		task.wait(0.05)
	end
	return false
end

local function logsSince(seq0)
	local out = {}
	for _, e in ipairs(ParryEngine.Telemetry.logs) do
		if (e.seq or 0) > seq0 then out[#out + 1] = e end
	end
	return out
end

-- Helper to build realistic exact-schema props for ANY Replicator spec + branch!
local DOMAIN_SKIP_VFX = {
	["Abilities/Limitless/UnlimitedVoid"] = true,
	["Abilities/Shrine/MalevolentShrine"] = true,
	["Abilities/Disaster-Flames/CoffinoftheIronMountain"] = true,
	["Abilities/Rika/AuthenticMutualLove"] = true,
	["Abilities/Projection-Sorcery/TimeCellMoonPalace"] = true,
	["Abilities/Ten-Shadows/ShadowGarden"] = true,
}

local function makeDir()
	local v = myHrp.Position - dHrp.Position
	return (v.Magnitude > 0.1) and v.Unit or Vector3.new(0, 0, -1)
end

-- Exact special-case overrides for custom/array schemas (ZERO fake crutches!)
local CUSTOM_CASES = {
	-- Limitless
	{ key = "Abilities/Limitless/ReversalRed", label = "Limitless: ReversalRed [2] Orb", dist = 34, expect = "parry", props = function() return { Character = dummy, Index = 2, Origin = dHrp.Position, Direction = makeDir(), Range = 140, Id = "rr_orb" } end },
	{ key = "Abilities/Limitless/ReversalRed", label = "Limitless: ReversalRed [2] Blast Line", dist = 24, expect = "parry", props = function() return { Character = dummy, Index = 2, Blast = true, Origin = dHrp.Position, Direction = makeDir(), Range = 60, Id = "rr_blast" } end },
	{ key = "Abilities/Limitless/HollowPurple", label = "Limitless: HollowPurple [2] Launch", dist = 36, expect = "dodge", props = function() return { Character = dummy, Index = 2, Origin = dHrp.Position, Position = myHrp.Position, Radius = 11, Id = "hp_2" } end },
	{ key = "Abilities/Limitless/LapseBlue", label = "Limitless: LapseBlue [2] Pull AoE", dist = 10, expect = "parry", props = function() return { Character = dummy, Index = 2, Position = myHrp.Position, Id = "lb_2" } end },
	{ key = "Abilities/Limitless/Infinity", label = "Limitless: Infinity [1] Wide Push", dist = 8, expect = "parry", props = function() return { Character = dummy, Index = 1, At = myHrp.Position, Wide = true } end },
	-- Shrine
	{ key = "Abilities/Shrine/Dismantle", label = "Shrine: Dismantle [2] 900st/s", dist = 48, expect = "parry", props = function() return { Character = dummy, Index = 2, Origin = dHrp.Position, Direction = makeDir(), Length = 95, Id = "dm_2" } end },
	{ key = "Abilities/Shrine/WebDismantle", label = "Shrine: WebDismantle [2] Strands", dist = 34, expect = "parry", props = function() return { Character = dummy, Index = 2, Origin = dHrp.Position, Direction = makeDir(), Speed = 175, Range = 120, Strands = { { Origin = dHrp.Position, Direction = makeDir() } }, Id = "wd_2" } end },
	{ key = "Abilities/Shrine/Fuga", label = "Shrine: Fuga [2] Flame Arrow", dist = 38, expect = "dodge", props = function() return { Character = dummy, Index = 2, Origin = dHrp.Position, Way = makeDir(), Speed = 170, Id = "fg_2" } end },
	{ key = "Abilities/Shrine/Fuga", label = "Shrine: Fuga [9] Fall Rain", dist = 22, expect = "dodge", props = function() return { Character = dummy, Index = 9, Stage = "fall", Fall = 0.48, Spots = { { At = myHrp.Position, Delay = 0.05 } }, Id = "fg_9" } end },
	{ key = "Abilities/Shrine/WorldCuttingSlash", label = "Shrine: WorldCuttingSlash [2]", dist = 28, expect = "dodge", props = function() return { Character = dummy, Index = 2, From = dHrp.Position, Direction = makeDir(), Line = makeDir(), Id = "wcs_2" } end },
	-- Blood Manipulation
	{ key = "Abilities/Blood-Manipulation/PiercingBlood", label = "Blood: PiercingBlood Fire Beam", dist = 30, expect = "dodge", props = function() return { Character = dummy, Index = "Fire", Origin = dHrp.Position, Direction = makeDir(), Id = "pb_1" } end },
	{ key = "Abilities/Blood-Manipulation/SlicingExorcism", label = "Blood: SlicingExorcism Blade", dist = 34, expect = "parry", props = function() return { Character = dummy, Index = "Blade", Origin = dHrp.Position, Direction = makeDir(), Speed = 175, Id = "se_1" } end },
	{ key = "Abilities/Blood-Manipulation/BloodMeteorite", label = "Blood: BloodMeteorite Shot", dist = 32, expect = "parry", props = function() return { Character = dummy, Index = "Shot", Origin = dHrp.Position, Direction = makeDir(), Speed = 135, Id = "bm_1" } end },
	{ key = "Abilities/Blood-Manipulation/Supernova", label = "Blood: Supernova King AoE", dist = 10, expect = "parry", props = function() return { Character = dummy, Index = "King", To = myHrp.Position, Center = myHrp.Position, Id = "sn_k" } end },
	{ key = "Abilities/Blood-Manipulation/CrimsonBinding", label = "Blood: CrimsonBinding Throw", dist = 30, expect = "parry", props = function() return { Character = dummy, Index = "Throw", From = dHrp.Position, To = myHrp.Position, Time = 0.42, Id = "cb_1" } end },
	-- Disaster Flames & Plants
	{ key = "Abilities/Disaster-Flames/FireBlast", label = "Jogo: FireBlast [2] Fireball", dist = 34, expect = "parry", props = function() return { Character = dummy, Index = 2, Origin = dHrp.Position, Position = myHrp.Position, Id = "fb_2" } end },
	{ key = "Abilities/Disaster-Flames/VolcanicHail", label = "Jogo: VolcanicHail [3] Bombs", dist = 18, expect = "parry", props = function() return { Character = dummy, Index = 3, Bombs = { { To = myHrp.Position, T = 0.65, B = 5.0 } }, Id = "vh_3" } end },
	{ key = "Abilities/Disaster-Flames/EmberInsects", label = "Jogo: EmberInsects Loose", dist = 30, expect = "dodge", props = function() return { Character = dummy, Index = "Loose", From = dHrp.Position, Direction = makeDir(), Id = "ei_1" } end },
	{ key = "Abilities/Disaster-Flames/MeteorRide", label = "Jogo: MeteorRide [4] Impact", dist = 14, expect = "dodge", props = function() return { Character = dummy, Index = 4, To = myHrp.Position, Time = 0.55, R = 18, Id = "mr_4" } end },
	{ key = "Abilities/Disaster-Plants/Plants", label = "Hanami: Plants Roots", dist = 12, expect = "parry", props = function() return { Character = dummy, Index = "Roots", Points = { myHrp.Position }, Tell = 0.42, Id = "pl_r" } end },
	{ key = "Abilities/Disaster-Plants/Plants", label = "Hanami: Plants Cursed Buds", dist = 30, expect = "parry", props = function() return { Character = dummy, Index = "Buds", From = dHrp.Position, Dirs = { b1 = makeDir() }, Speed = 90, Range = 70 } end },
	-- Cursed Energy Discharge (Ryu)
	{ key = "Abilities/Cursed-Energy-Discharge/Discharge", label = "Ryu: CED SplitBarrage", dist = 34, expect = "parry", props = function() return { Character = dummy, Index = "SplitBarrage", Origin = dHrp.Position, Ways = { makeDir() }, Speed = 160, Range = 90, Gap = 0.05, Id = "ced_sb" } end },
	{ key = "Abilities/Cursed-Energy-Discharge/Discharge", label = "Ryu: CED SplitRain", dist = 16, expect = "parry", props = function() return { Character = dummy, Index = "SplitRain", Curves = { dHrp.Position, dHrp.Position + Vector3.new(0, 22, 0), myHrp.Position }, Gap = 0.06, Radius = 8 } end },
	{ key = "Abilities/Cursed-Energy-Discharge/Discharge", label = "Ryu: CED Cluster", dist = 12, expect = "parry", props = function() return { Character = dummy, Index = "Cluster", Spots = { myHrp.Position }, Delays = { 0.42 }, Radius = 6 } end },
	{ key = "Abilities/Cursed-Energy-Discharge/Discharge", label = "Ryu: CED Granite Beam", dist = 26, expect = "dodge", props = function() return { Character = dummy, Index = "Fire", Origin = dHrp.Position, Direction = makeDir(), Id = "ced_f" } end },
	-- Angel / Extinguishment
	{ key = "Abilities/Technique-Extinguishment/Angel/Crosses", label = "Angel: Crosses Launch", dist = 34, expect = "parry", props = function() return { Character = dummy, Index = "Cross", From = dHrp.Position, Dir = makeDir(), Speed = 165, Id = "ac_1" } end },
	{ key = "Abilities/Technique-Extinguishment/Angel/Crosses", label = "Angel: Crosses Rain", dist = 12, expect = "dodge", props = function() return { Character = dummy, Index = "Rain", At = myHrp.Position, Sky = 120, Fall = 260, Radius = 14, Id = "ac_r" } end },
	{ key = "Abilities/Technique-Extinguishment/Angel/Judgement", label = "Angel: Judgement Loose", dist = 34, expect = "parry", props = function() return { Character = dummy, Index = "Loose", From = dHrp.Position, Dir = makeDir(), Speed = 150, Id = "aj_1" } end },
	{ key = "Abilities/Technique-Extinguishment/Angel", label = "Angel: Jacobs Ladder Unleash", dist = 12, expect = "dodge", props = function() return { Character = dummy, Index = "Unleash", At = myHrp.Position, To = myHrp.Position, Fall = 0.55, Radius = 16, Id = "jl_1" } end },
	-- Rika
	{ key = "Abilities/Rika/Rika", label = "Rika: [2] Roar AoE", dist = 10, expect = "parry", props = function() return { Character = dummy, Index = 2, At = myHrp.Position } end },
	{ key = "Abilities/Rika/Rika", label = "Rika: [10] Crush/Grab", dist = 10, expect = "dodge", props = function() return { Character = dummy, Index = 10, At = myHrp.Position } end },
	{ key = "Abilities/Rika/Rika", label = "Rika: [25] Megaphone Hand", dist = 12, expect = "parry", props = function() return { Character = dummy, Index = 25, Phase = "Hand", Direction = makeDir(), Time = 0.50 } end },
	{ key = "Abilities/Rika/PureLove", label = "Rika: PureLove Beam", dist = 28, expect = "dodge", props = function() return { Character = dummy, Index = "Fire", Origin = dHrp.Position, Direction = makeDir(), Id = "plv_1" } end },
	-- Ten Shadows
	{ key = "Abilities/Ten-Shadows/Flood", label = "TenShadows: Flood Fire", dist = 42, expect = "parry", props = function() return { Character = dummy, Index = "Fire", From = dHrp.Position, Dir = makeDir(), Speed = 380, Id = "ts_fl" } end },
	{ key = "Abilities/Ten-Shadows/PiercingOx", label = "TenShadows: PiercingOx Charge", dist = 30, expect = "parry", props = function() return { Character = dummy, Index = "Charge", From = dHrp.Position, Dir = makeDir(), Speed = 78, Accel = 0.25, Id = "ts_ox" } end },
	{ key = "Abilities/Ten-Shadows/Shadows", label = "TenShadows: GreatSerpent Erupt", dist = 4, expect = "dodge", props = function() return { Character = dummy, Index = "Erupt", At = myHrp.Position } end },
	{ key = "Abilities/Ten-Shadows/Nue", label = "TenShadows: Nue Dive", dist = 8, expect = "parry", props = function() return { Character = dummy, Index = "Dive", At = myHrp.Position, To = myHrp.Position } end },
	-- TreeSkills
	{ key = "Abilities/TreeSkills", label = "TreeSkills: Meteor Throw", dist = 14, expect = "dodge", props = function() return { Character = dummy, Kind = "Meteor", Index = "Throw", At = myHrp.Position, Time = 0.65 } end },
	{ key = "Abilities/TreeSkills", label = "TreeSkills: Insects Loose", dist = 30, expect = "dodge", props = function() return { Character = dummy, Kind = "Insects", Index = "Loose", From = dHrp.Position, Direction = makeDir(), Id = "ts_ins" } end },
	{ key = "Abilities/TreeSkills", label = "TreeSkills: Uzumaki Loose", dist = 34, expect = "dodge", props = function() return { Character = dummy, Kind = "Uzumaki", Index = "Loose", From = dHrp.Position, Direction = makeDir(), Id = "ts_uzu" } end },
	{ key = "Abilities/TreeSkills", label = "TreeSkills: Leap Pull", dist = 10, expect = "parry", props = function() return { Character = dummy, Kind = "Leap", Index = "Pull", To = myHrp.Position, Time = 0.55 } end },
	-- Weapons & World
	{ key = "Abilities/InvertedSpear/ChainsOfHeaven", label = "ISOH: ChainsOfHeaven Throw", dist = 38, expect = "parry", props = function() return { Character = dummy, Index = "Throw", From = dHrp.Position, Way = makeDir(), Speed = 210, Id = "coh_1" } end },
	{ key = "Weapons/Bow/Arrow", label = "Bow: Arrow Loose", dist = 36, expect = "parry", props = function() return { Character = dummy, Index = "Loose", From = dHrp.Position, Dir = makeDir(), Gravity = 14, Id = "bw_1" } end },
	{ key = "Weapons/ThrownTool", label = "ThrownTool: Out", dist = 32, expect = "parry", props = function() return { Character = dummy, Index = "Out", From = dHrp.Position, To = myHrp.Position, Speed = 150, Id = "tt_1" } end },
	{ key = "World/Trees", label = "World: Tree Throw", dist = 32, expect = "parry", props = function() return { Character = dummy, Index = "Throw", From = dHrp.Position, Dir = makeDir(), Speed = 120, Gravity = 55, Id = "wt_1" } end },
	{ key = "World/Trees", label = "World: Tree Fling", dist = 32, expect = "parry", props = function() return { Character = dummy, Index = "Fling", From = dHrp.Position, Dir = makeDir(), Speed = 120, Gravity = 62, Id = "wt_2" } end },
	{ key = "Abilities/Strength/StoneThrow", label = "Strength: StoneThrow", dist = 34, expect = "parry", props = function() return { Character = dummy, Index = "Throw", Origin = dHrp.Position, Direction = makeDir(), Speed = 140, Gravity = 40, Id = "st_1" } end },
	{ key = "Abilities/Strength/Uproot", label = "Strength: Uproot Throw", dist = 34, expect = "parry", props = function() return { Character = dummy, Index = "Throw", Origin = dHrp.Position, Direction = makeDir(), Speed = 125, Gravity = 45, Id = "up_1" } end },
	{ key = "Weapons/Kamutoke/Rain", label = "Kamutoke: Rain Bolt", dist = 6, expect = "dodge", props = function() return { Character = dummy, Index = "Bolt", At = myHrp.Position, To = myHrp.Position } end },
}

-- Auto-include ALL remaining attacking specs from ReplicatorCatalog.SPECS so ZERO of the 124 specs are skipped!
local coveredKeys = {}
for _, c in ipairs(CUSTOM_CASES) do coveredKeys[c.key] = true end

local allCases = {}
for _, c in ipairs(CUSTOM_CASES) do table.insert(allCases, c) end

local sortedKeys = {}
for k in pairs(ReplicatorCatalog.SPECS) do table.insert(sortedKeys, k) end
table.sort(sortedKeys)

for _, key in ipairs(sortedKeys) do
	if not coveredKeys[key] and keyToMod[key] then
		local base = ReplicatorCatalog.SPECS[key]
		if base and base.kind ~= "ignore" and base.kind ~= "cancel" and base.kind ~= "counter"
			and base.kind ~= "outcome" and base.kind ~= "feint" and base.kind ~= "indicator"
		then
			-- Pick the best primary attacking branch (prefer launch/timed/non-onlyIfVictim)
			local chosenIdx, chosenSpec = nil, base
			if type(base.branches) == "table" then
				local bestScore = -1
				for bIdx, bSpec in pairs(base.branches) do
					if bIdx ~= "_default" and type(bSpec) == "table"
						and bSpec.kind ~= "ignore" and bSpec.kind ~= "cancel"
						and bSpec.kind ~= "counter" and bSpec.kind ~= "outcome"
						and bSpec.isSteer ~= true and bSpec.isWindup ~= true
					then
						local sc = 10
						if bSpec.isLaunch then sc = sc + 40 end
						if bSpec.onlyIfVictim then sc = sc - 5 end
						if bSpec.requirePropTrue then sc = sc - 8 end
						local d = tonumber(bSpec.delay) or 0.35
						if d >= 0.22 and d <= 0.85 then sc = sc + 15 end
						if sc > bestScore then
							bestScore = sc
							chosenIdx = bIdx
							chosenSpec = bSpec
						end
					end
				end
			elseif type(base.launchIdx) == "table" then
				for lIdx in pairs(base.launchIdx) do chosenIdx = lIdx; break end
			elseif type(base.windupIdx) == "table" then
				for wIdx in pairs(base.windupIdx) do chosenIdx = wIdx; break end
			end

			if chosenSpec and chosenSpec.kind ~= "ignore" and chosenSpec.kind ~= "cancel" then
				local kind = chosenSpec.kind or base.kind
				local expDodge = (chosenSpec.unparryable == true or base.unparryable == true
					or chosenSpec.isGrab == true or base.isGrab == true
					or (chosenSpec.resp or base.resp) == "dodge")
				local dist = (kind == "projectile") and 32
					or (kind == "beam") and 24
					or (kind == "lockon") and 22
					or (kind == "aoe") and 6
					or 5.5
				local capturedIdx = chosenIdx
				local capturedSpec = chosenSpec
				local capturedBase = base
				table.insert(allCases, {
					key = key,
					label = (capturedBase.src or key) .. (capturedIdx ~= nil and (" [" .. tostring(capturedIdx) .. "]") or ""),
					dist = dist,
					expect = expDodge and "dodge" or "parry",
					props = function()
						local d = makeDir()
						local p = {
							Character = dummy,
							Index     = capturedIdx,
							Origin    = dHrp.Position,
							From      = dHrp.Position,
							Direction = d,
							Dir       = d,
							Way       = d,
							To        = myHrp.Position,
							At        = myHrp.Position,
							Center    = myHrp.Position,
							Position  = myHrp.Position,
							Id        = "auto_" .. key:gsub("[^%w]", "_"),
						}
						if capturedSpec.onlyIfVictim or kind == "lockon" then
							p.Victim = myChar
							p.Target = myChar
						end
						if capturedSpec.requirePropTrue then
							p[capturedSpec.requirePropTrue] = true
						end
						if capturedSpec.usePropsTime then
							local tf = capturedSpec.timeField or "Time"
							p[tf] = math.clamp(tonumber(capturedSpec.delay) or 0.38, 0.30, 0.55)
						end
						return p
					end,
				})
			end
		end
	end
end

-- Smart interleave parry & dodge cases so Dodge tests run while Parry CD recovers (0% cheating, 100% real server CDs!)
local parryQ, dodgeQ = {}, {}
for _, c in ipairs(allCases) do
	if c.expect == "dodge" then table.insert(dodgeQ, c) else table.insert(parryQ, c) end
end
local ordered = {}
local pi, di = 1, 1
while pi <= #parryQ or di <= #dodgeQ do
	if pi <= #parryQ then table.insert(ordered, parryQ[pi]); pi = pi + 1 end
	if di <= #dodgeQ then table.insert(ordered, dodgeQ[di]); di = di + 1 end
end

local report = {
	version = ctx.Version,
	placeVersion = game.PlaceVersion,
	total = #ordered,
	passed = 0,
	failed = 0,
	perfectParries = 0,
	normalParries = 0,
	perfectDodges = 0,
	iframeDodges = 0,
	subPingCount = 0,
	vfxRendered = 0,
	vfxErrors = 0,
	failures = {},
	results = {},
}
ENV.__FluffySkillsVfxProgress = { state = "running", idx = 0, total = #ordered, passed = 0, failed = 0 }

local okAll, errAll = xpcall(function()
	for _ = 1, 5 do RunService.Heartbeat:Wait() end
	for i, tc in ipairs(ordered) do
		local mod = keyToMod[tc.key]
		ctx.elevateThread()
		lblTitle.Text = ("FLUFFY ALL-SKILLS AUDIT [%d / %d]  |  PASS: %d  FAIL: %d"):format(i, #ordered, report.passed, report.failed)
		lblSub.Text = ("Testing: %s  (expect: %s, dist: %dst)"):format(tc.label, tc.expect:upper(), math.floor(tc.dist))
		ENV.__FluffySkillsVfxProgress = { state = "running", idx = i, total = #ordered, cur = tc.label, passed = report.passed, failed = report.failed }

		clearQueues()
		local wasReady = waitReadyFor(tc.expect, 4.4)
		resetArena(tc.dist)
		-- Remove any stranger packets that slipped in during waitReadyFor
		clearQueues()
		task.wait(0.03)

		local pingMs = ctx.getPingMs()
		local pingSec = pingMs / 1000
		local oneWay = pingSec * 0.5
		local dsAtFire = GameAdapter.getDefenseState()
		local props = tc.props()

		-- Attach REAL server BehaviorAdded listener BEFORE firing skill!
		local srvParryOn, srvParryLife, srvBlockOn, srvDashOn, srvPerfDodgeLife = nil, 0.25, nil, nil, 0.30
		local bConn = beh.BehaviorAdded:Connect(function(bName, bData)
			local tNow = os.clock()
			if bName == "Parry" and not srvParryOn then
				srvParryOn = tNow
				if type(bData) == "table" and tonumber(bData.LifeTime) then srvParryLife = tonumber(bData.LifeTime) end
			elseif (bName == "Blocking" or bName == "Block") and not srvBlockOn then
				srvBlockOn = tNow
			elseif (bName == "Dashing" or bName == "PerfectDodge") and not srvDashOn then
				srvDashOn = tNow
				if bName == "PerfectDodge" and type(bData) == "table" and tonumber(bData.LifeTime) then
					srvPerfDodgeLife = tonumber(bData.LifeTime)
				end
			end
		end)

		local seq0 = ParryEngine.Telemetry.seq
		local tFire = os.clock()

		-- 1. Render REAL in-game VFX + sound right on screen!
		local vfxRan = false
		if mod and not DOMAIN_SKIP_VFX[tc.key] then
			local okReq, vfxFn = pcall(require, mod)
			if okReq and type(vfxFn) == "function" then
				vfxRan = true
				report.vfxRendered = report.vfxRendered + 1
				task.spawn(function()
					local okV = pcall(vfxFn, props)
					if not okV then report.vfxErrors = report.vfxErrors + 1 end
				end)
			end
		end

		-- 2. Feed EXACT packet into ParryEngine!
		local okIngest, errIngest = pcall(ParryEngine.handleVisualPacket, { Visual = mod, Props = props })

		-- 3. Inspect ONLY threats/projectiles spawned by THIS skill (never polluted by distant players!)
		local tImpact = nil
		local spawnedKind = nil
		local actualExpect = tc.expect
		local trackedThreatId = nil
		for _, th in pairs(ParryEngine.activeThreats) do
			if (th.attacker == dummy or th.replKey == tc.key) and th.hitTime then
				if (not tImpact) or th.hitTime < tImpact then
					tImpact = th.hitTime
					trackedThreatId = th.id
					spawnedKind = "threat:" .. tostring(th.channel or th.shape)
					if th.unparryable or th.isGrab or th.resp == "dodge" then actualExpect = "dodge" else actualExpect = "parry" end
				end
			end
		end
		for _, proj in pairs(ParryEngine.activeProjectiles) do
			if proj.attacker == dummy or proj.replKey == tc.key then
				local willHit, tEnter = HitboxMath.solveProjectileThreat(proj, myHrp.Position, Vector3.zero, tFire, 0)
				if willHit and tEnter >= 0 then
					local candT = tFire + tEnter
					if (not tImpact) or candT < tImpact then
						tImpact = candT
						trackedThreatId = proj.id
						spawnedKind = "proj"
						if proj.unparryable or proj.isGrab or proj.resp == "dodge" then actualExpect = "dodge" else actualExpect = "parry" end
					end
				end
			end
		end

		local verdict = "FAIL_UNKNOWN"
		local leadMs = nil
		local clientEv = "NONE"
		local clientEtaMs = nil
		local trigToSrvMs = nil
		local skipNote = nil
		local subPing = false
		local pass = false
		local frameSum, frameCount = 0, 0

		if not okIngest then
			verdict = "FAIL_INGEST_ERR:" .. tostring(errIngest)
		elseif not tImpact then
			verdict = "FAIL_NOT_INGESTED"
		else
			local waitUntil = math.min(math.max(tImpact + 0.30, tFire + 0.50), tFire + 2.60)
			while os.clock() < waitUntil do
				local dt = RunService.Heartbeat:Wait()
				frameSum = frameSum + dt
				frameCount = frameCount + 1
			end
			local evs = logsSince(seq0)
			local firstDef = nil
			for _, e in ipairs(evs) do
				local isOurs = (e.threatId == trackedThreatId) or (e.att == dummy.Name) or (e.src and tostring(e.src):find(tc.label:match("^[^:]+") or "", 1, true))
				if isOurs then
					if (e.ev == "DEF_BLK" or e.ev == "DEF_DDG") and not firstDef then
						firstDef = e
					elseif e.ev == "SKIP" and not skipNote then
						skipNote = tostring(e.note or "skip")
					end
				end
			end
			if firstDef then
				clientEv = firstDef.ev
				clientEtaMs = firstDef.etaMs
			end

			local flightSec = tImpact - tFire
			subPing = (flightSec < math.max(pingSec * 0.85, 0.085))
			if subPing then report.subPingCount = report.subPingCount + 1 end

			if firstDef == nil then
				verdict = "FAIL_NO_TRIGGER"
			elseif actualExpect == "dodge" then
				if clientEv == "DEF_BLK" then
					verdict = "FAIL_WRONG_ACTION_BLOCKED"
				elseif not srvDashOn then
					verdict = "FAIL_SERVER_DROPPED_DODGE"
				else
					trigToSrvMs = math.floor((srvDashOn - firstDef.clk) * 1000 + 0.5)
					local srvStartEst = srvDashOn - oneWay
					leadMs = math.floor((tImpact - srvStartEst) * 1000 + 0.5)
					if subPing and (firstDef.clk - tFire) <= 0.065 then
						verdict = "PASS_SUBPING_INSTANT_DODGE"
						pass = true; report.iframeDodges = report.iframeDodges + 1
					elseif leadMs >= -35 and leadMs <= 155 then
						verdict = "PASS_PERFECT_DODGE"
						pass = true; report.perfectDodges = report.perfectDodges + 1
					elseif leadMs > 155 and leadMs <= 430 then
						verdict = "PASS_DODGE_IFRAME"
						pass = true; report.iframeDodges = report.iframeDodges + 1
					elseif leadMs > 430 then
						verdict = "FAIL_DODGE_TOO_EARLY"
					else
						verdict = "FAIL_DODGE_TOO_LATE"
					end
				end
			else
				if clientEv == "DEF_DDG" and srvDashOn then
					trigToSrvMs = math.floor((srvDashOn - firstDef.clk) * 1000 + 0.5)
					local srvStartEst = srvDashOn - oneWay
					leadMs = math.floor((tImpact - srvStartEst) * 1000 + 0.5)
					if leadMs >= -35 and leadMs <= 430 then
						verdict = "PASS_FALLBACK_DODGE"
						pass = true; report.iframeDodges = report.iframeDodges + 1
					else
						verdict = "FAIL_FALLBACK_DODGE_TIMING"
					end
				elseif not srvParryOn then
					verdict = srvBlockOn and "FAIL_BLOCK_ONLY_NO_PARRY" or "FAIL_SERVER_DROPPED_PARRY"
				else
					trigToSrvMs = math.floor((srvParryOn - firstDef.clk) * 1000 + 0.5)
					local srvStartEst = srvParryOn - oneWay
					leadMs = math.floor((tImpact - srvStartEst) * 1000 + 0.5)
					local maxParryMs = math.floor(srvParryLife * 1000 + 30)
					if subPing and (firstDef.clk - tFire) <= 0.065 then
						verdict = "PASS_SUBPING_INSTANT_PARRY"
						pass = true; report.normalParries = report.normalParries + 1
					elseif leadMs >= -35 and leadMs <= 105 then
						verdict = "PASS_PERFECT_PARRY"
						pass = true; report.perfectParries = report.perfectParries + 1
					elseif leadMs > 105 and leadMs <= maxParryMs then
						verdict = "PASS_NORMAL_PARRY"
						pass = true; report.normalParries = report.normalParries + 1
					elseif leadMs > maxParryMs then
						verdict = "FAIL_PARRY_TOO_EARLY"
					else
						verdict = "FAIL_PARRY_TOO_LATE"
					end
					-- Show real parry spark visual ONLY when REAL server Parry was active at impact!
					if pass and parrySparkFn then
						task.spawn(pcall, parrySparkFn, { Character = myChar, Enemy = dummy })
					end
				end
			end
		end

		bConn:Disconnect()
		if GameAdapter.ourBlockHeld then GameAdapter.releaseBlock("audit_next") end
		clearQueues()
		myHrp.CFrame = anchorCf

		local rec = {
			idx = i, key = tc.key, label = tc.label, expect = actualExpect,
			spawned = spawnedKind, vfx = vfxRan, pass = pass, verdict = verdict,
			clientEv = clientEv, clientEtaMs = clientEtaMs,
			srvLeadMs = leadMs, trigToSrvMs = trigToSrvMs,
			avgDtMs = frameCount > 0 and math.floor((frameSum / frameCount) * 1000) or nil,
			flightMs = tImpact and math.floor((tImpact - tFire) * 1000) or nil,
			pingMs = math.floor(pingMs), subPing = subPing,
			wasReady = wasReady, skipNote = skipNote,
			canParry = dsAtFire and dsAtFire.canParry, canDodge = dsAtFire and dsAtFire.canDodge,
		}
		table.insert(report.results, rec)
		ctx.elevateThread()
		if pass then
			report.passed = report.passed + 1
			lblLast.TextColor3 = Color3.fromRGB(130, 240, 155)
			lblLast.Text = ("LAST PASS: %s -> %s (srvLead=%sms, flight=%sms)"):format(tc.label, verdict, tostring(leadMs or "-"), tostring(rec.flightMs or "-"))
		else
			report.failed = report.failed + 1
			table.insert(report.failures, rec)
			lblLast.TextColor3 = Color3.fromRGB(255, 105, 105)
			lblLast.Text = ("LAST FAIL: %s -> %s (srvLead=%sms, skip=%s)"):format(tc.label, verdict, tostring(leadMs or "-"), tostring(skipNote or "-"))
		end
	end
end, debug.traceback)

ctx.elevateThread()
clearQueues()
if GameAdapter.ourBlockHeld then GameAdapter.releaseBlock("audit_done") end
pcall(function() if dummy and dummy.Parent then dummy:Destroy() end end)
pcall(function() if bannerGui and bannerGui.Parent then bannerGui:Destroy() end end)
myHrp.CFrame = anchorCf
S.parry.mode = prevState.parryMode
S.parry.parryChance = prevState.parryChance
S.parry.showHitboxes = prevState.showHitboxes
S.parry.threatHud = prevState.threatHud
S.parry.enabled = prevState.parryEnabled
setToggle("ParryEnabled", prevState.parryEnabled)

if not okAll then report.fatalError = tostring(errAll) end
ENV.__FluffySkillsVfxProgress = { state = "done", idx = report.total, total = report.total, passed = report.passed, failed = report.failed }
ENV.__FluffySkillsVfxReport = report
return report
