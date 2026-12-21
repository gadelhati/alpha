-- ReplicatedStorage/Modules/MartialArtsController.luau

local MartialArtsConfig = require(script.Parent.MartialArtsConfig)

local MartialArtsController = {}
MartialArtsController.__index = MartialArtsController

function MartialArtsController.new(player, guiManager, combatController)
	local self = setmetatable({}, MartialArtsController)

	self.player = player
	self.guiManager = guiManager
	self.combatController = combatController

	self.currentStyle = MartialArtsConfig.Styles.Basic
	self.currentTool = nil

	-- Conectar eventos
	self:setupToolDetection()

	print("MartialArtsController inicializado - Estilo: " .. self.currentStyle.Name)

	return self
end

-- Detectar quando Tool é equipada/desequipada
function MartialArtsController:setupToolDetection()
	local character = self.player.Character or self.player.CharacterAdded:Wait()

	-- Detectar Tool equipada
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			self:onToolEquipped(child)
		end
	end)

	-- Detectar Tool desequipada
	character.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") then
			self:onToolUnequipped(child)
		end
	end)

	-- Verificar se já tem Tool equipada ao iniciar
	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("Tool") then
			self:onToolEquipped(child)
			break
		end
	end
end

-- Quando Tool é equipada
function MartialArtsController:onToolEquipped(tool)
	print("🥋 Tool equipada: " .. tool.Name)

	self.currentTool = tool
	local newStyle = MartialArtsConfig.GetStyleByToolName(tool.Name)

	if newStyle.Name ~= self.currentStyle.Name then
		self:changeStyle(newStyle)
	end
end

-- Quando Tool é desequipada
function MartialArtsController:onToolUnequipped(tool)
	print("🥋 Tool desequipada: " .. tool.Name)

	self.currentTool = nil

	-- Voltar para estilo básico
	self:changeStyle(MartialArtsConfig.Styles.Basic)
end

-- Mudar estilo de combate
function MartialArtsController:changeStyle(newStyle)
	print("🥋 Mudando estilo: " .. self.currentStyle.Name .. " → " .. newStyle.Name)

	self.currentStyle = newStyle

	-- Atualizar losangos na GUI
	self:updateDiamonds()

	-- Notificar jogador
	game:GetService("StarterGui"):SetCore("SendNotification", {
		Title = "Estilo de Combate",
		Text = newStyle.Name .. " equipado!",
		Duration = 2
	})
end

-- Atualizar losangos com novos golpes
function MartialArtsController:updateDiamonds()
	self.guiManager:createAttackDiamonds(self.currentStyle.Attacks, function(actionType, limb, threshold)
		self.combatController:tryAttack(actionType, limb, threshold)
	end)

	print("🥋 Losangos atualizados com " .. #self.currentStyle.Attacks .. " golpes de " .. self.currentStyle.Name)
end

-- Obter estilo atual
function MartialArtsController:getCurrentStyle()
	return self.currentStyle
end

-- Limpar
function MartialArtsController:cleanup()
	self.currentTool = nil
	self.currentStyle = MartialArtsConfig.Styles.Basic
	print("MartialArtsController limpo")
end

return MartialArtsController
