--!strict
-- Signal minimal (Connect / Once / Fire / Wait), pour les événements internes serveur ou client.

export type Connection = {
	Connected: boolean,
	Disconnect: (self: Connection) -> (),
}

export type Signal = {
	Connect: (self: Signal, handler: (...any) -> ()) -> Connection,
	Once: (self: Signal, handler: (...any) -> ()) -> Connection,
	Fire: (self: Signal, ...any) -> (),
	Wait: (self: Signal) -> ...any,
	DisconnectAll: (self: Signal) -> (),
}

type Handler = { fn: (...any) -> (), connection: Connection }

local Signal = {}

function Signal.new(): Signal
	local handlers: { Handler } = {}
	local signal = {} :: any

	local function remove(handler: Handler)
		local index = table.find(handlers, handler)
		if index then
			table.remove(handlers, index)
		end
	end

	function signal:Connect(fn: (...any) -> ()): Connection
		local connection = { Connected = true } :: any
		local handler: Handler = { fn = fn, connection = connection }
		connection.Disconnect = function()
			if connection.Connected then
				connection.Connected = false
				remove(handler)
			end
		end
		table.insert(handlers, handler)
		return connection
	end

	function signal:Once(fn: (...any) -> ()): Connection
		local connection: Connection
		connection = self:Connect(function(...)
			connection:Disconnect()
			fn(...)
		end)
		return connection
	end

	function signal:Fire(...: any)
		-- Copie : un handler peut se déconnecter pendant le Fire
		for _, handler in table.clone(handlers) do
			if handler.connection.Connected then
				task.spawn(handler.fn, ...)
			end
		end
	end

	function signal:Wait(): ...any
		local thread = coroutine.running()
		self:Once(function(...)
			task.spawn(thread, ...)
		end)
		return coroutine.yield()
	end

	function signal:DisconnectAll()
		for _, handler in handlers do
			handler.connection.Connected = false
		end
		table.clear(handlers)
	end

	return signal :: Signal
end

return Signal
