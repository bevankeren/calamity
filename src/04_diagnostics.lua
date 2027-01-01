-- FLUFFY (CALAMITY) 04 DIAGNOSTICS: what the script saw and did, kept on disk and sent to the developer in batches.
-- Shared between Beverly scripts: only the CONFIG block below belongs to one game.
-- Disclosed on the Settings toggle and switched off there. Never records chat, other players' names, or anything secret.
do (function()
	local ClientCtx = ClientCtx or rawget(_G, "__ClientCtxNS")
	local CONFIG = {
		script = "Calamity",
		folder = "Fluffy/Calamity",
		-- A relay that commits each batch to a private GitHub repo (worker.js). "" keeps the logs on this device only.
		-- Never paste a webhook or token here: anyone can read it from the script
		endpoint = "https://fluffy-diagnostics.bevanalqa.workers.dev",
	}
	local Diag = { enabled = true, sent = 0, failed = 0, pending = 0 }
	ClientCtx.Diag = Diag

	local Players, HttpService = game:GetService("Players"), game:GetService("HttpService")
	local RunService, UserInputService = game:GetService("RunService"), game:GetService("UserInputService")
	local LocalPlayer = Players.LocalPlayer
	local alive = ClientCtx.isAliveEpoch or ClientCtx.isAlive
	local EVERY, CHECKPOINT, MAX_EVENTS, MAX_BYTES, KEEP_FILES, KEEP_UNSENT, PER_SECOND = 120, 30, 1500, 1800000, 30, 20, 40

	--[[pure]]
	-- One event kind going wild must not push everything else out of the buffer
	local function allow(rates, name, now, limit)
		local rate = rates[name]
		if not rate or now - rate.at >= 1 then
			rates[name] = { at = now, count = 1 }
			return true
		end
		rate.count = rate.count + 1
		return rate.count <= limit
	end
	-- A Discord webhook message with the log attached as a file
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
	-- Other players stay anonymous even where a name is part of a longer text. names: user names and ids, any word.
	-- shown: display names, whole text only, because "Katana" can be a display name too
	local function mask(text, names, shown)
		if shown[text] then return "player" end
		return (text:gsub("[%w_]+", names))
	end
	-- Whatever was logged comes out as something JSON can carry: short numbers, valid text, no loops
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
		local list = count == #value -- holes or mixed keys would break the encoder
		for k, v in pairs(value) do
			if not list then
				k = tostring(k)
				if names then k = mask(k, names, shown) end
			end
			out[k] = tidy(v, depth, names, shown)
		end
		return out
	end
	--[[/pure]]

	local buffer, bytes, dropped, suppressed, part, worth, dirty = {}, 0, 0, 0, 0, false, false
	local spent = 0 -- seconds the logger itself used since the last env record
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

	-- every file the logger owns, oldest first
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

	-- number: which batch of this session this is, what the analyzer tells copies apart by. Every event is text already,
	-- so even a full batch costs no frame
	local function encode(number)
		local ok, head = pcall(HttpService.JSONEncode, HttpService, tidy(header(number)))
		if not ok then Diag.lastError = tostring(head) return nil end
		return ('{"header":%s,"dropped":%d,"suppressed":%d,"events":[%s]}'):format(head, dropped, suppressed, table.concat(buffer, ","))
	end

	-- event: a short name. data: a small flat table. important: true when the batch is worth sending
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
			-- the relay refuses more than 2 MB: the oldest go, a tenth at a time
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

	-- things too frequent to log one by one, summed into the next env record
	function Diag.tally(name, amount)
		tallies[name] = (tallies[name] or 0) + (amount or 1)
	end

	-- A batch leaves the outbox only once the other side took it, so a failed send is tried again
	local function post(name, content, note)
		if not Diag.hasEndpoint or not send or inFlight[name] then return end
		inFlight[name] = true
		local boundary = "fluffy" .. session .. tostring(math.random(1000, 9999))
		local message = HttpService:JSONEncode({
			content = ("%s v%s, %s (%d), %s"):format(CONFIG.script, ClientCtx.Version, LocalPlayer.Name, LocalPlayer.UserId, note),
		})
		task.spawn(function() -- not registered: the last batch has to survive Unload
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

	-- batches from before: a failed send, or what was saved before a crash or kick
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

	-- a crash or a kick runs no cleanup, so what is not sent yet is put on disk now and then
	local function checkpoint()
		if not Diag.enabled or not Diag.hasEndpoint or not dirty or not worth then return end
		dirty = false
		local content = encode(part + 1) -- the batch that would have gone out next
		if content then keep(outbox, "partial_" .. session .. ".json", content, KEEP_UNSENT) end
	end

	function Diag.setEnabled(on)
		Diag.enabled = on
		if not on then
			buffer, bytes, worth, dirty, Diag.pending = {}, 0, false, false, 0
			pcall(function() for _, name in ipairs(files(outbox)) do remove(outbox, name) end end) -- nothing queued may still go out
		end
		pcall(function()
			if not isfolder("Fluffy") then makefolder("Fluffy") end
			if not isfolder(CONFIG.folder) then makefolder(CONFIG.folder) end
			writefile(prefs, HttpService:JSONEncode({ off = not on }))
		end)
	end

	-- One line for the menu, so it is always visible what happens with the data
	function Diag.describe()
		if not Diag.enabled then return "Diagnostics off" end
		if not Diag.hasEndpoint then return ("Saved on this device, %d waiting"):format(Diag.pending) end
		return ("Sent %d, failed %d, %d waiting"):format(Diag.sent, Diag.failed, Diag.pending)
	end

	-- For what the script catches with pcall: each distinct message once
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
	-- keeps a menu label up to date with describe()
	function Diag.show(label)
		every(5, function()
			local text = Diag.describe()
			if label.Text ~= text then label:SetText(text) end
		end)
	end
	-- frame rate and ping, so a late press can be told apart from a slow machine
	local frames, total, worst = 0, 0, 0
	ClientCtx.regConn(RunService.Heartbeat:Connect(function(dt)
		frames, total, worst = frames + 1, total + dt, math.max(worst, dt)
	end))
	local function ping()
		local ok, value = pcall(function() return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue() end)
		return ok and value or nil
	end
	-- SAMPLES: what is needed to correct a catalog. The moment we are hit or defend, every attacker near us is written
	-- down with the clips it plays (AnimationId, how far into the clip) and where we stand seen from it. Damage and the
	-- attacker's clip reach us after the same delay, so that position is the real hit time, whatever the ping.
	-- While somebody is close, each attack is followed from its start: where we stood at the cast, when we entered and left
	-- its catalog hitbox, and the way in between ("trail"). That tells a wrong hitbox from walking into a right one late.
	-- An attack that passes its hit time without touching us is written down as "clear", one that stops before it as "cut"
	-- (a feint): hits show how large a hitbox is at least, clears show where it ends.
	-- ClientCtx.catalogEntry(id), when there is one, says what the catalog holds: a table, or the name of a list
	local RADIUS, MAX_ATTACKERS, MAX_CLIPS, FLAT = 45, 6, 4, Vector3.new(1, 0, 1)
	local quiet = { [Enum.AnimationPriority.Core] = true, [Enum.AnimationPriority.Idle] = true, [Enum.AnimationPriority.Movement] = true }
	local cards, lastSample, lastLook, lastPress, lastHit, minGap = {}, -10, -10, nil, -10, 0.05
	local function sincePress(now) return lastPress and now - lastPress end
	-- what is known about a clip, read once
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
	-- the clips one attacker plays. Walking and idling only count when nothing else plays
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
	-- who could attack us. Looked up twice a second in a fight and every 2 s else, the list is shared by everything below
	local near, nearAt = {}, -10
	local homes = setmetatable({}, { __mode = "k" }) -- the folders characters live in, ours first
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
		-- a crowded map fills that query before it reaches everybody, so the folders of characters are read as well.
		-- Some games put the rig that attacks inside the enemy's model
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
	-- a boss changes its timing with its phase: health left and whatever the game calls it on the model
	local PHASE = { "phase", "stage", "enrag", "rage", "awaken", "mode", "form" }
	local function condition(foe)
		if not foe.model then return nil end
		local out = {}
		if foe.body:IsA("Humanoid") and foe.body.MaxHealth > 0 then out.hp = foe.body.Health / foe.body.MaxHealth end
		-- the models of this game are named by a random id, so a boss is only known by its attribute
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
	-- the space between an attacker and us, in studs, seen from the attacker
	local function space(foe, root)
		local base = foe.base
		local at, apart = base.CFrame:PointToObjectSpace(root.Position), (base.Position - root.Position) * FLAT
		local drift = base.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity - base.AssemblyLinearVelocity)
		return {
			who = foe.who, scale = foe.scale, size = foe.size, dist = at.Magnitude, ahead = -at.Z, side = at.X, up = at.Y,
			-- where the next moment takes us: with lag the server saw us a little further back along this
			driftAhead = -drift.Z, driftSide = drift.X,
			-- degrees between where we look and the attacker: a guard only covers the front
			facing = apart.Magnitude > 0.1 and math.deg(math.acos(math.clamp((root.CFrame.LookVector * FLAT).Unit:Dot(apart.Unit), -1, 1))) or 0,
		}
	end
	-- hit with nobody swinging: what moves or was put there around us, for areas and projectiles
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
		if not Diag.enabled or now - lastSample < minGap then return end -- one hit can be reported twice
		if outcome == "hit" then -- by the health bar and by the server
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
			-- those who attack first, then the closest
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
	-- Follows the attacks around us, 20 times a second while somebody is within RADIUS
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
		-- a hold: the clip plays but stands still. took: real seconds since the cast, unlike the clip's own time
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
	local running = {} -- trails of clips that still play, to notice the ones that stop early
	local function look()
		local now = os.clock()
		if not Diag.enabled or now - lastLook < minGap * 0.9 then return end
		lastLook = now
		local root = ourRoot()
		if not root then return end
		for i = #waiting, 1, -1 do
			local one = waiting[i]
			if math.abs(lastSample - one.seenAt) < 0.35 then table.remove(waiting, i) -- it did touch us, or we answered it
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
	-- call it when the script guards or dodges: an attack that then misses says nothing about its hitbox
	function Diag.pressed()
		lastPress = os.clock()
	end
	-- for scripts that name their events: what the server confirmed becomes a sample, DEF_* is our own press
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
			-- bleeding, burning and hunger take small bites
			if lost > math.max(hum.MaxHealth * 0.015, 1) then Diag.sample("hit", { lost = lost, left = new, max = hum.MaxHealth }) end
		end))
	end
	if LocalPlayer.Character then task.spawn(watch, LocalPlayer.Character) end
	ClientCtx.regConn(LocalPlayer.CharacterAdded:Connect(watch))
	every(15, function()
		if frames > 0 and total > 0 then
			-- the logger watches its own cost and takes fewer samples when it goes over 1% of the time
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
