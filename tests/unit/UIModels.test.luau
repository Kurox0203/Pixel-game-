local IconDefs = require("../../src/shared/UI/IconDefs")
local ShopDefs = require("../../src/shared/UI/ShopDefs")
local InventoryView = require("../../src/shared/UI/InventoryView")
local BiomeMapView = require("../../src/shared/UI/BiomeMapView")
local LootDiff = require("../../src/shared/UI/LootDiff")
local NotificationQueue = require("../../src/shared/UI/NotificationQueue")

return function(t)
	t:test("45 unique icons across six categories", function()
		t:equal(IconDefs.COUNT, 45)
		t:equal(#IconDefs.ALL, 45)
		local seen: { [string]: boolean } = {}
		local categories: { [string]: number } = {}
		for _, def in IconDefs.ALL do
			t:isFalse(seen[def.id] == true, "duplicate icon " .. def.id)
			seen[def.id] = true
			t:isTrue(#def.glyph > 0, "glyph for " .. def.id)
			t:isTrue(#def.tone > 0)
			categories[def.category] = (categories[def.category] or 0) + 1
			t:isTrue(IconDefs.get(def.id) ~= nil)
		end
		t:equal(categories.resource, 20)
		t:equal(categories.nav, 8)
		t:equal(categories.rarity, 5)
		t:equal(categories.action, 4)
		t:equal(categories.item, 4)
		t:equal(categories.status, 4)
		t:equal(IconDefs.glyph("BoisDeSylve"), "B")
		t:equal(IconDefs.glyph("inconnu"), "?")
		t:equal(IconDefs.tone("inconnu"), "muted")
	end)

	t:test("shop catalog is cosmetic-only with 3 tabs and ownership helpers", function()
		t:equal(#ShopDefs.ITEMS, 9)
		t:equal(ShopDefs.NO_GAMEPLAY_ADVANTAGE, true)
		-- Count our 3 tabs actually used: cosmetics, pass, season.
		local counts = { cosmetics = 0, pass = 0, season = 0 }
		local ids: { [string]: boolean } = {}
		for _, item in ShopDefs.ITEMS do
			t:isTrue(counts[item.tab] ~= nil, "known tab " .. item.tab)
			counts[item.tab] = (counts[item.tab] or 0) + 1
			t:isFalse(ids[item.id] == true, "duplicate shop id " .. item.id)
			ids[item.id] = true
			t:isTrue(item.priceRobux >= 0)
			t:isTrue(#item.nameKey > 0 and #item.descKey > 0)
		end
		t:equal(counts.cosmetics, 4)
		t:equal(counts.pass, 2)
		t:equal(counts.season, 3)
		local profile = { cosmetics = { prismes = 20, owned = { titre_prisme = true }, title = "" } }
		t:isTrue(ShopDefs.isOwned(profile, ShopDefs.get("cap_gare")), "free starter item is owned")
		t:isTrue(ShopDefs.isOwned(profile, ShopDefs.get("titre_prisme")))
		t:isFalse(ShopDefs.isOwned(profile, ShopDefs.get("fanion_corail")))
		t:isFalse(ShopDefs.isEquipped(profile, ShopDefs.get("titre_prisme")))
		profile.cosmetics.title = "titre_prisme"
		t:isTrue(ShopDefs.isEquipped(profile, ShopDefs.get("titre_prisme")))
		profile.cosmetics.equipped = { badge = "fanion_corail" }
		t:isTrue(ShopDefs.isEquipped(profile, ShopDefs.get("fanion_corail")))
		t:equal(#ShopDefs.itemsForTab("pass"), 2)
		t:isNil(ShopDefs.get("missing"))
	end)

	t:test("inventory view: tabs, counts, sorting, pagination and cargo", function()
		local snapshot = {
			cargo = { used = 42, capacity = 250 },
			resources = { BoisDeSylve = 10, Sporange = 3 },
			items = {
				toolTier = 2,
				baits = { AppatDeSylve = 4 },
				seeds = { GraineDeSylve = 2 },
				cores = { NoyauDeSylve = 1 },
				blueprints = { Stockage = true, Jardin = true },
			},
		}
		t:deepEqual(InventoryView.cargo(snapshot), { used = 42, capacity = 250 })
		t:deepEqual(InventoryView.cargo(nil), { used = 0, capacity = 150 })
		local resources = InventoryView.entries(snapshot, "resources", "name")
		t:equal(#resources, 20)
		local boisIndex = nil
		for index, entry in resources do
			if entry.id == "BoisDeSylve" then
				boisIndex = index
			end
		end
		t:isTrue(boisIndex ~= nil and resources[boisIndex].count == 10)
		local byCount = InventoryView.entries(snapshot, "resources", "count")
		t:equal(byCount[1].id, "BoisDeSylve")
		t:equal(byCount[1].count, 10)
		t:equal(byCount[2].id, "Sporange")

		local items = InventoryView.entries(snapshot, "items", "name")
		t:equal(#items, 4)
		local found = {}
		for _, entry in items do
			found[entry.id] = entry
		end
		t:equal(found.tool2.nameKey, "item.tool2")
		t:equal(found.AppatDeSylve.placeable, true)
		t:equal(found.GraineDeSylve.placeable, true)
		t:equal(found.NoyauDeSylve.placeable, false)
		local plans = InventoryView.entries(snapshot, "blueprints", "name")
		t:equal(#plans, 2)
		t:equal(plans[1].tab, "blueprints")
		t:equal(InventoryView.pageCount(resources, 8), 3)
		t:equal(#InventoryView.page(resources, 3, 8), 4)
		t:equal(#InventoryView.page(resources, 99, 8), 0)
		t:deepEqual(InventoryView.entries(nil, "items"), {})
	end)

	t:test("biome map exposes 5 linked nodes, conditions and chief-only choice", function()
		local lockedSnapshot = { unlocks = { biomes = { Foret = true } } }
		local nodes = BiomeMapView.nodes(lockedSnapshot)
		t:equal(#nodes, 5)
		local foret = BiomeMapView.get(nodes, "Foret")
		local desert = BiomeMapView.get(nodes, "Desert")
		t:isTrue(foret ~= nil and foret.unlocked and foret.playable)
		t:isTrue(desert ~= nil and not desert.unlocked and desert.playable)
		t:equal(#BiomeMapView.segments(nodes), 4)
		t:equal(foret.conditionKey, "map.conditionOpen")
		t:equal(desert.conditionKey, "map.conditionCoreTicket")
		local ok, reason = BiomeMapView.canChoose(foret, false)
		t:isFalse(ok)
		t:equal(reason, "chief_only")
		ok = BiomeMapView.canChoose(foret, true)
		t:isTrue(ok)
		ok, reason = BiomeMapView.canChoose(desert, true)
		t:isFalse(ok)
		t:equal(reason, "locked")

		local unlocked = { unlocks = { biomes = { Foret = true, Desert = true } } }
		local unlockedNodes = BiomeMapView.nodes(unlocked)
		local unlockedDesert = BiomeMapView.get(unlockedNodes, "Desert")
		t:isTrue(unlockedDesert.unlocked)
		t:isTrue(unlockedDesert.playable)
		t:equal(unlockedDesert.conditionKey, "map.conditionOpen")
		for _, node in unlockedNodes do
			t:isTrue(node.playable, "all five biomes are playable: " .. node.id)
			t:equal(#node.echoes, 5, "5 Echoes listed for " .. node.id)
		end
		t:equal(BiomeMapView.canChoose(unlockedDesert, true), true)
		t:equal(BiomeMapView.canChoose(nil, true), false)
	end)

	t:test("loot diff reports resources, items, XP and stats gains", function()
		local before = {
			resources = { BoisDeSylve = 2, Sporange = 0 },
			items = { baits = { AppatDeSylve = 1 }, blueprints = { Stockage = true }, cores = {} },
			progression = { xp = 100 },
			stats = { expeditions = 1, chests = 0, tames = 0 },
		}
		local after = {
			resources = { BoisDeSylve = 13, Sporange = 3 },
			items = {
				baits = { AppatDeSylve = 3 },
				blueprints = { Stockage = true, Jardin = true },
				cores = { NoyauDeSylve = 1 },
			},
			progression = { xp = 240 },
			stats = { expeditions = 2, chests = 1, tames = 1 },
		}
		local summary = LootDiff.summary(before, after)
		t:isTrue(summary.hasLoot)
		t:equal(#summary.resources, 2)
		t:equal(summary.resources[1].amount, 11)
		t:equal(summary.resources[2].amount, 3)
		t:equal(summary.xp, 140)
		t:equal(summary.expeditions, 1)
		t:equal(summary.chests, 1)
		t:equal(summary.tames, 1)
		local blueprintFound = false
		local coreFound = false
		for _, entry in summary.items do
			if entry.kind == "blueprint" and entry.id == "Jardin" then
				blueprintFound = true
			end
			if entry.kind == "cores" and entry.id == "NoyauDeSylve" then
				coreFound = true
			end
		end
		t:isTrue(blueprintFound)
		t:isTrue(coreFound)
		local empty = LootDiff.summary(before, before)
		t:isFalse(empty.hasLoot)
		t:equal(LootDiff.summary(before, nil).hasLoot, false)
	end)

	t:test("notification queue shows 3 toasts, queues extras and dismisses with FIFO refill", function()
		local queue = NotificationQueue.new()
		t:equal(queue:push(" ", 0), nil)
		local first = queue:push({ text = "Un", kind = "info" }, 0)
		local second = queue:push({ text = "Deux", kind = "warn", target = "train" }, 0)
		local third = queue:push({ text = "Trois", kind = "gain" }, 0)
		local fourth = queue:push({ text = "Quatre", kind = "info" }, 0)
		t:isTrue(first ~= nil and second ~= nil and third ~= nil)
		t:isNil(fourth, "4th toast waits in the queue")
		t:equal(#queue:visible(), 3)
		t:equal(queue:pendingCount(), 1)
		t:equal(second.target, "train")
		t:isTrue(second.expiresAt == 5, "warnings stay 5 s")

		-- At 3.5 s the two 3.5 s toasts expire; the queued toast appears; the warning stays.
		local removed = queue:expire(3.5)
		t:equal(#removed, 2)
		t:equal(removed[1].text, "Un")
		local visible = queue:visible()
		t:equal(#visible, 2)
		t:equal(visible[1].text, "Deux")
		t:equal(visible[2].text, "Quatre")
		t:isTrue(visible[2].expiresAt > 3.5)
		t:equal(queue:pendingCount(), 0)

		-- Three visible again, next toast waits, manual dismiss refills immediately.
		local fifth = queue:push({ text = "Cinq", kind = "info" }, 3.5)
		t:isTrue(fifth ~= nil)
		t:isNil(queue:push({ text = "Six", kind = "info" }, 3.5))
		t:equal(queue:pendingCount(), 1)
		t:isTrue(queue:dismiss(visible[1].id, 3.6))
		t:equal(queue:visible()[3].text, "Six")
		t:equal(queue:pendingCount(), 0)
		t:isFalse(queue:dismiss(9999, 4))

		-- Expire everything with enough time.
		queue:expire(100)
		t:equal(#queue:visible(), 0)
		t:equal(queue:pendingCount(), 0)
		local banner = NotificationQueue.new():push({ text = "Grand événement", kind = "info", banner = true }, 0)
		t:isTrue(banner ~= nil and banner.banner == true)
		t:isTrue(banner.expiresAt == NotificationQueue.BANNER_DURATION)
	end)
end
