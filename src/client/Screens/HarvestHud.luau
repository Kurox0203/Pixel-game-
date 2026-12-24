--!strict
-- BLOCK EXPRESS — final HUD (phase 8, GDD part 4 § 10): tracked quest (top-left), biome name and
-- departure countdown (top-center), cargo gauge, quick bar (tool, baits, scanner), menu button
-- (top-right). Reads server-owned ExpeditionState attributes and the UiSync snapshot; never
-- decides rules. Notifications are owned by NotificationController.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Theme = require(script.Parent.Parent.UI.Theme)
local Components = require(script.Parent.Parent.UI.Components)
local LayoutRules = require(ReplicatedStorage.Shared.UI.LayoutRules)
local HarvestRules = require(ReplicatedStorage.Shared.Game.HarvestRules)
local LocalizationController = require(script.Parent.Parent.Controllers.UILocalizationController)

local player = Players.LocalPlayer

export type Hud = {
	start: (self: Hud) -> (),
	stop: (self: Hud) -> (),
	refresh: (self: Hud) -> (),
}

local HarvestHud = {}

local function readNumber(folder: Instance?, name: string, fallback: number): number
	if folder == nil then
		return fallback
	end
	local value = folder:GetAttribute(name)
	if type(value) == "number" and value == value then
		return value
	end
	return fallback
end

local function readString(folder: Instance?, name: string, fallback: string): string
	if folder == nil then
		return fallback
	end
	local value = folder:GetAttribute(name)
	if type(value) == "string" and value ~= "" then
		return value
	end
	return fallback
end

function HarvestHud.new(ctx: any?): Hud
	local context: any = ctx or {}
	local state = context.state
	local loc = context.loc or LocalizationController.new("fr")
	local audio = context.audio
	local viewport = Components.viewport()
	local logicalWidth = viewport.logicalWidth
	local logicalHeight = viewport.logicalHeight
	local insetTop = viewport.insetTop
	local compact = logicalWidth < 1100

	local connection: RBXScriptConnection? = nil
	local offLoc: (() -> ())? = nil
	local playerGui = player:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("BlockExpressHud")
	if existing ~= nil then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "BlockExpressHud"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 10
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	-- Tracked quest panel (top-left).
	local trackedWidth = if compact then math.min(logicalWidth - 140, 190) else 300
	local tracked = Components.button({
		name = "TrackedQuestButton",
		parent = screenGui,
		text = "",
		position = UDim2.fromOffset(12, insetTop + 8),
		size = UDim2.fromOffset(trackedWidth, 84),
		style = "ghost",
		bg = "surface",
		stroke = "ink",
		audio = audio,
		onClick = function()
			local openScreen = context.openScreen
			pcall(openScreen, "quests")
		end,
	})
	Components.label({
		name = "TrackedQuestHeader",
		parent = tracked,
		text = loc:t("hud.trackedQuest"),
		position = UDim2.fromOffset(10, 4),
		size = UDim2.fromOffset(trackedWidth - 20, 20),
		textSize = 16,
		bold = true,
		color = "coralDeep",
		zIndex = 4,
	})
	local trackedName = Components.label({
		name = "TrackedQuestName",
		parent = tracked,
		text = loc:t("hud.noTrackedQuest"),
		position = UDim2.fromOffset(10, 24),
		size = UDim2.fromOffset(trackedWidth - 20, 36),
		textSize = 16,
		bold = true,
		wrapped = true,
		zIndex = 4,
	})
	trackedName.TextWrapped = true
	local trackedProgress = Components.label({
		name = "TrackedQuestProgress",
		parent = tracked,
		text = "",
		position = UDim2.fromOffset(10, 60),
		size = UDim2.fromOffset(trackedWidth - 20, 20),
		textSize = 16,
		color = "gain",
		bold = true,
		zIndex = 4,
	})

	-- Phase / biome panel (top-center on desktop, below the top row on compact screens).
	local phaseWidth = if compact then math.max(240, logicalWidth - 24) else math.min(540, logicalWidth - 760)
	if phaseWidth < 300 then
		phaseWidth = math.min(540, math.max(280, logicalWidth - 24))
	end
	local phaseHeight = 96
	local phasePanel = Instance.new("Frame")
	phasePanel.Name = "PhasePanel"
	phasePanel.AnchorPoint = Vector2.new(0.5, 0)
	phasePanel.Position = if compact
		then UDim2.fromOffset(math.floor(logicalWidth / 2), math.floor(insetTop + 8 + 92))
		else UDim2.fromOffset(math.floor(logicalWidth / 2), math.floor(insetTop + 8))
	phasePanel.Size = UDim2.fromOffset(phaseWidth, phaseHeight)
	phasePanel.BackgroundColor3 = Theme.rgb("ink")
	phasePanel.BackgroundTransparency = 0.04
	phasePanel.BorderSizePixel = 0
	phasePanel.Parent = screenGui
	Components.corner(phasePanel, Theme.CORNER)
	Components.stroke(phasePanel, "gold", 2)
	local biomeLabel = Components.label({
		name = "BiomeLabel",
		parent = phasePanel,
		text = loc:t("hud.biome") .. " : " .. loc:t("biome.Foret"),
		position = UDim2.fromOffset(14, 4),
		size = UDim2.fromOffset(phaseWidth - 28, 22),
		textSize = 16,
		bold = true,
		color = "gold",
	})
	local phaseTitle = Components.label({
		name = "PhaseTitle",
		parent = phasePanel,
		text = loc:t("hud.phaseStation"),
		position = UDim2.fromOffset(14, 24),
		size = UDim2.fromOffset(phaseWidth - 28, 26),
		textSize = 18,
		bold = true,
		color = "white",
	})
	phaseTitle.TextTruncate = Enum.TextTruncate.AtEnd
	local phaseHint = Components.label({
		name = "PhaseHint",
		parent = phasePanel,
		text = loc:t("hud.hintStation"),
		position = UDim2.fromOffset(14, 50),
		size = UDim2.fromOffset(phaseWidth - 28, 42),
		textSize = 16,
		color = "cream",
		wrapped = true,
		alignY = Enum.TextYAlignment.Top,
	})
	phaseHint.TextWrapped = true

	-- Menu button (top-right).
	local menuButton = Components.button({
		name = "HudMenuButton",
		parent = screenGui,
		text = loc:t("hud.menu"),
		position = UDim2.fromOffset(logicalWidth - 124, insetTop + 8),
		size = UDim2.fromOffset(112, 44),
		style = "gold",
		audio = audio,
		onClick = function()
			local openScreen = context.openScreen
			pcall(openScreen, "menu")
		end,
	})

	-- Bottom-left cargo gauge + quick bar, above the bottom navigation bar.
	local bottomReserved = LayoutRules.NAV_BAR_HEIGHT + LayoutRules.MAX_MARGIN * 2
	local quickY = logicalHeight - bottomReserved - 56
	local cargoY = quickY - 34
	local quickWidth = if compact then math.max(240, logicalWidth - 24) else 420
	local cargoBar = Components.bar(screenGui, {
		name = "CargoBar",
		position = UDim2.fromOffset(12, cargoY),
		width = quickWidth,
		height = 26,
		fill = "gain",
		text = loc:t("inventory.cargo", { used = 0, capacity = 150 }),
		labelColor = "ink",
		textSize = 16,
	})
	local quickDefs = {
		{ name = "QuickTool", key = "hud.tool", icon = "item_hammer", action = "upgrades" },
		{ name = "QuickBait", key = "hud.bait", icon = "item_bait", action = "inventory" },
		{ name = "QuickScanner", key = "hud.scanner", icon = "item_scanner", action = "bestiary" },
	}
	local quickButtons: { [string]: TextButton } = {}
	local slotGap = 8
	local slotWidth = math.floor((quickWidth - slotGap * 2) / 3)
	for index, def in quickDefs do
		local button = Components.button({
			name = def.name,
			parent = screenGui,
			text = loc:t(def.key),
			position = UDim2.fromOffset(12 + (index - 1) * (slotWidth + slotGap), quickY),
			size = UDim2.fromOffset(slotWidth, 48),
			style = "secondary",
			audio = audio,
			textSize = 16,
			onClick = function()
				local openScreen = context.openScreen
				pcall(openScreen, def.action)
			end,
		})
		Components.icon(button, def.icon, {
			position = UDim2.fromOffset(6, 8),
			size = UDim2.fromOffset(32, 32),
			textSize = 18,
			color = "gold",
			zIndex = 5,
		})
		quickButtons[def.name] = button
	end

	local function findTrackedQuest(snapshot: any, questId: string): any
		if type(snapshot) ~= "table" or type(snapshot.quests) ~= "table" or questId == "" then
			return nil
		end
		local quests = snapshot.quests
		local lists = {
			quests.quests,
			if type(quests.sideQuests) == "table" then quests.sideQuests else quests.side,
			if type(quests.dailyQuests) == "table" then quests.dailyQuests else quests.daily,
		}
		for _, list in lists do
			if type(list) == "table" then
				for _, quest in list do
					if type(quest) == "table" and quest.id == questId then
						return quest
					end
				end
			end
		end
		return nil
	end

	-- Client-side prompt hold time follows the local player's maillet tier; the server still
	-- checks swing timing and never trusts this local visual adjustment.
	local lastToolTier: number? = nil
	local function applyToolHold(toolTier: any)
		local tier = if type(toolTier) == "number" then math.clamp(math.floor(toolTier), 0, 2) else 0
		if tier == lastToolTier then
			return
		end
		lastToolTier = tier
		local hold = HarvestRules.toolHoldSeconds(tier)
		local world = workspace:FindFirstChild("GrayBoxWorld")
		if world == nil then
			return
		end
		for _, descendant in world:GetDescendants() do
			if descendant:IsA("ProximityPrompt") and descendant:GetAttribute("HarvestPrompt") == true then
				descendant.HoldDuration = hold
			end
		end
	end

	local refreshAll: () -> ()
	refreshAll = function()
		local folder = ReplicatedStorage:FindFirstChild("ExpeditionState")
		local phase = readString(folder, "Phase", "Station")
		local countdown = readNumber(folder, "Countdown", 0)
		local biomeId = readString(folder, "BiomeId", "Foret")
		local biomeName = readString(folder, "BiomeName", "Forêt de Sylve")
		local displayBiome = loc:t("biome." .. biomeId)
		if displayBiome == "biome." .. biomeId then
			displayBiome = biomeName
		end
		biomeLabel.Text = loc:t("hud.biome") .. " : " .. displayBiome
		local titleText = loc:t("hud.phaseStation")
		local hintText = loc:t("hud.hintStation")
		if phase == "Boarding" then
			titleText = loc:t("hud.phaseBoarding", { count = math.max(0, math.ceil(countdown)) })
			hintText = loc:t("hud.hintBoarding")
		elseif phase == "Travel" then
			titleText = loc:t("hud.phaseTravel", { biome = displayBiome })
			hintText = loc:t("hud.hintTravel")
		elseif phase == "Exploring" then
			titleText = loc:t("hud.phaseExploring", { biome = displayBiome })
			hintText = loc:t("hud.hintExploring")
		elseif phase == "Returning" then
			titleText = loc:t("hud.phaseReturning")
			hintText = loc:t("hud.hintReturning")
		end
		phaseTitle.Text = titleText
		phaseHint.Text = hintText
		local snapshot = if state ~= nil then state.snapshot else nil
		if type(snapshot) == "table" and type(snapshot.items) == "table" then
			applyToolHold(snapshot.items.toolTier)
		end
		local cargo = if type(snapshot) == "table" and type(snapshot.cargo) == "table"
			then snapshot.cargo
			else { used = 0, capacity = 150 }
		local used = math.max(0, tonumber(cargo.used) or 0)
		local capacity = math.max(1, tonumber(cargo.capacity) or 150)
		cargoBar.set(
			if capacity > 0 then used / capacity else 0,
			loc:t("inventory.cargo", { used = used, capacity = capacity })
		)
		cargoBar.fill.BackgroundColor3 = Theme.rgb(if used / capacity >= 0.9 then "warn" else "gain")

		local settings = if state ~= nil then state.settings else nil
		local trackedQuestId = if type(settings) == "table" then tostring(settings.trackedQuestId or "") else ""
		local quest = findTrackedQuest(snapshot, trackedQuestId)
		if quest ~= nil then
			trackedName.Text = tostring(quest.name or trackedQuestId)
			local progressText = quest.progressText
			if type(progressText) ~= "string" or progressText == "" then
				progressText = string.format("%d/%d", tonumber(quest.progress) or 0, tonumber(quest.total) or 0)
			end
			trackedProgress.Text = progressText
		else
			trackedName.Text = loc:t("hud.noTrackedQuest")
			trackedProgress.Text = ""
		end

		-- Localized static labels.
		menuButton.Text = loc:t("hud.menu")
		quickButtons.QuickTool.Text = loc:t("hud.tool")
		quickButtons.QuickBait.Text = loc:t("hud.bait")
		quickButtons.QuickScanner.Text = loc:t("hud.scanner")
		local header = tracked:FindFirstChild("TrackedQuestHeader")
		if header ~= nil and header:IsA("TextLabel") then
			header.Text = loc:t("hud.trackedQuest")
		end
	end

	local api: Hud = {
		start = function(_self: Hud)
			if connection ~= nil then
				return
			end
			refreshAll()
			offLoc = loc:onChange(function()
				refreshAll()
			end)
			connection = RunService.Heartbeat:Connect(function()
				refreshAll()
			end)
		end,

		stop = function(_self: Hud)
			if connection ~= nil then
				connection:Disconnect()
				connection = nil
			end
			if offLoc ~= nil then
				offLoc()
				offLoc = nil
			end
			if screenGui.Parent ~= nil then
				screenGui:Destroy()
			end
		end,

		refresh = function(_self: Hud)
			refreshAll()
		end,
	}

	return api
end

return HarvestHud
