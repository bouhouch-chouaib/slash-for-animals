--!strict
-- Tests des classements (Shared/LeaderboardMath, Config/Leaderboards) : les grands nombres survivent à l'enregistrement,
-- un joueur présent n'apparaît qu'une fois, les textes existent. Module pur, dépendances injectées.

local LeaderboardTest = {}

function LeaderboardTest.run(deps: any): { passed: number, failed: number }
	local passed, failed = 0, 0
	local function check(condition: boolean, label: string)
		if condition then
			passed += 1
		else
			failed += 1
			deps.log(`ÉCHEC : {label}`)
		end
	end
	local Math, cfg = deps.LeaderboardMath, deps.Leaderboards

	-- Aller-retour : même affichage, entier rangeable dans un OrderedDataStore, ordre gardé
	local before = -1
	for _, value in { 0, 1, 2, 15, 999, 1000, 5000, 12_345, 999_999, 1.5e6, 2.5e9, 7.77e15, 1.43e29, 9.99e60, 1e300 } do
		local stored = Math.encode(value)
		local back = Math.decode(stored)
		check(stored == math.floor(stored) and stored < 2 ^ 53, `{value} : entier exact`)
		check(stored > before, `{value} : ordre gardé`)
		check(
			deps.NumberFormat.abbreviate(back) == deps.NumberFormat.abbreviate(value),
			`{value} : relu {back}, affichage différent`
		)
		before = stored
	end

	-- Fusion : la valeur fraîche du joueur présent remplace l'ancienne, les zéros ne sont pas classés
	local all = Math.merge({
		{ UserId = 1, Value = 500 },
		{ UserId = 2, Value = 300 },
		{ UserId = 3, Value = 100 },
	}, { { UserId = 3, Value = 400 }, { UserId = 4, Value = 0 }, { UserId = 5, Value = 300 } })
	local order = {}
	for _, entry in all do
		table.insert(order, entry.UserId)
	end
	check(table.concat(order, ",") == "1,3,2,5", `ordre du classement : {table.concat(order, ",")}`)
	check(Math.place(all, 3, 100).Rank == 2 and Math.place(all, 3, 100).Value == 400, "place du joueur présent")
	check(
		Math.place(all, 5, 3).Rank == nil and Math.place(all, 5, 3).Value == 300,
		"au-delà des places lues : pas de rang"
	)
	check(Math.place(all, 4, 100).Rank == nil, "rien gagné : pas de rang")

	-- Réglages
	check(#cfg.List == deps.World.Hub.Leaderboards.Count, "un panneau construit par classement")
	local stores = {}
	for _, board in cfg.List do
		check(not stores[board.Store], `{board.Id} : store à part`)
		stores[board.Store] = true
		for _, key in { board.Title, board.Detail } do
			check(deps.En[key] ~= nil and deps.Fr[key] ~= nil, `texte {key}`)
		end
	end
	check(cfg.Ranked >= cfg.Shown and cfg.Ranked <= 100, "places lues : une page de DataStore")

	deps.log(`[Classements] {passed} réussis, {failed} échoués`)
	return { passed = passed, failed = failed }
end

return LeaderboardTest
