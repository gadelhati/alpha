-- ServerScriptService/Modules/SprintHandler.server.luau

local ServerConfig = require(script.Parent.ServerConfig)
local PlayerDataManager = require(script.Parent.PlayerDataManager)

local SprintHandler = {}

-- Tabela para rastrear consumo de stamina durante sprint
local sprintTasks = {}

-- Validar sprint
function SprintHandler.ValidateSprint(player, isSprinting)
	local character = player.Character
	if not character then
		return false, "Personagem não encontrado"
	end

	local humanoid = character:FindFirstChild("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false, "Você está morto"
	end

	-- Se está tentando ativar sprint, verificar stamina
	if isSprinting then
		local staminaValue = humanoid:FindFirstChild("Stamina")
		if not staminaValue or staminaValue.Value < ServerConfig.Movement.SprintStaminaCost then
			return false, "Stamina insuficiente (" .. ServerConfig.Movement.SprintStaminaCost .. " necessário)"
		end
	end

	return true, nil
end

-- Processar sprint
function SprintHandler.ProcessSprint(player, isSprinting)
	-- Validar
	local isValid, errorMessage = SprintHandler.ValidateSprint(player, isSprinting)

	if not isValid then
		return false, errorMessage
	end

	local character = player.Character
	local humanoid = character:FindFirstChild("Humanoid")

	if isSprinting then
		-- Ativar sprint
		SprintHandler.StartSprint(player, humanoid)
		return true, "Sprint ativado"
	else
		-- Desativar sprint
		SprintHandler.StopSprint(player, humanoid)
		return true, "Sprint desativado"
	end
end

-- Iniciar sprint
function SprintHandler.StartSprint(player, humanoid)
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return end

	local level = playerData:GetLevel()

	-- Calcular velocidade de sprint baseada no nível
	local sprintSpeed = ServerConfig.Movement.SprintSpeed + 
		(level * ServerConfig.Movement.SprintSpeedPerLevel)

	humanoid.WalkSpeed = sprintSpeed

	-- Cancelar task antiga se existir
	if sprintTasks[player.UserId] then
		task.cancel(sprintTasks[player.UserId])
	end

	-- Criar task para consumir stamina continuamente
	sprintTasks[player.UserId] = task.spawn(function()
		while true do
			task.wait(1) -- Consome stamina a cada segundo

			-- Verificar se ainda está vivo
			if not humanoid or humanoid.Health <= 0 then
				SprintHandler.StopSprint(player, humanoid)
				break
			end

			-- NOVO: Verificar se está se movendo
			if humanoid.MoveDirection.Magnitude == 0 then
				print(player.Name .. " parou de se mover durante sprint - parando")
				SprintHandler.StopSprint(player, humanoid)

				-- Notificar cliente para parar
				local sprintEvent = game.ReplicatedStorage:FindFirstChild("SprintEvent")
				if sprintEvent then
					sprintEvent:FireClient(player, false)
				end
				break
			end

			local staminaValue = humanoid:FindFirstChild("Stamina")
			if not staminaValue then break end

			-- Verificar se tem stamina suficiente
			if staminaValue.Value >= ServerConfig.Movement.SprintStaminaDrain then
				staminaValue.Value = math.max(
					staminaValue.Value - ServerConfig.Movement.SprintStaminaDrain,
					0
				)
			else
				-- Stamina acabou, parar sprint
				SprintHandler.StopSprint(player, humanoid)

				-- Notificar cliente
				local sprintEvent = game.ReplicatedStorage:FindFirstChild("SprintEvent")
				local sprintFeedback = game.ReplicatedStorage:FindFirstChild("SprintFeedback")

				if sprintEvent then
					sprintEvent:FireClient(player, false)
				end

				if sprintFeedback then
					sprintFeedback:FireClient(
						player,
						"Stamina Baixa",
						"Stamina insuficiente para continuar correndo!"
					)
				end

				break
			end
		end
	end)

	print(player.Name .. " começou a correr (Velocidade: " .. sprintSpeed .. ")")
end

-- Parar sprint
function SprintHandler.StopSprint(player, humanoid)
	-- Cancelar task de consumo de stamina
	if sprintTasks[player.UserId] then
		task.cancel(sprintTasks[player.UserId])
		sprintTasks[player.UserId] = nil
	end

	-- Restaurar velocidade normal
	if humanoid then
		humanoid.WalkSpeed = ServerConfig.Movement.BaseSpeed
	end

	print(player.Name .. " parou de correr")
end

-- Limpar ao remover jogador
function SprintHandler.CleanupPlayer(player)
	if sprintTasks[player.UserId] then
		task.cancel(sprintTasks[player.UserId])
		sprintTasks[player.UserId] = nil
	end
end

return SprintHandler
