--!strict
-- Harvest system: leaderstats (Éclats, Coffres), resource nodes with a hit budget and a chest
-- that opens once per player per expedition. Every trigger is validated on the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lifecycle = require(ReplicatedStorage.Shared.Core.Lifecycle)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local IslandBuilder = require(script.Parent.Parent.World.IslandBuilder)
local Validators = require(script.Parent.Parent.Security.Validators)

local PROTOTYPE = GameConfig.Prototype
local STAT_ECLATS = "Éclats"
local STAT_COFFRES = "Coffres"

export type HarvestApi = {
	reset: () -> (),
}

local HarvestService: Lifecycle.System = {
	name = "HarvestService",
}

local function ensureLeaderstats(player: Player): Folder
	local existing = player:FindFirstChild("leaderstats")
	local folder: Folder
	if existing ~= nil and existing:IsA("Folder") then
		folder = existing
	else
		if existing ~= nil then
			existing:Destroy()
		end
		folder = Instance.new("Folder")
		folder.Name = "leaderstats"
		folder.Parent = player
	end
	for _, statName in { STAT_ECLATS, STAT_COFFRES } do
		if folder:FindFirstChild(statName) == nil then
			local value = Instance.new("IntValue")
			value.Name = statName
			value.Value = 0
			value.Parent = folder
		end
	end
	return folder
end

local function addStat(player: Player, statName: string, amount: number)
	local folder = player:FindFirstChild("leaderstats")
	if folder == nil then
		return
	end
	local value = folder:FindFirstChild(statName)
	if value ~= nil and value:IsA("IntValue") then
		value.Value += amount
	end
end

HarvestService.init = function(context)
	local world = context.world :: IslandBuilder.World
	local guard = context.guard :: any
	local logger: any = context.logger.child("Harvest")
	local connections: { RBXScriptConnection } = {}

	for _, player in Players:GetPlayers() do
		ensureLeaderstats(player)
	end
	table.insert(
		connections,
		Players.PlayerAdded:Connect(function(player: Player)
			ensureLeaderstats(player)
		end)
	)

	local remainingHits: { number } = {}
	local chestOpenedBy: { [Player]: boolean } = {}
	local depletedColor = Color3.fromRGB(96, 96, 96)

	local function isExploring(): boolean
		local expedition = context.expedition
		if expedition == nil then
			return false
		end
		return expedition:getPhase() == "Exploring"
	end

	local function resetNodes()
		for index, node in world.nodes do
			remainingHits[index] = node.maxHits
			node.part.Color = node.color
			node.part:SetAttribute("HitsLeft", node.maxHits)
			node.prompt.Enabled = true
		end
	end

	local function reset()
		resetNodes()
		table.clear(chestOpenedBy)
	end

	local function onNodeTriggered(index: number, player: Player)
		local node = world.nodes[index]
		if node == nil then
			return
		end
		if not isExploring() then
			guard:notify(player, { text = "Le convoi n'est pas encore arrivé sur l'île.", kind = "info" })
			return
		end
		if not Validators.isNear(player, node.part.Position, PROTOTYPE.InteractionDistance + 4) then
			logger.warn("Rejected node trigger: player too far", { player = player.Name, node = node.part.Name })
			return
		end
		local remaining = remainingHits[index] or 0
		if remaining <= 0 then
			return
		end
		remaining -= 1
		remainingHits[index] = remaining
		node.part:SetAttribute("HitsLeft", remaining)
		local progress = 1 - remaining / node.maxHits
		node.part.Color = node.color:Lerp(depletedColor, progress)
		if remaining == 0 then
			node.prompt.Enabled = false
		end
		addStat(player, STAT_ECLATS, 1)
		guard:notify(player, {
			text = string.format(
				"%s : %d/%d (+1 %s)",
				node.resourceName,
				node.maxHits - remaining,
				node.maxHits,
				STAT_ECLATS
			),
			kind = "gain",
		})
	end

	local function onChestTriggered(player: Player)
		local chest = world.chest
		if not isExploring() then
			guard:notify(player, { text = "Le convoi n'est pas encore arrivé sur l'île.", kind = "info" })
			return
		end
		if not Validators.isNear(player, chest.part.Position, PROTOTYPE.InteractionDistance + 4) then
			logger.warn("Rejected chest trigger: player too far", { player = player.Name })
			return
		end
		if chestOpenedBy[player] then
			guard:notify(player, { text = "Coffre déjà ouvert pour cette expédition.", kind = "warn" })
			return
		end
		chestOpenedBy[player] = true
		addStat(player, STAT_COFFRES, 1)
		guard:notify(player, { text = "Coffre ouvert ! +1 Coffre", kind = "gain" })
		logger.info("Chest opened", { player = player.Name })
	end

	for index, node in world.nodes do
		table.insert(
			connections,
			node.prompt.Triggered:Connect(function(player: Player)
				onNodeTriggered(index, player)
			end)
		)
	end
	table.insert(
		connections,
		world.chest.prompt.Triggered:Connect(function(player: Player)
			onChestTriggered(player)
		end)
	)

	reset()

	local api: HarvestApi = { reset = reset }
	context.harvest = api

	context.harvestConnections = connections
	logger.info("Harvest system initialized", { nodes = #world.nodes })
end

HarvestService.stop = function(context)
	local connections: { RBXScriptConnection }? = context.harvestConnections
	if connections ~= nil then
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
	end
	context.harvestConnections = nil
	context.harvest = nil
end

return HarvestService
