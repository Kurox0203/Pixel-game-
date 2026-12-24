--!strict
-- BLOCK EXPRESS — phase 8 screen manager: owns the new final screens, wraps the existing Train /
-- Bestiary / Quests / Upgrades / Emotes screens, builds the bottom navigation bar (5 accesses +
-- menu, ≥ 44 px, SelectionGroup + initial focus), handles PC shortcuts (Tab, M, T, B, J, G,
-- Échap), gamepad cancel (ButtonB), exclusive navigation, animated pop-ins, localization switch
-- and the automatic loot summary when a convoy returns to the station.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Theme = require(script.Parent.Parent.UI.Theme)
local Components = require(script.Parent.Parent.UI.Components)
local LayoutRules = require(ReplicatedStorage.Shared.UI.LayoutRules)
local IconDefs = require(ReplicatedStorage.Shared.UI.IconDefs)
local LootDiff = require(ReplicatedStorage.Shared.UI.LootDiff)

local MainMenuScreen = require(script.Parent.Parent.Screens.MainMenuScreen)
local InventoryScreen = require(script.Parent.Parent.Screens.InventoryScreen)
local BiomeMapScreen = require(script.Parent.Parent.Screens.BiomeMapScreen)
local ShopScreen = require(script.Parent.Parent.Screens.ShopScreen)
local SettingsScreen = require(script.Parent.Parent.Screens.SettingsScreen)
local DepartureBoardScreen = require(script.Parent.Parent.Screens.DepartureBoardScreen)
local LootScreen = require(script.Parent.Parent.Screens.LootScreen)

local LEGACY_DEFS: { [string]: any } = {
	train = { guiName = "BlockExpressTrainScreen", labelKey = "nav.train" },
	bestiary = { guiName = "BlockExpressBestiaryScreen", labelKey = "nav.bestiary" },
	quests = { guiName = "BlockExpressQuestScreen", labelKey = "nav.quests" },
	upgrades = { guiName = "BlockExpressUpgradeScreen", labelKey = "nav.upgrades" },
}

local NAV_ITEMS = {
	{ id = "inventory", labelKey = "nav.inventory", icon = "nav_inventory" },
	{ id = "map", labelKey = "nav.map", icon = "nav_map" },
	{ id = "shop", labelKey = "nav.shop", icon = "nav_shop" },
	{ id = "quests", labelKey = "nav.quests", icon = "nav_quests" },
	{ id = "settings", labelKey = "nav.settings", icon = "nav_settings" },
	{ id = "menu", labelKey = "nav.menu", icon = "nav_menu" },
}

local ScreenManager = {}
ScreenManager.__index = ScreenManager

local function buttonWidthSafe(width: number): number
	return math.max(44, math.floor(width))
end

local function collectVisibleButtons(root: Instance, out: { TextButton })
	for _, child in root:GetDescendants() do
		if child:IsA("TextButton") and child.Visible == true and child.Name ~= "ToggleButton" then
			table.insert(out, child)
		end
	end
end

function ScreenManager.new(ctx: any, opts: any?): any
	local options = opts or {}
	local loc = ctx.loc
	local state = ctx.state
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local group: any = (Instance.new :: any)("SelectionGroup")
	ctx.selectionGroup = group
	ctx.animationsEnabled = state.settings.animations ~= false
	ctx.destination = "Foret"
	ctx.lastPlacedItem = nil
	ctx.placeItem = function(itemId: string)
		ctx.lastPlacedItem = itemId
	end

	local self: any = setmetatable({
		ctx = ctx,
		currentId = nil,
		ownScreens = {},
		legacyAdapters = {},
		navButtons = {},
		navBar = nil,
		navGui = nil,
		_lastPhase = "Station",
		_departed = false,
		_baseline = nil,
		_wantBaseline = false,
		_lootPending = false,
		_emotesOpen = false,
	}, ScreenManager)
	ctx.screens = self

	local ownScreens: { [string]: any } = {
		menu = MainMenuScreen.new(ctx),
		inventory = InventoryScreen.new(ctx),
		map = BiomeMapScreen.new(ctx),
		shop = ShopScreen.new(ctx),
		settings = SettingsScreen.new(ctx),
		departure = DepartureBoardScreen.new(ctx),
		loot = LootScreen.new(ctx),
	}
	self.ownScreens = ownScreens
	ctx.ownScreens = ownScreens

	local legacy: any = options.legacy or {}
	for id, def in LEGACY_DEFS do
		local gui = playerGui:FindFirstChild(def.guiName)
		local toggle = if gui ~= nil then gui:FindFirstChild("ToggleButton") else nil
		if toggle ~= nil then
			local toggleObject: any = toggle
			toggleObject.Visible = false
		end
		self.legacyAdapters[id] = {
			id = id,
			guiName = def.guiName,
			labelKey = def.labelKey,
			screen = legacy[id],
			gui = gui,
		}
	end
	local emotesGui = playerGui:FindFirstChild("BlockExpressEmotes")
	if emotesGui ~= nil then
		local toggle: any = emotesGui:FindFirstChild("ToggleButton")
		if toggle ~= nil then
			toggle.Visible = false
		end
	end
	self.emotes = legacy.emotes

	local function focusNav()
		local target = self.navButtons.inventory
		if target ~= nil then
			Components.focus(target)
		end
	end

	local function syncNavLabels()
		for id, button in self.navButtons do
			for _, def in NAV_ITEMS do
				if def.id == id then
					button:SetAttribute("Label", loc:t(def.labelKey))
				end
			end
		end
	end

	local function setLegacyOpen(adapter: any, open: boolean)
		if adapter == nil or adapter.screen == nil then
			return
		end
		local setOpen = adapter.screen.setOpen
		pcall(setOpen, adapter.screen, open)
	end

	local function prepareLegacy(adapter: any)
		if adapter.gui == nil then
			return
		end
		local panel = adapter.gui:FindFirstChild("Panel")
		local first: TextButton? = nil
		if panel ~= nil then
			local buttons: { TextButton } = {}
			collectVisibleButtons(panel, buttons)
			for _, button in buttons do
				button.Selectable = true
				pcall(function()
					(button :: any).SelectionGroup = group
				end)
				if first == nil then
					first = button
				end
			end
		end
		if first ~= nil then
			Components.focus(first)
		end
	end

	local function legacyPanelVisible(adapter: any): boolean
		if adapter.gui == nil then
			return false
		end
		local panel = adapter.gui:FindFirstChild("Panel")
		return panel ~= nil and panel.Visible == true
	end

	local function legacyVisibleId(): string?
		for id, adapter in self.legacyAdapters do
			if legacyPanelVisible(adapter) then
				return id
			end
		end
		return nil
	end

	local closeCurrent: () -> ()

	local function openScreen(id: string, arg: any?)
		if self.currentId == id then
			closeCurrent()
			return
		end
		closeCurrent()
		if self.emotes ~= nil and self._emotesOpen then
			self.emotes:close()
			self._emotesOpen = false
		end
		local own = ownScreens[id]
		if own ~= nil then
			self.currentId = id
			if id == "inventory" and arg ~= nil then
				own.openTab(arg)
			end
			own.open(arg)
			return
		end
		local adapter = self.legacyAdapters[id]
		if adapter ~= nil then
			self.currentId = id
			setLegacyOpen(adapter, true)
			prepareLegacy(adapter)
		end
	end

	closeCurrent = function()
		local id = self.currentId
		self.currentId = nil
		local own = if id ~= nil then ownScreens[id] else nil
		if own ~= nil then
			own.close()
		elseif id ~= nil then
			local adapter = self.legacyAdapters[id]
			if adapter ~= nil then
				setLegacyOpen(adapter, false)
			end
		end
		-- Defensive sync: close any other screen opened behind our back.
		for sid, other in ownScreens do
			if sid ~= id and other.isOpen() then
				other.close()
			end
		end
		for sid, adapter in self.legacyAdapters do
			if sid ~= id and legacyPanelVisible(adapter) and adapter.screen ~= nil then
				setLegacyOpen(adapter, false)
			end
		end
	end

	ctx.closeAll = function()
		closeCurrent()
		if self.emotes ~= nil and (self._emotesOpen or self.emotes:isOpen()) then
			self.emotes:close()
			self._emotesOpen = false
		end
		focusNav()
	end
	ctx.openScreen = function(id: string, arg: any?)
		openScreen(id, arg)
	end
	ctx.openInventory = function(tab: string?)
		openScreen("inventory", tab)
	end
	ctx.openLoot = function(summary: any)
		closeCurrent()
		self.currentId = "loot"
		ownScreens.loot.openWith(summary)
	end

	-- Bottom navigation bar: 5 accesses + menu button, ≥ 44 px, Selectable + SelectionGroup.
	local vp = Components.viewport()
	local navGui = Instance.new("ScreenGui")
	navGui.Name = "BlockExpressNavBar"
	navGui.ResetOnSpawn = false
	navGui.DisplayOrder = 20
	navGui.Parent = playerGui
	local barWidth = LayoutRules.navBarWidth(vp.logicalWidth)
	local buttonSize = LayoutRules.navButtonSize(vp.logicalWidth)
	local navBar = Instance.new("Frame")
	navBar.Name = "NavBar"
	navBar.AnchorPoint = Vector2.new(0.5, 1)
	navBar.Position =
		UDim2.fromOffset(math.floor(vp.logicalWidth / 2), math.floor(vp.logicalHeight - vp.margins.bottom))
	navBar.Size = UDim2.fromOffset(barWidth, LayoutRules.NAV_BAR_HEIGHT)
	navBar.BackgroundColor3 = Theme.rgb("ink")
	navBar.BackgroundTransparency = 0.04
	navBar.BorderSizePixel = 0
	navBar.ZIndex = 21
	navBar.Parent = navGui
	Components.corner(navBar, Theme.CORNER)
	Components.stroke(navBar, "gold", 2)
	local navScale = Instance.new("UIScale")
	navScale.Name = "UIScale"
	navScale.Scale = vp.scale
	navScale.Parent = navBar
	self.navGui = navGui
	self.navBar = navBar

	local gap = 4
	local totalWidth = 6 * buttonSize.width + 5 * gap
	local startX = math.floor((barWidth - totalWidth) / 2)
	for index, def in NAV_ITEMS do
		local button = Components.button({
			name = "Nav_" .. def.id,
			parent = navBar,
			text = IconDefs.glyph(def.icon),
			position = UDim2.fromOffset(startX + (index - 1) * (buttonSize.width + gap), 6),
			size = UDim2.fromOffset(buttonWidthSafe(buttonSize.width), buttonSize.height),
			style = if def.id == "menu" then "gold" else "secondary",
			audio = ctx.audio,
			selectionGroup = group,
			textSize = 22,
			zIndex = 22,
			onClick = function()
				openScreen(def.id)
			end,
		})
		button:SetAttribute("Label", loc:t(def.labelKey))
		button:SetAttribute("NavId", def.id)
		self.navButtons[def.id] = button
	end

	local function syncExternalScreens()
		local visibleLegacy = legacyVisibleId()
		if visibleLegacy ~= nil then
			if self.currentId ~= visibleLegacy then
				-- A legacy screen (T, B, Q, U...) opened itself: adopt it exclusively.
				local previous = self.currentId
				self.currentId = visibleLegacy
				if previous ~= nil then
					local own = ownScreens[previous]
					if own ~= nil then
						own.close()
					else
						local other = self.legacyAdapters[previous]
						if other ~= nil then
							setLegacyOpen(other, false)
						end
					end
				end
				for sid, otherOwn in ownScreens do
					if otherOwn.isOpen() then
						otherOwn.close()
					end
					local _ = sid
				end
				prepareLegacy(self.legacyAdapters[visibleLegacy])
			end
		elseif self.currentId ~= nil and self.legacyAdapters[self.currentId] ~= nil then
			self.currentId = nil
		end
		local emotesOpen = self.emotes ~= nil and self.emotes:isOpen()
		if emotesOpen and not self._emotesOpen then
			self._emotesOpen = true
			if self.currentId ~= nil then
				closeCurrent()
			end
		elseif not emotesOpen and self._emotesOpen then
			self._emotesOpen = false
		end
	end

	-- React to snapshot / settings changes.
	local onChange = state:onChange(function()
		ctx.animationsEnabled = state.settings.animations ~= false
		if loc.language ~= state.settings.language then
			loc:setLanguage(state.settings.language)
		end
		syncNavLabels()
		if self._wantBaseline then
			self._baseline = state.snapshot
			self._wantBaseline = false
		end
		if self._lootPending then
			self._lootPending = false
			local summary = LootDiff.summary(self._baseline, state.snapshot)
			self._baseline = nil
			if summary.hasLoot then
				self._lastLoot = summary
				closeCurrent()
				self.currentId = "loot"
				ownScreens.loot.openWith(summary)
			end
		end
	end)
	local offLoc = loc:onChange(function()
		syncNavLabels()
	end)
	if loc.language ~= state.settings.language then
		loc:setLanguage(state.settings.language)
	end

	local inputConnection: RBXScriptConnection? = nil
	local heartbeat: RBXScriptConnection? = nil

	function self.start()
		if inputConnection ~= nil then
			return
		end
		syncNavLabels()
		state:requestSync()
		Components.focus(self.navButtons.inventory)
		inputConnection = UserInputService.InputBegan:Connect(function(input: any, gameProcessed: boolean)
			if gameProcessed then
				return
			end
			local key = input.KeyCode
			if key == nil then
				return
			end
			-- T, B, Q, U and G are handled by the legacy screens/EmoteController; the heartbeat
			-- adopts them exclusively. New screens use Tab, M, J and Escape.
			if key == Enum.KeyCode.Tab then
				openScreen("inventory")
			elseif key == Enum.KeyCode.M then
				openScreen("map")
			elseif key == Enum.KeyCode.J then
				openScreen("quests")
			elseif key == Enum.KeyCode.Escape then
				if self.currentId ~= nil then
					closeCurrent()
					focusNav()
				elseif self.emotes ~= nil and (self._emotesOpen or self.emotes:isOpen()) then
					self.emotes:close()
					self._emotesOpen = false
				else
					openScreen("menu")
				end
			elseif key == Enum.KeyCode.ButtonB then
				if self.currentId ~= nil then
					closeCurrent()
					focusNav()
				elseif self.emotes ~= nil and (self._emotesOpen or self.emotes:isOpen()) then
					self.emotes:close()
					self._emotesOpen = false
				end
			end
		end)
		heartbeat = RunService.Heartbeat:Connect(function()
			syncExternalScreens()
			local folder = ReplicatedStorage:FindFirstChild("ExpeditionState")
			local rawPhase = if folder ~= nil then folder:GetAttribute("Phase") else "Station"
			local phase = if type(rawPhase) == "string" then rawPhase else "Station"
			local previous = self._lastPhase
			self._lastPhase = phase
			if previous == "Station" and phase ~= "Station" then
				-- Leaving the station: capture the pre-departure snapshot as loot baseline.
				self._departed = true
				self._baseline = state.snapshot
				self._wantBaseline = true
				state:requestSync()
			elseif previous ~= "Station" and phase == "Station" and self._departed then
				self._departed = false
				self._lootPending = true
				state:requestSync()
			end
		end)
	end

	function self.stop()
		if inputConnection ~= nil then
			inputConnection:Disconnect()
			inputConnection = nil
		end
		if heartbeat ~= nil then
			heartbeat:Disconnect()
			heartbeat = nil
		end
		closeCurrent()
		if self.emotes ~= nil and (self._emotesOpen or self.emotes:isOpen()) then
			self.emotes:close()
			self._emotesOpen = false
		end
		onChange()
		offLoc()
		if navGui.Parent ~= nil then
			navGui:Destroy()
		end
		for _, own in ownScreens do
			local gui = own.gui
			if gui ~= nil and gui.Parent ~= nil then
				gui:Destroy()
			end
		end
	end

	function self.open(id: string, arg: any?)
		openScreen(id, arg)
	end

	function self.closeAll()
		closeCurrent()
		if self.emotes ~= nil and (self._emotesOpen or self.emotes:isOpen()) then
			self.emotes:close()
			self._emotesOpen = false
		end
		focusNav()
	end

	function self.isOpen(id: string?): boolean
		if id ~= nil then
			return self.currentId == id
		end
		return self.currentId ~= nil
	end

	function self.current(): string?
		return self.currentId
	end

	function self.lastLoot(): any
		return self._lastLoot
	end

	self._onStateChange = onChange
	self._offLoc = offLoc
	return self
end

return ScreenManager
