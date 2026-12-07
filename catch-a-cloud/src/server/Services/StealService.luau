-- StealService: Wolken klauen, wegtragen, wegpusten und zurückgeben

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Util = require(Shared:WaitForChild("Util"))

local Steal = {}
local ctx
local pending = {} -- [Dieb] = { owner, uid, prompt } während er die Taste hält
local carriers = {} -- [Dieb] = { owner, entry, slot, model, diedConn }

local RED = Color3.fromRGB(255, 110, 110)
local GREEN = Color3.fromRGB(120, 255, 140)
local ORANGE = Color3.fromRGB(255, 170, 60)

local function rootOf(player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function humanoidOf(player)
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

local function resolve(prompt)
	local owner = Players:GetPlayerByUserId(prompt:GetAttribute("OwnerUserId") or 0)
	return owner, prompt:GetAttribute("Uid")
end

function Steal.init(c)
	ctx = c
	task.spawn(function()
		while true do
			task.wait(0.2)
			for thief in pairs(carriers) do
				local root = rootOf(thief)
				if root and ctx.Island.isOnOwnIsland(thief, root.Position) then
					Steal.bank(thief)
				end
			end
		end
	end)
end

function Steal.isCarrying(player)
	return carriers[player] ~= nil
end

function Steal.canSteal(thief, owner, uid, prompt)
	if not owner or owner == thief then
		return false
	end
	if carriers[thief] then
		return false, "Du trägst schon eine Wolke!"
	end
	if not prompt.Enabled then
		return false
	end
	local thiefProfile = ctx.Data.profiles[thief]
	local ownerProfile = ctx.Data.profiles[owner]
	if not thiefProfile or not ownerProfile then
		return false
	end
	if ctx.Inventory.count(thiefProfile.data) >= Config.InventoryCap then
		return false, "Dein Inventar ist voll!"
	end
	if not ctx.Inventory.slotOf(ownerProfile.data, uid) then
		return false
	end
	local humanoid = humanoidOf(thief)
	if not humanoid or humanoid.Health <= 0 or not rootOf(thief) then
		return false
	end
	return true
end

function Steal.onHoldBegan(prompt, thief)
	local owner, uid = resolve(prompt)
	local ok, message = Steal.canSteal(thief, owner, uid, prompt)
	if not ok then
		if message then
			ctx.Net.notify(thief, message, RED)
		end
		return
	end
	pending[thief] = { owner = owner, uid = uid, prompt = prompt }
	local entry = ctx.Data.profiles[owner].data.inventory[uid]
	ctx.Net.remotes.Alarm:FireClient(owner, { thief = thief.DisplayName, cloud = Util.cloudName(entry), phase = "hold" })
end

function Steal.onHoldEnded(prompt, thief)
	local p = pending[thief]
	if p and p.prompt == prompt then
		pending[thief] = nil
	end
end

function Steal.onTriggered(prompt, thief)
	pending[thief] = nil
	local owner, uid = resolve(prompt)
	local ok, message = Steal.canSteal(thief, owner, uid, prompt)
	if not ok then
		if message then
			ctx.Net.notify(thief, message, RED)
		end
		return
	end

	local entry, slot = ctx.Inventory.remove(owner, uid)
	if not entry then
		return
	end

	local root = rootOf(thief)
	local humanoid = humanoidOf(thief)
	local model = ctx.Factory.build(entry)
	model.PrimaryPart.Anchored = false
	model:PivotTo(root.CFrame * CFrame.new(0, 7.5, 0))
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = model.PrimaryPart
	weld.Parent = model.PrimaryPart
	model.Parent = thief.Character
	humanoid.WalkSpeed = Config.Steal.CarrySpeed

	local carry = { owner = owner, entry = entry, slot = slot, model = model }
	carry.diedConn = humanoid.Died:Connect(function()
		Steal.returnCloud(thief, "died")
	end)
	carriers[thief] = carry

	local name = Util.cloudName(entry)
	ctx.Net.notify(thief, "🦹 Du hast " .. name .. " geklaut! Schnell zurück zu deiner Insel!", ORANGE, true)
	ctx.Net.remotes.Alarm:FireClient(owner, { thief = thief.DisplayName, cloud = name, phase = "carry" })
	ctx.Net.markDirty(thief)
end

local function cleanup(thief, carry)
	if carry.diedConn then
		carry.diedConn:Disconnect()
	end
	if carry.model then
		carry.model:Destroy()
	end
	local humanoid = humanoidOf(thief)
	if humanoid then
		humanoid.WalkSpeed = Config.Steal.NormalSpeed
	end
end

function Steal.bank(thief)
	local carry = carriers[thief]
	if not carry then
		return
	end
	carriers[thief] = nil
	cleanup(thief, carry)

	local uid = ctx.Inventory.add(thief, carry.entry, true)
	if not uid then
		-- Sollte nicht passieren (Inventar wurde beim Klauen geprüft) – dann zurück zum Besitzer
		if carry.owner and carry.owner.Parent then
			ctx.Inventory.add(carry.owner, carry.entry, true, carry.slot)
		end
		ctx.Net.notify(thief, "Dein Inventar ist voll – die Wolke ist zurückgeflogen.", RED)
		return
	end

	local thiefProfile = ctx.Data.profiles[thief]
	if thiefProfile then
		thiefProfile.data.stats.stolen += 1
	end
	local ownerProfile = carry.owner and ctx.Data.profiles[carry.owner]
	if ownerProfile then
		ownerProfile.data.stats.lost += 1
	end

	local name = Util.cloudName(carry.entry)
	local ownerName = if carry.owner then carry.owner.DisplayName else "jemandem"
	ctx.Net.notify(thief, "✅ Geschafft! " .. name .. " gehört jetzt dir!", GREEN, true)
	ctx.Net.broadcast("🦹 " .. thief.DisplayName .. " hat " .. ownerName .. " die Wolke " .. name .. " geklaut!", ORANGE)
	ctx.Net.markDirty(thief)
end

function Steal.returnCloud(thief, reason)
	local carry = carriers[thief]
	if not carry then
		return
	end
	carriers[thief] = nil
	cleanup(thief, carry)

	local owner = carry.owner
	if owner and owner.Parent and ctx.Data.profiles[owner] then
		ctx.Inventory.add(owner, carry.entry, true, carry.slot)
		ctx.Net.notify(owner, "🌀 Deine Wolke " .. Util.cloudName(carry.entry) .. " ist zurück!", GREEN)
	end
	if thief.Parent then
		local text = if reason == "push" then "💨 Weggepustet! Die Wolke ist zurückgeflogen." else "Die Wolke ist zu ihrem Besitzer zurückgeflogen."
		ctx.Net.notify(thief, text, RED)
		ctx.Net.markDirty(thief)
	end
end

local function knockback(thief, fromPosition)
	local root = rootOf(thief)
	if not root then
		return
	end
	local flat = Vector3.new(root.Position.X - fromPosition.X, 0, root.Position.Z - fromPosition.Z)
	local dir = if flat.Magnitude > 0.1 then flat.Unit else root.CFrame.LookVector
	ctx.Net.remotes.Knockback:FireClient(thief, dir * 80 + Vector3.new(0, 50, 0))
end

-- Der Besitzer pustet Diebe in seiner Nähe weg
function Steal.push(owner)
	local ownerRoot = rootOf(owner)
	if not ownerRoot then
		return false
	end
	local range = Config.Steal.PushRange
	local pushed = 0

	for thief, carry in pairs(carriers) do
		if carry.owner == owner then
			local root = rootOf(thief)
			if root and (root.Position - ownerRoot.Position).Magnitude <= range then
				Steal.returnCloud(thief, "push")
				knockback(thief, ownerRoot.Position)
				pushed += 1
			end
		end
	end

	for thief, p in pairs(pending) do
		if p.owner == owner then
			local root = rootOf(thief)
			if root and (root.Position - ownerRoot.Position).Magnitude <= range then
				pending[thief] = nil
				p.prompt:SetAttribute("BlockedUntil", workspace:GetServerTimeNow() + Config.Steal.PushBlockSeconds)
				p.prompt.Enabled = false -- bricht das Halten sofort ab
				knockback(thief, ownerRoot.Position)
				ctx.Net.notify(thief, "💨 Erwischt! Du wurdest weggepustet.", RED)
				pushed += 1
			end
		end
	end

	if pushed == 0 then
		return false, "Kein Dieb in Reichweite – lauf näher ran!"
	end
	return true, "💨 Weggepustet!"
end

function Steal.onPlayerLeaving(player)
	-- Verlässt ein Dieb das Spiel, fliegt die Wolke zurück
	if carriers[player] then
		Steal.returnCloud(player, "left")
	end
	pending[player] = nil

	-- Verlässt ein Besitzer das Spiel, bekommt er getragene Wolken vor dem Speichern zurück
	for thief, carry in pairs(carriers) do
		if carry.owner == player then
			carriers[thief] = nil
			cleanup(thief, carry)
			ctx.Inventory.add(player, carry.entry, true, carry.slot)
			ctx.Net.notify(thief, "Der Besitzer ist gegangen – die Wolke ist zurückgeflogen.", RED)
			ctx.Net.markDirty(thief)
		end
	end
	for thief, p in pairs(pending) do
		if p.owner == player then
			pending[thief] = nil
		end
	end
end

return Steal
