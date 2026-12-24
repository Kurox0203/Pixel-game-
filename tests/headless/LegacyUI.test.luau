-- Headless client tests (FakeRoblox + real server): phase 8 task 5 completion —
-- historical Train, Quests, Workshop, Bestiary screens and the emote wheel follow the FR/EN
-- switch live, use the phase 8 design tokens (responsive UIScale) and expose no raw keys.

local Harness = require("./ServerHarness")

local function boot()
	local h = Harness.new({ players = { "Alice" } })
	local alice = h.players[1]
	local replicatedStorage = h.host:getService("ReplicatedStorage")
	local players = h.host:getService("Players")
	players.LocalPlayer = alice
	h.loader:mount(replicatedStorage, "src/client", "Client")
	local client = replicatedStorage:FindFirstChild("Client")
	local booted = h.loader:require(client)
	h.host:step(0.05)
	return {
		h = h,
		alice = alice,
		booted = booted,
		ctx = booted.ctx,
		playerGui = alice:FindFirstChild("PlayerGui"),
	}
end

local function click(button)
	assert(button ~= nil, "missing button")
	button.Activated:Fire()
end

local function panelOf(s, guiName)
	local gui = s.playerGui:FindFirstChild(guiName)
	assert(gui ~= nil, "missing gui " .. guiName)
	return gui, gui:FindFirstChild("Panel")
end

local function assertNoRawKeys(t, root, label)
	for _, child in root:GetDescendants() do
		local okLabel = pcall(function()
			return child:IsA("TextLabel") or child:IsA("TextButton")
		end)
		if okLabel and (child:IsA("TextLabel") or child:IsA("TextButton")) then
			local text = tostring(child.Text)
			t:isFalse(string.find(text, "legacy.", 1, true) ~= nil, label .. " raw key: " .. text)
			t:isFalse(string.find(text, "questDef.", 1, true) ~= nil, label .. " raw key: " .. text)
			t:isFalse(string.find(text, "recipe.", 1, true) ~= nil, label .. " raw key: " .. text)
			t:isFalse(string.find(text, "creature.", 1, true) ~= nil, label .. " raw key: " .. text)
			t:isFalse(string.find(text, "common.", 1, true) ~= nil, label .. " raw key: " .. text)
		end
	end
end

local function assertNoRuntimeErrors(t, h)
	for _, entry in h.host.logs do
		if entry.source == "warn" then
			t:isFalse(string.find(entry.text, "handler failed", 1, true) ~= nil, "handler failure: " .. entry.text)
			t:isFalse(string.find(entry.text, "bootstrap failed", 1, true) ~= nil, "bootstrap failure: " .. entry.text)
		end
	end
end

local function switchTo(s, language)
	local settings = s.ctx.ownScreens.settings
	click(s.ctx.screens.navButtons.settings)
	s.h.host:step(1.1)
	local body = settings.panel:FindFirstChild("Body")
	click(body:FindFirstChild("Lang_" .. language))
	s.h.host:step(0.05)
	click(settings.panel:FindFirstChild("CloseButton"))
	s.h.host:step(0.05)
end

return function(t)
	t:test("historical screens and emotes follow FR/EN live with design tokens and no raw keys", function()
		local s = boot()
		local h = s.h
		-- The legacy panels use the phase 8 responsive chrome (UIScale + Theme title tokens).
		local trainGui, trainPanel = panelOf(s, "BlockExpressTrainScreen")
		t:isTrue(trainPanel:FindFirstChild("UIScale") ~= nil, "train panel has responsive UIScale")
		local questGui, questPanel = panelOf(s, "BlockExpressQuestScreen")
		t:isTrue(questPanel:FindFirstChild("UIScale") ~= nil)
		local upgradeGui, upgradePanel = panelOf(s, "BlockExpressUpgradeScreen")
		t:isTrue(upgradePanel:FindFirstChild("UIScale") ~= nil)
		local bestiaryGui, bestiaryPanel = panelOf(s, "BlockExpressBestiaryScreen")
		t:isTrue(bestiaryPanel:FindFirstChild("UIScale") ~= nil)
		local _ = trainGui
		local _ = questGui
		local _ = upgradeGui
		local _ = bestiaryGui

		switchTo(s, "en")
		t:equal(s.booted.loc.language, "en")

		-- Train
		h.host:pressKey("T")
		h.host:step(0.05)
		t:equal(trainPanel:FindFirstChild("Title").Text, "My train")
		t:equal(trainPanel:FindFirstChild("Status").Text, "At the station — ready to depart")
		t:isTrue(string.find(trainPanel:FindFirstChild("Subtitle").Text, "Tier T0 — Wood Steam", 1, true) ~= nil)
		t:isTrue(string.find(trainPanel:FindFirstChild("Stats").Text, "Cargo: 150", 1, true) ~= nil)
		t:isTrue(string.find(trainPanel:FindFirstChild("Stats").Text, "Yield: +0%", 1, true) ~= nil)
		t:isTrue(string.find(trainPanel:FindFirstChild("Stats").Text, "Trip: base", 1, true) ~= nil)
		t:equal(trainPanel:FindFirstChild("Hint").Text, "Press T or the Train button to close")
		assertNoRawKeys(t, trainPanel, "train")
		h.host:pressKey("T")
		h.host:step(0.05)

		-- Quests + daily reward overlay
		h.host:pressKey("Q")
		h.host:step(0.05)
		t:equal(questPanel:FindFirstChild("Title").Text, "Quests")
		t:isTrue(string.find(questPanel:FindFirstChild("Rank").Text, "Rank 1", 1, true) ~= nil)
		t:equal(questPanel:FindFirstChild("TabLine").Text, "Main line")
		t:equal(questPanel:FindFirstChild("TabSide").Text, "Side quests")
		t:equal(questPanel:FindFirstChild("TabDaily").Text, "Daily quests")
		local row1 = questPanel:FindFirstChild("QuestRow_1")
		t:equal(row1:FindFirstChild("QuestName").Text, "Welcome aboard")
		t:isTrue(string.find(row1:FindFirstChild("QuestDesc").Text, "Board the convoy.", 1, true) ~= nil)
		t:equal(row1:FindFirstChild("QuestState").Text, "In progress")
		t:equal(questPanel:FindFirstChild("DailyOpen").Text, "Gift")
		t:isTrue(string.find(questPanel:FindFirstChild("PageLabel").Text, "Page 1/", 1, true) ~= nil)
		assertNoRawKeys(t, questPanel, "quests")
		click(questPanel:FindFirstChild("DailyOpen"))
		local dailyPanel = questPanel:FindFirstChild("DailyPanel")
		t:equal(dailyPanel:FindFirstChild("DailyTitle").Text, "Daily reward")
		t:isTrue(string.find(dailyPanel:FindFirstChild("DailyHint").Text, "One reward per day (UTC)", 1, true) ~= nil)
		t:equal(dailyPanel:FindFirstChild("DailyCell_1"):FindFirstChild("Day").Text, "Day 1")
		t:equal(dailyPanel:FindFirstChild("DailyBack").Text, "Close")
		t:equal(dailyPanel:FindFirstChild("DailyClaim").Text, "Claim")
		click(dailyPanel:FindFirstChild("DailyBack"))
		assertNoRawKeys(t, questPanel, "quests-daily")
		h.host:pressKey("Q")
		h.host:step(0.05)

		-- Workshop & Upgrades
		h.host:pressKey("U")
		h.host:step(0.05)
		t:equal(upgradePanel:FindFirstChild("Title").Text, "Workshop & Upgrades")
		t:isTrue(string.find(upgradePanel:FindFirstChild("Rank").Text, "Rank 1", 1, true) ~= nil)
		t:equal(upgradePanel:FindFirstChild("Status").Text, "At the station — crafting available.")
		t:equal(upgradePanel:FindFirstChild("TabAtelier").Text, "Workshop")
		t:equal(upgradePanel:FindFirstChild("TabUpgrades").Text, "Upgrades")
		t:equal(upgradePanel:FindFirstChild("TabVoyages").Text, "Travels")
		t:equal(upgradePanel:FindFirstChild("TabJardin").Text, "Garden")
		local upgradeRow1 = upgradePanel:FindFirstChild("RecipeRow_1")
		t:equal(upgradeRow1:FindFirstChild("RecipeName").Text, "Storage Wagon")
		t:equal(upgradeRow1:FindFirstChild("RecipeStatus").Text, "Blueprint required")
		t:equal(upgradeRow1:FindFirstChild("CraftButton").Text, "Craft")
		t:isTrue(string.find(upgradeRow1:FindFirstChild("RecipeDesc").Text, "Extra cargo", 1, true) ~= nil)
		t:equal(upgradePanel:FindFirstChild("PageLabel").Text, "Page 1/5")
		click(upgradePanel:FindFirstChild("TabUpgrades"))
		h.host:step(0.05)
		t:equal(
			upgradePanel:FindFirstChild("RecipeRow_1"):FindFirstChild("RecipeName").Text,
			"Locomotive T1 — Live Coal"
		)
		click(upgradePanel:FindFirstChild("TabVoyages"))
		h.host:step(0.05)
		t:equal(upgradePanel:FindFirstChild("VoyageRow_1"):FindFirstChild("VoyageName").Text, "Crystal Desert")
		t:isTrue(
			string.find(
				upgradePanel:FindFirstChild("VoyageRow_1"):FindFirstChild("VoyageCore").Text,
				"Sylve Core",
				1,
				true
			) ~= nil
		)
		click(upgradePanel:FindFirstChild("TabJardin"))
		h.host:step(0.05)
		t:isTrue(
			string.find(upgradePanel:FindFirstChild("Status").Text, "No Garden Wagon (see the Workshop tab).", 1, true)
				~= nil
		)
		t:equal(upgradePanel:FindFirstChild("SeedLabel").Text, "No seed")
		t:equal(upgradePanel:FindFirstChild("GardenRow_1"):FindFirstChild("PlotLabel").Text, "Plot 1 — locked")
		t:equal(upgradePanel:FindFirstChild("GardenRow_1"):FindFirstChild("PlotAction").Text, "Locked")
		assertNoRawKeys(t, upgradePanel, "upgrades")
		h.host:pressKey("U")
		h.host:step(0.05)

		-- Bestiary
		h.host:pressKey("B")
		h.host:step(0.05)
		t:equal(bestiaryPanel:FindFirstChild("Title").Text, "Bestiary")
		t:equal(bestiaryPanel:FindFirstChild("Completion").Text, "0/25 species discovered")
		t:equal(bestiaryPanel:FindFirstChild("Counts").Text, "Discovered 0/25 · Tamed 0 · Chroma 0")
		t:equal(bestiaryPanel:FindFirstChild("BiomeCount_1").Text, "Sylve Forest: 0/5")
		t:equal(bestiaryPanel:FindFirstChild("BiomeCount_2").Text, "Crystal Desert: 0/5")
		local species1 = bestiaryPanel:FindFirstChild("SpeciesRow_1")
		t:equal(species1:FindFirstChild("SpeciesName").Text, "???")
		t:equal(species1:FindFirstChild("SpeciesState").Text, "Unknown")
		t:isTrue(string.find(species1:FindFirstChild("SpeciesMeta").Text, "Undiscovered species", 1, true) ~= nil)
		t:equal(species1:FindFirstChild("SpeciesAnecdote").Text, "Explore the biome to observe it.")
		t:equal(bestiaryPanel:FindFirstChild("PrevPage").Text, "‹ Prev")
		t:equal(bestiaryPanel:FindFirstChild("NextPage").Text, "Next ›")
		t:equal(bestiaryPanel:FindFirstChild("PageLabel").Text, "Page 1/5")
		assertNoRawKeys(t, bestiaryPanel, "bestiary")
		h.host:pressKey("B")
		h.host:step(0.05)

		-- Emote wheel
		h.host:pressKey("G")
		h.host:step(0.05)
		local emoteGui = s.playerGui:FindFirstChild("BlockExpressEmotes")
		t:equal(emoteGui:FindFirstChild("ToggleButton").Text, "Emotes")
		local wheel = emoteGui:FindFirstChild("Wheel")
		t:equal(wheel:FindFirstChild("Title").Text, "Emotes")
		t:equal(wheel:FindFirstChild("Emote_1").Text, "Greet")
		t:equal(wheel:FindFirstChild("Emote_2").Text, "Heart")
		t:equal(wheel:FindFirstChild("Emote_3").Text, "Dance")
		t:equal(wheel:FindFirstChild("Emote_4").Text, "Laugh")
		t:equal(wheel:FindFirstChild("HeartButton").Text, "Exhibition heart")
		t:equal(wheel:FindFirstChild("InviteButton").Text, "Invite friends")
		assertNoRawKeys(t, emoteGui, "emotes")
		h.host:pressKey("G")
		h.host:step(0.05)

		-- Live language listener on an open legacy screen: train switches EN -> FR without reopening.
		h.host:pressKey("T")
		h.host:step(0.05)
		t:equal(trainPanel:FindFirstChild("Title").Text, "My train")
		local ok = s.booted.loc:setLanguage("fr")
		t:isTrue(ok)
		t:equal(trainPanel:FindFirstChild("Title").Text, "Mon train")
		t:equal(trainPanel:FindFirstChild("Status").Text, "À quai — prêt au départ")
		t:isTrue(string.find(trainPanel:FindFirstChild("Stats").Text, "Soute : 150", 1, true) ~= nil)
		t:equal(trainPanel:FindFirstChild("Wagons").Text, "1. Maison — N1\n2. Atelier — N1")
		h.host:step(1.1)
		switchTo(s, "en")
		t:equal(trainPanel:FindFirstChild("Title").Text, "My train", "open train follows the settings switch")
		switchTo(s, "fr")
		t:equal(trainPanel:FindFirstChild("Title").Text, "Mon train", "back to French")
		assertNoRuntimeErrors(t, h)
	end)
end
