-- Unit tests for the hand-designed Forêt island plan (BiomeDefs) and the island triangle budget.

local BiomeDefs = require("../../src/shared/Config/BiomeDefs")
local AssetBudget = require("../../src/shared/Game/AssetBudget")
local ProfileTemplate = require("../../src/server/Data/ProfileTemplate")

local VALID_CHARS = { ["."] = true, ["1"] = true, ["2"] = true }

local function inBounds(island, x: number, z: number): boolean
	local halfW = island.width / 2
	local halfD = island.depth / 2
	return x >= island.center.x - halfW
		and x <= island.center.x + halfW
		and z >= island.center.z - halfD
		and z <= island.center.z + halfD
end

return function(t)
	t:test("Forêt island plan is a valid hand-designed 20 x 20 voxel grid", function()
		local forest = BiomeDefs.Foret
		local island = forest.island
		t:equal(forest.id, "Foret")
		t:equal(forest.name, "Forêt de Sylve")
		t:equal(island.width, 160, "160 x 160 studs")
		t:equal(island.depth, 160)
		t:equal(island.cell, 8, "8-stud voxel columns")
		t:equal(island.grid, 20, "20 x 20 columns")
		t:equal(island.levelHeight, 4)
		t:deepEqual(island.center, { x = 44, y = 5, z = 600 })
		t:equal(#island.heightPlan, 20, "20 rows")
		for row, line in island.heightPlan do
			t:equal(#line, 20, string.format("row %d has 20 columns", row))
			for column = 1, 20 do
				local char = string.sub(line, column, column)
				t:isTrue(VALID_CHARS[char] == true, string.format("row %d column %d char '%s'", row, column, char))
			end
		end

		-- Raised rim all around and four corner peaks; the 18 x 18 interior is flat.
		for column = 1, 20 do
			t:isTrue(string.sub(island.heightPlan[1], column, column) ~= ".", "north rim")
			t:isTrue(string.sub(island.heightPlan[20], column, column) ~= ".", "south rim")
			t:isTrue(string.sub(island.heightPlan[2], column, column) ~= ".", "north inner rim")
			t:isTrue(string.sub(island.heightPlan[19], column, column) ~= ".", "south inner rim")
		end
		for row = 1, 20 do
			t:isTrue(string.sub(island.heightPlan[row], 1, 1) ~= ".", "west rim row " .. row)
			t:isTrue(string.sub(island.heightPlan[row], 20, 20) ~= ".", "east rim row " .. row)
		end
		t:equal(string.sub(island.heightPlan[1], 1, 2), "22", "north-west peak")
		t:equal(string.sub(island.heightPlan[1], 19, 20), "22", "north-east peak")
		t:equal(string.sub(island.heightPlan[20], 1, 2), "22", "south-west peak")
		t:equal(string.sub(island.heightPlan[20], 19, 20), "22", "south-east peak")
		for row = 3, 18 do
			for column = 2, 19 do
				t:equal(string.sub(island.heightPlan[row], column, column), ".", "flat clearing")
			end
		end

		-- Helper functions: levels, surface height and grid coordinates.
		local centerColumn, centerRow = BiomeDefs.cellAt(island, island.center.x, island.center.z)
		t:equal(centerColumn, 11)
		t:equal(centerRow, 11)
		t:equal(BiomeDefs.levelAt(island, island.center.x, island.center.z), 0)
		t:equal(BiomeDefs.surfaceY(island, island.center.x, island.center.z), 5, "flat surface at y = 5")
		t:equal(BiomeDefs.levelAt(island, -32, 524), 2, "corner peak")
		t:equal(BiomeDefs.surfaceY(island, -32, 524), 13, "peak top at y = 13")
		t:equal(BiomeDefs.levelAt(island, -30, 588), 1, "west rim")
		t:equal(BiomeDefs.surfaceY(island, -30, 588), 9)
		t:isNil(BiomeDefs.levelAt(island, -40, 600), "outside the island")
		t:isNil(BiomeDefs.levelAt(island, 500, 600))
		t:equal(BiomeDefs.terrainTriangles(island), 4800, "400 columns x 12 triangles")
	end)

	t:test("plan declares 4 Forêt resources, 2 chests and regions on flat ground", function()
		local forest = BiomeDefs.Foret
		local island = forest.island
		t:equal(#forest.resources, 4, "4 resource types")
		local byId: { [string]: any } = {}
		local nodeNames: { [string]: boolean } = {}
		local rareCount = 0
		for _, def in forest.resources do
			byId[def.id] = def
			t:isTrue(nodeNames[def.nodeName] ~= true, "unique node name " .. def.nodeName)
			nodeNames[def.nodeName] = true
			t:isTrue(table.find(ProfileTemplate.RESOURCES, def.id) ~= nil, def.id .. " is a profile resource")
			t:isTrue(inBounds(island, def.position.x, def.position.z), def.nodeName .. " inside the island")
			t:equal(BiomeDefs.levelAt(island, def.position.x, def.position.z), 0, def.nodeName .. " on flat ground")
			if def.rare then
				rareCount += 1
			end
		end
		t:equal(rareCount, 1, "one rare resource")
		t:isTrue(byId.Sporange ~= nil and byId.Sporange.name == "Sporange" and byId.Sporange.rare == false)
		t:isTrue(byId.FibreDeMousse ~= nil and byId.FibreDeMousse.name == "Fibre de Mousse")
		t:isTrue(byId.BoisDeSylve ~= nil and byId.BoisDeSylve.name == "Bois de Sylve")
		t:isTrue(
			byId.SeveCristalline ~= nil
				and byId.SeveCristalline.name == "Sève Cristalline"
				and byId.SeveCristalline.rare
		)

		t:equal(#forest.chests, 2, "2 chests")
		local visible, hidden = forest.chests[1], forest.chests[2]
		t:equal(visible.id, "Chest")
		t:equal(visible.kind, "path")
		t:isFalse(visible.hidden)
		t:equal(hidden.id, "ChestHidden")
		t:equal(hidden.kind, "hidden")
		t:isTrue(hidden.hidden)
		for _, chest in forest.chests do
			t:isTrue(inBounds(island, chest.position.x, chest.position.z), chest.id .. " inside the island")
			t:equal(BiomeDefs.levelAt(island, chest.position.x, chest.position.z), 0, chest.id .. " on flat ground")
			t:isTrue(string.find(chest.name, "Coffre", 1, true) ~= nil)
		end

		-- Secret de la Sylve: 3 totems, a Vault and Moussarbre, all reachable (under 60 studs).
		t:equal(#forest.totems, 3, "3 totems")
		local names: { [string]: boolean } = {}
		for index, totem in forest.totems do
			t:equal(totem.index, index)
			t:isTrue(names[totem.partName] ~= true, "unique totem part name")
			names[totem.partName] = true
			t:isTrue(inBounds(island, totem.position.x, totem.position.z), "totem inside the island")
			t:equal(BiomeDefs.levelAt(island, totem.position.x, totem.position.z), 0, "totem on flat ground")
			local cx, cz = forest.hiddenClearing.x, forest.hiddenClearing.z
			local dist = math.sqrt((totem.position.x - cx) ^ 2 + (totem.position.z - cz) ^ 2)
			t:isTrue(dist <= forest.hiddenClearing.radius, "totem in the hidden clearing")
			if index > 1 then
				local previous = forest.totems[index - 1]
				local gap = math.sqrt(
					(totem.position.x - previous.position.x) ^ 2 + (totem.position.z - previous.position.z) ^ 2
				)
				t:isTrue(gap <= 60, "totems less than 60 studs apart")
			end
		end
		for _, name in { "vault", "moussarbre" } do
			local point = if name == "vault" then forest.vault else forest.moussarbre
			t:isTrue(inBounds(island, point.x, point.z), name .. " inside the island")
			t:equal(BiomeDefs.levelAt(island, point.x, point.z), 0, name .. " on flat ground")
		end
		local vaultToTotem2 = math.sqrt(
			(forest.vault.x - forest.totems[2].position.x) ^ 2 + (forest.vault.z - forest.totems[2].position.z) ^ 2
		)
		t:isTrue(vaultToTotem2 <= 60, "vault less than 60 studs from a totem")

		local board = forest.returnBoard
		t:isTrue(inBounds(island, board.x, board.z))
		t:equal(BiomeDefs.levelAt(island, board.x, board.z), 0, "return board on flat ground")
		t:isTrue(inBounds(island, forest.clearing.x, forest.clearing.z))
		t:isTrue(inBounds(island, forest.hiddenClearing.x, forest.hiddenClearing.z))
		t:isTrue(inBounds(island, forest.waterfall.x, forest.waterfall.z))
		t:isTrue(inBounds(island, forest.stream.from.x, forest.stream.from.z))
		t:isTrue(inBounds(island, forest.stream.to.x, forest.stream.to.z))
	end)

	t:test("island triangle budget: 25 000 target, 30 000 ceiling", function()
		t:equal(AssetBudget.ISLAND_TARGET, 25000)
		t:equal(AssetBudget.ISLAND_MAX, 30000)
		local planned = BiomeDefs.terrainTriangles(BiomeDefs.Foret.island)
		local ok = AssetBudget.validateIslandTriangles(planned)
		t:equal(#ok.errors, 0)
		t:equal(#ok.warnings, 0)
		t:equal(ok.total, 4800)
		t:equal(ok.target, 25000)
		t:equal(ok.max, 30000)

		local atTarget = AssetBudget.validateIslandTriangles(25000)
		t:equal(#atTarget.errors, 0)
		t:equal(#atTarget.warnings, 0)
		local aboveTarget = AssetBudget.validateIslandTriangles(25001)
		t:equal(#aboveTarget.errors, 0)
		t:equal(#aboveTarget.warnings, 1)
		t:isTrue(string.find(aboveTarget.warnings[1], "above the target of 25000", 1, true) ~= nil)
		local atMax = AssetBudget.validateIslandTriangles(30000)
		t:equal(#atMax.errors, 0)
		t:equal(#atMax.warnings, 1)
		local aboveMax = AssetBudget.validateIslandTriangles(30001)
		t:equal(#aboveMax.errors, 1)
		t:isTrue(string.find(aboveMax.errors[1], "exceed the ceiling of 30000", 1, true) ~= nil)
		local invalid = AssetBudget.validateIslandTriangles(-1)
		t:equal(#invalid.errors, 1)
		local nan = AssetBudget.validateIslandTriangles(0 / 0)
		t:equal(#nan.errors, 1)
	end)
end
