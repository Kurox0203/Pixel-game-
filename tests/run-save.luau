-- Save v1 end-to-end checks: profile template, migrations, ProfileStore adapter, TrainService.
-- Run from the repository root:
--   lune run tests/run-save.luau
-- Uses the in-memory ProfileStore backend (same API subset as the pinned Wally library), so it
-- runs under Lune without Roblox or DataStore access.

local process = require("@lune/process")
local Migrations = require("../src/server/Data/Migrations")
local ProfileTemplate = require("../src/server/Data/ProfileTemplate")
local ProfileStoreAdapter = require("../src/server/Data/ProfileStoreAdapter")
local TrainService = require("../src/server/systems/TrainService")

local passed, failed = 0, 0

local function check(condition, label)
	if condition then
		passed += 1
	else
		failed += 1
		print("  FAIL  " .. label)
	end
end

local function deepEqual(a, b)
	if type(a) ~= type(b) then
		return false
	end
	if type(a) ~= "table" then
		return a == b
	end
	for key, value in a do
		if not deepEqual(value, b[key]) then
			return false
		end
	end
	for key in b do
		if a[key] == nil then
			return false
		end
	end
	return true
end

local template = ProfileTemplate.new()

local function migrate(raw)
	return Migrations.migrate(raw, ProfileTemplate.new())
end

local function newServer(backing, store)
	local memoryStore = store or ProfileStoreAdapter.newMemoryStore(template, backing)
	local adapter = ProfileStoreAdapter.new({
		store = memoryStore,
		template = template,
		migrate = migrate,
	})
	local runtime = TrainService.newRuntime({ adapter = adapter })
	return { adapter = adapter, runtime = runtime, store = memoryStore }
end

print("Save v1 checks")

-- 1. Fresh profile, immediate save, leave and server restart.
local backing = {}
local serverA = newServer(backing)
check(serverA.runtime:addPlayer("Player_42", 42), "fresh profile loads")
local fresh = serverA.runtime:getProfile("Player_42")
check(
	fresh.schema == 1 and fresh.locomotive.tier == 0 and fresh.resources.BoisDeSylve == 0,
	"fresh profile uses template defaults"
)
check(deepEqual(serverA.runtime:getTrain("Player_42").loadout, { "Maison", "Atelier" }), "fresh train loadout")
local okUpdate = serverA.runtime:updateProfile("Player_42", function(profile)
	profile.resources.BoisDeSylve = 15
	profile.locomotive.tier = 2
	profile.wagons.stockage.owned = true
	profile.wagons.stockage.level = 1
	profile.wagons.loadout = { "Maison", "Atelier", "Stockage" }
end)
check(okUpdate, "updateProfile succeeds")
check(
	backing["Player_42"] ~= nil and backing["Player_42"].resources.BoisDeSylve == 15,
	"immediate save wrote to the store"
)
check(serverA.runtime:removePlayer("Player_42"), "removePlayer saves and releases")

local serverB = newServer(backing)
check(serverB.runtime:addPlayer("Player_42", 42), "profile reloads after restart")
local reloaded = serverB.runtime:getProfile("Player_42")
check(reloaded.resources.BoisDeSylve == 15, "resource persisted across restart")
check(reloaded.locomotive.tier == 2, "locomotive tier persisted across restart")
check(
	reloaded.wagons.stockage.owned == true and reloaded.wagons.stockage.level == 1,
	"wagon state persisted across restart"
)
local reloadedTrain = serverB.runtime:getTrain("Player_42")
check(reloadedTrain.tier == 2 and #reloadedTrain.loadout == 3, "train view rebuilt from the loaded profile")
check(serverB.runtime:removePlayer("Player_42"), "second release succeeds")

-- 2. Legacy partial profile migration.
local legacyBacking = {
	Player_7 = {
		resources = { BoisDeSylve = 9 },
		stats = { expeditions = 4 },
		legacyField = "kept",
	},
}
local legacyServer = newServer(legacyBacking)
check(legacyServer.runtime:addPlayer("Player_7", 7), "legacy profile loads")
local legacy = legacyServer.runtime:getProfile("Player_7")
check(legacy.schema == 1, "legacy profile is at schema 1")
check(legacy.resources.BoisDeSylve == 9 and legacy.resources.Sporange == 0, "legacy resources kept and defaulted")
check(legacy.stats.expeditions == 4 and legacy.stats.chests == 0, "legacy stats kept and defaulted")
check(legacy.legacyField == "kept", "unknown legacy field preserved")
check(#legacy.garden.plots == 4 and legacy.items.toolTier == 0, "v1 defaults filled")

-- 3. Session lock shared by two servers on the same store.
local sharedStore = ProfileStoreAdapter.newMemoryStore(template)
local lockA = newServer(nil, sharedStore)
local lockB = newServer(nil, sharedStore)
check(lockA.runtime:addPlayer("Player_9", 9), "first server takes the session")
local secondOk, secondReason = lockB.runtime:addPlayer("Player_9", 9)
check(not secondOk and secondReason == "unavailable", "second server is locked out")
check(lockA.runtime:removePlayer("Player_9"), "first server releases the session")
check(lockB.runtime:addPlayer("Player_9", 9), "second server loads after release")

-- 4. Corrupt profile stays untouched and is never replaced by an empty profile.
local corruptBacking = { Player_8 = "not-a-table" }
local corruptServer = newServer(corruptBacking)
local corruptOk, corruptReason = corruptServer.runtime:addPlayer("Player_8", 8)
check(not corruptOk and corruptReason == "migration_failed", "corrupt profile is refused")
check(corruptBacking["Player_8"] == "not-a-table", "corrupt data is not overwritten")

-- 5. Shutdown flushes every loaded profile and closes the adapter.
local shutdownBacking = {}
local shutdownServer = newServer(shutdownBacking)
check(shutdownServer.runtime:addPlayer("Player_1", 1), "player 1 loads")
check(shutdownServer.runtime:addPlayer("Player_2", 2), "player 2 loads")
check(
	shutdownServer.runtime:updateProfile("Player_1", function(profile)
		profile.resources.SableDeVerre = 3
	end),
	"player 1 update succeeds"
)
local report = shutdownServer.runtime:shutdown()
check(report.released == 2 and report.failed == 0, "shutdown releases both profiles")
check(shutdownBacking["Player_1"].resources.SableDeVerre == 3, "shutdown saved player 1")
check(shutdownServer.adapter:isClosed(), "adapter is closed after shutdown")
local closedOk, closedReason = shutdownServer.runtime:addPlayer("Player_3", 3)
check(not closedOk and closedReason == "closed", "closed runtime refuses new players")

print(string.format("Save v1 checks: %d passed, %d failed", passed, failed))
process.exit(if failed > 0 then 1 else 0)
