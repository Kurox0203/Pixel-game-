-- Headless end-to-end test of the BLOCK EXPRESS phase 1 server loop.
-- Runs the real server entry point inside FakeRoblox under Lune:
--   Station -> Boarding -> Travel -> Exploring (harvest) -> Returning -> Station
-- No Roblox engine is involved. Engine-only behaviour (client ride lock, HUD, replication,
-- humanoid physics) is out of scope.

local Harness = require("./ServerHarness")

local NODE_NAMES = { "Node_BoisDeSylve", "Node_Sporange", "Node_FibreDeMousse", "Node_SeveCristalline" }
local NODE_COLORS = {
	{ 150, 108, 66 },
	{ 235, 140, 72 },
	{ 104, 160, 96 },
	{ 110, 220, 210 },
}

local function near(actual, x, y, z, tolerance)
	local limit = tolerance or 0.01
	return math.abs(actual.X - x) <= limit and math.abs(actual.Y - y) <= limit and math.abs(actual.Z - z) <= limit
end

local function distanceBetween(a, b)
	local dx, dy, dz = a.X - b.X, a.Y - b.Y, a.Z - b.Z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function colorNear(color, r, g, b, tolerance)
	local limit = tolerance or 0.01
	return math.abs(color.R * 255 - r) <= limit
		and math.abs(color.G * 255 - g) <= limit
		and math.abs(color.B * 255 - b) <= limit
end

local function notificationText(entry)
	if entry == nil or entry.payload == nil then
		return nil
	end
	return entry.payload.text
end

local function hasNotification(harness, player, pattern)
	for _, entry in harness:notifications(player) do
		local text = notificationText(entry)
		if text ~= nil and string.find(text, pattern, 1, true) ~= nil then
			return true
		end
	end
	return false
end

local function hasLog(harness, pattern)
	for _, entry in harness.host.logs do
		if string.find(entry.text, pattern, 1, true) ~= nil then
			return true
		end
	end
	return false
end

local function assertNoHandlerFailures(t, harness)
	for _, entry in harness.host.logs do
		if entry.source == "warn" then
			t:isFalse(string.find(entry.text, "handler failed", 1, true) ~= nil, "handler failure: " .. entry.text)
		end
		t:isFalse(string.find(entry.text, "bootstrap failed", 1, true) ~= nil, "bootstrap failure: " .. entry.text)
	end
end

local function nodesOf(harness)
	local nodes = {}
	for index, name in NODE_NAMES do
		local part = harness.island:FindFirstChild(name)
		assert(part ~= nil, "missing node " .. name)
		table.insert(nodes, {
			part = part,
			prompt = harness:prompt(part),
			color = NODE_COLORS[index],
			name = name,
		})
	end
	return nodes
end

local function depart(harness, players)
	local board = harness.station:FindFirstChild("DepartureBoard")
	for _, player in players do
		harness:moveNear(player, board)
	end
	harness:trigger(harness:prompt(board), players[1])
end

local function reachIsland(harness)
	harness:advanceUntilPhase("Travel", 35)
	return harness:advanceUntilPhase("Exploring", 20)
end

local function requestReturn(harness, players)
	local board = harness.island:FindFirstChild("ReturnBoard")
	for _, player in players do
		harness:moveNear(player, board)
	end
	harness:trigger(harness:prompt(board), players[1])
end

return function(t)
	t:test("server boot builds the gray-box world, train and leaderstats", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		local bob = h:addPlayer("Bob")

		t:equal(h:phase(), "Station")
		t:equal(h:attribute("BiomeId"), "Foret")
		t:equal(h:attribute("BiomeName"), "Forêt de Sylve")
		t:equal(h:attribute("Countdown"), 0)
		t:equal(h:attribute("TrainDistance"), 0)
		t:equal(h:attribute("TrainTier"), 0)
		t:equal(h:attribute("TrainWagons"), 2)
		t:equal(h.train:GetAttribute("Tier"), 0)
		t:equal(h.train:GetAttribute("WagonCount"), 2)
		t:isTrue(math.abs(h:attribute("RailLength") - 600) < 0.01)

		t:isTrue(h.world ~= nil and h.world.Name == "GrayBoxWorld")
		t:isTrue(h.station ~= nil and h.island ~= nil and h.train ~= nil)

		local groundCount = 0
		for _, child in h.island:GetChildren() do
			if string.sub(child.Name, 1, 7) == "Ground_" then
				groundCount += 1
			end
		end
		t:equal(groundCount, 400)

		local nodes = nodesOf(h)
		for _, node in nodes do
			t:equal(node.part:GetAttribute("HitsLeft"), 3)
			t:isTrue(node.prompt.Enabled == true)
			t:isTrue(colorNear(node.part.Color, node.color[1], node.color[2], node.color[3], 0.001))
		end

		t:isTrue(h.island:FindFirstChild("Dock") ~= nil)
		t:isTrue(h.island:FindFirstChild("Chest") ~= nil)
		t:isTrue(h.island:FindFirstChild("ChestHidden") ~= nil)
		t:isTrue(h.island:FindFirstChild("ReturnBoard") ~= nil)
		t:isTrue(h.station:FindFirstChild("Spawn"):IsA("SpawnLocation"))
		t:isTrue(h.station:FindFirstChild("DepartureBoard") ~= nil)

		-- Station quay: deck flush with the platform, edge strip, flag, lamps and bench.
		local quay = h.station:FindFirstChild("Quay")
		t:isTrue(quay ~= nil and quay:IsA("Model"))
		t:equal(quay:GetAttribute("Number"), 1)
		t:equal(quay:GetAttribute("Length"), 70)
		local deck = quay:FindFirstChild("QuayDeck")
		t:isTrue(deck ~= nil and near(deck.Position, 8.5, 4.72, -25))
		t:equal(deck.Size.X, 9)
		t:isTrue(math.abs(deck.Position.Y + deck.Size.Y / 2 - 5.02) < 0.001, "deck top flush with the train floor")
		local edge = quay:FindFirstChild("QuayEdge")
		t:isTrue(edge ~= nil and near(edge.Position, 4.25, 5.17, -25))
		t:isTrue(edge.Position.Y + edge.Size.Y / 2 > deck.Position.Y + deck.Size.Y / 2)
		for _, name in
			{
				"QuayFlagPole",
				"QuayFlag",
				"QuayNumberBoard",
				"QuayLampPost_1",
				"QuayLampGlow_1",
				"QuayLampPost_2",
				"QuayLampGlow_2",
				"QuayBenchSeat",
				"QuayBenchBack",
				"QuayBenchLeg_1",
				"QuayBenchLeg_2",
			}
		do
			local part = quay:FindFirstChild(name)
			t:isTrue(part ~= nil and part:IsA("BasePart"), "quay part " .. name)
			t:isTrue(part.Anchored == true, name .. " is anchored")
		end
		for _, child in quay:GetChildren() do
			t:isTrue(child:IsA("BasePart") and child.Parent == quay)
		end

		local rail = h.world:FindFirstChild("Rail")
		t:isTrue(rail ~= nil and rail:IsA("Model"))
		t:equal(#rail:GetChildren(), 30)

		local carCount = 0
		local rideZones = 0
		for _, child in h.train:GetChildren() do
			if child:IsA("Model") then
				carCount += 1
			end
		end
		for _, descendant in h.train:GetDescendants() do
			if descendant:IsA("BasePart") and string.sub(descendant.Name, 1, 9) == "RideZone_" then
				rideZones += 1
			end
		end
		t:equal(carCount, 2)
		t:equal(rideZones, 2)
		t:isTrue(near(h.train.Root.Position, 0, 5, 0))

		for _, player in { alice, bob } do
			t:equal(h:stat(player, "Éclats"), 0)
			t:equal(h:stat(player, "Coffres"), 0)
		end
		assertNoHandlerFailures(t, h)
	end)

	t:test("station guards reject harvest, return and far departure, then boarding seats everyone", function()
		local h = Harness.new({ players = { "Alice", "Bob" } })
		local alice, bob = h.players[1], h.players[2]
		local nodes = nodesOf(h)
		local departPrompt = h:prompt(h.station:FindFirstChild("DepartureBoard"))
		local returnPrompt = h:prompt(h.island:FindFirstChild("ReturnBoard"))
		local chest = h.island:FindFirstChild("Chest")

		-- Players stand at the station spawn, too far from the departure board (about 14.2 studs).
		h:trigger(departPrompt, alice)
		t:equal(h:phase(), "Station")
		t:equal(#h:notifications(alice), 0)
		t:isTrue(hasLog(h, "Rejected depart trigger"))

		-- Harvest in the Station phase does nothing and explains why.
		h:moveNear(alice, nodes[1].part)
		h:trigger(nodes[1].prompt, alice)
		t:equal(nodes[1].part:GetAttribute("HitsLeft"), 3)
		t:equal(h:stat(alice, "Éclats"), 0)
		t:equal(notificationText(h:lastNotification(alice)), "Le convoi n'est pas encore arrivé sur l'île.")

		h:wait(0.25)
		h:moveNear(alice, chest)
		h:trigger(h:prompt(chest), alice)
		t:equal(h:stat(alice, "Coffres"), 0)
		t:equal(notificationText(h:lastNotification(alice)), "Le convoi n'est pas encore arrivé sur l'île.")

		-- Return is refused outside the island, even next to the return board.
		h:wait(0.25)
		h:moveNear(alice, h.island:FindFirstChild("ReturnBoard"))
		h:trigger(returnPrompt, alice)
		t:equal(h:phase(), "Station")
		t:equal(notificationText(h:lastNotification(alice)), "Le retour n'est possible que depuis l'île.")

		-- A nearby departure starts boarding for everyone and teleports both players in the train.
		h:moveNear(alice, h.station:FindFirstChild("DepartureBoard"))
		h:wait(0.25)
		h:trigger(departPrompt, alice)
		t:equal(h:phase(), "Boarding")
		t:equal(h:attribute("Countdown"), 30)
		t:isTrue(near(h:rootPosition(alice), -1.25, 8.5, -22))
		t:isTrue(near(h:rootPosition(bob), -1.25, 8.5, -17))
		t:isTrue(hasNotification(h, alice, "Embarquement"))
		t:isTrue(hasNotification(h, bob, "Embarquement"))
		assertNoHandlerFailures(t, h)
	end)

	t:test("boarding, travel and arrival move the train and keep players inside the car slots", function()
		local h = Harness.new({ players = { "Alice", "Bob" } })
		local alice, bob = h.players[1], h.players[2]
		local departPrompt = h:prompt(h.station:FindFirstChild("DepartureBoard"))

		h:moveNear(alice, h.station:FindFirstChild("DepartureBoard"))
		h:trigger(departPrompt, alice)
		t:equal(h:phase(), "Boarding")
		t:equal(h:attribute("Countdown"), 30)

		-- Both characters are teleported into car 1 slots and their velocity is cleared.
		local rootA = h:rootOf(alice)
		local rootB = h:rootOf(bob)
		t:isTrue(near(rootA.Position, -1.25, 8.5, -22))
		t:isTrue(near(rootB.Position, -1.25, 8.5, -17))
		t:isTrue(distanceBetween(rootA.Position, rootB.Position) >= 5)
		t:equal(rootA.AssemblyLinearVelocity.Magnitude, 0)
		t:equal(rootB.AssemblyAngularVelocity.Magnitude, 0)
		for _, position in { rootA.Position, rootB.Position } do
			t:isTrue(math.abs(position.X) <= 3.5)
			t:isTrue(position.Z >= -26 and position.Z <= -13)
			t:isTrue(math.abs(position.Y - 8.5) < 0.01)
		end

		-- 30 s boarding countdown ticks down, then the train departs at 60 studs per second.
		h:advance(1.5)
		t:equal(h:phase(), "Boarding")
		t:equal(h:attribute("Countdown"), 29)
		h:advance(1.6)
		t:equal(h:phase(), "Boarding")
		t:equal(h:attribute("Countdown"), 27)
		h:advanceUntilPhase("Travel", 30)
		t:equal(h:attribute("Countdown"), 0)
		t:isTrue(hasNotification(h, alice, "Le convoi part"))

		local zBefore = h.train.Root.Position.Z
		h:advance(1.0)
		local zAfter = h.train.Root.Position.Z
		local moved = zAfter - zBefore
		t:isTrue(moved > 59 and moved < 61, string.format("expected about 60 studs in 1 s, moved %.3f", moved))

		local travelTime = h:advanceUntilPhase("Exploring", 20)
		t:isTrue(travelTime < 11, string.format("travel should take about 10 s, got %.2f", travelTime))
		t:equal(h:phase(), "Exploring")
		local railLength = h:attribute("RailLength")
		t:isTrue(near(h.train.Root.Position, 0, 5, railLength, 0.01))
		h:advance(0.3)
		t:isTrue(math.abs(h:attribute("TrainDistance") - h.train.Root.Position.Z) < 0.01)
		t:isTrue(hasNotification(h, alice, "Arrivée sur l'île"))
		t:deepEqual(h.phaseHistory, { "Station", "Boarding", "Travel", "Exploring" })
		assertNoHandlerFailures(t, h)
	end)

	t:test("harvest rules: phase, distance, shared hit budget and chest once per player", function()
		local h = Harness.new({ players = { "Alice", "Bob" } })
		local alice, bob = h.players[1], h.players[2]
		local nodes = nodesOf(h)
		local chest = h.island:FindFirstChild("Chest")
		local chestPrompt = h:prompt(chest)

		depart(h, { alice, bob })
		reachIsland(h)
		t:equal(h:phase(), "Exploring")

		-- Before anyone moves, harvest triggers are rejected by the distance guard.
		h:trigger(nodes[1].prompt, alice)
		t:equal(nodes[1].part:GetAttribute("HitsLeft"), 3)
		t:equal(h:stat(alice, "Éclats"), 0)
		t:isTrue(hasLog(h, "Rejected node trigger: player too far"))

		h:advance(0.3)
		h:trigger(chestPrompt, alice)
		t:equal(h:stat(alice, "Coffres"), 0)
		t:isTrue(hasLog(h, "Rejected chest trigger: player too far"))

		-- Alice mines the first node entirely: 3 hits, +1 Éclats each, then the node depletes.
		h:moveNear(alice, nodes[1].part)
		h:advance(0.3)
		h:clearNotifications(alice)
		for hit = 1, 3 do
			h:trigger(nodes[1].prompt, alice)
			t:equal(nodes[1].part:GetAttribute("HitsLeft"), 3 - hit)
			t:equal(h:stat(alice, "Éclats"), hit)
			t:isTrue(hasNotification(h, alice, string.format("%d/3 (+1 Éclats)", hit)))
			h:wait(0.25) -- stay outside the 0.2 s notification throttle
		end
		t:isTrue(nodes[1].prompt.Enabled == false)
		t:isTrue(colorNear(nodes[1].part.Color, 96, 96, 96, 0.001))

		-- Forcing the depleted prompt again gives nothing.
		h:trigger(nodes[1].prompt, alice)
		t:equal(h:stat(alice, "Éclats"), 3)
		t:equal(nodes[1].part:GetAttribute("HitsLeft"), 0)

		-- The hit budget of a node is shared: Alice 1 hit, Bob 2 hits, then the node is empty.
		h:moveNear(alice, nodes[2].part)
		h:moveNear(bob, nodes[2].part)
		h:advance(0.3)
		h:trigger(nodes[2].prompt, alice)
		t:equal(nodes[2].part:GetAttribute("HitsLeft"), 2)
		t:equal(h:stat(alice, "Éclats"), 4)
		h:wait(0.25)
		h:trigger(nodes[2].prompt, bob)
		h:wait(0.25)
		h:trigger(nodes[2].prompt, bob)
		t:equal(nodes[2].part:GetAttribute("HitsLeft"), 0)
		t:equal(h:stat(bob, "Éclats"), 2)
		t:isTrue(nodes[2].prompt.Enabled == false)
		h:wait(0.25)
		h:trigger(nodes[2].prompt, bob)
		t:equal(h:stat(bob, "Éclats"), 2)

		-- Bob mines the third node; its color darkens at each hit before reaching the depleted gray.
		h:moveNear(bob, nodes[3].part)
		h:advance(0.3)
		h:clearNotifications(bob)
		local originalRed = nodes[3].color[1]
		h:trigger(nodes[3].prompt, bob)
		t:equal(nodes[3].part:GetAttribute("HitsLeft"), 2)
		local afterFirst = nodes[3].part.Color
		t:isTrue(afterFirst.R * 255 < originalRed and afterFirst.R * 255 > 96)
		h:wait(0.25)
		h:trigger(nodes[3].prompt, bob)
		h:wait(0.25)
		h:trigger(nodes[3].prompt, bob)
		t:equal(nodes[3].part:GetAttribute("HitsLeft"), 0)
		t:equal(h:stat(bob, "Éclats"), 5)
		t:isTrue(colorNear(nodes[3].part.Color, 96, 96, 96, 0.001))
		t:isTrue(hasNotification(h, bob, "Fibre de Mousse : 3/3 (+1 Éclats)"))

		-- Chest: once per player per expedition, each player gets their own Coffre.
		h:moveNear(alice, chest)
		h:advance(0.3)
		h:clearNotifications(alice)
		h:trigger(chestPrompt, alice)
		t:equal(h:stat(alice, "Coffres"), 1)
		t:isTrue(hasNotification(h, alice, "Coffre ouvert ! +1 Coffre"))
		h:wait(0.25)
		h:trigger(chestPrompt, alice)
		t:equal(h:stat(alice, "Coffres"), 1)
		t:isTrue(hasNotification(h, alice, "Coffre déjà ouvert"))

		h:moveNear(bob, chest)
		h:advance(0.3)
		h:trigger(chestPrompt, bob)
		t:equal(h:stat(bob, "Coffres"), 1)
		h:wait(0.25)
		h:trigger(chestPrompt, bob)
		t:equal(h:stat(bob, "Coffres"), 1)

		-- Totals: 3 nodes x 3 hits = 9 Éclats, 2 players x 1 Coffre = 2 Coffres.
		t:equal(h:stat(alice, "Éclats") + h:stat(bob, "Éclats"), 9)
		t:equal(h:stat(alice, "Coffres") + h:stat(bob, "Coffres"), 2)
		assertNoHandlerFailures(t, h)
	end)

	t:test("return trip keeps harvest totals and the next expedition resets nodes and chest", function()
		local h = Harness.new({ players = { "Alice", "Bob" } })
		local alice, bob = h.players[1], h.players[2]
		local nodes = nodesOf(h)
		local chest = h.island:FindFirstChild("Chest")
		local returnPrompt = h:prompt(h.island:FindFirstChild("ReturnBoard"))

		-- First expedition: harvest a node and the chest, then return.
		depart(h, { alice, bob })
		reachIsland(h)

		h:moveNear(alice, nodes[1].part)
		h:advance(0.3)
		for _ = 1, 3 do
			h:trigger(nodes[1].prompt, alice)
			h:wait(0.25)
		end
		t:equal(nodes[1].part:GetAttribute("HitsLeft"), 0)
		t:isTrue(nodes[1].prompt.Enabled == false)

		h:moveNear(alice, chest)
		h:advance(0.3)
		h:trigger(h:prompt(chest), alice)
		t:equal(h:stat(alice, "Éclats"), 3)
		t:equal(h:stat(alice, "Coffres"), 1)

		-- Return is refused while the player is too far from the return board.
		h:trigger(returnPrompt, alice)
		t:equal(h:phase(), "Exploring")
		t:isTrue(hasLog(h, "Rejected return trigger: player too far"))

		h:advance(0.3)
		requestReturn(h, { alice, bob })
		t:equal(h:phase(), "Returning")
		-- Both players are back in the train slots at the island end of the rail.
		local railLength = h:attribute("RailLength")
		t:isTrue(near(h:rootPosition(alice), -1.25, 8.5, railLength - 22))
		t:isTrue(near(h:rootPosition(bob), -1.25, 8.5, railLength - 17))

		-- Another return trigger during the trip is refused.
		h:wait(0.25)
		h:trigger(returnPrompt, bob)
		t:equal(h:phase(), "Returning")
		t:equal(notificationText(h:lastNotification(bob)), "Le retour n'est possible que depuis l'île.")

		local backTime = h:advanceUntilPhase("Station", 20)
		t:isTrue(backTime < 11, string.format("return should take about 10 s, got %.2f", backTime))
		t:isTrue(near(h.train.Root.Position, 0, 5, 0))
		t:equal(h:attribute("Countdown"), 0)
		h:advance(0.3)
		t:equal(h:attribute("TrainDistance"), 0)
		t:isTrue(hasNotification(h, alice, "Retour à la gare"))

		-- Second expedition: players walk back to the departure board.
		h:advance(0.3)
		depart(h, { alice, bob })
		t:equal(h:phase(), "Boarding")
		-- Embarking resets every node and clears the chest flags; stats persist.
		for _, node in nodes do
			t:equal(node.part:GetAttribute("HitsLeft"), 3)
			t:isTrue(node.prompt.Enabled == true)
			t:isTrue(colorNear(node.part.Color, node.color[1], node.color[2], node.color[3], 0.001))
		end
		t:equal(h:stat(alice, "Éclats"), 3)
		t:equal(h:stat(alice, "Coffres"), 1)

		reachIsland(h)
		h:moveNear(alice, nodes[1].part)
		h:advance(0.3)
		h:trigger(nodes[1].prompt, alice)
		t:equal(nodes[1].part:GetAttribute("HitsLeft"), 2)
		t:equal(h:stat(alice, "Éclats"), 4)
		h:moveNear(alice, chest)
		h:advance(0.3)
		h:trigger(h:prompt(chest), alice)
		t:equal(h:stat(alice, "Coffres"), 2)

		requestReturn(h, { alice, bob })
		t:equal(h:phase(), "Returning")
		h:advanceUntilPhase("Station", 20)
		t:equal(h:phase(), "Station")
		t:deepEqual(h.phaseHistory, {
			"Station",
			"Boarding",
			"Travel",
			"Exploring",
			"Returning",
			"Station",
			"Boarding",
			"Travel",
			"Exploring",
			"Returning",
			"Station",
		})
		assertNoHandlerFailures(t, h)
	end)

	t:test("8 players board, the chief disconnects during travel: emergency return after 8 s", function()
		local names = { "P1", "P2", "P3", "P4", "P5", "P6", "P7", "P8" }
		local h = Harness.new({ players = names })
		local players = h.players
		t:equal(#players, 8)

		depart(h, players)
		t:equal(h:phase(), "Boarding")
		-- 8 players occupy the 8 distinct slots of the two-car default train (4 per car).
		local seen: { [string]: boolean } = {}
		for _, player in players do
			local position = h:rootPosition(player)
			t:isTrue(math.abs(position.X) <= 3.5)
			t:isTrue(position.Z >= -39 and position.Z <= -13)
			t:isTrue(math.abs(position.Y - 8.5) < 0.01)
			local key = string.format("%.1f:%.1f", position.X, position.Z)
			t:isFalse(seen[key] == true, "slot is unique")
			seen[key] = true
		end

		local chief = players[1]
		h:advanceUntilPhase("Travel", 35)
		h:advance(1.0)
		local zBefore = h.train.Root.Position.Z
		h:wait(0.3) -- stay outside the 0.2 s notification cooldown
		h.host:removePlayer(chief)
		t:isTrue(hasNotification(h, players[2], "Le chef de convoi est parti"))
		t:isTrue(hasNotification(h, players[2], "Retour d'urgence dans 8 s"))
		t:equal(h:phase(), "Travel")
		t:equal(h:attribute("EmergencyCountdown"), 8)
		t:equal(h:attribute("ConvoyMembers"), 7)

		-- The 8 s emergency countdown runs; then the convoy turns back with every passenger.
		h:advance(4.0)
		t:equal(h:phase(), "Travel")
		local remaining = h:attribute("EmergencyCountdown")
		t:isTrue(remaining > 0 and remaining <= 4, "emergency countdown is ticking")
		local toReturn = h:advanceUntilPhase("Returning", 8)
		t:isTrue(toReturn <= 4.5, string.format("emergency return should start after 8 s, got %.2f", toReturn))
		t:equal(h:attribute("EmergencyCountdown"), 0)
		t:isTrue(hasNotification(h, players[2], "Retour d'urgence : le convoi rentre"))
		t:isTrue(h.train.Root.Position.Z > zBefore, "the train kept moving during the countdown")

		-- Passengers are seated back in the train and reach the station with everything kept.
		h:advance(0.3)
		local p2Local = h.train.Root.CFrame:PointToObjectSpace(h:rootPosition(players[2]))
		t:isTrue(math.abs(p2Local.X) <= 3.5 and math.abs(p2Local.Y) < 8)
		local backTime = h:advanceUntilPhase("Station", 20)
		t:isTrue(backTime < 12, string.format("return to station should be quick, got %.2f", backTime))
		t:equal(h:phase(), "Station")
		t:isTrue(near(h.train.Root.Position, 0, 5, 0))
		t:equal(h:attribute("ConvoyMembers"), 0)
		assertNoHandlerFailures(t, h)
	end)

	t:test("a character thrown off the moving train is put back into a car slot", function()
		local h = Harness.new({ players = { "Alice", "Bob" } })
		local alice, bob = h.players[1], h.players[2]
		depart(h, { alice, bob })
		h:advanceUntilPhase("Travel", 35)
		h:advance(0.5)

		-- Bob is far from the train, Alice falls below the track level.
		h:movePlayer(bob, 120, 8, 50)
		h:movePlayer(alice, 0, -10, 30)
		h:clearNotifications(bob)
		h:clearNotifications(alice)
		h:step(1 / 30)

		local frame = h.train.Root.CFrame
		local bobLocal = frame:PointToObjectSpace(h:rootPosition(bob))
		local aliceLocal = frame:PointToObjectSpace(h:rootPosition(alice))
		t:isTrue(near(bobLocal, -1.25, 3.5, -17, 0.05), "Bob is back in slot 2")
		t:isTrue(near(aliceLocal, -1.25, 3.5, -22, 0.05), "Alice is back in slot 1")
		t:isTrue(hasNotification(h, bob, "Replacé dans le train"))
		t:isTrue(hasNotification(h, alice, "Replacé dans le train"))
		t:equal(h:phase(), "Travel")
		h:advanceUntilPhase("Exploring", 20)
		assertNoHandlerFailures(t, h)
	end)
end
