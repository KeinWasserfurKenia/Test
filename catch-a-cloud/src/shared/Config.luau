-- Catch a Cloud · zentrale Spielkonfiguration
-- Alle Balancing-Werte stehen hier, damit man sie ohne Code-Änderungen anpassen kann.

local Config = {}

Config.GameName = "Catch a Cloud"
Config.DataStoreName = "CatchACloud_v1"
Config.AutosaveSeconds = 90
Config.InventoryCap = 150
Config.SellMultiplier = 20 -- Verkaufswert = Einkommen pro Sekunde × 20
Config.DayLengthSeconds = 1200 -- ein Spieltag dauert 20 Minuten (wichtig für die Nacht-Mutation)

----------------------------------------------------------------------------------------------------
-- Seltenheitsstufen
----------------------------------------------------------------------------------------------------
Config.Rarities = {
	{ id = "Common", name = "Gewöhnlich", color = Color3.fromRGB(215, 220, 230), weight = 60, scale = 1.0, catchTime = 0.4 },
	{ id = "Uncommon", name = "Ungewöhnlich", color = Color3.fromRGB(110, 215, 120), weight = 25, scale = 1.05, catchTime = 0.6 },
	{ id = "Rare", name = "Selten", color = Color3.fromRGB(80, 155, 255), weight = 10, scale = 1.12, catchTime = 0.9 },
	{ id = "Epic", name = "Episch", color = Color3.fromRGB(180, 95, 255), weight = 3.5, scale = 1.2, catchTime = 1.2 },
	{ id = "Legendary", name = "Legendär", color = Color3.fromRGB(255, 170, 40), weight = 1, scale = 1.3, catchTime = 1.6, announce = true },
	{ id = "Mythic", name = "Mythisch", color = Color3.fromRGB(255, 85, 165), weight = 0.4, scale = 1.4, catchTime = 2.0, announce = true },
	{ id = "Divine", name = "Göttlich", color = Color3.fromRGB(255, 240, 110), weight = 0.09, scale = 1.5, catchTime = 2.5, announce = true },
	-- Geheime Wolken erscheinen nie wild, nur als Belohnung aus Superstürmen und Events.
	{ id = "Secret", name = "Geheim", color = Color3.fromRGB(255, 60, 90), weight = 0, scale = 1.6, catchTime = 3.0, announce = true },
}

Config.RarityIndex = {}
for i, rarity in ipairs(Config.Rarities) do
	rarity.order = i
	Config.RarityIndex[rarity.id] = rarity
end

----------------------------------------------------------------------------------------------------
-- Wolken (style bestimmt das Aussehen: puff, storm, tornado, aurora, halo, meteor, snow)
----------------------------------------------------------------------------------------------------
Config.Clouds = {
	-- Gewöhnlich
	{ id = "Puffi", name = "Puffi", rarity = "Common", income = 1, style = "puff", color = Color3.fromRGB(245, 248, 255) },
	{ id = "Wanda", name = "Wattebausch-Wanda", rarity = "Common", income = 1.5, style = "puff", color = Color3.fromRGB(255, 235, 242) },
	{ id = "Schorsch", name = "Schäfchen-Schorsch", rarity = "Common", income = 2, style = "puff", color = Color3.fromRGB(240, 246, 228) },
	-- Ungewöhnlich
	{ id = "Nils", name = "Niesel-Nils", rarity = "Uncommon", income = 5, style = "puff", color = Color3.fromRGB(200, 215, 232) },
	{ id = "Nora", name = "Nebel-Nora", rarity = "Uncommon", income = 6, style = "puff", color = Color3.fromRGB(214, 214, 226) },
	{ id = "Paul", name = "Pfützen-Paul", rarity = "Uncommon", income = 7, style = "puff", color = Color3.fromRGB(170, 200, 236) },
	-- Selten
	{ id = "Doris", name = "Donner-Doris", rarity = "Rare", income = 25, style = "storm", color = Color3.fromRGB(112, 118, 138) },
	{ id = "Rudi", name = "Regenschauer-Rudi", rarity = "Rare", income = 30, style = "puff", color = Color3.fromRGB(122, 152, 204) },
	{ id = "Greta", name = "Graupel-Greta", rarity = "Rare", income = 35, style = "snow", color = Color3.fromRGB(192, 206, 226) },
	-- Episch
	{ id = "Hank", name = "Hagel-Hank", rarity = "Epic", income = 120, style = "storm", color = Color3.fromRGB(150, 160, 192) },
	{ id = "Sophie", name = "Sturmböe-Sophie", rarity = "Epic", income = 140, style = "tornado", color = Color3.fromRGB(162, 178, 172) },
	{ id = "Moritz", name = "Monsun-Moritz", rarity = "Epic", income = 160, style = "storm", color = Color3.fromRGB(72, 92, 132) },
	-- Legendär
	{ id = "Tim", name = "Tornado-Tim", rarity = "Legendary", income = 600, style = "tornado", color = Color3.fromRGB(126, 126, 142) },
	{ id = "Bella", name = "Blitz-Bella", rarity = "Legendary", income = 700, style = "storm", color = Color3.fromRGB(62, 62, 98) },
	-- Mythisch
	{ id = "Paula", name = "Polarlicht-Paula", rarity = "Mythic", income = 3000, style = "aurora", color = Color3.fromRGB(90, 255, 180) },
	{ id = "Hanna", name = "Halo-Hanna", rarity = "Mythic", income = 3500, style = "halo", color = Color3.fromRGB(255, 250, 235) },
	-- Göttlich
	{ id = "Max", name = "Meteor-Max", rarity = "Divine", income = 15000, style = "meteor", color = Color3.fromRGB(255, 120, 50) },
	{ id = "Sina", name = "Sonnenwind-Sina", rarity = "Divine", income = 18000, style = "aurora", color = Color3.fromRGB(255, 210, 80) },
	-- Geheim
	{ id = "Sam", name = "Schneeflocken-Sam", rarity = "Secret", income = 80000, style = "snow", color = Color3.fromRGB(235, 250, 255) },
	{ id = "Kalle", name = "Kometen-Kalle", rarity = "Secret", income = 100000, style = "meteor", color = Color3.fromRGB(120, 200, 255) },
}

Config.CloudById = {}
for _, cloud in ipairs(Config.Clouds) do
	Config.CloudById[cloud.id] = cloud
end

----------------------------------------------------------------------------------------------------
-- Mutationen
----------------------------------------------------------------------------------------------------
Config.Mutations = {
	Frozen = { name = "Gefroren", emoji = "❄️", mult = 2 },
	Rainbow = { name = "Regenbogen", emoji = "🌈", mult = 3 },
	Night = { name = "Nacht", emoji = "🌙", mult = 4 },
	Gold = { name = "Gold", emoji = "✨", mult = 5 },
	Charged = { name = "Aufgeladen", emoji = "⚡", mult = 10 },
}

-- Chance, dass eine wilde Wolke mit Mutation erscheint
Config.WildMutationChances = {
	Gold = 0.01,
	Rainbow = 0.03,
	Night = 0.06, -- nur nachts im Spiel
	Frozen = 0.05, -- nur im Winter (Dezember bis Februar)
}

Config.Merge = {
	Count = 3, -- 3 gleiche Wolken → 1 größere
	MaxLevel = 5,
	BonusPerLevel = 0.5, -- +50 % Einkommen pro Stufe
}

----------------------------------------------------------------------------------------------------
-- Welt, Inseln, Upgrades
----------------------------------------------------------------------------------------------------
Config.World = {
	PlazaY = 100,
	PlazaRadius = 60,
	PlotCount = 8, -- = maximale Spieler pro Server
	PlotDistance = 175,
	IslandRadius = 40,
	SlotRadius = 28,
}

Config.Island = {
	StartSlots = 6,
	MaxSlots = 10,
}

Config.Upgrades = {
	SlotBaseCost = 250,
	SlotCostGrowth = 4,
	FertBaseCost = 100,
	FertGrowth = 1.9,
	FertMax = 25,
	FertBonus = 0.10, -- +10 % Einkommen pro Dünger-Stufe
}

Config.Offline = {
	BaseHours = 8,
	BigBarrelHours = 24,
}

----------------------------------------------------------------------------------------------------
-- Wilde Wolken
----------------------------------------------------------------------------------------------------
Config.Wild = {
	MaxClouds = 22,
	SpawnInterval = 1.6,
	Lifetime = 70,
	FeaturedWeight = 3, -- Wetterhoroskop: Wolke des Tages ist 3× häufiger
	LuckMultiplier = 2, -- Glückswind: doppelte Chance ab „Selten“
	CatchRange = 14,
}

----------------------------------------------------------------------------------------------------
-- Klauen & Verteidigen
----------------------------------------------------------------------------------------------------
Config.Steal = {
	HoldTime = 3,
	CarrySpeed = 12,
	NormalSpeed = 16,
	PushRange = 30,
	PushBlockSeconds = 3,
	NewbieProtectionSeconds = 15 * 60,
	RodDuration = 60,
	RodCooldown = 180,
	AlarmSeconds = 12,
}

Config.Lightning = {
	Interval = 75,
	ChargeChance = 0.35,
}

----------------------------------------------------------------------------------------------------
-- Supersturm (Koop-Event)
----------------------------------------------------------------------------------------------------
Config.Storm = {
	FirstDelay = 240,
	Interval = 15 * 60,
	Duration = 120,
	BaseHP = 120,
	HPPerPlayer = 60,
	HitCooldown = 0.25,
	MinHitsForReward = 5,
	FriendBonusChance = 0.10,
	RewardWeights = { Rare = 50, Epic = 30, Legendary = 14, Mythic = 5, Divine = 0.9, Secret = 0.1 },
	MutationWeights = { Rainbow = 55, Gold = 25, Night = 15, Charged = 5 },
}

----------------------------------------------------------------------------------------------------
-- Monetarisierung
-- Trage hier die IDs aus dem Creator Hub ein. Bei id = 0 ist das Produkt nicht eingerichtet:
-- In Roblox Studio wird es dann zum Testen gratis freigeschaltet, live ist der Button gesperrt.
-- Die Preise hier dienen nur der Anzeige – der echte Preis wird im Creator Hub festgelegt.
----------------------------------------------------------------------------------------------------
Config.GamePasses = {
	DoubleLasso = { id = 0, name = "Doppel-Lasso", desc = "Jeder Fang zählt doppelt.", price = 199, order = 1 },
	BigBarrel = { id = 0, name = "Großes Regenfass", desc = "24 statt 8 Stunden Offline-Einkommen.", price = 149, order = 2 },
	VIP = { id = 0, name = "VIP", desc = "+10 % Einkommen, goldenes Inselschild, VIP-Tag im Chat.", price = 299, order = 3 },
}

Config.Products = {
	LuckWind = { id = 0, name = "Glückswind", desc = "15 Min. doppelte Chance auf seltene Wolken – für den GANZEN Server!", price = 49, minutes = 15, order = 1 },
	RodCharge = { id = 0, name = "Blitzableiter-Ladung", desc = "Dein Blitzableiter ist sofort wieder bereit.", price = 19, order = 2 },
}

return Config
