-- Headless tests for the garden system (phase 6): Jardin wagon requirement, planting at the
-- station, growth after the next completed expedition, harvest rewards (YIELD ×6 + 2 seeds),
-- 4/5/6 plots, forged remote rejection and per-player isolation.

local Harness = require("./ServerHarness")

local function hasNotification(harness, player, pattern): boolean
	for _, entry in harness:notifications(player) do
		local text = if entry.payload ~= nil then entry.payload.text else nil
		if text ~= nil and string.find(text, pattern, 1, true) ~= nil then
			return true
		end
	end
	return false
end

local function profileOf(harness, player): any
	return harness.context.trainRuntime:getProfile("Player_" .. tostring(player.UserId))
end

local function updateProfile(harness, player, mutate)
	assert(harness.context.trainRuntime:updateProfile("Player_" .. tostring(player.UserId), mutate))
end

return function(t)
	t:test("garden requires the Jardin wagon and gives clear rejection reasons", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		local remotes = h.host:getService("ReplicatedStorage"):FindFirstChild("Remotes")
		local plantRemote = remotes:FindFirstChild("GardenPlant")
		local harvestRemote = remotes:FindFirstChild("GardenHarvest")
		t:isTrue(plantRemote ~= nil and harvestRemote ~= nil)
		t:isTrue(remotes:FindFirstChild("GardenRequest") ~= nil and remotes:FindFirstChild("GardenSync") ~= nil)

		h:clearNotifications(alice)
		h:wait(0.25)
		plantRemote:FireServer(1, "GraineDeSylve")
		t:isTrue(hasNotification(h, alice, "Aucun Wagon Jardin."))
		local view = h.context.garden.getView(alice)
		t:isFalse(view.hasWagon)
		t:equal(view.maxPlots, 0)
		t:equal(view.plots[1].status, "locked")

		h:wait(0.25)
		plantRemote:FireServer("x", "GraineDeSylve")
		t:isTrue(hasNotification(h, alice, "Parcelle invalide."))
		h:wait(0.25)
		plantRemote:FireServer(1, 42)
		t:isTrue(hasNotification(h, alice, "Graine inconnue."))
	end)

	t:test("plant, grow during an expedition, harvest at station and reset", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		updateProfile(h, alice, function(profile)
			profile.wagons.jardin.owned = true
			profile.wagons.jardin.level = 1
			profile.items.seeds.GraineDeSylve = true
		end)
		local remotes = h.host:getService("ReplicatedStorage"):FindFirstChild("Remotes")
		local plantRemote = remotes:FindFirstChild("GardenPlant")
		local harvestRemote = remotes:FindFirstChild("GardenHarvest")
		h:clearNotifications(alice)
		h:wait(0.25)

		plantRemote:FireServer(1, "GraineDeSylve")
		local profile = profileOf(h, alice)
		t:equal(profile.garden.plots[1].seedId, "GraineDeSylve")
		t:equal(profile.garden.plots[1].readyExpedition, 1)
		t:isNil(profile.items.seeds.GraineDeSylve, "seed consumed")
		t:isTrue(hasNotification(h, alice, "Graine plantée : Graine de Sylve (parcelle 1)"))
		local view = h.context.garden.getView(alice)
		t:equal(view.maxPlots, 4)
		t:equal(view.plots[1].status, "growing")
		t:isFalse(view.plots[1].canHarvest)

		-- Occupied plot and not-ready harvest are rejected atomically.
		h:clearNotifications(alice)
		h:wait(0.25)
		plantRemote:FireServer(1, "GraineDeSylve")
		t:isTrue(hasNotification(h, alice, "Parcelle déjà plantée."))
		h:wait(0.25)
		harvestRemote:FireServer(1)
		t:isTrue(hasNotification(h, alice, "La plante n'est pas encore prête"))
		t:equal(profileOf(h, alice).resources.BoisDeSylve, 0)

		-- Departure: the station-only garden refuses harvests on the island.
		local board = h.station:FindFirstChild("DepartureBoard")
		h:moveNear(alice, board)
		h:trigger(h:prompt(board), alice)
		h:advanceUntilPhase("Travel", 10)
		h:advanceUntilPhase("Exploring", 20)
		h:clearNotifications(alice)
		h:wait(0.25)
		harvestRemote:FireServer(1)
		t:isTrue(hasNotification(h, alice, "Le jardin n'est accessible qu'à quai."))
		t:equal(profileOf(h, alice).stats.expeditions, 0, "expedition not completed yet")

		local ret = h.island:FindFirstChild("ReturnBoard")
		h:moveNear(alice, ret)
		h:advance(0.3)
		h:trigger(h:prompt(ret), alice)
		h:advanceUntilPhase("Station", 25)
		profile = profileOf(h, alice)
		t:equal(profile.stats.expeditions, 1, "completed expedition counted")
		view = h.context.garden.getView(alice)
		t:equal(view.plots[1].status, "ready")
		t:isTrue(view.plots[1].canHarvest)

		-- Harvest: +6 Bois de Sylve and +2 Graine de Sylve, plot freed.
		h:clearNotifications(alice)
		h:wait(0.25)
		harvestRemote:FireServer(1)
		profile = profileOf(h, alice)
		t:equal(profile.resources.BoisDeSylve, 6)
		t:equal(profile.items.seeds.GraineDeSylve, 2)
		t:equal(profile.garden.plots[1].seedId, "")
		t:isTrue(hasNotification(h, alice, "Récolte : +6 Bois de Sylve, Graine de Sylve ×2"))
		view = h.context.garden.getView(alice)
		t:equal(view.plots[1].status, "empty")
		t:equal(view.seeds[1].id, "GraineDeSylve")
		t:equal(view.seeds[1].count, 2)

		-- Counted seeds: planting consumes one of two.
		plantRemote:FireServer(2, "GraineDeSylve")
		profile = profileOf(h, alice)
		t:equal(profile.items.seeds.GraineDeSylve, 1)
		t:equal(profile.garden.plots[2].seedId, "GraineDeSylve")
	end)

	t:test("Jardin N2/N3 unlock 5 and 6 plots and players stay isolated", function()
		local h = Harness.new({ players = { "Alice", "Bob" } })
		local alice, bob = h.players[1], h.players[2]
		updateProfile(h, alice, function(profile)
			profile.wagons.jardin.owned = true
			profile.wagons.jardin.level = 3
		end)
		local view = h.context.garden.getView(alice)
		t:equal(view.maxPlots, 6)
		t:equal(#view.plots, 6)
		for index = 1, 6 do
			t:equal(view.plots[index].status, "empty")
		end
		updateProfile(h, alice, function(profile)
			profile.wagons.jardin.level = 2
		end)
		view = h.context.garden.getView(alice)
		t:equal(view.maxPlots, 5)
		t:equal(view.plots[5].status, "empty")
		t:equal(view.plots[6].status, "locked")

		updateProfile(h, alice, function(profile)
			profile.items.seeds.GraineDAmbre = 2
		end)
		local plantRemote =
			h.host:getService("ReplicatedStorage"):FindFirstChild("Remotes"):FindFirstChild("GardenPlant")
		plantRemote:FireServer(5, "GraineDAmbre")
		t:equal(profileOf(h, alice).garden.plots[5].seedId, "GraineDAmbre")
		t:equal(h.context.garden.getView(bob).plots[5].status, "locked")
		local result = h.context.garden.plant(bob, 1, "GraineDAmbre")
		t:isFalse(result.ok)
		t:equal(result.reason, "no_wagon")
	end)
end
