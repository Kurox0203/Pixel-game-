-- Headless tests (FakeRoblox + real server): UIService snapshot and request flow.
-- UiRequest returns a full read-only snapshot (profile, resources, items, cosmetics, progression,
-- unlocks, train, stats, settings, quests, convoy); UiUpdate validates and persists settings and
-- the tracked quest; ShopRequest opens cosmetic prompts only; ShopEquip equips owned cosmetics;
-- ConvoyMemberList is published for the departure board.

local Harness = require("./ServerHarness")

local function setup()
	local h = Harness.new({ players = { "Alice", "Bob" } })
	return { h = h, alice = h.players[1], bob = h.players[2] }
end

local function lastSync(h, player): any
	local events = h:clientEvents(player, "UiSync")
	local entry = events[#events]
	return if entry ~= nil then entry.payload else nil
end

local function profileOf(h, player): any
	return h.context.trainRuntime:getProfile("Player_" .. tostring(player.UserId))
end

local function grant(h, player, itemId)
	local runtime = h.context.trainRuntime
	runtime:updateProfile("Player_" .. tostring(player.UserId), function(profile)
		profile.cosmetics.owned[itemId] = true
	end)
end

return function(t)
	t:test("UiRequest returns a complete snapshot for the player and convoy", function()
		local s = setup()
		local h, alice = s.h, s.alice
		h:fireRemote(alice, "UiRequest")
		local snap = lastSync(h, alice)
		t:isTrue(snap ~= nil)
		t:isTrue(snap.loaded == true)
		t:equal(snap.profile.name, "Alice")
		t:equal(snap.profile.userId, alice.UserId)
		t:equal(snap.cargo.capacity, 150)
		t:isTrue(type(snap.resources) == "table")
		t:isTrue(type(snap.items.baits) == "table")
		t:equal(snap.items.toolTier, 0)
		t:isTrue(type(snap.cosmetics.owned) == "table")
		t:isTrue(type(snap.cosmetics.equipped) == "table")
		t:equal(snap.progression.rank, 1)
		t:isTrue(type(snap.unlocks.biomes) == "table")
		t:equal(snap.train.tier, 0)
		t:equal(snap.train.cargoCapacity, 150)
		t:equal(snap.settings.language, "fr")
		t:equal(snap.settings.quality, "Auto")
		t:equal(snap.settings.volumeMaster, 1)
		t:equal(snap.trackedQuest, "")
		t:isTrue(type(snap.quests) == "table", "quest view is included")
		t:isTrue(type(snap.quests.quests) == "table")
		t:equal(snap.stats.expeditions, 0)
		t:equal(snap.convoy.phase, "Station")
		t:equal(snap.convoy.isChief, false)
		t:isTrue(type(snap.convoy.memberList) == "table")
		t:equal(#h:notifications(alice), 0, "UiRequest does not notify")
	end)

	t:test("UiUpdate validates, persists and resynchronizes settings and tracked quest", function()
		local s = setup()
		local h, alice = s.h, s.alice
		h:fireRemote(alice, "UiUpdate", {
			language = "en",
			animations = false,
			reducedParticles = true,
			cameraShake = false,
			quality = "Performance",
			volumeMaster = 0.75,
			volumeMusic = 3,
			volumeSfx = -2,
			unknownKey = "ignored",
		})
		local ui = profileOf(h, alice).ui
		t:equal(ui.language, "en")
		t:equal(ui.animations, false)
		t:equal(ui.reducedParticles, true)
		t:equal(ui.cameraShake, false)
		t:equal(ui.quality, "Performance")
		t:equal(ui.volumeMaster, 0.75)
		t:equal(ui.volumeMusic, 1, "clamped to 1")
		t:equal(ui.volumeSfx, 0, "clamped to 0")
		t:isNil(ui.unknownKey)
		local snap = lastSync(h, alice)
		t:equal(snap.settings.language, "en")
		t:equal(snap.settings.quality, "Performance")
		t:equal(snap.settings.volumeMaster, 0.75)
		t:equal(h:lastNotification(alice).payload.text, "Paramètres enregistrés.")
		t:equal(h:lastNotification(alice).payload.kind, "info")

		-- Invalid values are ignored, nothing crashes and previous valid settings stay.
		h:fireRemote(alice, "UiUpdate", { language = "de", quality = "Ultra", animations = "yes" })
		ui = profileOf(h, alice).ui
		t:equal(ui.language, "en")
		t:equal(ui.quality, "Performance")
		t:equal(ui.animations, false, "non boolean ignored, previous value kept")

		-- Tracked quest persists without a settings toast; invalid ids are sanitized.
		local before = #h:notifications(alice)
		h:fireRemote(alice, "UiUpdate", { trackedQuestId = "foret_1_bienvenue" })
		t:equal(profileOf(h, alice).ui.trackedQuestId, "foret_1_bienvenue")
		t:equal(lastSync(h, alice).trackedQuest, "foret_1_bienvenue")
		t:equal(#h:notifications(alice), before, "tracking a quest is silent")
		h:fireRemote(alice, "UiUpdate", { trackedQuestId = "bad id !!" })
		t:equal(profileOf(h, alice).ui.trackedQuestId, "")
		h:fireRemote(alice, "UiUpdate", "not a table")
		t:equal(profileOf(h, alice).ui.trackedQuestId, "", "malformed patch ignored")
		-- Forged out-of-range values from an exploiter are clamped.
		h:fireRemote(alice, "UiUpdate", { volumeMaster = 99, volumeSfx = 0.4 })
		t:equal(profileOf(h, alice).ui.volumeMaster, 1)
		t:equal(profileOf(h, alice).ui.volumeSfx, 0.4)
		h:fireRemote(alice, "UiUpdate", { volumeSfx = math.huge })
		t:equal(profileOf(h, alice).ui.volumeSfx, 0.4, "non-finite numbers are rejected by RemoteGuard")
	end)

	t:test("ShopRequest prompts Robux purchases for cosmetic items only", function()
		local s = setup()
		local h, alice = s.h, s.alice
		h:fireRemote(alice, "ShopRequest", "titre_prisme")
		t:equal(h.host.purchases, 1)
		t:equal(h.host.lastPurchasedPlayer, alice)
		t:equal(h.host.lastProductId, 3300001)
		t:isTrue(string.find(h:lastNotification(alice).payload.text, "Achat Roblox ouvert", 1, true) ~= nil)
		t:isTrue(lastSync(h, alice) ~= nil, "snapshot refreshed after request")

		-- Unknown item and malformed id are rejected without prompting.
		h:fireRemote(alice, "ShopRequest", "inconnu")
		h:fireRemote(alice, "ShopRequest", 42)
		h:fireRemote(alice, "ShopRequest", nil)
		t:equal(h.host.purchases, 1)
		t:equal(h:lastNotification(alice).payload.text, "Objet inconnu.")

		-- Already owned items never prompt again (free item or granted cosmetic).
		h:clearNotifications(alice)
		h:fireRemote(alice, "ShopRequest", "cap_gare")
		t:equal(h.host.purchases, 1)
		t:equal(h:lastNotification(alice).payload.text, "Déjà possédé.")
		grant(h, alice, "fanion_corail")
		h:fireRemote(alice, "ShopRequest", "fanion_corail")
		t:equal(h.host.purchases, 1)

		-- Marketplace failure is reported cleanly.
		h.host.purchaseFails = true
		h:fireRemote(alice, "ShopRequest", "topper_etoile")
		t:equal(h.host.purchases, 1)
		t:equal(h:lastNotification(alice).payload.text, "Achat indisponible pour le moment.")
		t:equal(h:lastNotification(alice).payload.kind, "warn")
		h.host.purchaseFails = false
	end)

	t:test("ShopEquip equips owned cosmetics and refuses unowned ones", function()
		local s = setup()
		local h, alice = s.h, s.alice
		h:fireRemote(alice, "ShopEquip", "titre_prisme")
		t:equal(h:lastNotification(alice).payload.text, "Achète d'abord cet objet.")
		local initialEquipped = profileOf(h, alice).cosmetics.equipped
		t:isTrue(initialEquipped == nil or initialEquipped.title == nil)

		-- Free title can be equipped immediately.
		h:fireRemote(alice, "ShopEquip", "cap_gare")
		t:equal(profileOf(h, alice).cosmetics.equipped.title, "cap_gare")
		t:equal(profileOf(h, alice).cosmetics.title, "cap_gare")
		t:equal(h:lastNotification(alice).payload.text, "Cosmétique équipé.")
		t:equal(h:lastNotification(alice).payload.kind, "gain")
		t:equal(lastSync(h, alice).cosmetics.equipped.title, "cap_gare")

		-- Owned badge changes only its own slot.
		grant(h, alice, "fanion_corail")
		h:fireRemote(alice, "ShopEquip", "fanion_corail")
		local cosmetics = profileOf(h, alice).cosmetics
		t:equal(cosmetics.equipped.badge, "fanion_corail")
		t:equal(cosmetics.equipped.title, "cap_gare")
		t:equal(cosmetics.title, "cap_gare")

		h:clearNotifications(alice)
		h:fireRemote(alice, "ShopEquip", "inconnu")
		h:fireRemote(alice, "ShopEquip", nil)
		t:equal(h:lastNotification(alice).payload.text, "Objet inconnu.")
	end)

	t:test("ConvoyMemberList and UiSync convoy follow the real boarding flow", function()
		local s = setup()
		local h, alice, bob = s.h, s.alice, s.bob
		-- Alice starts the convoy on the Foret biome from the departure board.
		local board = h.station:FindFirstChild("DepartureBoard")
		h:moveNear(alice, board)
		h:fireRemote(alice, "DepartRequest", { biomeId = "Foret", openToAll = true, immediate = false })
		h:step(0.1)
		t:isTrue(h:phase() == "Boarding")
		local list = h:attribute("ConvoyMemberList")
		t:isTrue(type(list) == "string")
		t:isTrue(string.find(list, "Alice", 1, true) ~= nil, "chief listed: " .. tostring(list))
		h:fireRemote(alice, "UiRequest")
		local snap = lastSync(h, alice)
		t:isTrue(snap.convoy.isChief == true)
		t:isTrue(snap.convoy.isMember == true)
		t:equal(snap.convoy.phase, "Boarding")
		t:equal(snap.convoy.biomeId, "Foret")
		t:isTrue(#snap.convoy.memberList >= 1)
		t:isTrue(snap.convoy.countdown > 0)

		-- Bob joins: attribute and snapshot list both members.
		h:moveNear(bob, board)
		h:fireRemote(bob, "ConvoyJoin")
		h:fireRemote(alice, "UiRequest")
		snap = lastSync(h, alice)
		t:equal(snap.convoy.members, 2)
		t:equal(snap.convoy.passengers, 1)
		t:isTrue(snap.convoy.bonusPercent > 0)
		t:isTrue(#snap.convoy.memberList == 2)
		h:fireRemote(bob, "UiRequest")
		local bobSnap = lastSync(h, bob)
		t:isTrue(bobSnap.convoy.isMember == true)
		t:isTrue(bobSnap.convoy.isChief == false)

		-- Leaving the station clears the list updated by BoardingService.
		h:advanceUntil(function()
			return h:phase() ~= "Boarding"
		end, 40, "boarding end")
		h:step(0.1)
	end)
end
