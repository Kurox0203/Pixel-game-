-- Headless client tests (FakeRoblox + real server): daily login reward overlay inside QuestScreen
-- ("Cadeau" button), 7-case grid, current day highlight, Réclamer via DailyClaim, DailySync
-- re-render, next-day transition with an injected clock and idempotence.

local Harness = require("./ServerHarness")

local BASE = 1700006400
local DAY = 86400

local function setup()
	local h = Harness.new({ players = { "Alice" } })
	local alice = h.players[1]
	local replicatedStorage = h.host:getService("ReplicatedStorage")
	h.loader:mount(replicatedStorage, "src/client", "Client")
	local client = replicatedStorage:FindFirstChild("Client")
	local screenModule = h.loader:require(client:FindFirstChild("Screens"):FindFirstChild("QuestScreen"))
	h.host:getService("Players").LocalPlayer = alice
	local audio: any = { played = {} }
	audio.playCue = function(self: any, cue: string): boolean
		table.insert(self.played, cue)
		return true
	end
	local screen = screenModule.new(audio)
	return {
		h = h,
		alice = alice,
		screen = screen,
		audio = audio,
		remotes = replicatedStorage:FindFirstChild("Remotes"),
	}
end

local function profileOf(h, player): any
	return h.context.trainRuntime:getProfile("Player_" .. tostring(player.UserId))
end

return function(t)
	t:test("daily overlay shows the 7-day grid, claims once and follows the next UTC day", function()
		local s = setup()
		local h = s.h
		local alice = s.alice
		local now = BASE
		h.context.clock = function()
			return now
		end
		local screen = s.screen
		screen:start()
		local gui = alice:FindFirstChild("PlayerGui"):FindFirstChild("BlockExpressQuestScreen")
		local panel = gui:FindFirstChild("Panel")
		local toggle = gui:FindFirstChild("ToggleButton")
		toggle.Activated:Fire()
		t:equal(panel:FindFirstChild("XP").Text, "0 XP")
		t:equal(panel:FindFirstChild("Rank").Text, "Rang 1 · 0/100 XP")
		t:equal(#s.audio.played, 1)
		local dailyButton = panel:FindFirstChild("DailyOpen")
		local overlay = panel:FindFirstChild("DailyPanel")
		t:isTrue(dailyButton ~= nil and overlay ~= nil)
		t:equal(dailyButton.Text, "Cadeau")
		t:isTrue(overlay.Visible == false)
		t:isFalse(screen:isDailyOpen())

		dailyButton.Activated:Fire()
		t:isTrue(overlay.Visible == true)
		t:isTrue(screen:isDailyOpen())
		t:equal(overlay:FindFirstChild("DailyTitle").Text, "Récompense du jour")
		t:equal(overlay:FindFirstChild("DailyStreak").Text, "Série : 0/7 jours")
		local cell1 = overlay:FindFirstChild("DailyCell_1")
		local cell2 = overlay:FindFirstChild("DailyCell_2")
		local cell7 = overlay:FindFirstChild("DailyCell_7")
		t:isTrue(cell1 ~= nil and cell2 ~= nil and cell7 ~= nil)
		t:equal(cell1:FindFirstChild("Day").Text, "Jour 1")
		t:equal(cell1:FindFirstChild("DayState").Text, "Aujourd'hui")
		t:equal(cell1:FindFirstChild("DayReward").Text, "10 Prismes + 5 Appâts de Sylve")
		t:equal(cell2:FindFirstChild("DayState").Text, "À venir")
		t:equal(cell7:FindFirstChild("DayReward").Text, "40 Prismes + Casquette de chef de gare")
		local claim = overlay:FindFirstChild("DailyClaim")
		t:isTrue(claim.Size.X.Offset >= 44 and claim.Size.Y.Offset >= 44, "touch target")
		t:equal(claim.Text, "Réclamer")

		claim.Activated:Fire()
		local profile = profileOf(h, alice)
		t:equal(profile.daily.streak, 1)
		t:equal(profile.cosmetics.prismes, 10)
		t:equal(profile.items.baits.AppatDeSylve, 5)
		t:equal(cell1:FindFirstChild("DayState").Text, "Réclamé")
		t:equal(cell2:FindFirstChild("DayState").Text, "À venir")
		t:equal(overlay:FindFirstChild("DailyStreak").Text, "Série : 1/7 jours")
		t:equal(claim.Text, "Réclamé aujourd'hui")
		-- Second click the same day is ignored (button disabled + server idempotent).
		claim.Activated:Fire()
		t:equal(profileOf(h, alice).cosmetics.prismes, 10)
		t:equal(profileOf(h, alice).items.baits.AppatDeSylve, 5)

		-- Next day: sync marks day 2 as today and claim pays 15 Prismes.
		now = BASE + DAY
		s.remotes:FindFirstChild("DailyRequest"):FireServer()
		t:equal(cell1:FindFirstChild("DayState").Text, "Reçu")
		t:equal(cell2:FindFirstChild("DayState").Text, "Aujourd'hui")
		t:equal(claim.Text, "Réclamer")
		claim.Activated:Fire()
		profile = profileOf(h, alice)
		t:equal(profile.daily.streak, 2)
		t:equal(profile.cosmetics.prismes, 25)
		t:equal(profile.items.baits.AppatDeSylve, 5)
		t:equal(cell2:FindFirstChild("DayState").Text, "Réclamé")
		t:equal(overlay:FindFirstChild("DailyStreak").Text, "Série : 2/7 jours")

		-- Close overlay and quest panel: closing adds cues but hides both.
		overlay:FindFirstChild("DailyBack").Activated:Fire()
		t:isFalse(overlay.Visible)
		t:isFalse(screen:isDailyOpen())
		toggle.Activated:Fire()
		t:isFalse(panel.Visible)
		t:isTrue(overlay.Visible == false)
	end)
end
