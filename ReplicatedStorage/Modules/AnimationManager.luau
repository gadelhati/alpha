-- ReplicatedStorage/Modules/AnimationManager.luau

local AnimationManager = {}
AnimationManager.__index = AnimationManager

function AnimationManager.new(animator, configModule)
	local self = setmetatable({}, AnimationManager)

	self.animator = animator
	self.tracks = {}
	self.config = configModule

	self:loadAnimations()

	return self
end

function AnimationManager:loadAnimations()
	local assetIds = self.config.AssetIds.Animations

	for name, id in pairs(assetIds) do
		local animation = Instance.new("Animation")
		animation.AnimationId = id

		local track = self.animator:LoadAnimation(animation)
		self.tracks[name] = track

		print("Animação " .. name .. " carregada: " .. tostring(track ~= nil))
	end
end

function AnimationManager:getTrack(trackName)
	return self.tracks[trackName]
end

function AnimationManager:playTrack(trackName)
	local track = self.tracks[trackName]
	if track then
		track:Play()
		return true
	else
		warn("Track não encontrado: " .. tostring(trackName))
		return false
	end
end

function AnimationManager:stopTrack(trackName)
	local track = self.tracks[trackName]
	if track then
		track:Stop()
		return true
	end
	return false
end

function AnimationManager:isPlaying(trackName)
	local track = self.tracks[trackName]
	return track and track.IsPlaying or false
end

function AnimationManager:waitForTrackEnd(trackName)
	local track = self.tracks[trackName]
	if track then
		track.Stopped:Wait()
	end
end

function AnimationManager:cleanup()
	for _, track in pairs(self.tracks) do
		track:Stop()
	end
end

return AnimationManager
