-- Catch a Cloud · Server-Einstiegspunkt
-- Verbindet alle Dienste, baut die Welt und steuert Beitritt/Verlassen der Spieler.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Util = require(Shared:WaitForChild("Util"))

local Services = script.Parent:WaitForChild("Services")
local ctx = {
	Net = require(Services.Net),
	Data = require(Services.DataService),
	World = require(Services.WorldBuilder),
	Factory = require(Services.CloudFactory),
	Inventory = require(Services.InventoryService),
	Island = require(Services.IslandService),
	Wild = require(Services.WildCloudService),
	Steal = require(Services.StealService),
	Storm = require(Services.StormService),
	Shop = require(Services.ShopService),
}
for _, service in pairs(ctx) do
	if service.init then
		service.init(ctx)
	end
end

local Net, Data, Island, Inventory = ctx.Net, ctx.Data, ctx.Island, ctx.Inventory
local Wild, Steal, Storm, Shop = ctx.Wild, ctx.Steal, ctx.Storm, ctx.Shop

-- Welt bauen und Systeme starten
local plots = ctx.World.build()
Island.setup(plots)
Wild.setup()
Storm.setup()

----------------------------------------------------------------------------------------------------
-- Zustand für die Benutzeroberfläche
----------------------------------------------------------------------------------------------------
Net.stateBuilder = function(player)
	local profile = Data.profiles[player]
	if not profile then
		return nil
	end
	local data, rt = profile.data, profile.rt
	local placedBy = {}
	for slot, uid in pairs(data.placed) do
		placedBy[uid] = tonumber(slot)
	end
	local inventory = {}
	for uid, entry in pairs(data.inventory) do
		table.insert(inventory, { uid = uid, id = entry.id, mut = entry.mut, lvl = entry.lvl, slot = placedBy[uid] })
	end
	return {
		coins = data.coins,
		barrel = data.barrel,
		rate = Island.rate(player),
		inventory = inventory,
		slots = data.upgrades.slots,
		fert = data.upgrades.fert,
		slotCost = Shop.slotCost(data.upgrades.slots),
		fertCost = Shop.fertCost(data.upgrades.fert),
		passes = rt.passes,
		rodUntil = rt.rodUntil,
		rodCooldownUntil = rt.rodCooldownUntil,
		protectLeft = math.max(0, Config.Steal.NewbieProtectionSeconds - data.playSeconds),
		featured = Wild.featuredId(),
		luckUntil = Wild.luckUntil,
		stormActive = Storm.active,
		stormAt = Storm.nextAt,
		vault = Island.vaultUid(player),
		carrying = Steal.isCarrying(player),
		stats = data.stats,
	}
end

Net.setActions({
	Place = Inventory.place,
	Unplace = Inventory.unplace,
	Sell = Inventory.sell,
	Merge = Inventory.merge,
	BuyUpgrade = Shop.buyUpgrade,
	BuyPass = Shop.buyPass,
	BuyProduct = Shop.buyProduct,
	Rod = Island.activateRod,
	Push = Steal.push,
})

----------------------------------------------------------------------------------------------------
-- ProximityPrompts: Fangen, Klauen, Sturm
----------------------------------------------------------------------------------------------------
ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
	local kind = prompt:GetAttribute("Kind")
	if kind == "Catch" then
		Wild.onCatch(prompt, player)
	elseif kind == "Steal" then
		Steal.onTriggered(prompt, player)
	elseif kind == "Storm" then
		Storm.onHit(player)
	end
end)

ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt, player)
	if prompt:GetAttribute("Kind") == "Steal" then
		Steal.onHoldBegan(prompt, player)
	end
end)

ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt, player)
	if prompt:GetAttribute("Kind") == "Steal" then
		Steal.onHoldEnded(prompt, player)
	end
end)

----------------------------------------------------------------------------------------------------
-- Spieler
----------------------------------------------------------------------------------------------------
local function teleportHome(player)
	local plot = Island.plotOf(player)
	local character = player.Character
	if not plot or not character then
		return
	end
	if character:WaitForChild("HumanoidRootPart", 5) then
		character:PivotTo(plot.spawnCF)
	end
end

local function createLeaderstats(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local coins = Instance.new("NumberValue")
	coins.Name = "Münzen"
	coins.Parent = stats
	local stolen = Instance.new("IntValue")
	stolen.Name = "Geklaut"
	stolen.Parent = stats
	stats.Parent = player
end

local function onPlayerAdded(player)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 5)
		if humanoid then
			humanoid.WalkSpeed = Config.Steal.NormalSpeed
		end
		task.wait(0.1)
		teleportHome(player)
	end)
	player.CharacterRemoving:Connect(function()
		Steal.returnCloud(player, "died")
	end)

	local profile = Data.load(player)
	if not profile or not player.Parent then
		return
	end
	local plot = Island.assign(player)
	if not plot then
		player:Kick("Dieser Server ist voll – bitte probier einen anderen.")
		return
	end
	Shop.checkPasses(player)
	createLeaderstats(player)

	local data = profile.data
	local isNew = next(data.inventory) == nil and data.stats.caught == 0
	if isNew then
		Inventory.add(player, { id = "Puffi", lvl = 1 }, true)
		task.delay(2, function()
			Net.notify(player, "☁️ Willkommen! Puffi ist deine erste Wolke. Fang am Himmelsplatz mehr!", Color3.fromRGB(150, 210, 255), true)
		end)
	elseif data.lastSeen > 0 then
		local elapsed = math.max(0, os.time() - data.lastSeen)
		local capHours = if profile.rt.passes.BigBarrel then Config.Offline.BigBarrelHours else Config.Offline.BaseHours
		local earned = math.floor(Island.rate(player) * math.min(elapsed, capHours * 3600))
		if earned > 0 then
			data.barrel += earned
			task.delay(2, function()
				Net.notify(
					player,
					"☔ Während du weg warst, hat es geregnet: +" .. Util.format(earned) .. " Münzen im Regenfass!",
					Color3.fromRGB(130, 200, 255),
					true
				)
			end)
		end
	end

	Island.refresh(player)
	Net.markDirty(player)
	teleportHome(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	Steal.onPlayerLeaving(player)
	Data.release(player)
	Island.release(player)
end)

game:BindToClose(function()
	Data.saveAll()
end)

----------------------------------------------------------------------------------------------------
-- Tag-Nacht-Zyklus (nachts gibt es die Nacht-Mutation)
----------------------------------------------------------------------------------------------------
task.spawn(function()
	local hoursPerSecond = 24 / Config.DayLengthSeconds
	while true do
		local dt = task.wait(0.5)
		Lighting.ClockTime = (Lighting.ClockTime + hoursPerSecond * dt) % 24
	end
end)
