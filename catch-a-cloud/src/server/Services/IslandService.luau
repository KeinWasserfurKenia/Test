-- IslandService: Inseln zuweisen, Wolken anzeigen, Einkommen, Regenfass, Blitzableiter, Tresor, Blitze

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Util = require(Shared:WaitForChild("Util"))

local Island = {}
local ctx
local plots = {}
local owners = {} -- [Player] = plot

local GREEN = Color3.fromRGB(120, 255, 140)
local YELLOW = Color3.fromRGB(255, 235, 90)
local GOLD = Color3.fromRGB(255, 210, 80)

local function now()
	return workspace:GetServerTimeNow()
end

function Island.init(c)
	ctx = c
end

function Island.setup(worldPlots)
	plots = worldPlots
	for _, plot in ipairs(plots) do
		local busy = false
		plot.barrel.Touched:Connect(function(hit)
			if busy then
				return
			end
			local character = hit:FindFirstAncestorOfClass("Model")
			local player = character and Players:GetPlayerFromCharacter(character)
			if player and plot.owner == player then
				busy = true
				Island.collect(player)
				task.delay(0.5, function()
					busy = false
				end)
			end
		end)
	end

	task.spawn(function()
		while true do
			task.wait(1)
			local ok, err = pcall(Island.tick)
			if not ok then
				warn("[Island.tick]", err)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Config.Lightning.Interval)
			local ok, err = pcall(Island.lightningStrike)
			if not ok then
				warn("[Island.lightning]", err)
			end
		end
	end)
end

function Island.plotOf(player)
	return owners[player]
end

function Island.assign(player)
	for _, plot in ipairs(plots) do
		if not plot.owner then
			plot.owner = player
			plot.models = {}
			owners[player] = plot
			Island.updateSign(player)
			return plot
		end
	end
	return nil
end

function Island.release(player)
	local plot = owners[player]
	if not plot then
		return
	end
	for _, m in pairs(plot.models) do
		m.model:Destroy()
	end
	plot.models = {}
	plot.owner = nil
	owners[player] = nil
	plot.signLabel.Text = "Freie Insel"
	plot.signLabel.TextColor3 = Color3.new(1, 1, 1)
	plot.signStatus.Text = ""
	plot.barrelLabel.Text = ""
	plot.dome.Transparency = 1
	for _, slot in ipairs(plot.slots) do
		slot.pad.Transparency = 0
		slot.lockGui.Enabled = false
	end
end

function Island.updateSign(player)
	local plot = owners[player]
	if not plot then
		return
	end
	local profile = ctx.Data.profiles[player]
	local vip = profile and profile.rt.passes.VIP
	plot.signLabel.Text = (if vip then "👑 " else "☁️ ") .. "Insel von " .. player.DisplayName
	plot.signLabel.TextColor3 = if vip then GOLD else Color3.new(1, 1, 1)
end

function Island.isOnOwnIsland(player, position)
	local plot = owners[player]
	if not plot then
		return false
	end
	local flat = Vector3.new(position.X - plot.center.X, 0, position.Z - plot.center.Z)
	return flat.Magnitude < Config.World.IslandRadius - 2 and position.Y > plot.center.Y - 5
end

function Island.rate(player)
	local profile = ctx.Data.profiles[player]
	if not profile then
		return 0
	end
	local data = profile.data
	local sum = 0
	for _, uid in pairs(data.placed) do
		local entry = data.inventory[uid]
		if entry then
			sum += Util.cloudIncome(entry)
		end
	end
	local mult = 1 + Config.Upgrades.FertBonus * data.upgrades.fert
	if profile.rt.passes.VIP then
		mult *= 1.1
	end
	return sum * mult
end

-- Die wertvollste platzierte Wolke liegt automatisch im Tresor und kann nicht geklaut werden
function Island.vaultUid(player)
	local profile = ctx.Data.profiles[player]
	if not profile then
		return nil
	end
	local data = profile.data
	local best, bestIncome = nil, -1
	for i = 1, Config.Island.MaxSlots do
		local uid = data.placed[tostring(i)]
		local entry = uid and data.inventory[uid]
		if entry then
			local income = Util.cloudIncome(entry)
			if income > bestIncome then
				best, bestIncome = uid, income
			end
		end
	end
	return best
end

-- Gleicht die Wolkenmodelle auf der Insel mit den gespeicherten Daten ab
function Island.refresh(player)
	local plot = owners[player]
	local profile = ctx.Data.profiles[player]
	if not plot or not profile then
		return
	end
	local data = profile.data

	for i, slot in ipairs(plot.slots) do
		local uid = data.placed[tostring(i)]
		local entry = uid and data.inventory[uid]
		local signature = entry and (uid .. "|" .. entry.id .. "|" .. tostring(entry.mut) .. "|" .. tostring(entry.lvl)) or nil
		local existing = plot.models[i]

		if existing and existing.signature ~= signature then
			existing.model:Destroy()
			plot.models[i] = nil
			existing = nil
		end

		if signature and not existing then
			local def = Config.CloudById[entry.id]
			local model = ctx.Factory.build(entry, { rain = true })
			model:PivotTo(slot.cloudCF)

			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Klauen"
			prompt.ObjectText = def.name
			prompt.HoldDuration = Config.Steal.HoldTime
			prompt.MaxActivationDistance = 12
			prompt.RequiresLineOfSight = false
			prompt.KeyboardKeyCode = Enum.KeyCode.E
			prompt:SetAttribute("Kind", "Steal")
			prompt:SetAttribute("OwnerUserId", player.UserId)
			prompt:SetAttribute("Uid", uid)
			prompt.Parent = model.PrimaryPart

			model.Parent = plot.cloudFolder
			plot.models[i] = {
				model = model,
				signature = signature,
				uid = uid,
				prompt = prompt,
				status = model:FindFirstChild("Status", true),
			}
		end

		local unlocked = i <= data.upgrades.slots
		slot.pad.Transparency = if unlocked then 0 else 0.65
		slot.lockGui.Enabled = not unlocked
	end

	Island.updatePrompts(player)
end

function Island.updatePrompts(player)
	local plot = owners[player]
	local profile = ctx.Data.profiles[player]
	if not plot or not profile then
		return
	end
	local data, rt = profile.data, profile.rt
	local t = now()
	local rod = rt.rodUntil > t
	local protectLeft = Config.Steal.NewbieProtectionSeconds - data.playSeconds
	local protected = protectLeft > 0
	local vault = Island.vaultUid(player)

	for _, m in pairs(plot.models) do
		local isVault = m.uid == vault
		local blocked = (m.prompt:GetAttribute("BlockedUntil") or 0) > t
		local enabled = not (rod or protected or isVault or blocked)
		if m.prompt.Enabled ~= enabled then
			m.prompt.Enabled = enabled
		end
		if m.status then
			m.status.Text = if isVault then "🔒 Tresor – sicher" else ""
		end
	end

	plot.dome.Transparency = if rod then 0 else 1
	if rod then
		plot.signStatus.Text = "⚡ Blitzableiter aktiv " .. Util.formatTime(rt.rodUntil - t)
	elseif protected then
		plot.signStatus.Text = "🛡️ Neulingsschutz " .. Util.formatTime(protectLeft)
	else
		plot.signStatus.Text = ""
	end
end

function Island.tick()
	for player, plot in pairs(owners) do
		local profile = ctx.Data.profiles[player]
		if profile then
			local data = profile.data
			data.barrel += Island.rate(player)
			data.playSeconds += 1
			plot.barrelLabel.Text = Util.format(data.barrel) .. " Münzen"

			local stats = player:FindFirstChild("leaderstats")
			if stats then
				local coins = stats:FindFirstChild("Münzen")
				local stolen = stats:FindFirstChild("Geklaut")
				if coins then
					coins.Value = math.floor(data.coins)
				end
				if stolen then
					stolen.Value = data.stats.stolen
				end
			end

			Island.updatePrompts(player)
			ctx.Net.markDirty(player)
		end
	end
end

function Island.collect(player)
	local profile = ctx.Data.profiles[player]
	if not profile then
		return
	end
	local data = profile.data
	local amount = math.floor(data.barrel)
	if amount <= 0 then
		return
	end
	data.barrel -= amount
	data.coins += amount
	ctx.Net.notify(player, "💧 Regenfass geleert: +" .. Util.format(amount) .. " Münzen", GREEN)
	ctx.Net.markDirty(player)
end

function Island.activateRod(player)
	local profile = ctx.Data.profiles[player]
	if not profile then
		return false
	end
	local rt = profile.rt
	local t = now()
	if rt.rodUntil > t then
		return false, "Der Blitzableiter ist schon aktiv."
	end
	if rt.rodCooldownUntil > t then
		return false, "Der Blitzableiter lädt noch (" .. Util.formatTime(rt.rodCooldownUntil - t) .. ")."
	end
	rt.rodUntil = t + Config.Steal.RodDuration
	rt.rodCooldownUntil = rt.rodUntil + Config.Steal.RodCooldown
	Island.updatePrompts(player)
	return true, "⚡ Blitzableiter aktiv! " .. Config.Steal.RodDuration .. " Sekunden lang kann niemand klauen."
end

-- Blitz-Effekt: ein kurzer Zickzack aus Neon-Teilen vom Himmel zum Ziel
function Island.flash(target)
	local folder = Instance.new("Folder")
	folder.Name = "Blitz"
	local points = { target + Vector3.new(math.random(-15, 15), 90, math.random(-15, 15)) }
	for k = 1, 4 do
		local alpha = k / 5
		local base = points[1]:Lerp(target, alpha)
		table.insert(points, base + Vector3.new(math.random(-6, 6), 0, math.random(-6, 6)))
	end
	table.insert(points, target)
	for k = 1, #points - 1 do
		local a, b = points[k], points[k + 1]
		local seg = Instance.new("Part")
		seg.Anchored = true
		seg.CanCollide = false
		seg.CanQuery = false
		seg.CanTouch = false
		seg.Material = Enum.Material.Neon
		seg.Color = YELLOW
		seg.Size = Vector3.new(0.8, 0.8, (b - a).Magnitude)
		seg.CFrame = CFrame.lookAt((a + b) / 2, b)
		seg.Parent = folder
	end
	local light = Instance.new("PointLight")
	light.Color = YELLOW
	light.Range = 40
	light.Brightness = 5
	light.Parent = folder:FindFirstChildWhichIsA("BasePart")
	folder.Parent = workspace
	Debris:AddItem(folder, 0.35)
end

-- Ab und zu schlägt ein Blitz auf einer Insel ein und kann eine Wolke „aufladen“ (×10)
function Island.lightningStrike()
	local candidates = {}
	for player in pairs(owners) do
		table.insert(candidates, player)
	end
	if #candidates == 0 then
		return
	end
	local player = candidates[math.random(#candidates)]
	local plot = owners[player]
	local profile = ctx.Data.profiles[player]
	if not plot or not profile then
		return
	end
	local data = profile.data

	local placed = {}
	for slot, uid in pairs(data.placed) do
		table.insert(placed, { slot = tonumber(slot), uid = uid })
	end

	local target = plot.center + Vector3.new(math.random(-20, 20), 0, math.random(-20, 20))
	local charged = nil
	if #placed > 0 then
		local pick = placed[math.random(#placed)]
		local m = plot.models[pick.slot]
		if m and m.model.PrimaryPart then
			target = m.model.PrimaryPart.Position
		end
		local entry = data.inventory[pick.uid]
		if entry and math.random() < Config.Lightning.ChargeChance then
			local current = if entry.mut then Config.Mutations[entry.mut].mult else 1
			if current < Config.Mutations.Charged.mult then
				entry.mut = "Charged"
				charged = entry
			end
		end
	end

	Island.flash(target)
	if charged then
		task.delay(0.3, function()
			Island.refresh(player)
		end)
		ctx.Net.notify(player, "⚡ Ein Blitz hat " .. Util.cloudName(charged) .. " AUFGELADEN! Einkommen ×10!", YELLOW, true)
		ctx.Net.markDirty(player)
	end
end

return Island
