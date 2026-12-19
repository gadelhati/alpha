-- ReplicatedStorage/Modules/MartialArtsConfig.luau

local MartialArtsConfig = {}

-- Definição das Artes Marciais/Estilos
MartialArtsConfig.Styles = {
	-- ESTILO BÁSICO (sem Tool equipada)
	Basic = {
		Name = "Combate Básico",
		Description = "Golpes básicos de mão",
		Attacks = {
			{
				type = "PunchL",
				name = "Soco Esquerdo",
				limb = "LeftHand",
				threshold = 30,
				color = Color3.fromRGB(100, 100, 100),
				image = "rbxassetid://91491122820892",
				animationId = "rbxassetid://95636977944297",
				staminaCost = 10
			},
			{
				type = "PunchR",
				name = "Soco Direito",
				limb = "RightHand",
				threshold = 50,
				color = Color3.fromRGB(100, 100, 100),
				image = "rbxassetid://91491122820892",
				animationId = "rbxassetid://138971230416634",
				staminaCost = 10
			},
			{
				type = "KickL",
				name = "Chute",
				limb = "LeftFoot",
				threshold = 70,
				color = Color3.fromRGB(100, 100, 100),
				image = "rbxassetid://91491122820892",
				animationId = "rbxassetid://100208056502677",
				staminaCost = 15
			},
			{
				type = "StrongPunch",
				name = "Soco Forte",
				limb = "RightHand",
				threshold = 80,
				color = Color3.fromRGB(100, 100, 100),
				image = "rbxassetid://91491122820892",
				animationId = "rbxassetid://115298741511748",
				staminaCost = 20
			}
		}
	},

	-- KARATE (Tool: "Karate")
	Karate = {
		Name = "Karate",
		Description = "Arte marcial japonesa focada em precisão",
		ToolName = "Karate", -- Nome da Tool que ativa este estilo
		Color = Color3.fromRGB(255, 200, 100), -- Cor temática
		Attacks = {
			{
				type = "KarateChop",
				name = "Golpe de Mão",
				limb = "RightHand",
				threshold = 25,
				color = Color3.fromRGB(255, 200, 100),
				image = "rbxassetid://91491122820892",
				animationId = "rbxassetid://95636977944297",
				staminaCost = 8
			},
			{
				type = "FrontKick",
				name = "Mae Geri",
				limb = "RightFoot",
				threshold = 40,
				color = Color3.fromRGB(255, 200, 100),
				image = "rbxassetid://91491122820892",
				animationId = "rbxassetid://100208056502677",
				staminaCost = 12
			},
			{
				type = "RoundKick",
				name = "Mawashi Geri",
				limb = "RightFoot",
				threshold = 60,
				color = Color3.fromRGB(255, 200, 100),
				image = "rbxassetid://91491122820892",
				animationId = "rbxassetid://100208056502677",
				staminaCost = 15
			},
			{
				type = "ElbowStrike",
				name = "Empi",
				limb = "RightHand",
				threshold = 75,
				color = Color3.fromRGB(255, 200, 100),
				image = "rbxassetid://91491122820892",
				animationId = "rbxassetid://115298741511748",
				staminaCost = 18
			}
		}
	},

	-- MUAY THAI (Tool: "MuayThai")
	MuayThai = {
		Name = "Muay Thai",
		Description = "Arte das oito armas - socos, chutes, joelhos e cotovelos",
		ToolName = "MuayThai",
		Color = Color3.fromRGB(255, 50, 50),
		Attacks = {
			{
				type = "Jab",
				name = "Jab Rápido",
				limb = "LeftHand",
				threshold = 20,
				color = Color3.fromRGB(255, 50, 50),
				image = "rbxassetid://91491122820892",
				animationId = "rbxassetid://95636977944297",
				staminaCost = 7
			},
			{
				type = "ThaiKick",
				name = "Low Kick",
				limb = "RightFoot",
				threshold = 35,
				color = Color3.fromRGB(255, 50, 50),
				image = "rbxassetid://91491122820892",
				animationId = "rbxassetid://100208056502677",
				staminaCost = 10
			},
			{
				type = "KneeStrike",
				name = "Joelhada",
				limb = "RightFoot",
				threshold = 55,
				color = Color3.fromRGB(255, 50, 50),
				image = "rbxassetid://91491122820892",
				animationId = "rbxassetid://100208056502677",
				staminaCost = 13
			},
			{
				type = "ElbowCombo",
				name = "Combo de Cotovelo",
				limb = "RightHand",
				threshold = 70,
				color = Color3.fromRGB(255, 50, 50),
				image = "rbxassetid://91491122820892",
				animationId = "rbxassetid://115298741511748",
				staminaCost = 16
			}
		}
	},

	-- KUNG FU (Tool: "KungFu")
	KungFu = {
		Name = "Kung Fu",
		Description = "Arte marcial chinesa com movimentos fluidos",
		ToolName = "KungFu",
		Color = Color3.fromRGB(255, 215, 0),
		Attacks = {
			{
				type = "TigerClaw",
				name = "Garra do Tigre",
				limb = "RightHand",
				threshold = 30,
				color = Color3.fromRGB(255, 215, 0),
				image = "rbxassetid://91491122820892",
				animationId = "rbxassetid://95636977944297",
				staminaCost = 10
			},
			{
				type = "CraneKick",
				name = "Chute do Grou",
				limb = "RightFoot",
				threshold = 45,
				color = Color3.fromRGB(255, 215, 0),
				image = "rbxassetid://91491122820892",
				animationId = "rbxassetid://100208056502677",
				staminaCost = 12
			},
			{
				type = "DragonStrike",
				name = "Golpe do Dragão",
				limb = "RightHand",
				threshold = 65,
				color = Color3.fromRGB(255, 215, 0),
				image = "rbxassetid://91491122820892",
				animationId = "rbxassetid://138971230416634",
				staminaCost = 15
			},
			{
				type = "SnakeStyle",
				name = "Estilo da Serpente",
				limb = "RightHand",
				threshold = 80,
				color = Color3.fromRGB(255, 215, 0),
				image = "rbxassetid://91491122820892",
				animationId = "rbxassetid://115298741511748",
				staminaCost = 20
			}
		}
	},

	-- TAEKWONDO (Tool: "Taekwondo")
	Taekwondo = {
		Name = "Taekwondo",
		Description = "Arte coreana focada em chutes acrobáticos",
		ToolName = "Taekwondo",
		Color = Color3.fromRGB(100, 150, 255),
		Attacks = {
			{
				type = "AxeKick",
				name = "Chute Machado",
				limb = "RightFoot",
				threshold = 35,
				color = Color3.fromRGB(100, 150, 255),
				image = "rbxassetid://91491122820892",
				animationId = "rbxassetid://100208056502677",
				staminaCost = 11
			},
			{
				type = "SpinKick",
				name = "Chute Giratório",
				limb = "LeftFoot",
				threshold = 50,
				color = Color3.fromRGB(100, 150, 255),
				image = "rbxassetid://91491122820892",
				animationId = "rbxassetid://100208056502677",
				staminaCost = 14
			},
			{
				type = "JumpKick",
				name = "Chute Voador",
				limb = "RightFoot",
				threshold = 70,
				color = Color3.fromRGB(100, 150, 255),
				image = "rbxassetid://91491122820892",
				animationId = "rbxassetid://100208056502677",
				staminaCost = 17
			},
			{
				type = "TornadoKick",
				name = "Chute Tornado",
				limb = "RightFoot",
				threshold = 85,
				color = Color3.fromRGB(100, 150, 255),
				image = "rbxassetid://91491122820892",
				animationId = "rbxassetid://100208056502677",
				staminaCost = 22
			}
		}
	}
}

-- Função helper para obter estilo por nome da Tool
function MartialArtsConfig.GetStyleByToolName(toolName)
	if not toolName then
		return MartialArtsConfig.Styles.Basic
	end

	for styleName, styleData in pairs(MartialArtsConfig.Styles) do
		if styleData.ToolName == toolName then
			return styleData
		end
	end

	return MartialArtsConfig.Styles.Basic
end

-- Função helper para obter todos os nomes de Tools
function MartialArtsConfig.GetAllToolNames()
	local toolNames = {}
	for styleName, styleData in pairs(MartialArtsConfig.Styles) do
		if styleData.ToolName then
			table.insert(toolNames, styleData.ToolName)
		end
	end
	return toolNames
end

return MartialArtsConfig
