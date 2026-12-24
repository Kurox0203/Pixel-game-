--!strict
-- BLOCK EXPRESS — phase 8 Inventory screen (GDD part 4 § 10 Inventaire): 4-column grid (3 on
-- mobile), tabs Ressources / Objets / Plans, cargo gauge, sorting, detail panel with usage and
-- "Poser" for baits and seeds, pagination, localized FR/EN.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(script.Parent.Parent.UI.Theme)
local Components = require(script.Parent.Parent.UI.Components)
local ScreenBase = require(script.Parent.Parent.UI.ScreenBase)
local InventoryView = require(ReplicatedStorage.Shared.UI.InventoryView)
local LayoutRules = require(ReplicatedStorage.Shared.UI.LayoutRules)

local InventoryScreen = {}

function InventoryScreen.new(ctx: any): any
	local base = ScreenBase.create(ctx, {
		guiName = "BlockExpressInventoryScreen",
		titleKey = "inventory.title",
		subtitleKey = "inventory.selectHint",
		iconId = "nav_inventory",
		preferredWidth = 860,
		preferredHeight = 660,
		displayOrder = 56,
	})
	local self: any = {
		id = "inventory",
		tab = "resources",
		sortMode = "name",
		page = 1,
		selectedId = nil,
	}
	local state = ctx.state
	local loc = ctx.loc
	local audio = ctx.audio

	local function snapshot(): any
		return state.snapshot
	end

	local function entries(): { any }
		return InventoryView.entries(snapshot(), self.tab, self.sortMode)
	end

	local function refresh()
		if not base.open then
			return
		end
		base.refreshHeader()
		base.clearBody()
		local snap = snapshot()
		local cargo = InventoryView.cargo(snap)
		local cargoBar = Components.bar(base.body, {
			name = "CargoBar",
			position = UDim2.fromOffset(0, 0),
			width = base.bodyWidth,
			height = 26,
			fill = "gain",
			text = loc:t("inventory.cargo", { used = cargo.used, capacity = cargo.capacity }),
			labelColor = "ink",
			textSize = 16,
		})
		cargoBar.set(if cargo.capacity > 0 then cargo.used / cargo.capacity else 0)

		local tabIds = { "resources", "items", "blueprints" }
		local tabKeys = { "inventory.tabResources", "inventory.tabItems", "inventory.tabBlueprints" }
		local tabWidth = math.floor((base.bodyWidth - 140 - 16) / 3)
		for index, tabId in tabIds do
			local isActive = self.tab == tabId
			Components.button({
				name = "Tab_" .. tabId,
				parent = base.body,
				text = loc:t(tabKeys[index]),
				position = UDim2.fromOffset((index - 1) * (tabWidth + 8), 36),
				size = UDim2.fromOffset(tabWidth, 44),
				style = if isActive then "primary" else "ghost",
				audio = audio,
				selectionGroup = ctx.selectionGroup,
				onClick = function()
					if self.tab ~= tabId then
						self.tab = tabId
						self.page = 1
						self.selectedId = nil
						refresh()
					end
				end,
			})
		end
		local sortButton = Components.button({
			name = "SortButton",
			parent = base.body,
			text = loc:t(if self.sortMode == "count" then "inventory.sortCount" else "inventory.sortName"),
			position = UDim2.fromOffset(base.bodyWidth - 132, 36),
			size = UDim2.fromOffset(132, 44),
			style = "secondary",
			audio = audio,
			selectionGroup = ctx.selectionGroup,
			onClick = function()
				self.sortMode = if self.sortMode == "name" then "count" else "name"
				self.page = 1
				refresh()
			end,
		})
		local _ = sortButton

		local list = entries()
		local cols = LayoutRules.inventoryColumns(base.bodyWidth)
		local pageSize = cols * LayoutRules.INVENTORY_PAGE_ROWS
		local pageCount = InventoryView.pageCount(list, pageSize)
		if self.page > pageCount then
			self.page = pageCount
		end
		local pageEntries = InventoryView.page(list, self.page, pageSize)
		local gridTop = 92
		local gap = 8
		local cellWidth = math.floor((base.bodyWidth - gap * (cols - 1)) / cols)
		local cellHeight = 74
		local detailTop = gridTop + 2 * cellHeight + gap + 12
		local detailHeight = base.bodyHeight - detailTop - 52
		if detailHeight < 100 then
			detailHeight = math.max(100, base.bodyHeight - detailTop - 4)
		end

		-- Selected entry lookup (defaults to first entry of the page).
		local selected: any = nil
		if self.selectedId ~= nil then
			for _, entry in list do
				if entry.id == self.selectedId then
					selected = entry
					break
				end
			end
		end
		if selected == nil and #pageEntries > 0 then
			selected = pageEntries[1]
			self.selectedId = selected.id
		end

		for index, entry in pageEntries do
			local column = (index - 1) % cols
			local row = math.floor((index - 1) / cols)
			local isSelected = selected ~= nil and selected.id == entry.id
			local button = Components.button({
				name = "Entry_" .. entry.id,
				parent = base.body,
				text = "",
				position = UDim2.fromOffset(column * (cellWidth + gap), gridTop + row * (cellHeight + gap)),
				size = UDim2.fromOffset(cellWidth, cellHeight),
				style = if isSelected then "gold" else "ghost",
				bg = if isSelected then "gold" else "surface",
				textColor = "ink",
				audio = audio,
				selectionGroup = ctx.selectionGroup,
				onClick = function()
					self.selectedId = entry.id
					refresh()
				end,
			})
			if index == 1 then
				base.focusTarget = button
			end
			Components.iconBadge(button, entry.iconId, {
				position = UDim2.fromOffset(8, 8),
				size = 32,
				bg = "cream",
				textSize = 16,
				zIndex = 4,
			})
			local nameLabel = Components.label({
				name = "EntryName",
				parent = button,
				text = loc:t(entry.nameKey),
				position = UDim2.fromOffset(46, 6),
				size = UDim2.fromOffset(cellWidth - 52, 36),
				textSize = 16,
				bold = true,
				color = "ink",
				wrapped = true,
				zIndex = 4,
			})
			local countLabel = Components.label({
				name = "EntryCount",
				parent = button,
				text = "×" .. tostring(entry.count),
				position = UDim2.fromOffset(46, 42),
				size = UDim2.fromOffset(cellWidth - 52, 24),
				textSize = 16,
				color = "coralDeep",
				bold = true,
				zIndex = 4,
			})
			local _ = nameLabel
			local _ = countLabel
		end
		if #pageEntries == 0 then
			Components.label({
				name = "EmptyHint",
				parent = base.body,
				text = loc:t("common.empty"),
				position = UDim2.fromOffset(0, gridTop + 16),
				size = UDim2.fromOffset(base.bodyWidth, 32),
				textSize = 18,
				center = true,
				color = "muted",
			})
		end

		-- Detail panel.
		local detail = Instance.new("Frame")
		detail.Name = "Detail"
		detail.Position = UDim2.fromOffset(0, detailTop)
		detail.Size = UDim2.fromOffset(base.bodyWidth, detailHeight)
		detail.BackgroundColor3 = Theme.rgb("surface")
		detail.BorderSizePixel = 0
		detail.Parent = base.body
		Components.corner(detail, 12)
		Components.stroke(detail, "ink", 2)
		if selected ~= nil then
			Components.iconBadge(detail, selected.iconId, {
				name = "DetailIcon",
				position = UDim2.fromOffset(10, 10),
				size = 40,
				bg = "cream",
			})
			local detailName = Components.label({
				name = "DetailName",
				parent = detail,
				text = loc:t(selected.nameKey),
				position = UDim2.fromOffset(60, 8),
				size = UDim2.fromOffset(base.bodyWidth - 200, 28),
				textSize = 20,
				bold = true,
			})
			detailName.TextTruncate = Enum.TextTruncate.AtEnd
			Components.label({
				name = "DetailCount",
				parent = detail,
				text = loc:t("inventory.count", { count = selected.count }),
				position = UDim2.fromOffset(base.bodyWidth - 190, 8),
				size = UDim2.fromOffset(180, 24),
				textSize = 16,
				bold = true,
				alignX = Enum.TextXAlignment.Right,
				color = "coralDeep",
			})
			Components.label({
				name = "DetailCategory",
				parent = detail,
				text = loc:t("inventory.category", { category = loc:t(selected.categoryKey) }),
				position = UDim2.fromOffset(60, 36),
				size = UDim2.fromOffset(base.bodyWidth - 76, 22),
				textSize = 16,
				color = "muted",
			})
			Components.label({
				name = "DetailUsage",
				parent = detail,
				text = loc:t("inventory.usage") .. " : " .. loc:t(selected.usageKey),
				position = UDim2.fromOffset(12, 62),
				size = UDim2.fromOffset(
					base.bodyWidth - (if selected.placeable and selected.count > 0 then 176 else 24),
					40
				),
				textSize = 16,
				wrapped = true,
				color = "ink",
			})
			if selected.placeable and selected.count > 0 then
				Components.button({
					name = "PlaceButton",
					parent = detail,
					text = loc:t("inventory.place"),
					position = UDim2.fromOffset(base.bodyWidth - 148, 60),
					size = UDim2.fromOffset(136, 44),
					style = "primary",
					audio = audio,
					selectionGroup = ctx.selectionGroup,
					onClick = function()
						local placeItem = ctx.placeItem
						pcall(placeItem, selected.id)
						ctx.notify(loc:t("inventory.placedHint"), "info")
						local closeAll = ctx.closeAll
						pcall(closeAll)
					end,
				})
			end
		else
			Components.label({
				name = "DetailHint",
				parent = detail,
				text = loc:t("inventory.selectHint"),
				position = UDim2.fromOffset(12, 0),
				size = UDim2.fromOffset(base.bodyWidth - 24, detailHeight),
				textSize = 16,
				color = "muted",
				center = true,
				wrapped = true,
			})
		end

		-- Pagination footer.
		local footerY = detailTop + detailHeight + 8
		if footerY + 44 <= base.bodyHeight then
			Components.button({
				name = "PrevPage",
				parent = base.body,
				text = loc:t("common.prev"),
				position = UDim2.fromOffset(0, footerY),
				size = UDim2.fromOffset(120, 44),
				style = "ghost",
				audio = audio,
				selectionGroup = ctx.selectionGroup,
				onClick = function()
					if self.page > 1 then
						self.page -= 1
						refresh()
					end
				end,
			})
			Components.label({
				name = "PageLabel",
				parent = base.body,
				text = loc:t("common.page", { current = self.page, total = pageCount }),
				position = UDim2.fromOffset(128, footerY),
				size = UDim2.fromOffset(base.bodyWidth - 256, 44),
				textSize = 16,
				center = true,
				color = "muted",
			})
			Components.button({
				name = "NextPage",
				parent = base.body,
				text = loc:t("common.next"),
				position = UDim2.fromOffset(base.bodyWidth - 120, footerY),
				size = UDim2.fromOffset(120, 44),
				style = "ghost",
				audio = audio,
				selectionGroup = ctx.selectionGroup,
				onClick = function()
					if self.page < pageCount then
						self.page += 1
						refresh()
					end
				end,
			})
		end
	end

	local onChange = state:onChange(function()
		if base.open then
			refresh()
		end
	end)
	local offLoc = loc:onChange(function()
		if base.open then
			refresh()
		end
	end)

	function self.openTab(tab: string)
		if table.find(InventoryView.TABS, tab) ~= nil then
			self.tab = tab
			self.page = 1
			self.selectedId = nil
		end
	end

	function self.open()
		base.setOpen(true)
		refresh()
		if base.focusTarget ~= nil then
			Components.focus(base.focusTarget)
		end
	end

	function self.close()
		base.setOpen(false)
	end

	function self.isOpen(): boolean
		return base.open
	end

	function self.refresh()
		refresh()
	end

	self.gui = base.gui
	self.panel = base.panel
	self.overlay = base.overlay
	self._onChange = onChange
	self._offLoc = offLoc
	return self
end

return InventoryScreen
