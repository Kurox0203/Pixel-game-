--!strict
-- Remote guard (final): owns the ReplicatedStorage.Remotes folder, validates and rate-limits
-- client events (8 calls/s per player and event, max 6 args, bounded strings/tables), catches
-- handler errors and sends throttled server notifications. Server-side module.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

export type Notification = { text: string, kind: string? }

export type Handler = (player: Player, ...any) -> ()

export type Guard = {
	folder: Folder,
	events: { [string]: RemoteEvent },
	createEvent: (self: Guard, name: string, handler: Handler?) -> RemoteEvent,
	bind: (self: Guard, event: RemoteEvent, handler: Handler) -> RBXScriptConnection,
	notify: (self: Guard, player: Player, payload: Notification) -> (),
	destroy: (self: Guard) -> (),
}

local RemoteGuard = {}

local MAX_CALLS_PER_SECOND = 8
local NOTIFY_COOLDOWN_SECONDS = 0.2
local MAX_ARGS = 6
local MAX_STRING_LENGTH = 200
local MAX_TABLE_KEYS = 16
local MAX_TABLE_DEPTH = 2

RemoteGuard.MAX_CALLS_PER_SECOND = MAX_CALLS_PER_SECOND
RemoteGuard.MAX_ARGS = MAX_ARGS
RemoteGuard.MAX_STRING_LENGTH = MAX_STRING_LENGTH
RemoteGuard.MAX_TABLE_KEYS = MAX_TABLE_KEYS
RemoteGuard.MAX_TABLE_DEPTH = MAX_TABLE_DEPTH

local function isValidValue(value: any, depth: number): boolean
	local valueType = type(value)
	if valueType == "nil" or valueType == "boolean" then
		return true
	elseif valueType == "number" then
		return value == value and value ~= math.huge and value ~= -math.huge
	elseif valueType == "string" then
		return #value <= MAX_STRING_LENGTH
	elseif valueType == "table" then
		if depth >= MAX_TABLE_DEPTH then
			return false
		end
		local count = 0
		for key, item in value do
			count += 1
			if count > MAX_TABLE_KEYS then
				return false
			end
			local keyType = type(key)
			if keyType ~= "string" and keyType ~= "number" then
				return false
			end
			if keyType == "string" and #key > MAX_STRING_LENGTH then
				return false
			end
			if not isValidValue(item, depth + 1) then
				return false
			end
		end
		return true
	end
	return false
end

-- Validates every client payload argument. Exported for tests.
function RemoteGuard.isValidPayload(...: any): boolean
	if select("#", ...) > MAX_ARGS then
		return false
	end
	for index = 1, select("#", ...) do
		local value = select(index, ...)
		if not isValidValue(value, 0) then
			return false
		end
	end
	return true
end

RemoteGuard.validateArgs = RemoteGuard.isValidPayload

local function createRemote(folder: Folder, name: string): RemoteEvent
	local existing = folder:FindFirstChild(name)
	if existing ~= nil then
		existing:Destroy()
	end
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = folder
	return event
end

function RemoteGuard.new(): Guard
	local existing = ReplicatedStorage:FindFirstChild("Remotes")
	if existing ~= nil then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	folder.Parent = ReplicatedStorage

	local notifyEvent = createRemote(folder, "Notify")
	local connections: { RBXScriptConnection } = {}
	local cleaners: { (Player) -> () } = {}
	local lastNotifyAt: { [Player]: number } = {}
	local lastNotifyText: { [Player]: string } = {}
	local api: Guard

	local function notify(player: Player, payload: Notification)
		local now = os.clock()
		local previous = lastNotifyAt[player]
		-- Throttle repeated identical messages (error spam) but let distinct state changes
		-- (boarding, quest, departure) through in the same tick.
		if previous ~= nil and now - previous < NOTIFY_COOLDOWN_SECONDS and lastNotifyText[player] == payload.text then
			return
		end
		lastNotifyAt[player] = now
		lastNotifyText[player] = payload.text
		notifyEvent:FireClient(player, payload)
	end

	local function releasePlayer(player: Player)
		lastNotifyAt[player] = nil
		lastNotifyText[player] = nil
		for _, clean in cleaners do
			clean(player)
		end
	end

	table.insert(connections, Players.PlayerRemoving:Connect(releasePlayer))

	api = {
		folder = folder,
		events = { Notify = notifyEvent },

		createEvent = function(_self: Guard, name: string, handler: Handler?): RemoteEvent
			local event = createRemote(folder, name)
			api.events[name] = event
			if handler ~= nil then
				api:bind(event, handler)
			end
			return event
		end,

		bind = function(_self: Guard, event: RemoteEvent, handler: Handler): RBXScriptConnection
			local buckets: { [Player]: { windowStart: number, count: number } } = {}
			table.insert(cleaners, function(player: Player)
				buckets[player] = nil
			end)
			local connection = event.OnServerEvent:Connect(function(player: Player, ...: any)
				local now = os.clock()
				local bucket = buckets[player]
				if bucket == nil or now - bucket.windowStart >= 1 then
					bucket = { windowStart = now, count = 0 }
					buckets[player] = bucket
				end
				bucket.count += 1
				if bucket.count > MAX_CALLS_PER_SECOND then
					if bucket.count == MAX_CALLS_PER_SECOND + 1 then
						notify(player, { text = "Trop de requêtes, patientez un instant.", kind = "warn" })
					end
					return
				end
				if not RemoteGuard.isValidPayload(...) then
					notify(player, { text = "Requête invalide.", kind = "warn" })
					return
				end
				local args = table.pack(...)
				local ok, err = pcall(function()
					handler(player, table.unpack(args, 1, args.n))
				end)
				if not ok then
					warn(
						string.format(
							"[RemoteGuard] %s handler failed for %s: %s",
							event.Name,
							player.Name,
							tostring(err)
						)
					)
				end
			end)
			table.insert(connections, connection)
			return connection
		end,

		notify = function(_self: Guard, player: Player, payload: Notification)
			notify(player, payload)
		end,

		destroy = function(_self: Guard)
			for _, connection in connections do
				connection:Disconnect()
			end
			table.clear(connections)
			table.clear(cleaners)
			table.clear(lastNotifyAt)
			if folder.Parent ~= nil then
				folder:Destroy()
			end
		end,
	}

	return api
end

return RemoteGuard
