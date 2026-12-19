-- ReplicatedStorage/Modules/CombatController.luau

local CombatController = {}
CombatController.__index = CombatController

function CombatController.new(humanoid, animationManager, soundManager, combatEvent)
	local self = setmetatable({}, CombatController)

	self.humanoid = humanoid
	self.animationManager = animationManager
	self.soundManager = soundManager
	self.combatEvent = combatEvent

	self.isPunching = false
	self.isKicking = false

	return self
end

function CombatController:tryAttack(attackType, limb, staminaThreshold)
	print("tryAttack chamado com attackType: " .. tostring(attackType))

	local staminaValue = self.humanoid:FindFirstChild("Stamina")
	if not staminaValue then
		warn("Stamina não encontrada!")
		return false
	end

	-- Verificar se está vivo
	if self.humanoid.Health <= 0 then
		print("Jogador morto, ataque cancelado")
		return false
	end

	-- Verificar se já está atacando
	if (attackType == "KickL" and self.isKicking) or (attackType ~= "KickL" and self.isPunching) then
		print("Já está atacando, ataque cancelado")
		return false
	end

	-- Verificar stamina
	if staminaValue.Value < staminaThreshold then
		return false
	end

	-- Verificar se animação existe
	if not self.animationManager:getTrack(attackType) then
		warn("Erro: Animação para " .. tostring(attackType) .. " não encontrada!")
		return false
	end

	-- Marcar estado de ataque
	if attackType == "KickL" then
		self.isKicking = true
	else
		self.isPunching = true
	end

	-- Executar ataque
	print("Tocando animação: " .. attackType)
	self.animationManager:playTrack(attackType)
	self.soundManager:playSound("Punch")
	self.combatEvent:FireServer(attackType, limb)

	-- Aguardar fim da animação
	self.animationManager:waitForTrackEnd(attackType)

	-- Resetar estado
	if attackType == "KickL" then
		self.isKicking = false
	else
		self.isPunching = false
	end

	return true
end

function CombatController:tryDance(danceType)
	if self.humanoid.Health <= 0 then
		print("Jogador morto, dança cancelada")
		return false
	end

	local staminaValue = self.humanoid:FindFirstChild("Stamina")
	if not staminaValue or staminaValue.Value < 10 then
		return false
	end

	return self.animationManager:playTrack(danceType)
end

function CombatController:reset()
	self.isPunching = false
	self.isKicking = false
end

return CombatController
