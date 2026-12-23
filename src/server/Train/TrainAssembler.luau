--!strict
-- Builds the anchored train from a profile train snapshot (tier, loadout, palette colors), with
-- grey-box shells in the phase 1 dimensions. With no snapshot, builds the default T0 train
-- (locomotive + Maison + Atelier), matching the phase 1 prototype. TrainAssembler rules come from
-- the pure shared module TrainRules. Server-side module.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TrainRules = require(ReplicatedStorage.Shared.Game.TrainRules)

export type PartOffset = { part: BasePart, offset: CFrame }

export type TrainInstance = {
	model: Model,
	root: BasePart,
	parts: { PartOffset },
	zones: { BasePart },
	cars: { Model },
	slots: { CFrame },
	stats: TrainRules.Stats,
	plan: { TrainRules.CarPlanEntry },
}

local TrainAssembler = {}

local CAR_WIDTH = 7
local WALL_HEIGHT = 3
local WALL_THICKNESS = 0.5

-- Fixed interior / detail colors (shared by the 4 procedural models below).
local LOCO_METAL = Color3.fromRGB(46, 50, 60)
local GLASS = Color3.fromRGB(84, 146, 166)
local LAMP = Color3.fromRGB(255, 220, 150)
local CREAM = Color3.fromRGB(246, 236, 210)
local STEEL = Color3.fromRGB(78, 84, 96)
local WOOD = Color3.fromRGB(156, 118, 82)
local WOOD_DARK = Color3.fromRGB(134, 96, 64)
local WOOD_LIGHT = Color3.fromRGB(176, 140, 96)
local BED_SHEET = Color3.fromRGB(236, 220, 196)
local RUG = Color3.fromRGB(196, 112, 88)

-- Decorative parts never collide, so players keep walking freely through every car.
local DECOR: PartOptions = { collide = false }

local function toColor3(color: TrainRules.RGB): Color3
	return Color3.fromRGB(color.r, color.g, color.b)
end

type PartOptions = { collide: boolean?, transparency: number? }

local function addPart(
	parts: { PartOffset },
	name: string,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	parent: Instance,
	options: PartOptions?
): Part
	local opts: PartOptions = options or {}
	local collide = opts.collide ~= false
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = offset
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = collide
	part.CanTouch = collide
	part.CanQuery = collide
	part.Transparency = opts.transparency or 0
	part.Parent = parent
	table.insert(parts, { part = part, offset = offset })
	return part
end

-- Locomotive model: cab with roof and windows, chimney, steam dome, headlamp, cowcatcher and
-- number plate, all built on top of the phase 1 body block and colored from the tier.
local function addLocomotiveDetails(parts: { PartOffset }, model: Model, tier: TrainRules.TierDef)
	local body = toColor3(tier.color)
	local accent = toColor3(tier.accent)
	addPart(parts, "Cab", Vector3.new(6.2, 2.6, 3.4), CFrame.new(0, 7.3, -10.4), body, model, DECOR)
	addPart(parts, "CabRoof", Vector3.new(6.8, 0.6, 4), CFrame.new(0, 8.9, -10.4), accent, model, DECOR)
	addPart(parts, "CabWindowLeft", Vector3.new(0.3, 1.2, 1.7), CFrame.new(-3.18, 7.6, -10.4), GLASS, model, DECOR)
	addPart(parts, "CabWindowRight", Vector3.new(0.3, 1.2, 1.7), CFrame.new(3.18, 7.6, -10.4), GLASS, model, DECOR)
	addPart(parts, "Chimney", Vector3.new(1.4, 2.2, 1.4), CFrame.new(0, 8.2, -2.6), LOCO_METAL, model, DECOR)
	addPart(parts, "ChimneyTop", Vector3.new(1.9, 0.55, 1.9), CFrame.new(0, 9.55, -2.6), accent, model, DECOR)
	addPart(parts, "SteamDome", Vector3.new(1.7, 0.8, 2.4), CFrame.new(0, 6.9, -5.2), accent, model, DECOR)
	addPart(parts, "Headlamp", Vector3.new(1.1, 1.1, 0.5), CFrame.new(0, 6, 0.35), LAMP, model, DECOR)
	addPart(parts, "Cowcatcher", Vector3.new(6.2, 1.2, 1.3), CFrame.new(0, 0.8, 0.55), LOCO_METAL, model, DECOR)
	addPart(parts, "LocoNumberPlate", Vector3.new(2.6, 0.9, 0.2), CFrame.new(0, 4.2, 0.1), CREAM, model, DECOR)
end

-- Four glass panes per side (rear and front wall sections), clear of the top accent trim.
local function addWindows(parts: { PartOffset }, car: Model, prefix: string, index: number, carZ: number)
	for _, side in { -1, 1 } do
		local sideName = if side < 0 then "Left" else "Right"
		for _, along in { -1, 1 } do
			local alongName = if along < 0 then "Rear" else "Front"
			addPart(
				parts,
				string.format("%sWindow%s%s_%d", prefix, sideName, alongName, index),
				Vector3.new(0.2, 1.1, 2.4),
				CFrame.new(side * 3.47, 1.55, carZ + along * 4),
				GLASS,
				car,
				DECOR
			)
		end
	end
end

-- Maison model: bed, mattress and pillow at the rear, table with lamp, coral rug and windows.
local function addMaisonDetails(parts: { PartOffset }, car: Model, index: number, carZ: number, accent: Color3)
	addWindows(parts, car, "Maison", index, carZ)
	addPart(
		parts,
		"MaisonBed_" .. index,
		Vector3.new(2.2, 0.55, 2.6),
		CFrame.new(-1.85, 0.275, carZ - 4.8),
		WOOD,
		car,
		DECOR
	)
	addPart(
		parts,
		"MaisonMattress_" .. index,
		Vector3.new(2, 0.25, 2.4),
		CFrame.new(-1.85, 0.675, carZ - 4.8),
		BED_SHEET,
		car,
		DECOR
	)
	addPart(
		parts,
		"MaisonPillow_" .. index,
		Vector3.new(1.4, 0.25, 0.6),
		CFrame.new(-1.85, 0.925, carZ - 5.7),
		accent,
		car,
		DECOR
	)
	addPart(
		parts,
		"MaisonTable_" .. index,
		Vector3.new(1.7, 0.75, 1.7),
		CFrame.new(1.9, 0.375, carZ - 4.9),
		WOOD_DARK,
		car,
		DECOR
	)
	addPart(
		parts,
		"MaisonLamp_" .. index,
		Vector3.new(0.45, 0.45, 0.45),
		CFrame.new(1.9, 0.98, carZ - 4.9),
		LAMP,
		car,
		DECOR
	)
	addPart(
		parts,
		"MaisonRug_" .. index,
		Vector3.new(2.4, 0.05, 3.6),
		CFrame.new(0, 0.025, carZ + 3.5),
		RUG,
		car,
		DECOR
	)
end

-- Atelier model: workbench and vise, tool board with two tools, crate with band, anvil, windows.
local function addAtelierDetails(parts: { PartOffset }, car: Model, index: number, carZ: number, accent: Color3)
	addWindows(parts, car, "Atelier", index, carZ)
	addPart(
		parts,
		"AtelierWorkbench_" .. index,
		Vector3.new(2.1, 0.9, 3),
		CFrame.new(-1.85, 0.45, carZ - 4.7),
		WOOD_DARK,
		car,
		DECOR
	)
	addPart(
		parts,
		"AtelierVise_" .. index,
		Vector3.new(0.65, 0.45, 0.65),
		CFrame.new(-1.85, 1.125, carZ - 5.7),
		STEEL,
		car,
		DECOR
	)
	addPart(
		parts,
		"AtelierToolBoard_" .. index,
		Vector3.new(0.2, 1.3, 2.6),
		CFrame.new(-2.84, 1.7, carZ - 4.6),
		WOOD_LIGHT,
		car,
		DECOR
	)
	addPart(
		parts,
		"AtelierTool1_" .. index,
		Vector3.new(0.18, 0.8, 0.22),
		CFrame.new(-2.7, 1.7, carZ - 5.3),
		STEEL,
		car,
		DECOR
	)
	addPart(
		parts,
		"AtelierTool2_" .. index,
		Vector3.new(0.18, 0.55, 0.7),
		CFrame.new(-2.7, 1.65, carZ - 4),
		STEEL,
		car,
		DECOR
	)
	addPart(
		parts,
		"AtelierCrate_" .. index,
		Vector3.new(1.6, 1.25, 1.6),
		CFrame.new(1.95, 0.625, carZ - 5),
		WOOD_LIGHT,
		car,
		DECOR
	)
	addPart(
		parts,
		"AtelierCrateBand_" .. index,
		Vector3.new(1.68, 0.22, 1.68),
		CFrame.new(1.95, 0.9, carZ - 5),
		accent,
		car,
		DECOR
	)
	addPart(
		parts,
		"AtelierAnvilBase_" .. index,
		Vector3.new(0.65, 0.5, 0.65),
		CFrame.new(1.95, 0.25, carZ + 4.9),
		WOOD_DARK,
		car,
		DECOR
	)
	addPart(
		parts,
		"AtelierAnvil_" .. index,
		Vector3.new(1.25, 0.4, 0.6),
		CFrame.new(1.95, 0.7, carZ + 4.9),
		STEEL,
		car,
		DECOR
	)
end

-- Stockage model: no windows, accent ribs along both walls and stacked crates with bands.
local function addStockageDetails(parts: { PartOffset }, car: Model, index: number, carZ: number, accent: Color3)
	local ribOffsets = { -5.1, -3.4, 3.4, 5.1 }
	for _, side in { -1, 1 } do
		local sideName = if side < 0 then "Left" else "Right"
		for slot, offset in ribOffsets do
			addPart(
				parts,
				string.format("StockageRib%s%d_%d", sideName, slot, index),
				Vector3.new(0.16, 2, 0.45),
				CFrame.new(side * 3.53, 1.1, carZ + offset),
				accent,
				car,
				DECOR
			)
		end
	end
	addPart(
		parts,
		"StockageCrate1_" .. index,
		Vector3.new(2.3, 1.7, 2.4),
		CFrame.new(-1.6, 0.85, carZ - 4.9),
		WOOD_LIGHT,
		car,
		DECOR
	)
	addPart(
		parts,
		"StockageCrateBand1_" .. index,
		Vector3.new(2.38, 0.25, 2.48),
		CFrame.new(-1.6, 1.1, carZ - 4.9),
		accent,
		car,
		DECOR
	)
	addPart(
		parts,
		"StockageCrate2_" .. index,
		Vector3.new(1.7, 1.25, 1.7),
		CFrame.new(1.9, 0.625, carZ - 5.2),
		WOOD,
		car,
		DECOR
	)
	addPart(
		parts,
		"StockageCrateBand2_" .. index,
		Vector3.new(1.78, 0.2, 1.78),
		CFrame.new(1.9, 0.8, carZ - 5.2),
		accent,
		car,
		DECOR
	)
	addPart(
		parts,
		"StockageCrate3_" .. index,
		Vector3.new(1.5, 1.1, 1.5),
		CFrame.new(1.9, 0.55, carZ + 5.1),
		WOOD,
		car,
		DECOR
	)
	addPart(
		parts,
		"StockageCrate4_" .. index,
		Vector3.new(1.2, 1, 1.3),
		CFrame.new(-1.6, 2.2, carZ - 4.9),
		WOOD_DARK,
		car,
		DECOR
	)
end

-- Adds the wagon-type interior and returns the model kind stored on the car model.
local function addCarDetails(parts: { PartOffset }, car: Model, entry: TrainRules.CarPlanEntry, accent: Color3): string
	local wagonId = entry.wagonId
	if wagonId == "maison" then
		addMaisonDetails(parts, car, entry.index, entry.z, accent)
		return "Maison"
	elseif wagonId == "atelier" then
		addAtelierDetails(parts, car, entry.index, entry.z, accent)
		return "Atelier"
	elseif wagonId == "stockage" then
		addStockageDetails(parts, car, entry.index, entry.z, accent)
		return "Stockage"
	end
	return "Standard"
end

function TrainAssembler.build(parent: Instance?, trainData: any?): TrainInstance
	local data = if trainData ~= nil then trainData else TrainRules.defaultTrain()
	local stats = TrainRules.computeStats(data)
	local plan = TrainRules.carPlan(data)
	local tier = TrainRules.getTier(stats.tier)

	local container = parent or workspace
	local existing = container:FindFirstChild("ActiveTrain")
	if existing ~= nil then
		existing:Destroy()
	end

	local model = Instance.new("Model")
	model.Name = "ActiveTrain"
	model:SetAttribute("Tier", stats.tier)
	model:SetAttribute("TierName", stats.tierName)
	model:SetAttribute("MaxWagons", stats.maxWagons)
	model:SetAttribute("CargoCapacity", stats.cargoCapacity)
	model:SetAttribute("YieldBonusPercent", stats.yieldBonusPercent)
	model:SetAttribute("TravelFactor", stats.travelFactor)
	model:SetAttribute("WagonCount", #plan)
	model:SetAttribute("LocomotiveModel", "Steam")

	local parts: { PartOffset } = {}
	local zones: { BasePart } = {}
	local cars: { Model } = {}
	local slots: { CFrame } = {}

	-- Invisible root at the train front (local origin): clients read it as the train frame.
	local root = addPart(parts, "Root", Vector3.new(1, 1, 1), CFrame.identity, Color3.new(1, 1, 1), model, {
		collide = false,
		transparency = 1,
	})

	-- Locomotive: single solid block from z = -13 to z = 0, flush with the first car.
	addPart(parts, "Locomotive", Vector3.new(7, 6, 13), CFrame.new(0, 3, -6.5), toColor3(tier.color), model)
	addPart(
		parts,
		"LocomotiveTrim",
		Vector3.new(7.2, 1.2, 0.8),
		CFrame.new(0, 4.2, -0.4),
		toColor3(tier.accent),
		model,
		{ collide = false }
	)
	addLocomotiveDetails(parts, model, tier)

	for _, entry in plan do
		local index = entry.index
		local carZ = entry.z
		local car = Instance.new("Model")
		car.Name = string.format("Car_%d", index)
		car:SetAttribute("WagonId", entry.wagonId)
		car:SetAttribute("WagonName", entry.name)
		car:SetAttribute("WagonLevel", entry.level)
		car.Parent = model
		table.insert(cars, car)

		local floorColor = toColor3(entry.palette.primary)
		local wallColor = toColor3(entry.palette.secondary)
		local accentColor = toColor3(entry.palette.accent)
		car:SetAttribute("CarModel", addCarDetails(parts, car, entry, accentColor))

		-- Floor: top at local y = 0.
		addPart(
			parts,
			string.format("CarFloor_%d", index),
			Vector3.new(CAR_WIDTH, 1, entry.length),
			CFrame.new(0, -0.5, carZ),
			floorColor,
			car
		)

		-- Side walls with a 3-stud doorway in the middle (z from carZ - 1.5 to carZ + 1.5).
		for _, side in { -1, 1 } do
			local x = side * (CAR_WIDTH / 2 - WALL_THICKNESS / 2)
			local prefix = if side < 0 then "Left" else "Right"
			for _, along in { -1, 1 } do
				addPart(
					parts,
					string.format("%sWall%s_%d", prefix, if along < 0 then "Rear" else "Front", index),
					Vector3.new(WALL_THICKNESS, WALL_HEIGHT, 5),
					CFrame.new(x, WALL_HEIGHT / 2, carZ + along * 4),
					wallColor,
					car
				)
			end
			-- Accent trim along the top of each side wall (palette accent color).
			addPart(
				parts,
				string.format("%sTrim_%d", prefix, index),
				Vector3.new(WALL_THICKNESS + 0.1, 0.6, entry.length - 1),
				CFrame.new(x, WALL_HEIGHT - 0.5, carZ),
				accentColor,
				car,
				{ collide = false }
			)
		end

		-- End walls.
		for _, along in { -1, 1 } do
			addPart(
				parts,
				string.format("EndWall%s_%d", if along < 0 then "Rear" else "Front", index),
				Vector3.new(CAR_WIDTH, WALL_HEIGHT, WALL_THICKNESS),
				CFrame.new(0, WALL_HEIGHT / 2, carZ + along * (entry.length / 2 - WALL_THICKNESS / 2)),
				wallColor,
				car
			)
		end

		-- Invisible ride zone: a character whose root is inside is carried by TrainRideController.
		local zone = addPart(
			parts,
			string.format("RideZone_%d", index),
			Vector3.new(6, 8, 12),
			CFrame.new(0, 4, carZ),
			Color3.new(1, 1, 1),
			car,
			{ collide = false, transparency = 1 }
		)
		table.insert(zones, zone)

		-- Boarding slots (character root positions, in train-local space).
		for _, x in { -1.25, 1.25 } do
			for _, z in { carZ - 2.5, carZ + 2.5 } do
				table.insert(slots, CFrame.new(x, 3.5, z))
			end
		end
	end

	model.Parent = container
	return {
		model = model,
		root = root,
		parts = parts,
		zones = zones,
		cars = cars,
		slots = slots,
		stats = stats,
		plan = plan,
	}
end

return TrainAssembler
