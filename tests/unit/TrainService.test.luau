local Migrations = require("../../src/server/Data/Migrations")
local ProfileStoreAdapter = require("../../src/server/Data/ProfileStoreAdapter")
local ProfileTemplate = require("../../src/server/Data/ProfileTemplate")
local TrainService = require("../../src/server/systems/TrainService")

local function newSetup(options)
	local opts = options or {}
	local template = ProfileTemplate.new()
	local backing = {}
	local store = ProfileStoreAdapter.newMemoryStore(template, backing)
	local runtime
	local adapter = ProfileStoreAdapter.new({
		store = store,
		template = template,
		migrate = function(raw)
			return Migrations.migrate(raw, template)
		end,
		logger = opts.logger,
		onSessionEnd = function(key)
			if runtime ~= nil then
				runtime:handleSessionEnd(key)
			end
		end,
	})
	runtime = TrainService.newRuntime({
		adapter = adapter,
		logger = opts.logger,
		onSessionEnd = opts.onSessionEnd,
		clock = opts.clock,
	})
	return {
		template = template,
		backing = backing,
		store = store,
		adapter = adapter,
		runtime = runtime,
	}
end

return function(t)
	t:test("addPlayer loads a fresh profile and exposes a train snapshot", function()
		local s = newSetup()
		local ok, err = s.runtime:addPlayer("Player_1", 1)
		t:isTrue(ok, tostring(err))
		t:equal(s.runtime:getLoadedCount(), 1)
		t:isTrue(s.runtime:isLoaded("Player_1"))
		local data = s.runtime:getProfile("Player_1")
		t:equal(data.schema, 1)
		t:equal(data.resources.BoisDeSylve, 0)

		local train = s.runtime:getTrain("Player_1")
		t:equal(train.tier, 0)
		t:deepEqual(train.loadout, { "Maison", "Atelier" })
		t:isTrue(train.wagons.maison.owned)
		t:isFalse(train.wagons.stockage.owned)
		train.loadout[1] = "Stockage"
		train.wagons.maison.owned = false
		t:deepEqual(data.wagons.loadout, { "Maison", "Atelier" }, "train view is a snapshot")
		t:isTrue(data.wagons.maison.owned == true, "train view does not alias the profile")
	end)

	t:test("duplicate, invalid key, unloaded profile and mutation errors are rejected", function()
		local s = newSetup()
		local ok = s.runtime:addPlayer("Player_1", 1)
		t:isTrue(ok)
		local dupOk, dupReason = s.runtime:addPlayer("Player_1", 1)
		t:isFalse(dupOk)
		t:equal(dupReason, "already_loaded")
		local invOk, invReason = s.runtime:addPlayer("", 2)
		t:isFalse(invOk)
		t:equal(invReason, "invalid_key")

		local upOk, upReason = s.runtime:updateProfile("Player_404", function() end)
		t:isFalse(upOk)
		t:equal(upReason, "profile_not_loaded")
		t:isNil(s.runtime:getProfile("Player_404"))
		t:isNil(s.runtime:getTrain("Player_404"))
		t:isFalse(s.runtime:saveProfile("Player_404"))
		t:isFalse(s.runtime:removePlayer("Player_404"))

		local mutOk, mutReason = s.runtime:updateProfile("Player_1", function()
			error("boom")
		end)
		t:isFalse(mutOk)
		t:equal(mutReason, "mutation_failed")
		t:equal(s.runtime:getLoadedCount(), 1, "failed mutation keeps the loaded profile")
		t:isTrue(s.runtime:isLoaded("Player_1"))
	end)

	t:test("updateProfile saves immediately and autosave sweeps all loaded profiles", function()
		local s = newSetup()
		t:isTrue(s.runtime:addPlayer("Player_1", 1))
		t:isTrue(s.runtime:addPlayer("Player_2", 2))
		local ok, err = s.runtime:updateProfile("Player_1", function(profile)
			profile.resources.BoisDeSylve = 12
			profile.locomotive.tier = 1
			profile.wagons.loadout = { "Maison", "Atelier", "Stockage" }
		end)
		t:isTrue(ok, tostring(err))
		t:equal(s.backing["Player_1"].resources.BoisDeSylve, 12, "immediate save wrote the resource")
		t:equal(s.backing["Player_1"].locomotive.tier, 1)
		t:deepEqual(s.backing["Player_1"].wagons.loadout, { "Maison", "Atelier", "Stockage" })

		s.runtime:getProfile("Player_2").resources.GlaceBleue = 5
		local report = s.runtime:autosave()
		t:equal(report.attempted, 2)
		t:equal(report.saved, 2)
		t:equal(report.failed, 0)
		t:equal(s.backing["Player_2"].resources.GlaceBleue, 5)
		t:equal(s.backing["Player_1"].resources.BoisDeSylve, 12)
		t:isTrue(s.runtime:saveProfile("Player_2"))
	end)

	t:test("removePlayer saves and releases; an external session end clears the player and calls the hook", function()
		local ended = {}
		local s = newSetup({
			onSessionEnd = function(key)
				table.insert(ended, key)
			end,
		})
		t:isTrue(s.runtime:addPlayer("Player_1", 1))
		t:isTrue(s.runtime:addPlayer("Player_2", 2))
		t:isTrue(s.runtime:updateProfile("Player_1", function(profile)
			profile.resources.Sporange = 6
		end))
		t:isTrue(s.runtime:removePlayer("Player_1"))
		t:equal(s.backing["Player_1"].resources.Sporange, 6)
		t:isNil(s.runtime:getProfile("Player_1"))
		t:isFalse(s.runtime:isLoaded("Player_1"))
		t:equal(s.runtime:getLoadedCount(), 1)

		-- Simulates ProfileStore ending the session (another server stole it, DataStore issue).
		local profile2 = s.store._active["Player_2"]
		profile2:EndSession()
		t:equal(#ended, 1, "hook called once")
		t:equal(ended[1], "Player_2")
		t:equal(s.runtime:getLoadedCount(), 0)
		t:isFalse(s.runtime:isLoaded("Player_2"))
		t:isNil(s.runtime:getProfile("Player_2"))
		t:isFalse(s.runtime:removePlayer("Player_2"))
	end)

	t:test("shutdown flushes every profile and refuses new players", function()
		local s = newSetup()
		t:isTrue(s.runtime:addPlayer("Player_1", 1))
		t:isTrue(s.runtime:addPlayer("Player_2", 2))
		t:isTrue(s.runtime:updateProfile("Player_1", function(profile)
			profile.resources.BoisDeSylve = 9
		end))
		local report = s.runtime:shutdown()
		t:equal(report.released, 2)
		t:equal(report.failed, 0)
		t:equal(s.runtime:getLoadedCount(), 0)
		t:isTrue(s.adapter:isClosed())
		t:equal(s.backing["Player_1"].resources.BoisDeSylve, 9)
		t:equal(s.backing["Player_2"].resources.BoisDeSylve, 0)

		local ok, reason = s.runtime:addPlayer("Player_3", 3)
		t:isFalse(ok)
		t:equal(reason, "closed")
		local again = s.runtime:shutdown()
		t:equal(again.released, 0)
	end)

	t:test("a fresh runtime reloads saved train data from the same backing store", function()
		local template = ProfileTemplate.new()
		local backing = {}
		local function makeRuntime()
			local store = ProfileStoreAdapter.newMemoryStore(template, backing)
			local adapter = ProfileStoreAdapter.new({
				store = store,
				template = template,
				migrate = function(raw)
					return Migrations.migrate(raw, template)
				end,
			})
			return TrainService.newRuntime({ adapter = adapter })
		end
		local runtimeA = makeRuntime()
		t:isTrue(runtimeA:addPlayer("Player_42", 42))
		local ok, err = runtimeA:updateProfile("Player_42", function(profile)
			profile.resources.BoisDeSylve = 15
			profile.locomotive.tier = 2
			profile.wagons.stockage.owned = true
			profile.wagons.stockage.level = 1
			profile.wagons.loadout = { "Maison", "Atelier", "Stockage" }
		end)
		t:isTrue(ok, tostring(err))
		t:isTrue(runtimeA:removePlayer("Player_42"))

		local runtimeB = makeRuntime()
		t:isTrue(runtimeB:addPlayer("Player_42", 42))
		local data = runtimeB:getProfile("Player_42")
		t:equal(data.resources.BoisDeSylve, 15)
		t:equal(data.locomotive.tier, 2)
		t:isTrue(data.wagons.stockage.owned)
		t:equal(data.wagons.stockage.level, 1)
		t:deepEqual(data.wagons.loadout, { "Maison", "Atelier", "Stockage" })
		local train = runtimeB:getTrain("Player_42")
		t:equal(train.tier, 2)
		t:isTrue(train.wagons.stockage.owned)
		t:deepEqual(train.loadout, { "Maison", "Atelier", "Stockage" })
	end)

	t:test("a corrupt saved profile is refused instead of replaced by an empty profile", function()
		local template = ProfileTemplate.new()
		local backing = { Player_8 = "not-a-table" }
		local adapter = ProfileStoreAdapter.new({
			store = ProfileStoreAdapter.newMemoryStore(template, backing),
			template = template,
			migrate = function(raw)
				return Migrations.migrate(raw, template)
			end,
		})
		local runtime = TrainService.newRuntime({ adapter = adapter })
		local ok, reason = runtime:addPlayer("Player_8", 8)
		t:isFalse(ok)
		t:equal(reason, "migration_failed")
		t:equal(runtime:getLoadedCount(), 0)
		t:isNil(runtime:getProfile("Player_8"))
		t:equal(backing["Player_8"], "not-a-table", "corrupt data is not overwritten")
	end)
end
