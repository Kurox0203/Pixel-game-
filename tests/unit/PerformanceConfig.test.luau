-- Unit tests for the phase 9 performance contract: streaming tuning, scene/CPU/island/memory
-- budgets and the § 7 texture budget measured against the real PNG files and manifests.

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local PerformanceConfig = require("../../src/shared/Game/PerformanceConfig")
local Png = require("../../scripts/lib/Png")

local function decode(path: string): any
	return serde.decode("json", fs.readFile(path))
end

return function(t)
	t:test("streaming properties match the Rojo projects and reject unsafe radii", function()
		local properties = PerformanceConfig.workspaceProperties()
		t:isTrue(properties.StreamingEnabled)
		t:equal(properties.StreamingMinRadius, 256)
		t:equal(properties.StreamingTargetRadius, 1024)
		t:deepEqual(PerformanceConfig.validateStreaming(properties), {})
		for _, projectFile in { "default.project.json", "test.project.json" } do
			local project = decode(projectFile)
			local workspace = project.tree.Workspace
			t:isTrue(workspace ~= nil, projectFile .. " declares Workspace")
			t:deepEqual(PerformanceConfig.validateStreaming(workspace["$properties"]), {})
		end
		t:isTrue(#PerformanceConfig.validateStreaming(nil) == 1)
		local disabled = table.clone(properties)
		disabled.StreamingEnabled = false
		t:isTrue(#PerformanceConfig.validateStreaming(disabled) >= 1)
		local tooSmall = table.clone(properties)
		tooSmall.StreamingMinRadius = 32
		t:isTrue(#PerformanceConfig.validateStreaming(tooSmall) >= 1)
		local inverted = table.clone(properties)
		inverted.StreamingMinRadius = 512
		inverted.StreamingTargetRadius = 768
		t:isTrue(#PerformanceConfig.validateStreaming(inverted) >= 1)
		local tooFar = table.clone(properties)
		tooFar.StreamingTargetRadius = 4096
		t:isTrue(#PerformanceConfig.validateStreaming(tooFar) >= 1)
		local moved = table.clone(properties)
		moved.StreamingTargetRadius = 2048
		t:isTrue(#PerformanceConfig.validateStreaming(moved) >= 1, "must match the documented tuning")
	end)

	t:test("server CPU, island build, mobile memory and scene ceilings are enforced", function()
		local good = PerformanceConfig.validateMetrics({
			serverCpuAvgMs = 7.9,
			serverCpuPeakMs = 15,
			islandBuildSeconds = 1.95,
			mobileMemoryMB = 1190,
			scenes = {
				station = { total = 100000 },
				exploration = { total = 120000 },
				travel = { total = 90000 },
			},
		})
		t:isTrue(good.ok)
		t:equal(#good.errors, 0)
		t:equal(#good.warnings, 0)
		local bad = PerformanceConfig.validateMetrics({
			serverCpuAvgMs = 8.1,
			serverCpuPeakMs = 17,
			islandBuildSeconds = 2.1,
			mobileMemoryMB = 1201,
			scenes = {
				station = { total = 100001 },
				exploration = { total = 120001 },
				travel = { total = 90001 },
			},
		})
		t:isFalse(bad.ok)
		t:equal(#bad.errors, 6)
		t:equal(#bad.warnings, 1)
		t:isTrue(PerformanceConfig.validateMetrics(nil).ok == false)
		t:equal(PerformanceConfig.LIMITS.serverCpuAvgMs, 8)
		t:equal(PerformanceConfig.LIMITS.islandBuildSeconds, 2)
		t:equal(PerformanceConfig.LIMITS.mobileMemoryMB, 1200)
		t:equal(PerformanceConfig.SCENE_MOBILE_LIMITS.station, 100000)
		t:equal(PerformanceConfig.SCENE_MOBILE_LIMITS.exploration, 120000)
		t:equal(PerformanceConfig.SCENE_MOBILE_LIMITS.travel, 90000)
	end)

	t:test("texture manifest matches § 7 dimensions, PNG headers, Pixelated rule and one set per mesh", function()
		local manifest = decode("assets/assets-budget.json")
		local measured = {}
		for _, entry in manifest.textures do
			local info = Png.inspect(fs.readFile(entry.path))
			measured[entry.id] = info
			t:equal(info.bytes, entry.bytes, "byte size for " .. entry.id)
			t:equal(info.width, entry.width)
			t:equal(info.height, entry.height)
			t:equal(entry.pixelated, true)
			t:equal(entry.format, "png")
			if entry.role ~= "ui" then
				t:isTrue(entry.width <= 128 and entry.height <= 128, "3D texture <= 128 px: " .. entry.id)
			end
		end
		local result = PerformanceConfig.validateTextures(manifest.textures, measured)
		t:isTrue(result.ok, table.concat(result.errors, "; "))
		t:equal(#result.textures, 12)
		t:equal(#manifest.textures, 12)

		local function cloneTextures()
			local out = {}
			for index, entry in manifest.textures do
				out[index] = table.clone(entry)
			end
			return out
		end
		local oversized = cloneTextures()
		oversized[1].width = 256
		oversized[1].height = 256
		t:isFalse(PerformanceConfig.validateTextures(oversized).ok)
		local blurry = cloneTextures()
		blurry[1].pixelated = false
		local blurryResult = PerformanceConfig.validateTextures(blurry)
		t:isFalse(blurryResult.ok)
		t:isTrue(string.find(table.concat(blurryResult.errors, "\n"), "Pixelated", 1, true) ~= nil)
		local duplicateMesh = cloneTextures()
		duplicateMesh[1].mesh = "chest"
		duplicateMesh[2].mesh = "chest"
		t:isFalse(PerformanceConfig.validateTextures(duplicateMesh).ok)
		local wrongCount = cloneTextures()
		table.remove(wrongCount, 1) -- only 4 biome atlases
		local countResult = PerformanceConfig.validateTextures(wrongCount)
		t:isFalse(countResult.ok)
		t:isTrue(string.find(table.concat(countResult.errors, "\n"), "role 'biome' expects 5", 1, true) ~= nil)
		local wrongRole = cloneTextures()
		wrongRole[1].role = "decal"
		t:isFalse(PerformanceConfig.validateTextures(wrongRole).ok)
		local missing = cloneTextures()
		missing[1].width = 128
		missing[1].height = 128
		local measuredBad = {}
		measuredBad[missing[1].id] = { width = 64, height = 64, bytes = missing[1].bytes }
		t:isFalse(PerformanceConfig.validateTextures(missing, measuredBad).ok)
		t:isFalse(PerformanceConfig.validateTextures(nil).ok)
		local okPng = pcall(Png.inspect, "not a png")
		t:isFalse(okPng, "invalid PNG signature is rejected")
	end)
end
