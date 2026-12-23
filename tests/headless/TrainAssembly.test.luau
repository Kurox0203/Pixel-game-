-- Headless tests for TrainAssembler: assembly from a profile snapshot (tier, loadout, palette),
-- colors, car attributes and tier limits, inside the fake Roblox engine.

local FakeRoblox = require("./FakeRoblox")
local ModuleLoader = require("./ModuleLoader")
local AssetBudget = require("../../src/shared/Game/AssetBudget")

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

	t:test("procedural models detail the locomotive and the Maison, Atelier and Stockage cars", function()
		local _, assembler = setup()
		local train = assembler.build()
		t:equal(train.model:GetAttribute("LocomotiveModel"), "Steam")

		local function inTrainParts(part)
			for _, entry in train.parts do
				if entry.part == part then
					return entry
				end
			end
			return nil
		end

		-- Locomotive model: cab, chimney, headlamp, cowcatcher and number plate.
		local locoDetails = {
			"Cab",
			"CabRoof",
			"CabWindowLeft",
			"CabWindowRight",
			"Chimney",
			"ChimneyTop",
			"SteamDome",
			"Headlamp",
			"Cowcatcher",
			"LocoNumberPlate",
		}
		for _, name in locoDetails do
			local part = findDescendant(train.model, name)
			t:isTrue(part ~= nil, "locomotive part " .. name)
			t:isTrue(part.Parent == train.model)
			t:isTrue(part.Anchored == true and part.CanCollide == false)
			t:isTrue(inTrainParts(part) ~= nil, name .. " moves with the train")
		end
		t:isTrue(colorNear(findDescendant(train.model, "Cab").Color, 58, 72, 94))
		t:isTrue(colorNear(findDescendant(train.model, "CabRoof").Color, 196, 142, 74))
		t:isTrue(colorNear(findDescendant(train.model, "Headlamp").Color, 255, 220, 150))
		t:isTrue(near(findDescendant(train.model, "Cab").Position.Y, 7.3), "cab sits above the body")
		t:isTrue(near(findDescendant(train.model, "Headlamp").Position.Z, 0.35), "headlamp faces forward")
		local chimneyTop = findDescendant(train.model, "ChimneyTop")
		t:isTrue(chimneyTop.Position.Y + chimneyTop.Size.Y / 2 > 9.5, "chimney rises above the boiler")
		local cabEntry = inTrainParts(findDescendant(train.model, "Cab"))
		t:isTrue(near(cabEntry.offset.Position.Y, 7.3))

		-- Maison (Car_1 in the default T0 train).
		local maison = train.cars[1]
		t:equal(maison:GetAttribute("CarModel"), "Maison")
		local maisonParts = {
			"MaisonWindowLeftRear_1",
			"MaisonWindowLeftFront_1",
			"MaisonWindowRightRear_1",
			"MaisonWindowRightFront_1",
			"MaisonBed_1",
			"MaisonMattress_1",
			"MaisonPillow_1",
			"MaisonTable_1",
			"MaisonLamp_1",
			"MaisonRug_1",
		}
		for _, name in maisonParts do
			local part = findDescendant(maison, name)
			t:isTrue(part ~= nil, "maison part " .. name)
			t:isTrue(part.Parent == maison)
			t:isTrue(part.Anchored == true and part.CanCollide == false)
			t:isTrue(inTrainParts(part) ~= nil, name .. " is driven by TrainMotion")
		end
		t:isTrue(colorNear(findDescendant(maison, "MaisonPillow_1").Color, 240, 196, 110), "pillow uses the accent")
		t:isTrue(colorNear(findDescendant(maison, "MaisonWindowLeftRear_1").Color, 84, 146, 166))

		-- Atelier (Car_2 in the default T0 train).
		local atelier = train.cars[2]
		t:equal(atelier:GetAttribute("CarModel"), "Atelier")
		local atelierParts = {
			"AtelierWindowLeftRear_2",
			"AtelierWindowRightFront_2",
			"AtelierWorkbench_2",
			"AtelierVise_2",
			"AtelierToolBoard_2",
			"AtelierTool1_2",
			"AtelierTool2_2",
			"AtelierCrate_2",
			"AtelierCrateBand_2",
			"AtelierAnvilBase_2",
			"AtelierAnvil_2",
		}
		for _, name in atelierParts do
			local part = findDescendant(atelier, name)
			t:isTrue(part ~= nil, "atelier part " .. name)
			t:isTrue(part.Parent == atelier)
			t:isTrue(part.Anchored == true and part.CanCollide == false)
			t:isTrue(inTrainParts(part) ~= nil, name .. " is driven by TrainMotion")
		end
		t:isTrue(colorNear(findDescendant(atelier, "AtelierCrateBand_2").Color, 230, 180, 96))

		-- Stockage (Car_3 when a Stockage wagon is loaded).
		local loaded = assembler.build(nil, { tier = 0, loadout = FULL_LOADOUT, wagons = allOwned() })
		local stockage = loaded.cars[3]
		t:equal(stockage:GetAttribute("WagonId"), "stockage")
		t:equal(stockage:GetAttribute("CarModel"), "Stockage")
		for slot = 1, 4 do
			for _, side in { "Left", "Right" } do
				local rib = stockage:FindFirstChild(string.format("StockageRib%s%d_3", side, slot))
				t:isTrue(rib ~= nil, "stockage rib " .. side .. slot)
				t:isTrue(rib.Anchored == true and rib.CanCollide == false and rib.Parent == stockage)
			end
		end
		for _, name in
			{
				"StockageCrate1_3",
				"StockageCrateBand1_3",
				"StockageCrate2_3",
				"StockageCrateBand2_3",
				"StockageCrate3_3",
				"StockageCrate4_3",
			}
		do
			local part = findDescendant(stockage, name)
			t:isTrue(part ~= nil, "stockage part " .. name)
			t:isTrue(part.Anchored == true and part.CanCollide == false)
		end
		for _, descendant in stockage:GetDescendants() do
			t:isTrue(string.find(descendant.Name, "Window") == nil, "Stockage has no windows")
		end
		t:isTrue(colorNear(findDescendant(stockage, "StockageRibLeft1_3").Color, 200, 170, 110))

		-- Laboratoire, Jardin and Exposition also have detailed procedural models.
		local full = assembler.build(nil, { tier = 5, loadout = FULL_LOADOUT, wagons = allOwned() })
		local laboratoire = full.cars[4]
		local jardin = full.cars[5]
		local exposition = full.cars[6]
		t:equal(laboratoire:GetAttribute("WagonId"), "laboratoire")
		t:equal(laboratoire:GetAttribute("CarModel"), "Laboratoire")
		t:equal(jardin:GetAttribute("WagonId"), "jardin")
		t:equal(jardin:GetAttribute("CarModel"), "Jardin")
		t:equal(exposition:GetAttribute("WagonId"), "exposition")
		t:equal(exposition:GetAttribute("CarModel"), "Exposition")
		local function inFullParts(part)
			for _, item in full.parts do
				if item.part == part then
					return item
				end
			end
			return nil
		end

		local labParts = {
			"LaboratoireWindowLeftRear_4",
			"LaboratoireWindowRightFront_4",
			"LaboratoireBench_4",
			"LaboratoireScanner_4",
			"LaboratoireConsole_4",
			"LaboratoireScreen_4",
			"LaboratoireShelf_4",
			"LaboratoireFlask1_4",
			"LaboratoireFlask2_4",
			"LaboratoireJar1_4",
			"LaboratoireJar2_4",
			"LaboratoireRug_4",
		}
		for _, name in labParts do
			local part = findDescendant(laboratoire, name)
			t:isTrue(part ~= nil, "laboratoire part " .. name)
			t:isTrue(part.Parent == laboratoire and part.Anchored == true and part.CanCollide == false)
			t:isTrue(inFullParts(part) ~= nil, name .. " moves with the train")
		end
		t:isTrue(colorNear(findDescendant(laboratoire, "LaboratoireFlask1_4").Color, 120, 220, 190))
		t:isTrue(colorNear(findDescendant(laboratoire, "LaboratoireScreen_4").Color, 150, 245, 225))

		local jardinParts = {
			"JardinWindowLeftRear_5",
			"JardinPlot1_5",
			"JardinPlot2_5",
			"JardinPlot3_5",
			"JardinPlot4_5",
			"JardinSprout1_5",
			"JardinSprout2_5",
			"JardinSprout3_5",
			"JardinSprout4_5",
			"JardinWateringCan_5",
			"JardinSeedSack_5",
			"JardinTrellis_5",
			"JardinLamp_5",
		}
		for _, name in jardinParts do
			local part = findDescendant(jardin, name)
			t:isTrue(part ~= nil, "jardin part " .. name)
			t:isTrue(part.Parent == jardin and part.Anchored == true and part.CanCollide == false)
			t:isTrue(inFullParts(part) ~= nil, name .. " moves with the train")
		end
		t:isTrue(colorNear(findDescendant(jardin, "JardinPlot1_5").Color, 92, 66, 48))
		t:isTrue(colorNear(findDescendant(jardin, "JardinSprout1_5").Color, 124, 196, 98))

		local expositionParts = {
			"ExpositionWindowRightRear_6",
			"ExpositionPedestal1_6",
			"ExpositionPedestal2_6",
			"ExpositionPedestal3_6",
			"ExpositionPedestal4_6",
			"ExpositionPad1_6",
			"ExpositionPad4_6",
			"ExpositionBanner_6",
			"ExpositionSpotLeft_6",
			"ExpositionSpotRight_6",
			"ExpositionArch_6",
		}
		for _, name in expositionParts do
			local part = findDescendant(exposition, name)
			t:isTrue(part ~= nil, "exposition part " .. name)
			t:isTrue(part.Parent == exposition and part.Anchored == true and part.CanCollide == false)
			t:isTrue(inFullParts(part) ~= nil, name .. " moves with the train")
		end
		t:isTrue(colorNear(findDescendant(exposition, "ExpositionPad1_6").Color, 110, 220, 210))

		-- Mesh / 4-tints metadata and triangle budgets on every car and on the convoy.
		local wagonRow = AssetBudget.getAsset("wagon")
		local convoyRow = AssetBudget.getAsset("train_convoy")
		local locoRow = AssetBudget.getAsset("locomotive_t0")
		t:equal(full.model:GetAttribute("TonesPerFace"), 4)
		t:equal(full.model:GetAttribute("MeshParts"), 0)
		t:equal(full.model:GetAttribute("BudgetCategory"), "train_convoy")
		local convoyTriangles = full.model:GetAttribute("Triangles")
		t:isTrue(convoyTriangles == #full.parts * 12, "convoy triangles = parts x 12")
		t:isTrue(convoyTriangles > 0 and convoyTriangles <= convoyRow.target, "convoy within target")
		local locoTriangles = full.model:GetAttribute("LocomotiveTriangles")
		t:isTrue(locoTriangles > 0 and locoTriangles <= locoRow.target, "locomotive within target")
		for index, car in full.cars do
			local triangles = car:GetAttribute("Triangles")
			t:equal(car:GetAttribute("TonesPerFace"), 4, "car " .. index .. " 4 tints per face")
			t:equal(car:GetAttribute("MeshParts"), 0)
			t:isTrue(triangles > 0 and triangles <= wagonRow.target, "car " .. index .. " within wagon target")
		end
		for _, entry in full.parts do
			t:equal(entry.part:GetAttribute("TonesPerFace"), 4)
			t:isTrue(entry.part:GetAttribute("Tint1") ~= nil, "Tint1")
			t:isTrue(entry.part:GetAttribute("Tint2") ~= nil, "Tint2")
			t:isTrue(entry.part:GetAttribute("Tint3") ~= nil, "Tint3")
			t:isTrue(entry.part:GetAttribute("Tint4") ~= nil, "Tint4")
		end

		-- Exposition wagon: N2 exposes 6 pedestals and shows the assigned tamed Echoes.
		local withEchoes = assembler.build(nil, {
			tier = 5,
			loadout = FULL_LOADOUT,
			wagons = allOwned({ exposition = { owned = true, level = 2 } }),
			appearance = { palettes = {} },
			exposition = { slots = { "Sporrin", "", "Moussarbre" } },
		})
		local expo = withEchoes.cars[6]
		t:equal(expo:GetAttribute("CarModel"), "Exposition")
		for slot = 1, 6 do
			local pedestal = findDescendant(expo, string.format("ExpositionPedestal%d_6", slot))
			t:isTrue(pedestal ~= nil, "N2 pedestal " .. slot)
		end
		local figure1 = expo:FindFirstChild("ExpositionFigure1_6")
		local figure3 = expo:FindFirstChild("ExpositionFigure3_6")
		t:isTrue(figure1 ~= nil and figure3 ~= nil, "figurines on slots 1 and 3")
		t:isNil(expo:FindFirstChild("ExpositionFigure2_6"), "empty slot has no figurine")
		t:equal(figure1:GetAttribute("EchoId"), "Sporrin")
		t:equal(figure1:GetAttribute("Rarity"), "Common")
		t:equal(figure3:GetAttribute("EchoId"), "Moussarbre")
		t:equal(figure3:GetAttribute("Rarity"), "Legendary")
		local figureInParts = false
		for _, entry in withEchoes.parts do
			if entry.part == figure3 then
				figureInParts = true
			end
		end
		t:isTrue(figureInParts, "figurine rides with the train")
		t:equal(figure3:GetAttribute("TonesPerFace"), 4)
		local expoTriangles = expo:GetAttribute("Triangles")
		t:isTrue(expoTriangles > 0 and expoTriangles <= wagonRow.target, "Exposition N2 stays in the wagon budget")
		t:equal(expo:GetAttribute("MeshParts"), 0)

		-- N1 only has 4 pedestals even if 6 Echoes are listed.
		local n1 = assembler.build(nil, {
			tier = 5,
			loadout = FULL_LOADOUT,
			wagons = allOwned({ exposition = { owned = true, level = 1 } }),
			appearance = { palettes = {} },
			exposition = { slots = { "Sporrin", "Brindille", "Chantelune", "Moussarbre", "Sylvocorne", "Cristou" } },
		})
		local expoN1 = n1.cars[6]
		t:isNil(findDescendant(expoN1, "ExpositionPedestal5_6"), "N1 has 4 pedestals")
		t:isNil(expoN1:FindFirstChild("ExpositionFigure5_6"), "N1 ignores the 5th slot")
		t:isTrue(expoN1:FindFirstChild("ExpositionFigure4_6") ~= nil)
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
