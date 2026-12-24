--!strict
-- Echo system (all five biomes): 25 procedural rigs (5 per biome, each in its island Echoes
-- folder), weighted spawns for the active island with chroma variants, bait (good 10 s curious /
-- bad 30 s leaving), taming with a 1.5 s prompt, bestiary discovery at 15 studs, per-player once
-- (chroma separately), respawn 60–90 s after a tame, legendary spawn gated by the biome secret,
-- party animation and rarity/chroma VFX. Taming calls QuestService.onTamed (quest 3 "Un Écho à bord") and
-- auto-assigns the Echo to the Exposition wagon when it is owned. All state is server-side.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lifecycle = require(ReplicatedStorage.Shared.Core.Lifecycle)
local CreatureDefs = require(ReplicatedStorage.Shared.Config.CreatureDefs)
local BiomeDefs = require(ReplicatedStorage.Shared.Config.BiomeDefs)
local TameRules = require(ReplicatedStorage.Shared.Game.TameRules)
local ProgressionRules = require(ReplicatedStorage.Shared.Game.ProgressionRules)
local BestiaryViewModel = require(ReplicatedStorage.Shared.Game.BestiaryViewModel)
local ExpositionRules = require(ReplicatedStorage.Shared.Game.ExpositionRules)
local IslandBuilder = require(script.Parent.Parent.World.IslandBuilder)
local CreatureBuilder = require(script.Parent.Parent.World.CreatureBuilder)
local Validators = require(script.Parent.Parent.Security.Validators)
local TrainService = require(script.Parent.TrainService)

export type CreatureApi = {
	reset: () -> (),
	getActiveCount: () -> number,
	getSpeciesState: (string) -> string?,
	sync: (Player) -> (),
}

local CreatureService: Lifecycle.System = {
	name = "CreatureService",
}

local BAIT_LABELS: { [string]: string } = {
	AppatDeSylve = "Appât de Sylve",
	AppatMineral = "Appât Minéral",
	AppatDeGivre = "Appât Givré",
	AppatDEther = "Appât d'Éther",
	AppatDeBraise = "Appât de Braise",
}

local PARTY_SECONDS = 1.5
local SPAWNER_RADIUS = 120

type Slot = {
	def: any,
	biomeId: string,
	bundle: any,
	index: number,
	spawnCount: number,
	active: boolean,
	chroma: boolean,
	tamed: boolean,
	state: string,
	spawnSeed: number,
	respawnAt: number?,
	curiousUntil: number?,
	leavingUntil: number?,
	partyUntil: number?,
	discoveredBy: { [Player]: boolean },
	baitPrompt: ProximityPrompt,
	tamePrompt: ProximityPrompt,
	center: Vector3,
	animTime: number,
}

local function formatBait(baitId: string): string
	return BAIT_LABELS[baitId] or baitId
end

CreatureService.init = function(context)
	local world = context.world :: IslandBuilder.World
	local guard = context.guard :: any
	local logger: any = context.logger.child("Creature")
	local connections: { RBXScriptConnection } = {}
	local slots: { Slot } = {}
	local bySpecies: { [string]: Slot } = {}

	local function activeBiomeId(): string
		return world.activeBiomeId or "Foret"
	end

	-- Build one Echoes folder per island with its 5 biome rigs and prompts.
	for _, biomeId in BiomeDefs.IDS do
		local record = world.islands[biomeId]
		if record ~= nil then
			local existing = record.island:FindFirstChild("Echoes")
			if existing ~= nil then
				existing:Destroy()
			end
			local folder = Instance.new("Folder")
			folder.Name = "Echoes"
			folder.Parent = record.island
			for _, def in CreatureDefs.forBiome(biomeId) do
				local bundle = CreatureBuilder.build(def, { parent = folder })
				local root = bundle.root
				local baitPrompt = Instance.new("ProximityPrompt")
				baitPrompt.Name = "BaitPrompt"
				baitPrompt.ActionText = "Poser un appât"
				baitPrompt.ObjectText = def.name
				baitPrompt.HoldDuration = 0.3
				baitPrompt.MaxActivationDistance = TameRules.BAIT_RADIUS
				baitPrompt.RequiresLineOfSight = false
				baitPrompt.Enabled = false
				baitPrompt.Parent = root

				local tamePrompt = Instance.new("ProximityPrompt")
				tamePrompt.Name = "TamePrompt"
				tamePrompt.ActionText = "Apprivoiser"
				tamePrompt.ObjectText = def.name
				tamePrompt.HoldDuration = 1.5
				tamePrompt.MaxActivationDistance = TameRules.BAIT_RADIUS
				tamePrompt.RequiresLineOfSight = false
				tamePrompt.Enabled = false
				tamePrompt.Parent = root

				local spawn = def.spawn or { x = 0, y = 0, z = 0 }
				local slot: Slot = {
					def = def,
					biomeId = biomeId,
					bundle = bundle,
					index = #slots + 1,
					spawnCount = 0,
					active = false,
					chroma = false,
					tamed = false,
					state = "idle",
					spawnSeed = 0,
					respawnAt = 0,
					discoveredBy = {},
					baitPrompt = baitPrompt,
					tamePrompt = tamePrompt,
					center = Vector3.new(spawn.x, spawn.y + 1.5, spawn.z),
					animTime = 0,
				}
				table.insert(slots, slot)
				bySpecies[def.id] = slot
				bundle.model:SetAttribute("SpawnerActive", true)
				bundle.model:SetAttribute("Active", false)
				bundle.model:SetAttribute("State", "dormant")
				CreatureBuilder.setVisible(bundle, false)
			end
		end
	end

	local function isExploring(): boolean
		local expedition = context.expedition
		if expedition == nil then
			return false
		end
		return expedition:getPhase() == "Exploring"
	end

	local function getProfile(player: Player): any
		local runtime: any = context.trainRuntime
		if runtime == nil then
			return nil
		end
		return runtime:getProfile(TrainService.playerKey(player))
	end

	local function mutateProfile(player: Player, mutate: (any) -> ()): boolean
		local runtime: any = context.trainRuntime
		if runtime == nil then
			return false
		end
		return runtime:updateProfile(TrainService.playerKey(player), mutate) == true
	end

	local function playCue(cue: string, position: Vector3?)
		local audio: any = context.audio
		if audio ~= nil then
			audio:play(cue, position)
		end
	end

	local function hasPlayerNear(position: Vector3, radius: number): boolean
		for _, player in Players:GetPlayers() do
			local root = Validators.getRoot(player)
			if root ~= nil and (root.Position - position).Magnitude <= radius then
				return true
			end
		end
		return false
	end

	local function secretSolved(biomeId: string): boolean
		for _, player in Players:GetPlayers() do
			local profile = getProfile(player)
			if profile ~= nil and type(profile.secrets) == "table" and profile.secrets[biomeId] == true then
				return true
			end
		end
		return false
	end

	local function setPromptEnabled(slot: Slot, bait: boolean, tame: boolean)
		slot.baitPrompt.Enabled = bait
		slot.tamePrompt.Enabled = tame
	end

	local function deactivate(slot: Slot, respawnDelay: number?)
		local now = os.clock()
		slot.active = false
		slot.tamed = true
		slot.state = "idle"
		slot.curiousUntil = nil
		slot.leavingUntil = nil
		slot.partyUntil = nil
		setPromptEnabled(slot, false, false)
		slot.bundle.model:SetAttribute("Active", false)
		slot.bundle.model:SetAttribute("State", "inactive")
		slot.bundle.model:SetAttribute("AnimState", "idle")
		slot.bundle.model:SetAttribute("Celebrating", false)
		slot.bundle.model:SetAttribute("Curious", false)
		CreatureBuilder.setVisible(slot.bundle, false)
		if respawnDelay ~= nil then
			slot.respawnAt = now + respawnDelay
		else
			slot.respawnAt = now + TameRules.rollRespawn(slot.spawnSeed + 17)
		end
	end

	local function activate(slot: Slot)
		slot.spawnCount += 1
		local expeditionCount = tonumber(context.expeditionCount) or 0
		local seed = expeditionCount * 7919 + slot.index * 977 + slot.spawnCount * 131 + 17
		slot.spawnSeed = seed
		slot.chroma = TameRules.rollChroma(seed, slot.def.rarity)
		slot.active = true
		slot.tamed = false
		slot.state = "idle"
		slot.curiousUntil = nil
		slot.leavingUntil = nil
		slot.partyUntil = nil
		slot.discoveredBy = {}
		slot.animTime = 0
		CreatureBuilder.applyChroma(slot.bundle, slot.chroma)
		CreatureBuilder.setVisible(slot.bundle, true)
		local model = slot.bundle.model
		model:SetAttribute("Active", true)
		model:SetAttribute("State", "idle")
		model:SetAttribute("AnimState", "idle")
		model:SetAttribute("Chroma", slot.chroma)
		model:SetAttribute("SpawnSeed", seed)
		model:SetAttribute("Tamed", false)
		model:SetAttribute("Celebrating", false)
		model:SetAttribute("Curious", false)
		setPromptEnabled(slot, true, false)
		local cry = "echo_cry_" .. string.lower(slot.def.rarity)
		playCue(cry, slot.center)
		-- Keep the body at its spawn position when the rig is re-shown.
		for _, entry in slot.bundle.parts do
			local box = entry.box
			entry.part.CFrame =
				CFrame.new(slot.center.X + box.pos[1], slot.center.Y - 1.5 + box.pos[2], slot.center.Z + box.pos[3])
		end
		logger.info("Echo spawned", { species = slot.def.id, chroma = slot.chroma, seed = seed })
	end

	local function reset()
		for _, slot in slots do
			slot.spawnCount = 0
			slot.respawnAt = 0
			slot.discoveredBy = {}
			deactivate(slot, 0)
			slot.respawnAt = 0
			slot.bundle.model:SetAttribute("State", "inactive")
			slot.bundle.model:SetAttribute("LastTamedBy", "")
		end
		logger.info("Echo slots reset", { slots = #slots })
	end

	local function notify(player: Player, text: string, kind: string)
		guard:notify(player, { text = text, kind = kind })
	end

	local bestiarySyncEvent: RemoteEvent = guard:createEvent("BestiarySync")
	local function syncBestiary(player: Player)
		local profile = getProfile(player)
		if profile == nil then
			return
		end
		local bestiary = if type(profile.bestiary) == "table" then profile.bestiary else {}
		bestiarySyncEvent:FireClient(player, BestiaryViewModel.buildPayload(bestiary, CreatureDefs.ALL))
	end
	guard:createEvent("BestiaryRequest", function(player: Player)
		syncBestiary(player)
	end)

	local function onBaitTriggered(slot: Slot, player: Player)
		if slot.biomeId ~= activeBiomeId() then
			return
		end
		if not isExploring() then
			notify(player, "Le convoi n'est pas encore arrivé sur l'île.", "info")
			return
		end
		local expedition: any = context.expedition
		if expedition ~= nil and not expedition:isMember(player) then
			notify(player, "Tu ne fais pas partie de ce convoi.", "warn")
			return
		end
		if not slot.active or slot.state == "party" then
			return
		end
		if not Validators.isNear(player, slot.center, TameRules.BAIT_RADIUS) then
			logger.warn("Rejected bait trigger: player too far", { player = player.Name, species = slot.def.id })
			return
		end
		if slot.state == "curious" then
			notify(player, string.format("%s est déjà intéressé par l'appât.", slot.def.name), "info")
			return
		end
		if slot.state ~= "idle" then
			notify(player, string.format("%s s'éloigne, laissez-le revenir.", slot.def.name), "warn")
			return
		end
		local outcome = "none"
		mutateProfile(player, function(profile)
			if type(profile.items) ~= "table" then
				return
			end
			outcome = TameRules.consumeBait(profile.items.baits, slot.def.bait)
		end)
		if outcome == "none" then
			notify(
				player,
				string.format("Il faut un %s pour attirer %s.", formatBait(slot.def.bait), slot.def.name),
				"warn"
			)
			return
		end
		local baitQuest: any = context.quest
		if baitQuest ~= nil then
			baitQuest.onBaitPlaced(player)
		end
		local nextState, seconds = TameRules.baitOutcome(outcome)
		local now = os.clock()
		local model = slot.bundle.model
		if nextState == "curious" then
			slot.state = "curious"
			slot.curiousUntil = now + seconds
			setPromptEnabled(slot, false, true)
			model:SetAttribute("State", "curious")
			model:SetAttribute("AnimState", "curious")
			model:SetAttribute("Curious", true)
			notify(
				player,
				string.format("%s renifle l'appât et s'approche (%d s) — apprivoisez-le !", slot.def.name, seconds),
				"gain"
			)
			playCue("echo_curious", slot.center)
		else
			slot.state = "leaving"
			slot.leavingUntil = now + seconds
			setPromptEnabled(slot, false, false)
			model:SetAttribute("State", "leaving")
			model:SetAttribute("AnimState", "leaving")
			model:SetAttribute("Curious", false)
			notify(player, string.format("Mauvais appât : %s repart (%d s).", slot.def.name, seconds), "warn")
			playCue("echo_leave", slot.center)
		end
	end

	local function onTameTriggered(slot: Slot, player: Player)
		if slot.biomeId ~= activeBiomeId() then
			return
		end
		if not isExploring() then
			notify(player, "Le convoi n'est pas encore arrivé sur l'île.", "info")
			return
		end
		local expedition: any = context.expedition
		if expedition ~= nil and not expedition:isMember(player) then
			notify(player, "Tu ne fais pas partie de ce convoi.", "warn")
			return
		end
		if not slot.active or slot.state == "party" then
			return
		end
		if not Validators.isNear(player, slot.center, TameRules.BAIT_RADIUS) then
			logger.warn("Rejected tame trigger: player too far", { player = player.Name, species = slot.def.id })
			return
		end
		local now = os.clock()
		if slot.state ~= "curious" or slot.curiousUntil == nil or now > slot.curiousUntil then
			notify(player, string.format("Il faut d'abord attirer %s avec un appât.", slot.def.name), "warn")
			return
		end
		local profile = getProfile(player)
		if profile == nil then
			notify(player, "Profil indisponible.", "warn")
			return
		end
		local bestiary = if type(profile.bestiary) == "table" then profile.bestiary else {}
		local allowed = TameRules.canTame(bestiary, slot.def, slot.chroma)
		if not allowed then
			local label = if slot.chroma then slot.def.name .. " chromatique" else slot.def.name
			notify(player, string.format("Vous avez déjà apprivoisé %s.", label), "warn")
			return
		end

		local outcome: any = nil
		local assignedSlot: number? = nil
		local tameProgression: any = nil
		local chroma = slot.chroma
		mutateProfile(player, function(data)
			if type(data.bestiary) ~= "table" then
				data.bestiary = {}
			end
			local result = TameRules.tame(data.bestiary, slot.def, chroma)
			outcome = result
			if result.ok then
				ProgressionRules.ensure(data)
				local gained = tonumber(result.xp) or 0
				if gained > 0 then
					tameProgression = ProgressionRules.applyXp(data, gained, "tame")
				end
				data.stats.tames = (tonumber(data.stats.tames) or 0) + 1
				local assigned, slotIndex = ExpositionRules.autoAssign(data, slot.def.id)
				if assigned then
					assignedSlot = slotIndex
				end
			end
		end)

		if outcome == nil or not outcome.ok then
			notify(player, string.format("Vous avez déjà apprivoisé %s.", slot.def.name), "warn")
			return
		end

		slot.state = "party"
		slot.tamed = true
		slot.partyUntil = now + PARTY_SECONDS
		slot.curiousUntil = nil
		setPromptEnabled(slot, false, false)
		local model = slot.bundle.model
		model:SetAttribute("State", "party")
		model:SetAttribute("AnimState", "party")
		model:SetAttribute("Celebrating", true)
		model:SetAttribute("Curious", false)
		model:SetAttribute("Tamed", true)
		model:SetAttribute("LastTamedBy", player.Name)
		model:SetAttribute("TamedCount", (tonumber(model:GetAttribute("TamedCount")) or 0) + 1)
		model:SetAttribute("RespawnAt", now + PARTY_SECONDS)

		local label = if chroma then slot.def.name .. " chromatique" else slot.def.name
		local text = string.format("Vous avez apprivoisé %s !", label)
		if outcome.xp > 0 then
			text ..= string.format(" +%d XP.", outcome.xp)
		else
			text ..= "."
		end
		if assignedSlot ~= nil then
			text ..= string.format(" Exposé au Wagon Exposition (socle %d).", assignedSlot)
		end
		notify(player, text, "gain")
		playCue("echo_tame", slot.center)
		playCue("echo_cry_" .. string.lower(slot.def.rarity), slot.center)
		if tameProgression ~= nil and context.progression ~= nil then
			context.progression:announce(player, tameProgression)
		end
		syncBestiary(player)

		local quest: any = context.quest
		if quest ~= nil then
			quest.onTamed(player, slot.def.id)
			if outcome.firstDiscovery then
				quest.onDiscovered(player, slot.def.id, chroma)
			end
			if chroma then
				quest.onChromaTamed(player)
			end
		end
		local boarding: any = context.boarding
		if boarding ~= nil then
			boarding:count("tames")
		end
		logger.info("Echo tamed", {
			player = player.Name,
			species = slot.def.id,
			chroma = chroma,
			expositionSlot = assignedSlot,
		})
	end

	for _, slot in slots do
		table.insert(
			connections,
			slot.baitPrompt.Triggered:Connect(function(player: Player)
				onBaitTriggered(slot, player)
			end)
		)
		table.insert(
			connections,
			slot.tamePrompt.Triggered:Connect(function(player: Player)
				onTameTriggered(slot, player)
			end)
		)
	end

	local function updateDiscovery()
		for _, slot in slots do
			if slot.active and slot.state ~= "party" then
				for _, player in Players:GetPlayers() do
					if slot.discoveredBy[player] ~= true then
						local root = Validators.getRoot(player)
						if root ~= nil and (root.Position - slot.center).Magnitude <= TameRules.DISCOVERY_RADIUS then
							local profile = getProfile(player)
							if profile ~= nil then
								local bestiary = if type(profile.bestiary) == "table" then profile.bestiary else {}
								local entry: any = bestiary[slot.def.id]
								local needsDiscovery = type(entry) ~= "table"
									or entry.discovered ~= true
									or (slot.chroma and entry.chroma ~= true)
								slot.discoveredBy[player] = true
								if needsDiscovery then
									local gained = 0
									local firstSpecies = false
									local firstChroma = false
									local discoveryProgression: any = nil
									mutateProfile(player, function(data)
										if type(data.bestiary) ~= "table" then
											data.bestiary = {}
										end
										local result = TameRules.discover(data.bestiary, slot.def, slot.chroma)
										gained = result.xp
										firstSpecies = result.first
										firstChroma = result.chromaFirst
										if gained > 0 then
											ProgressionRules.ensure(data)
											discoveryProgression = ProgressionRules.applyXp(data, gained, "discovery")
										end
									end)
									if gained > 0 then
										if discoveryProgression ~= nil and context.progression ~= nil then
											context.progression:announce(player, discoveryProgression)
										end
										syncBestiary(player)
										local discoveryQuest: any = context.quest
										if discoveryQuest ~= nil and firstSpecies then
											discoveryQuest.onDiscovered(player, slot.def.id, false)
										end
										local label = if slot.chroma
											then slot.def.name .. " chromatique"
											else slot.def.name
										local text = string.format("Bestiaire : %s découvert (+%d XP).", label, gained)
										if firstChroma and not firstSpecies then
											text = string.format(
												"Variante chromatique découverte : %s (+%d XP).",
												slot.def.name,
												gained
											)
										end
										notify(player, text, "gain")
										playCue("echo_discovered", slot.center)
										logger.info("Echo discovered", {
											player = player.Name,
											species = slot.def.id,
											chroma = slot.chroma,
										})
									end
								end
							end
						end
					end
				end
			end
		end
	end

	local function updateAnimations(dt: number)
		local stepDt = math.min(math.max(dt, 0), 0.1)
		for _, slot in slots do
			if slot.active then
				slot.animTime += stepDt
				local pose = TameRules.animPose(slot.state, slot.animTime, slot.chroma)
				local spawn = slot.def.spawn or { x = 0, y = 0, z = 0 }
				local baseY = spawn.y
				for _, entry in slot.bundle.parts do
					local box = entry.box
					entry.part.CFrame = CFrame.new(
						slot.center.X + box.pos[1],
						baseY + box.pos[2] + pose.bob + pose.hop,
						slot.center.Z + box.pos[3]
					) * CFrame.Angles(pose.tilt, pose.yaw, 0)
				end
				if slot.chroma then
					CreatureBuilder.applyHue(slot.bundle, pose.hue)
				end
				slot.bundle.model:SetAttribute("AnimTime", slot.animTime)
				slot.bundle.model:SetAttribute("Celebrating", pose.celebrating)
			end
		end
	end

	local function updateSlots(now: number)
		local activeBiome = activeBiomeId()
		for _, slot in slots do
			if slot.active and slot.biomeId ~= activeBiome then
				deactivate(slot, 0)
				slot.respawnAt = 0
			end
			if slot.active then
				if slot.state == "curious" and slot.curiousUntil ~= nil and now >= slot.curiousUntil then
					slot.state = "idle"
					slot.curiousUntil = nil
					setPromptEnabled(slot, true, false)
					slot.bundle.model:SetAttribute("State", "idle")
					slot.bundle.model:SetAttribute("AnimState", "idle")
					slot.bundle.model:SetAttribute("Curious", false)
				elseif slot.state == "leaving" and slot.leavingUntil ~= nil and now >= slot.leavingUntil then
					deactivate(slot)
				elseif slot.state == "party" and slot.partyUntil ~= nil and now >= slot.partyUntil then
					local delay = TameRules.rollRespawn(slot.spawnSeed + 29)
					deactivate(slot, delay)
					slot.bundle.model:SetAttribute("RespawnAt", now + delay)
				end
			elseif isExploring() and slot.biomeId == activeBiome then
				-- Legendary only answers the biome secret invocation; spawners sleep when no
				-- player is within 120 studs.
				local legendaryLocked = slot.def.rarity == "Legendary" and not secretSolved(slot.biomeId)
				local playerNear = hasPlayerNear(slot.center, SPAWNER_RADIUS)
				local timerReady = slot.respawnAt == nil or now >= slot.respawnAt
				if not legendaryLocked and playerNear and timerReady then
					activate(slot)
				end
			end
		end
	end

	local api: CreatureApi = {
		reset = reset,
		getActiveCount = function(): number
			local count = 0
			for _, slot in slots do
				if slot.active then
					count += 1
				end
			end
			return count
		end,
		getSpeciesState = function(speciesId: string): string?
			local slot = bySpecies[speciesId]
			if slot == nil then
				return nil
			end
			if not slot.active then
				return "inactive"
			end
			return slot.state
		end,
		sync = syncBestiary,
	}
	context.creatures = api
	context.creatureConnections = connections

	reset()

	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt: number)
			local stepDt = math.min(math.max(dt, 0), 0.1)
			local now = os.clock()
			updateSlots(now)
			updateDiscovery()
			updateAnimations(stepDt)
		end)
	)

	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(player: Player)
			for _, slot in slots do
				slot.discoveredBy[player] = nil
			end
		end)
	)

	logger.info("Creature system initialized", { rigs = #CreatureDefs.ALL, slots = #slots, biomes = #BiomeDefs.IDS })
end

CreatureService.stop = function(context)
	local connections: { RBXScriptConnection }? = context.creatureConnections
	if connections ~= nil then
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
	end
	context.creatureConnections = nil
	context.creatures = nil
end

return CreatureService
