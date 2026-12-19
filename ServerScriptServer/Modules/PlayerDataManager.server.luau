-- ServerScriptService/Modules/PlayerDataManager.server.luau

local DataStoreService = game:GetService("DataStoreService")
local ServerConfig = require(script.Parent.ServerConfig)

local PlayerDataStore = DataStoreService:GetDataStore(ServerConfig.DataStore.Name)

local PlayerDataManager = {}
PlayerDataManager.__index = PlayerDataManager

-- Cache de dados dos jogadores
local playerDataCache = {}

function PlayerDataManager.new(player)
	local self = setmetatable({}, PlayerDataManager)

	self.player = player
	self.userId = player.UserId
	self.leaderstats = nil
	self.levelValue = nil
	self.xpValue = nil

	return self
end

-- Carregar dados do jogador do DataStore
function PlayerDataManager:LoadData()
	local key = "Player_" .. self.userId
	local attempts = 0
	local maxAttempts = ServerConfig.DataStore.RetryAttempts

	while attempts < maxAttempts do
		local success, result = pcall(function()
			return PlayerDataStore:GetAsync(key)
		end)

		if success then
			if result then
				print("Dados carregados para " .. self.player.Name)
				return result
			else
				-- Novo jogador, retornar dados padrão
				print("Novo jogador detectado: " .. self.player.Name)
				return {Level = 1, XP = 0}
			end
		else
			attempts = attempts + 1
			warn("Tentativa " .. attempts .. " falhou ao carregar dados para " .. self.player.Name .. ": " .. tostring(result))

			if attempts < maxAttempts then
				task.wait(ServerConfig.DataStore.RetryDelay)
			end
		end
	end

	-- Se todas as tentativas falharem, retornar dados padrão
	warn("Falha ao carregar dados após " .. maxAttempts .. " tentativas. Usando dados padrão.")
	return {Level = 1, XP = 0}
end

-- Salvar dados do jogador no DataStore
function PlayerDataManager:SaveData()
	if not self.levelValue or not self.xpValue then
		warn("Tentativa de salvar dados sem valores inicializados")
		return false
	end

	local key = "Player_" .. self.userId
	local dataToSave = {
		Level = self.levelValue.Value,
		XP = self.xpValue.Value
	}

	local attempts = 0
	local maxAttempts = ServerConfig.DataStore.RetryAttempts

	while attempts < maxAttempts do
		local success, errorMessage = pcall(function()
			PlayerDataStore:SetAsync(key, dataToSave)
		end)

		if success then
			print("Dados salvos para " .. self.player.Name)
			return true
		else
			attempts = attempts + 1
			warn("Tentativa " .. attempts .. " falhou ao salvar dados para " .. self.player.Name .. ": " .. tostring(errorMessage))

			if attempts < maxAttempts then
				task.wait(ServerConfig.DataStore.RetryDelay)
			end
		end
	end

	warn("Falha ao salvar dados após " .. maxAttempts .. " tentativas")
	return false
end

-- Inicializar leaderstats do jogador
function PlayerDataManager:InitializeLeaderstats()
	-- Carregar dados salvos
	local savedData = self:LoadData()

	-- Criar pasta leaderstats
	self.leaderstats = Instance.new("Folder")
	self.leaderstats.Name = "leaderstats"
	self.leaderstats.Parent = self.player

	-- Criar Level
	self.levelValue = Instance.new("IntValue")
	self.levelValue.Name = "Level"
	self.levelValue.Value = savedData.Level
	self.levelValue.Parent = self.leaderstats

	-- Criar XP
	self.xpValue = Instance.new("IntValue")
	self.xpValue.Name = "XP"
	self.xpValue.Value = savedData.XP
	self.xpValue.Parent = self.leaderstats

	-- Conectar auto-save quando valores mudarem
	self.levelValue.Changed:Connect(function()
		self:SaveData()
	end)

	self.xpValue.Changed:Connect(function()
		self:SaveData()
		self:CheckLevelUp()
	end)

	-- Salvar ao sair
	self.player.AncestryChanged:Connect(function()
		if not self.player.Parent then
			self:SaveData()
		end
	end)

	print("Leaderstats inicializados para " .. self.player.Name)
end

-- Verificar e processar level up
function PlayerDataManager:CheckLevelUp()
	if not self.levelValue or not self.xpValue then
		return false
	end

	local xpNeeded = ServerConfig.Leveling.XPFormula(self.levelValue.Value)

	if self.xpValue.Value >= xpNeeded then
		self.xpValue.Value = self.xpValue.Value - xpNeeded
		self.levelValue.Value = self.levelValue.Value + 1

		print(self.player.Name .. " subiu para o nível " .. self.levelValue.Value)
		return true
	end

	return false
end

-- Adicionar XP ao jogador
function PlayerDataManager:AddXP(amount)
	if self.xpValue then
		self.xpValue.Value = self.xpValue.Value + amount
		return true
	end
	return false
end

-- Obter nível do jogador
function PlayerDataManager:GetLevel()
	return self.levelValue and self.levelValue.Value or 1
end

-- Limpar dados ao remover jogador
function PlayerDataManager:Cleanup()
	self:SaveData()
	playerDataCache[self.userId] = nil
end

-- Funções estáticas para gerenciar cache global

function PlayerDataManager.GetPlayerData(player)
	return playerDataCache[player.UserId]
end

function PlayerDataManager.CreatePlayerData(player)
	local data = PlayerDataManager.new(player)
	data:InitializeLeaderstats()
	playerDataCache[player.UserId] = data
	return data
end

function PlayerDataManager.RemovePlayerData(player)
	local data = playerDataCache[player.UserId]
	if data then
		data:Cleanup()
	end
end

return PlayerDataManager