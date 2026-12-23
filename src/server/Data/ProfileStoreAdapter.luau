--!strict
-- Player profile persistence for BLOCK EXPRESS (save v1; GDD part 2 § 6.11, GDD part 3 § 9.4).
--
-- Pure Luau at load time: the Roblox server injects the pinned ProfileStore library (Wally
-- package lm-loleris/profilestore, server realm) or a store object. Unit tests, headless runs
-- and the Studio fallback use the built-in in-memory store, which mimics the subset of the
-- ProfileStore API used here: StartSessionAsync, Profile.Data, Reconcile, Save, EndSession,
-- AddUserId and OnSessionEnd. Logs never contain profile keys or user ids.
--
--   local adapter = ProfileStoreAdapter.new({
--       profileStore = ProfileStore,   -- nil → in-memory store
--       storeName = "PlayerProfiles",
--       mock = isStudio,               -- real library: store.Mock (no live keys)
--       template = ProfileTemplate.new(),
--       migrate = function(data) return Migrations.migrate(data, ProfileTemplate.new()) end,
--   })

export type SaveReport = {
	attempted: number,
	saved: number,
	failed: number,
}

export type ReleaseReport = {
	released: number,
	failed: number,
	elapsedSeconds: number,
	timedOut: boolean,
}

export type Adapter = {
	autosaveSeconds: number,
	loadTimeoutSeconds: number,
	shutdownTimeoutSeconds: number,
	loadProfile: (Adapter, string, number?, (() -> boolean)?) -> (boolean, string?),
	getProfile: (Adapter, string) -> any?,
	saveProfile: (Adapter, string) -> boolean,
	releaseProfile: (Adapter, string) -> boolean,
	saveAll: (Adapter) -> SaveReport,
	releaseAll: (Adapter) -> ReleaseReport,
	stop: (Adapter) -> ReleaseReport,
	isLoaded: (Adapter, string) -> boolean,
	getSessionCount: (Adapter) -> number,
	isClosed: (Adapter) -> boolean,
}

export type Options = {
	profileStore: any?,
	store: any?,
	storeName: string?,
	mock: boolean?,
	template: any,
	migrate: ((any) -> any)?,
	clock: (() -> number)?,
	logger: any?,
	onSessionEnd: ((string) -> ())?,
	loadTimeoutSeconds: number?,
	autosaveSeconds: number?,
	shutdownTimeoutSeconds: number?,
}

export type MemoryStoreOptions = {
	failSave: boolean?,
}

export type MemoryStore = {
	StartSessionAsync: (MemoryStore, string, any?) -> any?,
	GetAsync: (MemoryStore, string) -> any?,
	Mock: any?,
	_backing: { [string]: any },
	_active: { [string]: any },
	_saves: number,
	_options: MemoryStoreOptions,
}

type Module = {
	AUTOSAVE_SECONDS: number,
	LOAD_TIMEOUT_SECONDS: number,
	SHUTDOWN_TIMEOUT_SECONDS: number,
	newMemoryStore: (any, { [string]: any }?, MemoryStoreOptions?) -> MemoryStore,
	new: (Options) -> Adapter,
}

local AUTOSAVE_SECONDS = 180
local LOAD_TIMEOUT_SECONDS = 20
local SHUTDOWN_TIMEOUT_SECONDS = 25

local function deepCopy(value: any, seen: { [any]: any }?): any
	if type(value) ~= "table" then
		return value
	end
	local memo = seen or {}
	local existing = memo[value]
	if existing ~= nil then
		return existing
	end
	local copy = {}
	memo[value] = copy
	for key, item in value :: { [any]: any } do
		copy[key] = deepCopy(item, memo)
	end
	return copy
end

local function newMemorySignal(): any
	return {
		_handlers = {},
		Connect = function(self: any, handler: () -> ())
			table.insert(self._handlers, handler)
			return {
				Disconnect = function()
					local index = table.find(self._handlers, handler)
					if index ~= nil then
						table.remove(self._handlers, index)
					end
				end,
			}
		end,
	}
end

local function fireMemorySignal(signal: any)
	local handlers = table.clone(signal._handlers)
	for _, handler in handlers do
		pcall(handler)
	end
end

local function createMemoryProfile(store: any, key: string, template: any): any
	local backing = store._backing
	local data = if backing[key] ~= nil then deepCopy(backing[key]) else deepCopy(template)
	local profile: any = {
		Key = key,
		Data = data,
		LastSavedData = deepCopy(data),
		_active = true,
		OnSessionEnd = newMemorySignal(),
	}
	profile.IsActive = function(self: any): boolean
		return self._active == true
	end
	profile.Reconcile = function(_self: any): ()
		-- The adapter runs Migrations.migrate right after load; nothing to reconcile here.
	end
	profile.AddUserId = function(_self: any, _userId: number): ()
		-- GDPR association is only meaningful on the live DataStore.
	end
	profile.RemoveUserId = function(_self: any, _userId: number): () end
	profile.Save = function(self: any): boolean
		if self._active ~= true then
			return false
		end
		if store._options.failSave == true then
			return false
		end
		store._backing[self.Key] = deepCopy(self.Data)
		self.LastSavedData = deepCopy(self.Data)
		store._saves += 1
		return true
	end
	profile.EndSession = function(self: any): ()
		if self._active ~= true then
			return
		end
		self:Save()
		self._active = false
		if store._active[self.Key] == self then
			store._active[self.Key] = nil
		end
		fireMemorySignal(self.OnSessionEnd)
	end
	return profile
end

local function newMemoryStore(template: any, backing: { [string]: any }?, options: MemoryStoreOptions?): MemoryStore
	if type(template) ~= "table" then
		error("ProfileStoreAdapter.newMemoryStore: template must be a table", 2)
	end
	local store: any = {
		_backing = backing or {},
		_active = {},
		_saves = 0,
		_options = options or {},
	}
	store.StartSessionAsync = function(_self: any, key: string, params: any?): any?
		if type(key) ~= "string" or key == "" then
			return nil
		end
		if type(params) == "table" and type(params.Cancel) == "function" then
			local ok, cancelled = pcall(params.Cancel)
			if ok and cancelled == true then
				return nil
			end
		end
		if store._active[key] ~= nil then
			return nil
		end
		local profile = createMemoryProfile(store, key, template)
		store._active[key] = profile
		return profile
	end
	store.GetAsync = function(_self: any, key: string): any?
		local saved = store._backing[key]
		if saved == nil then
			return nil
		end
		return deepCopy(saved)
	end
	store.Mock = store
	return store :: MemoryStore
end

local function new(options: Options): Adapter
	if type(options) ~= "table" then
		error("ProfileStoreAdapter.new expects an options table", 2)
	end
	if type(options.template) ~= "table" then
		error("ProfileStoreAdapter.new: options.template is required", 2)
	end

	local store = options.store
	if store == nil then
		if options.profileStore ~= nil then
			local library = options.profileStore
			if type(library.New) ~= "function" then
				error("ProfileStoreAdapter.new: profileStore.New is missing", 2)
			end
			store = library.New(options.storeName or "PlayerProfiles", options.template)
			if options.mock == true and store.Mock ~= nil then
				store = store.Mock
			end
		else
			store = newMemoryStore(options.template)
		end
	end
	if type(store.StartSessionAsync) ~= "function" then
		error("ProfileStoreAdapter.new: store must provide StartSessionAsync", 2)
	end

	local clock: () -> number = options.clock or os.clock
	local logger = options.logger
	local migrate = options.migrate
	local autosaveSeconds = options.autosaveSeconds or AUTOSAVE_SECONDS
	local loadTimeoutSeconds = options.loadTimeoutSeconds or LOAD_TIMEOUT_SECONDS
	local shutdownTimeoutSeconds = options.shutdownTimeoutSeconds or SHUTDOWN_TIMEOUT_SECONDS
	local sessions: { [string]: any } = {}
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

	local function countSessions(): number
		local count = 0
		for _ in sessions do
			count += 1
		end
		return count
	end

	local function handleSessionEnd(key: string)
		local session = sessions[key]
		if session == nil then
			return
		end
		sessions[key] = nil
		if session.releasing == true then
			return
		end
		log("warn", "profile session ended by store", nil)
		if type(options.onSessionEnd) == "function" then
			local ok = pcall(options.onSessionEnd, key)
			if not ok then
				log("error", "onSessionEnd callback failed", nil)
			end
		end
	end

	local adapter: Adapter = {
		autosaveSeconds = autosaveSeconds,
		loadTimeoutSeconds = loadTimeoutSeconds,
		shutdownTimeoutSeconds = shutdownTimeoutSeconds,
		loadProfile = function(
			_self: Adapter,
			_key: string,
			_userId: number?,
			_cancelSignal: (() -> boolean)?
		): (boolean, string?)
			error("unreachable")
		end,
		getProfile = function(_self: Adapter, _key: string): any?
			return nil
		end,
		saveProfile = function(_self: Adapter, _key: string): boolean
			return false
		end,
		releaseProfile = function(_self: Adapter, _key: string): boolean
			return false
		end,
		saveAll = function(_self: Adapter): SaveReport
			return { attempted = 0, saved = 0, failed = 0 }
		end,
		releaseAll = function(_self: Adapter): ReleaseReport
			return { released = 0, failed = 0, elapsedSeconds = 0, timedOut = false }
		end,
		stop = function(_self: Adapter): ReleaseReport
			return { released = 0, failed = 0, elapsedSeconds = 0, timedOut = false }
		end,
		isLoaded = function(_self: Adapter, _key: string): boolean
			return false
		end,
		getSessionCount = function(_self: Adapter): number
			return 0
		end,
		isClosed = function(_self: Adapter): boolean
			return closed
		end,
	}

	adapter.loadProfile = function(
		_self: Adapter,
		key: string,
		userId: number?,
		cancelSignal: (() -> boolean)?
	): (boolean, string?)
		if closed then
			return false, "closed"
		end
		if type(key) ~= "string" or key == "" then
			return false, "invalid_key"
		end
		if sessions[key] ~= nil then
			log("warn", "profile session already active", nil)
			return false, "already_active"
		end
		if cancelSignal ~= nil then
			local okCancel, cancelled = pcall(cancelSignal)
			if okCancel and cancelled == true then
				return false, "cancelled"
			end
		end

		local okStart, profile = pcall(function()
			if cancelSignal ~= nil then
				return store:StartSessionAsync(key, { Cancel = cancelSignal })
			end
			return store:StartSessionAsync(key)
		end)
		if not okStart then
			log("error", "profile load failed", { reason = "store_error" })
			return false, "store_error"
		end
		if profile == nil then
			log("warn", "profile session unavailable", nil)
			return false, "unavailable"
		end
		if cancelSignal ~= nil then
			local okCancel, cancelled = pcall(cancelSignal)
			if okCancel and cancelled == true then
				if type(profile.EndSession) == "function" then
					pcall(profile.EndSession, profile)
				end
				return false, "cancelled"
			end
		end

		if type(userId) == "number" and type(profile.AddUserId) == "function" then
			pcall(profile.AddUserId, profile, userId)
		end
		if type(profile.Reconcile) == "function" then
			pcall(profile.Reconcile, profile)
		end
		if type(migrate) == "function" then
			local okMigrate, migrated = pcall(migrate, profile.Data)
			if not okMigrate or type(migrated) ~= "table" then
				log(
					"error",
					"profile migration failed",
					{ reason = if okMigrate then "invalid_result" else "migration_error" }
				)
				if type(profile.EndSession) == "function" then
					pcall(profile.EndSession, profile)
				end
				return false, "migration_failed"
			end
			profile.Data = migrated
		end

		local session: any = { profile = profile, releasing = false }
		sessions[key] = session
		if profile.OnSessionEnd ~= nil and type(profile.OnSessionEnd.Connect) == "function" then
			local signal: any = profile.OnSessionEnd
			local connect: any = signal.Connect
			local okConnect, connection = pcall(connect, signal, function()
				handleSessionEnd(key)
			end)
			if okConnect then
				session.connection = connection
			end
		end
		log("info", "profile loaded", { sessions = countSessions() })
		return true, nil
	end

	adapter.getProfile = function(_self: Adapter, key: string): any?
		local session = sessions[key]
		if session == nil then
			return nil
		end
		local profile = session.profile
		if type(profile.IsActive) == "function" then
			local ok, active = pcall(profile.IsActive, profile)
			if not ok or active == false then
				sessions[key] = nil
				return nil
			end
		end
		return profile.Data
	end

	adapter.saveProfile = function(_self: Adapter, key: string): boolean
		local session = sessions[key]
		if session == nil then
			return false
		end
		local profile = session.profile
		if type(profile.Save) ~= "function" then
			return false
		end
		local ok, result = pcall(profile.Save, profile)
		if not ok or result == false then
			log("warn", "profile save failed", { reason = if ok then "save_returned_false" else "save_error" })
			return false
		end
		return true
	end

	adapter.releaseProfile = function(_self: Adapter, key: string): boolean
		local session = sessions[key]
		if session == nil then
			return false
		end
		sessions[key] = nil
		session.releasing = true
		if session.connection ~= nil and type(session.connection.Disconnect) == "function" then
			pcall(session.connection.Disconnect, session.connection)
		end
		local profile = session.profile
		if type(profile.EndSession) == "function" then
			local ok = pcall(profile.EndSession, profile)
			if not ok then
				log("error", "profile release failed", nil)
				return false
			end
		end
		return true
	end

	adapter.saveAll = function(_self: Adapter): SaveReport
		local keys: { string } = {}
		for key in sessions do
			table.insert(keys, key)
		end
		local saved = 0
		local failed = 0
		for _, key in keys do
			if adapter.saveProfile(adapter, key) then
				saved += 1
			else
				failed += 1
			end
		end
		return { attempted = #keys, saved = saved, failed = failed }
	end

	adapter.releaseAll = function(_self: Adapter): ReleaseReport
		local startedAt = clock()
		local keys: { string } = {}
		for key in sessions do
			table.insert(keys, key)
		end
		local released = 0
		local failed = 0
		for _, key in keys do
			if adapter.releaseProfile(adapter, key) then
				released += 1
			else
				failed += 1
			end
		end
		local elapsed = math.max(0, clock() - startedAt)
		local timedOut = elapsed > shutdownTimeoutSeconds
		if timedOut then
			log("warn", "profile shutdown exceeded the time budget", { elapsedSeconds = elapsed })
		end
		return { released = released, failed = failed, elapsedSeconds = elapsed, timedOut = timedOut }
	end

	adapter.stop = function(_self: Adapter): ReleaseReport
		closed = true
		return adapter.releaseAll(adapter)
	end

	adapter.isLoaded = function(_self: Adapter, key: string): boolean
		return sessions[key] ~= nil
	end

	adapter.getSessionCount = function(_self: Adapter): number
		return countSessions()
	end

	return adapter
end

local ProfileStoreAdapter: Module = {
	AUTOSAVE_SECONDS = AUTOSAVE_SECONDS,
	LOAD_TIMEOUT_SECONDS = LOAD_TIMEOUT_SECONDS,
	SHUTDOWN_TIMEOUT_SECONDS = SHUTDOWN_TIMEOUT_SECONDS,
	newMemoryStore = newMemoryStore,
	new = new,
}

return ProfileStoreAdapter
