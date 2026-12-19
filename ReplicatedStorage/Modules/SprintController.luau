-- ReplicatedStorage/Modules/SprintController.luau

local SprintController = {}
SprintController.__index = SprintController

function SprintController.new(humanoid, animationManager, soundManager, sprintEvent)
	local self = setmetatable({}, SprintController)

	self.humanoid = humanoid
	self.animationManager = animationManager
	self.soundManager = soundManager
	self.sprintEvent = sprintEvent

	self.isSprinting = false

	self:setupMovementListener()

	return self
end

function SprintController:isCharacterMoving()
	return self.humanoid.MoveDirection.Magnitude > 0
end

function SprintController:tryRun()
	if self.humanoid.Health <= 0 then
		print("Jogador morto, corrida cancelada")
		return false
	end

	local staminaValue = self.humanoid:FindFirstChild("Stamina")
	if not staminaValue then
		warn("Stamina não encontrada!")
		return false
	end

	if self.isSprinting then
		-- Desativar corrida
		self:stopRun()
		return true
	else
		-- Tentar ativar corrida
		if staminaValue.Value < 20 then
			return false
		end

		self.isSprinting = true
		self.sprintEvent:FireServer(true)

		if self:isCharacterMoving() then
			self.animationManager:playTrack("Run")
			self.soundManager:playSound("Run")
		end

		print("Corrida ativada")
		return true
	end
end

function SprintController:stopRun()
	if not self.isSprinting then
		return
	end

	self.isSprinting = false
	self.animationManager:stopTrack("Run")
	self.soundManager:stopSound("Run")
	self.sprintEvent:FireServer(false)

	print("Corrida parada")
end

function SprintController:setupMovementListener()
	self.humanoid:GetPropertyChangedSignal("MoveDirection"):Connect(function()
		if self.isSprinting then
			if self:isCharacterMoving() then
				-- Está se movendo durante sprint
				if not self.animationManager:isPlaying("Run") then
					self.animationManager:playTrack("Run")
					self.soundManager:playSound("Run")
				end
			else
				-- Parou de se mover - desativar sprint
				print("Parou de se mover - desativando sprint")
				self:stopRun()
			end
		end
	end)
end

function SprintController:checkStamina(currentStamina)
	if self.isSprinting and currentStamina < 20 then
		self:stopRun()
	end
end

function SprintController:reset()
	self:stopRun()
	self.isSprinting = false
end

return SprintController
