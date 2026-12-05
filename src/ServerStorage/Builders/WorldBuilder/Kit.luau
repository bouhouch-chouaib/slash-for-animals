--!strict
-- Kit du décor en blocs : nuances d'une couleur de la palette, variation de teinte d'un bloc à
-- l'autre (doc 03 §1), listes de blocs posées dans un repère local.

local Kit = {}

export type Tone = string | Color3

-- Détail sans collision ni ombre (léger pour le moteur)
Kit.DECOR = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
-- Détail sans collision, mais qui porte une ombre
Kit.SOFT = { CanCollide = false, CanQuery = false, CanTouch = false }
Kit.NEON = {
	Material = Enum.Material.Neon,
	CanCollide = false,
	CanQuery = false,
	CanTouch = false,
	CastShadow = false,
}

function Kit.color(tone: Tone): Color3
	return if typeof(tone) == "string" then Color3.fromHex(tone) else tone
end

-- Nuance : amount > 0 éclaircit vers le blanc, amount < 0 assombrit
function Kit.shade(tone: Tone, amount: number): Color3
	local color = Kit.color(tone)
	if amount >= 0 then
		return color:Lerp(Color3.new(1, 1, 1), amount)
	end
	return color:Lerp(Color3.new(0, 0, 0), -amount)
end

-- Même couleur, luminosité décalée au hasard de ±amount
function Kit.vary(tone: Tone, rng: Random, amount: number): Color3
	local h, s, v = Kit.color(tone):ToHSV()
	return Color3.fromHSV(h, s, math.clamp(v * (1 + rng:NextNumber(-amount, amount)), 0, 1))
end

-- Pose une liste de blocs dans le repère `cf`. Un bloc = { cx, y0, cz, sx, sy, sz, couleur, nom?,
-- propriétés? } : centre en X et Z, dessous en y0. `scale` grossit le tout.
function Kit.blocks(
	G: any,
	parent: Instance,
	cf: CFrame,
	list: { any },
	props: { [string]: any }?,
	scale: number?
): { Part }
	local k = scale or 1
	local parts = {}
	for _, b in list do
		table.insert(
			parts,
			G.box(
				parent,
				b[8] or "Block",
				Vector3.new(b[4], b[5], b[6]) * k,
				cf * CFrame.new(b[1] * k, (b[2] + b[5] / 2) * k, b[3] * k),
				b[7],
				b[9] or props
			)
		)
	end
	return parts
end

return Kit
