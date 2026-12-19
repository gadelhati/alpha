-- ServerScriptService/Modules/ServerConfig.server.luau

local ServerConfig = {}

-- Configurações de Combate
ServerConfig.Combat = {
	Cooldown = 0.5, -- Tempo entre ataques (segundos)
	MinDamage = 20,
	MaxDamage = 35,
	HitboxDuration = 1, -- Duração da hitbox ativa
	XPPerHit = 10, -- XP ganho por acerto

	-- Custos de stamina por tipo de ataque
	StaminaCosts = {
		PunchL = 10,
		PunchR = 10,
		UpperCut = 15,
		KickL = 15,
		StrongPunch = 20
	}
}

-- Configurações de Movimento
ServerConfig.Movement = {
	BaseSpeed = 16,
	SprintSpeed = 35,
	SprintSpeedPerLevel = 2, -- Velocidade adicional por nível
	SprintStaminaCost = 20, -- Stamina mínima para começar sprint
	SprintStaminaDrain = 5 -- Stamina consumida por segundo ao correr
}

-- Configurações de Atributos do Jogador
ServerConfig.PlayerStats = {
	BaseHealth = 100,
	BaseStamina = 100,
	BaseMana = 100,

	HealthPerLevel = 10,
	StaminaPerLevel = 10,
	ManaPerLevel = 10,

	StaminaRegenRate = 5, -- Por segundo
	ManaRegenRate = 3, -- Por segundo
	RegenInterval = 1 -- Intervalo de regeneração (segundos)
}

-- Configurações de Nível
ServerConfig.Leveling = {
	XPPerLevel = 100, -- XP necessário por nível (multiplicado pelo nível)
	XPFormula = function(level)
		return level * 100
	end
}

-- Configurações de DataStore
ServerConfig.DataStore = {
	Name = "PlayerLevelData",
	AutoSaveInterval = 300, -- Auto-save a cada 5 minutos
	RetryAttempts = 3,
	RetryDelay = 1
}

return ServerConfig
