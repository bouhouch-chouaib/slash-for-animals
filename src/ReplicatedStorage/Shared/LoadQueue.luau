--!strict
-- File d'attente par priorité pour les chargements (Shared/Preloader). Module pur, sans require.

export type Ticket = {
	Order: number, -- 1 = le plus pressé
	Serial: number, -- à priorité égale, le premier demandé passe d'abord
	Items: { any },
	Next: number, -- premier élément pas encore parti
	Running: number, -- lots partis et pas finis
	Done: boolean,
}

export type Queue = {
	Add: (self: Queue, order: number, items: { any }) -> Ticket,
	Promote: (self: Queue, ticket: Ticket, order: number) -> (), -- plus pressé que prévu (jamais l'inverse)
	Peek: (self: Queue) -> number?, -- priorité du prochain lot
	Take: (self: Queue, most: number) -> (Ticket?, { any }),
	Finish: (self: Queue, ticket: Ticket) -> (), -- un lot de ce ticket est chargé
}

local LoadQueue = {}

function LoadQueue.new(): Queue
	local waiting: { Ticket } = {}
	local serial = 0
	local queue = {} :: Queue

	local function first(): (Ticket?, number)
		local best: Ticket? = nil
		local at = 0
		for index, ticket in waiting do
			if
				not best
				or ticket.Order < best.Order
				or (ticket.Order == best.Order and ticket.Serial < best.Serial)
			then
				best, at = ticket, index
			end
		end
		return best, at
	end

	function queue:Add(order: number, items: { any }): Ticket
		serial += 1
		local ticket: Ticket =
			{ Order = order, Serial = serial, Items = items, Next = 1, Running = 0, Done = #items == 0 }
		if not ticket.Done then
			table.insert(waiting, ticket)
		end
		return ticket
	end

	function queue:Promote(ticket: Ticket, order: number)
		ticket.Order = math.min(ticket.Order, order)
	end

	function queue:Peek(): number?
		local ticket = first()
		return if ticket then ticket.Order else nil
	end

	function queue:Take(most: number): (Ticket?, { any })
		local ticket, at = first()
		if not ticket then
			return nil, {}
		end
		local last = math.min(ticket.Next + most - 1, #ticket.Items)
		local batch = table.move(ticket.Items, ticket.Next, last, 1, {})
		ticket.Next = last + 1
		ticket.Running += 1
		if ticket.Next > #ticket.Items then
			table.remove(waiting, at)
		end
		return ticket, batch
	end

	function queue:Finish(ticket: Ticket)
		ticket.Running -= 1
		ticket.Done = ticket.Running == 0 and ticket.Next > #ticket.Items
	end

	return queue
end

return LoadQueue
