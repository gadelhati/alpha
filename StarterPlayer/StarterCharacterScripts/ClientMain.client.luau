-- StarterPlayer/StarterCharacterScripts/ClientMain.client.luau

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local StarterGui = game:GetService("StarterGui")

-- Aguardar módulos
local Modules = ReplicatedStorage:WaitForChild("Modules")
local ConfigModule = require(Modules:WaitForChild("ConfigModule"))
local MartialArtsConfig = require(Modules:WaitForChild("MartialArtsConfig"))
local AnimationManager = require(Modules:WaitForChild("AnimationManager"))
local SoundManager = require(Modules:WaitForChild("SoundManager"))
local CombatController = require(Modules:WaitForChild("CombatController"))
local SprintController = require(Modules:WaitForChild("SprintController"))
local GUIManager = require(Modules:WaitForChild("GUIManager"))
local DoubleJumpController = require(Modules:WaitForChild("DoubleJumpController"))
local ComboController = require(Modules:WaitForChild("ComboController"))
local FireballController = require(Modules:WaitForChild("FireballController"))
local MartialArtsController = require(Modules:WaitForChild("MartialArtsController"))
local DefenseSystemConfig = require(Modules:WaitForChild("DefenseSystemConfig"))
local DefenseController = require(Modules:WaitForChild("DefenseController"))
local DefenseEvent = ReplicatedStorage:WaitForChild("DefenseEvent", 5)

-- Eventos remotos
local CombatEvent = ReplicatedStorage:WaitForChild("CombatEvent")
local SprintEvent = ReplicatedStorage:WaitForChild("SprintEvent", 5)
local SprintFeedback = ReplicatedStorage:WaitForChild("SprintFeedback", 5)
local ComboEvent = ReplicatedStorage:WaitForChild("ComboEvent", 5)
local FireballEvent = ReplicatedStorage:WaitForChild("FireballEvent", 5)

-- Player e Character
local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local animator = humanoid:WaitForChild("Animator")

-- Controladores globais
local animationManager
local soundManager
local combatController
local sprintController
local guiManager
local doubleJumpController
local comboController
local fireballController
local martialArtsController
local defenseController

local voiceAttackRequest = player:FindFirstChild("VoiceAttackRequest")
if not voiceAttackRequest then
	voiceAttackRequest = Instance.new("BindableFunction")
	voiceAttackRequest.Name = "VoiceAttackRequest"
end

local voiceAttackFunction = voiceAttackRequest :: BindableFunction
voiceAttackFunction.OnInvoke = function()
	if not combatController then
		return false
	end

	for _, attack in ipairs(MartialArtsConfig.Styles.Basic.Attacks) do
		if attack.type == "PunchR" then
			return combatController:tryAttack(attack.type, attack.limb, attack.threshold)
		end
	end

	return false
end
voiceAttackFunction.Parent = player

-- Função para precarregar assets
local function preloadAssets()
	local assetsToLoad = {}

	-- Sons
	for _, id in pairs(ConfigModule.AssetIds.Sounds) do
		table.insert(assetsToLoad, id)
	end

	-- Animações
	for _, id in pairs(ConfigModule.AssetIds.Animations) do
		table.insert(assetsToLoad, id)
	end

	-- Imagens
	for _, id in pairs(ConfigModule.AssetIds.Images) do
		table.insert(assetsToLoad, id)
	end

	ContentProvider:PreloadAsync(assetsToLoad)
	print("Assets precarregados")
end

-- Função para inicializar sistemas
local function initializeSystems()
	-- Precarregar assets
	preloadAssets()

	-- Criar gerenciadores
	animationManager = AnimationManager.new(animator, ConfigModule)
	soundManager = SoundManager.new(character, ConfigModule)
	combatController = CombatController.new(humanoid, animationManager, soundManager, CombatEvent)
	sprintController = SprintController.new(humanoid, animationManager, soundManager, SprintEvent)
	guiManager = GUIManager.new(player, humanoid, ConfigModule)
	doubleJumpController = DoubleJumpController.new(humanoid, animationManager, ConfigModule)
	comboController = ComboController.new(player, ConfigModule)
	fireballController = FireballController.new(player, humanoid, animationManager, FireballEvent, ConfigModule)
	defenseController = DefenseController.new(player, humanoid, guiManager, DefenseEvent, DefenseSystemConfig)

	print("Sistemas inicializados (incluindo Fireball e Artes Marciais)")
end

-- Função para criar losangos na GUI
local function createDiamonds()
	local padding = ConfigModule.GameplaySettings.Padding
	local basicStyle = MartialArtsConfig.Styles.Basic
	guiManager:createAttackDiamonds(basicStyle.Attacks, function(actionType, limb, threshold)
		combatController:tryAttack(actionType, limb, threshold)
	end)

	-- Criar losangos laterais (corrida e danças)
	local smallSize = ConfigModule.GameplaySettings.SmallDiamondSize
	local smallPadding = padding * 2
	local smallOffset = smallSize + smallPadding

	for i, config in ipairs(ConfigModule.SideDiamondConfigs) do
		local position = UDim2.new(0.5, 0, 0, (i - 1) * smallOffset)

		guiManager:createDiamond(
			guiManager.rightDiamondsFrame,
			position,
			smallSize,
			config.color,
			config.image,
			config.threshold,
			config.type,
			nil,
			function(actionType)
				if actionType == "Run" then
					sprintController:tryRun()
				elseif actionType == "Dab" or actionType == "Hype" then
					combatController:tryDance(actionType)
				end
			end
		)
	end

	-- CRIAR O CONTROLADOR DE ARTES MARCIAIS (após GUI estar pronta)
	martialArtsController = MartialArtsController.new(player, guiManager, combatController)

	print("Losangos criados e MartialArtsController ativo")
end

-- Função para configurar listeners de eventos do servidor
local function setupServerListeners()
	-- Sprint feedback
	if SprintEvent then
		SprintEvent.OnClientEvent:Connect(function(isSprintingServer)
			if not isSprintingServer then
				sprintController:stopRun()
			end
		end)
	end

	-- Notificações de sprint
	if SprintFeedback then
		SprintFeedback.OnClientEvent:Connect(function(title, message)
			StarterGui:SetCore("SendNotification", {
				Title = title,
				Text = message,
				Duration = 3
			})
		end)
	end

	-- Evento de combo
	if ComboEvent then
		ComboEvent.OnClientEvent:Connect(function(targetName, damage)
			if comboController then
				comboController:addHit(targetName, damage)
			end
		end)
	end

	print("Listeners do servidor configurados")
end

-- Função para configurar movimento após respawn
local function setupMovement(hum)
	local rootPart = hum.Parent:WaitForChild("HumanoidRootPart", 5)
	if rootPart then
		wait(0.5)
		hum.PlatformStand = false
		rootPart.Anchored = false
	end
end

-- Função para reinicializar após respawn
local function onCharacterAdded(newChar)
	character = newChar
	humanoid = newChar:WaitForChild("Humanoid")
	animator = humanoid:WaitForChild("Animator")

	-- Limpar sistemas antigos
	if animationManager then animationManager:cleanup() end
	if soundManager then soundManager:cleanup() end
	if combatController then combatController:reset() end
	if sprintController then sprintController:reset() end
	if guiManager then guiManager:cleanup() end
	if doubleJumpController then doubleJumpController:cleanup() end
	if comboController then comboController:cleanup() end
	if fireballController then fireballController:cleanup() end
	if martialArtsController then martialArtsController:cleanup() end
	if defenseController then defenseController:cleanup() end

	-- Reinicializar sistemas
	initializeSystems()
	createDiamonds()
	setupMovement(humanoid)

	print("Sistemas reinicializados após respawn (incluindo Artes Marciais)")
end

-- Inicializar pela primeira vez
initializeSystems()
createDiamonds()
setupServerListeners()
setupMovement(humanoid)

-- Reconectar quando o personagem renascer
player.CharacterAdded:Connect(onCharacterAdded)

print("ClientMain inicializado com sucesso (com Sistema de Artes Marciais e Fireball)")
