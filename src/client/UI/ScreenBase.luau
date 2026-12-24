--!strict
-- BLOCK EXPRESS — shared frame for the phase 8 screens: responsive centered panel with title,
-- subtitle, 44 px close button, body area, overlay, pop-in animation and localized refresh.

local Theme = require(script.Parent.Theme)
local Components = require(script.Parent.Components)

local ScreenBase = {}

function ScreenBase.create(ctx: any, opts: any): any
	local loc = ctx.loc
	local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild(opts.guiName)
	if existing ~= nil then
		existing:Destroy()
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = opts.guiName
	gui.ResetOnSpawn = false
	gui.DisplayOrder = opts.displayOrder or 50
	gui.IgnoreGuiInset = false
	gui.Enabled = true
	gui.Parent = playerGui

	local overlay = Components.overlay(gui, "Overlay")
	overlay.Visible = false

	local panel = Components.panel(overlay, {
		name = "Panel",
		preferredWidth = opts.preferredWidth or 680,
		preferredHeight = opts.preferredHeight or 600,
		background = opts.background or "cream",
		visible = false,
	})
	local panelSize = panel.Size
	local panelWidth = panelSize.X.Offset
	local panelHeight = panelSize.Y.Offset

	local header = Components.iconBadge(panel, opts.iconId or "nav_menu", {
		name = "HeaderIcon",
		position = UDim2.fromOffset(16, 12),
		size = 44,
		bg = "gold",
	})
	local _ = header
	local titleLabel = Components.label({
		name = "Title",
		parent = panel,
		text = loc:t(opts.titleKey),
		position = UDim2.fromOffset(72, 8),
		size = UDim2.fromOffset(panelWidth - 72 - 64, 32),
		textSize = 24,
		bold = true,
		font = Theme.font("title"),
		color = "ink",
	})
	local subtitleLabel = Components.label({
		name = "Subtitle",
		parent = panel,
		text = if opts.subtitleKey ~= nil then loc:t(opts.subtitleKey) else "",
		position = UDim2.fromOffset(72, 38),
		size = UDim2.fromOffset(panelWidth - 72 - 64, 24),
		textSize = 16,
		color = "muted",
	})
	local closeButton = Components.button({
		name = "CloseButton",
		parent = panel,
		text = "×",
		position = UDim2.fromOffset(panelWidth - 56, 12),
		size = UDim2.fromOffset(44, 44),
		style = "ghost",
		audio = ctx.audio,
		onClick = function()
			local closeAll = ctx.closeAll
			pcall(closeAll)
		end,
	})
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(16, 72)
	body.Size = UDim2.fromOffset(panelWidth - 32, panelHeight - 88)
	body.Parent = panel

	local base = {
		ctx = ctx,
		gui = gui,
		overlay = overlay,
		panel = panel,
		body = body,
		title = titleLabel,
		subtitle = subtitleLabel,
		closeButton = closeButton,
		panelWidth = panelWidth,
		panelHeight = panelHeight,
		bodyWidth = panelWidth - 32,
		bodyHeight = panelHeight - 88,
		open = false,
		focusTarget = nil,
	}

	function base.clearBody()
		for _, child in body:GetChildren() do
			child:Destroy()
		end
		base.focusTarget = nil
	end

	function base.refreshHeader()
		titleLabel.Text = loc:t(opts.titleKey)
		subtitleLabel.Text = if opts.subtitleKey ~= nil then loc:t(opts.subtitleKey) else ""
	end

	function base.setOpen(visible: boolean)
		base.open = visible
		overlay.Visible = visible
		panel.Visible = visible
		if visible then
			base.refreshHeader()
			Components.animateIn(panel, ctx.animationsEnabled ~= false)
		end
		if not visible then
			Components.stopAnimation(panel)
		end
	end

	return base
end

return ScreenBase
