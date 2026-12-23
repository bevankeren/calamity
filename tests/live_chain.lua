-- Runs several duels one after another, each with a fresh recording, healing at home in between.
-- live_duel.lua and live_recorder.lua must be copied into the executor workspace first.
-- Usage: _G.CalChain = { save = "m1", modes = { "still", "sprint" }, target = "name" } then execute.
--   target = "name"     CurseUserName / CurseName to fight; leave out for whatever is nearest to `at`
--   at = Vector3        where to go when there is no target name
--   home, seconds, dist, minHp are passed on to live_duel.lua
-- One result line per mode in _G.CalChain.log, _G.CalChain.done when finished, .stop = true to end early.
local chain = _G.CalChain
chain.log, chain.done, chain.stop = {}, false, false
local me = game:GetService("Players").LocalPlayer

local function findTarget()
	if not chain.target then return chain.at end
	for _, m in ipairs(workspace.World.Entities:GetChildren()) do
		local root = m:FindFirstChild("HumanoidRootPart")
		if root and (m:GetAttribute("CurseUserName") or m:GetAttribute("CurseName")) == chain.target then
			return root.Position
		end
	end
end

task.spawn(function()
	for _, mode in ipairs(chain.modes) do
		local limit, hum = os.clock() + 60, nil
		repeat
			task.wait(1)
			hum = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
		until hum and hum.Health >= hum.MaxHealth * 0.95 or os.clock() > limit
		local at = findTarget()
		if chain.stop or not at or not hum then
			chain.log[#chain.log + 1] = mode .. ": no target"
			break
		end
		loadstring(readfile("live_recorder.lua"))()
		_G.CalDuel = {
			go = at + Vector3.new(6, 1, 0), home = chain.home, target = chain.target, move = mode,
			seconds = chain.seconds or 45, dist = chain.dist or 5, minHp = chain.minHp or 0.25,
			save = chain.save .. "_" .. mode,
		}
		local ok, err = pcall(loadstring(readfile("live_duel.lua")))
		if not ok then chain.log[#chain.log + 1] = mode .. ": " .. tostring(err) break end
		limit = os.clock() + 300
		repeat task.wait(0.5) until _G.CalDuel.result or os.clock() > limit
		local r = _G.CalDuel.result
		if not r then chain.log[#chain.log + 1] = mode .. ": timed out" break end
		chain.log[#chain.log + 1] = ("%s: parry %d, perfect %d, dodge %d, block %d, guardbreak %d, hit %d, damage %.0f, %.0f s %s"):format(
			mode, r.parry, r.perfect, r.dodge, r.block, r.guardbreak, r.hit, r.damage, r.seconds, r.stopped or "")
	end
	chain.done = true
end)
