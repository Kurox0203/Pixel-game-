-- Headless client tests (FakeRoblox + real server): QuestScreen toggles from its 132×46 button,
-- renders the QuestSync payload (5 Forêt quests, states, progress, rewards), sends QuestClaim to
-- the real server, re-renders after claim (XP, badge, next quest active) and stays idempotent.

local Harness = require("./ServerHarness")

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
	return { h = h, alice = alice, screen = screen, audio = audio, replicatedStorage = replicatedStorage }
end

local function profileOf(h, player): any
	return h.context.trainRuntime:getProfile("Player_" .. tostring(player.UserId))
end

return function(t)
	t:test("QuestScreen toggles, renders all 5 quests and updates live from QuestSync", function()
		local s = setup()
		local screen = s.screen
		screen:start()
		local playerGui = s.alice:FindFirstChild("PlayerGui")
		local gui = playerGui:FindFirstChild("BlockExpressQuestScreen")
		t:isTrue(gui ~= nil)
		local panel = gui:FindFirstChild("Panel")
		local toggle = gui:FindFirstChild("ToggleButton")
		t:isTrue(panel ~= nil and toggle ~= nil)
		t:isTrue(panel.Visible == false)
		t:equal(toggle.Text, "Quêtes")
		t:equal(toggle.Size.X.Offset, 132)
		t:equal(toggle.Size.Y.Offset, 46, "touch target >= 44 px")
		t:equal(toggle.Position.X.Offset, 156, "next to the Train button")
		t:equal(toggle.Position.Y.Offset, -16)
		t:isFalse(screen:isOpen())
		t:equal(#s.h:notifications(s.alice), 0, "QuestSync at start is not a notification")
		t:equal(#s.audio.played, 0)

		toggle.Activated:Fire()
		t:isTrue(screen:isOpen())
		t:isTrue(panel.Visible == true)
		t:equal(s.audio.played[1], "ui_open")
		t:equal(panel:FindFirstChild("Title").Text, "Quêtes")
		t:equal(panel:FindFirstChild("XP").Text, "0 XP")

		local view = screen:getView()
		t:isTrue(view ~= nil)
		t:equal(#view.quests, 5)
		local row1 = panel:FindFirstChild("QuestRow_1")
		local row2 = panel:FindFirstChild("QuestRow_2")
		local row5 = panel:FindFirstChild("QuestRow_5")
		t:isTrue(row1 ~= nil and row2 ~= nil and row5 ~= nil)
		t:isTrue(row1.Visible and row2.Visible and row5.Visible)
		t:equal(row1:FindFirstChild("QuestName").Text, "Bienvenue à bord")
		t:equal(row1:FindFirstChild("QuestState").Text, "En cours")
		t:equal(row1:FindFirstChild("QuestProgress").Text, "0/1")
		t:isTrue(string.find(row1:FindFirstChild("QuestReward").Text, "+50 XP", 1, true) ~= nil)
		t:isTrue(row1:FindFirstChild("Claim").Visible == false)
		t:equal(row2:FindFirstChild("QuestState").Text, "Verrouillée")
		t:equal(row5:FindFirstChild("QuestName").Text, "La clé de la Sylve")
		t:equal(row5:FindFirstChild("QuestState").Text, "Verrouillée")
		t:isTrue(row5:FindFirstChild("Claim").Visible == false)

		-- Close and reopen (toggle); closing does not play UI sounds.
		local playedBefore = #s.audio.played
		toggle.Activated:Fire()
		t:isFalse(screen:isOpen())
		t:equal(#s.audio.played, playedBefore)
	end)

	t:test("Claim button sends QuestClaim to the real server and re-renders rewards and next quest", function()
		local s = setup()
		local h, alice = s.h, s.alice
		local screen = s.screen
		screen:start()
		local playerGui = alice:FindFirstChild("PlayerGui")
		local gui = playerGui:FindFirstChild("BlockExpressQuestScreen")
		local panel = gui:FindFirstChild("Panel")
		local toggle = gui:FindFirstChild("ToggleButton")
		toggle.Activated:Fire()
		local row1 = panel:FindFirstChild("QuestRow_1")
		local row2 = panel:FindFirstChild("QuestRow_2")

		-- Boarding completes quest 1: the server pushes QuestSync and quest_complete audio.
		local board = h.station:FindFirstChild("DepartureBoard")
		h:moveNear(alice, board)
		h:trigger(h:prompt(board), alice)
		t:equal(row1:FindFirstChild("QuestState").Text, "À réclamer")
		t:equal(row1:FindFirstChild("QuestProgress").Text, "1/1")
		local claim = row1:FindFirstChild("Claim")
		t:isTrue(claim.Visible == true)
		t:isTrue(claim.Size.Y.Offset >= 44, "claim touch target >= 44 px")
		t:equal(claim.Text, "Réclamer")
		t:equal(toggle.Text, "Quêtes (1)", "badge shows claimable count")
		t:equal(panel:FindFirstChild("XP").Text, "0 XP")
		t:equal(panel:FindFirstChild("Hint").Text, "Réclamez vos quêtes terminées.")
		t:equal(screen:getView().claimableCount, 1)

		-- Tap Réclamer: real QuestClaim -> server claim -> QuestSync -> newly rendered row.
		h:clearNotifications(alice)
		h:wait(0.25)
		local playedBefore = #s.audio.played
		claim.Activated:Fire()
		t:equal(s.audio.played[#s.audio.played], "ui_click")
		t:equal(#s.audio.played, playedBefore + 1)
		t:equal(row1:FindFirstChild("QuestState").Text, "Réclamée")
		t:isTrue(claim.Visible == false)
		t:equal(row2:FindFirstChild("QuestState").Text, "En cours")
		t:equal(row2:FindFirstChild("QuestProgress").Text, "0/10")
		t:equal(toggle.Text, "Quêtes", "no claimable quest left")
		t:equal(panel:FindFirstChild("XP").Text, "50 XP")
		t:equal(panel:FindFirstChild("Hint").Text, "Continuez la quête en cours.")
		local profile = profileOf(h, alice)
		t:equal(profile.quests.xp, 50)
		t:equal(profile.quests.line.foret_1_bienvenue.state, "claimed")
		t:equal(profile.quests.line.foret_2_premiere_recolte.state, "active")
		t:equal(profile.items.baits.AppatDeSylve, 3)

		-- Claiming a second time through the screen does nothing (hidden claim button).
		claim.Activated:Fire()
		t:equal(#s.audio.played, playedBefore + 1, "hidden claim ignores taps")
		t:equal(profileOf(h, alice).quests.xp, 50)

		-- Forged plugin calls: invalid id, duplicate claim and QuestRequest stay safe.
		local remotes = s.replicatedStorage:FindFirstChild("Remotes")
		local claimRemote = remotes:FindFirstChild("QuestClaim")
		local requestRemote = remotes:FindFirstChild("QuestRequest")
		claimRemote:FireServer(123)
		claimRemote:FireServer(nil)
		claimRemote:FireServer("foret_1_bienvenue")
		t:equal(profileOf(h, alice).quests.xp, 50, "duplicate claim pays nothing")
		requestRemote:FireServer()
		t:equal(panel:FindFirstChild("XP").Text, "50 XP")
		t:equal(toggle.Text, "Quêtes")

		screen:stop()
		t:isNil(playerGui:FindFirstChild("BlockExpressQuestScreen"))
	end)
end
