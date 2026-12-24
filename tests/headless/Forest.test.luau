-- Headless tests for the Forêt island (phase 3): hand-designed voxel terrain, 4 resources,
-- 2 chests with LootRules loot, cargo cap on chest loot and per-expedition reset.

local Harness = require("./ServerHarness")
local AssetBudget = require("../../src/shared/Game/AssetBudget")

local function near(actual: number, expected: number, tolerance: number?): boolean
	return math.abs(actual - expected) <= (tolerance or 0.01)
end

local function colorNear(color, r, g, b, tolerance): boolean
	local limit = tolerance or 0.01
	return math.abs(color.R * 255 - r) <= limit
		and math.abs(color.G * 255 - g) <= limit
		and math.abs(color.B * 255 - b) <= limit
end

local function hasNotification(harness, player, pattern)
	for _, entry in harness:notifications(player) do
		local text = if entry.payload ~= nil then entry.payload.text else nil
		if text ~= nil and string.find(text, pattern, 1, true) ~= nil then
			return true
		end
	end
	return false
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

local function keyOf(player): string
	return "Player_" .. tostring(player.UserId)
end

local function profileOf(harness, player): any
	return harness.context.trainRuntime:getProfile(keyOf(player))
end

local function cargoTotal(profile): number
	local total = 0
	for _, value in profile.resources do
		total += value
	end
	return total
end

local function openChest(harness, player, part)
	harness:moveNear(player, part)
	harness:advance(0.3)
	harness:trigger(harness:prompt(part), player)
end

return function(t)
	t:test("Forêt island boots: 160 x 160 voxel terrain, 4 resources, 2 chests, triangle budget", function()
		local h = Harness.new({ players = { "Alice" } })
		local island = h.island
		t:equal(island:GetAttribute("BiomeId"), "Foret")
		t:equal(island:GetAttribute("BiomeName"), "Forêt de Sylve")
		t:equal(island:GetAttribute("Width"), 160)
		t:equal(island:GetAttribute("Depth"), 160)
		t:equal(island:GetAttribute("Grid"), 20)
		t:equal(island:GetAttribute("Cell"), 8)

		local groundCount = 0
		local triangles = 0
		for _, descendant in island:GetDescendants() do
			if descendant:IsA("BasePart") then
				triangles += 12
				if string.sub(descendant.Name, 1, 7) == "Ground_" then
					groundCount += 1
					t:isTrue(descendant.Anchored == true)
				end
			end
		end
		t:equal(groundCount, 400, "20 x 20 voxel columns")
		local corner = island:FindFirstChild("Ground_0_0")
		t:isTrue(corner ~= nil)
		t:equal(corner.Size.Y, 12, "corner peak column is 3 levels tall")
		t:isTrue(near(corner.Position.Y + corner.Size.Y / 2, 13), "corner peak top at y = 13")
		local flat = island:FindFirstChild("Ground_9_9")
		t:isTrue(flat ~= nil)
		t:equal(flat.Size.Y, 4, "clearing column is one level tall")
		t:isTrue(near(flat.Position.Y + flat.Size.Y / 2, 5), "clearing top at y = 5")
		t:isTrue(colorNear(flat.Color, 96, 168, 92) or colorNear(flat.Color, 86, 154, 84), "grass color")
		local rim = island:FindFirstChild("Ground_0_9")
		t:isTrue(rim ~= nil and rim.Size.Y == 8, "west rim is two levels tall")
		t:isTrue(near(rim.Position.Y + rim.Size.Y / 2, 9), "rim top at y = 9")

		local stream = island:FindFirstChild("Stream")
		t:isTrue(stream ~= nil and stream.Transparency == 0.25 and stream.CanCollide == false)
		t:isTrue(island:FindFirstChild("Dock") ~= nil)
		t:isTrue(island:FindFirstChild("ReturnBoard") ~= nil)

		local budget = AssetBudget.validateIslandTriangles(triangles)
		t:equal(#budget.errors, 0, "island under the 30 000 ceiling: " .. table.concat(budget.errors, "; "))
		t:equal(#budget.warnings, 0, "island under the 25 000 target: " .. table.concat(budget.warnings, "; "))
		t:isTrue(triangles <= AssetBudget.ISLAND_TARGET, string.format("island uses %d triangles", triangles))

		-- 4 Forêt resources, all with 3 hits; Sève Cristalline is the rare node.
		local nodes = {}
		for _, child in island:GetChildren() do
			if string.sub(child.Name, 1, 5) == "Node_" then
				table.insert(nodes, child)
			end
		end
		t:equal(#nodes, 4, "4 resource nodes")
		local expected = {
			Node_BoisDeSylve = { 150, 108, 66, false, "BoisDeSylve" },
			Node_Sporange = { 235, 140, 72, false, "Sporange" },
			Node_FibreDeMousse = { 104, 160, 96, false, "FibreDeMousse" },
			Node_SeveCristalline = { 110, 220, 210, true, "SeveCristalline" },
		}
		for _, node in nodes do
			local def = expected[node.Name]
			t:isTrue(def ~= nil, "known node " .. node.Name)
			t:equal(node:GetAttribute("HitsLeft"), 3)
			t:equal(node:GetAttribute("Rare"), def[4])
			t:equal(node:GetAttribute("ResourceId"), def[5])
			t:isTrue(colorNear(node.Color, def[1], def[2], def[3], 0.01), node.Name .. " color")
			local prompt = h:prompt(node)
			t:isTrue(prompt.Enabled == true and prompt.MaxActivationDistance == 8)
		end

		-- 2 chests: path (gold) and hidden (violet), each with its own prompt.
		local chest = island:FindFirstChild("Chest")
		local hidden = island:FindFirstChild("ChestHidden")
		t:isTrue(chest ~= nil and hidden ~= nil, "both chests exist")
		t:equal(chest:GetAttribute("Kind"), "path")
		t:isFalse(chest:GetAttribute("Hidden"))
		t:equal(hidden:GetAttribute("Kind"), "hidden")
		t:isTrue(hidden:GetAttribute("Hidden"))
		t:isTrue(colorNear(chest.Color, 235, 190, 70))
		t:isTrue(colorNear(hidden.Color, 184, 150, 232))
		t:equal(h:prompt(chest).ObjectText, "Coffre du chemin")
		t:equal(h:prompt(hidden).ObjectText, "Coffre caché")
	end)

	t:test("both chests give LootRules loot once per player per expedition", function()
		local h = Harness.new({ players = { "Alice", "Bob" } })
		local alice, bob = h.players[1], h.players[2]
		depart(h, { alice, bob })
		reachIsland(h)
		t:equal(h:phase(), "Exploring")

		-- Sporange yields 11 units at T0 in a 2-player convoy (10 base + 5 % passenger bonus).
		local sporange = h.island:FindFirstChild("Node_Sporange")
		h:moveNear(alice, sporange)
		h:advance(0.3)
		h:trigger(h:prompt(sporange), alice)
		t:equal(profileOf(h, alice).resources.Sporange, 11)
		t:equal(profileOf(h, alice).stats.harvests, 1)

		-- Coffre du chemin: 25-35 common resources, 1-2 baits, rare 0/1, blueprint first time.
		local chest = h.island:FindFirstChild("Chest")
		openChest(h, alice, chest)
		local aliceProfile = profileOf(h, alice)
		t:equal(h:stat(alice, "Coffres"), 1)
		t:equal(aliceProfile.stats.chests, 1)
		t:isTrue(aliceProfile.items.blueprints.Stockage == true, "Plan du Wagon Stockage granted")
		local aliceCargo = cargoTotal(aliceProfile)
		t:isTrue(aliceCargo >= 36 and aliceCargo <= 46, "11 Sporange + 25..35 loot (got " .. aliceCargo .. ")")
		t:isTrue(aliceProfile.items.baits.AppatDeSylve >= 1 and aliceProfile.items.baits.AppatDeSylve <= 2)
		t:isTrue(hasNotification(h, alice, "Coffre ouvert ! +1 Coffre"))
		t:isTrue(hasNotification(h, alice, "Plan du Wagon Stockage"))
		t:isTrue(hasNotification(h, alice, "Bois de Sylve +"))
		t:isTrue(hasNotification(h, alice, "Appât de Sylve ×"))

		-- The same player cannot reopen the same chest during this expedition.
		h:clearNotifications(alice)
		h:wait(0.25)
		h:trigger(h:prompt(chest), alice)
		t:isTrue(hasNotification(h, alice, "Coffre déjà ouvert pour cette expédition."))
		t:equal(h:stat(alice, "Coffres"), 1)
		t:equal(cargoTotal(profileOf(h, alice)), aliceCargo, "no extra loot when refused")

		-- Bob opens his own copy of the path chest.
		openChest(h, bob, chest)
		local bobProfile = profileOf(h, bob)
		t:equal(h:stat(bob, "Coffres"), 1)
		t:isTrue(bobProfile.items.blueprints.Stockage == true)
		local bobCargo = cargoTotal(bobProfile)
		t:isTrue(bobCargo >= 25 and bobCargo <= 35)
		t:equal(bobProfile.stats.chests, 1)

		-- Coffre caché: hidden violet chest, Graine de Sylve guaranteed first time.
		local hidden = h.island:FindFirstChild("ChestHidden")
		h:clearNotifications(alice)
		h:wait(0.25)
		openChest(h, alice, hidden)
		aliceProfile = profileOf(h, alice)
		t:equal(h:stat(alice, "Coffres"), 2)
		t:equal(aliceProfile.stats.chests, 2)
		t:isTrue(aliceProfile.items.seeds.GraineDeSylve == true, "Graine de Sylve granted")
		local afterHidden = cargoTotal(aliceProfile)
		t:isTrue(afterHidden - aliceCargo >= 25 and afterHidden - aliceCargo <= 36, "25..35 + optional rare")
		t:isTrue(hasNotification(h, alice, "Graine de Sylve"))
		t:isTrue(hasNotification(h, alice, "Coffre ouvert ! +1 Coffre"))

		h:clearNotifications(alice)
		h:wait(0.25)
		h:trigger(h:prompt(hidden), alice)
		t:isTrue(hasNotification(h, alice, "Coffre déjà ouvert"))
		t:equal(h:stat(alice, "Coffres"), 2)

		-- Bob also gets his own hidden chest and seed.
		openChest(h, bob, hidden)
		bobProfile = profileOf(h, bob)
		t:equal(h:stat(bob, "Coffres"), 2)
		t:isTrue(bobProfile.items.seeds.GraineDeSylve == true)
		t:isTrue(cargoTotal(bobProfile) >= 50 and cargoTotal(bobProfile) <= 72)
	end)

	t:test("chest loot respects the cargo cap and still grants guaranteed items", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		local key = keyOf(alice)
		depart(h, { alice })
		reachIsland(h)

		-- Fill the T0 cargo (150) to 145 before opening the chests.
		h.context.trainRuntime:updateProfile(key, function(profile)
			for resourceId in profile.resources do
				profile.resources[resourceId] = 0
			end
			profile.resources.BoisDeSylve = 145
		end)

		local chest = h.island:FindFirstChild("Chest")
		h:clearNotifications(alice)
		openChest(h, alice, chest)
		local profile = profileOf(h, alice)
		t:equal(cargoTotal(profile), 150, "cargo caps at 150 at T0")
		t:isTrue(profile.items.blueprints.Stockage == true, "blueprint still granted when the cargo is full")
		t:isTrue(hasNotification(h, alice, "Soute pleine"), "cargo full warning on chest loot")
		t:isTrue(hasNotification(h, alice, "Plan du Wagon Stockage"))
		t:equal(profile.stats.chests, 1)

		local hidden = h.island:FindFirstChild("ChestHidden")
		h:clearNotifications(alice)
		h:wait(0.25)
		openChest(h, alice, hidden)
		profile = profileOf(h, alice)
		t:equal(cargoTotal(profile), 150, "cargo still capped")
		t:isTrue(profile.items.seeds.GraineDeSylve == true, "seed still granted when the cargo is full")
		t:isTrue(hasNotification(h, alice, "Soute pleine"))
		t:isTrue(hasNotification(h, alice, "Graine de Sylve"))
		t:equal(h:stat(alice, "Coffres"), 2)
		t:equal(profile.stats.chests, 2)
	end)

	t:test("a new expedition resets both chests but keeps owned blueprint and seed", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		local chest = h.island:FindFirstChild("Chest")
		local hidden = h.island:FindFirstChild("ChestHidden")

		depart(h, { alice })
		reachIsland(h)
		openChest(h, alice, chest)
		local profile = profileOf(h, alice)
		t:isTrue(profile.items.blueprints.Stockage == true)
		t:equal(h:stat(alice, "Coffres"), 1)
		h:wait(0.25)
		openChest(h, alice, hidden)
		profile = profileOf(h, alice)
		t:isTrue(profile.items.seeds.GraineDeSylve == true)
		t:equal(h:stat(alice, "Coffres"), 2)

		-- Return to the station and leave again.
		local board = h.island:FindFirstChild("ReturnBoard")
		h:advance(0.3)
		h:moveNear(alice, board)
		h:trigger(h:prompt(board), alice)
		t:equal(h:phase(), "Returning")
		h:advanceUntilPhase("Station", 20)
		h:advance(0.3)
		depart(h, { alice })
		reachIsland(h)

		-- Both chests can be opened again, but the blueprint is not granted twice.
		h:clearNotifications(alice)
		h:advance(0.3)
		openChest(h, alice, chest)
		profile = profileOf(h, alice)
		t:equal(h:stat(alice, "Coffres"), 3, "chest reset on a new expedition")
		t:equal(profile.stats.chests, 3)
		t:isTrue(profile.items.blueprints.Stockage == true, "blueprint kept")
		t:isTrue(hasNotification(h, alice, "Coffre ouvert ! +1 Coffre"))
		t:isFalse(hasNotification(h, alice, "Plan du Wagon Stockage"), "no duplicate blueprint reward")

		h:clearNotifications(alice)
		h:wait(0.25)
		openChest(h, alice, hidden)
		profile = profileOf(h, alice)
		t:equal(h:stat(alice, "Coffres"), 4)
		t:isTrue(profile.items.seeds.GraineDeSylve == true)
		t:isFalse(hasNotification(h, alice, "Graine de Sylve"), "no duplicate seed reward")
	end)
end
