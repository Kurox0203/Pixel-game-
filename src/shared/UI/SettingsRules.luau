--!strict
-- BLOCK EXPRESS — player UI settings (phase 8, GDD part 4 § 10 Paramètres): audio volumes,
-- graphics quality and particle toggle, camera shake, UI animations, language FR/EN and the
-- quest followed in the HUD. Saved in profile.ui and persisted immediately by UIService.
-- Pure Luau: no Roblox APIs.

export type Settings = {
	language: string,
	animations: boolean,
	reducedParticles: boolean,
	cameraShake: boolean,
	quality: string,
	volumeMaster: number,
	volumeMusic: number,
	volumeSfx: number,
}

export type ProfileUi = Settings & { trackedQuestId: string }

local SettingsRules: any = {}

SettingsRules.LANGUAGES = { "fr", "en" }
SettingsRules.QUALITIES = { "Auto", "Haute", "Performance" }
SettingsRules.VOLUME_STEP = 0.25
SettingsRules.DEFAULTS = table.freeze({
	language = "fr",
	animations = true,
	reducedParticles = false,
	cameraShake = true,
	quality = "Auto",
	volumeMaster = 1,
	volumeMusic = 1,
	volumeSfx = 1,
})

local function contains(list: { string }, value: any): boolean
	return type(value) == "string" and table.find(list, value) ~= nil
end

local function finiteNumber(value: any, fallback: number): number
	if type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge then
		return math.clamp(value, 0, 1)
	end
	return fallback
end

local function booleanOr(value: any, fallback: boolean): boolean
	if type(value) == "boolean" then
		return value
	end
	return fallback
end

function SettingsRules.defaultProfileUi(): ProfileUi
	return {
		language = SettingsRules.DEFAULTS.language,
		animations = SettingsRules.DEFAULTS.animations,
		reducedParticles = SettingsRules.DEFAULTS.reducedParticles,
		cameraShake = SettingsRules.DEFAULTS.cameraShake,
		quality = SettingsRules.DEFAULTS.quality,
		volumeMaster = SettingsRules.DEFAULTS.volumeMaster,
		volumeMusic = SettingsRules.DEFAULTS.volumeMusic,
		volumeSfx = SettingsRules.DEFAULTS.volumeSfx,
		trackedQuestId = "",
	}
end

local function sanitizeTracked(value: any): string
	if type(value) ~= "string" then
		return ""
	end
	if #value > 64 or string.match(value, "^[%w_]*$") == nil then
		return ""
	end
	return value
end

function SettingsRules.sanitize(raw: any): ProfileUi
	local base = if type(raw) == "table" then raw else {}
	local language = if contains(SettingsRules.LANGUAGES, base.language)
		then base.language
		else SettingsRules.DEFAULTS.language
	local quality = if contains(SettingsRules.QUALITIES, base.quality)
		then base.quality
		else SettingsRules.DEFAULTS.quality
	return {
		language = language,
		animations = booleanOr(base.animations, SettingsRules.DEFAULTS.animations),
		reducedParticles = booleanOr(base.reducedParticles, SettingsRules.DEFAULTS.reducedParticles),
		cameraShake = booleanOr(base.cameraShake, SettingsRules.DEFAULTS.cameraShake),
		quality = quality,
		volumeMaster = finiteNumber(base.volumeMaster, SettingsRules.DEFAULTS.volumeMaster),
		volumeMusic = finiteNumber(base.volumeMusic, SettingsRules.DEFAULTS.volumeMusic),
		volumeSfx = finiteNumber(base.volumeSfx, SettingsRules.DEFAULTS.volumeSfx),
		trackedQuestId = sanitizeTracked(base.trackedQuestId),
	}
end

-- Ensures profile.ui exists and is valid, mutating the profile in place.
function SettingsRules.ensure(profile: any): ProfileUi
	if type(profile) ~= "table" then
		return SettingsRules.defaultProfileUi()
	end
	local current = if type(profile.ui) == "table" then profile.ui else {}
	local clean = SettingsRules.sanitize(current)
	profile.ui = clean
	return clean
end

-- Applies a partial patch from the client (UiUpdate). Unknown keys are ignored and every
-- value is clamped/validated. Returns the sanitized profile.ui.
function SettingsRules.apply(profile: any, patch: any): ProfileUi
	local ensured: any = SettingsRules.ensure(profile)
	local current: any = table.clone(ensured)
	if type(patch) == "table" then
		if contains(SettingsRules.LANGUAGES, patch.language) then
			current.language = patch.language
		end
		if type(patch.animations) == "boolean" then
			current.animations = patch.animations
		end
		if type(patch.reducedParticles) == "boolean" then
			current.reducedParticles = patch.reducedParticles
		end
		if type(patch.cameraShake) == "boolean" then
			current.cameraShake = patch.cameraShake
		end
		if contains(SettingsRules.QUALITIES, patch.quality) then
			current.quality = patch.quality
		end
		if type(patch.volumeMaster) == "number" then
			current.volumeMaster = finiteNumber(patch.volumeMaster, current.volumeMaster)
		end
		if type(patch.volumeMusic) == "number" then
			current.volumeMusic = finiteNumber(patch.volumeMusic, current.volumeMusic)
		end
		if type(patch.volumeSfx) == "number" then
			current.volumeSfx = finiteNumber(patch.volumeSfx, current.volumeSfx)
		end
		if patch.trackedQuestId ~= nil then
			current.trackedQuestId = sanitizeTracked(patch.trackedQuestId)
		end
	end
	local clean = SettingsRules.sanitize(current)
	if type(profile) == "table" then
		profile.ui = clean
	end
	return clean
end

function SettingsRules.setTrackedQuest(profile: any, questId: any): string
	local current = SettingsRules.ensure(profile)
	current.trackedQuestId = sanitizeTracked(questId)
	return current.trackedQuestId
end

function SettingsRules.volumePercent(value: number): number
	return math.floor(math.clamp(value, 0, 1) * 100 + 0.5)
end

function SettingsRules.stepVolume(value: number, direction: number): number
	local step = if type(direction) == "number" and direction < 0
		then -SettingsRules.VOLUME_STEP
		else SettingsRules.VOLUME_STEP
	local nextValue = math.clamp(value + step, 0, 1)
	return math.floor(nextValue * 100 + 0.5) / 100
end

function SettingsRules.cycleQuality(current: string, direction: number?): string
	local index = table.find(SettingsRules.QUALITIES, current) or 1
	local delta = if type(direction) == "number" and direction < 0 then -1 else 1
	local nextIndex = ((index - 1 + delta) % #SettingsRules.QUALITIES) + 1
	return SettingsRules.QUALITIES[nextIndex]
end

-- Builds the settings table sent to the client snapshot (without trackedQuestId separately
-- exposed, it is included for simplicity).
function SettingsRules.publicSettings(ui: any): ProfileUi
	return SettingsRules.sanitize(ui)
end

return table.freeze(SettingsRules)
