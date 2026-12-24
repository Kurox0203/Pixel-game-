--!strict
-- BLOCK EXPRESS — quest definitions (phase 6): 12 line quests, 5 side ("biome") quests and the
-- 8-quest daily pool (3 picked per UTC day). Pure data: no Roblox API.
-- Line quests unlock in order when the previous one is claimed; side and daily quests are all
-- active. Rewards are applied by QuestService (XP goes through ProgressionRules).

export type Objective = {
	kind: string,
	resourceId: string?,
	chestId: string?,
	biomeId: string?,
	wagonId: string?,
	recipeId: string?,
	target: number,
}

export type Reward = {
	xp: number?,
	prismes: number?,
	resources: { [string]: number }?,
	baits: { [string]: number }?,
	seeds: { [string]: boolean }?,
	blueprints: { [string]: boolean }?,
	title: string?,
	decor: string?,
	skin: string?,
	toolTier: number?,
	toolName: string?,
	consumable: { kind: string, id: string, amount: number }?,
}

export type QuestDef = {
	id: string,
	order: number,
	name: string,
	description: string,
	objectives: { Objective },
	reward: Reward,
}

local LINE: { QuestDef } = {
	{
		id = "foret_1_bienvenue",
		order = 1,
		name = "Bienvenue à bord",
		description = "Monter à bord du convoi.",
		objectives = { { kind = "board", target = 1 } },
		reward = {
			xp = 50,
			baits = { AppatDeSylve = 3 },
			toolTier = 0,
			toolName = "Maillet d'Éclats",
		},
	},
	{
		id = "foret_2_premiere_recolte",
		order = 2,
		name = "Première récolte",
		description = "Récolter 10 Bois de Sylve.",
		objectives = { { kind = "harvest", resourceId = "BoisDeSylve", target = 10 } },
		reward = {
			xp = 100,
			resources = { FibreDeMousse = 10 },
		},
	},
	{
		id = "foret_3_echo_a_bord",
		order = 3,
		name = "Un Écho à bord",
		description = "Apprivoiser 1 Écho.",
		objectives = { { kind = "tame", target = 1 } },
		reward = {
			xp = 100,
			baits = { AppatDeSylve = 5 },
		},
	},
	{
		id = "foret_4_coffre_champignon",
		order = 4,
		name = "Le coffre du grand champignon",
		description = "Ouvrir le Coffre du chemin.",
		objectives = { { kind = "chest", chestId = "Chest", target = 1 } },
		reward = {
			xp = 100,
			seeds = { GraineDeSylve = true },
		},
	},
	{
		id = "foret_5_cle_de_la_sylve",
		order = 5,
		name = "La clé de la Sylve",
		description = "Résoudre le secret de la Forêt.",
		objectives = { { kind = "secret", biomeId = "Foret", target = 1 } },
		reward = {
			xp = 250,
			title = "Ami de la Sylve",
		},
	},
	{
		id = "ligne_6_premier_convoi",
		order = 6,
		name = "Premier convoi",
		description = "Améliorer la locomotive au palier T1.",
		objectives = { { kind = "tier", target = 1 } },
		reward = {
			xp = 150,
			decor = "FanionDeLaSylve",
		},
	},
	{
		id = "ligne_7_cap_dunes",
		order = 7,
		name = "Cap sur les Dunes",
		description = "Débloquer le Désert de cristal.",
		objectives = { { kind = "unlock", biomeId = "Desert", target = 1 } },
		reward = { xp = 150 },
	},
	{
		id = "ligne_8_secret_dunes",
		order = 8,
		name = "Le secret des Dunes",
		description = "Résoudre le secret du Désert.",
		objectives = { { kind = "secret", biomeId = "Desert", target = 1 } },
		reward = {
			xp = 250,
			title = "Marchand de Verre",
		},
	},
	{
		id = "ligne_9_laboratoire",
		order = 9,
		name = "Un laboratoire à bord",
		description = "Construire le Wagon Laboratoire.",
		objectives = { { kind = "wagon", wagonId = "laboratoire", target = 1 } },
		reward = {
			xp = 200,
			baits = { AppatMineral = 5 },
		},
	},
	{
		id = "ligne_10_cap_givre",
		order = 10,
		name = "Cap sur le Givre",
		description = "Débloquer le Royaume glacé.",
		objectives = { { kind = "unlock", biomeId = "RoyaumeGlace", target = 1 } },
		reward = { xp = 200 },
	},
	{
		id = "ligne_11_nuages_fournaise",
		order = 11,
		name = "Cap sur les Nuages et la Fournaise",
		description = "Débloquer les Îles célestes puis le Monde volcanique.",
		objectives = { { kind = "unlock", target = 2 } },
		reward = { xp = 250 },
	},
	{
		id = "ligne_12_originel",
		order = 12,
		name = "Block Express Originel",
		description = "Atteindre la locomotive T5.",
		objectives = { { kind = "tier", target = 5 } },
		reward = {
			xp = 500,
			title = "Légende du Rail",
			skin = "BlockExpressOriginel",
		},
	},
}

local SIDE: { QuestDef } = {
	{
		id = "side_serre_convoi",
		order = 1,
		name = "La Serre du convoi",
		description = "Fabriquer 1 objet à l'Atelier.",
		objectives = { { kind = "craft", target = 1 } },
		reward = {
			blueprints = { Jardin = true },
			xp = 50,
		},
	},
	{
		id = "side_echos_foret",
		order = 2,
		name = "Les Échos de la Sylve",
		description = "Découvrir les 5 Échos de la Forêt.",
		objectives = { { kind = "discover", target = 5 } },
		reward = {
			xp = 100,
			prismes = 30,
			title = "Ami des Échos",
		},
	},
	{
		id = "side_chasseur_chroma",
		order = 3,
		name = "Chasseur de chromatiques",
		description = "Apprivoiser 1 Écho chromatique.",
		objectives = { { kind = "chroma_tame", target = 1 } },
		reward = {
			xp = 100,
			prismes = 20,
			title = "Chasseur de couleurs",
		},
	},
	{
		id = "side_coffre_cache",
		order = 4,
		name = "Le coffre caché",
		description = "Ouvrir le Coffre caché de la Forêt.",
		objectives = { { kind = "chest", chestId = "ChestHidden", target = 1 } },
		reward = {
			xp = 50,
			prismes = 10,
			seeds = { GraineDeSylve = true },
		},
	},
	{
		id = "side_premier_coeur",
		order = 5,
		name = "Premier coup de cœur",
		description = "Recevoir un coup de cœur sur le Wagon Exposition.",
		objectives = { { kind = "heart", target = 1 } },
		reward = {
			xp = 50,
			prismes = 20,
			title = "Bien-aimé du rail",
		},
	},
}

-- Daily pool (GDD part 2 § 6.6/6.9): 3 of these 8 are selected deterministically per UTC day.
local DAILY_POOL: { QuestDef } = {
	{
		id = "daily_harvest",
		order = 1,
		name = "Récolte du jour",
		description = "Récolter 30 ressources.",
		objectives = { { kind = "harvest", target = 30 } },
		reward = { xp = 80, prismes = 10, consumable = { kind = "bait", id = "AppatDeSylve", amount = 1 } },
	},
	{
		id = "daily_tame",
		order = 2,
		name = "Deux nouveaux amis",
		description = "Apprivoiser 2 Échos.",
		objectives = { { kind = "tame", target = 2 } },
		reward = { xp = 80, prismes = 10, consumable = { kind = "bait", id = "AppatDeSylve", amount = 1 } },
	},
	{
		id = "daily_chests",
		order = 3,
		name = "Chasse au trésor",
		description = "Ouvrir 2 coffres.",
		objectives = { { kind = "chest", target = 2 } },
		reward = { xp = 80, prismes = 10, consumable = { kind = "bait", id = "AppatDeSylve", amount = 1 } },
	},
	{
		id = "daily_expedition",
		order = 4,
		name = "En route !",
		description = "Terminer 1 expédition.",
		objectives = { { kind = "expedition", target = 1 } },
		reward = { xp = 80, prismes = 10, consumable = { kind = "bait", id = "AppatDeSylve", amount = 1 } },
	},
	{
		id = "daily_event",
		order = 5,
		name = "Pluie de spores",
		description = "Réussir 1 événement d'île.",
		objectives = { { kind = "event", target = 1 } },
		reward = { xp = 80, prismes = 10, consumable = { kind = "bait", id = "AppatDeSylve", amount = 1 } },
	},
	{
		id = "daily_rare",
		order = 6,
		name = "Filons rares",
		description = "Récolter 5 nœuds rares.",
		objectives = { { kind = "rare_harvest", target = 5 } },
		reward = { xp = 80, prismes = 10, consumable = { kind = "bait", id = "AppatDeSylve", amount = 1 } },
	},
	{
		id = "daily_baits",
		order = 7,
		name = "Appâts posés",
		description = "Poser 3 appâts.",
		objectives = { { kind = "bait", target = 3 } },
		reward = { xp = 80, prismes = 10, consumable = { kind = "bait", id = "AppatDeSylve", amount = 1 } },
	},
	{
		id = "daily_garden",
		order = 8,
		name = "Main verte",
		description = "Récolter 2 parcelles du Jardin.",
		objectives = { { kind = "garden", target = 2 } },
		reward = { xp = 80, prismes = 10, consumable = { kind = "bait", id = "AppatDeSylve", amount = 1 } },
	},
}

local QuestDefs = {
	LINE = LINE,
	FORET_LINE = LINE,
	SIDE = SIDE,
	DAILY_POOL = DAILY_POOL,
	DAILY_COUNT = 3,
	BY_ID = {} :: { [string]: QuestDef },
}

for _, list in { LINE, SIDE, DAILY_POOL } do
	for _, def in list do
		QuestDefs.BY_ID[def.id] = def
	end
end

return table.freeze(QuestDefs)
