--!strict
-- BLOCK EXPRESS — phase 8 Departure board (GDD part 4 § 10 flux complémentaires): destination,
-- convoy phase and countdown, passenger list, bonus, chief, "Lancer le convoi", "Départ
-- immédiat", "Rejoindre" (boarding only) and map shortcut. Reads live ExpeditionState attributes
-- so countdown and phase stay in sync without reloading.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Theme = require(script.Parent.Parent.UI.Theme)
local Components = require(script.Parent.Parent.UI.Components)
local ScreenBase = require(script.Parent.Parent.UI.ScreenBase)
local BiomeMapView = require(ReplicatedStorage.Shared.UI.BiomeMapView)

local DepartureBoardScreen = {}

function DepartureBoardScreen.new(ctx: any): any
	local base = ScreenBase.create(ctx, {
		guiName = "BlockExpressDepartureBoard",
		titleKey = "departure.title",
		subtitleKey = "departure.subtitle",
		iconId = "nav_train",
		preferredWidth = 800,
		preferredHeight = 620,
		displayOrder = 54,
	})
	local self: any = { id = "departure" }
	local state = ctx.state
	local loc = ctx.loc
	local audio = ctx.audio
	local heartbeat: RBXScriptConnection? = nil
	local lastKey = ""

	local function readLive(): any
		local snap = state.snapshot
		local convoy = if type(snap) == "table" and type(snap.convoy) == "table" then snap.convoy else {}
		local live = {
			phase = tostring(convoy.phase or "Station"),
			biomeId = tostring(convoy.biomeId or "Foret"),
			chiefName = tostring(convoy.chiefName or ""),
			members = tonumber(convoy.members) or 0,
			passengers = tonumber(convoy.passengers) or 0,
			bonusPercent = tonumber(convoy.bonusPercent) or 0,
			countdown = tonumber(convoy.countdown) or 0,
			returnEta = tonumber(convoy.returnEta) or 0,
			memberList = if type(convoy.memberList) == "table" then convoy.memberList else {},
		}
		local folder = ReplicatedStorage:FindFirstChild("ExpeditionState")
		if folder ~= nil then
			local function attr(name: string, fallback: any): any
				local value = folder:GetAttribute(name)
				if value ~= nil then
					return value
				end
				return fallback
			end
			live.phase = tostring(attr("Phase", live.phase))
			live.biomeId = tostring(attr("BiomeId", live.biomeId))
			live.chiefName = tostring(attr("ChiefName", live.chiefName))
			live.members = tonumber(attr("ConvoyMembers", live.members)) or live.members
			live.passengers = tonumber(attr("ConvoyPassengers", live.passengers)) or live.passengers
			live.bonusPercent = tonumber(attr("ConvoyBonusPercent", live.bonusPercent)) or live.bonusPercent
			live.countdown = tonumber(attr("Countdown", live.countdown)) or live.countdown
			live.returnEta = tonumber(attr("ReturnEta", live.returnEta)) or live.returnEta
			local rawList = folder:GetAttribute("ConvoyMemberList")
			if type(rawList) == "string" and rawList ~= "" then
				local names: { string } = {}
				for name in string.gmatch(rawList, "[^,]+") do
					local trimmed = string.match(name, "^%s*(.-)%s*$")
					if trimmed ~= nil and trimmed ~= "" then
						table.insert(names, trimmed)
					end
				end
				live.memberList = names
			end
		end
		return live
	end

	local function refresh()
		if not base.open then
			return
		end
		base.refreshHeader()
		base.clearBody()
		local live = readLive()
		local snap = state.snapshot
		local destination = ctx.destination or "Foret"
		local nodes = BiomeMapView.nodes(snap)
		local node = BiomeMapView.get(nodes, destination)
		local destinationName = if node ~= nil then loc:t(node.nameKey) else destination

		local card = Instance.new("Frame")
		card.Name = "ConvoyCard"
		card.Position = UDim2.fromOffset(0, 0)
		card.Size = UDim2.fromOffset(base.bodyWidth, 300)
		card.BackgroundColor3 = Theme.rgb("ink")
		card.BorderSizePixel = 0
		card.Parent = base.body
		Components.corner(card, 12)
		Components.stroke(card, "gold", 2)

		local destinationLabel = Components.label({
			name = "DestinationLabel",
			parent = card,
			text = loc:t("departure.destination", { biome = destinationName }),
			position = UDim2.fromOffset(14, 10),
			size = UDim2.fromOffset(base.bodyWidth - 28, 30),
			textSize = 22,
			bold = true,
			font = Theme.font("title"),
			color = "gold",
		})
		destinationLabel.TextTruncate = Enum.TextTruncate.AtEnd

		local phaseText = ""
		if live.phase == "Station" then
			phaseText = loc:t("departure.phaseStation")
		elseif live.phase == "Boarding" then
			phaseText = loc:t("departure.phaseBoarding")
				.. " · "
				.. loc:t("departure.countdown", { count = math.max(0, math.ceil(live.countdown)) })
		else
			local eta = if live.returnEta > 0 then live.returnEta else math.max(0, math.ceil(live.countdown))
			phaseText = loc:t("departure.traveling", { count = math.max(0, math.floor(eta)) })
		end
		Components.label({
			name = "PhaseStatus",
			parent = card,
			text = phaseText,
			position = UDim2.fromOffset(14, 42),
			size = UDim2.fromOffset(base.bodyWidth - 28, 28),
			textSize = 18,
			bold = true,
			color = "cream",
		})
		Components.label({
			name = "PassengerCount",
			parent = card,
			text = loc:t("departure.passengers", { members = live.members })
				.. " · "
				.. loc:t("departure.bonus", { bonus = live.bonusPercent }),
			position = UDim2.fromOffset(14, 76),
			size = UDim2.fromOffset(base.bodyWidth - 28, 24),
			textSize = 16,
			color = "cream",
		})
		Components.label({
			name = "ChiefLabel",
			parent = card,
			text = loc:t("departure.chief", {
				chief = if live.chiefName ~= "" then live.chiefName else "—",
			}),
			position = UDim2.fromOffset(14, 102),
			size = UDim2.fromOffset(base.bodyWidth - 28, 24),
			textSize = 16,
			color = "cream",
		})
		local membersText = if #live.memberList > 0
			then table.concat(live.memberList, ", ")
			else loc:t("departure.noMembers")
		local membersLabel = Components.label({
			name = "MembersLabel",
			parent = card,
			text = loc:t("departure.members", { list = membersText }),
			position = UDim2.fromOffset(14, 130),
			size = UDim2.fromOffset(base.bodyWidth - 28, 72),
			textSize = 16,
			color = "cream",
			wrapped = true,
			alignY = Enum.TextYAlignment.Top,
		})
		membersLabel.TextWrapped = true
		if live.phase == "Station" then
			Components.label({
				name = "BoardHint",
				parent = card,
				text = if node ~= nil and not node.playable
					then loc:t("departure.unavailableBiome")
					else loc:t("departure.waiting"),
				position = UDim2.fromOffset(14, 214),
				size = UDim2.fromOffset(base.bodyWidth - 28, 68),
				textSize = 16,
				color = "gold",
				wrapped = true,
				alignY = Enum.TextYAlignment.Top,
			})
		end

		-- Action buttons.
		local buttonY = 312
		local launchWidth = math.floor((base.bodyWidth - 24) / 3)
		local launch = Components.button({
			name = "LaunchButton",
			parent = base.body,
			text = loc:t("departure.launch"),
			position = UDim2.fromOffset(0, buttonY),
			size = UDim2.fromOffset(launchWidth, 52),
			style = if live.phase == "Station" then "primary" else "ghost",
			audio = audio,
			selectionGroup = ctx.selectionGroup,
			onClick = function()
				if live.phase ~= "Station" then
					ctx.notify(loc:t("departure.waiting"), "info")
					return
				end
				local currentNodes = BiomeMapView.nodes(state.snapshot)
				local selected = BiomeMapView.get(currentNodes, ctx.destination or "Foret")
				if selected == nil or not selected.unlocked then
					ctx.notify(loc:t("departure.lockedBiome"), "warn")
					return
				end
				if not selected.playable then
					ctx.notify(loc:t("departure.unavailableBiome"), "warn")
					return
				end
				state:fire("DepartRequest", {
					biomeId = selected.id,
					openToAll = true,
					immediate = false,
				})
				lastKey = ""
				refresh()
			end,
		})
		if live.phase ~= "Station" then
			launch:SetAttribute("Disabled", true)
		end
		local immediate = Components.button({
			name = "ImmediateButton",
			parent = base.body,
			text = loc:t("departure.immediate"),
			position = UDim2.fromOffset(launchWidth + 12, buttonY),
			size = UDim2.fromOffset(launchWidth, 52),
			style = if live.phase == "Station" then "gold" else "ghost",
			audio = audio,
			selectionGroup = ctx.selectionGroup,
			onClick = function()
				if live.phase ~= "Station" then
					return
				end
				local currentNodes = BiomeMapView.nodes(state.snapshot)
				local selected = BiomeMapView.get(currentNodes, ctx.destination or "Foret")
				if selected == nil or not selected.unlocked then
					ctx.notify(loc:t("departure.lockedBiome"), "warn")
					return
				end
				if not selected.playable then
					ctx.notify(loc:t("departure.unavailableBiome"), "warn")
					return
				end
				state:fire("DepartRequest", {
					biomeId = selected.id,
					openToAll = true,
					immediate = true,
				})
				lastKey = ""
				refresh()
			end,
		})
		if live.phase ~= "Station" then
			immediate:SetAttribute("Disabled", true)
		end
		local join = Components.button({
			name = "JoinButton",
			parent = base.body,
			text = if live.phase == "Boarding" then loc:t("departure.join") else loc:t("departure.joinUnavailable"),
			position = UDim2.fromOffset((launchWidth + 12) * 2, buttonY),
			size = UDim2.fromOffset(launchWidth, 52),
			style = if live.phase == "Boarding" then "secondary" else "ghost",
			audio = audio,
			selectionGroup = ctx.selectionGroup,
			onClick = function()
				if live.phase ~= "Boarding" then
					ctx.notify(loc:t("departure.joinUnavailable"), "info")
					return
				end
				state:fire("ConvoyJoin")
			end,
		})
		if live.phase ~= "Boarding" then
			join:SetAttribute("Disabled", true)
		end
		local mapButton = Components.button({
			name = "MapButton",
			parent = base.body,
			text = loc:t("menu.map"),
			position = UDim2.fromOffset(0, buttonY + 64),
			size = UDim2.fromOffset(base.bodyWidth, 48),
			style = "ghost",
			audio = audio,
			selectionGroup = ctx.selectionGroup,
			onClick = function()
				local openScreen = ctx.openScreen
				pcall(openScreen, "map")
			end,
		})
		local _ = mapButton
		base.focusTarget = if live.phase == "Station"
			then launch
			elseif live.phase == "Boarding" then join
			else mapButton
	end

	local function liveKey(): string
		local live = readLive()
		return table.concat({
			live.phase,
			tostring(math.ceil(live.countdown)),
			tostring(math.floor(live.returnEta)),
			tostring(live.members),
			tostring(live.passengers),
			tostring(live.bonusPercent),
			live.chiefName,
			table.concat(live.memberList, ","),
			live.biomeId,
			tostring(ctx.destination or "Foret"),
		}, "|")
	end

	local onChange = state:onChange(function()
		lastKey = ""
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
		lastKey = liveKey()
		base.setOpen(true)
		refresh()
		state:requestSync()
		if base.focusTarget ~= nil then
			Components.focus(base.focusTarget)
		end
		if heartbeat == nil then
			heartbeat = RunService.Heartbeat:Connect(function()
				if not base.open then
					return
				end
				local key = liveKey()
				if key ~= lastKey then
					lastKey = key
					refresh()
				end
			end)
		end
	end

	function self.close()
		base.setOpen(false)
		if heartbeat ~= nil then
			heartbeat:Disconnect()
			heartbeat = nil
		end
	end

	function self.isOpen(): boolean
		return base.open
	end

	function self.refresh()
		lastKey = liveKey()
		refresh()
	end

	self.gui = base.gui
	self.panel = base.panel
	self.overlay = base.overlay
	self._onChange = onChange
	self._offLoc = offLoc
	return self
end

return DepartureBoardScreen
