-- Loads the dev build, turns on the farm toggles in _G.CalSide and logs every status change to cal_side_log.txt.
-- _G.CalSide = { autoClanQuests = true, autoPhoneJobs = false, ... } then run this file.
local lp = game:GetService("Players").LocalPlayer
loadstring(readfile("cal_dev.lua"))()
local started = os.clock()
local ctx
repeat
	task.wait(0.2)
	ctx = getgenv().__FluffyCalamityCtx
until (ctx and ctx.SideQuests and ctx.Toggles and ctx.Toggles.FarmAutoClanQuests) or os.clock() - started > 30
ctx.S.parry.enabled = true
-- Use the real toggles where there is one, so the choice survives a server change
local toggles = { autoClanQuests = "FarmAutoClanQuests", autoPhoneJobs = "FarmAutoPhoneJobs", autoRaid = "FarmAutoRaid", autoBoss = "FarmAutoBoss", autoStats = "FarmAutoStats" }
for key, value in pairs(_G.CalSide or { autoClanQuests = true }) do
	ctx.S.farm[key] = value
	local toggle = toggles[key] and ctx.Toggles[toggles[key]]
	if toggle then toggle:SetValue(value) end
end

local file = "cal_side_log.txt"
writefile(file, "")
task.spawn(function()
	local lines, last, dirty = {}, nil, false
	local function note(text)
		lines[#lines + 1] = ("%6.1f %s"):format(os.clock() - started, text)
		if #lines > 3000 then table.remove(lines, 1) end
		dirty = true
	end
	while ctx.isAliveEpoch() do
		local auto = ctx.Automation
		local key = (auto.activeTask .. auto.status):gsub("%d+", "")
		if key ~= last then
			last = key
			local ch = lp.Character
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			local p = root and root.Position or Vector3.zero
			note(("[%s] %s | hp %d/%d lv %s xp+%d q=%s:%s job=%s at %d,%d,%d"):format(auto.activeTask, auto.status,
				hum and hum.Health or -1, hum and hum.MaxHealth or -1, tostring(lp:GetAttribute("Level")), ctx.SideQuests.xp,
				tostring(lp:GetAttribute("Quest")), tostring(lp:GetAttribute("QuestStep")),
				tostring(lp:GetAttribute("ClanJob") ~= nil), p.X, p.Y, p.Z))
		end
		if dirty then dirty = false pcall(writefile, file, table.concat(lines, "\n")) end
		task.wait(0.15)
	end
end)
