--!strict
-- Boss du Nouvel An (Config/Boss, Shared/BossMath) : horaire, dégâts, zones, et la règle du doc 14 §7 : ce que le joueur
-- a esquivé à l'écran, le serveur l'accepte, même avec beaucoup de retard. Module pur, dépendances injectées.

local BossTest = {}

local FRAME = 1 / 60
local ROUNDS = 1500 -- attaques jouées pour chaque retard

function BossTest.run(deps: any): { passed: number, failed: number }
	local cfg, Math, rng = deps.Boss, deps.BossMath, deps.rng
	local passed, failed = 0, 0
	local function check(ok: boolean, label: string)
		if ok then
			passed += 1
		else
			failed += 1
			deps.log(`  ÉCHEC BossTest : {label}`)
		end
	end
	local function near(a: number, b: number): boolean
		return math.abs(a - b) < 1e-3
	end

	-- Horaire
	local open, at = Math.portal(cfg.OpensAt - 3600, cfg)
	check(not open and at == cfg.OpensAt + cfg.Portal.Offset, "portail : première ouverture à 20 h")
	check(cfg.OpensAt % 3600 == 0 and cfg.EndsAt % 3600 == 0, "dates : heures pleines")
	check((1798758000 - cfg.OpensAt - cfg.Portal.Offset) % cfg.Portal.Period == 0, "portail : ouvre à minuit pile")
	open = Math.portal(cfg.OpensAt - cfg.Portal.Period + cfg.Portal.Offset + 1, cfg)
	check(not open, "portail : fermé avant l'event")
	for index = 0, 3 do
		local slot = cfg.OpensAt + cfg.Portal.Offset + index * cfg.Portal.Period
		check(slot % 3600 // 60 == index * 10, "portail : toutes les 10 minutes, dès l'heure pile")
		check(Math.portal(slot, cfg) == true, "portail : ouvert à l'heure")
		check(Math.portal(slot + cfg.Portal.OpenSeconds - 1, cfg) == true, "portail : encore ouvert à la fin")
		local still, next = Math.portal(slot + cfg.Portal.OpenSeconds, cfg)
		check(not still and next == slot + cfg.Portal.Period, "portail : refermé, puis le suivant")
	end
	local over, never = Math.portal(cfg.EndsAt, cfg)
	check(not over and never == nil, "portail : plus rien après la fin")
	local longest = cfg.Portal.OpenSeconds
		+ cfg.Flow.ReadySeconds
		+ deps.BossWave.longest(cfg)
		+ cfg.Flow.ArriveLead
		+ deps.Scene.Clips.Arrive.Seconds
		+ cfg.Flow.FightSeconds
		+ cfg.Flow.DefeatLead
		+ deps.Scene.Clips.Defeat.Seconds
		+ cfg.Flow.EndSeconds
	check(longest < cfg.Portal.Period, "combat fini avant l'ouverture suivante")
	local final = cfg.EndsAt - cfg.Portal.Period + cfg.Portal.Offset
	check(Math.portal(final, cfg) == true and Math.after(final, cfg) == nil, "portail : la dernière ouverture")
	check(Math.after(final - cfg.Portal.Period, cfg) == final, "portail : l'avant-dernière annonce la dernière")
	check(cfg.ShowsAt <= cfg.OpensAt, "portail : visible au plus tard à l'ouverture")
	-- Forcé (/boss on, secours) : mêmes minutes, sans les dates
	local forced = cfg.OpensAt - 30 * 86400 + cfg.Portal.Offset
	check(Math.portal(forced, cfg) == false and Math.portal(forced, cfg, true) == true, "portail forcé : ouvert")
	local shut, coming = Math.portal(forced - 1, cfg, true)
	check(not shut and coming == forced, "portail forcé : la prochaine heure")
	check(Math.after(final, cfg, true) == final + cfg.Portal.Period, "portail forcé : jamais fini")
	-- Compteur du panneau
	check(Math.bigToday({ Day = 9, Big = 2, Wins = 0, Given = {} }, 9) == 2, "gros œufs du jour")
	check(Math.bigToday({ Day = 8, Big = 3, Wins = 0, Given = {} }, 9) == 0, "gros œufs : remis à zéro le lendemain")
	check(Math.bigToday(nil, 9) == 0, "gros œufs : sauvegarde pas encore là")
	-- On n'entre pas par erreur depuis la ligne de lancement
	check(
		math.abs(cfg.Portal.X) - cfg.Portal.Distance >= deps.World.Lane.Width / 2,
		"portail : hors de la ligne de lancement"
	)

	-- Dégâts et vie
	check(near(Math.damage(1, false, cfg), 10), "première lame : 10")
	local top = Math.damage(#deps.Blades.List, false, cfg)
	check(top > 45 and top < 55, "dernière lame : environ 50")
	check(near(Math.damage(3, true, cfg), Math.damage(3, false, cfg) * 2), "surchauffe : le double")
	check(
		near(Math.healthOf(1, cfg) / Math.damage(1, false, cfg), cfg.Health.HitsPerPlayer),
		"vie : en coups de sa lame"
	)
	local health, full = Math.withoutPart(600, 1000, 400)
	check(near(health, 360) and near(full, 600), "départ d'un joueur : même proportion")
	health, full = Math.withoutPart(5, 10, 10)
	check(health == 0 and full == 0, "départ du dernier joueur")
	-- Les vagues : trajets, charges, et le temps qu'il faut
	local Wave, wave = deps.BossWave, cfg.Wave
	-- Combien de chaque sorte
	local function counted(round: number, players: number): (number, number)
		local small, big = 0, 0
		for _, kind in Wave.order(round, players, cfg) do
			small += if kind == "Small" then 1 else 0
			big += if kind == "Big" then 1 else 0
		end
		return small, big
	end
	for players = 1, 6 do
		local small, big = counted(1, players)
		check(small == 4 * players and big == 0, `vague 1 à {players} : 4 petits par joueur`)
		small, big = counted(2, players)
		check(small == 4 * players and big == math.max(players, 2), `vague 2 à {players} : des costauds en plus`)
		check(Wave.order(2, players, cfg)[1] == "Small", "vague 2 : un petit d'abord")
		check(Wave.together(2, players, cfg) > Wave.together(1, players, cfg), "vague 2 : plus nombreux")
	end
	check(#Wave.order(2, 0, cfg) == #Wave.order(2, 1, cfg), "vague : le dernier joueur parti n'y change rien")
	check(near(Wave.average({ 10, 30 }), 20), "vague : la lame moyenne")
	check(Wave.hits({ { Kind = "Small" }, { Kind = "Big" } }, cfg) == 16, "vague : vie en coups")
	-- Chacun amène les animaux de son biome
	local function castOf(zone: any): any
		return Wave.draw(deps.Animals.forZone(zone.Id), rng, cfg)
	end
	for _, zone in deps.Zones.List do
		local cast, biome = castOf(zone), {} :: { [string]: boolean }
		for _, species in deps.Animals.forZone(zone.Id) do
			biome[species.Id] = true
		end
		check(#cast.Small >= 4 and #cast.Big >= 2, `{zone.Id} : assez d'animaux pour une vague`)
		local first, seen = Wave.queue(1, { cast }, cfg), {} :: { [string]: boolean }
		for _, one in first do
			check(biome[one.Look] and not seen[one.Look], `{zone.Id} : vague 1, {one.Look} une seule fois`)
			seen[one.Look] = true
		end
		local second, big = Wave.queue(2, { cast }, cfg), {} :: { [string]: boolean }
		check(not seen[second[1].Look], `{zone.Id} : vague 2, d'abord un animal qu'on n'a pas vu`)
		for _, one in second do
			check(biome[one.Look], `{zone.Id} : vague 2, {one.Look} est de ce biome`)
			if one.Kind == "Big" then
				check(not big[one.Look], `{zone.Id} : deux costauds différents`)
				big[one.Look] = true
			end
		end
		for kind, set in cfg.Mobs do
			for _, id in cast[kind] do
				local long = deps.Animals.ById[id].Long
				local height = Wave.height(kind, long, cfg)
				check(height <= set.Tall and height * long <= set.Wide + 1e-3, `{id} : pas trop grand`)
				check(height * math.max(long, 1) >= set.Tall * 0.9, `{id} : assez grand pour qu'on voie sa sorte`)
			end
		end
	end
	-- Un nouveau et un ancien ensemble : autant d'animaux de chacun, et chaque costaud d'un biome différent
	local young, old = deps.Zones.List[1], deps.Zones.List[#deps.Zones.List]
	for round in cfg.Waves do
		local count: { [string]: number } = {}
		for _, one in Wave.queue(round, { castOf(young), castOf(old) }, cfg) do
			local key = one.Kind .. deps.Animals.ById[one.Look].Zone
			count[key] = (count[key] or 0) + 1
		end
		check(
			count[`Small{young.Id}`] == 4 and count[`Small{old.Id}`] == 4,
			`vague {round} : les petits des deux biomes`
		)
		check(count[`Big{young.Id}`] == count[`Big{old.Id}`], `vague {round} : les costauds des deux biomes`)
	end
	check(#Wave.queue(1, {}, cfg) == 0, "vague : sans joueur, personne")
	for name, set in cfg.Mobs do
		check(set.Speed < deps.World.WalkSpeed, `{name} : on le rattrape`)
		local move = cfg[set.Move]
		check(move.Width / 2 / deps.World.WalkSpeed < move.Warn * 0.5, `{name} : on sort de sa charge en marchant`)
		check(set.From < move.Length, `{name} : sa charge atteint celui qu'elle vise`)
		check(cfg.Sounds[set.Move] ~= nil and cfg.Sounds[`{set.Move}Go`] ~= nil, `{name} : ses sons`)
	end
	check(cfg.Ram.Warn > cfg.Charge.Warn, "costaud : annoncé plus longtemps")
	-- La charge d'un petit, annoncée après celle d'un costaud, ne tombe pas en même temps
	check(wave.Gap + cfg.Charge.Warn - cfg.Ram.Warn > 1, "deux charges sur le même joueur : bien séparées")
	local function apart(a: any, b: any): number
		return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
	end
	-- Joue une vague. `idle` : les joueurs ne bougent ni ne frappent. Rend sa durée, les charges et celles qui visaient juste
	local function playWave(round: number, players: number, idle: boolean, out: number?): (number, number, number)
		local time, serial, charges, aimed = 1000, 0, 0, 0
		local queue, nextAt = Wave.order(round, players, cfg), 1000
		local mobs, life, people = {} :: { any }, {} :: { [number]: number }, {} :: { any }
		for index = 1, players do
			people[index] = {
				X = cfg.Arena.X + (if out then 0 else index * 5 - 15),
				Z = cfg.Arena.Z + (out or 20),
				FreeAt = 0,
				NextAt = 0,
			}
		end
		while (#queue > 0 or #mobs > 0) and time < 1000 + cfg.Waves[round].Seconds do
			time += 0.05
			if #queue > 0 and time >= nextAt and #mobs < Wave.together(round, players, cfg) then
				serial += 1
				local kind = table.remove(queue, 1) :: string
				nextAt = time + wave.Every
				table.insert(mobs, Wave.arrive(serial, { Kind = kind, Look = "Bunny" }, people, time, rng, cfg))
				life[serial] = cfg.Mobs[kind].Hits
			end
			for _, mob in mobs do
				local before = mob.Legs[#mob.Legs]
				local leg, charge = Wave.think(mob, mobs, people, time, rng, cfg)
				if leg then
					check(leg.At >= time + cfg.Attacks.Lead - 1e-6, "vague : trajet annoncé à l'avance")
					check(
						leg.At >= before.Until and apart(leg.From, before.To) < 1e-6,
						"vague : il ne saute pas de place"
					)
					check(leg.Until > leg.At, "vague : un trajet dure")
					check(
						apart(leg.To, cfg.Arena) <= cfg.Arena.Radius - wave.Edge + 1e-3,
						"vague : il reste dans l'arène"
					)
					table.insert(mob.Legs, leg)
					Wave.trim(mob, time, cfg)
				end
				if charge then
					charges += 1
					local target = people[charge.Target]
					check(
						charge.StartAt >= time + cfg.Attacks.Lead + cfg[charge.Kind].Warn - 1e-6,
						"charge : annonce entière"
					)
					check(
						leg.Dash and apart(leg.From, leg.To) <= charge.Length + 1e-3,
						"charge : on voit ce qui touche"
					)
					check(time >= target.FreeAt, "charge : une à la fois sur chacun")
					target.FreeAt = time + wave.Gap
					local attack = {
						Kind = charge.Kind,
						StartAt = charge.StartAt,
						X = charge.X,
						Z = charge.Z,
						Axis = charge.Axis,
						Length = charge.Length,
						Targets = {},
						Id = 1,
						Seed = 0,
					}
					local still = {}
					for step = -10, 10 do
						table.insert(still, { At = charge.StartAt + step * 0.05, X = target.X, Z = target.Z, Y = 0 })
					end
					aimed += if Math.verdict(attack, still, {}, {}, 0.3, cfg) == "Hit" then 1 else 0
					check(
						Math.verdict(attack, still, { charge.StartAt - 0.1 }, {}, 0.3, cfg) == "Dodge",
						"charge : roulade"
					)
					local aside = cfg[charge.Kind].Width / 2 + 0.5
					for _, sample in still do
						sample.X += charge.Axis.Z * aside
						sample.Z -= charge.Axis.X * aside
					end
					check(Math.verdict(attack, still, {}, {}, 0.3, cfg) == "Dodge", "charge : un pas de côté suffit")
				end
			end
			if not idle then
				for _, person in people do
					local mob, touched = Wave.nearest(mobs, person, time, 100, cfg)
					if mob and touched and apart(person, touched) > cfg.Swing.Reach then
						local far = apart(person, touched)
						person.X += (touched.X - person.X) / far * deps.World.WalkSpeed * 0.05
						person.Z += (touched.Z - person.Z) / far * deps.World.WalkSpeed * 0.05
					elseif mob and time >= person.NextAt then
						person.NextAt = time + cfg.Swing.Interval
						life[mob.Id] -= 1
						if life[mob.Id] <= 0 then
							table.remove(mobs, table.find(mobs, mob))
						end
					end
				end
			end
		end
		return time - 1000, charges, aimed
	end
	for round, set in cfg.Waves do
		for _, players in { 1, 2, 6 } do
			local total, slowest = 0, 0
			for _ = 1, 15 do
				local seconds = playWave(round, players, false)
				total += seconds
				slowest = math.max(slowest, seconds)
			end
			deps.log(
				`BossTest : vague {round} à {players}, {total / 15 // 1} s en frappant sans arrêt, {slowest // 1} s au plus`
			)
			check(slowest < set.Seconds, `vague {round} à {players} : finie à temps`)
		end
	end
	-- Au milieu comme contre le mur : aucune cachette
	for round in cfg.Waves do
		for _, out in { 0, 20, cfg.Arena.Radius - 1 } do
			local _, charges, aimed = playWave(round, 1, true, out)
			check(
				charges >= 8 and aimed == charges,
				`vague {round} : qui reste à {out} du milieu est touché ({aimed} / {charges})`
			)
		end
	end

	-- Équilibre : un combat seul, toujours à portée. `share` : part des attaques esquivées. Rend la durée
	local function fightSeconds(share: number): number
		local attacks, life = cfg.Attacks, cfg.Health.HitsPerPlayer
		-- Projeté, il revient à portée en marchant ; après une roulade aussi, de moins loin
		local back = math.max(cfg.Touch.Knock - cfg.Swing.Reach, 0) / deps.World.WalkSpeed
		local rolled = math.max(cfg.Roll.Distance - cfg.Swing.Reach, 0) / deps.World.WalkSpeed
		local time, since, idle, nextAt = 0, 0, 0, cfg.Flow.FirstAttack
		local hot, heart = { 0, 0 }, { 0, 0 }
		local last: string?, slam: string? = nil, nil
		local beam, away = 0, { 0, 0 } -- ondes depuis le dernier rayon ; quand il n'y a rien à frapper
		local lands: number? = nil
		while life > 0 and time < 1000 do
			if time >= nextAt then
				last = Math.nextKind(last, since, rng(), slam, beam, cfg)
				lands = time + attacks.Lead + Math.warn(last, cfg)
				if last == "Shock" then
					-- L'épée plantée, puis le cœur une fois le titan à terre
					local from, to = Math.hotSpan({ StartAt = lands }, cfg)
					hot, heart = { lands, lands + cfg.Shock.Stuck }, { from, to }
					nextAt, since, beam = to + attacks.AfterHot, 0, beam + 1
				elseif last == "Beam" then
					nextAt, since, beam = lands + cfg.Beam.Back + attacks.AfterBeam - attacks.Lead, since + 1, 0
					away = { lands - cfg.Beam.Warn, lands + cfg.Beam.Back }
				else
					nextAt, since = time + Math.every(life / cfg.Health.HitsPerPlayer, cfg), since + 1
					if last ~= "Bolts" then
						slam = last
						hot = { lands, lands + cfg[last].Stuck }
						if last == "Claw" then
							idle = math.max(idle, lands) -- la main est en l'air
						end
					end
				end
			end
			if lands and time >= lands then
				lands = nil
				idle = time + (if rng() < share then cfg.Roll.Seconds + rolled else cfg.Touch.Stun + back)
			end
			if time >= idle and (time < away[1] or time > away[2]) then
				local double = (time >= hot[1] and time <= hot[2]) or (time >= heart[1] and time <= heart[2])
				life -= if double then cfg.Damage.Hot else 1
			end
			time += cfg.Swing.Interval
		end
		return time
	end
	local function average(share: number): number
		local total = 0
		for _ = 1, 200 do
			total += fightSeconds(share)
		end
		return total / 200
	end
	local perfect, good, passive = average(1), average(0.7), average(0)
	deps.log(
		`BossTest : combat seul, {perfect // 1} s sans faute, {good // 1} s à 70 % d'esquives, {passive // 1} s sans esquiver`
	)
	check(perfect > 60 and perfect < 112, `sans faute : {perfect} s`)
	check(good < cfg.Flow.FightSeconds * 0.9, `à 70 % d'esquives, il tombe : {good} s`)
	check(passive > cfg.Flow.FightSeconds, `sans esquiver, on perd : {passive} s`)

	-- Cadence : un auto-clicker ne frappe pas plus vite
	local bucket = { Tokens = 1, At = 0 }
	local count = 0
	for step = 0, 1000 do
		count += if Math.takeSwing(bucket, step * 0.01, cfg) then 1 else 0
	end
	check(count >= 20 and count <= 21, `auto-clicker : {count} coups en 10 s`)
	bucket = { Tokens = 1, At = 0 }
	count = 0
	for step = 0, 19 do
		-- Un coup sur deux arrive en retard, collé au suivant
		local arrives = if step % 2 == 0 then step * 0.5 + 0.45 else step * 0.5
		count += if Math.takeSwing(bucket, arrives, cfg) then 1 else 0
	end
	check(count == 20, `réseau irrégulier : aucun coup perdu ({count} sur 20)`)

	-- La main et l'épée
	local arena = cfg.Arena
	local function anywhere(): any
		local angle, out = rng() * math.pi * 2, math.sqrt(rng()) * (arena.Radius - 1)
		return { X = arena.X + math.cos(angle) * out, Z = arena.Z + math.sin(angle) * out }
	end
	local function slamOn(kind: string, target: any): any
		local spot, axis = Math.slamSpot(kind, target, cfg)
		return spot
			and { Id = 1, Kind = kind, Seed = 1, StartAt = 1000, X = spot.X, Z = spot.Z, Axis = axis, Targets = {} }
	end
	local claw = slamOn("Claw", { X = arena.X, Z = arena.Z - 5 })
	local limbs = { Hand = claw }
	local home, height, weak = Math.handAt(limbs, 1000 - cfg.Claw.Warn - 0.1, cfg)
	check(near(home.X, arena.X + cfg.Hand.X) and height == 0 and not weak, "main : à sa place avant l'annonce")
	local palm, up = Math.handAt(limbs, 1000 - cfg.Claw.Warn * 0.4, cfg)
	check(up > 0.9 and math.abs(palm.X - claw.X) < 2, "main : levée au-dessus de sa cible pendant l'annonce")
	palm, up, weak = Math.handAt(limbs, 1000, cfg)
	check(near(palm.X, claw.X) and near(palm.Z, claw.Z) and up == 0 and weak, "main : tombe à l'heure")
	palm, up, weak = Math.handAt(limbs, Math.freeAt(limbs, "Hand", cfg) + 0.01, cfg)
	check(near(palm.X, home.X) and up == 0 and not weak, "main : revenue")
	local reachable = 0
	for _ = 1, 1000 do
		local target = anywhere()
		-- La lame atteint tout le monde ; la main, ceux qui sont près du titan, et jamais hors de portée de son bras
		local cutting = slamOn("Sword", target)
		check(cutting ~= nil, "épée : atteint tout joueur")
		local judge = Math.newJudge(cutting, cfg)
		local function hitBy(attack: any, spot: any): string?
			return Math.judge(judge, attack, {
				From = { At = 999.99, X = spot.X, Z = spot.Z },
				To = { At = 1000.2, X = spot.X, Z = spot.Z },
				SafeUntil = 0,
			}, cfg) or (judge.TouchedAt and "Hit" or nil)
		end
		check(hitBy(cutting, target) == "Hit", "épée : touche celui qu'elle vise")
		local slam = slamOn("Claw", target)
		if slam then
			reachable += 1
			judge = Math.newJudge(slam, cfg)
			check(hitBy(slam, target) == "Hit", "main : touche celui qu'elle vise")
			local far = math.sqrt((slam.X - arena.X - cfg.Claw.From.X) ^ 2 + (slam.Z - arena.Z - cfg.Claw.From.Z) ^ 2)
			check(far <= cfg.Claw.Reach + 1e-6, "main : le bras est assez long")
		end
	end
	check(reachable > 400 and reachable < 900, `main : atteint une bonne part de l'arène ({reachable} sur 1000)`)
	check(slamOn("Claw", { X = arena.X, Z = arena.Z + 40 }) == nil, "main : pas au fond de l'arène")

	-- Portée : jusqu'au bord, pas jusqu'au centre
	local reach = cfg.Swing.Reach
	local rim = arena.X + cfg.Hand.X - cfg.Hand.Width / 2
	local limb, edge = Math.nearestLimb({}, { X = rim - reach + 0.1, Z = home.Z }, 0, reach, cfg)
	check(limb and limb.Name == "Hand" and not limb.Weak and near(edge.X, rim), "portée : au bord de la main")
	check(Math.nearestLimb({}, { X = rim - reach - 0.1, Z = home.Z }, 0, reach, cfg) == nil, "portée : pas plus loin")
	check(Math.nearestLimb(limbs, home, 999.6, reach, cfg) == nil, "portée : pas une main en l'air")
	limb = Math.nearestLimb(limbs, claw, 1001, reach, cfg)
	check(limb and limb.Weak, "portée : la main coincée, coups doublés")
	local mark = { X = arena.X, Z = arena.Z + 20 }
	limbs = { Sword = slamOn("Sword", mark) }
	check(Math.nearestLimb(limbs, mark, 999.9, reach, cfg) == nil, "portée : pas l'épée levée")
	limb = Math.nearestLimb(limbs, mark, 1001, reach, cfg)
	check(limb and limb.Name == "Sword" and limb.Weak, "portée : l'épée plantée, coups doublés")
	limbs = { Sword = { Id = 1, Kind = "Shock", StartAt = 1000, X = arena.X, Z = arena.Z } }
	limb = Math.nearestLimb(limbs, arena, 1000.5, reach, cfg)
	check(limb and limb.Name == "Sword", "portée : l'épée plantée au milieu par l'onde")
	check(
		Math.nearestLimb(limbs, arena, 1000 + cfg.Shock.Stuck + 0.1, reach, cfg) == nil,
		"portée : l'épée remontée"
	)
	local raised, down = Math.swordAt(limbs, 1000, cfg)
	check(raised == 1 and down == 1, "épée : tombe à l'heure")
	raised, down = Math.swordAt(limbs, 1000 - cfg.Shock.Warn * 0.4, cfg)
	check(raised == 1 and down == 0, "épée : armée en l'air pendant l'annonce")

	-- On n'est jamais coincé dans ce qui est au sol
	local fallen = { Sword = { Id = 1, Kind = "Shock", StartAt = 1000, X = arena.X, Z = arena.Z } }
	local function clear(held: any, time: number, spot: any)
		local blocks = Math.blocksAt(held, time, cfg)
		local free = Math.pushOut(blocks, spot, cfg)
		local still = Math.pushOut(blocks, free or spot, cfg)
		check(still == nil, "écarté : libre une fois dehors")
		if free then
			local out = math.sqrt((free.X - arena.X) ^ 2 + (free.Z - arena.Z) ^ 2)
			check(out < arena.Radius, "écarté dans l'arène")
		end
	end
	for _ = 1, 500 do
		local spot = anywhere()
		local held = { Hand = slamOn("Claw", anywhere()), Sword = slamOn("Sword", anywhere()) }
		clear(held, 1001, spot)
		-- Le titan à terre : son buste, son cœur et sa main se touchent presque
		clear(fallen, 1003, spot)
	end

	-- La surchauffe : le cœur seulement quand il est à terre, coups doublés, et la main à côté compte normalement
	local from, to = Math.hotSpan(fallen.Sword, cfg)
	local before = { X = arena.X + cfg.Overheat.Heart.X, Z = arena.Z + cfg.Overheat.Heart.Z + 14 }
	limb = Math.nearestLimb(fallen, before, from + 0.01, reach, cfg)
	check(limb and limb.Name == "Heart" and limb.Weak, "cœur : à portée quand il est à terre")
	limb = Math.nearestLimb(fallen, before, to - 0.01, reach, cfg)
	check(limb and limb.Name == "Heart", "cœur : à portée jusqu'à la fin")
	check(Math.nearestLimb(fallen, before, from - 0.01, reach, cfg) == nil, "cœur : hors de portée debout")
	check(Math.nearestLimb(fallen, before, to + 0.01, reach, cfg) == nil, "cœur : hors de portée relevé")
	limb = Math.nearestLimb(fallen, { X = arena.X + cfg.Hand.X, Z = arena.Z }, from + 1, reach, cfg)
	check(limb and limb.Name == "Hand" and not limb.Weak, "surchauffe : la main ne compte pas double")
	check(from > Math.endsAt(fallen.Sword, cfg), "surchauffe : l'anneau est passé quand le cœur arrive")
	check(
		to + cfg.Attacks.AfterHot + cfg.Attacks.Lead >= Math.freeAt(fallen, "Sword", cfg),
		"surchauffe : relevé avant l'annonce suivante"
	)
	if deps.Scene then
		-- Le combat et le titan de Chouaib parlent des mêmes instants et des mêmes tailles
		local gesture = deps.Scene.Clips.Overheat
		local events = {}
		for _, event in gesture.Events do
			events[event.Name] = event.Time
		end
		check(events.Down == cfg.Overheat.Down and events.Up == cfg.Overheat.Up, "surchauffe : temps du geste")
		check(gesture.Seconds == cfg.Overheat.Seconds, "surchauffe : durée du geste")
		check(deps.BossFx.Bolts.Radius == cfg.Bolts.Radius, "foudre : le cercle dessiné est celui qui touche")
		local ray, beam = deps.Scene.Ray, cfg.Beam
		check(ray.From == beam.Warn and near(ray.To - ray.From, beam.Seconds), "rayon : temps du tir")
		check(near(deps.Scene.Clips.Beam.Seconds - ray.From, beam.Back), "rayon : durée du geste")
		check(ray.Half == beam.Half and ray.Reach == beam.Reach and ray.Radius == beam.Radius, "rayon : taille")
	end

	-- Suite des attaques
	check(Math.nextKind(nil, 0, 0, nil, 0, cfg) == "Claw", "il commence par la main")
	local last: string?, slammed: string?, since, ready = nil, nil, 0, 0
	local seen: { [string]: number } = {}
	for _ = 1, 3000 do
		local kind = Math.nextKind(last, since, rng(), slammed, ready, cfg)
		check(kind ~= "Beam" or ready > 0, "un seul rayon entre deux ondes, jamais avant la première")
		if kind == "Shock" or kind == "Beam" then
			ready = if kind == "Shock" then ready + 1 else 0
		end
		check(ready <= cfg.Attacks.MostBeforeBeam, "un rayon revient toujours")
		check(not (kind == last and kind ~= "Bolts"), "jamais deux fois le même coup de suite")
		check((last ~= "Claw" and last ~= "Sword") or kind == "Bolts", "le bras rentre avant le coup suivant")
		if kind == "Claw" or kind == "Sword" then
			check(kind ~= slammed, "la main et l'épée alternent")
			slammed = kind
		end
		since = if kind == "Shock" then 0 else since + 1
		check(since <= cfg.Attacks.MostBeforeShock + 2, "une onde revient toujours")
		last = kind
		seen[kind] = (seen[kind] or 0) + 1
	end
	check(seen.Claw > 250 and seen.Sword > 250 and seen.Bolts > 600 and seen.Shock > 400, "tout sort souvent")
	check(seen.Beam > 150 and seen.Beam < seen.Shock, `le rayon sort de temps en temps ({seen.Beam} sur 3000)`)
	for _, kind in { "Claw", "Sword" } do
		local zone = cfg[kind]
		local walk = zone.Width / 2 / deps.World.WalkSpeed
		check(walk < zone.Warn * 0.75, `{kind} : on en sort en marchant de côté`)
		check(
			cfg.Attacks.DoubleGap > cfg.Claw.Warn + cfg.Attacks.Lead,
			"deux coups à la suite : le premier est tombé avant l'annonce du second"
		)
		-- Touché par le premier, on est encore protégé quand le second tombe
		local other = if kind == "Claw" then cfg.Sword else cfg.Claw
		check(
			cfg.Attacks.DoubleGap + other.Warn - zone.Warn < cfg.Touch.Stun + cfg.Touch.Protect,
			`{kind} puis l'autre : jamais étourdi deux fois`
		)
	end
	check(
		cfg.Attacks.EveryLow > cfg.Touch.Stun + cfg.Bolts.Radius / deps.World.WalkSpeed + 0.4,
		"étourdi puis visé : le temps de sortir"
	)
	check(
		cfg.Attacks.EveryLow > cfg.Touch.Stun + cfg.Touch.Protect,
		"être touché ne protège pas de l'attaque suivante"
	)
	check(
		near(Math.every(1, cfg), cfg.Attacks.Every) and near(Math.every(0, cfg), cfg.Attacks.EveryLow),
		"il s'énerve"
	)

	local function attackOf(kind: string, x: number, z: number, targets: any): any
		return {
			Id = 1,
			Kind = kind,
			Seed = math.floor(rng() * 1e6),
			StartAt = 1000,
			X = arena.X + x,
			Z = arena.Z + z,
			Axis = { X = 0, Z = 1 },
			Targets = targets,
		}
	end

	-- Onde
	local shock = attackOf("Shock", 0, 0, {})
	check(Math.shockRadius(shock, 999.9, cfg) == nil, "onde : pas avant l'heure")
	check(near(Math.shockRadius(shock, 1000, cfg), cfg.Shock.From), "onde : part du milieu")
	check(near(Math.shockRadius(shock, 1001, cfg), cfg.Shock.From + cfg.Shock.Speed), "onde : s'étend")
	check(cfg.Shock.Speed > deps.World.WalkSpeed, "onde : plus rapide que la marche")
	check(cfg.Shock.To >= arena.Radius, "onde : traverse toute l'arène")
	local pass = (cfg.Shock.Width + cfg.Shock.Body * 2) / cfg.Shock.Speed
	check(pass < cfg.Roll.Safe * 0.6, "onde : passe bien plus vite que la roulade ne protège")
	check(cfg.Roll.Safe < cfg.Roll.Cooldown, "roulade : pas intouchable en continu")

	-- Rayon : il occupe la main et l'épée, et balaie toute l'arène devant lui
	local shot = attackOf("Beam", cfg.Beam.Pivot.X, cfg.Beam.Pivot.Z, {})
	limbs = { Hand = shot, Sword = shot }
	check(Math.nearestLimb(limbs, home, 1000.5, reach, cfg) == nil, "rayon : la main n'est plus là")
	check(Math.nearestLimb(limbs, home, 1000 + cfg.Beam.Back, reach, cfg) ~= nil, "rayon : la main est revenue")
	check(
		Math.freeAt(limbs, "Hand", cfg) == Math.freeAt(limbs, "Sword", cfg),
		"rayon : les deux bras reviennent ensemble"
	)
	check(#Math.blocksAt(limbs, 1001, cfg) == 0, "rayon : rien ne barre le passage")

	-- Éclairs
	for _ = 1, 200 do
		local targets = { { X = arena.X + rng() * 30, Z = arena.Z - rng() * 30 } }
		local bolts = attackOf("Bolts", 0, 0, targets)
		local circles = Math.boltCircles(bolts, cfg)
		local again = Math.boltCircles(bolts, cfg)
		local same, inside, free = #circles == #again, true, true
		for index, circle in circles do
			same = same and circle.X == again[index].X and circle.Z == again[index].Z
			if index > 1 then
				local out = math.sqrt((circle.X - arena.X) ^ 2 + (circle.Z - arena.Z) ^ 2)
				inside = inside and out <= arena.Radius
				local gap = math.sqrt((circle.X - targets[1].X) ^ 2 + (circle.Z - targets[1].Z) ^ 2)
				free = free and gap >= cfg.Bolts.Radius * 2
			end
		end
		check(same, "éclairs : mêmes cercles chez tous")
		check(inside, "éclairs : dans l'arène")
		check(free, "éclairs : on peut toujours sortir du sien")
	end
	check(cfg.Bolts.Radius / deps.World.WalkSpeed < cfg.Bolts.Warn * 0.5, "éclairs : on sort en marchant")

	----------------------------------------------------------------------------------------------------
	-- Une attaque jouée d'un bout à l'autre. Le client juge à chaque image ; le serveur reçoit les positions avec
	-- `delay` de retard et ne juge qu'avec elles. `rollAt` et `heading` : sa roulade ; `walk` : sa marche
	local JUMP, GRAVITY = 53, 196.2 -- vitesse du saut de Roblox (7,2 studs de haut) et pesanteur
	local function play(
		attack: any,
		start: any,
		walk: any,
		rollAt: number?,
		heading: any,
		delay: number,
		frame: number,
		jumpAt: number?
	)
		local judge = Math.newJudge(attack, cfg)
		local x, z = arena.X + start.X, arena.Z + start.Z
		local now = attack.StartAt - 1.5
		local history = {}
		local previous = { At = now, X = x, Z = z }
		local rollFrom: any = nil
		local outcome: string? = nil
		while now < Math.endsAt(attack, cfg) + 0.5 do
			now += frame
			local started = if rollAt and now >= rollAt then rollAt else nil
			local vx, vz = walk.X, walk.Z
			if started then
				rollFrom = rollFrom or { X = x, Z = z }
				if now < started + cfg.Roll.Seconds then
					local speed = cfg.Roll.Distance / cfg.Roll.Seconds
					vx, vz = heading.X * speed, heading.Z * speed
				end
			end
			local nx, nz = x + vx * frame, z + vz * frame
			if math.sqrt((nx - arena.X) ^ 2 + (nz - arena.Z) ^ 2) < arena.Radius then
				x, z = nx, nz
			end
			local flown = if jumpAt and now > jumpAt then now - jumpAt else 0
			local y = math.max(JUMP * flown - GRAVITY / 2 * flown * flown, 0)
			local sample = { At = now, X = x, Z = z, Y = y }
			outcome = Math.judge(judge, attack, {
				From = previous,
				To = sample,
				RollAt = started,
				RollFrom = rollFrom,
				SafeUntil = 0,
			}, cfg) or outcome
			previous = sample
			table.insert(history, { At = now + delay, X = x, Z = z, Y = y })
		end
		local rolls = if rollAt then { rollAt } else {}
		return outcome, Math.verdict(attack, history, rolls, {}, Math.margin(delay, cfg), cfg)
	end
	local still = { X = 0, Z = 0 }
	local away = { X = 1, Z = 0 }
	local toward = { X = -1, Z = 0 }

	-- Le joueur ne bouge pas : touché, et le serveur est d'accord même si son client prétend le contraire
	local stand = { X = 25, Z = 0 }
	local hitsAt = 1000 + (25 - cfg.Shock.From) / cfg.Shock.Speed -- l'anneau est sur lui
	for _, delay in { 0, 0.15, 0.3 } do
		local mine, theirs = play(shock, stand, still, nil, still, delay, FRAME)
		check(mine == "Hit" and theirs == "Hit", `onde sans rouler ({delay} s) : touché, {mine} et {theirs}`)
		local bolts = attackOf("Bolts", 0, 0, { { X = arena.X + 25, Z = arena.Z } })
		mine, theirs = play(bolts, stand, still, nil, still, delay, FRAME)
		check(mine == "Hit" and theirs == "Hit", `éclair sans bouger ({delay} s) : touché, {mine} et {theirs}`)
		mine, theirs = play(bolts, stand, { X = 0, Z = 24 }, nil, still, delay, FRAME)
		check(mine == "Dodge" and theirs == "Dodge", `éclair en marchant ({delay} s) : évité`)
		local slam = attackOf("Claw", 25, 0, {})
		mine, theirs = play(slam, stand, still, nil, still, delay, FRAME)
		check(mine == "Hit" and theirs == "Hit", `griffe sans bouger ({delay} s) : touché, {mine} et {theirs}`)
		mine, theirs = play(slam, stand, still, 1000 - 0.1, { X = 1, Z = 0 }, delay, FRAME)
		check(mine == "Dodge" and theirs == "Dodge", `griffe en roulant ({delay} s) : évitée`)
	end
	-- Roulade au bon moment, dans tous les sens, et même un peu tard (l'anneau est sur le joueur 0,05 s avant hitsAt)
	for name, heading in { away = away, toward = toward, side = { X = 0, Z = 1 } } do
		for _, early in { 0.25, 0.15, 0.05, 0, -0.04 } do
			local mine = play(shock, stand, still, hitsAt - early, heading, 0, FRAME)
			check(mine == "Dodge", `onde, roulade {name} à {early} s : {mine}`)
		end
	end
	-- Sauter par-dessus : dans une bonne fenêtre, pas n'importe quand
	for _, delay in { 0, 0.15, 0.3 } do
		for _, early in { 0.4, 0.3, 0.2, 0.1, 0 } do
			local mine, theirs = play(shock, stand, still, nil, still, delay, FRAME, hitsAt - early)
			check(mine == "Dodge" and theirs == "Dodge", `onde, saut à {early} s ({delay} s) : {mine} et {theirs}`)
		end
	end
	check(
		play(shock, stand, still, nil, still, 0, FRAME, hitsAt - 0.8) == "Hit",
		"onde : un saut bien trop tôt ne sert à rien"
	)
	check(play(shock, stand, still, nil, still, 0, FRAME, hitsAt + 0.15) == "Hit", "onde : un saut trop tard non plus")
	-- Rayon : partout, dans les deux sens, à toute vitesse d'image. Rouler quand il arrive suffit ; sauter, non
	for _, way in { 1, -1 } do
		for _, spot in
			{ { X = 0, Z = 32 }, { X = 25, Z = 10 }, { X = -36, Z = 5 }, { X = 8, Z = -10 }, { X = 0, Z = 44 } }
		do
			local beam: any = attackOf("Beam", cfg.Beam.Pivot.X, cfg.Beam.Pivot.Z, {})
			beam.Way = way
			-- L'heure où il arrive sur ce joueur
			local comes = 1000
			local px, pz = spot.X - cfg.Beam.Pivot.X, spot.Z - cfg.Beam.Pivot.Z
			local half = math.asin((cfg.Beam.Radius - cfg.Beam.Forgive) / math.sqrt(px * px + pz * pz))
			local share = (math.atan2(px, pz) * way - half) / math.rad(2 * cfg.Beam.Half) + 0.5
			comes += math.max(share, 0) * cfg.Beam.Seconds
			for _, delay in { 0, 0.15, 0.3 } do
				local where = `rayon {way} en {spot.X}, {spot.Z} ({delay} s)`
				local mine, theirs = play(beam, spot, still, nil, still, delay, FRAME)
				check(mine == "Hit" and theirs == "Hit", `{where}, sans rouler : {mine} et {theirs}`)
				check(play(beam, spot, still, nil, still, delay, 0.2) == "Hit", `{where}, à 5 images par seconde`)
				check(play(beam, spot, still, nil, still, delay, FRAME, comes - 0.2) == "Hit", `{where}, en sautant`)
				for _, early in { 0.3, 0.2, 0.1, 0, -0.04 } do
					for _, heading in { away, toward, { X = 0, Z = 1 }, { X = 0, Z = -1 } } do
						mine, theirs = play(beam, spot, still, comes - early, heading, delay, FRAME)
						check(
							mine == "Dodge" and theirs == "Dodge",
							`{where}, roulade à {early} s : {mine} et {theirs}`
						)
					end
				end
			end
			check(
				play(beam, spot, still, comes - 0.9, { X = 0, Z = 0 }, 0, FRAME) == "Hit",
				"rayon : une roulade bien trop tôt ne protège pas"
			)
		end
	end
	local under = attackOf("Claw", 25, 0, {})
	check(play(under, stand, still, nil, still, 0, FRAME, 1000 - 0.25) == "Hit", "main : on ne saute pas par-dessus")
	check(cfg.Shock.Clear < cfg.Shock.Height, "onde : le doute profite à celui qui saute")
	local soon = play(shock, stand, still, hitsAt - 0.8, { X = 0, Z = 1 }, 0, FRAME)
	check(soon == "Hit", "onde : une roulade bien trop tôt ne protège pas")
	-- Un jeu qui rame (5 images par seconde) ne laisse pas l'anneau sauter le joueur
	check(play(shock, stand, still, nil, still, 0, 0.2) == "Hit", "onde : touche aussi à 5 images par seconde")

	-- La règle du §7 : évité à l'écran = jamais touché pour le serveur
	for _, delay in { 0, 0.15, 0.3, 0.6 } do
		local dodged, refused = 0, 0
		for _ = 1, ROUNDS do
			local angle, out = rng() * math.pi * 2, 8 + rng() * 36
			local start = { X = math.cos(angle) * out, Z = math.sin(angle) * out }
			local facing, pace = rng() * math.pi * 2, if rng() < 0.3 then 0 else deps.World.WalkSpeed
			local walk = { X = math.cos(facing) * pace, Z = math.sin(facing) * pace }
			local turn = rng() * math.pi * 2
			local pick = rng()
			local kind = if pick < 0.25
				then "Shock"
				elseif pick < 0.5 then "Beam"
				elseif pick < 0.6 then "Bolts"
				elseif pick < 0.8 then "Claw"
				else "Sword"
			local target = if kind == "Shock"
				then { X = 0, Z = 0 }
				elseif kind == "Beam" then cfg.Beam.Pivot
				else { X = start.X + rng() * 8 - 4, Z = start.Z + rng() * 8 - 4 }
			local attack = attackOf(kind, target.X, target.Z, { { X = arena.X + start.X, Z = arena.Z + start.Z } })
			attack.Way = if rng() < 0.5 then 1 else -1
			local rollAt = if rng() < 0.7 then 1000 + rng() * 2 - 0.4 else nil
			local frame = if rng() < 0.2 then 1 / 15 else FRAME
			local jumpAt = if rng() < 0.4 then 1000 + rng() * 1.6 - 0.3 else nil
			local mine, theirs =
				play(attack, start, walk, rollAt, { X = math.cos(turn), Z = math.sin(turn) }, delay, frame, jumpAt)
			if mine == "Dodge" then
				dodged += 1
				refused += if theirs == "Hit" then 1 else 0
			end
		end
		check(dodged > ROUNDS / 5, `retard {delay} s : assez d'esquives jouées ({dodged})`)
		check(refused == 0, `retard {delay} s : {refused} esquives refusées sur {dodged}`)
	end

	-- Encore protégé d'une attaque d'avant : ne compte pas
	local judge = Math.newJudge(shock, cfg)
	local outcome = Math.judge(judge, shock, {
		From = { At = hitsAt - 0.01, X = arena.X + 25, Z = arena.Z },
		To = { At = hitsAt + 0.01, X = arena.X + 25, Z = arena.Z },
		SafeUntil = hitsAt + 1,
	}, cfg)
	check(outcome == "Safe", "protégé : l'attaque ne compte pas")
	check(
		Math.judge(judge, shock, { From = {} :: any, To = {} :: any, SafeUntil = 0 }, cfg) == nil,
		"une attaque n'est jugée qu'une fois"
	)
	local history = { { At = hitsAt, X = arena.X + 25, Z = arena.Z } }
	check(Math.verdict(shock, history, {}, { hitsAt - 1 }, 0.3, cfg) == "Safe", "protégé : le serveur est d'accord")
	check(Math.verdict(shock, {}, {}, {}, 0.3, cfg) == "Dodge", "aucune position connue : le doute profite au joueur")

	-- Score : les coups, pas les dégâts ; les esquives ne rapportent rien à qui ne frappe pas
	check(select(1, Math.score(0, 30, 30, cfg)) == 0, "score : sans frapper, 0 même en esquivant tout")
	check(select(1, Math.score(cfg.Score.FullHits, 20, 20, cfg)) == 100, "score : 100 au mieux")
	check(select(1, Math.score(5000, 20, 20, cfg)) == 100, "score : jamais plus de 100")
	check(select(1, Math.score(cfg.Score.FullHits, 0, 0, cfg)) == 60, "score : aucune attaque reçue")
	check(select(1, Math.score(50, 10, 20, cfg)) == 50, "score : 50 coups et une esquive sur deux")
	for hits = 0, 130, 7 do
		for dodged = 0, 20 do
			local total, forHits, forDodges = Math.score(hits, dodged, 20, cfg)
			check(total == forHits + forDodges and total % 1 == 0, "score : les deux lignes font le total")
		end
	end

	-- Œuf : paliers, trois gros par jour, puis toujours le petit
	local first = cfg.Eggs[1]
	local function fresh(): any
		return { Day = 0, Big = 0, Wins = 0, Given = {} }
	end
	for index, egg in cfg.Eggs do
		check(deps.Quests.Eggs[egg.Id] ~= nil and deps.Quests.Eggs[egg.Id].Worth ~= nil, `{egg.Id} : connu`)
		check(index == 1 or egg.Score > cfg.Eggs[index - 1].Score, `{egg.Id} : demande plus que le précédent`)
		check(deps.En[`Boss.Egg.{egg.Id}`] ~= nil and deps.Fr[`Boss.Egg.{egg.Id}`] ~= nil, `{egg.Id} : texte`)
		check(string.find(deps.ThemeText, `{egg.Id} = "#`, 1, true) ~= nil, `{egg.Id} : couleur`)
		local _, id = Math.reward(fresh(), egg.Score, true, 5, 1, cfg)
		check(id == egg.Id, `score {egg.Score} : {egg.Id}`)
	end
	check(not first.Big and first.Id == "YearBronze", "le petit œuf n'est jamais compté")
	local none, noEgg = Math.reward(fresh(), first.Score - 1, true, 5, 0, cfg)
	check(noEgg == nil and none.Wins == 0, "score trop bas : ni œuf ni victoire")
	local lost, lostEgg = Math.reward(fresh(), 100, false, 5, 0, cfg)
	check(lostEgg == first.Id and lost.Wins == 0 and lost.Big == 0, "boss enfui : petit œuf, pas de victoire")
	local save: any = fresh()
	for fight = 1, 6 do
		local previous = save
		local id
		save, id = Math.reward(save, 100, true, 5, 1, cfg)
		check(previous ~= save, "la sauvegarde d'avant n'est pas modifiée")
		check(id == (if fight <= cfg.BigPerDay then "YearMidnight" else first.Id), `combat {fight} du jour : {id}`)
		check(save.Big == math.min(fight, cfg.BigPerDay) and save.Wins == fight, `combat {fight} : compteurs`)
	end
	local late, lateEgg = Math.reward(save, 100, true, 4, 1, cfg)
	check(lateEgg == first.Id and late.Day == 5, "horloge en retard : le jour d'avant ne revient pas")
	local nextDay, nextEgg = Math.reward(save, 100, true, 6, 1, cfg)
	check(
		nextEgg == "YearMidnight" and nextDay.Big == 1 and nextDay.Wins == 7,
		"jour suivant : trois gros œufs de plus"
	)

	-- Les animaux du boss : chacun garanti une fois à sa victoire, même déjà eu ; par chance selon l'œuf
	local withPets = table.clone(cfg)
	withPets.Pets = {
		{ Id = "A", Wins = 3, Mutation = "Gold", Chances = { YearBronze = 0.01, YearMidnight = 0.1 } },
		{ Id = "B", Wins = 5, Mutation = "Ruby", Chances = { YearMidnight = 0.05 } },
	}
	save = fresh()
	for win = 1, 8 do
		-- Tirage toujours gagnant pour A : ses garanties ne changent pas pour autant
		local kept, _, pet, floor = Math.reward(save, first.Score, true, 5, 0, withPets)
		check(pet == (if win == 5 then "B" else "A"), `victoire {win} : {pet}`)
		check(floor == (if win == 3 then "Gold" elseif win == 5 then "Ruby" else nil), `victoire {win} : {floor}`)
		check(kept ~= save and kept.Given ~= save.Given, "la sauvegarde d'avant n'est pas modifiée")
		save = kept
	end
	local function drawn(roll: number, score: number, won: boolean): string?
		return (select(3, Math.reward(fresh(), score, won, 5, roll, withPets)))
	end
	check(drawn(0.099, 100, true) == "A" and drawn(0.101, 100, true) == "B", "un tirage pour tous : l'un ou l'autre")
	check(drawn(0.149, 100, true) == "B" and drawn(0.151, 100, true) == "A", "le reste va au premier")
	check(
		drawn(0.5, first.Score, true) == "A" and drawn(0.999, first.Score, true) == "A",
		"B jamais dans le petit œuf"
	)
	-- Boss enfui : un animal quand même, mais jamais un de ceux que les victoires garantissent
	local rare = {}
	for _, pet in cfg.Pets do
		rare[pet.Id] = pet.Wins ~= nil
	end
	for step = 0, 200 do
		local _, _, pet = Math.reward(fresh(), 100, false, 5, step / 200, cfg)
		check(pet ~= nil and rare[pet] == false, `boss enfui : {pet}`)
	end
	-- Deux animaux dus en même temps (sortis après coup), et une sauvegarde d'avant les animaux
	local late1, _, owed1 = Math.reward({ Day = 5, Big = 0, Wins = 14 } :: any, 100, true, 5, 1, withPets)
	local late2, _, owed2 = Math.reward(late1, 100, true, 5, 1, withPets)
	local _, _, owed3 = Math.reward(late2, 100, true, 5, 1, withPets)
	check(owed1 == "A" and owed2 == "B" and owed3 == "A", "dus en retard : un par victoire, puis le tirage")
	for _, case in { { "None", "Gold" }, { "Silver", "Gold" }, { "Gold", "Gold" }, { "Ruby", "Ruby" } } do
		check(deps.QuestMath.atLeast(case[1], "Gold", deps.Rolls) == case[2], `{case[1]} monte au moins en Or`)
	end

	-- La rangée de l'Index : cachée avant l'event, ou s'il est coupé ; puis là pour de bon
	check(not Math.revealed(cfg.OpensAt - 1, 0, false, cfg), "Index : rien avant l'event")
	check(not Math.revealed(cfg.OpensAt + 60, 0, false, cfg), "Index : rien si l'event est coupé")
	check(Math.revealed(cfg.OpensAt, cfg.OpensAt + cfg.Portal.Offset, false, cfg), "Index : là avec le portail")
	check(Math.revealed(cfg.EndsAt, 0, false, cfg), "Index : toujours là après l'event")
	check(Math.revealed(cfg.OpensAt - 1, 0, true, cfg), "Index : là pour celui qui en a déjà un")

	-- Toujours un des six : les chances d'un œuf font 1, et ce que l'œuf rapporte monte avec le score
	check(#cfg.Pets == 6, "six animaux de 2027")
	local worst = 0
	for _, egg in cfg.Eggs do
		local sum, mean = 0, 0
		for _, pet in cfg.Pets do
			local chance = pet.Chances[egg.Id] or 0
			sum += chance
			mean += chance * deps.Animals.ById[pet.Id].Income
		end
		check(math.abs(sum - 1) < 1e-9, `{egg.Id} : total des chances {sum}`)
		check(mean > worst, `{egg.Id} : de meilleurs animaux que le précédent`)
		worst = mean
	end

	-- Leur fiche, leurs chances et leurs textes
	for _, pet in cfg.Pets do
		local beast = deps.Animals.ById[pet.Id]
		check(beast ~= nil and beast.Event == "NewYear" and beast.Rarity == "Exclusive", `{pet.Id} : sa fiche`)
		check(not pet.Wins or deps.Rolls.MutationById[pet.Mutation] ~= nil, `{pet.Id} : mutation garantie connue`)
		local least, known = 0, 0
		for _, egg in cfg.Eggs do
			local chance = pet.Chances[egg.Id] or 0
			known += if pet.Chances[egg.Id] then 1 else 0
			-- Un meilleur œuf donne plus souvent les plus rares
			check(not pet.Wins or chance >= least, `{pet.Id} : jamais moins de chances dans {egg.Id}`)
			check(chance >= 0 and chance < 1, `{pet.Id} : sa chance dans {egg.Id}`)
			least = chance
		end
		for _ in pet.Chances do
			known -= 1
		end
		check(known == 0, `{pet.Id} : des chances pour des œufs qui existent`)
		check(deps.En[`Animal.{pet.Id}`] ~= nil and deps.Fr[`Animal.{pet.Id}`] ~= nil, `{pet.Id} : son nom`)
	end
	for _, key in { "Index.NewYear", "Index.NewYearHint", "Index.NewYearEggHint" } do
		check(deps.En[key] ~= nil and deps.Fr[key] ~= nil, key)
	end

	-- Textes et sons
	for language, strings in { En = deps.En, Fr = deps.Fr } do
		for _, key in
			{
				"Name",
				"Roll",
				"Hit",
				"Hot",
				"Dodged",
				"Touched",
				"Leave",
				"Enter",
				"Won",
				"Lost",
				"Go",
				"Help",
				"Stuck",
				"Jump",
				"RollThrough",
				"Hits",
				"Dodges",
				"Score",
				"NoEgg",
				"NoEggText",
				"LostText",
				"BigToday",
				"From",
				"WonAway",
			}
		do
			check(strings[`Boss.{key}`] ~= nil, `{language} : Boss.{key}`)
		end
	end
	for key, name in cfg.Sounds do
		check(deps.SoundCues.List[name] ~= nil or deps.Sounds.List[name] ~= nil, `son {key} : {name} existe`)
	end

	deps.log(`BossTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return BossTest
