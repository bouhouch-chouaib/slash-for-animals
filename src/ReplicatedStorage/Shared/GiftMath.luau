--!strict
-- Les cadeaux d'un passage du traîneau (Config/Gifts) : leur sorte, leur place, et où ils sont à une heure donnée. Module
-- pur, sans require. Tout dépend de l'heure du passage : le serveur et chaque joueur trouvent exactement les mêmes.

type Kind = { Id: string, Share: number, Animal: number, Candy: { number }, Size: number }
type Entry = { Id: string, Stage: number, Chance: { [string]: number } }
export type Rng = () -> number
export type Gift = {
	Key: string,
	Kind: string,
	Zone: number, -- biome ; 0 : dans le lobby
	X: number,
	Y: number, -- hauteur du bas du paquet, une fois arrivé
	Z: number,
	StartsAt: number, -- heure du passage
	Phase: number, -- de 0 à 1, pour que tous ne bougent pas ensemble
}
export type Content = { Candy: number, Animal: string?, OneIn: number }

local GiftMath = {}

local PREFIX = "gift:"
local MODULUS, FACTOR = 2147483647, 48271 -- suite de nombres identique partout, sans dépendre de Random

function GiftMath.isKey(key: any): boolean
	return type(key) == "string" and string.sub(key, 1, #PREFIX) == PREFIX
end

function GiftMath.kind(roll: number, kinds: { Kind }): Kind
	for _, kind in kinds do
		if roll < kind.Share then
			return kind
		end
		roll -= kind.Share
	end
	return kinds[1]
end

-- Tous les cadeaux d'un passage. `zones` : biomes ouverts ; `span` : début et fin d'un biome (studs depuis l'entrée du
-- couloir) ; `floor` : hauteur du sol du lobby
function GiftMath.layout(
	startsAt: number,
	cfg: any,
	zones: number,
	span: (zone: number) -> (number, number),
	floor: number
): { Gift }
	local pass = math.floor(startsAt)
	local state = pass % (MODULUS - 1) + 1
	local function draw(): number
		state = state * FACTOR % MODULUS
		return state / MODULUS
	end
	for _ = 1, 4 do -- deux passages voisins ne se ressemblent plus
		draw()
	end
	local list: { Gift } = {}
	local function add(zone: number, x: number, y: number, z: number)
		table.insert(list, {
			Key = `{PREFIX}{pass}:{#list + 1}`,
			Kind = GiftMath.kind(draw(), cfg.Kinds).Id,
			Zone = zone,
			X = x,
			Y = y,
			Z = z,
			StartsAt = startsAt,
			Phase = draw(),
		})
	end

	local spots = table.clone(cfg.Lobby.Spots)
	for _ = 1, math.min(cfg.Lobby.Count, #spots) do
		local spot = table.remove(spots, math.floor(draw() * #spots) + 1) :: { number }
		add(0, spot[1], floor, spot[2])
	end
	local lane = cfg.Lane
	for zone = 1, zones do
		local from, to = span(zone)
		-- Un par tranche du biome, d'un côté puis de l'autre : jamais deux au même endroit
		local slice = (to - from - 2 * lane.Margin) / lane.PerZone
		local side = if draw() < 0.5 then -1 else 1
		for index = 1, lane.PerZone do
			local z = from + lane.Margin + (index - 0.5 + (draw() - 0.5) * 0.7) * slice
			local x = side * lane.Aside * (0.25 + 0.75 * draw())
			add(zone, x, lane.Height[1] + (lane.Height[2] - lane.Height[1]) * draw(), -z)
			side = -side
		end
	end
	return list
end

-- Où est le bas du paquet à cette heure, et s'il est arrivé. nil : pas encore lâché
function GiftMath.at(gift: Gift, time: number, cfg: any): (number?, number, number, boolean)
	local fall = cfg.Fall
	local since = time - gift.StartsAt - fall.Delay - gift.Phase * 1.5
	if since < 0 then
		return nil, 0, 0, false
	end
	local left = math.clamp(1 - since / fall.Seconds, 0, 1)
	local x, y, z = gift.X, gift.Y + fall.From * left, gift.Z
	local swing = math.sin((since / fall.SwaySeconds + gift.Phase) * 2 * math.pi)
	if gift.Zone > 0 then
		y += cfg.Lane.Bob.Height * math.sin((since / cfg.Lane.Bob.Seconds + gift.Phase) * 2 * math.pi)
		x += swing * fall.Sway * 0.5
	else
		x += swing * fall.Sway * math.min(left * 3, 1) -- posé, il ne se balance plus
	end
	return x, y, z, left == 0
end

-- Où retombent les bonbons d'un cadeau tranché : `count` points autour de lui, bien répartis, entre deux distances
function GiftMath.spill(count: number, ring: { number }, turn: number): { { X: number, Z: number } }
	local list = {}
	for index = 1, count do
		local angle = turn + index * math.pi * (3 - math.sqrt(5))
		local far = ring[1] + (ring[2] - ring[1]) * math.sqrt((index - 0.5) / count)
		table.insert(list, { X = math.cos(angle) * far, Z = math.sin(angle) * far })
	end
	return list
end

-- Hauteur du son du n-ième sucre d'orge ramassé d'affilée (vitesse de lecture) : il monte la gamme, puis reste en haut
function GiftMath.note(index: number, notes: { number }, octaves: number): number
	local step = math.clamp(index, 1, #notes * octaves) - 1
	return 2 ^ ((notes[step % #notes + 1] + 12 * (step // #notes)) / 12)
end

-- Combien d'animaux différents de l'event ce joueur a trouvés
function GiftMath.found(found: { [string]: boolean }, animals: { Entry }): number
	local count = 0
	for _, entry in animals do
		if found[entry.Id] then
			count += 1
		end
	end
	return count
end

-- La récompense de quête à prendre maintenant (son numéro), ou nil : toujours la suivante
function GiftMath.claimable(found: { [string]: boolean }, claimed: number, animals: { Entry }, steps: number): number?
	local step = claimed + 1
	return if step <= steps and GiftMath.found(found, animals) >= step then step else nil
end

-- Les animaux possibles à cette étape de l'event et leur chance (somme : 1)
function GiftMath.chances(kind: string, stage: number, animals: { Entry }): { { Id: string, P: number } }
	local total = 0
	local list = {}
	for _, entry in animals do
		if entry.Stage <= stage then
			local p = entry.Chance[kind] or 0
			total += p
			table.insert(list, { Id = entry.Id, P = p })
		end
	end
	for _, entry in list do
		entry.P /= total
	end
	return list
end

-- Ce qu'il y a dedans : un animal, ou des sucres d'orge
function GiftMath.content(kind: Kind, stage: number, animals: { Entry }, rng: Rng): Content
	if rng() >= kind.Animal then
		local low, high = kind.Candy[1], kind.Candy[2]
		return { Candy = low + math.min(math.floor(rng() * (high - low + 1)), high - low), Animal = nil, OneIn = 1 }
	end
	local list = GiftMath.chances(kind.Id, stage, animals)
	local roll = rng()
	for _, entry in list do
		if roll < entry.P then
			return { Candy = 0, Animal = entry.Id, OneIn = 1 / entry.P }
		end
		roll -= entry.P
	end
	return { Candy = 0, Animal = list[1].Id, OneIn = 1 / list[1].P }
end

return GiftMath
