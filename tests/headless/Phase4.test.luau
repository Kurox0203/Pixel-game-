-- Headless tests for phase 4 remaining harvest and inventory work: the 5 co-op veins
-- (2 nearby convoy members, rare resource x3), maillet hold times per tier enforced on the
-- server (spam refused, distance already covered in FullLoop) and the T2 bonus every 3 hits.

local Harness = require("./ServerHarness")

local function hasNotification(harness, player, pattern: string): boolean
	for _, entry in harness:notifications(player) do
		local text = if entry.payload ~= nil then entry.payload.text else nil
		if text ~= nil and string.find(text, pattern, 1, true) ~= nil then
			return true
		end
	end
	return false
end

local function hasLog(harness, pattern: string): boolean
	for _, entry in harness.host.logs do
		if string.find(entry.text, pattern, 1, true) ~= nil then
			return true
		end
	end
	return false
end

local function keyOf(player): string
	return "Player_" .. tostring(player.UserId)
end

local function profileOf(harness, player): any
	return harness.context.trainRuntime:getProfile(keyOf(player))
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
	harness:advanceUntilPhase("Exploring", 20)
end

return function(t)
	t:test("co-op vein refuses a solo player, needs 2 nearby members and yields rare x3", function()
		local h = Harness.new({ players = { "Alice", "Bob" } })
		local alice, bob = h.players[1], h.players[2]
		depart(h, { alice, bob })
		reachIsland(h)
		t:equal(h:phase(), "Exploring")
		local vein = h.island:FindFirstChild("CoopVein")
		t:isTrue(vein ~= nil, "CoopVein part exists")
		local prompt = h:prompt(vein)
		t:equal(prompt.ActionText, "Récolter à 2")
		t:equal(prompt.MaxActivationDistance, 8)
		t:equal(vein:GetAttribute("HitsLeft"), 3)

		-- Alice alone: the hit is refused and nothing is consumed.
		h:moveNear(alice, vein)
		h:advance(0.3)
		h:clearNotifications(alice)
		h:trigger(prompt, alice)
		t:equal(vein:GetAttribute("HitsLeft"), 3, "solo trigger keeps all hits")
		t:equal(profileOf(h, alice).resources.SeveCristalline, 0)
		t:isTrue(hasNotification(h, alice, "Il faut 2 joueurs"), "solo player gets a clear hint")
		t:isFalse(hasLog(h, "too fast"), "refused solo trigger does not start the swing cooldown")

		-- Bob stays far: still refused. He moves next to the vein: Alice hits for 30 x 1.05 = 32.
		h:moveNear(bob, h.island:FindFirstChild("Dock"))
		h:advance(0.3)
		h:clearNotifications(alice)
		h:trigger(prompt, alice)
		t:equal(vein:GetAttribute("HitsLeft"), 3, "distant member does not count")

		h:moveNear(bob, vein)
		h:advance(0.3)
		h:clearNotifications(alice)
		h:trigger(prompt, alice)
		t:equal(vein:GetAttribute("HitsLeft"), 2)
		t:equal(profileOf(h, alice).resources.SeveCristalline, 32, "rare x3 with +5 % convoy bonus")
		t:equal(profileOf(h, alice).stats.harvests, 1)
		t:isTrue(hasNotification(h, alice, "Grande veine : 1/3 (+1 Éclats)"))
		t:isTrue(hasNotification(h, alice, "+32 Sève Cristalline"))
		t:isTrue(vein.Color.R * 255 < 110 and vein.Color.R * 255 > 96, "vein darkens after one hit")

		-- Bob hits too after the T0 hold and gets his own rare yield; the hit budget is shared.
		h:wait(1.3)
		h:clearNotifications(bob)
		h:trigger(prompt, bob)
		t:equal(vein:GetAttribute("HitsLeft"), 1)
		t:equal(profileOf(h, bob).resources.SeveCristalline, 32)
		t:isTrue(hasNotification(h, bob, "Grande veine : 2/3 (+1 Éclats)"))

		-- Third hit depletes the vein; a fourth trigger gives nothing.
		h:wait(1.3)
		-- Bob is still within 8 studs of the vein (and Alice too): next hit is accepted.
		h:trigger(prompt, alice)
		t:equal(vein:GetAttribute("HitsLeft"), 0)
		t:isTrue(prompt.Enabled == false, "depleted vein prompt is disabled")
		t:equal(profileOf(h, alice).resources.SeveCristalline, 64)
		h:wait(1.3)
		h:trigger(prompt, alice)
		t:equal(vein:GetAttribute("HitsLeft"), 0)
		t:equal(profileOf(h, alice).resources.SeveCristalline, 64)
	end)

	t:test("maillet tiers: server rejects early swings, T1/T2 go faster and T2 adds +1 every 3", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		depart(h, { alice })
		reachIsland(h)
		t:equal(h:phase(), "Exploring")
		local key = keyOf(alice)

		-- T0: hold 1.2 s. A first hit starts the cooldown, a second immediate swing is refused.
		local first = h.island:FindFirstChild("Node_BoisDeSylve")
		local firstPrompt = h:prompt(first)
		h:moveNear(alice, first)
		h:advance(0.3)
		h:trigger(firstPrompt, alice)
		t:equal(first:GetAttribute("HitsLeft"), 2)
		t:equal(profileOf(h, alice).resources.BoisDeSylve, 10)
		t:equal(h:stat(alice, "Éclats"), 1)
		h:clearNotifications(alice)
		h:trigger(firstPrompt, alice)
		t:equal(first:GetAttribute("HitsLeft"), 2, "immediate T0 spam is refused")
		t:equal(profileOf(h, alice).resources.BoisDeSylve, 10)
		t:equal(h:stat(alice, "Éclats"), 1)
		t:isTrue(hasLog(h, "Rejected node trigger: too fast"))
		t:isTrue(hasNotification(h, alice, "Trop rapide"), "spam gets a warning")
		h:wait(1.25)
		h:trigger(firstPrompt, alice)
		t:equal(first:GetAttribute("HitsLeft"), 1, "swing after 1.25 s is accepted")
		t:equal(profileOf(h, alice).resources.BoisDeSylve, 20)
		h:wait(1.25)
		h:trigger(firstPrompt, alice)
		t:equal(first:GetAttribute("HitsLeft"), 0)
		t:equal(profileOf(h, alice).resources.BoisDeSylve, 30)

		-- T1: hold 0.9 s (accepted at 0.95 s, refused at 0.5 s).
		h.context.trainRuntime:updateProfile(key, function(profile)
			profile.items.toolTier = 1
		end)
		local second = h.island:FindFirstChild("Node_Sporange")
		local secondPrompt = h:prompt(second)
		h:moveNear(alice, second)
		h:advance(0.3)
		h:wait(0.65)
		h:trigger(secondPrompt, alice)
		t:equal(second:GetAttribute("HitsLeft"), 2, "T1 accepted after 0.95 s")
		t:equal(profileOf(h, alice).resources.Sporange, 10)
		h:wait(0.5)
		h:trigger(secondPrompt, alice)
		t:equal(second:GetAttribute("HitsLeft"), 2, "T1 refused after only 0.5 s")
		t:equal(profileOf(h, alice).resources.Sporange, 10)
		h:wait(0.45)
		h:trigger(secondPrompt, alice)
		t:equal(second:GetAttribute("HitsLeft"), 1, "T1 accepted after 0.95 s total")
		t:equal(profileOf(h, alice).resources.Sporange, 20)

		-- T2: hold 0.7 s and +1 resource on every third harvest (counter starts at 0).
		h.context.trainRuntime:updateProfile(key, function(profile)
			profile.items.toolTier = 2
			profile.stats.harvests = 0
		end)
		local third = h.island:FindFirstChild("Node_FibreDeMousse")
		local thirdPrompt = h:prompt(third)
		h:moveNear(alice, third)
		h:advance(0.3)
		h:wait(0.45)
		h:trigger(thirdPrompt, alice)
		t:equal(third:GetAttribute("HitsLeft"), 2, "T2 accepted after 0.75 s")
		t:equal(profileOf(h, alice).resources.FibreDeMousse, 10)
		h:wait(0.4)
		h:trigger(thirdPrompt, alice)
		t:equal(third:GetAttribute("HitsLeft"), 2, "T2 refused after only 0.4 s")
		h:wait(0.35)
		h:trigger(thirdPrompt, alice)
		t:equal(third:GetAttribute("HitsLeft"), 1, "T2 accepted after 0.75 s total")
		t:equal(profileOf(h, alice).resources.FibreDeMousse, 20)
		h:wait(0.75)
		h:clearNotifications(alice)
		h:trigger(thirdPrompt, alice)
		t:equal(third:GetAttribute("HitsLeft"), 0)
		t:equal(profileOf(h, alice).resources.FibreDeMousse, 31, "third T2 harvest adds +1")
		t:isTrue(hasNotification(h, alice, "+11 Fibre de Mousse"))
	end)
end
