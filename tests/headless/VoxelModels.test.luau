-- Headless tests for the voxel model loader: when GLB templates are imported as MeshParts in
-- ReplicatedStorage.Assets.VoxelModels (one template per model id), islands, kits, quays, train
-- and Echoes use them. Any missing or unknown template keeps the procedural Parts fallback.

local Harness = require("./ServerHarness")
local VoxelModelDefs = require("../../src/shared/Game/VoxelModelDefs")
local ProceduralKit = require("../../src/shared/Game/ProceduralKit")
local CreatureDefs = require("../../src/shared/Config/CreatureDefs")

local function addTemplates(host, filter)
	local replicatedStorage = host:getService("ReplicatedStorage")
	local assets = host:newInstance("Folder")
	assets.Name = "Assets"
	assets.Parent = replicatedStorage
	local folder = host:newInstance("Folder")
	folder.Name = "VoxelModels"
	folder.Parent = assets
	local count = 0
	for _, def in VoxelModelDefs.all() do
		if filter == nil or filter(def) then
			local mesh = host:newInstance("MeshPart")
			mesh.Name = def.id
			mesh.Size = host.Vector3.new(def.size.x, def.size.y, def.size.z)
			mesh.CFrame = host.CFrame.new(0, def.size.y / 2, 0)
			mesh.Anchored = true
			mesh.Parent = folder
			count += 1
		end
	end
	return folder, count
end

local function isWhite(color): boolean
	return color.R == 1 and color.G == 1 and color.B == 1
end

local function colorNear(color, r, g, b, tolerance): boolean
	local limit = tolerance or 0.01
	return math.abs(color.R * 255 - r) <= limit
		and math.abs(color.G * 255 - g) <= limit
		and math.abs(color.B * 255 - b) <= limit
end

local function countNamed(root, name): number
	local count = 0
	for _, child in root:GetChildren() do
		if child.Name == name then
			count += 1
		end
	end
	return count
end

local function findModelInWorld(harness, name): Model?
	for _, island in harness.world:GetChildren() do
		local folder = island:FindFirstChild("Echoes")
		if folder ~= nil then
			local found = folder:FindFirstChild(name)
			if found ~= nil then
				return found
			end
		end
	end
	return nil
end

local function partsTriangleSum(root): number
	local total = 0
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") then
			local voxel = descendant:GetAttribute("VoxelTriangles")
			total += if type(voxel) == "number" then voxel else 12
		end
	end
	return total
end

local function depart(harness, player)
	local board = harness.station:FindFirstChild("DepartureBoard")
	harness:moveNear(player, board)
	harness:trigger(harness:prompt(board), player)
end

local function reachIsland(harness)
	harness:advanceUntilPhase("Travel", 35)
	harness:advanceUntilPhase("Exploring", 20)
	harness:advance(0.3)
end

return function(t)
	t:test("imported voxel templates replace the procedural models across the world", function()
		local templateFolder = nil
		local templateCount = 0
		local h = Harness.new({
			players = { "Alice" },
			setup = function(host)
				local folder, count = addTemplates(host, nil)
				templateFolder = folder
				templateCount = count
			end,
		})
		t:equal(templateCount, 127)
		-- Templates are only cloned: the source folder is untouched.
		t:equal(#templateFolder:GetChildren(), 127)

		-- Every island uses its voxel territory mesh instead of 400 terrain columns + dock/stream.
		local island = h.island
		t:equal(island:GetAttribute("TerrainSource"), "Voxel")
		t:equal(island:GetAttribute("TerrainVoxelModelId"), "ile_foret")
		local terrain = island:FindFirstChild("Terrain")
		t:isTrue(terrain ~= nil and terrain:IsA("MeshPart"))
		t:isTrue(terrain.Anchored and terrain.CanCollide and terrain.Locked)
		t:equal(terrain:GetAttribute("VoxelModelId"), "ile_foret")
		local terrainDef = VoxelModelDefs.get("ile_foret")
		t:equal(terrain:GetAttribute("VoxelTriangles"), terrainDef.triangles)
		-- Territory base at clearing top minus levelHeight (5 - 4 = 1), centered on the plan.
		t:isTrue(math.abs(terrain.Position.Y - (1 + terrainDef.size.y / 2)) < 0.01, "terrain base at y = 1")
		t:equal(island:FindFirstChild("Dock"), nil)
		t:equal(island:FindFirstChild("Stream"), nil)
		t:equal(island:FindFirstChild("Waterfall"), nil)
		t:equal(countNamed(island, "Ground_1_1"), 0)
		for _, biomeIsland in h.world:GetChildren() do
			if biomeIsland:IsA("Model") and string.sub(biomeIsland.Name, 1, 7) == "Island_" then
				t:equal(biomeIsland:GetAttribute("TerrainSource"), "Voxel", biomeIsland.Name .. " terrain")
				local mesh = biomeIsland:FindFirstChild("Terrain")
				t:isTrue(mesh ~= nil and mesh:IsA("MeshPart"), biomeIsland.Name .. " terrain mesh")
				if mesh ~= nil then
					local biomeId = biomeIsland:GetAttribute("BiomeId")
					t:equal(mesh:GetAttribute("VoxelModelId"), VoxelModelDefs.forTerritory(biomeId).id)
					t:equal(
						mesh.Position.Y,
						1 + VoxelModelDefs.forTerritory(biomeId).size.y / 2,
						biomeIsland.Name .. " terrain base"
					)
				end
			end
		end

		-- Resource nodes, vein, chests, totems, Vault, guardian and wind bells are MeshParts.
		local seveNode = island:FindFirstChild("Node_SeveCristalline")
		t:isTrue(seveNode ~= nil and seveNode:IsA("MeshPart"))
		t:equal(seveNode:GetAttribute("VoxelModelId"), "node_seve_cristalline")
		t:isTrue(isWhite(seveNode.Color), "voxel nodes are white so vertex colors show")
		t:equal(seveNode:GetAttribute("HitsLeft"), 3)
		t:isTrue(h:prompt(seveNode) ~= nil)
		local coopVein = island:FindFirstChild("CoopVein")
		t:isTrue(coopVein ~= nil and coopVein:IsA("MeshPart"))
		t:equal(coopVein:GetAttribute("VoxelModelId"), "veine_foret")
		local chestMeshes = 0
		for _, child in island:GetChildren() do
			local voxelId = child:GetAttribute("VoxelModelId")
			if type(voxelId) == "string" and string.sub(voxelId, 1, 7) == "coffre_" then
				t:isTrue(child:IsA("MeshPart"))
				chestMeshes += 1
			end
		end
		t:equal(chestMeshes, 2, "both Foret chests use voxel meshes")
		local totem1 = island:FindFirstChild("Totem_1")
		t:isTrue(totem1 ~= nil and totem1:IsA("MeshPart"))
		t:equal(totem1:GetAttribute("VoxelModelId"), "totem_foret")
		t:isTrue(isWhite(totem1.Color), "idle voxel totem keeps its vertex colors")
		local vault = island:FindFirstChild("Vault")
		t:isTrue(vault ~= nil and vault:IsA("MeshPart"))
		t:equal(vault:GetAttribute("VoxelModelId"), "voute_foret")
		t:isTrue(isWhite(vault.Color), "closed voxel vault keeps its vertex colors")
		local guardian = island:FindFirstChild("Moussarbre")
		t:isTrue(guardian ~= nil and guardian:IsA("MeshPart"))
		t:equal(guardian:GetAttribute("VoxelModelId"), "gardien_foret")
		t:equal(guardian.Transparency, 1)
		t:isFalse(guardian.CanCollide)
		local bell = h.world:FindFirstChild("Island_IlesCelestes"):FindFirstChild("Cloche_1")
		t:isTrue(bell ~= nil and bell:IsA("MeshPart"))
		t:equal(bell:GetAttribute("VoxelModelId"), "cloche_vent")

		-- Forêt kit: 15 MeshPart models, triangles counted from the GLB.
		local kit = island:FindFirstChild("KitForet")
		t:equal(kit:GetAttribute("MeshParts"), 15)
		t:equal(kit:GetAttribute("VoxelModelCount"), 15)
		t:equal(kit:GetAttribute("ProceduralModelCount"), 0)
		t:equal(kit:GetAttribute("Source"), "Voxel")
		local kitModels = 0
		local kitTriangles = 0
		for _, child in kit:GetChildren() do
			if child:IsA("Model") then
				kitModels += 1
				t:equal(child:GetAttribute("Source"), "Voxel")
				t:equal(child:GetAttribute("MeshParts"), 1)
				t:equal(child:GetAttribute("PartCount"), 1)
				local def = VoxelModelDefs.get(child:GetAttribute("VoxelModelId"))
				t:isTrue(def ~= nil, "kit model voxel id")
				if def ~= nil then
					t:equal(child:GetAttribute("Triangles"), def.triangles)
					kitTriangles += def.triangles
				end
				local mesh = child:FindFirstChild("Mesh")
				t:isTrue(mesh ~= nil and mesh:IsA("MeshPart"))
				t:isTrue(mesh.Anchored and not mesh.CanCollide and not mesh.CanQuery)
				t:isTrue(isWhite(mesh.Color))
			end
		end
		t:equal(kitModels, 15)
		t:equal(kit:GetAttribute("Triangles"), kitTriangles)
		t:equal(kitTriangles, 3480, "Forêt kit voxel triangles replaced the procedural budget")

		local biomeKit = h.world:FindFirstChild("Island_Desert"):FindFirstChild("KitDesert")
		t:isTrue(biomeKit ~= nil)
		t:equal(biomeKit:GetAttribute("VoxelModelCount"), 8)
		t:equal(biomeKit:GetAttribute("ProceduralModelCount"), 0)
		t:equal(biomeKit:GetAttribute("MeshParts"), 8)

		-- Station: quay 1 and modules 2-8 use the voxel quay; the station building stays procedural.
		local quay1 = h.station:FindFirstChild("Quay")
		t:equal(quay1:GetAttribute("Source"), "Voxel")
		t:equal(quay1:GetAttribute("MeshParts"), 1)
		t:isNil(quay1:FindFirstChild("QuayDeck"))
		local quayMesh = quay1:FindFirstChild("QuayMesh")
		t:isTrue(quayMesh ~= nil and quayMesh:IsA("MeshPart"))
		t:equal(quayMesh:GetAttribute("VoxelModelId"), "quai_gare")
		t:isTrue(quayMesh.CanCollide)
		for number = 2, 8 do
			local quay = h.station:FindFirstChild("Quay_" .. number)
			t:equal(quay:GetAttribute("Source"), "Voxel", "Quay_" .. number)
			t:equal(quay:GetAttribute("MeshParts"), 1)
			t:isNil(quay:FindFirstChild("QuayDeck"))
			t:isTrue(quay:FindFirstChild("QuayMesh") ~= nil)
		end
		t:isTrue(h.station:FindFirstChild("DepartureBoard") ~= nil, "station building stays procedural")
		for _, descendant in h.station:GetDescendants() do
			t:isTrue(descendant:GetAttribute("VoxelModelId") ~= "gare_station", "gare_station is not auto-placed")
		end

		-- Train at boot: T0 voxel locomotive + voxel Maison and Atelier wagons, floors and ride zones.
		local train = h.train
		t:isTrue(train ~= nil)
		t:equal(train:GetAttribute("Source"), "Voxel")
		t:equal(train:GetAttribute("MeshParts"), 3)
		-- Locomotive GLB + the invisible Root part (12 triangles) parented to the train model.
		t:equal(train:GetAttribute("LocomotiveTriangles"), VoxelModelDefs.get("locomotive_t0").triangles + 12)
		local locomotive = train:FindFirstChild("Locomotive")
		t:isTrue(locomotive ~= nil and locomotive:IsA("MeshPart"))
		t:equal(locomotive:GetAttribute("VoxelModelId"), "locomotive_t0")
		t:isFalse(locomotive.CanCollide)
		local car1 = train:FindFirstChild("Car_1")
		local car2 = train:FindFirstChild("Car_2")
		t:equal(car1:GetAttribute("Source"), "Voxel")
		t:equal(car1:GetAttribute("MeshParts"), 1)
		t:equal(car1:GetAttribute("CarModel"), "Maison")
		t:isNil(car1:FindFirstChild("LeftWallFront_1"))
		local wagonMesh = car1:FindFirstChild("WagonMesh_1")
		t:isTrue(wagonMesh ~= nil and wagonMesh:IsA("MeshPart"))
		t:equal(wagonMesh:GetAttribute("VoxelModelId"), "wagon_maison")
		t:isFalse(wagonMesh.CanCollide, "voxel shell never blocks riders")
		t:isTrue(car1:FindFirstChild("CarFloor_1") ~= nil, "colliding floor kept")
		t:isTrue(car1:FindFirstChild("RideZone_1") ~= nil, "invisible ride zone kept")
		t:equal(car1:GetAttribute("Triangles"), VoxelModelDefs.get("wagon_maison").triangles + 24)
		t:equal(car2:GetAttribute("CarModel"), "Atelier")
		t:equal(car2:FindFirstChild("WagonMesh_2"):GetAttribute("VoxelModelId"), "wagon_atelier")
		-- Total = loco GLB + Root + (wagon GLB + floor + ride zone) for both cars.
		local expectedTotal = VoxelModelDefs.get("locomotive_t0").triangles
			+ 12
			+ VoxelModelDefs.get("wagon_maison").triangles
			+ 24
			+ VoxelModelDefs.get("wagon_atelier").triangles
			+ 24
		t:equal(train:GetAttribute("Triangles"), expectedTotal)
		t:equal(train:GetAttribute("ConvoyTriangles"), expectedTotal)

		-- Echoes: all 25 rigs use their voxel Body; VFX and chroma trails stay procedural.
		local rigs = 0
		for _, def in CreatureDefs.ALL do
			local model = findModelInWorld(h, "Echo_" .. def.id)
			t:isTrue(model ~= nil, "rig " .. def.id)
			if model ~= nil then
				rigs += 1
				t:equal(model:GetAttribute("Source"), "Voxel")
				t:equal(model:GetAttribute("VoxelModelId"), string.lower(def.id))
				t:equal(model:GetAttribute("MeshParts"), 1)
				local body = model:FindFirstChild("Body")
				t:isTrue(body ~= nil and body:IsA("MeshPart"), def.id .. " voxel Body")
				t:equal(model.PrimaryPart, body)
				t:isTrue(isWhite(body.Color))
				t:equal(body:GetAttribute("VoxelTriangles"), VoxelModelDefs.forEcho(def.id).triangles)
				local partCount = 0
				local meshParts = 0
				for _, child in model:GetChildren() do
					if child:IsA("BasePart") then
						partCount += 1
						if child:IsA("MeshPart") then
							meshParts += 1
						end
					end
				end
				t:equal(partCount, model:GetAttribute("PartCount"), def.id .. " real part count")
				t:equal(meshParts, 1, def.id .. " single MeshPart")
				t:isTrue(model:GetAttribute("PartCount") < def.parts, def.id .. " fewer parts than procedural")
				t:equal(
					model:GetAttribute("Triangles"),
					VoxelModelDefs.forEcho(def.id).triangles + (partCount - 1) * 12,
					def.id .. " triangles"
				)
				t:isTrue(model:FindFirstChild("VFX_RainbowTrail1") ~= nil, def.id .. " chroma trail kept")
			end
		end
		t:equal(rigs, 25)
		t:isTrue(findModelInWorld(h, "Echo_Moussarbre"):FindFirstChild("VFX_Aura") ~= nil)
		t:isTrue(findModelInWorld(h, "Echo_Moussarbre"):FindFirstChild("VFX_Crown") ~= nil)
		t:isTrue(findModelInWorld(h, "Echo_Sylvocorne"):FindFirstChild("VFX_LightColumn") ~= nil)

		-- Secret: active state tints the voxel totem, open vault gets its gold tint.
		local alice = h.players[1]
		depart(h, alice)
		reachIsland(h)
		h.context.trainRuntime:updateProfile("Player_" .. tostring(alice.UserId), function(profile)
			profile.resources.SeveCristalline = 3
		end)
		h:moveNear(alice, totem1)
		h:advance(0.3)
		h:trigger(h:prompt(totem1), alice)
		t:isTrue(totem1:GetAttribute("Activated"))
		t:isTrue(colorNear(totem1.Color, 120, 230, 200), "lit voxel totem tinted")
		t:isTrue(isWhite(vault.Color), "vault still white while closed")
	end)

	t:test("missing templates keep the procedural fallback model by model", function()
		local h = Harness.new({
			players = { "Alice" },
			setup = function(host)
				addTemplates(host, function(def)
					return def.id == "moussarbre_kit" or def.id == "wagon_maison" or def.id == "sporrin"
				end)
			end,
		})
		local island = h.island

		-- No territory template: procedural terrain, dock and stream are built.
		t:equal(island:GetAttribute("TerrainSource"), "Procedural")
		t:isNil(island:GetAttribute("TerrainVoxelModelId"))
		local terrainMesh = island:FindFirstChild("Terrain")
		t:isNil(terrainMesh)
		t:isTrue(island:FindFirstChild("Dock") ~= nil)
		t:isTrue(island:FindFirstChild("Stream") ~= nil)
		local ground = 0
		for _, child in island:GetChildren() do
			if string.sub(child.Name, 1, 7) == "Ground_" then
				ground += 1
			end
		end
		t:isTrue(ground > 0, "procedural terrain columns built")
		local seveNode = island:FindFirstChild("Node_SeveCristalline")
		t:isTrue(seveNode ~= nil and not seveNode:IsA("MeshPart"), "node falls back to a Part")
		t:isNil(seveNode:GetAttribute("VoxelModelId"))
		t:isFalse(isWhite(seveNode.Color), "procedural node keeps its flat color")

		-- Mixed kit: one voxel model, 14 procedural models.
		local kit = island:FindFirstChild("KitForet")
		t:equal(kit:GetAttribute("MeshParts"), 1)
		t:equal(kit:GetAttribute("VoxelModelCount"), 1)
		t:equal(kit:GetAttribute("ProceduralModelCount"), 14)
		t:equal(kit:GetAttribute("Source"), "Mixed")
		local moussarbreKit = kit:FindFirstChild("Kit_moussarbre")
		t:equal(moussarbreKit:GetAttribute("Source"), "Voxel")
		t:equal(moussarbreKit:GetAttribute("VoxelModelId"), "moussarbre_kit")
		t:isTrue(moussarbreKit:FindFirstChild("Mesh"):IsA("MeshPart"))
		local spec = ProceduralKit.get("arbre_geant_sylve")
		local tree = kit:FindFirstChild("Kit_arbre_geant_sylve")
		t:equal(tree:GetAttribute("Source"), "Procedural")
		t:equal(tree:GetAttribute("MeshParts"), 0)
		t:equal(tree:GetAttribute("Triangles"), spec.triangles)
		local treeParts = 0
		for _, child in tree:GetChildren() do
			if child:IsA("BasePart") then
				treeParts += 1
				t:isTrue(child:IsA("Part"), "procedural kit part")
			end
		end
		t:equal(treeParts, spec.parts)

		-- Quays fall back to the procedural detailed quay and modules.
		local quay1 = h.station:FindFirstChild("Quay")
		t:equal(quay1:GetAttribute("Source"), "Procedural")
		t:equal(quay1:GetAttribute("MeshParts"), 0)
		t:isTrue(quay1:FindFirstChild("QuayDeck") ~= nil)
		t:isNil(quay1:FindFirstChild("QuayMesh"))
		local quay2 = h.station:FindFirstChild("Quay_2")
		t:equal(quay2:GetAttribute("Source"), "Procedural")
		t:equal(quay2:GetAttribute("MeshParts"), 0)
		t:isTrue(quay2:FindFirstChild("QuayDeck") ~= nil)

		-- Train: only the Maison wagon is voxel; locomotive and Atelier wagon stay procedural.
		local train = h.train
		t:equal(train:GetAttribute("Source"), "Voxel")
		t:equal(train:GetAttribute("MeshParts"), 1)
		local locomotive = train:FindFirstChild("Locomotive")
		t:isTrue(locomotive ~= nil and not locomotive:IsA("MeshPart"), "procedural locomotive")
		t:isTrue(train:FindFirstChild("LocomotiveTrim") ~= nil)
		local car1 = train:FindFirstChild("Car_1")
		local car2 = train:FindFirstChild("Car_2")
		t:equal(car1:GetAttribute("Source"), "Voxel")
		t:equal(car1:GetAttribute("CarModel"), "Maison")
		t:isTrue(car1:FindFirstChild("WagonMesh_1") ~= nil)
		t:isNil(car1:FindFirstChild("LeftWallFront_1"), "voxel wagon skips procedural walls")
		t:isTrue(car1:FindFirstChild("CarFloor_1") ~= nil)
		t:isTrue(car1:FindFirstChild("RideZone_1") ~= nil)
		t:equal(car2:GetAttribute("Source"), "Procedural")
		t:equal(car2:GetAttribute("MeshParts"), 0)
		t:isNil(car2:FindFirstChild("WagonMesh_2"))
		t:isTrue(car2:FindFirstChild("LeftWallFront_2") ~= nil)
		t:isTrue(car2:FindFirstChild("RightTrim_2") ~= nil)
		t:equal(car2:GetAttribute("CarModel"), "Atelier")
		t:isTrue(car2:GetAttribute("Triangles") > 0 and car2:GetAttribute("Triangles") % 12 == 0)
		t:isTrue(
			car2:GetAttribute("Triangles") <= partsTriangleSum(car2),
			"procedural car stays 12 triangles per tracked part"
		)

		-- Echoes: Sporrin is voxel, the other species keep their procedural rigs.
		local sporrinDef = CreatureDefs.get("Sporrin")
		local sporrin = findModelInWorld(h, "Echo_Sporrin")
		t:equal(sporrin:GetAttribute("Source"), "Voxel")
		t:equal(sporrin:GetAttribute("VoxelModelId"), "sporrin")
		t:equal(sporrin:GetAttribute("MeshParts"), 1)
		t:isTrue(sporrin:FindFirstChild("Body"):IsA("MeshPart"))
		t:equal(sporrin.PrimaryPart, sporrin:FindFirstChild("Body"))
		local brindilleDef = CreatureDefs.get("Brindille")
		local brindille = findModelInWorld(h, "Echo_Brindille")
		t:equal(brindille:GetAttribute("Source"), "Procedural")
		t:equal(brindille:GetAttribute("MeshParts"), 0)
		t:equal(brindille:GetAttribute("PartCount"), brindilleDef.parts)
		t:equal(brindille:GetAttribute("Triangles"), brindilleDef.triangles)
		local body = brindille:FindFirstChild("Body")
		t:isTrue(body ~= nil and not body:IsA("MeshPart"), "procedural Body")
		t:isNil(body:GetAttribute("VoxelModelId"))
		t:isTrue(sporrinDef ~= nil)
		t:equal(#sporrin:GetChildren(), sporrin:GetAttribute("PartCount"))
	end)

	t:test("template lookup accepts a Model wrapper and ignores unknown ids", function()
		local h = Harness.new({
			players = { "Alice" },
			setup = function(host)
				local replicatedStorage = host:getService("ReplicatedStorage")
				local assets = host:newInstance("Folder")
				assets.Name = "Assets"
				assets.Parent = replicatedStorage
				local folder = host:newInstance("Folder")
				folder.Name = "VoxelModels"
				folder.Parent = assets
				-- One template imported as a Model holding its MeshPart (Studio "Import 3D" shape).
				local wrapper = host:newInstance("Model")
				wrapper.Name = "Pack_Sylve"
				wrapper.Parent = folder
				local def = VoxelModelDefs.get("arbre_geant_sylve")
				local mesh = host:newInstance("MeshPart")
				mesh.Name = def.id
				mesh.Size = host.Vector3.new(def.size.x, def.size.y, def.size.z)
				mesh.CFrame = host.CFrame.new(0, def.size.y / 2, 0)
				mesh.Parent = wrapper
			end,
		})
		local kit = h.island:FindFirstChild("KitForet")
		t:equal(kit:GetAttribute("VoxelModelCount"), 1)
		local model = kit:FindFirstChild("Kit_arbre_geant_sylve")
		t:equal(model:GetAttribute("Source"), "Voxel")
		t:equal(model:GetAttribute("VoxelModelId"), "arbre_geant_sylve")
		t:isTrue(model:FindFirstChild("Mesh"):IsA("MeshPart"))
		t:equal(kit:FindFirstChild("Kit_rocher_mousse"):GetAttribute("Source"), "Procedural")
		t:equal(h.island:GetAttribute("TerrainSource"), "Procedural")
	end)
end
