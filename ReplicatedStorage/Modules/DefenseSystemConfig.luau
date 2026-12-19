-- ReplicatedStorage/Modules/DefenseSystemConfig.luau

local DefenseSystemConfig = {}

-- Configurações de Dash/Esquiva
DefenseSystemConfig.Dash = {
	Enabled = true,

	-- Mecânica
	Speed = 100,
	Duration = 0.25,
	Cooldown = 0.5,
	FlickInterval = 0.3, -- Tempo para duplo clique

	-- I-Frames (Invencibilidade)
	IFramesDuration = 0.3, -- Invencível por 0.3s durante dash

	-- Custos
	StaminaCost = 15,

	-- Direções disponíveis
	Directions = {
		W = {
			animationId = "rbxassetid://114210321244989",
			direction = Vector3.new(0, 0, -1),
			name = "Frente"
		},
		A = {
			animationId = "rbxassetid://112201729432533",
			direction = Vector3.new(-1, 0, 0),
			name = "Esquerda"
		},
		D = {
			animationId = "rbxassetid://131883625044274",
			direction = Vector3.new(1, 0, 0),
			name = "Direita"
		},
		S = {
			animationId = "rbxassetid://114210321244989", -- Mesmo da frente (reverso)
			direction = Vector3.new(0, 0, 1),
			name = "Trás"
		}
	}
}

-- Configurações de Defesa (Block)
DefenseSystemConfig.Block = {
	Enabled = true,

	-- Mecânica
	ActivationKey = Enum.KeyCode.LeftShift, -- Segurar Shift
	DamageReduction = 0.5, -- 50% de redução
	StaminaDrainPerHit = 10, -- Stamina perdida ao bloquear hit

	-- Movimento
	MovementSpeedMultiplier = 0.5, -- 50% da velocidade normal

	-- Visual
	BlockStance = true, -- Mostra stance de defesa
	EffectColor = Color3.fromRGB(100, 150, 255)
}

-- Configurações de Parry
DefenseSystemConfig.Parry = {
	Enabled = true,

	-- Mecânica
	ActivationKey = Enum.KeyCode.Q, -- Pressionar Q
	WindowDuration = 0.2, -- Janela de 0.2s para acertar o timing
	Cooldown = 2, -- 2s de cooldown

	-- Efeitos no atacante
	StunDuration = 1.5, -- Atacante fica atordoado por 1.5s
	DisarmDuration = 1.5, -- Desarmado (sem atacar) por 1.5s

	-- Custos e recompensas
	StaminaCost = 20,
	StaminaRecovery = 30, -- Recupera stamina ao acertar parry

	-- Visual
	SuccessColor = Color3.fromRGB(255, 215, 0), -- Dourado
	FailColor = Color3.fromRGB(255, 50, 50), -- Vermelho
	EffectDuration = 0.3
}

-- Sistema de redução de dano por tipo de defesa
DefenseSystemConfig.DamageReduction = {
	-- Sem defesa
	None = 1.0, -- 100% do dano

	-- Dash (I-Frames)
	Dash = 0.0, -- 0% do dano (invencível)

	-- Block
	Block = 0.5, -- 50% do dano

	-- Parry (timing perfeito)
	Parry = 0.0, -- 0% do dano + contra-ataque

	-- Parry falho
	ParryFail = 1.2 -- 120% do dano (punição por errar)
}

-- Estados de defesa possíveis
DefenseSystemConfig.DefenseState = {
	None = "None",
	Dashing = "Dashing",
	Blocking = "Blocking",
	ParryWindow = "ParryWindow",
	ParrySuccess = "ParrySuccess",
	ParryFail = "ParryFail",
	Stunned = "Stunned"
}

return DefenseSystemConfig
