--!strict
-- BLOCK EXPRESS — quest definitions (phase 3, Forêt: line quests 1 to 5, GDD part 2 § 6.6).
-- Pure data: no Roblox API. Rewards are applied by QuestService. XP is stored in
-- profile.quests.xp as a v0 counter until ProgressionService (phase 5) lands.

export type Objective = {
	kind: string,
	resourceId: string?,
	chestId: string?,
	biomeId: string?,
	target: number,
}

export type Reward = {
	xp: number?,
	resources: { [string]: number }?,
	baits: { [string]: number }?,
	seeds: { [string]: boolean }?,
	blueprints: { [string]: boolean }?,
	title: string?,
	toolTier: number?,
	toolName: string?,
}

export type QuestDef = {
	id: string,
	order: number,
	name: string,
	description: string,
	objectives: { Objective },
	reward: Reward,
}

local FORET_LINE: { QuestDef } = {
	{
		id = "foret_1_bienvenue",
		order = 1,
		name = "Bienvenue à bord",
		description = "Monter à bord du convoi (Brio à la gare, dialogue en phase 5).",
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
		description = "Apprivoiser 1 Écho (Échos en phase 4).",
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
}

local QuestDefs = {
	FORET_LINE = FORET_LINE,
	BY_ID = {} :: { [string]: QuestDef },
}

for _, def in FORET_LINE do
	QuestDefs.BY_ID[def.id] = def
end

return table.freeze(QuestDefs)
