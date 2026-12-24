-- Project verification: structure, Rojo project consistency, version consistency, secret scan
-- and workflow safety invariants. Run from the repository root:
--   lune run scripts/verify-project.luau

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")

local errors = {}
local checkCount = 0

local function check(condition, message)
	checkCount += 1
	if not condition then
		table.insert(errors, message)
	end
	return condition
end

local function exists(path)
	return fs.isFile(path) or fs.isDir(path)
end

local function readText(path)
	return fs.readFile(path)
end

local function normalize(path)
	return (string.gsub(path, "/+$", ""))
end

-- ---------------------------------------------------------------------------
-- 1. Required files
-- ---------------------------------------------------------------------------

local REQUIRED_FILES = {
	".gitignore",
	".editorconfig",
	".luaurc",
	"VERSION",
	"rokit.toml",
	"wally.toml",
	"wally.lock",
	"stylua.toml",
	"selene.toml",
	"default.project.json",
	"test.project.json",
	"src/server/init.server.luau",
	"src/client/init.client.luau",
	"src/shared/init.luau",
	"src/shared/Game/RailPath.luau",
	"src/shared/Config/GameConfig.luau",
	"src/server/systems/ExpeditionService.luau",
	"src/server/systems/HarvestService.luau",
	"src/server/World/IslandBuilder.luau",
	"src/server/World/RailBuilder.luau",
	"src/server/Train/TrainAssembler.luau",
	"src/server/Train/TrainMotion.luau",
	"src/server/Security/RemoteGuard.luau",
	"src/server/Security/Validators.luau",
	"src/client/Controllers/TrainRideController.luau",
	"src/client/Screens/HarvestHud.luau",
	"tests/unit/RailPath.test.luau",
	"tests/run-unit.luau",
	"tests/run-mock.luau",
	"tests/run-headless.luau",
	"tests/headless/FakeRoblox.luau",
	"tests/headless/ModuleLoader.luau",
	"tests/headless/ServerHarness.luau",
	"tests/headless/FullLoop.test.luau",
	"tests/framework/Test.luau",
	"tests/cloud/Run.luau",
	"scripts/cloud/main.luau",
	"scripts/cloud/Cli.luau",
	"scripts/verify-project.luau",
	"scripts/build-asset.luau",
	"scripts/audit-assets.luau",
	"scripts/lib/Glb.luau",
	"scripts/lib/Png.luau",
	"scripts/validate-content.luau",
	"scripts/audit-exploits.luau",
	"scripts/generate-textures.py",
	"src/shared/Game/PerformanceConfig.luau",
	"src/shared/Game/ContentValidator.luau",
	"src/client/UI/LegacyChrome.luau",
	"tests/unit/PerformanceConfig.test.luau",
	"tests/unit/ContentValidator.test.luau",
	"tests/headless/Phase9Robustness.test.luau",
	"tests/headless/Phase9Audit.test.luau",
	"tests/headless/LegacyUI.test.luau",
	"docs/BLOCK_EXPRESS/PHASE9_ROBUSTESSE.md",
	"src/shared/Game/AssetBudget.luau",
	"assets/assets-budget.json",
	"src/assets/textures/biome_foret.png",
	"src/assets/textures/biome_desert.png",
	"src/assets/textures/biome_volcan.png",
	"src/assets/textures/biome_glace.png",
	"src/assets/textures/biome_celestes.png",
	"src/assets/textures/atlas_commun.png",
	"src/assets/textures/atlas_heros.png",
	"src/assets/textures/normal_foret.png",
	"src/assets/textures/normal_desert.png",
	"src/assets/textures/normal_volcan.png",
	"src/assets/textures/normal_glace.png",
	"src/assets/textures/ui_atlas.png",
	"tests/unit/AssetBudget.test.luau",
	"src/server/Data/ProfileTemplate.luau",
	"src/server/Data/Migrations.luau",
	"src/server/Data/ProfileStoreAdapter.luau",
	"src/server/systems/TrainService.luau",
	"tests/unit/ProfileTemplate.test.luau",
	"tests/unit/Migrations.test.luau",
	"tests/unit/ProfileStoreAdapter.test.luau",
	"tests/unit/TrainService.test.luau",
	"tests/run-save.luau",
	"src/shared/Game/TrainRules.luau",
	"src/shared/Game/HarvestRules.luau",
	"src/shared/Game/LootRules.luau",
	"src/shared/Game/SecretRules.luau",
	"src/shared/Game/EventRules.luau",
	"src/shared/Game/BiomeSecrets.luau",
	"src/shared/Game/BiomeKits.luau",
	"src/server/World/BiomeKit.luau",
	"tests/unit/Biomes.test.luau",
	"tests/headless/Biomes.test.luau",
	"tests/headless/Phase4.test.luau",
	"docs/BLOCK_EXPRESS/BIOMES_2_5.md",
	"docs/BLOCK_EXPRESS/HARVEST_RULES.md",
	"docs/BLOCK_EXPRESS/GUIDE_TEST_STUDIO.md",
	"docs/BLOCK_EXPRESS/ETAT_FINAL.md",
	"docs/BLOCK_EXPRESS/MODELES_VOXEL.md",
	"docs/BLOCK_EXPRESS/MODELES_VOXEL.html",
	"assets/BLOCK_EXPRESS/models/models-manifest.json",
	"src/shared/Game/QuestRules.luau",
	"src/shared/Game/ProceduralKit.luau",
	"src/shared/Game/VoxelModelDefs.luau",
	"src/server/World/VoxelModels.luau",
	"tests/unit/VoxelModelDefs.test.luau",
	"tests/headless/VoxelModels.test.luau",
	"src/shared/Game/TameRules.luau",
	"src/shared/Game/ExpositionRules.luau",
	"src/shared/Game/QuestViewModel.luau",
	"src/shared/Game/AudioDefs.luau",
	"src/shared/Config/BiomeDefs.luau",
	"src/shared/Config/QuestDefs.luau",
	"src/shared/Config/CreatureDefs.luau",
	"src/server/World/EnvironmentController.luau",
	"src/server/World/ForestKit.luau",
	"src/server/World/CreatureBuilder.luau",
	"src/server/systems/SecretService.luau",
	"src/server/systems/EventService.luau",
	"src/server/systems/QuestService.luau",
	"src/server/systems/CreatureService.luau",
	"src/server/systems/AudioService.luau",
	"src/client/Controllers/AudioController.luau",
	"src/client/Screens/QuestScreen.luau",
	"tests/unit/TrainRules.test.luau",
	"tests/unit/HarvestRules.test.luau",
	"tests/unit/BiomeDefs.test.luau",
	"tests/unit/LootRules.test.luau",
	"tests/unit/SecretRules.test.luau",
	"tests/unit/EventRules.test.luau",
	"tests/unit/QuestRules.test.luau",
	"tests/unit/ProceduralKit.test.luau",
	"tests/unit/TameRules.test.luau",
	"tests/unit/QuestViewModel.test.luau",
	"tests/unit/AudioDefs.test.luau",
	"tests/headless/QuestClient.test.luau",
	"tests/headless/Audio.test.luau",
	"tests/headless/Stats.test.luau",
	"tests/headless/Forest.test.luau",
	"tests/headless/Secret.test.luau",
	"tests/headless/Event.test.luau",
	"tests/headless/Quest.test.luau",
	"tests/headless/ForestKit.test.luau",
	"tests/headless/Creature.test.luau",
	"tests/headless/TrainAssembly.test.luau",
	"src/server/Train/CarEffects.luau",
	"src/shared/Game/TrainViewModel.luau",
	"src/client/Screens/TrainScreen.luau",
	"tests/unit/TrainViewModel.test.luau",
	"tests/headless/TrainClient.test.luau",
	"src/shared/Config/RecipeDefs.luau",
	"src/shared/Game/CraftRules.luau",
	"src/shared/Game/UnlockRules.luau",
	"src/shared/Game/ProgressionRules.luau",
	"src/shared/Game/GardenRules.luau",
	"src/shared/Game/DailyRules.luau",
	"src/shared/Game/DailyQuestRules.luau",
	"src/shared/Game/BestiaryViewModel.luau",
	"src/server/systems/ProgressionService.luau",
	"src/server/systems/CraftingService.luau",
	"src/server/systems/GardenService.luau",
	"src/server/systems/DailyRewardService.luau",
	"src/client/Screens/UpgradeScreen.luau",
	"src/client/Screens/BestiaryScreen.luau",
	"tests/unit/CraftRules.test.luau",
	"tests/unit/ProgressionRules.test.luau",
	"tests/unit/GardenRules.test.luau",
	"tests/unit/DailyRules.test.luau",
	"tests/unit/QuestPhase6.test.luau",
	"tests/unit/BestiaryViewModel.test.luau",
	"tests/unit/ProgressionSimulation.test.luau",
	"tests/headless/Crafting.test.luau",
	"tests/headless/Garden.test.luau",
	"tests/headless/Daily.test.luau",
	"tests/headless/DailyClient.test.luau",
	"tests/headless/UpgradeClient.test.luau",
	"tests/headless/BestiaryClient.test.luau",
	"docs/BLOCK_EXPRESS/PHASE6_PROGRESSION.md",
	"src/shared/Game/ConvoyRules.luau",
	"src/shared/Game/SocialRules.luau",
	"src/server/systems/BoardingService.luau",
	"src/server/systems/SocialService.luau",
	"src/client/Controllers/EmoteController.luau",
	"tests/unit/ConvoyRules.test.luau",
	"tests/unit/SocialRules.test.luau",
	"tests/headless/Multiplayer.test.luau",
	"tests/headless/Social.test.luau",
	"tests/headless/RemoteGuard.test.luau",
	"tests/headless/EmoteClient.test.luau",
	"docs/BLOCK_EXPRESS/PHASE7_MULTIPLAYER.md",
	"docs/BLOCK_EXPRESS/PHASE8_UI.md",
	"src/shared/UI/Strings.luau",
	"src/shared/UI/SettingsRules.luau",
	"src/shared/UI/LayoutRules.luau",
	"src/shared/UI/IconDefs.luau",
	"src/shared/UI/ShopDefs.luau",
	"src/shared/UI/InventoryView.luau",
	"src/shared/UI/BiomeMapView.luau",
	"src/shared/UI/LootDiff.luau",
	"src/shared/UI/NotificationQueue.luau",
	"src/server/systems/UIService.luau",
	"src/client/UI/Theme.luau",
	"src/client/UI/Components.luau",
	"src/client/UI/ScreenBase.luau",
	"src/client/Controllers/UIStateController.luau",
	"src/client/Controllers/UILocalizationController.luau",
	"src/client/Controllers/NotificationController.luau",
	"src/client/Controllers/ScreenManager.luau",
	"src/client/Screens/MainMenuScreen.luau",
	"src/client/Screens/InventoryScreen.luau",
	"src/client/Screens/BiomeMapScreen.luau",
	"src/client/Screens/ShopScreen.luau",
	"src/client/Screens/SettingsScreen.luau",
	"src/client/Screens/DepartureBoardScreen.luau",
	"src/client/Screens/LootScreen.luau",
	"tests/unit/Theme.test.luau",
	"tests/unit/SettingsRules.test.luau",
	"tests/unit/LayoutRules.test.luau",
	"tests/unit/UIStrings.test.luau",
	"tests/unit/UIModels.test.luau",
	"tests/headless/UIService.test.luau",
	"tests/headless/Phase8UI.test.luau",
	"scripts/generate-ui-assets.py",
	"assets/BLOCK_EXPRESS/ui/ui-manifest.json",
	"assets/BLOCK_EXPRESS/ui/logo.svg",
	"assets/BLOCK_EXPRESS/ui/map.svg",
	"assets/BLOCK_EXPRESS/chest/chest.rhai",
	"assets/BLOCK_EXPRESS/chest/chest.glb",
	"assets/BLOCK_EXPRESS/audio/audio-manifest.json",
	"scripts/generate-audio.py",
	"docs/BLOCK_EXPRESS/QUEST_SCREEN_AUDIO.md",
	".github/actions/setup/action.yml",
	".github/workflows/ci.yml",
	".github/workflows/cloud-tests.yml",
	".github/workflows/prepare-release.yml",
	".github/workflows/prepare-deployment.yml",
	".github/workflows/publish-production.yml",
	".github/workflows/backup.yml",
}

for _, path in REQUIRED_FILES do
	check(exists(path), "missing required file: " .. path)
end

-- Generated test audio assets: the manifest must list WAV files that exist and start with RIFF.
local manifestPath = "assets/BLOCK_EXPRESS/audio/audio-manifest.json"
if exists(manifestPath) then
	local manifestOk, manifest = pcall(serde.decode, "json", readText(manifestPath))
	check(
		manifestOk and type(manifest) == "table" and type(manifest.cues) == "table" and #manifest.cues >= 21,
		"audio-manifest.json: invalid manifest or fewer than 21 cues"
	)
	if manifestOk and type(manifest) == "table" and type(manifest.cues) == "table" then
		for _, entry in manifest.cues do
			local audioPath = "assets/BLOCK_EXPRESS/audio/" .. tostring(entry.file)
			if check(exists(audioPath), "missing generated audio file: " .. audioPath) then
				local content = readText(audioPath)
				check(
					string.sub(content, 1, 4) == "RIFF" and string.sub(content, 9, 12) == "WAVE",
					"invalid WAV header: " .. audioPath
				)
			end
		end
	end
end

-- Generated UI assets: 45 SVG icons, logo, map and their manifest.
local uiManifestPath = "assets/BLOCK_EXPRESS/ui/ui-manifest.json"
if check(exists(uiManifestPath), "missing UI manifest: " .. uiManifestPath) then
	local uiOk, uiManifest = pcall(serde.decode, "json", readText(uiManifestPath))
	check(uiOk and type(uiManifest) == "table", "ui-manifest.json: invalid JSON")
	if uiOk and type(uiManifest) == "table" then
		check(type(uiManifest.icons) == "table" and #uiManifest.icons == 45, "ui-manifest.json: expected 45 icons")
		if type(uiManifest.icons) == "table" then
			for _, entry in uiManifest.icons do
				local iconPath = "assets/BLOCK_EXPRESS/ui/" .. tostring(entry.file)
				if check(exists(iconPath), "missing generated UI icon: " .. iconPath) then
					local svg = readText(iconPath)
					check(string.find(svg, "<svg", 1, true) ~= nil, "invalid SVG icon: " .. iconPath)
				end
			end
		end
		for _, name in { "logo.svg", "map.svg" } do
			local artPath = "assets/BLOCK_EXPRESS/ui/" .. name
			if check(exists(artPath), "missing generated UI illustration: " .. artPath) then
				check(string.find(readText(artPath), "<svg", 1, true) ~= nil, "invalid SVG illustration: " .. artPath)
			end
		end
	end
end

-- ---------------------------------------------------------------------------
-- 2. Version consistency
-- ---------------------------------------------------------------------------

local version = normalize(string.gsub(readText("VERSION"), "%s+", ""))
check(string.match(version, "^%d+%.%d+%.%d+$") ~= nil, "VERSION must use x.y.z (got '" .. version .. "')")
local wallyVersion = string.match(readText("wally.toml"), 'version%s*=%s*"([^"]+)"')
check(
	wallyVersion == version,
	string.format("wally.toml version (%s) must match VERSION (%s)", tostring(wallyVersion), version)
)

-- ---------------------------------------------------------------------------
-- 3. Rojo project consistency
-- ---------------------------------------------------------------------------

local function collectProjectPaths(projectFile)
	local ok, decoded = pcall(serde.decode, "json", readText(projectFile))
	if not ok or type(decoded) ~= "table" or type(decoded.tree) ~= "table" then
		check(false, projectFile .. ": invalid JSON or missing tree")
		return {}
	end
	local paths = {}
	local function walk(node)
		if type(node) ~= "table" then
			return
		end
		local pathValue = node["$path"]
		if type(pathValue) == "string" then
			table.insert(paths, { path = normalize(pathValue), optional = false })
		elseif type(pathValue) == "table" then
			if type(pathValue.optional) == "string" then
				table.insert(paths, { path = normalize(pathValue.optional), optional = true })
			elseif type(pathValue.path) == "string" then
				table.insert(paths, { path = normalize(pathValue.path), optional = pathValue.optional == true })
			end
		end
		for key, child in node do
			if key ~= "$path" and type(child) == "table" then
				walk(child)
			end
		end
	end
	walk(decoded.tree)
	return paths
end

local defaultPaths = collectProjectPaths("default.project.json")
local testPaths = collectProjectPaths("test.project.json")

local defaultPathSet = {}
for _, entry in defaultPaths do
	defaultPathSet[entry.path] = true
	if not entry.optional then
		check(exists(entry.path), "default.project.json: required $path does not exist: " .. entry.path)
	end
end

local testPathSet = {}
for _, entry in testPaths do
	testPathSet[entry.path] = true
	if not entry.optional then
		check(exists(entry.path), "test.project.json: required $path does not exist: " .. entry.path)
	end
end

-- Every src/<folder> must be mapped by the Rojo projects so new code ships automatically.
for _, name in fs.readDir("src") do
	local path = "src/" .. name
	if fs.isDir(path) then
		check(defaultPathSet[path] == true, "src folder is not mapped in default.project.json: " .. path)
		check(testPathSet[path] == true, "src folder is not mapped in test.project.json: " .. path)
	end
end

-- The test place must contain everything the game place contains, plus the test modules.
for _, entry in defaultPaths do
	if not entry.optional then
		check(testPathSet[entry.path] == true, "test.project.json is missing a game path: " .. entry.path)
	end
end
check(testPathSet["tests/cloud"] == true, "test.project.json must map tests/cloud (ServerStorage.CloudTests)")
check(
	testPathSet["tests/framework"] == true,
	"test.project.json must map tests/framework (ServerStorage.TestFramework)"
)

-- ---------------------------------------------------------------------------
-- 4. Secret scan and .env files
-- ---------------------------------------------------------------------------

local SECRET_PATTERNS = {
	{ "Roblox session cookie prefix", "_|WARNING%-DO%-NOT%-SHARE" },
	{ "GitHub personal access token", "ghp_[%w]+" },
	{ "GitHub fine-grained token", "github_pat_[%w_]+" },
	{ "GitHub OAuth token", "gho_[%w]+" },
	{ "GitHub App token", "ghs_[%w]+" },
	{ "AWS access key id", "AKIA[%u%d]+" },
	{ "private key block", "BEGIN [%u ]*PRIVATE KEY" },
}

local SKIP_DIRS = {
	[".git"] = true,
	[".cache"] = true,
	build = true,
	Packages = true,
	DevPackages = true,
	ServerPackages = true,
	node_modules = true,
}

local SCAN_EXTENSIONS = {
	luau = true,
	lua = true,
	json = true,
	toml = true,
	yml = true,
	yaml = true,
	md = true,
	txt = true,
	sh = true,
	cfg = true,
	ini = true,
}

local function lineOfOffset(content, offset)
	local _, count = string.gsub(string.sub(content, 1, offset), "\n", "")
	return count + 1
end

local function scanFile(path, name)
	local extension = string.lower(string.match(name, "%.([%w]+)$") or "")
	local isDotfile = string.sub(name, 1, 1) == "."
	if not isDotfile and not SCAN_EXTENSIONS[extension] then
		return
	end
	local content = fs.readFile(path)
	if #content > 500000 then
		return
	end
	for _, secret in SECRET_PATTERNS do
		local foundAt = string.find(content, secret[2])
		if foundAt ~= nil then
			check(
				false,
				string.format("possible secret (%s) in %s:%d", secret[1], path, lineOfOffset(content, foundAt))
			)
		end
	end
	-- Hardcoded header values such as `x-api-key: abc123` (placeholders like <your-key> are allowed).
	local lineNumber = 0
	for line in string.gmatch(content .. "\n", "([^\n]*)\n") do
		lineNumber += 1
		local lowered = string.lower(line)
		local searchFrom = 1
		while true do
			local startAt = string.find(lowered, "x%-api%-key", searchFrom)
			if startAt == nil then
				break
			end
			local rest = string.sub(line, startAt + #"x-api-key")
			local value = string.match(rest, "^[\"']?%s*[:=]%s*[\"']?([%w_%-]+)")
			if value ~= nil then
				check(false, string.format("possible hardcoded x-api-key value in %s:%d", path, lineNumber))
				break
			end
			searchFrom = startAt + 1
		end
	end
end

local function walk(dir, callback)
	for _, name in fs.readDir(dir) do
		local path = if dir == "." then name else dir .. "/" .. name
		if fs.isDir(path) then
			if not SKIP_DIRS[name] then
				walk(path, callback)
			end
		elseif fs.isFile(path) then
			callback(path, name)
		end
	end
end

walk(".", function(path, name)
	if path == "scripts/verify-project.luau" then
		return
	end
	scanFile(path, name)
end)

for _, name in fs.readDir(".") do
	if name == ".env" or string.match(name, "^%.env%.") ~= nil then
		check(false, "environment file must not exist in the repository: " .. name)
	end
end

-- ---------------------------------------------------------------------------
-- 5. Workflow safety invariants
-- ---------------------------------------------------------------------------

local function triggerBlock(text)
	local lines = {}
	local inBlock = false
	for line in string.gmatch(text .. "\n", "([^\n]*)\n") do
		if not inBlock then
			if string.match(line, "^on:") ~= nil then
				inBlock = true
			end
		else
			if string.match(line, "^%S") ~= nil then
				break
			end
			table.insert(lines, line)
		end
	end
	return table.concat(lines, "\n")
end

local function readWorkflow(path)
	if not fs.isFile(path) then
		return nil
	end
	return readText(path)
end

local function checkPinnedActions(path, text)
	if text == nil then
		return
	end
	for line in string.gmatch(text .. "\n", "([^\n]*)\n") do
		local used = string.match(line, "^%s*%-?%s*uses:%s*([^%s#]+)")
		if used ~= nil and string.sub(used, 1, 2) ~= "./" then
			local sha = string.match(used, "@([0-9a-f]+)$")
			check(
				sha ~= nil and #sha == 40,
				string.format("%s: action '%s' must be pinned to a 40-character commit SHA", path, used)
			)
		end
	end
	check(string.find(text, "pull_request_target", 1, true) == nil, path .. ": pull_request_target is forbidden")
end

local ci = readWorkflow(".github/workflows/ci.yml")
local cloudTests = readWorkflow(".github/workflows/cloud-tests.yml")
local prepareRelease = readWorkflow(".github/workflows/prepare-release.yml")
local prepareDeployment = readWorkflow(".github/workflows/prepare-deployment.yml")
local publishProduction = readWorkflow(".github/workflows/publish-production.yml")
local backup = readWorkflow(".github/workflows/backup.yml")
local setupAction = readWorkflow(".github/actions/setup/action.yml")

for path, text in pairs({
	[".github/workflows/ci.yml"] = ci,
	[".github/workflows/cloud-tests.yml"] = cloudTests,
	[".github/workflows/prepare-release.yml"] = prepareRelease,
	[".github/workflows/prepare-deployment.yml"] = prepareDeployment,
	[".github/workflows/publish-production.yml"] = publishProduction,
	[".github/workflows/backup.yml"] = backup,
	[".github/actions/setup/action.yml"] = setupAction,
}) do
	check(text ~= nil, "missing workflow file: " .. path)
	checkPinnedActions(path, text)
end

if ci ~= nil then
	local triggers = triggerBlock(ci)
	check(string.find(triggers, "push:", 1, true) ~= nil, "ci.yml: must run on push")
	check(string.find(triggers, "pull_request:", 1, true) ~= nil, "ci.yml: must run on pull_request")
	check(string.find(triggers, "workflow_call:", 1, true) ~= nil, "ci.yml: must be reusable (workflow_call)")
	check(string.find(triggers, "workflow_dispatch:", 1, true) ~= nil, "ci.yml: must allow workflow_dispatch")
	for _, required in
		{
			"stylua --check",
			"selene",
			"luau-lsp analyze",
			"scripts/verify-project.luau",
			"tests/run-unit.luau",
			"tests/run-save.luau",
			"tests/run-mock.luau",
			"tests/run-headless.luau",
			"rojo build",
			"scripts/make-manifest.luau",
			"scripts/audit-assets.luau",
		}
	do
		check(string.find(ci, required, 1, true) ~= nil, "ci.yml: missing step containing '" .. required .. "'")
	end
	check(string.find(ci, "ROBLOX_", 1, true) == nil, "ci.yml: must not depend on Roblox variables or secrets")
	check(string.find(ci, "secrets.", 1, true) == nil, "ci.yml: must not use secrets")
	check(string.find(ci, "vars.", 1, true) == nil, "ci.yml: must not use repository or environment variables")
end

if cloudTests ~= nil then
	local triggers = triggerBlock(cloudTests)
	check(string.find(triggers, "workflow_dispatch:", 1, true) ~= nil, "cloud-tests.yml: must be manual")
	check(string.find(triggers, "push:", 1, true) == nil, "cloud-tests.yml: must not run on push")
	check(string.find(triggers, "pull_request", 1, true) == nil, "cloud-tests.yml: must not run on pull_request")
	check(string.find(triggers, "schedule:", 1, true) == nil, "cloud-tests.yml: must not run on schedule")
	check(
		string.find(cloudTests, "environment: test", 1, true) ~= nil,
		"cloud-tests.yml: must use the test environment"
	)
	check(
		string.find(cloudTests, "PUBLISH-TEST", 1, true) ~= nil,
		"cloud-tests.yml: must require PUBLISH-TEST confirmation"
	)
	check(string.find(cloudTests, "run-tests", 1, true) ~= nil, "cloud-tests.yml: must run the run-tests command")
	check(
		string.find(cloudTests, "if: always()", 1, true) ~= nil,
		"cloud-tests.yml: must upload reports even on failure"
	)
	check(
		string.find(cloudTests, "vars.ROBLOX_TEST_UNIVERSE_ID", 1, true) ~= nil,
		"cloud-tests.yml: must read the separate test universe variable"
	)
	check(
		string.find(cloudTests, "vars.ROBLOX_TEST_PLACE_ID", 1, true) ~= nil,
		"cloud-tests.yml: must read the separate test place variable"
	)
	check(
		string.find(cloudTests, "secrets.ROBLOX_API_KEY", 1, true) ~= nil,
		"cloud-tests.yml: must read the environment-scoped ROBLOX_API_KEY secret"
	)
	check(
		string.find(cloudTests, "vars.ROBLOX_UNIVERSE_ID", 1, true) == nil,
		"cloud-tests.yml: must never read production universe variable names"
	)
	check(
		string.find(cloudTests, "vars.ROBLOX_PLACE_ID", 1, true) == nil,
		"cloud-tests.yml: must never read production place variable names"
	)
	check(
		string.find(cloudTests, "vars.ROBLOX_PRODUCTION_", 1, true) == nil,
		"cloud-tests.yml: must never read production variable names"
	)
	check(
		string.find(cloudTests, "secrets.API_KEYS", 1, true) == nil,
		"cloud-tests.yml: must never use the repository API_KEYS secret"
	)
	check(
		string.find(cloudTests, "environment: production", 1, true) == nil,
		"cloud-tests.yml: must never use the production environment"
	)
	check(
		string.find(cloudTests, "if: needs.test-config.outputs.configured == 'true'", 1, true) ~= nil,
		"cloud-tests.yml: must skip cloud tests when the test environment is not configured"
	)
	check(
		string.find(cloudTests, "Cloud tests skipped", 1, true) ~= nil,
		"cloud-tests.yml: must report clearly when cloud tests are skipped"
	)
end

if prepareRelease ~= nil then
	local triggers = triggerBlock(prepareRelease)
	check(string.find(triggers, "workflow_dispatch:", 1, true) ~= nil, "prepare-release.yml: must be manual")
	check(string.find(triggers, "push:", 1, true) == nil, "prepare-release.yml: must not run on push")
	check(string.find(triggers, "pull_request", 1, true) == nil, "prepare-release.yml: must not run on pull_request")
	check(string.find(triggers, "schedule:", 1, true) == nil, "prepare-release.yml: must not run on schedule")
	check(string.find(prepareRelease, "--draft", 1, true) ~= nil, "prepare-release.yml: release must be a draft")
	check(
		string.find(prepareRelease, "uses: ./.github/workflows/ci.yml", 1, true) ~= nil,
		"prepare-release.yml: must run CI first"
	)
	check(
		string.find(prepareRelease, "scripts/cloud/main.luau", 1, true) == nil,
		"prepare-release.yml: must never publish to Roblox"
	)
	check(
		string.find(prepareRelease, "ROBLOX_", 1, true) == nil,
		"prepare-release.yml: must not use Roblox variables or secrets"
	)
	check(
		string.find(prepareRelease, "environment: production", 1, true) == nil,
		"prepare-release.yml: must not use the production environment"
	)
end

if prepareDeployment ~= nil then
	local triggers = triggerBlock(prepareDeployment)
	check(string.find(triggers, "workflow_dispatch:", 1, true) ~= nil, "prepare-deployment.yml: must be manual")
	check(string.find(triggers, "push:", 1, true) == nil, "prepare-deployment.yml: must not run on push")
	check(string.find(triggers, "pull_request", 1, true) == nil, "prepare-deployment.yml: must not run on pull_request")
	check(string.find(triggers, "schedule:", 1, true) == nil, "prepare-deployment.yml: must not run on schedule")
	check(
		string.find(prepareDeployment, "uses: ./.github/workflows/ci.yml", 1, true) ~= nil,
		"prepare-deployment.yml: must run CI first"
	)
	check(
		string.find(prepareDeployment, "ROBLOX_", 1, true) == nil,
		"prepare-deployment.yml: must not use Roblox variables or secrets"
	)
	check(
		string.find(prepareDeployment, "scripts/cloud/main.luau", 1, true) == nil,
		"prepare-deployment.yml: must never publish to Roblox"
	)
	check(
		string.find(prepareDeployment, "environment: production", 1, true) == nil,
		"prepare-deployment.yml: must not use the production environment"
	)
	check(
		string.find(prepareDeployment, "refs/heads/deploy/production", 1, true) ~= nil,
		"prepare-deployment.yml: must update the separate deploy/production branch"
	)
	check(
		string.find(prepareDeployment, "GITHUB_REF", 1, true) ~= nil,
		"prepare-deployment.yml: must check that it is dispatched from main"
	)
end

if publishProduction ~= nil then
	local triggers = triggerBlock(publishProduction)
	check(string.find(triggers, "workflow_dispatch:", 1, true) ~= nil, "publish-production.yml: must be manual")
	check(string.find(triggers, "push:", 1, true) == nil, "publish-production.yml: must not run on push")
	check(string.find(triggers, "pull_request", 1, true) == nil, "publish-production.yml: must not run on pull_request")
	check(string.find(triggers, "schedule:", 1, true) == nil, "publish-production.yml: must not run on schedule")
	check(
		string.find(publishProduction, "environment: production", 1, true) ~= nil,
		"publish-production.yml: must use the production environment"
	)
	check(
		string.find(publishProduction, "PUBLISH-PRODUCTION", 1, true) ~= nil,
		"publish-production.yml: must require the PUBLISH-PRODUCTION confirmation"
	)
	check(
		string.find(publishProduction, "scripts/cloud/main.luau publish", 1, true) ~= nil,
		"publish-production.yml: must publish through scripts/cloud/main.luau"
	)
	check(
		string.find(publishProduction, "--mode published", 1, true) ~= nil,
		"publish-production.yml: must pass --mode published"
	)
	check(
		string.find(publishProduction, "uses: ./.github/workflows/ci.yml", 1, true) ~= nil,
		"publish-production.yml: must run CI before publishing"
	)
	check(
		string.find(publishProduction, "sha256sum -c SHA256SUMS", 1, true) ~= nil,
		"publish-production.yml: must verify artifact checksums before publishing"
	)
	check(
		string.find(publishProduction, "vars.ROBLOX_PRODUCTION_UNIVERSE_ID", 1, true) ~= nil,
		"publish-production.yml: must read the production universe variable"
	)
	check(
		string.find(publishProduction, "vars.ROBLOX_PRODUCTION_PLACE_ID", 1, true) ~= nil,
		"publish-production.yml: must read the production place variable"
	)
	check(
		string.find(publishProduction, "secrets.ROBLOX_API_KEY", 1, true) ~= nil,
		"publish-production.yml: must read the production ROBLOX_API_KEY secret"
	)
	check(
		string.find(publishProduction, "secrets.API_KEYS", 1, true) == nil,
		"publish-production.yml: must not use the repository API_KEYS secret"
	)
	check(
		string.find(publishProduction, "ROBLOX_TEST_", 1, true) == nil,
		"publish-production.yml: must never read test configuration"
	)
	check(
		string.find(publishProduction, "environment: test", 1, true) == nil,
		"publish-production.yml: must never use the test environment"
	)
	check(
		string.find(publishProduction, "deploy/production", 1, true) ~= nil,
		"publish-production.yml: must default to the prepared deploy/production branch"
	)
end

if backup ~= nil then
	local triggers = triggerBlock(backup)
	check(string.find(triggers, "schedule:", 1, true) ~= nil, "backup.yml: must run on a schedule")
	check(string.find(triggers, "workflow_dispatch:", 1, true) ~= nil, "backup.yml: must be manually runnable")
	check(string.find(triggers, "push:", 1, true) == nil, "backup.yml: must not run on push")
	check(
		string.find(backup, "scripts/cloud/main.luau", 1, true) == nil,
		"backup.yml: must never call the Open Cloud CLI"
	)
	check(string.find(backup, "environment: production", 1, true) == nil, "backup.yml: must not use production secrets")
	check(string.find(backup, "ROBLOX_", 1, true) == nil, "backup.yml: must not use Roblox variables or secrets")
	check(string.find(backup, "--prerelease", 1, true) ~= nil, "backup.yml: backups must be prereleases")
end

if setupAction ~= nil then
	check(string.find(setupAction, "rokit", 1, true) ~= nil, ".github/actions/setup: must install Rokit")
	check(string.find(setupAction, "wally install", 1, true) ~= nil, ".github/actions/setup: must run wally install")
end

-- ---------------------------------------------------------------------------
-- Result
-- ---------------------------------------------------------------------------

if #errors > 0 then
	print(string.format("Project verification failed (%d checks, %d errors):", checkCount, #errors))
	for _, message in errors do
		print("  - " .. message)
	end
	process.exit(1)
end

print(string.format("Project verification passed (%d checks)", checkCount))
