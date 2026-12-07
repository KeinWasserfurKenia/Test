-- Net: Remotes, Benachrichtigungen und gebündelte Zustands-Updates an die Clients

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}
Net.remotes = {}
Net.stateBuilder = nil

local dirty = {}
local lastAction = {}
local handlers = {}

function Net.init(ctx)
	Net.ctx = ctx

	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in { "State", "Notify", "Alarm", "Knockback" } do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		Net.remotes[name] = remote
	end
	local action = Instance.new("RemoteFunction")
	action.Name = "Action"
	action.Parent = folder
	Net.remotes.Action = action
	folder.Parent = ReplicatedStorage

	action.OnServerInvoke = function(player, name, arg)
		if type(name) ~= "string" then
			return false, nil
		end
		local now = os.clock()
		if lastAction[player] and now - lastAction[player] < 0.1 then
			return false, nil
		end
		lastAction[player] = now

		local handler = handlers[name]
		if not handler then
			return false, "Unbekannte Aktion."
		end
		local ok, result, message = pcall(handler, player, arg)
		if not ok then
			warn("[Action]", name, result)
			return false, "Da ist etwas schiefgelaufen."
		end
		Net.markDirty(player)
		return result, message
	end

	Players.PlayerRemoving:Connect(function(player)
		dirty[player] = nil
		lastAction[player] = nil
	end)

	-- Zustand höchstens 4× pro Sekunde und nur bei Änderungen schicken
	task.spawn(function()
		while true do
			task.wait(0.25)
			for player in pairs(dirty) do
				dirty[player] = nil
				if player.Parent and Net.stateBuilder then
					local ok, state = pcall(Net.stateBuilder, player)
					if ok and state then
						Net.remotes.State:FireClient(player, state)
					elseif not ok then
						warn("[State]", state)
					end
				end
			end
		end
	end)
end

function Net.setActions(map)
	handlers = map
end

function Net.markDirty(player)
	if player then
		dirty[player] = true
	end
end

function Net.notify(player, text, color, big)
	if player and player.Parent then
		Net.remotes.Notify:FireClient(player, { text = text, color = color, big = big })
	end
end

function Net.broadcast(text, color, big)
	Net.remotes.Notify:FireAllClients({ text = text, color = color, big = big })
end

return Net
