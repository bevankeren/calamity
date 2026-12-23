-- Runs the dev build with Reroll Farm on. Copy this and live_side.lua to the executor workspace first.
-- cal_rr_levels.txt gets a line per level, lost life, skill or weapon; cal_side_log.txt has every step.
-- Stops the farm when one life is left below Curse 20: dying there deletes the character for good.
_G.CalSide={} loadstring(readfile("live_side.lua"))()
task.spawn(function()
	local lp=game.Players.LocalPlayer local t=os.clock() local ctx
	repeat task.wait(.3) ctx=getgenv().__FluffyCalamityCtx until (ctx and not ctx.Unloaded and ctx.Toggles and ctx.Toggles.FarmReroll and ctx.RerollFarm) or os.clock()-t>40
	ctx.Toggles.FarmReroll:SetValue(true) getgenv().__rrStart=os.clock()
	local lines,last={},nil
	pcall(function() lines=string.split(readfile("cal_rr_levels.txt"),"\n") end)
	while ctx.isAliveEpoch() do
		local lv=tonumber(lp:GetAttribute("Level")) or 0 local lives=tonumber(lp:GetAttribute("Lives")) or 3
		local key=("lv=%d lives=%d cp=%s weapon=%s tree=%s"):format(lv,lives,tostring(lp:GetAttribute("CursePoints")),tostring(lp:GetAttribute("WeaponItem")),tostring(lp:GetAttribute("TreeOwned")))
		if key~=last then last=key lines[#lines+1]=("%s %s yen=%s int=%s"):format(os.date("%H:%M:%S"),key,tostring(lp:GetAttribute("Yen")),tostring(lp:GetAttribute("Intelligence"))) pcall(writefile,"cal_rr_levels.txt",table.concat(lines,"\n")) end
		if lives<2 and lv<20 then ctx.Toggles.FarmReroll:SetValue(false) writefile("cal_rr_done.txt","stopped: one life left at level "..lv) break end
		task.wait(1)
	end
end)
