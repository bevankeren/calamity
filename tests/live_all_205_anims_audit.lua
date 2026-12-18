-- ============================================================================
-- FLUFFY CALAMITY — COMPLETE LIVE 205-ANIMATION + REAL-SERVER TIMING AUDIT
-- Tests EVERY SINGLE ONE of all 205 AnimCatalog.ATTACKS (all weapons, M1s,
-- Criticals, Heavies, Aerials, Runs, Curses, Shikigami, Bosses, Skills, Domains)
-- + all 4 COUNTER_STANCES (0 false parries) + 20 NON_THREATS (0 false parries)
-- WITH ZERO-BIAS REAL SERVER BehaviorAdded ("Parry"/"Blocking"/"Dashing")
-- impact-window verification at exact tImpact = tPlay + hitAt!
-- ============================================================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")

local ENV = (type(getgenv) == "function" and getgenv()) or _G
ENV.__FluffyAbortAudit = false
ENV.__FluffyAnims205Report = nil
ENV.__FluffyAnims205Progress = { state = "init", idx = 0, total = 0 }

local ctx = ENV.__FluffyCalamityCtx
if type(ctx) ~= "table" or not ctx.ParryEngine then
	error("Fluffy Calamity not loaded!")
end

local ParryEngine = ctx.ParryEngine
local AnimCatalog = ctx.AnimCatalog
local ReplicatorCatalog = ctx.ReplicatorCatalog
local GameAdapter = ctx.GameAdapter
local S = ctx.S
local Toggles = ctx.Toggles

local LocalPlayer = Players.LocalPlayer
local myChar = LocalPlayer.Character
local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
if not myChar or not myHrp then error("Character not ready") end
local beh = GameAdapter.getLocalBehavior()
if not beh then error("LocalPlayer Behavior not ready") end

local anchorCf = myHrp.CFrame
local prevState = {
	parryEnabled = S.parry.enabled,
	farmEnabled  = S.farm.enabled,
	parryMode    = S.parry.mode,
	parryChance  = S.parry.parryChance,
	showHitboxes = S.parry.showHitboxes,
	threatHud    = S.parry.threatHud,
}
local function setToggle(name, val)
	if Toggles and Toggles[name] and type(Toggles[name].SetValue) == "function" then
		pcall(Toggles[name].SetValue, Toggles[name], val)
	end
end

setToggle("FarmEnabled", false)
S.farm.enabled = false
S.parry.mode = "Smart (Parry+Dodge)"
S.parry.parryChance = 100
S.parry.parryNpcs = true
S.parry.parryCurses = true
S.parry.parryShikigami = true
S.parry.parryProjectiles = true
S.parry.parryAoE = true
S.parry.showHitboxes = true
S.parry.threatHud = true
S.parry.enabled = true
setToggle("ParryEnabled", true)

-- Live Audit Banner in CoreGui
local hudParent = (type(ctx.getOverlayParent) == "function" and ctx.getOverlayParent()) or CoreGui
local oldHud = hudParent:FindFirstChild("FluffyLiveAuditBanner")
if oldHud then pcall(function() oldHud:Destroy() end) end
local bannerGui = Instance.new("ScreenGui")
bannerGui.Name = "FluffyLiveAuditBanner"
bannerGui.ResetOnSpawn = false
bannerGui.IgnoreGuiInset = true
bannerGui.DisplayOrder = 999
bannerGui.Parent = hudParent

local box = Instance.new("Frame")
box.Size = UDim2.fromOffset(640, 74)
box.Position = UDim2.new(0.5, -320, 0, 14)
box.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
box.BackgroundTransparency = 0.12
box.BorderSizePixel = 0
box.Parent = bannerGui
local cr = Instance.new("UICorner"); cr.CornerRadius = UDim.new(0, 8); cr.Parent = box
local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(130, 210, 255); st.Thickness = 1.5; st.Parent = box

local lblTitle = Instance.new("TextLabel")
lblTitle.Size = UDim2.new(1, -20, 0, 24)
lblTitle.Position = UDim2.fromOffset(10, 6)
lblTitle.BackgroundTransparency = 1
lblTitle.Font = Enum.Font.GothamBold
lblTitle.TextSize = 14
lblTitle.TextXAlignment = Enum.TextXAlignment.Left
lblTitle.TextColor3 = Color3.fromRGB(165, 225, 255)
lblTitle.Text = "FLUFFY ALL-205-ANIMATIONS REAL SERVER TIMING AUDIT"
lblTitle.Parent = box

local lblSub = Instance.new("TextLabel")
lblSub.Size = UDim2.new(1, -20, 0, 20)
lblSub.Position = UDim2.fromOffset(10, 30)
lblSub.BackgroundTransparency = 1
lblSub.Font = Enum.Font.GothamMedium
lblSub.TextSize = 12
lblSub.TextXAlignment = Enum.TextXAlignment.Left
lblSub.TextColor3 = Color3.fromRGB(215, 222, 235)
lblSub.Text = "Preparing dummy rig..."
lblSub.Parent = box

local lblLast = Instance.new("TextLabel")
lblLast.Size = UDim2.new(1, -20, 0, 18)
lblLast.Position = UDim2.fromOffset(10, 51)
lblLast.BackgroundTransparency = 1
lblLast.Font = Enum.Font.Code
lblLast.TextSize = 11
lblLast.TextXAlignment = Enum.TextXAlignment.Left
lblLast.TextColor3 = Color3.fromRGB(145, 235, 165)
lblLast.Text = ""
lblLast.Parent = box

-- Load Combat/Parry spark visual for verified-active server parries ONLY
local parrySparkFn = nil
pcall(function()
	local m = ReplicatedStorage.Utilities.Visuals.Replicator.Combat.Parry
	local fn = require(m)
	if type(fn) == "function" then parrySparkFn = fn end
end)

local entitiesFolder = (Workspace:FindFirstChild("World") and Workspace.World:FindFirstChild("Entities")) or Workspace
for _, c in ipairs(entitiesFolder:GetChildren()) do
	if c.Name == "__Anim205Dummy" then pcall(function() c:Destroy() end) end
end
local wasArch = myChar.Archivable
myChar.Archivable = true
local dummy = myChar:Clone()
myChar.Archivable = wasArch
for _, desc in ipairs(dummy:GetDescendants()) do
	if desc:IsA("Script") or desc:IsA("LocalScript") or desc:IsA("ModuleScript") or desc:IsA("Sound") or desc:IsA("ForceField") then
		pcall(function() desc:Destroy() end)
	elseif desc:IsA("BasePart") then
		desc.CanCollide = false
		desc.Anchored = (desc.Name == "HumanoidRootPart")
	end
end
dummy.Name = "__Anim205Dummy"
for k in pairs(dummy:GetAttributes()) do pcall(function() dummy:SetAttribute(k, nil) end) end
dummy:SetAttribute("Faction", "Curse")
dummy:SetAttribute("Curse", true)
dummy:SetAttribute("Boss", true)
dummy:SetAttribute("HasWeapon", true)
dummy:SetAttribute("Weapon", "Katana")
local dHum = dummy:FindFirstChildOfClass("Humanoid")
dHum.MaxHealth = 5000; dHum.Health = 5000
local dAnim = dHum:FindFirstChildOfClass("Animator") or Instance.new("Animator", dHum)
local dHrp = dummy:FindFirstChild("HumanoidRootPart")
dHrp.Anchored = true
dummy.Parent = entitiesFolder

local function resetArena(dist, dy)
	myHrp.CFrame = anchorCf
	myHrp.AssemblyLinearVelocity = Vector3.zero
	local fwd = Vector3.new(anchorCf.LookVector.X, 0, anchorCf.LookVector.Z)
	fwd = (fwd.Magnitude > 0.05) and fwd.Unit or Vector3.new(0, 0, -1)
	local pos = anchorCf.Position + fwd * (dist or 5.5) + Vector3.new(0, dy or 0, 0)
	dHrp.CFrame = CFrame.lookAt(pos, Vector3.new(anchorCf.Position.X, pos.Y, anchorCf.Position.Z))
	dHrp.AssemblyLinearVelocity = Vector3.zero
end

local function clearQueues()
	for k in pairs(ParryEngine.activeThreats) do ParryEngine.activeThreats[k] = nil end
	for k in pairs(ParryEngine.activeProjectiles) do ParryEngine.activeProjectiles[k] = nil end
	for k in pairs(ParryEngine.activeCounters) do ParryEngine.activeCounters[k] = nil end
end

local function waitReadyFor(needType, maxSec)
	local t0 = os.clock()
	while (os.clock() - t0) < (maxSec or 4.2) do
		local ds = GameAdapter.getDefenseState()
		if ds and ds.ok and not ds.blocking and not ds.dashing and not ds.swinging and not GameAdapter.ourBlockHeld then
			if needType == "dodge" and ds.canDodge then return true end
			if needType ~= "dodge" and ds.canParry then return true end
		end
		task.wait(0.05)
	end
	return false
end

local function logsSince(seq0)
	local out = {}
	for _, e in ipairs(ParryEngine.Telemetry.logs) do
		if (e.seq or 0) > seq0 then out[#out + 1] = e end
	end
	return out
end

-- Compute exact wall-clock hitAt including piecewise slow curve if specified
local function exactWallHitAt(sp)
	local h = tonumber(sp.hitAt) or 0.35
	if sp.slowFrom and sp.slowTo and sp.slowRate and sp.slowRate > 0 and sp.slowRate < 0.99 and h > sp.slowFrom then
		local segStart = sp.slowFrom
		local segEnd = math.min(h, sp.slowTo)
		if segEnd > segStart then
			return segStart + (segEnd - segStart) / sp.slowRate + math.max(0, h - segEnd)
		end
	end
	return h
end

-- Build ordered list of ALL 205 AnimCatalog.ATTACKS (interleaving dodge & parry to save idle CD wait)
local parryList, dodgeList = {}, {}
for id, sp in pairs(AnimCatalog.ATTACKS) do
	local expDodge = (sp.unparryable == true or sp.isGrab == true or sp.resp == "dodge")
	local item = { id = tostring(id), sp = sp, expect = expDodge and "dodge" or "parry" }
	if expDodge then table.insert(dodgeList, item) else table.insert(parryList, item) end
end
table.sort(parryList, function(a, b) return tostring(a.sp.src) < tostring(b.sp.src) end)
table.sort(dodgeList, function(a, b) return tostring(a.sp.src) < tostring(b.sp.src) end)

local ordered = {}
local pi, di = 1, 1
while pi <= #parryList or di <= #dodgeList do
	if pi <= #parryList then table.insert(ordered, parryList[pi]); pi = pi + 1 end
	if di <= #dodgeList then table.insert(ordered, dodgeList[di]); di = di + 1 end
end

local report = {
	version = ctx.Version,
	placeVersion = game.PlaceVersion,
	totalAnims = #ordered,
	passed = 0,
	failed = 0,
	perfectParries = 0,
	normalParries = 0,
	perfectDodges = 0,
	iframeDodges = 0,
	subPingCount = 0,
	counterPassed = 0,
	counterFailed = 0,
	nonThreatPassed = 0,
	nonThreatFailed = 0,
	failures = {},
	results = {},
}
ENV.__FluffyAnims205Progress = { state = "running", idx = 0, total = #ordered, passed = 0, failed = 0 }

local okAll, errAll = xpcall(function()
	for _ = 1, 5 do RunService.Heartbeat:Wait() end
	-- Preload all 205 Animation assets up front so tr:Play() starts advancing TimePosition immediately (zero streaming delay bias!)
	ctx.elevateThread()
	lblSub.Text = "Preloading all 205 animation assets via ContentProvider:PreloadAsync..."
	local preloadList = {}
	for _, item in ipairs(ordered) do
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://" .. item.id
		preloadList[#preloadList + 1] = a
	end
	pcall(function() ContentProvider:PreloadAsync(preloadList) end)
	for _, a in ipairs(preloadList) do a:Destroy() end

	local ao = Instance.new("Animation")
	local loadedOnCurAnim = 0
	local lastAfkPing = os.clock()
	local vuOk, VirtualUser = pcall(function() return game:GetService("VirtualUser") end)

	for i, item in ipairs(ordered) do
		if ENV.__FluffyAbortAudit then break end
		beh = GameAdapter.getLocalBehavior()
		if not beh then
			report.fatalError = "Character lost Behavior mid-audit"
			break
		end
		if vuOk and VirtualUser and (os.clock() - lastAfkPing) > 45 then
			lastAfkPing = os.clock()
			pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.zero) end)
		end
		-- Rotate Animator every 40 tracks so Roblox never hits its 64-track per-Animator limit!
		if loadedOnCurAnim >= 40 then
			pcall(function() dAnim:Destroy() end)
			dAnim = Instance.new("Animator")
			dAnim.Parent = dHum
			loadedOnCurAnim = 0
			task.wait(0.08)
		end
		loadedOnCurAnim = loadedOnCurAnim + 1
		local sp = item.sp
		local srcName = tostring(sp.src or item.id)
		local hitSec = exactWallHitAt(sp)
		local dist = sp.deferProjectile and math.clamp((tonumber(sp.reach) or 8) * 0.55, 4.5, 8.0)
			or math.clamp((tonumber(sp.reach) or 8) * 0.65, 4.5, 13.5)
		local dy = sp.aerialDive and 3.0 or 0

		ctx.elevateThread()
		lblTitle.Text = ("FLUFFY ALL-205 ANIMS AUDIT [%d / %d]  |  PASS: %d  FAIL: %d"):format(i, #ordered, report.passed, report.failed)
		lblSub.Text = ("Playing: %s  (cat=%s, hitAt=%.3fs, expect=%s)"):format(srcName, tostring(sp.cat), hitSec, item.expect:upper())
		ENV.__FluffyAnims205Progress = { state = "running", idx = i, total = #ordered, cur = srcName, passed = report.passed, failed = report.failed }

		clearQueues()
		waitReadyFor(item.expect, 4.2)
		resetArena(dist, dy)
		task.wait(0.04)

		local pingMs = ctx.getPingMs()
		local pingSec = pingMs / 1000
		local oneWay = pingSec * 0.5

		local srvParryOn, srvParryLife, srvBlockOn, srvDashOn = nil, 0.25, nil, nil
		local bConn = beh.BehaviorAdded:Connect(function(bName, bData)
			local tNow = os.clock()
			if bName == "Parry" and not srvParryOn then
				srvParryOn = tNow
				if type(bData) == "table" and tonumber(bData.LifeTime) then srvParryLife = tonumber(bData.LifeTime) end
			elseif (bName == "Blocking" or bName == "Block") and not srvBlockOn then
				srvBlockOn = tNow
			elseif (bName == "Dashing" or bName == "PerfectDodge") and not srvDashOn then
				srvDashOn = tNow
			end
		end)

		local seq0 = ParryEngine.Telemetry.seq
		ao.AnimationId = "rbxassetid://" .. item.id
		local okL, tr = pcall(function() return dAnim:LoadAnimation(ao) end)
		local tPlay = os.clock()
		local tImpact = tPlay + hitSec
		local impactAnchored = false

		local pass = false
		local verdict = "FAIL_UNKNOWN"
		local leadMs = nil
		local clientEv = "NONE"
		local clientEtaMs = nil
		local trigToSrvMs = nil
		local skipNote = nil
		local frameSum, frameCount = 0, 0
		local subPing = (hitSec < math.max(pingSec * 0.85, 0.085))
		if subPing then report.subPingCount = report.subPingCount + 1 end

		if not okL or not tr then
			verdict = "FAIL_LOAD_ANIM"
		else
			pcall(function() tr:Play(0, 1, 1) end)
			local waitUntil = math.min(math.max(tImpact + 0.30, tPlay + 0.55), tPlay + 2.60)
			while os.clock() < waitUntil do
				local dt = RunService.Heartbeat:Wait()
				frameSum = frameSum + dt; frameCount = frameCount + 1
				-- Continuously track exact wall-clock crossing of hitSec from real tr.TimePosition (zero stutter drift!)
				if tr.IsPlaying and tr.Length > 0 and tr.TimePosition > 0.001 and tr.TimePosition < hitSec then
					local remWall = hitSec - tr.TimePosition
					tImpact = os.clock() + remWall
					waitUntil = math.min(math.max(tImpact + 0.30, os.clock() + 0.25), tPlay + 2.80)
				end
			end
			pcall(function() tr:Stop(0); tr:Destroy() end)

			local evs = logsSince(seq0)
			local firstDef = nil
			for _, e in ipairs(evs) do
				if e.att == dummy.Name then
					if (e.ev == "DEF_BLK" or e.ev == "DEF_DDG") and not firstDef then
						firstDef = e
					elseif e.ev == "SKIP" and not skipNote then
						skipNote = tostring(e.note or "skip")
					end
				end
			end
			if firstDef then
				clientEv = firstDef.ev
				clientEtaMs = firstDef.etaMs
				local actOn = (clientEv == "DEF_DDG") and srvDashOn or srvParryOn
				if actOn then trigToSrvMs = math.floor((actOn - firstDef.clk) * 1000 + 0.5) end
			end

			if firstDef == nil then
				verdict = "FAIL_NO_TRIGGER"
			elseif item.expect == "dodge" then
				if clientEv == "DEF_BLK" then
					verdict = "FAIL_WRONG_ACTION_BLOCKED"
				elseif not srvDashOn then
					verdict = "FAIL_SERVER_DROPPED_DODGE"
				else
					local srvStartEst = srvDashOn - oneWay
					leadMs = math.floor((tImpact - srvStartEst) * 1000 + 0.5)
					if subPing and (firstDef.clk - tPlay) <= 0.055 then
						verdict = "PASS_SUBPING_INSTANT_DODGE"
						pass = true; report.iframeDodges = report.iframeDodges + 1
					elseif leadMs >= -35 and leadMs <= 155 then
						verdict = "PASS_PERFECT_DODGE"
						pass = true; report.perfectDodges = report.perfectDodges + 1
					elseif leadMs > 155 and leadMs <= 430 then
						verdict = "PASS_DODGE_IFRAME"
						pass = true; report.iframeDodges = report.iframeDodges + 1
					elseif leadMs > 430 then
						verdict = "FAIL_DODGE_TOO_EARLY"
					else
						verdict = "FAIL_DODGE_TOO_LATE"
					end
				end
			else
				if clientEv == "DEF_DDG" and srvDashOn then
					local srvStartEst = srvDashOn - oneWay
					leadMs = math.floor((tImpact - srvStartEst) * 1000 + 0.5)
					if leadMs >= -35 and leadMs <= 430 then
						verdict = "PASS_FALLBACK_DODGE"
						pass = true; report.iframeDodges = report.iframeDodges + 1
					else
						verdict = "FAIL_FALLBACK_DODGE_TIMING"
					end
				elseif not srvParryOn then
					verdict = srvBlockOn and "FAIL_BLOCK_ONLY_NO_PARRY" or "FAIL_SERVER_DROPPED_PARRY"
				else
					local srvStartEst = srvParryOn - oneWay
					leadMs = math.floor((tImpact - srvStartEst) * 1000 + 0.5)
					local maxParryMs = math.floor(srvParryLife * 1000 + 30)
					if subPing and (firstDef.clk - tPlay) <= 0.055 then
						verdict = "PASS_SUBPING_INSTANT_PARRY"
						pass = true; report.normalParries = report.normalParries + 1
					elseif leadMs >= -35 and leadMs <= 105 then
						verdict = "PASS_PERFECT_PARRY"
						pass = true; report.perfectParries = report.perfectParries + 1
					elseif leadMs > 105 and leadMs <= maxParryMs then
						verdict = "PASS_NORMAL_PARRY"
						pass = true; report.normalParries = report.normalParries + 1
					elseif leadMs > maxParryMs then
						verdict = "FAIL_PARRY_TOO_EARLY"
					else
						verdict = "FAIL_PARRY_TOO_LATE"
					end
					if pass and parrySparkFn then
						task.spawn(pcall, parrySparkFn, { Character = myChar, Enemy = dummy })
					end
				end
			end
		end

		bConn:Disconnect()
		if GameAdapter.ourBlockHeld then GameAdapter.releaseBlock("anim_next") end
		clearQueues()
		myHrp.CFrame = anchorCf

		local rec = {
			idx = i, id = item.id, src = srcName, cat = sp.cat, hitAtMs = math.floor(hitSec * 1000),
			expect = item.expect, pass = pass, verdict = verdict,
			clientEv = clientEv, clientEtaMs = clientEtaMs, srvLeadMs = leadMs,
			trigToSrvMs = trigToSrvMs, avgDtMs = frameCount > 0 and math.floor((frameSum / frameCount) * 1000) or nil,
			skipNote = skipNote, pingMs = math.floor(pingMs),
		}
		table.insert(report.results, rec)
		ctx.elevateThread()
		if pass then
			report.passed = report.passed + 1
			lblLast.TextColor3 = Color3.fromRGB(130, 240, 155)
			lblLast.Text = ("LAST PASS: %s -> %s (srvLead=%sms, hitAt=%dms)"):format(srcName, verdict, tostring(leadMs or "-"), rec.hitAtMs)
		else
			report.failed = report.failed + 1
			table.insert(report.failures, rec)
			lblLast.TextColor3 = Color3.fromRGB(255, 105, 105)
			lblLast.Text = ("LAST FAIL: %s -> %s (srvLead=%sms, hitAt=%dms)"):format(srcName, verdict, tostring(leadMs or "-"), rec.hitAtMs)
		end
	end

	-- Verify ALL 4 COUNTER_STANCES produce 0 false parries/dodges
	resetArena(5.5, 0)
	for cid, csp in pairs(AnimCatalog.COUNTER_STANCES) do
		clearQueues(); task.wait(0.05)
		local seq0 = ParryEngine.Telemetry.seq
		ao.AnimationId = "rbxassetid://" .. tostring(cid)
		local okC, tr = pcall(function() return dAnim:LoadAnimation(ao) end)
		if okC and tr then tr:Play(0, 1, 1); task.wait(0.30); tr:Stop(0); tr:Destroy() end
		local bad = false
		for _, e in ipairs(logsSince(seq0)) do
			if e.ev == "DEF_BLK" or e.ev == "DEF_DDG" then bad = true end
		end
		if bad then
			report.counterFailed = report.counterFailed + 1
			table.insert(report.failures, { src = tostring(csp.src), verdict = "FAIL_FALSE_PARRY_ON_COUNTER" })
		else
			report.counterPassed = report.counterPassed + 1
		end
	end

	-- Verify 20 NON_THREATS produce 0 false parries/dodges
	local ntCount = 0
	for nid in pairs(AnimCatalog.NON_THREATS) do
		ntCount = ntCount + 1
		if ntCount > 20 then break end
		clearQueues()
		local seq0 = ParryEngine.Telemetry.seq
		ao.AnimationId = "rbxassetid://" .. tostring(nid)
		local okN, tr = pcall(function() return dAnim:LoadAnimation(ao) end)
		if okN and tr then tr:Play(0, 1, 1); task.wait(0.18); tr:Stop(0); tr:Destroy() end
		local bad = false
		for _, e in ipairs(logsSince(seq0)) do
			if e.ev == "DEF_BLK" or e.ev == "DEF_DDG" then bad = true end
		end
		if bad then
			report.nonThreatFailed = report.nonThreatFailed + 1
			table.insert(report.failures, { src = "NON_THREAT:" .. tostring(nid), verdict = "FAIL_FALSE_PARRY_ON_NONTHREAT" })
		else
			report.nonThreatPassed = report.nonThreatPassed + 1
		end
	end

	ao:Destroy()
end, debug.traceback)

ctx.elevateThread()
clearQueues()
if GameAdapter.ourBlockHeld then GameAdapter.releaseBlock("anim_done") end
pcall(function() if dummy and dummy.Parent then dummy:Destroy() end end)
pcall(function() if bannerGui and bannerGui.Parent then bannerGui:Destroy() end end)
myHrp.CFrame = anchorCf
S.parry.mode = prevState.parryMode
S.parry.parryChance = prevState.parryChance
S.parry.showHitboxes = prevState.showHitboxes
S.parry.threatHud = prevState.threatHud
S.parry.enabled = prevState.parryEnabled
setToggle("ParryEnabled", prevState.parryEnabled)

if not okAll then report.fatalError = tostring(errAll) end
ENV.__FluffyAnims205Progress = { state = "done", idx = report.totalAnims, total = report.totalAnims, passed = report.passed, failed = report.failed }
ENV.__FluffyAnims205Report = report
return report
