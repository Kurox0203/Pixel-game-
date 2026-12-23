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
