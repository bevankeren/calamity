-- [premium]
-- FLUFFY (CALAMITY) 04c TRACKSTAT: shows this account on the owner's own dashboard, once a minute.
-- Shared between Beverly scripts: only the CONFIG block below belongs to one game.
-- Off until somebody pastes their key and turns it on. Sends name, level, yen and what the farm is doing. No chat,
-- no other players' names, no server ids.
do (function()
	local CONFIG = {
		game = "Calamity",
		endpoint = "", -- https address of the trackstat server. "" leaves the whole feature out of the menu
		prefs = "Fluffy/trackstat.json", -- one key for every Beverly script
	}
	local Track = { on = false, key = "", state = "Off" }
	ClientCtx.Trackstat = Track

	local send = request or http_request
	local busy, nextAt, wait, told = false, 0, 60, false

	pcall(function()
		local saved = HttpService:JSONDecode(readfile(CONFIG.prefs))
		if type(saved.key) == "string" then Track.key = saved.key end
		if type(saved.endpoint) == "string" then CONFIG.endpoint = saved.endpoint end
		Track.on = saved.on == true
	end)
	Track.ready = CONFIG.endpoint ~= "" and type(send) == "function"
	if not Track.ready then Track.on = false end

	local function save()
		pcall(function()
			if not isfolder("Fluffy") then makefolder("Fluffy") end
			local kept = { key = Track.key, on = Track.on }
			local ok, saved = pcall(function() return HttpService:JSONDecode(readfile(CONFIG.prefs)) end)
			if ok and type(saved) == "table" then kept.endpoint = saved.endpoint end
			writefile(CONFIG.prefs, HttpService:JSONEncode(kept))
		end)
	end

	local function looksRight(key) return key:match("^flk_%x+$") ~= nil and #key == 52 end

	-- The state line can name whoever we fight. Townsfolk are fine, people are not
	local function hideOthers(text)
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer then
				for _, name in ipairs({ player.Name, player.DisplayName }) do
					local from, to = text:find(name, 1, true)
					if from and #name > 2 then text = text:sub(1, from - 1) .. "a player" .. text:sub(to + 1) end
				end
			end
		end
		return text
	end

	local function report(bye)
		local farm, side = ClientCtx.Automation, ClientCtx.SideQuests
		local farming = farm and type(farm.isFarmRunning) == "function" and farm.isFarmRunning() == true or false
		return {
			game = CONFIG.game, version = ClientCtx.Version .. " " .. tostring(ClientCtx.Edition),
			user_id = LocalPlayer.UserId, name = LocalPlayer.Name,
			level = tonumber(LocalPlayer:GetAttribute("Level")) or 0, yen = math.floor(tonumber(LocalPlayer:GetAttribute("Yen")) or 0),
			xph = side and type(side.xpPerHour) == "function" and math.floor(side.xpPerHour()) or 0,
			farming = farming, status = farming and hideOthers(tostring(farm.status or "")) or "Not farming", bye = bye == true,
		}
	end

	local function post(bye)
		if busy and not bye then return end
		busy = true
		local ok, reply = pcall(function()
			return send({
				Url = CONFIG.endpoint .. "/api/report", Method = "POST",
				Headers = { ["Content-Type"] = "application/json", Authorization = "Bearer " .. Track.key },
				Body = HttpService:JSONEncode(report(bye)),
			})
		end)
		busy = false
		if bye then return end
		local status = ok and type(reply) == "table" and tonumber(reply.StatusCode) or 0
		if status == 200 then
			Track.state, wait, told = "Connected", 60, true
		elseif status == 401 then
			Track.state, wait = "That key is not valid, make a new one on the website", 600
		elseif status == 403 then
			Track.state, wait = "Too many accounts on this key", 600
		elseif status == 429 then
			wait = 60
		else -- the server is down: ask less and less often, so it isn't flooded when it comes back
			Track.state, wait = "Can't reach the server, trying again", math.min(wait * 2, 600)
		end
	end

	function Track.set(on)
		Track.on = on == true and Track.ready
		if Track.on and not looksRight(Track.key) then
			Track.state = "Paste your key from the website first"
		else
			Track.state = Track.on and "Connecting..." or "Off"
		end
		nextAt, wait = 0, 60
		save()
	end

	function Track.setKey(key)
		key = tostring(key or ""):gsub("%s", "")
		if key == Track.key then return end
		Track.key = key
		Track.set(Track.on)
	end

	-- called once a second
	function Track.step(now)
		if not Track.on or busy or now < nextAt or not looksRight(Track.key) or LocalPlayer:GetAttribute("InWorld") ~= true then return false end
		nextAt = now + 5 -- until the answer says more
		regTask(task.spawn(function()
			post(false)
			nextAt = os.clock() + wait
		end))
		return true
	end

	regTask(task.spawn(function()
		while isAliveEpoch() do
			task.wait(1)
			pcall(Track.step, os.clock())
		end
	end))
	-- switched off on purpose is no reason for an alert. A server change says nothing: it is back within five minutes
	table.insert(ClientCtx.Cleanups, function()
		if Track.on and told then task.spawn(post, true) end
	end)
	if Track.on then Track.set(true) end
end)() end
-- [/premium]
