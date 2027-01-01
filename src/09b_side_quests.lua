-- ============================================================================
-- FLUFFY (CALAMITY) - 09b SIDE QUESTS
-- Titan/Pay.luau pays each activity as a share of a whole level: job 0.95, story quest 0.80,
-- clan work 0.70, bounty 0.40, curse kill 0.065. So this takes story quests while any are on offer,
-- then NPC bounties, then keeps asking the clan for work, which never runs out.
--
--   Side.step()       finish what is active, otherwise fetch the next one
--   Side.talk()       hold a story conversation and pick the answer that moves the quest on
--   Side.askKaisen()  the same for the wandering NPCs, who hand out clan work
--   Side.stepBounty() take a wanted poster and hunt that NPC down
--   Side.stepHeavenly() "Half a Restriction", the four chapters that finish a Heavenly Restriction
--
-- The server refuses clan work while a story quest is active, so only one runs at a time.
-- ============================================================================
local Side = { status = "Idle", done = 0, xp = 0, startedAt = os.clock() }
ClientCtx.SideQuests = Side

do (function()
	local Movement = ClientCtx.Movement
	local kit      = ClientCtx.Automation.kit

	local TALK_REACH  = 6.0
	local LINE_SEC    = 0.45 -- time a player needs to click through one line
	local SKIP_SEC    = 300  -- an offer that led nowhere
	local CLAN_AGAIN  = 95   -- ClanWork.K.Again is 90
	local CLAN_SEATS  = { Zenin = Vector3.new(942, 103, -665) } -- seen live on v1328

	local StoryMod, ClansMod
	pcall(function() StoryMod = require(ReplicatedStorage.Titan.Story) end)
	pcall(function() ClansMod = require(ReplicatedStorage.Titan.Kaisen.Clans) end)

	local skipUntil  = {}   -- [person id] = clock
	local failures   = {}   -- [person id] = talks in a row that led nowhere
	local busy       = false
	local nextTalkAt = 0
	local clanAt     = 0    -- no clan work before this
	local arrivedAt  = nil  -- standing at a clan post since
	local postIndex  = 1
	local lastTakeAt = 0
	local shopSince  = nil  -- waiting at a food shop without a keeper

	local function decode(attribute)
		local raw = LocalPlayer:GetAttribute(attribute)
		if type(raw) ~= "string" or raw == "" then return nil end
		local ok, value = pcall(HttpService.JSONDecode, HttpService, raw)
		return ok and type(value) == "table" and value or nil
	end

	-- XP earned this session. Level, Exp and ExpNext change one after another, so compare them once they settle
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
				-- shortcut: levels skipped in one go count as the first one's size, exact would need the level curve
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

	-- ---------------------------------------------------------------- talking

	-- Nearest answer that does something for a quest: returns the server action and how many lines it takes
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

	-- Calls onResult(true) when an answer was sent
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

	-- choose(choices, picked) returns the Option id to answer with, asked again on every reply until it returns nil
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

	-- ---------------------------------------------------------------- moving

	-- true once we stand within reach; otherwise keeps travelling
	local SETTLE_SEC = 0.6 -- the server ignored talks sent 0.1 s after a teleport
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

	-- ---------------------------------------------------------------- story offers

	-- Best XP per step among the quests this person can give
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
				-- Accepted quests leave the offer list. No answer twice means it's locked for our grade
				failures[who] = sent and 0 or (failures[who] or 0) + 1
				skipUntil[who] = os.clock() + (sent and 20 or failures[who] >= 2 and SKIP_SEC or 5)
			end)
		end
		return true
	end

	-- ---------------------------------------------------------------- accepted quests

	local STUCK_SEC = 150 -- one step without any change
	local progress = { key = nil, since = 0 }
	local setAside = {}   -- [quest id] = clock; stuck quests wait while others run
	local lastTrackAt = 0

	-- "Exorcise curses anywhere" depends on luck, so it waits until nothing else is left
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

	-- ---------------------------------------------------------------- clan work

	-- Clan members walk between the seat and these road posts
	local function clanPosts(clan)
		local posts = { CLAN_SEATS[clan] }
		for _, stop in ipairs(ClansMod.Stops[clan] or {}) do
			posts[#posts + 1] = Vector3.new(stop.At[1], 110, stop.At[2]) -- x and z only; we drop to the ground there
		end
		return posts
	end

	-- The clan's own story quest pays more than its errands, so it goes first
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
			if now - arrivedAt > 6 then -- they load in a few seconds after we arrive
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

	-- Any errand is a chain of pins: a person to talk to, a thing to pick up, a trail, a curse or a post to hold
	local function stepClanJob(myChar, myHrp, job, dt, now)
		local title = tostring(job.Title or "Clan work")
		local key = tostring(job.Id) .. tostring(job.State) .. tostring(LocalPlayer:GetAttribute("ClanJob"))
		if clanProgress.key ~= key then
			clanProgress.key, clanProgress.since, clanProgress.stuck = key, now, nil
		elseif now - clanProgress.since > CLAN_STUCK_SEC then
			clanProgress.stuck = true
			-- Route back to the clan NPC to drop the stalled job via chooseClanTalk instead of deadlocking forever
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

		-- Scouts have to go down, not die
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

	-- ---------------------------------------------------------------- Kagemura's first job

	-- A new curse user has no map quests: Story/Pack_Finds opens them after one finished job.
	-- Kagemura hands out drop, cleanup, collection, lift or hit at random, all as a chain of pins
	local BROKER = Vector3.new(415, 16.5, -2495.5) -- in front of his table, seen live on v1328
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
		for _, vendor in ipairs(CollectionService:GetTagged("BM_Vendor")) do -- area queries skip his body
			if vendor:GetAttribute("Name") == "Kagemura" then prompt = vendor:FindFirstChild("StandingTalk", true) end
		end
		if not prompt then return end
		kit.setStatus(label)
		busy, brokerTalk = true, nil
		Side.holdDialogue = true -- this talk runs in the game's own window, so it must stay open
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

	-- Answers that belong to Kagemura's errand mention him, the rest is small talk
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

	-- ---------------------------------------------------------------- resting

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

	-- Heals between fights instead of walking into the next one half dead
	local function stepRest(myChar, myHrp, myHum, now)
		local ratio = myHum.Health / math.max(myHum.MaxHealth, 1)
		resting = not Movement.isLocalInCombat(myChar) and ratio < (resting and REST_UNTIL or REST_BELOW)
		if resting then rest(myChar, myHrp, ratio, now) end
		return resting
	end

	-- ---------------------------------------------------------------- eating

	local FoodMod
	pcall(function() FoodMod = require(ReplicatedStorage.Titan.Food) end)
	local HUNGRY      = 35
	local BUY_COUNT   = 5 -- Food.K.MostAtOnce
	local eatAt       = 0
	local bagEmpty    = false
	local eating      = false
	local buyingAt    = nil

	-- UseItem answers true, or false and "none" when we don't carry it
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
				if ok and why ~= "none" then blocked = true break end -- in a fight or busy: says nothing about the bag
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

	-- Returns true only while it's on the way to buy something
	function Side.stepFood(myChar, myHrp, dt, now, free)
		if (tonumber(LocalPlayer:GetAttribute("Hunger")) or 100) >= HUNGRY then return false end
		if Movement.isLocalInCombat(myChar) then return false end
		if now >= eatAt then
			eatAt = now + 45
			eatFromBag()
		end
		-- Stay at the counter until the shop has answered. The boss farm walked off after a frame, the shop said "far", and we
		-- crossed the map to the next one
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
			if goTo(myChar, myHrp, pin, 18, dt, "Getting food") then -- at 12 it hovered around the edge and never arrived
				shopSince = shopSince or now
				if now - shopSince > 8 then -- nobody behind the counter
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
				task.wait(1.5) -- right after arriving the shop answers "far"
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

	-- ---------------------------------------------------------------- escaping

	local ESCAPE_HP    = 0.35
	local BOSS_NEAR    = 70
	local BOSS_BACKOFF = 120 -- they walk back to their spot in the meantime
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

	-- Closest quiet place in the open world, out of reach of whoever is chasing us
	local function findRefuge(pos)
		local best, bestDist = nil, math.huge
		local places = ReplicatedStorage.Titan:FindFirstChild("NegativityState")
		for _, place in ipairs(places and places:GetChildren() or {}) do
			local anchor = place:GetAttribute("Anchor")
			if place:GetAttribute("Site") == "overworld" and place:GetAttribute("Kind") ~= "safe" -- no entry to safe zones in combat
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

	-- ---------------------------------------------------------------- journal

	-- The journal knows where wanted people were last seen, and pays XP for codex pages nobody claimed yet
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

	-- ---------------------------------------------------------------- Heavenly Restriction

	-- Titan/Awakening.luau: awk1 to awk4, for the Maki path only. The journal hands out each chapter and takes the report,
	-- so nobody from the clan has to be found
	local HEAVENLY_GATES = { 25, 30, 35, 40 }
	local ACT_EVERY      = 6
	local actAt          = -math.huge
	Side.lastChapter     = 4 -- set lower to stop before the end

	-- Presses the journal's own button on a chapter ("Take it", "Send word"). True once pressed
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
				journal.entries = {} -- old now, the next list says what came of it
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
		-- Running from Naoya would throw the fight away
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

	-- ---------------------------------------------------------------- bounties

	local BountyMod
	pcall(function() BountyMod = require(ReplicatedStorage.Titan.Bounty) end)
	local NOTICEBOARD = Vector3.new(134.5, 0.2, 1177.5) -- Kagenuma, seen live on v1328
	local LOST_SEC    = 60
	local searchingSince = nil

	-- Wanted NPCs only. Posters of real players are never taken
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

	-- ---------------------------------------------------------------- coordinator

	-- Returns true while it owns the character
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
		-- The reroll farm lives on map quests alone: bounties and clan work pay less for the same time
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
