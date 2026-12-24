--!strict
-- BLOCK EXPRESS — phase 8 notification controller (GDD part 4 § 10 Notifications): at most 3
-- toasts top-right (info, gain, warn) with close button and click-to-open target, a central
-- banner for big events, FIFO queue when more than 3 arrive, 3.5-5 s durations. Listens to the
-- server Notify remote and exposes push() for client-side notifications.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Theme = require(script.Parent.Parent.UI.Theme)
local Components = require(script.Parent.Parent.UI.Components)
local NotificationQueue = require(ReplicatedStorage.Shared.UI.NotificationQueue)

local player = Players.LocalPlayer

local KIND_STYLE: { [string]: { bg: string, text: string, stroke: string } } = {
	info = { bg = "ink", text = "cream", stroke = "gold" },
	gain = { bg = "gain", text = "white", stroke = "gold" },
	warn = { bg = "warn", text = "white", stroke = "ink" },
	alert = { bg = "warn", text = "white", stroke = "ink" },
	banner = { bg = "gold", text = "ink", stroke = "ink" },
}

local NotificationController = {}
NotificationController.__index = NotificationController

local function inferTarget(text: string): string?
	if string.find(text, "Quête", 1, true) ~= nil or string.find(text, "quête", 1, true) ~= nil then
		return "quests"
	end
	if string.find(text, "convoi", 1, true) ~= nil or string.find(text, "départ", 1, true) ~= nil then
		return "departure"
	end
	if string.find(text, "Rang", 1, true) ~= nil or string.find(text, "Prismes", 1, true) ~= nil then
		return "menu"
	end
	return nil
end

function NotificationController.new(ctx: any?): any
	local self: any = setmetatable({
		ctx = ctx,
		queue = NotificationQueue.new(),
		_dirty = false,
		_connected = false,
		_connection = nil,
		_heartbeat = nil,
		_screenGui = nil,
		_toasts = nil,
		_banner = nil,
		_bannerText = nil,
		_bannerOpen = nil,
		_bannerClose = nil,
		_bannerToastId = nil,
	}, NotificationController)
	local playerGui = player:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("BlockExpressNotifications")
	if existing ~= nil then
		existing:Destroy()
	end
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "BlockExpressNotifications"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 100
	screenGui.IgnoreGuiInset = false
	screenGui.Parent = playerGui
	self._screenGui = screenGui

	local toasts = Instance.new("Frame")
	toasts.Name = "Toasts"
	toasts.BackgroundTransparency = 1
	toasts.Position = UDim2.new(1, -16, 0, 80)
	toasts.AnchorPoint = Vector2.new(1, 0)
	toasts.Size = UDim2.fromOffset(332, 3 * 76 + 24)
	toasts.Parent = screenGui
	self._toasts = toasts

	local banner = Components.label({
		name = "NotificationBanner",
		parent = screenGui,
		text = "",
		position = UDim2.new(0.5, 0, 0, 96),
		anchorPoint = Vector2.new(0.5, 0),
		size = UDim2.fromOffset(420, 52),
		textSize = 18,
		bold = true,
		color = "ink",
		background = "gold",
		center = true,
		wrapped = true,
		visible = false,
		zIndex = 20,
	})
	banner.AnchorPoint = Vector2.new(0.5, 0)
	Components.corner(banner, Theme.CORNER)
	Components.stroke(banner, "ink", 2)
	self._banner = banner
	self._bannerText = banner
	return self
end

function NotificationController._render(self: any)
	local visible = self.queue:visible()
	for _, child in self._toasts:GetChildren() do
		child:Destroy()
	end
	local y = 0
	local bannerToast = nil
	for _, toast in visible do
		if toast.banner then
			bannerToast = toast
		end
		local style = KIND_STYLE[toast.kind] or KIND_STYLE.info
		local frame = Instance.new("Frame")
		frame.Name = "Toast_" .. tostring(toast.id)
		frame.Position = UDim2.fromOffset(0, y)
		frame.Size = UDim2.fromOffset(332, 68)
		frame.BackgroundColor3 = Theme.rgb(style.bg)
		frame.BorderSizePixel = 0
		frame.ZIndex = 21
		frame.Parent = self._toasts
		Components.corner(frame, Theme.CORNER)
		Components.stroke(frame, style.stroke, 2)
		local textWidth = if toast.target ~= nil then 150 else 216
		local label = Components.label({
			name = "ToastText",
			parent = frame,
			text = toast.text,
			position = UDim2.fromOffset(12, 0),
			size = UDim2.fromOffset(textWidth, 68),
			textSize = 16,
			bold = true,
			color = style.text,
			wrapped = true,
			zIndex = 22,
		})
		label.TextTruncate = Enum.TextTruncate.None
		if toast.target ~= nil then
			local open = Components.button({
				name = "ToastOpen",
				parent = frame,
				text = "→",
				position = UDim2.fromOffset(332 - 44 * 2, 12),
				size = UDim2.fromOffset(44, 44),
				style = if toast.kind == "warn" then "secondary" else "gold",
				zIndex = 22,
				audio = if self.ctx ~= nil then self.ctx.audio else nil,
				onClick = function()
					self:dismiss(toast.id)
					local openScreen = if self.ctx ~= nil then self.ctx.openScreen else nil
					pcall(openScreen, toast.target)
				end,
			})
			open:SetAttribute("NotificationTarget", toast.target)
		end
		Components.button({
			name = "ToastClose",
			parent = frame,
			text = "×",
			position = UDim2.fromOffset(332 - 44, 12),
			size = UDim2.fromOffset(44, 44),
			style = "ghost",
			zIndex = 23,
			audio = if self.ctx ~= nil then self.ctx.audio else nil,
			onClick = function()
				self:dismiss(toast.id)
			end,
		})
		y += 74
	end
	if bannerToast ~= nil then
		local style = KIND_STYLE.banner
		self._banner.Visible = true
		self._banner.BackgroundColor3 = Theme.rgb(style.bg)
		self._banner.Text = bannerToast.text
		self._banner.TextColor3 = Theme.rgb(style.text)
		self._bannerToastId = bannerToast.id
		local existingOpen = self._banner:FindFirstChild("BannerOpen")
		local existingClose = self._banner:FindFirstChild("BannerClose")
		if existingOpen ~= nil then
			existingOpen:Destroy()
		end
		if existingClose ~= nil then
			existingClose:Destroy()
		end
		if bannerToast.target ~= nil then
			Components.button({
				name = "BannerOpen",
				parent = self._banner,
				text = "→",
				position = UDim2.fromOffset(420 - 52, 4),
				size = UDim2.fromOffset(44, 44),
				style = "secondary",
				zIndex = 23,
				audio = if self.ctx ~= nil then self.ctx.audio else nil,
				onClick = function()
					self:dismiss(bannerToast.id)
					local openScreen = if self.ctx ~= nil then self.ctx.openScreen else nil
					pcall(openScreen, bannerToast.target)
				end,
			})
			Components.button({
				name = "BannerClose",
				parent = self._banner,
				text = "×",
				position = UDim2.fromOffset(420 - 44, 4),
				size = UDim2.fromOffset(44, 44),
				style = "secondary",
				zIndex = 23,
				audio = if self.ctx ~= nil then self.ctx.audio else nil,
				onClick = function()
					self:dismiss(bannerToast.id)
				end,
			})
		else
			Components.button({
				name = "BannerClose",
				parent = self._banner,
				text = "×",
				position = UDim2.fromOffset(420 - 48, 4),
				size = UDim2.fromOffset(44, 44),
				style = "secondary",
				zIndex = 23,
				audio = if self.ctx ~= nil then self.ctx.audio else nil,
				onClick = function()
					self:dismiss(bannerToast.id)
				end,
			})
		end
	else
		self._banner.Visible = false
		self._bannerToastId = nil
	end
	self._dirty = false
end

function NotificationController.push(self: any, payload: any, now: number?): any
	if type(payload) ~= "table" then
		return nil
	end
	local copy = table.clone(payload)
	if type(copy.text) ~= "string" or copy.text == "" then
		return nil
	end
	if copy.target == nil and copy.kind ~= "banner" then
		copy.target = inferTarget(copy.text)
	end
	local toast = self.queue:push(copy, now or os.clock())
	self._dirty = true
	self:_render()
	return toast
end

function NotificationController.dismiss(self: any, id: number)
	if self.queue:dismiss(id, os.clock()) then
		self._dirty = true
		self:_render()
	end
end

function NotificationController.visibleCount(self: any): number
	return #self.queue:visible()
end

function NotificationController.pendingCount(self: any): number
	return self.queue:pendingCount()
end

function NotificationController._tryConnect(self: any): boolean
	if self._connected then
		return true
	end
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	if remotes == nil then
		return false
	end
	local notifyEvent = remotes:FindFirstChild("Notify")
	if notifyEvent == nil or not notifyEvent:IsA("RemoteEvent") then
		return false
	end
	self._connected = true
	self._connection = (notifyEvent :: RemoteEvent).OnClientEvent:Connect(function(payload: any)
		self:push(payload)
	end)
	return true
end

function NotificationController.start(self: any)
	if self._heartbeat ~= nil then
		return
	end
	self:_tryConnect()
	self._heartbeat = RunService.Heartbeat:Connect(function()
		if not self._connected then
			self:_tryConnect()
		end
		local removed = self.queue:expire(os.clock())
		if #removed > 0 then
			self._dirty = true
		end
		if self._dirty then
			self:_render()
		end
	end)
end

function NotificationController.stop(self: any)
	if self._connection ~= nil then
		self._connection:Disconnect()
		self._connection = nil
	end
	if self._heartbeat ~= nil then
		self._heartbeat:Disconnect()
		self._heartbeat = nil
	end
	self._connected = false
	if self._screenGui ~= nil and self._screenGui.Parent ~= nil then
		self._screenGui:Destroy()
	end
end

return NotificationController
