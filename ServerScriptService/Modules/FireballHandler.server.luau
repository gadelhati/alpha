-- ServerScriptService/Modules/FireballHandler.server.luau

local FireballConfig = require(script.Parent.FireballConfig)
local PlayerDataManager = require(script.Parent.PlayerDataManager)

local FireballHandler = {}

-- Tabela de cooldowns por jogador
local playerCooldowns = {}

-- Validar lançamento de fireball
function FireballHandler.ValidateFireball(player)
	-- Verificar cooldown
	local currentTime = tick()
	local lastCast = playerCooldowns[player.UserId]

	if lastCast and currentTime - lastCast < FireballConfig.Fireball.Cooldown then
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

	-- Verificar mana
	local manaValue = humanoid:FindFirstChild("Mana")
	if not manaValue or manaValue.Value < FireballConfig.Fireball.ManaCost then
		return false, "Mana insuficiente (" .. FireballConfig.Fireball.ManaCost .. " necessário)"
	end

	return true, nil
end

-- Processar lançamento de fireball
function FireballHandler.ProcessFireball(player, mousePosition)
	-- Validar
	local isValid, errorMessage = FireballHandler.ValidateFireball(player)

	if not isValid then
		return false, errorMessage
	end

	local character = player.Character
	local humanoid = character:FindFirstChild("Humanoid")
	local rootPart = character:FindFirstChild("HumanoidRootPart")

	if not rootPart then
		return false, "HumanoidRootPart não encontrado"
	end

	-- Consumir mana
	local manaValue = humanoid:FindFirstChild("Mana")
	manaValue.Value = math.max(manaValue.Value - FireballConfig.Fireball.ManaCost, 0)

	-- Atualizar cooldown
	playerCooldowns[player.UserId] = tick()

	-- Criar fireball
	FireballHandler.CreateFireball(player, rootPart, mousePosition)

	return true, "Fireball lançada"
end

-- Criar e lançar fireball
function FireballHandler.CreateFireball(player, rootPart, targetPosition)
	-- Criar a fireball
	local fireball = Instance.new("Part")
	fireball.Name = "Fireball"
	fireball.Size = FireballConfig.Fireball.FireballSize
	fireball.Shape = Enum.PartType.Ball
	fireball.Material = Enum.Material.Neon
	fireball.Color = FireballConfig.Fireball.FireballColor
	fireball.CFrame = rootPart.CFrame + rootPart.CFrame.LookVector * 3
	fireball.CanCollide = false
	fireball.Anchored = false

	-- Adicionar luz de fogo
	local light = Instance.new("PointLight")
	light.Color = FireballConfig.Fireball.FireballColor
	light.Brightness = 2
	light.Range = 15
	light.Parent = fireball

	-- Adicionar trail (opcional)
	if FireballConfig.Fireball.TrailEnabled then
		local attachment0 = Instance.new("Attachment")
		attachment0.Parent = fireball

		local attachment1 = Instance.new("Attachment")
		attachment1.Parent = fireball
		attachment1.Position = Vector3.new(0, 0, -1)

		local trail = Instance.new("Trail")
		trail.Attachment0 = attachment0
		trail.Attachment1 = attachment1
		trail.Color = ColorSequence.new(FireballConfig.Fireball.FireballColor)
		trail.Lifetime = 0.5
		trail.MinLength = 0
		trail.Parent = fireball
	end

	-- Adicionar efeito de partículas
	local particleEmitter = Instance.new("ParticleEmitter")
	particleEmitter.Color = ColorSequence.new(FireballConfig.Fireball.FireballColor)
	particleEmitter.Size = NumberSequence.new(1, 0)
	particleEmitter.Texture = "rbxasset://textures/particles/fire_main.dds"
	particleEmitter.Rate = 50
	particleEmitter.Lifetime = NumberRange.new(0.3, 0.5)
	particleEmitter.Speed = NumberRange.new(2, 5)
	particleEmitter.Parent = fireball

	-- Adicionar BodyVelocity
	local bodyVelocity = Instance.new("BodyVelocity")
	bodyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)

	-- Calcular direção
	local direction = (targetPosition - rootPart.Position).Unit
	bodyVelocity.Velocity = direction * FireballConfig.Fireball.Speed
	bodyVelocity.Parent = fireball

	-- Parentar ao workspace
	fireball.Parent = game.Workspace

	-- Tocar som de lançamento
	local throwSound = Instance.new("Sound")
	throwSound.SoundId = FireballConfig.Fireball.ThrowSoundId
	throwSound.Parent = fireball
	throwSound:Play()

	-- Configurar colisão
	local hitTargets = {}

	local connection
	connection = fireball.Touched:Connect(function(hit)
		-- Ignorar o próprio jogador
		if hit:IsDescendantOf(player.Character) then
			return
		end

		-- Verificar se atingiu humanoid
		local targetHumanoid = hit.Parent:FindFirstChild("Humanoid")

		if targetHumanoid and not hitTargets[targetHumanoid] then
			hitTargets[targetHumanoid] = true

			-- Calcular e aplicar dano
			local damage = math.random(
				FireballConfig.Fireball.MinDamage,
				FireballConfig.Fireball.MaxDamage
			)

			targetHumanoid:TakeDamage(damage)

			print(player.Name .. " acertou fireball em " .. hit.Parent.Name .. " (" .. damage .. " dano)")

			-- Adicionar XP
			local playerData = PlayerDataManager.GetPlayerData(player)
			if playerData then
				playerData:AddXP(FireballConfig.Fireball.XPReward)
			end

			-- Enviar evento de combo
			local ComboEvent = game.ReplicatedStorage:FindFirstChild("ComboEvent")
			if ComboEvent then
				ComboEvent:FireClient(player, hit.Parent.Name, damage)
			end

			-- Tocar som de impacto
			local hitSound = Instance.new("Sound")
			hitSound.SoundId = FireballConfig.Fireball.HitSoundId
			hitSound.Parent = fireball
			hitSound:Play()

			-- Destruir fireball após impacto
			game:GetService("Debris"):AddItem(fireball, 0.5)
			connection:Disconnect()

		elseif not targetHumanoid and hit.CanCollide then
			-- Atingiu parede/obstáculo
			print("Fireball atingiu " .. hit.Name)
			game:GetService("Debris"):AddItem(fireball, 0.1)
			connection:Disconnect()
		end
	end)

	-- Destruir após tempo de vida
	game:GetService("Debris"):AddItem(fireball, FireballConfig.Fireball.Lifetime)
end

-- Limpar cooldown ao remover jogador
function FireballHandler.CleanupPlayer(player)
	playerCooldowns[player.UserId] = nil
end

return FireballHandler
