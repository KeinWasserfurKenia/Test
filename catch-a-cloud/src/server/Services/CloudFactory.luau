-- CloudFactory: baut die Wolken-Modelle mit Gesicht, Stil-Effekten, Mutationen und Namensschild

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Util = require(Shared:WaitForChild("Util"))

local Factory = {}

local V = Vector3.new
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

local LAYOUTS = {
	puff = {
		{ V(0, 0, 0), 4 },
		{ V(-2.4, -0.4, 0.2), 3 },
		{ V(2.4, -0.4, 0.2), 3 },
		{ V(-1.2, 1.1, 0.6), 3 },
		{ V(1.2, 1.1, 0.6), 3 },
		{ V(0, -0.3, 1.5), 3.2 },
	},
	tornado = {
		{ V(0, 0, 0), 4 },
		{ V(-2.1, 0.3, 0.4), 2.8 },
		{ V(2.1, 0.3, 0.4), 2.8 },
		{ V(0, -2.2, 0.3), 3.1 },
		{ V(0, -3.8, 0.5), 2.3 },
		{ V(0, -5.0, 0.6), 1.6 },
		{ V(0, -5.9, 0.7), 1.0 },
	},
}

local function makePart(shape, size, color, material)
	local part = Instance.new("Part")
	part.Shape = shape
	part.Size = size
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Anchored = false
	part.CanCollide = false
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

local function luminance(c)
	return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Texture = SPARKLE
	e.LightEmission = 0.4
	for key, value in pairs(props) do
		e[key] = value
	end
	e.Parent = parent
	return e
end

-- Baut den reinen Wolkenkörper. Gibt das Model zurück (PrimaryPart = verankerter Kern).
function Factory.assemble(style, s, baseColor, mut)
	local model = Instance.new("Model")
	local layout = LAYOUTS[style == "tornado" and "tornado" or "puff"]
	local n = #layout
	local baseHue = baseColor:ToHSV()
	local primary

	local bodyColor = baseColor
	for i, item in ipairs(layout) do
		local color = baseColor
		local material = Enum.Material.SmoothPlastic
		if style == "aurora" then
			color = Color3.fromHSV((baseHue + (i - 1) / n * 0.35) % 1, 0.55, 1)
			material = Enum.Material.Neon
		end
		if mut == "Rainbow" then
			color = Color3.fromHSV((i - 1) / n, 0.55, 1)
		elseif mut == "Gold" then
			color = Color3.fromRGB(255, 205, 60)
			material = Enum.Material.Foil
		elseif mut == "Frozen" then
			color = Color3.fromRGB(180, 225, 255)
			material = Enum.Material.Ice
		elseif mut == "Night" then
			color = Color3.fromRGB(45, 45, 100)
		end
		if i == 1 then
			bodyColor = color
		end
		local part = makePart(Enum.PartType.Ball, Vector3.one * item[2] * s, color, material)
		part.Name = if i == 1 then "Core" else "Puff"
		part.CFrame = CFrame.new(item[1] * s)
		part.Parent = model
		if i == 1 then
			primary = part
		end
	end
	primary.Anchored = true
	model.PrimaryPart = primary

	-- Gesicht (schaut nach -Z, also in Blickrichtung des Modells)
	local dark = luminance(bodyColor) > 0.45
	local faceColor = if dark then Color3.fromRGB(35, 35, 50) else Color3.fromRGB(250, 250, 255)
	for _, x in { -0.75, 0.75 } do
		local eye = makePart(Enum.PartType.Ball, Vector3.one * 0.6 * s, faceColor)
		eye.Name = "Auge"
		eye.CFrame = CFrame.new(V(x, 0.35, -1.85) * s)
		eye.Parent = model
		local cheek = makePart(Enum.PartType.Ball, Vector3.one * 0.5 * s, Color3.fromRGB(255, 150, 170))
		cheek.Name = "Wange"
		cheek.Transparency = 0.25
		cheek.CFrame = CFrame.new(V(x * 1.75, -0.15, -1.55) * s)
		cheek.Parent = model
	end
	local mouth = makePart(Enum.PartType.Block, V(0.9, 0.18, 0.2) * s, faceColor)
	mouth.Name = "Mund"
	mouth.CFrame = CFrame.new(V(0, -0.42, -1.95) * s)
	mouth.Parent = model

	-- Stil-Extras
	if style == "storm" then
		for k, data in { { V(0.6, -2.7, 0), 25 }, { V(0.25, -4.1, 0), -25 } } do
			local bolt = makePart(Enum.PartType.Block, V(0.35, 1.8, 0.35) * s, Color3.fromRGB(255, 235, 80), Enum.Material.Neon)
			bolt.Name = "Blitz" .. k
			bolt.CFrame = CFrame.new(data[1] * s) * CFrame.Angles(0, 0, math.rad(data[2]))
			bolt.Parent = model
		end
	elseif style == "snow" then
		emitter(primary, {
			Color = ColorSequence.new(Color3.new(1, 1, 1)),
			Size = NumberSequence.new(0.35 * s),
			Rate = 8,
			Lifetime = NumberRange.new(2.5, 3.5),
			Speed = NumberRange.new(2, 4),
			EmissionDirection = Enum.NormalId.Bottom,
			SpreadAngle = Vector2.new(30, 30),
		})
	elseif style == "meteor" then
		local fire = Instance.new("Fire")
		fire.Size = 5 * s
		fire.Heat = 9
		fire.Color = baseColor
		fire.SecondaryColor = Color3.fromRGB(255, 240, 150)
		fire.Parent = primary
	elseif style == "halo" then
		for k = 1, 12 do
			local a = k / 12 * math.pi * 2
			local bead = makePart(Enum.PartType.Ball, Vector3.one * 0.45 * s, Color3.fromRGB(255, 240, 150), Enum.Material.Neon)
			bead.Name = "Halo"
			bead.CFrame = CFrame.new(V(math.cos(a) * 1.8, 2.9, math.sin(a) * 1.8) * s)
			bead.Parent = model
		end
	end
	if style == "aurora" or style == "halo" or style == "meteor" then
		local light = Instance.new("PointLight")
		light.Color = baseColor
		light.Range = 14
		light.Brightness = 1.5
		light.Parent = primary
	end

	-- Mutations-Effekte
	if mut == "Gold" then
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = Color3.fromRGB(255, 215, 80)
		sparkles.Parent = primary
	elseif mut == "Night" then
		emitter(primary, {
			Color = ColorSequence.new(Color3.fromRGB(255, 255, 220)),
			Size = NumberSequence.new(0.25 * s),
			Rate = 6,
			Lifetime = NumberRange.new(1.5, 2.5),
			Speed = NumberRange.new(0.5, 1.5),
			LightEmission = 1,
		})
	elseif mut == "Charged" then
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = Color3.fromRGB(255, 255, 90)
		sparkles.Parent = primary
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 255, 120)
		light.Range = 16
		light.Brightness = 2
		light.Parent = primary
	elseif mut == "Rainbow" then
		emitter(primary, {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 255, 140)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 140, 255)),
			}),
			Size = NumberSequence.new(0.4 * s),
			Rate = 5,
			Lifetime = NumberRange.new(1, 2),
			Speed = NumberRange.new(1, 2),
		})
	end

	-- Alles an den Kern schweißen
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part ~= primary then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = primary
			weld.Part1 = part
			weld.Parent = part
		end
	end

	return model
end

local function addLabel(model, entry, s)
	local rarity = Util.rarityOf(entry)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(210, 84)
	gui.StudsOffset = V(0, 3.2 * s + 2.2, 0)
	gui.MaxDistance = 75
	gui.LightInfluence = 0
	gui.Adornee = model.PrimaryPart
	gui.Parent = model.PrimaryPart

	local function line(name, text, y, h, color)
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, 0, h, 0)
		l.Position = UDim2.new(0, 0, y, 0)
		l.Text = text
		l.TextColor3 = color
		l.TextScaled = true
		l.Font = Enum.Font.FredokaOne
		l.TextStrokeTransparency = 0.2
		l.Parent = gui
		return l
	end

	local sub = rarity.name
	local mutLabel = Util.mutationLabel(entry)
	if mutLabel then
		sub ..= " · " .. mutLabel
	end
	line("Title", Util.cloudName(entry), 0, 0.3, Color3.new(1, 1, 1))
	line("Sub", sub, 0.3, 0.25, rarity.color)
	line("Income", "+" .. Util.format(Util.cloudIncome(entry)) .. "/s", 0.55, 0.25, Color3.fromRGB(120, 255, 140))
	line("Status", "", 0.8, 0.2, Color3.fromRGB(255, 220, 110))
end

-- Baut eine Wolke aus einem Inventar-Eintrag { id, mut, lvl }
function Factory.build(entry, opts)
	opts = opts or {}
	local def = Config.CloudById[entry.id]
	local rarity = Config.RarityIndex[def.rarity]
	local s = rarity.scale * (1 + 0.08 * ((entry.lvl or 1) - 1))
	local model = Factory.assemble(def.style, s, def.color, entry.mut)
	model.Name = def.name
	model:SetAttribute("CloudId", entry.id)
	addLabel(model, entry, s)

	if opts.rain then
		emitter(model.PrimaryPart, {
			Color = ColorSequence.new(Color3.fromRGB(120, 190, 255)),
			Size = NumberSequence.new(0.22),
			Rate = 14,
			Lifetime = NumberRange.new(0.7, 0.9),
			Speed = NumberRange.new(12, 14),
			EmissionDirection = Enum.NormalId.Bottom,
			SpreadAngle = Vector2.new(18, 18),
		})
	end
	return model
end

return Factory
