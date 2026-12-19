-- ReplicatedStorage/Modules/SoundManager.luau

local SoundManager = {}
SoundManager.__index = SoundManager

function SoundManager.new(character, configModule)
	local self = setmetatable({}, SoundManager)

	self.character = character
	self.config = configModule
	self.sounds = {}

	self:loadSounds()

	return self
end

function SoundManager:loadSounds()
	local soundIds = self.config.AssetIds.Sounds

	for name, id in pairs(soundIds) do
		local sound = Instance.new("Sound")
		sound.SoundId = id
		sound.Parent = self.character
		sound.Loaded:Wait()

		self.sounds[name] = sound
		print("Som " .. name .. " carregado")
	end
end

function SoundManager:playSound(soundName)
	local sound = self.sounds[soundName]
	if sound then
		sound:Play()
		return true
	else
		warn("Som não encontrado: " .. tostring(soundName))
		return false
	end
end

function SoundManager:stopSound(soundName)
	local sound = self.sounds[soundName]
	if sound then
		sound:Stop()
		return true
	end
	return false
end

function SoundManager:updateParent(newCharacter)
	self.character = newCharacter
	for _, sound in pairs(self.sounds) do
		sound.Parent = newCharacter
		sound.Loaded:Wait()
	end
end

function SoundManager:cleanup()
	for _, sound in pairs(self.sounds) do
		sound:Stop()
		sound:Destroy()
	end
	self.sounds = {}
end

return SoundManager
