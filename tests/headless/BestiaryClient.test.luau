-- Headless client tests (FakeRoblox + real server): BestiaryScreen toggles from its 132×46
-- button, renders 25 species (5 per page, 5 biomes), states Inconnu / Découvert / Apprivoisé /
-- Chroma, biome counters and updates live from BestiarySync (server push).

local Harness = require("./ServerHarness")

local function setup()
	local h = Harness.new({ players = { "Alice" } })
	local alice = h.players[1]
	local replicatedStorage = h.host:getService("ReplicatedStorage")
	h.loader:mount(replicatedStorage, "src/client", "Client")
	local client = replicatedStorage:FindFirstChild("Client")
	local screenModule = h.loader:require(client:FindFirstChild("Screens"):FindFirstChild("BestiaryScreen"))
	h.host:getService("Players").LocalPlayer = alice
	local audio: any = { played = {} }
	audio.playCue = function(self: any, cue: string): boolean
		table.insert(self.played, cue)
		return true
	end
	local screen = screenModule.new(audio)
	return {
		h = h,
		alice = alice,
		screen = screen,
		audio = audio,
		remotes = replicatedStorage:FindFirstChild("Remotes"),
	}
end

local function updateProfile(h, player, mutate)
	assert(h.context.trainRuntime:updateProfile("Player_" .. tostring(player.UserId), mutate))
end

return function(t)
	t:test("BestiaryScreen toggles, paginates, shows states/counters and follows BestiarySync", function()
		local s = setup()
		local h = s.h
		local alice = s.alice
		local screen = s.screen
		screen:start()

		local gui = alice:FindFirstChild("PlayerGui"):FindFirstChild("BlockExpressBestiaryScreen")
		t:isTrue(gui ~= nil)
		local panel = gui:FindFirstChild("Panel")
		local toggle = gui:FindFirstChild("ToggleButton")
		t:isTrue(panel ~= nil and toggle ~= nil)
		t:isTrue(panel.Visible == false)
		t:equal(toggle.Text, "Bestiaire")
		t:equal(toggle.Size.X.Offset, 132)
		t:equal(toggle.Size.Y.Offset, 46, "touch target >= 44 px")
		t:equal(toggle.Position.X.Offset, 436, "next to the Atelier button")
		t:equal(toggle.Position.Y.Offset, -16)
		t:isTrue(s.remotes:FindFirstChild("BestiaryRequest") ~= nil)
		t:isTrue(s.remotes:FindFirstChild("BestiarySync") ~= nil)
		t:equal(#s.audio.played, 0, "start sync does not play a sound")
		t:equal(#h:notifications(alice), 0)

		toggle.Activated:Fire()
		t:isTrue(screen:isOpen())
		t:equal(s.audio.played[1], "ui_open")
		t:equal(panel:FindFirstChild("Title").Text, "Bestiaire")
		t:equal(panel:FindFirstChild("Completion").Text, "0/25 espèces découvertes")
		t:equal(panel:FindFirstChild("Counts").Text, "Découverts 0/25 · Apprivoisés 0 · Chroma 0")
		t:equal(panel:FindFirstChild("BiomeCount_1").Text, "Forêt de Sylve : 0/5")
		t:equal(panel:FindFirstChild("BiomeCount_2").Text, "Désert de cristal : 0/5")
		t:equal(panel:FindFirstChild("BiomeCount_3").Text, "Royaume glacé : 0/5")
		t:equal(panel:FindFirstChild("BiomeCount_4").Text, "Îles célestes : 0/5")
		t:equal(panel:FindFirstChild("BiomeCount_5").Text, "Monde volcanique : 0/5")
		t:equal(panel:FindFirstChild("PageLabel").Text, "Page 1/5")
		local view = screen:getView()
		t:isTrue(view ~= nil)
		t:equal(#view.species, 25)
		local row1 = panel:FindFirstChild("SpeciesRow_1")
		local row5 = panel:FindFirstChild("SpeciesRow_5")
		t:isTrue(row1.Visible and row5.Visible)
		t:equal(row1:FindFirstChild("SpeciesName").Text, "???")
		t:equal(row1:FindFirstChild("SpeciesState").Text, "Inconnu")
		t:isTrue(string.find(row1:FindFirstChild("SpeciesMeta").Text, "Forêt de Sylve", 1, true) ~= nil)
		t:isTrue(string.find(row1:FindFirstChild("SpeciesAnecdote").Text, "Explorez le biome", 1, true) ~= nil)
		t:equal(row1:FindFirstChild("SpeciesName").Text, "???")

		-- Page 2 holds the five Desert species, all unknown at start.
		panel:FindFirstChild("NextPage").Activated:Fire()
		t:equal(screen:getPage(), 2)
		t:equal(panel:FindFirstChild("PageLabel").Text, "Page 2/5")
		row1 = panel:FindFirstChild("SpeciesRow_1")
		t:equal(row1:FindFirstChild("SpeciesName").Text, "???")
		t:isTrue(string.find(row1:FindFirstChild("SpeciesMeta").Text, "Désert de cristal", 1, true) ~= nil)
		panel:FindFirstChild("PrevPage").Activated:Fire()
		t:equal(screen:getPage(), 1)
		t:equal(panel:FindFirstChild("PageLabel").Text, "Page 1/5")

		-- Server push after discoveries/tames: Brindille tamed, Moussarbre chroma, Sporrin seen.
		updateProfile(h, alice, function(profile)
			profile.bestiary = {
				Brindille = { discovered = true, tamed = true, count = 2 },
				Moussarbre = {
					discovered = true,
					chromaDiscovered = true,
					chromaTamed = true,
					chromaCount = 1,
					count = 1,
				},
				Sporrin = { discovered = true, count = 1 },
			}
		end)
		h.context.creatures.sync(alice)
		panel = gui:FindFirstChild("Panel")
		row1 = panel:FindFirstChild("SpeciesRow_1")
		local row2 = panel:FindFirstChild("SpeciesRow_2")
		local row3 = panel:FindFirstChild("SpeciesRow_3")
		local row4 = panel:FindFirstChild("SpeciesRow_4")
		local row5b = panel:FindFirstChild("SpeciesRow_5")
		t:equal(panel:FindFirstChild("Completion").Text, "3/25 espèces découvertes")
		t:equal(panel:FindFirstChild("Counts").Text, "Découverts 3/25 · Apprivoisés 2 · Chroma 1")
		t:equal(panel:FindFirstChild("BiomeCount_1").Text, "Forêt de Sylve : 3/5")
		t:equal(panel:FindFirstChild("BiomeCount_2").Text, "Désert de cristal : 0/5")
		-- Alphabetical order within Forêt: Brindille, Chantelune, Moussarbre, Sporrin, Sylvocorne.
		t:equal(row1:FindFirstChild("SpeciesName").Text, "Brindille")
		t:equal(row1:FindFirstChild("SpeciesState").Text, "Apprivoisé")
		t:isTrue(string.find(row1:FindFirstChild("SpeciesMeta").Text, "Forêt de Sylve", 1, true) ~= nil)
		t:equal(row2:FindFirstChild("SpeciesName").Text, "???")
		t:equal(row2:FindFirstChild("SpeciesState").Text, "Inconnu")
		t:equal(row3:FindFirstChild("SpeciesName").Text, "Moussarbre")
		t:equal(row3:FindFirstChild("SpeciesState").Text, "Chroma")
		t:isTrue(string.find(row3:FindFirstChild("SpeciesMeta").Text, "Chroma", 1, true) ~= nil)
		t:equal(row4:FindFirstChild("SpeciesName").Text, "Sporrin")
		t:equal(row4:FindFirstChild("SpeciesState").Text, "Découvert")
		t:isTrue(string.find(row4:FindFirstChild("SpeciesAnecdote").Text, "Explorez le biome", 1, true) == nil)
		t:equal(row5b:FindFirstChild("SpeciesName").Text, "???")
		local updated = screen:getView()
		t:equal(updated.discoveredCount, 3)
		t:equal(updated.tamedCount, 2)
		t:equal(updated.chromaCount, 1)

		-- Closing does not play a cue; reopening plays ui_open again and requests a sync.
		toggle.Activated:Fire()
		t:isFalse(screen:isOpen())
		t:equal(#s.audio.played, 3, "close adds no cue (open + 2 page clicks)")
		toggle.Activated:Fire()
		t:isTrue(screen:isOpen())
		t:equal(s.audio.played[4], "ui_open")
		t:equal(screen:getPage(), 1)
	end)
end
