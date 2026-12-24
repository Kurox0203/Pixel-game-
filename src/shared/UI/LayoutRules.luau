--!strict
-- BLOCK EXPRESS — responsive UI layout matrix (phase 8, GDD part 4 § 10): phone, tablet,
-- 1080p and 4K. Pure functions returning panel sizes, columns, safe margins and text-fit
-- estimates; used by Components/Screens and checked by unit + headless screen-matrix tests.

local LayoutRules: any = {}

LayoutRules.NAV_BAR_HEIGHT = 64
LayoutRules.MIN_MARGIN = 8
LayoutRules.MAX_MARGIN = 16
LayoutRules.INVENTORY_PAGE_ROWS = 2

LayoutRules.PROFILES = {
	{ id = "phone", width = 390, height = 844, scale = 0.9, columns = 3, inset = 47 },
	{ id = "tablet", width = 768, height = 1024, scale = 1.0, columns = 3, inset = 24 },
	{ id = "hd", width = 1920, height = 1080, scale = 1.0, columns = 4, inset = 0 },
	{ id = "uhd", width = 3840, height = 2160, scale = 2.0, columns = 4, inset = 0 },
}

function LayoutRules.profileFor(width: number, height: number): any
	local w = tonumber(width) or 1920
	local h = tonumber(height) or 1080
	if w <= 480 or h <= 480 then
		return LayoutRules.PROFILES[1]
	elseif w < 1000 then
		return LayoutRules.PROFILES[2]
	elseif w < 2500 then
		return LayoutRules.PROFILES[3]
	end
	return LayoutRules.PROFILES[4]
end

function LayoutRules.scaleFor(width: number, height: number): number
	return LayoutRules.profileFor(width, height).scale
end

function LayoutRules.columnsFor(width: number): number
	local profile = LayoutRules.profileFor(width, 1080)
	return profile.columns
end

function LayoutRules.inventoryColumns(width: number): number
	if (tonumber(width) or 1920) <= 600 then
		return 3
	end
	return 4
end

function LayoutRules.inventoryPageSize(width: number): number
	return LayoutRules.inventoryColumns(width) * LayoutRules.INVENTORY_PAGE_ROWS
end

function LayoutRules.margins(viewportWidth: number, insetTop: number?): { top: number, bottom: number, side: number }
	local width = tonumber(viewportWidth) or 1920
	local side = if width <= 600 then LayoutRules.MIN_MARGIN + 4 else LayoutRules.MAX_MARGIN
	local topInset = if type(insetTop) == "number" and insetTop == insetTop and insetTop > 0 then insetTop else 0
	return {
		top = topInset + LayoutRules.MIN_MARGIN,
		bottom = LayoutRules.MAX_MARGIN,
		side = side,
	}
end

-- Fits a preferred panel size inside the viewport, keeping room for safe margins and the
-- bottom navigation bar on compact screens.
function LayoutRules.fitPanel(
	preferredWidth: number,
	preferredHeight: number,
	viewportWidth: number,
	viewportHeight: number,
	insetTop: number?
): { width: number, height: number }
	local width = tonumber(viewportWidth) or 1920
	local height = tonumber(viewportHeight) or 1080
	local margins = LayoutRules.margins(width, insetTop)
	local maxWidth = math.max(240, width - margins.side * 2)
	local reservedBottom = if width <= 600 then LayoutRules.NAV_BAR_HEIGHT else 0
	local maxHeight = math.max(260, height - margins.top - margins.bottom - reservedBottom)
	return {
		width = math.floor(math.min(preferredWidth, maxWidth)),
		height = math.floor(math.min(preferredHeight, maxHeight)),
	}
end

function LayoutRules.navBarWidth(viewportWidth: number): number
	local width = tonumber(viewportWidth) or 1920
	local margins = LayoutRules.margins(width, 0)
	return math.max(300, math.min(width - margins.side * 2, 620))
end

function LayoutRules.navButtonSize(viewportWidth: number): { width: number, height: number }
	local barWidth = LayoutRules.navBarWidth(viewportWidth)
	local gap = 4
	return {
		width = math.floor((barWidth - gap * 6) / 6),
		height = LayoutRules.NAV_BAR_HEIGHT - 12,
	}
end

-- Conservative text-fit estimate (average glyph width 0.6 * TextSize, word wrapping).
-- Returns true when the wrapped text uses at most maxLines lines inside boxWidth.
function LayoutRules.textFits(text: string, boxWidth: number, textSize: number, maxLines: number?): boolean
	if type(text) ~= "string" then
		return true
	end
	local limit = tonumber(maxLines) or 1
	local available = math.max(1, (tonumber(boxWidth) or 0) - 8)
	local size = math.max(1, tonumber(textSize) or 16)
	local charWidth = size * 0.6
	local lines = 1
	local current = 0
	for word in string.gmatch(text, "%S+") do
		local wordWidth = #word * charWidth
		if wordWidth > available and current > 0 then
			lines += 1
			current = 0
		end
		if current > 0 then
			current += charWidth
		end
		if current + wordWidth <= available then
			current += wordWidth
		elseif wordWidth <= available then
			lines += 1
			current = wordWidth
		else
			-- Very long word: split across lines.
			local extra = wordWidth - available
			lines += math.ceil(extra / available)
			current = wordWidth - math.ceil(extra / available) * available
		end
		if lines > limit then
			return false
		end
	end
	return lines <= limit
end

return table.freeze(LayoutRules)
