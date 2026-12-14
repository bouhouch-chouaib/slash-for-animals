--!strict
-- Positions du hub et du couloir, calculées à partir de Config/World et Config/Zones.
-- Module pur (nombres seulement, pas de Vector3) : utilisé par le constructeur du greybox,
-- par les services (plots, lancement) et testé hors de Studio.
-- Repère : entrée du canyon à l'origine, couloir vers -Z, distance d = -Z.

export type BandInfo = { zoneIndex: number, tone: number } -- tone : 1 ou 2 (bandes A / B)

local WorldLayout = {}

-- Centre X du plot n° i, dans la rangée centrée sur l'axe du canyon
function WorldLayout.plotX(i: number, count: number, spacing: number): number
	return (i - (count + 1) / 2) * spacing
end

-- Ordre d'attribution des plots : ceux du centre d'abord, puis de part et d'autre (6 plots : 3, 4, 2, 5, 1, 6)
function WorldLayout.plotOrder(count: number): { number }
	local middle = (count + 1) / 2
	local order = {}
	for i = 1, count do
		order[i] = i
	end
	table.sort(order, function(a, b)
		local da, db = math.abs(a - middle), math.abs(b - middle)
		return if da == db then a < b else da < db
	end)
	return order
end

-- Hauteur du dessus de la terrasse n° k (0 = haut de la falaise, count = plateau)
function WorldLayout.terraceTop(k: number, cliffHeight: number, wallHeight: number, count: number): number
	return cliffHeight + k * (wallHeight - cliffHeight) / count
end

-- Début et fin de la zone n° i, en distance depuis la tête du canyon
function WorldLayout.zoneSpan(zoneIndex: number, zoneLength: number): (number, number)
	return (zoneIndex - 1) * zoneLength, zoneIndex * zoneLength
end

function WorldLayout.laneLength(zoneLength: number, lastIndex: number): number
	return zoneLength * lastIndex
end

-- Zone et ton d'une bande de sol. Autour d'une frontière, sur `transition` studs,
-- les bandes alternent entre les deux biomes.
function WorldLayout.band(
	bandIndex: number,
	bandWidth: number,
	zoneLength: number,
	transition: number,
	lastIndex: number
): BandInfo
	local center = (bandIndex + 0.5) * bandWidth
	local zoneIndex = math.clamp(math.floor(center / zoneLength) + 1, 1, lastIndex)
	local boundary = math.floor(center / zoneLength + 0.5) * zoneLength
	local boundaryZone = boundary / zoneLength -- la frontière sépare boundaryZone et boundaryZone + 1
	if boundaryZone >= 1 and boundaryZone < lastIndex and math.abs(center - boundary) < transition / 2 then
		return { zoneIndex = if bandIndex % 2 == 0 then boundaryZone else boundaryZone + 1, tone = 1 }
	end
	return { zoneIndex = zoneIndex, tone = bandIndex % 2 + 1 }
end

-- Distances des grottes dans une zone, sur un côté (+1 / -1) : un groupe centré dans la zone, à
-- `clearance` au moins des arches-portails, et décalé de `stagger` d'un mur à l'autre
function WorldLayout.caveOffsets(
	zoneLength: number,
	spacing: number,
	clearance: number,
	stagger: number,
	side: number
): { number }
	local offsets = {}
	local room = zoneLength - 2 * clearance - stagger
	if room < 0 then
		return offsets
	end
	local count = math.floor(room / spacing) + 1
	local first = (zoneLength - (count - 1) * spacing) / 2 - (if side > 0 then stagger else -stagger) / 2
	for i = 0, count - 1 do
		table.insert(offsets, first + i * spacing)
	end
	return offsets
end

return WorldLayout
