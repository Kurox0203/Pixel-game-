-- Headless robustness tests (phase 9 task 3): 8-player 1-hour endurance loop with autosave,
-- simulated DataStore outages, game:BindToClose flush, shared-backing persistence and session
-- lock recovery after the platform session ends.

local Harness = require("./ServerHarness")
local ProfileStoreAdapter = require("../../src/server/Data/ProfileStoreAdapter")
local ProfileTemplate = require("../../src/server/Data/ProfileTemplate")
local Migrations = require("../../src/server/Data/Migrations")
local TrainService = require("../../src/server/systems/TrainService")

local NAMES = { "Alice", "Bob", "Cara", "Dan", "Eve", "Finn", "Gus", "Hana" }

local function countLogs(h, fragment)
	local count = 0
	for _, entry in h.host.logs do
		if string.find(entry.text, fragment, 1, true) ~= nil then
			count += 1
		end
	end
	return count
end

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

local function newAdapter(backing, storeOptions, existingStore)
	local template = ProfileTemplate.new()
	local store = existingStore or ProfileStoreAdapter.newMemoryStore(template, backing, storeOptions)
	local adapter = ProfileStoreAdapter.new({
		store = store,
		template = template,
		migrate = function(raw)
			return Migrations.migrate(raw, template)
		end,
	})
	return adapter, store
end

return function(t)
	t:test("8 players survive a simulated 1-hour run: 20 autosaves, then BindToClose flush and release", function()
		local h = Harness.new({ players = NAMES })
		local runtime = h.context.trainRuntime
		local adapter = h.context.trainAdapter
		t:equal(runtime:getLoadedCount(), 8)
		t:equal(adapter:getSessionCount(), 8)
		local keys = runtime:getLoadedKeys()
		t:equal(#keys, 8)

		-- One simulated hour at dt = 1 s (heartbeat clamps dt to 1 s, so 3600 beats = 1 h).
		local hour = 3600
		for second = 1, hour do
			h:step(1.0)
			if second % 600 == 0 then
				for _, key in keys do
					local ok, err = runtime:updateProfile(key, function(profile)
						profile.resources.BoisDeSylve += 1
					end)
					t:isTrue(ok, tostring(err))
				end
			end
		end
		for _, key in keys do
			local profile = runtime:getProfile(key)
			t:equal(profile.resources.BoisDeSylve, 6, "periodic mutations kept for " .. key)
		end
		t:isTrue(countLogs(h, "profile autosave") >= 20, "at least 20 autosave sweeps in 1 h")
		t:isTrue(countLogs(h, "profile autosave") <= 21, "no autosave spam in 1 h")
		t:equal(runtime:getLoadedCount(), 8)
		t:equal(adapter:getSessionCount(), 8)

		-- Roblox shutdown: game:BindToClose runs runtime:shutdown -> final save + release.
		local bindResult = h.host:fireBindToClose()
		t:isTrue(bindResult.callbacks >= 1, "server registered at least one BindToClose callback")
		t:equal(bindResult.errors, 0)
		t:equal(runtime:getLoadedCount(), 0, "all runtime profiles cleared on shutdown")
		t:equal(adapter:getSessionCount(), 0, "all adapter sessions released on shutdown")
		t:isTrue(countLogs(h, "profiles flushed on shutdown") >= 1)
		for _, entry in h.host.logs do
			t:isFalse(
				string.find(entry.text, "BindToClose callback failed", 1, true) ~= nil,
				"BindToClose error: " .. entry.text
			)
		end
	end)

	t:test("DataStore outage fails saves cleanly, recovery saves all and shutdown persists for restart", function()
		local backing = {}
		local logger = newLogger()
		local adapter, store = newAdapter(backing)
		local runtime = TrainService.newRuntime({ adapter = adapter, logger = logger })
		for index in NAMES do
			local ok, err = runtime:addPlayer("Player_" .. tostring(index), index)
			t:isTrue(ok, tostring(err))
		end
		t:equal(runtime:getLoadedCount(), 8)

		-- Outage: every save fails, the autosave sweep reports 8 failures and logs no data leak.
		store._options.failSave = true
		for index = 1, 8 do
			local profile = runtime:getProfile("Player_" .. tostring(index))
			profile.resources.BoisDeSylve = index * 10
		end
		local okUpdate, reason = runtime:updateProfile("Player_1", function(profile)
			profile.resources.Sporange = 4
		end)
		t:isFalse(okUpdate)
		t:equal(reason, "save_failed")
		local failedReport = runtime:autosave()
		t:equal(failedReport.attempted, 8)
		t:equal(failedReport.saved, 0)
		t:equal(failedReport.failed, 8)
		t:isNil(backing["Player_1"], "failed writes leave the backing store untouched")
		t:equal(runtime:getProfile("Player_1").resources.Sporange, 4, "in-memory profile keeps the mutation")

		-- Store recovers: the next autosave persists all 8 profiles.
		store._options.failSave = false
		local recovered = runtime:autosave()
		t:equal(recovered.attempted, 8)
		t:equal(recovered.saved, 8)
		t:equal(recovered.failed, 0)
		t:equal(backing["Player_1"].resources.Sporange, 4)
		t:equal(backing["Player_8"].resources.BoisDeSylve, 80)

		-- Unsaved mutation followed by shutdown: stop() must flush and release all sessions.
		for index = 1, 8 do
			runtime:getProfile("Player_" .. tostring(index)).resources.Sporange = index
		end
		local report = runtime:shutdown()
		t:equal(report.released, 8)
		t:equal(report.failed, 0)
		t:isFalse(report.timedOut)
		t:equal(adapter:getSessionCount(), 0)
		t:equal(backing["Player_8"].resources.Sporange, 8, "shutdown flushed pending data")
		-- Second shutdown is idempotent.
		local again = runtime:shutdown()
		t:equal(again.released, 0)

		-- Restart on the same backing store: new adapter + runtime reload all 8 profiles.
		local adapter2 = newAdapter(backing)
		local runtime2 = TrainService.newRuntime({ adapter = adapter2, logger = newLogger() })
		for index = 1, 8 do
			local ok, err = runtime2:addPlayer("Player_" .. tostring(index), index)
			t:isTrue(ok, tostring(err))
		end
		t:equal(runtime2:getLoadedCount(), 8)
		t:equal(runtime2:getProfile("Player_1").resources.Sporange, 1)
		t:equal(runtime2:getProfile("Player_8").resources.BoisDeSylve, 80)
		runtime2:shutdown()
	end)

	t:test("session lock recovery: stale session ends, second server acquires the lock with saved data", function()
		local backing = {}
		local adapterA, store = newAdapter(backing)
		local loggerA = newLogger()
		local runtimeA = TrainService.newRuntime({
			adapter = adapterA,
			logger = loggerA,
			onSessionEnd = function()
				-- Mirrors the Roblox glue: the runtime clears the player mapping.
			end,
		})
		local key = "Player_42"
		local okA, errA = runtimeA:addPlayer(key, 42)
		t:isTrue(okA, tostring(errA))
		local okSave, saveErr = runtimeA:updateProfile(key, function(profile)
			profile.resources.BoisDeSylve = 17
			profile.locomotive.tier = 2
		end)
		t:isTrue(okSave, tostring(saveErr))

		-- A second server cannot open the same session while server A holds the lock.
		local adapterB = newAdapter(backing, nil, store)
		local runtimeB = TrainService.newRuntime({ adapter = adapterB, logger = newLogger() })
		local okB, reasonB = runtimeB:addPlayer(key, 42)
		t:isFalse(okB)
		t:equal(reasonB, "unavailable")
		t:isNil(runtimeB:getProfile(key))

		-- The platform session ends (stale lock expiry / server crash): the OnSessionEnd signal
		-- fires, adapter A drops its stale session and the store lock is released.
		local activeProfile = store._active[key]
		t:isTrue(activeProfile ~= nil, "memory store holds the active session lock")
		activeProfile:EndSession()
		t:isNil(store._active[key], "store lock released when the session ends")
		t:isFalse(adapterA:isLoaded(key), "stale adapter dropped its session")

		-- Server B (or A) can now recover the lock and reads the last saved data.
		local okRecover, recoverErr = runtimeB:addPlayer(key, 42)
		t:isTrue(okRecover, tostring(recoverErr))
		local recovered = runtimeB:getProfile(key)
		t:equal(recovered.resources.BoisDeSylve, 17)
		t:equal(recovered.locomotive.tier, 2)
		t:isTrue(runtimeA:addPlayer(key .. "_retry", 43), "runtime A continues serving other players")
		runtimeA:shutdown()
		runtimeB:shutdown()
		t:equal(adapterA:getSessionCount(), 0)
		t:equal(adapterB:getSessionCount(), 0)
	end)
end
