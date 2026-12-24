--!strict
-- QuestScreen — quest panel with 3 tabs (Ligne, Secondaires, Quotidiennes), rank/XP header,
-- 5-row pagination and claim buttons. Button "Quêtes" (touch target 132 × 46 px) at
-- (0, 156, 1, -16), shortcut Q on PC. Server QuestService pushes QuestSync payloads and handles
-- QuestClaim (idempotent, authoritative); the screen only renders QuestViewModel views.
-- The header "Cadeau" button opens the daily login reward overlay (7-case grid, current day
-- highlighted, Réclamer button, DailyRewardService DailySync/DailyRequest/DailyClaim).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local QuestViewModel = require(ReplicatedStorage.Shared.Game.QuestViewModel)
local Theme = require(script.Parent.Parent.UI.Theme)
local LegacyChrome = require(script.Parent.Parent.UI.LegacyChrome)

export type Screen = {
	start: (self: Screen) -> (),
	stop: (self: Screen) -> (),
	toggle: (self: Screen) -> (),
	setOpen: (self: Screen, open: boolean) -> (),
	isOpen: (self: Screen) -> boolean,
	refresh: (self: Screen) -> (),
	getView: (self: Screen) -> QuestViewModel.View?,
	setTab: (self: Screen, tabId: string) -> (),
	getActiveTab: (self: Screen) -> string,
	getPage: (self: Screen) -> number,
	isDailyOpen: (self: Screen) -> boolean,
	openDaily: (self: Screen) -> (),
	closeDaily: (self: Screen) -> (),
	getDaily: (self: Screen) -> any,
}

local QuestScreen = {}

local INK = Theme.rgb("ink")
local CREAM = Theme.rgb("cream")
local CORAL = Theme.rgb("coralDeep")
local GOLD = Theme.rgb("gold")
local GAIN = Theme.rgb("gain")
local MUTED = Theme.rgb("muted")
local ROW_BG = Theme.rgb("surface")

local REFRESH_SECONDS = 0.2
local ROW_COUNT = 5
local TAB_IDS = { "line", "side", "daily" }
local TAB_NAMES = { line = "TabLine", side = "TabSide", daily = "TabDaily" }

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

function QuestScreen.new(audio: any?, loc: any?): Screen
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
	local localize = if loc ~= nil
		then function(text: string): string
			return loc:localize(text)
		end
		else nil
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
	toggleButton.Text = t("nav.quests", nil, "Quêtes")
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

	local accent = Instance.new("Frame")
	accent.Name = "Accent"
	accent.AnchorPoint = Vector2.new(0, 0.5)
	accent.Position = UDim2.fromScale(0, 0.5)
	accent.Size = UDim2.fromOffset(8, 480)
	accent.BackgroundColor3 = GOLD
	accent.BorderSizePixel = 0
	accent.Parent = panel
	addCorner(accent, 4)

	local title =
		newLabel("Title", panel, UDim2.fromOffset(24, 8), UDim2.new(1, -40, 0, 28), Enum.Font.GothamBold, 22, CORAL)
	title.Text = t("legacy.quests.title", nil, "Quêtes")

	local xpLabel =
		newLabel("XP", panel, UDim2.fromOffset(24, 36), UDim2.new(1, -40, 0, 20), Enum.Font.GothamBold, 16, INK)
	xpLabel.Text = "0 XP"

	local rankLabel =
		newLabel("Rank", panel, UDim2.fromOffset(24, 56), UDim2.new(1, -40, 0, 16), Enum.Font.Gotham, 12, MUTED)
	rankLabel.Text = t(
		"legacy.quests.rankProgress",
		{ label = t("legacy.quests.rank", { rank = 1 }, "Rang 1"), current = 0, total = 100 },
		"Rang 1 · 0/100 XP"
	)

	local hint =
		newLabel("Hint", panel, UDim2.fromOffset(24, 74), UDim2.new(1, -40, 0, 18), Enum.Font.Gotham, 13, MUTED)
	hint.Text = t("legacy.quests.empty.default", nil, "Aucune quête disponible.")

	type TabButton = {
		id: string,
		button: TextButton,
		label: string,
	}
	local tabButtons: { [string]: TabButton } = {}
	local extraConnections: { RBXScriptConnection } = {}
	for index, tabId in TAB_IDS do
		local button = Instance.new("TextButton")
		button.Name = TAB_NAMES[tabId]
		button.Position = UDim2.fromOffset(12 + (index - 1) * 90, 96)
		button.Size = UDim2.fromOffset(86, 32)
		button.BackgroundColor3 = INK
		button.BorderSizePixel = 0
		button.AutoButtonColor = true
		local tabLabel = t("legacy.quests.tab." .. tabId, nil, "Ligne")
		button.Text = tabLabel
		button.TextColor3 = CREAM
		button.Font = Enum.Font.GothamBold
		button.TextSize = 13
		button.Parent = panel
		addCorner(button, 8)
		addStroke(button, INK, 2)
		tabButtons[tabId] = { id = tabId, button = button, label = tabLabel }
	end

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
		rowFrame.Position = UDim2.fromOffset(12, 134 + (index - 1) * 67)
		rowFrame.Size = UDim2.fromOffset(356, 62)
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
			UDim2.fromOffset(196, 20),
			Enum.Font.GothamBold,
			15,
			INK
		)
		local stateLabel = newLabel(
			"QuestState",
			rowFrame,
			UDim2.fromOffset(204, 5),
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
			UDim2.fromOffset(252, 16),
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
			UDim2.fromOffset(178, 18),
			Enum.Font.Gotham,
			11,
			INK
		)

		local claimButton = Instance.new("TextButton")
		claimButton.Name = "Claim"
		claimButton.Position = UDim2.fromOffset(256, 9)
		claimButton.Size = UDim2.fromOffset(92, 44)
		claimButton.BackgroundColor3 = GOLD
		claimButton.BorderSizePixel = 0
		claimButton.AutoButtonColor = true
		claimButton.Text = t("legacy.quests.claim", nil, "Réclamer")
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

	local prevButton = Instance.new("TextButton")
	prevButton.Name = "PrevPage"
	prevButton.Position = UDim2.fromOffset(12, 474)
	prevButton.Size = UDim2.fromOffset(90, 40)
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
		UDim2.fromOffset(102, 474),
		UDim2.fromOffset(176, 40),
		Enum.Font.GothamBold,
		13,
		INK
	)
	pageLabel.TextXAlignment = Enum.TextXAlignment.Center
	pageLabel.TextYAlignment = Enum.TextYAlignment.Center
	pageLabel.Text = t("common.page", { current = 1, total = 1 }, "Page 1/1")

	local nextButton = Instance.new("TextButton")
	nextButton.Name = "NextPage"
	nextButton.Position = UDim2.fromOffset(278, 474)
	nextButton.Size = UDim2.fromOffset(90, 40)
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

	-- Daily login reward overlay (accessible from the "Cadeau" button in the panel header).
	local dailyButton = Instance.new("TextButton")
	dailyButton.Name = "DailyOpen"
	dailyButton.Position = UDim2.fromOffset(282, 8)
	dailyButton.Size = UDim2.fromOffset(86, 38)
	dailyButton.BackgroundColor3 = GOLD
	dailyButton.BorderSizePixel = 0
	dailyButton.AutoButtonColor = true
	dailyButton.Text = t("legacy.quests.gift", nil, "Cadeau")
	dailyButton.TextColor3 = INK
	dailyButton.Font = Enum.Font.GothamBold
	dailyButton.TextSize = 13
	dailyButton.Parent = panel
	addCorner(dailyButton, 8)
	addStroke(dailyButton, INK, 2)

	local dailyOverlay = Instance.new("Frame")
	dailyOverlay.Name = "DailyPanel"
	dailyOverlay.Position = UDim2.fromOffset(12, 94)
	dailyOverlay.Size = UDim2.fromOffset(356, 422)
	dailyOverlay.BackgroundColor3 = CREAM
	dailyOverlay.BackgroundTransparency = 0.02
	dailyOverlay.BorderSizePixel = 0
	dailyOverlay.Visible = false
	dailyOverlay.ZIndex = 5
	dailyOverlay.Parent = panel
	addCorner(dailyOverlay, 10)
	addStroke(dailyOverlay, INK, 2)

	local dailyTitle = newLabel(
		"DailyTitle",
		dailyOverlay,
		UDim2.fromOffset(14, 8),
		UDim2.fromOffset(328, 24),
		Enum.Font.GothamBold,
		18,
		CORAL
	)
	dailyTitle.Text = t("legacy.quests.dailyTitle", nil, "Récompense du jour")
	local dailyStreak = newLabel(
		"DailyStreak",
		dailyOverlay,
		UDim2.fromOffset(14, 34),
		UDim2.fromOffset(328, 18),
		Enum.Font.GothamBold,
		12,
		INK
	)
	dailyStreak.Text = t("legacy.quests.dailyStreak", { day = 0 }, "Série : 0/7 jours")
	local dailyHint = newLabel(
		"DailyHint",
		dailyOverlay,
		UDim2.fromOffset(14, 52),
		UDim2.fromOffset(328, 16),
		Enum.Font.Gotham,
		10,
		MUTED
	)
	dailyHint.Text = t("legacy.quests.dailyHint", nil, "Une récompense par jour (UTC) · série conservée 36 h.")

	type DailyCell = {
		frame: Frame,
		day: TextLabel,
		state: TextLabel,
		reward: TextLabel,
	}
	local dailyCells: { DailyCell } = {}
	for index = 1, 7 do
		local col = (index - 1) % 4
		local rowIndex = math.floor((index - 1) / 4)
		local cellFrame = Instance.new("Frame")
		cellFrame.Name = "DailyCell_" .. index
		cellFrame.Position = UDim2.fromOffset(12 + col * 84, 72 + rowIndex * 112)
		cellFrame.Size = UDim2.fromOffset(78, 104)
		cellFrame.BackgroundColor3 = ROW_BG
		cellFrame.BorderSizePixel = 0
		cellFrame.Parent = dailyOverlay
		addCorner(cellFrame, 8)
		addStroke(cellFrame, INK, 1)
		local dayLabel =
			newLabel("Day", cellFrame, UDim2.fromOffset(4, 4), UDim2.fromOffset(70, 16), Enum.Font.GothamBold, 12, INK)
		dayLabel.Text = t("legacy.quests.day", { day = index }, "Jour " .. index)
		dayLabel.TextXAlignment = Enum.TextXAlignment.Center
		local stateLabel = newLabel(
			"DayState",
			cellFrame,
			UDim2.fromOffset(4, 21),
			UDim2.fromOffset(70, 14),
			Enum.Font.GothamBold,
			9,
			CORAL
		)
		stateLabel.TextXAlignment = Enum.TextXAlignment.Center
		stateLabel.Text = t("legacy.quests.dayState.upcoming", nil, "À venir")
		local rewardLabel = newLabel(
			"DayReward",
			cellFrame,
			UDim2.fromOffset(4, 38),
			UDim2.fromOffset(70, 62),
			Enum.Font.Gotham,
			9,
			INK
		)
		rewardLabel.TextXAlignment = Enum.TextXAlignment.Center
		rewardLabel.TextYAlignment = Enum.TextYAlignment.Top
		rewardLabel.TextWrapped = true
		table.insert(dailyCells, { frame = cellFrame, day = dayLabel, state = stateLabel, reward = rewardLabel })
	end

	local dailyClaimButton = Instance.new("TextButton")
	dailyClaimButton.Name = "DailyClaim"
	dailyClaimButton.Position = UDim2.fromOffset(14, 310)
	dailyClaimButton.Size = UDim2.fromOffset(150, 44)
	dailyClaimButton.BackgroundColor3 = GOLD
	dailyClaimButton.BorderSizePixel = 0
	dailyClaimButton.AutoButtonColor = true
	dailyClaimButton.Text = t("legacy.quests.claim", nil, "Réclamer")
	dailyClaimButton.TextColor3 = INK
	dailyClaimButton.Font = Enum.Font.GothamBold
	dailyClaimButton.TextSize = 14
	dailyClaimButton.Parent = dailyOverlay
	addCorner(dailyClaimButton, 10)
	addStroke(dailyClaimButton, INK, 2)

	local dailyBackButton = Instance.new("TextButton")
	dailyBackButton.Name = "DailyBack"
	dailyBackButton.Position = UDim2.fromOffset(242, 310)
	dailyBackButton.Size = UDim2.fromOffset(100, 44)
	dailyBackButton.BackgroundColor3 = INK
	dailyBackButton.BorderSizePixel = 0
	dailyBackButton.AutoButtonColor = true
	dailyBackButton.Text = t("legacy.quests.close", nil, "Fermer")
	dailyBackButton.TextColor3 = CREAM
	dailyBackButton.Font = Enum.Font.GothamBold
	dailyBackButton.TextSize = 13
	dailyBackButton.Parent = dailyOverlay
	addCorner(dailyBackButton, 10)
	addStroke(dailyBackButton, GOLD, 2)

	LegacyChrome.style(panel, title)
	local connection: RBXScriptConnection? = nil
	local inputConnection: RBXScriptConnection? = nil
	local buttonConnection: RBXScriptConnection? = nil
	local syncConnection: RBXScriptConnection? = nil
	local locConnection: (() -> ())? = nil
	local elapsed = 0
	local currentView: QuestViewModel.View? = nil
	local rawPayload: any = nil
	local activeTab = "line"
	local page = 1
	local refresh: () -> ()
	local rawDaily: any = nil
	local dailyClaimable = false
	local dailyPending = false
	local dailySyncConnection: RBXScriptConnection? = nil

	local function setTabInternal(tabId: string)
		if tabButtons[tabId] == nil then
			return
		end
		activeTab = tabId
		page = 1
		if rawPayload ~= nil then
			local view = QuestViewModel.fromPayload(rawPayload, translate, localize)
			currentView = view
			-- render is defined below; calling refresh is safe because Lua closures resolve at runtime.
			refresh()
		end
	end

	local function render(view: QuestViewModel.View)
		currentView = view
		title.Text = t("legacy.quests.title", nil, "Quêtes")
		hint.Text = if view.hint ~= ""
			then view.hint
			else t("legacy.quests.empty.default", nil, "Aucune quête disponible.")
		dailyButton.Text = t("legacy.quests.gift", nil, "Cadeau")
		prevButton.Text = t("legacy.quests.prev", nil, "‹ Préc.")
		nextButton.Text = t("legacy.quests.next", nil, "Suiv. ›")
		local questsLabel = t("legacy.quests.title", nil, "Quêtes")
		xpLabel.Text = view.xpText
		rankLabel.Text = view.rankText
		toggleButton.Text = if view.totalClaimableCount > 0
			then t(
				"legacy.quests.toggleBadge",
				{ label = questsLabel, count = view.totalClaimableCount },
				string.format("Quêtes (%d)", view.totalClaimableCount)
			)
			else questsLabel
		for _, tab in view.tabs do
			local tabInfo = tabButtons[tab.id]
			if tabInfo ~= nil then
				tabInfo.label = tab.label
				tabInfo.button.Text = if tab.claimableCount > 0
					then t(
						"legacy.quests.toggleBadge",
						{ label = tab.label, count = tab.claimableCount },
						string.format("%s (%d)", tab.label, tab.claimableCount)
					)
					else tab.label
				tabInfo.button.BackgroundColor3 = if tab.id == activeTab then CORAL else INK
				tabInfo.button.TextColor3 = CREAM
			end
		end

		local activeTabView: QuestViewModel.TabView? = nil
		for _, tab in view.tabs do
			if tab.id == activeTab then
				activeTabView = tab
				break
			end
		end
		if activeTabView == nil then
			activeTab = "line"
			activeTabView = view.tabs[1]
		end
		local list = if activeTabView ~= nil then activeTabView.quests else view.quests
		hint.Text = if activeTabView ~= nil then activeTabView.hint else view.hint
		local pages = math.max(1, math.ceil(#list / ROW_COUNT))
		if page > pages then
			page = pages
		end
		if page < 1 then
			page = 1
		end
		prevButton.Visible = pages > 1
		nextButton.Visible = pages > 1
		pageLabel.Text = t("common.page", { current = page, total = pages }, string.format("Page %d/%d", page, pages))

		for index, row in rows do
			local listIndex = (page - 1) * ROW_COUNT + index
			local quest = list[listIndex]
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
				row.claim.Text = if quest.claimable
					then t("legacy.quests.claim", nil, "Réclamer")
					else quest.stateLabel
			end
		end
	end

	refresh = function()
		if rawPayload == nil then
			render(QuestViewModel.fromPayload(nil, translate, localize))
		else
			render(QuestViewModel.fromPayload(rawPayload, translate, localize))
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

	local function requestDailySync()
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		if remotes == nil then
			return
		end
		local request = remotes:FindFirstChild("DailyRequest")
		if request ~= nil and request:IsA("RemoteEvent") then
			request:FireServer()
		end
	end

	local function renderDaily()
		local data = if type(rawDaily) == "table" then rawDaily else {}
		dailyTitle.Text = t("legacy.quests.dailyTitle", nil, "Récompense du jour")
		dailyHint.Text = t("legacy.quests.dailyHint", nil, "Une récompense par jour (UTC) · série conservée 36 h.")
		dailyBackButton.Text = t("legacy.quests.close", nil, "Fermer")
		local streak = tonumber(data.streak) or 0
		dailyStreak.Text = if type(data.streakText) == "string" and type(translate) ~= "function"
			then data.streakText
			else t("legacy.quests.dailyStreak", { day = streak }, "Série : 0/7 jours")
		dailyClaimable = data.canClaim == true and not dailyPending
		if dailyPending then
			dailyClaimButton.Text = "…"
		elseif dailyClaimable then
			dailyClaimButton.Text = t("legacy.quests.claim", nil, "Réclamer")
		elseif data.claimedToday == true then
			dailyClaimButton.Text = t("legacy.quests.claimedToday", nil, "Réclamé aujourd'hui")
		else
			dailyClaimButton.Text = t("legacy.quests.unavailable", nil, "Indisponible")
		end
		dailyClaimButton.BackgroundColor3 = if dailyClaimable then GOLD else INK
		dailyClaimButton.TextColor3 = if dailyClaimable then INK else CREAM
		local days = if type(data.days) == "table" then data.days else {}
		for index, cell in dailyCells do
			local entry = days[index]
			local state = if type(entry) == "table" and type(entry.state) == "string" then entry.state else "upcoming"
			cell.day.Text = t("legacy.quests.day", { day = index }, string.format("Jour %d", index))
			local rewardLabel = if type(entry) == "table" and type(entry.label) == "string" then entry.label else ""
			local localizeFn: any = localize
			if type(localizeFn) == "function" and rewardLabel ~= "" then
				local ok, localized = pcall(localizeFn, rewardLabel)
				if ok and type(localized) == "string" then
					rewardLabel = localized
				end
			end
			cell.reward.Text = rewardLabel
			if state == "today" then
				cell.state.Text = t("legacy.quests.dayState.today", nil, "Aujourd'hui")
				cell.state.TextColor3 = CORAL
				cell.frame.BackgroundColor3 = Color3.fromRGB(252, 232, 190)
			elseif state == "claimed" then
				cell.state.Text = t("legacy.quests.dayState.claimed", nil, "Réclamé")
				cell.state.TextColor3 = GAIN
				cell.frame.BackgroundColor3 = Color3.fromRGB(214, 236, 220)
			elseif state == "done" then
				cell.state.Text = t("legacy.quests.dayState.done", nil, "Reçu")
				cell.state.TextColor3 = MUTED
				cell.frame.BackgroundColor3 = ROW_BG
			else
				cell.state.Text = t("legacy.quests.dayState.upcoming", nil, "À venir")
				cell.state.TextColor3 = MUTED
				cell.frame.BackgroundColor3 = ROW_BG
			end
		end
	end

	local function openDaily()
		dailyOverlay.Visible = true
		if audio ~= nil then
			audio:playCue("ui_click")
		end
		renderDaily()
		requestDailySync()
	end

	local function closeDaily()
		dailyOverlay.Visible = false
		if audio ~= nil then
			audio:playCue("ui_click")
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
			requestDailySync()
		else
			dailyOverlay.Visible = false
		end
	end

	local function toggle()
		setOpen(not panel.Visible)
	end

	for _, tabId in TAB_IDS do
		local button = tabButtons[tabId].button
		local activated = button.Activated:Connect(function()
			if audio ~= nil then
				audio:playCue("ui_click")
			end
			setTabInternal(tabId)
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
			local view = currentView
			if view == nil then
				return
			end
			local pages = 1
			for _, tab in view.tabs do
				if tab.id == activeTab then
					pages = math.max(1, math.ceil(#tab.quests / ROW_COUNT))
					break
				end
			end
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
		dailyButton.Activated:Connect(function()
			openDaily()
		end)
	)
	table.insert(
		extraConnections,
		dailyBackButton.Activated:Connect(function()
			closeDaily()
		end)
	)
	table.insert(
		extraConnections,
		dailyClaimButton.Activated:Connect(function()
			if not dailyClaimable or dailyPending then
				return
			end
			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			if remotes == nil then
				return
			end
			local claimEvent = remotes:FindFirstChild("DailyClaim")
			if claimEvent == nil or not claimEvent:IsA("RemoteEvent") then
				return
			end
			if audio ~= nil then
				audio:playCue("ui_click")
			end
			dailyPending = true
			dailyClaimable = false
			renderDaily()
			claimEvent:FireServer()
			dailyPending = false
			renderDaily()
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
					renderDaily()
				end)
			end
			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			if remotes ~= nil then
				local syncEvent = remotes:FindFirstChild("QuestSync")
				if syncEvent ~= nil and syncEvent:IsA("RemoteEvent") then
					syncConnection = syncEvent.OnClientEvent:Connect(function(payload: any)
						rawPayload = payload
						render(QuestViewModel.fromPayload(payload, translate, localize))
					end)
				end
				local dailySyncEvent = remotes:FindFirstChild("DailySync")
				if dailySyncEvent ~= nil and dailySyncEvent:IsA("RemoteEvent") then
					dailySyncConnection = dailySyncEvent.OnClientEvent:Connect(function(payload: any)
						rawDaily = payload
						dailyPending = false
						renderDaily()
					end)
				end
			end
			renderDaily()
			requestSync()
			requestDailySync()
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
			if dailySyncConnection ~= nil then
				dailySyncConnection:Disconnect()
				dailySyncConnection = nil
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
		getView = function(_self: Screen): QuestViewModel.View?
			return currentView
		end,
		setTab = function(_self: Screen, tabId: string)
			setTabInternal(tabId)
			refresh()
		end,
		getActiveTab = function(_self: Screen): string
			return activeTab
		end,
		getPage = function(_self: Screen): number
			return page
		end,
		isDailyOpen = function(_self: Screen): boolean
			return dailyOverlay.Visible == true
		end,
		openDaily = function(_self: Screen)
			openDaily()
		end,
		closeDaily = function(_self: Screen)
			closeDaily()
		end,
		getDaily = function(_self: Screen): any
			return rawDaily
		end,
	}

	return api
end

return QuestScreen
