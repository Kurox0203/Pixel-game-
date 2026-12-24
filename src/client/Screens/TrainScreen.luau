--!strict
-- TrainScreen v0 — read-only train panel: tier, stats, wagon list and travel status.
-- Reads the server-owned ActiveTrain model attributes/car attributes and ExpeditionState.Phase.
-- Toggle with the on-screen "Train" button or the T key (PC). No server action yet: upgrade and
-- customisation buttons come with the full TrainScreen (phase 6/8).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local TrainViewModel = require(ReplicatedStorage.Shared.Game.TrainViewModel)
local Theme = require(script.Parent.Parent.UI.Theme)
local LegacyChrome = require(script.Parent.Parent.UI.LegacyChrome)

local player = Players.LocalPlayer

export type Screen = {
	start: (self: Screen) -> (),
	stop: (self: Screen) -> (),
	toggle: (self: Screen) -> (),
	setOpen: (self: Screen, open: boolean) -> (),
	isOpen: (self: Screen) -> boolean,
	refresh: (self: Screen) -> (),
}

local TrainScreen = {}

local INK = Theme.rgb("ink")
local CREAM = Theme.rgb("cream")
local CORAL = Theme.rgb("coralDeep")
local GOLD = Theme.rgb("gold")
local WHITE = Theme.rgb("white")

local REFRESH_SECONDS = 0.2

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
	label.Parent = parent
	return label
end

local function readNumberAttr(instance: Instance, name: string): number?
	local value = instance:GetAttribute(name)
	if type(value) == "number" and value == value then
		return value
	end
	return nil
end

local function readStringAttr(instance: Instance, name: string): string?
	local value = instance:GetAttribute(name)
	if type(value) == "string" then
		return value
	end
	return nil
end

local function readSnapshot(): TrainViewModel.Snapshot
	local snapshot: TrainViewModel.Snapshot = { wagons = {} }
	local trainModel = workspace:FindFirstChild("ActiveTrain")
	if trainModel ~= nil then
		snapshot.tier = readNumberAttr(trainModel, "Tier")
		snapshot.tierName = readStringAttr(trainModel, "TierName")
		snapshot.maxWagons = readNumberAttr(trainModel, "MaxWagons")
		snapshot.wagonCount = readNumberAttr(trainModel, "WagonCount")
		snapshot.cargoCapacity = readNumberAttr(trainModel, "CargoCapacity")
		snapshot.yieldBonusPercent = readNumberAttr(trainModel, "YieldBonusPercent")
		snapshot.travelFactor = readNumberAttr(trainModel, "TravelFactor")
		local wagons = snapshot.wagons :: { TrainViewModel.WagonInput }
		local ordered: { { index: number, wagon: TrainViewModel.WagonInput } } = {}
		for _, child in trainModel:GetChildren() do
			local indexText = if child:IsA("Model") then string.match(child.Name, "^Car_(%d+)$") else nil
			if indexText ~= nil then
				table.insert(ordered, {
					index = tonumber(indexText) or 0,
					wagon = {
						name = readStringAttr(child, "WagonName"),
						level = readNumberAttr(child, "WagonLevel"),
					},
				})
			end
		end
		table.sort(
			ordered,
			function(
				a: { index: number, wagon: TrainViewModel.WagonInput },
				b: { index: number, wagon: TrainViewModel.WagonInput }
			): boolean
				return a.index < b.index
			end
		)
		for _, item in ordered do
			table.insert(wagons, item.wagon)
		end
	end
	local stateFolder = ReplicatedStorage:FindFirstChild("ExpeditionState")
	if stateFolder ~= nil then
		snapshot.phase = readStringAttr(stateFolder, "Phase")
	end
	return snapshot
end

function TrainScreen.new(loc: any?): Screen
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
	local playerGui = player:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("BlockExpressTrainScreen")
	if existing ~= nil then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "BlockExpressTrainScreen"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 15
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	-- Always-visible toggle button (44 px min height, touch friendly).
	local toggleButton = Instance.new("TextButton")
	toggleButton.Name = "ToggleButton"
	toggleButton.AnchorPoint = Vector2.new(0, 1)
	toggleButton.Position = UDim2.new(0, 16, 1, -16)
	toggleButton.Size = UDim2.fromOffset(132, 46)
	toggleButton.BackgroundColor3 = INK
	toggleButton.BorderSizePixel = 0
	toggleButton.AutoButtonColor = true
	toggleButton.Text = t("nav.train", nil, "Train")
	toggleButton.TextColor3 = CREAM
	toggleButton.Font = Enum.Font.GothamBold
	toggleButton.TextSize = 18
	toggleButton.Parent = screenGui
	addCorner(toggleButton, 12)
	addStroke(toggleButton, CORAL, 2)

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(1, 0.5)
	panel.Position = UDim2.new(1, -18, 0.5, 0)
	panel.Size = UDim2.fromOffset(340, 392)
	panel.BackgroundColor3 = CREAM
	panel.BackgroundTransparency = 0.04
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.Parent = screenGui
	addCorner(panel, 12)
	addStroke(panel, INK, 3)

	local accent = Instance.new("Frame")
	accent.Name = "Accent"
	accent.AnchorPoint = Vector2.new(0, 0.5)
	accent.Position = UDim2.fromScale(0, 0.5)
	accent.Size = UDim2.fromOffset(8, 340)
	accent.BackgroundColor3 = CORAL
	accent.BorderSizePixel = 0
	accent.Parent = panel
	addCorner(accent, 4)

	local title =
		newLabel("Title", panel, UDim2.fromOffset(24, 14), UDim2.new(1, -40, 0, 30), Enum.Font.GothamBold, 22, CORAL)
	title.Text = t("legacy.train.title", nil, "Mon train")

	local subtitle =
		newLabel("Subtitle", panel, UDim2.fromOffset(24, 44), UDim2.new(1, -40, 0, 24), Enum.Font.GothamBold, 16, INK)
	subtitle.Text = string.format("Palier T0 — %s", t("legacy.train.tier.0", nil, "Vapeur de Bois"))

	local status =
		newLabel("Status", panel, UDim2.fromOffset(24, 70), UDim2.new(1, -40, 0, 22), Enum.Font.Gotham, 14, GOLD)
	status.Text = t("legacy.train.phase.station", nil, "À quai — prêt au départ")

	local stats =
		newLabel("Stats", panel, UDim2.fromOffset(24, 102), UDim2.new(1, -40, 0, 120), Enum.Font.Gotham, 15, INK)
	stats.TextWrapped = true
	stats.TextYAlignment = Enum.TextYAlignment.Top

	local wagonsTitle = newLabel(
		"WagonsTitle",
		panel,
		UDim2.fromOffset(24, 228),
		UDim2.new(1, -40, 0, 22),
		Enum.Font.GothamBold,
		15,
		CORAL
	)
	wagonsTitle.Text = t("legacy.train.wagonsTitle", nil, "Wagons")

	local wagons =
		newLabel("Wagons", panel, UDim2.fromOffset(24, 252), UDim2.new(1, -40, 0, 96), Enum.Font.Gotham, 14, INK)
	wagons.TextWrapped = true
	wagons.TextYAlignment = Enum.TextYAlignment.Top
	wagons.Text = t("legacy.train.noWagons", nil, "Aucun wagon")

	local hint =
		newLabel("Hint", panel, UDim2.fromOffset(24, 360), UDim2.new(1, -40, 0, 20), Enum.Font.Gotham, 12, WHITE)
	hint.TextColor3 = INK
	hint.TextTransparency = 0.35
	hint.Text = t("legacy.train.hint", nil, "T ou bouton Train pour fermer")
	LegacyChrome.style(panel, title)

	local connection: RBXScriptConnection? = nil
	local inputConnection: RBXScriptConnection? = nil
	local buttonConnection: RBXScriptConnection? = nil
	local locConnection: (() -> ())? = nil
	local elapsed = 0

	local api: Screen
	local function setOpen(open: boolean)
		LegacyChrome.setOpen(panel, open)
	end

	local function refresh()
		local view = TrainViewModel.fromSnapshot(readSnapshot(), translate)
		toggleButton.Text = t("nav.train", nil, "Train")
		wagonsTitle.Text = t("legacy.train.wagonsTitle", nil, "Wagons")
		title.Text = view.title
		subtitle.Text = view.subtitle
		status.Text = view.status
		stats.Text = table.concat(view.stats, "\n")
		if #view.wagonLines > 0 then
			local lines: { string } = {}
			for _, line in view.wagonLines do
				table.insert(lines, line.text)
			end
			wagons.Text = table.concat(lines, "\n")
		else
			wagons.Text = t("legacy.train.noWagons", nil, "Aucun wagon")
		end
		hint.Text = view.hint
	end

	local function toggle()
		setOpen(not panel.Visible)
		if panel.Visible then
			refresh()
		end
	end

	api = {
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
			connection = RunService.Heartbeat:Connect(function(dt: number)
				elapsed += math.min(math.max(dt, 0), 0.1)
				if elapsed >= REFRESH_SECONDS then
					elapsed = 0
					refresh()
				end
			end)
			-- PC shortcut T. UserInputService is absent in the headless fake engine: keep it optional.
			pcall(function()
				local UserInputService = game:GetService("UserInputService")
				inputConnection = UserInputService.InputBegan:Connect(function(input: any, processed: boolean)
					if not processed and input ~= nil and input.KeyCode == Enum.KeyCode.T then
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
			if locConnection ~= nil then
				locConnection()
				locConnection = nil
			end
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
	}

	return api
end

return TrainScreen
