--!strict
-- Client-only emote wheel and social controls (phase 7, GDD part 2 § 6.10):
--   * 4 emotes (Saluer, Cœur, Danser, Rire) opened with the "Émotes" button (mobile), G on PC
--     or D-pad up on gamepad; each button fires EmotePlay and the server relays EmotePlayed.
--   * "Cœur exposition" fires HeartExposition, "Inviter des amis" fires InviteRequest.
--   * Incoming EmotePlayed payloads show a short bubble "<player> : <emote>".
-- The controller never decides any rule: range, cooldown, hearts and invitations are server-side.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Theme = require(script.Parent.Parent.UI.Theme)

local player = Players.LocalPlayer

export type Controller = {
	start: (self: any) -> (),
	stop: (self: any) -> (),
	toggle: (self: any) -> (),
	open: (self: any) -> (),
	close: (self: any) -> (),
	isOpen: (self: any) -> boolean,
	lastEmoteSent: (self: any) -> string?,
	lastEmoteReceived: (self: any) -> any?,
	playEmote: (self: any, emoteId: string) -> (),
	showEmote: (self: any, payload: any) -> (),
}

local INK = Theme.rgb("ink")
local CREAM = Theme.rgb("cream")
local CORAL = Theme.rgb("coralDeep")
local TEAL = Theme.rgb("teal")
local WHITE = Theme.rgb("white")

local EMOTES = {
	{ id = "saluer", label = "Saluer", key = "legacy.emotes.wave" },
	{ id = "coeur", label = "Cœur", key = "legacy.emotes.heart" },
	{ id = "danser", label = "Danser", key = "legacy.emotes.dance" },
	{ id = "rire", label = "Rire", key = "legacy.emotes.laugh" },
}
local EMOTE_KEYS: { [string]: string } = {
	saluer = "legacy.emotes.wave",
	coeur = "legacy.emotes.heart",
	danser = "legacy.emotes.dance",
	rire = "legacy.emotes.laugh",
}

local EmoteController = {}
EmoteController.__index = EmoteController

local function addCorner(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function addStroke(parent: Instance, color: Color3, thickness: number)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = parent
end

local function newButton(
	name: string,
	parent: Instance,
	position: UDim2,
	size: UDim2,
	text: string,
	color: Color3
): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Position = position
	button.Size = size
	button.BackgroundColor3 = color
	button.BorderSizePixel = 0
	button.Text = text
	button.TextColor3 = WHITE
	button.TextSize = 15
	button.Font = Enum.Font.GothamBold
	button.AutoButtonColor = true
	button.Parent = parent
	addCorner(button, 10)
	return button
end

function EmoteController.new(audio: any?, loc: any?): any
	local self = setmetatable({
		_audio = audio,
		_loc = loc,
		_labels = {},
		_locConnection = nil,
		_started = false,
		_open = false,
		_lastSent = nil,
		_lastReceived = nil,
		_gui = nil,
		_wheel = nil,
		_bubble = nil,
		_bubbleUntil = 0,
		_connections = {},
		_remotes = nil,
	}, EmoteController)
	return self
end

function EmoteController._t(self: any, key: string, fallback: string): string
	local loc = self._loc
	if loc ~= nil then
		local ok, text = pcall(loc.t, loc, key, nil)
		if ok and type(text) == "string" and text ~= key then
			return text
		end
	end
	return fallback
end

function EmoteController._refreshLabels(self: any)
	local labels = self._labels
	if type(labels) ~= "table" then
		return
	end
	for _, entry in labels do
		local button = entry.button
		if button ~= nil then
			button.Text = self:_t(entry.key, entry.fallback)
		end
	end
end

function EmoteController._playCue(self: any, cue: string)
	local audio = self._audio
	if audio ~= nil and audio.playCue ~= nil then
		local playCue: any = audio.playCue
		playCue(audio, cue)
	end
end

function EmoteController.isOpen(self: any): boolean
	return self._open == true
end

function EmoteController.lastEmoteSent(self: any): string?
	return self._lastSent
end

function EmoteController.lastEmoteReceived(self: any): any?
	return self._lastReceived
end

function EmoteController.open(self: any)
	local wheel = self._wheel
	if wheel == nil then
		return
	end
	self._open = true
	wheel.Visible = true
	self:_playCue("ui_open")
end

function EmoteController.close(self: any)
	local wheel = self._wheel
	if wheel == nil then
		return
	end
	self._open = false
	wheel.Visible = false
end

function EmoteController.toggle(self: any)
	if self._open then
		self:close()
	else
		self:open()
	end
end

function EmoteController.playEmote(self: any, emoteId: string)
	self._lastSent = emoteId
	self:close()
	self:_playCue("ui_click")
	local remotes = self._remotes
	if remotes == nil then
		return
	end
	local remote = remotes:FindFirstChild("EmotePlay")
	if remote ~= nil and remote:IsA("RemoteEvent") then
		remote:FireServer(emoteId)
	end
end

function EmoteController.showEmote(self: any, payload: any)
	if type(payload) ~= "table" or type(payload.label) ~= "string" then
		return
	end
	self._lastReceived = payload
	local sender = if type(payload.playerName) == "string" then payload.playerName else "Joueur"
	local bubble = self._bubble
	if bubble == nil then
		return
	end
	local emoteLabel = tostring(payload.label)
	local emoteKey = EMOTE_KEYS[tostring(payload.emoteId or payload.emote or "")]
	if emoteKey ~= nil then
		emoteLabel = self:_t(emoteKey, emoteLabel)
	end
	bubble.Text = self:_t("legacy.emotes.bubble", "{player} : {emote}")
	local loc = self._loc
	if loc ~= nil then
		local ok, text = pcall(loc.t, loc, "legacy.emotes.bubble", { player = sender, emote = emoteLabel })
		if ok and type(text) == "string" then
			bubble.Text = text
		end
	else
		bubble.Text = string.format("%s : %s", sender, emoteLabel)
	end
	bubble.Visible = true
	local duration = if type(payload.duration) == "number" and payload.duration > 0 then payload.duration else 2
	self._bubbleUntil = os.clock() + duration
end

function EmoteController.start(self: any)
	if self._started then
		return
	end
	self._started = true
	local loc = self._loc
	if loc ~= nil then
		self._locConnection = loc:onChange(function()
			self:_refreshLabels()
		end)
	end

	local playerGui = player:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("BlockExpressEmotes")
	if existing ~= nil then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "BlockExpressEmotes"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 12
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui
	self._gui = screenGui

	local toggle = newButton(
		"ToggleButton",
		screenGui,
		UDim2.new(1, -16, 1, -70),
		UDim2.fromOffset(104, 46),
		self:_t("legacy.emotes.title", "Émotes"),
		TEAL
	)
	toggle.AnchorPoint = Vector2.new(1, 1)
	table.insert(self._labels, { button = toggle, key = "legacy.emotes.title", fallback = "Émotes" })
	addStroke(toggle, CREAM, 2)
	table.insert(
		self._connections,
		toggle.Activated:Connect(function()
			self:toggle()
		end)
	)

	local wheel = Instance.new("Frame")
	wheel.Name = "Wheel"
	wheel.AnchorPoint = Vector2.new(0.5, 1)
	wheel.Position = UDim2.new(0.5, 0, 1, -128)
	wheel.Size = UDim2.fromOffset(312, 192)
	wheel.BackgroundColor3 = CREAM
	wheel.BackgroundTransparency = 0.04
	wheel.BorderSizePixel = 0
	wheel.Visible = false
	wheel.Parent = screenGui
	addCorner(wheel, 14)
	addStroke(wheel, INK, 3)
	self._wheel = wheel

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(16, 8)
	title.Size = UDim2.new(1, -32, 0, 26)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 18
	title.TextColor3 = INK
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = self:_t("legacy.emotes.title", "Émotes")
	title.Parent = wheel
	table.insert(self._labels, { button = title, key = "legacy.emotes.title", fallback = "Émotes" })

	for index, def in EMOTES do
		local column = (index - 1) % 2
		local row = math.floor((index - 1) / 2)
		local button = newButton(
			"Emote_" .. tostring(index),
			wheel,
			UDim2.fromOffset(14 + column * 144, 38 + row * 50),
			UDim2.fromOffset(134, 44),
			self:_t(def.key, def.label),
			CORAL
		)
		button:SetAttribute("EmoteId", def.id)
		table.insert(self._labels, { button = button, key = def.key, fallback = def.label })
		table.insert(
			self._connections,
			button.Activated:Connect(function()
				self:playEmote(def.id)
			end)
		)
	end

	local heart = newButton(
		"HeartButton",
		wheel,
		UDim2.fromOffset(14, 140),
		UDim2.fromOffset(146, 44),
		self:_t("legacy.emotes.expositionHeart", "Cœur exposition"),
		Color3.fromRGB(190, 84, 112)
	)
	table.insert(self._labels, { button = heart, key = "legacy.emotes.expositionHeart", fallback = "Cœur exposition" })
	table.insert(
		self._connections,
		heart.Activated:Connect(function()
			self:_playCue("ui_click")
			local remotes = self._remotes
			local remote = if remotes ~= nil then remotes:FindFirstChild("HeartExposition") else nil
			if remote ~= nil and remote:IsA("RemoteEvent") then
				remote:FireServer()
			end
			self:close()
		end)
	)

	local invite = newButton(
		"InviteButton",
		wheel,
		UDim2.fromOffset(170, 140),
		UDim2.fromOffset(128, 44),
		self:_t("legacy.emotes.invite", "Inviter des amis"),
		TEAL
	)
	table.insert(self._labels, { button = invite, key = "legacy.emotes.invite", fallback = "Inviter des amis" })
	table.insert(
		self._connections,
		invite.Activated:Connect(function()
			self:_playCue("ui_click")
			local remotes = self._remotes
			local remote = if remotes ~= nil then remotes:FindFirstChild("InviteRequest") else nil
			if remote ~= nil and remote:IsA("RemoteEvent") then
				remote:FireServer()
			end
		end)
	)

	local bubble = Instance.new("TextLabel")
	bubble.Name = "EmoteBubble"
	bubble.AnchorPoint = Vector2.new(0.5, 0)
	bubble.Position = UDim2.new(0.5, 0, 0, 140)
	bubble.Size = UDim2.fromOffset(420, 36)
	bubble.BackgroundColor3 = INK
	bubble.BackgroundTransparency = 0.08
	bubble.BorderSizePixel = 0
	bubble.Font = Enum.Font.GothamBold
	bubble.TextSize = 16
	bubble.TextColor3 = CREAM
	bubble.Visible = false
	bubble.Parent = screenGui
	addCorner(bubble, 16)
	addStroke(bubble, CREAM, 2)
	self._bubble = bubble

	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	if remotes ~= nil then
		self._remotes = remotes
		local played = remotes:FindFirstChild("EmotePlayed")
		if played ~= nil and played:IsA("RemoteEvent") then
			table.insert(
				self._connections,
				played.OnClientEvent:Connect(function(payload: any)
					self:showEmote(payload)
				end)
			)
		end
	end

	-- Hide the bubble after its duration without relying on task.wait (headless friendly).
	table.insert(
		self._connections,
		RunService.RenderStepped:Connect(function()
			local currentBubble = self._bubble
			if currentBubble ~= nil and currentBubble.Visible and os.clock() >= self._bubbleUntil then
				currentBubble.Visible = false
			end
		end)
	)

	-- PC (G) and gamepad (D-pad up) shortcuts. Guarded for headless FakeRoblox runs.
	pcall(function()
		local userInputService = game:GetService("UserInputService")
		table.insert(
			self._connections,
			userInputService.InputBegan:Connect(function(input: any, processed: boolean)
				if processed then
					return
				end
				local keyCode = input and input.KeyCode
				if keyCode == Enum.KeyCode.G or keyCode == Enum.KeyCode.DPadUp then
					self:toggle()
				end
			end)
		)
	end)
end

function EmoteController.stop(self: any)
	local locConnection: any = self._locConnection
	if locConnection ~= nil then
		pcall(locConnection)
	end
	self._locConnection = nil
	table.clear(self._labels)
	for _, connection in self._connections do
		connection:Disconnect()
	end
	table.clear(self._connections)
	local gui = self._gui
	if gui ~= nil and gui.Parent ~= nil then
		gui:Destroy()
	end
	self._gui = nil
	self._wheel = nil
	self._bubble = nil
	self._open = false
	self._started = false
end

return EmoteController
