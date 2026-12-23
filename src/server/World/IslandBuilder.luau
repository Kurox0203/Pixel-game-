--!strict
-- Builds the gray-box world of the phase 1 prototype: station, dock, island, resource nodes,
-- chest and departure/return boards. All parts are anchored and use flat placeholder colors.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)

local PROTOTYPE = GameConfig.Prototype

export type NodeHandle = {
	part: BasePart,
	prompt: ProximityPrompt,
	resourceName: string,
	resourceId: string,
	maxHits: number,
	color: Color3,
}

export type ChestHandle = {
	part: BasePart,
	prompt: ProximityPrompt,
}

export type World = {
	model: Folder,
	station: Model,
	quay: Model,
	island: Model,
	spawn: SpawnLocation,
	departPart: BasePart,
	departPrompt: ProximityPrompt,
	returnPart: BasePart,
	returnPrompt: ProximityPrompt,
	nodes: { NodeHandle },
	chest: ChestHandle,
}

local IslandBuilder = {}

local COLORS = {
	platform = Color3.fromRGB(150, 154, 162),
	grassA = Color3.fromRGB(96, 168, 92),
	grassB = Color3.fromRGB(86, 154, 84),
	dock = Color3.fromRGB(168, 140, 104),
	board = Color3.fromRGB(232, 106, 74),
	chest = Color3.fromRGB(235, 190, 70),
	depleted = Color3.fromRGB(120, 120, 120),
	quayDeck = Color3.fromRGB(172, 142, 104),
	quayEdge = Color3.fromRGB(232, 106, 74),
	quayWood = Color3.fromRGB(168, 130, 90),
	quayMetal = Color3.fromRGB(70, 76, 88),
	lamp = Color3.fromRGB(255, 220, 150),
	cream = Color3.fromRGB(248, 240, 224),
}

type Placement = { x: number, y: number, z: number }

local NODE_DEFS: { { name: string, resource: string, resourceId: string, color: Color3, position: Placement } } = {
	{
		name = "Node_BoisDeSylve",
		resource = "Bois de Sylve",
		resourceId = "BoisDeSylve",
		color = Color3.fromRGB(150, 108, 66),
		position = { x = 28, y = 7, z = 584 },
	},
	{
		name = "Node_EclatDeQuartz",
		resource = "Éclat de Quartz",
		resourceId = "EclatDeQuartz",
		color = Color3.fromRGB(110, 210, 220),
		position = { x = 46, y = 7, z = 606 },
	},
	{
		name = "Node_SableDeVerre",
		resource = "Sable de Verre",
		resourceId = "SableDeVerre",
		color = Color3.fromRGB(235, 196, 100),
		position = { x = 62, y = 7, z = 594 },
	},
}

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

	-- Wooden deck along the train side (x from 4 to 13), top at y = 5.02 so it never z-fights the
	-- platform (top y = 5) and stays flush with the train floor.
	newPart("QuayDeck", Vector3.new(9, 0.6, 70), CFrame.new(8.5, 4.72, -25), COLORS.quayDeck, quay)
	-- Coral safety strip on the train side.
	newPart("QuayEdge", Vector3.new(0.5, 0.3, 70), CFrame.new(4.25, 5.17, -25), COLORS.quayEdge, quay)

	-- Flag pole with the (future player name) fanion and the quay number board.
	newPart("QuayFlagPole", Vector3.new(0.4, 8, 0.4), CFrame.new(15.2, 9, -42), COLORS.quayMetal, quay)
	newPart("QuayFlag", Vector3.new(2.6, 1.8, 0.2), CFrame.new(16.75, 11.9, -42), COLORS.quayEdge, quay)
	newPart("QuayNumberBoard", Vector3.new(2.4, 1.6, 0.2), CFrame.new(15.2, 8.4, -41.7), COLORS.cream, quay)

	-- Two lamp posts and a bench.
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

local function buildStation(parent: Instance): (Model, SpawnLocation, BasePart, ProximityPrompt, Model)
	local station = Instance.new("Model")
	station.Name = "Station"

	-- Platform top at y = 5, flush with the train floor and the island surface.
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

	local quay = buildQuay(station)
	station.Parent = parent
	return station, spawn, board, prompt, quay
end

local function buildIsland(parent: Instance): (Model, BasePart, ProximityPrompt, { NodeHandle }, ChestHandle)
	local island = Instance.new("Model")
	island.Name = "Island"

	local voxel = PROTOTYPE.IslandVoxel
	local grid = PROTOTYPE.IslandGrid
	local center = PROTOTYPE.IslandCenter
	local top = center.y

	-- 16 x 16 cubes of 4 studs = 64 x 64 studs island, top surface at center.y.
	for row = 0, grid - 1 do
		for column = 0, grid - 1 do
			local x = center.x - (grid * voxel) / 2 + voxel / 2 + column * voxel
			local z = center.z - (grid * voxel) / 2 + voxel / 2 + row * voxel
			local color = if (row + column) % 2 == 0 then COLORS.grassA else COLORS.grassB
			local cube = newPart(
				string.format("Ground_%d_%d", column, row),
				Vector3.new(voxel, voxel, voxel),
				CFrame.new(x, top - voxel / 2, z),
				color,
				island
			)
			cube.Locked = true
		end
	end

	-- Dock between the rail end and the island (top at y = 5).
	newPart("Dock", Vector3.new(8, 4, 60), CFrame.new(8, 3, 580), COLORS.dock, island)

	local nodes: { NodeHandle } = {}
	for _, def in NODE_DEFS do
		local nodePart = newPart(
			def.name,
			Vector3.new(4, 4, 4),
			CFrame.new(def.position.x, def.position.y, def.position.z),
			def.color,
			island
		)
		nodePart:SetAttribute("HitsLeft", PROTOTYPE.NodeMaxHits)
		local prompt = newPrompt(nodePart, "Récolter", def.resource, PROTOTYPE.HarvestHoldSeconds, 8)
		local node: NodeHandle = {
			part = nodePart,
			prompt = prompt,
			resourceName = def.resource,
			resourceId = def.resourceId,
			maxHits = PROTOTYPE.NodeMaxHits,
			color = def.color,
		}
		table.insert(nodes, node)
	end

	local chestPart = newPart("Chest", Vector3.new(4, 3, 2), CFrame.new(38, 6.5, 592), COLORS.chest, island)
	local chestPrompt = newPrompt(chestPart, "Ouvrir", "Coffre du chemin", 0.5, 8)

	local returnBoard = newPart("ReturnBoard", Vector3.new(3, 4, 0.5), CFrame.new(18, 7, 600), COLORS.board, island)
	local returnPrompt = newPrompt(returnBoard, "Rentrer à la gare", "Tableau de retour", 1, 10)

	island.Parent = parent
	return island, returnBoard, returnPrompt, nodes, { part = chestPart, prompt = chestPrompt }
end

function IslandBuilder.build(parent: Instance?): World
	local container = parent or workspace
	for _, name in { "Station", "Island", "GrayBoxWorld" } do
		local existing = container:FindFirstChild(name)
		if existing ~= nil then
			existing:Destroy()
		end
	end

	local model = Instance.new("Folder")
	model.Name = "GrayBoxWorld"
	model.Parent = container

	local station, spawn, departPart, departPrompt, quay = buildStation(model)
	local island, returnPart, returnPrompt, nodes, chest = buildIsland(model)

	return {
		model = model,
		station = station,
		quay = quay,
		island = island,
		spawn = spawn,
		departPart = departPart,
		departPrompt = departPrompt,
		returnPart = returnPart,
		returnPrompt = returnPrompt,
		nodes = nodes,
		chest = chest,
	}
end

return IslandBuilder
