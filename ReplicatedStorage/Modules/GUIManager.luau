-- ReplicatedStorage/Modules/GUIManager.luau

local GUIManager = {}
GUIManager.__index = GUIManager

function GUIManager.new(player, humanoid, configModule)
	local self = setmetatable({}, GUIManager)

	self.player = player
	self.humanoid = humanoid
	self.config = configModule
	self.diamonds = {}
	self.defenseButton = nil
	self.dashButton = nil

	self:createGUI()
	self:setupUpdateListeners()

	return self
end

function GUIManager:createGUI()
	-- Criar ScreenGui
	self.gui = Instance.new("ScreenGui")
	self.gui.Name = "PlayerGUI"
	self.gui.Enabled = true
	self.gui.ResetOnSpawn = true
	self.gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	self.gui.Parent = self.player:WaitForChild("PlayerGui")

	self:createMainFrame()
	self:createStaminaFrame()
	self:createRightDiamondsFrame()
	self:createDefenseButtons() -- NOVO

	print("GUI criada com sucesso")
end

function GUIManager:createMainFrame()
	local colors = self.config.UISettings.Colors

	self.mainFrame = Instance.new("Frame")
	self.mainFrame.Name = "MainFrame"
	self.mainFrame.Size = UDim2.new(0, 150, 0, 120)
	self.mainFrame.Position = self.config.UISettings.Positions.MainFrame
	self.mainFrame.BackgroundTransparency = 1
	self.mainFrame.ZIndex = 1
	self.mainFrame.Parent = self.gui

	-- Barra de Nível
	self:createStatBar("Level", UDim2.new(0, 0, 0, 0), colors.Level, colors.LevelFill)

	-- Barra de Vida
	self:createStatBar("Health", UDim2.new(0, 0, 0, 20), colors.Health, colors.HealthFill)

	-- Barra de Mana
	self:createStatBar("Mana", UDim2.new(0, 0, 0, 40), colors.Mana, colors.ManaFill)
end

function GUIManager:createStatBar(statName, position, bgColor, fillColor)
	local frame = Instance.new("Frame")
	frame.Name = statName .. "Frame"
	frame.Size = UDim2.new(1, 0, 0, 5)
	frame.Position = position
	frame.BackgroundColor3 = bgColor
	frame.ZIndex = 2
	frame.Parent = self.mainFrame

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = frame

	local bar = Instance.new("Frame")
	bar.Name = statName .. "Bar"
	bar.Size = UDim2.new(1, 0, 1, 0)
	bar.BackgroundColor3 = fillColor
	bar.ZIndex = 3
	bar.Parent = frame

	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(1, 0)
	barCorner.Parent = bar

	local text = Instance.new("TextLabel")
	text.Name = statName .. "Text"
	text.Size = UDim2.new(1, 0, 0, 11)
	text.Position = UDim2.new(0, 0, 1.2, 0)
	text.BackgroundTransparency = 1
	text.TextColor3 = self.config.UISettings.Colors.Text
	text.TextScaled = true
	text.ZIndex = 4
	text.Parent = frame

	self[statName:lower() .. "Frame"] = frame
	self[statName:lower() .. "Bar"] = bar
	self[statName:lower() .. "Text"] = text
end

function GUIManager:createStaminaFrame()
	self.staminaFrame = Instance.new("Frame")
	self.staminaFrame.Name = "StaminaFrame"
	self.staminaFrame.Size = UDim2.new(0, 120, 0, 160)
	self.staminaFrame.Position = self.config.UISettings.Positions.StaminaFrame
	self.staminaFrame.BackgroundTransparency = 1
	self.staminaFrame.ZIndex = 1
	self.staminaFrame.Parent = self.gui

	-- Barra de Stamina
	local colors = self.config.UISettings.Colors
	local staminaBarFrame = Instance.new("Frame")
	staminaBarFrame.Name = "StaminaBarFrame"
	staminaBarFrame.Size = UDim2.new(1, 0, 0, 5)
	staminaBarFrame.Position = UDim2.new(0, 25, 0, 190)
	staminaBarFrame.BackgroundColor3 = colors.Stamina
	staminaBarFrame.ZIndex = 2
	staminaBarFrame.Parent = self.staminaFrame

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = staminaBarFrame

	self.staminaBar = Instance.new("Frame")
	self.staminaBar.Name = "StaminaBar"
	self.staminaBar.Size = UDim2.new(1, 0, 1, 0)
	self.staminaBar.BackgroundColor3 = colors.StaminaFill
	self.staminaBar.ZIndex = 3
	self.staminaBar.Parent = staminaBarFrame

	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(1, 0)
	barCorner.Parent = self.staminaBar

	self.staminaText = Instance.new("TextLabel")
	self.staminaText.Name = "StaminaText"
	self.staminaText.Size = UDim2.new(1, 0, 0, 11)
	self.staminaText.Position = UDim2.new(0, 25, 0, 175)
	self.staminaText.BackgroundTransparency = 1
	self.staminaText.TextColor3 = colors.Text
	self.staminaText.TextScaled = true
	self.staminaText.ZIndex = 4
	self.staminaText.Parent = self.staminaFrame
end

function GUIManager:createRightDiamondsFrame()
	self.rightDiamondsFrame = Instance.new("Frame")
	self.rightDiamondsFrame.Name = "RightDiamondsFrame"
	self.rightDiamondsFrame.Size = UDim2.new(0, 50, 0, 200)
	self.rightDiamondsFrame.Position = self.config.UISettings.Positions.RightDiamondsFrame
	self.rightDiamondsFrame.BackgroundTransparency = 1
	self.rightDiamondsFrame.ZIndex = 1
	self.rightDiamondsFrame.Parent = self.gui
end

-- NOVO: Criar botões de defesa/parry e dash/esquiva
function GUIManager:createDefenseButtons()
	local diamondSize = self.config.GameplaySettings.DiamondSize
	local padding = self.config.GameplaySettings.Padding
	local offset = (diamondSize / 1.414) + padding

	-- Botão de DEFESA/PARRY (Sudoeste - inferior esquerda)
	local defensePosition = UDim2.new(0.3, -offset, 0.7, offset)

	self.defenseButton = self:createDiamond(
		self.staminaFrame,
		defensePosition,
		diamondSize * 0.8, -- Ligeiramente menor
		Color3.fromRGB(100, 150, 255), -- Azul
		"rbxassetid://91491122820892", -- Ícone de escudo
		20, -- Threshold de stamina
		"Defense",
		nil,
		function()
			-- Callback será conectado no DefenseController
			print("Botão de Defesa/Parry pressionado")
		end
	)

	-- Label do botão
	local defenseLabel = Instance.new("TextLabel")
	defenseLabel.Name = "DefenseLabel"
	defenseLabel.Size = UDim2.new(1.5, 0, 0.3, 0)
	defenseLabel.Position = UDim2.new(0.5, 0, 1.2, 0)
	defenseLabel.AnchorPoint = Vector2.new(0.5, 0)
	defenseLabel.BackgroundTransparency = 1
	defenseLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	defenseLabel.TextScaled = true
	defenseLabel.Font = Enum.Font.GothamBold
	defenseLabel.Text = "Q"
	defenseLabel.Rotation = 315
	defenseLabel.ZIndex = 5
	defenseLabel.Parent = self.defenseButton.Frame

	-- Botão de DASH/ESQUIVA (Nordeste - superior direita)
	local dashPosition = UDim2.new(0.7, offset, 0.4, -offset)

	self.dashButton = self:createDiamond(
		self.staminaFrame,
		dashPosition,
		diamondSize * 0.8, -- Ligeiramente menor
		Color3.fromRGB(255, 165, 0), -- Laranja
		"rbxassetid://91491122820892", -- Ícone de dash
		15, -- Threshold de stamina
		"Dash",
		nil,
		function()
			-- Callback será conectado no DefenseController
			print("Botão de Dash/Esquiva pressionado")
		end
	)

	-- Label do botão
	local dashLabel = Instance.new("TextLabel")
	dashLabel.Name = "DashLabel"
	dashLabel.Size = UDim2.new(1.5, 0, 0.3, 0)
	dashLabel.Position = UDim2.new(0.5, 0, 1.2, 0)
	dashLabel.AnchorPoint = Vector2.new(0.5, 0)
	dashLabel.BackgroundTransparency = 1
	dashLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	dashLabel.TextScaled = true
	dashLabel.Font = Enum.Font.GothamBold
	dashLabel.Text = "W/A/S/D"
	dashLabel.Rotation = 315
	dashLabel.ZIndex = 5
	dashLabel.Parent = self.dashButton.Frame

	print("Botões de defesa criados")
end

function GUIManager:createDiamond(parent, position, size, color, imageId, threshold, actionType, limb, onActivated)
	local diamond = Instance.new("ImageButton")
	diamond.Name = "Diamond_" .. actionType
	diamond.Size = UDim2.new(0, size, 0, size)
	diamond.Position = position
	diamond.BackgroundColor3 = color
	diamond.Rotation = 45
	diamond.BackgroundTransparency = 0.5
	diamond.ZIndex = 2
	diamond.Parent = parent

	local uiCorner = Instance.new("UICorner")
	uiCorner.CornerRadius = UDim.new(0, 5)
	uiCorner.Parent = diamond

	local diamondImage = Instance.new("ImageLabel")
	diamondImage.Name = "DiamondImage"
	diamondImage.Size = UDim2.new(0.9, 0, 0.9, 0)
	diamondImage.Position = UDim2.new(0.5, 0, 0.5, 0)
	diamondImage.AnchorPoint = Vector2.new(0.5, 0.5)
	diamondImage.BackgroundTransparency = 1
	diamondImage.Image = imageId
	diamondImage.ImageTransparency = 0.5
	diamondImage.ZIndex = 3
	diamondImage.Rotation = 315
	diamondImage.Parent = diamond

	local timerLabel = Instance.new("TextLabel")
	timerLabel.Name = "TimerLabel"
	timerLabel.Size = UDim2.new(0.8, 0, 0.8, 0)
	timerLabel.Position = UDim2.new(0.5, 0, 0.5, 0)
	timerLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	timerLabel.BackgroundTransparency = 1
	timerLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	timerLabel.TextScaled = true
	timerLabel.Text = ""
	timerLabel.Rotation = 315
	timerLabel.ZIndex = 4
	timerLabel.Parent = diamond

	diamond.Activated:Connect(function()
		onActivated(actionType, limb, threshold)
	end)

	local diamondData = {
		Frame = diamond,
		Image = diamondImage,
		Timer = timerLabel,
		Threshold = threshold
	}

	table.insert(self.diamonds, diamondData)
	return diamondData
end

function GUIManager:createAttackDiamonds(attacks, onActivated)
	self:clearMainDiamonds()

	local settings = self.config.GameplaySettings
	local size = settings.DiamondSize
	local offset = (size / 1.414) + settings.Padding
	local positions = {
		UDim2.new(0.5, 0, 0.5, -offset),
		UDim2.new(0.5, 0, 0.5, offset),
		UDim2.new(0.5, offset, 0.5, 0),
		UDim2.new(0.5, -offset, 0.5, 0)
	}

	for index, attack in ipairs(attacks) do
		local position = positions[index]
		if position then
			self:createDiamond(
				self.staminaFrame,
				position,
				size,
				attack.color,
				attack.image,
				attack.threshold,
				attack.type,
				attack.limb,
				onActivated
			)
		end
	end
end

function GUIManager:updateGUI()
	local leaderstats = self.player:FindFirstChild("leaderstats")

	-- Atualizar Nível e XP
	if leaderstats then
		local levelValue = leaderstats:FindFirstChild("Level")
		local xpValue = leaderstats:FindFirstChild("XP")

		if levelValue and xpValue then
			local xpParaProximoNivel = levelValue.Value * 100
			local xpPercent = xpValue.Value / xpParaProximoNivel
			self.levelText.Text = "Nível: " .. levelValue.Value
			self.levelBar.Size = UDim2.new(math.clamp(xpPercent, 0, 1), 0, 1, 0)
		end
	else
		self.levelText.Text = "Nível: Carregando..."
		self.levelBar.Size = UDim2.new(0, 0, 1, 0)
	end

	-- Atualizar Vida
	local healthPercent = self.humanoid.Health / self.humanoid.MaxHealth
	self.healthBar.Size = UDim2.new(math.clamp(healthPercent, 0, 1), 0, 1, 0)
	self.healthText.Text = "Vida: " .. math.floor(self.humanoid.Health) .. "/" .. math.floor(self.humanoid.MaxHealth)

	-- Atualizar Mana
	local manaValue = self.humanoid:FindFirstChild("Mana")
	if manaValue then
		local maxMana = 100 + (leaderstats and leaderstats:FindFirstChild("Level") and leaderstats.Level.Value * 10 or 0)
		local manaPercent = manaValue.Value / maxMana
		self.manaBar.Size = UDim2.new(math.clamp(manaPercent, 0, 1), 0, 1, 0)
		self.manaText.Text = "Mana: " .. math.floor(manaValue.Value) .. "/" .. math.floor(maxMana)
	end

	-- Atualizar Stamina
	local staminaValue = self.humanoid:FindFirstChild("Stamina")
	if staminaValue then
		local maxStamina = 100 + (leaderstats and leaderstats:FindFirstChild("Level") and leaderstats.Level.Value * 10 or 0)
		local currentStamina = staminaValue.Value
		local staminaPercent = currentStamina / maxStamina
		self.staminaBar.Size = UDim2.new(math.clamp(staminaPercent, 0, 1), 0, 1, 0)
		self.staminaText.Text = "Stamina: " .. math.floor(currentStamina) .. "/" .. math.floor(maxStamina)

		-- Atualizar losangos
		local regenRate = self.config.GameplaySettings.StaminaRegenRate
		for _, diamond in ipairs(self.diamonds) do
			local threshold = diamond.Threshold
			if currentStamina >= threshold then
				diamond.Frame.BackgroundTransparency = 0
				diamond.Image.ImageTransparency = 0
				diamond.Timer.Text = ""
			else
				diamond.Frame.BackgroundTransparency = 0.5
				diamond.Image.ImageTransparency = 0.5
				local staminaNeeded = threshold - currentStamina
				local timeRemaining = math.ceil(staminaNeeded / regenRate)
				diamond.Timer.Text = timeRemaining > 0 and tostring(timeRemaining) or ""
			end
		end
	end
end

function GUIManager:setupUpdateListeners()
	self.humanoid.HealthChanged:Connect(function()
		self:updateGUI()
	end)

	local mana = self.humanoid:WaitForChild("Mana", 5)
	if mana then
		mana.Changed:Connect(function()
			self:updateGUI()
		end)
	end

	local stamina = self.humanoid:WaitForChild("Stamina", 5)
	if stamina then
		stamina.Changed:Connect(function()
			self:updateGUI()
		end)
	end

	local leaderstats = self.player:WaitForChild("leaderstats", 5)
	if leaderstats then
		local level = leaderstats:WaitForChild("Level", 5)
		local xp = leaderstats:WaitForChild("XP", 5)

		if level then
			level.Changed:Connect(function()
				self:updateGUI()
			end)
		end

		if xp then
			xp.Changed:Connect(function()
				self:updateGUI()
			end)
		end
	end

	self:updateGUI()
end

-- Limpar losangos principais (para troca de estilo)
function GUIManager:clearMainDiamonds()
	-- Remover apenas os losangos de ataque (não os laterais nem os de defesa)
	for i = #self.diamonds, 1, -1 do
		local diamond = self.diamonds[i]
		-- Verificar se é losango principal (parent é staminaFrame E não é botão de defesa/dash)
		if diamond.Frame.Parent == self.staminaFrame and 
			diamond.Frame.Name ~= "Diamond_Defense" and 
			diamond.Frame.Name ~= "Diamond_Dash" then
			diamond.Frame:Destroy()
			table.remove(self.diamonds, i)
		end
	end
	print("Losangos principais limpos (defesa/dash preservados)")
end

-- NOVO: Obter referência aos botões de defesa
function GUIManager:getDefenseButton()
	return self.defenseButton
end

function GUIManager:getDashButton()
	return self.dashButton
end

function GUIManager:cleanup()
	if self.gui then
		self.gui:Destroy()
	end
	self.diamonds = {}
end

return GUIManager
