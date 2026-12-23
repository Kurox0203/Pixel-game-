--!strict
-- Lightweight event signal. Pure Luau: no Roblox APIs, so it is testable under Lune.

export type Callback = (any) -> ()

export type Connection = {
	Connected: boolean,
	Disconnect: (self: Connection) -> (),
}

type Listener = {
	callback: (any) -> (),
	once: boolean,
	connection: Connection,
}

export type Signal = {
	Connect: (self: Signal, callback: (any) -> ()) -> Connection,
	Once: (self: Signal, callback: (any) -> ()) -> Connection,
	Fire: (self: Signal, ...any) -> (),
	DisconnectAll: (self: Signal) -> (),
	ListenerCount: (self: Signal) -> number,
}

local Signal = {}

function Signal.new(): Signal
	local listeners: { Listener } = {}

	local api: Signal = {
		Connect = function(_self: Signal, callback: (any) -> ()): Connection
			assert(type(callback) == "function", "Signal: callback must be a function")
			local listener: Listener
			local connection: Connection = {
				Connected = true,
				Disconnect = function(self: Connection)
					if not self.Connected then
						return
					end
					self.Connected = false
					listener.connection.Connected = false
					local index = table.find(listeners, listener)
					if index ~= nil then
						table.remove(listeners, index)
					end
				end,
			}
			listener = {
				callback = callback,
				once = false,
				connection = connection,
			}
			table.insert(listeners, listener)
			return connection
		end,

		Once = function(self: Signal, callback: (any) -> ()): Connection
			local connection = self:Connect(callback)
			for _, listener in listeners do
				if listener.connection == connection then
					listener.once = true
					break
				end
			end
			return connection
		end,

		Fire = function(_self: Signal, ...: any)
			-- Snapshot so listeners can disconnect or connect safely during dispatch.
			local snapshot = table.clone(listeners)
			for _, listener in snapshot do
				if not listener.connection.Connected then
					continue
				end
				if listener.once then
					listener.connection:Disconnect()
				end
				(listener.callback :: any)(...)
			end
		end,

		DisconnectAll = function(_self: Signal)
			local snapshot = table.clone(listeners)
			for _, listener in snapshot do
				listener.connection:Disconnect()
			end
		end,

		ListenerCount = function(_self: Signal): number
			return #listeners
		end,
	}

	return api
end

return Signal
