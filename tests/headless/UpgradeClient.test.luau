-- Headless client tests (FakeRoblox + real server): UpgradeScreen (Atelier, Améliorations,
-- Voyages, Jardin tabs), 132×46 button at (0, 296, 1, -16), pagination, real CraftRequest /
-- UnlockRequest / GardenPlant / GardenHarvest flows, CraftSync / GardenSync re-renders, rank.

local Harness = require("./ServerHarness")

local function mount(h)
	local alice = h.players[1]
	local replicatedStorage = h.host:getService("ReplicatedStorage")
	h.loader:mount(replicatedStorage, "src/client", "Client")
	local client = replicatedStorage:FindFirstChild("Client")
	local screenModule = h.loader:require(client:FindFirstChild("Screens"):FindFirstChild("UpgradeScreen"))
	h.host:getService("Players").LocalPlayer = alice
	local audio: any = { played = {} }
	audio.playCue = function(self: any, cue: string): boolean
		table.insert(self.played, cue)
		return true
	end
	return {
		alice = alice,
		remotes = replicatedStorage:FindFirstChild("Remotes"),
		screenModule = screenModule,
		audio = audio,
	}
end

local function profileOf(h, player): any
	return h.context.trainRuntime:getProfile("Player_" .. tostring(player.UserId))
end

local function updateProfile(h, player, mutate)
	assert(h.context.trainRuntime:updateProfile("Player_" .. tostring(player.UserId), mutate))
end

return function(t)
	t:test("UpgradeScreen crafts, locks, paginates, upgrades and unlocks through the real server", function()
		local h = Harness.new({ players = { "Alice" } })
		local m = mount(h)
		local screen = m.screenModule.new(m.audio)
		screen:start()

		local gui = m.alice:FindFirstChild("PlayerGui"):FindFirstChild("BlockExpressUpgradeScreen")
		t:isTrue(gui ~= nil)
		local panel = gui:FindFirstChild("Panel")
		local toggle = gui:FindFirstChild("ToggleButton")
		t:isTrue(panel ~= nil and toggle ~= nil)
		t:isTrue(panel.Visible == false)
		t:equal(toggle.Text, "Atelier")
		t:equal(toggle.Size.X.Offset, 132)
		t:equal(toggle.Size.Y.Offset, 46, "touch target >= 44 px")
		t:equal(toggle.Position.X.Offset, 296, "next to the Quêtes button")
		t:equal(toggle.Position.Y.Offset, -16)
		t:equal(#m.audio.played, 0, "start sync does not play a sound")
		t:isTrue(m.remotes:FindFirstChild("CraftRequest") ~= nil)
		t:isTrue(m.remotes:FindFirstChild("CraftSync") ~= nil)
		t:isTrue(m.remotes:FindFirstChild("CraftRefresh") ~= nil)

		updateProfile(h, m.alice, function(profile)
			profile.resources.Sporange = 2
			profile.resources.FibreDeMousse = 1
		end)
		toggle.Activated:Fire()
		t:isTrue(screen:isOpen())
		t:equal(m.audio.played[1], "ui_open")
		t:equal(panel:FindFirstChild("Title").Text, "Atelier & Améliorations")
		t:equal(panel:FindFirstChild("Rank").Text, "Rang 1 · 0/100 XP")
		t:equal(panel:FindFirstChild("Status").Text, "À quai — fabrication disponible.")
		t:equal(panel:FindFirstChild("PageLabel").Text, "Page 1/5")
		local row1 = panel:FindFirstChild("RecipeRow_1")
		local row3 = panel:FindFirstChild("RecipeRow_3")
		t:isTrue(row1.Visible)
		t:equal(row1:FindFirstChild("RecipeName").Text, "Wagon Stockage")
		t:equal(row1:FindFirstChild("RecipeStatus").Text, "Plan requis")
		t:equal(row1:FindFirstChild("CraftButton").Text, "Fabriquer")
		-- Disabled card ignores clicks.
		row1:FindFirstChild("CraftButton").Activated:Fire()
		t:equal(profileOf(h, m.alice).quests.xp, 0)
		t:equal(#h:notifications(m.alice), 0)

		-- Page 3 holds the instant appetizers; Appât de Sylve is the third card.
		local nextPage = panel:FindFirstChild("NextPage")
		nextPage.Activated:Fire()
		t:equal(panel:FindFirstChild("PageLabel").Text, "Page 2/5")
		nextPage.Activated:Fire()
		t:equal(panel:FindFirstChild("PageLabel").Text, "Page 3/5")
		t:isTrue(row3.Visible)
		t:equal(row3:FindFirstChild("RecipeName").Text, "Appât de Sylve")
		t:equal(row3:FindFirstChild("CraftButton").Text, "Fabriquer")
		row3:FindFirstChild("CraftButton").Activated:Fire()
		local profile = profileOf(h, m.alice)
		t:equal(profile.items.baits.AppatDeSylve, 1)
		t:equal(profile.resources.Sporange, 0)
		t:equal(profile.resources.FibreDeMousse, 0)
		t:equal(profile.quests.xp, 100)
		t:equal(panel:FindFirstChild("Rank").Text, "Rang 2 · 0/120 XP")
		t:equal(row3:FindFirstChild("CraftButton").Text, "Fabriquer")
		t:equal(m.audio.played[2], "ui_click")

		-- Second click without resources: server rejects atomically, UI shows the reason.
		row3:FindFirstChild("CraftButton").Activated:Fire()
		profile = profileOf(h, m.alice)
		t:equal(profile.items.baits.AppatDeSylve, 1)
		t:equal(profile.quests.xp, 100)
		t:equal(row3:FindFirstChild("RecipeStatus").Text, "Ingrédients manquants")

		-- Améliorations: Locomotive T1 locked by missing core, then crafted after 3 s.
		panel:FindFirstChild("TabUpgrades").Activated:Fire()
		t:equal(screen:getActiveTab(), "upgrades")
		t:equal(panel:FindFirstChild("PageLabel").Text, "Page 1/4")
		row1 = panel:FindFirstChild("RecipeRow_1")
		t:equal(row1:FindFirstChild("RecipeName").Text, "Locomotive T1 — Charbon Vif")
		t:equal(row1:FindFirstChild("RecipeStatus").Text, "Noyau requis")
		updateProfile(h, m.alice, function(data)
			data.items.cores.NoyauDeSylve = true
			data.resources.BoisDeSylve = 40
			data.resources.SeveCristalline = 15
			data.resources.Sporange = 10
		end)
		m.remotes:FindFirstChild("CraftRefresh"):FireServer()
		t:equal(row1:FindFirstChild("CraftButton").Text, "Améliorer")
		row1:FindFirstChild("CraftButton").Activated:Fire()
		t:equal(row1:FindFirstChild("RecipeStatus").Text, "Fabrication en cours (3 s)…")
		t:equal(row1:FindFirstChild("CraftButton").Text, "En cours…")
		t:equal(panel:FindFirstChild("Status").Text, "Fabrication en cours…")
		local row2 = panel:FindFirstChild("RecipeRow_2")
		t:equal(row2:FindFirstChild("CraftButton").Text, "Occupé")
		t:equal(profileOf(h, m.alice).locomotive.tier, 0)
		h:advance(3.1)
		profile = profileOf(h, m.alice)
		t:equal(profile.locomotive.tier, 1)
		t:equal(profile.items.cores.NoyauDeSylve, true, "core kept")
		t:equal(row1:FindFirstChild("RecipeStatus").Text, "Déjà possédé")
		t:equal(row1:FindFirstChild("CraftButton").Text, "Possédé")
		t:equal(panel:FindFirstChild("Rank").Text, "Rang 2 · 100/120 XP")

		-- Voyages: Désert unlocked with ticket consumed and core kept.
		updateProfile(h, m.alice, function(data)
			data.unlocks.tickets.BilletDesDunes = true
		end)
		m.remotes:FindFirstChild("CraftRefresh"):FireServer()
		panel:FindFirstChild("TabVoyages").Activated:Fire()
		t:equal(screen:getActiveTab(), "voyages")
		t:isTrue(panel:FindFirstChild("PageLabel").Visible == false)
		local voyage1 = panel:FindFirstChild("VoyageRow_1")
		local voyage2 = panel:FindFirstChild("VoyageRow_2")
		t:isTrue(voyage1.Visible and voyage2.Visible)
		t:equal(voyage1:FindFirstChild("VoyageName").Text, "Désert de cristal")
		t:isTrue(string.find(voyage1:FindFirstChild("VoyageTicket").Text, "Billet des Dunes ✓", 1, true) ~= nil)
		t:isTrue(string.find(voyage1:FindFirstChild("VoyageCore").Text, "Noyau de Sylve ✓", 1, true) ~= nil)
		t:equal(voyage1:FindFirstChild("UnlockButton").Text, "Débloquer")
		t:equal(voyage2:FindFirstChild("VoyageName").Text, "Royaume glacé")
		voyage1:FindFirstChild("UnlockButton").Activated:Fire()
		profile = profileOf(h, m.alice)
		t:equal(profile.unlocks.biomes.Desert, true)
		t:isNil(profile.unlocks.tickets.BilletDesDunes)
		t:equal(profile.items.cores.NoyauDeSylve, true)
		t:equal(voyage1:FindFirstChild("UnlockButton").Text, "Débloqué")
		t:equal(voyage1:FindFirstChild("VoyageStatus").Text, "Débloqué")
		-- Locked row ignores clicks.
		voyage2:FindFirstChild("UnlockButton").Activated:Fire()
		t:equal(profileOf(h, m.alice).unlocks.biomes.RoyaumeGlace, nil)

		-- Closing does not play a cue; reopening plays ui_open again.
		local openCount = 0
		for _, cue in m.audio.played do
			if cue == "ui_open" then
				openCount += 1
			end
		end
		toggle.Activated:Fire()
		t:isFalse(screen:isOpen())
		toggle.Activated:Fire()
		t:isTrue(screen:isOpen())
		local newOpenCount = 0
		for _, cue in m.audio.played do
			if cue == "ui_open" then
				newOpenCount += 1
			end
		end
		t:equal(openCount, 1)
		t:equal(newOpenCount, 2)
	end)

	t:test("UpgradeScreen Jardin tab plants, grows, harvests and shows locked plots", function()
		local h = Harness.new({ players = { "Alice" } })
		updateProfile(h, h.players[1], function(profile)
			profile.wagons.jardin.owned = true
			profile.wagons.jardin.level = 1
			profile.items.seeds.GraineDeSylve = true
			profile.items.seeds.GraineDAmbre = 1
		end)
		local m = mount(h)
		local screen = m.screenModule.new(m.audio)
		screen:start()
		local panel =
			m.alice:FindFirstChild("PlayerGui"):FindFirstChild("BlockExpressUpgradeScreen"):FindFirstChild("Panel")
		panel.Parent:FindFirstChild("ToggleButton").Activated:Fire()
		panel:FindFirstChild("TabJardin").Activated:Fire()
		t:equal(screen:getActiveTab(), "jardin")
		t:equal(panel:FindFirstChild("Status").Text, "Jardin — à quai : plantez ou récoltez.")
		t:equal(panel:FindFirstChild("SeedLabel").Text, "Graine de Sylve ×1")
		t:isTrue(panel:FindFirstChild("NextSeed").Visible == true)
		local row1 = panel:FindFirstChild("GardenRow_1")
		local row5 = panel:FindFirstChild("GardenRow_5")
		t:isTrue(row1.Visible and row5.Visible)
		t:equal(row1:FindFirstChild("PlotLabel").Text, "Parcelle 1 — vide")
		t:equal(row1:FindFirstChild("PlotAction").Text, "Planter")
		t:equal(row5:FindFirstChild("PlotLabel").Text, "Parcelle 5 — verrouillée")
		t:equal(row5:FindFirstChild("PlotAction").Text, "Verrouillée")
		-- Locked plot ignores clicks.
		row5:FindFirstChild("PlotAction").Activated:Fire()
		t:equal(profileOf(h, m.alice).garden.plots[5].seedId, "")

		-- Seed cycling then plant on plot 1.
		panel:FindFirstChild("NextSeed").Activated:Fire()
		t:equal(panel:FindFirstChild("SeedLabel").Text, "Graine d'Ambre ×1")
		panel:FindFirstChild("PrevSeed").Activated:Fire()
		t:equal(panel:FindFirstChild("SeedLabel").Text, "Graine de Sylve ×1")
		row1:FindFirstChild("PlotAction").Activated:Fire()
		local profile = profileOf(h, m.alice)
		t:equal(profile.garden.plots[1].seedId, "GraineDeSylve")
		t:isNil(profile.items.seeds.GraineDeSylve)
		t:isTrue(string.find(row1:FindFirstChild("PlotLabel").Text, "pousse", 1, true) ~= nil)
		t:equal(row1:FindFirstChild("PlotAction").Text, "En pousse")
		-- Only Graine d'Ambre remains.
		t:equal(panel:FindFirstChild("SeedLabel").Text, "Graine d'Ambre ×1")
		t:isTrue(panel:FindFirstChild("NextSeed").Visible == false)

		-- Next completed expedition makes the plot ready, then harvest frees it.
		updateProfile(h, m.alice, function(data)
			data.stats.expeditions = 1
		end)
		m.remotes:FindFirstChild("GardenRequest"):FireServer()
		t:equal(row1:FindFirstChild("PlotAction").Text, "Récolter")
		row1:FindFirstChild("PlotAction").Activated:Fire()
		profile = profileOf(h, m.alice)
		t:equal(profile.resources.BoisDeSylve, 6)
		t:equal(profile.items.seeds.GraineDeSylve, 2)
		t:equal(row1:FindFirstChild("PlotLabel").Text, "Parcelle 1 — vide")
		t:equal(row1:FindFirstChild("PlotAction").Text, "Planter")
		t:equal(panel:FindFirstChild("SeedLabel").Text, "Graine de Sylve ×2")
		t:isTrue(panel:FindFirstChild("NextSeed").Visible == true)
	end)
end
