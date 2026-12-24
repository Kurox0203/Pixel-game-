--!strict
-- BLOCK EXPRESS — phase 8 illustrated biome map (GDD part 4 § 10 Carte des biomes): 5 nodes
-- linked by the main rail, locked/unlocked state, resource and Echo previews, access conditions,
-- "Choisir comme destination" (unlocked + convoy chief) and "Voir les conditions".

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(script.Parent.Parent.UI.Theme)
local Components = require(script.Parent.Parent.UI.Components)
local ScreenBase = require(script.Parent.Parent.UI.ScreenBase)
local BiomeMapView = require(ReplicatedStorage.Shared.UI.BiomeMapView)
local Strings = require(ReplicatedStorage.Shared.UI.Strings)

local BiomeMapScreen = {}

local TONE_COLORS: { [string]: string } = {
	nature = "nature",
	crystal = "crystal",
	ice = "ice",
	sky = "sky",
	fire = "fire",
}

function BiomeMapScreen.new(ctx: any): any
	local base = ScreenBase.create(ctx, {
		guiName = "BlockExpressMapScreen",
		titleKey = "map.title",
		subtitleKey = "map.subtitle",
		iconId = "nav_map",
		preferredWidth = 880,
		preferredHeight = 660,
		displayOrder = 57,
	})
	local self: any = { id = "map", selectedId = "Foret" }
	local state = ctx.state
	local loc = ctx.loc
	local audio = ctx.audio

	local function snapshot(): any
		return state.snapshot
	end

	local function convoyPhase(): string
		local snap = snapshot()
		local convoy = if type(snap) == "table" and type(snap.convoy) == "table" then snap.convoy else {}
		return tostring(convoy.phase or "Station")
	end

	local function isChief(): boolean
		local snap = snapshot()
		local convoy = if type(snap) == "table" and type(snap.convoy) == "table" then snap.convoy else {}
		return convoy.isChief == true or convoyPhase() == "Station"
	end

	local function refresh()
		if not base.open then
			return
		end
		base.refreshHeader()
		base.clearBody()
		local snap = snapshot()
		local nodes = BiomeMapView.nodes(snap)
		local segments = BiomeMapView.segments(nodes)
		local canvasWidth = math.floor(base.bodyWidth * 0.56)
		local canvasHeight = base.bodyHeight
		local canvas = Instance.new("Frame")
		canvas.Name = "MapCanvas"
		canvas.Position = UDim2.fromOffset(0, 0)
		canvas.Size = UDim2.fromOffset(canvasWidth, canvasHeight)
		canvas.BackgroundColor3 = Theme.rgb("surface")
		canvas.BorderSizePixel = 0
		canvas.Parent = base.body
		Components.corner(canvas, 12)
		Components.stroke(canvas, "ink", 2)
		Components.label({
			name = "RouteLabel",
			parent = canvas,
			text = loc:t("map.route"),
			position = UDim2.fromOffset(12, 8),
			size = UDim2.fromOffset(canvasWidth - 24, 24),
			textSize = 16,
			bold = true,
			color = "muted",
		})
		for index, segment in segments do
			local x1 = segment.fromX * canvasWidth
			local y1 = segment.fromY * canvasHeight
			local x2 = segment.toX * canvasWidth
			local y2 = segment.toY * canvasHeight
			local dx = x2 - x1
			local dy = y2 - y1
			local length = math.max(8, math.sqrt(dx * dx + dy * dy))
			local line = Instance.new("Frame")
			line.Name = "Route_" .. tostring(index)
			line.AnchorPoint = Vector2.new(0.5, 0.5)
			line.Position = UDim2.fromOffset(math.floor((x1 + x2) / 2), math.floor((y1 + y2) / 2))
			line.Size = UDim2.fromOffset(math.floor(length), 6)
			line.BackgroundColor3 = Theme.rgb("ink")
			line.BorderSizePixel = 0
			line.Rotation = math.deg(math.atan2(dy, dx))
			line.ZIndex = 2
			line.Parent = canvas
		end
		local selected = BiomeMapView.get(nodes, self.selectedId) or nodes[1]
		self.selectedId = selected.id
		local nodeButtons: { [string]: TextButton } = {}
		for _, node in nodes do
			local width = math.min(132, math.floor(canvasWidth * 0.3))
			local button = Components.button({
				name = "Node_" .. node.id,
				parent = canvas,
				text = loc:t(node.nameKey),
				position = UDim2.fromOffset(math.floor(node.x * canvasWidth), math.floor(node.y * canvasHeight)),
				size = UDim2.fromOffset(width, 56),
				anchorPoint = Vector2.new(0.5, 0.5),
				style = if node.unlocked then "secondary" else "ghost",
				bg = if node.unlocked then (TONE_COLORS[node.tone] or "teal") else "off",
				textColor = if node.unlocked then "white" else "ink",
				stroke = if node.id == self.selectedId then "gold" else "ink",
				wrapped = true,
				textSize = 16,
				audio = audio,
				selectionGroup = ctx.selectionGroup,
				zIndex = 4,
				onClick = function()
					self.selectedId = node.id
					refresh()
				end,
			})
			if node.id == selected.id then
				button:SetAttribute("Selected", true)
			end
			Components.icon(button, if node.unlocked then "status_check" else "status_lock", {
				position = UDim2.fromOffset(6, 16),
				size = UDim2.fromOffset(24, 24),
				textSize = 16,
				color = if node.unlocked then "white" else "muted",
				zIndex = 5,
			})
			nodeButtons[node.id] = button
			if node.id == self.selectedId then
				base.focusTarget = button
			end
		end

		-- Side panel with selected node details, previews and conditions.
		local sideX = canvasWidth + 12
		local sideWidth = base.bodyWidth - sideX
		local side = Instance.new("Frame")
		side.Name = "NodePanel"
		side.Position = UDim2.fromOffset(sideX, 0)
		side.Size = UDim2.fromOffset(sideWidth, base.bodyHeight)
		side.BackgroundColor3 = Theme.rgb("surface")
		side.BorderSizePixel = 0
		side.Parent = base.body
		Components.corner(side, 12)
		Components.stroke(side, "ink", 2)

		local title = Components.label({
			name = "NodeTitle",
			parent = side,
			text = loc:t(selected.nameKey),
			position = UDim2.fromOffset(12, 10),
			size = UDim2.fromOffset(sideWidth - 24, 30),
			textSize = 22,
			bold = true,
			font = Theme.font("title"),
		})
		title.TextTruncate = Enum.TextTruncate.AtEnd
		Components.label({
			name = "NodeStatus",
			parent = side,
			text = loc:t(if selected.unlocked then "common.unlocked" else "common.locked") .. " · " .. loc:t(
				if selected.playable then "map.worldAvailable" else "map.worldSoon"
			),
			position = UDim2.fromOffset(12, 42),
			size = UDim2.fromOffset(sideWidth - 24, 24),
			textSize = 16,
			bold = true,
			color = if selected.unlocked then "gain" else "muted",
		})
		local resourceNames: { string } = {}
		local resourcesList: any = selected.resources
		for _, resourceId in resourcesList do
			local resolved: string = tostring(loc:t("res." .. tostring(resourceId)))
			resourceNames[#resourceNames + 1] = resolved
		end
		local resourcesLabel = Components.label({
			name = "NodeResources",
			parent = side,
			text = loc:t("map.resources", { list = table.concat(resourceNames, ", ") }),
			position = UDim2.fromOffset(12, 74),
			size = UDim2.fromOffset(sideWidth - 24, 72),
			textSize = 16,
			wrapped = true,
			alignY = Enum.TextYAlignment.Top,
		})
		resourcesLabel.TextWrapped = true
		local echoNames: { string } = {}
		for _, echoId in selected.echoes do
			local key = "echo." .. echoId
			echoNames[#echoNames + 1] = if Strings.hasKey(loc.language, key) then loc:t(key) else echoId
		end
		local echoesLabel = Components.label({
			name = "NodeEchoes",
			parent = side,
			text = loc:t("map.echoes", { list = table.concat(echoNames, ", ") }),
			position = UDim2.fromOffset(12, 150),
			size = UDim2.fromOffset(sideWidth - 24, 48),
			textSize = 16,
			wrapped = true,
			alignY = Enum.TextYAlignment.Top,
		})
		echoesLabel.TextWrapped = true
		local conditionText = loc:t(selected.conditionKey, {
			core = if selected.coreId ~= nil then loc:t("item." .. selected.coreId) else "",
			ticket = if selected.ticketId ~= nil then loc:t("item." .. selected.ticketId) else "",
		})
		local conditionLabel = Components.label({
			name = "NodeCondition",
			parent = side,
			text = loc:t("map.conditionsTitle") .. " : " .. conditionText,
			position = UDim2.fromOffset(12, 206),
			size = UDim2.fromOffset(sideWidth - 24, 72),
			textSize = 16,
			color = "muted",
			wrapped = true,
			alignY = Enum.TextYAlignment.Top,
		})
		conditionLabel.TextWrapped = true

		local allowed, reason = BiomeMapView.canChoose(selected, isChief())
		local chooseButton = Components.button({
			name = "ChooseButton",
			parent = side,
			text = loc:t("map.choose"),
			position = UDim2.fromOffset(12, base.bodyHeight - 166),
			size = UDim2.fromOffset(sideWidth - 24, 48),
			style = if allowed then "primary" else "ghost",
			audio = audio,
			selectionGroup = ctx.selectionGroup,
			onClick = function()
				local okNow, why = BiomeMapView.canChoose(selected, isChief())
				if not okNow then
					if why == "chief_only" then
						ctx.notify(loc:t("map.chiefOnly"), "warn")
					else
						ctx.notify(loc:t("departure.lockedBiome"), "warn")
					end
					return
				end
				ctx.destination = selected.id
				ctx.notify(loc:t("map.currentDestination", { biome = loc:t(selected.nameKey) }), "gain")
				refresh()
			end,
		})
		if not allowed then
			chooseButton:SetAttribute("Disabled", true)
			chooseButton:SetAttribute("DisabledReason", reason or "locked")
		end
		if ctx.destination == selected.id then
			chooseButton:SetAttribute("Chosen", true)
		end
		Components.button({
			name = "OpenBoardButton",
			parent = side,
			text = loc:t("map.openBoard"),
			position = UDim2.fromOffset(12, base.bodyHeight - 110),
			size = UDim2.fromOffset(sideWidth - 24, 48),
			style = "secondary",
			audio = audio,
			selectionGroup = ctx.selectionGroup,
			onClick = function()
				local openScreen = ctx.openScreen
				pcall(openScreen, "departure")
			end,
		})
		Components.label({
			name = "DestinationLabel",
			parent = side,
			text = loc:t("map.currentDestination", {
				biome = loc:t("biome." .. tostring(ctx.destination or "Foret")),
			}),
			position = UDim2.fromOffset(12, base.bodyHeight - 56),
			size = UDim2.fromOffset(sideWidth - 24, 44),
			textSize = 16,
			color = "coralDeep",
			bold = true,
			wrapped = true,
		})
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

	function self.open(selectId: string?)
		if selectId ~= nil and BiomeMapView.get(BiomeMapView.nodes(state.snapshot), selectId) ~= nil then
			self.selectedId = selectId
		end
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

return BiomeMapScreen
