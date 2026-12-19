-- StarterPlayer/StarterCharacterScripts/DropTool.client.luau

local character = script.Parent
wait(1)

character.Humanoid.Died:connect(function()
	for i, tool in pairs(character:GetChildren()) do
		if tool:IsA("Tool") then
			tool.Parent = game.Workspace
		end
	end
	if game.Players[script.Parent.Name]:FindFistChild("Backpack") then
		for i, tool in pairs(game.Players[script.Parent.Name].Backpack:GetChildren()) do
			tool.Parent = game.Workspace
		end
	end
end)