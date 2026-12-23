--!strict
-- Badges Roblox (Config/Badges, Shared/BadgeMath) : liste complète, et chacun donné au bon moment.
-- Lancé hors de Studio : lune run tests/run-tests

local BadgeTest = {}

function BadgeTest.run(deps: any): { passed: number, failed: number }
	local list, earned = deps.Badges.List, deps.BadgeMath.earned
	local passed, failed = 0, 0
	local function check(ok: boolean, label: string)
		if ok then
			passed += 1
		else
			failed += 1
			deps.log(`  ÉCHEC BadgeTest : {label}`)
		end
	end

	local ids, assets = {}, {}
	for _, badge in list do
		check(ids[badge.Id] == nil, `{badge.Id} : unique`)
		ids[badge.Id] = true
		check(badge.Asset == 0 or assets[badge.Asset] == nil, `{badge.Id} : numéro à lui`)
		assets[badge.Asset] = true
		check(
			badge.Before ~= nil or badge.Caught ~= nil or badge.Mutation ~= nil or badge.Gift ~= nil,
			`{badge.Id} : au moins une condition, sinon tout le monde l'a`
		)
		check(badge.Mutation == nil or deps.Rolls.MutationById[badge.Mutation] ~= nil, `{badge.Id} : mutation connue`)
	end

	local function names(now: number, caught: number, mutation: string?, gift: string?): string
		local got = {}
		for _, badge in earned(list, { Now = now, Caught = caught, Mutation = mutation, Gift = gift }) do
			table.insert(got, badge.Id)
		end
		return table.concat(got, ",")
	end
	local limit = 0
	for _, badge in list do
		limit = if badge.Id == "OG" then badge.Before else limit
	end
	check(os.date("!%Y-%m-%d", limit) == "2027-02-01", "OG : jusqu'au 31 janvier 2027 compris")
	check(names(limit - 1, 0) == "OG", "nouveau joueur avant la date : OG seul")
	check(names(limit, 0) == "", "après la date : rien à l'arrivée")
	check(names(limit, 1) == "FirstSlash", "première prise")
	check(names(limit, 5, "Rainbow") == "FirstSlash", "un Arc-en-ciel ne suffit pas")
	check(names(limit, 5, "Diamond") == "FirstSlash,PureDiamond", "prise Diamant")
	check(names(limit, 0, nil, "Christmas") == "OGChristmas", "cadeau de Noël ouvert")

	deps.log(`BadgeTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return BadgeTest
