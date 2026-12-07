-- DataService: Laden und Speichern der Spielstände (DataStore) plus Laufzeitdaten je Spieler

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local DataService = {}
DataService.profiles = {} -- [Player] = { data = gespeicherte Daten, rt = Laufzeitdaten, canSave = bool }

local store = nil

local TEMPLATE = {
	version = 1,
	coins = 0,
	barrel = 0,
	nextUid = 1,
	inventory = {}, -- [uid] = { id = "Puffi", mut = "Gold" | nil, lvl = 1 }
	placed = {}, -- ["1".."10"] = uid
	upgrades = { slots = Config.Island.StartSlots, fert = 0 },
	stats = { caught = 0, stolen = 0, lost = 0 },
	playSeconds = 0,
	lastSeen = 0,
	receipts = {},
}

local function deepCopy(t)
	local copy = {}
	for k, v in pairs(t) do
		copy[k] = if type(v) == "table" then deepCopy(v) else v
	end
	return copy
end

-- Fehlende Felder aus der Vorlage ergänzen (für spätere Spielversionen)
local function reconcile(data, template)
	for key, value in pairs(template) do
		if data[key] == nil then
			data[key] = if type(value) == "table" then deepCopy(value) else value
		elseif type(value) == "table" and type(data[key]) == "table" and next(value) ~= nil then
			reconcile(data[key], value)
		end
	end
end

local function keyFor(player)
	return "u_" .. player.UserId
end

function DataService.init(ctx)
	DataService.ctx = ctx
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DataStoreName)
	end)
	if ok then
		store = result
	else
		warn("[Data] DataStore nicht verfügbar:", result)
	end

	task.spawn(function()
		while true do
			task.wait(Config.AutosaveSeconds)
			for player in pairs(DataService.profiles) do
				task.spawn(DataService.save, player)
			end
		end
	end)
end

function DataService.load(player)
	local data, loaded = nil, false
	if store then
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return store:GetAsync(keyFor(player))
			end)
			if ok then
				data = result
				loaded = true
				break
			end
			warn("[Data] Laden fehlgeschlagen (" .. attempt .. "):", result)
			if RunService:IsStudio() then
				break
			end
			task.wait(attempt * 2)
		end
	end

	if not loaded and not RunService:IsStudio() then
		player:Kick("Dein Spielstand konnte nicht geladen werden. Bitte versuche es gleich noch einmal.")
		return nil
	end
	if not player.Parent then
		return nil
	end

	if type(data) ~= "table" then
		data = deepCopy(TEMPLATE)
	else
		reconcile(data, TEMPLATE)
	end

	local profile = {
		data = data,
		canSave = loaded,
		rt = {
			rodUntil = 0,
			rodCooldownUntil = 0,
			passes = {},
		},
	}
	DataService.profiles[player] = profile

	if not loaded then
		task.delay(3, function()
			DataService.ctx.Net.notify(
				player,
				"Studio-Test: Speichern ist aus. Für echtes Speichern „Studio-Zugriff auf API-Dienste“ aktivieren.",
				Color3.fromRGB(255, 200, 90)
			)
		end)
	end
	return profile
end

function DataService.save(player)
	local profile = DataService.profiles[player]
	if not profile or not profile.canSave or not store then
		return
	end
	profile.data.lastSeen = os.time()
	for attempt = 1, 3 do
		local ok, err = pcall(function()
			store:SetAsync(keyFor(player), profile.data, { player.UserId })
		end)
		if ok then
			return true
		end
		warn("[Data] Speichern fehlgeschlagen (" .. attempt .. "):", err)
		task.wait(attempt)
	end
	return false
end

function DataService.release(player)
	DataService.save(player)
	DataService.profiles[player] = nil
end

function DataService.saveAll()
	local pending = 0
	for player in pairs(DataService.profiles) do
		pending += 1
		task.spawn(function()
			DataService.save(player)
			pending -= 1
		end)
	end
	local started = os.clock()
	while pending > 0 and os.clock() - started < 25 do
		task.wait(0.2)
	end
end

return DataService
