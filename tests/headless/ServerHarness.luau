-- Boots the real BLOCK EXPRESS server entry point (src/server/init.server.luau) inside FakeRoblox.
-- The harness talks to the server only like a client or an exploiter could: through prompt
-- signals, player characters and the replicated ExpeditionState attributes. It never calls into
-- service internals.

local FakeRoblox = require("./FakeRoblox")
local ModuleLoader = require("./ModuleLoader")

local DEFAULT_STEP = 1 / 30
local PHASE_TIMEOUT = 120

local Harness = {}
Harness.__index = function(self, key)
	-- The train is rebuilt from the chief profile on departure: always read the live model.
	if key == "train" then
		return rawget(self, "host").workspace:FindFirstChild("ActiveTrain")
	end
	return rawget(Harness, key)
end

function Harness.new(options)
	local opts = options or {}
	local host = FakeRoblox.new()
	local loader = ModuleLoader.new(host)

	local replicatedStorage = host:getService("ReplicatedStorage")
	loader:mount(replicatedStorage, "src/shared", "Shared")
	local serverScriptService = host:getService("ServerScriptService")
	local serverScript = loader:mount(serverScriptService, "src/server", "Server")

	-- Test hook run after the services exist and before the server boots (for example to create
	-- ReplicatedStorage.Assets.VoxelModels templates before the world is built).
	if opts.setup ~= nil then
		opts.setup(host, loader)
	end

	for _, name in opts.players or {} do
		host:addPlayer(name)
	end

	local serverContext = loader:require(serverScript)

	local self = setmetatable({
		host = host,
		loader = loader,
		players = host.players,
		phaseHistory = { "Station" },
		lastPhase = "Station",
		context = serverContext,
	}, Harness)

	self.stateFolder = replicatedStorage:FindFirstChild("ExpeditionState")
	if self.stateFolder == nil then
		error("headless harness: server bootstrap did not create ReplicatedStorage.ExpeditionState")
	end
	self.world = host.workspace:FindFirstChild("GrayBoxWorld")
	self.station = if self.world ~= nil then self.world:FindFirstChild("Station") else nil
	self.island = if self.world ~= nil then self.world:FindFirstChild("Island") else nil
	self.remotes = replicatedStorage:FindFirstChild("Remotes")
	self.lastPhase = self.stateFolder:GetAttribute("Phase")
	self.phaseHistory = { self.lastPhase }
	return self
end

function Harness:addPlayer(name)
	return self.host:addPlayer(name)
end

function Harness:setLatency(seconds)
	self.host:setLatency(seconds)
end

function Harness:fireRemote(player, eventName, ...)
	self.host:fireRemote(player, eventName, ...)
	self:recordPhase()
end

function Harness:remote(eventName)
	if self.remotes == nil then
		return nil
	end
	return self.remotes:FindFirstChild(eventName)
end

-- Returns the client events emitted by FireClient, optionally filtered by player and/or name.
function Harness:clientEvents(player, eventName)
	local out = {}
	for _, entry in self.host.clientEvents do
		if (player == nil or entry.player == player) and (eventName == nil or entry.event == eventName) then
			table.insert(out, entry)
		end
	end
	return out
end

function Harness:phase()
	return self.stateFolder:GetAttribute("Phase")
end

function Harness:attribute(name)
	return self.stateFolder:GetAttribute(name)
end

function Harness:recordPhase()
	local phase = self:phase()
	if phase ~= self.lastPhase then
		self.lastPhase = phase
		table.insert(self.phaseHistory, phase)
	end
end

function Harness:step(dt)
	self.host:step(dt or DEFAULT_STEP)
	self:recordPhase()
end

function Harness:advance(seconds, dt)
	local stepDt = dt or DEFAULT_STEP
	local remaining = seconds
	while remaining > 1e-9 do
		local current = math.min(stepDt, remaining)
		self:step(current)
		remaining -= current
	end
end

function Harness:advanceUntil(predicate, maxSeconds, label)
	local limit = maxSeconds or PHASE_TIMEOUT
	local elapsed = 0
	while not predicate() do
		if elapsed >= limit then
			error(
				string.format(
					"headless harness: timeout after %.1fs waiting for %s (phase=%s)",
					limit,
					label or "condition",
					tostring(self:phase())
				),
				2
			)
		end
		self:step(DEFAULT_STEP)
		elapsed += DEFAULT_STEP
	end
	return elapsed
end

function Harness:advanceUntilPhase(target, maxSeconds)
	return self:advanceUntil(function()
		return self:phase() == target
	end, maxSeconds, "phase " .. target)
end

function Harness:wait(seconds)
	self.host:wait(seconds)
end

function Harness:prompt(part)
	local prompt = part:FindFirstChildOfClass("ProximityPrompt")
	if prompt == nil then
		error("headless harness: no ProximityPrompt under " .. tostring(part.Name), 2)
	end
	return prompt
end

function Harness:trigger(prompt, player)
	-- Fires the prompt signal directly. Engine-side checks (Enabled, hold duration, distance)
	-- are skipped on purpose so the test exercises the server-side validation instead.
	prompt.Triggered:Fire(player)
	self:recordPhase()
end

function Harness:joinPrompt()
	local board = self.station:FindFirstChild("DepartureBoard")
	return board:FindFirstChild("JoinConvoyPrompt")
end

function Harness:rootOf(player)
	local character = player.Character
	if character == nil then
		error("headless harness: player has no character", 2)
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root == nil then
		error("headless harness: character has no HumanoidRootPart", 2)
	end
	return root
end

function Harness:rootPosition(player)
	return self:rootOf(player).Position
end

function Harness:movePlayer(player, x, y, z)
	self:rootOf(player).CFrame = self.host.CFrame.new(x, y, z)
end

function Harness:moveNear(player, part)
	local position = part.Position
	self:movePlayer(player, position.X, position.Y + 1, position.Z - 3)
end

function Harness:stat(player, statName)
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats == nil then
		return nil
	end
	local value = leaderstats:FindFirstChild(statName)
	if value == nil then
		return nil
	end
	return value.Value
end

function Harness:notifications(player)
	return self.host.notifications[player] or {}
end

function Harness:clearNotifications(player)
	self.host.notifications[player] = {}
end

function Harness:lastNotification(player)
	local list = self:notifications(player)
	return list[#list]
end

return Harness
