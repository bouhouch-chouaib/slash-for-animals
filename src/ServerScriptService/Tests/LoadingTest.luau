--!strict
-- Test de la file de chargement (Shared/LoadQueue) et de ses réglages (Config/Loading) : le plus pressé passe
-- devant, même demandé après ou déjà dans la file, et rien n'est oublié. Module pur, dépendances injectées.

local LoadingTest = {}

function LoadingTest.run(deps: any): { passed: number, failed: number }
	local passed, failed = 0, 0
	local function check(condition: boolean, label: string)
		if condition then
			passed += 1
		else
			failed += 1
			deps.log(`ÉCHEC : {label}`)
		end
	end
	local LoadQueue, Loading = deps.LoadQueue, deps.Loading

	local queue = LoadQueue.new()
	check(queue:Peek() == nil, "file vide")
	check(queue:Add(1, {}).Done, "une liste vide est déjà chargée")

	local slow = queue:Add(6, { "a", "b", "c" })
	local late = queue:Add(6, { "d" })
	local _, batch = queue:Take(2)
	check(table.concat(batch) == "ab", "un lot garde l'ordre de la liste")
	queue:Finish(slow)
	check(not slow.Done, "pas fini tant qu'il reste des éléments")

	local urgent = queue:Add(1, { "x" })
	check(queue:Peek() == 1, "le plus pressé est devant")
	local ticket
	ticket, batch = queue:Take(2)
	check(ticket == urgent and batch[1] == "x", "il part avant une liste entamée")
	queue:Finish(urgent)
	check(urgent.Done, "chargé")

	queue:Promote(late, 2)
	ticket, batch = queue:Take(2)
	check(ticket == late and batch[1] == "d", "une demande avancée double les autres")
	queue:Promote(slow, 9)
	check(slow.Order == 6, "une demande ne recule jamais")
	ticket, batch = queue:Take(2)
	check(ticket == slow and table.concat(batch) == "c", "le reste de la liste part à son tour")
	check(queue:Peek() == nil, "tout est parti")
	queue:Finish(late)
	queue:Finish(slow)
	check(slow.Done and late.Done, "tout est chargé")

	local order = Loading.Order
	for name, rank in order do
		check(
			(rank <= Loading.FirstOrders) == (name == "Lobby" or name == "Screen"),
			`{name} : le lobby et l'interface partent seuls`
		)
		check(
			(Loading.QueueLimit[rank] == nil) == (rank <= order.Lane),
			`{name} : laisse passer ce qui s'affiche ou non`
		)
	end
	check(order.Lane < order.Ahead and order.Ahead < order.Rest, "les animaux proches avant les lointains")

	deps.log(`Chargement : {passed} vérifications OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return LoadingTest
