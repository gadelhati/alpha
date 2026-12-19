-- ServerScriptService/Modules/FireballConfig.server.luau

local FireballConfig = {}

-- Configurações da Fireball
FireballConfig.Fireball = {
	-- Dano
	MinDamage = 30,
	MaxDamage = 50,

	-- Física
	Speed = 100,
	Lifetime = 1.5, -- Segundos antes de destruir

	-- Custos
	ManaCost = 20,
	Cooldown = 1.5, -- Segundos entre lançamentos

	-- Visual
	FireballSize = Vector3.new(2, 2, 2),
	FireballColor = Color3.fromRGB(255, 100, 0),
	TrailEnabled = true,

	-- Sons
	ThrowSoundId = "rbxassetid://116304548955191", -- YOUR_THROW_SOUND
	HitSoundId = "rbxassetid://116304548955191", -- YOUR_HIT_SOUND
	CatchSoundId = "rbxassetid://116304548955191", -- YOUR_CATCH_SOUND

	-- Animação
	AnimationId = "rbxassetid://2515090838",

	-- Tecla de ativação
	ActivationKey = Enum.KeyCode.F,

	-- XP ao acertar
	XPReward = 15
}

return FireballConfig
