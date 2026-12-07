-- InventoryService: Wolken hinzufügen, platzieren, verkaufen und verschmelzen

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Util = require(Shared:WaitForChild("Util"))

local Inventory = {}
local ctx

function Inventory.init(c)
	ctx = c
end

local function profileOf(player)
	return ctx.Data.profiles[player]
end

function Inventory.count(data)
	local n = 0
	for _ in pairs(data.inventory) do
		n += 1
	end
	return n
end

function Inventory.slotOf(data, uid)
	for slot, placedUid in pairs(data.placed) do
		if placedUid == uid then
			return tonumber(slot)
		end
	end
	return nil
end

function Inventory.freeSlot(data)
	for i = 1, data.upgrades.slots do
		if data.placed[tostring(i)] == nil then
			return i
		end
	end
	return nil
end

function Inventory.changed(player)
	ctx.Island.refresh(player)
	ctx.Net.markDirty(player)
end

-- Fügt eine Wolke hinzu. Gibt uid und (falls platziert) den Platz zurück.
function Inventory.add(player, entry, autoPlace, preferredSlot)
	local profile = profileOf(player)
	if not profile then
		return nil
	end
	local data = profile.data
	if Inventory.count(data) >= Config.InventoryCap then
		return nil
	end
	local uid = "c" .. data.nextUid
	data.nextUid += 1
	data.inventory[uid] = { id = entry.id, mut = entry.mut, lvl = entry.lvl or 1 }

	local slot = nil
	if autoPlace then
		if preferredSlot and preferredSlot <= data.upgrades.slots and data.placed[tostring(preferredSlot)] == nil then
			slot = preferredSlot
		else
			slot = Inventory.freeSlot(data)
		end
		if slot then
			data.placed[tostring(slot)] = uid
		end
	end
	Inventory.changed(player)
	return uid, slot
end

-- Entfernt eine Wolke komplett. Gibt den Eintrag und den bisherigen Platz zurück.
function Inventory.remove(player, uid)
	local profile = profileOf(player)
	if not profile then
		return nil
	end
	local data = profile.data
	local entry = data.inventory[uid]
	if not entry then
		return nil
	end
	local slot = Inventory.slotOf(data, uid)
	if slot then
		data.placed[tostring(slot)] = nil
	end
	data.inventory[uid] = nil
	Inventory.changed(player)
	return entry, slot
end

function Inventory.place(player, uid)
	local profile = profileOf(player)
	if not profile or type(uid) ~= "string" then
		return false
	end
	local data = profile.data
	if not data.inventory[uid] then
		return false
	end
	if Inventory.slotOf(data, uid) then
		return false, "Die Wolke steht schon auf deiner Insel."
	end
	local slot = Inventory.freeSlot(data)
	if not slot then
		return false, "Alle Plätze sind belegt. Nimm eine Wolke runter oder kauf mehr Plätze im Shop."
	end
	data.placed[tostring(slot)] = uid
	Inventory.changed(player)
	return true
end

function Inventory.unplace(player, uid)
	local profile = profileOf(player)
	if not profile or type(uid) ~= "string" then
		return false
	end
	local data = profile.data
	local slot = Inventory.slotOf(data, uid)
	if not slot then
		return false
	end
	data.placed[tostring(slot)] = nil
	Inventory.changed(player)
	return true
end

function Inventory.sell(player, uid)
	local profile = profileOf(player)
	if not profile or type(uid) ~= "string" then
		return false
	end
	local entry = profile.data.inventory[uid]
	if not entry then
		return false
	end
	local value = math.floor(Util.cloudIncome(entry) * Config.SellMultiplier)
	Inventory.remove(player, uid)
	profile.data.coins += value
	return true, "💰 " .. Util.cloudName(entry) .. " verkauft: +" .. Util.format(value) .. " Münzen"
end

function Inventory.merge(player, uid)
	local profile = profileOf(player)
	if not profile or type(uid) ~= "string" then
		return false
	end
	local data = profile.data
	local base = data.inventory[uid]
	if not base then
		return false
	end
	if (base.lvl or 1) >= Config.Merge.MaxLevel then
		return false, "Diese Wolke hat schon die höchste Stufe."
	end

	-- Gewählte Wolke zuerst, danach nicht platzierte vor platzierten verbrauchen
	local group = { uid }
	local placedOnes = {}
	for otherUid, other in pairs(data.inventory) do
		if otherUid ~= uid and Util.sameKind(base, other) then
			if Inventory.slotOf(data, otherUid) then
				table.insert(placedOnes, otherUid)
			else
				table.insert(group, otherUid)
			end
		end
	end
	for _, otherUid in ipairs(placedOnes) do
		table.insert(group, otherUid)
	end
	if #group < Config.Merge.Count then
		return false, "Du brauchst " .. Config.Merge.Count .. " gleiche Wolken (gleiche Mutation und Stufe)."
	end

	local firstSlot = nil
	local result = { id = base.id, mut = base.mut, lvl = (base.lvl or 1) + 1 }
	for i = 1, Config.Merge.Count do
		local slot = Inventory.slotOf(data, group[i])
		if slot and (not firstSlot or slot < firstSlot) then
			firstSlot = slot
		end
		if slot then
			data.placed[tostring(slot)] = nil
		end
		data.inventory[group[i]] = nil
	end
	Inventory.add(player, result, firstSlot ~= nil, firstSlot)
	return true, "✨ Verschmolzen! " .. Util.cloudName(result) .. " verdient jetzt +" .. Util.format(Util.cloudIncome(result)) .. "/s"
end

return Inventory
