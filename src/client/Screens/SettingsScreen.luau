--!strict
-- BLOCK EXPRESS — phase 8 Settings screen (GDD part 4 § 10 Paramètres): Audio (master/music/
-- effects sliders with ± 25 % steps), Graphics (quality Auto/Haute/Performance), Accessibility
-- (reduced particles, camera shake, UI animations), Language FR/EN. Every change is saved
-- immediately through UiUpdate and persisted in profile.ui.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Components = require(script.Parent.Parent.UI.Components)
local ScreenBase = require(script.Parent.Parent.UI.ScreenBase)
local SettingsRules = require(ReplicatedStorage.Shared.UI.SettingsRules)

local SettingsScreen = {}

function SettingsScreen.new(ctx: any): any
	local base = ScreenBase.create(ctx, {
		guiName = "BlockExpressSettingsScreen",
		titleKey = "settings.title",
		subtitleKey = "settings.subtitle",
		iconId = "nav_settings",
		preferredWidth = 760,
		preferredHeight = 660,
		displayOrder = 59,
	})
	local self: any = { id = "settings" }
	local state = ctx.state
	local loc = ctx.loc
	local audio = ctx.audio

	local function settings(): any
		return state.settings
	end

	local function sectionTitle(text: string, y: number)
		Components.label({
			name = "Section_" .. text,
			parent = base.body,
			text = text,
			position = UDim2.fromOffset(0, y),
			size = UDim2.fromOffset(base.bodyWidth, 24),
			textSize = 18,
			bold = true,
			color = "coralDeep",
		})
	end

	local function volumeRow(key: string, labelKey: string, name: string, y: number)
		Components.label({
			name = name .. "Label",
			parent = base.body,
			text = loc:t(labelKey, { value = SettingsRules.volumePercent(settings()[key]) }),
			position = UDim2.fromOffset(0, y),
			size = UDim2.fromOffset(base.bodyWidth - 200, 44),
			textSize = 16,
		})
		Components.button({
			name = name .. "Minus",
			parent = base.body,
			text = loc:t("settings.decrease"),
			position = UDim2.fromOffset(base.bodyWidth - 196, y),
			size = UDim2.fromOffset(44, 44),
			style = "ghost",
			audio = audio,
			selectionGroup = ctx.selectionGroup,
			onClick = function()
				state:updateSettings({ [key] = SettingsRules.stepVolume(settings()[key], -1) })
			end,
		})
		Components.label({
			name = name .. "Value",
			parent = base.body,
			text = tostring(SettingsRules.volumePercent(settings()[key])) .. " %",
			position = UDim2.fromOffset(base.bodyWidth - 148, y),
			size = UDim2.fromOffset(88, 44),
			textSize = 16,
			bold = true,
			center = true,
		})
		Components.button({
			name = name .. "Plus",
			parent = base.body,
			text = loc:t("settings.increase"),
			position = UDim2.fromOffset(base.bodyWidth - 44, y),
			size = UDim2.fromOffset(44, 44),
			style = "ghost",
			audio = audio,
			selectionGroup = ctx.selectionGroup,
			onClick = function()
				state:updateSettings({ [key] = SettingsRules.stepVolume(settings()[key], 1) })
			end,
		})
	end

	local function toggleRow(key: string, labelKey: string, name: string, y: number)
		local on = settings()[key] == true
		local label = Components.label({
			name = name .. "Label",
			parent = base.body,
			text = loc:t(labelKey, { value = loc:t(if on then "common.on" else "common.off") }),
			position = UDim2.fromOffset(0, y),
			size = UDim2.fromOffset(base.bodyWidth - 168, 44),
			textSize = 16,
		})
		local _ = label
		Components.button({
			name = name,
			parent = base.body,
			text = loc:t("settings.toggle") .. " · " .. loc:t(if on then "common.on" else "common.off"),
			position = UDim2.fromOffset(base.bodyWidth - 160, y),
			size = UDim2.fromOffset(160, 44),
			style = if on then "primary" else "ghost",
			audio = audio,
			selectionGroup = ctx.selectionGroup,
			onClick = function()
				state:updateSettings({ [key] = not (settings()[key] == true) })
			end,
		})
	end

	local function refresh()
		if not base.open then
			return
		end
		base.refreshHeader()
		base.clearBody()

		-- Audio.
		sectionTitle(loc:t("settings.audio"), 0)
		volumeRow("volumeMaster", "settings.masterVolume", "Master", 30)
		volumeRow("volumeMusic", "settings.musicVolume", "Music", 78)
		volumeRow("volumeSfx", "settings.sfxVolume", "Sfx", 126)

		-- Graphics & accessibility.
		sectionTitle(loc:t("settings.graphics"), 184)
		local function qualityLabel(value: string): string
			if value == "Haute" then
				return loc:t("settings.qualityHigh")
			elseif value == "Performance" then
				return loc:t("settings.qualityPerformance")
			end
			return loc:t("settings.qualityAuto")
		end
		Components.label({
			name = "QualityLabel",
			parent = base.body,
			text = loc:t("settings.quality", { value = qualityLabel(settings().quality) }),
			position = UDim2.fromOffset(0, 214),
			size = UDim2.fromOffset(base.bodyWidth - 188, 44),
			textSize = 16,
		})
		local qualityButton = Components.button({
			name = "QualityButton",
			parent = base.body,
			text = loc:t("settings.change") .. " · " .. qualityLabel(settings().quality),
			position = UDim2.fromOffset(base.bodyWidth - 180, 214),
			size = UDim2.fromOffset(180, 44),
			style = "secondary",
			audio = audio,
			selectionGroup = ctx.selectionGroup,
			onClick = function()
				state:updateSettings({ quality = SettingsRules.cycleQuality(settings().quality, 1) })
			end,
		})
		if base.focusTarget == nil then
			base.focusTarget = qualityButton
		end
		toggleRow("reducedParticles", "settings.reducedParticles", "ToggleReducedParticles", 264)
		toggleRow("cameraShake", "settings.cameraShake", "ToggleCameraShake", 312)
		toggleRow("animations", "settings.animations", "ToggleAnimations", 360)

		-- Language.
		sectionTitle(loc:t("settings.language"), 420)
		local language = settings().language
		Components.button({
			name = "Lang_fr",
			parent = base.body,
			text = loc:t("settings.french"),
			position = UDim2.fromOffset(0, 452),
			size = UDim2.fromOffset(math.floor((base.bodyWidth - 8) / 2), 48),
			style = if language == "fr" then "primary" else "ghost",
			audio = audio,
			selectionGroup = ctx.selectionGroup,
			onClick = function()
				loc:setLanguage("fr")
				state:updateSettings({ language = "fr" })
			end,
		})
		Components.button({
			name = "Lang_en",
			parent = base.body,
			text = loc:t("settings.english"),
			position = UDim2.fromOffset(math.floor((base.bodyWidth - 8) / 2) + 8, 452),
			size = UDim2.fromOffset(math.floor((base.bodyWidth - 8) / 2), 48),
			style = if language == "en" then "primary" else "ghost",
			audio = audio,
			selectionGroup = ctx.selectionGroup,
			onClick = function()
				loc:setLanguage("en")
				state:updateSettings({ language = "en" })
			end,
		})
		Components.label({
			name = "SavedHint",
			parent = base.body,
			text = loc:t("settings.saved"),
			position = UDim2.fromOffset(0, base.bodyHeight - 28),
			size = UDim2.fromOffset(base.bodyWidth, 24),
			textSize = 16,
			color = "gain",
			bold = true,
		})
	end

	local onChange = state:onChange(function()
		if base.open then
			refresh()
		end
	end)
	local offLoc = loc:onChange(function()
		if base.open then
			refresh()
		end
	end)

	function self.open()
		base.setOpen(true)
		refresh()
		if base.focusTarget ~= nil then
			Components.focus(base.focusTarget)
		end
	end

	function self.close()
		base.setOpen(false)
	end

	function self.isOpen(): boolean
		return base.open
	end

	function self.refresh()
		refresh()
	end

	self.gui = base.gui
	self.panel = base.panel
	self.overlay = base.overlay
	self._onChange = onChange
	self._offLoc = offLoc
	return self
end

return SettingsScreen
