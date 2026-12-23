-- Headless tests for TrainAssembler: assembly from a profile snapshot (tier, loadout, palette),
-- colors, car attributes and tier limits, inside the fake Roblox engine.

local FakeRoblox = require("./FakeRoblox")
local ModuleLoader = require("./ModuleLoader")

local function near(actual, expected, tolerance)
	return math.abs(actual - expected) <= (tolerance or 0.01)
end

local function colorNear(color, r, g, b, tolerance)
	local limit = tolerance or 0.01
	return math.abs(color.R * 255 - r) <= limit
		and math.abs(color.G * 255 - g) <= limit
		and math.abs(color.B * 255 - b) <= limit
end

local function findDescendant(root, name)
	for _, descendant in root:GetDescendants() do
		if descendant.Name == name then
			return descendant
		end
	end
	return nil
end

local function allOwned(overrides: any?): any
	local wagons: any = {
		maison = { owned = true, level = 1 },
		atelier = { owned = true, level = 1 },
		stockage = { owned = true, level = 1 },
		laboratoire = { owned = true, level = 1 },
		jardin = { owned = true, level = 1 },
		exposition = { owned = true, level = 1 },
	}
	if overrides ~= nil then
		for key, value in overrides do
			wagons[key] = value
		end
	end
	return wagons
end

local FULL_LOADOUT = { "Maison", "Atelier", "Stockage", "Laboratoire", "Jardin", "Exposition" }

return function(t)
	local function setup()
		local host = FakeRoblox.new()
		local loader = ModuleLoader.new(host)
		local replicatedStorage = host:getService("ReplicatedStorage")
		loader:mount(replicatedStorage, "src/shared", "Shared")
		local serverScriptService = host:getService("ServerScriptService")
		local server = loader:mount(serverScriptService, "src/server", "Server")
		local trainFolder = server:FindFirstChild("Train")
		local assembler = loader:require(trainFolder:FindFirstChild("TrainAssembler"))
		local carEffects = loader:require(trainFolder:FindFirstChild("CarEffects"))
		return host, assembler, carEffects
	end

	t:test("default build keeps the phase 1 two-car T0 prototype", function()
		local host, assembler = setup()
		local train = assembler.build()
		t:equal(train.model.Name, "ActiveTrain")
		t:equal(train.model.Parent, host.workspace)
		t:equal(#train.cars, 2)
		t:equal(#train.zones, 2)
		t:equal(#train.slots, 8)
		t:equal(train.model:GetAttribute("Tier"), 0)
		t:equal(train.model:GetAttribute("TierName"), "Vapeur de Bois")
		t:equal(train.model:GetAttribute("MaxWagons"), 3)
		t:equal(train.model:GetAttribute("WagonCount"), 2)
		t:equal(train.model:GetAttribute("CargoCapacity"), 150)
		t:equal(train.model:GetAttribute("YieldBonusPercent"), 0)
		t:equal(train.model:GetAttribute("TravelFactor"), 1)

		t:equal(train.cars[1].Name, "Car_1")
		t:equal(train.cars[1]:GetAttribute("WagonId"), "maison")
		t:equal(train.cars[1]:GetAttribute("WagonName"), "Maison")
		t:equal(train.cars[1]:GetAttribute("WagonLevel"), 1)
		t:equal(train.cars[2]:GetAttribute("WagonId"), "atelier")

		t:isTrue(colorNear(findDescendant(train.model, "Locomotive").Color, 58, 72, 94))
		t:isTrue(colorNear(findDescendant(train.model, "LocomotiveTrim").Color, 196, 142, 74))
		t:isTrue(colorNear(findDescendant(train.model, "CarFloor_1").Color, 166, 128, 88))
		t:isTrue(colorNear(findDescendant(train.model, "RightWallFront_1").Color, 212, 122, 92))
		t:isTrue(colorNear(findDescendant(train.model, "LeftTrim_1").Color, 240, 196, 110))
		t:isTrue(findDescendant(train.model, "RideZone_2") ~= nil)
		for _, entry in train.parts do
			t:isTrue(entry.part.Anchored == true, "every train part is anchored")
		end
	end)

	t:test("tier 5 profile builds 7 vehicles with palette colors and stats", function()
		local host, assembler = setup()
		local data = {
			tier = 5,
			loadout = FULL_LOADOUT,
			wagons = allOwned({
				stockage = { owned = true, level = 3 },
				exposition = { owned = true, level = 2 },
			}),
			appearance = {
				palettes = {
					Maison = {
						secondary = { r = 10, g = 20, b = 30 },
						accent = { r = 200, g = 100, b = 50 },
					},
				},
			},
		}
		local train = assembler.build(nil, data)
		t:equal(#train.cars, 6)
		t:equal(#train.zones, 6)
		t:equal(#train.slots, 24)
		t:equal(#train.cars + 1, 7, "locomotive + 6 cars")
		t:equal(train.model:GetAttribute("Tier"), 5)
		t:equal(train.model:GetAttribute("TierName"), "Block Express Originel")
		t:equal(train.model:GetAttribute("MaxWagons"), 6)
		t:equal(train.model:GetAttribute("WagonCount"), 6)
		t:equal(train.model:GetAttribute("CargoCapacity"), 550)
		t:equal(train.model:GetAttribute("YieldBonusPercent"), 50)
		t:equal(train.model:GetAttribute("TravelFactor"), 0.6)

		t:isTrue(colorNear(findDescendant(train.model, "Locomotive").Color, 186, 148, 46))
		t:isTrue(colorNear(findDescendant(train.model, "LocomotiveTrim").Color, 244, 214, 104))
		t:isTrue(colorNear(findDescendant(train.model, "RightWallFront_1").Color, 10, 20, 30), "custom palette")
		t:isTrue(colorNear(findDescendant(train.model, "LeftTrim_1").Color, 200, 100, 50))
		t:isTrue(
			colorNear(findDescendant(train.model, "CarFloor_1").Color, 166, 128, 88),
			"missing channel keeps default"
		)
		t:isTrue(
			colorNear(findDescendant(train.model, "RightWallFront_3").Color, 150, 130, 104),
			"Stockage default palette"
		)

		local lastZone = findDescendant(train.model, "RideZone_6")
		t:isTrue(lastZone ~= nil)
		t:isTrue(near(lastZone.Position.Z, -84.5), "sixth car sits at z = -84.5")
		t:equal(train.cars[6]:GetAttribute("WagonId"), "exposition")
		t:equal(train.cars[6]:GetAttribute("WagonLevel"), 2)

		-- Rebuilding replaces the previous ActiveTrain in the workspace.
		local rebuilt = assembler.build(nil, data)
		local activeCount = 0
		for _, child in host.workspace:GetChildren() do
			if child.Name == "ActiveTrain" then
				activeCount += 1
			end
		end
		t:equal(activeCount, 1)
		t:isTrue(rebuilt.model ~= train.model)
		t:equal(rebuilt.model.Parent, host.workspace)
	end)

	t:test("tier limits and invalid loadouts still produce a valid train", function()
		local _, assembler = setup()
		local capped = assembler.build(nil, { tier = 0, loadout = FULL_LOADOUT, wagons = allOwned() })
		t:equal(#capped.cars, 3, "tier 0 caps at 3 cars")
		t:equal(capped.model:GetAttribute("MaxWagons"), 3)
		t:equal(capped.cars[3]:GetAttribute("WagonId"), "stockage")

		local fallback = assembler.build(nil, {
			tier = 1,
			loadout = { "Laboratoire", "Inexistant" },
			wagons = allOwned({ laboratoire = { owned = false, level = 0 } }),
		})
		t:equal(#fallback.cars, 4, "unowned loadout falls back to owned wagons up to the tier limit")
		t:equal(fallback.cars[1]:GetAttribute("WagonId"), "maison")
		t:equal(fallback.cars[2]:GetAttribute("WagonId"), "atelier")
		t:equal(fallback.cars[3]:GetAttribute("WagonId"), "stockage")
		t:equal(fallback.cars[4]:GetAttribute("WagonId"), "jardin")
		t:equal(fallback.model:GetAttribute("Tier"), 1)
		t:equal(fallback.model:GetAttribute("CargoCapacity"), 150 + 40 + 80, "T1 bonus + owned Stockage N1")

		local empty = assembler.build(nil, { tier = 3, loadout = {}, wagons = {} })
		t:equal(#empty.cars, 1, "never an empty train")
		t:equal(empty.cars[1]:GetAttribute("WagonId"), "maison")
		t:isTrue(colorNear(findDescendant(empty.model, "Locomotive").Color, 86, 142, 186))
	end)

	t:test("CarEffects adds steam, dust and wheels and follows speed/phase/distance", function()
		local _, assembler, carEffects = setup()
		t:equal(carEffects.computeState(60, "Travel").steamRate, 9)
		t:equal(carEffects.computeState(60, "Travel").dustRate, 6)
		t:isTrue(carEffects.computeState(60, "Travel").wheelsMoving)
		t:equal(carEffects.computeState(60, "Station").steamRate, 0)
		t:equal(carEffects.computeState(0, "Travel").dustRate, 0)
		t:isTrue(carEffects.computeState(-5, "Travel").wheelsMoving == false)
		t:isTrue(carEffects.computeState(0 / 0, "Travel").wheelsMoving == false)
		t:equal(carEffects.computeState(5, "Travel").steamRate, 2, "minimum steam rate")
		t:equal(carEffects.computeState(200, "Returning").steamRate, 12, "steam rate capped")
		t:equal(carEffects.computeState(200, "Returning").dustRate, 8, "dust rate capped")

		local data = {
			tier = 5,
			loadout = FULL_LOADOUT,
			wagons = allOwned(),
		}
		local train = assembler.build(nil, data)
		local effects = carEffects.new(train)
		t:equal(effects.model, train.model)
		t:equal(#effects.wheels, 4 + 4 * 6, "4 loco wheels + 4 wheels per car")
		t:equal(train.model:GetAttribute("WheelCount"), 28)
		t:equal(train.model:GetAttribute("CarCount"), 6)
		local steamEmitter = findDescendant(train.model, "SteamEmitter")
		local dustEmitter = findDescendant(train.model, "DustEmitter")
		t:isTrue(steamEmitter ~= nil and dustEmitter ~= nil)
		local steam = steamEmitter:FindFirstChild("Steam")
		local dust = dustEmitter:FindFirstChild("Dust")
		t:isTrue(steam ~= nil and dust ~= nil)
		t:isTrue(steam.Enabled == false and steam.Rate == 0)
		t:isTrue(steamEmitter.Anchored == true and dustEmitter.Anchored == true)
		for _, wheel in effects.wheels do
			t:isTrue(wheel.Anchored == true and wheel.CanCollide == false)
		end

		local state = effects:update({ speed = 60, phase = "Travel", distance = 123.5 })
		t:isTrue(state.wheelsMoving)
		t:isTrue(steam.Enabled == true and dust.Enabled == true)
		t:equal(steam.Rate, 9)
		t:equal(dust.Rate, 6)
		t:equal(train.model:GetAttribute("WheelDistance"), 123.5)
		t:equal(train.model:GetAttribute("SteamRate"), 9)
		t:equal(train.model:GetAttribute("DustRate"), 6)

		-- Train stopped at the island: particles off, distance kept.
		effects:update({ speed = 0, phase = "Exploring", distance = 600 })
		t:isTrue(steam.Enabled == false and dust.Enabled == false)
		t:equal(steam.Rate, 0)
		t:equal(train.model:GetAttribute("WheelDistance"), 600)
		effects:stop()
		t:isTrue(steam.Enabled == false and dust.Enabled == false)
		t:equal(effects:getState().steamRate, 0)
	end)
end
