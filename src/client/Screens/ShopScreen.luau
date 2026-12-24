--!strict
-- BLOCK EXPRESS — phase 8 Shop screen (GDD part 4 § 10 Boutique): 3 tabs (Cosmétiques, Pass,
-- Saison), Robux prices, explicit "no gameplay advantage" mention, Prism balance, Buy prompt
-- through ShopRequest, Equip through ShopEquip, owned/equipped states, localized FR/EN.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(script.Parent.Parent.UI.Theme)
local Components = require(script.Parent.Parent.UI.Components)
local ScreenBase = require(script.Parent.Parent.UI.ScreenBase)
local ShopDefs = require(ReplicatedStorage.Shared.UI.ShopDefs)

local ShopScreen = {}

local TAB_KEYS: { [string]: { tab: string, label: string, note: string? } } = {
	cosmetics = { tab = "cosmetics", label = "shop.tabCosmetics" },
	pass = { tab = "pass", label = "shop.tabPass", note = "shop.passNote" },
	season = { tab = "season", label = "shop.tabSeason", note = "shop.seasonNote" },
}

function ShopScreen.new(ctx: any): any
	local base = ScreenBase.create(ctx, {
		guiName = "BlockExpressShopScreen",
		titleKey = "shop.title",
		subtitleKey = "shop.subtitle",
		iconId = "nav_shop",
		preferredWidth = 860,
		preferredHeight = 660,
		displayOrder = 58,
	})
	local self: any = { id = "shop", tab = "cosmetics", page = 1 }
	local state = ctx.state
	local loc = ctx.loc
	local audio = ctx.audio

	local function refresh()
		if not base.open then
			return
		end
		base.refreshHeader()
		base.clearBody()
		local snapshot = state.snapshot
		local cosmetics = if type(snapshot) == "table" and type(snapshot.cosmetics) == "table"
			then snapshot.cosmetics
			else {}
		local prismes = math.max(0, math.floor(tonumber(cosmetics.prismes) or 0))
		Components.bar(base.body, {
			name = "PrismBar",
			position = UDim2.fromOffset(0, 0),
			width = base.bodyWidth,
			height = 28,
			fill = "gold",
			text = loc:t("shop.balance", { count = prismes }) .. " · " .. loc:t("shop.noAdvantage"),
			labelColor = "ink",
			textSize = 16,
		}).set(1)
		local tabDefs = { TAB_KEYS.cosmetics, TAB_KEYS.pass, TAB_KEYS.season }
		local tabWidth = math.floor((base.bodyWidth - 16) / 3)
		for index, def in tabDefs do
			Components.button({
				name = "Tab_" .. def.tab,
				parent = base.body,
				text = loc:t(def.label),
				position = UDim2.fromOffset((index - 1) * (tabWidth + 8), 38),
				size = UDim2.fromOffset(tabWidth, 44),
				style = if self.tab == def.tab then "primary" else "ghost",
				audio = audio,
				selectionGroup = ctx.selectionGroup,
				onClick = function()
					if self.tab ~= def.tab then
						self.tab = def.tab
						self.page = 1
						refresh()
					end
				end,
			})
		end
		local currentDef = TAB_KEYS[self.tab] or TAB_KEYS.cosmetics
		if currentDef.note ~= nil then
			Components.label({
				name = "TabNote",
				parent = base.body,
				text = loc:t(currentDef.note),
				position = UDim2.fromOffset(0, 86),
				size = UDim2.fromOffset(base.bodyWidth, 22),
				textSize = 16,
				color = "muted",
			})
		end
		local list = ShopDefs.itemsForTab(self.tab)
		local cols = if base.bodyWidth <= 600 then 1 else 2
		local pageSize = if cols == 1 then 3 else 4
		local pageCount = math.max(1, math.ceil(#list / pageSize))
		if self.page > pageCount then
			self.page = pageCount
		end
		local gridTop = 112
		local gap = 8
		local cardWidth = math.floor((base.bodyWidth - gap * (cols - 1)) / cols)
		local cardHeight = 148
		for index = (self.page - 1) * pageSize + 1, math.min(#list, self.page * pageSize) do
			local item = list[index]
			local localIndex = index - (self.page - 1) * pageSize - 1
			local column = localIndex % cols
			local row = math.floor(localIndex / cols)
			local owned = ShopDefs.isOwned(snapshot, item)
			local equipped = owned and ShopDefs.isEquipped(snapshot, item)
			local card = Instance.new("Frame")
			card.Name = "Item_" .. item.id
			card.Position = UDim2.fromOffset(column * (cardWidth + gap), gridTop + row * (cardHeight + gap))
			card.Size = UDim2.fromOffset(cardWidth, cardHeight)
			card.BackgroundColor3 = Theme.rgb("surface")
			card.BorderSizePixel = 0
			card.ZIndex = 3
			card.Parent = base.body
			Components.corner(card, 12)
			Components.stroke(card, if equipped then "gold" else "ink", if equipped then 3 else 2)
			Components.iconBadge(card, item.iconId, {
				position = UDim2.fromOffset(10, 10),
				size = 40,
				bg = "cream",
				zIndex = 4,
			})
			local nameLabel = Components.label({
				name = "ItemName",
				parent = card,
				text = loc:t(item.nameKey),
				position = UDim2.fromOffset(58, 8),
				size = UDim2.fromOffset(cardWidth - 68, 28),
				textSize = 18,
				bold = true,
				zIndex = 4,
			})
			nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
			local stateLabel = Components.label({
				name = "ItemState",
				parent = card,
				text = if equipped then loc:t("common.equipped") else if owned then loc:t("common.owned") else "",
				position = UDim2.fromOffset(58, 34),
				size = UDim2.fromOffset(cardWidth - 68, 20),
				textSize = 16,
				bold = true,
				color = if equipped then "gain" else "muted",
				zIndex = 4,
			})
			local _ = stateLabel
			local desc = Components.label({
				name = "ItemDesc",
				parent = card,
				text = loc:t(item.descKey),
				position = UDim2.fromOffset(10, 54),
				size = UDim2.fromOffset(cardWidth - 20, 38),
				textSize = 16,
				color = "ink",
				wrapped = true,
				alignY = Enum.TextYAlignment.Top,
				zIndex = 4,
			})
			desc.TextWrapped = true
			local buttonText
			local style
			if equipped then
				buttonText = loc:t("common.equipped")
				style = "ghost"
			elseif owned then
				buttonText = loc:t("shop.equip")
				style = "primary"
			else
				buttonText = loc:t("shop.buy") .. " · " .. loc:t("common.robux", { price = item.priceRobux })
				style = "gold"
			end
			local action = Components.button({
				name = "Buy_" .. item.id,
				parent = card,
				text = buttonText,
				position = UDim2.fromOffset(cardWidth - 160, cardHeight - 50),
				size = UDim2.fromOffset(150, 44),
				style = style,
				audio = audio,
				selectionGroup = ctx.selectionGroup,
				zIndex = 5,
				onClick = function()
					if item.free ~= true and not owned then
						state:requestPurchase(item.id)
					elseif owned and not equipped then
						state:equip(item.id)
					end
				end,
			})
			action:SetAttribute("ShopItemId", item.id)
			if equipped then
				action:SetAttribute("Disabled", true)
			end
			if base.focusTarget == nil then
				base.focusTarget = action
			end
		end
		if #list == 0 then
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
		if pageCount > 1 then
			local pageY = base.bodyHeight - 44
			Components.button({
				name = "PrevPage",
				parent = base.body,
				text = loc:t("common.prev"),
				position = UDim2.fromOffset(0, pageY),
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
				position = UDim2.fromOffset(128, pageY),
				size = UDim2.fromOffset(base.bodyWidth - 256, 44),
				textSize = 16,
				center = true,
				color = "muted",
			})
			Components.button({
				name = "NextPage",
				parent = base.body,
				text = loc:t("common.next"),
				position = UDim2.fromOffset(base.bodyWidth - 120, pageY),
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

return ShopScreen
