-- Pure progression simulation (phase 6 goal): a fresh profile completes the 12 line quests,
-- builds the story wagons, crafts the 4 Billets, unlocks the 5 biomes (Foret + Desert + Royaume
-- glacé + Îles célestes + Monde volcanique) and reaches locomotive T5 with the real pure rules
-- (QuestRules, CraftRules, UnlockRules, ProgressionRules, RecipeDefs, QuestDefs).
-- Biomes 2–5 are data-only in phase 6: their resources, blueprints and Noyaux are granted here
-- exactly where the GDD places them (secrets, chests, harvests) to prove the rules chain has no
-- dead end. No Roblox APIs.

local ProfileTemplate = require("../../src/server/Data/ProfileTemplate")
local QuestDefs = require("../../src/shared/Config/QuestDefs")
local RecipeDefs = require("../../src/shared/Config/RecipeDefs")
local QuestRules = require("../../src/shared/Game/QuestRules")
local CraftRules = require("../../src/shared/Game/CraftRules")
local UnlockRules = require("../../src/shared/Game/UnlockRules")
local ProgressionRules = require("../../src/shared/Game/ProgressionRules")
local GardenRules = require("../../src/shared/Game/GardenRules")

local function grant(profile, amounts: { [string]: number })
	for id, amount in amounts do
		profile.resources[id] = (profile.resources[id] or 0) + amount
	end
end

-- Mirrors QuestService.applyReward for the fields used by the line quests.
local function applyReward(profile, reward: any)
	if type(reward) ~= "table" then
		return
	end
	if type(reward.toolTier) == "number" then
		profile.items.toolTier = math.max(tonumber(profile.items.toolTier) or 0, reward.toolTier)
	end
	if type(reward.resources) == "table" then
		grant(profile, reward.resources)
	end
	if type(reward.baits) == "table" then
		for baitId, amount in reward.baits do
			profile.items.baits[baitId] = (tonumber(profile.items.baits[baitId]) or 0) + amount
		end
	end
	if type(reward.seeds) == "table" then
		for seedId, owned in reward.seeds do
			if owned then
				GardenRules.addSeeds(profile, seedId, 1)
			end
		end
	end
	if type(reward.blueprints) == "table" then
		for blueprintId, owned in reward.blueprints do
			if owned then
				profile.items.blueprints[blueprintId] = true
			end
		end
	end
	if type(reward.decor) == "string" and reward.decor ~= "" then
		profile.cosmetics.owned[reward.decor] = true
		profile.appearance.decor[reward.decor] = true
	end
	if type(reward.skin) == "string" and reward.skin ~= "" then
		profile.cosmetics.owned[reward.skin] = true
		profile.locomotive.skin = reward.skin
	end
	if type(reward.prismes) == "number" and reward.prismes > 0 then
		profile.cosmetics.prismes = (tonumber(profile.cosmetics.prismes) or 0) + reward.prismes
	end
	if type(reward.title) == "string" and reward.title ~= "" then
		profile.cosmetics.title = reward.title
	end
	if type(reward.xp) == "number" and reward.xp > 0 then
		ProgressionRules.applyXp(profile, reward.xp, "quest")
	end
end

local function fire(profile, event: any)
	return QuestRules.applyEvent(profile.quests.line, QuestDefs.LINE, event)
end

local function claimQuest(t, profile, questId: string)
	local result = QuestRules.claim(profile.quests.line, QuestDefs.LINE, questId)
	t:isTrue(result.ok, "claim " .. questId .. " failed: " .. tostring(result.reason))
	applyReward(profile, result.reward)
	return result
end

local function craft(t, profile, recipeId: string)
	local recipe = RecipeDefs.get(recipeId)
	t:isTrue(recipe ~= nil, "recipe exists: " .. recipeId)
	local check = CraftRules.check(profile, recipe, { stationOpen = true }, RecipeDefs.itemName)
	t:isTrue(check.ok, "craft possible: " .. recipeId .. " (" .. tostring(check.reason) .. ")")
	local result = CraftRules.apply(profile, recipe, { stationOpen = true }, RecipeDefs.itemName)
	t:isTrue(result.ok, "craft success: " .. recipeId .. " (" .. tostring(result.reason) .. ")")
	if result.firstCraft then
		ProgressionRules.applyXp(profile, 100, "craft")
	end
	return result
end

local function unlock(t, profile, biomeId: string)
	local checkOk, reason = UnlockRules.check(profile, biomeId)
	t:isTrue(checkOk, "unlock possible: " .. biomeId .. " (" .. tostring(reason) .. ")")
	local result = UnlockRules.unlock(profile, biomeId)
	t:isTrue(result.ok, "unlock success: " .. biomeId .. " (" .. tostring(result.reason) .. ")")
	ProgressionRules.applyXp(profile, UnlockRules.UNLOCK_XP, "unlock")
	return result
end

return function(t)
	t:test("fresh profile reaches T5, unlocks all 5 biomes and clears the 12 line quests", function()
		local profile = ProfileTemplate.new()
		ProgressionRules.ensure(profile)
		QuestRules.normalize(profile.quests.line, QuestDefs.LINE)
		t:equal(QuestRules.getState(profile.quests.line, "foret_1_bienvenue"), "active")

		-- Q1: board the train.
		fire(profile, { kind = "board", amount = 1 })
		claimQuest(t, profile, "foret_1_bienvenue")
		t:equal(profile.items.baits.AppatDeSylve, 3)

		-- Q2: harvest 10 Bois de Sylve (Forêt nodes).
		grant(profile, { BoisDeSylve = 100, Sporange = 80, FibreDeMousse = 60, SeveCristalline = 80 })
		fire(profile, { kind = "harvest", resourceId = "BoisDeSylve", amount = 10 })
		claimQuest(t, profile, "foret_2_premiere_recolte")
		t:equal(profile.resources.FibreDeMousse, 70)

		-- Q3: tame an Echo.
		fire(profile, { kind = "tame", amount = 1 })
		claimQuest(t, profile, "foret_3_echo_a_bord")

		-- Q4: open the chest of the path (blueprint Stockage + seed from the quest).
		profile.items.blueprints.Stockage = true
		fire(profile, { kind = "chest", chestId = "Chest", amount = 1 })
		claimQuest(t, profile, "foret_4_coffre_champignon")
		t:equal(GardenRules.seedCount(profile.items.seeds.GraineDeSylve), 1)

		-- Q5: solve the Forêt secret -> Noyau de Sylve (never consumed).
		profile.items.cores.NoyauDeSylve = true
		fire(profile, { kind = "secret", biomeId = "Foret", amount = 1 })
		claimQuest(t, profile, "foret_5_cle_de_la_sylve")
		t:equal(profile.cosmetics.title, "Ami de la Sylve")

		-- Q6: locomotive T1 (Noyau de Sylve + Forêt resources).
		craft(t, profile, "upgrade_locomotive_t1")
		fire(profile, { kind = "craft", recipeId = "upgrade_locomotive_t1", amount = 1 })
		fire(profile, { kind = "tier", amount = 1 })
		claimQuest(t, profile, "ligne_6_premier_convoi")
		t:equal(profile.items.cores.NoyauDeSylve, true, "Noyau kept")
		t:equal(profile.cosmetics.owned.FanionDeLaSylve, true)

		-- Q7: Billet des Dunes (instant) then unlock Désert de cristal (ticket consumed).
		grant(profile, { BoisDeSylve = 60, Sporange = 40, FibreDeMousse = 30 })
		craft(t, profile, "billet_dunes")
		t:equal(UnlockRules.hasTicket(profile, "BilletDesDunes"), true)
		unlock(t, profile, "Desert")
		t:equal(UnlockRules.hasTicket(profile, "BilletDesDunes"), false, "Billet consumed")
		t:equal(UnlockRules.isUnlocked(profile, "Desert"), true)
		fire(profile, { kind = "unlock", biomeId = "Desert", amount = 1 })
		claimQuest(t, profile, "ligne_7_cap_dunes")

		-- Q8: Désert secret -> Noyau d'Ambre; hidden chest -> plan Laboratoire.
		profile.items.cores.NoyauDAmbre = true
		profile.items.blueprints.Laboratoire = true
		fire(profile, { kind = "secret", biomeId = "Desert", amount = 1 })
		claimQuest(t, profile, "ligne_8_secret_dunes")
		t:equal(profile.cosmetics.title, "Marchand de Verre")

		-- Q9: Wagon Laboratoire (Désert resources + Sève).
		grant(
			profile,
			{ EclatDeQuartz = 30, SableDeVerre = 120, SeveCristalline = 20, EclatDAmbre = 90, CoeurDeSoleil = 12 }
		)
		craft(t, profile, "wagon_laboratoire")
		fire(profile, { kind = "craft", recipeId = "wagon_laboratoire", amount = 1 })
		fire(profile, { kind = "wagon", wagonId = "laboratoire", amount = 1 })
		claimQuest(t, profile, "ligne_9_laboratoire")
		t:equal(profile.items.baits.AppatMineral, 5)

		-- Q10: Billet de Givre + unlock Royaume glacé.
		craft(t, profile, "billet_givre")
		unlock(t, profile, "RoyaumeGlace")
		fire(profile, { kind = "unlock", biomeId = "RoyaumeGlace", amount = 1 })
		claimQuest(t, profile, "ligne_10_cap_givre")
		profile.items.cores.NoyauDeGivre = true

		-- Q11: unlock Îles célestes then Monde volcanique.
		grant(profile, {
			GlaceBleue = 40,
			MineraiDeGivre = 20,
			EclatDAurore = 8,
			EtherLeger = 40,
			BoisFlottant = 25,
			EclatDEtoile = 8,
		})
		craft(t, profile, "billet_nuages")
		unlock(t, profile, "IlesCelestes")
		fire(profile, { kind = "unlock", biomeId = "IlesCelestes", amount = 1 })
		profile.items.cores.NoyauDEther = true
		craft(t, profile, "billet_braise")
		unlock(t, profile, "MondeVolcanique")
		fire(profile, { kind = "unlock", biomeId = "MondeVolcanique", amount = 1 })
		claimQuest(t, profile, "ligne_11_nuages_fournaise")

		-- T2 (Désert) and T3/T4 (Givre/Éther) can be crafted along the way.
		craft(t, profile, "upgrade_locomotive_t2")
		fire(profile, { kind = "tier", amount = 2 })
		grant(profile, { GlaceBleue = 30, MineraiDeGivre = 20, EclatDAurore = 3 })
		craft(t, profile, "upgrade_locomotive_t3")
		fire(profile, { kind = "tier", amount = 3 })
		grant(profile, { EtherLeger = 30, PlumeDeNuage = 20, EclatDEtoile = 3 })
		craft(t, profile, "upgrade_locomotive_t4")
		fire(profile, { kind = "tier", amount = 4 })
		t:equal(profile.locomotive.tier, 4)

		-- Q12: Monde volcanique secret -> Noyau de Magma; T5 keeps every Noyau.
		profile.items.cores.NoyauDeMagma = true
		grant(profile, { BraiseVive = 30, Basalte = 20, CoeurDeMagma = 3 })
		craft(t, profile, "upgrade_locomotive_t5")
		t:equal(profile.locomotive.tier, 5)
		t:equal(UnlockRules.hasCore(profile, "NoyauDeSylve"), true)
		t:equal(UnlockRules.hasCore(profile, "NoyauDAmbre"), true)
		t:equal(UnlockRules.hasCore(profile, "NoyauDeGivre"), true)
		t:equal(UnlockRules.hasCore(profile, "NoyauDEther"), true)
		t:equal(UnlockRules.hasCore(profile, "NoyauDeMagma"), true)
		fire(profile, { kind = "tier", amount = 5 })
		claimQuest(t, profile, "ligne_12_originel")
		t:equal(profile.cosmetics.owned.BlockExpressOriginel, true)
		t:equal(profile.locomotive.skin, "BlockExpressOriginel")

		-- Final state: all 5 biomes unlocked, 12/12 line quests claimed, rank progressed.
		t:equal(UnlockRules.isUnlocked(profile, "Foret"), true)
		t:equal(UnlockRules.isUnlocked(profile, "Desert"), true)
		t:equal(UnlockRules.isUnlocked(profile, "RoyaumeGlace"), true)
		t:equal(UnlockRules.isUnlocked(profile, "IlesCelestes"), true)
		t:equal(UnlockRules.isUnlocked(profile, "MondeVolcanique"), true)
		for _, def in QuestDefs.LINE do
			t:equal(QuestRules.getState(profile.quests.line, def.id), "claimed", "claimed " .. def.id)
		end
		t:equal(profile.quests.xp, 3900, "2300 quest XP + 1000 craft XP + 600 unlock XP")
		t:isTrue(profile.progression.rank >= 15, "rank progressed through the journey")
		t:isTrue(profile.cosmetics.prismes > 0, "rank-ups granted Prismes")
	end)
end
