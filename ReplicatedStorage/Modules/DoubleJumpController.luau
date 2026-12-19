-- ReplicatedStorage/Modules/DoubleJumpController.luau

local UserInputService = game:GetService("UserInputService")

local DoubleJumpController = {}
DoubleJumpController.__index = DoubleJumpController

function DoubleJumpController.new(humanoid, animationManager, config)
	local self = setmetatable({}, DoubleJumpController)

	self.humanoid = humanoid
	self.animationManager = animationManager
	self.config = config

	-- Estados do double jump
	self.doubleJumpReady = true
	self.canDoubleJump = false
	self.didDoubleJump = false

	-- Carregar animação
	self:loadAnimation()

	-- Conectar eventos
	self:setupListeners()

	print("DoubleJumpController inicializado")

	return self
end

-- Carregar animação de double jump
function DoubleJumpController:loadAnimation()
	if not self.config.DoubleJump.Enabled then
		return
	end

	local animation = Instance.new("Animation")
	animation.AnimationId = self.config.DoubleJump.AnimationId

	local animator = self.humanoid:FindFirstChild("Animator")
	if animator then
		self.doubleJumpTrack = animator:LoadAnimation(animation)
		print("Animação de Double Jump carregada")
	else
		warn("Animator não encontrado para Double Jump")
	end
end

-- Configurar listeners de eventos
function DoubleJumpController:setupListeners()
	-- Listener de mudança de estado do humanoid
	self.stateConnection = self.humanoid.StateChanged:Connect(function(_, newState)
		self:onStateChanged(newState)
	end)

	-- Listener de pulo (JumpRequest) - só processa se pode fazer double jump
	self.jumpConnection = UserInputService.JumpRequest:Connect(function()
		print("🎮 JumpRequest detectado - canDoubleJump: " .. tostring(self.canDoubleJump))
		if self.canDoubleJump then
			print("✅ Tentando double jump...")
			self:tryDoubleJump()
		else
			print("⛔ Double jump não disponível")
		end
	end)
end

-- Tentar executar double jump
function DoubleJumpController:tryDoubleJump()
	print("=== tryDoubleJump chamado ===")
	print("  - Enabled: " .. tostring(self.config.DoubleJump.Enabled))
	print("  - doubleJumpReady: " .. tostring(self.doubleJumpReady))
	print("  - canDoubleJump: " .. tostring(self.canDoubleJump))
	print("  - didDoubleJump: " .. tostring(self.didDoubleJump))
	print("  - Estado atual: " .. tostring(self.humanoid:GetState()))

	if not self.config.DoubleJump.Enabled then
		print("  → Double Jump desabilitado no config")
		return false
	end

	if not self.doubleJumpReady then
		print("  → Cooldown ativo")
		return false
	end

	-- Verificar se pode fazer double jump
	if not self.canDoubleJump or self.didDoubleJump then
		print("  → Não pode fazer double jump (canDoubleJump: " .. tostring(self.canDoubleJump) .. ", didDoubleJump: " .. tostring(self.didDoubleJump) .. ")")
		return false
	end

	-- Verificar se está vivo
	if self.humanoid.Health <= 0 then
		print("  → Jogador morto")
		return false
	end

	-- Verificar stamina (se configurado)
	local staminaCost = self.config.DoubleJump.StaminaCost
	if staminaCost > 0 then
		local staminaValue = self.humanoid:FindFirstChild("Stamina")
		if not staminaValue or staminaValue.Value < staminaCost then
			print("  → Stamina insuficiente (" .. (staminaValue and staminaValue.Value or 0) .. "/" .. staminaCost .. ")")
			return false
		end

		-- Consumir stamina
		staminaValue.Value = math.max(staminaValue.Value - staminaCost, 0)
		print("  → Stamina consumida: " .. staminaCost)
	end

	-- Executar double jump
	self:executeDoubleJump()

	return true
end

-- Executar o double jump
function DoubleJumpController:executeDoubleJump()
	-- Garantir que só executa uma vez
	if self.didDoubleJump then
		print("Double Jump: Já foi usado neste pulo")
		return
	end

	self.doubleJumpReady = false
	self.didDoubleJump = true
	self.canDoubleJump = false -- IMPORTANTE: Desabilitar IMEDIATAMENTE

	print("⚠️ Double Jump USADO - Flags atualizadas:")
	print("  - didDoubleJump: " .. tostring(self.didDoubleJump))
	print("  - canDoubleJump: " .. tostring(self.canDoubleJump))

	-- Mudar estado para pulo
	self.humanoid:ChangeState(Enum.HumanoidStateType.Jumping)

	-- Tocar animação
	if self.doubleJumpTrack then
		self.doubleJumpTrack:Play()
	end

	print("✨ Double Jump executado!")

	-- Aplicar cooldown
	task.delay(self.config.DoubleJump.Cooldown, function()
		self.doubleJumpReady = true
		print("⏰ Cooldown do Double Jump resetado (mas didDoubleJump ainda true até aterrissar)")
	end)
end

-- Gerenciar mudanças de estado do humanoid
function DoubleJumpController:onStateChanged(newState)
	print("🔄 Estado mudou para: " .. tostring(newState) .. " | didDoubleJump: " .. tostring(self.didDoubleJump))

	if newState == Enum.HumanoidStateType.Landed then
		-- Aterrissou - resetar double jump
		self.canDoubleJump = false
		self.didDoubleJump = false
		print("🏁 Double Jump: Estado resetado (aterrissou)")
		print("  - canDoubleJump: false")
		print("  - didDoubleJump: false")

	elseif newState == Enum.HumanoidStateType.Jumping then
		-- Começou a pular

		-- Se didDoubleJump ainda for true, significa que é o double jump sendo executado
		if self.didDoubleJump then
			print("🔁 Double Jump sendo executado (ignora)")
			return
		end

		-- É um NOVO pulo do chão - resetar flags
		self.canDoubleJump = false
		self.didDoubleJump = false
		print("🚀 Double Jump: Primeiro pulo iniciado")

		-- Aguardar um período para permitir double jump
		local delay = self.config.DoubleJump.DelayAfterFirstJump or 0.1
		task.delay(delay, function()
			-- Só habilita se ainda não usou
			if not self.didDoubleJump then
				local currentState = self.humanoid:GetState()

				-- Permite tanto em Jumping quanto em Freefall inicial
				if currentState == Enum.HumanoidStateType.Jumping or 
					currentState == Enum.HumanoidStateType.Freefall then
					self.canDoubleJump = true
					print("✅ Double Jump: Disponível (Estado: " .. tostring(currentState) .. ")")
				else
					print("❌ Double Jump: Estado inválido - " .. tostring(currentState))
				end
			else
				print("⛔ Double Jump: Já foi usado neste ciclo")
			end
		end)

	elseif newState == Enum.HumanoidStateType.Freefall then
		-- Está caindo - NÃO permitir se já usou
		if self.didDoubleJump then
			self.canDoubleJump = false
			print("⛔ Double Jump: Já foi usado - desabilitado na queda")
		elseif self.canDoubleJump then
			print("⏳ Double Jump: Mantido disponível durante queda inicial")
		end
	end
end

-- Resetar estados
function DoubleJumpController:reset()
	self.doubleJumpReady = true
	self.canDoubleJump = false
	self.didDoubleJump = false
end

-- Habilitar/Desabilitar double jump
function DoubleJumpController:setEnabled(enabled)
	self.config.DoubleJump.Enabled = enabled

	if not enabled then
		self:reset()
	end
end

-- Limpar conexões ao destruir
function DoubleJumpController:cleanup()
	if self.jumpConnection then
		self.jumpConnection:Disconnect()
		self.jumpConnection = nil
	end

	if self.stateConnection then
		self.stateConnection:Disconnect()
		self.stateConnection = nil
	end

	if self.doubleJumpTrack then
		self.doubleJumpTrack:Stop()
		self.doubleJumpTrack = nil
	end

	print("DoubleJumpController limpo")
end

return DoubleJumpController
