-- StarterPlayer/StarterCharacterScripts/FixCam.client.luau

--local Players = game:GetService("Players")
--local RunService = game:GetService("RunService")

--local player = Players.LocalPlayer
--local character = player.Character or player.CharacterAdded:Wait()
--local humanoid = character:WaitForChild("Humanoid")
--local camera = workspace.CurrentCamera

--camera.CameraType = Enum.CameraType.Scriptable
--local distance = 15 -- Distância atrás do boneco
--local height = 3 -- Altura da câmera
--local cameraSmoothness = 0.08 -- Suavidade da câmera
--local directionSmoothness = 0.01 -- Suavidade da direção da câmera
--local rotationSmoothness = 0.02 -- Suavidade da rotação do personagem

---- Desativar rotação automática do personagem
--humanoid.AutoRotate = false

---- Variável para armazenar a direção suavizada da câmera
--local smoothedCameraDirection = nil

--RunService.RenderStepped:Connect(function()
--	if character and character:FindFirstChild("HumanoidRootPart") then
--		local root = character.HumanoidRootPart
--		local moveDirection = humanoid.MoveDirection
--		local characterLookDirection = root.CFrame.LookVector -- Direção frontal do personagem

--		-- Definir a direção da câmera
--		local targetCameraDirection
--		if moveDirection.Magnitude > 0 then
--			-- Determinar se o movimento é para trás
--			local dotProduct = moveDirection:Dot(characterLookDirection)
--			if dotProduct < -0.7 then
--				-- Movimento para trás: manter a orientação do personagem
--				targetCameraDirection = -characterLookDirection
--			else
--				-- Movimento para frente ou lados: alinhar personagem com a direção do movimento
--				targetCameraDirection = -moveDirection.Unit
--				root.CFrame = root.CFrame:Lerp(CFrame.new(root.Position, root.Position + moveDirection), rotationSmoothness)
--			end
--		else
--			-- Personagem parado: manter a direção atual
--			targetCameraDirection = -characterLookDirection
--		end

--		-- Suavizar a direção da câmera
--		if smoothedCameraDirection == nil then
--			smoothedCameraDirection = targetCameraDirection
--		else
--			smoothedCameraDirection = smoothedCameraDirection:Lerp(targetCameraDirection, directionSmoothness)
--		end

--		-- Posição atrás do personagem
--		local backPosition = root.Position + smoothedCameraDirection * distance + Vector3.new(0, height, 0)
--		local lookAt = root.Position + Vector3.new(0, height, 0)

--		-- Suavização da câmera
--		local currentCFrame = camera.CFrame
--		local targetCFrame = CFrame.new(backPosition, lookAt)
--		camera.CFrame = currentCFrame:Lerp(targetCFrame, cameraSmoothness)
--	end
--end)