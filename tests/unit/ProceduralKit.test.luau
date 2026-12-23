-- Unit tests for the procedural Forêt kit (15 models, mesh/tint rules, budgets, recipes).

local ProceduralKit = require("../../src/shared/Game/ProceduralKit")
local AssetBudget = require("../../src/shared/Game/AssetBudget")

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, item in value do
		copy[key] = deepCopy(item)
	end
	return copy
end

return function(t)
	t:test("Forêt kit defines ~15 models, all within their asset budgets with 4 tones per face", function()
		local models = ProceduralKit.FORET_MODELS
		t:isTrue(#models >= 15, "at least 15 models (got " .. #models .. ")")
		local ids: { [string]: boolean } = {}
		local categories: { [string]: boolean } = {}
		local totalParts = 0
		for _, model in models do
			t:isTrue(ids[model.id] ~= true, "unique kit id " .. model.id)
			ids[model.id] = true
			t:equal(ProceduralKit.get(model.id), model)
			categories[model.category] = true
			t:equal(model.tonesPerFace, 4, model.id .. " uses 4 tones per face")
			t:equal(model.meshParts, 0, model.id .. " is procedural (0 MeshParts)")
			t:equal(model.triangles, model.parts * 12, model.id .. " triangles = parts x 12")
			t:equal(#model.boxes, model.parts)
			t:equal(model.triangles, #model.boxes * 12)
			t:isTrue(AssetBudget.getAsset(model.category) ~= nil, model.id .. " category exists")
			totalParts += model.parts
			local result = ProceduralKit.validateModel(model, AssetBudget)
			t:equal(#result.errors, 0, table.concat(result.errors, "; "))
			t:equal(#result.warnings, 0, table.concat(result.warnings, "; "))
			t:isTrue(result.ok, model.id .. " passes its budget")
			for _, box in model.boxes do
				t:isTrue(#box.size == 3)
				t:isTrue(
					type(box.position.x) == "number"
						and type(box.position.y) == "number"
						and type(box.position.z) == "number"
				)
				t:isTrue(box.size[1] > 0 and box.size[2] > 0 and box.size[3] > 0)
				t:isTrue(ProceduralKit.PALETTE[box.color] ~= nil, "known palette color " .. tostring(box.color))
			end
		end
		t:isTrue(totalParts > 150 and totalParts < 260, "kit stays around 180 boxes")
		-- The main texture categories are covered: trees, mushrooms, interactive, chest, dock.
		for _, category in { "giant_tree", "giant_mushroom", "standard_tree", "interactive", "chest", "biome_dock" } do
			t:isTrue(categories[category] == true, "category covered: " .. category)
			t:isTrue(#ProceduralKit.forCategory(category) >= 1)
		end
		t:equal(#ProceduralKit.forCategory("giant_tree"), 2)
		t:equal(#ProceduralKit.forCategory("giant_mushroom"), 2)
		t:equal(#ProceduralKit.forCategory("chest"), 2)
		local all = ProceduralKit.validateAll(AssetBudget)
		t:equal(#all.errors, 0)
		t:equal(#all.warnings, 0)
		t:isTrue(all.ok)
	end)

	t:test("4 tints per face derive 4 ordered shades and clamp RGB values", function()
		local base = { 120, 100, 80 }
		local tones = ProceduralKit.tones(base)
		t:equal(#tones, 4)
		local previous = -1
		for index, tone in tones do
			t:isTrue(tone.r >= 0 and tone.r <= 255)
			t:isTrue(tone.g >= 0 and tone.g <= 255)
			t:isTrue(tone.b >= 0 and tone.b <= 255)
			t:isTrue(tone.r > previous, "tone " .. index .. " is lighter than the previous one")
			previous = tone.r
		end
		t:deepEqual(ProceduralKit.tint(base, 1), { r = 94, g = 78, b = 62 })
		t:deepEqual(ProceduralKit.tint(base, 2), { r = 108, g = 90, b = 72 })
		t:deepEqual(ProceduralKit.tint(base, 3), { r = 120, g = 100, b = 80 })
		t:deepEqual(ProceduralKit.tint(base, 4), { r = 134, g = 112, b = 90 })
		t:deepEqual(ProceduralKit.tint(base, 99), ProceduralKit.tint(base, 4), "tone index is clamped")
		t:deepEqual(ProceduralKit.tint(base, 0), ProceduralKit.tint(base, 1))
		t:deepEqual(ProceduralKit.tint(base, 0 / 0), ProceduralKit.tint(base, 3), "NaN tone falls back to base")
		t:deepEqual(ProceduralKit.tint({ 250, 10, 0 }, 4), { r = 255, g = 11, b = 0 }, "clamped to 0..255")
		local white = ProceduralKit.color("inconnu")
		t:deepEqual(white, { 255, 255, 255 }, "unknown color key falls back to white")
		t:deepEqual(ProceduralKit.color("trunk"), ProceduralKit.PALETTE.trunk)
	end)

	t:test("validateModel reports unknown categories, unknown colors and over-budget triangles", function()
		local valid = deepCopy(ProceduralKit.get("arbre_geant_sylve"))
		local unknownCategory = deepCopy(valid)
		unknownCategory.category = "not_a_category"
		t:isFalse(ProceduralKit.validateModel(unknownCategory).ok)
		t:isTrue(#ProceduralKit.validateModel(unknownCategory).errors >= 1)

		local badColor = deepCopy(valid)
		badColor.boxes[1].color = "not_a_color"
		local badColorResult = ProceduralKit.validateModel(badColor)
		t:isFalse(badColorResult.ok)
		t:isTrue(#badColorResult.errors >= 1)

		local oversized = deepCopy(valid)
		oversized.triangles = 99999
		oversized.parts = 8332
		oversized.boxes = table.create(8332, valid.boxes[1])
		local oversizedResult = ProceduralKit.validateModel(oversized)
		t:isFalse(oversizedResult.ok)
		t:isTrue(#oversizedResult.errors >= 1)

		local badTones = deepCopy(valid)
		badTones.tonesPerFace = 3
		t:isFalse(ProceduralKit.validateModel(badTones).ok)
	end)
end
