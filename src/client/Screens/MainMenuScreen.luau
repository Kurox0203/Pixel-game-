--!strict
-- BLOCK EXPRESS — phase 8 Main menu ("billet de train" panel, GDD part 4 § 10): profile card
-- (name, rank, XP, equipped title, playtime), access to every screen, invite friends and close.
-- Never interrupts the game (Escape / Close closes only the panel).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Components = require(script.Parent.Parent.UI.Components)
local ScreenBase = require(script.Parent.Parent.UI.ScreenBase)
local ShopDefs = require(ReplicatedStorage.Shared.UI.ShopDefs)

local MainMenuScreen = {}

local function formatPlaytime(seconds: number): string
	local total = math.max(0, math.floor(tonumber(seconds) or 0))
	local minutes = math.floor(total / 60)
	local hours = math.floor(minutes / 60)
	minutes = minutes % 60
	if hours > 0 then
		return string.format("%d h %02d", hours, minutes)
	end
	return string.format("%d min %02d s", minutes, total % 60)
end

function MainMenuScreen.new(ctx: any): any
	local base = ScreenBase.create(ctx, {
		guiName = "BlockExpressMainMenu",
		titleKey = "menu.title",
		subtitleKey = "menu.subtitle",
		iconId = "nav_menu",
		preferredWidth = 720,
		preferredHeight = 640,
		displayOrder = 55,
	})
	local self: any = { id = "menu" }
	local state = ctx.state
	local loc = ctx.loc

	local function profileCard(snapshot: any)
		local card = Instance.new("Frame")
		card.Name = "ProfileCard"
		card.Position = UDim2.fromOffset(0, 0)
		card.Size = UDim2.fromOffset(base.bodyWidth, 104)
		card.BackgroundColor3 = require(script.Parent.Parent.UI.Theme).rgb("surface")
		card.BorderSizePixel = 0
		card.Parent = base.body
		Components.corner(card, 12)
		Components.stroke(card, "ink", 2)
		local avatar = Components.iconBadge(card, "nav_train", {
			name = "ProfileAvatar",
			position = UDim2.fromOffset(12, 12),
			size = 56,
			bg = "coralDeep",
			color = "white",
		})
		local _ = avatar
		local profile = if type(snapshot) == "table" and type(snapshot.profile) == "table" then snapshot.profile else {}
		local progression = if type(snapshot) == "table" and type(snapshot.progression) == "table"
			then snapshot.progression
			else {}
		local name = Components.label({
			name = "ProfileName",
			parent = card,
			text = tostring(profile.name or "?"),
			position = UDim2.fromOffset(80, 8),
			size = UDim2.fromOffset(260, 28),
			textSize = 20,
			bold = true,
		})
		name.TextTruncate = Enum.TextTruncate.AtEnd
		local rank = Components.label({
			name = "ProfileRank",
			parent = card,
			text = loc:t("menu.rank", { rank = progression.rank or 1 })
				.. " · "
				.. tostring(progression.xp or 0)
				.. " XP",
			position = UDim2.fromOffset(80, 36),
			size = UDim2.fromOffset(260, 22),
			textSize = 16,
			color = "muted",
		})
		local _ = rank
		local _equipped = if type(snapshot) == "table"
				and type(snapshot.cosmetics) == "table"
				and type(snapshot.cosmetics.equipped) == "table"
			then snapshot.cosmetics.equipped.title
			else nil
		local item = ShopDefs.get(_equipped)
		local equippedTitle = ""
		if item ~= nil then
			equippedTitle = loc:t(item.nameKey)
		else
			equippedTitle = loc:t("menu.noTitle")
		end
		local titleText = Components.label({
			name = "ProfileTitle",
			parent = card,
			text = equippedTitle,
			position = UDim2.fromOffset(80, 60),
			size = UDim2.fromOffset(260, 22),
			textSize = 16,
			bold = true,
			color = "coralDeep",
		})
		titleText.TextTruncate = Enum.TextTruncate.AtEnd
		local playtime = Components.label({
			name = "ProfilePlaytime",
			parent = card,
			text = loc:t("menu.playtime", { time = formatPlaytime(profile.playtime) }),
			position = UDim2.fromOffset(base.bodyWidth - 252, 12),
			size = UDim2.fromOffset(240, 24),
			textSize = 16,
			alignX = Enum.TextXAlignment.Right,
			color = "muted",
		})
		local _ = playtime
		local xpText = string.format(
			"%d/%d XP",
			math.floor(tonumber(progression.xpIntoRank) or 0),
			math.max(1, tonumber(progression.xpForNext) or 1)
		)
		if progression.maxed == true then
			xpText = "MAX"
		end
		Components.bar(card, {
			name = "ProfileXpBar",
			position = UDim2.fromOffset(base.bodyWidth - 252, 52),
			width = 240,
			height = 24,
			fill = "coralDeep",
			text = xpText,
			labelColor = "white",
			textSize = 16,
		}).set(progression.progress or 0)
	end

	local function navButton(id: string, labelKey: string, iconId: string, column: number, row: number)
		local width = math.floor((base.bodyWidth - 16) / 2)
		local button = Components.button({
			name = "Menu_" .. id,
			parent = base.body,
			text = loc:t(labelKey),
			position = UDim2.fromOffset(column * (width + 16), 116 + row * 56),
			size = UDim2.fromOffset(width, 48),
			style = if column == 0 then "secondary" else "ghost",
			audio = ctx.audio,
			selectionGroup = ctx.selectionGroup,
			onClick = function()
				local openScreen = ctx.openScreen
				pcall(openScreen, id)
			end,
		})
		Components.icon(button, iconId, {
			position = UDim2.fromOffset(12, 8),
			size = UDim2.fromOffset(32, 32),
			textSize = 20,
			color = if column == 0 then "gold" else "ink",
			zIndex = 4,
		})
		button.TextXAlignment = Enum.TextXAlignment.Center
		return button
	end

	local function refresh()
		if not base.open then
			return
		end
		base.refreshHeader()
		base.clearBody()
		local snapshot = state.snapshot
		profileCard(snapshot)
		local entries = {
			{ id = "inventory", key = "menu.inventory", icon = "nav_inventory" },
			{ id = "map", key = "menu.map", icon = "nav_map" },
			{ id = "train", key = "menu.train", icon = "nav_train" },
			{ id = "bestiary", key = "menu.bestiary", icon = "nav_bestiary" },
			{ id = "shop", key = "menu.shop", icon = "nav_shop" },
			{ id = "quests", key = "menu.quests", icon = "nav_quests" },
			{ id = "settings", key = "menu.settings", icon = "nav_settings" },
			{ id = "upgrades", key = "nav.upgrades", icon = "item_hammer" },
		}
		for index, entry in entries do
			local column = (index - 1) % 2
			local row = math.floor((index - 1) / 2)
			local button = navButton(entry.id, entry.key, entry.icon, column, row)
			if index == 1 then
				base.focusTarget = button
			end
		end
		local invite = Components.button({
			name = "Menu_invite",
			parent = base.body,
			text = loc:t("menu.invite"),
			position = UDim2.fromOffset(0, 116 + 4 * 56 + 8),
			size = UDim2.fromOffset(base.bodyWidth, 48),
			style = "gold",
			audio = ctx.audio,
			selectionGroup = ctx.selectionGroup,
			onClick = function()
				state:fire("InviteRequest")
				ctx.notify(loc:t("menu.invite"), "info")
			end,
		})
		Components.icon(invite, "act_invite", {
			position = UDim2.fromOffset(12, 8),
			size = UDim2.fromOffset(32, 32),
			textSize = 20,
			zIndex = 4,
		})
	end

	local onChange
	onChange = state:onChange(function()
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

return MainMenuScreen
