--!strict
-- TrainService — player profiles and train data for BLOCK EXPRESS (save v1).
--
-- The pure runtime (TrainService.newRuntime) is tested under Lune and holds the save rules:
--   * one profile per player key, loaded through ProfileStoreAdapter;
--   * never an empty profile: a failed load returns false and the player is not registered;
--   * immediate save after a profile mutation (TrainService.updateProfile);
--   * periodic autosave sweep every 180 s, final save + release on leave or shutdown;
--   * profile session ended by the store → player mapping cleared (the Roblox glue kicks).
--
-- The Roblox lifecycle (init/start/stop) wires Players, RunService.Heartbeat, game:BindToClose
-- and the pinned ProfileStore library (Wally lm-loleris/profilestore, ServerPackages). When the
-- library is absent (Studio without packages, headless tests) it falls back to the in-memory
-- store. Studio mode uses store.Mock so live DataStore keys are never touched.
-- Train assembly from the profile (colors, tiers) comes with the next phase 2 task.

export type RuntimeLogger = {
	info: (string, any?) -> (),
	warn: (string, any?) -> (),
	error: (string, any?) -> (),
}

export type RuntimeOptions = {
	adapter: any,
	logger: any?,
	clock: (() -> number)?,
	onSessionEnd: ((string) -> ())?,
}

export type Runtime = {
	addPlayer: (Runtime, string, number?) -> (boolean, string?),
	removePlayer: (Runtime, string) -> boolean,
	getProfile: (Runtime, string) -> any?,
	saveProfile: (Runtime, string) -> boolean,
	updateProfile: (Runtime, string, (any) -> ()) -> (boolean, string?),
	getTrain: (Runtime, string) -> any?,
	autosave: (Runtime) -> any,
	shutdown: (Runtime) -> any,
	handleSessionEnd: (Runtime, string) -> (),
	getLoadedCount: (Runtime) -> number,
	isLoaded: (Runtime, string) -> boolean,
}

type RuntimeState = {
	userId: number?,
	loadedAt: number,
}

local function trainView(data: any): any
	if type(data) ~= "table" then
		return nil
	end
	local wagons: { [string]: any } = {}
	if type(data.wagons) == "table" then
		for key, wagon in data.wagons do
			if key ~= "loadout" and type(wagon) == "table" then
				wagons[key] = {
					owned = wagon.owned == true,
					level = if type(wagon.level) == "number" then wagon.level else 0,
				}
			end
		end
	end
	local loadout: { string } = {}
	if type(data.wagons) == "table" and type(data.wagons.loadout) == "table" then
		for _, name in data.wagons.loadout do
			if type(name) == "string" then
				table.insert(loadout, name)
			end
		end
	end
	local tier = 0
	if type(data.locomotive) == "table" and type(data.locomotive.tier) == "number" then
		tier = data.locomotive.tier
	end
	local palettes: { [string]: any } = {}
	if type(data.appearance) == "table" and type(data.appearance.palettes) == "table" then
		for owner, palette in data.appearance.palettes do
			if type(owner) == "string" and type(palette) == "table" then
				local copy: any = {}
				for channel, color in palette do
					if type(channel) == "string" and type(color) == "table" then
						copy[channel] = { r = color.r, g = color.g, b = color.b }
					end
				end
				palettes[owner] = copy
			end
		end
	end
	local expositionSlots: { string } = {}
	if type(data.exposition) == "table" and type(data.exposition.slots) == "table" then
		for _, echoId in data.exposition.slots do
			if type(echoId) == "string" then
				table.insert(expositionSlots, echoId)
			end
		end
	end
	return {
		tier = tier,
		loadout = loadout,
		wagons = wagons,
		appearance = { palettes = palettes },
		exposition = { slots = expositionSlots },
	}
end

local TrainService: any = {
	name = "TrainService",
	AUTOSAVE_SECONDS = 180,
	LOAD_TIMEOUT_SECONDS = 20,
	SHUTDOWN_TIMEOUT_SECONDS = 25,
}
TrainService.trainView = trainView

function TrainService.newRuntime(options: RuntimeOptions): Runtime
	if type(options) ~= "table" or options.adapter == nil then
		error("TrainService.newRuntime expects options.adapter", 2)
	end
	local adapter = options.adapter
	local logger = options.logger
	local clock: () -> number = options.clock or os.clock
	local players: { [string]: RuntimeState } = {}
	local closed = false

	local function log(method: string, message: string, fields: any?)
		if logger == nil then
			return
		end
		local fn = logger[method]
		if type(fn) == "function" then
			fn(message, fields)
		end
	end

	local runtime: any = {}

	local function handleSessionEnd(key: string)
		if players[key] == nil then
			return
		end
		players[key] = nil
		log("warn", "profile session ended; player mapping cleared", nil)
		if type(options.onSessionEnd) == "function" then
			pcall(options.onSessionEnd, key)
		end
	end
	runtime.handleSessionEnd = function(_self: Runtime, key: string)
		handleSessionEnd(key)
	end

	runtime.addPlayer = function(_self: Runtime, key: string, userId: number?): (boolean, string?)
		if closed then
			return false, "closed"
		end
		if type(key) ~= "string" or key == "" then
			return false, "invalid_key"
		end
		if players[key] ~= nil then
			return false, "already_loaded"
		end
		local ok, reason = adapter:loadProfile(key, userId, function()
			return closed
		end)
		if not ok then
			log("warn", "profile load failed", { reason = reason or "unknown" })
			return false, reason or "load_failed"
		end
		players[key] = { userId = userId, loadedAt = clock() }
		log("info", "profile loaded", { loaded = #runtime.getLoadedKeys(_self) })
		return true, nil
	end

	runtime.removePlayer = function(_self: Runtime, key: string): boolean
		if players[key] == nil then
			return false
		end
		players[key] = nil
		local ok = adapter:releaseProfile(key)
		log("info", "profile released", { released = ok })
		return ok
	end

	runtime.getProfile = function(_self: Runtime, key: string): any?
		if players[key] == nil then
			return nil
		end
		return adapter:getProfile(key)
	end

	runtime.saveProfile = function(_self: Runtime, key: string): boolean
		if players[key] == nil then
			return false
		end
		return adapter:saveProfile(key)
	end

	runtime.updateProfile = function(_self: Runtime, key: string, mutate: (any) -> ()): (boolean, string?)
		if closed then
			return false, "closed"
		end
		if players[key] == nil then
			return false, "profile_not_loaded"
		end
		local data = adapter:getProfile(key)
		if data == nil then
			return false, "profile_not_loaded"
		end
		local ok, err = pcall(mutate, data)
		if not ok then
			log("error", "profile mutation failed", { error = tostring(err) })
			return false, "mutation_failed"
		end
		if not adapter:saveProfile(key) then
			log("warn", "immediate save failed", nil)
			return false, "save_failed"
		end
		return true, nil
	end

	runtime.getTrain = function(_self: Runtime, key: string): any?
		return trainView(runtime.getProfile(_self, key))
	end

	runtime.autosave = function(_self: Runtime): any
		local report = adapter:saveAll()
		log("info", "profile autosave", { attempted = report.attempted, saved = report.saved, failed = report.failed })
		return report
	end

	runtime.shutdown = function(_self: Runtime): any
		if closed then
			return { released = 0, failed = 0, elapsedSeconds = 0, timedOut = false }
		end
		closed = true
		local report = adapter:stop()
		table.clear(players)
		log("info", "profiles flushed on shutdown", { released = report.released, failed = report.failed })
		return report
	end

	runtime.getLoadedKeys = function(_self: Runtime): { string }
		local keys: { string } = {}
		for key in players do
			table.insert(keys, key)
		end
		table.sort(keys)
		return keys
	end

	runtime.getLoadedCount = function(_self: Runtime): number
		local count = 0
		for _ in players do
			count += 1
		end
		return count
	end

	runtime.isLoaded = function(_self: Runtime, key: string): boolean
		return players[key] ~= nil and adapter:isLoaded(key) == true
	end

	return runtime :: Runtime
end

local function resolveProfileStore(): any?
	local serverScriptService = game:GetService("ServerScriptService")
	local packages = serverScriptService:FindFirstChild("ServerPackages")
	if packages == nil then
		return nil
	end
	local module = packages:FindFirstChild("ProfileStore")
	if module == nil or not module:IsA("ModuleScript") then
		return nil
	end
	local ok, result = pcall(require, module :: ModuleScript)
	if ok then
		return result
	end
	return nil
end

local function playerKey(player: any): string
	return "Player_" .. tostring(player.UserId)
end
TrainService.playerKey = playerKey

function TrainService.init(context: any)
	local logger: any = context.logger.child("Train")
	local profileTemplate = require(script.Parent.Parent.Data.ProfileTemplate)
	local migrations = require(script.Parent.Parent.Data.Migrations)
	local profileStoreAdapter = require(script.Parent.Parent.Data.ProfileStoreAdapter)

	local runService = game:GetService("RunService")
	local isStudio = runService:IsStudio() == true
	local profileStoreLib = resolveProfileStore()
	local useMock = isStudio or profileStoreLib == nil

	local runtime: any = nil
	local adapter = profileStoreAdapter.new({
		profileStore = profileStoreLib,
		storeName = "PlayerProfiles",
		mock = useMock,
		template = profileTemplate.new(),
		migrate = function(raw: any)
			return migrations.migrate(raw, profileTemplate.new())
		end,
		logger = logger,
		onSessionEnd = function(key: string)
			if runtime ~= nil then
				runtime:handleSessionEnd(key)
			end
		end,
	})
	runtime = TrainService.newRuntime({
		adapter = adapter,
		logger = logger,
		onSessionEnd = function(key: string)
			local player = (context.playerByKey :: any)[key]
			if player ~= nil then
				pcall(function()
					player:Kick("Ton profil a été chargé sur un autre serveur. Reviens dans quelques instants.")
				end)
			end
		end,
	})

	context.trainRuntime = runtime
	context.trainAdapter = adapter
	context.playerByKey = {}
	context.trainConnections = {}
	logger.info("Train system initialized", { mock = useMock })
end

function TrainService.start(context: any)
	local logger: any = context.logger.child("Train")
	local runtime: Runtime = context.trainRuntime
	local adapter: any = context.trainAdapter
	local playersService = game:GetService("Players")
	local runService = game:GetService("RunService")
	local playerByKey: { [string]: any } = context.playerByKey
	local connections: { RBXScriptConnection } = context.trainConnections

	local function onPlayerAdded(player: any)
		local key = playerKey(player)
		playerByKey[key] = player
		local userId = if type(player.UserId) == "number" then player.UserId else 0
		local ok, reason = runtime:addPlayer(key, userId)
		if not ok and player.Parent == playersService then
			pcall(function()
				player:Kick("Profil indisponible (" .. tostring(reason) .. "). Reviens dans quelques instants.")
			end)
		end
	end

	local function onPlayerRemoving(player: any)
		local key = playerKey(player)
		playerByKey[key] = nil
		runtime:removePlayer(key)
	end

	table.insert(connections, playersService.PlayerAdded:Connect(onPlayerAdded))
	table.insert(connections, playersService.PlayerRemoving:Connect(onPlayerRemoving))
	for _, player in playersService:GetPlayers() do
		onPlayerAdded(player)
	end

	-- Autosave sweep every 180 s (GDD part 2 § 6.11).
	local elapsed = 0
	local autosaveSeconds = if type(adapter.autosaveSeconds) == "number" then adapter.autosaveSeconds else 180
	table.insert(
		connections,
		runService.Heartbeat:Connect(function(dt: number)
			elapsed += math.clamp(dt, 0, 1)
			if elapsed >= autosaveSeconds then
				elapsed = 0
				runtime:autosave()
			end
		end)
	)

	-- Final save and release of every profile when the server shuts down (25 s budget).
	pcall(function()
		game:BindToClose(function()
			runtime:shutdown()
		end)
	end)

	logger.info("Train system started", { profiles = runtime:getLoadedCount() })
end

function TrainService.stop(context: any)
	local connections: { RBXScriptConnection }? = context.trainConnections
	if connections ~= nil then
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
	end
	local runtime: Runtime? = context.trainRuntime
	if runtime ~= nil then
		runtime:shutdown()
	end
	context.playerByKey = {}
	context.logger.child("Train").info("Train system stopped")
end

return TrainService
