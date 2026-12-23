-- Headless client tests (FakeRoblox): TrainRideController with the 7-vehicle train (24 slots),
-- delta carry while walking across all 6 cars, 8 players placed in slots, and TrainScreen v0.

local FakeRoblox = require("./FakeRoblox")
local ModuleLoader = require("./ModuleLoader")

local FULL_LOADOUT = { "Maison", "Atelier", "Stockage", "Laboratoire", "Jardin", "Exposition" }

local function fullOwned(overrides: any?): any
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

local function tier5Train(overrides: any?): any
	return {
		tier = 5,
		loadout = FULL_LOADOUT,
		wagons = fullOwned(overrides),
		appearance = { palettes = {} },
	}
end

local function setup()
	local host = FakeRoblox.new()
	local loader = ModuleLoader.new(host)
	local replicatedStorage = host:getService("ReplicatedStorage")
	loader:mount(replicatedStorage, "src/shared", "Shared")
	local server = loader:mount(host:getService("ServerScriptService"), "src/server", "Server")
	local client = loader:mount(replicatedStorage, "src/client", "Client")
	local assembler = loader:require(server:FindFirstChild("Train"):FindFirstChild("TrainAssembler"))
	local effectsModule = loader:require(server:FindFirstChild("Train"):FindFirstChild("CarEffects"))

	local alice = host:addPlayer("Alice")
	host:getService("Players").LocalPlayer = alice
	local rideModule = loader:require(client:FindFirstChild("Controllers"):FindFirstChild("TrainRideController"))
	local screenModule = loader:require(client:FindFirstChild("Screens"):FindFirstChild("TrainScreen"))

	local state = host:newInstance("Folder")
	state.Name = "ExpeditionState"
	state.Parent = replicatedStorage
	state:SetAttribute("Phase", "Station")

	return {
		host = host,
		loader = loader,
		alice = alice,
		state = state,
		assembler = assembler,
		effectsModule = effectsModule,
		rideModule = rideModule,
		screenModule = screenModule,
	}
end

local function moveTrain(train, rootFrame: CFrame)
	for _, entry in train.parts do
		entry.part.CFrame = rootFrame * entry.offset
	end
end

local function isInsideZone(zone: Instance, position: any): boolean
	local localPosition = zone.CFrame:PointToObjectSpace(position)
	local half = zone.Size * 0.5
	return math.abs(localPosition.X) <= half.X + 0.5
		and math.abs(localPosition.Y) <= half.Y + 0.5
		and math.abs(localPosition.Z) <= half.Z + 0.5
end

local function findZoneAt(train, position: any): string?
	for _, zone in train.zones do
		if isInsideZone(zone, position) then
			return zone.Name
		end
	end
	return nil
end

local function descendantNamed(root: Instance, name: string): Instance?
	for _, descendant in root:GetDescendants() do
		if descendant.Name == name then
			return descendant
		end
	end
	return nil
end

return function(t)
	t:test("TrainRideController carries a rear-car rider across all 6 cars and releases at arrival", function()
		local s = setup()
		local CFrame = s.host.CFrame
		local train = s.assembler.build(nil, tier5Train({ stockage = { owned = true, level = 3 } }))
		t:equal(#train.cars, 6)
		t:equal(#train.cars + 1, 7, "locomotive + 6 cars")
		t:equal(#train.slots, 24)
		t:equal(#train.zones, 6)

		-- Old 45-stud bound would release a rider in car 6 (z = -84.5 from the root).
		local root = s.alice.Character:FindFirstChild("HumanoidRootPart")
		local startFrame = CFrame.new(0, 5, 0)
		root.CFrame = startFrame * CFrame.new(0, 3.5, -84.5)
		moveTrain(train, startFrame)

		local ride = s.rideModule.new()
		ride:start()
		t:isFalse(ride:isLocked())
		-- One stationary frame records the train frame and locks the rider inside RideZone_6.
		s.host:step(1 / 60)
		t:isTrue(ride:isLocked())

		local distance = 0
		local walked = 0
		local visited: { [string]: boolean } = {}
		local function tick(moveBy: number, walkBy: number)
			distance += moveBy
			moveTrain(train, CFrame.new(0, 5, distance))
			root.CFrame = root.CFrame * CFrame.new(0, 0, -walkBy)
			s.host:step(1 / 60)
			local zoneName = findZoneAt(train, root.Position)
			if zoneName ~= nil then
				visited[zoneName] = true
			end
		end

		-- First moving frames lock the rider inside RideZone_6.
		for _ = 1, 5 do
			tick(1, 0)
		end
		t:isTrue(ride:isLocked())
		t:equal(ride:getLockedZoneName(), "RideZone_6")
		local localPos = CFrame.new(0, 5, distance):PointToObjectSpace(root.Position)
		t:isTrue(math.abs(localPos.Z + 84.5) < 0.05, "rider stays at the same place in the rear car")

		-- Walk toward the front (local +Z: the walk input is -walkBy on local -Z, wait: moving
		-- backward by -walkBy would go further back, so walk toward the front with +walkBy below).
		walked = 0
		for _ = 1, 73 do
			distance += 1
			moveTrain(train, CFrame.new(0, 5, distance))
			-- Walk toward the locomotive: +Z in train-local space (world +Z here).
			root.CFrame = root.CFrame * CFrame.new(0, 0, 0.9)
			walked += 0.9
			s.host:step(1 / 60)
			local zoneName = findZoneAt(train, root.Position)
			if zoneName ~= nil then
				visited[zoneName] = true
			end
			t:isTrue(ride:isLocked(), "rider stays locked while walking inside the moving train")
		end
		t:isTrue(math.abs(walked - 65.7) < 0.01)
		for index = 1, 6 do
			t:isTrue(visited[string.format("RideZone_%d", index)] == true, "visited RideZone_" .. index)
		end
		local endLocal = CFrame.new(0, 5, distance):PointToObjectSpace(root.Position)
		t:isTrue(
			math.abs(endLocal.Z + 18.8) < 0.2,
			string.format("walker crossed the train (local z %.2f)", endLocal.Z)
		)

		-- Arrival: the train stops and the phase is Station -> release after 0.25 s.
		s.state:SetAttribute("Phase", "Station")
		for _ = 1, 20 do
			s.host:step(1 / 60)
		end
		t:isFalse(ride:isLocked(), "released at arrival")
		ride:stop()
	end)

	t:test("TrainRideController releases a character that leaves the train volume", function()
		local s = setup()
		local CFrame = s.host.CFrame
		local train = s.assembler.build(nil, tier5Train())
		local root = s.alice.Character:FindFirstChild("HumanoidRootPart")
		root.CFrame = CFrame.new(0, 8.5, -19.5)
		moveTrain(train, CFrame.new(0, 5, 0))

		local ride = s.rideModule.new()
		ride:start()
		moveTrain(train, CFrame.new(0, 5, 1))
		s.host:step(1 / 60)
		t:isTrue(ride:isLocked())
		t:equal(ride:getLockedZoneName(), "RideZone_1")

		root.CFrame = CFrame.new(80, 8.5, 0)
		moveTrain(train, CFrame.new(0, 5, 2))
		s.host:step(1 / 60)
		t:isFalse(ride:isLocked(), "too far from every car -> released")
		ride:stop()
	end)

	t:test("8 players fit in distinct slots spread over the 7 vehicles (24 ride zones/slots)", function()
		local s = setup()
		local CFrame = s.host.CFrame
		local train = s.assembler.build(nil, tier5Train())
		-- Alice (player 1) is in car 6; the other players cover the remaining cars.
		local slotIndexes = { 21, 1, 5, 9, 13, 17, 2, 6 }
		local players = { s.alice }
		for index = 2, 8 do
			table.insert(players, s.host:addPlayer("Player" .. index))
		end

		local trainFrame = CFrame.new(0, 5, 0)
		moveTrain(train, trainFrame)
		local zonesCovered: { [string]: boolean } = {}
		local positions: { any } = {}
		for index, player in players do
			local root = player.Character:FindFirstChild("HumanoidRootPart")
			root.CFrame = trainFrame * train.slots[slotIndexes[index]]
			local zoneName = findZoneAt(train, root.Position)
			t:isTrue(zoneName ~= nil, "player " .. index .. " stands in a RideZone")
			zonesCovered[zoneName :: string] = true
			for _, other in positions do
				t:isTrue((root.Position - other).Magnitude > 0.5, "slots are distinct")
			end
			table.insert(positions, root.Position)
		end
		for index = 1, 6 do
			t:isTrue(zonesCovered[string.format("RideZone_%d", index)] == true, "car " .. index .. " hosts a player")
		end

		-- The local player (Alice) is in car 6 and is carried when the 7-vehicle train moves.
		local aliceRoot = s.alice.Character:FindFirstChild("HumanoidRootPart")
		local zone = descendantNamed(train.model, "RideZone_6")
		t:isTrue(isInsideZone(zone, aliceRoot.Position))
		local ride = s.rideModule.new()
		ride:start()
		moveTrain(train, CFrame.new(0, 5, 1))
		s.host:step(1 / 60)
		t:isTrue(ride:isLocked())
		t:equal(ride:getLockedZoneName(), "RideZone_6")
		ride:stop()
	end)

	t:test("TrainScreen v0 toggles from its button, shows stats/wagons and follows the phase", function()
		local s = setup()
		s.assembler.build(
			nil,
			tier5Train({
				stockage = { owned = true, level = 3 },
				exposition = { owned = true, level = 2 },
			})
		)
		s.state:SetAttribute("Phase", "Station")
		local screen = s.screenModule.new()
		screen:start()
		local playerGui = s.alice:FindFirstChild("PlayerGui")
		local gui = playerGui:FindFirstChild("BlockExpressTrainScreen")
		t:isTrue(gui ~= nil)
		local panel = gui:FindFirstChild("Panel")
		local button = gui:FindFirstChild("ToggleButton")
		t:isTrue(panel ~= nil and panel.Visible == false)
		t:isTrue(button ~= nil and button.Size.Y.Offset >= 44, "touch target >= 44 px")
		t:isFalse(screen:isOpen())

		-- Click the always-visible Train button.
		button.Activated:Fire()
		t:isTrue(screen:isOpen())
		t:isTrue(panel.Visible == true)
		t:equal(panel:FindFirstChild("Title").Text, "Mon train")
		t:equal(panel:FindFirstChild("Subtitle").Text, "Palier T5 — Block Express Originel")
		t:equal(panel:FindFirstChild("Status").Text, "À quai — prêt au départ")
		local stats = panel:FindFirstChild("Stats").Text
		for _, expected in
			{
				"Palier T5 · Block Express Originel",
				"Soute : 550",
				"Rendement : +50 %",
				"Trajet : −40 %",
				"Wagons : 6 / 6",
			}
		do
			t:isTrue(string.find(stats, expected, 1, true) ~= nil, "stats contain " .. expected)
		end
		local wagonText = panel:FindFirstChild("Wagons").Text
		t:equal(
			wagonText,
			"1. Maison — N1\n2. Atelier — N1\n3. Stockage — N3\n4. Laboratoire — N1\n5. Jardin — N1\n6. Exposition — N2"
		)

		-- Phase Travel -> actions locked status.
		s.state:SetAttribute("Phase", "Travel")
		screen:refresh()
		t:equal(panel:FindFirstChild("Status").Text, "En route — actions bloquées")

		-- Second click closes the panel; start/stop owns the GUI lifetime.
		button.Activated:Fire()
		t:isFalse(screen:isOpen())
		screen:start()
		screen:stop()
		t:isNil(playerGui:FindFirstChild("BlockExpressTrainScreen"))
	end)

	t:test("TrainScreen v0 stays valid without an ActiveTrain (T0 fallback, no wagons)", function()
		local s = setup()
		local screen = s.screenModule.new()
		screen:start()
		screen:refresh()
		local gui = s.alice:FindFirstChild("PlayerGui"):FindFirstChild("BlockExpressTrainScreen")
		local panel = gui:FindFirstChild("Panel")
		t:equal(panel:FindFirstChild("Subtitle").Text, "Palier T0 — Vapeur de Bois")
		t:equal(panel:FindFirstChild("Status").Text, "À quai — prêt au départ")
		t:equal(panel:FindFirstChild("Wagons").Text, "Aucun wagon")
		local stats = panel:FindFirstChild("Stats").Text
		t:isTrue(string.find(stats, "Soute : 150", 1, true) ~= nil)
		screen:stop()
	end)
end
