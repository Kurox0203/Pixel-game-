--!strict
-- BLOCK EXPRESS — phase 8 Loot summary screen (GDD part 4 § 10 flux complémentaires): resources
-- gained, items/blueprints, XP, expeditions/chests/tames counters and "Continuer". Shown
-- automatically when a convoy returns to the station with loot (LootDiff between departure and
-- return snapshots), or manually via openWith(summary).

local Theme = require(script.Parent.Parent.UI.Theme)
local Components = require(script.Parent.Parent.UI.Components)
local ScreenBase = require(script.Parent.Parent.UI.ScreenBase)

local LootScreen = {}

function LootScreen.new(ctx: any): any
	local base = ScreenBase.create(ctx, {
		guiName = "BlockExpressLootScreen",
		titleKey = "loot.title",
		subtitleKey = "loot.subtitle",
		iconId = "act_loot",
		preferredWidth = 760,
		preferredHeight = 640,
		displayOrder = 62,
	})
	local self: any = { id = "loot", summary = nil }
	local loc = ctx.loc
	local audio = ctx.audio

	local function refresh()
		if not base.open then
			return
		end
		base.refreshHeader()
		base.clearBody()
		local summary = self.summary
		if type(summary) ~= "table" or summary.hasLoot ~= true then
			Components.label({
				name = "LootEmpty",
				parent = base.body,
				text = loc:t("loot.none"),
				position = UDim2.fromOffset(0, 0),
				size = UDim2.fromOffset(base.bodyWidth, 80),
				textSize = 18,
				center = true,
				color = "muted",
				wrapped = true,
			})
		else
			local y = 0
			Components.label({
				name = "ResourcesTitle",
				parent = base.body,
				text = loc:t("loot.resources"),
				position = UDim2.fromOffset(0, y),
				size = UDim2.fromOffset(base.bodyWidth, 24),
				textSize = 18,
				bold = true,
				color = "coralDeep",
			})
			y += 28
			local cols = if base.bodyWidth <= 600 then 1 else 2
			local colWidth = math.floor((base.bodyWidth - (cols - 1) * 8) / cols)
			local resources = summary.resources or {}
			if #resources == 0 then
				Components.label({
					name = "NoResources",
					parent = base.body,
					text = loc:t("common.empty"),
					position = UDim2.fromOffset(0, y),
					size = UDim2.fromOffset(base.bodyWidth, 28),
					textSize = 16,
					color = "muted",
				})
				y += 32
			else
				for index, entry in resources do
					local column = (index - 1) % cols
					local row = math.floor((index - 1) / cols)
					local rowFrame = Instance.new("Frame")
					rowFrame.Name = "LootResource_" .. entry.id
					rowFrame.Position = UDim2.fromOffset(column * (colWidth + 8), y + row * 32)
					rowFrame.Size = UDim2.fromOffset(colWidth, 28)
					rowFrame.BackgroundColor3 = Theme.rgb("surface")
					rowFrame.BorderSizePixel = 0
					rowFrame.Parent = base.body
					Components.corner(rowFrame, 6)
					Components.icon(rowFrame, entry.id, {
						position = UDim2.fromOffset(4, 2),
						size = UDim2.fromOffset(24, 24),
						textSize = 16,
					})
					local nameLabel = Components.label({
						name = "Name",
						parent = rowFrame,
						text = loc:t("res." .. entry.id),
						position = UDim2.fromOffset(32, 0),
						size = UDim2.fromOffset(colWidth - 100, 28),
						textSize = 16,
					})
					nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
					Components.label({
						name = "Amount",
						parent = rowFrame,
						text = "+" .. tostring(entry.amount),
						position = UDim2.fromOffset(colWidth - 68, 0),
						size = UDim2.fromOffset(60, 28),
						textSize = 16,
						bold = true,
						alignX = Enum.TextXAlignment.Right,
						color = "gain",
					})
				end
				local rows = math.ceil(#resources / cols)
				y += rows * 32 + 8
			end

			Components.label({
				name = "ItemsTitle",
				parent = base.body,
				text = loc:t("loot.items"),
				position = UDim2.fromOffset(0, y),
				size = UDim2.fromOffset(base.bodyWidth, 24),
				textSize = 18,
				bold = true,
				color = "coralDeep",
			})
			y += 28
			local items = summary.items or {}
			if #items == 0 then
				Components.label({
					name = "NoItems",
					parent = base.body,
					text = loc:t("common.empty"),
					position = UDim2.fromOffset(0, y),
					size = UDim2.fromOffset(base.bodyWidth, 28),
					textSize = 16,
					color = "muted",
				})
				y += 32
			else
				for index = 1, math.min(#items, 5) do
					local entry = items[index]
					local nameKey = "item." .. tostring(entry.id)
					Components.label({
						name = "LootItem_" .. entry.id,
						parent = base.body,
						text = string.format("+%d %s", tonumber(entry.amount) or 0, loc:t(nameKey)),
						position = UDim2.fromOffset(0, y + (index - 1) * 28),
						size = UDim2.fromOffset(base.bodyWidth, 26),
						textSize = 16,
						bold = true,
					})
				end
				y += math.min(#items, 5) * 28 + 8
			end

			Components.label({
				name = "XpLabel",
				parent = base.body,
				text = loc:t("loot.xp", { xp = tonumber(summary.xp) or 0 }),
				position = UDim2.fromOffset(0, y),
				size = UDim2.fromOffset(base.bodyWidth, 26),
				textSize = 18,
				bold = true,
				color = "gold",
			})
			y += 30
			Components.label({
				name = "StatsLabel",
				parent = base.body,
				text = loc:t("loot.expeditions", { count = summary.expeditions or 0 }) .. " · " .. loc:t(
					"loot.chests",
					{ count = summary.chests or 0 }
				) .. " · " .. loc:t("loot.tames", { count = summary.tames or 0 }),
				position = UDim2.fromOffset(0, y),
				size = UDim2.fromOffset(base.bodyWidth, 28),
				textSize = 16,
				color = "ink",
				wrapped = true,
			})
		end
		local continueButton = Components.button({
			name = "ContinueButton",
			parent = base.body,
			text = loc:t("loot.continue"),
			position = UDim2.fromOffset(0, base.bodyHeight - 52),
			size = UDim2.fromOffset(base.bodyWidth, 52),
			style = "primary",
			audio = audio,
			selectionGroup = ctx.selectionGroup,
			onClick = function()
				local closeAll = ctx.closeAll
				pcall(closeAll)
			end,
		})
		base.focusTarget = continueButton
	end

	local offLoc = loc:onChange(function()
		if base.open then
			refresh()
		end
	end)

	function self.openWith(summary: any)
		self.summary = summary
		base.setOpen(true)
		refresh()
		if base.focusTarget ~= nil then
			Components.focus(base.focusTarget)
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
	self._offLoc = offLoc
	return self
end

return LootScreen
