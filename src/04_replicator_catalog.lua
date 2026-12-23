-- ============================================================================
-- FLUFFY (CALAMITY) — 04 VISUALPACKET REPLICATOR & PROJECTILE CATALOG (v1321)
-- Maps ReplicatedStorage.Utilities.Visuals.Replicator.* modules & Props phases
-- to deterministic windups, 3D projectile trajectories, AoEs, counters & cancels.
-- Supports per-Index `branches` & `byKind` dispatch so multi-mechanic modules
-- never spawn phantom threats on non-attack/post-hit VFX indices.
-- ============================================================================
local ReplicatorCatalog = {}
ClientCtx.ReplicatorCatalog = ReplicatorCatalog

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

	-- Extract true attacker/caster Model from Props.
	-- IMPORTANT: Check Caster & Attacker BEFORE Character because Shadows.luau
	-- (Erupt/Clamp/Devour/Crush), SpearPierce.luau & Combat/Hits.luau pass the VICTIM in Character!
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
		-- When Caster/Attacker is explicitly set alongside Character, Character is often the victim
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
		-- If explicit Caster/Attacker/Owner exists, judge authorship ONLY from those fields
		-- (so Shadows Erupt/Clamp/Devour with Caster=Enemy, Character=LocalPlayer is NOT dropped!)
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

	-- Universal cancel/fizzle/end check on Props
	-- NOTE: Do NOT put [0] here because skills like BulletBarrage & Upkick use Index=0 as startup!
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

	-- Verified Replicator Specifications (100% audited against PlaceVersion 1321)
	ReplicatorCatalog.SPECS = {
		-- ====================================================================
		-- CORE COMBAT SIGNALS & OUTCOMES
		-- ====================================================================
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
			-- Do NOT pre-parry Index="Charge" (held up to 5s); trigger on Ready/Release only
			branches = {
				Charge  = { kind = "ignore" },
				Ready   = { kind = "melee_tele", delay = 0.15, reach = 10.0, width = 7.5, shape = "lane", resp = "parry" },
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

		-- ====================================================================
		-- WEAPONS (LOCK-ONS, PROJECTILES, HEAVIES & RUN ATTACKS)
		-- ====================================================================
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
			-- Never cancel on Pierce (Shot3/Power pierce victims!); Stick/Glance cancel by Props.Id; Cancel cancels Draw only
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
			-- Raise is variable hold up to 8s -> ignore; Bolt is unblockable strike at Props.At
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
			-- Do NOT hard-lock Start to 0.383s: Toji's charged whip holds ~770-797ms before Lash->Struck (~105ms),
			-- and spawns a duplicate short PiercingOx:Lane strip (Len=20) at Start which thousand_miles_start suppresses!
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
		-- Arrive is only the end of the dash: 10 recorded hits, 0.18 to 0.24 s, late ones up to 0.49 s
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
				Start    = { kind = "ignore" }, -- Midair hang/gather before dive; Spin signals actual dive!
				Spin     = { kind = "melee_tele", delay = 0.28, timeField = "Flight", usePropsTime = true, diveSpeed = 82, kickDelay = 0.57, reach = 22.0, width = 8.0, shape = "lane", resp = "parry", aerialDive = true },
				_default = { kind = "melee_tele", delay = 0.28, timeField = "Flight", usePropsTime = true, diveSpeed = 82, kickDelay = 0.57, reach = 22.0, width = 8.0, shape = "lane", resp = "parry", aerialDive = true },
				Hit      = { kind = "cancel" },
				Whiff    = { kind = "cancel" },
			},
		},
		["Weapons/Fist/FistAerialDown"] = {
			kind = "melee_tele", src = "Fist:AerialDown",
			branches = {
				Start    = { kind = "ignore" }, -- Midair hang/gather before dive; Spin2 signals actual dive!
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

		-- ====================================================================
		-- LIMITLESS
		-- ====================================================================
		["Abilities/Limitless/ReversalRed"] = {
			kind = "projectile", src = "Limitless:ReversalRed",
			-- Index=1 uses Props.Charge (0.77s), Index=2 may be Blast=true instant line or flying orb,
			-- Index=4 is Turn (Origin/Direction/Range), Index=5 is HomingRed Shift (S/V only — NEVER teleport to caster!),
			-- Index=3 is Burst (Through=true -> ~0.52s delayed HollowPurple pop)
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
				[1]  = { kind = "ignore" }, -- gather has no Position
				[2]  = { kind = "aoe", delay = 0.14, radius = 15.0, resp = "parry", blockBypass = true },
				[3]  = { kind = "aoe", delay = 0.08, radius = 15.0, resp = "parry", blockBypass = true, guardbreak = true }, -- collapse!
				[4]  = { kind = "ignore" }, -- move update handled via special if needed
				[5]  = { kind = "ignore" }, -- pulled has no Position
				[6]  = { kind = "aoe", delay = 0.34, timeField = "Pull", usePropsTime = true, radius = 15.0, resp = "parry", blockBypass = true },
				[7]  = { kind = "ignore" },
				[8]  = { kind = "aoe", delay = 0.60, usePropsTime = true, radius = 15.0, resp = "parry", blockBypass = true },
				[9]  = { kind = "aoe", delay = 0.30, usePropsTime = true, radius = 10.0, onlyIfVictim = true, resp = "parry" },
				[10] = { kind = "cancel" }, -- slip fizzle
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
			-- Never dodge off Index="Run" (5s sprint with no attack); Snatch is blink strike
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

		-- ====================================================================
		-- SHRINE & SUKUNA
		-- ====================================================================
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
				[5] = { kind = "aoe", delay = 0.16, radius = 10.0, resp = "parry" }, -- cage stationary AoE at Center!
			},
		},
		["Abilities/Shrine/Cleave"] = {
			kind = "aoe", src = "Shrine:Cleave",
			branches = {
				[0] = { kind = "cancel" },
				-- the dash through us starts at BlitzAt (0.27) and cuts when it ends
				[1] = { kind = "melee_tele", delay = 0.43, reach = 30.0, width = 9.0, shape = "lane", resp = "parry" },
				[2] = { kind = "melee_tele", delay = 0.15, usePropsTime = true, usePropsToAsCenter = true, reach = 14.0, width = 8.0, shape = "lane", resp = "parry" },
				[3] = { kind = "aoe", delay = 0.2667, timeField = "Final", usePropsTime = true, radius = 12.0, onlyIfVictim = true, resp = "parry", guardbreak = true },
				[5] = { kind = "ignore" }, -- killingBlow cosmetic
				[6] = { kind = "cancel" }, -- parried cancel
				[7] = { kind = "aoe", delay = 0.2667, radius = 12.0, onlyIfVictim = true, resp = "parry", guardbreak = true },
				[8] = { kind = "aoe", delay = 0.36, timeField = "At", radius = 24.0, resp = "parry", groundOnly = true }, -- Spiderweb (airborne safe)
				[9] = { kind = "ignore" },
			},
		},
		["Abilities/Shrine/Fuga"] = {
			kind = "projectile", src = "Shrine:Fuga",
			-- Index=1 draw takes up to 9.4s -> NEVER false-dodge during draw; fire on Index=2 launch or 9/10/11/12 bursts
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
			-- Index=1 is 2.2s chant, Index=3 is live aiming thread -> trigger on Index=2 cut (plus Channel A 96562267312965/81370721796051)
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

		-- ====================================================================
		-- BLOOD MANIPULATION (CHOSO)
		-- ====================================================================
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
				Gather = { kind = "ignore" }, -- 1.7s..5s variable hold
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
				Cut   = { kind = "ignore" }, -- post-hit outcome VFX
				Stop  = { kind = "cancel" },
				End   = { kind = "cancel" },
			},
		},

		-- ====================================================================
		-- DISASTER FLAMES (JOGO) & DISASTER PLANTS (HANAMI)
		-- ====================================================================
		["Abilities/Disaster-Flames/FireBlast"] = {
			kind = "projectile", src = "DisasterFlames:FireBlast",
			windupIdx = { [1] = 0.84 }, windupReach = 24, launchIdx = { [2] = true },
			-- Never cancel live projectiles on [8] (lodged linger) or [7] (ignite)
			endIdx = { [0] = true, [3] = true },
			speed = 135, range = 110, radius = 8.5, resp = "parry",
		},
		["Abilities/Disaster-Flames/EmberInsects"] = {
			kind = "projectile", src = "DisasterFlames:EmberInsects",
			branches = {
				Cast   = { kind = "ignore" }, -- 0.72s hold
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
				[3] = { kind = "ignore" }, -- hold on caught victim
				[4] = { kind = "ignore" }, -- bam fires at detonation
				[5] = { kind = "cancel" },
				[6] = { kind = "cancel" },
			},
		},
		["Abilities/Disaster-Flames/VolcanicHail"] = {
			kind = "aoe", src = "DisasterFlames:VolcanicHail",
			branches = {
				[0] = { kind = "cancel", cancelByIdOnly = true },
				[1] = { kind = "ignore" }, -- cone rise
				[2] = { kind = "aoe", delay = 0.42, usePropsTime = true, radius = 11.5, resp = "dodge" },
				[3] = { kind = "aoe", special = "volcanic_bombs", delay = 1.20, radius = 9.0, resp = "dodge" },
				[5] = { kind = "ignore" }, -- cone cool (do NOT cancel airborne bombs!)
				[6] = { kind = "aoe", delay = 0.04, radius = 8.0, resp = "dodge" },
				[7] = { kind = "beam", delay = 0.12, useToRange = true, range = 40, width = 8.0, resp = "dodge" },
			},
		},
		["Abilities/Disaster-Flames/MeteorRide"] = {
			kind = "projectile", src = "DisasterFlames:MaximumMeteor",
			branches = {
				[0] = { kind = "cancel", cancelByIdOnly = true },
				[1] = { kind = "ignore" }, -- airborne invuln form (1.7s)
				[2] = { kind = "aoe", delay = 1.0, usePropsTime = true, usePropsToAsCenter = true, special = "meteor_ride", radius = 18.0, resp = "dodge", guardbreak = true },
				[3] = { kind = "ignore" }, -- swing windup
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
				Answer    = { kind = "aoe", delay = 0.15, radius = 9.0, resp = "parry" },
				SeaCharge = { kind = "ignore" }, -- 1.9s charge before SeaLock/SeaFire
				SeaLock   = { kind = "beam", delay = 0.60, range = 100, width = 7.5, resp = "dodge", preferLateral = true },
				SeaFire   = { kind = "beam", delay = 0.05, range = 100, width = 7.2, resp = "dodge", preferLateral = true },
				Tear      = { kind = "ignore" },
				Flare     = { kind = "ignore" },
				Awaken    = { kind = "ignore" },
			},
		},

		-- ====================================================================
		-- CURSED ENERGY DISCHARGE
		-- ====================================================================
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
				Gather = { kind = "ignore" }, -- 0.6..1.5s hold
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

		-- ====================================================================
		-- CURSED SPIRIT MANIPULATION & BOOGIE WOOGIE
		-- ====================================================================
		["Abilities/Cursed-Spirit-Manipulation/Curses"] = {
			kind = "projectile", src = "CSM:MiniUzumaki",
			-- Only Index="Uzumaki" launches a projectile (with 0.45s delay); Form/Portal/etc. are non-attacks!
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
			-- Verified v1325 MiniUzumaki.luau: Coil (0.45s windup), Loose (Range=45 [4..120], Speed=170, Width=2.6 [1..8], Twin), Hit, End, Fizzle.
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
				Form   = { kind = "ignore" }, -- 1.8s gather
				Loose  = { kind = "projectile", isLaunch = true, speed = 170, range = 120, radius = 9.0, resp = "dodge", guardbreak = true, preferLateral = true },
				Burst  = { kind = "cancel", cancelByIdOnly = true },
				Fizzle = { kind = "cancel" },
			},
		},
		["Abilities/Boogie-Woogie/Swap"]    = { kind = "ignore" },
		["Abilities/Boogie-Woogie/Revised"] = { kind = "ignore" },

		-- ====================================================================
		-- TECHNIQUE EXTINGUISHMENT (ANGEL)
		-- ====================================================================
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
				Charge    = { kind = "ignore" }, -- up to 20..30s trumpet hold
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

		-- ====================================================================
		-- RIKA (YUTA OKKOTSU)
		-- ====================================================================
		["Abilities/Rika/PureLove"] = {
			kind = "beam", src = "Rika:PureLoveBeam",
			branches = {
				Gather  = { kind = "ignore" }, -- 2.0..3.6s hold with no direction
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

		-- ====================================================================
		-- TEN SHADOWS
		-- ====================================================================
		["Abilities/Ten-Shadows/Flood"] = {
			kind = "projectile", src = "TenShadows:PiercingWater",
			windupIdx = { Charge = 0.58 }, windupReach = 70, launchIdx = { Fire = true },
			-- Never cancel on Hit (piercing jet hits multiple targets); Cut/Off cancel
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
				Out       = { kind = "ignore" }, -- caster summon spawn
				Swoop     = { kind = "ignore" }, -- NueRide mount pickup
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
				Zone      = { kind = "aoe", delay = 0.80, usePropsTime = true, special = "shadows_zone", radius = 12.0, resp = "parry" },
				Lane      = { kind = "melee_tele", delay = 0.80, usePropsTime = true, reach = 90.0, width = 12.0, shape = "lane", resp = "dodge", guardbreak = true, preferLateral = true },
				Launch    = { kind = "projectile", isLaunch = true, speed = 150, range = 80, radius = 5.0, resp = "parry" },
				Sink      = { kind = "cancel" },
				Die       = { kind = "cancel" },
				-- Post-hit / gore VFX: NEVER parry Bite/Rend/Claw/Stomp/Quake/Slice/Crush/Clamp/Shake/Throw/Burrow/Devour!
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
				Begin    = { kind = "ignore", special = "maho_ritual_begin" }, -- 6.2s ritual hold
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
				Sign     = { kind = "ignore" }, -- SureHit = "None"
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

		-- ====================================================================
		-- AXE, INVERTED SPEAR, CURSED, PROJECTION SORCERY
		-- ====================================================================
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
			-- Sheathe / Stand / Narrow / Reform / Off END the stance! Never false-parry Sheathe!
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
			-- NEVER dodge on Index=2 (DomainTitle.Open -> dodging inside active TCMP triggers 24-frame SureHit HP drain!)
			branches = {
				[0] = { kind = "cancel", cancelByIdOnly = true },
				[1] = { kind = "aoe", delay = 0.40, timeField = "Expand", usePropsTime = true, radius = 65.0, resp = "dodge", unparryable = true, isDomain = true },
				[2] = { kind = "ignore" },
			},
		},
		["Abilities/Projection-Sorcery/FrameRush"] = {
			kind = "melee_tele", src = "Projection:FrameRush",
			branches = {
				Start = { kind = "ignore" }, -- 4.2s run duration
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
				Burst = { kind = "ignore" }, -- fires ON shatter with Hit already resolved
				Punch = { kind = "melee_tele", delay = 0.14, reach = 8.0, width = 6.5, shape = "lane", resp = "parry" },
			},
		},

		-- ====================================================================
		-- KATANA, TANTO, STRENGTH, GENERAL & TREESKILLS
		-- ====================================================================
		["Abilities/Katana/BattoDraw"] = {
			kind = "melee_tele", src = "Katana:BattoDraw",
			branches = {
				-- Time is only the stance; the cut runs From -> To and lands 0.30 s after Draw (recorded 5 of 5)
				Stance = { kind = "ignore" },
				Set    = { kind = "ignore" },
				-- 10 recorded contacts: from 9 studs behind the start to 4 past the end, up to 9 to the side
				Draw   = { kind = "melee_tele", delay = 0.30, useToRange = true, backReach = 11.0, reach = 20.0, width = 19.0, shape = "lane", resp = "parry" },
				Open   = { kind = "ignore" },
				Slide  = { kind = "cancel" },
				Off    = { kind = "cancel" },
			},
		},
		["Abilities/Katana/EveningMoon"] = {
			kind = "projectile", src = "Katana:EveningMoon",
			branches = {
				Start = { kind = "projectile", isWindup = true, delay = 0.40, windupReach = 26, speed = 155, range = 65, radius = 5.5, resp = "parry" },
				Wave  = { kind = "projectile", isLaunch = true, speed = 155, range = 65, radius = 5.5, resp = "parry" },
				Cut   = { kind = "ignore" },
				End   = { kind = "cancel", cancelByIdOnly = true },
				Off   = { kind = "cancel" },
			},
		},
		["Abilities/Katana/RendingMoon"] = {
			kind = "melee_tele", src = "Katana:RendingMoon",
			branches = {
				Coil   = { kind = "melee_tele", delay = 0.60, usePropsTime = true, reach = 13.0, width = 13.0, shape = "circle", resp = "parry" },
				Set    = { kind = "melee_tele", delay = 0.62, reach = 13.0, width = 13.0, shape = "circle", resp = "parry" },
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
				Start = { kind = "melee_tele", delay = 0.34, reach = 10.5, width = 7.5, shape = "lane", resp = "parry" },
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
				Start  = { kind = "melee_tele", delay = 0.34, reach = 15.0, width = 6.5, shape = "lane", resp = "parry" },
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
			-- Verified live PlaceVersion 1310: Hit #1 lands at tPos=0.083 (~83ms after Start, right on Blink)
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
				[1]  = { kind = "cancel" }, -- post-grab catch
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
				Crouch = { kind = "melee_tele", delay = 0.28, rushLead = 0.33, reach = 40.0, width = 7.5, shape = "lane", resp = "parry", guardbreak = true },
				Launch = { kind = "melee_tele", delay = 0.56, diveSpeed = 95, reach = 55.0, width = 8.0, shape = "lane", resp = "parry", guardbreak = true },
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
				Kick  = { kind = "ignore" }, -- fires ON hit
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
				-- charge, dash, then the blow: measured 0.98 s after the start
				Charge = { kind = "melee_tele", delay = 0.98, reach = 22.0, width = 8.0, shape = "lane", resp = "parry", guardbreak = true },
				Dash   = { kind = "ignore" },
				Blast  = { kind = "ignore" },
				Off    = { kind = "cancel" },
			},
		},
		["Abilities/Strength/Skyfall"] = {
			kind = "melee_tele", src = "Strength:Skyfall",
			branches = {
				Start = { kind = "melee_tele", delay = 0.36, reach = 14.0, width = 8.0, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
				Blink = { kind = "melee_tele", delay = 0.16, reach = 14.0, width = 8.0, shape = "lane", resp = "dodge", blockBypass = true, isGrab = true },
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
				-- goes through an active parry: 6 of 6 recorded ones hit, 4 of them parried in time
				Start = { kind = "aoe", delay = 0.40, usePropsTime = true, radius = 13.0, resp = "dodge", unparryable = true, leave = 0.45 },
				Wave  = { kind = "cancel" },
			},
		},
		["Abilities/General/Rush"] = {
			kind = "melee_tele", src = "General:Rush",
			branches = {
				-- 70 recorded: Go comes at 0.18 s and flies straight at 70 st/s for Time seconds
				Start = { kind = "melee_tele", delay = 0.28, rushLead = 0.20, reach = 22.0, width = 7.5, shape = "lane", resp = "parry" },
				Go    = { kind = "melee_tele", delay = 0.24, rushLead = 0.02, lockDir = true, reach = 22.0, width = 7.5, shape = "lane", resp = "parry" },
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

		-- ====================================================================
		-- BOSSES, CURSES & MAMMOTH ENCOUNTERS
		-- ====================================================================
		["Combat/DummyHit"] = { kind = "ignore" }, -- TrainingDummy.Bounce(Prop, Dir, Power, Kind): pure feedback, no hit
		["Bosses/Ogi"] = {
			kind = "melee_tele", src = "Boss_Ogi",
			branches = {
				-- Every Set names its own windup in Time
				DrawSet     = { kind = "melee_tele", delay = 0.34, usePropsTime = true, reach = 16.0, width = 8.0, shape = "lane", resp = "parry" },
				Draw        = { kind = "melee_tele", delay = 0.14, useToRange = true, reach = 18.0, width = 8.0, shape = "lane", resp = "parry" },
				ThrustSet   = { kind = "melee_tele", delay = 1.00, reach = 18.0, width = 7.0, shape = "lane", resp = "parry" },
				ThrustGlint = { kind = "melee_tele", delay = 0.69, reach = 18.0, width = 7.0, shape = "lane", resp = "parry" },
				Thrust      = { kind = "melee_tele", delay = 0.12, useToRange = true, reach = 18.0, width = 7.0, shape = "lane", resp = "parry" },
				ExtendSet   = { kind = "melee_tele", delay = 0.51, usePropsTime = true, reach = 20.0, width = 13.0, shape = "lane", resp = "parry" },
				Extend      = { kind = "projectile", isLaunch = true, speed = 75, range = 17, radius = 6.5, resp = "parry", guardbreak = true },
				ExtendEnd   = { kind = "cancel", cancelByIdOnly = true },
				SurgeSet    = { kind = "aoe", delay = 1.05, usePropsTime = true, radius = 8.5, resp = "dodge", leave = 2.6 }, -- keep the parry for the burning swing after it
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
			-- Swap is weapon-draw VFX, Stab is post-hit VFX, Phase is instant visual -> track Vanish arrival at To!
			branches = {
				Vanish = { kind = "melee_tele", delay = 0.12, usePropsToAsCenter = true, reach = 14.0, width = 14.0, shape = "circle", resp = "parry" },
				Swap   = { kind = "ignore", special = "toji_swap" },
				Phase  = { kind = "ignore" },
				Stab   = { kind = "ignore" },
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
				Smash   = { kind = "ignore" }, -- fires post-hit / whiff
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
			-- Dispatcher (init.luau:1525): Preload/Perch/Strike/Burst/Cancel/Swarm/Watch/Rustle/Scatter/Murder/Dive/MurderEnd
			-- Only Strike, Swarm and Dive carry a damaging tell; the rest is ambient, utility or post-hit VFX.
			branches = {
				Strike = { kind = "projectile", isLaunch = true, special = "from_to_proj", speed = 170, range = 60, radius = 2.0, resp = "parry" },
				Swarm  = { kind = "aoe", delay = 1.0, timeField = "Tell", usePropsTime = true, usePropsToAsCenter = true, radius = 9.0, resp = "parry" },
				Dive   = { kind = "aoe", delay = 0.9, timeField = "Tell", usePropsTime = true, usePropsToAsCenter = true, radius = 6.0, resp = "parry" },
				Preload    = { kind = "ignore" },
				Perch      = { kind = "ignore" },
				Burst      = { kind = "ignore" }, -- impact VFX for a strike/dive that already resolved
				Cancel     = { kind = "cancel" },
				Watch      = { kind = "ignore" },
				Rustle     = { kind = "ignore" },
				Scatter    = { kind = "ignore" },
				Murder     = { kind = "ignore" }, -- orbiting flock around the caster, no direct hit
				MurderEnd  = { kind = "cancel" },
			},
		},
		["Curses/Rat"] = {
			kind = "aoe", src = "Curse:Rat",
			-- Rat.luau dispatcher exposes ONLY Breath, a cone of toxic mist (Config.Rat.Breath:
			-- Reach 11, Angle 38, Time 0.85, Tick 1.5, Ticks 4, Every 0.2). Bite/Pounce/Frenzy
			-- have no replicator branch, their damage comes from the server AI, not this module.
			-- Delay is the first damage tick (Every = 0.2), NOT the full mist length (Time = 0.85):
			-- the mist keeps ticking after we parry, so anchoring to the end would parry too late.
			branches = {
				Breath = { kind = "aoe", delay = 0.20, reach = 11.0, width = 11.172, shape = "cone", resp = "parry" },
			},
		},
		["Curses/Beasts"] = {
			kind = "aoe", src = "Curse:Beast",
			-- Whitelist ONLY true pre-hit telegraphs & projectiles; ignore all post-hit / ambient / death / grab VFX!
			branches = {
				-- the slam was only ever blocked, never parried (6 of 6 presses inside the window)
				Rear    = { kind = "aoe", delay = 0.42, radius = 9.0, resp = "dodge" },
				Lunge   = { kind = "melee_tele", delay = 0.14, reach = 13.0, width = 7.0, shape = "lane", resp = "parry" },
				Dive    = { kind = "melee_tele", delay = 0.12, reach = 13.0, width = 7.0, shape = "lane", resp = "parry", aerialDive = true },
				Crouch  = { kind = "aoe", delay = 0.76, radius = 8.5, resp = "parry" },
				Leap    = { kind = "aoe", delay = 0.44, radius = 8.5, resp = "parry", aerialDive = true },
				Windup  = { kind = "melee_tele", delay = 0.36, reach = 12.0, width = 7.5, shape = "lane", resp = "parry" },
				Rush    = { kind = "ignore" }, -- only the run-up: the hit is the Bite 0.83 to 0.92 s later, which has its own animation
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
				Quake  = { kind = "ignore" }, -- 3.6s intro tremor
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
				Cut    = { kind = "ignore" }, -- tree cutting FX
				Burst  = { kind = "ignore" },
				Throw  = { kind = "ignore" },
			},
		},
		["Encounters/SpiderMother"] = {
			kind = "aoe", src = "Encounter_SpiderMother",
			branches = {
				Tremble = { kind = "aoe", delay = 1.00, usePropsTime = true, radius = 18.0, resp = "dodge", guardbreak = true },
				Glob    = { kind = "aoe", delay = 0.70, usePropsTime = true, usePropsToAsCenter = true, radius = 12.0, resp = "dodge" },
				Leap    = { kind = "ignore" }, -- takeoff dust at origin
				Slam    = { kind = "ignore" }, -- post-impact VFX (Channel A 118900049975677 handles Slam)
				Drop    = { kind = "ignore" }, -- post-impact VFX (Channel A 106802717844798 handles Pounce Land)
				Web     = { kind = "ignore" }, -- persistent floor web zone
				Silk    = { kind = "ignore" },
				Out     = { kind = "ignore" },
				Rooted  = { kind = "ignore" },
				Sac     = { kind = "ignore" },
				Hatch   = { kind = "ignore" },
				Wall    = { kind = "ignore" },
				Shriek  = { kind = "ignore" },
			},
		},
	}
end
