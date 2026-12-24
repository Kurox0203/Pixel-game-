-- Headless client tests for EmoteController: "Émotes" button, emote wheel (4 buttons),
-- HeartExposition and InviteRequest buttons, outgoing EmotePlay, incoming EmotePlayed bubble
-- with auto-hide through RenderStepped.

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

local function setup()
	local h = Harness.new({ players = { "Alice", "Bob" } })
	local alice, bob = h.players[1], h.players[2]
	local replicatedStorage = h.host:getService("ReplicatedStorage")
	h.loader:mount(replicatedStorage, "src/client", "Client")
	local client = replicatedStorage:FindFirstChild("Client")
	h.host:getService("Players").LocalPlayer = alice
	local controllerModule = h.loader:require(client:FindFirstChild("Controllers"):FindFirstChild("EmoteController"))
	local audio: any = { played = {} }
	audio.playCue = function(self: any, cue: string): boolean
		table.insert(self.played, cue)
		return true
	end
	local controller = controllerModule.new(audio)
	controller:start()
	local gui = alice:FindFirstChild("PlayerGui"):FindFirstChild("BlockExpressEmotes")
	return {
		h = h,
		alice = alice,
		bob = bob,
		controller = controller,
		audio = audio,
		gui = gui,
		remotes = replicatedStorage:FindFirstChild("Remotes"),
	}
end

return function(t)
	t:test("EmoteController builds the emote UI, fires remotes and shows incoming bubbles", function()
		local s = setup()
		local h, alice, bob, controller, gui = s.h, s.alice, s.bob, s.controller, s.gui
		t:isTrue(gui ~= nil, "BlockExpressEmotes ScreenGui exists")
		local toggle = gui:FindFirstChild("ToggleButton")
		t:equal(toggle.Text, "Émotes")
		t:equal(toggle.Size.X.Offset, 104)
		t:equal(toggle.Size.Y.Offset, 46)
		t:isTrue(toggle.Size.X.Offset >= 44 and toggle.Size.Y.Offset >= 44, "touch target")
		local wheel = gui:FindFirstChild("Wheel")
		local bubble = gui:FindFirstChild("EmoteBubble")
		t:isTrue(wheel ~= nil and bubble ~= nil)
		t:isFalse(wheel.Visible, "wheel starts closed")
		t:isFalse(bubble.Visible, "bubble starts hidden")

		local labels = { "Saluer", "Cœur", "Danser", "Rire" }
		local ids = { "saluer", "coeur", "danser", "rire" }
		for index = 1, 4 do
			local button = wheel:FindFirstChild("Emote_" .. tostring(index))
			t:isTrue(button ~= nil, "emote button " .. index)
			t:equal(button.Text, labels[index])
			t:equal(button:GetAttribute("EmoteId"), ids[index])
			t:isTrue(button.Size.X.Offset >= 44 and button.Size.Y.Offset >= 44)
		end
		local heartButton = wheel:FindFirstChild("HeartButton")
		local inviteButton = wheel:FindFirstChild("InviteButton")
		t:equal(heartButton.Text, "Cœur exposition")
		t:equal(inviteButton.Text, "Inviter des amis")

		-- Open the wheel with the mobile button.
		toggle.Activated:Fire()
		t:isTrue(wheel.Visible)
		t:isTrue(controller:isOpen())
		t:equal(s.audio.played[#s.audio.played], "ui_open")

		-- Both players stand next to each other so the server relays the emote to Bob.
		h:movePlayer(alice, 0, 8, 0)
		h:movePlayer(bob, 0, 8, 0)
		wheel:FindFirstChild("Emote_1").Activated:Fire()
		t:equal(controller:lastEmoteSent(), "saluer")
		t:isFalse(wheel.Visible, "playing an emote closes the wheel")
		t:isTrue(bubble.Visible, "sender also receives EmotePlayed")
		t:equal(bubble.Text, "Alice : Saluer")
		t:equal(s.audio.played[#s.audio.played], "ui_click")
		local received = controller:lastEmoteReceived()
		t:isTrue(received ~= nil)
		t:equal(received.playerName, "Alice")
		t:equal(received.label, "Saluer")
		local toBob = h:clientEvents(bob, "EmotePlayed")
		t:equal(#toBob, 1)
		t:equal(toBob[1].payload.emoteId, "saluer")

		-- The bubble hides after its duration (2 s) via RenderStepped.
		h:advance(1.5)
		t:isTrue(bubble.Visible, "bubble still visible before 2 s")
		h:advance(0.6)
		t:isFalse(bubble.Visible, "bubble hidden after 2 s")

		-- Incoming emote from Bob updates the bubble with the formatted label.
		h:wait(1.05)
		h:fireRemote(bob, "EmotePlay", "coeur")
		t:isTrue(bubble.Visible)
		t:equal(bubble.Text, "Bob : Cœur")
		t:equal(controller:lastEmoteReceived().playerName, "Bob")
		h:advance(2.1)
		t:isFalse(bubble.Visible)

		-- Malformed EmotePlayed payloads are ignored by the client.
		local playedRemote = s.remotes:FindFirstChild("EmotePlayed")
		playedRemote:FireClient(alice, { label = 42 })
		playedRemote:FireClient(alice, "not a table")
		t:isFalse(bubble.Visible, "malformed payload does not open the bubble")
		t:equal(controller:lastEmoteReceived().playerName, "Bob", "malformed payload ignored")

		-- Heart button fires HeartExposition (refused at the station, but the remote is sent).
		toggle.Activated:Fire()
		wheel:FindFirstChild("HeartButton").Activated:Fire()
		t:isFalse(wheel.Visible)
		t:isTrue(hasNotification(h, alice, "Aucun convoi actif"))

		-- Invite button fires InviteRequest through the real SocialService stub.
		h:wait(0.25)
		h:clearNotifications(alice)
		toggle.Activated:Fire()
		wheel:FindFirstChild("InviteButton").Activated:Fire()
		t:equal(h.host.invites, 1)
		t:isTrue(h.host.lastInvitedPlayer == alice)
		t:isTrue(hasNotification(h, alice, "Invitation envoyée"))

		-- Stop disconnects, destroys the GUI and can restart cleanly.
		controller:stop()
		t:isNil(alice:FindFirstChild("PlayerGui"):FindFirstChild("BlockExpressEmotes"))
		t:isFalse(controller:isOpen())
		controller:start()
		t:isTrue(alice:FindFirstChild("PlayerGui"):FindFirstChild("BlockExpressEmotes") ~= nil)
		controller:stop()
	end)

	t:test("EmoteController playEmote on an unknown id still relays to the server which ignores it", function()
		local s = setup()
		local h = s.h
		s.controller:playEmote("inconnu")
		t:equal(s.controller:lastEmoteSent(), "inconnu")
		t:equal(#h:clientEvents(s.alice, "EmotePlayed"), 0, "server ignored the unknown emote")
		t:equal(#h:clientEvents(s.bob, "EmotePlayed"), 0)
		s.controller:stop()
	end)
end
