-- ReplicatedStorage/Modules/FireballController.luau

local UserInputService = game:GetService("UserInputService")

local FireballController = {}
FireballController.__index = FireballController

function FireballController.new(player, humanoid, animationManager, fireballEvent, config)
	local self = setmetatable({}, FireballController)

	self.player = player
	self.humanoid = humanoid
	self.animationManager = animationManager
	self.fireballEvent = fireballEvent
	self.config = config

	-- Estado
	self.canCast = true
	self.isCasting = false

	-- Carregar animação
	self:loadAnimation()

	-- Configurar input
	self:setupInput()

	-- Tocar som de equipar
	self:playCatchSound()

	print("FireballController inicializado")

	return self
end

-- Carregar animação de fireball
function FireballController:loadAnimation()
	local animation = Instance.new("Animation")
	animation.AnimationId = self.config.Fireball.AnimationId

	local animator = self.humanoid:FindFirstChild("Animator")
	if animator then
		self.fireballTrack = animator:LoadAnimation(animation)
		print("Animação de Fireball carregada")
	else
		warn("Animator não encontrado para Fireball")
	end
end

-- Tocar som de equipar
function FireballController:playCatchSound()
	local catchSound = Instance.new("Sound")
	catchSound.SoundId = self.config.Fireball.CatchSoundId
	catchSound.Parent = self.humanoid.Parent
	catchSound:Play()

	game:GetService("Debris"):AddItem(catchSound, 2)
end

-- Configurar input
function FireballController:setupInput()
	self.inputConnection = UserInputService.InputBegan:Connect(function(input, isTyping)
		if isTyping then return end

		if input.KeyCode == self.config.Fireball.ActivationKey then
			self:tryFireball()
		end
	end)
end

-- Tentar lançar fireball
function FireballController:tryFireball()
	if not self.canCast or self.isCasting then
		print("Fireball: Não pode lançar (cooldown ou já lançando)")
		return
	end

	-- Verificar se está vivo
	if self.humanoid.Health <= 0 then
		print("Fireball: Jogador morto")
		return
	end

	-- Verificar mana
	local manaValue = self.humanoid:FindFirstChild("Mana")
	if not manaValue or manaValue.Value < self.config.Fireball.ManaCost then
		print("Fireball: Mana insuficiente")
		return
	end

	-- Obter posição do mouse
	local mouse = self.player:GetMouse()
	local mousePosition = mouse.Hit.Position

	-- Marcar como lançando
	self.isCasting = true
	self.canCast = false

	-- Tocar animação
	if self.fireballTrack then
		self.fireballTrack:Play()
	end

	-- Enviar ao servidor
	self.fireballEvent:FireServer(mousePosition)

	print("Fireball lançada!")

	-- Aguardar animação terminar
	if self.fireballTrack then
		self.fireballTrack.Stopped:Wait()
	else
		task.wait(0.5)
	end

	self.isCasting = false

	-- Aplicar cooldown
	task.delay(self.config.Fireball.Cooldown, function()
		self.canCast = true
		print("Fireball: Cooldown resetado")
	end)
end

-- Limpar
function FireballController:cleanup()
	if self.inputConnection then
		self.inputConnection:Disconnect()
	end

	if self.fireballTrack then
		self.fireballTrack:Stop()
	end

	print("FireballController limpo")
end

return FireballController
