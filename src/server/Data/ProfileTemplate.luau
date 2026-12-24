--!strict
-- BLOCK EXPRESS — player profile template (schema v1), GDD part 2 § 6.11.
-- Pure Luau: no Roblox APIs and no sibling requires, so the same file loads under Lune
-- (unit tests) and Roblox (server ModuleScript).
--
-- Every call to ProfileTemplate.new() returns a fresh, isolated table.

export type Profile = { [string]: any }

type Module = {
	SCHEMA: number,
	RESOURCES: { string },
	WAGON_IDS: { string },
	WAGON_NAMES: { [string]: string },
	DEFAULT_LOADOUT: { string },
	new: () -> Profile,
}

-- The 20 V1 resources, 4 per biome (GDD part 1 § 3). Keys are identifier-safe (no accents/spaces).
local RESOURCES = {
	"BoisDeSylve",
	"Sporange",
	"FibreDeMousse",
	"SeveCristalline",
	"SableDeVerre",
	"EclatDAmbre",
	"EclatDeQuartz",
	"CoeurDeSoleil",
	"GlaceBleue",
	"NeigeTassee",
	"MineraiDeGivre",
	"EclatDAurore",
	"BoisFlottant",
	"PlumeDeNuage",
	"EtherLeger",
	"EclatDEtoile",
	"Basalte",
	"Soufre",
	"BraiseVive",
	"CoeurDeMagma",
}

-- Wagon keys are lowercase (GDD part 1 § 4.2); the loadout lists display names.
local WAGON_IDS = { "maison", "atelier", "stockage", "laboratoire", "jardin", "exposition" }

local WAGON_NAMES: { [string]: string } = {
	maison = "Maison",
	atelier = "Atelier",
	stockage = "Stockage",
	laboratoire = "Laboratoire",
	jardin = "Jardin",
	exposition = "Exposition",
}

local DEFAULT_LOADOUT = { "Maison", "Atelier" }

local function newResources(): { [string]: number }
	local resources: { [string]: number } = {}
	for _, id in RESOURCES do
		resources[id] = 0
	end
	return resources
end

local function newWagons(): { [string]: any }
	return {
		maison = { owned = true, level = 1 },
		atelier = { owned = true, level = 1 },
		stockage = { owned = false, level = 0 },
		laboratoire = { owned = false, level = 0 },
		jardin = { owned = false, level = 0 },
		exposition = { owned = false, level = 0 },
		loadout = { "Maison", "Atelier" },
	}
end

local function newGarden(): { [string]: any }
	return {
		-- Jardin N1 has 4 plots; upgrades add plots up to 6 (GDD part 2 § 6.4).
		plots = {
			{ seedId = "", readyExpedition = 0 },
			{ seedId = "", readyExpedition = 0 },
			{ seedId = "", readyExpedition = 0 },
			{ seedId = "", readyExpedition = 0 },
		},
	}
end

local function newProfile(): Profile
	return {
		schema = 1,
		resources = newResources(),
		items = { toolTier = 0, baits = {}, seeds = {}, blueprints = {}, cores = {} },
		locomotive = { tier = 0 },
		wagons = newWagons(),
		appearance = { palettes = {}, patterns = {}, toppers = {}, decor = {} },
		bestiary = {},
		unlocks = { biomes = { Foret = true }, tickets = {} },
		secrets = { Foret = false, Desert = false, RoyaumeGlace = false, IlesCelestes = false, MondeVolcanique = false },
		quests = { line = {}, side = {}, daily = { dayKey = "", entries = {} }, xp = 0 },
		progression = { rank = 1, titles = {}, decorSlots = 0 },
		crafting = { crafted = {} },
		daily = { lastClaimKey = 0, lastClaimAt = 0, streak = 0 },
		social = { heartDay = "", heartTargets = {}, heartsReceived = 0 },
		garden = newGarden(),
		exposition = { slots = {} },
		cosmetics = { prismes = 0, owned = {}, title = "" },
		stats = { expeditions = 0, harvests = 0, tames = 0, chests = 0 },
		-- Phase 8 UI preferences (see Shared.UI.SettingsRules); trackedQuestId feeds the HUD.
		ui = {
			language = "fr",
			animations = true,
			reducedParticles = false,
			cameraShake = true,
			quality = "Auto",
			volumeMaster = 1,
			volumeMusic = 1,
			volumeSfx = 1,
			trackedQuestId = "",
		},
	}
end

local ProfileTemplate: Module = {
	SCHEMA = 1,
	RESOURCES = RESOURCES,
	WAGON_IDS = WAGON_IDS,
	WAGON_NAMES = WAGON_NAMES,
	DEFAULT_LOADOUT = DEFAULT_LOADOUT,
	new = newProfile,
}

return ProfileTemplate
