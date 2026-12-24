--!strict
-- BLOCK EXPRESS — phase 8 design system tokens (GDD part 4 § 10): 8 px grid, 12 px corners,
-- cream/ink/coral palette, gold rarities, 16 px minimum body text, 44 px touch targets, 150-220 ms
-- UI animations. Pure Luau data (RGB tables) so unit tests can check contrast without Roblox.

local Theme: any = {}

Theme.GRID = 8
Theme.CORNER = 12
Theme.TOUCH_MIN = 44
Theme.TEXT_MIN = 16
Theme.ANIM_FAST = 0.15
Theme.ANIM_NORMAL = 0.22

Theme.FONTS = {
	title = "FredokaOne",
	body = "Gotham",
	bold = "GothamBold",
}

-- RGB 0-255. `coral` is decorative; interactive fills use the darker accessible `coralDeep`
-- (or ink/gold/teal) so every button label passes WCAG AA (4.5:1).
Theme.PALETTE = {
	ink = { 38, 42, 54 },
	cream = { 248, 240, 224 },
	surface = { 255, 250, 238 },
	coral = { 232, 106, 74 },
	coralDeep = { 164, 64, 44 },
	gold = { 214, 170, 72 },
	teal = { 40, 100, 106 },
	gain = { 38, 106, 72 },
	warn = { 150, 52, 40 },
	muted = { 106, 98, 86 },
	off = { 186, 178, 162 },
	white = { 255, 255, 255 },
	purple = { 120, 72, 160 },
	sky = { 72, 96, 152 },
	nature = { 72, 124, 76 },
	ice = { 44, 108, 140 },
	crystal = { 126, 92, 176 },
	fire = { 172, 72, 38 },
}

Theme.RARITY = {
	common = { 120, 112, 100 },
	rare = { 52, 128, 164 },
	epic = { 120, 72, 160 },
	legendary = { 168, 126, 32 },
	chroma = { 160, 64, 136 },
}

function Theme.component(name: string): { number }
	local rgb = Theme.PALETTE[name]
	if rgb == nil then
		rgb = Theme.PALETTE.ink
	end
	return rgb
end

function Theme.rgb(name: string): Color3
	local rgb = Theme.component(name)
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

function Theme.font(key: string): Enum.Font
	local name = Theme.FONTS[key] or Theme.FONTS.body
	if name == "FredokaOne" then
		return Enum.Font.FredokaOne
	elseif name == "GothamBold" then
		return Enum.Font.GothamBold
	end
	return Enum.Font.Gotham
end

function Theme.step(count: number): number
	return count * Theme.GRID
end

local function channelLuminance(value: number): number
	local c = math.clamp(value / 255, 0, 1)
	if c <= 0.03928 then
		return c / 12.92
	end
	return ((c + 0.055) / 1.055) ^ 2.4
end

function Theme.relativeLuminance(rgb: { number }): number
	return 0.2126 * channelLuminance(rgb[1]) + 0.7152 * channelLuminance(rgb[2]) + 0.0722 * channelLuminance(rgb[3])
end

function Theme.contrastRatio(foreground: { number }, background: { number }): number
	local a = Theme.relativeLuminance(foreground)
	local b = Theme.relativeLuminance(background)
	local lighter = math.max(a, b)
	local darker = math.min(a, b)
	return (lighter + 0.05) / (darker + 0.05)
end

function Theme.isReadable(foreground: { number }, background: { number }, large: boolean?): boolean
	local threshold = if large then 3 else 4.5
	return Theme.contrastRatio(foreground, background) >= threshold
end

-- Contrast pairs used by Components and screens; checked by tests/unit/Theme.test.luau.
Theme.TEXT_PAIRS = {
	{ "ink", "cream", false },
	{ "ink", "surface", false },
	{ "cream", "ink", false },
	{ "white", "ink", false },
	{ "ink", "gold", false },
	{ "white", "coralDeep", false },
	{ "white", "teal", false },
	{ "white", "gain", false },
	{ "white", "warn", false },
	{ "ink", "white", false },
	{ "cream", "coralDeep", false },
	{ "coralDeep", "cream", false },
	{ "coralDeep", "surface", false },
	{ "ink", "off", false },
	{ "white", "sky", false },
	{ "white", "nature", false },
	{ "white", "fire", false },
	{ "white", "crystal", false },
	{ "white", "purple", false },
	{ "white", "ice", false },
}

return table.freeze(Theme)
