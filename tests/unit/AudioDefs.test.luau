-- Unit tests for AudioDefs and the generated test WAV manifest: every cue exists in both, the
-- files are valid 16-bit PCM WAV (RIFF/WAVE, 22050 Hz mono) with the declared duration, and the
-- test rbxasset fallbacks are set until the upload in phase 8.

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local AudioDefs = require("../../src/shared/Game/AudioDefs")

local AUDIO_DIR = "assets/BLOCK_EXPRESS/audio/"

local function readU16(content: string, position: number): number
	return string.byte(content, position) + string.byte(content, position + 1) * 256
end

local function readU32(content: string, position: number): number
	return string.byte(content, position)
		+ string.byte(content, position + 1) * 256
		+ string.byte(content, position + 2) * 65536
		+ string.byte(content, position + 3) * 16777216
end

return function(t)
	t:test("21 cues: valid definitions, unique ids/files and known categories", function()
		t:isTrue(#AudioDefs.ALL >= 21, "expected at least 21 cues")
		local seenIds: { [string]: boolean } = {}
		local seenFiles: { [string]: boolean } = {}
		local categories = { ui = true, world = true, echo = true, ambience = true, train = true }
		for _, cue in AudioDefs.list() do
			t:isNil(seenIds[cue.id], "duplicate cue id " .. tostring(cue.id))
			t:isNil(seenFiles[cue.file], "duplicate cue file " .. tostring(cue.file))
			seenIds[cue.id] = true
			seenFiles[cue.file] = true
			t:isTrue(cue.category ~= nil and categories[cue.category] == true, "category for " .. cue.id)
			t:isTrue(cue.volume > 0 and cue.volume <= 1, "volume for " .. cue.id)
			t:isTrue(cue.playbackSpeed > 0 and cue.playbackSpeed <= 2, "speed for " .. cue.id)
			t:isTrue(cue.duration > 0 and cue.duration <= 2, "duration for " .. cue.id)
			t:isTrue(cue.maxDistance >= 0, "maxDistance for " .. cue.id)
			t:isTrue(string.sub(cue.testAssetId, 1, #"rbxasset://sounds/") == "rbxasset://sounds/")
			t:isTrue(type(cue.description) == "string" and #cue.description > 0)
			t:isTrue(AudioDefs.get(cue.id) == cue)
			t:isTrue(AudioDefs.exists(cue.id))
		end
		for _, id in
			{
				"ui_click",
				"ui_open",
				"quest_complete",
				"quest_claim",
				"harvest",
				"chest",
				"totem",
				"secret_solved",
				"event_warning",
				"event_active",
				"event_ending",
				"echo_discovered",
				"echo_curious",
				"echo_leave",
				"echo_tame",
				"echo_cry_common",
				"echo_cry_rare",
				"echo_cry_epic",
				"echo_cry_legendary",
				"train_whistle",
				"ambience_foret",
			}
		do
			t:isTrue(AudioDefs.exists(id), "missing cue " .. id)
		end
		t:isNil(AudioDefs.get("unknown_cue"))
		t:isFalse(AudioDefs.exists("unknown_cue"))
		t:isTrue(AudioDefs.isLocal("ui_click"))
		t:isFalse(AudioDefs.isLocal("harvest"))
		t:isTrue(AudioDefs.isLooped("ambience_foret"))
		t:isFalse(AudioDefs.isLooped("ui_click"))
		t:isTrue(AudioDefs.MAX_CONCURRENT >= 8)

		local payload = AudioDefs.payload("echo_tame", 1, 2, 3)
		t:deepEqual(payload, { cue = "echo_tame", position = { x = 1, y = 2, z = 3 } })
		t:deepEqual(AudioDefs.payload("ui_click"), { cue = "ui_click" })
		t:isNil(AudioDefs.payload("nope"))
	end)

	t:test("generated WAV files and manifest match AudioDefs", function()
		local manifest = serde.decode("json", fs.readFile(AUDIO_DIR .. "audio-manifest.json"))
		t:equal(manifest.sampleRate, 22050)
		t:equal(manifest.channels, 1)
		t:equal(manifest.bits, 16)
		t:equal(#manifest.cues, #AudioDefs.ALL)
		local byCue: { [string]: any } = {}
		for _, entry in manifest.cues do
			byCue[entry.cue] = entry
		end
		for _, cue in AudioDefs.ALL do
			local entry = byCue[cue.id]
			t:isTrue(entry ~= nil, "manifest entry for " .. cue.id)
			t:equal(entry.file, cue.file)
			t:equal(entry.category, cue.category)
			t:isTrue(math.abs(entry.duration - cue.duration) < 1e-6, "manifest duration for " .. cue.id)
			local content = fs.readFile(AUDIO_DIR .. cue.file)
			t:isTrue(#content >= 44, "WAV header for " .. cue.id)
			t:equal(string.sub(content, 1, 4), "RIFF")
			t:equal(string.sub(content, 9, 12), "WAVE")
			t:equal(string.sub(content, 13, 16), "fmt ")
			t:equal(readU16(content, 21), 1, "PCM format for " .. cue.id)
			t:equal(readU16(content, 23), 1, "mono for " .. cue.id)
			t:equal(readU32(content, 25), 22050, "sample rate for " .. cue.id)
			t:equal(readU16(content, 35), 16, "16-bit for " .. cue.id)
			local samples = (#content - 44) / 2
			local duration = samples / 22050
			t:isTrue(math.abs(duration - cue.duration) < 0.002, "WAV duration for " .. cue.id .. ": " .. duration)
			t:isTrue(entry.peak > 0.05 and entry.peak <= 1, "non-silent peak for " .. cue.id)
		end
	end)
end
