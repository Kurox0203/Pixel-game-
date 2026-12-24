--!strict
-- BLOCK EXPRESS — shared chrome for the four historical screens (Train, Quests, Workshop,
-- Bestiary) and the emote wheel. Applies the phase 8 design system tokens, responsive UIScale
-- and the 150 ms pop-in animation while keeping the legacy panel structure and button names.

local Components = require(script.Parent.Components)
local Theme = require(script.Parent.Theme)

local LegacyChrome = {}

function LegacyChrome.style(panel: Instance, title: Instance?): any
	local vp = Components.viewport()
	local scale = if type(vp.scale) == "number" and vp.scale > 0 then vp.scale else 1
	local existing = panel:FindFirstChild("UIScale")
	local uiScale: any = existing
	if uiScale == nil then
		uiScale = Instance.new("UIScale")
		uiScale.Name = "UIScale"
		uiScale.Parent = panel
	end
	uiScale.Scale = scale
	panel:SetAttribute("BaseScale", scale)
	if title ~= nil then
		local label: any = title
		if label.Font ~= nil then
			label.Font = Theme.font("title")
		end
	end
	return uiScale
end

function LegacyChrome.setOpen(panel: any, open: boolean, animated: boolean?): ()
	panel.Visible = open == true
	if open then
		Components.animateIn(panel, animated ~= false)
	else
		Components.stopAnimation(panel)
	end
end

return table.freeze(LegacyChrome)
