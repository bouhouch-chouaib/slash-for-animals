--!strict
-- Calculs du boss du Nouvel An (doc 14). Module pur, sans require : le serveur et le client obtiennent les mêmes zones à
-- la même heure (Workspace:GetServerTimeNow()), à partir de la même annonce.
-- Le client juge ses esquives avec `newJudge` et `judge`, sur ce que le joueur voit ; le serveur vérifie avec `verdict`
-- que c'est crédible, à partir des positions et des roulades qu'il a gardées, et d'une marge.

export type Spot = { X: number, Z: number }
export type Attack = {
	Id: number,
	Kind: string, -- "Shock", "Bolts", "Beam" (le rayon), "Claw" (la main), "Sword", ou "Charge" et "Ram" (un monstre des vagues, Shared/BossWave)
	Seed: number,
	StartAt: number, -- heure serveur où elle frappe ; l'annonce commence `Warn` plus tôt
	X: number, -- Shock et Beam : d'où part l'anneau, ou autour de quoi tourne le rayon ; Claw, Sword, Charge et Ram : milieu du rectangle frappé
	Z: number,
	Axis: Spot, -- Claw, Sword, Charge et Ram : sens de la longueur du rectangle (vecteur unité)
	Targets: { Spot }, -- Bolts : où étaient les joueurs à l'annonce
	Length: number?, -- Charge et Ram : longueur du rectangle
	Mob: number?, -- Charge et Ram : le monstre
	Way: number?, -- Beam : sens du balayage, 1 ou -1
}
export type Sample = { At: number, X: number, Z: number, Y: number? } -- Y : hauteur des pieds au-dessus du sol
export type Limbs = { [string]: Attack } -- la dernière attaque de la main ("Hand") et de l'épée ("Sword" ; une onde : il surchauffe
-- ensuite). Un rayon occupe les deux
-- Ce qu'on frappe : un rectangle posé au sol. Weak : coups doublés
export type Limb = {
	Name: string,
	X: number,
	Z: number,
	Axis: Spot,
	HalfWidth: number,
	HalfLength: number,
	Weak: boolean,
}
export type Outcome = "Hit" | "Dodge" | "Safe" -- Safe : encore protégé d'une attaque d'avant, ne compte pas
export type Judge = { Circles: { Spot }, TouchedAt: number?, Outcome: Outcome? }
-- Une image du client : ce qu'il a parcouru entre deux heures
export type Frame = {
	From: Sample,
	To: Sample,
	RollAt: number?, -- heure de sa dernière roulade
	RollFrom: Spot?, -- d'où elle est partie
	SafeUntil: number, -- fin de sa protection
}

local BossMath = {}

-- Sauvegarde de l'event. Day : jour (UTC) du dernier combat ; Big : gros œufs reçus ce jour-là ; Wins : victoires ; Pet :
-- l'animal du boss est sorti
export type Save = { Day: number, Big: number, Wins: number, Given: { [string]: boolean }? }

local LCG_A, LCG_M = 48271, 2147483647
local BEAM_STEP = 1 / 120 -- le rayon balaie vite : on le suit d'aussi près que ça entre deux images
local BEAM_SHIFTS = 4 -- décalages essayés par le serveur, de chaque côté

----------------------------------------------------------------------------------------------------
-- Horaire

-- Le portail est-il ouvert à `now` ? Et l'heure où il s'est ouvert, ou celle de sa prochaine ouverture (nil : fini).
-- `forced` : les heures, sans les dates (essai, secours)
function BossMath.portal(now: number, cfg: any, forced: boolean?): (boolean, number?)
	local portal = cfg.Portal
	local opens = if forced then 0 else cfg.OpensAt
	local ends = if forced then math.huge else cfg.EndsAt
	local function slot(time: number): number
		return time - (time - portal.Offset) % portal.Period
	end
	local current = slot(now)
	if current >= opens and current < ends and now < current + portal.OpenSeconds then
		return true, current
	end
	local first = slot(opens)
	if first < opens then
		first += portal.Period
	end
	local next = math.max(current + portal.Period, first)
	return false, if next < ends then next else nil
end

-- L'ouverture qui suit celle-ci (nil : c'était la dernière)
function BossMath.after(slot: number, cfg: any, forced: boolean?): number?
	local next = slot + cfg.Portal.Period
	return if forced or next < cfg.EndsAt then next else nil
end

-- Gros œufs déjà reçus aujourd'hui
function BossMath.bigToday(save: Save?, day: number): number
	return if save and save.Day >= day then save.Big else 0
end

-- Le score qui donne un gros œuf : celui du plus petit d'entre eux
function BossMath.bigScore(cfg: any): number
	local least = math.huge
	for _, egg in cfg.Eggs do
		if egg.Big then
			least = math.min(least, egg.Score)
		end
	end
	return least
end

----------------------------------------------------------------------------------------------------
-- Dégâts et vie

function BossMath.damage(order: number, hot: boolean, cfg: any): number
	local damage = cfg.Damage
	return damage.Base * damage.Growth ^ (order - 1) * (if hot then damage.Hot else 1)
end

-- Part de vie du boss qui vient d'un joueur : tant de coups de sa propre lame
function BossMath.healthOf(order: number, cfg: any): number
	return cfg.Health.HitsPerPlayer * BossMath.damage(order, false, cfg)
end

-- Un joueur part : sa part s'en va, et la barre garde la même proportion. Rend la vie et la vie pleine
function BossMath.withoutPart(health: number, full: number, part: number): (number, number)
	local left = math.max(full - part, 0)
	return if full > 0 then health * left / full else 0, left
end

-- Cadence des coups : une réserve qui se remplit d'un coup par Interval. Le réseau peut en livrer `Burst` d'un bloc,
-- sans que personne ne frappe plus vite sur la durée
function BossMath.takeSwing(bucket: { Tokens: number, At: number }, now: number, cfg: any): boolean
	local swing = cfg.Swing
	bucket.Tokens = math.min(bucket.Tokens + math.max(now - bucket.At, 0) / swing.Interval, swing.Burst)
	bucket.At = now
	if bucket.Tokens < 1 - 1e-6 then
		return false
	end
	bucket.Tokens = math.max(bucket.Tokens - 1, 0)
	return true
end

local function apart(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

----------------------------------------------------------------------------------------------------
-- La main et l'épée : ce qu'on frappe

local function smooth(u: number): number
	local x = math.clamp(u, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Ce que cette attaque occupe : la main, l'épée, les deux (il écarte les bras pour tirer), ou rien
function BossMath.limbsOf(kind: string): { string }
	if kind == "Beam" then
		return { "Hand", "Sword" }
	elseif kind == "Claw" then
		return { "Hand" }
	end
	return if kind == "Sword" or kind == "Shock" then { "Sword" } else {}
end

-- Heure à laquelle ce bras est de retour de sa dernière attaque
function BossMath.freeAt(limbs: Limbs, name: string, cfg: any): number
	local attack = limbs[name]
	if not attack then
		return -math.huge
	elseif attack.Kind == "Shock" then
		return attack.StartAt + cfg.Overheat.After + cfg.Overheat.Seconds -- il se relève
	elseif attack.Kind == "Beam" then
		return attack.StartAt + cfg.Beam.Back
	end
	return attack.StartAt + cfg[attack.Kind].Stuck + cfg[attack.Kind].Back
end

-- La main à cette heure : place, hauteur (part de Hand.Lift), et coincée ou non
function BossMath.handAt(limbs: Limbs, time: number, cfg: any): (Spot, number, boolean)
	local claw = cfg.Claw
	local home = { X = cfg.Arena.X + cfg.Hand.X, Z = cfg.Arena.Z + cfg.Hand.Z }
	local attack = limbs.Hand
	local since = if attack then time - attack.StartAt else math.huge
	if attack and attack.Kind == "Beam" then
		-- Il écarte les bras : la main quitte l'arène, puis revient à sa place
		local away = math.min((since + cfg.Beam.Warn) / cfg.Beam.Lift, (cfg.Beam.Back - since) / cfg.Beam.Lower)
		return home, smooth(away), false
	end
	if not attack or since < -claw.Warn or since > claw.Stuck + claw.Back then
		return home, 0, false
	end
	if since >= 0 and since <= claw.Stuck then
		return { X = attack.X, Z = attack.Z }, 0, true
	end
	local along, height
	if since < 0 then
		-- Elle se lève, reste en l'air au-dessus de sa cible, puis tombe d'un coup
		local u = 1 + since / claw.Warn
		along = smooth(u / 0.6)
		height = if u < 0.85 then smooth(u / 0.35) else 1 - ((u - 0.85) / 0.15) ^ 2
	else
		local u = (since - claw.Stuck) / claw.Back
		along = 1 - smooth(u)
		height = math.sin(u * math.pi) * 0.5
	end
	return { X = home.X + (attack.X - home.X) * along, Z = home.Z + (attack.Z - home.Z) * along }, height, false
end

-- Geste de l'épée : combien elle est armée au-dessus de la tête, et combien elle est abattue (0 à 1)
function BossMath.swordAt(limbs: Limbs, time: number, cfg: any): (number, number)
	local attack = limbs.Sword
	local move = attack and attack.Kind ~= "Beam" and cfg[attack.Kind]
	local since = if attack then time - attack.StartAt else math.huge
	if not move or since < -move.Warn or since > move.Stuck + move.Back then
		return 0, 0
	elseif since < 0 then
		local u = 1 + since / move.Warn
		return smooth(u / 0.55), math.clamp((u - 0.76) / 0.24, 0, 1) ^ 2
	elseif since <= move.Stuck then
		return 1, 1
	end
	local left = 1 - smooth((since - move.Stuck) / move.Back)
	return 0, left
end

-- Début et fin de la surchauffe d'une onde : le cœur est à portée
function BossMath.hotSpan(attack: Attack, cfg: any): (number, number)
	local from = attack.StartAt + cfg.Overheat.After
	return from + cfg.Overheat.Down, from + cfg.Overheat.Up
end

-- Son corps est-il à terre ?
local function fallen(limbs: Limbs, time: number, cfg: any): boolean
	local attack = limbs.Sword
	if not attack or attack.Kind ~= "Shock" then
		return false
	end
	local from, to = BossMath.hotSpan(attack, cfg)
	return time >= from and time <= to
end

local function fixed(name: string, box: any, weak: boolean, cfg: any): Limb
	return {
		Name = name,
		X = cfg.Arena.X + box.X,
		Z = cfg.Arena.Z + box.Z,
		Axis = { X = 0, Z = 1 },
		HalfWidth = box.Width / 2,
		HalfLength = box.Length / 2,
		Weak = weak,
	}
end

-- Ce qui est au sol à cette heure, et qu'on peut frapper
function BossMath.limbsAt(limbs: Limbs, time: number, cfg: any): { Limb }
	local down: { Limb } = {}
	local at, height, stuck = BossMath.handAt(limbs, time, cfg)
	if height <= cfg.Hand.Low then
		table.insert(down, {
			Name = "Hand",
			X = at.X,
			Z = at.Z,
			Axis = { X = 0, Z = 1 },
			HalfWidth = cfg.Hand.Width / 2,
			HalfLength = cfg.Hand.Length / 2,
			Weak = stuck,
		})
	end
	local attack = limbs.Sword
	local since = if attack then time - attack.StartAt else -1
	if attack and attack.Kind ~= "Beam" and since >= 0 and since <= cfg[attack.Kind].Stuck then
		local blade = cfg.Shock.Blade
		local shock = attack.Kind == "Shock"
		table.insert(down, {
			Name = "Sword",
			X = if shock then cfg.Arena.X + blade.X else attack.X,
			Z = if shock then cfg.Arena.Z + blade.Z else attack.Z,
			Axis = if shock then blade.Axis else attack.Axis,
			HalfWidth = (if shock then blade.Width else cfg.Sword.Blade) / 2,
			HalfLength = (if shock then blade.Length else cfg.Sword.Length) / 2,
			Weak = true,
		})
	end
	if fallen(limbs, time, cfg) then
		table.insert(down, fixed("Heart", cfg.Overheat.Heart, true, cfg))
	end
	return down
end

-- Ce qui barre le passage : la même chose, et le buste quand il est à terre
function BossMath.blocksAt(limbs: Limbs, time: number, cfg: any): { Limb }
	local blocks = BossMath.limbsAt(limbs, time, cfg)
	if fallen(limbs, time, cfg) then
		table.insert(blocks, fixed("Torso", cfg.Overheat.Torso, false, cfg))
	end
	return blocks
end

-- Dans le repère d'un rectangle : le long, puis en travers
local function inside(limb: Limb, x: number, z: number): (number, number)
	local dx, dz = x - limb.X, z - limb.Z
	return dx * limb.Axis.X + dz * limb.Axis.Z, dx * limb.Axis.Z - dz * limb.Axis.X
end

local function outside(limb: Limb, along: number, across: number): Spot
	return {
		X = limb.X + along * limb.Axis.X + across * limb.Axis.Z,
		Z = limb.Z + along * limb.Axis.Z - across * limb.Axis.X,
	}
end

-- Point du bord le plus proche de cet endroit (cet endroit lui-même s'il est dedans), et sa distance
function BossMath.edgeOf(limb: Limb, at: Spot): (Spot, number)
	local along, across = inside(limb, at.X, at.Z)
	local edge = outside(
		limb,
		math.clamp(along, -limb.HalfLength, limb.HalfLength),
		math.clamp(across, -limb.HalfWidth, limb.HalfWidth)
	)
	return edge, apart(at.X, at.Z, edge.X, edge.Z)
end

-- Ce que la lame touche : le plus proche à moins de `reach`, et le point touché. Ce qui compte double passe d'abord
function BossMath.nearestLimb(limbs: Limbs, at: Spot, time: number, reach: number, cfg: any): (Limb?, Spot?)
	local best, bestEdge, bestScore = nil :: Limb?, nil :: Spot?, math.huge
	for _, limb in BossMath.limbsAt(limbs, time, cfg) do
		local edge, distance = BossMath.edgeOf(limb, at)
		local score = distance - (if limb.Weak then reach else 0)
		if distance <= reach and score < bestScore then
			best, bestEdge, bestScore = limb, edge, score
		end
	end
	return best, bestEdge
end

-- Sorties de ce rectangle pour quelqu'un qui est dedans, une par côté (nil : il n'y est pas)
local function exits(limb: Limb, at: Spot, cfg: any): { Spot }?
	local along, across = inside(limb, at.X, at.Z)
	local halfLength, halfWidth = limb.HalfLength + cfg.Hand.Push, limb.HalfWidth + cfg.Hand.Push
	if math.abs(along) >= halfLength - 1e-3 or math.abs(across) >= halfWidth - 1e-3 then
		return nil
	end
	return {
		outside(limb, halfLength, across),
		outside(limb, -halfLength, across),
		outside(limb, along, halfWidth),
		outside(limb, along, -halfWidth),
	}
end

-- Le joueur est dans quelque chose : le point libre le plus proche, dans l'arène (nil : rien ne le gêne). La sortie de l'un peut
-- tomber dans l'autre, le cœur et la main se touchent presque : on cherche alors la sortie suivante
function BossMath.pushOut(blocks: { Limb }, at: Spot, cfg: any): Spot?
	local best, bestCost = nil :: Spot?, math.huge
	local function search(from: Spot, left: number)
		local ways: { Spot }? = nil
		for _, block in blocks do
			ways = ways or exits(block, from, cfg)
		end
		if ways and left > 0 then
			for _, way in ways do
				search(way, left - 1)
			end
		elseif not ways and from ~= at then
			local out = apart(from.X, from.Z, cfg.Arena.X, cfg.Arena.Z)
			local cost = apart(from.X, from.Z, at.X, at.Z) + (if out > cfg.Arena.Radius - 1 then 1000 else 0)
			if cost < bestCost then
				best, bestCost = from, cost
			end
		end
	end
	search(at, 3)
	return best
end

-- Rectangle frappé pour viser ce joueur : son milieu et son sens. Nil si le bras ne va pas jusque-là
function BossMath.slamSpot(kind: string, target: Spot, cfg: any): (Spot?, Spot)
	local arena = cfg.Arena
	if kind == "Claw" then
		local claw = cfg.Claw
		local x, z = target.X - arena.X, target.Z - arena.Z
		local out = apart(x, z, 0, 0)
		if out > claw.Room then
			x, z = x * claw.Room / out, z * claw.Room / out
		end
		local far = apart(x, z, claw.From.X, claw.From.Z)
		if far > claw.Reach then
			x = claw.From.X + (x - claw.From.X) * claw.Reach / far
			z = claw.From.Z + (z - claw.From.Z) * claw.Reach / far
		end
		local spot, axis = { X = arena.X + x, Z = arena.Z + z }, { X = 0, Z = 1 }
		-- Le joueur doit être bien dedans, sinon elle taperait à côté de lui
		local aims = math.abs(target.X - spot.X) < claw.Width * 0.4 and math.abs(target.Z - spot.Z) < claw.Length * 0.4
		return if aims then spot else nil, axis
	end
	local sword = cfg.Sword
	local fromX, fromZ = arena.X + sword.From.X, arena.Z + sword.From.Z
	local distance = apart(target.X, target.Z, fromX, fromZ)
	local axis = { X = (target.X - fromX) / distance, Z = (target.Z - fromZ) / distance }
	local middle = math.clamp(distance + sword.Past, sword.Near, sword.Far) - sword.Length / 2
	return { X = fromX + axis.X * middle, Z = fromZ + axis.Z * middle }, axis
end

----------------------------------------------------------------------------------------------------
-- Attaques

-- Sorte de la prochaine attaque. `last` : la précédente (nil au début) ; `since` : attaques depuis la dernière onde ;
-- `slam` : la dernière fois, la main (Claw) ou l'épée (Sword) ? Elles alternent, avec des éclairs après chacune ;
-- `beam` : ondes passées depuis le dernier rayon (0 : pas encore de rayon)
function BossMath.nextKind(last: string?, since: number, roll: number, slam: string?, beam: number, cfg: any): string
	local attacks = cfg.Attacks
	if last == "Claw" or last == "Sword" then
		return "Bolts"
	end
	if since >= attacks.MostBeforeShock or (since >= attacks.BeforeShock and roll < attacks.ShockChance) then
		-- Un combat a toujours ses rayons : à la longue, il prend la place d'une onde
		return if beam >= attacks.MostBeforeBeam then "Beam" else "Shock"
	end
	if beam > 0 and since >= attacks.BeforeShock and roll < attacks.ShockChance + attacks.BeamChance then
		return "Beam"
	end
	if last == "Bolts" and roll > 1 - attacks.BoltsAgain then
		return "Bolts"
	end
	return if slam == "Claw" then "Sword" else "Claw"
end

-- Temps entre deux attaques, selon la vie qui lui reste (1 : pleine)
function BossMath.every(share: number, cfg: any): number
	local attacks = cfg.Attacks
	return attacks.EveryLow + (attacks.Every - attacks.EveryLow) * math.clamp(share, 0, 1)
end

function BossMath.warn(kind: string, cfg: any): number
	return cfg[kind].Warn
end

-- Heure où l'attaque ne touche plus personne
function BossMath.endsAt(attack: Attack, cfg: any): number
	if attack.Kind == "Shock" then
		return attack.StartAt + (cfg.Shock.To - cfg.Shock.From) / cfg.Shock.Speed
	end
	return attack.StartAt + (if attack.Kind == "Beam" then cfg.Beam.Seconds else 0)
end

-- Rayon de l'anneau à cette heure (nil : pas encore parti, ou fini)
function BossMath.shockRadius(attack: Attack, time: number, cfg: any): number?
	if time < attack.StartAt or time > BossMath.endsAt(attack, cfg) then
		return nil
	end
	return cfg.Shock.From + (time - attack.StartAt) * cfg.Shock.Speed
end

-- Heure à laquelle l'anneau passe à cet endroit
local function passAt(attack: Attack, x: number, z: number, cfg: any): number
	local distance = apart(x, z, attack.X, attack.Z)
	return attack.StartAt + math.max(distance - cfg.Shock.From, 0) / cfg.Shock.Speed
end

-- Cercles d'une volée : un sous chaque joueur, puis d'autres tirés de la graine, qui laissent un passage autour
-- des premiers
function BossMath.boltCircles(attack: Attack, cfg: any): { Spot }
	local bolts, arena = cfg.Bolts, cfg.Arena
	local circles: { Spot } = {}
	for _, target in attack.Targets do
		table.insert(circles, { X = target.X, Z = target.Z })
	end
	local seed = attack.Seed % (LCG_M - 1) + 1
	local function random(): number
		seed = seed * LCG_A % LCG_M
		return seed / LCG_M
	end
	for _ = 1, bolts.Extra do
		for _ = 1, bolts.Tries do
			local angle = random() * math.pi * 2
			local out = math.sqrt(random()) * (arena.Radius - bolts.Radius)
			local x, z = arena.X + math.cos(angle) * out, arena.Z + math.sin(angle) * out
			local free = true
			for _, other in circles do
				free = free and apart(x, z, other.X, other.Z) >= bolts.Radius * 2 + bolts.Gap
			end
			if free then
				table.insert(circles, { X = x, Z = z })
				break
			end
		end
	end
	return circles
end

local function inCircles(circles: { Spot }, x: number, z: number, radius: number): boolean
	for _, circle in circles do
		if apart(x, z, circle.X, circle.Z) < radius then
			return true
		end
	end
	return false
end

-- Sens du rayon à cette heure (vecteur unité) : comme `BossPose.ray`, qui le dessine
function BossMath.beamAxis(attack: Attack, time: number, cfg: any): Spot
	local beam = cfg.Beam
	local share = math.clamp((time - attack.StartAt) / beam.Seconds, 0, 1)
	local angle = math.rad(-beam.Half + 2 * beam.Half * share) * (attack.Way or 1)
	return { X = math.sin(angle), Z = math.cos(angle) }
end

-- Le rayon touche-t-il cet endroit à cette heure ?
local function inBeam(attack: Attack, x: number, z: number, time: number, cfg: any): boolean
	local beam, axis = cfg.Beam, BossMath.beamAxis(attack, time, cfg)
	local dx, dz = x - attack.X, z - attack.Z
	local along = math.clamp(dx * axis.X + dz * axis.Z, 0, beam.Reach)
	return apart(dx, dz, axis.X * along, axis.Z * along) < beam.Radius - beam.Forgive
end

-- Quand le rayon touche quelqu'un qui va de `from` à `to` (nil : jamais). Suivi pas à pas : il ne saute personne
local function beamMeets(attack: Attack, from: Sample, to: Sample, cfg: any): number?
	local first = math.max(from.At, attack.StartAt)
	local last = math.min(to.At, BossMath.endsAt(attack, cfg))
	if last < first or to.At <= from.At then
		return nil
	end
	local steps = math.max(math.ceil((last - first) / BEAM_STEP), 1)
	for step = 0, steps do
		local time = first + (last - first) * step / steps
		local u = (time - from.At) / (to.At - from.At)
		if inBeam(attack, from.X + (to.X - from.X) * u, from.Z + (to.Z - from.Z) * u, time, cfg) then
			return time
		end
	end
	return nil
end

-- Est-on dans la zone d'une attaque qui tombe d'un coup (Bolts, Claw, Sword, Charge) ?
local function inZone(attack: Attack, circles: { Spot }, x: number, z: number, cfg: any): boolean
	if attack.Kind == "Bolts" then
		return inCircles(circles, x, z, cfg.Bolts.Radius - cfg.Bolts.Forgive)
	end
	local zone, axis = cfg[attack.Kind], attack.Axis
	local dx, dz = x - attack.X, z - attack.Z
	return math.abs(dx * axis.X + dz * axis.Z) < (attack.Length or zone.Length) / 2 - zone.Forgive
		and math.abs(dx * axis.Z - dz * axis.X) < zone.Width / 2 - zone.Forgive
end

----------------------------------------------------------------------------------------------------
-- Jugement chez le joueur

function BossMath.newJudge(attack: Attack, cfg: any): Judge
	return { Circles = if attack.Kind == "Bolts" then BossMath.boltCircles(attack, cfg) else {} }
end

-- L'attaque a-t-elle touché quelqu'un qui allait de `from` à `to` ? L'anneau est suivi d'un bout à l'autre de
-- l'image : il ne saute pas par-dessus un joueur dont le jeu rame
local function touches(judge: Judge, attack: Attack, from: Sample, to: Sample, cfg: any): boolean
	if to.At < attack.StartAt or from.At > BossMath.endsAt(attack, cfg) then
		return false
	end
	if attack.Kind == "Beam" then
		return beamMeets(attack, from, to, cfg) ~= nil
	end
	if attack.Kind ~= "Shock" then
		-- L'éclair, ou la main, tombe d'un coup : seule compte la place à cette heure
		if from.At >= attack.StartAt then
			return false
		end
		local u = (attack.StartAt - from.At) / (to.At - from.At)
		local x, z = from.X + (to.X - from.X) * u, from.Z + (to.Z - from.Z) * u
		return inZone(attack, judge.Circles, x, z, cfg)
	end
	local half = cfg.Shock.Width / 2 + cfg.Shock.Body
	local function gap(sample: Sample): number
		local radius = cfg.Shock.From + math.max(sample.At - attack.StartAt, 0) * cfg.Shock.Speed
		return radius - math.max(apart(sample.X, sample.Z, attack.X, attack.Z), cfg.Shock.From)
	end
	local a, b = gap(from), gap(to)
	return math.max(a, b) >= -half and math.min(a, b) <= half
end

-- Hauteur des pieds au-dessus du sol de l'arène, à partir du milieu du perso
function BossMath.feet(rootY: number, rootHeight: number, hipHeight: number, cfg: any): number
	return rootY - rootHeight / 2 - hipHeight - cfg.Arena.Y
end

-- Assez haut pour laisser passer l'onde dessous
local function above(attack: Attack, sample: Sample, clear: number): boolean
	return attack.Kind == "Shock" and (sample.Y or 0) >= clear
end

-- Une image de plus. Rend le résultat dès qu'il est connu, une seule fois ; nil tant qu'il ne l'est pas
function BossMath.judge(judge: Judge, attack: Attack, frame: Frame, cfg: any): Outcome?
	if judge.Outcome then
		return nil
	end
	local from, to = frame.From, frame.To
	local rollAt, rollFrom = frame.RollAt, frame.RollFrom
	local safe = rollAt ~= nil and to.At >= rollAt and from.At <= rollAt + cfg.Roll.Safe
	local touched = touches(judge, attack, from, to, cfg)
	-- Partir en roulant dans le sens de l'anneau ou du rayon : il passe là où l'on était, c'est esquivé aussi
	if not touched and safe and rollFrom and (attack.Kind == "Shock" or attack.Kind == "Beam") then
		touched = touches(
			judge,
			attack,
			{ At = from.At, X = rollFrom.X, Z = rollFrom.Z },
			{ At = to.At, X = rollFrom.X, Z = rollFrom.Z },
			cfg
		)
	end
	-- En l'air au-dessus d'elle : c'est esquivé, comme une roulade
	local clear = cfg.Shock.Clear
	local over = above(attack, from, clear) or above(attack, to, clear)
	local outcome: Outcome? = nil
	local since = judge.TouchedAt
	if touched and not since then
		if from.At < frame.SafeUntil then
			outcome = "Safe"
		elseif safe or over then
			outcome = "Dodge"
		else
			judge.TouchedAt = to.At
		end
	elseif since then
		if over or (rollAt and rollAt >= since - cfg.Judge.LateGrace) then
			outcome = "Dodge" -- appuyé juste après le contact : le doute profite au joueur
		elseif to.At >= since + cfg.Judge.LateGrace then
			outcome = "Hit"
		end
	elseif to.At > BossMath.endsAt(attack, cfg) then
		outcome = "Dodge"
	end
	judge.Outcome = outcome
	return outcome
end

----------------------------------------------------------------------------------------------------
-- Vérification du serveur

-- Trajet pris en compte en plus de la marge
function BossMath.margin(ping: number, cfg: any): number
	return cfg.Judge.Margin + math.clamp(ping, 0, cfg.Judge.MaxPing)
end

-- Le joueur ne s'est pas dit touché : est-ce crédible ? `history` : ses positions, dans l'ordre ; `rolls` : heures de ses
-- roulades acceptées ; `safes` : débuts de ses protections. « Hit » seulement s'il n'avait aucun moyen d'y échapper,
-- même `margin` secondes plus tôt ou plus tard
function BossMath.verdict(
	attack: Attack,
	history: { Sample },
	rolls: { number },
	safes: { number },
	margin: number,
	cfg: any
): Outcome
	-- Quand l'attaque a pu l'atteindre
	local first, last = math.huge, -math.huge
	local ahead = 0 -- roulade en fuyant devant l'attaque : elle se termine avant d'être rattrapée
	if attack.Kind == "Beam" then
		-- Le même trajet, un peu plus tôt ou plus tard : s'il lui échappe une seule fois, le doute profite au joueur
		for shift = -BEAM_SHIFTS, BEAM_SHIFTS do
			local late = margin * shift / BEAM_SHIFTS
			local met: number?, at: Sample? = nil, nil
			for index = 2, #history do
				local a, b = history[index - 1], history[index]
				met = beamMeets(
					attack,
					{ At = a.At + late, X = a.X, Z = a.Z },
					{ At = b.At + late, X = b.X, Z = b.Z },
					cfg
				)
				if met then
					at = b
					break
				end
			end
			if not met or not at then
				return "Dodge"
			end
			first, last = math.min(first, met), math.max(last, met)
			-- Vitesse du rayon là où il l'a rattrapé
			local turning = math.rad(2 * cfg.Beam.Half) / cfg.Beam.Seconds
			local out = math.max(apart(at.X, at.Z, attack.X, attack.Z), cfg.Beam.Radius)
			ahead = math.max(ahead, cfg.Roll.Distance / (turning * out))
		end
	elseif attack.Kind ~= "Shock" then
		local circles = if attack.Kind == "Bolts" then BossMath.boltCircles(attack, cfg) else {}
		local seen = false
		for _, sample in history do
			if math.abs(sample.At - attack.StartAt) <= margin then
				seen = true
				if not inZone(attack, circles, sample.X, sample.Z, cfg) then
					return "Dodge"
				end
			end
		end
		if not seen then
			return "Dodge"
		end
		first, last = attack.StartAt, attack.StartAt
	else
		for _, sample in history do
			local at = passAt(attack, sample.X, sample.Z, cfg)
			if math.abs(sample.At - at) <= margin then
				if at > BossMath.endsAt(attack, cfg) then
					return "Dodge" -- l'anneau s'éteint avant d'arriver là
				end
				-- Les positions reçues ne tombent pas juste au plus haut du saut : la moitié suffit
				if above(attack, sample, cfg.Shock.Clear / 2) then
					return "Dodge"
				end
				first, last = math.min(first, at), math.max(last, at)
			end
		end
		if last < first then
			return "Dodge"
		end
	end
	local touch = cfg.Touch
	for _, at in safes do
		if at <= last + margin and at + touch.Stun + touch.Protect >= first - margin then
			return "Safe"
		end
	end
	if attack.Kind == "Shock" then
		ahead = cfg.Roll.Distance / cfg.Shock.Speed
	end
	for _, at in rolls do
		if at <= last + margin and at + cfg.Roll.Safe >= first - margin - ahead then
			return "Dodge"
		end
	end
	return "Hit"
end

----------------------------------------------------------------------------------------------------
-- Score et œuf

-- Score sur 100, puis ses deux parts : les coups et les esquives
function BossMath.score(hits: number, dodged: number, attacks: number, cfg: any): (number, number, number)
	local score = cfg.Score
	local forHits = math.round(score.Hits * math.min(1, hits / score.FullHits))
	local share = if attacks > 0 then dodged / attacks else 0
	local forDodges = math.round(score.Dodges * share * math.min(1, hits / score.HitsForDodges))
	return forHits + forDodges, forHits, forDodges
end

-- Les animaux du boss se voient-ils dans l'Index ? Jamais avant l'event : `nextAt` est la prochaine ouverture du portail (0 :
-- pas dans le lobby). Après l'event, ils y restent ; et toujours pour celui qui en a déjà un
function BossMath.revealed(now: number, nextAt: number, owned: boolean, cfg: any): boolean
	return owned or nextAt > 0 or now >= cfg.EndsAt
end

-- L'animal de 2027 qui sort de cet œuf. Un seul tirage : les chances se suivent, elles ne se mangent pas entre elles ; ce qui
-- reste va au premier. Boss enfui : jamais ceux que les victoires garantissent
function BossMath.draw(egg: string, won: boolean, roll: number, pets: { any }): string
	local from = 0
	for _, pet in pets do
		if won or not pet.Wins then
			from += pet.Chances[egg] or 0
			if roll < from then
				return pet.Id
			end
		end
	end
	return pets[1].Id
end

-- Fin d'un combat : sa nouvelle sauvegarde, l'œuf gagné (nil : score trop bas), l'animal de 2027 qu'il contient, et la
-- mutation que cet animal a au moins (celui qui est garanti ; nil : comme l'œuf).
-- `roll` : tirage de ces animaux, entre 0 et 1
function BossMath.reward(
	save: Save,
	score: number,
	won: boolean,
	day: number,
	roll: number,
	cfg: any
): (Save, string?, string?, string?)
	-- L'horloge d'un autre serveur peut être un peu en retard : on ne revient jamais au jour d'avant
	local newDay = day > save.Day
	local new: Save = {
		Day = if newDay then day else save.Day,
		Big = if newDay then 0 else save.Big,
		Wins = save.Wins,
		Given = table.clone(save.Given or {}),
	}
	local egg = cfg.Eggs[1]
	if score < egg.Score then
		return new, nil, nil, nil
	end
	if not won then
		return new, egg.Id, BossMath.draw(egg.Id, false, roll, cfg.Pets), nil
	end
	new.Wins += 1
	for _, better in cfg.Eggs do
		if score >= better.Score and (not better.Big or new.Big < cfg.BigPerDay) then
			egg = better
		end
	end
	if egg.Big then
		new.Big += 1
	end
	for _, pet in cfg.Pets do
		if pet.Wins and new.Wins >= pet.Wins and not new.Given[pet.Id] then
			new.Given[pet.Id] = true
			return new, egg.Id, pet.Id, pet.Mutation
		end
	end
	return new, egg.Id, BossMath.draw(egg.Id, true, roll, cfg.Pets), nil
end

return BossMath
