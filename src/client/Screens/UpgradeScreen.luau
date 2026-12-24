--!strict
-- UpgradeScreen — Atelier & Améliorations panel (phase 6): 4 tabs.
--   * Atelier: 20 recipes (wagons, tools, billets, appâts, décorations), 4 cards per page.
--   * Améliorations: 14 locomotive/wagon/tool upgrades, 4 cards per page.
--   * Voyages: 4 biome unlocks (Noyau + Billet, billet consumed, Noyau kept).
--   * Jardin: 6 plots (4/5/6 owned), seed selector, plant at station, harvest after the next
--     expedition, all synced from GardenSync.
-- Button "Atelier" 132 × 46 px at (0, 296, 1, -16), shortcut U on PC. Server CraftingService and
-- GardenService are authoritative (CraftSync / GardenSync pushed after every request).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

export type Screen = {
	start: (self: Screen) -> (),
	stop: (self: Screen) -> (),
	toggle: (self: Screen) -> (),
	setOpen: (self: Screen, open: boolean) -> (),
	isOpen: (self: Screen) -> boolean,
	refresh: (self: Screen) -> (),
	getPayload: (self: Screen) -> any,
	getGarden: (self: Screen) -> any,
	setTab: (self: Screen, tab: string) -> (),
	getActiveTab: (self: Screen) -> string,
	getPage: (self: Screen) -> number,
	nextPage: (self: Screen) -> (),
	prevPage: (self: Screen) -> (),
}

local UpgradeScreen = {}

local INK = Color3.fromRGB(38, 42, 54)
local CREAM = Color3.fromRGB(248, 240, 224)
local CORAL = Color3.fromRGB(232, 106, 74)
local GOLD = Color3.fromRGB(214, 170, 72)
local GAIN = Color3.fromRGB(46, 122, 84)
local MUTED = Color3.fromRGB(120, 112, 100)
local ROW_BG = Color3.fromRGB(255, 250, 238)
local OFF = Color3.fromRGB(186, 178, 162)

local ROW_COUNT = 4
local PLOT_COUNT = 6
local TAB_IDS = { "atelier", "upgrades", "voyages", "jardin" }
local TAB_LABELS = {
	atelier = "Atelier",
	upgrades = "Améliorations",
	voyages = "Voyages",
	jardin = "Jardin",
}
local TAB_NAMES = {
	atelier = "TabAtelier",
	upgrades = "TabUpgrades",
	voyages = "TabVoyages",
	jardin = "TabJardin",
}

local function addCorner(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function addStroke(parent: Instance, color: Color3, thickness: number)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = parent
end

local function newLabel(
	name: string,
	parent: Instance,
	position: UDim2,
	size: UDim2,
	font: Enum.Font,
	textSize: number,
	color: Color3
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = position
	label.Size = size
	label.Font = font
	label.TextSize = textSize
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.RichText = false
	label.Text = ""
	label.Parent = parent
	return label
end

local function newButton(
	name: string,
	parent: Instance,
	position: UDim2,
	size: UDim2,
	text: string,
	textSize: number
): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Position = position
	button.Size = size
	button.BackgroundColor3 = INK
	button.BorderSizePixel = 0
	button.AutoButtonColor = true
	button.Text = text
	button.TextColor3 = CREAM
	button.Font = Enum.Font.GothamBold
	button.TextSize = textSize
	button.Parent = parent
	addCorner(button, 8)
	addStroke(button, GOLD, 2)
	return button
end

local function statBar(value: any, fallback: string): string
	if type(value) ~= "table" then
		return fallback
	end
	local rankLabel = if type(value.rankLabel) == "string" then value.rankLabel else "Rang 1"
	local xpInto = tonumber(value.xpIntoRank) or 0
	local xpNext = tonumber(value.xpForNext) or 0
	if value.maxed == true or xpNext <= 0 then
		return string.format("%s · rang max", rankLabel)
	end
	return string.format("%s · %d/%d XP", rankLabel, math.floor(xpInto), math.floor(xpNext))
end

local function ingredientsText(entry: any): string
	local parts: { string } = {}
	if type(entry.ingredients) == "table" then
		for _, ingredient in entry.ingredients do
			local mark = if ingredient.ok == true then "✓" else "✗"
			table.insert(
				parts,
				string.format(
					"%s %s %d/%d",
					mark,
					tostring(ingredient.label or ingredient.id),
					ingredient.have or 0,
					ingredient.need or 0
				)
			)
		end
	end
	return table.concat(parts, " · ")
end

function UpgradeScreen.new(audio: any?): Screen
	local player = Players.LocalPlayer
	if player == nil then
		error("UpgradeScreen requires Players.LocalPlayer", 2)
	end
	local playerGui = player:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("BlockExpressUpgradeScreen")
	if existing ~= nil then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "BlockExpressUpgradeScreen"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 17
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	local toggleButton = Instance.new("TextButton")
	toggleButton.Name = "ToggleButton"
	toggleButton.AnchorPoint = Vector2.new(0, 1)
	toggleButton.Position = UDim2.new(0, 296, 1, -16)
	toggleButton.Size = UDim2.fromOffset(132, 46)
	toggleButton.BackgroundColor3 = INK
	toggleButton.BorderSizePixel = 0
	toggleButton.AutoButtonColor = true
	toggleButton.Text = "Atelier"
	toggleButton.TextColor3 = CREAM
	toggleButton.Font = Enum.Font.GothamBold
	toggleButton.TextSize = 18
	toggleButton.Parent = screenGui
	addCorner(toggleButton, 12)
	addStroke(toggleButton, GOLD, 2)

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(1, 0.5)
	panel.Position = UDim2.new(1, -18, 0.5, 0)
	panel.Size = UDim2.fromOffset(380, 516)
	panel.BackgroundColor3 = CREAM
	panel.BackgroundTransparency = 0.04
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.Parent = screenGui
	addCorner(panel, 12)
	addStroke(panel, INK, 3)

	local title =
		newLabel("Title", panel, UDim2.fromOffset(24, 8), UDim2.new(1, -40, 0, 28), Enum.Font.GothamBold, 22, CORAL)
	title.Text = "Atelier & Améliorations"

	local rankLabel =
		newLabel("Rank", panel, UDim2.fromOffset(24, 36), UDim2.new(1, -40, 0, 18), Enum.Font.GothamBold, 13, INK)
	rankLabel.Text = "Rang 1 · 0/100 XP"

	local statusLabel =
		newLabel("Status", panel, UDim2.fromOffset(24, 54), UDim2.new(1, -40, 0, 18), Enum.Font.Gotham, 12, MUTED)
	statusLabel.Text = "À quai — fabrication disponible."

	type TabButton = { id: string, button: TextButton }
	local tabButtons: { [string]: TabButton } = {}
	local extraConnections: { RBXScriptConnection } = {}
	local seedIndex = 1
	local requestCounter = 0
	local currentSeed: () -> any
	local nextRequestId: () -> string
	nextRequestId = function(): string
		requestCounter += 1
		return string.format("req_%d_%d", requestCounter, math.floor(os.clock() * 1000) % 100000)
	end
	for index, tabId in TAB_IDS do
		local button = Instance.new("TextButton")
		button.Name = TAB_NAMES[tabId]
		button.Position = UDim2.fromOffset(12 + (index - 1) * 88, 78)
		button.Size = UDim2.fromOffset(84, 30)
		button.BackgroundColor3 = INK
		button.BorderSizePixel = 0
		button.AutoButtonColor = true
		button.Text = TAB_LABELS[tabId]
		button.TextColor3 = CREAM
		button.Font = Enum.Font.GothamBold
		button.TextSize = 11
		button.Parent = panel
		addCorner(button, 8)
		addStroke(button, INK, 2)
		tabButtons[tabId] = { id = tabId, button = button }
	end

	-- Recipe cards (Atelier & Améliorations tabs).
	type RecipeRow = {
		frame: Frame,
		name: TextLabel,
		desc: TextLabel,
		ingredients: TextLabel,
		status: TextLabel,
		button: TextButton,
		recipeId: string?,
		canCraft: boolean,
	}
	local recipeRows: { RecipeRow } = {}
	for index = 1, ROW_COUNT do
		local frame = Instance.new("Frame")
		frame.Name = "RecipeRow_" .. index
		frame.Position = UDim2.fromOffset(12, 114 + (index - 1) * 82)
		frame.Size = UDim2.fromOffset(356, 78)
		frame.BackgroundColor3 = ROW_BG
		frame.BackgroundTransparency = 0.02
		frame.BorderSizePixel = 0
		frame.Visible = false
		frame.Parent = panel
		addCorner(frame, 8)
		addStroke(frame, INK, 1)

		local nameLabel = newLabel(
			"RecipeName",
			frame,
			UDim2.fromOffset(10, 4),
			UDim2.fromOffset(232, 18),
			Enum.Font.GothamBold,
			14,
			INK
		)
		local descLabel = newLabel(
			"RecipeDesc",
			frame,
			UDim2.fromOffset(10, 21),
			UDim2.fromOffset(336, 15),
			Enum.Font.Gotham,
			10,
			MUTED
		)
		local ingredientsLabel = newLabel(
			"RecipeIngredients",
			frame,
			UDim2.fromOffset(10, 36),
			UDim2.fromOffset(336, 16),
			Enum.Font.Gotham,
			10,
			INK
		)
		local recipeStatus = newLabel(
			"RecipeStatus",
			frame,
			UDim2.fromOffset(10, 54),
			UDim2.fromOffset(238, 18),
			Enum.Font.Gotham,
			10,
			CORAL
		)
		local craftButton = Instance.new("TextButton")
		craftButton.Name = "CraftButton"
		craftButton.Position = UDim2.fromOffset(252, 26)
		craftButton.Size = UDim2.fromOffset(96, 44)
		craftButton.BackgroundColor3 = GOLD
		craftButton.BorderSizePixel = 0
		craftButton.AutoButtonColor = true
		craftButton.Text = "Fabriquer"
		craftButton.TextColor3 = INK
		craftButton.Font = Enum.Font.GothamBold
		craftButton.TextSize = 13
		craftButton.Parent = frame
		addCorner(craftButton, 10)
		addStroke(craftButton, INK, 2)

		local row: RecipeRow = {
			frame = frame,
			name = nameLabel,
			desc = descLabel,
			ingredients = ingredientsLabel,
			status = recipeStatus,
			button = craftButton,
			recipeId = nil,
			canCraft = false,
		}
		table.insert(recipeRows, row)
		craftButton.Activated:Connect(function()
			if not row.canCraft or row.recipeId == nil then
				return
			end
			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			local craftEvent = if remotes ~= nil then remotes:FindFirstChild("CraftRequest") else nil
			if audio ~= nil then
				audio:playCue("ui_click")
			end
			if craftEvent ~= nil and craftEvent:IsA("RemoteEvent") then
				row.canCraft = false
				craftEvent:FireServer(row.recipeId, nextRequestId())
			end
		end)
	end

	-- Voyage cards (Voyages tab).
	type VoyageRow = {
		frame: Frame,
		name: TextLabel,
		core: TextLabel,
		ticket: TextLabel,
		status: TextLabel,
		button: TextButton,
		biomeId: string?,
		canUnlock: boolean,
	}
	local voyageRows: { VoyageRow } = {}
	for index = 1, ROW_COUNT do
		local frame = Instance.new("Frame")
		frame.Name = "VoyageRow_" .. index
		frame.Position = UDim2.fromOffset(12, 114 + (index - 1) * 82)
		frame.Size = UDim2.fromOffset(356, 78)
		frame.BackgroundColor3 = ROW_BG
		frame.BackgroundTransparency = 0.02
		frame.BorderSizePixel = 0
		frame.Visible = false
		frame.Parent = panel
		addCorner(frame, 8)
		addStroke(frame, INK, 1)

		local nameLabel = newLabel(
			"VoyageName",
			frame,
			UDim2.fromOffset(10, 5),
			UDim2.fromOffset(232, 20),
			Enum.Font.GothamBold,
			15,
			INK
		)
		local coreLabel = newLabel(
			"VoyageCore",
			frame,
			UDim2.fromOffset(10, 26),
			UDim2.fromOffset(238, 16),
			Enum.Font.Gotham,
			11,
			INK
		)
		local ticketLabel = newLabel(
			"VoyageTicket",
			frame,
			UDim2.fromOffset(10, 42),
			UDim2.fromOffset(238, 16),
			Enum.Font.Gotham,
			11,
			INK
		)
		local voyageStatus = newLabel(
			"VoyageStatus",
			frame,
			UDim2.fromOffset(10, 58),
			UDim2.fromOffset(238, 16),
			Enum.Font.Gotham,
			10,
			CORAL
		)
		local unlockButton = Instance.new("TextButton")
		unlockButton.Name = "UnlockButton"
		unlockButton.Position = UDim2.fromOffset(252, 26)
		unlockButton.Size = UDim2.fromOffset(96, 44)
		unlockButton.BackgroundColor3 = GOLD
		unlockButton.BorderSizePixel = 0
		unlockButton.AutoButtonColor = true
		unlockButton.Text = "Débloquer"
		unlockButton.TextColor3 = INK
		unlockButton.Font = Enum.Font.GothamBold
		unlockButton.TextSize = 13
		unlockButton.Parent = frame
		addCorner(unlockButton, 10)
		addStroke(unlockButton, INK, 2)

		local row: VoyageRow = {
			frame = frame,
			name = nameLabel,
			core = coreLabel,
			ticket = ticketLabel,
			status = voyageStatus,
			button = unlockButton,
			biomeId = nil,
			canUnlock = false,
		}
		table.insert(voyageRows, row)
		unlockButton.Activated:Connect(function()
			if not row.canUnlock or row.biomeId == nil then
				return
			end
			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			local unlockEvent = if remotes ~= nil then remotes:FindFirstChild("UnlockRequest") else nil
			if audio ~= nil then
				audio:playCue("ui_click")
			end
			if unlockEvent ~= nil and unlockEvent:IsA("RemoteEvent") then
				row.canUnlock = false
				unlockEvent:FireServer(row.biomeId)
			end
		end)
	end

	-- Garden rows (Jardin tab).
	type PlotRow = {
		frame: Frame,
		label: TextLabel,
		button: TextButton,
		index: number,
		status: string,
		canPlant: boolean,
		canHarvest: boolean,
	}
	local plotRows: { PlotRow } = {}
	for index = 1, PLOT_COUNT do
		local frame = Instance.new("Frame")
		frame.Name = "GardenRow_" .. index
		frame.Position = UDim2.fromOffset(12, 114 + (index - 1) * 50)
		frame.Size = UDim2.fromOffset(356, 46)
		frame.BackgroundColor3 = ROW_BG
		frame.BackgroundTransparency = 0.02
		frame.BorderSizePixel = 0
		frame.Visible = false
		frame.Parent = panel
		addCorner(frame, 8)
		addStroke(frame, INK, 1)
		local plotLabel = newLabel(
			"PlotLabel",
			frame,
			UDim2.fromOffset(10, 4),
			UDim2.fromOffset(236, 38),
			Enum.Font.GothamBold,
			12,
			INK
		)
		plotLabel.TextYAlignment = Enum.TextYAlignment.Center
		local action = Instance.new("TextButton")
		action.Name = "PlotAction"
		action.Position = UDim2.fromOffset(252, 1)
		action.Size = UDim2.fromOffset(96, 44)
		action.BackgroundColor3 = GOLD
		action.BorderSizePixel = 0
		action.AutoButtonColor = true
		action.Text = "Planter"
		action.TextColor3 = INK
		action.Font = Enum.Font.GothamBold
		action.TextSize = 13
		action.Parent = frame
		addCorner(action, 10)
		addStroke(action, INK, 2)
		local row: PlotRow = {
			frame = frame,
			label = plotLabel,
			button = action,
			index = index,
			status = "locked",
			canPlant = false,
			canHarvest = false,
		}
		table.insert(plotRows, row)
		action.Activated:Connect(function()
			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			if remotes == nil then
				return
			end
			if audio ~= nil then
				audio:playCue("ui_click")
			end
			if row.status == "ready" and row.canHarvest then
				local harvestEvent = remotes:FindFirstChild("GardenHarvest")
				if harvestEvent ~= nil and harvestEvent:IsA("RemoteEvent") then
					row.canHarvest = false
					harvestEvent:FireServer(row.index)
				end
			elseif row.status == "empty" and row.canPlant then
				local seed = currentSeed()
				local plantEvent = remotes:FindFirstChild("GardenPlant")
				if seed ~= nil and plantEvent ~= nil and plantEvent:IsA("RemoteEvent") then
					row.canPlant = false
					plantEvent:FireServer(row.index, seed.id)
				end
			end
		end)
	end

	local prevSeed = newButton("PrevSeed", panel, UDim2.fromOffset(12, 456), UDim2.fromOffset(80, 40), "‹ Graine", 11)
	local seedLabel = newLabel(
		"SeedLabel",
		panel,
		UDim2.fromOffset(96, 456),
		UDim2.fromOffset(188, 40),
		Enum.Font.GothamBold,
		12,
		INK
	)
	seedLabel.TextXAlignment = Enum.TextXAlignment.Center
	seedLabel.TextYAlignment = Enum.TextYAlignment.Center
	seedLabel.Text = "Aucune graine"
	local nextSeed =
		newButton("NextSeed", panel, UDim2.fromOffset(288, 456), UDim2.fromOffset(80, 40), "Graine ›", 11)

	local prevButton =
		newButton("PrevPage", panel, UDim2.fromOffset(12, 456), UDim2.fromOffset(90, 40), "‹ Préc.", 13)
	local pageLabel = newLabel(
		"PageLabel",
		panel,
		UDim2.fromOffset(102, 456),
		UDim2.fromOffset(176, 40),
		Enum.Font.GothamBold,
		13,
		INK
	)
	pageLabel.TextXAlignment = Enum.TextXAlignment.Center
	pageLabel.TextYAlignment = Enum.TextYAlignment.Center
	pageLabel.Text = "Page 1/1"
	local nextButton =
		newButton("NextPage", panel, UDim2.fromOffset(278, 456), UDim2.fromOffset(90, 40), "Suiv. ›", 13)

	local connection: RBXScriptConnection? = nil
	local inputConnection: RBXScriptConnection? = nil
	local buttonConnection: RBXScriptConnection? = nil
	local craftSyncConnection: RBXScriptConnection? = nil
	local gardenSyncConnection: RBXScriptConnection? = nil
	local rawPayload: any = nil
	local rawGarden: any = nil
	local activeTab = "atelier"
	local page = 1

	local function requestSync()
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		if remotes == nil then
			return
		end
		local refreshEvent = remotes:FindFirstChild("CraftRefresh")
		if refreshEvent ~= nil and refreshEvent:IsA("RemoteEvent") then
			refreshEvent:FireServer()
		end
		local gardenRequest = remotes:FindFirstChild("GardenRequest")
		if gardenRequest ~= nil and gardenRequest:IsA("RemoteEvent") then
			gardenRequest:FireServer()
		end
	end

	local function tabList(): { any }
		if activeTab == "voyages" then
			return if type(rawPayload) == "table" and type(rawPayload.unlocks) == "table"
				then rawPayload.unlocks
				else {}
		end
		if type(rawPayload) ~= "table" or type(rawPayload.recipes) ~= "table" then
			return {}
		end
		local list: { any } = {}
		for _, entry in rawPayload.recipes do
			if entry.tab == activeTab then
				table.insert(list, entry)
			end
		end
		return list
	end

	local refresh: () -> ()

	local function renderGarden()
		local garden = rawGarden
		local seeds = if type(garden) == "table" and type(garden.seeds) == "table" then garden.seeds else {}
		if #seeds == 0 then
			seedIndex = 1
		else
			seedIndex = math.clamp(seedIndex, 1, #seeds)
		end
		local selected = seeds[seedIndex]
		if selected ~= nil then
			seedLabel.Text =
				string.format("%s ×%d", tostring(selected.name or selected.id), tonumber(selected.count) or 0)
		else
			seedLabel.Text = "Aucune graine"
		end
		prevSeed.Visible = #seeds > 1
		nextSeed.Visible = #seeds > 1
		local atStation = type(garden) == "table" and garden.atStation == true
		local statusPrefix = if atStation
			then "Jardin — à quai : plantez ou récoltez."
			else "Jardin — en voyage : récolte à quai uniquement."
		if type(garden) == "table" and garden.hasWagon ~= true then
			statusPrefix = "Aucun Wagon Jardin (voir l'onglet Atelier)."
		end
		statusLabel.Text = statusPrefix
		local plots = if type(garden) == "table" and type(garden.plots) == "table" then garden.plots else {}
		for index, row in plotRows do
			local plot = plots[index]
			row.frame.Visible = true
			if type(plot) ~= "table" then
				row.label.Text = string.format("Parcelle %d — verrouillée", index)
				row.button.Text = "Verrouillée"
				row.button.BackgroundColor3 = OFF
				row.status = "locked"
				row.canPlant = false
				row.canHarvest = false
			else
				row.status = tostring(plot.status or "locked")
				row.canPlant = plot.canPlant == true
				row.canHarvest = plot.canHarvest == true
				row.label.Text = tostring(plot.label or string.format("Parcelle %d", index))
				if plot.status == "ready" then
					row.button.Text = if row.canHarvest then "Récolter" else "À quai"
					row.button.BackgroundColor3 = if row.canHarvest then GOLD else OFF
				elseif plot.status == "empty" then
					row.button.Text = if selected ~= nil then "Planter" else "Vide"
					row.button.BackgroundColor3 = if row.canPlant and selected ~= nil then GOLD else OFF
				elseif plot.status == "growing" then
					row.button.Text = "En pousse"
					row.button.BackgroundColor3 = OFF
				else
					row.button.Text = "Verrouillée"
					row.button.BackgroundColor3 = OFF
				end
			end
		end
	end

	local function renderRecipes()
		local list = tabList()
		local pages = math.max(1, math.ceil(#list / ROW_COUNT))
		page = math.clamp(page, 1, pages)
		prevButton.Visible = true
		nextButton.Visible = true
		pageLabel.Visible = true
		pageLabel.Text = string.format("Page %d/%d", page, pages)
		local busy = type(rawPayload) == "table" and rawPayload.busy == true
		local pendingRecipe = if busy and type(rawPayload.pending) == "table" then rawPayload.pending.recipeId else nil
		local atStation = type(rawPayload) ~= "table" or rawPayload.stationOpen ~= false
		statusLabel.Text = if atStation
			then (if busy then "Fabrication en cours…" else "À quai — fabrication disponible.")
			else "En voyage — fabrication et déblocages à quai uniquement."
		for index, row in recipeRows do
			local entry = list[(page - 1) * ROW_COUNT + index]
			if entry == nil then
				row.frame.Visible = false
				row.recipeId = nil
				row.canCraft = false
			else
				row.frame.Visible = true
				row.recipeId = tostring(entry.id)
				local isPending = pendingRecipe == entry.id
				row.canCraft = entry.ok == true and not busy
				row.name.Text = tostring(entry.name or entry.id)
				row.desc.Text = tostring(entry.description or "")
				row.ingredients.Text = ingredientsText(entry)
				if isPending then
					row.status.Text = "Fabrication en cours (3 s)…"
				elseif entry.owned == true then
					row.status.Text = "Déjà possédé"
				elseif entry.ok == true then
					row.status.Text = tostring(entry.requiresText or "")
				else
					row.status.Text = tostring(entry.reasonText or "Indisponible")
				end
				row.status.TextColor3 = if entry.ok == true then GAIN else CORAL
				row.button.Text = if isPending
					then "En cours…"
					elseif entry.owned == true then "Possédé"
					elseif busy then "Occupé"
					else tostring(entry.buttonText or "Fabriquer")
				row.button.BackgroundColor3 = if row.canCraft then GOLD else OFF
			end
		end
	end

	local function renderVoyages()
		local list = tabList()
		prevButton.Visible = false
		nextButton.Visible = false
		pageLabel.Visible = false
		local atStation = type(rawPayload) ~= "table" or rawPayload.stationOpen ~= false
		statusLabel.Text = if atStation
			then "Voyages — Noyau conservé, Billet consommé au déblocage."
			else "En voyage — déblocages à quai uniquement."
		for index, row in voyageRows do
			local entry = list[index]
			if entry == nil then
				row.frame.Visible = false
				row.biomeId = nil
				row.canUnlock = false
			else
				row.frame.Visible = true
				row.biomeId = tostring(entry.id)
				row.canUnlock = entry.canUnlock == true
					and not (type(rawPayload) == "table" and rawPayload.stationOpen == false)
				row.name.Text = tostring(entry.name or entry.id)
				row.core.Text = string.format(
					"%s %s %s",
					tostring(entry.coreName or entry.coreId),
					if entry.coreOwned == true then "✓" else "✗",
					if entry.coreOwned == true then "(possédé)" else "(requis)"
				)
				row.ticket.Text = string.format(
					"%s %s %s",
					tostring(entry.ticketName or entry.ticketId),
					if entry.ticketOwned == true then "✓" else "✗",
					if entry.ticketOwned == true then "(prêt)" else "(à fabriquer)"
				)
				row.status.Text = tostring(entry.reasonText or "")
				row.status.TextColor3 = if entry.unlocked == true then GAIN else CORAL
				row.button.Text = tostring(entry.buttonText or "Débloquer")
				row.button.BackgroundColor3 = if row.canUnlock then GOLD else OFF
			end
		end
	end

	refresh = function()
		if type(rawPayload) == "table" then
			rankLabel.Text = statBar(rawPayload.progression, "Rang 1")
		end
		for _, tabId in TAB_IDS do
			local info = tabButtons[tabId]
			if info ~= nil then
				info.button.BackgroundColor3 = if tabId == activeTab then CORAL else INK
				info.button.TextColor3 = CREAM
			end
		end
		for _, row in recipeRows do
			row.frame.Visible = false
		end
		for _, row in voyageRows do
			row.frame.Visible = false
		end
		for _, row in plotRows do
			row.frame.Visible = false
		end
		if activeTab == "jardin" then
			prevButton.Visible = false
			nextButton.Visible = false
			pageLabel.Visible = false
			renderGarden()
		elseif activeTab == "voyages" then
			prevSeed.Visible = false
			nextSeed.Visible = false
			seedLabel.Visible = false
			renderVoyages()
		else
			prevSeed.Visible = false
			nextSeed.Visible = false
			seedLabel.Visible = false
			renderRecipes()
		end
		if activeTab == "jardin" then
			-- seed controls are only shown on the Jardin tab (visibility set in renderGarden).
			local seeds = if type(rawGarden) == "table" and type(rawGarden.seeds) == "table"
				then rawGarden.seeds
				else {}
			prevSeed.Visible = #seeds > 1
			nextSeed.Visible = #seeds > 1
			seedLabel.Visible = true
		end
	end

	currentSeed = function(): any
		local seeds = if type(rawGarden) == "table" and type(rawGarden.seeds) == "table" then rawGarden.seeds else {}
		return seeds[seedIndex]
	end

	local function setOpen(open: boolean)
		panel.Visible = open == true
		if panel.Visible then
			if audio ~= nil then
				audio:playCue("ui_open")
			end
			refresh()
			requestSync()
		end
	end

	local function toggle()
		setOpen(not panel.Visible)
	end

	for _, tabId in TAB_IDS do
		local activated = tabButtons[tabId].button.Activated:Connect(function()
			activeTab = tabId
			page = 1
			if audio ~= nil then
				audio:playCue("ui_click")
			end
			if tabId == "jardin" then
				local remotes = ReplicatedStorage:FindFirstChild("Remotes")
				local gardenRequest = if remotes ~= nil then remotes:FindFirstChild("GardenRequest") else nil
				if gardenRequest ~= nil and gardenRequest:IsA("RemoteEvent") then
					gardenRequest:FireServer()
				end
			end
			refresh()
		end)
		table.insert(extraConnections, activated)
	end
	table.insert(
		extraConnections,
		prevButton.Activated:Connect(function()
			if page > 1 then
				page -= 1
				if audio ~= nil then
					audio:playCue("ui_click")
				end
				refresh()
			end
		end)
	)
	table.insert(
		extraConnections,
		nextButton.Activated:Connect(function()
			local pages = math.max(1, math.ceil(#tabList() / ROW_COUNT))
			if page < pages then
				page += 1
				if audio ~= nil then
					audio:playCue("ui_click")
				end
				refresh()
			end
		end)
	)
	table.insert(
		extraConnections,
		prevSeed.Activated:Connect(function()
			local seeds = if type(rawGarden) == "table" and type(rawGarden.seeds) == "table"
				then rawGarden.seeds
				else {}
			if #seeds > 1 then
				seedIndex = ((seedIndex - 2) % #seeds) + 1
				if audio ~= nil then
					audio:playCue("ui_click")
				end
				refresh()
			end
		end)
	)
	table.insert(
		extraConnections,
		nextSeed.Activated:Connect(function()
			local seeds = if type(rawGarden) == "table" and type(rawGarden.seeds) == "table"
				then rawGarden.seeds
				else {}
			if #seeds > 1 then
				seedIndex = (seedIndex % #seeds) + 1
				if audio ~= nil then
					audio:playCue("ui_click")
				end
				refresh()
			end
		end)
	)

	local api: Screen = {
		start = function(_self: Screen)
			if connection ~= nil then
				return
			end
			refresh()
			buttonConnection = toggleButton.Activated:Connect(toggle)
			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			if remotes ~= nil then
				local craftSync = remotes:FindFirstChild("CraftSync")
				if craftSync ~= nil and craftSync:IsA("RemoteEvent") then
					craftSyncConnection = craftSync.OnClientEvent:Connect(function(payload: any)
						rawPayload = payload
						refresh()
					end)
				end
				local gardenSync = remotes:FindFirstChild("GardenSync")
				if gardenSync ~= nil and gardenSync:IsA("RemoteEvent") then
					gardenSyncConnection = gardenSync.OnClientEvent:Connect(function(payload: any)
						rawGarden = payload
						if activeTab == "jardin" then
							refresh()
						end
					end)
				end
			end
			requestSync()
			pcall(function()
				local UserInputService = game:GetService("UserInputService")
				inputConnection = UserInputService.InputBegan:Connect(function(input: any, processed: boolean)
					if not processed and input ~= nil and input.KeyCode == Enum.KeyCode.U then
						toggle()
					end
				end)
			end)
		end,

		stop = function(_self: Screen)
			if connection ~= nil then
				connection:Disconnect()
				connection = nil
			end
			if buttonConnection ~= nil then
				buttonConnection:Disconnect()
				buttonConnection = nil
			end
			if inputConnection ~= nil then
				inputConnection:Disconnect()
				inputConnection = nil
			end
			if craftSyncConnection ~= nil then
				craftSyncConnection:Disconnect()
				craftSyncConnection = nil
			end
			if gardenSyncConnection ~= nil then
				gardenSyncConnection:Disconnect()
				gardenSyncConnection = nil
			end
			for _, extra in extraConnections do
				extra:Disconnect()
			end
			table.clear(extraConnections)
			if screenGui.Parent ~= nil then
				screenGui:Destroy()
			end
		end,
		toggle = function(_self: Screen)
			toggle()
		end,
		setOpen = function(_self: Screen, open: boolean)
			setOpen(open)
		end,
		isOpen = function(_self: Screen): boolean
			return panel.Visible == true
		end,
		refresh = function(_self: Screen)
			refresh()
		end,
		getPayload = function(_self: Screen): any
			return rawPayload
		end,
		getGarden = function(_self: Screen): any
			return rawGarden
		end,
		setTab = function(_self: Screen, tab: string)
			if tabButtons[tab] ~= nil then
				activeTab = tab
				page = 1
				refresh()
			end
		end,
		getActiveTab = function(_self: Screen): string
			return activeTab
		end,
		getPage = function(_self: Screen): number
			return page
		end,
		nextPage = function(_self: Screen)
			local pages = math.max(1, math.ceil(#tabList() / ROW_COUNT))
			if page < pages then
				page += 1
				refresh()
			end
		end,
		prevPage = function(_self: Screen)
			if page > 1 then
				page -= 1
				refresh()
			end
		end,
	}

	return api
end

return UpgradeScreen
