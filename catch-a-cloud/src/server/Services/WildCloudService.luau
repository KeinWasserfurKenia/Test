-- WildCloudService: wilde Wolken am Himmelsplatz erscheinen lassen, treiben lassen und fangen

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Util = require(Shared:WaitForChild("Util"))

local Wild = {}
Wild.luckUntil = 0

local ctx
local rng = Random.new()
local active = {} -- [ProximityPrompt] = { model, entry }
local count = 0
local folder

local RED = Color3.fromRGB(255, 110, 110)
local GREEN = Color3.fromRGB(120, 255, 140)

local function now()
	return workspace:GetServerTimeNow()
end

function Wild.init(c)
	ctx = c
end

function Wild.setup()
	folder = Instance.new("Folder")
	folder.Name = "WildeWolken"
	folder.Parent = workspace

	task.spawn(function()
		while true do
			task.wait(Config.Wild.SpawnInterval)
			if count < Config.Wild.MaxClouds then
				local ok, err = pcall(Wild.spawnOne)
				if not ok then
					warn("[Wild.spawn]", err)
				end
			end
		end
	end)
end

-- Wetterhoroskop: jeden Tag ist eine andere Wolke (Ungewöhnlich bis Legendär) häufiger
function Wild.featuredId()
	local pool = {}
	for _, def in ipairs(Config.Clouds) do
		local order = Config.RarityIndex[def.rarity].order
		if order >= 2 and order <= 5 then
			table.insert(pool, def.id)
		end
	end
	local day = math.floor(os.time() / 86400)
	return pool[(day % #pool) + 1]
end

function Wild.isNight()
	local t = Lighting.ClockTime
	return t >= 19 or t < 6
end

function Wild.isWinter()
	local month = os.date("!*t").month
	return month == 12 or month <= 2
end

function Wild.addLuck(seconds)
	Wild.luckUntil = math.max(Wild.luckUntil, now()) + seconds
end

function Wild.rollRarity()
	local luck = if now() < Wild.luckUntil then Config.Wild.LuckMultiplier else 1
	local weights, total = {}, 0
	for i, rarity in ipairs(Config.Rarities) do
		local w = rarity.weight
		if rarity.order >= 3 then
			w *= luck
		end
		weights[i] = w
		total += w
	end
	local x = rng:NextNumber() * total
	for i, rarity in ipairs(Config.Rarities) do
		if weights[i] > 0 then
			x -= weights[i]
			if x <= 0 then
				return rarity
			end
		end
	end
	return Config.Rarities[1]
end

-- Wählt eine Wolke einer Seltenheit (die Wolke des Tages zählt mehrfach)
function Wild.rollCloud(rarityId)
	local featured = Wild.featuredId()
	local pool, total = {}, 0
	for _, def in ipairs(Config.Clouds) do
		if def.rarity == rarityId then
			local w = if def.id == featured then Config.Wild.FeaturedWeight else 1
			table.insert(pool, { def, w })
			total += w
		end
	end
	local x = rng:NextNumber() * total
	for _, item in ipairs(pool) do
		x -= item[2]
		if x <= 0 then
			return item[1]
		end
	end
	return pool[#pool][1]
end

function Wild.rollMutation()
	local c = Config.WildMutationChances
	if rng:NextNumber() < c.Gold then
		return "Gold"
	end
	if rng:NextNumber() < c.Rainbow then
		return "Rainbow"
	end
	if Wild.isNight() and rng:NextNumber() < c.Night then
		return "Night"
	end
	if Wild.isWinter() and rng:NextNumber() < c.Frozen then
		return "Frozen"
	end
	return nil
end

function Wild.randomPoint()
	local W = Config.World
	local angle = rng:NextNumber(0, math.pi * 2)
	local radius = rng:NextNumber(12, W.PlazaRadius - 9)
	return Vector3.new(math.cos(angle) * radius, W.PlazaY + rng:NextNumber(5.5, 8), math.sin(angle) * radius)
end

function Wild.despawn(prompt)
	local item = active[prompt]
	if not item then
		return
	end
	active[prompt] = nil
	count -= 1
	item.model:Destroy()
end

function Wild.spawnOne()
	local rarity = Wild.rollRarity()
	local def = Wild.rollCloud(rarity.id)
	local entry = { id = def.id, mut = Wild.rollMutation(), lvl = 1 }

	local model = ctx.Factory.build(entry)
	model:PivotTo(CFrame.new(Wild.randomPoint()) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Fangen"
	prompt.ObjectText = def.name .. " (" .. rarity.name .. ")"
	prompt.HoldDuration = rarity.catchTime
	prompt.MaxActivationDistance = Config.Wild.CatchRange
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt:SetAttribute("Kind", "Catch")
	prompt.Parent = model.PrimaryPart
	model.Parent = folder

	active[prompt] = { model = model, entry = entry }
	count += 1

	if rarity.announce then
		local mutLabel = Util.mutationLabel(entry)
		ctx.Net.broadcast(
			"🌟 " .. rarity.name .. ": " .. def.name .. (if mutLabel then " (" .. mutLabel .. ")" else "") .. " ist am Himmelsplatz aufgetaucht!",
			rarity.color,
			rarity.order >= 6
		)
	end

	-- Langsam über den Platz treiben
	local core = model.PrimaryPart
	task.spawn(function()
		while active[prompt] and model.Parent do
			local current = core.CFrame
			local target = Wild.randomPoint()
			local delta = target - current.Position
			if delta.Magnitude > 20 then
				target = current.Position + delta.Unit * 20
			end
			local goal = CFrame.new(target) * current.Rotation * CFrame.Angles(0, rng:NextNumber(-0.6, 0.6), 0)
			TweenService:Create(core, TweenInfo.new(7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CFrame = goal }):Play()
			task.wait(7)
		end
	end)

	-- Seltenere Wolken bleiben länger
	task.delay(Config.Wild.Lifetime + rarity.order * 10, function()
		Wild.despawn(prompt)
	end)
end

function Wild.onCatch(prompt, player)
	local item = active[prompt]
	if not item then
		return
	end
	local profile = ctx.Data.profiles[player]
	if not profile then
		return
	end
	if ctx.Inventory.count(profile.data) >= Config.InventoryCap then
		ctx.Net.notify(player, "Dein Inventar ist voll! Verkaufe oder verschmelze Wolken.", RED)
		return
	end
	Wild.despawn(prompt)

	local entry = item.entry
	local copies = if profile.rt.passes.DoubleLasso then 2 else 1
	local placedAll = true
	for _ = 1, copies do
		local uid, slot = ctx.Inventory.add(player, { id = entry.id, mut = entry.mut, lvl = 1 }, true)
		if uid and not slot then
			placedAll = false
		end
	end
	profile.data.stats.caught += copies

	local rarity = Util.rarityOf(entry)
	local mutLabel = Util.mutationLabel(entry)
	local text = "☁️ Gefangen: " .. Util.cloudName(entry) .. " (" .. rarity.name .. (if mutLabel then " · " .. mutLabel else "") .. ")"
	if copies > 1 then
		text ..= " ×2 dank Doppel-Lasso"
	end
	if not placedAll then
		text ..= " – Insel voll, liegt im Inventar"
	end
	ctx.Net.notify(player, text, if rarity.order >= 3 then rarity.color else GREEN, rarity.order >= 5)

	if rarity.announce then
		ctx.Net.broadcast("🎉 " .. player.DisplayName .. " hat " .. Util.cloudName(entry) .. " (" .. rarity.name .. ") gefangen!", rarity.color)
	end
end

return Wild
