-- Headless audit tests (phase 9 task 4): server connection leaks across repeated 8-player
-- join/leave cycles and remote abuse bursts (malformed payloads, rate limiting, wrong types)
-- leaving the server healthy with no handler failures.

local Harness = require("./ServerHarness")

local function hasHandlerFailure(h)
	for _, entry in h.host.logs do
		if entry.source == "warn" then
			if string.find(entry.text, "handler failed", 1, true) ~= nil then
				return entry.text
			end
			if string.find(entry.text, "scheduled remote failed", 1, true) ~= nil then
				return entry.text
			end
		end
	end
	return nil
end

return function(t)
	t:test("repeated 8-player join/leave cycles do not leak signal connections", function()
		local h = Harness.new({ players = {} })
		h:step(0.05)
		local baseline = h.host:connectionCount()
		local baselineReport = h.host:connectionReport()
		t:isTrue(baseline > 0, "server has baseline connections")
		for cycle = 1, 3 do
			local players = {}
			for index = 1, 8 do
				local player = h:addPlayer("Cycle" .. cycle .. "_" .. index)
				table.insert(players, player)
			end
			h:step(0.05)
			t:equal(h.context.trainRuntime:getLoadedCount(), 8, "all 8 profiles loaded in cycle " .. cycle)
			for _, player in players do
				h.host:removePlayer(player)
			end
			h:step(0.05)
			t:equal(h.context.trainRuntime:getLoadedCount(), 0, "all profiles released in cycle " .. cycle)
			t:equal(h.context.trainAdapter:getSessionCount(), 0)
			local after = h.host:connectionCount()
			t:equal(after, baseline, "connection count returns to baseline after cycle " .. cycle)
		end
		local finalReport = h.host:connectionReport()
		for name, count in finalReport do
			t:equal(count, baselineReport[name] or 0, "no leaked connection on " .. name)
		end
		t:isNil(hasHandlerFailure(h))
	end)

	t:test("abuse burst: malformed payloads on every remote and 8 players are rejected cleanly", function()
		local names = { "Alice", "Bob", "Cara", "Dan", "Eve", "Finn", "Gus", "Hana" }
		local h = Harness.new({ players = names })
		h:step(0.05)
		local remotes = h.remotes
		local remoteNames = {}
		for _, child in remotes:GetChildren() do
			table.insert(remoteNames, child.Name)
		end
		table.sort(remoteNames)
		t:isTrue(#remoteNames >= 25, "all guarded remotes exist")

		local deep = { a = { b = { c = { d = { e = 1 } } } } }
		for _, player in h.players do
			for _, name in remoteNames do
				-- Wrong types / unbounded strings / NaN-like huge numbers / deep tables / too many args.
				h:fireRemote(player, name, math.huge)
				h:fireRemote(player, name, string.rep("A", 500))
				h:fireRemote(player, name, deep)
				h:fireRemote(player, name, 1, 2, 3, 4, 5, 6, 7)
				h:fireRemote(player, name, { bad = function() end })
			end
		end
		h:step(1.1)
		t:isNil(hasHandlerFailure(h), "no handler failure during malformed burst")

		-- Valid requests still work after the abuse burst (rate limit window has reset).
		for _, player in h.players do
			h:fireRemote(player, "QuestRequest")
			h:fireRemote(player, "CraftRequest", "not_a_recipe", "req-1")
			h:fireRemote(player, "GardenPlant", -5, "NotASeed")
			h:fireRemote(player, "QuestClaim", "unknown_quest")
		end
		h:step(0.1)
		t:isNil(hasHandlerFailure(h))
		t:equal(h.context.trainRuntime:getLoadedCount(), 8)
		local syncs = 0
		for _, entry in h.host.clientEvents do
			if entry.event == "QuestSync" then
				syncs += 1
			end
		end
		t:isTrue(syncs >= 8, "QuestSync still answers the 8 legitimate players")
	end)
end
