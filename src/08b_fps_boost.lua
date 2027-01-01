-- [premium]
-- ============================================================================
-- FLUFFY (CALAMITY) - 08b ULTRA FPS BOOST
-- Strips everything that is only there to be looked at, for farming while away. Parts keep their shape and collision,
-- characters keep their animations, so farms and Auto Parry see the same game. Measured on v1349: images went from
-- 996 to 140 MB, draw calls from 286 to 164. The game's own menus cost next to nothing, so they stay. What is stripped
-- stays gone until the next join.
-- ============================================================================
do (function()
	local Boost = { on = false, done = 0 }
	ClientCtx.FpsBoost = Boost

	local BUDGET_SEC = 0.002 -- per frame, so a busy server joining in doesn't cost the frames we came to save
	local Material = Enum.Material.SmoothPlastic
	local queue, first, last = {}, 1, 0
	local connections = {}

	local function add(inst)
		last = last + 1
		queue[last] = inst
	end

	-- Invisible menus whose only job is to keep effect images loaded, 300 of them. As long as they do, nothing is freed
	local function isPin(gui)
		return gui:IsA("ScreenGui") and (gui.Name:find("Hold$") or gui.Name:find("Pin$") or gui.Name:find("Preload$")) ~= nil
	end

	local map
	local strip = {
		Decal = function(d) d.Texture = "" end,
		ParticleEmitter = function(d) d.Enabled, d.Texture = false, "" end,
		Trail = function(d) d.Enabled, d.Texture = false, "" end,
		SurfaceAppearance = function(d) d:Destroy() end,
		SpecialMesh = function(d) d.TextureId = "" end,
		Shirt = function(d) d.ShirtTemplate = "" end,
		Pants = function(d) d.PantsTemplate = "" end,
		ShirtGraphic = function(d) d.Graphic = "" end,
		MaterialVariant = function(d) d.ColorMap, d.NormalMap, d.RoughnessMap, d.MetalnessMap = "", "", "", "" end,
		Sky = function(d)
			d.CelestialBodiesShown, d.StarCount = false, 0
			for _, side in ipairs({ "Bk", "Dn", "Ft", "Lf", "Rt", "Up" }) do d["Skybox" .. side] = "" end
		end,
	}
	strip.Texture, strip.Beam = strip.Decal, strip.Trail
	strip.ImageLabel = function(d)
		local gui = d:FindFirstAncestorOfClass("ScreenGui")
		if gui and isPin(gui) then d.Image = "" end
	end
	local function off(d) d.Enabled = false end
	for _, class in ipairs({ "PointLight", "SpotLight", "SurfaceLight", "Fire", "Smoke", "Sparkles" }) do strip[class] = off end

	local function stripPart(part)
		part.CastShadow = false
		if part:IsA("MeshPart") and part.TextureID ~= "" then part.TextureID = "" end
		if not (map and part:IsDescendantOf(map)) then return end
		if part.Material ~= Material then part.Material = Material end
		part.Reflectance = 0
		-- plants, pebbles and trims: nothing stands on them or runs into them
		if not part.CanCollide and part.Transparency < 1 then part.Transparency = 1 end
	end

	local function stripOne(inst)
		local fn = strip[inst.ClassName] or inst:IsA("BasePart") and not inst:IsA("Terrain") and stripPart
		if fn then
			fn(inst)
			Boost.done = Boost.done + 1
		end
	end

	local function work()
		local stop = os.clock() + BUDGET_SEC
		while first <= last do
			local inst = queue[first]
			queue[first] = nil
			first = first + 1
			pcall(stripOne, inst)
			if os.clock() >= stop then return end
		end
		first, last = 1, 0
	end

	local function stop()
		Boost.on = false
		for _, con in ipairs(connections) do con:Disconnect() end
		table.clear(connections)
		table.clear(queue)
		first, last = 1, 0
	end

	function Boost.set(on)
		if (on == true) == Boost.on then return end
		if not on then return stop() end
		Boost.on = true
		map = Workspace:FindFirstChild("Map")
		pcall(function()
			local terrain = Workspace.Terrain
			terrain.WaterWaveSize, terrain.WaterWaveSpeed, terrain.WaterReflectance = 0, 0, 0
			if type(sethiddenproperty) == "function" then sethiddenproperty(terrain, "Decoration", false) end
		end)
		local roots = { game:GetService("MaterialService"), game:GetService("Lighting"), Workspace, ReplicatedStorage }
		for _, root in ipairs(roots) do
			-- effects are copied from ReplicatedStorage: stripped there, their images are never loaded at all
			connections[#connections + 1] = regConn(root.DescendantAdded:Connect(add))
			for _, inst in ipairs(root:GetDescendants()) do add(inst) end
		end
		local menus = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local function pin(gui)
			if not isPin(gui) then return end
			connections[#connections + 1] = regConn(gui.DescendantAdded:Connect(add))
			for _, inst in ipairs(gui:GetDescendants()) do add(inst) end
		end
		if menus then
			connections[#connections + 1] = regConn(menus.ChildAdded:Connect(pin))
			for _, gui in ipairs(menus:GetChildren()) do pin(gui) end
		end
		connections[#connections + 1] = regConn(RunService.Heartbeat:Connect(work))
	end

	function Boost.left() return last - first + 1 end

	table.insert(ClientCtx.Cleanups, stop)
end)() end
-- [/premium]
