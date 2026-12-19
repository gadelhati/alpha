-- ReplicatedStorage/Modules/ConfigModule.luau

local ConfigModule = {}

-- IDs de Assets (Animações e Sons)
ConfigModule.AssetIds = {
	Sounds = {
		Punch = "rbxassetid://76982597472712",
		Run = "rbxassetid://92938939400670"
	},
	Animations = {
		PunchL = "rbxassetid://95636977944297",
		PunchR = "rbxassetid://138971230416634",
		KickL = "rbxassetid://100208056502677",
		StrongPunch = "rbxassetid://115298741511748",
		Run = "rbxassetid://108797178552016",
		Dab = "rbxassetid://78363295843908",
		Hype = "rbxassetid://137854896296291"
	},
	Images = {
		Attack = "rbxassetid://91491122820892",
		Run = "rbxassetid://110065039106838"
	}
}

-- Configurações de Ataques
ConfigModule.AttackConfigs = {
	{
		type = "PunchL",
		limb = "LeftHand",
		threshold = 30,
		color = Color3.fromRGB(100, 100, 100),
		image = "rbxassetid://91491122820892"
	},
	{
		type = "PunchR",
		limb = "RightHand",
		threshold = 50,
		color = Color3.fromRGB(100, 100, 100),
		image = "rbxassetid://91491122820892"
	},
	{
		type = "KickL",
		limb = "LeftFoot",
		threshold = 70,
		color = Color3.fromRGB(100, 100, 100),
		image = "rbxassetid://91491122820892"
	},
	{
		type = "StrongPunch",
		limb = "RightHand",
		threshold = 80,
		color = Color3.fromRGB(100, 100, 100),
		image = "rbxassetid://91491122820892"
	}
}

-- Configurações de Ações Laterais
ConfigModule.SideDiamondConfigs = {
	{
		type = "Run",
		threshold = 20,
		color = Color3.fromRGB(255, 165, 0),
		image = "rbxassetid://110065039106838"
	},
	{
		type = "Dab",
		threshold = 10,
		color = Color3.fromRGB(255, 105, 180),
		image = "rbxassetid://91491122820892"
	},
	{
		type = "Hype",
		threshold = 10,
		color = Color3.fromRGB(75, 0, 130),
		image = "rbxassetid://91491122820892"
	}
}

-- Configurações de Gameplay
ConfigModule.GameplaySettings = {
	StaminaRegenRate = 5,
	DiamondSize = 45,
	SmallDiamondSize = 25,
	Padding = 5
}

-- Configurações de Combo
ConfigModule.Combo = {
	Enabled = true,
	TimeoutDuration = 3, -- Segundos até resetar combo
	ShowUI = true,
	UIPosition = UDim2.new(0.5, 0, 0.15, 0), -- Centro-superior

	-- Cores da UI
	Colors = {
		Background = Color3.fromRGB(20, 20, 20),
		BackgroundAlpha = 0.7,
		HitsText = Color3.fromRGB(255, 200, 50),
		DamageText = Color3.fromRGB(255, 100, 100),
		BarFull = Color3.fromRGB(255, 200, 50),
		BarEmpty = Color3.fromRGB(60, 60, 60)
	},

	-- Animação
	PopAnimation = true,
	PopScale = 1.2,
	PopDuration = 0.1
}

-- Configurações de Double Jump
ConfigModule.DoubleJump = {
	Enabled = true,
	AnimationId = "rbxassetid://114210321244989",
	Cooldown = 0.2, -- Tempo entre tentativas de pulo
	StaminaCost = 15, -- Custo de stamina (0 para desabilitar)
	DelayAfterFirstJump = 0.1, -- Tempo de espera após primeiro pulo para permitir double jump
	AllowDuringFall = true -- Permite double jump no início da queda (após subida)
}

-- Configurações de Fireball
ConfigModule.Fireball = {
	Enabled = true,
	ManaCost = 20,
	Cooldown = 1.5,
	ActivationKey = Enum.KeyCode.F,
	AnimationId = "rbxassetid://95636977944297",
	CatchSoundId = "rbxassetid://116304548955191", -- Substitua pelo ID do seu som
	ThrowSoundId = "rbxassetid://116304548955191", -- Substitua pelo ID do seu som
	HitSoundId = "rbxassetid://116304548955191" -- Substitua pelo ID do seu som
}

-- Configurações de UI
ConfigModule.UISettings = {
	Colors = {
		Level = Color3.fromRGB(128, 128, 128),
		LevelFill = Color3.fromRGB(255, 255, 255),
		Health = Color3.fromRGB(255, 50, 50),
		HealthFill = Color3.fromRGB(100, 255, 100),
		Mana = Color3.fromRGB(50, 50, 255),
		ManaFill = Color3.fromRGB(100, 100, 255),
		Stamina = Color3.fromRGB(128, 128, 128),
		StaminaFill = Color3.fromRGB(255, 100, 100),
		Text = Color3.fromRGB(255, 255, 255)
	},
	Positions = {
		MainFrame = UDim2.new(0, 10, 0, 10),
		StaminaFrame = UDim2.new(1, -220, 0, 100),
		RightDiamondsFrame = UDim2.new(1, -60, 0.5, -100)
	}
}

return ConfigModule
