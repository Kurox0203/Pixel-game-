--!strict
-- BestiaryScreen — dedicated Echo bestiary panel (phase 6): 10 species (5 Forêt, 5 Désert),
-- 5 rows per page, biome counters and states Inconnu / Découvert / Apprivoisé / Chroma.
-- Button "Bestiaire" 132 × 46 px at (0, 436, 1, -16), shortcut B on PC. Server CreatureService
-- pushes BestiarySync after every discovery/tame and answers BestiaryRequest.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BestiaryViewModel = require(ReplicatedStorage.Shared.Game.BestiaryViewModel)
local Theme = require(script.Parent.Parent.UI.Theme)
local LegacyChrome = require(script.Parent.Parent.UI.LegacyChrome)

export type Screen = {
	start: (self: Screen) -> (),
	stop: (self: Screen) -> (),
	toggle: (self: Screen) -> (),
	setOpen: (self: Screen, open: boolean) -> (),
	isOpen: (self: Screen) -> boolean,
	refresh: (self: Screen) -> (),
	getView: (self: Screen) -> BestiaryViewModel.View?,
	getPage: (self: Screen) -> number,
	nextPage: (self: Screen) -> (),
	prevPage: (self: Screen) -> (),
}

local BestiaryScreen = {}

local INK = Theme.rgb("ink")
local CREAM = Theme.rgb("cream")
local CORAL = Theme.rgb("coralDeep")
local GOLD = Theme.rgb("gold")
local GAIN = Theme.rgb("gain")
local CHROMA = Theme.rgb("purple")
local MUTED = Theme.rgb("muted")
local ROW_BG = Theme.rgb("surface")
local OFF = Theme.rgb("off")

local ROW_COUNT = 5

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

local function colorForState(state: string): Color3
	if state == "chroma" then
		return CHROMA
	elseif state == "tamed" then
		return GAIN
	elseif state == "discovered" then
		return GOLD
	end
	return MUTED
end

function BestiaryScreen.new(audio: any?, loc: any?): Screen
	local function t(key: string, vars: { [string]: any }?, fallback: string): string
		if loc ~= nil then
			local ok, text = pcall(loc.t, loc, key, vars)
			if ok and type(text) == "string" and text ~= key then
				return text
			end
		end
		return fallback
	end
	local translate = if loc ~= nil
		then function(key: string, vars: { [string]: any }?): string
			return loc:t(key, vars)
		end
		else nil
	local player = Players.LocalPlayer
	if player == nil then
		error("BestiaryScreen requires Players.LocalPlayer", 2)
	end
	local playerGui = player:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("BlockExpressBestiaryScreen")
	if existing ~= nil then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "BlockExpressBestiaryScreen"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 18
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	local toggleButton = Instance.new("TextButton")
	toggleButton.Name = "ToggleButton"
	toggleButton.AnchorPoint = Vector2.new(0, 1)
	toggleButton.Position = UDim2.new(0, 436, 1, -16)
	toggleButton.Size = UDim2.fromOffset(132, 46)
	toggleButton.BackgroundColor3 = INK
	toggleButton.BorderSizePixel = 0
	toggleButton.AutoButtonColor = true
	toggleButton.Text = t("nav.bestiary", nil, "Bestiaire")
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
	panel.Size = UDim2.fromOffset(380, 528)
	panel.BackgroundColor3 = CREAM
	panel.BackgroundTransparency = 0.04
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.Parent = screenGui
	addCorner(panel, 12)
	addStroke(panel, INK, 3)

	local title =
		newLabel("Title", panel, UDim2.fromOffset(24, 8), UDim2.new(1, -40, 0, 28), Enum.Font.GothamBold, 22, CORAL)
	title.Text = t("legacy.bestiary.title", nil, "Bestiaire")

	local completion =
		newLabel("Completion", panel, UDim2.fromOffset(24, 36), UDim2.new(1, -40, 0, 20), Enum.Font.GothamBold, 14, INK)
	completion.Text = t("legacy.bestiary.completion", { found = 0, total = 25 }, "0/25 espèces découvertes")

	local counts =
		newLabel("Counts", panel, UDim2.fromOffset(24, 56), UDim2.new(1, -40, 0, 16), Enum.Font.Gotham, 12, MUTED)
	counts.Text = t(
		"legacy.bestiary.counts",
		{ found = 0, total = 25, tamed = 0, chroma = 0 },
		"Découverts 0/25 · Apprivoisés 0 · Chroma 0"
	)

	local biomeLabels: { TextLabel } = {}
	local biomeDefaults = {
		{ name = "Foret", label = "Forêt de Sylve : 0/5" },
		{ name = "Desert", label = "Désert de cristal : 0/5" },
		{ name = "RoyaumeGlace", label = "Royaume glacé : 0/5" },
		{ name = "IlesCelestes", label = "Îles célestes : 0/5" },
		{ name = "MondeVolcanique", label = "Monde volcanique : 0/5" },
	}
	for index, info in biomeDefaults do
		local column = (index - 1) % 3
		local line = math.floor((index - 1) / 3)
		local label = newLabel(
			"BiomeCount_" .. index,
			panel,
			UDim2.fromOffset(24 + column * 116, 75 + line * 14),
			UDim2.fromOffset(112, 14),
			Enum.Font.Gotham,
			10,
			MUTED
		)
		label.Text = info.label
		label.TextTruncate = Enum.TextTruncate.AtEnd
		table.insert(biomeLabels, label)
	end
	type Row = {
		frame: Frame,
		name: TextLabel,
		state: TextLabel,
		meta: TextLabel,
		anecdote: TextLabel,
	}
	local rows: { Row } = {}
	for index = 1, ROW_COUNT do
		local frame = Instance.new("Frame")
		frame.Name = "SpeciesRow_" .. index
		frame.Position = UDim2.fromOffset(12, 106 + (index - 1) * 74)
		frame.Size = UDim2.fromOffset(356, 70)
		frame.BackgroundColor3 = ROW_BG
		frame.BackgroundTransparency = 0.02
		frame.BorderSizePixel = 0
		frame.Visible = false
		frame.Parent = panel
		addCorner(frame, 8)
		addStroke(frame, INK, 1)

		local nameLabel = newLabel(
			"SpeciesName",
			frame,
			UDim2.fromOffset(10, 4),
			UDim2.fromOffset(210, 20),
			Enum.Font.GothamBold,
			15,
			INK
		)
		local stateLabel = newLabel(
			"SpeciesState",
			frame,
			UDim2.fromOffset(216, 5),
			UDim2.fromOffset(130, 18),
			Enum.Font.GothamBold,
			13,
			MUTED
		)
		stateLabel.TextXAlignment = Enum.TextXAlignment.Right
		local metaLabel = newLabel(
			"SpeciesMeta",
			frame,
			UDim2.fromOffset(10, 24),
			UDim2.fromOffset(336, 16),
			Enum.Font.Gotham,
			11,
			MUTED
		)
		local anecdoteLabel = newLabel(
			"SpeciesAnecdote",
			frame,
			UDim2.fromOffset(10, 41),
			UDim2.fromOffset(336, 24),
			Enum.Font.Gotham,
			11,
			INK
		)
		table.insert(
			rows,
			{ frame = frame, name = nameLabel, state = stateLabel, meta = metaLabel, anecdote = anecdoteLabel }
		)
	end

	local prevButton = Instance.new("TextButton")
	prevButton.Name = "PrevPage"
	prevButton.Position = UDim2.fromOffset(12, 480)
	prevButton.Size = UDim2.fromOffset(90, 44)
	prevButton.BackgroundColor3 = INK
	prevButton.BorderSizePixel = 0
	prevButton.AutoButtonColor = true
	prevButton.Text = t("legacy.quests.prev", nil, "‹ Préc.")
	prevButton.TextColor3 = CREAM
	prevButton.Font = Enum.Font.GothamBold
	prevButton.TextSize = 13
	prevButton.Parent = panel
	addCorner(prevButton, 8)
	addStroke(prevButton, GOLD, 2)

	local pageLabel = newLabel(
		"PageLabel",
		panel,
		UDim2.fromOffset(102, 480),
		UDim2.fromOffset(176, 44),
		Enum.Font.GothamBold,
		13,
		INK
	)
	pageLabel.TextXAlignment = Enum.TextXAlignment.Center
	pageLabel.TextYAlignment = Enum.TextYAlignment.Center
	pageLabel.Text = t("common.page", { current = 1, total = 5 }, "Page 1/5")

	local nextButton = Instance.new("TextButton")
	nextButton.Name = "NextPage"
	nextButton.Position = UDim2.fromOffset(278, 480)
	nextButton.Size = UDim2.fromOffset(90, 44)
	nextButton.BackgroundColor3 = INK
	nextButton.BorderSizePixel = 0
	nextButton.AutoButtonColor = true
	nextButton.Text = t("legacy.quests.next", nil, "Suiv. ›")
	nextButton.TextColor3 = CREAM
	nextButton.Font = Enum.Font.GothamBold
	nextButton.TextSize = 13
	nextButton.Parent = panel
	addCorner(nextButton, 8)
	addStroke(nextButton, GOLD, 2)

	LegacyChrome.style(panel, title)
	local connection: RBXScriptConnection? = nil
	local inputConnection: RBXScriptConnection? = nil
	local buttonConnection: RBXScriptConnection? = nil
	local syncConnection: RBXScriptConnection? = nil
	local locConnection: (() -> ())? = nil
	local extraConnections: { RBXScriptConnection } = {}
	local rawPayload: any = nil
	local currentView: BestiaryViewModel.View? = nil
	local page = 1

	local function requestSync()
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		if remotes == nil then
			return
		end
		local request = remotes:FindFirstChild("BestiaryRequest")
		if request ~= nil and request:IsA("RemoteEvent") then
			request:FireServer()
		end
	end

	local function render(view: BestiaryViewModel.View)
		currentView = view
		title.Text = t("legacy.bestiary.title", nil, "Bestiaire")
		toggleButton.Text = t("nav.bestiary", nil, "Bestiaire")
		prevButton.Text = t("legacy.quests.prev", nil, "‹ Préc.")
		nextButton.Text = t("legacy.quests.next", nil, "Suiv. ›")
		completion.Text = view.completionText
		counts.Text = view.countsText
		for index, info in biomeDefaults do
			local label = biomeLabels[index]
			if view.biomeCounts[index] ~= nil then
				label.Text = view.biomeCounts[index].text
			else
				label.Text = t(
					"legacy.bestiary.biomeCount",
					{ biome = t("biome." .. info.name, nil, info.label), found = 0, total = 5 },
					info.label
				)
			end
		end
		local pages = math.max(1, math.ceil(#view.species / ROW_COUNT))
		page = math.clamp(page, 1, pages)
		pageLabel.Text = t("common.page", { current = page, total = pages }, string.format("Page %d/%d", page, pages))
		prevButton.Visible = pages > 1
		nextButton.Visible = pages > 1
		for index, row in rows do
			local species = view.species[(page - 1) * ROW_COUNT + index]
			if species == nil then
				row.frame.Visible = false
			else
				row.frame.Visible = true
				row.name.Text = species.displayName
				row.state.Text = species.stateLabel
				row.state.TextColor3 = colorForState(species.state)
				if species.hidden then
					row.meta.Text = t(
						"legacy.bestiary.hiddenMeta",
						{ biome = species.biomeName },
						string.format("%s · %s", species.biomeName, "Espèce non découverte")
					)
					row.anecdote.Text = t("legacy.bestiary.hiddenAnecdote", nil, "Explorez le biome pour l'observer.")
					row.frame.BackgroundColor3 = OFF
				else
					local chromaSuffix = if species.chroma
						then " · " .. t("legacy.bestiary.chromaTag", nil, "Chroma")
						else ""
					row.meta.Text = string.format("%s · %s%s", species.biomeName, species.rarityLabel, chromaSuffix)
					row.anecdote.Text = species.anecdote
					row.frame.BackgroundColor3 = ROW_BG
				end
			end
		end
	end

	local function refresh()
		if rawPayload == nil then
			render(BestiaryViewModel.fromPayload(nil, translate))
		else
			render(BestiaryViewModel.fromPayload(rawPayload, translate))
		end
	end

	local function setOpen(open: boolean)
		LegacyChrome.setOpen(panel, open)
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
			if currentView ~= nil then
				local pages = math.max(1, math.ceil(#currentView.species / ROW_COUNT))
				if page < pages then
					page += 1
					if audio ~= nil then
						audio:playCue("ui_click")
					end
					refresh()
				end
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
			if loc ~= nil then
				locConnection = loc:onChange(function()
					refresh()
				end)
			end
			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			if remotes ~= nil then
				local syncEvent = remotes:FindFirstChild("BestiarySync")
				if syncEvent ~= nil and syncEvent:IsA("RemoteEvent") then
					syncConnection = syncEvent.OnClientEvent:Connect(function(payload: any)
						rawPayload = payload
						render(BestiaryViewModel.fromPayload(payload, translate))
					end)
				end
			end
			requestSync()
			pcall(function()
				local UserInputService = game:GetService("UserInputService")
				inputConnection = UserInputService.InputBegan:Connect(function(input: any, processed: boolean)
					if not processed and input ~= nil and input.KeyCode == Enum.KeyCode.B then
						toggle()
					end
				end)
			end)
			connection = RunService.Heartbeat:Connect(function() end)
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
			if syncConnection ~= nil then
				syncConnection:Disconnect()
				syncConnection = nil
			end
			if locConnection ~= nil then
				locConnection()
				locConnection = nil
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
		getView = function(_self: Screen): BestiaryViewModel.View?
			return currentView
		end,
		getPage = function(_self: Screen): number
			return page
		end,
		nextPage = function(_self: Screen)
			if currentView ~= nil then
				local pages = math.max(1, math.ceil(#currentView.species / ROW_COUNT))
				if page < pages then
					page += 1
					refresh()
				end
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

return BestiaryScreen
