local fs = require("@lune/fs")
local serde = require("@lune/serde")
local AssetBudget = require("../../src/shared/Game/AssetBudget")
local Glb = require("../../scripts/lib/Glb")

local function hasMessage(messages: { string }, fragment: string): boolean
	for _, message in messages do
		if string.find(message, fragment, 1, true) ~= nil then
			return true
		end
	end
	return false
end

-- Sentinel: a Luau table literal cannot store nil, so tests use REMOVE to delete a field.
local REMOVE = {}

local function chestEntry(overrides: { [string]: any }?): { [string]: any }
	local entry: { [string]: any } = {
		id = "chest",
		name = "Coffre BLOCK EXPRESS",
		category = "chest",
		triangles = 132,
		meshParts = 1,
		tonesPerFace = 4,
		placeholder = false,
	}
	for key, value in overrides or {} do
		if value == REMOVE then
			entry[key] = nil
		else
			entry[key] = value
		end
	end
	return entry
end

local function scene(parts: { { name: string, triangles: number } }, avatars: number): { [string]: any }
	return { parts = parts, avatars = avatars }
end

return function(t)
	t:test("budget table matches the annex: chest, hero list, small decor, scenes", function()
		local chest = AssetBudget.getAsset("chest")
		t:isTrue(chest ~= nil, "chest row exists")
		t:isTrue(chest.target == 150 and chest.max == 350 and chest.maxMeshParts == 2, "chest 150 / 350 / 2 MeshParts")
		t:isTrue(chest.hero == true, "chest is in the closed hero list")
		t:isTrue(AssetBudget.getAsset("locomotive_t0").max == 2500, "locomotive T0 max 2500")
		t:isTrue(
			AssetBudget.getAsset("train_convoy").target == 9500 and AssetBudget.getAsset("train_convoy").max == 12000,
			"convoy 9500 / 12000"
		)
		t:isTrue(AssetBudget.getAsset("echo_legendary").max == 1500, "legendary Echo max 1500")
		t:isTrue(AssetBudget.getAsset("echo_common").max == 450, "common Echo max 450")
		t:isTrue(AssetBudget.getAsset("small_prop").max == 80, "small prop max 80")
		t:isTrue(AssetBudget.getAsset("voxel_unit").maxMeshParts == nil, "voxel unit has no MeshParts limit")
		t:isTrue(AssetBudget.getAsset("unknown") == nil, "unknown category is nil")

		local heroes = 0
		for _, row in AssetBudget.assets do
			if row.hero == true then
				heroes += 1
			end
		end
		t:isTrue(heroes == 4, "closed hero list has 4 rows (chest, Brio, locomotive T0, legendary Echo)")

		local station = AssetBudget.getScene("station")
		local exploration = AssetBudget.getScene("exploration")
		local travel = AssetBudget.getScene("travel")
		t:isTrue(
			station.target == 47000 and station.mobileMax == 100000 and station.pcMax == 200000,
			"Gare 47000 / 100000 / 200000"
		)
		t:isTrue(
			exploration.target == 55000 and exploration.mobileMax == 120000 and exploration.pcMax == 250000,
			"Exploration 55000 / 120000 / 250000"
		)
		t:isTrue(
			travel.target == 45000 and travel.mobileMax == 90000 and travel.pcMax == 180000,
			"Voyage 45000 / 90000 / 180000"
		)
		t:isTrue(AssetBudget.avatarTriangles == 2000, "avatar flat rate is 2000 triangles")
	end)

	t:test("chest: within budget, warning above target, error above max and MeshParts max", function()
		local ok = AssetBudget.validateAsset(chestEntry(), { triangles = 132, meshParts = 1 })
		t:isTrue(#ok.errors == 0, "132 triangles, 1 MeshPart: no error")
		t:isTrue(#ok.warnings == 0, "132 triangles: no warning")

		local warn = AssetBudget.validateAsset(chestEntry({ triangles = 200 }), { triangles = 200, meshParts = 1 })
		t:isTrue(#warn.errors == 0, "200 triangles: still under max")
		t:isTrue(hasMessage(warn.warnings, "above the target of 150"), "200 triangles warns above target")
		t:isTrue(hasMessage(warn.warnings, "max 350"), "warning names the max")

		local tooMany = AssetBudget.validateAsset(chestEntry({ triangles = 351 }), { triangles = 351, meshParts = 1 })
		t:isTrue(hasMessage(tooMany.errors, "exceed the max budget of 350"), "351 triangles fails")

		local atMax = AssetBudget.validateAsset(chestEntry({ triangles = 350 }), { triangles = 350, meshParts = 1 })
		t:isTrue(#atMax.errors == 0, "350 triangles is allowed")
		t:isTrue(hasMessage(atMax.warnings, "above the target"), "350 triangles warns")

		local parts = AssetBudget.validateAsset(chestEntry({ meshParts = 3 }), { triangles = 132, meshParts = 3 })
		t:isTrue(hasMessage(parts.errors, "3 MeshParts exceed the max of 2"), "3 MeshParts fails for the chest")

		local twoParts = AssetBudget.validateAsset(chestEntry({ meshParts = 2 }), { triangles = 132, meshParts = 2 })
		t:isTrue(#twoParts.errors == 0, "2 MeshParts is allowed")
	end)

	t:test("manifest values must match the measured GLB", function()
		local mismatch = AssetBudget.validateAsset(chestEntry(), { triangles = 131, meshParts = 2 })
		t:isTrue(
			hasMessage(mismatch.errors, "declared triangles 132 differ from the GLB (131)"),
			"triangle mismatch fails"
		)
		t:isTrue(hasMessage(mismatch.errors, "declared meshParts 1 differ from the GLB (2)"), "MeshPart mismatch fails")

		local measuredOnly = AssetBudget.validateAsset(
			chestEntry({ triangles = REMOVE, meshParts = REMOVE }),
			{ triangles = 400, meshParts = 1 }
		)
		t:isTrue(hasMessage(measuredOnly.errors, "triangles must be a non-negative integer"), "missing triangles fails")
		t:isTrue(
			hasMessage(measuredOnly.errors, "400 triangles exceed the max budget of 350"),
			"measured triangles are still checked"
		)
	end)

	t:test("tone rule: 4 default, 2 for small decor, 1 placeholder only, 16 hero only", function()
		t:isTrue(AssetBudget.checkTones("chest", 4, false) == nil, "4 tones allowed everywhere")
		t:isTrue(AssetBudget.checkTones("chest", 16, false) == nil, "16 tones allowed for hero asset")
		t:isTrue(AssetBudget.checkTones("echo_legendary", 16, false) == nil, "16 tones allowed for legendary Echo")
		t:isTrue(
			string.find(AssetBudget.checkTones("wagon", 16, false) or "", "closed hero asset list", 1, true) ~= nil,
			"16 tones refused for a wagon"
		)
		t:isTrue(AssetBudget.checkTones("small_prop", 2, false) == nil, "2 tones allowed for small decor")
		t:isTrue(
			string.find(AssetBudget.checkTones("chest", 2, false) or "", "small decor", 1, true) ~= nil,
			"2 tones refused for the chest"
		)
		t:isTrue(AssetBudget.checkTones("small_prop", 1, true) == nil, "1 tone allowed for a placeholder")
		t:isTrue(
			string.find(AssetBudget.checkTones("small_prop", 1, false) or "", "placeholder", 1, true) ~= nil,
			"1 tone refused without placeholder flag"
		)
		t:isTrue(
			string.find(AssetBudget.checkTones("small_prop", 3, false) or "", "1, 2, 4 or 16", 1, true) ~= nil,
			"3 tones refused"
		)
		t:isTrue(
			string.find(AssetBudget.checkTones("small_prop", 0, false) or "", "positive integer", 1, true) ~= nil,
			"0 tones refused"
		)
		t:isTrue(
			string.find(AssetBudget.checkTones("nope", 4, false) or "", "unknown category", 1, true) ~= nil,
			"unknown category refused"
		)

		local allowed = AssetBudget.validateAsset(chestEntry({ tonesPerFace = 16 }), { triangles = 132, meshParts = 1 })
		t:isTrue(#allowed.errors == 0, "hero chest may use 16 tones")
		local refused = AssetBudget.validateAsset(
			chestEntry({ category = "wagon", tonesPerFace = 16 }),
			{ triangles = 1100, meshParts = 5 }
		)
		t:isTrue(hasMessage(refused.errors, "closed hero asset list"), "non-hero 16 tones fails through validateAsset")
		local missing =
			AssetBudget.validateAsset(chestEntry({ tonesPerFace = REMOVE }), { triangles = 132, meshParts = 1 })
		t:isTrue(hasMessage(missing.errors, "tonesPerFace must be a positive integer"), "missing tonesPerFace fails")
	end)

	t:test("unknown category, missing fields and invalid numbers are rejected", function()
		local unknown = AssetBudget.validateAsset(chestEntry({ category = "dragon" }), nil)
		t:isTrue(hasMessage(unknown.errors, "unknown category 'dragon'"), "unknown category fails")
		local missingCategory = AssetBudget.validateAsset(chestEntry({ category = REMOVE }), nil)
		t:isTrue(hasMessage(missingCategory.errors, "missing category"), "missing category fails")
		local noId = AssetBudget.validateAsset(chestEntry({ id = "" }), nil)
		t:isTrue(hasMessage(noId.errors, "missing id"), "empty id fails")
		local negative = AssetBudget.validateAsset(chestEntry({ triangles = -1, meshParts = 1.5 }), nil)
		t:isTrue(hasMessage(negative.errors, "triangles must be a non-negative integer"), "negative triangles fail")
		t:isTrue(hasMessage(negative.errors, "meshParts must be a non-negative integer"), "fractional MeshParts fail")
	end)

	t:test("scene budgets: avatar flat rate, target warning, mobile ceiling error", function()
		local explorationParts = {
			{ name = "terrain", triangles = 21500 },
			{ name = "convoy", triangles = 9500 },
			{ name = "island approach", triangles = 5600 },
			{ name = "rails and dock", triangles = 2000 },
		}
		local ok = AssetBudget.validateScene("exploration", scene(explorationParts, 8))
		t:isTrue(#ok.errors == 0 and #ok.warnings == 0, "8 avatars: 38600 + 16000 = 54600 <= 55000 target")
		t:isTrue(ok.total == 54600, "total adds 2000 triangles per avatar")

		local warn = AssetBudget.validateScene("exploration", scene(explorationParts, 12))
		t:isTrue(#warn.errors == 0, "12 avatars: 62600 still under the mobile ceiling")
		t:isTrue(hasMessage(warn.warnings, "above the target of 55000"), "62600 warns above target")

		local overMobile = AssetBudget.validateScene(
			"exploration",
			scene({
				{ name = "terrain", triangles = 100000 },
				{ name = "convoy", triangles = 9500 },
			}, 8)
		)
		t:isTrue(hasMessage(overMobile.errors, "exceed the mobile ceiling of 120000"), "125500 fails on mobile ceiling")

		local stationOk = AssetBudget.validateScene(
			"station",
			scene({
				{ name = "station building", triangles = 12000 },
				{ name = "convoy", triangles = 9500 },
				{ name = "rails", triangles = 1500 },
			}, 8)
		)
		t:isTrue(#stationOk.errors == 0 and #stationOk.warnings == 0, "station 39000 <= 47000 target")

		local travelOk = AssetBudget.validateScene(
			"travel",
			scene({
				{ name = "convoy", triangles = 9500 },
				{ name = "corridor", triangles = 2000 },
				{ name = "island backdrop", triangles = 15000 },
			}, 5)
		)
		t:isTrue(#travelOk.errors == 0 and #travelOk.warnings == 0, "travel 36500 <= 45000 target")

		local unknown = AssetBudget.validateScene("battle", scene({}, 0))
		t:isTrue(hasMessage(unknown.errors, "unknown scene"), "unknown scene fails")
		local noParts = AssetBudget.validateScene("station", { avatars = 1 })
		t:isTrue(hasMessage(noParts.errors, "parts must be an array"), "missing parts fails")
		local badPart = AssetBudget.validateScene("station", scene({ { name = "broken" } }, 0))
		t:isTrue(hasMessage(badPart.errors, "has no valid triangles"), "part without triangles fails")
	end)

	t:test("manifest validation: schema, duplicates, measured map and declared scenes", function()
		local manifest = {
			schema = 1,
			assets = { chestEntry() },
		}
		local ok = AssetBudget.validateManifest(manifest, { chest = { triangles = 132, meshParts = 1 } })
		t:isTrue(ok.ok == true, "valid manifest passes")
		t:isTrue(#ok.assets == 1 and ok.assets[1].status == "ok", "one asset with status ok")
		t:isTrue(ok.assets[1].target == 150 and ok.assets[1].max == 350, "row budget is reported")

		local warn = AssetBudget.validateManifest(
			{ schema = 1, assets = { chestEntry({ triangles = 200 }) } },
			{ chest = { triangles = 200, meshParts = 1 } }
		)
		t:isTrue(
			warn.ok == true and warn.assets[1].status == "warn" and #warn.warnings == 1,
			"above target: warning only"
		)

		local fail = AssetBudget.validateManifest(
			{ schema = 1, assets = { chestEntry({ triangles = 400 }) } },
			{ chest = { triangles = 400, meshParts = 1 } }
		)
		t:isTrue(fail.ok == false and fail.assets[1].status == "error", "above max: manifest fails")

		local badSchema = AssetBudget.validateManifest({ schema = 2, assets = { chestEntry() } }, nil)
		t:isTrue(hasMessage(badSchema.errors, "schema must be 1"), "bad schema fails")

		local empty = AssetBudget.validateManifest({ schema = 1, assets = {} }, nil)
		t:isTrue(hasMessage(empty.errors, "non-empty array"), "empty asset list fails")

		local duplicate = AssetBudget.validateManifest({ schema = 1, assets = { chestEntry(), chestEntry() } }, nil)
		t:isTrue(hasMessage(duplicate.errors, "duplicate asset id 'chest'"), "duplicate id fails")

		local withScene = AssetBudget.validateManifest({
			schema = 1,
			assets = { chestEntry() },
			scenes = {
				station = scene({ { name = "station building", triangles = 12000 } }, 8),
				exploration = scene({ { name = "terrain", triangles = 110000 } }, 8),
			},
		}, { chest = { triangles = 132, meshParts = 1 } })
		t:isTrue(withScene.ok == false, "scene over mobile ceiling fails the manifest")
		t:isTrue(withScene.scenes.station ~= nil and #withScene.scenes.station.errors == 0, "station scene passes")
		t:isTrue(
			withScene.scenes.exploration ~= nil and #withScene.scenes.exploration.errors == 1,
			"exploration scene fails"
		)
		t:isTrue(
			hasMessage(withScene.errors, "exploration: 126000 triangles exceed the mobile ceiling of 120000"),
			"scene error is aggregated"
		)
	end)

	t:test("GLB inspector: chest.glb is 132 triangles, 1 primitive, COLOR_0", function()
		local info = Glb.inspect(fs.readFile("assets/BLOCK_EXPRESS/chest/chest.glb"))
		t:isTrue(info.version == 2, "glTF 2.0")
		t:isTrue(info.triangles == 132, "132 triangles")
		t:isTrue(info.primitives == 1 and info.meshParts == 1, "1 primitive = 1 MeshPart")
		t:isTrue(info.meshes == 1 and info.nodes == 1, "1 mesh, 1 node")
		t:isTrue(
			info.materials == 1 and info.textures == 0 and info.images == 0,
			"one default material, no texture or image"
		)
		local hasColor = false
		local hasPosition = false
		for _, name in info.attributes do
			if name == "COLOR_0" then
				hasColor = true
			elseif name == "POSITION" then
				hasPosition = true
			end
		end
		t:isTrue(hasColor and hasPosition, "POSITION and COLOR_0 attributes are present")
		t:isTrue(info.bytes == #fs.readFile("assets/BLOCK_EXPRESS/chest/chest.glb"), "byte size matches the file")
	end)

	t:test("GLB inspector rejects truncated or non-GLB input", function()
		local shortOk, shortErr = pcall(Glb.inspect, "glTF")
		t:isTrue(not shortOk and string.find(tostring(shortErr), "too short", 1, true) ~= nil, "short buffer fails")
		local magicOk, magicErr = pcall(Glb.inspect, string.rep("x", 64))
		t:isTrue(not magicOk and string.find(tostring(magicErr), "bad magic", 1, true) ~= nil, "bad magic fails")
		local truncatedHeader = "glTF"
			.. string.char(2, 0, 0, 0)
			.. string.char(80, 0, 0, 0)
			.. string.char(200, 0, 0, 0)
			.. "JSON"
			.. "{}"
		local truncOk, truncErr = pcall(Glb.inspect, truncatedHeader)
		t:isTrue(
			not truncOk and string.find(tostring(truncErr), "truncated", 1, true) ~= nil,
			"truncated JSON chunk fails"
		)

		-- Minimal valid GLB: one mesh, one primitive, indices count 12 = 4 triangles (0-based accessors).
		local gltf = {
			asset = { version = "2.0", generator = "test" },
			accessors = {
				{ count = 8 },
				{ count = 12 },
			},
			meshes = {
				{ primitives = { { attributes = { POSITION = 0, COLOR_0 = 0 }, indices = 1 } } },
			},
			nodes = { {} },
		}
		local json = serde.encode("json", gltf)
		local pad = (4 - (#json % 4)) % 4
		json ..= string.rep(" ", pad)
		local function le(n: number): string
			return string.char(n % 256, (n // 256) % 256, (n // 65536) % 256, (n // 16777216) % 256)
		end
		local glb = "glTF" .. le(2) .. le(12 + 8 + #json) .. le(#json) .. "JSON" .. json .. le(0) .. le(0x004E4942)
		local minimal = Glb.inspect(glb)
		t:isTrue(minimal.triangles == 4, "indices count 12 = 4 triangles")
		t:isTrue(minimal.primitives == 1 and minimal.generator == "test", "primitive count and generator")
		t:isTrue(#minimal.attributes == 2 and minimal.attributes[1] == "COLOR_0", "attributes are sorted")
	end)

	t:test("repository manifest assets/assets-budget.json passes the audit against the real GLBs", function()
		local decoded, manifest = pcall(serde.decode, "json", fs.readFile("assets/assets-budget.json"))
		t:isTrue(decoded and type(manifest) == "table", "manifest is valid JSON")
		t:isTrue(manifest.schema == 1, "manifest schema is 1")
		t:isTrue(type(manifest.assets) == "table" and #manifest.assets >= 1, "manifest declares the chest")
		t:isTrue(
			type(manifest.updated) == "string" and string.match(manifest.updated, "^%d%d%d%d%-%d%d%-%d%d$") ~= nil,
			"updated is an ISO date"
		)

		local measured: { [string]: any } = {}
		for _, entry in manifest.assets do
			t:isTrue(fs.isFile(entry.source), "source exists: " .. tostring(entry.source))
			t:isTrue(fs.isFile(entry.glb), "GLB exists: " .. tostring(entry.glb))
			measured[entry.id] = Glb.inspect(fs.readFile(entry.glb))
		end
		local result = AssetBudget.validateManifest(manifest, measured)
		t:isTrue(result.ok, "manifest passes: " .. table.concat(result.errors, "; "))
		t:isTrue(#result.warnings == 0, "no warning: " .. table.concat(result.warnings, "; "))

		local chestResult = nil
		for _, asset in result.assets do
			if asset.id == "chest" then
				chestResult = asset
			end
		end
		t:isTrue(chestResult ~= nil, "chest asset is audited")
		t:isTrue(chestResult.triangles == 132, "chest declares 132 triangles")
		t:isTrue(measured.chest.triangles == 132, "chest GLB measures 132 triangles")
		t:isTrue(chestResult.meshParts == 1 and measured.chest.meshParts == 1, "chest uses 1 MeshPart")
		t:isTrue(chestResult.category == "chest", "chest uses the chest budget row")
		t:isTrue(chestResult.target == 150 and chestResult.max == 350, "chest budget is 150 / 350")
	end)
end
