-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.SkillTree.Extensions
-- Decompile time: 0.53 ms

local v1 = {}

for i, j in script:GetChildren() do
    if j:IsA("ModuleScript") then
        for k, n in (require(j)) do
            v1[k] = n
        end
    end
end

return v1