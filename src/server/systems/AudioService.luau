--!strict
-- Server audio cue bus: owns the AudioCue RemoteEvent and broadcasts cue names (with an
-- optional world position) to clients. Client AudioController plays them with test assets.
-- Audio definitions live in ReplicatedStorage.Shared.Game.AudioDefs.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lifecycle = require(ReplicatedStorage.Shared.Core.Lifecycle)
local AudioDefs = require(ReplicatedStorage.Shared.Game.AudioDefs)

export type AudioApi = {
	play: (self: AudioApi, cue: string, position: Vector3?) -> boolean,
	playFor: (self: AudioApi, player: Player, cue: string) -> boolean,
}

local AudioService: Lifecycle.System = {
	name = "AudioService",
}

AudioService.init = function(context)
	local guard = context.guard :: any
	local logger: any = context.logger.child("Audio")
	local event: RemoteEvent = guard:createEvent("AudioCue")
	local lastPlayed: { [string]: number } = {}
	local MIN_INTERVAL = 0.05

	local api: AudioApi

	local function send(cueName: string, position: Vector3?, target: Player?): boolean
		local def = AudioDefs.get(cueName)
		if def == nil then
			return false
		end
		local now = os.clock()
		local key = cueName
		local previous = lastPlayed[key]
		if previous ~= nil and now - previous < MIN_INTERVAL then
			return false
		end
		lastPlayed[key] = now
		local payload: any = { cue = def.id }
		if position ~= nil then
			payload.position = { x = position.X, y = position.Y, z = position.Z }
		end
		if target ~= nil then
			event:FireClient(target, payload)
		else
			for _, player in Players:GetPlayers() do
				event:FireClient(player, payload)
			end
		end
		return true
	end

	api = {
		play = function(_self: AudioApi, cueName: string, position: Vector3?): boolean
			return send(cueName, position, nil)
		end,
		playFor = function(_self: AudioApi, player: Player, cueName: string): boolean
			return send(cueName, nil, player)
		end,
	}
	context.audio = api
	context.audioConnections = {}
	logger.info("Audio system initialized", { cues = #AudioDefs.ALL })
end

AudioService.stop = function(context)
	context.audio = nil
	context.audioConnections = nil
end

return AudioService
