-- Records raw combat facts near us, independent of the parry engine:
-- attack animations, health drops, visual packets and our own guard states.
-- Start: execute this file with the hub loaded. Stop and save: _G.CalRec.save("name")
-- Output: <executor workspace>/calrec_<name>.txt, one tab separated event per line.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local me = Players.LocalPlayer
local ctx = getgenv().__FluffyCalamityCtx
assert(ctx, "load the hub first")
if _G.CalRec then _G.CalRec.stop() end

local RANGE = 70
local MAX_LINES = 60000
local rec = { lines = {}, conns = {}, bound = {} }
_G.CalRec = rec

local function log(kind, ...)
	if #rec.lines >= MAX_LINES then return end
	local parts = { ("%.4f"):format(os.clock()), kind }
	for _, v in ipairs({ ... }) do parts[#parts + 1] = tostring(v) end
	rec.lines[#rec.lines + 1] = table.concat(parts, "\t")
end

local function rootOf(m) return m and m:FindFirstChild("HumanoidRootPart") end
local function near(m)
	local a, b = rootOf(m), rootOf(me.Character)
	return a and b and (a.Position - b.Position).Magnitude <= RANGE
end
local function tag(m) return m == me.Character and "ME" or m.Name:sub(1, 8) end

local trail = {}

local function bind(m)
	if rec.bound[m] or not m:IsA("Model") then return end
	rec.bound[m] = true
	task.spawn(function()
		local hum = m:WaitForChild("Humanoid", 8)
		if not hum then return end
		local last = hum.Health
		rec.conns[#rec.conns + 1] = hum.HealthChanged:Connect(function(h)
			if last - h >= 0.5 and near(m) then log("HP", tag(m), ("%.1f"):format(last - h), ("%.1f"):format(h)) end
			last = h
		end)
		local animator = hum:WaitForChild("Animator", 8)
		if not animator then return end
		rec.conns[#rec.conns + 1] = animator.AnimationPlayed:Connect(function(t)
			if not near(m) then return end
			local id = t.Animation and t.Animation.AnimationId:match("%d+")
			local spec = id and ctx.AnimCatalog.getAttack(id)
			local known = spec and spec.src or (id and ctx.AnimCatalog.isNonThreat(id) and "NT") or "?"
			local a, b = rootOf(m), rootOf(me.Character)
			local rel = a.CFrame:PointToObjectSpace(b.Position)
			log("ANIM", tag(m), id, known, ("%.3f"):format(t.Length), ("%.2f"):format(t.Speed), ("%.3f"):format(t.TimePosition),
				("%.1f"):format(rel.X), ("%.1f"):format(rel.Y), ("%.1f"):format(rel.Z), m:GetAttribute("Weapon") or "-")
			local started = os.clock()
			local c; c = t.Stopped:Connect(function()
				c:Disconnect()
				log("STOP", tag(m), id, ("%.3f"):format(os.clock() - started), ("%.3f"):format(t.TimePosition))
			end)
		end)
	end)
end

local entities = workspace.World.Entities
for _, m in ipairs(entities:GetChildren()) do bind(m) end
rec.conns[#rec.conns + 1] = entities.ChildAdded:Connect(bind)

do
	rec.vp = ctx.GameAdapter.connectVisualPacket(function(packet)
		local ok, line = pcall(function()
			local visual, props = packet.Visual, packet.Props
			local out = { typeof(visual) == "Instance" and visual.Parent.Name .. "/" .. visual.Name or tostring(visual) }
			for k, v in pairs(type(props) == "table" and props or {}) do
				local s = typeof(v) == "Instance" and (v:IsA("Model") and tag(v) or v.Name) or tostring(v)
				out[#out + 1] = tostring(k) .. "=" .. s:sub(1, 40)
			end
			return table.concat(out, " ")
		end)
		log("VP", ok and line or "unreadable")
		-- where we stood along the path of a dash cut: length, forward, sideways
		pcall(function()
			local p = packet.Props
			if typeof(p.From) ~= "Vector3" or typeof(p.To) ~= "Vector3" then return end
			local flat = Vector3.new(1, 0, 1)
			local path, rel = (p.To - p.From) * flat, (rootOf(game.Players.LocalPlayer.Character).Position - p.From) * flat
			local fwd = rel:Dot(path.Unit)
			log("PATH", packet.Visual.Name, tag(p.Character), ("%.1f"):format(path.Magnitude), ("%.1f"):format(fwd), ("%.1f"):format((rel - path.Unit * fwd).Magnitude))
		end)
		-- where attacker and victim stood when the server judged the hit
		pcall(function()
			local name, p = packet.Visual.Name, packet.Props
			if name ~= "Hits" and name ~= "Parry" then return end
			local a, v = rootOf(p.Attacker or p.Enemy), rootOf(p.Character)
			if not a or not v then return end
			local r, back = a.CFrame:PointToObjectSpace(v.Position), v.CFrame:PointToObjectSpace(a.Position)
			log("GEO", name, tag(p.Attacker or p.Enemy), tag(p.Character), ("%.1f"):format(r.X), ("%.1f"):format(r.Y), ("%.1f"):format(r.Z),
				("%.0f"):format(math.deg(math.atan2(back.X, -back.Z))), tostring(p.Type))
		end)
		-- how far the enemy was from where we stood 0 to 0.5 s earlier: the smallest is how late the server sees us
		pcall(function()
			local name, p, mine = packet.Visual.Name, packet.Props, game.Players.LocalPlayer.Character
			if name ~= "Hits" and name ~= "Parry" then return end
			local att = p.Attacker or p.Enemy
			if att ~= mine and p.Character ~= mine then return end
			local foe = att == mine and p.Character or att
			local r = rootOf(foe)
			if name == "Hits" and att == mine or not r or #trail < 2 then return end
			local out, i = {}, #trail
			for back = 0, 0.5, 0.05 do
				while i > 1 and trail[1] and os.clock() - trail[i].at < back do i -= 1 end
				out[#out + 1] = ("%.1f"):format((trail[i].pos - r.Position).Magnitude)
			end
			log("LAG", tag(foe), tostring(p.Type or name), table.concat(out, " "))
		end)
	end)
end

local fb = game.ReplicatedStorage.Titan.Remotes:FindFirstChild("CombatFeedback")
if fb then rec.conns[#rec.conns + 1] = fb.OnClientEvent:Connect(function(...) log("FB", ...) end) end

local WATCH = { "Block", "Blocking", "Parry", "Swing", "Stun", "TrueStun", "Guardbreak", "Dashing", "PerfectDodge", "Action", "Ragdoll" }
local COOLDOWNS = { "Block", "Parry", "Dash", "Dash1", "Dash2", "DashBack", "Feint", "Critical" }
local state = {}
rec.conns[#rec.conns + 1] = RunService.Heartbeat:Connect(function()
	local mine = rootOf(game.Players.LocalPlayer.Character)
	if mine then
		trail[#trail + 1] = { at = os.clock(), pos = mine.Position }
		while #trail > 2 and os.clock() - trail[1].at > 0.6 do table.remove(trail, 1) end
	end
	local beh = ctx.GameAdapter.getLocalBehavior()
	if not beh then return end
	for _, n in ipairs(WATCH) do
		local on = beh:GetBehavior(n) ~= nil
		if on ~= (state[n] == true) then 
			state[n] = on
			local b = on and beh:GetBehavior(n)
			log("BEH", n, on and 1 or 0, type(b) == "table" and b.LifeTime or "-", type(b) == "table" and type(b.Tags) == "table" and table.concat(b.Tags, ",") or "-")
		end
	end
	for _, n in ipairs(COOLDOWNS) do
		local on = beh:HasCooldown(n) == true
		if on ~= (state["cd" .. n] == true) then
			state["cd" .. n] = on
			local b = on and beh:GetBehavior(n .. "Cooldown")
			log("CD", n, on and 1 or 0, b and b.LifeTime or "-")
		end
	end
	local held = ctx.GameAdapter.ourBlockHeld == true
	if held ~= (state.held == true) then state.held = held; log("PRESS", held and 1 or 0) end
end)

function rec.stop()
	for _, c in ipairs(rec.conns) do pcall(function() c:Disconnect() end) end
	if rec.vp then pcall(function() rec.vp:Disconnect() end) end
	table.clear(rec.conns)
end

function rec.save(name)
	rec.stop()
	writefile("calrec_" .. name .. ".txt", ("# ping=%d wire=%d pv=%d\n"):format(ctx.getPingMs(), ctx.getWireRttMs(), game.PlaceVersion) .. table.concat(rec.lines, "\n"))
	return #rec.lines
end
