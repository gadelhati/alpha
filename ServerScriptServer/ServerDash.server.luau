-- StarterCharacterScripts/ServerDash.server.luau (clientDash.lua)

local player = game:GetService("Players").LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local UIS = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local DashEvent = ReplicatedStorage:WaitForChild("DashEvent", 5)

if not DashEvent then warn("DashEvent não encontrado") return end

local dashConfig = {
	W = {animationId = "rbxassetid://114210321244989", direction = Vector3.new(0, 0, -1)},
	A = {animationId = "rbxassetid://112201729432533", direction = Vector3.new(-1, 0, 0)},
	D = {animationId = "rbxassetid://131883625044274", direction = Vector3.new(1, 0, 0)},
}

local assets = {}
for _, config in pairs(dashConfig) do table.insert(assets, config.animationId) end
ContentProvider:PreloadAsync(assets)

local animator = humanoid:WaitForChild("Animator")
local loadedDashes = {}
for key, config in pairs(dashConfig) do
	local animation = Instance.new("Animation")
	animation.AnimationId = config.animationId
	loadedDashes[key] = {animation = animator:LoadAnimation(animation), direction = config.direction}
end

local lastKeyPress, lastKeyPressTime, flickInterval = nil, 0, 0.3
local isAttacking = false

UIS.InputBegan:Connect(function(input, isProcessed)
	if isProcessed or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	local key = input.KeyCode == Enum.KeyCode.W and "W" or
		input.KeyCode == Enum.KeyCode.A and "A" or
		input.KeyCode == Enum.KeyCode.D and "D"
	if not key then return end

	if lastKeyPress == key and tick() - lastKeyPressTime < flickInterval and not isAttacking then
		local dash = loadedDashes[key]
		isAttacking = true
		dash.animation:Play()
		DashEvent:FireServer(key)
		dash.animation.Stopped:Wait()
		isAttacking = false
	end
	lastKeyPress, lastKeyPressTime = key, tick()
end)


-- Script em ServerScriptService (serverDash.lua)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local DashEvent = Instance.new("RemoteEvent")
DashEvent.Name = "DashEvent"
DashEvent.Parent = ReplicatedStorage

local dashTime = 0.25
local dashSpeed = 100
local cooldownTime = 0.5
local validKeys = {"W", "A", "D"}
local dashDirections = {W = Vector3.new(0, 0, -1), A = Vector3.new(-1, 0, 0), D = Vector3.new(1, 0, 0)}
local playerCooldowns = {}

local function startDash(player, key)
	if not table.find(validKeys, key) then return end
	local currentTime = tick()
	if playerCooldowns[player.UserId] and currentTime - playerCooldowns[player.UserId] < cooldownTime then return end
	playerCooldowns[player.UserId] = currentTime

	local character = player.Character
	if not character then return end
	local humanoid = character:FindFirstChild("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	humanoid.AutoRotate = false
	local lv = Instance.new("LinearVelocity")
	lv.MaxForce = 10000
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.VectorVelocity = dashDirections[key] * dashSpeed
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.Attachment0 = hrp:FindFirstChild("RootAttachment") or Instance.new("Attachment", hrp)
	lv.Parent = hrp
	game:GetService("Debris"):AddItem(lv, dashTime)
	task.delay(dashTime, function() humanoid.AutoRotate = true end)
end

DashEvent.OnServerEvent:Connect(function(player, key)
	if not player:IsA("Player") then return end
	startDash(player, key)
end)

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function() playerCooldowns[player.UserId] = 0 end)
end)

Players.PlayerRemoving:Connect(function(player) playerCooldowns[player.UserId] = nil end)
