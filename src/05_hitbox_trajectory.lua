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
		local relSpeedSq = relVel:Dot(relVel)
		local toMe = myPos - curPos
		local effRadius = (tonumber(proj.radius) or 4.5) + 2.2 + (tonumber(extraPad) or 0)

		-- Already overlapping right now?
		local curDist = toMe.Magnitude
		if curDist <= effRadius then
			return true, 0.0, curDist
		end

		if relSpeedSq < 1.0 then
			return false, 999, curDist
		end

		-- Time of closest approach along relative velocity ray
		local tClosest = toMe:Dot(relVel) / relSpeedSq
		if tClosest < -0.04 then
			-- Already passed us!
			return false, -1, curDist
		end

		local tClamped = math.max(0, tClosest)
		local futureTravel = traveled + tClamped * speed
		if futureTravel > maxRange + effRadius then
			return false, 999, curDist
		end

		local closestSep = (toMe - relVel * tClamped).Magnitude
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
			-- Default "lane" (OBB forward box from attacker torso)
			local fwd = toMeXZ:Dot(lookXZ)
			local rightXZ = Vector3.new(-lookXZ.Z, 0, lookXZ.X)
			local lat = math.abs(toMeXZ:Dot(rightXZ))
			local hit = (fwd >= -2.4) and (fwd <= reach) and (lat <= width * 0.5 + 1.2)
			return hit, curDist, facingDeg
		end
	end

	-- ========================================================================
	-- 3D HITBOX VISUALIZER (Parented strictly in gethui()/CoreGui)
	-- ========================================================================
	local vizFolder = nil
	local vizPool = {}

	local function ensureVizFolder()
		if vizFolder and vizFolder.Parent then return vizFolder end
		vizFolder = Instance.new("Folder")
		vizFolder.Name = "CalamityHitboxViz"
		vizFolder:SetAttribute("FluffyOwner", "Calamity")
		vizFolder.Parent = ClientCtx.getOverlayParent()
		return vizFolder
	end

	regCleanup(function()
		if vizFolder then
			pcall(function() vizFolder:Destroy() end)
			vizFolder = nil
		end
		table.clear(vizPool)
	end)

	function HitboxMath.clearVisualizer()
		for _, item in ipairs(vizPool) do
			if item.adorn then item.adorn.Visible = false end
		end
	end

	function HitboxMath.renderThreats(threats)
		if not S.parry.showHitboxes or ClientCtx.Unloading or ClientCtx.Unloaded then
			HitboxMath.clearVisualizer()
			return
		end
		local folder = ensureVizFolder()
		local terrain = Workspace:FindFirstChildOfClass("Terrain") or Workspace
		local idx = 0

		for _, th in ipairs(threats) do
			if idx >= 10 then break end
			idx = idx + 1
			local slot = vizPool[idx]
			if not slot or not slot.adorn or not slot.adorn.Parent then
				local box = Instance.new("BoxHandleAdornment")
				box.Name = "ThreatBox" .. idx
				box.Adornee = terrain
				box.AlwaysOnTop = true
				box.ZIndex = 4
				box.Transparency = 0.62
				box.Parent = folder
				slot = { adorn = box }
				vizPool[idx] = slot
			end

			local box = slot.adorn
			local reach = tonumber(th.reach) or 9
			local width = tonumber(th.width) or 7
			local origin = th.curPos or th.origin
			local dir = th.dir or Vector3.new(0, 0, -1)
			if origin then
				if th.shape == "circle" then
					box.Size = Vector3.new(reach * 2, 5, reach * 2)
					box.CFrame = CFrame.new(origin)
				else
					local flat = Vector3.new(dir.X, 0, dir.Z)
					if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) else flat = flat.Unit end
					box.Size = Vector3.new(math.max(width, 2.5), 5.5, math.min(reach, 80))
					box.CFrame = CFrame.lookAt(origin + flat * (math.min(reach, 80) * 0.5), origin + flat * (math.min(reach, 80) + 1))
				end
				box.Color3 = th.unparryable and Color3.fromRGB(255, 75, 75)
					or (th.triggered and Color3.fromRGB(80, 255, 150) or Color3.fromRGB(255, 200, 70))
				box.Visible = true
			else
				box.Visible = false
			end
		end

		for j = idx + 1, #vizPool do
			if vizPool[j] and vizPool[j].adorn then
				vizPool[j].adorn.Visible = false
			end
		end
	end
end
