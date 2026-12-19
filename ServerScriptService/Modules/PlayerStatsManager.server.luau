-- ServerScriptService/Modules/PlayerStatsManager.server.luau

local ServerConfig = require(script.Parent.ServerConfig)
local PlayerDataManager = require(script.Parent.PlayerDataManager)

local PlayerStatsManager = {}
PlayerStatsManager.__index = PlayerStatsManager

-- Tabela para rastrear jogadores correndo
local sprintingPlayers = {}

function PlayerStatsManager.new(player, character)
	local self = setmetatable({}, PlayerStatsManager)

	self.player = player
	self.character = character
	self.humanoid = character:WaitForChild("Humanoid")
	self.playerData = PlayerDataManager.GetPlayerData(player)

	self:initializeStats()
	self:startRegeneration()

	return self
end

-- Inicializar atributos do personagem
function PlayerStatsManager:initializeStats()
	local level = self.playerData:GetLevel()
	local config = ServerConfig.PlayerStats

	-- Configurar movimento
	local rootPart = self.character:WaitForChild("HumanoidRootPart")
	rootPart.Anchored = false
	self.humanoid.PlatformStand = false

	-- NOVO: Desabilitar consumo de stamina do pulo padrão do Roblox
	self.humanoid.UseJumpPower = true  -- Usar JumpPower em vez de JumpHeight
	-- Nota: Isso previne o consumo automático de stamina pelo Roblox

	-- Configurar vida
	self.humanoid.MaxHealth = config.BaseHealth + (level * config.HealthPerLevel)
	self.humanoid.Health = self.humanoid.MaxHealth

	-- Criar Stamina
	self.staminaValue = Instance.new("NumberValue")
	self.staminaValue.Name = "Stamina"
	self.staminaValue.Value = config.BaseStamina + (level * config.StaminaPerLevel)
	self.staminaValue.Parent = self.humanoid

	-- Criar Mana
	self.manaValue = Instance.new("NumberValue")
	self.manaValue.Name = "Mana"
	self.manaValue.Value = config.BaseMana + (level * config.ManaPerLevel)
	self.manaValue.Parent = self.humanoid

	-- Conectar mudança de nível para atualizar stats
	self.playerData.levelValue.Changed:Connect(function()
		self:updateStatsOnLevelUp()
	end)

	print("Stats inicializados para " .. self.player.Name)
end

-- Atualizar stats quando subir de nível
function PlayerStatsManager:updateStatsOnLevelUp()
	local level = self.playerData:GetLevel()
	local config = ServerConfig.PlayerStats

	-- Atualizar vida máxima
	local oldMaxHealth = self.humanoid.MaxHealth
	self.humanoid.MaxHealth = config.BaseHealth + (level * config.HealthPerLevel)

	-- Curar proporcionalmente
	local healthPercent = self.humanoid.Health / oldMaxHealth
	self.humanoid.Health = self.humanoid.MaxHealth * healthPercent

	-- Atualizar e restaurar stamina e mana
	local maxStamina = config.BaseStamina + (level * config.StaminaPerLevel)
	local maxMana = config.BaseMana + (level * config.ManaPerLevel)

	self.staminaValue.Value = maxStamina
	self.manaValue.Value = maxMana

	print(self.player.Name .. " teve seus atributos atualizados (Nível " .. level .. ")")
end

-- Iniciar regeneração de stamina e mana
function PlayerStatsManager:startRegeneration()
	self.regenTask = task.spawn(function()
		local config = ServerConfig.PlayerStats

		while self.character and self.character.Parent do
			task.wait(config.RegenInterval)

			if not self.humanoid or self.humanoid.Health <= 0 then
				continue
			end

			local level = self.playerData:GetLevel()
			local maxStamina = config.BaseStamina + (level * config.StaminaPerLevel)
			local maxMana = config.BaseMana + (level * config.ManaPerLevel)

			-- Regenerar stamina (não regenera APENAS durante sprint E andando)
			local isSprinting = self:IsSprinting()
			local isMoving = self.humanoid.MoveDirection.Magnitude > 0

			-- Só bloqueia regeneração se está CORRENDO E ANDANDO
			if not (isSprinting and isMoving) then
				if self.staminaValue.Value < maxStamina then
					self.staminaValue.Value = math.min(
						self.staminaValue.Value + config.StaminaRegenRate,
						maxStamina
					)
				end
			end

			-- Regenerar mana (sempre)
			if self.manaValue.Value < maxMana then
				self.manaValue.Value = math.min(
					self.manaValue.Value + config.ManaRegenRate,
					maxMana
				)
			end
		end
	end)
end

-- Consumir stamina
function PlayerStatsManager:ConsumeStamina(amount)
	if not self.staminaValue then
		return false
	end

	if self.staminaValue.Value >= amount then
		self.staminaValue.Value = math.max(self.staminaValue.Value - amount, 0)
		return true
	end

	return false
end

-- Consumir mana
function PlayerStatsManager:ConsumeMana(amount)
	if not self.manaValue then
		return false
	end

	if self.manaValue.Value >= amount then
		self.manaValue.Value = math.max(self.manaValue.Value - amount, 0)
		return true
	end

	return false
end

-- Verificar se tem stamina suficiente
function PlayerStatsManager:HasStamina(amount)
	return self.staminaValue and self.staminaValue.Value >= amount
end

-- Verificar se está vivo
function PlayerStatsManager:IsAlive()
	return self.humanoid and self.humanoid.Health > 0
end

-- Gerenciar estado de sprint
function PlayerStatsManager:SetSprinting(isSprinting)
	sprintingPlayers[self.player.UserId] = isSprinting
end

function PlayerStatsManager:IsSprinting()
	return sprintingPlayers[self.player.UserId] or false
end

-- Limpar ao destruir
function PlayerStatsManager:Cleanup()
	if self.regenTask then
		task.cancel(self.regenTask)
	end
	sprintingPlayers[self.player.UserId] = nil
end

return PlayerStatsManager
