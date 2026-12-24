-- Unit tests for VoxelModelDefs: the 127 voxel models (GeoMeshy GLB) and the lookups that map
-- game ids (kits, biomes, Echoes, resources, veins, secrets, territories, train) to GLB ids.

local VoxelModelDefs = require("../../src/shared/Game/VoxelModelDefs")
local ProceduralKit = require("../../src/shared/Game/ProceduralKit")
local BiomeKits = require("../../src/shared/Game/BiomeKits")
local BiomeDefs = require("../../src/shared/Config/BiomeDefs")
local CreatureDefs = require("../../src/shared/Config/CreatureDefs")

local EXPECTED_GROUPS: { [string]: number } = {
	foret = 15,
	desert = 8,
	royaume_glace = 8,
	iles_celestes = 8,
	monde_volcanique = 8,
	echos = 25,
	train = 7,
	gare = 2,
	territoires = 5,
	ressources = 25,
	secrets = 16,
}

local BIOME_SLUGS: { [string]: string } = {
	Foret = "foret",
	Desert = "desert",
	RoyaumeGlace = "royaume_glace",
	IlesCelestes = "iles_celestes",
	MondeVolcanique = "monde_volcanique",
}

return function(t)
	t:test("catalog exposes 127 unique voxel models with valid sizes and triangle counts", function()
		local models = VoxelModelDefs.all()
		t:equal(VoxelModelDefs.count(), 127)
		t:equal(#models, 127)
		local ids: { [string]: boolean } = {}
		local groups: { [string]: number } = {}
		local totalTriangles = 0
		for _, model in models do
			t:isTrue(ids[model.id] ~= true, "unique model id " .. model.id)
			ids[model.id] = true
			t:equal(VoxelModelDefs.get(model.id), model)
			groups[model.group] = (groups[model.group] or 0) + 1
			t:isTrue(type(model.triangles) == "number" and model.triangles > 0, model.id .. " triangles")
			t:equal(model.triangles % 12, 0, model.id .. " triangles multiple of 12")
			t:isTrue(model.size.x > 0 and model.size.y > 0 and model.size.z > 0, model.id .. " size")
			t:isTrue(model.category ~= "", model.id .. " category")
			t:isTrue(model.gameId ~= "", model.id .. " gameId")
			totalTriangles += model.triangles
		end
		for group, count in EXPECTED_GROUPS do
			t:equal(groups[group], count, group .. " model count")
		end
		t:equal(totalTriangles, 107148)
		t:isNil(VoxelModelDefs.get("inconnu"))
		t:isNil(VoxelModelDefs.get(""))
	end)

	t:test("Forêt and biome kits map every procedural model to its GLB", function()
		for _, spec in ProceduralKit.FORET_MODELS do
			local def = VoxelModelDefs.forKit("Foret", spec.id)
			t:isTrue(def ~= nil, "Foret kit model " .. spec.id)
			if def ~= nil then
				t:equal(def.group, "foret")
				t:equal(def.gameId, spec.id)
			end
		end
		for _, biomeId in BiomeKits.BIOME_IDS do
			local specs = BiomeKits.modelsFor(biomeId)
			t:equal(#specs, 8, biomeId .. " biome kit size")
			for _, spec in specs do
				local def = VoxelModelDefs.forKit(biomeId, spec.id)
				t:isTrue(def ~= nil, biomeId .. " kit model " .. spec.id)
				if def ~= nil then
					t:equal(def.group, BIOME_SLUGS[biomeId])
					t:equal(def.gameId, spec.id)
				end
			end
		end
		t:isNil(VoxelModelDefs.forKit("Inconnu", "x"))
		t:isNil(VoxelModelDefs.forKit("Foret", "inconnu"))
	end)

	t:test("Echoes, resources, veins, secrets, territories and train lookups cover game ids", function()
		t:equal(#CreatureDefs.ALL, 25)
		for _, def in CreatureDefs.ALL do
			local voxel = VoxelModelDefs.forEcho(def.id)
			t:isTrue(voxel ~= nil, "Echo " .. def.id)
			if voxel ~= nil then
				t:equal(voxel.group, "echos")
				t:equal(voxel.id, string.lower(def.id))
			end
		end

		local biomes = BiomeDefs.ALL
		t:equal(#biomes, 5)
		local resources: { [string]: boolean } = {}
		for _, biome in biomes do
			local slug = BIOME_SLUGS[biome.id]
			t:isTrue(slug ~= nil, "known biome id " .. tostring(biome.id))
			local vein = VoxelModelDefs.forVein(biome.id)
			t:isTrue(vein ~= nil, "vein " .. biome.id)
			if vein ~= nil then
				t:equal(vein.id, "veine_" .. tostring(slug))
			end
			local territory = VoxelModelDefs.forTerritory(biome.id)
			t:isTrue(territory ~= nil, "territory " .. biome.id)
			if territory ~= nil then
				t:equal(territory.id, "ile_" .. tostring(slug))
				t:equal(territory.group, "territoires")
			end
			for _, kind in { "totem", "voute", "gardien" } do
				local secret = VoxelModelDefs.forSecret(biome.id, kind)
				t:isTrue(secret ~= nil, biome.id .. " secret " .. kind)
				if secret ~= nil then
					t:equal(secret.group, "secrets")
					t:equal(secret.id, kind .. "_" .. tostring(slug))
				end
			end
			for _, node in biome.resources do
				resources[node.id] = true
				local voxel = VoxelModelDefs.forResource(node.id)
				t:isTrue(voxel ~= nil, "resource node " .. node.id)
				if voxel ~= nil then
					t:equal(voxel.gameId, node.id)
					t:equal(voxel.group, "ressources")
				end
			end
		end
		local resourceCount = 0
		for _ in resources do
			resourceCount += 1
		end
		t:equal(resourceCount, 20, "20 unique resources mapped")

		local bell = VoxelModelDefs.windBell()
		t:isTrue(bell ~= nil)
		t:equal(bell.id, "cloche_vent")
		t:equal(VoxelModelDefs.chest(false).id, "coffre_chemin")
		t:equal(VoxelModelDefs.chest(true).id, "coffre_cache")

		for _, wagonId in { "maison", "atelier", "stockage", "laboratoire", "jardin", "exposition" } do
			local wagon = VoxelModelDefs.forWagon(wagonId)
			t:isTrue(wagon ~= nil, "wagon " .. wagonId)
			if wagon ~= nil then
				t:equal(wagon.id, "wagon_" .. wagonId)
				t:equal(wagon.group, "train")
			end
		end
		t:isNil(VoxelModelDefs.forWagon("inconnu"))
		t:isNil(VoxelModelDefs.forWagon("locomotive_t0"))

		local locomotive = VoxelModelDefs.forLocomotive(0)
		t:isTrue(locomotive ~= nil)
		t:equal(locomotive.id, "locomotive_t0")
		for tier = 1, 5 do
			t:isNil(VoxelModelDefs.forLocomotive(tier), "tier " .. tier .. " keeps the procedural look")
		end

		t:equal(VoxelModelDefs.STATION_BUILDING, "gare_station")
		t:equal(VoxelModelDefs.STATION_QUAY, "quai_gare")
		t:equal(VoxelModelDefs.get(VoxelModelDefs.STATION_QUAY).group, "gare")

		t:isNil(VoxelModelDefs.forSecret("Inconnu", "totem"))
		t:isNil(VoxelModelDefs.forSecret("Foret", "inconnu"))
		t:isNil(VoxelModelDefs.forResource("Inconnu"))
		t:isNil(VoxelModelDefs.forVein("Inconnu"))
		t:isNil(VoxelModelDefs.forTerritory("Inconnu"))
		t:isNil(VoxelModelDefs.forEcho("Inconnu"))
	end)
end
