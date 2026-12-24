--!strict
-- Builds the world: station, quays, and the five biome islands (Forêt + biomes 2 to 5).
-- Only one island is active at a time (same center coordinates); inactive islands are hidden
-- (Transparency 1, no collision/query, prompts disabled, Echoes untouched) and swapped by
-- world.setBiome(biomeId). The Forêt island keeps its original name "Island" and layout so
-- phase 1–9 tests and hooks keep working.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local BiomeDefs = require(ReplicatedStorage.Shared.Config.BiomeDefs)
local BiomeSecrets = require(ReplicatedStorage.Shared.Game.BiomeSecrets)
local VoxelModelDefs = require(ReplicatedStorage.Shared.Game.VoxelModelDefs)
local ForestKit = require(script.Parent.ForestKit)
local BiomeKit = require(script.Parent.BiomeKit)
local VoxelModels = require(script.Parent.VoxelModels)

local PROTOTYPE = GameConfig.Prototype

export type NodeHandle = {
	part: BasePart,
	prompt: ProximityPrompt,
	resourceName: string,
	resourceId: string,
	maxHits: number,
	color: Color3,
	rare: boolean,
}

export type CoopVeinHandle = {
	part: BasePart,
	prompt: ProximityPrompt,
	name: string,
	resourceName: string,
	resourceId: string,
	maxHits: number,
	color: Color3,
}

export type ChestHandle = {
	id: string,
	kind: string,
	name: string,
	hidden: boolean,
	part: BasePart,
	prompt: ProximityPrompt,
}

export type TotemHandle = {
	index: number,
	part: BasePart,
	prompt: ProximityPrompt,
}

export type ExtraHandle = {
	kind: string,
	index: number,
	name: string,
	part: BasePart,
	prompt: ProximityPrompt,
}

export type IslandRecord = {
	island: Model,
	def: BiomeDefs.BiomeDef,
	returnPart: BasePart,
	returnPrompt: ProximityPrompt,
	nodes: { NodeHandle },
	coopVein: CoopVeinHandle,
	chest: ChestHandle,
	chests: { ChestHandle },
	totems: { TotemHandle },
	extras: { ExtraHandle },
	cloudBridges: { BasePart },
	vault: BasePart,
	guardian: BasePart,
	moussarbre: BasePart,
	kit: Model,
}

export type World = {
	model: Folder,
	station: Model,
	quay: Model,
	quays: { Model },
	island: Model,
	islands: { [string]: IslandRecord },
	activeBiomeId: string,
	biome: BiomeDefs.BiomeDef,
	setBiome: (self: World, biomeId: string) -> boolean,
	spawn: SpawnLocation,
	departPart: BasePart,
	departPrompt: ProximityPrompt,
	returnPart: BasePart,
	returnPrompt: ProximityPrompt,
	joinPart: BasePart,
	joinPrompt: ProximityPrompt,
	nodes: { NodeHandle },
	coopVein: CoopVeinHandle,
	chest: ChestHandle,
	chests: { ChestHandle },
	totems: { TotemHandle },
	extras: { ExtraHandle },
	vault: BasePart,
	moussarbre: BasePart,
	kit: Model,
}

type Palette = {
	lowA: Color3,
	lowB: Color3,
	high: Color3,
	high2: Color3,
	dock: Color3,
	water: Color3,
	totemIdle: Color3,
	totemActive: Color3,
	vaultClosed: Color3,
	vaultOpen: Color3,
	guardian: Color3,
	cloudBridge: Color3,
}

local IslandBuilder = {}

local COLORS = {
	platform = Color3.fromRGB(150, 154, 162),
	board = Color3.fromRGB(232, 106, 74),
	chest = Color3.fromRGB(235, 190, 70),
	quayDeck = Color3.fromRGB(172, 142, 104),
	quayEdge = Color3.fromRGB(232, 106, 74),
	quayWood = Color3.fromRGB(168, 130, 90),
	quayMetal = Color3.fromRGB(70, 76, 88),
	lamp = Color3.fromRGB(255, 220, 150),
	cream = Color3.fromRGB(248, 240, 224),
	chestHidden = Color3.fromRGB(184, 150, 232),
}

local PALETTES: { [string]: Palette } = {
	Foret = {
		lowA = Color3.fromRGB(96, 168, 92),
		lowB = Color3.fromRGB(86, 154, 84),
		high = Color3.fromRGB(76, 146, 84),
		high2 = Color3.fromRGB(140, 148, 132),
		dock = Color3.fromRGB(168, 140, 104),
		water = Color3.fromRGB(88, 190, 200),
		totemIdle = Color3.fromRGB(96, 124, 104),
		totemActive = Color3.fromRGB(120, 230, 200),
		vaultClosed = Color3.fromRGB(72, 84, 78),
		vaultOpen = Color3.fromRGB(240, 200, 90),
		guardian = Color3.fromRGB(86, 150, 90),
		cloudBridge = Color3.fromRGB(250, 244, 252),
	},
	Desert = {
		lowA = Color3.fromRGB(236, 208, 146),
		lowB = Color3.fromRGB(224, 192, 128),
		high = Color3.fromRGB(212, 174, 106),
		high2 = Color3.fromRGB(190, 140, 86),
		dock = Color3.fromRGB(206, 166, 110),
		water = Color3.fromRGB(104, 222, 228),
		totemIdle = Color3.fromRGB(90, 138, 148),
		totemActive = Color3.fromRGB(255, 214, 120),
		vaultClosed = Color3.fromRGB(92, 76, 64),
		vaultOpen = Color3.fromRGB(255, 204, 96),
		guardian = Color3.fromRGB(240, 190, 84),
		cloudBridge = Color3.fromRGB(250, 244, 252),
	},
	RoyaumeGlace = {
		lowA = Color3.fromRGB(228, 240, 250),
		lowB = Color3.fromRGB(212, 230, 244),
		high = Color3.fromRGB(186, 214, 240),
		high2 = Color3.fromRGB(144, 178, 214),
		dock = Color3.fromRGB(170, 196, 220),
		water = Color3.fromRGB(132, 224, 246),
		totemIdle = Color3.fromRGB(128, 150, 186),
		totemActive = Color3.fromRGB(160, 236, 220),
		vaultClosed = Color3.fromRGB(78, 98, 128),
		vaultOpen = Color3.fromRGB(170, 240, 230),
		guardian = Color3.fromRGB(196, 230, 246),
		cloudBridge = Color3.fromRGB(250, 244, 252),
	},
	IlesCelestes = {
		lowA = Color3.fromRGB(228, 240, 252),
		lowB = Color3.fromRGB(218, 232, 250),
		high = Color3.fromRGB(244, 228, 244),
		high2 = Color3.fromRGB(190, 196, 228),
		dock = Color3.fromRGB(224, 208, 190),
		water = Color3.fromRGB(206, 238, 255),
		totemIdle = Color3.fromRGB(150, 168, 200),
		totemActive = Color3.fromRGB(255, 232, 150),
		vaultClosed = Color3.fromRGB(104, 112, 146),
		vaultOpen = Color3.fromRGB(255, 226, 138),
		guardian = Color3.fromRGB(252, 242, 222),
		cloudBridge = Color3.fromRGB(250, 228, 242),
	},
	MondeVolcanique = {
		lowA = Color3.fromRGB(74, 66, 74),
		lowB = Color3.fromRGB(64, 58, 68),
		high = Color3.fromRGB(96, 82, 84),
		high2 = Color3.fromRGB(54, 48, 58),
		dock = Color3.fromRGB(110, 88, 82),
		water = Color3.fromRGB(250, 130, 52),
		totemIdle = Color3.fromRGB(100, 78, 72),
		totemActive = Color3.fromRGB(255, 144, 60),
		vaultClosed = Color3.fromRGB(44, 38, 46),
		vaultOpen = Color3.fromRGB(255, 158, 68),
		guardian = Color3.fromRGB(92, 68, 64),
		cloudBridge = Color3.fromRGB(250, 244, 252),
	},
}

IslandBuilder.PALETTES = PALETTES

local function colorFromList(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local function newPart(name: string, size: Vector3, cframe: CFrame, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function newPrompt(
	part: BasePart,
	actionText: string,
	objectText: string,
	holdDuration: number,
	maxDistance: number
): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.HoldDuration = holdDuration
	prompt.MaxActivationDistance = maxDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	return prompt
end

local function buildQuay(parent: Instance): Model
	local quay = Instance.new("Model")
	quay.Name = "Quay"
	quay:SetAttribute("Number", 1)
	quay:SetAttribute("Length", 70)
	quay:SetAttribute("TopY", 5.02)

	-- Detailed quay: imported voxel mesh when available (deck top aligned at TopY = 5.02).
	local quayMesh = VoxelModels.spawn(
		VoxelModelDefs.STATION_QUAY,
		quay,
		{ x = 8.5, y = 5.02 - 1.4, z = -25 },
		{ name = "QuayMesh", collide = true, touch = true, query = true }
	)
	if quayMesh ~= nil then
		quay:SetAttribute("Source", "Voxel")
		quay:SetAttribute("VoxelModelId", VoxelModelDefs.STATION_QUAY)
		quay:SetAttribute("PartCount", 1)
		quay:SetAttribute("Triangles", tonumber(quayMesh:GetAttribute("VoxelTriangles")) or 0)
		quay:SetAttribute("MeshParts", 1)
		quay.Parent = parent
		return quay
	end
	quay:SetAttribute("Source", "Procedural")
	quay:SetAttribute("MeshParts", 0)

	newPart("QuayDeck", Vector3.new(9, 0.6, 70), CFrame.new(8.5, 4.72, -25), COLORS.quayDeck, quay)
	newPart("QuayEdge", Vector3.new(0.5, 0.3, 70), CFrame.new(4.25, 5.17, -25), COLORS.quayEdge, quay)

	newPart("QuayFlagPole", Vector3.new(0.4, 8, 0.4), CFrame.new(15.2, 9, -42), COLORS.quayMetal, quay)
	newPart("QuayFlag", Vector3.new(2.6, 1.8, 0.2), CFrame.new(16.75, 11.9, -42), COLORS.quayEdge, quay)
	newPart("QuayNumberBoard", Vector3.new(2.4, 1.6, 0.2), CFrame.new(15.2, 8.4, -41.7), COLORS.cream, quay)

	for _, z in { -8, -52 } do
		local suffix = if z == -8 then "1" else "2"
		newPart("QuayLampPost_" .. suffix, Vector3.new(0.4, 7.4, 0.4), CFrame.new(13.6, 8.7, z), COLORS.quayMetal, quay)
		newPart("QuayLampGlow_" .. suffix, Vector3.new(1.2, 0.9, 1.2), CFrame.new(13.6, 12.7, z), COLORS.lamp, quay)
	end
	newPart("QuayBenchSeat", Vector3.new(2.4, 0.4, 5.5), CFrame.new(12.6, 5.6, -27), COLORS.quayWood, quay)
	newPart("QuayBenchBack", Vector3.new(0.3, 2, 5.5), CFrame.new(13.65, 6.6, -27), COLORS.quayWood, quay)
	newPart("QuayBenchLeg_1", Vector3.new(1.8, 0.6, 0.4), CFrame.new(12.6, 5.3, -29), COLORS.quayMetal, quay)
	newPart("QuayBenchLeg_2", Vector3.new(1.8, 0.6, 0.4), CFrame.new(12.6, 5.3, -25), COLORS.quayMetal, quay)

	quay.Parent = parent
	return quay
end

local function buildModuleQuay(parent: Instance, number: number): Model
	local quay = Instance.new("Model")
	quay.Name = "Quay_" .. tostring(number)
	quay:SetAttribute("Number", number)
	quay:SetAttribute("Length", 70)
	quay:SetAttribute("TopY", 5.02)
	quay:SetAttribute("ModuleType", "StationModule")
	quay:SetAttribute("TonesPerFace", 4)
	local cx = -24 - (number - 2) * 14
	local cz = -25
	local quayMesh = VoxelModels.spawn(
		VoxelModelDefs.STATION_QUAY,
		quay,
		{ x = cx, y = 5.02 - 1.4, z = cz },
		{ name = "QuayMesh", collide = true, touch = true, query = true }
	)
	if quayMesh ~= nil then
		quay:SetAttribute("Source", "Voxel")
		quay:SetAttribute("VoxelModelId", VoxelModelDefs.STATION_QUAY)
		quay:SetAttribute("PartCount", 1)
		quay:SetAttribute("Triangles", tonumber(quayMesh:GetAttribute("VoxelTriangles")) or 0)
		quay:SetAttribute("MeshParts", 1)
		quay.Parent = parent
		return quay
	end
	quay:SetAttribute("Source", "Procedural")
	local parts: { Part } = {
		newPart("QuayDeck", Vector3.new(9, 0.6, 70), CFrame.new(cx, 4.72, cz), COLORS.quayDeck, quay),
		newPart("QuayEdge", Vector3.new(0.5, 0.3, 70), CFrame.new(cx - 4.25, 5.17, cz), COLORS.quayEdge, quay),
		newPart("QuayFlagPole", Vector3.new(0.4, 8, 0.4), CFrame.new(cx + 3, 9, cz - 17), COLORS.quayMetal, quay),
		newPart("QuayFlag", Vector3.new(2.6, 1.8, 0.2), CFrame.new(cx + 4.55, 11.9, cz - 17), COLORS.quayEdge, quay),
		newPart("QuayNumberBoard", Vector3.new(2.4, 1.6, 0.2), CFrame.new(cx + 3, 8.4, cz - 16.7), COLORS.cream, quay),
		newPart("QuayLampPost", Vector3.new(0.4, 7.4, 0.4), CFrame.new(cx + 2.2, 8.7, cz + 4), COLORS.quayMetal, quay),
		newPart("QuayLampGlow", Vector3.new(1.2, 0.9, 1.2), CFrame.new(cx + 2.2, 12.7, cz + 4), COLORS.lamp, quay),
		newPart("QuayBenchSeat", Vector3.new(2.4, 0.4, 5.5), CFrame.new(cx + 1.2, 5.6, cz - 8), COLORS.quayWood, quay),
		newPart("QuayBenchBack", Vector3.new(0.3, 2, 5.5), CFrame.new(cx + 2.25, 6.6, cz - 8), COLORS.quayWood, quay),
		newPart("QuayBenchLeg", Vector3.new(1.8, 0.6, 0.4), CFrame.new(cx + 1.2, 5.3, cz - 8), COLORS.quayMetal, quay),
	}
	for _, part in parts do
		part:SetAttribute("TonesPerFace", 4)
	end
	quay:SetAttribute("PartCount", #parts)
	quay:SetAttribute("Triangles", #parts * 12)
	quay:SetAttribute("MeshParts", 0)
	quay.Parent = parent
	return quay
end

local function buildStation(
	parent: Instance
): (Model, SpawnLocation, BasePart, ProximityPrompt, ProximityPrompt, Model, { Model })
	local station = Instance.new("Model")
	station.Name = "Station"

	newPart("Platform", Vector3.new(40, 5, 70), CFrame.new(0, 2.5, -25), COLORS.platform, station)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = CFrame.new(10, 4.5, -20)
	spawn.Color = COLORS.board
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.BottomSurface = Enum.SurfaceType.Smooth
	spawn.Parent = station

	local board = newPart("DepartureBoard", Vector3.new(3, 4, 0.5), CFrame.new(12, 7, -34), COLORS.board, station)
	local prompt = newPrompt(board, "Lancer le convoi", "Tableau des départs", 1, 10)
	local joinPrompt = newPrompt(board, "Rejoindre le convoi", "Convoi", 0.5, 10)
	joinPrompt.Name = "JoinConvoyPrompt"
	joinPrompt.Enabled = false

	local quay = buildQuay(station)
	local quays: { Model } = { quay }
	for number = 2, 8 do
		table.insert(quays, buildModuleQuay(station, number))
	end
	station:SetAttribute("QuayCount", #quays)
	station.Parent = parent
	return station, spawn, board, prompt, joinPrompt, quay, quays
end

local function buildTerrain(island: Model, def: BiomeDefs.BiomeDef, palette: Palette)
	local plan = def.island
	local originX = plan.center.x - plan.width / 2
	local originZ = plan.center.z - plan.depth / 2
	local levels: { [string]: number } = { ["."] = 0, ["1"] = 1, ["2"] = 2 }
	for row = 1, plan.grid do
		local line = plan.heightPlan[row]
		for column = 1, plan.grid do
			local level = levels[string.sub(line, column, column)] or 0
			local x = originX + (column - 0.5) * plan.cell
			local z = originZ + (row - 0.5) * plan.cell
			local top = plan.center.y + level * plan.levelHeight
			local height = plan.levelHeight * (level + 1)
			local color: Color3
			if level == 0 then
				color = if (row + column) % 2 == 0 then palette.lowA else palette.lowB
			elseif level == 1 then
				color = palette.high
			else
				color = palette.high2
			end
			local cube = newPart(
				string.format("Ground_%d_%d", column - 1, row - 1),
				Vector3.new(plan.cell, height, plan.cell),
				CFrame.new(x, top - height / 2, z),
				color,
				island
			)
			cube.Locked = true
		end
	end
end

local function buildIsland(parent: Instance, def: BiomeDefs.BiomeDef): IslandRecord
	local palette = PALETTES[def.id] or PALETTES.Foret
	local secret = BiomeSecrets.get(def.id) :: any
	local island = Instance.new("Model")
	island.Name = if def.id == "Foret" then "Island" else "Island_" .. def.id
	island:SetAttribute("BiomeId", def.id)
	island:SetAttribute("BiomeName", def.name)
	island:SetAttribute("Width", def.island.width)
	island:SetAttribute("Depth", def.island.depth)
	island:SetAttribute("Grid", def.island.grid)
	island:SetAttribute("Cell", def.island.cell)
	island:SetAttribute("Active", def.id == "Foret")

	local plan = def.island
	local groundY = plan.center.y

	local function propBase(position: { x: number, y: number, z: number }): { x: number, y: number, z: number }
		return { x = position.x, y = groundY, z = position.z }
	end

	-- Spawns an imported voxel MeshPart on the island ground (base y = clearing top, centered x/z).
	local function spawnProp(
		voxelId: string?,
		name: string,
		position: { x: number, y: number, z: number },
		solid: boolean
	): MeshPart?
		if voxelId == nil then
			return nil
		end
		return VoxelModels.spawn(voxelId, island, propBase(position), {
			name = name,
			collide = solid,
			touch = solid,
			query = solid,
		})
	end

	-- Island terrain: the imported voxel territory mesh (heightPlan 20 x 20, dock, stream and
	-- waterfall included, lowest layer at levelHeight below the clearing top) when available;
	-- otherwise the procedural terrain columns, dock, stream and waterfall.
	local territoryDef = VoxelModelDefs.forTerritory(def.id)
	local terrainMesh: MeshPart? = nil
	if territoryDef ~= nil then
		terrainMesh = VoxelModels.spawn(
			territoryDef.id,
			island,
			{ x = plan.center.x, y = groundY - plan.levelHeight, z = plan.center.z },
			{ name = "Terrain", collide = true, touch = true, query = true }
		)
	end
	if terrainMesh ~= nil and territoryDef ~= nil then
		terrainMesh.Locked = true
		island:SetAttribute("TerrainSource", "Voxel")
		island:SetAttribute("TerrainVoxelModelId", territoryDef.id)
	else
		island:SetAttribute("TerrainSource", "Procedural")
		buildTerrain(island, def, palette)

		newPart("Dock", Vector3.new(8, 4, 60), CFrame.new(def.dock.x, def.dock.y, def.dock.z), palette.dock, island)

		local streamFrom = def.stream.from
		local streamTo = def.stream.to
		local streamLength = streamTo.z - streamFrom.z
		local stream = newPart(
			"Stream",
			Vector3.new(6, 0.12, streamLength),
			CFrame.new(streamFrom.x, streamFrom.y + 0.06, (streamFrom.z + streamTo.z) / 2),
			palette.water,
			island
		)
		stream.Transparency = 0.25
		stream.CanCollide = false
		stream.Locked = true

		if def.id ~= "Foret" then
			local waterfall = newPart(
				"Waterfall",
				Vector3.new(6, 7, 0.8),
				CFrame.new(def.waterfall.x, def.waterfall.y, def.waterfall.z),
				palette.water,
				island
			)
			waterfall.Transparency = 0.35
			waterfall.CanCollide = false
			waterfall.Locked = true
		end
	end

	local nodes: { NodeHandle } = {}
	for _, nodeDef in def.resources do
		local color = colorFromList(nodeDef.color)
		local nodeVoxelDef = VoxelModelDefs.forResource(nodeDef.id)
		local nodeMesh =
			spawnProp(if nodeVoxelDef ~= nil then nodeVoxelDef.id else nil, nodeDef.nodeName, nodeDef.position, true)
		local nodePart: BasePart
		local nodeColor: Color3
		if nodeMesh ~= nil then
			-- Voxel meshes carry vertex colors: white keeps them intact and lets harvest darken them.
			nodePart = nodeMesh
			nodeColor = Color3.new(1, 1, 1)
		else
			nodePart = newPart(
				nodeDef.nodeName,
				Vector3.new(4, 4, 4),
				CFrame.new(nodeDef.position.x, nodeDef.position.y, nodeDef.position.z),
				color,
				island
			)
			nodeColor = color
		end
		nodePart:SetAttribute("HitsLeft", PROTOTYPE.NodeMaxHits)
		nodePart:SetAttribute("ResourceId", nodeDef.id)
		nodePart:SetAttribute("Rare", nodeDef.rare)
		local prompt = newPrompt(nodePart, "Récolter", nodeDef.name, PROTOTYPE.HarvestHoldSeconds, 8)
		prompt:SetAttribute("HarvestPrompt", true)
		local node: NodeHandle = {
			part = nodePart,
			prompt = prompt,
			resourceName = nodeDef.name,
			resourceId = nodeDef.id,
			maxHits = PROTOTYPE.NodeMaxHits,
			color = nodeColor,
			rare = nodeDef.rare == true,
		}
		table.insert(nodes, node)
	end

	-- Co-op vein: one per biome, yields the rare resource x3 when 2 convoy members stay near.
	local veinDef = def.coopVein
	local veinResource = def.resources[1]
	for _, resource in def.resources do
		if resource.id == veinDef.resourceId then
			veinResource = resource
		end
	end
	local veinColor = colorFromList(veinResource.color)
	local veinVoxelDef = VoxelModelDefs.forVein(def.id)
	local veinMesh =
		spawnProp(if veinVoxelDef ~= nil then veinVoxelDef.id else nil, veinDef.partName, veinDef.position, true)
	local veinPart: BasePart
	local veinHandleColor: Color3
	if veinMesh ~= nil then
		veinPart = veinMesh
		veinHandleColor = Color3.new(1, 1, 1)
	else
		veinPart = newPart(
			veinDef.partName,
			Vector3.new(6, 6, 6),
			CFrame.new(veinDef.position.x, veinDef.position.y, veinDef.position.z),
			veinColor,
			island
		)
		veinHandleColor = veinColor
	end
	veinPart:SetAttribute("HitsLeft", PROTOTYPE.NodeMaxHits)
	veinPart:SetAttribute("ResourceId", veinDef.resourceId)
	veinPart:SetAttribute("Rare", true)
	veinPart:SetAttribute("Coop", true)
	local veinPrompt = newPrompt(
		veinPart,
		"Récolter à 2",
		string.format("%s — %s", veinDef.name, veinDef.resourceName),
		PROTOTYPE.HarvestHoldSeconds,
		8
	)
	veinPrompt:SetAttribute("HarvestPrompt", true)
	local coopVein: CoopVeinHandle = {
		part = veinPart,
		prompt = veinPrompt,
		name = veinDef.name,
		resourceName = veinDef.resourceName,
		resourceId = veinDef.resourceId,
		maxHits = PROTOTYPE.NodeMaxHits,
		color = veinHandleColor,
	}

	local chests: { ChestHandle } = {}
	for _, chestDef in def.chests do
		local chestVoxelDef = VoxelModelDefs.chest(chestDef.hidden)
		local chestMesh =
			spawnProp(if chestVoxelDef ~= nil then chestVoxelDef.id else nil, chestDef.id, chestDef.position, true)
		local chestPart: BasePart
		if chestMesh ~= nil then
			chestPart = chestMesh
		else
			chestPart = newPart(
				chestDef.id,
				Vector3.new(4, 3, 2),
				CFrame.new(chestDef.position.x, chestDef.position.y, chestDef.position.z),
				if chestDef.hidden then COLORS.chestHidden else COLORS.chest,
				island
			)
		end
		chestPart:SetAttribute("Kind", chestDef.kind)
		chestPart:SetAttribute("Hidden", chestDef.hidden)
		local chestPrompt = newPrompt(chestPart, "Ouvrir", chestDef.name, 0.5, 8)
		local handle: ChestHandle = {
			id = chestDef.id,
			kind = chestDef.kind,
			name = chestDef.name,
			hidden = chestDef.hidden,
			part = chestPart,
			prompt = chestPrompt,
		}
		table.insert(chests, handle)
	end

	local returnBoard = newPart(
		"ReturnBoard",
		Vector3.new(3, 4, 0.5),
		CFrame.new(def.returnBoard.x, def.returnBoard.y, def.returnBoard.z),
		COLORS.board,
		island
	)
	local returnPrompt = newPrompt(returnBoard, "Rentrer à la gare", "Tableau de retour", 1, 10)

	-- Biome secret: 3 activators, the Vault and the guardian (hidden until solved).
	local totemVoxelDef = VoxelModelDefs.forSecret(def.id, "totem")
	local totems: { TotemHandle } = {}
	for _, totemDef in def.totems do
		local totemMesh = spawnProp(
			if totemVoxelDef ~= nil then totemVoxelDef.id else nil,
			totemDef.partName,
			totemDef.position,
			true
		)
		local totemPart: BasePart
		if totemMesh ~= nil then
			totemPart = totemMesh
		else
			totemPart = newPart(
				totemDef.partName,
				Vector3.new(2, 5, 2),
				CFrame.new(totemDef.position.x, totemDef.position.y, totemDef.position.z),
				palette.totemIdle,
				island
			)
		end
		totemPart:SetAttribute("TotemIndex", totemDef.index)
		totemPart:SetAttribute("Activated", false)
		local totemPrompt = newPrompt(
			totemPart,
			"Activer",
			string.format("%s %d/%d", secret.promptName, totemDef.index, #def.totems),
			1,
			8
		)
		local handle: TotemHandle = { index = totemDef.index, part = totemPart, prompt = totemPrompt }
		table.insert(totems, handle)
	end

	local extras: { ExtraHandle } = {}
	local extraDef = def.extraMechanism
	local extraVoxelId: string? = nil
	if extraDef ~= nil and extraDef.kind == "Cloche" then
		local bellDef = VoxelModelDefs.windBell()
		if bellDef ~= nil then
			extraVoxelId = bellDef.id
		end
	end
	if extraDef ~= nil then
		for index = 1, #extraDef.partNames do
			local position = extraDef.positions[index]
			if position ~= nil then
				local mesh = spawnProp(extraVoxelId, extraDef.partNames[index], position, true)
				local part: BasePart
				if mesh ~= nil then
					part = mesh
				else
					part = newPart(
						extraDef.partNames[index],
						Vector3.new(2, 3, 2),
						CFrame.new(position.x, position.y, position.z),
						palette.totemIdle,
						island
					)
				end
				part:SetAttribute("ExtraKind", extraDef.kind)
				part:SetAttribute("ExtraIndex", index)
				part:SetAttribute("Activated", false)
				local prompt = newPrompt(
					part,
					if extraDef.kind == "Cloche" then "Faire sonner" else "Activer",
					string.format("%s %d/%d", extraDef.promptName, index, #extraDef.partNames),
					0.6,
					8
				)
				table.insert(extras, {
					kind = extraDef.kind,
					index = index,
					name = extraDef.partNames[index],
					part = part,
					prompt = prompt,
				})
			end
		end
	end

	local cloudBridges: { BasePart } = {}
	if def.id == "IlesCelestes" then
		for index = 1, 3 do
			local bridge = newPart(
				"CloudBridge_" .. index,
				Vector3.new(4, 0.6, 8),
				CFrame.new(108, 5, 596 + (index - 1) * 8),
				palette.cloudBridge,
				island
			)
			bridge.Transparency = 1
			bridge.CanCollide = false
			bridge.CanQuery = false
			bridge:SetAttribute("Appeared", false)
			table.insert(cloudBridges, bridge)
		end
	end

	local vaultVoxelDef = VoxelModelDefs.forSecret(def.id, "voute")
	local vaultMesh = spawnProp(if vaultVoxelDef ~= nil then vaultVoxelDef.id else nil, "Vault", def.vault, true)
	local vault: BasePart
	if vaultMesh ~= nil then
		vault = vaultMesh
	else
		vault = newPart(
			"Vault",
			Vector3.new(5, 4, 2),
			CFrame.new(def.vault.x, def.vault.y, def.vault.z),
			palette.vaultClosed,
			island
		)
	end
	vault:SetAttribute("Open", false)

	local guardianName = if def.id == "Foret" then "Moussarbre" else "Guardian"
	local guardianVoxelDef = VoxelModelDefs.forSecret(def.id, "gardien")
	local guardianMesh =
		spawnProp(if guardianVoxelDef ~= nil then guardianVoxelDef.id else nil, guardianName, def.moussarbre, true)
	local guardian: BasePart
	if guardianMesh ~= nil then
		guardian = guardianMesh
	else
		guardian = newPart(
			guardianName,
			Vector3.new(4, 6, 4),
			CFrame.new(def.moussarbre.x, def.moussarbre.y, def.moussarbre.z),
			palette.guardian,
			island
		)
	end
	guardian.CanCollide = false
	guardian.Transparency = 1
	guardian:SetAttribute("Awake", false)
	guardian:SetAttribute("GuardianId", secret.guardianId)
	guardian:SetAttribute("GuardianName", secret.guardianName)

	local kit: Model
	if def.id == "Foret" then
		kit = ForestKit.buildAll(island)
	else
		local built = BiomeKit.buildAll(island, def.id)
		kit = built :: Model
	end

	island.Parent = parent
	return {
		island = island,
		def = def,
		returnPart = returnBoard,
		returnPrompt = returnPrompt,
		nodes = nodes,
		coopVein = coopVein,
		chest = chests[1],
		chests = chests,
		totems = totems,
		extras = extras,
		cloudBridges = cloudBridges,
		vault = vault,
		guardian = guardian,
		moussarbre = guardian,
		kit = kit,
	}
end

local function forEachVisualPart(node: Instance, callback: (BasePart) -> ())
	for _, child in node:GetChildren() do
		if child:IsA("BasePart") then
			callback(child)
		elseif child:IsA("Model") or child:IsA("Folder") then
			-- Echo rigs are owned by CreatureService (hidden/shown per active biome and slot).
			if not (child:IsA("Folder") and child.Name == "Echoes") then
				forEachVisualPart(child, callback)
			end
		end
	end
end

local function forEachPrompt(node: Instance, callback: (ProximityPrompt) -> ())
	for _, child in node:GetChildren() do
		if child:IsA("ProximityPrompt") then
			callback(child)
		elseif child:IsA("Model") or child:IsA("Folder") or child:IsA("BasePart") then
			if not (child:IsA("Folder") and child.Name == "Echoes") then
				forEachPrompt(child, callback)
			end
		end
	end
end

local function setIslandVisible(record: IslandRecord, visible: boolean)
	forEachVisualPart(record.island, function(part: BasePart)
		if visible then
			local baseTransparency = part:GetAttribute("BaseTransparency")
			local baseCollide = part:GetAttribute("BaseCollide")
			local baseQuery = part:GetAttribute("BaseQuery")
			part.Transparency = if type(baseTransparency) == "number" then baseTransparency else 0
			part.CanCollide = if type(baseCollide) == "boolean" then baseCollide else true
			part.CanQuery = if type(baseQuery) == "boolean" then baseQuery else true
		else
			if part:GetAttribute("BaseTransparency") == nil then
				part:SetAttribute("BaseTransparency", part.Transparency)
				part:SetAttribute("BaseCollide", part.CanCollide)
				part:SetAttribute("BaseQuery", part.CanQuery)
			end
			part.Transparency = 1
			part.CanCollide = false
			part.CanQuery = false
		end
	end)
	forEachPrompt(record.island, function(prompt: ProximityPrompt)
		prompt.Enabled = visible
	end)
	record.island:SetAttribute("Active", visible)
end

function IslandBuilder.build(parent: Instance?): World
	local container = parent or workspace
	VoxelModels.reset()
	for _, name in
		{
			"Station",
			"Island",
			"GrayBoxWorld",
			"Island_Desert",
			"Island_RoyaumeGlace",
			"Island_IlesCelestes",
			"Island_MondeVolcanique",
		}
	do
		local existing = container:FindFirstChild(name)
		if existing ~= nil then
			existing:Destroy()
		end
	end

	local model = Instance.new("Folder")
	model.Name = "GrayBoxWorld"
	model.Parent = container

	local station, spawn, departPart, departPrompt, joinPrompt, quay, quays = buildStation(model)

	local islands: { [string]: IslandRecord } = {}
	for _, biomeId in BiomeDefs.IDS do
		local def = BiomeDefs.get(biomeId)
		if def ~= nil then
			local record = buildIsland(model, def)
			islands[biomeId] = record
			if biomeId ~= "Foret" then
				setIslandVisible(record, false)
			end
		end
	end
	local forest = islands.Foret

	local world: World = {
		model = model,
		station = station,
		quay = quay,
		quays = quays,
		island = forest.island,
		islands = islands,
		activeBiomeId = "Foret",
		biome = forest.def,
		setBiome = nil :: any,
		spawn = spawn,
		departPart = departPart,
		departPrompt = departPrompt,
		returnPart = forest.returnPart,
		returnPrompt = forest.returnPrompt,
		joinPart = departPart,
		joinPrompt = joinPrompt,
		nodes = forest.nodes,
		coopVein = forest.coopVein,
		chest = forest.chest,
		chests = forest.chests,
		totems = forest.totems,
		extras = forest.extras,
		vault = forest.vault,
		moussarbre = forest.guardian,
		kit = forest.kit,
	}

	world.setBiome = function(self: World, biomeId: string): boolean
		local record = if type(biomeId) == "string" then self.islands[biomeId] else nil
		if record == nil then
			return false
		end
		if self.activeBiomeId ~= biomeId then
			local previous = self.islands[self.activeBiomeId]
			if previous ~= nil then
				setIslandVisible(previous, false)
			end
			setIslandVisible(record, true)
		end
		self.activeBiomeId = biomeId
		self.biome = record.def
		self.island = record.island
		self.nodes = record.nodes
		self.coopVein = record.coopVein
		self.chest = record.chest
		self.chests = record.chests
		self.totems = record.totems
		self.extras = record.extras
		self.vault = record.vault
		self.moussarbre = record.guardian
		self.kit = record.kit
		self.returnPart = record.returnPart
		self.returnPrompt = record.returnPrompt
		return true
	end

	-- Ensure the initial active island is visible/aliased (Forêt already is).
	world:setBiome("Foret")
	return world
end

return IslandBuilder
