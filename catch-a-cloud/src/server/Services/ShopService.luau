-- ShopService: Upgrades mit Münzen, Game Passes und Entwicklerprodukte

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Util = require(Shared:WaitForChild("Util"))

local Shop = {}
local ctx

local GREEN = Color3.fromRGB(120, 255, 140)
local GOLD = Color3.fromRGB(255, 210, 80)

function Shop.init(c)
	ctx = c

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		for key, pass in pairs(Config.GamePasses) do
			if pass.id == passId then
				Shop.grantPass(player, key, true)
			end
		end
	end)

	MarketplaceService.ProcessReceipt = Shop.processReceipt
end

function Shop.slotCost(slots)
	return math.floor(Config.Upgrades.SlotBaseCost * Config.Upgrades.SlotCostGrowth ^ (slots - Config.Island.StartSlots))
end

function Shop.fertCost(level)
	return math.floor(Config.Upgrades.FertBaseCost * Config.Upgrades.FertGrowth ^ level)
end

function Shop.checkPasses(player)
	for key, pass in pairs(Config.GamePasses) do
		if pass.id ~= 0 then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.id)
			if ok and owns then
				Shop.grantPass(player, key, false)
			end
		end
	end
end

function Shop.grantPass(player, key, announce)
	local profile = ctx.Data.profiles[player]
	local pass = Config.GamePasses[key]
	if not profile or not pass then
		return
	end
	profile.rt.passes[key] = true
	if key == "VIP" then
		player:SetAttribute("VIP", true)
		ctx.Island.updateSign(player)
	end
	if announce then
		ctx.Net.notify(player, "⭐ Danke! " .. pass.name .. " ist jetzt aktiv.", GOLD, true)
	end
	ctx.Net.markDirty(player)
end

function Shop.buyUpgrade(player, kind)
	local profile = ctx.Data.profiles[player]
	if not profile then
		return false
	end
	local data = profile.data

	if kind == "Slot" then
		if data.upgrades.slots >= Config.Island.MaxSlots then
			return false, "Du hast schon alle Plätze."
		end
		local cost = Shop.slotCost(data.upgrades.slots)
		if data.coins < cost then
			return false, "Dir fehlen noch " .. Util.format(cost - data.coins) .. " Münzen."
		end
		data.coins -= cost
		data.upgrades.slots += 1
		ctx.Island.refresh(player)
		return true, "🏝️ Neuer Wolkenplatz freigeschaltet!"
	elseif kind == "Fert" then
		if data.upgrades.fert >= Config.Upgrades.FertMax then
			return false, "Der Dünger ist schon auf Maximum."
		end
		local cost = Shop.fertCost(data.upgrades.fert)
		if data.coins < cost then
			return false, "Dir fehlen noch " .. Util.format(cost - data.coins) .. " Münzen."
		end
		data.coins -= cost
		data.upgrades.fert += 1
		return true, "🌱 Wolkendünger Stufe " .. data.upgrades.fert .. ": +" .. math.floor(Config.Upgrades.FertBonus * data.upgrades.fert * 100 + 0.5) .. " % Einkommen"
	end
	return false
end

function Shop.buyPass(player, key)
	local pass = type(key) == "string" and Config.GamePasses[key]
	local profile = ctx.Data.profiles[player]
	if not pass or not profile then
		return false
	end
	if profile.rt.passes[key] then
		return false, "Den hast du schon."
	end
	if pass.id == 0 then
		if RunService:IsStudio() then
			Shop.grantPass(player, key, false)
			return true, "(Studio-Test) " .. pass.name .. " gratis freigeschaltet."
		end
		return false, "Dieser Game Pass ist noch nicht eingerichtet."
	end
	MarketplaceService:PromptGamePassPurchase(player, pass.id)
	return true
end

function Shop.buyProduct(player, key)
	local product = type(key) == "string" and Config.Products[key]
	if not product then
		return false
	end
	if product.id == 0 then
		if RunService:IsStudio() then
			Shop.applyProduct(player, key)
			return true, "(Studio-Test) " .. product.name .. " gratis ausgelöst."
		end
		return false, "Dieses Produkt ist noch nicht eingerichtet."
	end
	MarketplaceService:PromptProductPurchase(player, product.id)
	return true
end

function Shop.applyProduct(player, key)
	local profile = ctx.Data.profiles[player]
	if key == "LuckWind" then
		ctx.Wild.addLuck(Config.Products.LuckWind.minutes * 60)
		ctx.Net.broadcast(
			"🍀 Danke " .. player.DisplayName .. " für den Glückswind! " .. Config.Products.LuckWind.minutes .. " Minuten doppelte Chance auf seltene Wolken!",
			GREEN,
			true
		)
		for _, other in ipairs(Players:GetPlayers()) do
			ctx.Net.markDirty(other)
		end
	elseif key == "RodCharge" and profile then
		profile.rt.rodCooldownUntil = math.min(profile.rt.rodCooldownUntil, profile.rt.rodUntil)
		ctx.Net.notify(player, "⚡ Dein Blitzableiter ist wieder bereit!", GREEN)
		ctx.Net.markDirty(player)
	end
end

function Shop.processReceipt(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local profile = player and ctx.Data.profiles[player]
	if not profile then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local receipts = profile.data.receipts
	for _, id in ipairs(receipts) do
		if id == info.PurchaseId then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end

	local key = nil
	for productKey, product in pairs(Config.Products) do
		if product.id == info.ProductId then
			key = productKey
		end
	end
	if not key then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	Shop.applyProduct(player, key)
	table.insert(receipts, info.PurchaseId)
	while #receipts > 50 do
		table.remove(receipts, 1)
	end
	ctx.Data.save(player)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

return Shop
