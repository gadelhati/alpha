-- ServerScriptService/Modules/DefenseHandler.server.luau

local DefenseHandler = {}

-- Tabelas de estado dos jogadores
local playerStates = {} -- Estado atual de defesa
local dashIFrames = {} -- I-Frames de dash
local parryWindows = {} -- Janelas de parry ativas
local stunnedPlayers = {} -- Jogadores atordoados

-- Direções de dash (servidor precisa saber)
local dashDirections = {
	W = Vector3.new(0, 0, -1),
	A = Vector3.new(-1, 0, 0),
	S = Vector3.new(0, 0, 1),
	D = Vector3.new(1, 0, 0)
}

-- Processar ação de defesa
function DefenseHandler.ProcessDefense(player, action, data, config)
	local userId = player.UserId

	if action == "Dash" then
		return DefenseHandler.ProcessDash(player, data, config)

	elseif action == "BlockStart" then
		return DefenseHandler.StartBlock(player, config)

	elseif action == "BlockEnd" then
		return DefenseHandler.EndBlock(player)

	elseif action == "Parry" then
		return DefenseHandler.StartParry(player, config)
	end

	return false, "Ação inválida"
end

-- Processar Dash
function DefenseHandler.ProcessDash(player, direction, config)
	local character = player.Character
	if not character then
		return false, "Personagem não encontrado"
	end

	local humanoid = character:FindFirstChild("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false, "Personagem morto"
	end

	local rootPart = character:FindFirstChild("HumanoidRootPart")
	if not rootPart then
		return false, "HumanoidRootPart não encontrado"
	end

	-- Verificar stamina
	local staminaValue = humanoid:FindFirstChild("Stamina")
	if not staminaValue or staminaValue.Value < config.Dash.StaminaCost then
		return false, "Stamina insuficiente"
	end

	-- Consumir stamina
	staminaValue.Value = math.max(staminaValue.Value - config.Dash.StaminaCost, 0)

	-- Aplicar movimento
	humanoid.AutoRotate = false

	local linearVelocity = Instance.new("LinearVelocity")
	linearVelocity.MaxForce = 10000
	linearVelocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	linearVelocity.VectorVelocity = dashDirections[direction] * config.Dash.Speed
	linearVelocity.RelativeTo = Enum.ActuatorRelativeTo.World

	local attachment = rootPart:FindFirstChild("RootAttachment")
	if not attachment then
		attachment = Instance.new("Attachment")
		attachment.Parent = rootPart
	end

	linearVelocity.Attachment0 = attachment
	linearVelocity.Parent = rootPart

	-- Destruir após duração
	game:GetService("Debris"):AddItem(linearVelocity, config.Dash.Duration)

	-- Restaurar AutoRotate
	task.delay(config.Dash.Duration, function()
		if humanoid then
			humanoid.AutoRotate = true
		end
	end)

	-- Ativar I-Frames
	dashIFrames[player.UserId] = tick()
	playerStates[player.UserId] = "Dashing"

	print(player.Name .. " executou dash " .. direction)

	-- Remover I-Frames após duração
	task.delay(config.Dash.IFramesDuration, function()
		dashIFrames[player.UserId] = nil
		if playerStates[player.UserId] == "Dashing" then
			playerStates[player.UserId] = nil
		end
	end)

	return true, "Dash executado"
end

-- Iniciar Block
function DefenseHandler.StartBlock(player, config)
	local character = player.Character
	if not character then return false, "Personagem não encontrado" end

	local humanoid = character:FindFirstChild("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return false, "Personagem morto" end

	-- Marcar como bloqueando
	playerStates[player.UserId] = "Blocking"

	-- Reduzir velocidade de movimento
	humanoid.WalkSpeed = 16 * config.Block.MovementSpeedMultiplier

	print(player.Name .. " começou a bloquear")

	return true, "Block ativado"
end

-- Terminar Block
function DefenseHandler.EndBlock(player)
	local character = player.Character
	if not character then return false, "Personagem não encontrado" end

	local humanoid = character:FindFirstChild("Humanoid")
	if not humanoid then return false, "Humanoid não encontrado" end

	-- Remover estado
	playerStates[player.UserId] = nil

	-- Restaurar velocidade
	humanoid.WalkSpeed = 16

	print(player.Name .. " parou de bloquear")

	return true, "Block desativado"
end

-- Iniciar Parry
function DefenseHandler.StartParry(player, config)
	local character = player.Character
	if not character then return false, "Personagem não encontrado" end

	local humanoid = character:FindFirstChild("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return false, "Personagem morto" end

	-- Verificar stamina
	local staminaValue = humanoid:FindFirstChild("Stamina")
	if not staminaValue or staminaValue.Value < config.Parry.StaminaCost then
		return false, "Stamina insuficiente"
	end

	-- Consumir stamina
	staminaValue.Value = math.max(staminaValue.Value - config.Parry.StaminaCost, 0)

	-- Ativar janela de parry
	parryWindows[player.UserId] = {
		startTime = tick(),
		duration = config.Parry.WindowDuration
	}
	playerStates[player.UserId] = "ParryWindow"

	print(player.Name .. " ativou parry - janela de " .. config.Parry.WindowDuration .. "s")

	-- Remover janela após duração
	task.delay(config.Parry.WindowDuration, function()
		if parryWindows[player.UserId] then
			parryWindows[player.UserId] = nil
			if playerStates[player.UserId] == "ParryWindow" then
				playerStates[player.UserId] = nil
			end
			print(player.Name .. " - janela de parry expirou")
		end
	end)

	return true, "Parry ativado"
end

-- Calcular redução de dano
function DefenseHandler.CalculateDamageReduction(defender, attacker, baseDamage, config)
	local defenderUserId = defender.UserId
	local state = playerStates[defenderUserId]

	-- Verificar I-Frames do Dash
	if dashIFrames[defenderUserId] then
		print(defender.Name .. " esquivou com dash (I-Frames)")
		return 0, "Dash" -- Dano zero (esquivou)
	end

	-- Verificar Parry Window
	if parryWindows[defenderUserId] then
		-- PARRY BEM SUCEDIDO!
		print(defender.Name .. " executou PARRY em " .. attacker.Name)

		-- Remover janela
		parryWindows[defenderUserId] = nil
		playerStates[defenderUserId] = "ParrySuccess"

		-- Atordoar atacante
		DefenseHandler.StunPlayer(attacker, config)

		-- Recuperar stamina do defensor
		local defenderChar = defender.Character
		if defenderChar then
			local humanoid = defenderChar:FindFirstChild("Humanoid")
			if humanoid then
				local staminaValue = humanoid:FindFirstChild("Stamina")
				if staminaValue then
					staminaValue.Value = math.min(
						staminaValue.Value + config.Parry.StaminaRecovery,
						100 -- Máximo
					)
				end
			end
		end

		return 0, "Parry" -- Dano zero + contra-ataque
	end

	-- Verificar Block
	if state == "Blocking" then
		local defenderChar = defender.Character
		if defenderChar then
			local humanoid = defenderChar:FindFirstChild("Humanoid")
			if humanoid then
				-- Consumir stamina ao bloquear
				local staminaValue = humanoid:FindFirstChild("Stamina")
				if staminaValue then
					staminaValue.Value = math.max(
						staminaValue.Value - config.Block.StaminaDrainPerHit,
						0
					)

					-- Se stamina acabar, quebra o block
					if staminaValue.Value == 0 then
						DefenseHandler.EndBlock(defender)
						print(defender.Name .. " - block quebrado (sem stamina)")
						return baseDamage, "BlockBroken" -- Dano total
					end
				end
			end
		end

		local reducedDamage = baseDamage * config.DamageReduction.Block
		print(defender.Name .. " bloqueou - dano reduzido de " .. baseDamage .. " para " .. reducedDamage)
		return reducedDamage, "Block"
	end

	-- Sem defesa
	return baseDamage, "None"
end

-- Atordoar jogador (após parry bem sucedido)
function DefenseHandler.StunPlayer(player, config)
	local character = player.Character
	if not character then return end

	local humanoid = character:FindFirstChild("Humanoid")
	if not humanoid then return end

	-- Marcar como atordoado
	stunnedPlayers[player.UserId] = {
		startTime = tick(),
		duration = config.Parry.StunDuration
	}
	playerStates[player.UserId] = "Stunned"

	-- Impedir movimento (opcional)
	humanoid.WalkSpeed = 0

	print(player.Name .. " ATORDOADO por " .. config.Parry.StunDuration .. "s")

	-- Remover atordoamento após duração
	task.delay(config.Parry.StunDuration, function()
		stunnedPlayers[player.UserId] = nil
		if playerStates[player.UserId] == "Stunned" then
			playerStates[player.UserId] = nil
		end

		if humanoid then
			humanoid.WalkSpeed = 16 -- Restaurar velocidade
		end

		print(player.Name .. " recuperou do atordoamento")
	end)
end

-- Verificar se jogador está atordoado
function DefenseHandler.IsStunned(player)
	return stunnedPlayers[player.UserId] ~= nil
end

-- Obter estado de defesa do jogador
function DefenseHandler.GetPlayerState(player)
	return playerStates[player.UserId] or "None"
end

-- Limpar dados do jogador
function DefenseHandler.CleanupPlayer(player)
	playerStates[player.UserId] = nil
	dashIFrames[player.UserId] = nil
	parryWindows[player.UserId] = nil
	stunnedPlayers[player.UserId] = nil
end

return DefenseHandler
