-- [premium]
-- ============================================================================
-- FLUFFY (CALAMITY) - 09d AUTO TUTORIAL & KAITUN
-- Auto Tutorial reads the instruction on screen and does it with the game's own movement, keys and prompts. Recorded on
-- v1349 from the first step to the exit. Missing a lesson three times is fine: the game goes on with "Good enough".
-- Kaitun goes all the way: makes a character in an empty slot, tutorial, level 3, Hook Shot, then bosses with Insta Kill.
-- In the menu it only ever sends what the game's own Customize and Play buttons send. Wiping and buying are not in here.
-- ============================================================================
do (function()
	local GameAdapter, Movement = ClientCtx.GameAdapter, ClientCtx.Movement
	local ProximityPrompts = game:GetService("ProximityPromptService")
	local Tutor = { status = "Off", running = false }
	local Kaitun = { status = "Off", stage = nil }
	ClientCtx.Tutor, ClientCtx.Kaitun = Tutor, Kaitun

	local function remote(name)
		local titan = ReplicatedStorage:FindFirstChild("Titan")
		local all = titan and titan:FindFirstChild("Remotes")
		return all and all:FindFirstChild(name)
	end
	local function body()
		local char = LocalPlayer.Character
		return char, char and char:FindFirstChild("HumanoidRootPart"), char and char:FindFirstChildOfClass("Humanoid")
	end
	local function flat(v) return v * Vector3.new(1, 0, 1) end

	-- ---------------------------------------------------------------- what the screen asks for

	-- Checked from top to bottom. The left side is what the game writes, in lower case
	Tutor.RULES = {
		{ "to run.", "run" }, { "jump the pillar", "pillar" }, { "to slide", "slide" }, { "slide under", "slide" }, { "run at the wall", "wall" },
		{ "follow the marks", "marks" }, { "raise your fists", "fists" },
		{ "air combos", "air" }, { "stay behind your guard", "guard" }, { "blocking", "guard" }, { "parrying", "parry" },
		{ "dashing", "dash" }, { "perfect dodge", "dash" }, { "m1 holding", "hold" },
		{ "a critical goes", "critical" }, { "pick it up", "pickup" }, { "pick up what", "pickup" }, { "take it", "pickup" },
		{ "open your menu", "menu" }, { "click inventory", "menu" }, { "to charge", "charge" }, { "cursed energy", "charge" },
		{ "talk to them", "talk" }, { "kneel at", "kneel" }, { "to the shrine", "kneel" }, { "criticals", "punch" },
		{ "strike", "punch" }, { "in a row", "punch" }, { "exorcise it", "punch" }, { "keep going", "punch" },
		{ "follow the light", "onward" }, { "follow her light", "onward" }, { "face what waits", "onward" },
	}
	function Tutor.pick(text)
		for _, rule in ipairs(Tutor.RULES) do
			if text:find(rule[1], 1, true) then return rule[2] end
		end
		return nil
	end

	-- What the air combo lesson wants right now. A touch screen names its own buttons: LAUNCH and FOLLOW for Space
	function Tutor.air(text)
		if text:find("go after", 1, true) or text:find("jump after", 1, true) then return "follow" end
		for _, words in ipairs({ "space", "hold jump", "holding jump", "launch button", "launch after" }) do
			if text:find(words, 1, true) then return "launch" end
		end
		return "strike"
	end

	local function gui(name)
		local all = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		return all and all:FindFirstChild(name)
	end
	local function wordsOf(root)
		local out = {}
		for _, d in ipairs(root and root:GetDescendants() or {}) do
			if d:IsA("TextLabel") and d.Text ~= "" and d.Visible then out[#out + 1] = d.Text end
		end
		return table.concat(out, " "):lower()
	end
	local function press(button) -- a button of the game's own menus
		if button and type(firesignal) == "function" then pcall(firesignal, button.Activated) end
	end

	-- ---------------------------------------------------------------- moving about

	local goal, pin = nil, nil
	local held = {}
	local function key(name, down)
		local keys = GameAdapter.VirtualKeys
		if keys and held[name] ~= down then
			held[name] = down
			pcall(keys.Press, name, down)
		end
	end
	local function tap(name)
		if GameAdapter.VirtualKeys then pcall(GameAdapter.VirtualKeys.Tap, name) end
	end
	local function handlers() -- run and slide aren't keys the game's virtual keyboard knows
		if Tutor.moves == nil then
			local ok, found = pcall(function() return require(ReplicatedStorage.DynamicMovement.Modules.Controllers.InputHandlers) end)
			Tutor.moves = ok and found or false
		end
		return Tutor.moves or nil
	end
	local function run() -- our own legs, and the key the server waits for
		local char = body()
		key("Sprint", true)
		if char and char:GetAttribute("state") ~= "running" and handlers() then pcall(handlers().Sprint.Pressed) end
	end
	local function jump()
		local _, _, hum = body()
		if hum and hum.FloorMaterial ~= Enum.Material.Air then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
	local function active() return isAliveEpoch() and Tutor.running and (S.farm.kaitun or S.farm.autoTutorial) and not ClientCtx.StaffPaused and LocalPlayer:GetAttribute("InTutorial") == true end

	-- walks to a point. each(root) runs every frame and ends the walk by returning true
	local function go(to, near, seconds, each)
		goal = to
		local since, last, movedAt = os.clock(), nil, os.clock()
		held.Sprint = nil -- pressed anew each time, the server forgets it when we stand still
		while active() and os.clock() - since < seconds do
			local _, root = body()
			if not root then break end
			run()
			if flat(to - root.Position).Magnitude < near then return true end
			if each and each(root) then return true end
			if not last or (root.Position - last).Magnitude > 1 then
				last, movedAt = root.Position, os.clock()
			elseif os.clock() - movedAt > 0.5 then
				jump()
				movedAt = os.clock()
			end
			task.wait()
		end
		return false
	end

	local function cave() return Workspace:FindFirstChild("CrystalCave") end
	local function spot(name)
		local all = cave() and cave():FindFirstChild("Tutorial")
		local part = all and all:FindFirstChild(name)
		return part and part:IsA("BasePart") and part.Position or nil
	end
	-- The map holds the whole way as R001 to R279
	local function route()
		if not Tutor.way or #Tutor.way == 0 then
			Tutor.way = {}
			local all = cave() and cave():FindFirstChild("Tutorial")
			for _, d in ipairs(all and all:FindFirstChild("Route") and all.Route:GetChildren() or {}) do
				local i = tonumber(d.Name:match("%d+"))
				if i and d:IsA("BasePart") then Tutor.way[i] = d.Position end
			end
		end
		return Tutor.way
	end
	local function nearest(to)
		local best, dist = nil, math.huge
		for i, at in pairs(route()) do
			if (at - to).Magnitude < dist then best, dist = i, (at - to).Magnitude end
		end
		return best
	end
	-- along the way to a point, for as long as the screen asks for the same thing
	local function follow(to, near, want)
		local _, root = body()
		local from, till = root and nearest(root.Position), nearest(to)
		if not from or not till then return go(to, near, 6) end
		local step = till > from and 1 or -1
		while from ~= till and active() and Tutor.action() == want do
			from = from + step
			if route()[from] then go(route()[from], 5, 4) end
		end
		return active() and Tutor.action() == want and go(to, near, 6)
	end

	local function foe()
		local _, root = body()
		local world = Workspace:FindFirstChild("World")
		local best, dist = nil, 60
		for _, m in ipairs(world and world:FindFirstChild("Entities") and world.Entities:GetChildren() or {}) do
			local r, h = m:FindFirstChild("HumanoidRootPart"), m:FindFirstChildOfClass("Humanoid")
			if r and h and root and m ~= LocalPlayer.Character and h.Health > 0 and m:GetAttribute("KaisenFolk") ~= true then
				local d = (r.Position - root.Position).Magnitude
				if d < dist then best, dist = r, d end
			end
		end
		return best, dist
	end
	local function faceFoe(close)
		local _, root = body()
		local target, dist = foe()
		if not target or not root then return end
		local at = Vector3.new(target.Position.X, root.Position.Y, target.Position.Z)
		if (at - root.Position).Magnitude > 0.5 then root.CFrame = CFrame.lookAt(root.Position, at) end
		goal = close and dist > 5 and target.Position or nil
	end

	local function usePrompt(radius)
		local _, root = body()
		local best, dist = nil, radius
		for _, d in ipairs(Workspace:GetDescendants()) do
			if d:IsA("ProximityPrompt") and d.Enabled and root then
				local parent = d.Parent
				local at = parent and (parent:IsA("BasePart") and parent.Position or parent:IsA("Attachment") and parent.WorldPosition
					or parent:IsA("Model") and parent:GetPivot().Position)
				if at and (at - root.Position).Magnitude < dist then best, dist = d, (at - root.Position).Magnitude end
			end
		end
		if best and ProximityPrompts.Enabled then
			best:InputHoldBegin()
			task.wait(best.HoldDuration + 0.2)
			best:InputHoldEnd()
			task.wait(1)
		end
		return best ~= nil
	end

	-- ---------------------------------------------------------------- the lessons

	local DO = {}
	function DO.run() -- up and down in front of the pillar until the game has seen enough
		local from = spot("Spawn")
		if not from then return end
		go(from + Vector3.new(18, 0, 0), 2, 3)
		if Tutor.action() == "run" then go(from + Vector3.new(4, 0, 0), 2, 3) end
	end
	local function edge(name, dx) -- a step before or after one of the cave's marks, on the lane
		local at = spot(name)
		return at and at + Vector3.new(dx, 0, 0)
	end
	function DO.pillar()
		local pillar, after = spot("Pillar"), edge("SlideFrom", -3)
		if not pillar or not after then return end
		local _, root = body()
		if root and root.Position.X > pillar.X - 14 then go(Vector3.new(pillar.X - 19, after.Y, after.Z), 3, 4) end
		local jumped = false
		go(after, 3, 5, function(r)
			if not jumped and r.Position.X > pillar.X - 11 then
				jumped = true
				jump()
			end
		end)
		task.wait(1)
	end
	function DO.slide()
		local before, after = edge("SlideFrom", -3), edge("SlideTo", 4)
		if not before or not after then return end
		go(before, 2, 4)
		goal = nil
		task.wait(0.3)
		go(after, 3, 4, function(r)
			local char = body()
			if r.Position.X > before.X + 5 and char and not char:GetAttribute("sliding") and r.Position.X < before.X + 14 and handlers() then
				pcall(handlers().Slide.Pressed)
			end
		end)
		if handlers() then pcall(handlers().Slide.Released) end
		task.wait(1)
	end
	function DO.wall()
		local from, to = spot("WallRunFrom"), spot("WallRunTo")
		if not from or not to then return end
		go(from + Vector3.new(-14, 0, 2), 3, 5)
		local jumped = false
		-- close along the northern wall: it catches us as soon as we are in the air
		go(from + Vector3.new(-1, 0, -2.5), 2.5, 4)
		go(to + Vector3.new(7, 0, -5.5), 4, 5, function(r)
			if not jumped and r.Position.X > from.X + 2 then
				jumped = true
				jump()
			end
		end)
		task.wait(1)
	end
	function DO.marks()
		if not Tutor.sensed then
			Tutor.sensed = true
			tap("CursedSense")
		end
		local fight = spot("Fight")
		if fight then follow(fight, 10, "marks") end
	end
	function DO.onward()
		if pin then follow(pin, 6, "onward") end
		task.wait(0.3)
	end
	function DO.fists()
		tap("Weapon")
		task.wait(0.8)
	end
	function DO.punch()
		faceFoe(true)
		tap("M1")
		task.wait(0.36)
	end
	function DO.critical()
		faceFoe(true)
		tap("Critical")
		task.wait(0.6)
	end
	function DO.guard()
		faceFoe(false)
		key("Block", true)
		task.wait(0.1)
	end
	function DO.parry()
		faceFoe(false)
		tap("Block")
		task.wait(0.38)
	end
	function DO.dash()
		faceFoe(false)
		tap("Dash")
		task.wait(0.38)
	end
	function DO.hold()
		faceFoe(false)
		key("M1", true)
		task.wait(1.3)
		key("M1", false)
		task.wait(0.4)
	end
	function DO.air(text)
		local want = Tutor.air(text)
		if want == "follow" then
			key("Jump", false)
			task.wait(0.1)
			key("Jump", true)
			task.wait(0.15)
			key("Jump", false)
			task.wait(0.25)
			return
		end
		local space = want == "launch"
		key("Jump", space)
		faceFoe(not space)
		tap("M1")
		task.wait(0.36)
	end
	function DO.pickup()
		if pin then go(pin, 2.5, 6) end
		usePrompt(12)
	end
	function DO.menu() -- the lesson is over once the menu was open and shut
		LocalPlayer:SetAttribute("InMenu", true)
		task.wait(0.6)
		LocalPlayer:SetAttribute("InMenu", nil)
		task.wait(2)
	end
	function DO.charge()
		key("Charge", true)
		task.wait(0.2)
	end
	function DO.talk()
		local at = pin
		if at then follow(at, 7, "talk") end
		if usePrompt(14) and at then -- she says her line for half a minute, unless we walk off
			task.wait(1.5)
			local shrine = spot("LessonPlayer")
			go(at + (shrine and flat(shrine - at).Unit * 30 or Vector3.new(-30, 0, 0)), 5, 3)
			goal = nil
			task.wait(1)
		end
	end
	function DO.kneel()
		local shrine = cave() and cave():FindFirstChild("Tutorial") and cave().Tutorial:FindFirstChild("Shrine")
		if not shrine then return end
		local at = shrine:GetPivot().Position
		local _, root = body()
		if root and flat(at - root.Position).Magnitude > 12 then follow(at + Vector3.new(0, 0, -7), 4, "kneel") end
		usePrompt(16)
	end

	-- The scene can already be on from the talk before, on the way to the shrine. Waiting for its end there is waiting forever
	function Tutor.talking(kneeling, story, knelt) return kneeling ~= nil or story == "cave" and knelt == true end
	-- the talk at the shrine. True while there is one
	local function scene(now)
		local tour = gui("ShrineTour")
		local nextButton = tour and tour:FindFirstChild("Root") and tour.Root:FindFirstChild("Box") and tour.Root.Box:FindFirstChild("Next")
		if nextButton and nextButton.Visible then press(nextButton) end
		if LocalPlayer:GetAttribute("ShrineOpen") or LocalPlayer:GetAttribute("Kneeling") ~= nil then Tutor.knelt = true end
		if LocalPlayer:GetAttribute("ShrineOpen") then
			Tutor.shrineAt = Tutor.shrineAt or now
			if now - Tutor.shrineAt > 3 and remote("Shrine") then
				Tutor.shrineAt = now
				remote("Shrine"):FireServer("leave")
			end
			return true
		end
		-- she goes on talking after we left the shrine's menu, and by then we aren't kneeling any more
		if not Tutor.talking(LocalPlayer:GetAttribute("Kneeling"), LocalPlayer:GetAttribute("StoryScene"), Tutor.knelt) then return false end
		local talk = gui("TutorialCaveTalk")
		local text = wordsOf(talk)
		-- "You don't have to face it. Say the word and I'll take you out": the curse further in beats a new character
		if text:find("say the word", 1, true) then
			if not Tutor.leftAt and remote("Tutorial") then
				Tutor.leftAt = now
				task.wait(1.5)
				remote("Tutorial"):FireServer("Choice", "decline")
			end
		else
			local root = talk and talk:FindFirstChild("Root")
			press(root and root:FindFirstChild("Talk") and root.Talk:FindFirstChild("Button"))
		end
		task.wait(0.5)
		return true
	end

	function Tutor.action() return Tutor.pick(wordsOf(gui("Tutorial"))) end

	local HOLDS = { guard = "Block", charge = "Charge", air = "Jump" }
	function Tutor.play()
		if Tutor.running then return end
		Tutor.running, Tutor.way, Tutor.sensed, Tutor.leftAt, Tutor.shrineAt, Tutor.knelt, pin, goal = true, nil, nil, nil, nil, nil, nil, nil
		local stuckOn, stuckAt = nil, 0
		pcall(GameAdapter.init)
		local since = os.clock()
		local event = remote("Tutorial")
		local listening = event and regConn(event.OnClientEvent:Connect(function(name, data)
			if name == "CavePin" and type(data) == "table" and typeof(data.At) == "Vector3" then pin = data.At end
			if name == "CavePinOff" then pin = nil end
		end))
		-- after the game's own controls, which would stand us still again
		pcall(function()
			RunService:BindToRenderStep("CalamityTutor", Enum.RenderPriority.Input.Value + 50, function()
				local _, root, hum = body()
				local way = goal and root and flat(goal - root.Position)
				if way and hum and way.Magnitude > 0.5 then hum:Move(way.Unit, false) end
			end)
		end)
		while active() do
			-- two notices of a new account shut the keyboard off until somebody reads them
			if LocalPlayer:GetAttribute("InDialogue") and (gui("MusicAsk") or gui("DevNotice")) then LocalPlayer:SetAttribute("InDialogue", nil) end
			-- The same line for this long means we don't get any further. The log then says at which one
			local line = wordsOf(gui("Tutorial"))
			if line ~= stuckOn then
				stuckOn, stuckAt = line, os.clock()
			elseif os.clock() - stuckAt > 40 then
				stuckAt = math.huge
				ClientCtx.Diag.log("tutorial", { line = line:sub(1, 160), act = Tutor.pick(line) or "none", scene = tostring(LocalPlayer:GetAttribute("StoryScene")), knelt = Tutor.knelt == true }, true)
			end
			local ok, err = pcall(function()
				if scene(os.clock()) then
					Tutor.status = "Tutorial: talking to Aina"
					goal = nil
					return
				end
				local text = wordsOf(gui("Tutorial"))
				local act = Tutor.pick(text)
				for name, k in pairs(HOLDS) do
					if held[k] and name ~= act then key(k, false) end
				end
				if act then
					Tutor.status = ("Tutorial: %s (%d s)"):format(act, os.clock() - since)
					DO[act](text)
				elseif os.clock() - stuckAt > 6 and stuckAt < math.huge and line ~= "" and usePrompt(12) then
					Tutor.status = "Tutorial: trying what is in front of us" -- a sentence we don't know, and something to use right here
				elseif pin then
					follow(pin, 8, nil)
				else
					goal = nil
				end
			end)
			if not ok then
				ClientCtx.Diag.error("tutorial", err)
				task.wait(0.5)
			end
			task.wait()
		end
		for k, down in pairs(held) do
			if down then key(k, false) end
		end
		goal, Tutor.running = nil, false
		pcall(function() RunService:UnbindFromRenderStep("CalamityTutor") end)
		if listening then listening:Disconnect() end
		Tutor.status = LocalPlayer:GetAttribute("InTutorial") == true and "Off" or ("Tutorial done in %d s"):format(os.clock() - since)
	end
	table.insert(ClientCtx.Cleanups, function()
		Tutor.running = false
		pcall(function() RunService:UnbindFromRenderStep("CalamityTutor") end)
	end)

	-- ---------------------------------------------------------------- the menu: a character of our own

	-- 30 of 30 points. The flaws are the ones that cost a farm the least
	Kaitun.BUILD = {
		clan = "Zenin", path = "Toji",
		perks = { "SecondWind", "IronBody", "Scavenger", "QuickStudy" },
		flaws = { "Sluggish", "BrittleGuard", "CurseMagnet", "ShortWinded" },
	}
	-- Which slot, and whether the character still has to be made. `known` is what we wrote down: the slot we played, the one we began
	function Kaitun.pickSlot(slots, known)
		local best, empty = nil, nil
		-- Opened, maybe with infinite lives chosen, but nothing of a build in it yet
		local function blank(about)
			return (about.spent or 0) == 0 and #(about.perks or {}) == 0 and #(about.flaws or {}) == 0 and about.technique == nil
				and (about.clan or "None") == "None" and (about.path or "Sorcerer") == "Sorcerer"
		end
		for _, s in ipairs(slots) do
			local about = s.summary or {}
			if s.unlocked == true then
				if s.customized == true and s.buildSet == true and about.lifeMode == "infinite" then
					if s.index == known.slot then return "play", s.index end
					if about.path == Kaitun.BUILD.path and (not best or (about.level or 0) > best.level) then best = { index = s.index, level = about.level or 0 } end
				elseif s.customized ~= true and about.lifeMode ~= "perma" and (s.created == false or s.index == known.making or s.buildSet ~= true and blank(about)) then
					if not empty or s.index == known.making then empty = s.index end
				end
			end
		end
		if best then return "play", best.index end
		if empty then return "create", empty end
		return nil
	end
	-- Is the new special worth more than the one we have? `fits` says whether the build can live with it, `rank` 1 is the rarest
	function Kaitun.betterSpecial(new, old, fits, rank)
		if not new or not fits(new) then return false end
		return not old or not fits(old) or rank(new) < rank(old)
	end
	local function has(list, want)
		for _, id in ipairs(type(list) == "table" and list or {}) do
			if id == want then return true end
		end
		return false
	end
	-- Locking is for good, so everything has to be there first, and nothing else
	function Kaitun.sameBuild(slot)
		local b = Kaitun.BUILD
		if slot.clan ~= b.clan or slot.path ~= b.path then return false end
		for _, kind in ipairs({ "perks", "flaws" }) do
			if type(slot[kind]) ~= "table" or #slot[kind] ~= #b[kind] then return false end
			for _, id in ipairs(b[kind]) do
				if not has(slot[kind], id) then return false end
			end
		end
		return true
	end

	local NOTE = "Fluffy/calamity/kaitun.json"
	local function notes()
		local ok, all = pcall(function() return HttpService:JSONDecode(readfile(NOTE)) end)
		all = ok and type(all) == "table" and all or {}
		local me = tostring(LocalPlayer.UserId)
		if type(all[me]) ~= "table" then all[me] = {} end
		return all[me], all
	end
	local function noteDown(changes)
		local mine, all = notes()
		for k, v in pairs(changes) do mine[k] = v or nil end
		pcall(function()
			for _, folder in ipairs({ "Fluffy", "Fluffy/calamity" }) do
				if not isfolder(folder) then makefolder(folder) end
			end
			writefile(NOTE, HttpService:JSONEncode(all))
		end)
	end

	local function going() return isAliveEpoch() and S.farm.kaitun and not ClientCtx.StaffPaused end
	local function menuRemote(name)
		local folder = ReplicatedStorage:FindFirstChild("MenuCutscene")
		folder = folder and folder:FindFirstChild("Remotes")
		return folder and folder:FindFirstChild(name)
	end
	local function ask(...)
		if not going() then error("switched off", 0) end
		local slot = menuRemote("Slot")
		if not slot then error("the menu isn't ready", 0) end
		task.wait(0.35)
		local ok, answer = pcall(slot.InvokeServer, slot, ...)
		return ok and answer or nil
	end
	-- Answers of the kind { ok, slot, why }
	local function change(what, ...)
		local r = ask(what, ...)
		if type(r) ~= "table" or r.ok ~= true or type(r.slot) ~= "table" then
			error(("%s was refused (%s)"):format(what, tostring(type(r) == "table" and r.why or "no answer")), 0)
		end
		return r.slot
	end

	-- The free rolls only, never the ones somebody has saved up or bought
	local function rollSpecial(slot)
		local specials = require(ReplicatedStorage.Sorcerer.Specials)
		local function fits(id) return (specials.Fits(Kaitun.BUILD, id)) == true end
		local function rank(id)
			for i, tier in ipairs(specials.Tiers) do
				if specials.List[id] and tier.Id == specials.List[id].Tier then return i end
			end
			return math.huge
		end
		for _ = 1, 6 do
			if slot.specialLocked == true then return slot end
			if slot.specialPending == nil then
				if specials.FreeLeft(slot) <= 0 then break end
				slot = change("SpecialRoll")
			end
			if slot.specialPending ~= nil then
				local take = Kaitun.betterSpecial(slot.specialPending, slot.special, fits, rank)
				slot = change("SpecialTake", take, take)
			end
		end
		if slot.special ~= nil and slot.special ~= "None" and not fits(slot.special) then
			error("this slot's special rules out No Cursed Energy", 0)
		end
		return change("SpecialLock")
	end

	function Kaitun.create(index)
		local slot = ask("Select", index)
		if type(slot) ~= "table" or slot.index ~= nil and slot.index ~= index then error("couldn't open slot " .. index, 0) end
		if slot.customized == true or slot.lifeMode == "perma" then error(("slot %d is taken"):format(index), 0) end
		noteDown({ making = index })
		if slot.lifeMode ~= "infinite" then
			slot = ask("LifeMode", "infinite")
			if type(slot) ~= "table" or slot.lifeMode ~= "infinite" then error("infinite lives were refused", 0) end
		end
		if slot.buildSet ~= true then
			Kaitun.status = "New character: rolling the special"
			slot = rollSpecial(slot)
			Kaitun.status = "New character: picking the build"
			if slot.allegiance == nil then slot = change("Allegiance", "sorcerer") end
			for _, id in ipairs(Kaitun.BUILD.flaws) do
				if not has(slot.flaws, id) then slot = change("Flaw", id, true) end
			end
			if slot.clan ~= Kaitun.BUILD.clan then slot = change("Clan", Kaitun.BUILD.clan) end
			if slot.path ~= Kaitun.BUILD.path then slot = change("Path", Kaitun.BUILD.path) end
			for _, id in ipairs(Kaitun.BUILD.perks) do
				if not has(slot.perks, id) then slot = change("Perk", id, true) end
			end
			if not Kaitun.sameBuild(slot) then error("the build came out different, nothing was locked", 0) end
			slot = change("LockBuild")
		end
		Kaitun.status = "New character: finishing"
		local look = require(ReplicatedStorage.Sorcerer.Look).Sanitize(slot.look)
		if not ask("Look", look) or not ask("Finish") then error("couldn't finish the character", 0) end
		noteDown({ making = false, slot = index })
	end

	function Kaitun.play(index)
		if type(ask("Select", index)) ~= "table" then error("couldn't open slot " .. index, 0) end
		noteDown({ slot = index })
		local skip = ask("TutorialAsk") == true -- the game offers that to accounts that have been through it
		if not going() then return end
		local play, refused = menuRemote("Play"), nil
		local listening = play.OnClientEvent:Connect(function(ok, why)
			if ok == false then refused = tostring(why or "couldn't travel") end
		end)
		Kaitun.status = ("Joining the game with slot %d"):format(index)
		play:FireServer(skip)
		local since = os.clock()
		while going() and not refused and os.clock() - since < 45 do task.wait(0.5) end
		listening:Disconnect()
		if going() then error(refused or "the game didn't answer", 0) end
	end

	function Kaitun.menu()
		if os.clock() < (Kaitun.menuAt or 0) then return end
		local answer = ask("List")
		if type(answer) ~= "table" or type(answer.slots) ~= "table" then
			Kaitun.status = "Waiting for the slots..."
			return
		end
		local what, index = Kaitun.pickSlot(answer.slots, (notes()))
		if not what then
			Kaitun.status = "No empty slot. Pick a character yourself, Kaitun goes on in game"
			Kaitun.menuAt = os.clock() + 10
			return
		end
		for left = 5, 1, -1 do -- time to switch it off
			Kaitun.status = ("%s slot %d in %d s"):format(what == "create" and "Making a character in" or "Playing", index, left)
			task.wait(1)
			if not going() then return end
		end
		local ok, err = pcall(function()
			if what == "create" then Kaitun.create(index) end
			Kaitun.play(index)
		end)
		if not ok and going() then
			Kaitun.tries = (Kaitun.tries or 0) + 1
			Kaitun.menuAt = Kaitun.tries >= 3 and math.huge or os.clock() + 15
			Kaitun.status = ("%s: %s"):format(Kaitun.tries >= 3 and "Stopped" or "Trying again", tostring(err))
			ClientCtx.Diag.error("kaitun menu", err)
		end
	end

	-- ---------------------------------------------------------------- the whole way

	Kaitun.SKILL, Kaitun.LEVEL, Kaitun.OUTPUT = "str_hook", 3, 5
	-- What comes next for a character
	function Kaitun.decide(state)
		if state.tutorial then return "tutorial" end
		if not state.world or state.cave then return "wait" end -- let out, but the trip to the real map takes a few seconds
		if state.life ~= "infinite" then return "perma" end -- bosses kill us now and then, three lives would be gone in minutes
		if state.owned then return state.harden and "harden" or "farm" end
		if state.level < Kaitun.LEVEL then return "level" end
		return "skill"
	end

	-- Five minutes at most, a job that hangs must not hold up everything else
	function Kaitun.midJob(stage, job, seconds)
		return job ~= nil and seconds < 300 and (stage == "skill" or stage == "harden" or stage == "farm")
	end

	local function number(name) return tonumber(LocalPlayer:GetAttribute(name)) or 0 end
	-- At level 3 the points only fill part of Defense. The first bosses bring the rest, then one more trip fills it
	function Kaitun.needsDefense(have, cap, points) return cap > have and points >= cap - have end
	function Kaitun.look()
		local _, root = body()
		return {
			cave = cave() ~= nil and root ~= nil and root.Position.X < -20000,
			tutorial = LocalPlayer:GetAttribute("InTutorial") == true, world = LocalPlayer:GetAttribute("InWorld") == true,
			life = LocalPlayer:GetAttribute("LifeMode"), energy = LocalPlayer:GetAttribute("Energy"), level = number("Level"),
			harden = Kaitun.hardenedAt ~= number("StatCap") and LocalPlayer:GetAttribute("InBossFight") == nil
				and Kaitun.needsDefense(number("Defense"), number("StatCap"), number("InvestmentPoints")),
			owned = (tostring(LocalPlayer:GetAttribute("TreeOwned") or "") .. ","):find(Kaitun.SKILL .. ",", 1, true) ~= nil,
		}
	end

	local function switch(id, on)
		local toggle = ClientCtx.Library and ClientCtx.Library.Toggles[id]
		if toggle and toggle.Value ~= on then toggle:SetValue(on) end
	end
	local function kneel()
		local ok, shrines = pcall(function() return require(ReplicatedStorage.Titan.Shrine) end)
		if not ok then return false end
		local since = os.clock()
		while isAliveEpoch() and S.farm.kaitun and os.clock() - since < 60 do
			if LocalPlayer:GetAttribute("Kneeling") ~= nil then return true end
			local char, root, hum = body()
			local best, at, dist = nil, nil, math.huge
			for _, s in ipairs(CollectionService:GetTagged("Shrine")) do
				local okPlace, place = pcall(shrines.KneelOf, s)
				if root and okPlace and typeof(place) == "CFrame" and s:IsDescendantOf(Workspace) and (place.Position - root.Position).Magnitude < dist then
					best, at, dist = s, place.Position, (place.Position - root.Position).Magnitude
				end
			end
			if not best or not hum or hum.Health <= 0 then
				task.wait(0.5)
			elseif dist > 6 then
				Movement.setFarmDriving(true)
				Movement.stepTowardPoint(char, root, at + Vector3.new(0, 2.5, 0), S.move.tweenSpeed, RunService.Heartbeat:Wait(), 22)
			else
				Movement.setFarmDriving(false)
				for _, d in ipairs(best:GetDescendants()) do
					if d:IsA("ProximityPrompt") and d.Enabled then
						d:InputHoldBegin()
						task.wait(d.HoldDuration + 0.1)
						d:InputHoldEnd()
						break
					end
				end
				task.wait(1.6)
			end
		end
		Movement.setFarmDriving(false)
		return false
	end
	-- Output to 5 and the skill itself. What is left makes us harder to kill
	function Kaitun.learn()
		if not kneel() then return end
		task.wait(0.6)
		local invest, buy = remote("InvestStat"), remote("TreeBuy")
		local function raise(stat, to)
			for _ = 1, 12 do
				local have, points = number(stat), number("InvestmentPoints")
				local add = math.min(10, to - have, points)
				if not invest or add <= 0 then return end
				pcall(invest.InvokeServer, invest, stat, add)
				task.wait(0.6)
				if number(stat) <= have then return end
			end
		end
		-- Without cursed energy Output is held at 0, and the game then asks for 0 (SkillTree.OutputNeeded)
		if LocalPlayer:GetAttribute("Energy") ~= "none" then raise("Output", Kaitun.OUTPUT) end
		if buy and not Kaitun.look().owned then pcall(buy.InvokeServer, buy, Kaitun.SKILL) end
		task.wait(0.8)
		if not Kaitun.look().owned then
			Kaitun.learnBackoffUntil = os.clock() + 30
		end
		local filled = Kaitun.needsDefense(number("Defense"), number("StatCap"), number("InvestmentPoints"))
		raise("Defense", math.max(number("StatCap"), 1))
		if filled then Kaitun.hardenedAt = number("StatCap") end -- whatever came of it, not twice
		if remote("Shrine") then remote("Shrine"):FireServer("leave") end
		task.wait(1)
	end

	local SAY = {
		wait = "Waiting for the character...", level = "Leveling up for Hook Shot", skill = "Learning Hook Shot", harden = "Filling Defense", farm = "Farming bosses",
		perma = "Stopped: only for infinite lives",
	}
	-- Each stage sets the switches once, so whatever somebody changes afterwards stays that way
	local ENTER = {
		level = function()
			switch("FarmAutoBoss", false)
			switch("ParryEnabled", true)
			-- One phone job pays about a whole level. Side quests start with wanted posters, and those people can get away
			switch("FarmAutoClanQuests", false)
			switch("FarmAutoPhoneJobs", true)
		end,
		harden = function() switch("FarmAutoBoss", false) end,
		farm = function()
			switch("FarmAutoClanQuests", false)
			switch("FarmAutoPhoneJobs", false)
			for _, id in ipairs({ "ParryEnabled", "InstaKillEnabled", "FarmAutoFood", "FarmBossSkipRewardCd", "FarmBossHop", "FarmAutoBoss" }) do switch(id, true) end
		end,
	}
	local function step(now)
		local stage = Kaitun.decide(Kaitun.look())
		if Kaitun.jobbed and LocalPlayer:GetAttribute("MissionCallId") == nil then Kaitun.jobbed, Kaitun.stage = nil, nil end
		if stage ~= Kaitun.stage then
			Kaitun.stage, Kaitun.since = stage, now
			if ENTER[stage] then ENTER[stage]() end
		end
		Kaitun.status = stage == "tutorial" and Tutor.status or SAY[stage]
		if stage == "tutorial" then
			Tutor.play()
		elseif stage == "level" then
			-- No level for this long: the other kind of work, and back again
			if now - Kaitun.since > 240 then
				local toggles = ClientCtx.Library and ClientCtx.Library.Toggles
				local jobs = toggles and toggles.FarmAutoPhoneJobs
				local quests = jobs ~= nil and jobs.Value == true
				Kaitun.since = now
				switch("FarmAutoPhoneJobs", not quests)
				switch("FarmAutoClanQuests", quests)
			end
		elseif Kaitun.midJob(stage, LocalPlayer:GetAttribute("MissionCallId"), now - Kaitun.since) then
			-- Level 3 comes in the middle of a job. Its place can be shut off from the map with the shrines, and the server
			-- lets nobody change servers from there (both seen live). So the job gets finished first
			switch("FarmAutoClanQuests", false)
			switch("FarmAutoPhoneJobs", true)
			Kaitun.status, Kaitun.jobbed = "Finishing the job first", true
		elseif stage == "skill" or stage == "harden" then
			if now < (Kaitun.learnBackoffUntil or 0) then
				Kaitun.status = "Waiting before retrying Hook Shot..."
				return
			end
			switch("FarmAutoClanQuests", false)
			switch("FarmAutoPhoneJobs", false)
			switch("FarmAutoStats", false)
			switch("FarmEnabled", false)
			if not Movement.isLocalInCombat(LocalPlayer.Character) or now - Kaitun.since > 25 then Kaitun.learn() end
		end
	end

	function Kaitun.set(on)
		S.farm.kaitun = on == true
		if not on and not S.farm.autoTutorial then Tutor.running = false end
		Kaitun.stage, Kaitun.menuAt, Kaitun.tries, Kaitun.learnBackoffUntil = nil, nil, nil, nil
		Kaitun.status = on and "Starting..." or "Off"
		if on then ClientCtx.setupAutoReexec() end
	end
	function Tutor.set(on)
		S.farm.autoTutorial = on == true
		if not on and not S.farm.kaitun then Tutor.running = false end
		Tutor.status = on and "Waiting for the tutorial" or "Off"
	end
	regTask(task.spawn(function()
		while isAliveEpoch() do
			task.wait(1)
			if not ClientCtx.StaffPaused then
				if S.farm.kaitun and not ClientCtx.PersonCheck() then
					local ok, err = pcall(ClientCtx.PlaceRole == "menu" and Kaitun.menu or step, os.clock())
					if not ok then ClientCtx.Diag.error("kaitun", err) end
				elseif S.farm.autoTutorial and LocalPlayer:GetAttribute("InTutorial") == true then
					Tutor.play()
				end
			end
		end
	end))
	-- the status of a tutorial that runs inside step()
	function Kaitun.line()
		if Tutor.running then return Tutor.status end
		return S.farm.kaitun and Kaitun.status or S.farm.autoTutorial and Tutor.status or "Off"
	end
end)() end
-- [/premium]
