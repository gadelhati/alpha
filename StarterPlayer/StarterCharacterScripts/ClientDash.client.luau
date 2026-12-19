-- StarterPlayer/StarterCharacterScripts/ClientDash.client.luau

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