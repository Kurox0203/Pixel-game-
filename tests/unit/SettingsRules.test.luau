local SettingsRules = require("../../src/shared/UI/SettingsRules")

return function(t)
	t:test("default and sanitized settings cover audio, graphics, language and tracked quest", function()
		local defaults = SettingsRules.defaultProfileUi()
		t:equal(defaults.language, "fr")
		t:equal(defaults.animations, true)
		t:equal(defaults.reducedParticles, false)
		t:equal(defaults.cameraShake, true)
		t:equal(defaults.quality, "Auto")
		t:equal(defaults.volumeMaster, 1)
		t:equal(defaults.volumeMusic, 1)
		t:equal(defaults.volumeSfx, 1)
		t:equal(defaults.trackedQuestId, "")

		local sanitized = SettingsRules.sanitize({
			language = "de",
			animations = "no",
			reducedParticles = true,
			cameraShake = false,
			quality = "Ultra",
			volumeMaster = 4,
			volumeMusic = -2,
			volumeSfx = 0 / 0,
			trackedQuestId = "bad id!",
		})
		t:equal(sanitized.language, "fr")
		t:equal(sanitized.animations, true)
		t:equal(sanitized.reducedParticles, true)
		t:equal(sanitized.cameraShake, false)
		t:equal(sanitized.quality, "Auto")
		t:equal(sanitized.volumeMaster, 1)
		t:equal(sanitized.volumeMusic, 0)
		t:equal(sanitized.volumeSfx, 1)
		t:equal(sanitized.trackedQuestId, "")

		t:equal(SettingsRules.sanitize({ language = "en", quality = "Performance" }).language, "en")
		t:equal(SettingsRules.sanitize({ language = "en", quality = "Performance" }).quality, "Performance")
		t:equal(SettingsRules.sanitize({ language = "en", quality = "Haute" }).quality, "Haute")
		t:equal(
			SettingsRules.sanitize({ trackedQuestId = "foret_2_premiere_recolte" }).trackedQuestId,
			"foret_2_premiere_recolte"
		)
	end)

	t:test("ensure repairs missing or malformed profile.ui", function()
		local profile = { ui = { language = "en", volumeSfx = 0.5, extra = "kept?" } }
		local ensured = SettingsRules.ensure(profile)
		t:equal(ensured.language, "en")
		t:equal(ensured.volumeSfx, 0.5)
		t:equal(ensured.extra, nil)
		t:isTrue(profile.ui == ensured)

		local fresh = {}
		local initial = SettingsRules.ensure(fresh)
		t:equal(initial.language, "fr")
		t:deepEqual(fresh.ui, SettingsRules.defaultProfileUi())
	end)

	t:test("apply merges a partial patch and rejects unknown values", function()
		local profile = { ui = SettingsRules.defaultProfileUi() }
		local updated = SettingsRules.apply(profile, {
			language = "en",
			animations = false,
			quality = "Performance",
			volumeMusic = 0.25,
			trackedQuestId = "foret_1_bienvenue",
			unknown = 12,
		})
		t:equal(updated.language, "en")
		t:equal(updated.animations, false)
		t:equal(updated.quality, "Performance")
		t:equal(updated.volumeMusic, 0.25)
		t:equal(updated.trackedQuestId, "foret_1_bienvenue")
		t:equal(updated.volumeMaster, 1, "untouched values stay")
		t:equal((updated :: any).unknown, nil)

		-- Invalid patch values are ignored, invalid tracked quest clears it.
		updated = SettingsRules.apply(profile, {
			language = "xx",
			quality = "Ultra",
			volumeMaster = 9,
			trackedQuestId = "",
		})
		t:equal(updated.language, "en")
		t:equal(updated.quality, "Performance")
		t:equal(updated.volumeMaster, 1)
		t:equal(updated.trackedQuestId, "")
		t:deepEqual(SettingsRules.apply({}, "bad"), SettingsRules.defaultProfileUi())
	end)

	t:test("volume steps, quality cycling and tracked quest helper", function()
		t:equal(SettingsRules.stepVolume(1, 1), 1)
		t:equal(SettingsRules.stepVolume(1, -1), 0.75)
		t:equal(SettingsRules.stepVolume(0.25, -1), 0)
		t:equal(SettingsRules.volumePercent(0.25), 25)
		t:equal(SettingsRules.cycleQuality("Auto", 1), "Haute")
		t:equal(SettingsRules.cycleQuality("Haute", 1), "Performance")
		t:equal(SettingsRules.cycleQuality("Performance", 1), "Auto")
		t:equal(SettingsRules.cycleQuality("Auto", -1), "Performance")
		local profile = {}
		t:equal(SettingsRules.setTrackedQuest(profile, "daily_1"), "daily_1")
		t:equal(profile.ui.trackedQuestId, "daily_1")
		t:equal(SettingsRules.setTrackedQuest(profile, "bad id"), "")
	end)
end
