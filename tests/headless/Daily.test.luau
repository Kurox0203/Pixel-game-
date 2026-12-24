-- Headless tests for daily login rewards (phase 6): injectable clock, UTC day keys, GDD 7-day
-- rewards (10 Prismes + 5 Appâts D1, 15 Prismes D2, D7 40 Prismes + hat, never power),
-- idempotent claim, remote DailyClaim, 36 h reset and DailySync payload.

local Harness = require("./ServerHarness")

local DAY = 86400
local BASE = 1700006400

local function profileOf(harness, player): any
	return harness.context.trainRuntime:getProfile("Player_" .. tostring(player.UserId))
end

local function hasNotification(harness, player, pattern): boolean
	for _, entry in harness:notifications(player) do
		local text = if entry.payload ~= nil then entry.payload.text else nil
		if text ~= nil and string.find(text, pattern, 1, true) ~= nil then
			return true
		end
	end
	return false
end

return function(t)
	t:test("daily claim pays once, follows the GDD cycle and resets after 36 h", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		local now = BASE
		h.context.clock = function()
			return now
		end
		local remotes = h.host:getService("ReplicatedStorage"):FindFirstChild("Remotes")
		local claimRemote = remotes:FindFirstChild("DailyClaim")
		local requestRemote = remotes:FindFirstChild("DailyRequest")
		t:isTrue(claimRemote ~= nil and requestRemote ~= nil and remotes:FindFirstChild("DailySync") ~= nil)

		local view = h.context.daily.getView(alice)
		t:equal(view.canClaim, true)
		t:equal(view.streak, 0)
		t:equal(view.nextDay, 1)
		t:equal(view.nextLabel, "10 Prismes + 5 Appâts de Sylve")
		t:equal(#view.days, 7)
		t:equal(view.days[1].state, "today")

		h:clearNotifications(alice)
		h:wait(0.25)
		claimRemote:FireServer()
		local profile = profileOf(h, alice)
		t:equal(profile.cosmetics.prismes, 10)
		t:equal(profile.items.baits.AppatDeSylve, 5)
		t:equal(profile.daily.streak, 1)
		t:equal(profile.daily.lastClaimKey, 19676)
		t:equal(profile.daily.lastClaimAt, BASE)
		t:isTrue(hasNotification(h, alice, "Jour 1 réclamé : 10 Prismes + 5 Appâts de Sylve"))
		view = h.context.daily.getView(alice)
		t:equal(view.claimedToday, true)
		t:equal(view.canClaim, false)
		t:equal(view.days[1].state, "claimed")
		t:equal(view.streakText, "Série : 1/7 jours")

		-- Same day: second claim rejected, no double pay.
		h:clearNotifications(alice)
		h:wait(0.25)
		claimRemote:FireServer()
		t:equal(profileOf(h, alice).cosmetics.prismes, 10)
		t:equal(profileOf(h, alice).items.baits.AppatDeSylve, 5)
		t:isTrue(hasNotification(h, alice, "Récompense du jour déjà réclamée."))

		-- Next day: day 2 gives 15 Prismes.
		now = BASE + DAY
		h:clearNotifications(alice)
		h:wait(0.25)
		claimRemote:FireServer()
		profile = profileOf(h, alice)
		t:equal(profile.cosmetics.prismes, 25)
		t:equal(profile.items.baits.AppatDeSylve, 5)
		t:equal(profile.daily.streak, 2)
		t:isTrue(hasNotification(h, alice, "Jour 2 réclamé : 15 Prismes"))

		-- Day 7 reward: 40 Prismes + cosmetic hat, never power (last claim key = day 7 key).
		h.context.trainRuntime:updateProfile("Player_" .. tostring(alice.UserId), function(data)
			data.daily.streak = 6
			data.daily.lastClaimKey = 19684
			data.daily.lastClaimAt = BASE + 8 * DAY
		end)
		now = BASE + 9 * DAY
		h:clearNotifications(alice)
		h:wait(0.25)
		local day7 = h.context.daily.claim(alice)
		t:isTrue(day7.ok)
		t:equal(day7.day, 7)
		profile = profileOf(h, alice)
		t:equal(profile.cosmetics.prismes, 65, "25 + 40 Prismes")
		t:equal(profile.cosmetics.owned.CasquetteDeChefDeGare, true)
		t:equal(profile.items.toolTier, 0, "no power from daily rewards")
		t:isTrue(hasNotification(h, alice, "Jour 7 réclamé : 40 Prismes + Casquette de chef de gare"))

		-- More than 36 h later: reset to day 1 with a reset flag.
		now = BASE + 9 * DAY + 37 * 3600
		h:clearNotifications(alice)
		h:wait(0.25)
		local reset = h.context.daily.claim(alice)
		t:isTrue(reset.ok)
		t:equal(reset.day, 1)
		t:equal(reset.reset, true)
		profile = profileOf(h, alice)
		t:equal(profile.daily.streak, 1)
		t:equal(profile.cosmetics.prismes, 75, "65 + 10 reset day 1")
		t:equal(profile.items.baits.AppatDeSylve, 10, "5 + 5 reset day 1")
		t:isTrue(hasNotification(h, alice, "Série réinitialisée (plus de 36 h)"))
	end)

	t:test("invalid clock is rejected and DailyRequest pushes a DailySync payload", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		h.context.clock = function()
			return 0
		end
		local result = h.context.daily.claim(alice)
		t:isFalse(result.ok)
		t:equal(result.reason, "invalid_clock")
		t:equal(profileOf(h, alice).daily.streak, 0)
		t:equal(profileOf(h, alice).cosmetics.prismes, 0)

		h.context.clock = function()
			return BASE
		end
		local remotes = h.host:getService("ReplicatedStorage"):FindFirstChild("Remotes")
		remotes:FindFirstChild("DailyRequest"):FireServer()
		local found = false
		for _, event in h.host.clientEvents do
			if event.event == "DailySync" and type(event.payload) == "table" and event.payload.canClaim == true then
				found = true
			end
		end
		t:isTrue(found, "DailySync payload sent with canClaim=true")
	end)
end
