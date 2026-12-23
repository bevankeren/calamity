-- ============================================================================
-- FLUFFY (CALAMITY) - 09c REROLL FARM
-- A perma death character earns a special reroll every 20 Curse levels (Specials.Config.RollsPerCurse),
-- three by Curse 60. Its last death at Curse 20 or higher lets it start over once at level 1 with +1% EXP
-- per level reached, keeping yen and items. So: level up, buy Double EXP, end the life, do it again.
--
-- This only decides what to run. The normal farm toggles do the work, so everything it turns on is visible.
-- Ending a life can't be undone: it needs its own toggle, a perma death slot at Curse 60 and nothing in progress.
-- ============================================================================
local Reroll = { status = "Off" }
ClientCtx.RerollFarm = Reroll

do (function()
	local Automation, Movement, kit = ClientCtx.Automation, ClientCtx.Movement, ClientCtx.Automation.kit

	local MAX_LEVEL       = 60
	local LEVELS_PER_ROLL = 20
	local RAID_FROM, RAID_TO = 40, 50   -- the stretch where raids beat quests
	local BOOST_PRICE     = 250000      -- Double EXP, 30 minutes, read live on v1328
	local LIFE_GAP_SEC    = 9           -- a death takes about 7 s to respawn
	local EXP_ITEMS       = { "curse_fragment", "spirit_core" } -- special fragments cost a third of our health

	local plan      = nil
	local ending    = false
	local diedAt    = 0
	local boostAt   = 0
	local eatingExp = false
	local told      = {}

	local function number(name) return tonumber(LocalPlayer:GetAttribute(name)) or 0 end
	local function isPerma() return LocalPlayer:GetAttribute("LifeMode") == "perma" end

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
		quests = { FarmAutoClanQuests = true, FarmAutoPhoneJobs = true, FarmAutoStats = true, FarmAutoFood = true },
		raid   = { FarmAutoRaid = true, FarmAutoStats = true, FarmAutoFood = true },
		none   = {},
	}
	-- All of these belong to the farm while it runs; a raid changes server, so what we set before can't be remembered
	local MANAGED = { "FarmAutoClanQuests", "FarmAutoPhoneJobs", "FarmAutoRaid", "FarmAutoStats", "FarmAutoFood", "FarmAutoBoss", "FarmEnabled" }

	local function usePlan(name)
		if plan == name then return end
		plan = name
		if name == "raid" then S.farm.raidArena = "Ton Room" end
		if name ~= "none" then setToggle("ParryEnabled", true) end
		for _, toggle in ipairs(MANAGED) do setToggle(toggle, PLANS[name][toggle] == true) end
	end

	-- Nothing running that a death or a teleport would ruin
	local function isFree(char)
		return LocalPlayer:GetAttribute("InRaid") == nil and LocalPlayer:GetAttribute("MissionWith") == nil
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
			for _, id in ipairs(EXP_ITEMS) do
				for _ = 1, 99 do
					if not (isAliveEpoch() and S.farm.rerollFarm and boostActive()) then break end
					local ok, used = pcall(use.InvokeServer, use, id)
					if not ok or used ~= true then break end
					task.wait(3.2) -- cooldown is 2 s for fragments, 3 s for cores
				end
			end
			task.wait(120)
			eatingExp = false
		end))
	end

	-- ---------------------------------------------------------------- ending a life

	local tengen = kit.remote("Tengen", "RemoteEvent")
	if tengen then
		regConn(tengen.OnClientEvent:Connect(function(kind, life)
			if kind ~= "Life" or type(life) ~= "table" or not ending then return end
			if life.Reincarnate ~= "open" then
				ending = false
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
		if now - diedAt < LIFE_GAP_SEC or not isFree(char) then return end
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
			if state.yen < BOOST_PRICE then return "quests", ("Saving yen for Double EXP (%d%%)"):format(math.floor(state.yen / BOOST_PRICE * 100)) end
			if not state.mayEnd then return "done", "Curse 60. Turn on Auto Reincarnate to go on" end
			return "end", "Ready to be reborn"
		end
		local nextRoll = (math.floor(state.level / LEVELS_PER_ROLL) + 1) * LEVELS_PER_ROLL
		local text = ("Curse %d, next reroll at %d"):format(state.level, nextRoll)
		-- Raids are risky on the last life
		if state.level >= RAID_FROM and state.level < RAID_TO and not (state.perma and state.lives < 2) then return "raid", text end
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
