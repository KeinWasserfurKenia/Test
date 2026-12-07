-- StormService: der Supersturm – ein Koop-Boss für den ganzen Server

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Util = require(Shared:WaitForChild("Util"))

local Storm = {}
Storm.active = false
Storm.nextAt = 0
Storm.endsAt = 0

local ctx
local rng = Random.new()
local hp, maxHp = 0, 0
local hits = {}
local lastHit = {}
local boss, hpFill, hpText
local warned = false

local STORM_COLOR = Color3.fromRGB(150, 120, 255)

local function now()
	return workspace:GetServerTimeNow()
end

function Storm.init(c)
	ctx = c
end

function Storm.setup()
	Storm.nextAt = now() + Config.Storm.FirstDelay
	Players.PlayerRemoving:Connect(function(player)
		hits[player] = nil
		lastHit[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			local ok, err = pcall(Storm.update)
			if not ok then
				warn("[Storm]", err)
			end
		end
	end)
end

function Storm.update()
	local t = now()
	local label = ctx.World.stormLabel
	if Storm.active then
		label.Text = "🌪️ SUPERSTURM! Drück [F] zum Bändigen!"
		if t >= Storm.endsAt then
			Storm.finish(false)
		end
		return
	end
	local left = Storm.nextAt - t
	label.Text = "🌪️ Nächster Supersturm in " .. Util.formatTime(left)
	if left <= 30 and not warned then
		warned = true
		ctx.Net.broadcast("🌪️ In 30 Sekunden zieht ein SUPERSTURM auf! Kommt zum Himmelsplatz!", STORM_COLOR, true)
	end
	if left <= 0 then
		Storm.start()
	end
end

local function updateBar()
	if hpFill then
		hpFill.Size = UDim2.fromScale(math.clamp(hp / maxHp, 0, 1), 1)
		hpText.Text = "🌪️ Supersturm  " .. math.max(hp, 0) .. " / " .. maxHp
	end
end

function Storm.start()
	Storm.active = true
	warned = false
	Storm.endsAt = now() + Config.Storm.Duration
	hits = {}
	maxHp = Config.Storm.BaseHP + Config.Storm.HPPerPlayer * #Players:GetPlayers()
	hp = maxHp

	boss = ctx.Factory.assemble("tornado", 3.2, Color3.fromRGB(70, 75, 105), nil)
	boss.Name = "Supersturm"
	local core = boss.PrimaryPart
	local position = ctx.World.plazaCenter + Vector3.new(0, 27, 0)
	boss:PivotTo(CFrame.new(position))

	local swirl = Instance.new("ParticleEmitter")
	swirl.Texture = "rbxasset://textures/particles/smoke_main.dds"
	swirl.Color = ColorSequence.new(Color3.fromRGB(120, 125, 150))
	swirl.Size = NumberSequence.new(6, 12)
	swirl.Transparency = NumberSequence.new(0.4, 1)
	swirl.Rate = 25
	swirl.Lifetime = NumberRange.new(2, 3)
	swirl.Speed = NumberRange.new(8, 14)
	swirl.SpreadAngle = Vector2.new(180, 180)
	swirl.Parent = core

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(360, 46)
	gui.StudsOffset = Vector3.new(0, 12, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 500
	gui.Adornee = core
	gui.Parent = core
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.fromRGB(30, 30, 50)
	back.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = back
	hpFill = Instance.new("Frame")
	hpFill.BackgroundColor3 = STORM_COLOR
	hpFill.Parent = back
	corner:Clone().Parent = hpFill
	hpText = Instance.new("TextLabel")
	hpText.BackgroundTransparency = 1
	hpText.Size = UDim2.fromScale(1, 1)
	hpText.TextScaled = true
	hpText.Font = Enum.Font.FredokaOne
	hpText.TextColor3 = Color3.new(1, 1, 1)
	hpText.TextStrokeTransparency = 0.2
	hpText.ZIndex = 2
	hpText.Parent = back
	updateBar()

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Lasso werfen!"
	prompt.ObjectText = "Supersturm"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 70
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	prompt:SetAttribute("Kind", "Storm")
	prompt.Parent = core

	boss.Parent = workspace

	local thisBoss = boss
	task.spawn(function()
		local angle = 0
		while thisBoss.Parent do
			angle += 0.06
			core.CFrame = CFrame.new(position + Vector3.new(0, math.sin(angle * 0.5) * 1.5, 0)) * CFrame.Angles(0, angle, 0)
			task.wait(0.03)
		end
	end)

	ctx.Net.broadcast("🌪️ Ein SUPERSTURM ist da! Alle zum Himmelsplatz – bändigt ihn mit [F]!", STORM_COLOR, true)
end

function Storm.onHit(player)
	if not Storm.active then
		return
	end
	local t = os.clock()
	if lastHit[player] and t - lastHit[player] < Config.Storm.HitCooldown then
		return
	end
	lastHit[player] = t
	hits[player] = (hits[player] or 0) + 1
	hp -= 1
	updateBar()
	if hp <= 0 then
		Storm.finish(true)
	end
end

local function weightedPick(weights)
	local total = 0
	for _, w in pairs(weights) do
		total += w
	end
	local x = rng:NextNumber() * total
	local last
	for key, w in pairs(weights) do
		last = key
		x -= w
		if x <= 0 then
			return key
		end
	end
	return last
end

local function hasFriendInServer(player)
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player then
			local ok, isFriend = pcall(player.IsFriendsWith, player, other.UserId)
			if ok and isFriend then
				return true
			end
		end
	end
	return false
end

function Storm.giveReward(player)
	local rarityId = weightedPick(Config.Storm.RewardWeights)
	local def = ctx.Wild.rollCloud(rarityId)
	local mutWeights = table.clone(Config.Storm.MutationWeights)
	if ctx.Wild.isWinter() then
		mutWeights.Frozen = 30
	end
	local entry = { id = def.id, mut = weightedPick(mutWeights), lvl = 1 }
	local uid = ctx.Inventory.add(player, entry, true)
	if not uid then
		ctx.Net.notify(player, "Dein Inventar ist voll – Sturm-Belohnung verpasst!", Color3.fromRGB(255, 110, 110))
		return
	end
	local rarity = Util.rarityOf(entry)
	ctx.Net.notify(player, "🎁 Sturm-Belohnung: " .. Util.cloudName(entry) .. " (" .. rarity.name .. " · " .. Util.mutationLabel(entry) .. ")", rarity.color, true)
	if rarity.order >= 6 then
		ctx.Net.broadcast("🌟 " .. player.DisplayName .. " hat im Supersturm " .. Util.cloudName(entry) .. " (" .. rarity.name .. ") bekommen!", rarity.color)
	end
end

function Storm.finish(won)
	Storm.active = false
	if boss then
		boss:Destroy()
		boss, hpFill, hpText = nil, nil, nil
	end
	Storm.nextAt = now() + Config.Storm.Interval

	if not won then
		ctx.Net.broadcast("💨 Der Supersturm ist weitergezogen … nächstes Mal schneller sein!", STORM_COLOR, true)
		return
	end

	ctx.Net.broadcast("🎉 Der Supersturm wurde gebändigt! Alle Helfer bekommen eine mutierte Wolke!", STORM_COLOR, true)
	local top, topHits = nil, 0
	for player, count in pairs(hits) do
		if count > topHits then
			top, topHits = player, count
		end
	end
	for player, count in pairs(hits) do
		if player.Parent and count >= Config.Storm.MinHitsForReward then
			task.spawn(function()
				local rolls = 1
				if player == top then
					rolls += 1
					ctx.Net.notify(player, "🏆 Bester Sturmjäger! Du bekommst eine Extra-Belohnung.", Color3.fromRGB(255, 210, 80))
				end
				if hasFriendInServer(player) and rng:NextNumber() < Config.Storm.FriendBonusChance then
					rolls += 1
					ctx.Net.notify(player, "👫 Freundes-Bonus! Noch eine Belohnung.", Color3.fromRGB(120, 255, 140))
				end
				for _ = 1, rolls do
					Storm.giveReward(player)
				end
			end)
		end
	end
	hits = {}
end

return Storm
