-- Headless tests for the hardened RemoteGuard: payload validation (arg count, string size,
-- table bounds/depth, finite numbers, scalar/table types), rate limit (8 calls/s/event/player),
-- invalid payload notification without handler invocation, and handler error containment.

local Harness = require("./ServerHarness")

local function hasNotification(h, player, pattern): boolean
	for _, entry in h:notifications(player) do
		local payload = entry.payload
		if type(payload) == "table" and type(payload.text) == "string" then
			if string.find(payload.text, pattern, 1, true) ~= nil then
				return true
			end
		end
	end
	return false
end

local function countNotifications(h, player): number
	return #h:notifications(player)
end

return function(t)
	t:test("isValidPayload enforces the final input limits", function()
		local h = Harness.new({ players = { "Alice" } })
		local server = h.host:getService("ServerScriptService"):FindFirstChild("Server")
		local security = server:FindFirstChild("Security")
		local RemoteGuard = h.loader:require(security:FindFirstChild("RemoteGuard"))
		t:equal(RemoteGuard.MAX_CALLS_PER_SECOND, 8)
		t:equal(RemoteGuard.MAX_ARGS, 6)
		t:equal(RemoteGuard.MAX_STRING_LENGTH, 200)
		t:equal(RemoteGuard.MAX_TABLE_KEYS, 16)
		t:equal(RemoteGuard.MAX_TABLE_DEPTH, 2)

		t:isTrue(RemoteGuard.isValidPayload())
		t:isTrue(RemoteGuard.isValidPayload("Foret", true, 12.5, {}))
		t:isTrue(RemoteGuard.isValidPayload(string.rep("a", 200)))
		t:isFalse(RemoteGuard.isValidPayload(string.rep("a", 201)), "string over 200")
		t:isFalse(RemoteGuard.isValidPayload("a", "b", "c", "d", "e", "f", "g"), "7 args")
		t:isTrue(RemoteGuard.isValidPayload("a", "b", "c", "d", "e", "f"), "6 args")
		t:isFalse(RemoteGuard.isValidPayload(math.huge), "infinite number")
		t:isFalse(RemoteGuard.isValidPayload(-math.huge), "negative infinite number")
		t:isFalse(RemoteGuard.isValidPayload(math.huge - math.huge), "NaN")
		t:isFalse(RemoteGuard.isValidPayload(function() end), "function value")
		t:isFalse(RemoteGuard.isValidPayload(coroutine.create(function() end)), "thread value")

		local sixteen = {}
		for index = 1, 16 do
			sixteen["k" .. tostring(index)] = index
		end
		local seventeen = {}
		for index = 1, 17 do
			seventeen["k" .. tostring(index)] = index
		end
		t:isTrue(RemoteGuard.isValidPayload(sixteen), "16 keys allowed")
		t:isFalse(RemoteGuard.isValidPayload(seventeen), "17 keys refused")
		t:isFalse(RemoteGuard.isValidPayload({ [{}] = true }), "non scalar table key refused")
		t:isFalse(RemoteGuard.isValidPayload({ [string.rep("k", 201)] = true }), "oversized key refused")
		t:isTrue(RemoteGuard.isValidPayload({ biomeId = "Foret", openToAll = true, immediate = false }))
		t:isTrue(RemoteGuard.isValidPayload({ a = { b = 1 } }), "depth 2 accepted")
		t:isFalse(RemoteGuard.isValidPayload({ a = { b = { c = 1 } } }), "depth 3 refused")
	end)

	t:test("malformed remotes are rejected with Requête invalide and never reach handlers", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		local invalidPayloads = {
			function()
				h:fireRemote(alice, "ConvoyJoin", string.rep("x", 201))
			end,
			function()
				h:fireRemote(alice, "ConvoyJoin", 1, 2, 3, 4, 5, 6, 7)
			end,
			function()
				local big = {}
				for index = 1, 17 do
					big["k" .. tostring(index)] = true
				end
				h:fireRemote(alice, "ConvoyJoin", big)
			end,
			function()
				h:fireRemote(alice, "ConvoyJoin", function() end)
			end,
			function()
				h:fireRemote(alice, "ConvoyJoin", math.huge)
			end,
		}
		for index, send in invalidPayloads do
			h:wait(0.25)
			h:clearNotifications(alice)
			send()
			t:isTrue(hasNotification(h, alice, "Requête invalide."), "invalid payload " .. index .. " notified")
			t:equal(countNotifications(h, alice), 1, "only the guard notification is sent")
			t:isFalse(hasNotification(h, alice, "Aucun embarquement"), "handler was not invoked")
			t:equal(h:phase(), "Station")
		end
	end)

	t:test("rate limit drops calls above 8 per second per player and event", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		h:wait(0.3)
		h:clearNotifications(alice)
		-- 8 calls are forwarded to the ConvoyJoin handler (which answers "Aucun embarquement").
		for _ = 1, 8 do
			h:fireRemote(alice, "ConvoyJoin")
		end
		t:isTrue(hasNotification(h, alice, "Aucun embarquement"))
		-- The 9th call within the same 1 s window is dropped by the guard.
		h:wait(0.3)
		h:clearNotifications(alice)
		h:fireRemote(alice, "ConvoyJoin")
		t:isTrue(hasNotification(h, alice, "Trop de requêtes, patientez un instant."))
		t:isFalse(hasNotification(h, alice, "Aucun embarquement"), "9th call was not handled")
		-- After the 1 s window resets, calls are handled again.
		h:wait(0.9)
		h:clearNotifications(alice)
		h:fireRemote(alice, "ConvoyJoin")
		t:isTrue(hasNotification(h, alice, "Aucun embarquement"), "window reset after 1 s")
		-- Another event keeps its own bucket.
		h:fireRemote(alice, "EmotePlay", "saluer")
		t:equal(#h:clientEvents(alice, "EmotePlayed"), 1, "other remote is not throttled by ConvoyJoin")
	end)

	t:test("handler errors are caught and logged without crashing the server", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		local guard = h.context.guard
		guard:createEvent("TestBoom", function()
			error("boom from handler")
		end)
		h:wait(0.25)
		h:clearNotifications(alice)
		h:fireRemote(alice, "TestBoom")
		local logged = false
		for _, entry in h.host.logs do
			if entry.source == "warn" and string.find(entry.text, "TestBoom handler failed", 1, true) ~= nil then
				logged = true
			end
		end
		t:isTrue(logged, "guard logs the failing handler")
		t:equal(countNotifications(h, alice), 0, "handler errors do not notify or leak")
		t:equal(h:phase(), "Station", "server stays healthy")

		-- Valid remotes still work after a handler error.
		h:wait(1.05)
		h:clearNotifications(alice)
		h:fireRemote(alice, "ConvoyJoin")
		t:isTrue(hasNotification(h, alice, "Aucun embarquement"))
	end)
end
