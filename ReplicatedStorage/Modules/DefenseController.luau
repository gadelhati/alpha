-- ReplicatedStorage/Modules/DefenseController.luau

local UserInputService = game:GetService("UserInputService")
local ContentProvider = game:GetService("ContentProvider")

local DefenseController = {}
DefenseController.__index = DefenseController

function DefenseController.new(player, humanoid, guiManager, defenseEvent, config)
	local self = setmetatable({}, DefenseController)

	self.player = player
	self.humanoid = humanoid
	self.guiManager = guiManager
	self.defenseEvent = defenseEvent
	self.config = config

	-- Estados
	self.currentState = config.DefenseState.None
	self.isBlocking = false
	self.isDashing = false
	self.canDash = true
	self.canParry = true

	-- Dash tracking
	self.lastKeyPress = nil
	self.lastKeyPressTime = 0
	self.dashButtonPressed = false -- NOVO: Botão de dash pressionado

	-- Animações
	self.loadedDashes = {}
	self.blockAnimation = nil
	self.parryAnimation = nil

	-- Carregar animações
	self:loadAnimations()

	-- Setup inputs
	self:setupInputs()

	-- NOVO: Conectar botões da GUI
	self:setupGUIButtons()

	print("DefenseController inicializado")

	return self
end

-- Carregar animações
function DefenseController:loadAnimations()
	local animator = self.humanoid:FindFirstChild("Animator")
	if not animator then
		warn("Animator não encontrado para DefenseController")
		return
	end

	-- Preload dash animations
	local assetsToPreload = {}
	for key, dashConfig in pairs(self.config.Dash.Directions) do
		table.insert(assetsToPreload, dashConfig.animationId)
	end
	ContentProvider:PreloadAsync(assetsToPreload)

	-- Load dash animations
	for key, dashConfig in pairs(self.config.Dash.Directions) do
		local animation = Instance.new("Animation")
		animation.AnimationId = dashConfig.animationId
		local track = animator:LoadAnimation(animation)

		self.loadedDashes[key] = {
			animation = track,
			direction = dashConfig.direction,
			name = dashConfig.name
		}
	end

	print("Animações de defesa carregadas")
end

-- NOVO: Conectar botões da GUI
function DefenseController:setupGUIButtons()
	-- Botão de Defesa/Parry
	local defenseButton = self.guiManager:getDefenseButton()
	if defenseButton and defenseButton.Frame then
		defenseButton.Frame.Activated:Connect(function()
			self:tryParry()
		end)
		print("Botão de Defesa conectado")
	end

	-- Botão de Dash/Esquiva
	local dashButton = self.guiManager:getDashButton()
	if dashButton and dashButton.Frame then
		-- Mouse Down
		dashButton.Frame.MouseButton1Down:Connect(function()
			self.dashButtonPressed = true
			print("Botão de Dash pressionado")
		end)

		-- Mouse Up
		dashButton.Frame.MouseButton1Up:Connect(function()
			self.dashButtonPressed = false
			print("Botão de Dash solto")
		end)

		print("Botão de Dash conectado")
	end
end

-- Setup inputs
function DefenseController:setupInputs()
	-- Input começou
	UserInputService.InputBegan:Connect(function(input, isProcessed)
		if isProcessed then return end

		self:handleInputBegan(input)
	end)

	-- Input terminou
	UserInputService.InputEnded:Connect(function(input, isProcessed)
		if isProcessed then return end

		self:handleInputEnded(input)
	end)
end

-- Handle input começou
function DefenseController:handleInputBegan(input)
	if input.UserInputType ~= Enum.UserInputType.Keyboard then return end

	-- PARRY (Q)
	if input.KeyCode == self.config.Parry.ActivationKey then
		self:tryParry()
		return
	end

	-- BLOCK (Shift - Segurar)
	if input.KeyCode == self.config.Block.ActivationKey then
		self:startBlocking()
		return
	end

	-- DASH (W, A, S, D - SOMENTE se botão de dash estiver pressionado)
	local key = nil
	if input.KeyCode == Enum.KeyCode.W then key = "W"
	elseif input.KeyCode == Enum.KeyCode.A then key = "A"
	elseif input.KeyCode == Enum.KeyCode.S then key = "S"
	elseif input.KeyCode == Enum.KeyCode.D then key = "D"
	end

	if key and self.dashButtonPressed then
		-- Executar dash imediatamente com a direção
		self:tryDash(key)
	end
end

-- Handle input terminou
function DefenseController:handleInputEnded(input)
	if input.UserInputType ~= Enum.UserInputType.Keyboard then return end

	-- BLOCK (Shift - Soltar)
	if input.KeyCode == self.config.Block.ActivationKey then
		self:stopBlocking()
	end
end

-- Executar Dash
function DefenseController:tryDash(key)
	if not self.canDash or self.isDashing then
		print("Dash: Não disponível")
		return
	end

	-- Verificar stamina
	local staminaValue = self.humanoid:FindFirstChild("Stamina")
	if not staminaValue or staminaValue.Value < self.config.Dash.StaminaCost then
		print("Dash: Stamina insuficiente")
		return
	end

	-- Verificar se está vivo
	if self.humanoid.Health <= 0 then
		return
	end

	local dash = self.loadedDashes[key]
	if not dash then
		warn("Dash não encontrado para tecla: " .. key)
		return
	end

	-- Marcar como dashing
	self.isDashing = true
	self.canDash = false
	self.currentState = self.config.DefenseState.Dashing

	-- Tocar animação
	dash.animation:Play()

	-- Enviar ao servidor
	self.defenseEvent:FireServer("Dash", key)

	print("Dash executado: " .. dash.name)

	-- Aguardar fim da animação
	task.spawn(function()
		dash.animation.Stopped:Wait()
		self.isDashing = false
		self.currentState = self.config.DefenseState.None
	end)

	-- Cooldown
	task.delay(self.config.Dash.Cooldown, function()
		self.canDash = true
		print("Dash: Cooldown resetado")
	end)
end

-- Começar a bloquear
function DefenseController:startBlocking()
	if self.isBlocking then return end

	-- Verificar se está vivo
	if self.humanoid.Health <= 0 then
		return
	end

	self.isBlocking = true
	self.currentState = self.config.DefenseState.Blocking

	-- Enviar ao servidor
	self.defenseEvent:FireServer("BlockStart")

	print("Block ativado")
end

-- Parar de bloquear
function DefenseController:stopBlocking()
	if not self.isBlocking then return end

	self.isBlocking = false
	self.currentState = self.config.DefenseState.None

	-- Enviar ao servidor
	self.defenseEvent:FireServer("BlockEnd")

	print("Block desativado")
end

-- Tentar Parry
function DefenseController:tryParry()
	if not self.canParry then
		print("Parry: Em cooldown")
		return
	end

	-- Verificar stamina
	local staminaValue = self.humanoid:FindFirstChild("Stamina")
	if not staminaValue or staminaValue.Value < self.config.Parry.StaminaCost then
		print("Parry: Stamina insuficiente")
		return
	end

	-- Verificar se está vivo
	if self.humanoid.Health <= 0 then
		return
	end

	self.canParry = false
	self.currentState = self.config.DefenseState.ParryWindow

	-- Enviar ao servidor
	self.defenseEvent:FireServer("Parry")

	print("Parry ativado - Janela de " .. self.config.Parry.WindowDuration .. "s")

	-- Janela de parry
	task.delay(self.config.Parry.WindowDuration, function()
		if self.currentState == self.config.DefenseState.ParryWindow then
			self.currentState = self.config.DefenseState.None
			print("Parry: Janela expirou")
		end
	end)

	-- Cooldown
	task.delay(self.config.Parry.Cooldown, function()
		self.canParry = true
		print("Parry: Cooldown resetado")
	end)
end

-- Obter estado atual
function DefenseController:getState()
	return self.currentState
end

-- Verificar se está defendendo
function DefenseController:isDefending()
	return self.isBlocking or 
		self.isDashing or 
		self.currentState == self.config.DefenseState.ParryWindow
end

-- Limpar
function DefenseController:cleanup()
	self.currentState = self.config.DefenseState.None
	self.isBlocking = false
	self.isDashing = false
	self.canDash = true
	self.canParry = true
	self.dashButtonPressed = false

	print("DefenseController limpo")
end

return DefenseController
