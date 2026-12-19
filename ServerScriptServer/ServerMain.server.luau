-- ServerScriptService/ServerMain.luau (script principal do servidor)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Aguardar módulos
local Modules = script.Parent:WaitForChild("Modules")
local ServerConfig = require(Modules:WaitForChild("ServerConfig"))
local PlayerDataManager = require(Modules:WaitForChild("PlayerDataManager"))
local PlayerStatsManager = require(Modules:WaitForChild("PlayerStatsManager"))
local CombatHandler = require(Modules:WaitForChild("CombatHandler"))
local SprintHandler = require(Modules:WaitForChild("SprintHandler"))
local FireballHandler = require(Modules:WaitForChild("FireballHandler"))
local DefenseHandler = require(Modules:WaitForChild("DefenseHandler"))

-- Criar RemoteEvents se não existirem
local function createRemoteEvent(name)
	local event = ReplicatedStorage:FindFirstChild(name)
	if not event then
		event = Instance.new("RemoteEvent")
		event.Name = name
		event.Parent = ReplicatedStorage
		print("RemoteEvent criado: " .. name)
	end
	return event
end

local CombatEvent = createRemoteEvent("CombatEvent")
local CombatFeedback = createRemoteEvent("CombatFeedback")
local SprintEvent = createRemoteEvent("SprintEvent")
local SprintFeedback = createRemoteEvent("SprintFeedback")
local ComboEvent = createRemoteEvent("ComboEvent")
local FireballEvent = createRemoteEvent("FireballEvent")
local DefenseEvent = createRemoteEvent("DefenseEvent")
local DefenseFeedback = createRemoteEvent("DefenseFeedback")

-- Tabela para armazenar PlayerStatsManager de cada personagem
local characterStatsManagers = {}

-- Função para inicializar jogador
local function onPlayerAdded(player)
	-- Criar e inicializar dados do jogador
	PlayerDataManager.CreatePlayerData(player)

	print(player.Name .. " entrou no jogo")

	-- Conectar ao CharacterAdded
	player.CharacterAdded:Connect(function(character)
		-- Aguardar humanoid
		local humanoid = character:WaitForChild("Humanoid")

		-- Criar gerenciador de stats para este personagem
		local statsManager = PlayerStatsManager.new(player, character)
		characterStatsManagers[character] = statsManager

		print("Personagem de " .. player.Name .. " inicializado")

		-- Limpar ao morrer ou remover personagem
		humanoid.Died:Connect(function()
			if characterStatsManagers[character] then
				characterStatsManagers[character]:Cleanup()
				characterStatsManagers[character] = nil
			end
		end)

		character.AncestryChanged:Connect(function()
			if not character.Parent and characterStatsManagers[character] then
				characterStatsManagers[character]:Cleanup()
				characterStatsManagers[character] = nil
			end
		end)
	end)
end

-- Função para remover jogador
local function onPlayerRemoving(player)
	-- Limpar dados do jogador
	PlayerDataManager.RemovePlayerData(player)
	CombatHandler.CleanupPlayer(player)
	SprintHandler.CleanupPlayer(player)
	FireballHandler.CleanupPlayer(player)
	DefenseHandler.CleanupPlayer(player)

	print(player.Name .. " saiu do jogo")
end

-- Conectar eventos de jogadores
Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

-- Processar jogadores que já estão no jogo (útil para testes)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

-- Handler para CombatEvent
CombatEvent.OnServerEvent:Connect(function(player, attackType, limb)
	local success, message = CombatHandler.ProcessAttack(player, attackType, limb)

	if not success then
		-- Enviar feedback de erro ao cliente
		CombatFeedback:FireClient(player, "Erro", message)
		print(player.Name .. " - Ataque falhou: " .. message)
	else
		print(player.Name .. " - " .. message .. " (" .. attackType .. ")")
	end
end)

-- Handler para SprintEvent
SprintEvent.OnServerEvent:Connect(function(player, isSprinting)
	local success, message = SprintHandler.ProcessSprint(player, isSprinting)

	if not success then
		-- Enviar feedback de erro ao cliente
		SprintFeedback:FireClient(player, "Erro", message)
		print(player.Name .. " - Sprint falhou: " .. message)
	else
		print(player.Name .. " - " .. message)
	end
end)

-- Handler para FireballEvent
FireballEvent.OnServerEvent:Connect(function(player, mousePosition)
	local success, message = FireballHandler.ProcessFireball(player, mousePosition)

	if not success then
		CombatFeedback:FireClient(player, "Fireball", message)
		print(player.Name .. " - Fireball falhou: " .. message)
	else
		print(player.Name .. " - " .. message)
	end
end)

-- Handler para DefenseEvent (Sistema de Defesa)
DefenseEvent.OnServerEvent:Connect(function(player, action, data)
	-- Carregar config do cliente
	local DefenseSystemConfig = require(ReplicatedStorage.Modules.DefenseSystemConfig)

	local success, message = DefenseHandler.ProcessDefense(player, action, data, DefenseSystemConfig)

	if not success then
		DefenseFeedback:FireClient(player, "Erro", message)
		print(player.Name .. " - Defesa falhou: " .. message)
	else
		print(player.Name .. " - " .. message .. " (" .. action .. ")")
	end
end)

-- Auto-save periódico (opcional, mas recomendado)
task.spawn(function()
	while true do
		task.wait(ServerConfig.DataStore.AutoSaveInterval)

		print("Executando auto-save de todos os jogadores...")

		for _, player in ipairs(Players:GetPlayers()) do
			local playerData = PlayerDataManager.GetPlayerData(player)
			if playerData then
				task.spawn(function()
					playerData:SaveData()
				end)
			end
		end
	end
end)

print("ServerMain inicializado com sucesso!")
print("Sistema de combate, sprint, fireball e defesa ativados")
print("Auto-save configurado para " .. ServerConfig.DataStore.AutoSaveInterval .. " segundos")
