-- Headless audio tests (FakeRoblox): AudioController plays AudioCue payloads as Sound instances
-- with AudioDefs test assets, keeps one looped ambience, ignores unknown/malformed/other-player
-- payloads, and the real server AudioService broadcasts cues through harvest, chest, quest,
-- totems, secret, train departure, ambience and event transitions.

local FakeRoblox = require("./FakeRoblox")
local ModuleLoader = require("./ModuleLoader")
local Harness = require("./ServerHarness")
local AudioDefs = require("../../src/shared/Game/AudioDefs")

local function clientSetup()
	local host = FakeRoblox.new()
	local loader = ModuleLoader.new(host)
	local replicatedStorage = host:getService("ReplicatedStorage")
	loader:mount(replicatedStorage, "src/shared", "Shared")
	local client = loader:mount(replicatedStorage, "src/client", "Client")
	local alice = host:addPlayer("Alice")
	host:getService("Players").LocalPlayer = alice
	local remotes = host:newInstance("Folder")
	remotes.Name = "Remotes"
	remotes.Parent = replicatedStorage
	local audioRemote = host:newInstance("RemoteEvent")
	audioRemote.Name = "AudioCue"
	audioRemote.Parent = remotes
	local controllerModule = loader:require(client:FindFirstChild("Controllers"):FindFirstChild("AudioController"))
	return {
		host = host,
		loader = loader,
		replicatedStorage = replicatedStorage,
		client = client,
		alice = alice,
		remote = audioRemote,
		controllerModule = controllerModule,
	}
end

local function findSound(host, name: string): any
	for _, child in host:getService("SoundService"):GetChildren() do
		if child.Name == name then
			return child
		end
	end
	return nil
end

local function serverSetup()
	local h = Harness.new({ players = { "Alice" } })
	local alice = h.players[1]
	local replicatedStorage = h.host:getService("ReplicatedStorage")
	h.loader:mount(replicatedStorage, "src/client", "Client")
	local client = replicatedStorage:FindFirstChild("Client")
	h.host:getService("Players").LocalPlayer = alice
	local controllerModule = h.loader:require(client:FindFirstChild("Controllers"):FindFirstChild("AudioController"))
	local controller = controllerModule.new()
	controller:start()
	return { h = h, alice = alice, controller = controller }
end

local function cueSet(h): { [string]: boolean }
	local cues: { [string]: boolean } = {}
	for _, entry in h.host.clientEvents do
		if entry.event == "AudioCue" and entry.payload ~= nil and type(entry.payload.cue) == "string" then
			cues[entry.payload.cue] = true
		end
	end
	return cues
end

return function(t)
	t:test("AudioController plays cues with test assets, loops ambience once and cleans up on stop", function()
		local s = clientSetup()
		local host = s.host
		local controller = s.controllerModule.new()
		t:equal(controller:getSoundCount(), 0)
		controller:start()

		s.remote:FireClient(s.alice, { cue = "harvest", position = { x = 1, y = 2, z = 3 } })
		local harvest = findSound(host, "Cue_harvest")
		t:isTrue(harvest ~= nil, "harvest sound created")
		t:equal(harvest.SoundId, AudioDefs.get("harvest").testAssetId)
		t:equal(harvest.Volume, AudioDefs.get("harvest").volume)
		t:equal(harvest.PlaybackSpeed, AudioDefs.get("harvest").playbackSpeed)
		t:isTrue(harvest.Played == true and harvest.IsPlaying == true)
		t:isFalse(harvest.Looped == true)

		s.remote:FireClient(s.alice, { cue = "echo_tame" })
		t:isTrue(findSound(host, "Cue_echo_tame") ~= nil)
		t:equal(controller:getSoundCount(), 2)
		t:equal(controller:lastCue(), "echo_tame")

		-- Looped ambience: repeated cues reuse a single Sound, never stack duplicates.
		s.remote:FireClient(s.alice, { cue = "ambience_foret" })
		t:equal(controller:getSoundCount(), 3)
		local ambience = findSound(host, "Cue_ambience_foret")
		t:isTrue(ambience ~= nil and ambience.Looped == true and ambience.Played == true)
		controller:playCue("ambience_foret")
		t:equal(controller:getSoundCount(), 3, "ambience stays one instance")
		t:equal(findSound(host, "Cue_ambience_foret"), ambience)

		-- Unknown, malformed and other-player payloads are ignored.
		s.remote:FireClient(s.alice, { cue = "not_a_cue" })
		s.remote:FireClient(s.alice, "garbage")
		s.remote:FireClient(s.alice, nil)
		local bob = host:addPlayer("Bob")
		s.remote:FireClient(bob, { cue = "chest" })
		t:isNil(findSound(host, "Cue_chest"))
		t:equal(controller:getSoundCount(), 3)
		t:isFalse(controller:playCue("not_a_cue"))

		-- Local UI cue: plays directly, and a repeated local cue is throttled in the same tick.
		t:isTrue(controller:playCue("ui_click"))
		t:isTrue(findSound(host, "Cue_ui_click") ~= nil)
		local countAfterClick = controller:getSoundCount()
		t:isFalse(controller:playCue("ui_click"), "immediate repeat is throttled")
		t:equal(controller:getSoundCount(), countAfterClick)

		controller:stop()
		t:equal(controller:getSoundCount(), 0, "stop destroys every Sound")
		s.remote:FireClient(s.alice, { cue = "harvest" })
		t:equal(controller:getSoundCount(), 0, "stopped controller ignores remote cues")
	end)

	t:test("server AudioService broadcasts real game cues through the AudioCue remote", function()
		local s = serverSetup()
		local h, alice = s.h, s.alice
		t:equal(#h.host.clientEvents, 0, "no audio cue at boot")
		t:equal(#h:notifications(alice), 0)
		t:equal(s.controller:getSoundCount(), 0)

		-- Boarding completes quest 1 -> quest_complete for Alice.
		local board = h.station:FindFirstChild("DepartureBoard")
		h:moveNear(alice, board)
		h:trigger(h:prompt(board), alice)
		local questSound = findSound(h.host, "Cue_quest_complete")
		t:isTrue(questSound ~= nil, "quest_complete reached the client")
		t:equal(questSound.SoundId, AudioDefs.get("quest_complete").testAssetId)
		t:isTrue(questSound.Played == true)

		-- Travel -> train_whistle; Exploring -> looped ambience.
		h:advanceUntilPhase("Travel", 10)
		t:isTrue(findSound(h.host, "Cue_train_whistle") ~= nil, "train_whistle on departure")
		h:advanceUntilPhase("Exploring", 20)
		local ambience = findSound(h.host, "Cue_ambience_foret")
		t:isTrue(ambience ~= nil and ambience.Looped == true, "ambience_foret loops on arrival")

		-- Harvest and chest cues.
		local node = h.island:FindFirstChild("Node_BoisDeSylve")
		h:moveNear(alice, node)
		h:advance(0.3)
		h:trigger(h:prompt(node), alice)
		t:isTrue(findSound(h.host, "Cue_harvest") ~= nil, "harvest cue")
		local chest = h.island:FindFirstChild("Chest")
		h:moveNear(alice, chest)
		h:advance(0.3)
		h:trigger(h:prompt(chest), alice)
		t:isTrue(findSound(h.host, "Cue_chest") ~= nil, "chest cue")

		-- Totems and the Foret secret.
		local key = "Player_" .. tostring(alice.UserId)
		h.context.trainRuntime:updateProfile(key, function(data)
			data.resources.SeveCristalline = 3
		end)
		for index = 1, 3 do
			local totem = h.island:FindFirstChild("Totem_" .. index)
			h:moveNear(alice, totem)
			h:advance(0.3)
			h:trigger(h:prompt(totem), alice)
			if index < 3 then
				h:wait(0.25)
			end
		end
		t:isTrue(findSound(h.host, "Cue_totem") ~= nil, "totem cue")
		t:isTrue(findSound(h.host, "Cue_secret_solved") ~= nil, "secret_solved cue")

		-- Event transitions (Warning and Active) also broadcast world cues.
		h.context.eventHandleTransition("Warning")
		t:isTrue(findSound(h.host, "Cue_event_warning") ~= nil, "event_warning cue")
		h.context.eventHandleTransition("Active")
		t:isTrue(findSound(h.host, "Cue_event_active") ~= nil, "event_active cue")

		local cues = cueSet(h)
		for _, expected in
			{
				"quest_complete",
				"train_whistle",
				"ambience_foret",
				"harvest",
				"chest",
				"totem",
				"secret_solved",
				"event_warning",
				"event_active",
			}
		do
			t:isTrue(cues[expected] == true, "AudioCue payload sent for " .. expected)
		end

		-- AudioCue and QuestSync payloads never pollute the Notify notification list.
		for _, entry in h:notifications(alice) do
			t:equal(entry.event, "Notify")
		end
		s.controller:stop()
	end)
end
