-- Headless end-to-end tests for biomes 2-5 (Désert, Royaume glacé, Îles célestes, Monde
-- volcanique): locked refusal, unlocking and departure, active/hidden islands, terrain budget,
-- resources, chests, secret activators, Vault/guardian/Core, cloud bells, Echoes, event
-- multiplier/reward, ambience, legendaries and return to the Foret station.

local Harness = require("./ServerHarness")
local AssetBudget = require("../../src/shared/Game/AssetBudget")
local BiomeDefs = require("../../src/shared/Config/BiomeDefs")
local BiomeSecrets = require("../../src/shared/Game/BiomeSecrets")
local CreatureDefs = require("../../src/shared/Config/CreatureDefs")

local BIOME_IDS = { "Desert", "RoyaumeGlace", "IlesCelestes", "MondeVolcanique" }

local EXPECTED = {
	Desert = {
		name = "Désert de cristal",
		ambientMood = "DesertClear",
		ambience = "ambience_desert",
		eventId = "Sandstorm",
		eventName = "Tempête de sable",
		eventResource = "EclatDeQuartz",
		eventReward = "CoeurDeSoleil",
		eventRewardAmount = 1,
		eventActiveSeconds = 75,
		costResource = "CoeurDeSoleil",
		coreId = "NoyauDAmbre",
		coreName = "Noyau d'Ambre",
		guardianId = "Solarion",
	},
	RoyaumeGlace = {
		name = "Royaume glacé",
		ambientMood = "IceClear",
		ambience = "ambience_glace",
		eventId = "Aurora",
		eventName = "Aurore boréale",
		eventResource = "EclatDAurore",
		eventReward = "EclatDAurore",
		eventRewardAmount = 1,
		eventActiveSeconds = 70,
		costResource = "EclatDAurore",
		coreId = "NoyauDeGivre",
		coreName = "Noyau de Givre",
		guardianId = "Stellacorne",
	},
	IlesCelestes = {
		name = "Îles célestes",
		ambientMood = "SkyClear",
		ambience = "ambience_celestes",
		eventId = "GoldenIsland",
		eventName = "Île au trésor éphémère",
		eventResource = "EtherLeger",
		eventReward = "EclatDEtoile",
		eventRewardAmount = 1,
		eventActiveSeconds = 90,
		costResource = "EclatDEtoile",
		coreId = "NoyauDEther",
		coreName = "Noyau d'Éther",
		guardianId = "Etherion",
	},
	MondeVolcanique = {
		name = "Monde volcanique",
		ambientMood = "VolcanoClear",
		ambience = "ambience_volcan",
		eventId = "Eruption",
		eventName = "Éruption imminente",
		eventResource = "BraiseVive",
		eventReward = "BraiseVive",
		eventRewardAmount = 2,
		eventActiveSeconds = 80,
		costResource = "GlaceBleue",
		coreId = "NoyauDeMagma",
		coreName = "Noyau de Magma",
		guardianId = "Volkanos",
	},
}

local function hasNotification(harness, player, pattern: string): boolean
	for _, entry in harness:notifications(player) do
		local text = if entry.payload ~= nil then entry.payload.text else nil
		if text ~= nil and string.find(text, pattern, 1, true) ~= nil then
			return true
		end
	end
	return false
end

local function keyOf(player): string
	return "Player_" .. tostring(player.UserId)
end

local function profileOf(harness, player): any
	return harness.context.trainRuntime:getProfile(keyOf(player))
end

local function activeIsland(harness): Instance
	local world = harness.context.world
	if world ~= nil and world.island ~= nil then
		return world.island
	end
	return harness.island
end

local function requestReturn(harness, player)
	local board = activeIsland(harness):FindFirstChild("ReturnBoard")
	harness:moveNear(player, board)
	harness:advance(0.3)
	harness:trigger(harness:prompt(board), player)
end

local function reachIsland(harness)
	harness:advanceUntilPhase("Travel", 35)
	harness:advanceUntilPhase("Exploring", 20)
	harness:advance(0.3)
end

local function mine(harness, player, nodeName: string, hits: number)
	local node = activeIsland(harness):FindFirstChild(nodeName)
	harness:moveNear(player, node)
	harness:advance(0.3)
	for _ = 1, hits do
		harness:wait(1.25) -- respect the T0 maillet hold (1.2 s)
		harness:trigger(harness:prompt(node), player)
	end
end

local function waitForEventPhase(harness, phase: string, maxSeconds: number?): number
	return harness:advanceUntil(function()
		return activeIsland(harness):GetAttribute("EventPhase") == phase
	end, maxSeconds or 120, "event phase " .. phase)
end

local function nodeNameForResource(biomeId: string, resourceId: string): string
	for _, resource in BiomeDefs.get(biomeId).resources do
		if resource.id == resourceId then
			return resource.nodeName
		end
	end
	error("missing resource " .. resourceId .. " in " .. biomeId)
end

local function firstOtherResource(biomeId: string, excluded: string): string
	for _, resource in BiomeDefs.get(biomeId).resources do
		if resource.id ~= excluded then
			return resource.nodeName
		end
	end
	error("no other resource in " .. biomeId)
end

local function rig(island: Instance, speciesId: string): Model
	local folder = island:FindFirstChild("Echoes")
	assert(folder ~= nil, "missing Echoes folder")
	local model = folder:FindFirstChild("Echo_" .. speciesId)
	assert(model ~= nil, "missing rig " .. speciesId)
	return model
end

local function islandTriangleCount(island: Instance): number
	local triangles = 0
	for _, descendant in island:GetDescendants() do
		if descendant:IsA("BasePart") then
			triangles += 12
		end
	end
	return triangles
end

local function assertIslandHidden(t, island: Instance, biomeId: string)
	t:isFalse(island:GetAttribute("Active"), biomeId .. " island inactive")
	local ground = island:FindFirstChild("Ground_9_9")
	t:isTrue(ground ~= nil, biomeId .. " ground exists")
	t:equal(ground.Transparency, 1, biomeId .. " ground hidden")
	t:isFalse(ground.CanCollide, biomeId .. " ground no collide")
	t:isFalse(ground.CanQuery, biomeId .. " ground no query")
	local node = island:FindFirstChild("Node_" .. BiomeDefs.get(biomeId).resources[1].id)
	t:isTrue(node ~= nil)
	local prompt = node:FindFirstChildOfClass("ProximityPrompt")
	t:isTrue(prompt ~= nil)
	t:isFalse(prompt.Enabled)
	local vein = island:FindFirstChild("CoopVein")
	t:isTrue(vein ~= nil, biomeId .. " coop vein exists")
	local veinPrompt = vein:FindFirstChildOfClass("ProximityPrompt")
	t:isTrue(veinPrompt ~= nil)
	t:isFalse(veinPrompt.Enabled, biomeId .. " coop vein prompt hidden")
end

return function(t)
	t:test("biomes 2-5 boot hidden and refuse a locked departure", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		t:equal(h:phase(), "Station")
		t:equal(h:attribute("BiomeId"), "Foret")
		local forest = h.world:FindFirstChild("Island")
		t:isTrue(forest ~= nil)
		t:isTrue(forest:GetAttribute("Active") == true, "Forêt island active at boot")
		for _, biomeId in BIOME_IDS do
			local island = h.world:FindFirstChild("Island_" .. biomeId)
			t:isTrue(island ~= nil, "island model " .. biomeId)
			t:equal(island:GetAttribute("BiomeId"), biomeId)
			t:equal(island:GetAttribute("BiomeName"), EXPECTED[biomeId].name)
			t:isFalse(island:GetAttribute("Active"), biomeId .. " hidden at boot")
			assertIslandHidden(t, island, biomeId)
		end
		local board = h.station:FindFirstChild("DepartureBoard")
		h:moveNear(alice, board)
		h:advance(0.3)
		for _, biomeId in BIOME_IDS do
			local ok, why = h.context.boarding:requestDeparture(alice, {
				biomeId = biomeId,
				openToAll = false,
			})
			t:isFalse(ok, biomeId .. " locked")
			t:equal(why, "BIOME_LOCKED")
			t:equal(h:phase(), "Station")
			t:equal(h:attribute("BiomeId"), "Foret")
			t:equal(h:attribute("BiomeName"), "Forêt de Sylve")
			t:equal(h.context.world.activeBiomeId, "Foret")
			t:isTrue(forest:GetAttribute("Active") == true)
		end
		local unknownOk, unknownWhy = h.context.boarding:requestDeparture(alice, { biomeId = "Atlantide" })
		t:isFalse(unknownOk)
		t:equal(unknownWhy, "BIOME_LOCKED")
		-- Unlocking one biome does not unlock the others.
		h.context.trainRuntime:updateProfile(keyOf(alice), function(profile)
			profile.unlocks.biomes.Desert = true
		end)
		local iceOk, iceWhy = h.context.boarding:requestDeparture(alice, { biomeId = "RoyaumeGlace" })
		t:isFalse(iceOk)
		t:equal(iceWhy, "BIOME_LOCKED")
		t:equal(h:attribute("BiomeId"), "Foret")
	end)

	for _, biomeId in BIOME_IDS do
		t:test(biomeId .. ": unlock, play, secret, event, Echoes and return to Foret", function()
			local expected = EXPECTED[biomeId]
			local def = BiomeDefs.get(biomeId)
			local secret = BiomeSecrets.get(biomeId)
			local h = Harness.new({ players = { "Alice" } })
			local alice = h.players[1]
			local forest = h.world:FindFirstChild("Island")
			h:moveNear(alice, h.station:FindFirstChild("DepartureBoard"))
			h:advance(0.3)

			-- Locked refusal, then unlock and depart to the requested biome.
			local lockedOk, lockedWhy = h.context.boarding:requestDeparture(alice, { biomeId = biomeId })
			t:isFalse(lockedOk)
			t:equal(lockedWhy, "BIOME_LOCKED")
			h.context.trainRuntime:updateProfile(keyOf(alice), function(profile)
				profile.unlocks.biomes[biomeId] = true
			end)
			local ok, why = h.context.boarding:requestDeparture(alice, {
				biomeId = biomeId,
				openToAll = false,
			})
			t:isTrue(ok, tostring(why))
			t:equal(h:attribute("BiomeId"), biomeId)
			t:equal(h:attribute("BiomeName"), expected.name)
			t:equal(h:attribute("TargetBiomeId"), biomeId)
			reachIsland(h)

			-- Active island alias, state attributes and the old Forêt island masked.
			local island = activeIsland(h)
			t:equal(h:phase(), "Exploring")
			t:equal(island.Name, "Island_" .. biomeId)
			t:equal(island:GetAttribute("BiomeId"), biomeId)
			t:equal(island:GetAttribute("BiomeName"), expected.name)
			t:isTrue(island:GetAttribute("Active") == true)
			t:equal(h.context.world.activeBiomeId, biomeId)
			t:equal(h.context.world.island, island)
			t:equal(h:attribute("BiomeId"), biomeId)
			assertIslandHidden(t, forest, "Foret")
			for _, otherId in BIOME_IDS do
				local other = h.world:FindFirstChild("Island_" .. otherId)
				if otherId == biomeId then
					t:isTrue(other:GetAttribute("Active") == true, otherId .. " active")
				else
					assertIslandHidden(t, other, otherId)
				end
			end

			-- Terrain: 400 voxel columns, resources, waterfall and island triangle budget.
			local groundCount = 0
			for _, child in island:GetChildren() do
				if string.sub(child.Name, 1, 7) == "Ground_" then
					groundCount += 1
				end
			end
			t:equal(groundCount, 400, "20 x 20 voxel columns")
			t:isTrue(island:FindFirstChild("Stream") ~= nil)
			t:isTrue(island:FindFirstChild("Waterfall") ~= nil)
			t:isTrue(island:FindFirstChild("Dock") ~= nil)
			t:isTrue(island:FindFirstChild("ReturnBoard") ~= nil)
			local triangles = islandTriangleCount(island)
			local budget = AssetBudget.validateIslandTriangles(triangles)
			t:equal(#budget.errors, 0, table.concat(budget.errors, "; "))
			t:equal(#budget.warnings, 0, table.concat(budget.warnings, "; "))
			t:isTrue(triangles <= AssetBudget.ISLAND_TARGET, string.format("%s uses %d triangles", biomeId, triangles))

			-- 4 resource nodes, 2 chests, 3 activators, closed Vault and hidden guardian.
			local resourceById: { [string]: any } = {}
			for _, resource in def.resources do
				resourceById[resource.id] = resource
				local node = island:FindFirstChild(resource.nodeName)
				t:isTrue(node ~= nil, "missing node " .. resource.nodeName)
				t:equal(node:GetAttribute("ResourceId"), resource.id)
				t:equal(node:GetAttribute("Rare"), resource.rare)
				t:equal(node:GetAttribute("HitsLeft"), 3)
				local prompt = h:prompt(node)
				t:isTrue(prompt.Enabled == true, resource.nodeName .. " prompt enabled")
				t:equal(prompt.ObjectText, resource.name)
			end
			local veinPart = island:FindFirstChild("CoopVein")
			t:isTrue(veinPart ~= nil, "missing CoopVein")
			t:equal(veinPart:GetAttribute("ResourceId"), def.coopVein.resourceId)
			t:equal(veinPart:GetAttribute("Rare"), true)
			t:equal(veinPart:GetAttribute("Coop"), true)
			t:equal(veinPart:GetAttribute("HitsLeft"), 3)
			local veinPrompt = h:prompt(veinPart)
			t:isTrue(veinPrompt.Enabled == true, "CoopVein prompt enabled")
			t:equal(veinPrompt.ActionText, "Récolter à 2")
			t:equal(veinPrompt.ObjectText, string.format("%s — %s", def.coopVein.name, def.coopVein.resourceName))
			t:equal(veinPrompt.MaxActivationDistance, 8)
			t:equal(veinPrompt.HoldDuration, 1.2)
			for _, chest in def.chests do
				local part = island:FindFirstChild(chest.id)
				t:isTrue(part ~= nil, "missing chest " .. chest.id)
				t:equal(part:GetAttribute("Kind"), chest.kind)
				t:equal(part:GetAttribute("Hidden"), chest.hidden)
				local prompt = h:prompt(part)
				t:isTrue(prompt.Enabled == true)
				t:equal(prompt.ObjectText, chest.name)
			end
			local vault = island:FindFirstChild("Vault")
			t:isTrue(vault ~= nil)
			t:isFalse(vault:GetAttribute("Open"))
			local guardian = island:FindFirstChild("Guardian")
			t:isTrue(guardian ~= nil, "guardian part")
			t:isFalse(guardian:GetAttribute("Awake"))
			t:equal(guardian.Transparency, 1)
			t:isFalse(guardian.CanCollide)

			-- Echoes: 5 rigs on the island, 4 active, legendary gated by the biome secret.
			local roster = CreatureDefs.forBiome(biomeId)
			t:equal(#roster, 5)
			local legendaryId: string? = nil
			for _, creature in roster do
				local model = rig(island, creature.id)
				local active = model:GetAttribute("Active") == true
				if creature.rarity == "Legendary" then
					legendaryId = creature.id
					t:isFalse(active, creature.id .. " waits for the secret")
				else
					t:isTrue(active, creature.id .. " spawned")
				end
				t:equal(model:GetAttribute("SpawnerActive"), true)
			end
			t:isTrue(legendaryId ~= nil)
			t:equal(legendaryId, expected.guardianId)
			t:equal(rig(forest, "Sporrin"):GetAttribute("Active"), false, "Forêt Echo inactive here")

			-- Idle ambience and event schedule for this biome.
			t:equal(island:GetAttribute("EventId"), expected.eventId)
			t:equal(island:GetAttribute("EventBiomeId"), biomeId)
			t:equal(island:GetAttribute("EventPhase"), "Idle")
			t:equal(island:GetAttribute("EventTriggerDelay"), 96)
			t:equal(island:GetAttribute("EventMultiplier"), 1)
			t:equal(island:GetAttribute("AmbientMood"), expected.ambientMood)
			t:equal(island:GetAttribute("SoundAmbience"), expected.ambience)
			if biomeId == "IlesCelestes" then
				t:equal(island:GetAttribute("CloudBellsRung"), false)
			end

			-- Cloud bells (Îles célestes only): 3 bells reveal the 3 cloud bridges.
			if biomeId == "IlesCelestes" then
				for index = 1, 3 do
					local bridge = island:FindFirstChild("CloudBridge_" .. index)
					t:isTrue(bridge ~= nil, "cloud bridge " .. index)
					t:equal(bridge.Transparency, 1)
					t:isFalse(bridge.CanCollide)
					t:isFalse(bridge:GetAttribute("Appeared"))
					local bell = island:FindFirstChild("Cloche_" .. index)
					t:isTrue(bell ~= nil)
					t:isFalse(bell:GetAttribute("Activated"))
					local bellPrompt = h:prompt(bell)
					t:equal(bellPrompt.ActionText, "Faire sonner")
					t:equal(bellPrompt.ObjectText, string.format("Cloche de vent %d/3", index))
					h:wait(0.25)
					h:moveNear(alice, bell)
					h:advance(0.3)
					h:trigger(bellPrompt, alice)
					t:isTrue(bell:GetAttribute("Activated"))
					t:equal(island:GetAttribute("CloudBellsRung"), index == 3)
				end
				for index = 1, 3 do
					local bridge = island:FindFirstChild("CloudBridge_" .. index)
					t:equal(bridge.Transparency, 0.35)
					t:isTrue(bridge.CanCollide)
					t:isTrue(bridge:GetAttribute("Appeared"))
				end
				t:isTrue(hasNotification(h, alice, "Les 3 cloches de vent résonnent"))
			end

			-- Event: Active doubles the event resource, 5 cooperative hits reward the biome resource.
			waitForEventPhase(h, "Active", 160)
			t:equal(island:GetAttribute("EventMultiplier"), 2)
			t:equal(island:GetAttribute("EventHarvestCount"), 0)
			t:isTrue(hasNotification(h, alice, expected.eventName))
			local eventNode = nodeNameForResource(biomeId, expected.eventResource)
			mine(h, alice, eventNode, 3)
			local profile = profileOf(h, alice)
			t:equal(profile.resources[expected.eventResource], 60, expected.eventResource .. " doubled during Active")
			t:equal(island:GetAttribute("EventHarvestCount"), 3)
			h:wait(0.25)
			mine(h, alice, firstOtherResource(biomeId, expected.eventResource), 2)
			profile = profileOf(h, alice)
			t:equal(island:GetAttribute("EventHarvestCount"), 5)
			waitForEventPhase(h, "Ending", expected.eventActiveSeconds + 10)
			t:equal(island:GetAttribute("EventMultiplier"), 1)
			profile = profileOf(h, alice)
			local expectedRewardTotal = if expected.eventReward == expected.eventResource
				then 60 + expected.eventRewardAmount
				else expected.eventRewardAmount
			t:equal(profile.resources[expected.eventReward], expectedRewardTotal, "event reward")
			t:isTrue(hasNotification(h, alice, expected.eventName .. " terminée"))
			waitForEventPhase(h, "Idle", 10)
			t:equal(island:GetAttribute("AmbientMood"), expected.ambientMood)
			t:equal(island:GetAttribute("SoundAmbience"), expected.ambience)

			-- Secret: 3 activators cost the biome resource, open the Vault and wake the guardian.
			h.context.trainRuntime:updateProfile(keyOf(alice), function(data)
				data.resources[expected.costResource] = 5
			end)
			for index = 1, 3 do
				local partName = def.totems[index].partName
				local totem = island:FindFirstChild(partName)
				t:isTrue(totem ~= nil, "missing activator " .. partName)
				t:isFalse(totem:GetAttribute("Activated"))
				local prompt = h:prompt(totem)
				t:isTrue(prompt.Enabled == true)
				t:equal(prompt.ObjectText, string.format("%s %d/3", secret.promptName, index))
				h:clearNotifications(alice)
				h:wait(0.25)
				h:moveNear(alice, totem)
				h:advance(0.3)
				h:trigger(prompt, alice)
				t:isTrue(totem:GetAttribute("Activated"), partName .. " activated")
				local remaining = 5 - index
				t:equal(profileOf(h, alice).resources[expected.costResource], remaining)
				if index < 3 then
					t:isFalse(vault:GetAttribute("Open"))
					t:equal(guardian.Transparency, 1)
				end
			end
			profile = profileOf(h, alice)
			t:isTrue(profile.secrets[biomeId] == true, "profile secret flag")
			t:isTrue(profile.items.cores[expected.coreId] == true, "core reward " .. expected.coreId)
			t:isTrue(vault:GetAttribute("Open"))
			t:isTrue(guardian:GetAttribute("Awake"))
			t:equal(guardian.Transparency, 0)
			t:isTrue(guardian.CanCollide)
			t:isTrue(hasNotification(h, alice, expected.coreName))
			for _, otherId in BIOME_IDS do
				if otherId ~= biomeId then
					t:isFalse(profile.secrets[otherId] == true, otherId .. " secret untouched")
				end
			end
			h:advance(0.5)
			local legendary = rig(island, expected.guardianId)
			t:isTrue(legendary:GetAttribute("Active") == true, "legendary spawned after the secret")
			t:equal(legendary:GetAttribute("Rarity"), "Legendary")

			-- Return to the station restores the Forêt island and masks this biome again.
			h:clearNotifications(alice)
			h:wait(0.25)
			requestReturn(h, alice)
			t:equal(h:phase(), "Returning")
			h:advanceUntilPhase("Station", 20)
			h:advance(0.3)
			t:equal(h:phase(), "Station")
			t:equal(h:attribute("BiomeId"), "Foret")
			t:equal(h:attribute("BiomeName"), "Forêt de Sylve")
			t:equal(h.context.world.activeBiomeId, "Foret")
			t:equal(h.context.world.island, forest)
			t:isTrue(forest:GetAttribute("Active") == true)
			t:equal(forest:FindFirstChild("Ground_9_9").Transparency, 0)
			t:isTrue(h:prompt(forest:FindFirstChild("Node_BoisDeSylve")).Enabled == true)
			t:isTrue(h:prompt(forest:FindFirstChild("ReturnBoard")).Enabled == true)
			assertIslandHidden(t, island, biomeId)
			t:isFalse(vault:GetAttribute("Open"), "secret visual reset on return")
			t:equal(guardian.Transparency, 1)
			t:isTrue(hasNotification(h, alice, "Retour à la gare"))
			-- No handler failure or bootstrap failure in the logs.
			for _, entry in h.host.logs do
				if entry.source == "warn" then
					t:isFalse(
						string.find(entry.text, "handler failed", 1, true) ~= nil,
						"handler failure: " .. entry.text
					)
				end
				t:isFalse(
					string.find(entry.text, "bootstrap failed", 1, true) ~= nil,
					"bootstrap failure: " .. entry.text
				)
			end
		end)
	end
end
