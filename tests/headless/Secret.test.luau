-- Headless tests for the Forêt secret (3 totems, Vault, Moussarbre, Noyau de Sylve) and the
-- ambience attributes driven by EnvironmentController.

local Harness = require("./ServerHarness")

local function colorNear(color, r, g, b, tolerance): boolean
	local limit = tolerance or 0.01
	return math.abs(color.R * 255 - r) <= limit
		and math.abs(color.G * 255 - g) <= limit
		and math.abs(color.B * 255 - b) <= limit
end

local function hasNotification(harness, player, pattern): boolean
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
	harness:moveNear(players[1], board)
	harness:trigger(harness:prompt(board), players[1])
end

local function reachIsland(harness)
	harness:advanceUntilPhase("Travel", 35)
	harness:advanceUntilPhase("Exploring", 20)
	harness:advance(0.3)
end

local function keyOf(player): string
	return "Player_" .. tostring(player.UserId)
end

local function profileOf(harness, player): any
	return harness.context.trainRuntime:getProfile(keyOf(player))
end

local function setSeve(harness, player, amount: number)
	harness.context.trainRuntime:updateProfile(keyOf(player), function(profile)
		profile.resources.SeveCristalline = amount
	end)
end

local function activateTotem(harness, player, index: number)
	local totem = harness.island:FindFirstChild("Totem_" .. index)
	harness:moveNear(player, totem)
	harness:advance(0.3)
	harness:trigger(harness:prompt(totem), player)
end

return function(t)
	t:test("secret props boot: 3 totems, closed Vault, hidden Moussarbre and clear ambience", function()
		local h = Harness.new({ players = { "Alice" } })
		local island = h.island
		for index = 1, 3 do
			local totem = island:FindFirstChild("Totem_" .. index)
			t:isTrue(totem ~= nil, "Totem_" .. index .. " exists")
			t:equal(totem:GetAttribute("TotemIndex"), index)
			t:isFalse(totem:GetAttribute("Activated"))
			t:isTrue(colorNear(totem.Color, 96, 124, 104), "idle totem color")
			local prompt = h:prompt(totem)
			t:equal(prompt.ActionText, "Activer")
			t:equal(prompt.ObjectText, string.format("Totem de la Sylve %d/3", index))
			t:equal(prompt.HoldDuration, 1)
			t:equal(prompt.MaxActivationDistance, 8)
		end
		local vault = island:FindFirstChild("Vault")
		t:isTrue(vault ~= nil)
		t:isFalse(vault:GetAttribute("Open"))
		t:isTrue(colorNear(vault.Color, 72, 84, 78))
		local moussarbre = island:FindFirstChild("Moussarbre")
		t:isTrue(moussarbre ~= nil)
		t:isFalse(moussarbre:GetAttribute("Awake"))
		t:equal(moussarbre.Transparency, 1)
		t:isFalse(moussarbre.CanCollide)

		-- EnvironmentController initial ambience (clear forest day).
		t:equal(island:GetAttribute("AmbientMood"), "Clear")
		t:equal(island:GetAttribute("FogDensity"), 0)
		t:equal(island:GetAttribute("SoundAmbience"), "forest_day")
		t:equal(island:GetAttribute("ParticleMode"), "None")
		t:isFalse(island:GetAttribute("SporeRain"))
		t:equal(island:GetAttribute("EventPhase"), "Idle")
	end)

	t:test("secret flow: Sève cost, 3 totems, Vault opens, Noyau de Sylve, no double reward", function()
		local h = Harness.new({ players = { "Alice", "Bob" } })
		local alice, bob = h.players[1], h.players[2]
		local island = h.island
		local vault = island:FindFirstChild("Vault")
		local moussarbre = island:FindFirstChild("Moussarbre")
		local totem1 = island:FindFirstChild("Totem_1")
		local totem2 = island:FindFirstChild("Totem_2")
		local totem3 = island:FindFirstChild("Totem_3")

		-- The secret is only available on the island (Exploring phase).
		h:moveNear(alice, totem1)
		h:trigger(h:prompt(totem1), alice)
		t:isTrue(hasNotification(h, alice, "Le convoi n'est pas encore arrivé sur l'île."))
		t:isFalse(totem1:GetAttribute("Activated"))

		depart(h, { alice, bob })
		reachIsland(h)

		-- Without Sève Cristalline the totem refuses and nothing is consumed.
		h:clearNotifications(alice)
		activateTotem(h, alice, 1)
		t:isTrue(hasNotification(h, alice, "Il faut 1 Sève Cristalline"))
		t:equal(profileOf(h, alice).resources.SeveCristalline, 0)
		t:isFalse(totem1:GetAttribute("Activated"))

		-- Mine the rare Sève node 3 times: 3 x 11 = 33 Sève at T0 (2-player convoy +5 %).
		local seveNode = island:FindFirstChild("Node_SeveCristalline")
		h:moveNear(alice, seveNode)
		h:advance(0.3)
		for _ = 1, 3 do
			h:wait(1.25) -- respect the T0 maillet hold (1.2 s)
			h:trigger(h:prompt(seveNode), alice)
		end
		local profile = profileOf(h, alice)
		t:equal(profile.resources.SeveCristalline, 33)
		t:equal(profile.stats.harvests, 3)

		-- Totem 1: costs 1 Sève, lights up, cannot be lit twice.
		h:clearNotifications(alice)
		h:advance(0.3)
		activateTotem(h, alice, 1)
		profile = profileOf(h, alice)
		t:equal(profile.resources.SeveCristalline, 32)
		t:isTrue(totem1:GetAttribute("Activated"))
		t:isTrue(colorNear(totem1.Color, 120, 230, 200), "lit totem color")
		t:isTrue(hasNotification(h, alice, "Totem 1/3 activé"))
		t:isTrue(hasNotification(h, alice, "Sève Cristalline -1"))

		h:clearNotifications(alice)
		h:wait(0.25)
		h:trigger(h:prompt(totem1), alice)
		t:isTrue(hasNotification(h, alice, "Ce totem est déjà activé."))
		t:equal(profileOf(h, alice).resources.SeveCristalline, 32, "lit totem is free")

		-- Bob has no Sève: his own progress stays at 0 and the world totem stays off for him.
		h:clearNotifications(bob)
		activateTotem(h, bob, 2)
		t:isTrue(hasNotification(h, bob, "Il faut 1 Sève Cristalline"))
		t:isFalse(totem2:GetAttribute("Activated"))
		local bobState = h.context.secret.getState(bob)
		t:equal(bobState.activated[2], false)
		t:equal(bobState.solved, false)

		-- Alice lights totems 2 and 3: secret solved, Vault opens, Moussarbre wakes up.
		h:wait(0.25)
		activateTotem(h, alice, 2)
		t:isTrue(hasNotification(h, alice, "Totem 2/3 activé"))
		t:equal(profileOf(h, alice).resources.SeveCristalline, 31)
		t:isFalse(vault:GetAttribute("Open"))
		t:equal(moussarbre.Transparency, 1)

		h:clearNotifications(alice)
		h:clearNotifications(bob)
		h:wait(0.25)
		activateTotem(h, alice, 3)
		profile = profileOf(h, alice)
		t:equal(profile.resources.SeveCristalline, 30)
		t:isTrue(profile.secrets.Foret == true, "profile secret flag")
		t:isTrue(profile.items.cores.NoyauDeSylve == true, "Noyau de Sylve reward")
		t:isTrue(hasNotification(h, alice, "Totem 3/3 activé"))
		t:isTrue(hasNotification(h, alice, "Noyau de Sylve"))
		t:isTrue(totem2:GetAttribute("Activated") and totem3:GetAttribute("Activated"))
		t:isTrue(vault:GetAttribute("Open"))
		t:isTrue(colorNear(vault.Color, 240, 200, 90), "open vault color")
		t:isTrue(moussarbre:GetAttribute("Awake"))
		t:equal(moussarbre.Transparency, 0)
		t:isTrue(moussarbre.CanCollide)
		t:isTrue(hasNotification(h, bob, "La voûte de la Sylve s'est ouverte !"))

		-- Asking again never consumes more Sève.
		h:clearNotifications(alice)
		h:wait(0.25)
		h:trigger(h:prompt(totem3), alice)
		t:isTrue(hasNotification(h, alice, "Le secret de la Sylve est déjà résolu."))
		t:equal(profileOf(h, alice).resources.SeveCristalline, 30)

		-- Bob can still solve the secret for himself with his own Sève.
		setSeve(h, bob, 3)
		h:wait(0.25)
		activateTotem(h, bob, 1)
		h:wait(0.25)
		activateTotem(h, bob, 2)
		h:clearNotifications(bob)
		h:wait(0.25)
		activateTotem(h, bob, 3)
		local bobProfile = profileOf(h, bob)
		t:equal(bobProfile.resources.SeveCristalline, 0)
		t:isTrue(bobProfile.secrets.Foret == true)
		t:isTrue(bobProfile.items.cores.NoyauDeSylve == true)
		t:isTrue(hasNotification(h, bob, "Noyau de Sylve"))
	end)

	t:test("a new expedition resets unsolved totem progress and the world visuals", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		local island = h.island
		local totem1 = island:FindFirstChild("Totem_1")
		local board = island:FindFirstChild("ReturnBoard")
		setSeve(h, alice, 5)
		depart(h, { alice })
		reachIsland(h)

		activateTotem(h, alice, 1)
		t:isTrue(totem1:GetAttribute("Activated"))
		t:equal(profileOf(h, alice).resources.SeveCristalline, 4)

		-- Return and leave again without solving the secret.
		h:moveNear(alice, board)
		h:advance(0.3)
		h:trigger(h:prompt(board), alice)
		t:equal(h:phase(), "Returning")
		h:advanceUntilPhase("Station", 20)
		h:advance(0.3)
		t:isFalse(totem1:GetAttribute("Activated"), "world visuals reset on return")
		depart(h, { alice })
		reachIsland(h)

		t:isFalse(totem1:GetAttribute("Activated"))
		h:clearNotifications(alice)
		activateTotem(h, alice, 1)
		t:isTrue(hasNotification(h, alice, "Totem 1/3 activé"), "progress restarts at 1/3")
		t:equal(profileOf(h, alice).resources.SeveCristalline, 3, "a new activation costs 1 Sève again")
		t:isFalse(profileOf(h, alice).secrets.Foret == true)
		t:equal(island:GetAttribute("AmbientMood"), "Clear")
	end)
end
