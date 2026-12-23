--!strict
-- QuestScreen — read/claim Forêt quest line panel. Button "Quêtes" (touch target 132 × 46 px)
-- next to the Train button, shortcut Q on PC. Server QuestService pushes QuestSync payloads and
-- handles QuestClaim (idempotent, authoritative); the screen only renders QuestViewModel views
-- and sends claim requests. Rewards/rewards text come from the server payload. Supports touch
-- (button >= 44 px), PC (Q / click) and gamepad (buttons are standard TextButtons).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local QuestViewModel = require(ReplicatedStorage.Shared.Game.QuestViewModel)

export type Screen = {
	start: (self: Screen) -> (),
	stop: (self: Screen) -> (),
	toggle: (self: Screen) -> (),
	setOpen: (self: Screen, open: boolean) -> (),
	isOpen: (self: Screen) -> boolean,
	refresh: (self: Screen) -> (),
	getView: (self: Screen) -> QuestViewModel.View?,
}

local QuestScreen = {}

local INK = Color3.fromRGB(38, 42, 54)
local CREAM = Color3.fromRGB(248, 240, 224)
local CORAL = Color3.fromRGB(232, 106, 74)
local GOLD = Color3.fromRGB(214, 170, 72)
local GAIN = Color3.fromRGB(46, 122, 84)
local MUTED = Color3.fromRGB(120, 112, 100)
local ROW_BG = Color3.fromRGB(255, 250, 238)

local REFRESH_SECONDS = 0.2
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

function QuestScreen.new(audio: any?): Screen
	local player = Players.LocalPlayer
	if player == nil then
		error("QuestScreen requires Players.LocalPlayer", 2)
	end
	local playerGui = player:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("BlockExpressQuestScreen")
	if existing ~= nil then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "BlockExpressQuestScreen"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 16
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	local toggleButton = Instance.new("TextButton")
	toggleButton.Name = "ToggleButton"
	toggleButton.AnchorPoint = Vector2.new(0, 1)
	toggleButton.Position = UDim2.new(0, 156, 1, -16)
	toggleButton.Size = UDim2.fromOffset(132, 46)
	toggleButton.BackgroundColor3 = INK
	toggleButton.BorderSizePixel = 0
	toggleButton.AutoButtonColor = true
	toggleButton.Text = "Quêtes"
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
	panel.Size = UDim2.fromOffset(360, 480)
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
	accent.Size = UDim2.fromOffset(8, 430)
	accent.BackgroundColor3 = GOLD
	accent.BorderSizePixel = 0
	accent.Parent = panel
	addCorner(accent, 4)

	local title =
		newLabel("Title", panel, UDim2.fromOffset(24, 12), UDim2.new(1, -40, 0, 30), Enum.Font.GothamBold, 22, CORAL)
	title.Text = "Quêtes"

	local xpLabel =
		newLabel("XP", panel, UDim2.fromOffset(24, 42), UDim2.new(1, -40, 0, 22), Enum.Font.GothamBold, 16, INK)
	xpLabel.Text = "0 XP"

	local hint =
		newLabel("Hint", panel, UDim2.fromOffset(24, 66), UDim2.new(1, -40, 0, 20), Enum.Font.Gotham, 13, MUTED)
	hint.Text = "Aucune quête disponible."

	type Row = {
		frame: Frame,
		name: TextLabel,
		state: TextLabel,
		description: TextLabel,
		progress: TextLabel,
		reward: TextLabel,
		claim: TextButton,
		questId: string?,
		claimable: boolean,
	}

	local rows: { Row } = {}
	for index = 1, ROW_COUNT do
		local rowFrame = Instance.new("Frame")
		rowFrame.Name = "QuestRow_" .. index
		rowFrame.Position = UDim2.fromOffset(12, 94 + (index - 1) * 67)
		rowFrame.Size = UDim2.fromOffset(342, 62)
		rowFrame.BackgroundColor3 = ROW_BG
		rowFrame.BackgroundTransparency = 0.02
		rowFrame.BorderSizePixel = 0
		rowFrame.Visible = false
		rowFrame.Parent = panel
		addCorner(rowFrame, 8)
		addStroke(rowFrame, INK, 1)

		local nameLabel = newLabel(
			"QuestName",
			rowFrame,
			UDim2.fromOffset(10, 4),
			UDim2.fromOffset(184, 20),
			Enum.Font.GothamBold,
			15,
			INK
		)
		local stateLabel = newLabel(
			"QuestState",
			rowFrame,
			UDim2.fromOffset(190, 5),
			UDim2.fromOffset(142, 18),
			Enum.Font.GothamBold,
			13,
			GOLD
		)
		stateLabel.TextXAlignment = Enum.TextXAlignment.Right
		local descLabel = newLabel(
			"QuestDesc",
			rowFrame,
			UDim2.fromOffset(10, 24),
			UDim2.fromOffset(240, 16),
			Enum.Font.Gotham,
			11,
			MUTED
		)
		local progressLabel = newLabel(
			"QuestProgress",
			rowFrame,
			UDim2.fromOffset(10, 41),
			UDim2.fromOffset(62, 18),
			Enum.Font.GothamBold,
			13,
			CORAL
		)
		local rewardLabel = newLabel(
			"QuestReward",
			rowFrame,
			UDim2.fromOffset(74, 42),
			UDim2.fromOffset(164, 18),
			Enum.Font.Gotham,
			11,
			INK
		)

		local claimButton = Instance.new("TextButton")
		claimButton.Name = "Claim"
		claimButton.Position = UDim2.fromOffset(244, 9)
		claimButton.Size = UDim2.fromOffset(90, 44)
		claimButton.BackgroundColor3 = GOLD
		claimButton.BorderSizePixel = 0
		claimButton.AutoButtonColor = true
		claimButton.Text = "Réclamer"
		claimButton.TextColor3 = INK
		claimButton.Font = Enum.Font.GothamBold
		claimButton.TextSize = 14
		claimButton.Visible = false
		claimButton.Parent = rowFrame
		addCorner(claimButton, 10)
		addStroke(claimButton, INK, 2)

		local row: Row = {
			frame = rowFrame,
			name = nameLabel,
			state = stateLabel,
			description = descLabel,
			progress = progressLabel,
			reward = rewardLabel,
			claim = claimButton,
			questId = nil,
			claimable = false,
		}
		table.insert(rows, row)
		claimButton.Activated:Connect(function()
			if not row.claimable or row.questId == nil then
				return
			end
			local claimEvent: RemoteEvent? = nil
			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			if remotes ~= nil then
				local candidate = remotes:FindFirstChild("QuestClaim")
				if candidate ~= nil and candidate:IsA("RemoteEvent") then
					claimEvent = candidate
				end
			end
			if audio ~= nil then
				audio:playCue("ui_click")
			end
			if claimEvent ~= nil then
				row.claimable = false
				claimButton.Text = "…"
				claimEvent:FireServer(row.questId)
			end
		end)
	end

	local viewLabelHint = hint

	local connection: RBXScriptConnection? = nil
	local inputConnection: RBXScriptConnection? = nil
	local buttonConnection: RBXScriptConnection? = nil
	local syncConnection: RBXScriptConnection? = nil
	local elapsed = 0
	local currentView: QuestViewModel.View? = nil
	local rawPayload: any = nil

	local function render(view: QuestViewModel.View)
		currentView = view
		xpLabel.Text = view.xpText
		viewLabelHint.Text = view.hint
		toggleButton.Text = if view.claimableCount > 0
			then string.format("Quêtes (%d)", view.claimableCount)
			else "Quêtes"
		for index, row in rows do
			local quest = view.quests[index]
			if quest == nil then
				row.frame.Visible = false
				row.questId = nil
				row.claimable = false
			else
				row.frame.Visible = true
				row.questId = quest.id
				row.claimable = quest.claimable
				row.name.Text = quest.name
				row.state.Text = quest.stateLabel
				row.description.Text = quest.description
				row.progress.Text = quest.progressText
				row.reward.Text = quest.rewardText
				if quest.state == "complete" then
					row.state.TextColor3 = CORAL
				elseif quest.state == "claimed" then
					row.state.TextColor3 = GAIN
				elseif quest.state == "active" then
					row.state.TextColor3 = GOLD
				else
					row.state.TextColor3 = MUTED
				end
				row.claim.Visible = quest.claimable
				row.claim.Text = if quest.claimable then "Réclamer" else quest.stateLabel
			end
		end
	end

	local function refresh()
		if rawPayload == nil then
			local view = QuestViewModel.fromPayload(nil)
			render(view)
		else
			render(QuestViewModel.fromPayload(rawPayload))
		end
	end

	local function requestSync()
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		if remotes == nil then
			return
		end
		local request = remotes:FindFirstChild("QuestRequest")
		if request ~= nil and request:IsA("RemoteEvent") then
			request:FireServer()
		end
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

	local api: Screen = {
		start = function(_self: Screen)
			if connection ~= nil then
				return
			end
			refresh()
			buttonConnection = toggleButton.Activated:Connect(toggle)
			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			if remotes ~= nil then
				local syncEvent = remotes:FindFirstChild("QuestSync")
				if syncEvent ~= nil and syncEvent:IsA("RemoteEvent") then
					syncConnection = syncEvent.OnClientEvent:Connect(function(payload: any)
						rawPayload = payload
						render(QuestViewModel.fromPayload(payload))
					end)
				end
			end
			requestSync()
			connection = RunService.Heartbeat:Connect(function(dt: number)
				elapsed += math.min(math.max(dt, 0), 0.1)
				if elapsed >= REFRESH_SECONDS then
					elapsed = 0
					if panel.Visible then
						refresh()
					end
				end
			end)
			pcall(function()
				local UserInputService = game:GetService("UserInputService")
				inputConnection = UserInputService.InputBegan:Connect(function(input: any, processed: boolean)
					if not processed and input ~= nil and input.KeyCode == Enum.KeyCode.Q then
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
			if syncConnection ~= nil then
				syncConnection:Disconnect()
				syncConnection = nil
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
		getView = function(_self: Screen): QuestViewModel.View?
			return currentView
		end,
	}

	return api
end

return QuestScreen
