-- ============================================================================
-- FLUFFY (CALAMITY) - 05b HIT LEARNING
-- Combat/Hits and Combat/Parry name the attacker and the victim of every hit on the
-- server, so each fight around us shows where in its animation an attack really lands
-- and how far it reaches. The catalog times are only the starting point.
--
--   watch()      an attack animation started, whoever plays it
--   hitLanded()  the server judged a hit
--   hitTimes()   catalog times corrected by what was seen
--   reach()      longest reach seen, never less than the catalog
--
-- Samples are kept per PlaceVersion on disk.
-- ============================================================================
local HitLearn = { accepted = 0 }
ClientCtx.HitLearn = HitLearn

do
	local HttpService = game:GetService("HttpService")

	local EARLIEST     = 0.08 -- a hit this soon belongs to the attack before
	local SAME_HIT     = 0.05 -- one swing hitting several bodies
	local CLUSTER_HALF = 0.05
	local MIN_AGREE    = 3
	local MIN_SHARE    = 0.25 -- of all samples; fewer is damage from something else
	local MAX_HITS     = 6
	local RING_SIZE    = 24
	local MAX_SHIFT    = 0.18 -- a learned hit this close to a catalog hit is the same hit
	local MAX_STRETCH  = 3 -- studs a learned reach may go past the catalog
	local SAVE_EVERY   = 30
	local DIR          = "Fluffy"
	local SUBDIR       = "Fluffy/calamity"
	local FILE         = ("%s/hit_times_%d.json"):format(SUBDIR, game.PlaceVersion)

	local swings  = setmetatable({}, { __mode = "k" }) -- [model] = newest attack { track, animId, lastHitAt }
	local samples = {} -- [animId] = { t = { track position, ... }, d = { studs, ... } } newest last
	local learned = {} -- [animId] = { track position, ... } ascending
	local reaches = {} -- [animId] = studs
	local dirty, lastSaveAt = false, os.clock()

	-- Repeatedly takes the densest group of samples until none is dense enough.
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
		-- the distance three of four hits came from. The farthest ones are us moving away on our own screen, and a reach
		-- stretched by them spent parries on swings that never arrive (M1s from beyond 10 studs met a hit 28 of 371 times)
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
		-- a parry stops the swing before its packet reaches us
		local pos = track.IsPlaying and track.TimePosition or ((now - swing.startedAt) * (swing.speed or 1))
		-- a clip that has run out rests on its last frame, so a hit seen there came from something else. M1s learned a second
		-- hit at 0.75 s from that and spent 176 parries on it
		if pos > track.Length - 0.04 then return end
		local a, v = attacker:FindFirstChild("HumanoidRootPart"), victim and victim:FindFirstChild("HumanoidRootPart")
		if pos < EARLIEST or not a or not v then return end
		swing.lastHitAt = now
		HitLearn.addSample(swing.animId, pos, Vector3.new(a.Position.X - v.Position.X, 0, a.Position.Z - v.Position.Z).Magnitude)
	end

	-- `listed`: catalog times, or nil for a clip the catalog does not know
	-- What the clip itself says, for animations the catalog lacks. Most attacks carry a marker at the hit, moves like
	-- Toji reaching for a weapon carry other markers and no hit. Returns the hit times, {} when it has markers but no
	-- hit, false when the clip says nothing, nil while it is still loading
	local HIT_MARKERS = { Hit = true, HitFrame = true, AttackFrame = true, FinalHit = true }
	local clipHits = {}
	function HitLearn.clipHitTimes(animId)
		if clipHits[animId] ~= nil then
			local known = clipHits[animId]
			if type(known) ~= "number" then return known end
			if os.clock() - known < 0.4 then return nil end
			return false -- too slow this time, it is there for the next swing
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

	-- `single`: an M1 hits once, whatever else was seen near it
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
		-- An AnimationId keeps its clip when the game updates, so what older versions taught still holds. Newest first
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
