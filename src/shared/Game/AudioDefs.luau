--!strict
-- BLOCK EXPRESS — audio cue definitions (phase 3/5/6, GDD part 1 § 2). Pure data, no requires.
-- Every cue maps to a generated test WAV in assets/BLOCK_EXPRESS/audio/ (ready to upload before
-- phase 8) and to a built-in Roblox rbxasset test sound used in game until the upload.
-- maxDistance = 0 means local/UI/global cue; > 0 means a world cue (played with distance).

export type CueDef = {
	id: string,
	file: string,
	testAssetId: string,
	category: string,
	volume: number,
	playbackSpeed: number,
	duration: number,
	maxDistance: number,
	looped: boolean,
	description: string,
}

local PING = "rbxasset://sounds/electronicpingshort.wav"
local SWITCH = "rbxasset://sounds/switch3.wav"
local CLICK = "rbxasset://sounds/clickfast.wav"

local LIST: { CueDef } = {
	{
		id = "ui_click",
		file = "ui_click.wav",
		testAssetId = SWITCH,
		category = "ui",
		volume = 0.45,
		playbackSpeed = 1.15,
		duration = 0.08,
		maxDistance = 0,
		looped = false,
		description = "Clic d'interface (bouton, navigation).",
	},
	{
		id = "ui_open",
		file = "ui_open.wav",
		testAssetId = CLICK,
		category = "ui",
		volume = 0.45,
		playbackSpeed = 1,
		duration = 0.12,
		maxDistance = 0,
		looped = false,
		description = "Ouverture d'un panneau (Train, Quêtes).",
	},
	{
		id = "quest_complete",
		file = "quest_complete.wav",
		testAssetId = PING,
		category = "ui",
		volume = 0.6,
		playbackSpeed = 1.2,
		duration = 0.4,
		maxDistance = 0,
		looped = false,
		description = "Quête terminée, à réclamer.",
	},
	{
		id = "quest_claim",
		file = "quest_claim.wav",
		testAssetId = PING,
		category = "ui",
		volume = 0.65,
		playbackSpeed = 1.45,
		duration = 0.35,
		maxDistance = 0,
		looped = false,
		description = "Récompense de quête réclamée.",
	},
	{
		id = "harvest",
		file = "harvest.wav",
		testAssetId = SWITCH,
		category = "world",
		volume = 0.5,
		playbackSpeed = 0.85,
		duration = 0.12,
		maxDistance = 40,
		looped = false,
		description = "Coup de maillet sur un nœud.",
	},
	{
		id = "chest",
		file = "chest.wav",
		testAssetId = PING,
		category = "world",
		volume = 0.6,
		playbackSpeed = 1.1,
		duration = 0.35,
		maxDistance = 50,
		looped = false,
		description = "Ouverture d'un coffre.",
	},
	{
		id = "totem",
		file = "totem.wav",
		testAssetId = PING,
		category = "world",
		volume = 0.6,
		playbackSpeed = 0.9,
		duration = 0.3,
		maxDistance = 40,
		looped = false,
		description = "Totem de la Sylve activé.",
	},
	{
		id = "secret_solved",
		file = "secret_solved.wav",
		testAssetId = PING,
		category = "world",
		volume = 0.75,
		playbackSpeed = 0.8,
		duration = 0.6,
		maxDistance = 0,
		looped = false,
		description = "Secret de biome résolu (global).",
	},
	{
		id = "event_warning",
		file = "event_warning.wav",
		testAssetId = SWITCH,
		category = "ambience",
		volume = 0.65,
		playbackSpeed = 0.8,
		duration = 0.4,
		maxDistance = 0,
		looped = false,
		description = "Alerte avant un événement d'île.",
	},
	{
		id = "event_active",
		file = "event_active.wav",
		testAssetId = PING,
		category = "ambience",
		volume = 0.7,
		playbackSpeed = 1.1,
		duration = 0.5,
		maxDistance = 0,
		looped = false,
		description = "Début de la Pluie de spores.",
	},
	{
		id = "event_ending",
		file = "event_ending.wav",
		testAssetId = PING,
		category = "ambience",
		volume = 0.6,
		playbackSpeed = 0.7,
		duration = 0.4,
		maxDistance = 0,
		looped = false,
		description = "Fin de la Pluie de spores.",
	},
	{
		id = "echo_discovered",
		file = "echo_discovered.wav",
		testAssetId = PING,
		category = "echo",
		volume = 0.55,
		playbackSpeed = 1.1,
		duration = 0.25,
		maxDistance = 0,
		looped = false,
		description = "Nouvelle espèce ajoutée au bestiaire.",
	},
	{
		id = "echo_curious",
		file = "echo_curious.wav",
		testAssetId = PING,
		category = "echo",
		volume = 0.55,
		playbackSpeed = 1.25,
		duration = 0.3,
		maxDistance = 50,
		looped = false,
		description = "Écho qui renifle le bon appât.",
	},
	{
		id = "echo_leave",
		file = "echo_leave.wav",
		testAssetId = SWITCH,
		category = "echo",
		volume = 0.5,
		playbackSpeed = 0.65,
		duration = 0.25,
		maxDistance = 50,
		looped = false,
		description = "Écho qui repart après un mauvais appât.",
	},
	{
		id = "echo_tame",
		file = "echo_tame.wav",
		testAssetId = PING,
		category = "echo",
		volume = 0.75,
		playbackSpeed = 1.3,
		duration = 0.6,
		maxDistance = 60,
		looped = false,
		description = "Apprivoisement réussi (fête).",
	},
	{
		id = "echo_cry_common",
		file = "echo_cry_common.wav",
		testAssetId = PING,
		category = "echo",
		volume = 0.35,
		playbackSpeed = 0.9,
		duration = 0.25,
		maxDistance = 70,
		looped = false,
		description = "Cri d'un Écho commun.",
	},
	{
		id = "echo_cry_rare",
		file = "echo_cry_rare.wav",
		testAssetId = PING,
		category = "echo",
		volume = 0.45,
		playbackSpeed = 1.05,
		duration = 0.35,
		maxDistance = 80,
		looped = false,
		description = "Cri d'un Écho rare (carillon).",
	},
	{
		id = "echo_cry_epic",
		file = "echo_cry_epic.wav",
		testAssetId = PING,
		category = "echo",
		volume = 0.55,
		playbackSpeed = 1.2,
		duration = 0.5,
		maxDistance = 90,
		looped = false,
		description = "Cri d'un Écho épique.",
	},
	{
		id = "echo_cry_legendary",
		file = "echo_cry_legendary.wav",
		testAssetId = PING,
		category = "echo",
		volume = 0.7,
		playbackSpeed = 0.65,
		duration = 0.8,
		maxDistance = 110,
		looped = false,
		description = "Cri unique d'un Écho légendaire.",
	},
	{
		id = "train_whistle",
		file = "train_whistle.wav",
		testAssetId = PING,
		category = "train",
		volume = 0.55,
		playbackSpeed = 0.75,
		duration = 0.7,
		maxDistance = 0,
		looped = false,
		description = "Sifflet du convoi au départ.",
	},
	{
		id = "ambience_foret",
		file = "ambience_foret.wav",
		testAssetId = CLICK,
		category = "ambience",
		volume = 0.25,
		playbackSpeed = 0.5,
		duration = 2.0,
		maxDistance = 0,
		looped = true,
		description = "Ambiance de la Forêt de Sylve (boucle).",
	},
	{
		id = "ambience_desert",
		file = "ambience_desert.wav",
		testAssetId = CLICK,
		category = "ambience",
		volume = 0.25,
		playbackSpeed = 0.5,
		duration = 2.0,
		maxDistance = 0,
		looped = true,
		description = "Ambiance : Désert de cristal (boucle).",
	},
	{
		id = "ambience_glace",
		file = "ambience_glace.wav",
		testAssetId = CLICK,
		category = "ambience",
		volume = 0.25,
		playbackSpeed = 0.5,
		duration = 2.0,
		maxDistance = 0,
		looped = true,
		description = "Ambiance : Royaume glacé (boucle).",
	},
	{
		id = "ambience_celestes",
		file = "ambience_celestes.wav",
		testAssetId = CLICK,
		category = "ambience",
		volume = 0.25,
		playbackSpeed = 0.5,
		duration = 2.0,
		maxDistance = 0,
		looped = true,
		description = "Ambiance : Îles célestes (boucle).",
	},
	{
		id = "ambience_volcan",
		file = "ambience_volcan.wav",
		testAssetId = CLICK,
		category = "ambience",
		volume = 0.25,
		playbackSpeed = 0.5,
		duration = 2.0,
		maxDistance = 0,
		looped = true,
		description = "Ambiance : Monde volcanique (boucle).",
	},
}

local BY_ID: { [string]: CueDef } = {}
for _, cue in LIST do
	BY_ID[cue.id] = cue
end

local AudioDefs: any = {
	ALL = LIST,
	BY_ID = BY_ID,
	MAX_CONCURRENT = 24,
}

function AudioDefs.get(id: string): CueDef?
	if type(id) ~= "string" then
		return nil
	end
	return BY_ID[id]
end

function AudioDefs.exists(id: string): boolean
	return BY_ID[id] ~= nil
end

function AudioDefs.isLocal(id: string): boolean
	local cue = BY_ID[id]
	return cue ~= nil and cue.maxDistance == 0
end

function AudioDefs.isLooped(id: string): boolean
	local cue = BY_ID[id]
	return cue ~= nil and cue.looped == true
end

function AudioDefs.list(): { CueDef }
	return LIST
end

-- Server payload for the AudioCue RemoteEvent: { cue, position? = { x, y, z } }.
function AudioDefs.payload(id: string, x: number?, y: number?, z: number?): any
	local cue = BY_ID[id]
	if cue == nil then
		return nil
	end
	local payload: any = { cue = cue.id }
	if x ~= nil and y ~= nil and z ~= nil then
		payload.position = { x = x, y = y, z = z }
	end
	return payload
end

return table.freeze(AudioDefs)
