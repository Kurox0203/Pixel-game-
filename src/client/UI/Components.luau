--!strict
-- BLOCK EXPRESS — phase 8 UI component kit (GDD part 4 § 10): buttons ≥ 44 px with Selectable /
-- SelectionGroup, text ≥ 16 px, 12 px corners, 8 px grid, cream/ink/coral palette, 150-220 ms
-- pop-in animations that can be disabled in Settings, focus through GuiService.SelectedObject,
-- bars, badges and responsive panels with UIScale and safe margins from GuiService:GetGuiInset.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Theme = require(script.Parent.Theme)
local IconDefs = require(ReplicatedStorage.Shared.UI.IconDefs)
local LayoutRules = require(ReplicatedStorage.Shared.UI.LayoutRules)

local Components: any = {}

local activeAnimations: { [any]: { connection: RBXScriptConnection } } = {}

function Components.corner(parent: Instance, radius: number?): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or Theme.CORNER)
	corner.Parent = parent
	return corner
end

function Components.stroke(parent: Instance, tone: string?, thickness: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.rgb(tone or "ink")
	stroke.Thickness = thickness or 2
	stroke.Parent = parent
	return stroke
end

function Components.playClick(audio: any)
	local playCue = if audio ~= nil then audio.playCue else nil
	if type(playCue) == "function" then
		pcall(playCue, audio, "ui_click")
	end
end

function Components.focus(object: any)
	pcall(function()
		(GuiService :: any).SelectedObject = object
	end)
end

function Components.selected(): any
	local ok, value = pcall(function()
		return (GuiService :: any).SelectedObject
	end)
	if ok then
		return value
	end
	return nil
end

-- Returns the logical viewport (divided by UIScale), safe top inset and layout profile.
function Components.viewport(): any
	local width = 1920
	local height = 1080
	local okCamera, camera = pcall(function()
		return (workspace :: any).CurrentCamera
	end)
	if okCamera and camera ~= nil and camera.ViewportSize ~= nil then
		local vp = camera.ViewportSize
		if type(vp.X) == "number" and type(vp.Y) == "number" and vp.X > 0 and vp.Y > 0 then
			width = vp.X
			height = vp.Y
		end
	end
	local profile = LayoutRules.profileFor(width, height)
	local scale = profile.scale
	local insetTop = 0
	local okInset = pcall(function()
		local topLeft = (GuiService :: any):GetGuiInset()
		if topLeft ~= nil and type(topLeft.Y) == "number" then
			insetTop = topLeft.Y
		end
	end)
	if not okInset then
		insetTop = 0
	end
	local logicalWidth = width / scale
	local logicalHeight = height / scale
	return {
		width = width,
		height = height,
		scale = scale,
		logicalWidth = logicalWidth,
		logicalHeight = logicalHeight,
		insetTop = insetTop / scale,
		profile = profile,
		margins = LayoutRules.margins(logicalWidth, insetTop / scale),
	}
end

function Components.label(props: any): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = props.name or "Label"
	label.BackgroundTransparency = if props.background ~= nil then 0 else 1
	if props.background ~= nil then
		label.BackgroundColor3 = Theme.rgb(props.background)
	end
	label.BorderSizePixel = 0
	label.Position = props.position or UDim2.fromOffset(0, 0)
	label.Size = props.size or UDim2.fromOffset(100, 24)
	label.AnchorPoint = props.anchorPoint or Vector2.new(0, 0)
	label.Font = if props.font ~= nil then props.font else Theme.font(if props.bold then "bold" else "body")
	label.TextSize = math.max(Theme.TEXT_MIN, props.textSize or Theme.TEXT_MIN)
	label.TextColor3 = Theme.rgb(props.color or "ink")
	label.TextXAlignment = props.alignX
		or (if props.center then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left)
	label.TextYAlignment = props.alignY or Enum.TextYAlignment.Center
	label.TextWrapped = props.wrapped == true
	label.RichText = false
	label.Text = props.text or ""
	label.Visible = props.visible ~= false
	label.ZIndex = props.zIndex or 2
	label.Parent = props.parent
	if props.rounded then
		Components.corner(label, props.rounded == true and Theme.CORNER or props.rounded)
	end
	if props.stroke ~= nil then
		Components.stroke(label, props.stroke, props.strokeThickness)
	end
	return label
end

local BUTTON_STYLES: { [string]: { bg: string, text: string, stroke: string } } = {
	primary = { bg = "coralDeep", text = "white", stroke = "ink" },
	secondary = { bg = "ink", text = "cream", stroke = "gold" },
	gold = { bg = "gold", text = "ink", stroke = "ink" },
	ghost = { bg = "surface", text = "ink", stroke = "muted" },
	danger = { bg = "warn", text = "white", stroke = "ink" },
}

function Components.button(props: any): TextButton
	local style = BUTTON_STYLES[props.style or "secondary"] or BUTTON_STYLES.secondary
	local size = props.size or UDim2.fromOffset(160, 44)
	local width = math.max(Theme.TOUCH_MIN, size.X.Offset)
	local height = math.max(Theme.TOUCH_MIN, size.Y.Offset)
	local button = Instance.new("TextButton")
	button.Name = props.name or "Button"
	button.Position = props.position or UDim2.fromOffset(0, 0)
	button.Size = if size.X.Scale ~= 0 or size.Y.Scale ~= 0 then size else UDim2.fromOffset(width, height)
	button.AnchorPoint = props.anchorPoint or Vector2.new(0, 0)
	button.AutoButtonColor = true
	button.BackgroundColor3 = Theme.rgb(if props.bg ~= nil then props.bg else style.bg)
	button.BorderSizePixel = 0
	button.Text = props.text or ""
	button.Font = Theme.font("bold")
	button.TextSize = math.max(Theme.TEXT_MIN, props.textSize or Theme.TEXT_MIN)
	button.TextColor3 = Theme.rgb(if props.textColor ~= nil then props.textColor else style.text)
	button.TextWrapped = props.wrapped == true
	button.Selectable = true
	button.Active = true
	button.ZIndex = props.zIndex or 3
	button.Parent = props.parent
	if type(props.selectionGroup) == "userdata" or type(props.selectionGroup) == "table" then
		pcall(function()
			(button :: any).SelectionGroup = props.selectionGroup
		end)
	end
	Components.corner(button, Theme.CORNER)
	Components.stroke(button, if props.stroke ~= nil then props.stroke else style.stroke, 2)
	button:SetAttribute("UiStyle", props.style or "secondary")
	button:SetAttribute("TouchTarget", height >= Theme.TOUCH_MIN and width >= Theme.TOUCH_MIN)
	button.Activated:Connect(function()
		if button:GetAttribute("Disabled") == true then
			return
		end
		Components.playClick(props.audio)
		local onClick = props.onClick
		pcall(onClick)
	end)
	return button
end

function Components.icon(parent: Instance, iconId: string, props: any?): TextLabel
	local opts = props or {}
	local def = IconDefs.get(iconId)
	local glyph = if def ~= nil then def.glyph else "?"
	local tone = if def ~= nil then def.tone else "muted"
	local label = Components.label({
		name = opts.name or ("Icon_" .. iconId),
		parent = parent,
		text = glyph,
		position = opts.position,
		size = opts.size or UDim2.fromOffset(32, 32),
		anchorPoint = opts.anchorPoint,
		textSize = opts.textSize or 22,
		color = opts.color or (if tone ~= "muted" and tone ~= "white" then tone else "ink"),
		center = true,
		zIndex = opts.zIndex,
	})
	label:SetAttribute("IconId", iconId)
	return label
end

function Components.iconBadge(parent: Instance, iconId: string, props: any?): Frame
	local opts = props or {}
	local size = opts.size or 36
	local badge = Instance.new("Frame")
	badge.Name = opts.name or ("Badge_" .. iconId)
	badge.Position = opts.position or UDim2.fromOffset(0, 0)
	badge.Size = UDim2.fromOffset(size, size)
	badge.AnchorPoint = opts.anchorPoint or Vector2.new(0, 0)
	badge.BackgroundColor3 = Theme.rgb(opts.bg or "cream")
	badge.BorderSizePixel = 0
	badge.ZIndex = opts.zIndex or 3
	badge.Parent = parent
	Components.corner(badge, math.floor(size / 2))
	Components.stroke(badge, opts.stroke or "ink", 2)
	Components.icon(badge, iconId, {
		position = UDim2.fromScale(0.5, 0.5),
		anchorPoint = Vector2.new(0.5, 0.5),
		size = UDim2.fromScale(1, 1),
		textSize = opts.textSize or math.max(16, math.floor(size * 0.55)),
		color = opts.color,
		zIndex = (opts.zIndex or 3) + 1,
	})
	return badge
end

function Components.bar(parent: Instance, props: any?): any
	local opts = props or {}
	local width = opts.width or 200
	local height = opts.height or 16
	local frame = Instance.new("Frame")
	frame.Name = opts.name or "Bar"
	frame.Position = opts.position or UDim2.fromOffset(0, 0)
	frame.Size = UDim2.fromOffset(width, height)
	frame.BackgroundColor3 = Theme.rgb(opts.track or "off")
	frame.BorderSizePixel = 0
	frame.ZIndex = opts.zIndex or 3
	frame.Parent = parent
	Components.corner(frame, math.floor(height / 2))
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Position = UDim2.fromOffset(0, 0)
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Theme.rgb(opts.fill or "gain")
	fill.BorderSizePixel = 0
	fill.ZIndex = (opts.zIndex or 3) + 1
	fill.Parent = frame
	Components.corner(fill, math.floor(height / 2))
	local label = Components.label({
		name = "BarLabel",
		parent = frame,
		text = opts.text or "",
		position = UDim2.fromOffset(8, 0),
		size = UDim2.new(1, -16, 1, 0),
		textSize = opts.textSize or Theme.TEXT_MIN,
		color = opts.labelColor or "ink",
		center = true,
		zIndex = (opts.zIndex or 3) + 2,
		visible = opts.text ~= nil,
	})
	local api = {
		frame = frame,
		fill = fill,
		label = label,
	}
	function api.set(value: number, text: string?)
		local ratio = math.clamp(tonumber(value) or 0, 0, 1)
		fill.Size = UDim2.fromScale(ratio, 1)
		if text ~= nil then
			label.Text = text
			label.Visible = true
		end
	end
	return api
end

-- Centered panel that fits the current viewport (phone, tablet, 1080p, 4K) and applies UIScale.
function Components.panel(parent: Instance, props: any?): Frame
	local opts = props or {}
	local vp = Components.viewport()
	local fitted = LayoutRules.fitPanel(
		opts.preferredWidth or 680,
		opts.preferredHeight or 620,
		vp.logicalWidth,
		vp.logicalHeight,
		vp.insetTop
	)
	local panel = Instance.new("Frame")
	panel.Name = opts.name or "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(fitted.width, fitted.height)
	panel.BackgroundColor3 = Theme.rgb(opts.background or "cream")
	panel.BackgroundTransparency = opts.transparency or 0
	panel.BorderSizePixel = 0
	panel.Visible = opts.visible ~= false
	panel.ZIndex = opts.zIndex or 5
	panel.Parent = parent
	Components.corner(panel, Theme.CORNER)
	Components.stroke(panel, opts.stroke or "ink", 3)
	local uiScale = Instance.new("UIScale")
	uiScale.Name = "UIScale"
	uiScale.Scale = vp.scale
	uiScale.Parent = panel
	panel:SetAttribute("ViewportWidth", vp.logicalWidth)
	panel:SetAttribute("ViewportHeight", vp.logicalHeight)
	panel:SetAttribute("LayoutProfile", vp.profile.id)
	return panel
end

function Components.overlay(parent: Instance, name: string): Frame
	local overlay = Instance.new("Frame")
	overlay.Name = name
	overlay.AnchorPoint = Vector2.new(0, 0)
	overlay.Position = UDim2.fromOffset(0, 0)
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Theme.rgb("ink")
	overlay.BackgroundTransparency = 0.45
	overlay.BorderSizePixel = 0
	overlay.ZIndex = 4
	overlay.Parent = parent
	return overlay
end

function Components.stopAnimation(frame: any)
	local entry = activeAnimations[frame]
	if entry ~= nil then
		entry.connection:Disconnect()
		activeAnimations[frame] = nil
	end
end

-- 150-220 ms pop-in: scale 0.92 -> 1 with a light bounce. Disabled with settings.animations = false.
function Components.animateIn(frame: Frame, enabled: boolean, duration: number?, reduceMotion: boolean?)
	if not enabled or reduceMotion == true then
		local existing = frame:FindFirstChild("UIScale")
		local base = frame:GetAttribute("BaseScale")
		if existing ~= nil and type(base) == "number" and base > 0 then
			(existing :: any).Scale = base
		end
		return
	end
	Components.stopAnimation(frame)
	local uiScale = frame:FindFirstChild("UIScale")
	if uiScale == nil then
		uiScale = Instance.new("UIScale")
		uiScale.Name = "UIScale"
		uiScale.Parent = frame
	end
	local base = frame:GetAttribute("BaseScale")
	if type(base) ~= "number" or base <= 0 then
		base = (uiScale :: any).Scale
		if type(base) ~= "number" or base <= 0 then
			base = 1
		end
		frame:SetAttribute("BaseScale", base)
	end
	local total = duration or Theme.ANIM_FAST
	local elapsed = 0
	local scaleObject: any = uiScale
	scaleObject.Scale = base * 0.92
	local connection = RunService.RenderStepped:Connect(function(dt: number)
		elapsed += math.min(math.max(dt, 0), total)
		local alpha = math.clamp(elapsed / total, 0, 1)
		-- Ease out with one small overshoot (rebond léger).
		local bounce = if alpha < 0.75 then alpha / 0.75 else 1 + math.sin((alpha - 0.75) / 0.25 * math.pi) * 0.03
		scaleObject.Scale = base * (0.92 + 0.08 * bounce)
		if alpha >= 1 then
			scaleObject.Scale = base
			Components.stopAnimation(frame)
		end
	end)
	activeAnimations[frame] = { connection = connection }
end

return Components
