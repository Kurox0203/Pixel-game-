-- Headless tests for phase 7 social features: relayed emotes within 60 studs with cooldown,
-- Wagon Exposition hearts (1 per player/train/UTC day, required wagon, chief only target,
-- cosmetic counter, CoopHearts), and friend invitations through SocialService.

local Harness = require("./ServerHarness")

local function keyOf(player): string
	return "Player_" .. tostring(player.UserId)
end

local function profileOf(h, player): any
	return h.context.trainRuntime:getProfile(keyOf(player))
end

local function hasNotification(h, player, pattern): boolean
	for _, entry in h:notifications(player) do
		local payload = entry.payload
		if type(payload) == "table" and type(payload.text) == "string" then
			if string.find(payload.text, pattern, 1, true) ~= nil then
				return true
			end
		end
	end
	return false
end

local function departImmediate(h, chief, openToAll)
	h:moveNear(chief, h.station:FindFirstChild("DepartureBoard"))
	h:fireRemote(chief, "DepartRequest", {
		biomeId = "Foret",
		openToAll = if openToAll ~= nil then openToAll else true,
		immediate = true,
	})
end

local function withExposition(h, player)
	h.context.trainRuntime:updateProfile(keyOf(player), function(profile)
		profile.locomotive.tier = 0
		profile.wagons.exposition = { owned = true, level = 1 }
		profile.wagons.loadout = { "Maison", "Atelier", "Exposition" }
	end)
	h.context.expedition:rebuildTrainFor(player)
end

local function assertNoHandlerFailures(t, h)
	for _, entry in h.host.logs do
		if entry.source == "warn" then
			t:isFalse(string.find(entry.text, "handler failed", 1, true) ~= nil, "handler failure: " .. entry.text)
		end
	end
end

return function(t)
	t:test("emotes relay to players within 60 studs only, with 1 s cooldown and unknown ids ignored", function()
		local h = Harness.new({ players = { "Alice", "Bob", "Cara" } })
		local alice, bob, cara = h.players[1], h.players[2], h.players[3]
		-- Alice at origin, Bob at exactly 60 studs, Cara at 61 studs.
		h:movePlayer(alice, 0, 8, 0)
		h:movePlayer(bob, 60, 8, 0)
		h:movePlayer(cara, 61, 8, 0)
		h:fireRemote(alice, "EmotePlay", "saluer")
		local toBob = h:clientEvents(bob, "EmotePlayed")
		local toAlice = h:clientEvents(alice, "EmotePlayed")
		local toCara = h:clientEvents(cara, "EmotePlayed")
		t:equal(#toBob, 1, "60 studs is inside the relay radius")
		t:equal(#toAlice, 1, "sender sees their own emote")
		t:equal(#toCara, 0, "61 studs is outside the relay radius")
		local payload = toBob[1].payload
		t:equal(payload.emoteId, "saluer")
		t:equal(payload.emote, "saluer")
		t:equal(payload.label, "Saluer")
		t:equal(payload.playerName, "Alice")
		t:equal(payload.userId, alice.UserId)
		t:equal(payload.duration, 2)

		-- Spam inside the 1 s cooldown is dropped silently.
		h:wait(0.5)
		h:fireRemote(alice, "EmotePlay", "danser")
		t:equal(#h:clientEvents(bob, "EmotePlayed"), 1, "cooldown blocks a second emote within 1 s")
		h:wait(0.6)
		h:fireRemote(alice, "EmotePlay", "danser")
		toBob = h:clientEvents(bob, "EmotePlayed")
		t:equal(#toBob, 2, "emote relayed again after cooldown")
		t:equal(toBob[2].payload.label, "Danser")
		t:equal(toBob[2].payload.duration, 3)

		-- Unknown emote ids are ignored without notifying players.
		h:wait(1.1)
		h:fireRemote(alice, "EmotePlay", "inconnu")
		t:equal(#h:clientEvents(bob, "EmotePlayed"), 2)
		t:equal(#h:clientEvents(alice, "EmotePlayed"), 2)

		-- Four valid emote ids exist.
		for _, id in { "coeur", "rire" } do
			h:wait(1.05)
			local before = #h:clientEvents(bob, "EmotePlayed")
			h:fireRemote(alice, "EmotePlay", id)
			t:equal(#h:clientEvents(bob, "EmotePlayed"), before + 1, "emote " .. id .. " relayed")
		end
		assertNoHandlerFailures(t, h)
	end)

	t:test("heart on Wagon Exposition: once per player per train per UTC day, cosmetic counter", function()
		local h = Harness.new({ players = { "Alice", "Bob", "Cara" } })
		local alice, bob, cara = h.players[1], h.players[2], h.players[3]

		-- No convoy yet.
		h:fireRemote(bob, "HeartExposition")
		t:isTrue(hasNotification(h, bob, "Aucun convoi actif"))

		withExposition(h, alice)
		local planHasExposition = false
		local activeTrain = h.context.train
		if activeTrain ~= nil and type(activeTrain.plan) == "table" then
			for _, entry in activeTrain.plan do
				if entry.wagonId == "exposition" then
					planHasExposition = true
				end
			end
		end
		t:isTrue(planHasExposition, "chief train has the Exposition wagon before departure")

		departImmediate(h, alice, true)
		t:equal(h:phase(), "Travel")
		h:advanceUntilPhase("Exploring", 20)

		-- Bob sends the first heart of the day.
		h:clearNotifications(bob)
		h:clearNotifications(alice)
		h:wait(0.25)
		h:fireRemote(bob, "HeartExposition")
		local bobProfile = profileOf(h, bob)
		local aliceProfile = profileOf(h, alice)
		t:isTrue(string.find(bobProfile.social.heartDay, "-", 1, true) ~= nil, "day key recorded")
		t:isTrue(bobProfile.social.heartTargets[keyOf(alice)] == true)
		t:equal(bobProfile.social.heartsReceived, 0, "sender does not gain hearts")
		t:equal(aliceProfile.social.heartsReceived, 1, "owner cosmetic counter increments")
		t:equal(h:attribute("CoopHearts"), 1, "cooperative heart counter increments")
		t:isTrue(hasNotification(h, bob, "Coup de cœur envoyé au Wagon Exposition de Alice"))
		t:isTrue(hasNotification(h, alice, "Coup de cœur de Bob sur ton Wagon Exposition ! (total : 1)"))
		t:isTrue(h.context.social:getHeartsReceived(alice) == 1)

		-- Same player, same train, same day: refused.
		h:wait(0.25)
		h:clearNotifications(bob)
		h:fireRemote(bob, "HeartExposition")
		t:isTrue(hasNotification(h, bob, "Coup de cœur déjà envoyé à ce train aujourd'hui."))
		t:equal(profileOf(h, alice).social.heartsReceived, 1)
		t:equal(h:attribute("CoopHearts"), 1)

		-- Another passenger can heart the same train the same day.
		h:wait(0.25)
		h:clearNotifications(alice)
		h:clearNotifications(cara)
		h:fireRemote(cara, "HeartExposition")
		t:equal(profileOf(h, alice).social.heartsReceived, 2)
		t:equal(h:attribute("CoopHearts"), 2)
		t:isTrue(hasNotification(h, alice, "total : 2"))
		t:isTrue(hasNotification(h, cara, "Coup de cœur envoyé"))

		-- The chief cannot heart their own train.
		h:wait(0.25)
		h:clearNotifications(alice)
		h:fireRemote(alice, "HeartExposition")
		t:isTrue(hasNotification(h, alice, "propre train"))
		t:equal(profileOf(h, alice).social.heartsReceived, 2)

		-- A late joiner outside the convoy cannot heart it.
		local dan = h:addPlayer("Dan")
		h:wait(0.25)
		h:clearNotifications(dan)
		h:fireRemote(dan, "HeartExposition")
		t:isTrue(hasNotification(h, dan, "Tu ne fais pas partie de ce convoi."))
		t:equal(profileOf(h, alice).social.heartsReceived, 2)

		-- Next UTC day: Bob can heart the same train again.
		h.host.clock += 86400
		h:clearNotifications(bob)
		h:clearNotifications(alice)
		h:fireRemote(bob, "HeartExposition")
		t:equal(profileOf(h, alice).social.heartsReceived, 3)
		t:equal(h:attribute("CoopHearts"), 3)
		t:isTrue(hasNotification(h, alice, "total : 3"))
		t:isTrue(hasNotification(h, bob, "Coup de cœur envoyé"))
		assertNoHandlerFailures(t, h)
	end)

	t:test("heart requires the Wagon Exposition on the active train", function()
		local h = Harness.new({ players = { "Alice", "Bob" } })
		local alice, bob = h.players[1], h.players[2]
		departImmediate(h, alice, true)
		h:advanceUntilPhase("Exploring", 20)
		h:wait(0.25)
		h:clearNotifications(bob)
		h:fireRemote(bob, "HeartExposition")
		t:isTrue(hasNotification(h, bob, "Ce train n'a pas de Wagon Exposition."))
		t:equal(profileOf(h, alice).social.heartsReceived, 0)
		t:equal(h:attribute("CoopHearts"), 0)
		t:equal(profileOf(h, bob).social.heartDay, "", "failed heart does not consume the daily quota")
		assertNoHandlerFailures(t, h)
	end)

	t:test("InviteRequest prompts the Roblox invite flow and reports failures", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		h:fireRemote(alice, "InviteRequest")
		t:equal(h.host.invites, 1)
		t:isTrue(h.host.lastInvitedPlayer == alice)
		t:isTrue(hasNotification(h, alice, "Invitation envoyée"))

		h:wait(0.25)
		h:clearNotifications(alice)
		local original = h.host.socialService.PromptGameInvite
		h.host.socialService.PromptGameInvite = function()
			error("invite service unavailable")
		end
		h:fireRemote(alice, "InviteRequest")
		h.host.socialService.PromptGameInvite = original
		t:equal(h.host.invites, 1, "failed prompt does not count")
		t:isTrue(hasNotification(h, alice, "Invitation indisponible"))
		assertNoHandlerFailures(t, h)
	end)
end
