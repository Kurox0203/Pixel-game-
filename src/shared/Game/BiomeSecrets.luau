--!strict
-- BLOCK EXPRESS — secret metadata for the five biomes (GDD part 1 § 3). Pure data: each biome
-- has 3 activators, a resource cost per activation, a guardian and a unique Core reward.
-- SecretService and IslandBuilder read these definitions; Strings/notifications stay French,
-- matching the rest of the server-side gameplay messages.

export type SecretDef = {
	biomeId: string,
	promptName: string,
	shortName: string,
	resourceId: string,
	resourceName: string,
	cost: number,
	coreId: string,
	coreName: string,
	guardianId: string,
	guardianName: string,
	activatedText: string,
	solvedText: string,
	otherSolvedText: string,
	alreadyText: string,
	missingText: string,
	solvedAlreadyText: string,
}

local SECRETS: { [string]: SecretDef } = {
	Foret = {
		biomeId = "Foret",
		promptName = "Totem de la Sylve",
		shortName = "Totem",
		resourceId = "SeveCristalline",
		resourceName = "Sève Cristalline",
		cost = 1,
		coreId = "NoyauDeSylve",
		coreName = "Noyau de Sylve",
		guardianId = "Moussarbre",
		guardianName = "Moussarbre",
		activatedText = "Totem %d/%d activé — Sève Cristalline -%d.",
		solvedText = "Totem %d/%d activé — la voûte s'ouvre et Moussarbre se réveille ! Noyau de Sylve obtenu.",
		otherSolvedText = "La voûte de la Sylve s'est ouverte !",
		alreadyText = "Ce totem est déjà activé.",
		missingText = "Il faut 1 Sève Cristalline pour activer ce totem.",
		solvedAlreadyText = "Le secret de la Sylve est déjà résolu.",
	},
	Desert = {
		biomeId = "Desert",
		promptName = "Cristal résonant",
		shortName = "Cristal",
		resourceId = "CoeurDeSoleil",
		resourceName = "Cœur de Soleil",
		cost = 1,
		coreId = "NoyauDAmbre",
		coreName = "Noyau d'Ambre",
		guardianId = "Solarion",
		guardianName = "Solarion",
		activatedText = "Cristal %d/%d activé — Cœur de Soleil -%d.",
		solvedText = "Cristal %d/%d activé — la grotte du Cœur s'ouvre et Solarion s'éveille ! Noyau d'Ambre obtenu.",
		otherSolvedText = "La grotte du Cœur s'est ouverte !",
		alreadyText = "Ce cristal est déjà activé.",
		missingText = "Il faut 1 Cœur de Soleil pour activer ce cristal.",
		solvedAlreadyText = "Le secret des Dunes est déjà résolu.",
	},
	RoyaumeGlace = {
		biomeId = "RoyaumeGlace",
		promptName = "Socle de givre",
		shortName = "Socle",
		resourceId = "EclatDAurore",
		resourceName = "Éclat d'Aurore",
		cost = 1,
		coreId = "NoyauDeGivre",
		coreName = "Noyau de Givre",
		guardianId = "Stellacorne",
		guardianName = "Stellacorne",
		activatedText = "Socle %d/%d activé — Éclat d'Aurore -%d.",
		solvedText = "Socle %d/%d activé — le sommet s'ouvre et Stellacorne apparaît ! Noyau de Givre obtenu.",
		otherSolvedText = "Le sommet des Cimes s'est ouvert !",
		alreadyText = "Ce socle est déjà activé.",
		missingText = "Il faut 1 Éclat d'Aurore pour activer ce socle.",
		solvedAlreadyText = "Le secret des Cimes est déjà résolu.",
	},
	IlesCelestes = {
		biomeId = "IlesCelestes",
		promptName = "Girouette de vent",
		shortName = "Girouette",
		resourceId = "EclatDEtoile",
		resourceName = "Éclat d'Étoile",
		cost = 1,
		coreId = "NoyauDEther",
		coreName = "Noyau d'Éther",
		guardianId = "Etherion",
		guardianName = "Éthérion",
		activatedText = "Girouette %d/%d activée — Éclat d'Étoile -%d.",
		solvedText = "Girouette %d/%d activée — le nid de l'Éthérion s'ouvre et Éthérion s'envole ! Noyau d'Éther obtenu.",
		otherSolvedText = "Le nid de l'Éthérion s'est ouvert !",
		alreadyText = "Cette girouette est déjà activée.",
		missingText = "Il faut 1 Éclat d'Étoile pour activer cette girouette.",
		solvedAlreadyText = "Le secret des Nuages est déjà résolu.",
	},
	MondeVolcanique = {
		biomeId = "MondeVolcanique",
		promptName = "Vanne de lave",
		shortName = "Vanne",
		resourceId = "GlaceBleue",
		resourceName = "Glace Bleue",
		cost = 1,
		coreId = "NoyauDeMagma",
		coreName = "Noyau de Magma",
		guardianId = "Volkanos",
		guardianName = "Volkanos",
		activatedText = "Vanne %d/%d refroidie — Glace Bleue -%d.",
		solvedText = "Vanne %d/%d refroidie — le cratère s'ouvre et Volkanos se réveille ! Noyau de Magma obtenu.",
		otherSolvedText = "Le cratère de la Fournaise s'est ouvert !",
		alreadyText = "Cette vanne est déjà refroidie.",
		missingText = "Il faut 1 Glace Bleue pour refroidir cette vanne.",
		solvedAlreadyText = "Le secret de la Fournaise est déjà résolu.",
	},
}

local BiomeSecrets: any = { ALL = SECRETS }
BiomeSecrets.ORDER = { "Foret", "Desert", "RoyaumeGlace", "IlesCelestes", "MondeVolcanique" }

function BiomeSecrets.get(biomeId: string): SecretDef?
	if type(biomeId) ~= "string" then
		return nil
	end
	return SECRETS[biomeId]
end

return table.freeze(BiomeSecrets)
