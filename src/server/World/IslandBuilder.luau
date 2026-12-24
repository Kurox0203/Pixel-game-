--!strict
-- Builds the gray-box world of the phase 1 prototype: station, dock, island, resource nodes,
-- chest and departure/return boards. All parts are anchored and use flat placeholder colors.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local BiomeDefs = require(ReplicatedStorage.Shared.Config.BiomeDefs)
local ForestKit = require(script.Parent.ForestKit)

local PROTOTYPE = GameConfig.Prototype
local FOREST = BiomeDefs.Foret

export type NodeHandle = {
	part: BasePart,
	prompt: ProximityPrompt,
	resourceName: string,
	resourceId: string,
	maxHits: number,
	color: Color3,
	rare: boolean,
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

export type World = {
	model: Folder,
	station: Model,
	quay: Model,
	quays: { Model },
	island: Model,
	spawn: SpawnLocation,
	departPart: BasePart,
	departPrompt: ProximityPrompt,
	returnPart: BasePart,
	returnPrompt: ProximityPrompt,
	joinPart: BasePart,
	joinPrompt: ProximityPrompt,
	nodes: { NodeHandle },
	chest: ChestHandle,
	chests: { ChestHandle },
	totems: { TotemHandle },
	vault: BasePart,
	moussarbre: BasePart,
	kit: Model,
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
	grassHigh = Color3.fromRGB(76, 146, 84),
	rock = Color3.fromRGB(140, 148, 132),
	water = Color3.fromRGB(88, 190, 200),
	chestHidden = Color3.fromRGB(184, 150, 232),
	totemIdle = Color3.fromRGB(96, 124, 104),
	vaultClosed = Color3.fromRGB(72, 84, 78),
	moussarbre = Color3.fromRGB(86, 150, 90),
}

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

-- Compact station-module quay used for quays 2 to 8 (quay 1 keeps the detailed phase 2 model).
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

-- Hand-designed Forêt island: 160 x 160 stud voxel terrain from BiomeDefs.Foret.island.
-- Each grid column is one block whose height comes from the plan level (0, 1 or 2).
local function buildTerrain(island: Model)
	local plan = FOREST.island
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
				color = if (row + column) % 2 == 0 then COLORS.grassA else COLORS.grassB
			elseif level == 1 then
				color = COLORS.grassHigh
			else
				color = COLORS.rock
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

local function buildIsland(parent: Instance): (
	Model,
	BasePart,
	ProximityPrompt,
	{ NodeHandle },
	ChestHandle,
	{ ChestHandle },
	{ TotemHandle },
	BasePart,
	BasePart,
	Model
)
	local island = Instance.new("Model")
	island.Name = "Island"
	island:SetAttribute("BiomeId", FOREST.id)
	island:SetAttribute("BiomeName", FOREST.name)
	island:SetAttribute("Width", FOREST.island.width)
	island:SetAttribute("Depth", FOREST.island.depth)
	island:SetAttribute("Grid", FOREST.island.grid)
	island:SetAttribute("Cell", FOREST.island.cell)

	buildTerrain(island)

	-- Dock between the rail end and the island (top at y = 5).
	newPart("Dock", Vector3.new(8, 4, 60), CFrame.new(FOREST.dock.x, FOREST.dock.y, FOREST.dock.z), COLORS.dock, island)

	-- Luminous stream along the east side of the clearing.
	local streamFrom = FOREST.stream.from
	local streamTo = FOREST.stream.to
	local streamLength = streamTo.z - streamFrom.z
	local stream = newPart(
		"Stream",
		Vector3.new(6, 0.12, streamLength),
		CFrame.new(streamFrom.x, streamFrom.y + 0.06, (streamFrom.z + streamTo.z) / 2),
		COLORS.water,
		island
	)
	stream.Transparency = 0.25
	stream.CanCollide = false
	stream.Locked = true

	local nodes: { NodeHandle } = {}
	for _, def in FOREST.resources do
		local color = colorFromList(def.color)
		local nodePart = newPart(
			def.nodeName,
			Vector3.new(4, 4, 4),
			CFrame.new(def.position.x, def.position.y, def.position.z),
			color,
			island
		)
		nodePart:SetAttribute("HitsLeft", PROTOTYPE.NodeMaxHits)
		nodePart:SetAttribute("ResourceId", def.id)
		nodePart:SetAttribute("Rare", def.rare)
		local prompt = newPrompt(nodePart, "Récolter", def.name, PROTOTYPE.HarvestHoldSeconds, 8)
		local node: NodeHandle = {
			part = nodePart,
			prompt = prompt,
			resourceName = def.name,
			resourceId = def.id,
			maxHits = PROTOTYPE.NodeMaxHits,
			color = color,
			rare = def.rare == true,
		}
		table.insert(nodes, node)
	end

	local chests: { ChestHandle } = {}
	for _, def in FOREST.chests do
		local chestPart = newPart(
			def.id,
			Vector3.new(4, 3, 2),
			CFrame.new(def.position.x, def.position.y, def.position.z),
			if def.hidden then COLORS.chestHidden else COLORS.chest,
			island
		)
		chestPart:SetAttribute("Kind", def.kind)
		chestPart:SetAttribute("Hidden", def.hidden)
		local chestPrompt = newPrompt(chestPart, "Ouvrir", def.name, 0.5, 8)
		local handle: ChestHandle = {
			id = def.id,
			kind = def.kind,
			name = def.name,
			hidden = def.hidden,
			part = chestPart,
			prompt = chestPrompt,
		}
		table.insert(chests, handle)
	end

	local returnBoard = newPart(
		"ReturnBoard",
		Vector3.new(3, 4, 0.5),
		CFrame.new(FOREST.returnBoard.x, FOREST.returnBoard.y, FOREST.returnBoard.z),
		COLORS.board,
		island
	)
	local returnPrompt = newPrompt(returnBoard, "Rentrer à la gare", "Tableau de retour", 1, 10)

	-- Secret of the Sylve: 3 totems, the Vault and Moussarbre (hidden until solved).
	local totems: { TotemHandle } = {}
	for _, def in FOREST.totems do
		local totemPart = newPart(
			def.partName,
			Vector3.new(2, 5, 2),
			CFrame.new(def.position.x, def.position.y, def.position.z),
			COLORS.totemIdle,
			island
		)
		totemPart:SetAttribute("TotemIndex", def.index)
		totemPart:SetAttribute("Activated", false)
		local totemPrompt = newPrompt(totemPart, "Activer", string.format("Totem de la Sylve %d/3", def.index), 1, 8)
		local handle: TotemHandle = { index = def.index, part = totemPart, prompt = totemPrompt }
		table.insert(totems, handle)
	end

	local vault = newPart(
		"Vault",
		Vector3.new(5, 4, 2),
		CFrame.new(FOREST.vault.x, FOREST.vault.y, FOREST.vault.z),
		COLORS.vaultClosed,
		island
	)
	vault:SetAttribute("Open", false)

	local moussarbre = newPart(
		"Moussarbre",
		Vector3.new(4, 6, 4),
		CFrame.new(FOREST.moussarbre.x, FOREST.moussarbre.y, FOREST.moussarbre.z),
		COLORS.moussarbre,
		island
	)
	moussarbre.CanCollide = false
	moussarbre:SetAttribute("Awake", false)

	local kit = ForestKit.buildAll(island)

	island.Parent = parent
	return island, returnBoard, returnPrompt, nodes, chests[1], chests, totems, vault, moussarbre, kit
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

	local station, spawn, departPart, departPrompt, joinPrompt, quay, quays = buildStation(model)
	local island, returnPart, returnPrompt, nodes, chest, chests, totems, vault, moussarbre, kit = buildIsland(model)

	return {
		model = model,
		station = station,
		quay = quay,
		quays = quays,
		island = island,
		spawn = spawn,
		departPart = departPart,
		departPrompt = departPrompt,
		returnPart = returnPart,
		returnPrompt = returnPrompt,
		joinPart = departPart,
		joinPrompt = joinPrompt,
		nodes = nodes,
		chest = chest,
		chests = chests,
		totems = totems,
		vault = vault,
		moussarbre = moussarbre,
		kit = kit,
	}
end

return IslandBuilder
