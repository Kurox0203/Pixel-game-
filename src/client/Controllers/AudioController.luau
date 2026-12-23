--!strict
-- Client audio cue player. Listens to Remotes.AudioCue (sent by server AudioService) and plays
-- Sound instances using AudioDefs test assets (rbxasset://sounds/...), with local UI cues called
-- directly by screens. Looped ambience cues are kept to one instance. No uploaded asset required.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local AudioDefs = require(ReplicatedStorage.Shared.Game.AudioDefs)

export type Controller = {
	start: (self: any) -> (),
	stop: (self: any) -> (),
	playCue: (self: any, cue: string, position: any?) -> boolean,
	lastCue: (self: any) -> string?,
	getSoundCount: (self: any) -> number,
}

type State = {
	_connection: RBXScriptConnection?,
	_sounds: { Sound },
	_looped: { [string]: Sound },
	_lastAt: { [string]: number },
	_lastCue: string?,
	_cueEvent: RemoteEvent?,
}

local MIN_REPEAT_SECONDS = 0.03

local AudioController = {}
AudioController.__index = AudioController

function AudioController.new(): Controller
	local state: State = {
		_connection = nil,
		_sounds = {},
		_looped = {},
		_lastAt = {},
		_lastCue = nil,
		_cueEvent = nil,
	}
	local self = setmetatable(state, AudioController) :: any
	return self :: Controller
end

function AudioController.playCue(self: State, cueName: string, _position: any?): boolean
	local def = AudioDefs.get(cueName)
	if def == nil then
		return false
	end
	local now = os.clock()
	local previous = self._lastAt[cueName]
	if previous ~= nil and now - previous < MIN_REPEAT_SECONDS then
		return false
	end
	self._lastAt[cueName] = now
	self._lastCue = def.id

	if def.looped then
		local existing = self._looped[cueName]
		if existing ~= nil and existing.Parent ~= nil then
			existing.Volume = def.volume
			return true
		end
		local sound = Instance.new("Sound")
		sound.Name = "Cue_" .. def.id
		sound.SoundId = def.testAssetId
		sound.Volume = def.volume
		sound.PlaybackSpeed = def.playbackSpeed
		sound.Looped = true
		sound.Parent = SoundService
		self._looped[cueName] = sound
		sound:Play()
		return true
	end

	local sound = Instance.new("Sound")
	sound.Name = "Cue_" .. def.id
	sound.SoundId = def.testAssetId
	sound.Volume = def.volume
	sound.PlaybackSpeed = def.playbackSpeed
	sound.Looped = false
	sound.Parent = SoundService
	table.insert(self._sounds, sound)
	sound:Play()
	while #self._sounds > AudioDefs.MAX_CONCURRENT do
		local oldest = table.remove(self._sounds, 1)
		if oldest ~= nil then
			if oldest.Parent ~= nil then
				oldest:Stop()
				oldest:Destroy()
			end
		end
	end
	return true
end

local function onCue(state: State, payload: any)
	if type(payload) ~= "table" or type(payload.cue) ~= "string" then
		return
	end
	AudioController.playCue(state, payload.cue, nil)
end

function AudioController.start(self: State)
	if self._connection ~= nil then
		return
	end
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	if remotes == nil then
		return
	end
	local candidate = remotes:FindFirstChild("AudioCue")
	if candidate == nil or not candidate:IsA("RemoteEvent") then
		return
	end
	self._cueEvent = candidate
	self._connection = candidate.OnClientEvent:Connect(function(payload: any)
		onCue(self, payload)
	end)
end

function AudioController.stop(self: State)
	if self._connection ~= nil then
		self._connection:Disconnect()
		self._connection = nil
	end
	self._cueEvent = nil
	for _, sound in self._sounds do
		if sound.Parent ~= nil then
			sound:Stop()
			sound:Destroy()
		end
	end
	table.clear(self._sounds)
	for _, sound in self._looped do
		if sound.Parent ~= nil then
			sound:Stop()
			sound:Destroy()
		end
	end
	table.clear(self._looped)
	table.clear(self._lastAt)
end

function AudioController.lastCue(self: State): string?
	return self._lastCue
end

function AudioController.getSoundCount(_self: State): number
	local count = 0
	for _, child in SoundService:GetChildren() do
		if string.sub(child.Name, 1, 4) == "Cue_" then
			count += 1
		end
	end
	return count
end

return AudioController
