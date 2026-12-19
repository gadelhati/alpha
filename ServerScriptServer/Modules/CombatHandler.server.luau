-- ServerScriptService/Modules/CombatHandler.server.luau

local ServerConfig = require(script.Parent.ServerConfig)
local PlayerDataManager = require(script.Parent.PlayerDataManager)

local CombatHandler = {}

-- Tabela de cooldowns por jogador
local playerCooldowns = {}

-- Validar ataque do jogador
function CombatHandler.ValidateAttack(player, attackType)
	-- Verificar cooldown
	local currentTime = tick()
	local lastAttack = playerCooldowns[player.UserId]

	if lastAttack and currentTime - lastAttack < ServerConfig.Combat.Cooldown then
		return false, "Cooldown ativo"
	end

	-- Verificar se o personagem existe
	local character = player.Character
	if not character then
		return false, "Personagem não encontrado"
	end

	-- Verificar se está vivo
	local humanoid = character:FindFirstChild("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false, "Você está morto"
	end

	-- Verificar stamina
	local staminaCost = ServerConfig.Combat.StaminaCosts[attackType] or 10
	local staminaValue = humanoid:FindFirstChild("Stamina")

	if not staminaValue or staminaValue.Value < staminaCost then
		return false, "Stamina insuficiente (" .. staminaCost .. " necessário)"
	end

	return true, staminaCost
end

-- Processar ataque
function CombatHandler.ProcessAttack(player, attackType, limb)
	-- Validar ataque
	local isValid, staminaCostOrError = CombatHandler.ValidateAttack(player, attackType)

	if not isValid then
		return false, staminaCostOrError
	end

	local staminaCost = staminaCostOrError
	local character = player.Character
	local humanoid = character:FindFirstChild("Humanoid")

	-- Consumir stamina
	local staminaValue = humanoid:FindFirstChild("Stamina")
	staminaValue.Value = math.max(staminaValue.Value - staminaCost, 0)

	-- Atualizar cooldown
	playerCooldowns[player.UserId] = tick()

	-- Encontrar o membro para criar hitbox
	local limbPart = character:FindFirstChild(limb)
	if not limbPart then
		warn("Membro não encontrado: " .. tostring(limb))
		return false, "Membro inválido"
	end

	-- Criar hitbox temporária
	CombatHandler.CreateHitbox(player, limbPart, humanoid)

	return true, "Ataque executado"
end

-- Criar hitbox temporária para detectar acertos
function CombatHandler.CreateHitbox(player, limbPart, humanoid)
	local hitTargets = {} -- Evitar múltiplos hits no mesmo alvo
	local hitboxActive = true

	local connection
	connection = limbPart.Touched:Connect(function(hit)
		if not hitboxActive then return end

		-- Verificar se atingiu um humanoid válido
		local targetHumanoid = hit.Parent:FindFirstChild("Humanoid")

		-- Validações
		if not targetHumanoid then return end
		if targetHumanoid == humanoid then return end -- Não acertar a si mesmo
		if targetHumanoid.Health <= 0 then return end -- Não acertar mortos
		if hitTargets[targetHumanoid] then return end -- Já acertou este alvo

		-- Marcar como atingido
		hitTargets[targetHumanoid] = true

		-- Calcular e aplicar dano
		local damage = math.random(ServerConfig.Combat.MinDamage, ServerConfig.Combat.MaxDamage)
		targetHumanoid:TakeDamage(damage)

		print(player.Name .. " causou " .. damage .. " de dano em " .. targetHumanoid.Parent.Name)

		-- Adicionar XP ao atacante
		local playerData = PlayerDataManager.GetPlayerData(player)
		if playerData then
			playerData:AddXP(ServerConfig.Combat.XPPerHit)
		end

		-- NOVO: Enviar informação de combo para o cliente
		local ComboEvent = game.ReplicatedStorage:FindFirstChild("ComboEvent")
		if ComboEvent then
			-- Envia: alvo atingido e dano causado
			ComboEvent:FireClient(player, targetHumanoid.Parent.Name, damage)
		end
	end)

	-- Desativar hitbox após duração
	task.delay(ServerConfig.Combat.HitboxDuration, function()
		hitboxActive = false
		if connection then
			connection:Disconnect()
		end
	end)
end

-- Limpar cooldown ao remover jogador
function CombatHandler.CleanupPlayer(player)
	playerCooldowns[player.UserId] = nil
end

return CombatHandler
