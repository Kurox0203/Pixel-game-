-- Minimal headless fake of the Roblox runtime for server-side Lune tests.
-- It implements only what the BLOCK EXPRESS server systems use: Instance trees, CFrames,
-- vectors, colors, signals, Players, RunService.Heartbeat and RemoteEvent notifications.
-- No Roblox engine code runs: the test clock fires Heartbeat and prompt signals.

local Signal = require("../../src/shared/Core/Signal")

local FakeRoblox = {}

-- ---------------------------------------------------------------------------
-- Math types
-- ---------------------------------------------------------------------------

local Vector3 = {}
local Vector3MT = {}

local function newVector3(x, y, z)
	return setmetatable({ X = x, Y = y, Z = z }, Vector3MT)
end

Vector3MT.__index = function(self, key)
	if key == "Magnitude" then
		return math.sqrt(self.X * self.X + self.Y * self.Y + self.Z * self.Z)
	elseif key == "x" then
		return self.X
	elseif key == "y" then
		return self.Y
	elseif key == "z" then
		return self.Z
	end
	return nil
end

Vector3MT.__add = function(a, b)
	return newVector3(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end

Vector3MT.__sub = function(a, b)
	return newVector3(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end

Vector3MT.__unm = function(a)
	return newVector3(-a.X, -a.Y, -a.Z)
end

Vector3MT.__mul = function(a, b)
	if type(a) == "number" then
		return newVector3(a * b.X, a * b.Y, a * b.Z)
	elseif type(b) == "number" then
		return newVector3(a.X * b, a.Y * b, a.Z * b)
	end
	return newVector3(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end

Vector3MT.__eq = function(a, b)
	return type(b) == "table" and a.X == b.X and a.Y == b.Y and a.Z == b.Z
end

Vector3MT.__tostring = function(a)
	return string.format("Vector3(%.3f, %.3f, %.3f)", a.X, a.Y, a.Z)
end

function Vector3.new(x, y, z)
	return newVector3(x or 0, y or 0, z or 0)
end

Vector3.zero = newVector3(0, 0, 0)
Vector3.one = newVector3(1, 1, 1)

local Color3 = {}
local Color3MT = {}

local function newColor3(r, g, b)
	return setmetatable({ R = r, G = g, B = b }, Color3MT)
end

Color3MT.__index = {
	Lerp = function(self, other, alpha)
		return newColor3(
			self.R + (other.R - self.R) * alpha,
			self.G + (other.G - self.G) * alpha,
			self.B + (other.B - self.B) * alpha
		)
	end,
}

Color3MT.__eq = function(a, b)
	return type(b) == "table" and a.R == b.R and a.G == b.G and a.B == b.B
end

Color3MT.__tostring = function(c)
	return string.format("Color3(%.3f, %.3f, %.3f)", c.R, c.G, c.B)
end

function Color3.new(r, g, b)
	return newColor3(r or 0, g or 0, b or 0)
end

function Color3.fromRGB(r, g, b)
	return newColor3((r or 0) / 255, (g or 0) / 255, (b or 0) / 255)
end

local CFrame = {}
local CFrameMT = {}

local IDENTITY_ROTATION = { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } }

local function newCFrame(px, py, pz, rotation)
	return setmetatable({ px = px, py = py, pz = pz, rotation = rotation or IDENTITY_ROTATION }, CFrameMT)
end

local function matrixMultiply(a, b)
	local result = {}
	for row = 1, 3 do
		result[row] = {}
		for column = 1, 3 do
			result[row][column] = a[row][1] * b[1][column] + a[row][2] * b[2][column] + a[row][3] * b[3][column]
		end
	end
	return result
end

local function matrixVector(m, x, y, z)
	local rx = m[1][1] * x + m[1][2] * y + m[1][3] * z
	local ry = m[2][1] * x + m[2][2] * y + m[2][3] * z
	local rz = m[3][1] * x + m[3][2] * y + m[3][3] * z
	return rx, ry, rz
end

local function matrixTranspose(m)
	return {
		{ m[1][1], m[2][1], m[3][1] },
		{ m[1][2], m[2][2], m[3][2] },
		{ m[1][3], m[2][3], m[3][3] },
	}
end

local function multiplyCFrames(a, b)
	local x, y, z = matrixVector(a.rotation, b.px, b.py, b.pz)
	return newCFrame(a.px + x, a.py + y, a.pz + z, matrixMultiply(a.rotation, b.rotation))
end

local function inverseCFrame(frame)
	local transposed = matrixTranspose(frame.rotation)
	local x, y, z = matrixVector(transposed, frame.px, frame.py, frame.pz)
	return newCFrame(-x, -y, -z, transposed)
end

CFrameMT.__index = function(self, key)
	if key == "Position" then
		return newVector3(self.px, self.py, self.pz)
	elseif key == "X" then
		return self.px
	elseif key == "Y" then
		return self.py
	elseif key == "Z" then
		return self.pz
	elseif key == "Inverse" then
		return inverseCFrame
	elseif key == "PointToObjectSpace" then
		return function(frame, point)
			local inverse = inverseCFrame(frame)
			local x, y, z = matrixVector(inverse.rotation, point.X, point.Y, point.Z)
			return newVector3(inverse.px + x, inverse.py + y, inverse.pz + z)
		end
	elseif key == "ToObjectSpace" then
		return function(frame, other)
			return multiplyCFrames(inverseCFrame(frame), other)
		end
	end
	return nil
end

CFrameMT.__mul = function(a, b)
	return multiplyCFrames(a, b)
end

CFrameMT.__tostring = function(frame)
	local position = frame.Position
	return string.format("CFrame(%.3f, %.3f, %.3f)", position.X, position.Y, position.Z)
end

function CFrame.new(a, b, c)
	if type(a) == "table" then
		return newCFrame(a.X or a.x or 0, a.Y or a.y or 0, a.Z or a.z or 0)
	end
	return newCFrame(a or 0, b or 0, c or 0)
end

CFrame.identity = newCFrame(0, 0, 0)

-- Euler XYZ rotation, matching CFrame.Angles in Roblox. The prototype only uses yaw rotations,
-- but full multiplication is kept so a curved rail would still move the train correctly.
function CFrame.Angles(rx, ry, rz)
	local cx, sx = math.cos(rx), math.sin(rx)
	local cy, sy = math.cos(ry), math.sin(ry)
	local cz, sz = math.cos(rz), math.sin(rz)
	local rotX = { { 1, 0, 0 }, { 0, cx, -sx }, { 0, sx, cx } }
	local rotY = { { cy, 0, sy }, { 0, 1, 0 }, { -sy, 0, cy } }
	local rotZ = { { cz, -sz, 0 }, { sz, cz, 0 }, { 0, 0, 1 } }
	return newCFrame(0, 0, 0, matrixMultiply(matrixMultiply(rotX, rotY), rotZ))
end

-- ---------------------------------------------------------------------------
-- UI math types (v0 client screens only set properties; tests may read them back)
-- ---------------------------------------------------------------------------

local UDim2 = {}
function UDim2.new(xScale, xOffset, yScale, yOffset)
	return { X = { Scale = xScale or 0, Offset = xOffset or 0 }, Y = { Scale = yScale or 0, Offset = yOffset or 0 } }
end
function UDim2.fromOffset(x, y)
	return { X = { Scale = 0, Offset = x or 0 }, Y = { Scale = 0, Offset = y or 0 } }
end
function UDim2.fromScale(x, y)
	return { X = { Scale = x or 0, Offset = 0 }, Y = { Scale = y or 0, Offset = 0 } }
end

local Vector2 = {}
function Vector2.new(x, y)
	return { X = x or 0, Y = y or 0 }
end

local UDim = {}
function UDim.new(scale, offset)
	return { Scale = scale or 0, Offset = offset or 0 }
end

-- ---------------------------------------------------------------------------
-- Enums
-- ---------------------------------------------------------------------------

-- Enums are cached per type and per item so repeated accesses (Enum.KeyCode.G) compare equal by
-- reference, like in Roblox; tests can compare key codes and input types safely.
local enumCache = {}
local Enum = setmetatable({}, {
	__index = function(_, enumName)
		local cached = enumCache[enumName]
		if cached ~= nil then
			return cached
		end
		local items = {}
		local enumType = setmetatable({}, {
			__index = function(_, itemName)
				local existing = items[itemName]
				if existing ~= nil then
					return existing
				end
				local item = setmetatable({ Name = itemName, EnumType = enumName }, {
					__tostring = function(value)
						return enumName .. "." .. value.Name
					end,
				})
				items[itemName] = item
				return item
			end,
		})
		enumCache[enumName] = enumType
		return enumType
	end,
})

-- ---------------------------------------------------------------------------
-- Instances
-- ---------------------------------------------------------------------------

local CLASS_PARENT = {
	Folder = "Instance",
	Model = "Instance",
	BasePart = "Instance",
	Part = "BasePart",
	MeshPart = "BasePart",
	SpawnLocation = "Part",
	ProximityPrompt = "Instance",
	RemoteEvent = "Instance",
	IntValue = "Instance",
	Player = "Instance",
	DataModel = "Instance",
	ModuleScript = "Instance",
	Script = "Instance",
	LocalScript = "Instance",
	ReplicatedStorage = "Instance",
	ServerScriptService = "Instance",
	RunService = "Instance",
	Players = "Instance",
	Workspace = "Instance",
	PlayerGui = "Instance",
	ScreenGui = "Instance",
	Frame = "Instance",
	TextLabel = "Instance",
	TextButton = "Instance",
	UICorner = "Instance",
	UIStroke = "Instance",
	UIScale = "Instance",
	UIPadding = "Instance",
	UIListLayout = "Instance",
	UIGridLayout = "Instance",
	ImageLabel = "Instance",
	ScrollingFrame = "Instance",
	SelectionGroup = "Instance",
	ParticleEmitter = "Instance",
	Sound = "Instance",
	SoundService = "Instance",
	UserInputService = "Instance",
}

local PART_CLASSES = { BasePart = true, Part = true, MeshPart = true, SpawnLocation = true }

local EVENTS_BY_CLASS = {
	ProximityPrompt = { "Triggered" },
	RemoteEvent = { "OnServerEvent", "OnClientEvent" },
	Players = { "PlayerAdded", "PlayerRemoving" },
	RunService = { "Heartbeat", "RenderStepped" },
	TextButton = { "Activated", "MouseButton1Click" },
	UserInputService = { "InputBegan", "InputEnded", "InputChanged" },
}

local function classIsA(className, ancestor)
	local current = className
	while current ~= nil do
		if current == ancestor then
			return true
		end
		current = CLASS_PARENT[current]
	end
	return false
end

local function getProps(instance)
	return rawget(instance, "_props")
end

local function getChildren(instance)
	return rawget(instance, "_children")
end

local function findChild(instance, name)
	for _, child in getChildren(instance) do
		if getProps(child).Name == name then
			return child
		end
	end
	return nil
end

local function collectDescendants(instance, out)
	for _, child in getChildren(instance) do
		table.insert(out, child)
		collectDescendants(child, out)
	end
end

local function collectDescendantsList(instance)
	local out = {}
	collectDescendants(instance, out)
	return out
end

local function setParent(instance, parent)
	local oldParent = rawget(instance, "_parent")
	if oldParent == parent then
		return
	end
	if oldParent ~= nil then
		local siblings = getChildren(oldParent)
		local index = table.find(siblings, instance)
		if index ~= nil then
			table.remove(siblings, index)
		end
	end
	rawset(instance, "_parent", parent)
	if parent ~= nil then
		table.insert(getChildren(parent), instance)
	end
end

local function destroyInstance(instance)
	local children = table.clone(getChildren(instance))
	for _, child in children do
		destroyInstance(child)
	end
	setParent(instance, nil)
	rawset(instance, "_destroyed", true)
end

local function findNamedPart(instance, partName)
	for _, child in getChildren(instance) do
		local props = getProps(child)
		if props.Name == partName and classIsA(rawget(child, "_className"), "BasePart") then
			return child
		end
		local nested = findNamedPart(child, partName)
		if nested ~= nil then
			return nested
		end
	end
	return nil
end

local function findFirstPart(instance)
	for _, child in getChildren(instance) do
		if classIsA(rawget(child, "_className"), "BasePart") then
			return child
		end
		local nested = findFirstPart(child)
		if nested ~= nil then
			return nested
		end
	end
	return nil
end

local function modelPivot(model)
	local root = findNamedPart(model, "HumanoidRootPart") or findFirstPart(model)
	if root == nil then
		return CFrame.identity
	end
	return getProps(root).CFrame or CFrame.identity
end

local function pivotModel(model, target)
	local delta = multiplyCFrames(target, inverseCFrame(modelPivot(model)))
	for _, descendant in collectDescendantsList(model) do
		if classIsA(rawget(descendant, "_className"), "BasePart") then
			local props = getProps(descendant)
			props.CFrame = multiplyCFrames(delta, props.CFrame or CFrame.identity)
		end
	end
end

local InstanceMethods = {}

function InstanceMethods.FindFirstChild(self, name)
	return findChild(self, name)
end

function InstanceMethods.WaitForChild(self, name)
	local child = findChild(self, name)
	if child == nil then
		error("fake engine: " .. tostring(getProps(self).Name) .. " has no child " .. tostring(name), 2)
	end
	return child
end

function InstanceMethods.FindFirstChildOfClass(self, className)
	for _, child in getChildren(self) do
		if rawget(child, "_className") == className then
			return child
		end
	end
	return nil
end

function InstanceMethods.GetChildren(self)
	return table.clone(getChildren(self))
end

function InstanceMethods.GetDescendants(self)
	return collectDescendantsList(self)
end

function InstanceMethods.IsA(self, className)
	return classIsA(rawget(self, "_className"), className)
end

function InstanceMethods.Destroy(self)
	destroyInstance(self)
end

-- Deep copy used by the voxel template loader (MeshPart templates are cloned into the world).
function InstanceMethods.Clone(self)
	local host = rawget(self, "_host")
	local clone = host:newInstance(rawget(self, "_className"))
	local cloneProps = getProps(clone)
	for key, value in getProps(self) do
		cloneProps[key] = value
	end
	local cloneAttributes = rawget(clone, "_attributes")
	for key, value in rawget(self, "_attributes") do
		cloneAttributes[key] = value
	end
	for _, child in getChildren(self) do
		local childClone = child:Clone()
		childClone.Parent = clone
	end
	return clone
end

function InstanceMethods.SetAttribute(self, name, value)
	rawget(self, "_attributes")[name] = value
end

function InstanceMethods.GetAttribute(self, name)
	return rawget(self, "_attributes")[name]
end

function InstanceMethods.GetAttributes(self)
	return table.clone(rawget(self, "_attributes"))
end

local CLASS_METHODS = {
	Players = {
		GetPlayers = function(self)
			local host = rawget(self, "_host")
			return table.clone(host.players)
		end,
	},
	RunService = {
		IsStudio = function(_self)
			return false
		end,
	},
	RemoteEvent = {
		FireClient = function(self, player, ...)
			local host = rawget(self, "_host")
			host:recordNotification(self, player, ...)
			local localPlayer = host.playersService.LocalPlayer
			if localPlayer == nil or localPlayer == player then
				local events = rawget(self, "_events")
				local signal = if events ~= nil then events.OnClientEvent else nil
				if signal ~= nil then
					signal:Fire(...)
				end
			end
		end,
		FireServer = function(self, ...)
			local host = rawget(self, "_host")
			local player = host.playersService.LocalPlayer or host.players[1]
			local events = rawget(self, "_events")
			local signal = if events ~= nil then events.OnServerEvent else nil
			if signal ~= nil then
				signal:Fire(player, ...)
			end
		end,
	},
	Sound = {
		Play = function(self)
			rawget(self, "_props").Played = true
			rawget(self, "_props").IsPlaying = true
		end,
		Stop = function(self)
			rawget(self, "_props").IsPlaying = false
		end,
	},
	DataModel = {
		GetService = function(self, name)
			local host = rawget(self, "_host")
			return host:getService(name)
		end,
		BindToClose = function(self, callback)
			local host = rawget(self, "_host")
			return host:bindToClose(callback)
		end,
	},
	Model = {
		PivotTo = function(self, target)
			pivotModel(self, target)
		end,
		GetPivot = function(self)
			return modelPivot(self)
		end,
	},
}

local InstanceMT = {}

InstanceMT.__index = function(self, key)
	local className = rawget(self, "_className")
	local classMethods = CLASS_METHODS[className]
	if classMethods ~= nil then
		local classMethod = classMethods[key]
		if classMethod ~= nil then
			return classMethod
		end
	end
	local method = InstanceMethods[key]
	if method ~= nil then
		return method
	end
	local events = rawget(self, "_events")
	if events ~= nil then
		local event = events[key]
		if event ~= nil then
			return event
		end
	end
	if key == "Parent" then
		return rawget(self, "_parent")
	elseif key == "ClassName" then
		return className
	end
	local props = getProps(self)
	local value = props[key]
	if value ~= nil then
		return value
	end
	if key == "Position" and PART_CLASSES[className] then
		local cframe = props.CFrame
		return if cframe ~= nil then cframe.Position else Vector3.zero
	elseif key == "Enabled" and className == "ProximityPrompt" then
		return true
	elseif key == "Value" and className == "IntValue" then
		return 0
	end
	return findChild(self, key)
end

InstanceMT.__newindex = function(self, key, value)
	if key == "Parent" then
		setParent(self, value)
		return
	end
	if key == "Position" and PART_CLASSES[rawget(self, "_className")] then
		local props = getProps(self)
		local oldFrame = props.CFrame or CFrame.identity
		props.CFrame = newCFrame(value.X, value.Y, value.Z, oldFrame.rotation)
		return
	end
	getProps(self)[key] = value
end

InstanceMT.__tostring = function(self)
	return string.format("%s (%s)", tostring(getProps(self).Name), tostring(rawget(self, "_className")))
end

-- ---------------------------------------------------------------------------
-- Host: services, players, clock and captures
-- ---------------------------------------------------------------------------

local Host = {}
Host.__index = Host

function Host.new()
	local self = setmetatable({
		clock = 0,
		logs = {},
		notifications = {},
		clientEvents = {},
		players = {},
		services = {},
		nextUserId = 1000,
		scheduled = {},
		scheduleSeq = 0,
		latency = 0,
		invites = 0,
		lastInvitedPlayer = nil,
		purchases = 0,
		lastPurchasedPlayer = nil,
		lastProductId = nil,
		purchaseFails = false,
		guiInsetTop = 0,
		bindToCloseCallbacks = {},
		signals = {},
	}, Host)
	self.Vector3 = Vector3
	self.CFrame = CFrame
	self.Color3 = Color3
	self.Enum = Enum
	self.InstanceClass = {
		new = function(className, parent)
			return self:newInstance(className, parent)
		end,
	}

	self.game = self:newInstance("DataModel")
	self.game.Name = "game"
	self.game.PlaceId = 0
	self.game.JobId = "headless"

	self.workspace = self:newInstance("Workspace")
	self.workspace.Name = "Workspace"
	self.workspace.Parent = self.game

	self.replicatedStorage = self:newInstance("ReplicatedStorage")
	self.replicatedStorage.Name = "ReplicatedStorage"
	self.replicatedStorage.Parent = self.game

	self.serverScriptService = self:newInstance("ServerScriptService")
	self.serverScriptService.Name = "ServerScriptService"
	self.serverScriptService.Parent = self.game

	self.playersService = self:newInstance("Players")
	self.playersService.Name = "Players"
	self.playersService.Parent = self.game

	self.runService = self:newInstance("RunService")
	self.runService.Name = "RunService"
	self.runService.Parent = self.game

	self.soundService = self:newInstance("SoundService")
	self.soundService.Name = "SoundService"
	self.soundService.Parent = self.game

	self.socialService = {
		PromptGameInvite = function(_self, player)
			self.invites += 1
			self.lastInvitedPlayer = player
			return true
		end,
	}
	self.userInputService = self:newInstance("UserInputService")
	self.userInputService.Name = "UserInputService"
	self.userInputService.Parent = self.game
	self.guiService = {
		SelectedObject = nil,
		GetGuiInset = function()
			return Vector2.new(0, self.guiInsetTop or 0), Vector2.new(0, 0)
		end,
	}
	self.marketplaceService = {
		PromptProductPurchase = function(_self, player, productId)
			if self.purchaseFails then
				error("purchase unavailable")
			end
			self.purchases += 1
			self.lastPurchasedPlayer = player
			self.lastProductId = productId
			return true
		end,
	}
	self.services = {
		ReplicatedStorage = self.replicatedStorage,
		ServerScriptService = self.serverScriptService,
		Workspace = self.workspace,
		Players = self.playersService,
		RunService = self.runService,
		SoundService = self.soundService,
		SocialService = self.socialService,
		UserInputService = self.userInputService,
		GuiService = self.guiService,
		MarketplaceService = self.marketplaceService,
	}
	self.heartbeat = self.runService.Heartbeat
	self.renderStepped = self.runService.RenderStepped
	self.resources = nil
	return self
end

function Host:newInstance(className, parent)
	if CLASS_PARENT[className] == nil then
		error("fake engine: unsupported class " .. tostring(className), 2)
	end
	local props = {}
	if className == "IntValue" then
		props.Value = 0
	elseif className == "ProximityPrompt" or className == "ScreenGui" then
		props.Enabled = true
	elseif className == "Frame" or className == "TextLabel" or className == "TextButton" then
		props.Visible = true
		if className ~= "Frame" then
			props.Text = ""
		end
	elseif className == "UIScale" then
		props.Scale = 1
	elseif className == "ImageLabel" then
		props.Visible = true
		props.Image = ""
	end
	local events = {}
	local eventNames = EVENTS_BY_CLASS[className]
	if eventNames ~= nil then
		for _, eventName in eventNames do
			local signal = Signal.new()
			events[eventName] = signal
			table.insert(self.signals, { signal = signal, owner = className, name = eventName })
		end
	end
	local instance = setmetatable({
		_host = self,
		_className = className,
		_props = props,
		_attributes = {},
		_children = {},
		_parent = nil,
		_events = events,
	}, InstanceMT)
	if parent ~= nil then
		instance.Parent = parent
	end
	return instance
end

function Host:getService(name)
	local service = self.services[name]
	if service == nil then
		error("fake engine: unsupported service " .. tostring(name), 2)
	end
	return service
end

function Host:capture(source, ...)
	local args = table.pack(...)
	local parts = {}
	for index = 1, args.n do
		table.insert(parts, tostring(args[index]))
	end
	table.insert(self.logs, { source = source, text = table.concat(parts, " ") })
end

function Host:recordNotification(event, player, ...)
	local payload = ...
	local eventName = getProps(event).Name
	table.insert(self.clientEvents, { event = eventName, player = player, payload = payload })
	if eventName ~= "Notify" then
		return
	end
	local list = self.notifications[player]
	if list == nil then
		list = {}
		self.notifications[player] = list
	end
	table.insert(list, {
		event = eventName,
		payload = payload,
	})
end

function Host:addPlayer(name)
	local player = self:newInstance("Player")
	player.Name = name
	self.nextUserId += 1
	player.UserId = self.nextUserId
	player.Parent = self.playersService

	local character = self:newInstance("Model")
	character.Name = name

	local root = self:newInstance("Part")
	root.Name = "HumanoidRootPart"
	root.Anchored = false
	root.CanCollide = false
	root.Size = Vector3.new(2, 2, 1)
	-- Above the SpawnLocation (10, 4.5, -20): about 14.2 studs from the departure board.
	root.CFrame = CFrame.new(10, 8, -20)
	root.Parent = character
	character.Parent = self.workspace
	player.Character = character

	local playerGui = self:newInstance("PlayerGui")
	playerGui.Name = "PlayerGui"
	playerGui.Parent = player

	table.insert(self.players, player)
	self.playersService.PlayerAdded:Fire(player)
	return player
end

function Host:removePlayer(player)
	self.playersService.PlayerRemoving:Fire(player)
	local index = table.find(self.players, player)
	if index ~= nil then
		table.remove(self.players, index)
	end
	local character = player.Character
	if character ~= nil then
		character:Destroy()
	end
	player:Destroy()
end

function Host:wait(seconds)
	self.clock += seconds
end

-- Roblox game:BindToClose lifecycle: callbacks run once when the server shuts down.
function Host:bindToClose(callback)
	if type(callback) ~= "function" then
		error("BindToClose expects a function", 2)
	end
	table.insert(self.bindToCloseCallbacks, callback)
	return { Connected = true, Disconnect = function() end }
end

function Host:fireBindToClose()
	local snapshot = table.clone(self.bindToCloseCallbacks)
	table.clear(self.bindToCloseCallbacks)
	local errors = 0
	for _, callback in snapshot do
		local ok, err = pcall(callback)
		if not ok then
			errors += 1
			self:capture("warn", "BindToClose callback failed: " .. tostring(err))
		end
	end
	return { callbacks = #snapshot, errors = errors }
end

-- Number of live event connections across every FakeRoblox signal; used to detect leaks.
function Host:connectionCount()
	local total = 0
	for _, entry in self.signals do
		total += entry.signal:ListenerCount()
	end
	return total
end

function Host:connectionReport()
	local report: { [string]: number } = {}
	for _, entry in self.signals do
		local count = entry.signal:ListenerCount()
		if count > 0 then
			local key = entry.owner .. "." .. entry.name
			report[key] = (report[key] or 0) + count
		end
	end
	return report
end

function Host:setLatency(seconds)
	local safe = tonumber(seconds) or 0
	self.latency = math.max(0, safe)
end

function Host:after(delay, callback)
	self.scheduleSeq += 1
	table.insert(self.scheduled, {
		at = self.clock + math.max(0, tonumber(delay) or 0),
		seq = self.scheduleSeq,
		fn = callback,
	})
end

-- Simulates a client remote call: when latency is configured the delivery is queued on the
-- host clock so tests can step through delayed delivery and out-of-order arrivals.
function Host:fireRemote(player, eventName, ...)
	local remotes = self.replicatedStorage:FindFirstChild("Remotes")
	local event = if remotes ~= nil then remotes:FindFirstChild(eventName) else nil
	if event == nil then
		error("fake engine: unknown remote " .. tostring(eventName), 2)
	end
	local args = table.pack(...)
	local function deliver()
		local events = rawget(event, "_events")
		local signal = if events ~= nil then events.OnServerEvent else nil
		if signal ~= nil then
			signal:Fire(player, table.unpack(args, 1, args.n))
		end
	end
	if self.latency > 0 then
		self:after(self.latency, function()
			pcall(deliver)
		end)
	else
		deliver()
	end
end

-- Simulates a keyboard or gamepad button press on UserInputService.InputBegan.
function Host:pressKey(keyName, gameProcessed)
	local keyCode = Enum.KeyCode[keyName]
	self.userInputService.InputBegan:Fire({
		KeyCode = keyCode,
		UserInputType = if string.sub(tostring(keyName), 1, 6) == "Button"
			then Enum.UserInputType.Gamepad1
			else Enum.UserInputType.Keyboard,
	}, gameProcessed == true)
end

function Host:step(dt)
	self.clock += dt
	while true do
		local bestIndex = nil
		local best = nil
		for index, item in self.scheduled do
			if
				item.at <= self.clock
				and (best == nil or item.at < best.at or (item.at == best.at and item.seq < best.seq))
			then
				bestIndex = index
				best = item
			end
		end
		if bestIndex == nil or best == nil then
			break
		end
		table.remove(self.scheduled, bestIndex)
		local ok, err = pcall(best.fn)
		if not ok then
			self:capture("warn", "scheduled remote failed: " .. tostring(err))
		end
	end
	self.heartbeat:Fire(dt)
	self.renderStepped:Fire(dt)
end

function Host:moduleEnvironment(scriptInstance, loader)
	local host = self
	local environment = {
		script = scriptInstance,
		require = function(target)
			return loader:require(target)
		end,
		game = self.game,
		workspace = self.workspace,
		Instance = self.InstanceClass,
		CFrame = CFrame,
		Vector3 = Vector3,
		Color3 = Color3,
		UDim2 = UDim2,
		Vector2 = Vector2,
		UDim = UDim,
		Enum = Enum,
		os = {
			clock = function()
				return host.clock
			end,
			time = function()
				return 1700006400 + math.floor(host.clock)
			end,
		},
		print = function(...)
			host:capture("print", ...)
		end,
		warn = function(...)
			host:capture("warn", ...)
		end,
	}
	-- Lune global environment: math, string, table, pcall, etc. stay available to game modules.
	return setmetatable(environment, { __index = getfenv(0) })
end

function FakeRoblox.new()
	return Host.new()
end

return FakeRoblox
