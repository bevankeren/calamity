-- Plays one raid with the hub's own raid mode and records it in parts (calrec_<save>_<n>.txt).
-- Usage: _G.CalRaid = { arena = "Ton Room", grade = "Grade 2", save = "ton", minutes = 15 } then execute.
--   grade nil = let the hub choose. One line per wave in .log, the hub's defense log per part in cal_raid_<save>_<n>.json
local cfg = _G.CalRaid
cfg.log, cfg.done, cfg.part = {}, false, 0
local Players, RS, Http = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("HttpService")
local me = Players.LocalPlayer
local ctx = getgenv().__FluffyCalamityCtx
local farm, tel = ctx.S.farm, ctx.ParryEngine.Telemetry
local KEYS = { "parry", "perfectParry", "perfectDodge", "block", "guardbreak", "hit", "unhandledHit" }

local function log(text) cfg.log[#cfg.log + 1] = ("%5.0f "):format(os.clock() - cfg.t0) .. text end
local function stats()
	local out = {}
	for _, k in ipairs(KEYS) do out[k] = tel.stats[k] or 0 end
	return out
end
local function diff(a, b)
	local out = {}
	for _, k in ipairs(KEYS) do out[#out + 1] = k .. " " .. (b[k] - a[k]) end
	return table.concat(out, ", ")
end
local function newPart()
	if cfg.part > 0 then
		_G.CalRec.save(("%s_%d"):format(cfg.save, cfg.part))
		writefile(("cal_raid_%s_%d.json"):format(cfg.save, cfg.part), Http:JSONEncode({ logs = tel.logs or tel.log }))
	end
	cfg.part += 1
	loadstring(readfile("live_recorder.lua"))()
end

task.spawn(function()
	cfg.t0 = os.clock()
	farm.raidArena, farm.raidGrade = cfg.arena, cfg.grade or "Auto Match My Power"
	farm.raidAutoSkip = true
	for i = 1, 6 do farm.skills["Slot " .. i] = cfg.skills ~= false end
	farm.autoRaid = true
	local start, last, partAt, lastStatus, entered = stats(), "", 0, "", false
	while os.clock() - cfg.t0 < (cfg.minutes or 15) * 60 and not cfg.stop do
		local live, hum = RS:FindFirstChild("RaidLive"), me.Character and me.Character:FindFirstChildOfClass("Humanoid")
		local inside = me:GetAttribute("InRaid") ~= nil
		if inside and not entered then entered = true log("inside") end
		if entered and os.clock() - partAt > 120 then partAt = os.clock() newPart() end
		local state = live and ("%s wave %s"):format(tostring(live:GetAttribute("State")), tostring(live:GetAttribute("Wave"))) or "no raid"
		if state ~= last then
			log(("%s | hp %d | %s"):format(state, hum and hum.Health or -1, diff(start, stats())))
			start, last = stats(), state
		end
		if ctx.Automation.status ~= lastStatus and #cfg.log < 400 and not ctx.Automation.status:find("Fighting") then
			lastStatus = ctx.Automation.status
			log("  " .. tostring(lastStatus))
		end
		if entered and not inside then break end
		task.wait(0.25)
	end
	farm.autoRaid = false
	if cfg.part > 0 then newPart() _G.CalRec.stop() end
	log("end " .. diff(start, stats()))
	cfg.done = true
end)
