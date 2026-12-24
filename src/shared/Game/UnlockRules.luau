--!strict
-- BLOCK EXPRESS — pure biome unlock rules (phase 6, GDD part 1 § 3).
-- A biome unlock consumes its Billet and requires the matching Noyau; Noyaux are never consumed.
-- Biomes 2–5 are data-only in phase 6 (the world still ships the Forêt island only).
-- No Roblox APIs.

export type BiomeUnlockDef = {
	id: string,
	name: string,
	coreId: string,
	coreName: string,
	ticketId: string,
	ticketName: string,
}

local BIOMES: { BiomeUnlockDef } = {
	{
		id = "Desert",
		name = "Désert de cristal",
		coreId = "NoyauDeSylve",
		coreName = "Noyau de Sylve",
		ticketId = "BilletDesDunes",
		ticketName = "Billet des Dunes",
	},
	{
		id = "RoyaumeGlace",
		name = "Royaume glacé",
		coreId = "NoyauDAmbre",
		coreName = "Noyau d'Ambre",
		ticketId = "BilletDeGivre",
		ticketName = "Billet de Givre",
	},
	{
		id = "IlesCelestes",
		name = "Îles célestes",
		coreId = "NoyauDeGivre",
		coreName = "Noyau de Givre",
		ticketId = "BilletDesNuages",
		ticketName = "Billet des Nuages",
	},
	{
		id = "MondeVolcanique",
		name = "Monde volcanique",
		coreId = "NoyauDEther",
		coreName = "Noyau d'Éther",
		ticketId = "BilletDeBraise",
		ticketName = "Billet de Braise",
	},
}

local UnlockRules: any = {}

UnlockRules.BIOMES = BIOMES
UnlockRules.BY_ID = {}
for _, def in BIOMES do
	UnlockRules.BY_ID[def.id] = def
end
UnlockRules.UNLOCK_XP = 150

local REASON_TEXT: { [string]: string } = {
	already_unlocked = "Biome déjà débloqué",
	missing_core = "Noyau requis",
	missing_ticket = "Billet requis",
	unknown_biome = "Destination inconnue",
}
UnlockRules.REASON_TEXT = table.freeze(REASON_TEXT)

function UnlockRules.isUnlocked(profile: any, biomeId: string): boolean
	if biomeId == "Foret" then
		return true
	end
	return type(profile) == "table"
		and type(profile.unlocks) == "table"
		and type(profile.unlocks.biomes) == "table"
		and profile.unlocks.biomes[biomeId] == true
end

function UnlockRules.hasCore(profile: any, coreId: string): boolean
	return type(profile) == "table"
		and type(profile.items) == "table"
		and type(profile.items.cores) == "table"
		and profile.items.cores[coreId] == true
end

function UnlockRules.hasTicket(profile: any, ticketId: string): boolean
	return type(profile) == "table"
		and type(profile.unlocks) == "table"
		and type(profile.unlocks.tickets) == "table"
		and profile.unlocks.tickets[ticketId] == true
end

function UnlockRules.getDef(biomeId: string): BiomeUnlockDef?
	if type(biomeId) ~= "string" then
		return nil
	end
	return UnlockRules.BY_ID[biomeId]
end

function UnlockRules.check(profile: any, biomeId: string): (boolean, string?)
	if type(profile) ~= "table" then
		return false, "unknown_biome"
	end
	local def = UnlockRules.getDef(biomeId)
	if def == nil then
		return false, "unknown_biome"
	end
	if UnlockRules.isUnlocked(profile, biomeId) then
		return false, "already_unlocked"
	end
	if not UnlockRules.hasCore(profile, def.coreId) then
		return false, "missing_core"
	end
	if not UnlockRules.hasTicket(profile, def.ticketId) then
		return false, "missing_ticket"
	end
	return true, nil
end

-- Consumes the Billet (never the Noyau) and marks the biome unlocked. Atomic: no mutation on
-- failure. Returns { ok, reason?, biomeId, name?, prismes? }.
function UnlockRules.unlock(profile: any, biomeId: string): any
	local ok, reason = UnlockRules.check(profile, biomeId)
	if not ok then
		return { ok = false, reason = reason, biomeId = biomeId }
	end
	local def = UnlockRules.BY_ID[biomeId]
	profile.unlocks.tickets[def.ticketId] = nil
	if type(profile.unlocks.biomes) ~= "table" then
		profile.unlocks.biomes = { Foret = true }
	end
	profile.unlocks.biomes[biomeId] = true
	return { ok = true, reason = nil, biomeId = biomeId, name = def.name }
end

-- View model for the Upgrades screen voyage section.
function UnlockRules.view(profile: any): { any }
	local out: { any } = {}
	for _, def in BIOMES do
		local unlocked = UnlockRules.isUnlocked(profile, def.id)
		local coreOwned = UnlockRules.hasCore(profile, def.coreId)
		local ticketOwned = UnlockRules.hasTicket(profile, def.ticketId)
		local ok, reason = UnlockRules.check(profile, def.id)
		table.insert(out, {
			id = def.id,
			name = def.name,
			coreId = def.coreId,
			coreName = def.coreName,
			coreOwned = coreOwned,
			ticketId = def.ticketId,
			ticketName = def.ticketName,
			ticketOwned = ticketOwned,
			unlocked = unlocked,
			canUnlock = ok,
			reason = if ok then nil else reason,
			reasonText = if unlocked
				then "Débloqué"
				elseif ok then "Prêt à débloquer"
				else (REASON_TEXT[reason or ""] or "Indisponible"),
			buttonText = if unlocked then "Débloqué" else "Débloquer",
		})
	end
	return out
end

return table.freeze(UnlockRules)
