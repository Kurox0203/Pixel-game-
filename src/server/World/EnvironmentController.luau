--!strict
-- Environment controller: applies the biome ambience for an event phase as attributes on the
-- island model (ambient mood, fog density/color, sound cue name, particle mode, spore rain flag)
-- and, when Roblox Lighting is available, a light fog tint. The client renders these attributes.
-- Forêt values are unchanged; each other biome has its own palette and event ambience.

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

local function makeMood(
	ambientMood: string,
	fogDensity: number,
	fogColor: { number },
	soundAmbience: string,
	particleMode: string
): Mood
	return {
		ambientMood = ambientMood,
		fogDensity = fogDensity,
		fogColor = fogColor,
		soundAmbience = soundAmbience,
		particleMode = particleMode,
		sporeRain = false,
	}
end

local BIOME_MOODS: { [string]: { [string]: Mood } } = {
	Desert = {
		Idle = makeMood("DesertClear", 0.02, { 246, 224, 168 }, "ambience_desert", "None"),
		Warning = makeMood("SandWarning", 0.2, { 238, 204, 140 }, "event_warning", "Dust"),
		Active = makeMood("Sandstorm", 0.48, { 224, 178, 104 }, "ambience_desert", "Sand"),
		Ending = makeMood("SandFade", 0.14, { 236, 210, 152 }, "ambience_desert", "Dust"),
	},
	RoyaumeGlace = {
		Idle = makeMood("IceClear", 0.06, { 206, 232, 248 }, "ambience_glace", "None"),
		Warning = makeMood("AuroraWarning", 0.16, { 184, 214, 246 }, "event_warning", "Snow"),
		Active = makeMood("Aurora", 0.28, { 150, 222, 208 }, "ambience_glace", "Aurora"),
		Ending = makeMood("AuroraFade", 0.1, { 190, 224, 240 }, "ambience_glace", "Snow"),
	},
	IlesCelestes = {
		Idle = makeMood("SkyClear", 0.03, { 224, 236, 252 }, "ambience_celestes", "None"),
		Warning = makeMood("TreasureWarning", 0.12, { 250, 236, 190 }, "event_warning", "Sparkles"),
		Active = makeMood("GoldenIsland", 0.2, { 255, 226, 150 }, "ambience_celestes", "GoldSparkles"),
		Ending = makeMood("TreasureFade", 0.08, { 240, 236, 214 }, "ambience_celestes", "Sparkles"),
	},
	MondeVolcanique = {
		Idle = makeMood("VolcanoClear", 0.1, { 112, 92, 96 }, "ambience_volcan", "Embers"),
		Warning = makeMood("EruptionWarning", 0.22, { 128, 84, 72 }, "event_warning", "Ash"),
		Active = makeMood("Eruption", 0.42, { 150, 72, 48 }, "ambience_volcan", "Lava"),
		Ending = makeMood("EruptionFade", 0.18, { 112, 86, 84 }, "ambience_volcan", "Embers"),
	},
}

local EnvironmentController = {}

EnvironmentController.MOODS = MOODS
EnvironmentController.BIOME_MOODS = BIOME_MOODS

local function moodsFor(biomeId: string?): { [string]: Mood }
	if type(biomeId) == "string" and BIOME_MOODS[biomeId] ~= nil then
		return BIOME_MOODS[biomeId]
	end
	return MOODS
end

function EnvironmentController.ambienceCue(biomeId: string?): string
	local idle = moodsFor(biomeId).Idle
	return idle.soundAmbience
end

local function applyLighting(lightingMood: Mood)
	pcall(function()
		local Lighting = game:GetService("Lighting")
		Lighting.FogEnd = 900 - lightingMood.fogDensity * 600
		Lighting.FogStart = 200
		Lighting.FogColor = Color3.fromRGB(lightingMood.fogColor[1], lightingMood.fogColor[2], lightingMood.fogColor[3])
	end)
end

-- Applies the ambience for an event phase ("Idle", "Warning", "Active", "Ending") to the island.
-- biomeId defaults to Foret so existing callers and tests keep the original values.
function EnvironmentController.apply(island: Instance, phase: string, biomeId: string?): Mood
	local moods = moodsFor(biomeId)
	local currentMood = moods[phase] or moods.Idle
	island:SetAttribute("AmbientMood", currentMood.ambientMood)
	island:SetAttribute("FogDensity", currentMood.fogDensity)
	island:SetAttribute("FogColor", table.concat(currentMood.fogColor, ","))
	island:SetAttribute("SoundAmbience", currentMood.soundAmbience)
	island:SetAttribute("ParticleMode", currentMood.particleMode)
	island:SetAttribute("SporeRain", currentMood.sporeRain)
	applyLighting(currentMood)
	return currentMood
end

function EnvironmentController.reset(island: Instance, biomeId: string?): Mood
	return EnvironmentController.apply(island, "Idle", biomeId)
end

return EnvironmentController
