-- ServerScriptService/Modules/CreateMartialArtsTools.server.luau
-- Script para criar as Tools de Artes Marciais (rode uma vez para criar as tools)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Função para criar uma Tool de Arte Marcial
local function createMartialArtTool(name, description, color)
	local tool = Instance.new("Tool")
	tool.Name = name
	tool.RequiresHandle = true
	tool.CanBeDropped = true
	tool.Grip = CFrame.new(0, -0.5, 0) * CFrame.Angles(0, 0, 0)

	-- Criar Handle (necessário para Tool funcionar)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.3, 1.5, 0.3)
	handle.Material = Enum.Material.Neon
	handle.Color = color
	handle.CanCollide = false
	handle.Parent = tool

	-- Adicionar luz
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = 1
	light.Range = 8
	light.Parent = handle

	-- Adicionar efeito visual (opcional)
	local attachment = Instance.new("Attachment")
	attachment.Parent = handle

	local particles = Instance.new("ParticleEmitter")
	particles.Color = ColorSequence.new(color)
	particles.Size = NumberSequence.new(0.5, 0)
	particles.Transparency = NumberSequence.new(0.5, 1)
	particles.Lifetime = NumberRange.new(0.5, 1)
	particles.Rate = 20
	particles.Speed = NumberRange.new(2, 4)
	particles.Parent = attachment

	return tool
end

-- Criar as Tools e colocá-las no ReplicatedStorage
print("🥋 Criando Tools de Artes Marciais...")

local toolsFolder = Instance.new("Folder")
toolsFolder.Name = "MartialArtsTools"
toolsFolder.Parent = ReplicatedStorage

-- Karate (Amarelo/Dourado)
local karateTool = createMartialArtTool(
	"Karate",
	"Arte marcial japonesa focada em precisão",
	Color3.fromRGB(255, 200, 100)
)
karateTool.Parent = toolsFolder

-- Muay Thai (Vermelho)
local muayThaiTool = createMartialArtTool(
	"MuayThai",
	"Arte das oito armas",
	Color3.fromRGB(255, 50, 50)
)
muayThaiTool.Parent = toolsFolder

-- Kung Fu (Dourado brilhante)
local kungFuTool = createMartialArtTool(
	"KungFu",
	"Arte marcial chinesa com movimentos fluidos",
	Color3.fromRGB(255, 215, 0)
)
kungFuTool.Parent = toolsFolder

-- Taekwondo (Azul)
local taekwondoTool = createMartialArtTool(
	"Taekwondo",
	"Arte coreana focada em chutes acrobáticos",
	Color3.fromRGB(100, 150, 255)
)
taekwondoTool.Parent = toolsFolder

print("✅ Tools criadas em ReplicatedStorage > MartialArtsTools")
print("🎮 Você pode clonar essas tools para o inventário dos jogadores!")

-- Função helper para dar tool ao jogador quando entra
local function giveToolsToPlayer(player)
	player.CharacterAdded:Connect(function(character)
		task.wait(1) -- Aguardar personagem carregar

		-- Dar todas as tools (para teste)
		-- Em produção, você escolheria quais dar
		for _, tool in ipairs(toolsFolder:GetChildren()) do
			local toolClone = tool:Clone()
			toolClone.Parent = player.Backpack
		end

		print("🥋 Tools dadas para " .. player.Name)
	end)
end

-- OPCIONAL: Dar tools automaticamente para todos os jogadores (para testes)
local AUTO_GIVE_TOOLS = true -- Mude para false em produção

if AUTO_GIVE_TOOLS then
	game.Players.PlayerAdded:Connect(giveToolsToPlayer)

	-- Dar para jogadores já no jogo
	for _, player in ipairs(game.Players:GetPlayers()) do
		giveToolsToPlayer(player)
	end

	print("🎁 Sistema de auto-dar tools ATIVO (modo teste)")
end
