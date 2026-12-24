-- Headless client tests (FakeRoblox + real server): phase 8 final UI layer mounted through the
-- real src/client/init.client.luau entry point. Covers the final screens, navigation bar,
-- keyboard, tactile (Activated) and gamepad inputs, FR/EN, persisted settings, shop, departure
-- board, HUD, notifications, responsive profiles and the automatic loot summary.

local Harness = require("./ServerHarness")

local function boot(options)
	local opts = options or {}
	local h = Harness.new({ players = { "Alice" } })
	local alice = h.players[1]
	local replicatedStorage = h.host:getService("ReplicatedStorage")
	local players = h.host:getService("Players")
	players.LocalPlayer = alice
	if opts.viewport ~= nil then
		h.host.workspace.CurrentCamera = { ViewportSize = { X = opts.viewport[1], Y = opts.viewport[2] } }
		h.host.guiInsetTop = opts.inset or 0
	end
	if opts.beforeClient ~= nil then
		opts.beforeClient(h, alice)
	end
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

local function mutate(s, fn)
	local runtime = s.h.context.trainRuntime
	runtime:updateProfile("Player_" .. tostring(s.alice.UserId), fn)
end

local function sync(s)
	s.h:fireRemote(s.alice, "UiRequest")
	s.h.host:step(0.05)
end

local function profileOf(s)
	local runtime = s.h.context.trainRuntime
	return runtime:getProfile("Player_" .. tostring(s.alice.UserId))
end

local function profileUi(s)
	local profile = profileOf(s)
	return profile.ui, profile
end

local function findDescendant(root, name)
	for _, child in root:GetDescendants() do
		if child.Name == name then
			return child
		end
	end
	return nil
end

local function findNamed(root, name, out)
	local list = out or {}
	if root.Name == name then
		table.insert(list, root)
	end
	for _, child in root:GetDescendants() do
		if child.Name == name then
			table.insert(list, child)
		end
	end
	return list
end

local function countPrefix(root, prefix)
	local count = 0
	for _, child in root:GetDescendants() do
		local name = child.Name
		if type(name) == "string" and string.sub(name, 1, #prefix) == prefix then
			count += 1
		end
	end
	return count
end

local function click(button)
	assert(button ~= nil, "missing button")
	button.Activated:Fire()
end

local function bodyOf(screen)
	return screen.panel:FindFirstChild("Body")
end

local function navButton(s, id)
	return s.ctx.screens.navButtons[id]
end

local function assertNoRuntimeErrors(t, h)
	for _, entry in h.host.logs do
		if entry.source == "warn" then
			t:isFalse(string.find(entry.text, "handler failed", 1, true) ~= nil, "handler failure: " .. entry.text)
			t:isFalse(string.find(entry.text, "bootstrap failed", 1, true) ~= nil, "bootstrap failure: " .. entry.text)
			t:isFalse(
				string.find(entry.text, "scheduled remote failed", 1, true) ~= nil,
				"remote failure: " .. entry.text
			)
		end
	end
end

return function(t)
	t:test("client bootstrap mounts the 11-screen UI layer, nav bar and hides legacy buttons", function()
		local s = boot()
		local ctx = s.ctx
		local manager = s.booted.manager
		t:isTrue(manager ~= nil and s.booted.hud ~= nil)
		t:isTrue(s.playerGui:FindFirstChild("BlockExpressNavBar") ~= nil)
		t:isTrue(s.playerGui:FindFirstChild("BlockExpressHud") ~= nil)
		t:isTrue(s.playerGui:FindFirstChild("BlockExpressNotifications") ~= nil)
		for _, guiName in
			{
				"BlockExpressMainMenu",
				"BlockExpressInventoryScreen",
				"BlockExpressMapScreen",
				"BlockExpressShopScreen",
				"BlockExpressSettingsScreen",
				"BlockExpressDepartureBoard",
				"BlockExpressLootScreen",
			}
		do
			t:isTrue(s.playerGui:FindFirstChild(guiName) ~= nil, "missing " .. guiName)
		end
		for _, id in { "menu", "inventory", "map", "shop", "settings", "departure", "loot" } do
			local screen = ctx.ownScreens[id]
			t:isTrue(screen ~= nil and screen.isOpen() == false, "screen closed at start: " .. id)
		end
		-- Legacy screens exist, their old ToggleButton is hidden and their panel starts closed.
		for _, guiName in
			{
				"BlockExpressTrainScreen",
				"BlockExpressBestiaryScreen",
				"BlockExpressQuestScreen",
				"BlockExpressUpgradeScreen",
			}
		do
			local gui = s.playerGui:FindFirstChild(guiName)
			t:isTrue(gui ~= nil, "legacy gui " .. guiName)
			local toggle = gui:FindFirstChild("ToggleButton")
			if toggle ~= nil then
				t:isTrue(toggle.Visible == false, "legacy toggle hidden " .. guiName)
			end
			local panel = gui:FindFirstChild("Panel")
			t:isTrue(panel ~= nil and panel.Visible == false)
		end
		local emotes = s.playerGui:FindFirstChild("BlockExpressEmotes")
		if emotes ~= nil then
			local toggle = emotes:FindFirstChild("ToggleButton")
			if toggle ~= nil then
				t:isTrue(toggle.Visible == false)
			end
		end

		-- Navigation bar: 6 buttons, >= 44 px, SelectionGroup, localized labels and focus.
		local navBar = s.playerGui:FindFirstChild("BlockExpressNavBar"):FindFirstChild("NavBar")
		t:isTrue(navBar ~= nil)
		local expectedLabels = {
			inventory = "Inventaire",
			map = "Carte",
			shop = "Boutique",
			quests = "Quêtes",
			settings = "Paramètres",
			menu = "Menu",
		}
		t:isTrue(ctx.selectionGroup ~= nil)
		for id, label in expectedLabels do
			local button = navBar:FindFirstChild("Nav_" .. id)
			t:isTrue(button ~= nil, "nav button " .. id)
			t:isTrue(button.Size.X.Offset >= 44 and button.Size.Y.Offset >= 44, "touch target " .. id)
			t:equal(button:GetAttribute("Label"), label)
			t:equal(button:GetAttribute("NavId"), id)
			t:equal(button:GetAttribute("TouchTarget"), true)
			t:isTrue(button.SelectionGroup == ctx.selectionGroup)
			t:isTrue(button.Text ~= "")
		end
		t:isTrue(s.h.host.guiService.SelectedObject == navButton(s, "inventory"))
		t:equal(manager:current(), nil)
		assertNoRuntimeErrors(t, s.h)
	end)

	t:test("keyboard, gamepad and tactile navigation stay exclusive and gamepad cancel closes", function()
		local s = boot()
		local h, manager, ctx = s.h, s.booted.manager, s.ctx
		local guiService = h.host.guiService
		-- Keyboard shortcuts open and toggle the new screens.
		h.host:pressKey("Tab")
		t:equal(manager:current(), "inventory")
		t:isTrue(ctx.ownScreens.inventory.panel.Visible == true)
		h.host:pressKey("Tab")
		t:isNil(manager:current())
		h.host:pressKey("M")
		t:equal(manager:current(), "map")
		h.host:pressKey("M")
		t:isNil(manager:current())
		-- gameProcessed input is ignored.
		h.host:pressKey("M", true)
		t:isNil(manager:current())
		-- J opens the legacy quests screen through the manager.
		h.host:pressKey("J")
		t:equal(manager:current(), "quests")
		local questGui = s.playerGui:FindFirstChild("BlockExpressQuestScreen")
		t:isTrue(questGui:FindFirstChild("Panel").Visible == true)
		h.host:step(0.05)
		h.host:pressKey("J")
		h.host:step(0.05)
		t:isNil(manager:current())
		t:isTrue(questGui:FindFirstChild("Panel").Visible == false)

		-- Legacy T still opens Train; the heartbeat adopts it exclusively.
		h.host:pressKey("T")
		h.host:step(0.05)
		local trainPanel = s.playerGui:FindFirstChild("BlockExpressTrainScreen"):FindFirstChild("Panel")
		t:isTrue(trainPanel.Visible == true)
		t:equal(manager:current(), "train")
		-- Opening a new screen closes the legacy one.
		h.host:pressKey("M")
		t:equal(manager:current(), "map")
		t:isTrue(trainPanel.Visible == false)
		-- Échap closes the open screen and restores focus to the navigation bar.
		h.host:pressKey("Escape")
		t:isNil(manager:current())
		t:isTrue(guiService.SelectedObject == navButton(s, "inventory"))
		-- Échap with nothing open opens the menu, a second Échap closes it.
		h.host:pressKey("Escape")
		t:equal(manager:current(), "menu")
		t:isTrue(ctx.ownScreens.menu.panel.Visible == true)
		h.host:pressKey("Escape")
		t:isNil(manager:current())
		t:isTrue(guiService.SelectedObject == navButton(s, "inventory"))
		-- Gamepad ButtonB cancels the menu and a legacy screen opened behind our back.
		h.host:pressKey("Escape")
		t:equal(manager:current(), "menu")
		h.host:pressKey("ButtonB")
		t:isNil(manager:current())
		h.host:pressKey("B")
		h.host:step(0.05)
		local bestiaryPanel = s.playerGui:FindFirstChild("BlockExpressBestiaryScreen"):FindFirstChild("Panel")
		t:isTrue(bestiaryPanel.Visible == true)
		t:equal(manager:current(), "bestiary")
		h.host:pressKey("ButtonB")
		t:isNil(manager:current())
		t:isTrue(bestiaryPanel.Visible == false)
		t:isTrue(guiService.SelectedObject == navButton(s, "inventory"))

		-- Tactile only: Activated on the nav bar and close button.
		click(navButton(s, "shop"))
		t:equal(manager:current(), "shop")
		t:isTrue(ctx.ownScreens.shop.panel.Visible == true)
		click(navButton(s, "shop"))
		t:isNil(manager:current())
		click(navButton(s, "menu"))
		t:equal(manager:current(), "menu")
		click(ctx.ownScreens.menu.panel:FindFirstChild("CloseButton"))
		t:isNil(manager:current())
		-- Menu shortcut buttons are tactile too.
		click(navButton(s, "menu"))
		click(bodyOf(ctx.ownScreens.menu):FindFirstChild("Menu_settings"))
		t:equal(manager:current(), "settings")
		t:isTrue(ctx.ownScreens.menu.panel.Visible == false)
		assertNoRuntimeErrors(t, h)
	end)

	t:test("inventory screen renders tabs, sorting, pagination, detail and places items", function()
		local s = boot({
			beforeClient = function(h, alice)
				local runtime = h.context.trainRuntime
				runtime:updateProfile("Player_" .. tostring(alice.UserId), function(profile)
					profile.items.toolTier = 1
					profile.items.baits.AppatDeSylve = 3
					profile.items.seeds.GraineDeSylve = 1
					profile.items.blueprints.Stockage = true
					profile.resources.BoisDeSylve = 25
					profile.resources.Sporange = 12
				end)
			end,
		})
		local h, manager, ctx = s.h, s.booted.manager, s.ctx
		local screen = ctx.ownScreens.inventory
		local loc = s.booted.loc
		click(navButton(s, "inventory"))
		t:equal(manager:current(), "inventory")
		-- The HUD applies the local maillet hold time (T1 = 0.9 s) to harvest prompts.
		sync(s)
		t:equal(h:prompt(h.island:FindFirstChild("Node_BoisDeSylve")).HoldDuration, 0.9, "T1 node hold")
		t:equal(h:prompt(h.island:FindFirstChild("CoopVein")).HoldDuration, 0.9, "T1 vein hold")
		local panel = screen.panel
		local body = bodyOf(screen)
		t:equal(panel:FindFirstChild("Title").Text, "Inventaire")
		local cargoLabel = body:FindFirstChild("CargoBar"):FindFirstChild("BarLabel")
		t:isTrue(string.find(cargoLabel.Text, "37", 1, true) ~= nil, cargoLabel.Text)
		t:isTrue(string.find(cargoLabel.Text, "150", 1, true) ~= nil, cargoLabel.Text)

		-- Resources: 20 entries, 8 per page on desktop (4 columns x 2 rows), 3 pages.
		t:equal(countPrefix(body, "Entry_"), 8)
		t:equal(body:FindFirstChild("PageLabel").Text, "Page 1/3")
		t:isTrue(body:FindFirstChild("Entry_Basalte") ~= nil)
		local detail = body:FindFirstChild("Detail")
		t:equal(detail:FindFirstChild("DetailName").Text, "Basalte")
		click(body:FindFirstChild("NextPage"))
		body = bodyOf(screen)
		t:equal(body:FindFirstChild("PageLabel").Text, "Page 2/3")
		t:isTrue(body:FindFirstChild("Entry_Basalte") == nil)
		click(body:FindFirstChild("PrevPage"))
		body = bodyOf(screen)
		t:equal(body:FindFirstChild("PageLabel").Text, "Page 1/3")

		-- Sorting by count puts Bois de Sylve (25) first and updates the detail panel.
		t:equal(body:FindFirstChild("SortButton").Text, loc:t("inventory.sortName"))
		click(body:FindFirstChild("SortButton"))
		body = bodyOf(screen)
		t:equal(body:FindFirstChild("SortButton").Text, loc:t("inventory.sortCount"))
		t:isTrue(body:FindFirstChild("Entry_BoisDeSylve") ~= nil)
		-- Select the biggest resource entry tactilely.
		click(body:FindFirstChild("Entry_BoisDeSylve"))
		body = bodyOf(screen)
		t:equal(body:FindFirstChild("Detail"):FindFirstChild("DetailName").Text, loc:t("res.BoisDeSylve"))
		t:equal(
			body:FindFirstChild("Detail"):FindFirstChild("DetailCount").Text,
			loc:t("inventory.count", { count = 25 })
		)
		click(body:FindFirstChild("Entry_Sporange"))
		body = bodyOf(screen)
		t:equal(body:FindFirstChild("Detail"):FindFirstChild("DetailName").Text, loc:t("res.Sporange"))
		t:isTrue(body:FindFirstChild("Detail"):FindFirstChild("DetailCategory") ~= nil)
		t:isTrue(body:FindFirstChild("Detail"):FindFirstChild("DetailUsage") ~= nil)
		t:isNil(body:FindFirstChild("Detail"):FindFirstChild("PlaceButton"))

		-- Items tab: tool, bait and seed; placing a bait calls ctx.placeItem and closes all.
		click(body:FindFirstChild("Tab_items"))
		body = bodyOf(screen)
		t:isTrue(body:FindFirstChild("Entry_tool1") ~= nil)
		t:isTrue(body:FindFirstChild("Entry_AppatDeSylve") ~= nil)
		t:isTrue(body:FindFirstChild("Entry_GraineDeSylve") ~= nil)
		click(body:FindFirstChild("Entry_AppatDeSylve"))
		body = bodyOf(screen)
		t:equal(body:FindFirstChild("Detail"):FindFirstChild("DetailName").Text, loc:t("item.AppatDeSylve"))
		local place = body:FindFirstChild("Detail"):FindFirstChild("PlaceButton")
		t:isTrue(place ~= nil)
		t:isTrue(place.Size.X.Offset >= 44 and place.Size.Y.Offset >= 44)
		click(place)
		t:equal(ctx.lastPlacedItem, "AppatDeSylve")
		t:isNil(manager:current())
		t:equal(
			s.booted.notifications.queue:visible()[#s.booted.notifications.queue:visible()].text,
			loc:t("inventory.placedHint")
		)

		-- Blueprints tab: only owned blueprints, no place button.
		click(navButton(s, "inventory"))
		body = bodyOf(screen)
		click(body:FindFirstChild("Tab_blueprints"))
		body = bodyOf(screen)
		t:isTrue(body:FindFirstChild("Entry_Stockage") ~= nil)
		t:isTrue(body:FindFirstChild("Entry_Laboratoire") == nil)
		t:equal(body:FindFirstChild("Detail"):FindFirstChild("DetailName").Text, loc:t("item.Stockage"))
		t:isNil(body:FindFirstChild("Detail"):FindFirstChild("PlaceButton"))
		-- Empty tab (no seeds in blueprints) is not triggered: switch back to resources.
		click(body:FindFirstChild("Tab_resources"))
		body = bodyOf(screen)
		t:isTrue(body:FindFirstChild("Entry_BoisDeSylve") ~= nil)
		assertNoRuntimeErrors(t, h)
	end)

	t:test("biome map shows 5 linked nodes, conditions, previews and the destination flow", function()
		local s = boot()
		local h, manager, ctx = s.h, s.booted.manager, s.ctx
		local screen = ctx.ownScreens.map
		local loc = s.booted.loc
		h.host:pressKey("M")
		t:equal(manager:current(), "map")
		local body = bodyOf(screen)
		local canvas = body:FindFirstChild("MapCanvas")
		t:isTrue(canvas ~= nil)
		for _, id in { "Foret", "Desert", "RoyaumeGlace", "IlesCelestes", "MondeVolcanique" } do
			t:isTrue(canvas:FindFirstChild("Node_" .. id) ~= nil, "node " .. id)
		end
		for index = 1, 4 do
			t:isTrue(canvas:FindFirstChild("Route_" .. index) ~= nil, "route " .. index)
		end
		local side = body:FindFirstChild("NodePanel")
		t:equal(body:FindFirstChild("NodeTitle"), nil, "details live in the side panel")
		t:isTrue(findNamed(body, "NodeTitle")[1] ~= nil)
		local title = findNamed(body, "NodeTitle")[1]
		t:equal(title.Text, "Forêt de Sylve")
		local resources = findNamed(body, "NodeResources")[1]
		t:isTrue(string.find(resources.Text, "Bois de Sylve", 1, true) ~= nil, resources.Text)
		local echoes = findNamed(body, "NodeEchoes")[1]
		t:isTrue(string.find(echoes.Text, "Sporrin", 1, true) ~= nil, echoes.Text)
		t:equal(canvas:FindFirstChild("Node_Foret"):GetAttribute("Selected"), true)
		t:isTrue(side:FindFirstChild("ChooseButton") ~= nil)
		t:isTrue(side:FindFirstChild("ChooseButton"):GetAttribute("Disabled") == nil)

		-- Locked node: disabled Choose button, locked status and fallback Echo preview.
		click(canvas:FindFirstChild("Node_Desert"))
		body = bodyOf(screen)
		canvas = body:FindFirstChild("MapCanvas")
		t:equal(canvas:FindFirstChild("Node_Desert"):GetAttribute("Selected"), true)
		t:equal(findNamed(body, "NodeTitle")[1].Text, "Désert de cristal")
		t:isTrue(string.find(findNamed(body, "NodeStatus")[1].Text, "Verrouillé", 1, true) ~= nil)
		t:isTrue(string.find(findNamed(body, "NodeEchoes")[1].Text, "Sablix", 1, true) ~= nil)
		local desertSide = body:FindFirstChild("NodePanel")
		t:equal(desertSide:FindFirstChild("ChooseButton"):GetAttribute("Disabled"), true)
		t:equal(desertSide:FindFirstChild("ChooseButton"):GetAttribute("DisabledReason"), "locked")
		t:isTrue(string.find(findNamed(body, "NodeCondition")[1].Text, "Noyau de Sylve", 1, true) ~= nil)
		-- Every biome now has its data: the locked RoyaumeGlace shows its 5 Echoes and its condition.
		click(body:FindFirstChild("MapCanvas"):FindFirstChild("Node_RoyaumeGlace"))
		body = bodyOf(screen)
		t:isTrue(string.find(findNamed(body, "NodeEchoes")[1].Text, "Floconne", 1, true) ~= nil)
		t:isTrue(string.find(findNamed(body, "NodeCondition")[1].Text, loc:t("item.NoyauDAmbre"), 1, true) ~= nil)
		t:isTrue(string.find(findNamed(body, "NodeCondition")[1].Text, loc:t("item.BilletDeGivre"), 1, true) ~= nil)

		-- Back to Foret: Choose sets the destination and notifies.
		click(body:FindFirstChild("MapCanvas"):FindFirstChild("Node_Foret"))
		body = bodyOf(screen)
		s.booted.notifications.queue:clear()
		s.booted.notifications:_render()
		click(body:FindFirstChild("NodePanel"):FindFirstChild("ChooseButton"))
		body = bodyOf(screen)
		t:equal(ctx.destination, "Foret")
		t:equal(body:FindFirstChild("NodePanel"):FindFirstChild("ChooseButton"):GetAttribute("Chosen"), true)
		local visible = s.booted.notifications.queue:visible()
		t:isTrue(#visible >= 1 and visible[#visible].kind == "gain")
		t:isTrue(string.find(visible[#visible].text, "Forêt de Sylve", 1, true) ~= nil)

		-- Open the departure board from the map.
		click(body:FindFirstChild("NodePanel"):FindFirstChild("OpenBoardButton"))
		t:equal(manager:current(), "departure")
		t:isTrue(ctx.ownScreens.map.panel.Visible == false)
		t:isTrue(ctx.ownScreens.departure.panel.Visible == true)

		-- Unlocking a biome shows it unlocked and playable, and lets the player choose it.
		mutate(s, function(profile)
			profile.unlocks.biomes.Desert = true
		end)
		sync(s)
		click(navButton(s, "map"))
		body = bodyOf(screen)
		click(body:FindFirstChild("MapCanvas"):FindFirstChild("Node_Desert"))
		body = bodyOf(screen)
		t:isTrue(string.find(findNamed(body, "NodeStatus")[1].Text, loc:t("common.unlocked"), 1, true) ~= nil)
		t:isTrue(string.find(findNamed(body, "NodeStatus")[1].Text, loc:t("map.worldAvailable"), 1, true) ~= nil)
		t:isTrue(body:FindFirstChild("NodePanel"):FindFirstChild("ChooseButton"):GetAttribute("Disabled") == nil)
		click(body:FindFirstChild("NodePanel"):FindFirstChild("ChooseButton"))
		t:equal(ctx.destination, "Desert")
		assertNoRuntimeErrors(t, h)
	end)

	t:test("settings persist immediately, switch FR/EN, toggle accessibility and animations", function()
		local s = boot()
		local h, manager, ctx = s.h, s.booted.manager, s.ctx
		local screen = ctx.ownScreens.settings
		click(navButton(s, "settings"))
		t:equal(manager:current(), "settings")
		local panel = screen.panel
		local body = bodyOf(screen)
		t:equal(panel:FindFirstChild("Title").Text, "Paramètres")
		-- Animations enabled: the panel pops in (0.92 -> 1 after a few frames).
		local uiScale = panel:FindFirstChild("UIScale")
		t:isTrue(math.abs(uiScale.Scale - 0.92) < 0.01, tostring(uiScale.Scale))
		h.host:step(0.3)
		t:isTrue(math.abs(uiScale.Scale - 1) < 0.001, tostring(uiScale.Scale))
		t:equal(body:FindFirstChild("MasterValue").Text, "100 %")

		-- Volume master -25 %: optimistic update, server save, toast and snapshot.
		s.booted.notifications.queue:clear()
		s.booted.notifications:_render()
		click(body:FindFirstChild("MasterMinus"))
		body = bodyOf(screen)
		t:equal(body:FindFirstChild("MasterValue").Text, "75 %")
		t:equal(s.booted.state.settings.volumeMaster, 0.75)
		t:equal(profileUi(s).volumeMaster, 0.75)
		t:isTrue(s.booted.notifications:visibleCount() >= 1)
		local toastTexts = {}
		for _, toast in s.booted.notifications.queue:visible() do
			toastTexts[toast.text] = true
		end
		t:isTrue(toastTexts["Paramètres enregistrés."] == true)
		click(body:FindFirstChild("MasterMinus")) -- 50 %
		click(bodyOf(screen):FindFirstChild("MasterPlus")) -- 75 %
		body = bodyOf(screen)
		t:equal(body:FindFirstChild("MasterValue").Text, "75 %")
		t:equal(body:FindFirstChild("MusicValue").Text, "100 %")
		t:equal(body:FindFirstChild("SfxValue").Text, "100 %")
		click(body:FindFirstChild("SfxMinus"))
		t:equal(profileUi(s).volumeSfx, 0.75)

		-- Graphics quality cycles Auto -> Haute -> Performance -> Auto.
		t:isTrue(string.find(bodyOf(screen):FindFirstChild("QualityLabel").Text, "Auto", 1, true) ~= nil)
		click(bodyOf(screen):FindFirstChild("QualityButton"))
		t:equal(s.booted.state.settings.quality, "Haute")
		body = bodyOf(screen)
		t:isTrue(string.find(body:FindFirstChild("QualityLabel").Text, "Haute", 1, true) ~= nil)
		click(body:FindFirstChild("QualityButton"))
		t:equal(s.booted.state.settings.quality, "Performance")
		click(bodyOf(screen):FindFirstChild("QualityButton"))
		t:equal(s.booted.state.settings.quality, "Auto")
		t:equal(profileUi(s).quality, "Auto")

		-- Accessibility toggles persist (wait past RemoteGuard's 8 calls/s window).
		h.host:step(1.1)
		body = bodyOf(screen)
		click(body:FindFirstChild("ToggleReducedParticles"))
		t:equal(s.booted.state.settings.reducedParticles, true)
		click(bodyOf(screen):FindFirstChild("ToggleCameraShake"))
		t:equal(s.booted.state.settings.cameraShake, false)
		click(bodyOf(screen):FindFirstChild("ToggleAnimations"))
		t:equal(s.booted.state.settings.animations, false)
		h.host:step(0.05)
		t:equal(ctx.animationsEnabled, false)
		t:equal(profileUi(s).animations, false)
		t:equal(profileUi(s).cameraShake, false)
		t:equal(profileUi(s).reducedParticles, true)
		-- With animations disabled, reopening is instant (no 0.92 pop-in).
		click(screen.panel:FindFirstChild("CloseButton"))
		t:isNil(manager:current())
		click(navButton(s, "settings"))
		t:isTrue(math.abs(screen.panel:FindFirstChild("UIScale").Scale - 1) < 0.001)
		h.host:step(0.3)
		t:isTrue(math.abs(screen.panel:FindFirstChild("UIScale").Scale - 1) < 0.001)

		-- Language EN: live switch of every open label, nav bar and profile persistence.
		body = bodyOf(screen)
		click(body:FindFirstChild("Lang_en"))
		h.host:step(0.05)
		t:equal(s.booted.loc.language, "en")
		t:equal(s.booted.state.settings.language, "en")
		t:equal(profileUi(s).language, "en")
		body = bodyOf(screen)
		t:equal(screen.panel:FindFirstChild("Title").Text, "Settings")
		t:isTrue(string.find(body:FindFirstChild("QualityLabel").Text, "Quality", 1, true) ~= nil)
		t:isTrue(string.find(body:FindFirstChild("MasterLabel").Text, "Master", 1, true) ~= nil)
		t:equal(navButton(s, "inventory"):GetAttribute("Label"), "Inventory")
		t:equal(navButton(s, "map"):GetAttribute("Label"), "Map")
		t:equal(navButton(s, "shop"):GetAttribute("Label"), "Shop")
		t:equal(navButton(s, "quests"):GetAttribute("Label"), "Quests")
		t:equal(navButton(s, "settings"):GetAttribute("Label"), "Settings")
		t:equal(navButton(s, "menu"):GetAttribute("Label"), "Menu")
		-- No missing localization keys in the settings panel.
		for _, child in screen.panel:GetDescendants() do
			if child:IsA("TextLabel") or child:IsA("TextButton") then
				local text = child.Text
				t:isFalse(string.find(text, "settings.", 1, true) ~= nil, "raw key: " .. text)
				t:isFalse(string.find(text, "common.", 1, true) ~= nil, "raw key: " .. text)
			end
		end
		click(screen.panel:FindFirstChild("CloseButton"))
		click(navButton(s, "menu"))
		local menuBody = bodyOf(ctx.ownScreens.menu)
		t:equal(ctx.ownScreens.menu.panel:FindFirstChild("Title").Text, "Main menu")
		t:equal(menuBody:FindFirstChild("Menu_inventory").Text, "Inventory")
		t:equal(menuBody:FindFirstChild("Menu_shop").Text, "Shop")
		t:equal(findNamed(menuBody, "ProfileTitle")[1].Text, "No title equipped")
		-- Back to FR.
		click(navButton(s, "menu")) -- closes menu
		click(navButton(s, "settings"))
		click(bodyOf(screen):FindFirstChild("Lang_fr"))
		h.host:step(0.05)
		t:equal(s.booted.loc.language, "fr")
		t:equal(profileUi(s).language, "fr")
		t:equal(navButton(s, "inventory"):GetAttribute("Label"), "Inventaire")
		t:isTrue(string.find(bodyOf(screen):FindFirstChild("MasterLabel").Text, "Volume", 1, true) ~= nil)
		t:isTrue(string.find(bodyOf(screen):FindFirstChild("SavedHint").Text, "enregistr", 1, true) ~= nil)
		assertNoRuntimeErrors(t, h)
	end)

	t:test("saved settings load on join with EN labels and reduced animation state", function()
		local s = boot({
			beforeClient = function(h, alice)
				local runtime = h.context.trainRuntime
				runtime:updateProfile("Player_" .. tostring(alice.UserId), function(profile)
					profile.ui.language = "en"
					profile.ui.animations = false
					profile.ui.quality = "Performance"
					profile.ui.volumeMusic = 0.5
					profile.ui.trackedQuestId = "foret_1_bienvenue"
				end)
			end,
		})
		local h, ctx = s.h, s.ctx
		t:equal(s.booted.loc.language, "en")
		t:equal(s.booted.state.settings.language, "en")
		t:equal(s.booted.state.settings.animations, false)
		t:equal(s.booted.state.settings.quality, "Performance")
		t:equal(s.booted.state.settings.volumeMusic, 0.5)
		t:equal(s.booted.state.settings.trackedQuestId, "foret_1_bienvenue")
		t:equal(navButton(s, "inventory"):GetAttribute("Label"), "Inventory")
		t:equal(navButton(s, "settings"):GetAttribute("Label"), "Settings")
		-- HUD is localized and shows the tracked quest from the saved preferences.
		local hudGui = s.playerGui:FindFirstChild("BlockExpressHud")
		t:equal(findDescendant(hudGui, "PhaseTitle").Text, s.booted.loc:t("hud.phaseStation"))
		t:equal(
			hudGui:FindFirstChild("TrackedQuestButton"):FindFirstChild("TrackedQuestName").Text,
			"Bienvenue à bord"
		)
		-- Opening settings with animations disabled keeps the base scale.
		click(navButton(s, "settings"))
		local panel = ctx.ownScreens.settings.panel
		t:isTrue(math.abs(panel:FindFirstChild("UIScale").Scale - 1) < 0.001)
		local body = bodyOf(ctx.ownScreens.settings)
		t:equal(body:FindFirstChild("MusicValue").Text, "50 %")
		t:isTrue(string.find(body:FindFirstChild("QualityLabel").Text, "Performance", 1, true) ~= nil)
		h.host:step(0.3)
		assertNoRuntimeErrors(t, h)
	end)

	t:test("shop lists 3 tabs, prompts Robux cosmetics and equips owned items", function()
		local s = boot()
		local h, manager, ctx = s.h, s.booted.manager, s.ctx
		local screen = ctx.ownScreens.shop
		local loc = s.booted.loc
		click(navButton(s, "shop"))
		t:equal(manager:current(), "shop")
		local body = bodyOf(screen)
		t:equal(screen.panel:FindFirstChild("Title").Text, "Boutique")
		local prismLabel = body:FindFirstChild("PrismBar"):FindFirstChild("BarLabel")
		t:isTrue(string.find(prismLabel.Text, "0", 1, true) ~= nil)
		t:isTrue(string.find(prismLabel.Text, "Aucun avantage de jeu", 1, true) ~= nil, prismLabel.Text)
		t:isTrue(body:FindFirstChild("Tab_cosmetics") ~= nil)
		t:isTrue(body:FindFirstChild("Tab_pass") ~= nil)
		t:isTrue(body:FindFirstChild("Tab_season") ~= nil)
		t:isTrue(body:FindFirstChild("Item_cap_gare") ~= nil)
		t:isTrue(body:FindFirstChild("Item_titre_prisme") ~= nil)
		local buyPrisme = body:FindFirstChild("Item_titre_prisme"):FindFirstChild("Buy_titre_prisme")
		t:isTrue(string.find(buyPrisme.Text, "50", 1, true) ~= nil, buyPrisme.Text)
		t:isTrue(buyPrisme.Size.Y.Offset >= 44)

		-- Robux purchase opens the Roblox prompt only.
		click(buyPrisme)
		t:equal(h.host.purchases, 1)
		t:equal(h.host.lastPurchasedPlayer, s.alice)
		t:equal(h.host.lastProductId, 3300001)
		t:isNil(profileOf(s).cosmetics.owned["titre_prisme"])
		t:isTrue(string.find(h:lastNotification(s.alice).payload.text, "Achat Roblox ouvert", 1, true) ~= nil)

		-- Free cosmetic can be equipped immediately.
		body = bodyOf(screen)
		local capButton = body:FindFirstChild("Item_cap_gare"):FindFirstChild("Buy_cap_gare")
		click(capButton)
		h.host:step(0.05)
		t:equal(profileOf(s).cosmetics.equipped.title, "cap_gare")
		body = bodyOf(screen)
		local capCard = body:FindFirstChild("Item_cap_gare")
		t:equal(capCard:FindFirstChild("ItemState").Text, loc:t("common.equipped"))
		t:equal(capCard:FindFirstChild("Buy_cap_gare"):GetAttribute("Disabled"), true)

		-- Owned cosmetic: button switches to Equip, then ShopEquip updates the slot.
		mutate(s, function(profile)
			profile.cosmetics.owned["fanion_corail"] = true
		end)
		sync(s)
		body = bodyOf(screen)
		local fanionCard = body:FindFirstChild("Item_fanion_corail")
		t:equal(fanionCard:FindFirstChild("Buy_fanion_corail").Text, loc:t("shop.equip"))
		t:equal(fanionCard:FindFirstChild("ItemState").Text, loc:t("common.owned"))
		click(fanionCard:FindFirstChild("Buy_fanion_corail"))
		h.host:step(0.05)
		t:equal(profileOf(s).cosmetics.equipped.badge, "fanion_corail")
		body = bodyOf(screen)
		local equippedCard = body:FindFirstChild("Item_fanion_corail")
		t:equal(equippedCard:FindFirstChild("ItemState").Text, loc:t("common.equipped"))
		t:equal(equippedCard:FindFirstChild("Buy_fanion_corail"):GetAttribute("Disabled"), true)
		local purchasesBefore = h.host.purchases
		click(equippedCard:FindFirstChild("Buy_fanion_corail"))
		t:equal(h.host.purchases, purchasesBefore)

		-- Pass and season tabs show their notes and localized cards.
		click(bodyOf(screen):FindFirstChild("Tab_pass"))
		body = bodyOf(screen)
		t:isTrue(body:FindFirstChild("TabNote") ~= nil)
		t:isTrue(string.find(body:FindFirstChild("TabNote").Text, loc:t("shop.passNote"), 1, true) ~= nil)
		t:isTrue(body:FindFirstChild("Item_pass_saison") ~= nil)
		t:isTrue(body:FindFirstChild("Item_pass_collection") ~= nil)
		click(body:FindFirstChild("Tab_season"))
		body = bodyOf(screen)
		t:isTrue(body:FindFirstChild("Item_saison_titre") ~= nil)
		t:isTrue(body:FindFirstChild("Item_saison_cadre") ~= nil)
		t:isTrue(body:FindFirstChild("Item_saison_etoile") ~= nil)
		t:isTrue(string.find(body:FindFirstChild("TabNote").Text, loc:t("shop.seasonNote"), 1, true) ~= nil)
		assertNoRuntimeErrors(t, h)
	end)

	t:test("notifications show 3 toasts, queue overflow, targets, banner, close and expiry", function()
		local s = boot()
		local h, ctx = s.h, s.ctx
		local notifications = s.booted.notifications
		notifications.queue:clear()
		notifications:_render()
		local gui = s.playerGui:FindFirstChild("BlockExpressNotifications")
		local toasts = gui:FindFirstChild("Toasts")
		ctx.notify("Info un", "info")
		ctx.notify("Gain deux", "gain")
		ctx.notify("Alerte trois", "warn")
		ctx.notify("Quatrième en attente", "info")
		t:equal(notifications:visibleCount(), 3)
		t:equal(notifications:pendingCount(), 1)
		t:equal(countPrefix(toasts, "Toast_"), 3)
		for _, frame in toasts:GetChildren() do
			t:isTrue(frame:FindFirstChild("ToastClose") ~= nil)
			t:isTrue(frame:GetAttribute("Kind") == nil)
		end
		-- Closing the first visible toast promotes the queued one.
		local firstFrame = toasts:GetChildren()[1]
		local firstName = firstFrame.Name
		click(firstFrame:FindFirstChild("ToastClose"))
		t:equal(notifications:visibleCount(), 3)
		t:equal(notifications:pendingCount(), 0)
		t:equal(countPrefix(toasts, "Toast_"), 3)
		t:isTrue(toasts:FindFirstChild(firstName) == nil, "closed toast removed")

		-- Toast with inferred target opens Quests (legacy) through ctx.openScreen.
		notifications.queue:clear()
		notifications:_render()
		ctx.notify("Quête terminée : Bienvenue à bord", "gain")
		local questFrame = toasts:GetChildren()[1]
		local open = questFrame:FindFirstChild("ToastOpen")
		t:isTrue(open ~= nil)
		t:equal(open:GetAttribute("NotificationTarget"), "quests")
		click(open)
		t:equal(s.booted.manager:current(), "quests")
		t:isTrue(s.playerGui:FindFirstChild("BlockExpressQuestScreen"):FindFirstChild("Panel").Visible == true)
		ctx.closeAll()
		t:isNil(s.booted.manager:current())

		-- Explicit target opens the new Shop screen.
		notifications.queue:clear()
		notifications:_render()
		notifications:push({ text = "Nouveauté boutique", kind = "info", target = "shop" })
		local shopFrame = toasts:GetChildren()[1]
		click(shopFrame:FindFirstChild("ToastOpen"))
		t:equal(s.booted.manager:current(), "shop")
		t:isTrue(ctx.ownScreens.shop.panel.Visible == true)
		ctx.closeAll()

		-- Central banner for big events.
		notifications.queue:clear()
		notifications:_render()
		local banner = gui:FindFirstChild("NotificationBanner")
		t:isTrue(banner.Visible == false)
		notifications:push({ text = "Événement : Pluie de spores", kind = "banner" })
		t:isTrue(banner.Visible == true)
		t:equal(banner.Text, "Événement : Pluie de spores")
		local bannerClose = banner:FindFirstChild("BannerClose")
		t:isTrue(bannerClose ~= nil)
		click(bannerClose)
		t:isTrue(banner.Visible == false)
		t:equal(notifications:visibleCount(), 0)

		-- Toasts expire automatically after their duration (3.5-5 s).
		notifications:push({ text = "Éphémère", kind = "info" })
		t:isTrue(notifications:visibleCount() == 1)
		for _ = 1, 12 do
			h.host:step(0.5)
		end
		t:equal(notifications:visibleCount(), 0)
		t:equal(countPrefix(toasts, "Toast_"), 0)
		assertNoRuntimeErrors(t, h)
	end)

	t:test("screen matrix fits phone, tablet, 1080p and 4K with safe areas and touch targets", function()
		local profiles = {
			{ id = "phone", width = 390, height = 844, scale = 0.9, inset = 44, entries = 6, cols = 3 },
			{ id = "tablet", width = 768, height = 1024, scale = 1.0, inset = 24, entries = 8, cols = 4 },
			{ id = "hd", width = 1920, height = 1080, scale = 1.0, inset = 0, entries = 8, cols = 4 },
			{ id = "uhd", width = 3840, height = 2160, scale = 2.0, inset = 0, entries = 8, cols = 4 },
		}
		for _, profile in profiles do
			local s = boot({ viewport = { profile.width, profile.height }, inset = profile.inset })
			local h, ctx = s.h, s.ctx
			local logicalWidth = profile.width / profile.scale
			local logicalHeight = profile.height / profile.scale
			local logicalInset = profile.inset / profile.scale
			local navBar = s.playerGui:FindFirstChild("BlockExpressNavBar"):FindFirstChild("NavBar")
			local navScale = navBar:FindFirstChild("UIScale")
			t:isTrue(math.abs(navScale.Scale - profile.scale) < 0.001, profile.id .. " nav scale")
			t:isTrue(navBar.Size.X.Offset <= logicalWidth - 16 + 0.5, profile.id .. " nav width fits")
			for id, button in s.ctx.screens.navButtons do
				local name = tostring(id)
				t:isTrue(button.Size.X.Offset >= 44 and button.Size.Y.Offset >= 44, profile.id .. " nav " .. name)
				t:isTrue(button.Position.X.Offset >= 0, profile.id .. " nav x " .. name)
				t:isTrue(
					button.Position.X.Offset + button.Size.X.Offset <= navBar.Size.X.Offset + 0.5,
					profile.id .. " nav inside " .. name
				)
			end
			-- HUD respects the top inset and stays on screen.
			local hudGui = s.playerGui:FindFirstChild("BlockExpressHud")
			local tracked = hudGui:FindFirstChild("TrackedQuestButton")
			t:isTrue(tracked.Position.Y.Offset >= logicalInset + 8 - 0.5, profile.id .. " HUD safe inset")
			local menuButton = hudGui:FindFirstChild("HudMenuButton")
			t:isTrue(
				menuButton.Position.X.Offset + menuButton.Size.X.Offset <= logicalWidth + 0.5,
				profile.id .. " HUD menu fits"
			)

			-- New screen panels fit the logical viewport, carry a UIScale and the profile attribute.
			h.host:pressKey("Tab")
			h.host:step(0.3)
			local inventory = ctx.ownScreens.inventory
			local panel = inventory.panel
			t:equal(panel:GetAttribute("LayoutProfile"), profile.id)
			t:isTrue(
				math.abs(panel:FindFirstChild("UIScale").Scale - profile.scale) < 0.001,
				profile.id .. " panel scale"
			)
			t:isTrue(panel.Size.X.Offset <= logicalWidth - 16 + 0.5, profile.id .. " panel width")
			t:isTrue(panel.Size.Y.Offset <= logicalHeight - logicalInset - 16 + 0.5, profile.id .. " panel height")
			local body = bodyOf(inventory)
			t:equal(countPrefix(body, "Entry_"), profile.entries, profile.id .. " inventory rows")
			local first = body:FindFirstChild("Entry_Basalte")
			t:isTrue(first ~= nil)
			local sameRow, secondRow = 0, 0
			for _, child in body:GetDescendants() do
				local name = child.Name
				if type(name) == "string" and string.sub(name, 1, 6) == "Entry_" then
					if math.abs(child.Position.Y.Offset - first.Position.Y.Offset) < 0.5 then
						sameRow += 1
					else
						secondRow += 1
					end
				end
			end
			t:equal(sameRow, profile.cols, profile.id .. " grid columns")
			t:equal(secondRow, profile.entries - profile.cols, profile.id .. " second row")
			-- Every visible button of the open screen respects the 44 px touch target.
			local bodyButtons = 0
			for _, child in body:GetDescendants() do
				if child:IsA("TextButton") and child.Visible == true then
					bodyButtons += 1
					t:isTrue(
						child.Size.X.Offset >= 44 and child.Size.Y.Offset >= 44,
						profile.id .. " button " .. child.Name
					)
				end
			end
			t:isTrue(bodyButtons > 0)
			h.host:pressKey("Tab")
			assertNoRuntimeErrors(t, h)
		end
	end)

	t:test("real expedition updates HUD and opens the loot summary automatically on return", function()
		local s = boot()
		local h, manager, ctx = s.h, s.booted.manager, s.ctx
		local alice = s.alice
		local loc = s.booted.loc
		local board = h.station:FindFirstChild("DepartureBoard")
		h:moveNear(alice, board)

		-- Track a quest: HUD shows it and clicking it opens the quests screen.
		s.booted.state:setTrackedQuest("foret_1_bienvenue")
		h.host:step(0.05)
		t:equal(profileUi(s).trackedQuestId, "foret_1_bienvenue")
		local hudGui = s.playerGui:FindFirstChild("BlockExpressHud")
		t:equal(
			hudGui:FindFirstChild("TrackedQuestButton"):FindFirstChild("TrackedQuestName").Text,
			"Bienvenue à bord"
		)
		t:equal(hudGui:FindFirstChild("TrackedQuestButton"):FindFirstChild("TrackedQuestProgress").Text, "0/1")
		-- HUD quick buttons are tactile shortcuts.
		click(hudGui:FindFirstChild("TrackedQuestButton"))
		t:equal(manager:current(), "quests")
		ctx.closeAll()
		click(hudGui:FindFirstChild("HudMenuButton"))
		t:equal(manager:current(), "menu")
		ctx.closeAll()
		click(hudGui:FindFirstChild("QuickTool"))
		t:equal(manager:current(), "upgrades")
		ctx.closeAll()
		t:isNil(manager:current())

		-- Launch the convoy from the departure board.
		ctx.openScreen("departure")
		local departure = ctx.ownScreens.departure
		local body = bodyOf(departure)
		t:equal(departure.panel:FindFirstChild("Title").Text, "Tableau des départs")
		t:isTrue(string.find(findNamed(body, "DestinationLabel")[1].Text, "Forêt de Sylve", 1, true) ~= nil)
		t:equal(findNamed(body, "PhaseStatus")[1].Text, loc:t("departure.phaseStation"))
		t:equal(body:FindFirstChild("JoinButton"):GetAttribute("Disabled"), true)
		t:isTrue(string.find(findNamed(body, "MembersLabel")[1].Text, "Aucun", 1, true) ~= nil)
		click(body:FindFirstChild("LaunchButton"))
		h.host:step(0.05)
		t:equal(h:phase(), "Boarding")
		t:equal(manager._departed, true)
		-- Boarding countdown is live on the departure board and HUD.
		body = bodyOf(departure)
		t:isTrue(
			string.find(findNamed(body, "PhaseStatus")[1].Text, "Embarquement", 1, true) ~= nil,
			findNamed(body, "PhaseStatus")[1].Text
		)
		t:equal(body:FindFirstChild("LaunchButton"):GetAttribute("Disabled"), true)
		t:isTrue(
			string.find(findNamed(body, "MembersLabel")[1].Text, "Alice", 1, true) ~= nil,
			findNamed(body, "MembersLabel")[1].Text
		)
		t:isTrue(h:attribute("ConvoyMemberList") ~= nil)
		h.host:step(0.2)
		t:isTrue(
			string.find(findDescendant(hudGui, "PhaseTitle").Text, "Embarquement", 1, true) ~= nil,
			findDescendant(hudGui, "PhaseTitle").Text
		)
		t:isTrue(string.find(findDescendant(hudGui, "BiomeLabel").Text, "Forêt de Sylve", 1, true) ~= nil)
		-- The server snapshot convoy keeps the board and HUD in sync.
		t:equal(s.booted.state.snapshot.convoy.phase, "Boarding")

		-- Travel then Exploring.
		h:advanceUntilPhase("Travel", 35)
		h.host:step(0.05)
		t:isTrue(
			string.find(findDescendant(hudGui, "PhaseTitle").Text, "Forêt de Sylve", 1, true) ~= nil,
			findDescendant(hudGui, "PhaseTitle").Text
		)
		h:advanceUntilPhase("Exploring", 20)
		h.host:step(0.05)
		local exploringTitle = findDescendant(hudGui, "PhaseTitle").Text
		t:isTrue(string.find(exploringTitle, loc:t("biome.Foret"), 1, true) ~= nil, exploringTitle)

		-- Harvest one resource node and the chest: the baseline diff will detect the loot.
		local node = h.island:FindFirstChild("Node_BoisDeSylve")
		h:moveNear(alice, node)
		h:advance(0.3)
		for _ = 1, 3 do
			h:trigger(h:prompt(node), alice)
			h:wait(0.25)
		end
		local chest = h.island:FindFirstChild("Chest")
		h:moveNear(alice, chest)
		h:advance(0.3)
		h:trigger(h:prompt(chest), alice)
		h:advance(0.3)
		local profile = profileOf(s)
		t:isTrue((profile.resources.BoisDeSylve or 0) >= 3, "harbest stored in profile")

		-- Return to the station: Returning then Station; loot screen opens by itself.
		ctx.closeAll()
		local returnBoard = h.island:FindFirstChild("ReturnBoard")
		h:moveNear(alice, returnBoard)
		h:advance(0.3)
		h:trigger(h:prompt(returnBoard), alice)
		t:equal(h:phase(), "Returning")
		h.host:step(0.05)
		t:isTrue(
			string.find(findDescendant(hudGui, "PhaseTitle").Text, "Retour", 1, true) ~= nil,
			findDescendant(hudGui, "PhaseTitle").Text
		)
		h:advanceUntilPhase("Station", 20)
		h.host:step(0.1)
		t:equal(h:phase(), "Station")
		t:equal(manager:current(), "loot")
		local loot = ctx.ownScreens.loot
		t:isTrue(loot.panel.Visible == true)
		t:equal(loot.panel:FindFirstChild("Title").Text, "Butin de l'expédition")
		local summary = manager:lastLoot()
		t:isTrue(summary ~= nil and summary.hasLoot == true)
		t:isTrue(#summary.resources >= 1)
		local foundWood = false
		for _, entry in summary.resources do
			if entry.id == "BoisDeSylve" and entry.amount >= 3 then
				foundWood = true
			end
		end
		t:isTrue(foundWood, "Bois de Sylve gained in loot summary")
		local lootBody = bodyOf(loot)
		t:isTrue(findNamed(lootBody, "ResourcesTitle")[1] ~= nil)
		t:isTrue(findNamed(lootBody, "Name")[1] ~= nil)
		t:isTrue(string.find(findNamed(lootBody, "Name")[1].Text, "Bois de Sylve", 1, true) ~= nil)
		t:isTrue(lootBody:FindFirstChild("XpLabel") ~= nil)
		t:isTrue(lootBody:FindFirstChild("StatsLabel") ~= nil)
		-- Continue closes the summary, restores focus and the HUD returns to the station.
		local continue = lootBody:FindFirstChild("ContinueButton")
		t:isTrue(continue ~= nil and continue.Size.Y.Offset >= 44)
		click(continue)
		t:isNil(manager:current())
		t:isTrue(h.host.guiService.SelectedObject == navButton(s, "inventory"))
		h.host:step(0.05)
		t:equal(findDescendant(hudGui, "PhaseTitle").Text, "Gare de départ")
		t:isTrue(
			string.find(hudGui:FindFirstChild("CargoBar"):FindFirstChild("BarLabel").Text, "3", 1, true) ~= nil,
			"HUD cargo updated"
		)
		-- Quest 1 can now be claimed in the legacy quest screen (tactile via nav Quests).
		click(navButton(s, "quests"))
		t:equal(manager:current(), "quests")
		t:isTrue(s.playerGui:FindFirstChild("BlockExpressQuestScreen"):FindFirstChild("Panel").Visible == true)
		assertNoRuntimeErrors(t, h)
	end)
end
