local Migrations = require("../../src/server/Data/Migrations")
local ProfileStoreAdapter = require("../../src/server/Data/ProfileStoreAdapter")
local ProfileTemplate = require("../../src/server/Data/ProfileTemplate")

local function newLogger()
	local entries = {}
	local function record(level)
		return function(message, fields)
			table.insert(entries, { level = level, message = tostring(message), fields = fields })
		end
	end
	return {
		entries = entries,
		info = record("info"),
		warn = record("warn"),
		error = record("error"),
	}
end

local function collectStrings(value, out, seen)
	if type(value) == "string" then
		table.insert(out, value)
	elseif type(value) == "table" and not seen[value] then
		seen[value] = true
		for key, item in value do
			collectStrings(key, out, seen)
			collectStrings(item, out, seen)
		end
	end
end

local function logText(logger)
	local parts = {}
	for _, entry in logger.entries do
		table.insert(parts, entry.level .. ":" .. entry.message)
		collectStrings(entry.fields, parts, {})
	end
	return table.concat(parts, "\n")
end

local function hasLog(logger, level, fragment)
	for _, entry in logger.entries do
		if entry.level == level and string.find(entry.message, fragment, 1, true) ~= nil then
			return true
		end
	end
	return false
end

return function(t)
	t:test("memory store and adapter: defaults, save, release and load round trip", function()
		local template = ProfileTemplate.new()
		local backing = {}
		local store = ProfileStoreAdapter.newMemoryStore(template, backing)
		local adapter = ProfileStoreAdapter.new({ store = store, template = template })
		t:equal(adapter.autosaveSeconds, 180, "autosave period is 180 s")
		t:equal(adapter.loadTimeoutSeconds, 20, "load timeout is 20 s")
		t:equal(adapter.shutdownTimeoutSeconds, 25, "shutdown budget is 25 s")

		local ok, err = adapter:loadProfile("Player_1", 1001)
		t:isTrue(ok, tostring(err))
		t:equal(adapter:getSessionCount(), 1)
		t:isTrue(adapter:isLoaded("Player_1"))
		local profile = adapter:getProfile("Player_1")
		t:equal(profile.schema, 1)
		t:equal(profile.resources.BoisDeSylve, 0)

		profile.resources.BoisDeSylve = 7
		profile.locomotive.tier = 2
		t:isTrue(adapter:saveProfile("Player_1"))
		t:equal(backing["Player_1"].resources.BoisDeSylve, 7)
		t:equal(backing["Player_1"].locomotive.tier, 2)
		t:isTrue(adapter:releaseProfile("Player_1"))
		t:equal(adapter:getSessionCount(), 0)
		t:isFalse(adapter:isLoaded("Player_1"))
		t:isNil(adapter:getProfile("Player_1"))

		-- New store + adapter on the same backing table simulates a server restart.
		local store2 = ProfileStoreAdapter.newMemoryStore(template, backing)
		local adapter2 = ProfileStoreAdapter.new({ store = store2, template = template })
		t:isTrue(adapter2:loadProfile("Player_1", 1001))
		local loaded = adapter2:getProfile("Player_1")
		t:equal(loaded.resources.BoisDeSylve, 7)
		t:equal(loaded.locomotive.tier, 2)
		t:equal(loaded.items.toolTier, 0, "defaults still present after reload")
	end)

	t:test("load migrates a partial legacy profile and never hands out an empty one", function()
		local template = ProfileTemplate.new()
		local backing = { Player_2 = { resources = { BoisDeSylve = 5 }, locomotive = { tier = 1 } } }
		local adapter = ProfileStoreAdapter.new({
			store = ProfileStoreAdapter.newMemoryStore(template, backing),
			template = template,
			migrate = function(raw)
				return Migrations.migrate(raw, template)
			end,
		})
		t:isTrue(adapter:loadProfile("Player_2", 2))
		local data = adapter:getProfile("Player_2")
		t:equal(data.schema, 1)
		t:equal(data.resources.BoisDeSylve, 5)
		t:equal(data.resources.Sporange, 0)
		t:equal(data.locomotive.tier, 1)
		t:equal(data.items.toolTier, 0)
		t:isTrue(adapter:releaseProfile("Player_2"))

		local logger = newLogger()
		local storeFail = ProfileStoreAdapter.newMemoryStore(template, {})
		local failAdapter = ProfileStoreAdapter.new({
			store = storeFail,
			template = template,
			migrate = function()
				error("bad data")
			end,
			logger = logger,
		})
		local ok, reason = failAdapter:loadProfile("Player_3", 3003)
		t:isFalse(ok, "migration failure refuses the profile")
		t:equal(reason, "migration_failed")
		t:equal(failAdapter:getSessionCount(), 0)
		t:isNil(failAdapter:getProfile("Player_3"))
		t:isNil(storeFail._active["Player_3"], "store session was ended on migration failure")
		t:isTrue(hasLog(logger, "error", "migration failed"))
		local text = logText(logger)
		t:isTrue(string.find(text, "Player_3", 1, true) == nil, "logs contain no profile key")
		t:isTrue(string.find(text, "3003", 1, true) == nil, "logs contain no user id")
	end)

	t:test("store failures, duplicate sessions, cancel and stop are handled", function()
		local template = ProfileTemplate.new()
		local nilStore = {
			StartSessionAsync = function()
				return nil
			end,
		}
		local a = ProfileStoreAdapter.new({ store = nilStore, template = template })
		local ok, reason = a:loadProfile("k")
		t:isFalse(ok)
		t:equal(reason, "unavailable")
		t:isNil(a:getProfile("k"))

		local errorStore = {
			StartSessionAsync = function()
				error("datastore down")
			end,
		}
		local b = ProfileStoreAdapter.new({ store = errorStore, template = template })
		local ok2, reason2 = b:loadProfile("k")
		t:isFalse(ok2)
		t:equal(reason2, "store_error")

		local store = ProfileStoreAdapter.newMemoryStore(template)
		local c = ProfileStoreAdapter.new({ store = store, template = template })
		t:isTrue(c:loadProfile("k"))
		local ok3, reason3 = c:loadProfile("k")
		t:isFalse(ok3)
		t:equal(reason3, "already_active")

		-- A second adapter on the same store is locked out while c holds the session.
		local d = ProfileStoreAdapter.new({ store = store, template = template })
		local ok4, reason4 = d:loadProfile("k")
		t:isFalse(ok4)
		t:equal(reason4, "unavailable")
		t:isTrue(c:releaseProfile("k"))
		t:isTrue(d:loadProfile("k"))

		local e = ProfileStoreAdapter.new({ store = ProfileStoreAdapter.newMemoryStore(template), template = template })
		local ok5, reason5 = e:loadProfile("k", 1, function()
			return true
		end)
		t:isFalse(ok5)
		t:equal(reason5, "cancelled")
		t:equal(e:getSessionCount(), 0)

		local report = d:stop()
		t:equal(report.released, 1)
		t:equal(report.failed, 0)
		t:isTrue(d:isClosed())
		local ok6, reason6 = d:loadProfile("k2")
		t:isFalse(ok6)
		t:equal(reason6, "closed")
		t:isFalse(d:saveProfile("unknown"))
		t:isFalse(d:releaseProfile("unknown"))
	end)

	t:test("save failures and autosave sweep report exact counts", function()
		local template = ProfileTemplate.new()
		local backing = {}
		local failingStore = ProfileStoreAdapter.newMemoryStore(template, backing, { failSave = true })
		local logger = newLogger()
		local adapter = ProfileStoreAdapter.new({ store = failingStore, template = template, logger = logger })
		t:isTrue(adapter:loadProfile("Player_A", 1001))
		t:isTrue(adapter:loadProfile("Player_B", 1002))
		adapter:getProfile("Player_A").resources.Sporange = 3
		local save = adapter:saveAll()
		t:equal(save.attempted, 2)
		t:equal(save.saved, 0)
		t:equal(save.failed, 2)
		t:isNil(backing["Player_A"], "failed saves leave the store untouched")
		t:isFalse(adapter:saveProfile("Player_A"))
		t:isTrue(hasLog(logger, "warn", "profile save failed"))
		local text = logText(logger)
		t:isTrue(string.find(text, "Player_A", 1, true) == nil, "logs contain no profile key")
		t:isTrue(string.find(text, "1001", 1, true) == nil, "logs contain no user id")

		local backing2 = {}
		local working = ProfileStoreAdapter.new({
			store = ProfileStoreAdapter.newMemoryStore(template, backing2),
			template = template,
		})
		t:isTrue(working:loadProfile("Player_A", 1001))
		t:isTrue(working:loadProfile("Player_B", 1002))
		working:getProfile("Player_A").resources.Sporange = 4
		working:getProfile("Player_B").locomotive.tier = 1
		local sweep = working:saveAll()
		t:equal(sweep.attempted, 2)
		t:equal(sweep.saved, 2)
		t:equal(sweep.failed, 0)
		t:equal(backing2["Player_A"].resources.Sporange, 4)
		t:equal(backing2["Player_B"].locomotive.tier, 1)
	end)

	t:test("session ended by the store clears the session and fires onSessionEnd; own release does not", function()
		local template = ProfileTemplate.new()
		local store = ProfileStoreAdapter.newMemoryStore(template)
		local ended = {}
		local adapter = ProfileStoreAdapter.new({
			store = store,
			template = template,
			onSessionEnd = function(key)
				table.insert(ended, key)
			end,
		})
		t:isTrue(adapter:loadProfile("Player_X", 1))
		t:isTrue(adapter:loadProfile("Player_Y", 2))
		local profileX = store._active["Player_X"]
		profileX:EndSession()
		t:equal(#ended, 1, "one unexpected session end")
		t:equal(ended[1], "Player_X")
		t:equal(adapter:getSessionCount(), 1)
		t:isNil(adapter:getProfile("Player_X"))
		t:isFalse(adapter:isLoaded("Player_X"))
		t:isTrue(adapter:releaseProfile("Player_Y"))
		t:equal(#ended, 1, "our own release does not call the unexpected-end hook")
		t:equal(adapter:getSessionCount(), 0)
	end)

	t:test("injected ProfileStore library: mock mode, live mode and user id association", function()
		local template = ProfileTemplate.new()
		local realStore = ProfileStoreAdapter.newMemoryStore(template)
		local mockStore = ProfileStoreAdapter.newMemoryStore(template)
		realStore.Mock = mockStore
		local createdName = nil
		local addedIds = {}
		local function wrap(store)
			return {
				StartSessionAsync = function(_self, key)
					local profile = store.StartSessionAsync(store, key)
					if profile == nil then
						return nil
					end
					local originalAdd = profile.AddUserId
					profile.AddUserId = function(self, userId)
						table.insert(addedIds, userId)
						return originalAdd(self, userId)
					end
					return profile
				end,
			}
		end
		local wrappedReal = wrap(realStore)
		wrappedReal.Mock = wrap(mockStore)
		local library = {
			New = function(name, _template)
				createdName = name
				return wrappedReal
			end,
		}
		local adapter = ProfileStoreAdapter.new({
			profileStore = library,
			storeName = "TestStore",
			template = template,
			mock = true,
		})
		t:isTrue(adapter:loadProfile("Player_M", 77))
		t:equal(createdName, "TestStore")
		t:isTrue(mockStore._active["Player_M"] ~= nil, "mock store received the session")
		t:isNil(realStore._active["Player_M"], "live store untouched in mock mode")
		t:isTrue(adapter:getProfile("Player_M") ~= nil)
		t:deepEqual(addedIds, { 77 }, "user id associated for GDPR")

		local adapter2 = ProfileStoreAdapter.new({
			profileStore = library,
			storeName = "TestStore2",
			template = template,
		})
		t:isTrue(adapter2:loadProfile("Player_N", 78))
		t:isTrue(realStore._active["Player_N"] ~= nil, "live store used outside mock mode")
		t:isNil(mockStore._active["Player_N"])
		t:deepEqual(addedIds, { 77, 78 })

		local okInvalid = pcall(ProfileStoreAdapter.new, { profileStore = {}, template = template })
		t:isFalse(okInvalid, "invalid profileStore library fails")
		local okNoTemplate = pcall(ProfileStoreAdapter.new, {})
		t:isFalse(okNoTemplate, "template is required")
	end)

	t:test("shutdown timeout is detected from the injected clock", function()
		local template = ProfileTemplate.new()
		local backing = {}
		local now = 0
		local inner = ProfileStoreAdapter.newMemoryStore(template, backing)
		local slowStore = {
			StartSessionAsync = function(_self, key)
				local profile = inner.StartSessionAsync(inner, key)
				if profile == nil then
					return nil
				end
				local originalEnd = profile.EndSession
				profile.EndSession = function(self)
					now += 30
					return originalEnd(self)
				end
				return profile
			end,
		}
		local logger = newLogger()
		local adapter = ProfileStoreAdapter.new({
			store = slowStore,
			template = template,
			clock = function()
				return now
			end,
			shutdownTimeoutSeconds = 25,
			logger = logger,
		})
		t:isTrue(adapter:loadProfile("Player_Slow", 9))
		local report = adapter:releaseAll()
		t:equal(report.released, 1)
		t:equal(report.elapsedSeconds, 30)
		t:isTrue(report.timedOut, "30 s exceeds the 25 s shutdown budget")
		t:isTrue(hasLog(logger, "warn", "exceeded the time budget"))
		t:equal(adapter:getSessionCount(), 0)

		local normal = ProfileStoreAdapter.new({
			store = ProfileStoreAdapter.newMemoryStore(template),
			template = template,
			clock = function()
				return now
			end,
		})
		t:isTrue(normal:loadProfile("Player_Fast", 10))
		local fastReport = normal:stop()
		t:equal(fastReport.released, 1)
		t:isFalse(fastReport.timedOut)
	end)
end
