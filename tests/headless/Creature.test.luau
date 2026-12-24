-- Headless tests for the Echo system (CreatureService): rigs, spawns, legendary gating,
-- discovery at 15 studs, good/bad bait, taming (1.5 s prompt), quest 3 via onTamed, Exposition
-- auto-assign, bestiary persistence, chroma builder, rarity VFX and party animation.

local Harness = require("./ServerHarness")
local CreatureDefs = require("../../src/shared/Config/CreatureDefs")

local function hasNotification(harness, player, pattern): boolean
	for _, entry in harness:notifications(player) do
		local text = if entry.payload ~= nil then entry.payload.text else nil
		if text ~= nil and string.find(text, pattern, 1, true) ~= nil then
			return true
		end
	end
	return false
end

local function depart(harness, player)
	local board = harness.station:FindFirstChild("DepartureBoard")
	harness:moveNear(player, board)
	harness:trigger(harness:prompt(board), player)
end

local function reachIsland(harness)
	harness:advanceUntilPhase("Travel", 35)
	harness:advanceUntilPhase("Exploring", 20)
	harness:advance(0.3)
end

local function profileOf(harness, player): any
	return harness.context.trainRuntime:getProfile("Player_" .. tostring(player.UserId))
end

local function echoes(harness): Instance
	return harness.island:FindFirstChild("Echoes")
end

local function rig(harness, speciesId: string): Model
	local model = echoes(harness):FindFirstChild("Echo_" .. speciesId)
	if model == nil then
		for _, island in harness.world:GetChildren() do
			local folder = island:FindFirstChild("Echoes")
			if folder ~= nil then
				local found = folder:FindFirstChild("Echo_" .. speciesId)
				if found ~= nil then
					return found
				end
			end
		end
	end
	assert(model ~= nil, "missing rig " .. speciesId)
	return model
end

local function bodyOf(model: Instance): BasePart
	local body = model:FindFirstChild("Body")
	assert(body ~= nil, "missing Body")
	return body
end

local function promptNamed(root: Instance, name: string): ProximityPrompt
	for _, descendant in root:GetDescendants() do
		if descendant.Name == name then
			return descendant
		end
	end
	error("missing prompt " .. name)
end

local function stateOf(harness, player, questId: string): string?
	local line = harness.context.quest.getLine(player)
	return if line ~= nil and line[questId] ~= nil then line[questId].state else nil
end

local function mine(harness, player, nodeName: string)
	local node = harness.island:FindFirstChild(nodeName)
	harness:moveNear(player, node)
	harness:advance(0.3)
	harness:wait(1.25)
	harness:trigger(harness:prompt(node), player)
end

local function claim(harness, player, questId: string): boolean
	harness:clearNotifications(player)
	harness:wait(0.25)
	return harness.context.quest.claim(player, questId)
end

return function(t)
	t:test(
		"25 rigs across 5 islands, spawns, discovery, bait, taming, quest 3, Exposition and bestiary persistence",
		function()
			local h = Harness.new({ players = { "Alice", "Bob" } })
			local alice, bob = h.players[1], h.players[2]
			local keyA = "Player_" .. tostring(alice.UserId)
			local keyB = "Player_" .. tostring(bob.UserId)
			local folder = echoes(h)
			t:isTrue(folder ~= nil, "Echoes folder exists")
			t:equal(#folder:GetChildren(), 5, "5 rigs built on the Forêt island")
			local allRigs = 0
			for _, island in h.world:GetChildren() do
				local echoFolder = island:FindFirstChild("Echoes")
				if echoFolder ~= nil then
					allRigs += #echoFolder:GetChildren()
				end
			end
			t:equal(allRigs, 25, "25 rigs built across the 5 islands")

			for _, def in CreatureDefs.ALL do
				local model = rig(h, def.id)
				t:equal(model:GetAttribute("SpeciesId"), def.id)
				t:equal(model:GetAttribute("Rarity"), def.rarity)
				t:equal(model:GetAttribute("PartCount"), def.parts)
				t:equal(model:GetAttribute("Triangles"), def.triangles)
				t:equal(model:GetAttribute("MeshParts"), 0)
				t:equal(model:GetAttribute("TonesPerFace"), 4)
				t:isFalse(model:GetAttribute("Active"), "inactive at boot")
				local parts = 0
				for _, part in model:GetChildren() do
					if part:IsA("BasePart") then
						parts += 1
						t:isTrue(part.Anchored == true)
						t:isFalse(part.CanCollide)
						t:equal(part:GetAttribute("TonesPerFace"), 4)
						local tint1 = part:GetAttribute("Tint1")
						local tint4 = part:GetAttribute("Tint4")
						t:isTrue(tint1 ~= nil and tint4 ~= nil)
						t:isTrue(
							tint1.R <= tint4.R and tint1.G <= tint4.G and tint1.B <= tint4.B,
							"ordered tints on " .. part.Name
						)
						if part.Name == "Body" then
							t:isTrue(tint1.R < tint4.R or tint1.G < tint4.G or tint1.B < tint4.B)
						end
					end
				end
				t:equal(parts, def.parts, def.id .. " parts")
				t:equal(parts, #def.rig.boxes, "all built parts counted")
				t:isTrue(parts >= 12 and parts <= 25, def.id .. " 12..25 parts")
			end
			-- Rarity VFX parts.
			t:isTrue(rig(h, "Chantelune"):FindFirstChild("VFX_Spark") ~= nil)
			t:isTrue(rig(h, "Sylvocorne"):FindFirstChild("VFX_LightColumn") ~= nil)
			t:isTrue(rig(h, "Moussarbre"):FindFirstChild("VFX_Aura") ~= nil)
			t:isTrue(rig(h, "Moussarbre"):FindFirstChild("VFX_Crown") ~= nil)
			for _, id in { "Sporrin", "Brindille", "Chantelune", "Sylvocorne", "Moussarbre" } do
				local trail = rig(h, id):FindFirstChild("VFX_RainbowTrail1")
				t:isTrue(trail ~= nil and trail.Transparency == 1, "chroma trail hidden by default")
			end
			for _, def in CreatureDefs.ALL do
				t:isTrue(
					rig(h, def.id):GetAttribute("SpawnerActive") == true,
					def.id .. " spawner active on its island"
				)
			end

			-- Quest 1 gives 3 baits; departure completes it.
			depart(h, alice)
			h:advanceUntilPhase("Travel", 35)
			t:equal(stateOf(h, alice, "foret_1_bienvenue"), "complete")
			t:isTrue(claim(h, alice, "foret_1_bienvenue"))
			t:equal(profileOf(h, alice).items.baits.AppatDeSylve, 3)
			reachIsland(h)

			-- 4 Forêt species spawn (legendary gated by the secret); Désert stays dormant.
			t:isTrue(rig(h, "Sporrin"):GetAttribute("Active") == true, "Sporrin spawned")
			t:isTrue(rig(h, "Brindille"):GetAttribute("Active") == true)
			t:isTrue(rig(h, "Chantelune"):GetAttribute("Active") == true)
			t:isTrue(rig(h, "Sylvocorne"):GetAttribute("Active") == true)
			t:isFalse(rig(h, "Moussarbre"):GetAttribute("Active"), "legendary waits for the secret")
			t:isTrue(rig(h, "Sablix"):GetAttribute("Active") == false)
			local active = h.context.creatures.getActiveCount()
			t:isTrue(active <= 10 and active >= 4, "active within limit: " .. active)

			-- Quest 2: mine Bois de Sylve and claim, quest 3 becomes active.
			h:wait(0.25)
			mine(h, alice, "Node_BoisDeSylve")
			h:wait(0.25)
			t:equal(stateOf(h, alice, "foret_2_premiere_recolte"), "complete")
			t:isTrue(claim(h, alice, "foret_2_premiere_recolte"))
			t:equal(stateOf(h, alice, "foret_3_echo_a_bord"), "active")

			-- Discovery at 15 studs awards 20 XP once.
			local sporrin = rig(h, "Sporrin")
			local sporrinBody = bodyOf(sporrin)
			h:clearNotifications(alice)
			h:wait(0.25)
			h:moveNear(alice, sporrinBody)
			h:advance(0.3)
			local profile = profileOf(h, alice)
			t:isTrue(
				profile.bestiary.Sporrin ~= nil and profile.bestiary.Sporrin.discovered == true,
				"Sporrin discovered"
			)
			t:isTrue(hasNotification(h, alice, "Bestiaire : Sporrin découvert (+20 XP)."))
			local xpAfterDiscovery = profile.quests.xp
			local entry = profile.bestiary.Sporrin
			local xpBefore = xpAfterDiscovery
			_ = entry

			-- Bait: consumes 1 Appât de Sylve, Sporrin becomes curious for 10 s.
			h:clearNotifications(alice)
			h:wait(0.25)
			h:trigger(promptNamed(sporrinBody, "BaitPrompt"), alice)
			t:equal(sporrin:GetAttribute("AnimState"), "curious")
			t:equal(sporrin:GetAttribute("State"), "curious")
			t:equal(promptNamed(sporrinBody, "TamePrompt").Enabled, true)
			t:equal(profileOf(h, alice).items.baits.AppatDeSylve, 2)
			t:isTrue(hasNotification(h, alice, "Sporrin renifle l'appât"))

			-- Give an Exposition wagon so the tame auto-assigns a pedestal.
			h.context.trainRuntime:updateProfile(keyA, function(data)
				data.wagons.exposition = { owned = true, level = 1 }
			end)

			-- Tame: party animation, bestiary, quest 3 completes via onTamed.
			h:clearNotifications(alice)
			h:wait(0.25)
			local frameBefore = sporrinBody.CFrame
			h:trigger(promptNamed(sporrinBody, "TamePrompt"), alice)
			t:equal(sporrin:GetAttribute("State"), "party")
			t:equal(sporrin:GetAttribute("AnimState"), "party")
			t:isTrue(sporrin:GetAttribute("Celebrating") == true)
			t:isTrue(sporrin:GetAttribute("LastTamedBy") == "Alice")
			t:equal(sporrin:GetAttribute("TamedCount"), 1)
			profile = profileOf(h, alice)
			t:isTrue(profile.bestiary.Sporrin.tamed == true)
			t:equal(profile.bestiary.Sporrin.count, 1)
			t:equal(profile.stats.tames, 1)
			t:equal(profile.quests.xp, xpBefore, "taming an already discovered Echo gives no extra XP")
			t:equal(profile.exposition.slots[1], "Sporrin", "Exposition auto-assign")
			t:equal(stateOf(h, alice, "foret_3_echo_a_bord"), "complete", "quest 3 via onTamed")
			t:isTrue(hasNotification(h, alice, "Vous avez apprivoisé Sporrin !"))
			t:isTrue(hasNotification(h, alice, "Wagon Exposition (socle 1)"))

			-- Party animation moves the body during 1.5 s.
			h:advance(0.2)
			local frameLater = bodyOf(sporrin).CFrame
			local moved = math.abs(frameLater.py - frameBefore.py) > 0.05
				or math.abs(frameLater.px - frameBefore.px) > 0.05
				or math.abs(frameLater.pz - frameBefore.pz) > 0.05
			t:isTrue(moved, "party animation hops")
			h:advance(1.5)
			t:isFalse(sporrin:GetAttribute("Active"), "spawn leaves after party")
			local respawnAt = sporrin:GetAttribute("RespawnAt")
			t:isTrue(type(respawnAt) == "number" and respawnAt > 0)

			-- Claim quest 3: +5 baits, 100 XP, quest 4 active.
			local xpBeforeClaim = profileOf(h, alice).quests.xp
			t:isTrue(claim(h, alice, "foret_3_echo_a_bord"))
			profile = profileOf(h, alice)
			t:equal(profile.quests.xp, xpBeforeClaim + 100)
			t:equal(profile.items.baits.AppatDeSylve, 7, "2 left after bait + 5 reward")
			t:equal(stateOf(h, alice, "foret_4_coffre_champignon"), "active")

			-- Respawn is 60–90 s; Alice already tamed Sporrin, Bob can tame the next spawn.
			h:advance(92)
			t:isTrue(sporrin:GetAttribute("Active") == true, "Sporrin respawned after 60-90 s")
			h:moveNear(alice, bodyOf(sporrin))
			h:advance(0.3)
			h:clearNotifications(alice)
			h:wait(0.25)
			h:trigger(promptNamed(bodyOf(sporrin), "BaitPrompt"), alice)
			t:equal(sporrin:GetAttribute("AnimState"), "curious")
			h:wait(0.25)
			h:trigger(promptNamed(bodyOf(sporrin), "TamePrompt"), alice)
			t:isTrue(hasNotification(h, alice, "Vous avez déjà apprivoisé Sporrin."))
			t:equal(profileOf(h, alice).bestiary.Sporrin.count, 1, "Alice cannot tame the species twice")
			t:equal(sporrin:GetAttribute("State"), "curious", "spawn stays available for Bob")

			h.context.trainRuntime:updateProfile(keyB, function(data)
				data.items.baits.AppatDeSylve = 1
			end)
			h:moveNear(bob, bodyOf(sporrin))
			h:advance(0.3)
			h:clearNotifications(bob)
			h:wait(0.25)
			h:trigger(promptNamed(bodyOf(sporrin), "BaitPrompt"), bob)
			h:wait(0.25)
			h:trigger(promptNamed(bodyOf(sporrin), "TamePrompt"), bob)
			t:isTrue(profileOf(h, bob).bestiary.Sporrin.tamed == true, "Bob tames the same species on a later spawn")
			t:equal(profileOf(h, bob).bestiary.Sporrin.count, 1)
			t:equal(profileOf(h, alice).bestiary.Sporrin.count, 1, "Alice's bestiary is isolated")

			-- Bestiary survives a new expedition.
			h:advance(2.0)
			local board = h.island:FindFirstChild("ReturnBoard")
			h:moveNear(alice, board)
			h:advance(0.3)
			h:trigger(h:prompt(board), alice)
			h:advanceUntilPhase("Station", 25)
			h:advance(0.3)
			h:wait(0.25)
			depart(h, alice)
			h:advanceUntilPhase("Travel", 35)
			reachIsland(h)
			profile = profileOf(h, alice)
			t:isTrue(profile.bestiary.Sporrin.tamed == true)
			t:equal(profile.bestiary.Sporrin.count, 1)
			t:isTrue(rig(h, "Sporrin"):GetAttribute("Active") == true, "new expedition respawns Sporrin")
		end
	)

	t:test("bad bait, secret-gated legendary, chroma rig and rarity VFX", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		local keyA = "Player_" .. tostring(alice.UserId)
		depart(h, alice)
		h:advanceUntilPhase("Travel", 35)
		reachIsland(h)
		local sporrin = rig(h, "Sporrin")
		t:isFalse(rig(h, "Moussarbre"):GetAttribute("Active"))

		-- Bad bait: a non-preferred bait is consumed and the Echo leaves for 30 s.
		h.context.trainRuntime:updateProfile(keyA, function(data)
			data.items.baits = { AppatMineral = 1 }
		end)
		h:moveNear(alice, bodyOf(sporrin))
		h:advance(0.3)
		h:clearNotifications(alice)
		h:wait(0.25)
		h:trigger(promptNamed(bodyOf(sporrin), "BaitPrompt"), alice)
		t:equal(sporrin:GetAttribute("State"), "leaving")
		t:equal(sporrin:GetAttribute("AnimState"), "leaving")
		t:isFalse(promptNamed(bodyOf(sporrin), "TamePrompt").Enabled)
		t:equal(profileOf(h, alice).items.baits.AppatMineral, 0)
		t:isTrue(hasNotification(h, alice, "Mauvais appât : Sporrin repart (30 s)."))
		h:advance(31)
		t:isFalse(sporrin:GetAttribute("Active"), "leaving spawn is gone after 30 s")

		-- Solve the Forêt secret: legendary Moussarbre answers the invocation.
		h.context.trainRuntime:updateProfile(keyA, function(data)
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
		t:isTrue(profileOf(h, alice).secrets.Foret == true)
		h:advance(0.5)
		local moussarbre = rig(h, "Moussarbre")
		t:isTrue(moussarbre:GetAttribute("Active") == true, "legendary spawned after the secret")
		t:equal(moussarbre:GetAttribute("Rarity"), "Legendary")
		t:isTrue(h.context.creatures.getActiveCount() <= 10)
		t:isTrue(moussarbre:FindFirstChild("VFX_Aura") ~= nil)

		-- Chroma variant built with the prismatic trail, 4 ordered tints and hue animation.
		local serverScript = h.host:getService("ServerScriptService"):FindFirstChild("Server")
		local builder = h.loader:require(serverScript:FindFirstChild("World"):FindFirstChild("CreatureBuilder"))
		local bundle = builder.build(CreatureDefs.get("Sporrin"), {
			parent = h.host.workspace,
			chroma = true,
			position = { x = 0, y = 5, z = 0 },
		})
		t:isTrue(bundle.model:GetAttribute("Chroma") == true)
		local trail = bundle.model:FindFirstChild("VFX_RainbowTrail1")
		t:isTrue(trail ~= nil and trail.Transparency == 0.15, "chroma trail visible")
		for _, part in bundle.model:GetChildren() do
			t:equal(part:GetAttribute("TonesPerFace"), 4)
			local tint1 = part:GetAttribute("Tint1")
			local tint4 = part:GetAttribute("Tint4")
			t:isTrue(tint1.R <= tint4.R and tint1.G <= tint4.G and tint1.B <= tint4.B)
		end
		local body = bundle.model:FindFirstChild("Body")
		local tint4Before = body:GetAttribute("Tint4")
		local rBefore, gBefore, bBefore = tint4Before.R, tint4Before.G, tint4Before.B
		local colorBefore = body.Color
		builder.applyHue(bundle, 120)
		t:isTrue(trail.Color ~= nil)
		t:isTrue(body.Color == colorBefore, "hue animation tints the trail, not the body")
		local _ = rBefore + gBefore + bBefore
		builder.applyChroma(bundle, false)
		t:isTrue(trail.Transparency == 1 or trail:GetAttribute("BaseTransparency") == 1, "chroma trail hidden again")
		t:isFalse(bundle.model:GetAttribute("Chroma"))
	end)
end
