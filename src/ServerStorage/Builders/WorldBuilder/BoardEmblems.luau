--!strict
-- Emblèmes en briques au-dessus des classements du lobby (doc 03 §5) : une liasse, une cible, un œuf couronné. On sait de
-- loin ce que chaque panneau classe. Dessinés ligne par ligne, vus de face ; les cases voisines de même lettre font un
-- seul bloc, et une silhouette encre déborde derrière.

local BoardEmblems = {}

type Ink = { Color: string, Out: number? } -- Out : avancée vers le joueur, en studs
type Emblem = { Rows: { string }, Inks: { [string]: Ink } }

local EMBLEMS: { [string]: Emblem } = {
	Cash = {
		Rows = {
			"LLLLLYYYLLLLL",
			"LGGGGYYYGGGGL",
			"LGLLGYYYGLLGL",
			"LGLLGYYYGLLGL",
			"LGGGGYYYGGGGL",
			"LLLLLYYYLLLLL",
			"DDDDDOOODDDDD",
			"GGGGGYYYGGGGG",
			"DDDDDOOODDDDD",
		},
		Inks = {
			L = { Color = "#7CF07F" },
			G = { Color = "#25A83A" },
			D = { Color = "#0B7A1E" },
			Y = { Color = "#FFD23F", Out = 0.2 },
			O = { Color = "#E89A00", Out = 0.2 },
		},
	},
	Range = {
		Rows = {
			"...RRRRR...",
			".RRRRRRRRR.",
			".RRWWWWWRR.",
			"RRWWWWWWWRR",
			"RRWWCCCWWRR",
			"RRWWCCCWWRR",
			"RRWWCCCWWRR",
			"RRWWWWWWWRR",
			".RRWWWWWRR.",
			".RRRRRRRRR.",
			"...RRRRR...",
		},
		Inks = {
			R = { Color = "#FF3B4E" },
			W = { Color = "#FFF8EC", Out = 0.15 },
			C = { Color = "#FF3B4E", Out = 0.4 },
		},
	},
	Catch = {
		Rows = {
			"Y..Y..Y",
			"YYYYYYY",
			"OOOOOOO",
			".PPPPP.",
			"PPPPPPP",
			"LPPLPPL",
			"PLLPLLP",
			"PPPPPPP",
			"PYPYPYP",
			"VPPPPPV",
			".VVVVV.",
		},
		Inks = {
			Y = { Color = "#FFD23F", Out = 0.25 },
			O = { Color = "#E89A00", Out = 0.25 },
			P = { Color = "#A24BFF" },
			V = { Color = "#7024D6" },
			L = { Color = "#E6CCFF", Out = 0.15 },
		},
	},
}

-- Hauteur d'un emblème, en studs
function BoardEmblems.height(id: string, unit: number): number
	return #EMBLEMS[id].Rows * unit
end

-- Pose l'emblème debout sur `cf` (milieu du dessous, -Z vers le joueur)
function BoardEmblems.build(parent: Instance, id: string, cf: CFrame, look: any, ctx: any)
	local G, Kit = ctx.Geometry, ctx.Kit
	local emblem = EMBLEMS[id]
	local unit, depth, outline = look.Unit, look.Depth, look.Outline
	local list = {}
	local rows = #emblem.Rows
	for row, line in emblem.Rows do
		local y = (rows - row) * unit
		local columns = #line
		-- Vu de face, la gauche du dessin est du côté +X
		local function x(first: number, last: number): number
			return (columns / 2 - (first + last - 1) / 2) * unit
		end
		local from = 1
		while from <= columns do
			local letter = string.sub(line, from, from)
			local to = from
			while to < columns and string.sub(line, to + 1, to + 1) == letter do
				to += 1
			end
			local ink = emblem.Inks[letter]
			if ink then
				local out = ink.Out or 0
				table.insert(list, { x(from, to), y, -out / 2, (to - from + 1) * unit, unit, depth + out, ink.Color })
			end
			from = to + 1
		end
		-- Silhouette : chaque suite de cases pleines, élargie du contour
		for first, filled in string.gmatch(line, "()([^%.]+)") do
			local start = tonumber(first) :: number
			local width = #filled
			table.insert(list, {
				x(start, start + width - 1),
				y - outline,
				depth / 2,
				width * unit + outline * 2,
				unit + outline * 2,
				0.3,
				ctx.Biomes.Props.Ink,
			})
		end
	end
	Kit.blocks(G, parent, cf, list, Kit.SOFT)
end

return BoardEmblems
