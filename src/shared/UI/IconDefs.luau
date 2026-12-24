--!strict
-- BLOCK EXPRESS — 45 UI/asset icons (phase 8). Each icon has a procedural glyph + palette tone
-- used by the in-game Icon component (no Roblox image upload required) and matches a generated
-- SVG in assets/BLOCK_EXPRESS/ui/icons/<id>.svg through ui-manifest.json.

export type IconDef = { id: string, glyph: string, tone: string, category: string }

local DEFS: { IconDef } = {
	-- 20 resources
	{ id = "BoisDeSylve", glyph = "B", tone = "nature", category = "resource" },
	{ id = "Sporange", glyph = "S", tone = "coral", category = "resource" },
	{ id = "FibreDeMousse", glyph = "F", tone = "gain", category = "resource" },
	{ id = "SeveCristalline", glyph = "V", tone = "ice", category = "resource" },
	{ id = "SableDeVerre", glyph = "G", tone = "gold", category = "resource" },
	{ id = "EclatDAmbre", glyph = "A", tone = "fire", category = "resource" },
	{ id = "EclatDeQuartz", glyph = "Q", tone = "sky", category = "resource" },
	{ id = "CoeurDeSoleil", glyph = "O", tone = "gold", category = "resource" },
	{ id = "GlaceBleue", glyph = "I", tone = "ice", category = "resource" },
	{ id = "NeigeTassee", glyph = "N", tone = "white", category = "resource" },
	{ id = "MineraiDeGivre", glyph = "M", tone = "sky", category = "resource" },
	{ id = "EclatDAurore", glyph = "R", tone = "purple", category = "resource" },
	{ id = "BoisFlottant", glyph = "D", tone = "nature", category = "resource" },
	{ id = "PlumeDeNuage", glyph = "P", tone = "white", category = "resource" },
	{ id = "EtherLeger", glyph = "E", tone = "crystal", category = "resource" },
	{ id = "EclatDEtoile", glyph = "T", tone = "gold", category = "resource" },
	{ id = "Basalte", glyph = "K", tone = "ink", category = "resource" },
	{ id = "Soufre", glyph = "U", tone = "gold", category = "resource" },
	{ id = "BraiseVive", glyph = "W", tone = "fire", category = "resource" },
	{ id = "CoeurDeMagma", glyph = "C", tone = "coralDeep", category = "resource" },
	-- 8 navigation icons
	{ id = "nav_menu", glyph = "☰", tone = "ink", category = "nav" },
	{ id = "nav_inventory", glyph = "▣", tone = "teal", category = "nav" },
	{ id = "nav_map", glyph = "◈", tone = "sky", category = "nav" },
	{ id = "nav_train", glyph = "▤", tone = "coralDeep", category = "nav" },
	{ id = "nav_bestiary", glyph = "◉", tone = "nature", category = "nav" },
	{ id = "nav_shop", glyph = "◆", tone = "gold", category = "nav" },
	{ id = "nav_quests", glyph = "★", tone = "purple", category = "nav" },
	{ id = "nav_settings", glyph = "⚙", tone = "muted", category = "nav" },
	-- 5 rarity icons
	{ id = "rarity_common", glyph = "●", tone = "muted", category = "rarity" },
	{ id = "rarity_rare", glyph = "◆", tone = "ice", category = "rarity" },
	{ id = "rarity_epic", glyph = "✦", tone = "purple", category = "rarity" },
	{ id = "rarity_legendary", glyph = "★", tone = "gold", category = "rarity" },
	{ id = "rarity_chroma", glyph = "✧", tone = "crystal", category = "rarity" },
	-- 4 social/action icons
	{ id = "act_emote", glyph = "☺", tone = "teal", category = "action" },
	{ id = "act_invite", glyph = "✉", tone = "sky", category = "action" },
	{ id = "act_heart", glyph = "♥", tone = "coralDeep", category = "action" },
	{ id = "act_loot", glyph = "▣", tone = "gold", category = "action" },
	-- 4 tool/item icons
	{ id = "item_hammer", glyph = "⚒", tone = "coralDeep", category = "item" },
	{ id = "item_bait", glyph = "◎", tone = "gain", category = "item" },
	{ id = "item_scanner", glyph = "⌖", tone = "sky", category = "item" },
	{ id = "item_seed", glyph = "✿", tone = "nature", category = "item" },
	-- 4 status icons
	{ id = "status_lock", glyph = "⚿", tone = "muted", category = "status" },
	{ id = "status_check", glyph = "✓", tone = "gain", category = "status" },
	{ id = "status_warn", glyph = "!", tone = "warn", category = "status" },
	{ id = "status_close", glyph = "×", tone = "warn", category = "status" },
}

local BY_ID: { [string]: IconDef } = {}
for _, def in DEFS do
	BY_ID[def.id] = def
end

local IconDefs: any = {
	ALL = DEFS,
	BY_ID = BY_ID,
	COUNT = #DEFS,
	CATEGORIES = { "resource", "nav", "rarity", "action", "item", "status" },
}

function IconDefs.get(id: string): IconDef?
	if type(id) ~= "string" then
		return nil
	end
	return BY_ID[id]
end

function IconDefs.glyph(id: string): string
	local def = BY_ID[id]
	return if def ~= nil then def.glyph else "?"
end

function IconDefs.tone(id: string): string
	local def = BY_ID[id]
	return if def ~= nil then def.tone else "muted"
end

return table.freeze(IconDefs)
