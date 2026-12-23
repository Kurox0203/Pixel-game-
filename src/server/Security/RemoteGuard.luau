--!strict
-- Remote guard v0: owns the ReplicatedStorage.Remotes folder, rate-limits client events and
-- sends throttled server notifications. Server-side module.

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
	local lastNotifyAt: { [Player]: number } = {}
	local api: Guard

	local function notify(player: Player, payload: Notification)
		local now = os.clock()
		local previous = lastNotifyAt[player]
		if previous ~= nil and now - previous < NOTIFY_COOLDOWN_SECONDS then
			return
		end
		lastNotifyAt[player] = now
		notifyEvent:FireClient(player, payload)
	end

	local function releasePlayer(player: Player)
		lastNotifyAt[player] = nil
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
			table.clear(lastNotifyAt)
			if folder.Parent ~= nil then
				folder:Destroy()
			end
		end,
	}

	return api
end

return RemoteGuard
