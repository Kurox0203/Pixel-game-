--!strict
-- BLOCK EXPRESS — cosmetic-only shop catalog (phase 8, GDD part 4 § 10 Boutique): 3 tabs
-- (Cosmétiques, Pass, Saison), Robux prices, explicit "no gameplay advantage" rule.
-- Pure Luau; UIService proxies purchases through MarketplaceService prompts.

export type ShopItem = {
	id: string,
	tab: string,
	nameKey: string,
	descKey: string,
	iconId: string,
	priceRobux: number,
	productId: number,
	equipSlot: string,
	free: boolean?,
}

local ITEMS: { ShopItem } = {
	{
		id = "cap_gare",
		tab = "cosmetics",
		nameKey = "shop.item.cap.gare.name",
		descKey = "shop.item.cap.gare.desc",
		iconId = "nav_train",
		priceRobux = 0,
		productId = 0,
		equipSlot = "title",
		free = true,
	},
	{
		id = "titre_prisme",
		tab = "cosmetics",
		nameKey = "shop.item.titre.prisme.name",
		descKey = "shop.item.titre.prisme.desc",
		iconId = "rarity_rare",
		priceRobux = 50,
		productId = 3300001,
		equipSlot = "title",
	},
	{
		id = "fanion_corail",
		tab = "cosmetics",
		nameKey = "shop.item.fanion.corail.name",
		descKey = "shop.item.fanion.corail.desc",
		iconId = "act_loot",
		priceRobux = 80,
		productId = 3300002,
		equipSlot = "badge",
	},
	{
		id = "topper_etoile",
		tab = "cosmetics",
		nameKey = "shop.item.topper.etoile.name",
		descKey = "shop.item.topper.etoile.desc",
		iconId = "rarity_legendary",
		priceRobux = 80,
		productId = 3300003,
		equipSlot = "topper",
	},
	{
		id = "pass_saison",
		tab = "pass",
		nameKey = "shop.item.pass.saison.name",
		descKey = "shop.item.pass.saison.desc",
		iconId = "nav_quests",
		priceRobux = 199,
		productId = 3300004,
		equipSlot = "pass",
	},
	{
		id = "pass_collection",
		tab = "pass",
		nameKey = "shop.item.pass.collection.name",
		descKey = "shop.item.pass.collection.desc",
		iconId = "rarity_epic",
		priceRobux = 149,
		productId = 3300005,
		equipSlot = "badge",
	},
	{
		id = "saison_titre",
		tab = "season",
		nameKey = "shop.item.saison.titre.name",
		descKey = "shop.item.saison.titre.desc",
		iconId = "rarity_chroma",
		priceRobux = 99,
		productId = 3300006,
		equipSlot = "title",
	},
	{
		id = "saison_cadre",
		tab = "season",
		nameKey = "shop.item.saison.cadre.name",
		descKey = "shop.item.saison.cadre.desc",
		iconId = "nav_shop",
		priceRobux = 99,
		productId = 3300007,
		equipSlot = "frame",
	},
	{
		id = "saison_etoile",
		tab = "season",
		nameKey = "shop.item.saison.etoile.name",
		descKey = "shop.item.saison.etoile.desc",
		iconId = "rarity_legendary",
		priceRobux = 149,
		productId = 3300008,
		equipSlot = "companion",
	},
}

local BY_ID: { [string]: ShopItem } = {}
for _, item in ITEMS do
	BY_ID[item.id] = item
end

local ShopDefs: any = {
	ITEMS = ITEMS,
	BY_ID = BY_ID,
	TABS = { "cosmetics", "pass", "season" },
	NO_GAMEPLAY_ADVANTAGE = true,
}

function ShopDefs.get(id: any): ShopItem?
	if type(id) ~= "string" then
		return nil
	end
	return BY_ID[id]
end

function ShopDefs.itemsForTab(tab: string): { ShopItem }
	local result: { ShopItem } = {}
	for _, item in ITEMS do
		if item.tab == tab then
			table.insert(result, item)
		end
	end
	return result
end

function ShopDefs.isOwned(profile: any, item: ShopItem): boolean
	if type(item) ~= "table" then
		return false
	end
	if item.free == true then
		return true
	end
	if type(profile) == "table" and type(profile.cosmetics) == "table" and type(profile.cosmetics.owned) == "table" then
		return profile.cosmetics.owned[item.id] == true
	end
	return false
end

function ShopDefs.isEquipped(profile: any, item: ShopItem): boolean
	if type(item) ~= "table" then
		return false
	end
	if type(profile) ~= "table" or type(profile.cosmetics) ~= "table" then
		return false
	end
	local equipped = profile.cosmetics.equipped
	if type(equipped) == "table" then
		return equipped[item.equipSlot] == item.id
	end
	-- Legacy profiles only have cosmetics.title.
	if item.equipSlot == "title" then
		return profile.cosmetics.title == item.id
	end
	return false
end

return table.freeze(ShopDefs)
