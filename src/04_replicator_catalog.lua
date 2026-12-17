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
		-- Normalize Roblox Instance folder spaces (e.g. "Ten Shadows" -> "Ten-Shadows",
		-- "Blood Manipulation" -> "Blood-Manipulation") to match canonical SPECS keys.
		if not ReplicatorCatalog.SPECS[sub] then
			local hyph = sub:gsub("%s+", "-")
			if ReplicatorCatalog.SPECS[hyph] then
				sub = hyph
			end
		end
		pathCache[visualModule] = sub
		return sub
	end

	-- Extract true attacker/caster Model from Silhouette.ByRoles fields.
	-- IMPORTANT: Never treat Props.Victim / Props.Target / Props.Model as attacker when targeting us!
	function ReplicatorCatalog.attackerOf(props)
		if type(props) ~= "table" then return nil end
		for _, k in ipairs({ "Character", "Caster", "Attacker", "Owner" }) do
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
		-- Summon body fallback ONLY when no Victim/Target override collides with Body
		local body = props.Body
		if typeof(body) == "Instance" and body:IsA("Model") and body ~= props.Victim and body ~= props.Target then
			return body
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
		return nil
	end

	function ReplicatorCatalog.isSelfAuthored(props, myChar, myUserId)
		if type(props) ~= "table" then return false end
		if type(props.By) == "number" and myUserId and props.By == myUserId then
			return true
		end
		for _, k in ipairs({ "Character", "Caster", "Attacker", "Owner" }) do
			if props[k] ~= nil and myChar and props[k] == myChar then
				return true
			end
		end
		return false
	end

	-- Universal cancel/fizzle/end check on Props
	-- NOTE: Do NOT put [0] here because skills like BulletBarrage & Upkick use Index=0 as startup!
	-- Skills that use Index=0 as cancel explicitly declare [0] = true in their spec.endIdx.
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
			windupIdx = { [1] = 0.22 }, endIdx = { [2] = true },
			reach = 13.5, radius = 7.5, shape = "lane", resp = "parry",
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

		-- Shrine (Dismantle flies at Speed=900 near-hitscan — parry off Index=1 windup + dist/900!)
		["Abilities/Shrine/Dismantle"] = {
			kind = "projectile", src = "Shrine:Dismantle",
			windupIdx = { [1] = 0.26 }, windupReach = 92, launchIdx = { [2] = true },
			endIdx = { [0] = true, [3] = true },
			speed = 900, range = 95, radius = 7.2, resp = "parry",
		},
		["Abilities/Shrine/WebDismantle"] = {
			kind = "projectile", src = "Shrine:WebDismantle",
			windupIdx = { [1] = 0.30 }, windupReach = 92, launchIdx = { [2] = true, [5] = true },
			endIdx = { [0] = true },
			speed = 650, range = 120, radius = 11.0, resp = "parry",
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

		-- Disaster Flames & Disaster Plants (FireBlast: Index=1 is 0.84s windup, Index=2 is projectile launch!)
		["Abilities/Disaster-Flames/FireBlast"] = {
			kind = "projectile", src = "DisasterFlames:FireBlast",
			windupIdx = { [1] = 0.84 }, windupReach = 24, launchIdx = { [2] = true },
			endIdx = { [0] = true, [3] = true, [8] = true },
			speed = 145, range = 125, radius = 8.5, resp = "parry",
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

		-- Technique Extinguishment (Angel: Crosses spawns 5 staggered crosses +5st Y; never cancel whole volley on Stick/End!)
		["Abilities/Technique-Extinguishment/Angel/Crosses"] = {
			kind = "projectile", src = "Extinguishment:CrossesOfLight",
			windupIdx = { Cast = 0.44 }, windupReach = 46, launchIdx = { Cross = true, Rain = true },
			endIdx = { Cancel = true },
			speed = 165, range = 76, radius = 9.5, tallCylinder = true, resp = "parry",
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
			kind = "aoe", src = "Rika:Strike",
			strikeIdx = { [2] = 0.28, [3] = 0.42, [4] = 0.40, [10] = 0.54, [23] = 0.36, [24] = 0.36, [25] = 0.40, [26] = 0.42 },
			unparryIdx = { [10] = true, [23] = true, [24] = true, [25] = true, [26] = true },
			endIdx = { [0] = true, [15] = true },
			radius = 15.0, resp = "dodge", unparryable = true, blockBypass = true, isGrab = true,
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
			kind = "aoe", src = "TenShadows:Nue",
			windupIdx = { Out = 0.44, Charge = 0.68 },
			strikeIdx = { Dive = 0.28, Swoop = 0.22, Gust = 0.16, Sky = 0.16 },
			endIdx = { Vanish = true, Land = true, Killed = true, Release = true },
			usePropsTime = true, usePropsToAsCenter = true,
			radius = 16.5, resp = "parry",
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
		["Abilities/Strength/TripleKick"] = {
			kind = "melee_tele", src = "Strength:TripleKick",
			windupIdx = { Start = 0.44 }, strikeIdx = { Kick = 0.04 }, endIdx = { Off = true },
			reach = 11.5, radius = 7.5, shape = "lane", resp = "parry",
		},
		["Abilities/Strength/BulletBarrage"] = {
			kind = "melee_tele", src = "Strength:BulletBarrage",
			windupIdx = { [0] = 0.45 }, strikeIdx = { [1] = 0.05 },
			reach = 11.5, radius = 7.5, shape = "lane", resp = "parry",
		},
		["Abilities/Strength/Upkick"] = {
			kind = "melee_tele", src = "Strength:Upkick",
			windupIdx = { [0] = 0.34, [1] = 0.34 }, strikeIdx = { [2] = 0.05, [3] = 0.06 },
			reach = 12.0, radius = 7.5, shape = "lane", resp = "parry",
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
			windupIdx = { Start = 0.32, Kick = 0.18 }, launchIdx = { Throw = true },
			endIdx = { Drop = true, Land = true },
			speed = 140, range = 90, radius = 5.5, resp = "parry",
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
			kind = "aoe", src = "Boss_Mahoraga:Strike",
			windupIdx = { Raise = 0.40, Lunge = 0.34 },
			strikeIdx = { Slash = 0.16, Wave = 0.22, Stamp = 0.18, Smash = 0.18 },
			usePropsTime = true,
			radius = 18.5, resp = "parry", guardbreak = true,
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
