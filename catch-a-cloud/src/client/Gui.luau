-- Gui: komplette Benutzeroberfläche, im Code gebaut (keine Assets nötig)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Util = require(Shared:WaitForChild("Util"))

local Gui = {}
local player = Players.LocalPlayer

local state = nil
local stateClock = 0
local refs = {}
local inventorySignature = ""
local shopSignature = ""
local alarmUntil = 0
local sellConfirm = {}

local C = {
	bg = Color3.fromRGB(28, 38, 70),
	panel = Color3.fromRGB(44, 60, 108),
	row = Color3.fromRGB(56, 74, 128),
	accent = Color3.fromRGB(110, 190, 255),
	good = Color3.fromRGB(110, 220, 130),
	bad = Color3.fromRGB(255, 110, 110),
	gold = Color3.fromRGB(255, 210, 80),
	text = Color3.fromRGB(255, 255, 255),
	muted = Color3.fromRGB(185, 205, 240),
	button = Color3.fromRGB(80, 150, 255),
	danger = Color3.fromRGB(235, 70, 80),
}

----------------------------------------------------------------------------------------------------
-- Bausteine
----------------------------------------------------------------------------------------------------
local function make(className, props, children)
	local inst = Instance.new(className)
	for key, value in pairs(props or {}) do
		if key ~= "Parent" then
			inst[key] = value
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

local function corner(radius)
	return make("UICorner", { CornerRadius = UDim.new(0, radius or 12) })
end

local function stroke(color, thickness)
	return make("UIStroke", { Color = color or Color3.new(0, 0, 0), Thickness = thickness or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function text(props)
	local defaults = {
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextColor3 = C.text,
		TextScaled = true,
		TextStrokeTransparency = 0.6,
		TextXAlignment = Enum.TextXAlignment.Center,
	}
	for key, value in pairs(props) do
		if key ~= "MaxTextSize" then
			defaults[key] = value
		end
	end
	return make("TextLabel", defaults, { make("UITextSizeConstraint", { MaxTextSize = props.MaxTextSize or 40 }) })
end

local function button(props, onClick)
	local defaults = {
		BackgroundColor3 = C.button,
		Font = Enum.Font.FredokaOne,
		TextColor3 = C.text,
		TextScaled = true,
		AutoButtonColor = true,
		TextStrokeTransparency = 0.6,
	}
	for key, value in pairs(props) do
		defaults[key] = value
	end
	local b = make("TextButton", defaults, { corner(10), make("UITextSizeConstraint", { MaxTextSize = 26 }), make("UIPadding", {
		PaddingLeft = UDim.new(0, 6),
		PaddingRight = UDim.new(0, 6),
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 4),
	}) })
	b.Activated:Connect(onClick)
	return b
end

local function serverNow()
	return workspace:GetServerTimeNow()
end

----------------------------------------------------------------------------------------------------
-- Aktionen
----------------------------------------------------------------------------------------------------
function Gui.action(name, arg)
	task.spawn(function()
		local ok, result, message = pcall(function()
			return Gui.remotes.Action:InvokeServer(name, arg)
		end)
		if not ok then
			Gui.toast("Verbindung fehlgeschlagen – bitte nochmal.", C.bad)
			return
		end
		if message then
			Gui.toast(message, if result then C.good else C.bad)
		end
	end)
end

----------------------------------------------------------------------------------------------------
-- Meldungen
----------------------------------------------------------------------------------------------------
function Gui.toast(message, color)
	local item = make("Frame", {
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = C.bg,
		BackgroundTransparency = 0.15,
		Parent = refs.toasts,
	}, { corner(10), stroke(color or C.accent, 2) })
	local label = text({
		Size = UDim2.new(1, -16, 1, -8),
		Position = UDim2.fromOffset(8, 4),
		Text = message,
		TextColor3 = color or C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 20,
		Parent = item,
	})
	-- Höchstens 6 Meldungen gleichzeitig
	local children = {}
	for _, child in ipairs(refs.toasts:GetChildren()) do
		if child:IsA("Frame") then
			table.insert(children, child)
		end
	end
	if #children > 6 then
		children[1]:Destroy()
	end
	task.delay(5, function()
		if item.Parent then
			TweenService:Create(item, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			task.wait(0.45)
			item:Destroy()
		end
	end)
end

function Gui.big(message, color)
	local label = refs.big
	label.Text = message
	label.TextColor3 = color or C.text
	label.Visible = true
	label.TextTransparency = 0
	label.Size = UDim2.fromOffset(640, 60)
	TweenService:Create(label, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(760, 72) }):Play()
	local token = {}
	refs.bigToken = token
	task.delay(3.5, function()
		if refs.bigToken == token then
			TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
			task.wait(0.4)
			if refs.bigToken == token then
				label.Visible = false
			end
		end
	end)
end

function Gui.notify(payload)
	if type(payload) ~= "table" then
		return
	end
	if payload.big then
		Gui.big(payload.text, payload.color)
	else
		Gui.toast(payload.text, payload.color)
	end
end

function Gui.alarm(info)
	alarmUntil = os.clock() + Config.Steal.AlarmSeconds
	if info.phase == "carry" then
		refs.alarmText.Text = "🚨 " .. info.thief .. " rennt mit " .. info.cloud .. " weg! Hinterher und wegpusten!"
	else
		refs.alarmText.Text = "🚨 " .. info.thief .. " klaut gerade " .. info.cloud .. "!"
	end
	refs.alarm.Visible = true
	refs.push.Visible = true
end

----------------------------------------------------------------------------------------------------
-- Fenster
----------------------------------------------------------------------------------------------------
local windows = {}

local function closeWindows()
	for _, w in ipairs(windows) do
		w.Visible = false
	end
end

local function window(title, parent)
	local frame = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(600, 480),
		BackgroundColor3 = C.bg,
		BackgroundTransparency = 0.05,
		Visible = false,
		Parent = parent,
	}, { corner(18), stroke(C.accent, 3) })
	text({ Size = UDim2.new(1, -120, 0, 44), Position = UDim2.fromOffset(20, 10), Text = title, TextXAlignment = Enum.TextXAlignment.Left, MaxTextSize = 34, Parent = frame })
	button({ Size = UDim2.fromOffset(44, 44), Position = UDim2.new(1, -56, 0, 10), Text = "✕", BackgroundColor3 = C.danger, Parent = frame }, function()
		frame.Visible = false
	end)
	local header = text({ Size = UDim2.new(1, -40, 0, 26), Position = UDim2.fromOffset(20, 56), Text = "", TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Left, MaxTextSize = 20, Parent = frame })
	local body = make("ScrollingFrame", {
		Position = UDim2.fromOffset(14, 88),
		Size = UDim2.new(1, -28, 1, -102),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = frame,
	}, { make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	table.insert(windows, frame)
	return frame, body, header
end

local function toggle(frame)
	local show = not frame.Visible
	closeWindows()
	frame.Visible = show
	if show then
		inventorySignature = ""
		shopSignature = ""
		Gui.render()
	end
end

local function clear(container)
	for _, child in ipairs(container:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Inventar
----------------------------------------------------------------------------------------------------
local function renderInventory()
	if not state or not refs.invWindow.Visible then
		return
	end
	local items = state.inventory
	table.sort(items, function(a, b)
		if (a.slot ~= nil) ~= (b.slot ~= nil) then
			return a.slot ~= nil
		end
		local ia, ib = Util.cloudIncome(a), Util.cloudIncome(b)
		if ia ~= ib then
			return ia > ib
		end
		return a.uid < b.uid
	end)

	local parts = { tostring(state.slots), tostring(state.vault) }
	for _, item in ipairs(items) do
		table.insert(parts, item.uid .. item.id .. tostring(item.mut) .. tostring(item.lvl) .. tostring(item.slot))
	end
	local signature = table.concat(parts, ";")

	local placedCount = 0
	for _, item in ipairs(items) do
		if item.slot then
			placedCount += 1
		end
	end
	refs.invHeader.Text = "Auf der Insel: " .. placedCount .. "/" .. state.slots .. "   ·   Wolken: " .. #items .. "/" .. Config.InventoryCap

	if signature == inventorySignature then
		return
	end
	inventorySignature = signature
	clear(refs.invBody)

	-- Wie viele gleiche Wolken gibt es (für „Verschmelzen“)?
	local kinds = {}
	for _, item in ipairs(items) do
		local key = item.id .. "|" .. tostring(item.mut) .. "|" .. tostring(item.lvl)
		kinds[key] = (kinds[key] or 0) + 1
	end

	if #items == 0 then
		text({ Size = UDim2.new(1, 0, 0, 40), Text = "Noch keine Wolken – fang welche am Himmelsplatz!", TextColor3 = C.muted, Parent = refs.invBody })
	end

	for index, item in ipairs(items) do
		local rarity = Util.rarityOf(item)
		local row = make("Frame", { Size = UDim2.new(1, -10, 0, 74), BackgroundColor3 = C.row, LayoutOrder = index, Parent = refs.invBody }, { corner(12) })
		make("Frame", { Size = UDim2.new(0, 8, 1, -16), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = rarity.color, Parent = row }, { corner(4) })

		local sub = rarity.name
		local mutLabel = Util.mutationLabel(item)
		if mutLabel then
			sub ..= " · " .. mutLabel
		end
		if item.uid == state.vault then
			sub ..= " · 🔒 Tresor"
		elseif item.slot then
			sub ..= " · Platz " .. item.slot
		end
		text({ Size = UDim2.new(0.45, -24, 0, 28), Position = UDim2.fromOffset(24, 6), Text = Util.cloudName(item), TextXAlignment = Enum.TextXAlignment.Left, MaxTextSize = 24, Parent = row })
		text({ Size = UDim2.new(0.45, -24, 0, 18), Position = UDim2.fromOffset(24, 34), Text = sub, TextColor3 = rarity.color, TextXAlignment = Enum.TextXAlignment.Left, MaxTextSize = 16, Parent = row })
		text({ Size = UDim2.new(0.45, -24, 0, 16), Position = UDim2.fromOffset(24, 53), Text = "+" .. Util.format(Util.cloudIncome(item)) .. "/s", TextColor3 = C.good, TextXAlignment = Enum.TextXAlignment.Left, MaxTextSize = 15, Parent = row })

		local actions = make("Frame", { Size = UDim2.new(0.55, -12, 1, -16), Position = UDim2.new(0.45, 0, 0, 8), BackgroundTransparency = 1, Parent = row }, {
			make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		})

		local uid = item.uid
		if item.slot then
			button({ Size = UDim2.new(0.32, 0, 1, 0), Text = "Runter", BackgroundColor3 = Color3.fromRGB(110, 120, 160), LayoutOrder = 1, Parent = actions }, function()
				Gui.action("Unplace", uid)
			end)
		else
			button({ Size = UDim2.new(0.32, 0, 1, 0), Text = "Aufstellen", BackgroundColor3 = C.good, LayoutOrder = 1, Parent = actions }, function()
				Gui.action("Place", uid)
			end)
		end

		local kindCount = kinds[item.id .. "|" .. tostring(item.mut) .. "|" .. tostring(item.lvl)] or 0
		if (item.lvl or 1) < Config.Merge.MaxLevel and kindCount >= 2 then
			local ready = kindCount >= Config.Merge.Count
			button({
				Size = UDim2.new(0.32, 0, 1, 0),
				Text = if ready then "Verschmelzen ✨" else ("Verschmelzen " .. kindCount .. "/" .. Config.Merge.Count),
				BackgroundColor3 = if ready then Color3.fromRGB(180, 100, 255) else Color3.fromRGB(100, 90, 130),
				LayoutOrder = 2,
				Parent = actions,
			}, function()
				Gui.action("Merge", uid)
			end)
		end

		local value = math.floor(Util.cloudIncome(item) * Config.SellMultiplier)
		local sellButton
		sellButton = button({ Size = UDim2.new(0.32, 0, 1, 0), Text = "Verkaufen\n💰" .. Util.format(value), BackgroundColor3 = Color3.fromRGB(200, 140, 50), LayoutOrder = 3, Parent = actions }, function()
			if rarity.order >= 3 and (sellConfirm[uid] or 0) < os.clock() then
				sellConfirm[uid] = os.clock() + 3
				sellButton.Text = "Sicher?"
				sellButton.BackgroundColor3 = C.danger
				return
			end
			Gui.action("Sell", uid)
		end)
	end
end

----------------------------------------------------------------------------------------------------
-- Shop
----------------------------------------------------------------------------------------------------
local function shopRow(order, title, desc, buttonText, color, onClick)
	local row = make("Frame", { Size = UDim2.new(1, -10, 0, 70), BackgroundColor3 = C.row, LayoutOrder = order, Parent = refs.shopBody }, { corner(12) })
	text({ Size = UDim2.new(0.62, -16, 0, 30), Position = UDim2.fromOffset(14, 6), Text = title, TextXAlignment = Enum.TextXAlignment.Left, MaxTextSize = 22, Parent = row })
	text({ Size = UDim2.new(0.62, -16, 0, 26), Position = UDim2.fromOffset(14, 38), Text = desc, TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Left, MaxTextSize = 15, TextWrapped = true, Parent = row })
	if buttonText then
		return button({ Size = UDim2.new(0.36, -10, 1, -16), Position = UDim2.new(0.64, 0, 0, 8), Text = buttonText, BackgroundColor3 = color or C.button, Parent = row }, onClick)
	end
	return nil
end

local function sectionTitle(order, title)
	text({ Size = UDim2.new(1, -10, 0, 30), Text = title, TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Left, MaxTextSize = 24, LayoutOrder = order, Parent = refs.shopBody })
end

local function renderShop()
	if not state or not refs.shopWindow.Visible then
		return
	end
	refs.shopHeader.Text = "Dein Guthaben: 💰 " .. Util.format(state.coins)

	local passKeys = {}
	for key in pairs(state.passes) do
		table.insert(passKeys, key)
	end
	table.sort(passKeys)
	local signature = table.concat({ state.slots, state.fert, table.concat(passKeys, ","), tostring(state.coins >= state.slotCost), tostring(state.coins >= state.fertCost) }, ";")
	if signature == shopSignature then
		return
	end
	shopSignature = signature
	clear(refs.shopBody)

	sectionTitle(1, "🪙 Upgrades")
	if state.slots < Config.Island.MaxSlots then
		local canBuy = state.coins >= state.slotCost
		shopRow(2, "🏝️ Neuer Wolkenplatz (" .. state.slots .. "/" .. Config.Island.MaxSlots .. ")", "Noch eine Wolke mehr auf deiner Insel.", "💰 " .. Util.format(state.slotCost), if canBuy then C.good else Color3.fromRGB(110, 110, 130), function()
			Gui.action("BuyUpgrade", "Slot")
		end)
	else
		shopRow(2, "🏝️ Wolkenplätze", "Alle " .. Config.Island.MaxSlots .. " Plätze freigeschaltet!", nil)
	end
	if state.fert < Config.Upgrades.FertMax then
		local canBuy = state.coins >= state.fertCost
		local bonus = math.floor(Config.Upgrades.FertBonus * 100 + 0.5)
		shopRow(3, "🌱 Wolkendünger Stufe " .. (state.fert + 1), "+" .. bonus .. " % Einkommen für alle Wolken (jetzt +" .. math.floor(Config.Upgrades.FertBonus * state.fert * 100 + 0.5) .. " %).", "💰 " .. Util.format(state.fertCost), if canBuy then C.good else Color3.fromRGB(110, 110, 130), function()
			Gui.action("BuyUpgrade", "Fert")
		end)
	else
		shopRow(3, "🌱 Wolkendünger", "Maximale Stufe erreicht!", nil)
	end

	sectionTitle(10, "⭐ Game Passes")
	for key, pass in pairs(Config.GamePasses) do
		local owned = state.passes[key]
		shopRow(10 + pass.order, pass.name, pass.desc, if owned then "✅ Aktiv" else ("R$ " .. pass.price), if owned then Color3.fromRGB(90, 140, 100) else C.gold, function()
			if not owned then
				Gui.action("BuyPass", key)
			end
		end)
	end

	sectionTitle(20, "🎁 Extras")
	for key, product in pairs(Config.Products) do
		shopRow(20 + product.order, product.name, product.desc, "R$ " .. product.price, C.gold, function()
			Gui.action("BuyProduct", key)
		end)
	end
end

function Gui.render()
	renderInventory()
	renderShop()
end

----------------------------------------------------------------------------------------------------
-- Aufbau
----------------------------------------------------------------------------------------------------
function Gui.build(remotes)
	Gui.remotes = remotes

	local screen = make("ScreenGui", {
		Name = "CatchACloudGui",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local uiScale = make("UIScale", { Parent = screen })
	local function rescale()
		local camera = workspace.CurrentCamera
		local height = if camera then camera.ViewportSize.Y else 800
		uiScale.Scale = math.clamp(height / 820, 0.55, 1.15)
	end
	rescale()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end

	-- Münzen oben in der Mitte
	local top = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.fromOffset(400, 74),
		BackgroundColor3 = C.bg,
		BackgroundTransparency = 0.15,
		Parent = screen,
	}, { corner(16), stroke(C.accent, 2) })
	refs.coins = text({ Size = UDim2.new(1, -20, 0, 42), Position = UDim2.fromOffset(10, 4), Text = "💰 0", TextColor3 = C.gold, MaxTextSize = 38, Parent = top })
	refs.rate = text({ Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 47), Text = "", TextColor3 = C.muted, MaxTextSize = 20, Parent = top })

	-- Infos oben links
	local info = make("Frame", {
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.fromOffset(300, 120),
		BackgroundColor3 = C.bg,
		BackgroundTransparency = 0.25,
		Parent = screen,
	}, {
		corner(14),
		make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }),
		make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local function infoLine(order)
		return text({ Size = UDim2.new(1, 0, 0, 22), Text = "", LayoutOrder = order, TextXAlignment = Enum.TextXAlignment.Left, MaxTextSize = 18, Parent = info })
	end
	refs.horoscope = infoLine(1)
	refs.storm = infoLine(2)
	refs.luck = infoLine(3)
	refs.protect = infoLine(4)

	-- Buttons rechts
	local side = make("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(190, 230),
		BackgroundTransparency = 1,
		Parent = screen,
	}, { make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }) })
	refs.invButton = button({ Size = UDim2.new(1, 0, 0, 64), Text = "☁️ Wolken", LayoutOrder = 1, Parent = side }, function()
		toggle(refs.invWindow)
	end)
	button({ Size = UDim2.new(1, 0, 0, 64), Text = "🛒 Shop", BackgroundColor3 = Color3.fromRGB(240, 160, 50), LayoutOrder = 2, Parent = side }, function()
		toggle(refs.shopWindow)
	end)
	refs.rod = button({ Size = UDim2.new(1, 0, 0, 64), Text = "⚡ Blitzableiter", BackgroundColor3 = Color3.fromRGB(230, 200, 40), TextColor3 = Color3.fromRGB(40, 40, 40), LayoutOrder = 3, Parent = side }, function()
		Gui.action("Rod")
	end)

	-- Alarm und Wegpusten
	refs.alarm = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 90),
		Size = UDim2.fromOffset(560, 46),
		BackgroundColor3 = C.danger,
		Visible = false,
		Parent = screen,
	}, { corner(12), stroke(Color3.new(1, 1, 1), 2) })
	refs.alarmText = text({ Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 4), Text = "", MaxTextSize = 22, Parent = refs.alarm })

	refs.push = button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -110),
		Size = UDim2.fromOffset(300, 84),
		Text = "💨 WEGPUSTEN!",
		BackgroundColor3 = C.danger,
		Visible = false,
		Parent = screen,
	}, function()
		Gui.action("Push")
	end)
	make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3, Parent = refs.push })

	refs.carry = text({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 142),
		Size = UDim2.fromOffset(560, 40),
		Text = "🦹 Du trägst eine geklaute Wolke – ab zu deiner Insel!",
		TextColor3 = Color3.fromRGB(255, 190, 80),
		TextStrokeTransparency = 0.2,
		MaxTextSize = 26,
		Visible = false,
		Parent = screen,
	})

	-- Meldungen
	refs.toasts = make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 10, 1, -10),
		Size = UDim2.fromOffset(420, 300),
		BackgroundTransparency = 1,
		Parent = screen,
	}, { make("UIListLayout", { Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder }) })

	refs.big = text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.3),
		Size = UDim2.fromOffset(760, 72),
		Text = "",
		TextStrokeTransparency = 0.1,
		MaxTextSize = 40,
		TextWrapped = true,
		Visible = false,
		Parent = screen,
	})

	-- Fenster
	refs.invWindow, refs.invBody, refs.invHeader = window("☁️ Deine Wolken", screen)
	refs.shopWindow, refs.shopBody, refs.shopHeader = window("🛒 Shop", screen)

	-- Timer-Anzeigen regelmäßig aktualisieren
	task.spawn(function()
		while true do
			Gui.tick()
			task.wait(0.25)
		end
	end)
end

function Gui.tick()
	local t = serverNow()

	if state then
		local featured = Config.CloudById[state.featured]
		refs.horoscope.Text = "🔮 Heute häufiger: " .. (if featured then featured.name else "–")

		if state.stormActive then
			refs.storm.Text = "🌪️ SUPERSTURM! Ab zum Himmelsplatz [F]"
			refs.storm.TextColor3 = Color3.fromRGB(200, 170, 255)
		else
			refs.storm.Text = "🌪️ Supersturm in " .. Util.formatTime(state.stormAt - t)
			refs.storm.TextColor3 = C.text
		end

		if state.luckUntil > t then
			refs.luck.Text = "🍀 Glückswind: " .. Util.formatTime(state.luckUntil - t)
			refs.luck.TextColor3 = C.good
		else
			refs.luck.Text = "🌙 Nachts gibt's Nacht-Wolken (×4)"
			refs.luck.TextColor3 = C.muted
		end

		local protectLeft = state.protectLeft - (os.clock() - stateClock)
		if protectLeft > 0 then
			refs.protect.Text = "🛡️ Neulingsschutz: " .. Util.formatTime(protectLeft)
			refs.protect.TextColor3 = Color3.fromRGB(150, 220, 255)
		else
			refs.protect.Text = "⚠️ Andere können dich beklauen!"
			refs.protect.TextColor3 = Color3.fromRGB(255, 190, 120)
		end

		if state.rodUntil > t then
			refs.rod.Text = "⚡ Aktiv " .. Util.formatTime(state.rodUntil - t)
		elseif state.rodCooldownUntil > t then
			refs.rod.Text = "⚡ Lädt " .. Util.formatTime(state.rodCooldownUntil - t)
		else
			refs.rod.Text = "⚡ Blitzableiter"
		end

		refs.carry.Visible = state.carrying == true
	end

	if alarmUntil > 0 and os.clock() > alarmUntil then
		alarmUntil = 0
		refs.alarm.Visible = false
		refs.push.Visible = false
	end
end

function Gui.update(newState)
	state = newState
	stateClock = os.clock()
	refs.coins.Text = "💰 " .. Util.format(state.coins)
	refs.rate.Text = "+" .. Util.format(state.rate) .. "/s   ·   💧 Fass: " .. Util.format(state.barrel)
	Gui.render()
end

return Gui
