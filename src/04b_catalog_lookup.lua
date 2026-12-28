-- ============================================================================
-- FLUFFY (CALAMITY): 04b CATALOG LOOKUP. Everything that reads 03_anim_catalog.lua and 04_replicator_catalog.lua
-- ============================================================================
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

-- What the logger writes next to a measured clip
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
end
