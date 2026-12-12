--!strict
-- Traînée d'un coup de lame (réglages : Config/BladeAuras.Trail, couleurs : Config/BladeAuras.Edges). Une seule
-- matière unie, qui couvre exactement ce que le tranchant vient de balayer, et s'affine vers la pointe en
-- s'éloignant. Le Trail de Roblox relie les images par des segments droits : un coup rapide (40° par image)
-- devient un polygone. Ici chaque image est reliée à la suivante par un Beam courbe : l'arc reste rond.
-- Effet local.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BladeAuras = require(ReplicatedStorage.Config.BladeAuras)

export type BladeTrail = {
	SetEnabled: (self: BladeTrail, on: boolean) -> (),
	SetBoost: (self: BladeTrail, on: boolean) -> (),
	SetLength: (self: BladeTrail, scale: number) -> (),
	Step: (self: BladeTrail, dt: number) -> (), -- à chaque image, une fois la lame posée
	Destroy: (self: BladeTrail) -> (),
}

-- Une position passée de la lame, et son âge
type Sample = { Base: Vector3, Tip: Vector3, Age: number, Force: number } -- Force : 0 au calme, 1 dans un coup

local BladeTrail = {}

local STEP = 1 / 70 -- âge minimum entre deux positions gardées (secondes) : pas plus à 144 images par seconde

-- Valeur à la part `u` (0 à 1) d'une liste répartie à intervalles réguliers : indice de départ et reste
local function spot(count: number, u: number): (number, number)
	local at = math.clamp(u, 0, 1) * (count - 1)
	local index = math.min(math.floor(at), count - 2)
	return index + 1, at - index
end

-- Sens du mouvement à chaque position (vecteurs unitaires, du passé vers le présent), de la plus récente à la
-- plus ancienne : la tangente du cercle qui passe par ses voisines. Zéro là où la lame fait demi-tour
function BladeTrail.ways(centers: { Vector3 }): { Vector3 }
	local count = #centers
	local ways: { Vector3 } = {}
	local function step(index: number): (Vector3, number)
		local run = centers[index] - centers[index + 1]
		return if run.Magnitude > 1e-4 then run.Unit else Vector3.zero, run.Magnitude
	end
	for index = 2, count - 1 do
		local newer, newerLength = step(index - 1)
		local older, olderLength = step(index)
		local way = newer * olderLength + older * newerLength
		ways[index] = if newer:Dot(older) > 0 and way.Magnitude > 1e-5 then way.Unit else Vector3.zero
	end
	-- Aux deux bouts, l'arc garde la même courbure
	local function mirror(way: Vector3, along: Vector3): Vector3
		return if way.Magnitude > 0 then along * (2 * way:Dot(along)) - way else along
	end
	if count >= 2 then
		ways[1] = mirror(ways[2] or Vector3.zero, (step(1)))
		ways[count] = mirror(if count > 2 then ways[count - 1] else Vector3.zero, (step(count - 1)))
	end
	return ways
end

-- `from` et `to` : bouts du tranchant dans le repère de `root` (garde, pointe)
function BladeTrail.new(root: BasePart, from: Vector3, to: Vector3, hexes: { string }): BladeTrail
	local cfg = BladeAuras.Trail
	local full = (to - from).Magnitude

	local holder = Instance.new("Part")
	holder.Name = "BladeTrail"
	holder.Transparency = 1
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.CastShadow = false
	holder.CFrame = CFrame.identity
	holder.Parent = root

	local points: { Attachment } = {}
	local beams: { Beam } = {}
	local samples: { Sample } = {} -- de la plus récente à la plus ancienne
	local colors: { Color3 } = {}
	local enabled = false
	local length, boosted = 1, false
	local life = cfg.Seconds

	for _, hex in hexes do
		table.insert(colors, Color3.fromHex(hex))
	end
	if #colors == 1 then
		table.insert(colors, colors[1])
	end

	local function setLife()
		life = cfg.Seconds * length * (if boosted then cfg.BoostLength else 1)
	end

	local function pointAt(index: number): Attachment
		local point = points[index]
		if not point then
			point = Instance.new("Attachment")
			point.Parent = holder
			points[index] = point
		end
		return point
	end

	-- Le Beam `index` relie la position `index` (la plus récente des deux) à la suivante
	local function beamAt(index: number): Beam
		local beam = beams[index]
		if not beam then
			beam = Instance.new("Beam")
			beam.Attachment0 = pointAt(index + 1)
			beam.Attachment1 = pointAt(index)
			beam.FaceCamera = false -- sa largeur reste dans le plan de la lame
			beam.Segments = cfg.Segments
			-- Pas de texture : en mouvement rapide, le Beam la lit de travers et laisse un jour entre deux morceaux
			beam.LightInfluence = 0
			beam.LightEmission = 0 -- aplat : ajoutée à l'herbe verte, la couleur virerait au jaune
			beam.Enabled = false
			beam.Parent = holder
			beams[index] = beam
		end
		return beam
	end

	local function record(dt: number)
		for _, sample in samples do
			sample.Age += dt
		end
		-- La plus vieille gardée dépasse la durée : la queue finit toujours en pointe
		while #samples >= 2 and samples[#samples - 1].Age >= life do
			table.remove(samples)
		end
		if #samples == 1 and samples[1].Age >= life then
			table.clear(samples)
		end
		if not enabled then
			return
		end
		local here = root.CFrame
		local now: Sample = { Base = here * from, Tip = here * to, Age = 0, Force = 0 }
		local newest, before = samples[1], samples[2]
		if newest and (newest.Tip - now.Tip).Magnitude > cfg.Jump then
			table.clear(samples) -- perso déplacé d'un coup
		elseif newest and before and before.Age < STEP then
			table.remove(samples, 1)
		end
		local past, older = samples[1], samples[2]
		if past and older then
			-- Les animations font parfois rouler le poignet pendant une image, et la lame part de côté : on saute
			-- cette position, sinon l'arc se plie en deux
			local away, back = past.Tip - older.Tip, now.Tip - past.Tip
			if math.min(away.Magnitude, back.Magnitude) > cfg.Spike and away:Dot(back) < 0 then
				table.remove(samples, 1)
				past = older
			end
		end
		if past and past.Age > 0 then
			-- Seul le mouvement en travers de la lame compte : elle recule ou avance sans rien trancher
			local blade = (now.Tip - now.Base).Unit
			local moved = now.Tip - past.Tip
			local across = (moved - blade * moved:Dot(blade)).Magnitude
			local slice = if moved.Magnitude > 1e-3 then across / moved.Magnitude else 0
			local force = math.clamp((across / past.Age - cfg.Speed[1]) / (cfg.Speed[2] - cfg.Speed[1]), 0, 1)
				* math.clamp((slice - cfg.Slice[1]) / (cfg.Slice[2] - cfg.Slice[1]), 0, 1)
			now.Force = (force + past.Force) / 2
		end
		table.insert(samples, 1, now)
	end

	local function draw()
		local count = #samples
		local centers: { Vector3 } = {}
		local widths: { number } = {}
		for index, sample in samples do
			local u = math.clamp(sample.Age / life, 0, 1)
			local width = full * (1 - u ^ cfg.Taper)
			widths[index] = width
			centers[index] = sample.Tip + (sample.Base - sample.Tip).Unit * (width / 2)
		end
		local ways = BladeTrail.ways(centers)
		local bends: { number } = {} -- part du mouvement en travers de la lame (un coup d'estoc n'en a pas)
		if count >= 2 then
			for index, sample in samples do
				local blade = (sample.Tip - sample.Base).Unit
				local across = ways[index] - blade * ways[index]:Dot(blade)
				bends[index] = across.Magnitude
				if across.Magnitude < 1e-3 then
					across = blade:Cross(if math.abs(blade.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis)
				end
				pointAt(index).CFrame = CFrame.fromMatrix(centers[index], across.Unit, blade)
			end
		end
		for index = 1, math.max(count - 1, #beams) do
			local beam = beamAt(index)
			local shown = index < count
			beam.Enabled = shown
			if not shown then
				continue
			end
			local chord = (centers[index] - centers[index + 1]).Magnitude
			beam.Width0, beam.Width1 = widths[index + 1], widths[index]
			beam.CurveSize0 = chord / 3 * bends[index + 1]
			beam.CurveSize1 = chord / 3 * bends[index]
			local function at(sample: Sample): (Color3, number)
				local u = sample.Age / life
				local c, cRest = spot(#colors, u)
				local t, tRest = spot(#cfg.Transparency, u)
				local clear, clearer = cfg.Transparency[t], cfg.Transparency[t + 1]
				return colors[c]:Lerp(colors[c + 1], cRest), 1 - (1 - clear - (clearer - clear) * tRest) * sample.Force
			end
			local oldColor, oldClear = at(samples[index + 1])
			local newColor, newClear = at(samples[index])
			beam.Color = ColorSequence.new(oldColor, newColor)
			beam.Transparency = NumberSequence.new(oldClear, newClear)
		end
	end

	local trail = {} :: BladeTrail
	local idle = true
	function trail:SetEnabled(on: boolean)
		enabled = on
	end
	function trail:SetBoost(on: boolean)
		boosted = on
		setLife()
	end
	function trail:SetLength(scale: number)
		length = scale
		setLife()
	end
	function trail:Step(dt: number)
		record(dt)
		if #samples > 0 or not idle then
			draw()
		end
		idle = #samples == 0
	end
	function trail:Destroy()
		holder:Destroy()
	end
	return trail
end

return BladeTrail
