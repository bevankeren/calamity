-- [premium]
-- ============================================================================
-- FLUFFY (CALAMITY) - 09c REROLL FARM
-- A perma death character earns a special reroll every 20 Curse levels (Specials.Config.RollsPerCurse),
-- three by Curse 60. Its last death at Curse 20 or higher lets it start over once at level 1 with +1% EXP
-- per level reached, keeping yen and items. So: level up, buy Double EXP, end the life, do it again.
--
-- The route copies a player's video step by step:
--   1-40   map side quests only, all stat points into Intelligence, Curse Points into Heavenly Restriction
--   ~20    buy a katana
--   40-50  Ton Room raid
--   50-60  map side quests again, Mei Mei on the way for the feathers of her axe
--   60     Disciplinary Pit until 250,000 yen, lose every life, be reborn
--   reborn Double EXP, open sealed objects, absorb cores and fragments, same route again
--
-- This only decides what to run. The normal farm toggles do the work, so everything it turns on is visible.
-- Ending a life can't be undone: it needs its own toggle, a perma death slot at Curse 60 and nothing in progress.
-- ============================================================================
local Reroll = { status = "Off" }
ClientCtx.RerollFarm = Reroll

do (function()
	local Movement, kit = ClientCtx.Movement, ClientCtx.Automation.kit

	local MAX_LEVEL       = 60
	local LEVELS_PER_ROLL = 20
	local RAID_FROM, RAID_TO = 40, 50   -- the stretch where raids beat quests
	local BOOST_PRICE     = 250000      -- Double EXP, 30 minutes, read live on v1328
	local LIFE_GAP_SEC    = 9           -- a death takes about 7 s to respawn
	local MEI_FROM        = 55
	local KATANA_FROM     = 20
	local KATANA_PRICE    = 14000       -- WeaponShop.Pool, sold in every town
	local FEATHERS        = 3
	-- Wait after each use, a little over the item's own cooldown. Sealed objects may hold cores and fragments, so they go first
	local EXP_ITEMS       = { { "sealed_box", 5.5 }, { "special_fragment", 5.5 }, { "spirit_core", 3.2 }, { "curse_fragment", 3.2 } }
	local AXE             = { cursed_steel = 10, meimei_feather = 3, kukuru_steel = 6, mammoth_plate = 1 }
	local AXE_PRICE       = 24000
	local STEEL           = { iron_ore = 4, cursed_ichor = 3, wood = 4 } -- one cursed steel, 250 yen
	-- The first four are the video's picks in order, Limb Graft is the one it calls a must before the raid
	local SKILLS          = { "hr_body", "hr_stride", "hr_hide", "hr_body.bulwark", "hr_mend", "hr_mend.limb", "hr_tools", "hr_unread", "hr_breaker", "hr_killer" }

	local plan      = nil
	local ending    = false
	local diedAt    = 0
	local boostAt   = 0
	local eatingExp = false
	local told      = {}

	local function number(name) return tonumber(LocalPlayer:GetAttribute(name)) or 0 end
	local function isPerma() return LocalPlayer:GetAttribute("LifeMode") == "perma" end
	-- Items we carry, the drawn weapon included
	local function bag(id)
		local inventory = LocalPlayer:FindFirstChild("Inventory")
		return inventory and tonumber(inventory:GetAttribute(id)) or 0
	end
	local function hasAll(needs)
		for id, count in pairs(needs) do
			if bag(id) < count then return false end
		end
		return true
	end

	local function tellOnce(key, title, text)
		if told[key] then return end
		told[key] = true
		ClientCtx.notify(title, text, 8)
	end

	local function setToggle(name, on)
		local toggle = ClientCtx.Toggles[name]
		if toggle and toggle.Value ~= on then toggle:SetValue(on) end
	end

	local PLANS = {
		quests = { FarmAutoClanQuests = true, FarmAutoStats = true, FarmAutoFood = true },
		boss   = { FarmAutoBoss = true, FarmAutoClanQuests = true, FarmAutoStats = true, FarmAutoFood = true },
		raid   = { FarmAutoRaid = true, FarmAutoStats = true, FarmAutoFood = true },
		pit    = { FarmAutoRaid = true, FarmAutoStats = true, FarmAutoFood = true },
		none   = {},
	}
	-- All of these belong to the farm while it runs; a raid changes server, so what we set before can't be remembered
	local MANAGED = { "FarmAutoClanQuests", "FarmAutoPhoneJobs", "FarmAutoRaid", "FarmAutoStats", "FarmAutoFood", "FarmAutoBoss", "FarmBossHop", "FarmAutoHeavenly", "FarmEnabled" }

	local ARENAS = { raid = "Ton Room", pit = "Disciplinary Pit (Endless)" }
	local userBosses = nil

	local function usePlan(name)
		if plan == name then return end
		plan = name
		S.farm.raidArena = ARENAS[name] or S.farm.raidArena
		if name == "boss" then
			userBosses = userBosses or S.farm.bossTargets
			S.farm.bossTargets = { ["Mei Mei"] = true }
		elseif userBosses then
			S.farm.bossTargets, userBosses = userBosses, nil
		end
		if name ~= "none" then setToggle("ParryEnabled", true) end
		for _, toggle in ipairs(MANAGED) do setToggle(toggle, PLANS[name][toggle] == true) end
	end

	-- Nothing running that a death or a teleport would ruin
	local function isFree(char, raidIsFine)
		return (raidIsFine or LocalPlayer:GetAttribute("InRaid") == nil) and LocalPlayer:GetAttribute("MissionWith") == nil
			and LocalPlayer:GetAttribute("MissionCover") ~= true and LocalPlayer:GetAttribute("MissionCall") == nil
			and not Movement.isLocalInCombat(char)
	end

	local function boostActive()
		return number("BoostExpTill") > Workspace:GetServerTimeNow()
	end

	-- Paid with yen. "buy" is the Robux route and must never be sent
	local function buyBoost(now)
		if boostActive() or number("Yen") < BOOST_PRICE or now - boostAt < 60 then return end
		boostAt = now
		local store = kit.remote("Store", "RemoteEvent")
		if store then pcall(store.FireServer, store, "yen", "DoubleExp") end
	end

	local function absorbItems()
		local use = kit.remote("UseItem", "RemoteFunction")
		if eatingExp or not use then return end
		eatingExp = true
		regTask(task.spawn(function()
			for _, item in ipairs(EXP_ITEMS) do
				local id, gap = item[1], item[2]
				for _ = 1, 99 do
					if not (isAliveEpoch() and S.farm.rerollFarm and boostActive()) or bag(id) < 1 then break end
					local ch, _, hum = GameAdapter.getLocalCharacter()
					if ch and not isFree(ch, true) then break end
					-- A special grade fragment takes a third of our health
					if id == "special_fragment" and not (hum and hum.Health > hum.MaxHealth * 0.7) then break end
					local ok, used = pcall(use.InvokeServer, use, id)
					if not ok or used ~= true then break end
					task.wait(gap)
				end
			end
			task.wait(120)
			eatingExp = false
		end))
	end

	-- ---------------------------------------------------------------- skills and weapon

	-- Called while we kneel at a shrine. Skills of the Heavenly Restriction branch only
	function Reroll.learn()
		local tree, buy = GameAdapter.SkillTree, kit.remote("TreeBuy", "RemoteFunction")
		if not (S.farm.rerollFarm and tree and buy) then return end
		for _, id in ipairs(SKILLS) do
			local okCheck, reason = pcall(function() return tree.CheckAny(id, tree.ViewOf(LocalPlayer)) end)
			if okCheck and reason == nil then
				Reroll.lastSkill = id
				local ok, bought = pcall(buy.InvokeServer, buy, id)
				if not ok or bought ~= true then return end
				task.wait(0.4)
			elseif reason == "cp" then
				return -- save up for it instead of skipping ahead
			end
		end
	end

	local drawAt, errandAt, errandBusy = 0, 0, false

	local function drawBest(now)
		local best = bag("meimei_axe") > 0 and "meimei_axe" or bag("katana") > 0 and "katana" or nil
		if not best or now < drawAt or LocalPlayer:GetAttribute("WeaponItem") == best then return end
		drawAt = now + 15
		local use = kit.remote("UseItem", "RemoteFunction")
		if use then regTask(task.spawn(function() pcall(use.InvokeServer, use, best) end)) end
	end

	-- Same as standing at the counter and buying, or at the forge and holding E
	local function shopTask()
		if bag("meimei_axe") < 1 and number("Yen") >= AXE_PRICE + 2500 then
			local needs, steel = table.clone(AXE), {}
			local missing = math.max(AXE.cursed_steel - bag("cursed_steel"), 0)
			needs.cursed_steel = nil
			for id, count in pairs(STEEL) do steel[id] = count * missing end
			if hasAll(needs) and hasAll(steel) then
				return "Making Mei Mei's Axe", function()
					local craft = kit.remote("Crafting", "RemoteFunction")
					if missing > 0 then craft:InvokeServer("make", "cursed_steel", missing) task.wait(1) end
					craft:InvokeServer("make", "meimei_axe", 1)
				end
			end
		end
		if number("Level") >= KATANA_FROM and number("Yen") >= KATANA_PRICE and bag("katana") < 1 and bag("meimei_axe") < 1 then
			return "Buying a katana", function() kit.remote("WeaponShop", "RemoteFunction"):InvokeServer("buy", "katana") end
		end
		return nil
	end

	-- Returns true while it owns the character
	function Reroll.errand(char, hrp, dt, now)
		if not S.farm.rerollFarm or ClientCtx.PlaceRole ~= "gameplay" or not isFree(char) then return false end
		if errandBusy then return true end
		drawBest(now)
		if now < errandAt then return false end
		local label, act = shopTask()
		if not label then return false end

		local pins, target, best = ReplicatedStorage:FindFirstChild("ShopPins1129"), nil, math.huge
		for name, at in pairs(pins and pins:GetAttributes() or {}) do
			if typeof(at) == "Vector3" and name:match("^weapon_") and (at - hrp.Position).Magnitude < best then
				target, best = at, (at - hrp.Position).Magnitude
			end
		end
		if not target then return false end
		for _, keeper in ipairs(CollectionService:GetTagged("WeaponShop_Keeper")) do
			local pivot = keeper:IsA("Model") and keeper:IsDescendantOf(Workspace) and keeper:GetPivot()
			if pivot and (pivot.Position - target).Magnitude < 40 then target = pivot.Position + pivot.LookVector * 5 break end
		end
		ClientCtx.Automation.activeTask = "Reroll Farm"
		if ClientCtx.SideQuests.goTo(char, hrp, target, 5, dt, label) then
			kit.setStatus(label)
			errandBusy = true
			regTask(task.spawn(function()
				task.wait(1.5) -- right after arriving shops answer "far"
				pcall(act)
				task.wait(1)
				errandAt, drawAt = os.clock() + 120, 0
				errandBusy = false
			end))
		end
		return true
	end

	-- ---------------------------------------------------------------- ending a life

	local tengen = kit.remote("Tengen", "RemoteEvent")
	if tengen then
		regConn(tengen.OnClientEvent:Connect(function(kind, life)
			if kind ~= "Life" or type(life) ~= "table" or not ending then return end
			if life.Reincarnate ~= "open" then
				ending = false
				usePlan("none")
				setToggle("FarmReroll", false)
				S.farm.rerollFarm = false
				ClientCtx.notify("Your Choice", "This life can't be reborn. Choose at Tengen yourself.", 10)
				return
			end
			regTask(task.spawn(function()
				task.wait(6) -- let him finish talking
				if isAliveEpoch() and ending and S.farm.rerollFarm and S.farm.rerollReincarnate then
					pcall(tengen.FireServer, tengen, "Choose", "reincarnate")
					Reroll.status = "Being reborn"
				end
			end))
		end))
	end

	local function endLife(char, hum, now)
		ending = true
		Reroll.status = ("Ending this life (%d left)"):format(number("Lives"))
		if now - diedAt < LIFE_GAP_SEC or not isFree(char, true) then return end
		diedAt = now
		pcall(function()
			hum.Health = 0
			hum:ChangeState(Enum.HumanoidStateType.Dead)
		end)
		task.delay(3, function()
			local card = kit.remote("DeathCard", "RemoteEvent")
			if card then pcall(card.FireServer, card, "continue") end
		end)
	end

	-- ---------------------------------------------------------------- what to do next

	-- Pure, so it can be checked without the game
	function Reroll.decide(state)
		if state.level >= MAX_LEVEL then
			if not state.perma then return "done", "Curse 60. Infinite lives can't be reborn" end
			if state.reborn then return "done", "Second life finished. Start a new perma death slot in the menu" end
			if state.yen < BOOST_PRICE then return "pit", ("Saving yen for Double EXP (%d%%)"):format(math.floor(state.yen / BOOST_PRICE * 100)) end
			if not state.mayEnd then return "done", "Curse 60. Turn on Auto Reincarnate to go on" end
			return "end", "Ready to be reborn"
		end
		local nextRoll = (math.floor(state.level / LEVELS_PER_ROLL) + 1) * LEVELS_PER_ROLL
		local text = ("Curse %d, next reroll at %d"):format(state.level, nextRoll)
		-- Raids are risky on the last life
		if state.level >= RAID_FROM and state.level < RAID_TO and not (state.perma and state.lives < 2) then return "raid", text end
		if state.level >= MEI_FROM and state.feathers < FEATHERS and not (state.perma and state.lives < 2) then return "boss", text end
		return "quests", text
	end

	local function step()
		if not S.farm.rerollFarm then
			if plan then
				usePlan("none")
				plan, ending = nil, false
				Reroll.status = "Off"
			end
			return
		end
		if ClientCtx.StaffPaused or ClientCtx.PlaceRole ~= "gameplay" then
			Reroll.status = "Paused"
			return
		end
		if LocalPlayer:GetAttribute("InTengen") == true or LocalPlayer:GetAttribute("TengenBound") == true then return end
		local char, _, hum = GameAdapter.getLocalCharacter()
		if not char or not hum or hum.Health <= 0 or number("Level") < 1 then return end

		if not isPerma() then
			tellOnce("infinite", "Infinite Lives", "This slot can level up, but only a perma death slot can be reborn for more rerolls.")
		end
		local reborn = number("Reincarnations") >= 1
		local action, text = Reroll.decide({
			level = number("Level"), perma = isPerma(), lives = number("Lives"), reborn = reborn,
			yen = number("Yen"), mayEnd = S.farm.rerollReincarnate == true,
			feathers = bag("meimei_axe") > 0 and FEATHERS or bag("meimei_feather"),
		})
		Reroll.status = text
		if reborn and isFree(char) then
			buyBoost(os.clock())
			if boostActive() then absorbItems() end
		end
		if action == "end" then
			usePlan("none")
			endLife(char, hum, os.clock())
			return
		end
		ending = false
		if action == "done" then
			usePlan("none")
			tellOnce(text, "Reroll Farm", text .. ".")
			return
		end
		usePlan(action)
	end

	ClientCtx.spawnLoop("RerollFarm", function()
		step()
		task.wait(1)
	end)
end)() end
-- [/premium]
