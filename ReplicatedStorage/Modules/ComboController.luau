-- ReplicatedStorage/Modules/ComboController.luau

local TweenService = game:GetService("TweenService")

local ComboController = {}
ComboController.__index = ComboController

function ComboController.new(player, config)
	local self = setmetatable({}, ComboController)

	self.player = player
	self.config = config

	-- Estado do combo
	self.currentCombo = {
		hits = 0,
		damage = 0,
		target = nil,
		lastHitTime = 0
	}

	-- UI Elements
	self.comboUI = nil
	self.hitsLabel = nil
	self.damageLabel = nil
	self.timerBar = nil
	self.backgroundFrame = nil

	-- Tween da barra
	self.barTween = nil

	-- Task de timeout
	self.timeoutTask = nil

	if self.config.Combo.Enabled and self.config.Combo.ShowUI then
		self:createUI()
	end

	print("ComboController inicializado")

	return self
end

-- Criar UI do combo
function ComboController:createUI()
	local playerGui = self.player:WaitForChild("PlayerGui")

	-- ScreenGui principal
	self.comboUI = Instance.new("ScreenGui")
	self.comboUI.Name = "ComboUI"
	self.comboUI.DisplayOrder = 10
	self.comboUI.ResetOnSpawn = false
	self.comboUI.Enabled = false -- Inicia oculto
	self.comboUI.Parent = playerGui

	-- Frame de fundo
	self.backgroundFrame = Instance.new("Frame")
	self.backgroundFrame.Name = "ComboFrame"
	self.backgroundFrame.Size = UDim2.new(0, 200, 0, 100)
	self.backgroundFrame.Position = self.config.Combo.UIPosition
	self.backgroundFrame.AnchorPoint = Vector2.new(0.5, 0)
	self.backgroundFrame.BackgroundColor3 = self.config.Combo.Colors.Background
	self.backgroundFrame.BackgroundTransparency = 1 - self.config.Combo.Colors.BackgroundAlpha
	self.backgroundFrame.BorderSizePixel = 0
	self.backgroundFrame.Parent = self.comboUI

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = self.backgroundFrame

	-- Label de HITS
	self.hitsLabel = Instance.new("TextLabel")
	self.hitsLabel.Name = "HitsLabel"
	self.hitsLabel.Size = UDim2.new(1, 0, 0.3, 0)
	self.hitsLabel.Position = UDim2.new(0, 0, 0.05, 0)
	self.hitsLabel.BackgroundTransparency = 1
	self.hitsLabel.TextColor3 = self.config.Combo.Colors.HitsText
	self.hitsLabel.TextScaled = true
	self.hitsLabel.Font = Enum.Font.GothamBold
	self.hitsLabel.Text = "0 HITS"
	self.hitsLabel.Parent = self.backgroundFrame

	-- Container da barra de timer
	local timerBarContainer = Instance.new("Frame")
	timerBarContainer.Name = "TimerBarContainer"
	timerBarContainer.Size = UDim2.new(0.9, 0, 0.08, 0)
	timerBarContainer.Position = UDim2.new(0.5, 0, 0.45, 0)
	timerBarContainer.AnchorPoint = Vector2.new(0.5, 0.5)
	timerBarContainer.BackgroundColor3 = self.config.Combo.Colors.BarEmpty
	timerBarContainer.BorderSizePixel = 0
	timerBarContainer.Parent = self.backgroundFrame

	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(1, 0)
	barCorner.Parent = timerBarContainer

	-- Barra de timer (progresso)
	self.timerBar = Instance.new("Frame")
	self.timerBar.Name = "TimerBar"
	self.timerBar.Size = UDim2.new(1, 0, 1, 0)
	self.timerBar.BackgroundColor3 = self.config.Combo.Colors.BarFull
	self.timerBar.BorderSizePixel = 0
	self.timerBar.Parent = timerBarContainer

	local barInnerCorner = Instance.new("UICorner")
	barInnerCorner.CornerRadius = UDim.new(1, 0)
	barInnerCorner.Parent = self.timerBar

	-- Label de DANO
	self.damageLabel = Instance.new("TextLabel")
	self.damageLabel.Name = "DamageLabel"
	self.damageLabel.Size = UDim2.new(1, 0, 0.35, 0)
	self.damageLabel.Position = UDim2.new(0, 0, 0.6, 0)
	self.damageLabel.BackgroundTransparency = 1
	self.damageLabel.TextColor3 = self.config.Combo.Colors.DamageText
	self.damageLabel.TextScaled = true
	self.damageLabel.Font = Enum.Font.GothamBold
	self.damageLabel.Text = "0 DMG"
	self.damageLabel.Parent = self.backgroundFrame

	print("Combo UI criada")
end

-- Adicionar hit ao combo
function ComboController:addHit(target, damage)
	if not self.config.Combo.Enabled then
		return
	end

	local currentTime = tick()

	-- Verificar se é o mesmo alvo e dentro do tempo
	if self.currentCombo.target == target and 
		(currentTime - self.currentCombo.lastHitTime) < self.config.Combo.TimeoutDuration then
		-- Continua combo
		self.currentCombo.hits = self.currentCombo.hits + 1
		self.currentCombo.damage = self.currentCombo.damage + damage
	else
		-- Novo combo
		self.currentCombo.hits = 1
		self.currentCombo.damage = damage
		self.currentCombo.target = target

		-- Mostrar UI
		if self.comboUI then
			self.comboUI.Enabled = true
		end
	end

	self.currentCombo.lastHitTime = currentTime

	-- Atualizar UI
	self:updateUI()

	-- Reiniciar timer da barra
	self:startBarTimer()

	-- Animação de pop
	if self.config.Combo.PopAnimation then
		self:playPopAnimation()
	end

	-- Cancelar timeout anterior e criar novo
	if self.timeoutTask then
		task.cancel(self.timeoutTask)
	end

	self.timeoutTask = task.delay(self.config.Combo.TimeoutDuration, function()
		self:resetCombo()
	end)

	print("Combo: " .. self.currentCombo.hits .. " hits, " .. self.currentCombo.damage .. " damage")
end

-- Atualizar UI
function ComboController:updateUI()
	if not self.hitsLabel or not self.damageLabel then
		return
	end

	self.hitsLabel.Text = self.currentCombo.hits .. " HIT" .. (self.currentCombo.hits > 1 and "S" or "")
	self.damageLabel.Text = self.currentCombo.damage .. " DMG"
end

-- Iniciar animação da barra de timer
function ComboController:startBarTimer()
	if not self.timerBar then
		return
	end

	-- Cancelar tween anterior
	if self.barTween then
		self.barTween:Cancel()
	end

	-- Resetar barra para cheia
	self.timerBar.Size = UDim2.new(1, 0, 1, 0)

	-- Criar tween para esvaziar
	local tweenInfo = TweenInfo.new(
		self.config.Combo.TimeoutDuration,
		Enum.EasingStyle.Linear,
		Enum.EasingDirection.InOut
	)

	local goal = {Size = UDim2.new(0, 0, 1, 0)}

	self.barTween = TweenService:Create(self.timerBar, tweenInfo, goal)
	self.barTween:Play()
end

-- Animação de pop
function ComboController:playPopAnimation()
	if not self.backgroundFrame then
		return
	end

	-- Escala para maior
	local tweenInfo = TweenInfo.new(
		self.config.Combo.PopDuration,
		Enum.EasingStyle.Back,
		Enum.EasingDirection.Out
	)

	local goalBig = {Size = UDim2.new(0, 200 * self.config.Combo.PopScale, 0, 100 * self.config.Combo.PopScale)}
	local tweenBig = TweenService:Create(self.backgroundFrame, tweenInfo, goalBig)

	tweenBig:Play()

	-- Voltar ao normal
	tweenBig.Completed:Connect(function()
		local tweenInfoBack = TweenInfo.new(
			self.config.Combo.PopDuration,
			Enum.EasingStyle.Back,
			Enum.EasingDirection.Out
		)

		local goalNormal = {Size = UDim2.new(0, 200, 0, 100)}
		local tweenNormal = TweenService:Create(self.backgroundFrame, tweenInfoBack, goalNormal)
		tweenNormal:Play()
	end)
end

-- Resetar combo
function ComboController:resetCombo()
	print("Combo resetado: " .. self.currentCombo.hits .. " hits, " .. self.currentCombo.damage .. " damage total")

	-- Fade out da UI
	if self.backgroundFrame then
		local tweenInfo = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local goal = {BackgroundTransparency = 1}
		local tween = TweenService:Create(self.backgroundFrame, tweenInfo, goal)

		tween:Play()
		tween.Completed:Connect(function()
			if self.comboUI then
				self.comboUI.Enabled = false
			end
			-- Restaurar transparência
			self.backgroundFrame.BackgroundTransparency = 1 - self.config.Combo.Colors.BackgroundAlpha
		end)
	end

	-- Cancelar tween da barra
	if self.barTween then
		self.barTween:Cancel()
	end

	-- Resetar valores
	self.currentCombo.hits = 0
	self.currentCombo.damage = 0
	self.currentCombo.target = nil
	self.currentCombo.lastHitTime = 0
end

-- Obter combo atual
function ComboController:getCurrentCombo()
	return {
		hits = self.currentCombo.hits,
		damage = self.currentCombo.damage
	}
end

-- Limpar
function ComboController:cleanup()
	if self.timeoutTask then
		task.cancel(self.timeoutTask)
	end

	if self.barTween then
		self.barTween:Cancel()
	end

	if self.comboUI then
		self.comboUI:Destroy()
	end

	print("ComboController limpo")
end

return ComboController
