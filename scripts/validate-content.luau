-- Validates all BLOCK EXPRESS content against ContentValidator and checks that every referenced
-- file exists (UI icons/illustrations, audio WAV cues, texture PNGs).
--
--   lune run scripts/validate-content.luau
--
-- Exit code 1 on any error, 0 when only warnings (for example biomes 2-5 not built yet).

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local ContentValidator = require("../src/shared/Game/ContentValidator")
local BiomeDefs = require("../src/shared/Config/BiomeDefs")
local QuestDefs = require("../src/shared/Config/QuestDefs")
local RecipeDefs = require("../src/shared/Config/RecipeDefs")
local CreatureDefs = require("../src/shared/Config/CreatureDefs")
local IconDefs = require("../src/shared/UI/IconDefs")
local AudioDefs = require("../src/shared/Game/AudioDefs")
local Strings = require("../src/shared/UI/Strings")
local AssetBudget = require("../src/shared/Game/AssetBudget")

local function decode(path: string): any
	if not fs.isFile(path) then
		return nil, "file not found: " .. path
	end
	local ok, value = pcall(serde.decode, "json", fs.readFile(path))
	if not ok then
		return nil, "invalid JSON in " .. path .. ": " .. tostring(value)
	end
	return value
end

local function main()
	local errors: { string } = {}
	local uiManifest, uiError = decode("assets/BLOCK_EXPRESS/ui/ui-manifest.json")
	if uiError ~= nil then
		table.insert(errors, uiError)
	end
	local audioManifest, audioError = decode("assets/BLOCK_EXPRESS/audio/audio-manifest.json")
	if audioError ~= nil then
		table.insert(errors, audioError)
	end
	local budgetManifest = decode("assets/assets-budget.json")

	-- Referenced files on disk.
	if type(uiManifest) == "table" then
		for _, icon in uiManifest.icons or {} do
			if type(icon) == "table" and type(icon.file) == "string" then
				local path = "assets/BLOCK_EXPRESS/ui/" .. icon.file
				if not fs.isFile(path) then
					table.insert(errors, "ui-manifest: missing file " .. path)
				end
			end
		end
		for _, illustration in uiManifest.illustrations or {} do
			if type(illustration) == "table" and type(illustration.file) == "string" then
				local path = "assets/BLOCK_EXPRESS/ui/" .. illustration.file
				if not fs.isFile(path) then
					table.insert(errors, "ui-manifest: missing file " .. path)
				end
			end
		end
	end
	if type(audioManifest) == "table" then
		for _, cue in audioManifest.cues or {} do
			if type(cue) == "table" and type(cue.file) == "string" then
				local path = "assets/BLOCK_EXPRESS/audio/" .. cue.file
				if not fs.isFile(path) then
					table.insert(errors, "audio-manifest: missing file " .. path)
				end
			end
		end
	end
	if type(budgetManifest) == "table" then
		for _, texture in budgetManifest.textures or {} do
			if type(texture) == "table" and type(texture.path) == "string" and not fs.isFile(texture.path) then
				table.insert(errors, "assets-budget: missing texture " .. texture.path)
			end
		end
	end

	local result = ContentValidator.validate({
		biomes = BiomeDefs,
		questDefs = QuestDefs,
		recipes = RecipeDefs,
		creatures = CreatureDefs,
		icons = IconDefs,
		audioDefs = AudioDefs,
		strings = Strings,
		uiManifest = uiManifest,
		audioManifest = audioManifest,
		assetBudget = AssetBudget,
	})
	for _, message in result.errors do
		table.insert(errors, message)
	end

	print("Content validation: BLOCK EXPRESS")
	print(
		string.format(
			"  biomes=%d quests=%d creatures=%d recipes=%d icons=%d audioCues=%d stringsChecked=%d",
			result.stats.biomes,
			result.stats.quests,
			result.stats.creatures,
			result.stats.recipes,
			result.stats.icons,
			result.stats.audioCues,
			result.stats.stringsChecked
		)
	)
	for _, message in result.warnings do
		print("  warning: " .. message)
	end
	for _, message in errors do
		print("  error:   " .. message)
	end
	local passed = #errors == 0
	print(
		string.format(
			"Content validation %s: %d error(s), %d warning(s)",
			if passed then "passed" else "FAILED",
			#errors,
			#result.warnings
		)
	)
	if not passed then
		process.exit(1)
	end
end

main()
