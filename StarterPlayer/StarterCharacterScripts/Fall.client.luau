-- StarterPlayer/StarterCharacterScripts/Fall.luau

--local Humanoid = script.Parent:WaitForChild("Humanoid")
--local primaryPart = script.Parent.primaryPart

--while not primaryPart do
--	primaryPart = script.Parent.primaryPart
--	task.wait()
--end

--local minVelocity = -65
--local multiplier = 4

--local function changeState(old, new)
--	if old == Enum.HumanoidStateType.Freefall then
--		local velocity = primaryPart.Velocity.Y
--		if velocity < minVelocity then
--			local damage = math.sqrt(math.abs(velocity-minVelocity)) * multiplier
--			Humanoid:TakeDamage(damage)
--		end
--	end
--end

--Humanoid.StateChanged:Connect(changeState)