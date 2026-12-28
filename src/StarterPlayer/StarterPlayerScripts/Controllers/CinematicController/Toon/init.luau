--!strict
-- Joue les effets « jouet 3D » de Config/Strikes : des maillages opaques, sans lumière, posés dans le monde.
-- Tout est une fonction du temps donné à Step (aucun Tween, aucune horloge à part) : la scène peut ralentir ou se
-- figer, les effets suivent. Tout est local et rangé par Destroy.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Strikes = require(ReplicatedStorage.Config.Strikes)
local Shapes = require(script.Shapes)

export type Stage = {
	Point: Vector3, -- le milieu de l'animal (ou la main, la pointe…)
	Ground: Vector3, -- le sol dessous
	Way: Vector3, -- sens du vol
	Reach: number, -- la « portée », en studs
	Models: { Instance }?, -- ce qui devient tout blanc
	Until: number?, -- Orbit : instant où elles s'arrêtent
	Follow: (() -> Vector3)?, -- Orbit : autour de quoi
}
export type Toon = {
	-- Lance un moment de Config/Strikes à l'instant `t`
	Play: (self: Toon, moment: string, t: number, stage: Stage) -> (),
	-- La lame en vol, à appeler à chaque image tant qu'elle vole
	Fly: (self: Toon, t: number, tip: Vector3, way: Vector3, long: number) -> (),
	Land: (self: Toon) -> (), -- elle ne vole plus
	Step: (self: Toon, t: number) -> (), -- à chaque image, une fois la caméra posée
	Destroy: (self: Toon) -> (),
}

type Item = { Born: number, Life: number, Update: (a: number, age: number) -> (), Clear: () -> () }

local Toon = {}

local UP = Vector3.yAxis

local rng = Random.new()

local function between(range: { number }): number
	return rng:NextNumber(range[1], range[#range])
end
local function along(range: { number }, a: number): number
	return range[1] + (range[#range] - range[1]) * a
end
local function out(a: number, power: number): number
	return 1 - (1 - a) ^ power
end
-- Jaillit un peu trop gros, se pose, puis rapetisse jusqu'à rien : jamais de fondu
local function pop(a: number, rise: number, fall: number): number
	if a < rise then
		local u = a / rise
		return 1 - (1 - u) ^ 2 * (1 - 2.4 * u)
	elseif a > fall then
		local u = (a - fall) / (1 - fall)
		return math.max(1 - u * u, 0)
	end
	return 1
end

-- `palette` : A, B, C (Config/Impacts.Blades) ; White et Mist sont communes
function Toon.new(camera: Camera, palette: { [string]: string }): Toon
	local folder = Instance.new("Folder")
	folder.Name = "Toon"
	folder.Parent = Workspace
	local items: { Item } = {}
	-- Ce qui accompagne la lame en vol : (temps, pointe, sens, haut, longueur, durée du vol)
	local flight: { (number, Vector3, Vector3, Vector3, number, number) -> () } = {}
	local flownAt = 0
	local flying = Instance.new("Folder")
	flying.Name = "Flight"
	flying.Parent = folder
	local streakAt, ringAt = 0, 0
	local toon = {} :: Toon

	local function color(key: string?): Color3
		local hex = Strikes.Common[key or "White"] or palette[key or "A"] or palette.A
		return Color3.fromHex(hex)
	end

	local function mesh(name: string, tint: Color3, home: Instance?): (MeshPart?, Shapes.Place)
		return Shapes.make(name, tint, home or folder)
	end

	local function add(born: number, life: number, update: (number, number) -> (), clear: () -> ())
		table.insert(items, { Born = born, Life = life, Update = update, Clear = clear })
	end

	local function facing(at: Vector3): CFrame
		local eye = camera.CFrame
		return CFrame.lookAt(at, eye.Position, eye.UpVector)
	end

	local kinds: { [string]: (Strikes.Layer, number, Stage) -> () } = {}

	function kinds.Flip(layer: Strikes.Layer, born: number, stage: Stage)
		local set = Strikes.Sets[layer.Set or "Star"]
		local tint, reach = color(layer.Color), stage.Reach
		local shown, part, place = 0, nil :: MeshPart?, nil :: ((CFrame, Vector3) -> ())?
		local sizes, rolls = layer.Size or { 1 }, layer.Roll or { 0 }
		add(born, layer.Seconds, function(a: number)
			local index = 0
			for number, step in set do
				if a <= step.Until then
					index = number
					break
				end
			end
			if index ~= shown then
				shown = index
				if part then
					part:Destroy()
					part, place = nil, nil
				end
				if index > 0 then
					part, place = mesh(set[index].Mesh, tint)
				end
			end
			if not place then
				return
			end
			local size = along(sizes, out(a, 2.6)) * reach
			local roll = math.rad(along(rolls, out(a, 2.2)))
			local at = stage.Point + UP * (layer.High or 0) * reach
			local frame
			if layer.Place == "Ground" then
				frame = CFrame.new(stage.Ground + UP * 0.25) * CFrame.Angles(math.pi / 2, 0, 0)
			elseif layer.Place == "Way" then
				frame = CFrame.lookAlong(at, stage.Way, if math.abs(stage.Way.Y) > 0.98 then Vector3.xAxis else UP)
			else
				-- Jamais sur la caméra : elle ne verrait plus qu'une couleur unie
				local far = (camera.CFrame.Position - at).Magnitude
				local depth = math.max((layer.Depth or 0) * reach, -far * Strikes.Room.Near)
				local seen = (far + depth) * math.tan(math.rad(camera.FieldOfView) / 2) * 2
				size = math.min(size, seen * Strikes.Room.Fill)
				frame = facing(at) * CFrame.new(0, 0, depth)
			end
			frame *= CFrame.Angles(math.rad(layer.Lean or 0), 0, 0) * CFrame.Angles(0, 0, roll)
			place(frame, Vector3.new(size, size, size * (layer.Flat or 1)))
		end, function()
			if part then
				part:Destroy()
			end
		end)
	end

	-- Directions réparties tout autour, dans le plan de l'écran, avec un peu de profondeur
	local function spray(index: number, count: number, layer: Strikes.Layer): Vector3
		local eye = camera.CFrame
		local angle = (index + rng:NextNumber(-0.3, 0.3)) / count * math.pi * 2
		local up = layer.Up or { -1, 1 }
		local side = Vector3.new(eye.RightVector.X, 0, eye.RightVector.Z).Unit
		local deep = Vector3.new(eye.LookVector.X, 0, eye.LookVector.Z).Unit
		local flat = side * math.cos(angle) + deep * math.sin(angle) * 0.7
		return (flat + UP * between(up)).Unit
	end

	function kinds.Pieces(layer: Strikes.Layer, born: number, stage: Stage)
		local count, colors = layer.Count or 8, layer.Colors or { layer.Color or "A" }
		for index = 1, count do
			local part, place = mesh(layer.Mesh or "Shard", color(colors[(index - 1) % #colors + 1]))
			if not part then
				return
			end
			local way = spray(index, count, layer)
			local far, size = between(layer.Reach or { 1 }) * stage.Reach, between(layer.Size or { 0.2 }) * stage.Reach
			local axis, spin = rng:NextUnitVector(), (layer.Spin or 0) * math.pi * 2 * rng:NextNumber(0.6, 1.2)
			local life = layer.Seconds * rng:NextNumber(0.75, 1)
			local base = CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
			add(born, life, function(a: number)
				local go = out(a, 3)
				local at = stage.Point + way * far * go + UP * (layer.Hop or 0) * stage.Reach * 4 * a * (0.7 - a)
				if at.Y < stage.Ground.Y + size * 0.4 then
					at = Vector3.new(at.X, stage.Ground.Y + size * 0.4, at.Z) -- posée, jamais sous le sol
				end
				if layer.Stretch then
					-- Un éclat : long quand il va vite, puis il s'amincit
					local long = size * (1.5 - go) * layer.Stretch
					local thin = size * 0.8 * (1 - a) ^ 0.7
					local side = if math.abs(way.Y) > 0.98 then Vector3.xAxis else UP
					local frame = CFrame.lookAlong(at, way, side) * CFrame.Angles(-math.pi / 2, 0, 0)
					place(frame, Vector3.new(thin, math.max(long, 0.01), thin))
				else
					local grow = size * pop(a, 0.16, 0.6)
					place(CFrame.new(at) * CFrame.fromAxisAngle(axis, spin * go) * base, Vector3.one * grow)
				end
			end, function()
				part:Destroy()
			end)
		end
	end

	-- Boules de fumée de dessin animé : elles gonflent, se posent, puis se dégonflent l'une après l'autre
	function kinds.Puffs(layer: Strikes.Layer, born: number, stage: Stage)
		local count, colors = layer.Count or 6, layer.Colors or { "White" }
		for index = 1, count do
			local part, place = mesh(layer.Mesh or "Puff", color(colors[(index - 1) % #colors + 1]))
			if not part then
				return
			end
			local way = spray(index, count, layer)
			local far, size = between(layer.Reach or { 1 }) * stage.Reach, between(layer.Size or { 0.5 }) * stage.Reach
			local late = rng:NextNumber(0, 0.05)
			local life = (layer.Seconds - late) * rng:NextNumber(0.7, 1)
			local from = stage.Ground:Lerp(stage.Point, rng:NextNumber(0.3, 1))
			add(born + late, life, function(a: number)
				local at = from + way * far * out(a, 4) + UP * a * 0.25 * stage.Reach
				local grow = size * pop(a, 0.14, 0.42)
				at = Vector3.new(at.X, math.max(at.Y, stage.Ground.Y + grow * 0.3), at.Z)
				place(CFrame.new(at), Vector3.one * grow)
			end, function()
				part:Destroy()
			end)
		end
	end

	function kinds.Twinkles(layer: Strikes.Layer, born: number, stage: Stage)
		local count = layer.Count or 5
		for index = 1, count do
			local part, place = mesh(layer.Mesh or "Twinkle", color(layer.Color))
			if not part then
				return
			end
			local way = spray(index, count, { Kind = "", At = 0, Seconds = 0, Up = { -0.2, 1.1 } } :: Strikes.Layer)
			local at = stage.Point + way * between(layer.Reach or { 1 }) * stage.Reach
			local size = between(layer.Size or { 0.2 }) * stage.Reach
			local life = layer.Seconds * 0.42
			local late = (layer.Seconds - life) * (index - 1) / math.max(count - 1, 1)
			add(born + late, life, function(a: number)
				local grow = size * math.sin(math.pi * a) ^ 0.7
				place(facing(at) * CFrame.Angles(0, 0, a * 0.9), Vector3.new(grow, grow, grow))
			end, function()
				part:Destroy()
			end)
		end
	end

	-- Petites étoiles qui tournent au-dessus de sa tête, chacune en se balançant
	function kinds.Orbit(layer: Strikes.Layer, born: number, stage: Stage)
		local count = layer.Count or 5
		local life = if stage.Until then stage.Until - born else layer.Seconds
		if life <= 0.05 then
			return
		end
		for index = 1, count do
			local part, place = mesh(layer.Mesh or "Twinkle", color(layer.Color))
			if not part then
				return
			end
			local size = between(layer.Size or { 0.3 }) * stage.Reach
			local far = between(layer.Reach or { 0.5 }) * stage.Reach
			add(born, life, function(a: number, age: number)
				local middle = if stage.Follow then stage.Follow() else stage.Point
				local angle = (index / count + age * (layer.Spin or 1)) * math.pi * 2
				local wave = math.sin(angle * 2) * 0.05
				local at = middle
					+ UP * ((layer.High or 1) + wave) * stage.Reach
					+ Vector3.new(math.cos(angle), 0, math.sin(angle)) * far
				local grow = size * pop(math.min(age / 0.3, 1), 0.6, 2) * math.clamp((1 - a) * life / 0.1, 0, 1)
				place(facing(at) * CFrame.Angles(0, 0, math.sin(age * 9 + index) * 0.5), Vector3.one * grow)
			end, function()
				part:Destroy()
			end)
		end
	end

	-- Trait de coupe : il se tend d'un bout à l'autre, tient, puis se referme
	function kinds.Line(layer: Strikes.Layer, born: number, stage: Stage)
		local part, place = mesh("Shard", color(layer.Color))
		if not part then
			return
		end
		local long, wide = (layer.Long or 4) * stage.Reach, (layer.Wide or 0.5) * stage.Reach
		add(born, layer.Seconds, function(a: number)
			local draw = out(math.min(a / 0.3, 1), 3)
			local thin = if a > 0.5 then 1 - (a - 0.5) / 0.5 else 1
			local frame = facing(stage.Point)
				* CFrame.new(0, 0, (-0.9 + (layer.Depth or 0)) * stage.Reach)
				* CFrame.Angles(0, 0, math.rad((layer.Angle or 0) + 90))
				* CFrame.new(0, long * (draw - 1) * 0.5, 0)
			place(frame, Vector3.new(wide * thin, long * draw, wide * thin))
		end, function()
			part:Destroy()
		end)
	end

	-- L'animal tout blanc : c'est lui qui dit « touché », pas une blessure
	function kinds.Flash(layer: Strikes.Layer, born: number, stage: Stage)
		for _, model in stage.Models or {} do
			local light = Instance.new("Highlight")
			light.Name = "ToonFlash"
			light.DepthMode = Enum.HighlightDepthMode.Occluded
			light.FillColor = Shapes.clean(color(layer.Color))
			light.OutlineColor = light.FillColor
			light.FillTransparency = 1
			light.OutlineTransparency = 1
			light.Adornee = model
			light.Parent = folder
			add(born, layer.Seconds, function(a: number)
				light.FillTransparency = math.clamp((a - 0.55) / 0.45, Strikes.FlashSheer, 1)
				light.OutlineTransparency = light.FillTransparency
			end, function()
				light:Destroy()
			end)
		end
	end

	function toon:Play(moment: string, t: number, stage: Stage)
		for _, layer in Strikes.Moments[moment] or {} do
			local make = kinds[layer.Kind]
			if make then
				make(layer, t + layer.At, stage)
			end
		end
	end

	function toon:Fly(t: number, tip: Vector3, way: Vector3, long: number)
		local cfg = Strikes.Flight
		local side = if math.abs(way.Y) > 0.98 then Vector3.xAxis else UP
		if #flight == 0 then
			local _, drill = mesh("Drill", color(cfg.Drill.Color), flying)
			table.insert(flight, function(now, at, aim, up, size, _age)
				local scale = Vector3.new(cfg.Drill.Size, cfg.Drill.Size, cfg.Drill.Long) * size * 0.6
				local frame = CFrame.lookAlong(at - aim * scale.Z * 0.42, aim, up)
				drill(frame * CFrame.Angles(0, 0, now * cfg.Drill.Turns * math.pi * 2), scale)
			end)
			for _, halo in cfg.Halos do
				local _, place = mesh(halo.Mesh, color(halo.Color), flying)
				table.insert(flight, function(now, at, aim, up, size, _age)
					local frame = CFrame.lookAlong(at - aim * size * halo.Back, aim, up)
					place(
						frame * CFrame.Angles(0.35, 0.25, now * halo.Turns * math.pi * 2),
						Vector3.one * halo.Size * size
					)
				end)
			end
			local _, wake = mesh("Wake", color("White"), flying)
			table.insert(flight, function(_now, at, aim, up, size, age)
				local trail = cfg.Wake.Long * math.clamp(age / cfg.Wake.GrowSeconds, 0.02, 1)
				-- Il part du manche ; son gros bout est devant, à 0.2 de sa longueur
				local frame = CFrame.lookAlong(at - aim * size * cfg.Wake.Behind, -aim, up)
					* CFrame.Angles(-math.pi / 2, 0, 0)
				wake(frame * CFrame.new(0, trail * 0.2, 0), Vector3.new(cfg.Wake.Wide, trail, cfg.Wake.Wide))
			end)
			flownAt = t
		end
		for _, update in flight do
			update(t, tip, way, side, long, t - flownAt)
		end
		local streaks = cfg.Streaks
		if t >= streakAt then
			streakAt = t + streaks.Every
			local part, place = mesh("Shard", color(if rng:NextNumber() < 0.35 then "A" else "White"))
			if part then
				local frame = CFrame.lookAlong(tip, way, side)
				local angle = rng:NextNumber(0, math.pi * 2)
				local away = between(streaks.Out)
				local from = frame * Vector3.new(math.cos(angle) * away, math.sin(angle) * away, -rng:NextNumber(4, 14))
				local size = between(streaks.Long)
				add(t, streaks.Seconds, function(a: number, age: number)
					local at = CFrame.lookAlong(from - way * streaks.Speed * age, way, side)
						* CFrame.Angles(-math.pi / 2, 0, 0)
					local thin = streaks.Wide * math.sin(math.pi * math.min(a + 0.15, 1))
					place(at, Vector3.new(thin, size, thin))
				end, function()
					part:Destroy()
				end)
			end
		end
		local rings = cfg.Rings
		if t >= ringAt then
			ringAt = t + rings.Every
			kinds.Flip({
				Kind = "Flip",
				Set = "Ring",
				At = 0,
				Seconds = rings.Seconds,
				Color = "White",
				Place = "Way",
				Size = rings.Size,
			}, t, { Point = tip - way * long, Ground = tip, Way = way, Reach = 1 })
		end
	end
	function toon:Land()
		flying:ClearAllChildren()
		table.clear(flight)
	end

	function toon:Step(t: number)
		for index = #items, 1, -1 do
			local item = items[index]
			local age = t - item.Born
			if age >= item.Life then
				item.Clear()
				table.remove(items, index)
			elseif age >= 0 then
				item.Update(age / item.Life, age)
			end
		end
	end

	function toon:Destroy()
		for _, item in items do
			item.Clear()
		end
		table.clear(items)
		folder:Destroy()
	end
	return toon
end

return Toon
