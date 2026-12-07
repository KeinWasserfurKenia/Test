-- WorldBuilder: baut Himmelsplatz, Brücken und die 8 Spielerinseln beim Serverstart

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local World = {}
World.plots = {}

local V = Vector3.new
local WHITE = Color3.new(1, 1, 1)
local BROWN = Color3.fromRGB(140, 95, 60)

local function newPart(props)
	local part = Instance.new("Part")
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = Enum.Material.SmoothPlastic
	if props.Shape then
		part.Shape = props.Shape
	end
	for key, value in pairs(props) do
		if key ~= "Parent" and key ~= "Shape" then
			part[key] = value
		end
	end
	part.Parent = props.Parent
	return part
end

-- Senkrechter Zylinder (Roblox-Zylinder liegen standardmäßig auf der X-Achse)
local function verticalCylinder(name, center, radius, height, color, material, parent)
	return newPart({
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Size = V(height, radius * 2, radius * 2),
		CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Parent = parent,
	})
end

local function fluff(position, size, color, parent, collide)
	return newPart({
		Name = "Fluff",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * size,
		CFrame = CFrame.new(position),
		Color = color,
		CanCollide = collide == true,
		CastShadow = false,
		Parent = parent,
	})
end

local function billboard(adornee, size, offset, maxDistance)
	local gui = Instance.new("BillboardGui")
	gui.Size = size
	gui.StudsOffset = offset
	gui.MaxDistance = maxDistance or 150
	gui.LightInfluence = 0
	gui.Adornee = adornee
	gui.Parent = adornee
	return gui
end

local function label(parent, text, size, position, color)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = position
	l.Text = text
	l.TextColor3 = color or WHITE
	l.TextScaled = true
	l.Font = Enum.Font.FredokaOne
	l.TextStrokeTransparency = 0.25
	l.Parent = parent
	return l
end
World.label = label
World.billboard = billboard

local function setupLighting()
	Lighting.ClockTime = 13
	Lighting.Brightness = 2.2
	Lighting.Ambient = Color3.fromRGB(110, 115, 135)
	Lighting.OutdoorAmbient = Color3.fromRGB(170, 180, 205)
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atmosphere = Instance.new("Atmosphere")
		atmosphere.Density = 0.22
		atmosphere.Haze = 1.2
		atmosphere.Color = Color3.fromRGB(205, 228, 255)
		atmosphere.Decay = Color3.fromRGB(150, 190, 255)
		atmosphere.Parent = Lighting
	end
	-- Wer vom Himmel fällt, respawnt schnell
	workspace.FallenPartsDestroyHeight = 20
end

function World.build()
	setupLighting()

	local W = Config.World
	local root = Instance.new("Folder")
	root.Name = "World"
	root.Parent = workspace

	local center = V(0, W.PlazaY, 0)
	World.plazaCenter = center

	-- Himmelsplatz
	verticalCylinder("Plaza", center - V(0, 4, 0), W.PlazaRadius, 8, Color3.fromRGB(242, 246, 255), nil, root)
	for i = 1, 16 do
		local a = i / 16 * math.pi * 2
		local r = W.PlazaRadius * 0.75
		fluff(center + V(math.cos(a) * r, -11 - (i % 3) * 2, math.sin(a) * r), 30, Color3.fromRGB(230, 236, 250), root)
	end

	-- Rand aus Wolkenkugeln mit Lücken für die Brücken
	for deg = 0, 359, 12 do
		local nearBridge = false
		for i = 1, W.PlotCount do
			local bridgeDeg = (i - 1) / W.PlotCount * 360
			local diff = math.abs(((deg - bridgeDeg + 180) % 360) - 180)
			if diff < 10 then
				nearBridge = true
			end
		end
		if not nearBridge then
			local a = math.rad(deg)
			fluff(center + V(math.cos(a) * (W.PlazaRadius - 1), 0.5, math.sin(a) * (W.PlazaRadius - 1)), 7, WHITE, root, true)
		end
	end

	-- Spawn und Wetterstation
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = V(12, 1, 12)
	spawn.CFrame = CFrame.new(center + V(0, 0.5, 16))
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Color = Color3.fromRGB(180, 220, 255)
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = root

	local station = verticalCylinder("Wetterstation", center + V(0, 7, 0), 3, 14, Color3.fromRGB(120, 170, 230), nil, root)
	newPart({
		Name = "Wetterhahn",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 4,
		CFrame = CFrame.new(center + V(0, 16, 0)),
		Color = Color3.fromRGB(255, 210, 80),
		Material = Enum.Material.Neon,
		Parent = root,
	})
	local stationGui = billboard(station, UDim2.fromOffset(420, 150), V(0, 15, 0), 400)
	label(stationGui, "☁️ CATCH A CLOUD", UDim2.new(1, 0, 0.42, 0), UDim2.new(), Color3.fromRGB(255, 255, 255))
	label(stationGui, "Fang die Wolken hier am Himmelsplatz!", UDim2.new(1, 0, 0.24, 0), UDim2.new(0, 0, 0.42, 0), Color3.fromRGB(190, 225, 255))
	World.stormLabel = label(stationGui, "", UDim2.new(1, 0, 0.3, 0), UDim2.new(0, 0, 0.68, 0), Color3.fromRGB(255, 200, 90))

	-- Inseln
	for i = 1, W.PlotCount do
		local angle = (i - 1) / W.PlotCount * math.pi * 2
		local dir = V(math.cos(angle), 0, math.sin(angle))
		local islandCenter = center + dir * W.PlotDistance
		local toPlaza = -dir
		local hue = (i - 1) / W.PlotCount

		local folder = Instance.new("Model")
		folder.Name = "Insel" .. i
		folder.Parent = root

		verticalCylinder("Island", islandCenter - V(0, 4, 0), W.IslandRadius, 8, Color3.fromHSV(hue, 0.16, 1), nil, folder)
		for k = 1, 7 do
			local a = k / 7 * math.pi * 2
			fluff(islandCenter + V(math.cos(a) * 22, -10 - (k % 2) * 3, math.sin(a) * 22), 24, Color3.fromHSV(hue, 0.08, 0.95), folder)
		end

		-- Brücke zum Himmelsplatz
		local a = center + dir * (W.PlazaRadius - 3)
		local b = islandCenter - dir * (W.IslandRadius - 3)
		local length = (b - a).Magnitude
		local mid = (a + b) / 2 - V(0, 1, 0)
		local bridgeCF = CFrame.lookAt(mid, mid + dir)
		newPart({ Name = "Bridge", Size = V(12, 2, length), CFrame = bridgeCF, Color = Color3.fromHSV(hue, 0.3, 0.95), Parent = folder })
		for _, side in { -1, 1 } do
			newPart({ Name = "Rail", Size = V(0.8, 2.5, length), CFrame = bridgeCF * CFrame.new(side * 6.4, 2.2, 0), Color = WHITE, Parent = folder })
		end

		-- Wolkenplätze im Bogen um die Insel, mit Lücke zur Brücke
		local baseAngle = math.atan2(toPlaza.Z, toPlaza.X)
		local slots = {}
		local maxSlots = Config.Island.MaxSlots
		for k = 1, maxSlots do
			local slotAngle = baseAngle + math.rad(40) + (k - 1) * math.rad(280 / (maxSlots - 1))
			local pos = islandCenter + V(math.cos(slotAngle), 0, math.sin(slotAngle)) * W.SlotRadius
			local pad = newPart({
				Name = "Slot" .. k,
				Size = V(8, 1, 8),
				CFrame = CFrame.new(pos + V(0, 0.5, 0)),
				Color = Color3.fromHSV(hue, 0.4, 0.92),
				Parent = folder,
			})
			local cloudPos = pos + V(0, 8.5, 0)
			local lockGui = billboard(pad, UDim2.fromOffset(120, 50), V(0, 3, 0), 80)
			label(lockGui, "🔒 Shop", UDim2.fromScale(1, 1), UDim2.new(), WHITE)
			lockGui.Enabled = false
			slots[k] = {
				pad = pad,
				cloudCF = CFrame.lookAt(cloudPos, V(islandCenter.X, cloudPos.Y, islandCenter.Z)),
				lockGui = lockGui,
			}
		end

		-- Regenfass in der Inselmitte
		local barrel = verticalCylinder("Regenfass", islandCenter + V(0, 3.5, 0), 3.5, 7, BROWN, Enum.Material.Wood, folder)
		newPart({
			Name = "Wasser",
			Shape = Enum.PartType.Cylinder,
			Size = V(0.4, 6.4, 6.4),
			CFrame = CFrame.new(islandCenter + V(0, 7.1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(90, 170, 255),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = folder,
		})
		local barrelGui = billboard(barrel, UDim2.fromOffset(240, 80), V(0, 7, 0), 140)
		label(barrelGui, "💧 Regenfass – berühren!", UDim2.new(1, 0, 0.42, 0), UDim2.new(), WHITE)
		local barrelLabel = label(barrelGui, "", UDim2.new(1, 0, 0.58, 0), UDim2.new(0, 0, 0.42, 0), Color3.fromRGB(130, 220, 255))

		-- Schutzkuppel für den Blitzableiter
		local dome = newPart({
			Name = "Kuppel",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * (W.IslandRadius * 2 + 10),
			CFrame = CFrame.new(islandCenter),
			Color = Color3.fromRGB(255, 225, 90),
			Material = Enum.Material.ForceField,
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			Parent = folder,
		})

		-- Inselschild
		local signPos = islandCenter + toPlaza * (W.IslandRadius - 4)
		local post = newPart({ Name = "Schild", Size = V(1, 10, 1), CFrame = CFrame.new(signPos + V(0, 5, 0)), Color = BROWN, Parent = folder })
		local signGui = billboard(post, UDim2.fromOffset(320, 96), V(0, 8, 0), 300)
		local signLabel = label(signGui, "Freie Insel", UDim2.new(1, 0, 0.6, 0), UDim2.new(), WHITE)
		local signStatus = label(signGui, "", UDim2.new(1, 0, 0.4, 0), UDim2.new(0, 0, 0.6, 0), Color3.fromRGB(255, 220, 110))

		local cloudFolder = Instance.new("Folder")
		cloudFolder.Name = "Wolken"
		cloudFolder.Parent = folder

		local spawnPos = islandCenter + toPlaza * 14 + V(0, 3, 0)

		World.plots[i] = {
			index = i,
			center = islandCenter,
			dir = dir,
			hue = hue,
			slots = slots,
			barrel = barrel,
			barrelLabel = barrelLabel,
			dome = dome,
			signLabel = signLabel,
			signStatus = signStatus,
			spawnCF = CFrame.lookAt(spawnPos, V(islandCenter.X, spawnPos.Y, islandCenter.Z)),
			cloudFolder = cloudFolder,
			models = {},
			owner = nil,
		}
	end

	return World.plots
end

return World
