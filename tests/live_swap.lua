-- reload the dev build mid-raid with the same settings and record on; _G.CalSave = name
if _G.CalRaid then _G.CalRaid.stop = true end
task.wait(1)
local c = getgenv().__FluffyCalamityCtx
c.S.farm.autoRaid = true
c.Library.Toggles.FarmAutoRaid:SetValue(true)
c.SaveManager:Save("Teleport")
getgenv().__FluffyResume = true
task.spawn(function() loadstring(readfile("cal_dev.lua"))() end)
repeat task.wait(0.2) c = getgenv().__FluffyCalamityCtx until c and not c.Unloaded and c.Library and c.Library.Toggles and c.Library.Toggles.FarmAutoRaid and c.S.farm.autoRaid
c.reloadCode = 'loadstring(readfile("cal_dev.lua"))()'
_G.CalRaid = { arena = "Ton Room", save = _G.CalSave, minutes = 22 }
loadstring(readfile("live_raid.lua"))()
