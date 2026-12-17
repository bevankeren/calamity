-- ============================================================================
-- FLUFFY (CALAMITY) — 05 HITBOX GEOMETRY, TRAJECTORY SOLVER & 3D VISUALIZER
-- Pure math functions for OBB/Lane, Cone, Sphere/Circle, and Swept Projectile
-- Cylinder Time-To-Contact (TTC) with relative velocity & point-blank cross-up.
-- ============================================================================
local HitboxMath = {}
ClientCtx.HitboxMath = HitboxMath

do
	local function flatVec(v)
		return Vector3.new(v.X, 0, v.Z)
	end

	-- Closest point & distance from point P to segment [A, B], plus parameter t in [0, 1]
	function HitboxMath.pointToSegment(p, a, b)
		local ab = b - a
		local lenSq = ab:Dot(ab)
		if lenSq < 1e-6 then
			return (p - a).Magnitude, 0, a
		end
		local t = math.clamp((p - a):Dot(ab) / lenSq, 0, 1)
		local closest = a + ab * t
		return (p - closest).Magnitude, t, closest
	end

	-- Solve 3D moving projectile ETA & closest approach distance to local player
	-- proj: { origin, dir (unit), speed, maxRange, radius, bornAt }
	-- myPos, myVel: Vector3
	function HitboxMath.solveProjectileThreat(proj, myPos, myVel, now, extraPad)
		local elapsed = math.max(0, now - proj.bornAt)
		local speed = math.max(tonumber(proj.speed) or 150, 1)
		local dir = proj.dir
		if not dir or dir.Magnitude < 1e-4 then
			return false, 999, 999
		end
		dir = dir.Unit

		local traveled = elapsed * speed
		local maxRange = tonumber(proj.maxRange) or 160
		if traveled > maxRange + 8 then
			return false, -1, 999
		end

		local curPos = proj.origin + dir * traveled
		local projVel = dir * speed
		local relVel = projVel - (myVel or Vector3.zero) * 0.65
		-- Compress vertical Y offset slightly for tall character hurtboxes & overhead fan projectiles (e.g. CrossesOfLight +5st Y)
		local yScale = proj.tallCylinder and 0.38 or 0.62
		local relVelScaled = Vector3.new(relVel.X, relVel.Y * yScale, relVel.Z)
		local relSpeedSq = relVelScaled:Dot(relVelScaled)
		local rawToMe = myPos - curPos
		local toMe = Vector3.new(rawToMe.X, rawToMe.Y * yScale, rawToMe.Z)
		local effRadius = (tonumber(proj.radius) or 4.5) + 2.4 + (tonumber(extraPad) or 0)

		-- Already overlapping right now?
		local curDist = toMe.Magnitude
		if curDist <= effRadius then
			return true, 0.0, curDist
		end

		if relSpeedSq < 1.0 then
			return false, 999, curDist
		end

		-- Time of closest approach along relative velocity ray
		local tClosest = toMe:Dot(relVelScaled) / relSpeedSq
		if tClosest < -0.04 then
			-- Already passed us!
			return false, -1, curDist
		end

		local tClamped = math.max(0, tClosest)
		local futureTravel = traveled + tClamped * speed
		if futureTravel > maxRange + effRadius then
			return false, 999, curDist
		end

		local closestSep = (toMe - relVelScaled * tClamped).Magnitude
		if closestSep > effRadius then
			return false, tClamped, closestSep
		end

		-- Compute exact entry time into the sphere of radius `effRadius` (not center of sphere!)
		local halfChordSq = math.max(0, effRadius * effRadius - closestSep * closestSep)
		local dtBack = math.sqrt(halfChordSq / relSpeedSq)
		local tEnter = math.max(0, tClosest - dtBack)
		return true, tEnter, closestSep
	end

	-- Evaluate melee / AoE / linear beam hitbox containment at predicted impact time
	-- spec: { shape = "lane"|"cone"|"circle"|"ray", reach, width }
	function HitboxMath.evaluateMeleeOrBeam(attPos, attLook, attVel, myPos, myVel, etaSec, spec, extraPad)
		local dt = math.clamp(tonumber(etaSec) or 0, 0, 0.45)
		-- Project horizontal motion over remaining windup (bounded to avoid wild extrapolation)
		local aVelXZ = attVel and Vector3.new(attVel.X, 0, attVel.Z) or Vector3.zero
		local mVelXZ = myVel and Vector3.new(myVel.X, 0, myVel.Z) or Vector3.zero
		if aVelXZ.Magnitude > 55 then aVelXZ = aVelXZ.Unit * 55 end
		if mVelXZ.Magnitude > 55 then mVelXZ = mVelXZ.Unit * 55 end

		local predAtt = attPos + aVelXZ * (dt * 0.75)
		local predMe  = myPos + mVelXZ * (dt * 0.65)
		local curDelta = myPos - attPos
		local predDelta = predMe - predAtt

		local curDist = curDelta.Magnitude
		local predDist = predDelta.Magnitude
		local dy = math.abs(predDelta.Y)
		local pad = tonumber(extraPad) or 2.0
		local shape = spec.shape or "lane"
		local reach = (tonumber(spec.reach) or 9.0) + pad
		local width = (tonumber(spec.width) or 7.0) + pad * 0.85

		-- Vertical sanity gate for non-spherical ground attacks
		if shape ~= "circle" and shape ~= "ray" and dy > 12.5 + pad then
			return false, curDist, 180
		end

		local lookXZ = flatVec(attLook or Vector3.new(0, 0, -1))
		if lookXZ.Magnitude < 1e-3 then
			lookXZ = Vector3.new(0, 0, -1)
		else
			lookXZ = lookXZ.Unit
		end

		local toMeXZ = flatVec(predDelta)
		local distXZ = toMeXZ.Magnitude
		local facingDeg = 0
		if distXZ > 0.05 then
			local dot = math.clamp(lookXZ:Dot(toMeXZ / distXZ), -1, 1)
			facingDeg = math.deg(math.acos(dot))
		end

		-- Point-blank overlap (< 3.2 studs) hits regardless of facing jitter in PvP!
		if math.min(curDist, predDist) <= 3.2 + pad * 0.35 and dy <= 8.5 then
			return true, curDist, facingDeg
		end

		if shape == "circle" then
			local hit = (math.min(curDist, predDist) <= reach)
			return hit, curDist, facingDeg
		elseif shape == "cone" then
			local hit = (math.min(curDist, predDist) <= reach) and (facingDeg <= 82)
			return hit, curDist, facingDeg
		elseif shape == "ray" then
			local look3 = (attLook and attLook.Magnitude > 1e-3) and attLook.Unit or lookXZ
			local segEnd = predAtt + look3 * reach
			local perpDist = HitboxMath.pointToSegment(predMe, predAtt - look3 * 1.5, segEnd)
			local hit = (perpDist <= width * 0.5 + 1.4)
			return hit, curDist, facingDeg
		else
			-- Default "lane" (OBB forward box from attacker torso, checking both current & predicted lunge)
			local curToMeXZ = flatVec(curDelta)
			local fwdPred = toMeXZ:Dot(lookXZ)
			local fwdCur = curToMeXZ:Dot(lookXZ)
			local rightXZ = Vector3.new(-lookXZ.Z, 0, lookXZ.X)
			local latPred = math.abs(toMeXZ:Dot(rightXZ))
			local latCur = math.abs(curToMeXZ:Dot(rightXZ))
			local halfW = width * 0.5 + 1.8
			local hitPred = (fwdPred >= -3.0) and (fwdPred <= reach) and (latPred <= halfW)
			local hitCur  = (fwdCur >= -3.0) and (fwdCur <= reach) and (latCur <= halfW)
			return (hitPred or hitCur), curDist, facingDeg
		end
	end

	-- ========================================================================
	-- 3D HITBOX VISUALIZER (Parented strictly in gethui()/CoreGui)
	-- ========================================================================
	local vizFolder = nil
	local vizPool = {}

	local function ensureVizFolder()
		ClientCtx.elevateThread()
		if vizFolder and vizFolder.Parent then return vizFolder end
		vizFolder = Instance.new("Folder")
		vizFolder.Name = "CalamityHitboxViz"
		vizFolder:SetAttribute("FluffyOwner", "Calamity")
		vizFolder.Parent = ClientCtx.get3dOverlayParent()
		return vizFolder
	end

	regCleanup(function()
		ClientCtx.elevateThread()
		if vizFolder then
			pcall(function() vizFolder:Destroy() end)
			vizFolder = nil
		end
		table.clear(vizPool)
	end)

	function HitboxMath.clearVisualizer()
		ClientCtx.elevateThread()
		for _, item in ipairs(vizPool) do
			if item.box then item.box.Visible = false end
			if item.cyl then item.cyl.Visible = false end
			if item.line then item.line.Visible = false end
		end
	end

	function HitboxMath.renderThreats(threats, anchorPart)
		ClientCtx.elevateThread()
		if not S.parry.showHitboxes or ClientCtx.Unloading or ClientCtx.Unloaded then
			HitboxMath.clearVisualizer()
			return
		end
		local myHrp = anchorPart
		if not myHrp or not myHrp.Parent then
			local ch = LocalPlayer.Character
			myHrp = ch and (ch:FindFirstChild("HumanoidRootPart") or ch.PrimaryPart)
		end
		if not myHrp or not myHrp:IsA("BasePart") then
			HitboxMath.clearVisualizer()
			return
		end

		local folder = ensureVizFolder()
		local baseCF = myHrp.CFrame
		local idx = 0

		for _, th in ipairs(threats) do
			if idx >= 14 then break end
			local origin = th.curPos or th.origin
			if origin then
				idx = idx + 1
				local slot = vizPool[idx]
				if not slot or not slot.box or not slot.box.Parent then
					local box = Instance.new("BoxHandleAdornment")
					box.Name = "ThreatBox" .. idx
					box.AlwaysOnTop = true
					box.ZIndex = 4
					box.Transparency = 0.62
					box.Parent = folder

					local cyl = Instance.new("CylinderHandleAdornment")
					cyl.Name = "ThreatDisc" .. idx
					cyl.AlwaysOnTop = true
					cyl.ZIndex = 4
					cyl.Transparency = 0.60
					cyl.Height = 0.35
					cyl.Parent = folder

					local line = Instance.new("LineHandleAdornment")
					line.Name = "ThreatAxis" .. idx
					line.AlwaysOnTop = true
					line.ZIndex = 5
					line.Thickness = 3
					line.Transparency = 0.15
					line.Parent = folder

					slot = { box = box, cyl = cyl, line = line }
					vizPool[idx] = slot
				end

				local reach = math.clamp(tonumber(th.reach) or 9, 2, 110)
				local width = math.clamp(tonumber(th.width) or 7, 2, 60)
				local dir = th.dir or Vector3.new(0, 0, -1)
				local col = th.idlePreview and Color3.fromRGB(176, 170, 160)
					or (th.unparryable and Color3.fromRGB(226, 104, 86))
					or (th.triggered and Color3.fromRGB(130, 228, 162))
					or Color3.fromRGB(232, 200, 130)

				slot.box.Adornee = myHrp
				slot.cyl.Adornee = myHrp
				slot.line.Adornee = myHrp

				if th.shape == "circle" or th.shape == "lockon" then
					local worldDiscCF = CFrame.new(origin - Vector3.new(0, 2.2, 0)) * CFrame.Angles(math.rad(90), 0, 0)
					slot.cyl.Radius = reach
					slot.cyl.Height = th.idlePreview and 0.18 or 0.45
					slot.cyl.Color3 = col
					slot.cyl.Transparency = th.idlePreview and 0.80 or 0.60
					slot.cyl.CFrame = baseCF:ToObjectSpace(worldDiscCF)
					slot.cyl.Visible = true
					slot.box.Visible = false
					slot.line.Visible = false
				else
					local flat = Vector3.new(dir.X, 0, dir.Z)
					if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) else flat = flat.Unit end
					local len = math.min(reach, 85)
					local worldBoxCF = CFrame.lookAt(origin + flat * (len * 0.5), origin + flat * (len + 1))
					local worldLineCF = CFrame.lookAt(origin, origin + flat * len)

					slot.box.Size = Vector3.new(math.max(width, 2.4), th.idlePreview and 0.25 or 4.8, len)
					slot.box.Color3 = col
					slot.box.Transparency = th.idlePreview and 0.82 or 0.64
					slot.box.CFrame = baseCF:ToObjectSpace(worldBoxCF)
					slot.box.Visible = true

					slot.line.Length = len
					slot.line.Color3 = col
					slot.line.Transparency = th.idlePreview and 0.55 or 0.15
					slot.line.CFrame = baseCF:ToObjectSpace(worldLineCF)
					slot.line.Visible = true

					slot.cyl.Visible = false
				end
			end
		end

		for j = idx + 1, #vizPool do
			local s = vizPool[j]
			if s then
				if s.box then s.box.Visible = false end
				if s.cyl then s.cyl.Visible = false end
				if s.line then s.line.Visible = false end
			end
		end
	end
end
