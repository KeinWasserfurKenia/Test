-- Catch a Cloud · Client-Einstiegspunkt

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Gui = require(script.Parent:WaitForChild("Gui"))

local player = Players.LocalPlayer
local folder = ReplicatedStorage:WaitForChild("Remotes")
local remotes = {
	State = folder:WaitForChild("State"),
	Notify = folder:WaitForChild("Notify"),
	Alarm = folder:WaitForChild("Alarm"),
	Knockback = folder:WaitForChild("Knockback"),
	Action = folder:WaitForChild("Action"),
}

Gui.build(remotes)

remotes.State.OnClientEvent:Connect(Gui.update)
remotes.Notify.OnClientEvent:Connect(Gui.notify)
remotes.Alarm.OnClientEvent:Connect(Gui.alarm)

-- Wegpusten: der Server sagt, wohin wir fliegen
remotes.Knockback.OnClientEvent:Connect(function(velocity)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or typeof(velocity) ~= "Vector3" then
		return
	end
	humanoid.PlatformStand = true
	root.AssemblyLinearVelocity = velocity
	task.delay(0.7, function()
		if humanoid.Parent then
			humanoid.PlatformStand = false
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end)
end)

-- Die eigenen Wolken soll man nicht „klauen“ können: Prompt lokal ausblenden
local function hookPrompt(instance)
	if not instance:IsA("ProximityPrompt") then
		return
	end
	if instance:GetAttribute("Kind") ~= "Steal" or instance:GetAttribute("OwnerUserId") ~= player.UserId then
		return
	end
	instance.Enabled = false
	instance:GetPropertyChangedSignal("Enabled"):Connect(function()
		if instance.Enabled then
			instance.Enabled = false
		end
	end)
end
workspace.DescendantAdded:Connect(hookPrompt)
for _, descendant in ipairs(workspace:GetDescendants()) do
	hookPrompt(descendant)
end

-- VIP-Tag im Chat
TextChatService.OnIncomingMessage = function(message)
	local props = Instance.new("TextChatMessageProperties")
	local source = message.TextSource
	if source then
		local sender = Players:GetPlayerByUserId(source.UserId)
		if sender and sender:GetAttribute("VIP") then
			props.PrefixText = "<font color='#FFD24A'>[VIP]</font> " .. message.PrefixText
		end
	end
	return props
end
