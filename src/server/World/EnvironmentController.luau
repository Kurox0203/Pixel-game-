--!strict
-- Environment controller: applies the Forêt ambience for an event phase as attributes on the
-- island model (ambient mood, fog density/color, sound cue name, particle mode, spore rain flag)
-- and, when Roblox Lighting is available, a light fog tint. The client renders these attributes.
-- Audio assets are not imported yet: SoundAmbience is a cue name ready for a future sound layer.

export type Mood = {
	ambientMood: string,
	fogDensity: number,
	fogColor: { number },
	soundAmbience: string,
	particleMode: string,
	sporeRain: boolean,
}

local MOODS: { [string]: Mood } = {
	Idle = {
		ambientMood = "Clear",
		fogDensity = 0,
		fogColor = { 216, 240, 228 },
		soundAmbience = "forest_day",
		particleMode = "None",
		sporeRain = false,
	},
	Warning = {
		ambientMood = "SporeWarning",
		fogDensity = 0.15,
		fogColor = { 200, 232, 192 },
		soundAmbience = "forest_warning",
		particleMode = "Pollen",
		sporeRain = false,
	},
	Active = {
		ambientMood = "SporeRain",
		fogDensity = 0.35,
		fogColor = { 158, 230, 200 },
		soundAmbience = "forest_spore_rain",
		particleMode = "Spores",
		sporeRain = true,
	},
	Ending = {
		ambientMood = "SporeFade",
		fogDensity = 0.12,
		fogColor = { 192, 228, 204 },
		soundAmbience = "forest_day",
		particleMode = "Pollen",
		sporeRain = false,
	},
}

local EnvironmentController = {}

EnvironmentController.MOODS = MOODS

local function applyLighting(mood: Mood)
	pcall(function()
		local Lighting = game:GetService("Lighting")
		Lighting.FogEnd = 900 - mood.fogDensity * 600
		Lighting.FogStart = 200
		Lighting.FogColor = Color3.fromRGB(mood.fogColor[1], mood.fogColor[2], mood.fogColor[3])
	end)
end

-- Applies the ambience for an event phase ("Idle", "Warning", "Active", "Ending") to the island.
function EnvironmentController.apply(island: Instance, phase: string): Mood
	local mood = MOODS[phase] or MOODS.Idle
	island:SetAttribute("AmbientMood", mood.ambientMood)
	island:SetAttribute("FogDensity", mood.fogDensity)
	island:SetAttribute("FogColor", table.concat(mood.fogColor, ","))
	island:SetAttribute("SoundAmbience", mood.soundAmbience)
	island:SetAttribute("ParticleMode", mood.particleMode)
	island:SetAttribute("SporeRain", mood.sporeRain)
	applyLighting(mood)
	return mood
end

function EnvironmentController.reset(island: Instance): Mood
	return EnvironmentController.apply(island, "Idle")
end

return EnvironmentController
