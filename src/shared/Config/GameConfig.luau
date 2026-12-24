--!strict
-- BLOCK EXPRESS — game configuration. Phase 1 values describe the gray-box prototype.
-- Pure Luau: no Roblox APIs, so it loads under Lune and Roblox. Coordinates are plain { x, y, z }.

local GameConfig = {
	Prototype = {
		BiomeId = "Foret",
		BiomeName = "Forêt de Sylve",

		-- Rail and train (y = train floor top level in studs).
		RailStart = { x = 0, y = 5, z = 0 },
		RailEnd = { x = 0, y = 5, z = 600 },
		TrainSpeed = 60, -- studs per second
		BoardingSeconds = 30,
		CarCenters = { -19.5, -32.5 }, -- local z of each car centre (train front = 0, cars are 13 long)

		-- Gray-box island.
		IslandVoxel = 4,
		IslandGrid = 16, -- 16 x 16 voxels of 4 studs = 64 x 64 studs
		IslandCenter = { x = 44, y = 5, z = 600 }, -- y = island top surface

		-- Gameplay.
		NodeMaxHits = 3,
		HarvestHoldSeconds = 1.2, -- T0 default; per-tier holds live in HarvestRules.toolHoldSeconds
		InteractionDistance = 12,
	},
}

return table.freeze(GameConfig)
