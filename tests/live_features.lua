-- Runs each open world feature on its own for a while and writes what it did to cal_features.txt
local lp = game:GetService("Players").LocalPlayer
loadstring(readfile("cal_dev.lua"))()
local ctx
repeat task.wait(0.2) ctx = getgenv().__FluffyCalamityCtx until ctx and ctx.SideQuests and ctx.Toggles and ctx.Toggles.FarmAutoClanQuests
local S, Movement, Auto = ctx.S, ctx.Movement, ctx.Automation
S.parry.enabled = true
local out, t0 = {}, os.clock()
local function note(text)
	out[#out + 1] = ("%6.1f %s"):format(os.clock() - t0, text)
	writefile("cal_features.txt", table.concat(out, "\n"))
end
local function watch(name, seconds)
	local last, till = nil, os.clock() + seconds
	while os.clock() < till and ctx.isAliveEpoch() do
		local key = Auto.status:gsub("%d+", "")
		if key ~= last then
			last = key
			local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
			note(("%s | %s | hp %d xp+%d"):format(name, Auto.status, hum and hum.Health or -1, ctx.SideQuests.xp))
		end
		task.wait(0.15)
	end
end

-- Fast travel through the menu's own function
local names = Movement.refreshDestinations()
for _, want in ipairs({ "[Weapons]", "[Shrine]", "[Boss] Choso" }) do
	for _, name in ipairs(names) do
		if name:sub(1, #want) == want then
			local started = os.clock()
			Movement.startTravel(name)
			repeat task.wait(0.05) until not Movement.isTraveling() or os.clock() - started > 20
			note(("travel to %s: %.1f s, %s"):format(name, os.clock() - started, Movement.getTravelStatus()))
			break
		end
	end
	task.wait(0.8)
end

S.farm.enabled = true
for _, plan in ipairs({ { "Cursed Grounds", 35 }, { "Wanted Bounties", 20 }, { "Nearby Enemies", 12 } }) do
	S.farm.priority = { plan[1], "None", "None", "None", "None" }
	watch(plan[1], plan[2])
end
S.farm.enabled = false
S.farm.autoBoss = true
for name in pairs(S.farm.bossTargets) do S.farm.bossTargets[name] = name == "Choso" end
watch("Boss Farm (Choso)", 45)
S.farm.autoBoss = false
note("done, teleport refusals " .. Movement.teleport.refused)
