--!strict
-- La matière de chaque lame pendant sa technique (Config/ThrowScenes, Finish.Elements) : glace, foudre, eau, vent,
-- âmes, trou noir, pluie de lames… Chaque élément est réglé par des données ; ici on le joue. Les dessins sont ceux
-- des auras des lames, déjà publiés (Config/BladeAuras). Tout est local et rangé par Destroy.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local BladeAuras = require(ReplicatedStorage.Config.BladeAuras)
local Choreo = require(ReplicatedStorage.Config.Choreo)
local FireworksConfig = require(ReplicatedStorage.Config.Fireworks)
local Theme = require(ReplicatedStorage.Config.Theme)
local ThrowScenes = require(ReplicatedStorage.Config.ThrowScenes)
local Throws = require(ReplicatedStorage.Config.Throws)
local BladeAssets = require(ReplicatedStorage.Shared.BladeAssets)
local CameraShake = require(script.Parent.Parent.Parent.CameraShake)
local SoundController = require(script.Parent.Parent.Parent.SoundController)
local Fireworks = require(script.Parent.Parent.Parent.Fireworks)
local DashFx = require(script.Parent.Parent.Parent.DashController.DashFx)
local Fx = require(script.Parent.Parent.Parent.ThrowController.Fx)
local Fire = require(script.Parent.Fire)
local Heaven = require(script.Parent.Heaven)
local Shapes = require(script.Parent.Parent.Toon.Shapes)

export type Context = {
	BladeId: string,
	Character: Model,
	Model: Model, -- l'animal
	Height: number,
	Ground: Vector3, -- ses pieds
	Prey: Vector3, -- son milieu, au repos
	Ahead: Vector3,
	Scale: number,
	Radius: number,
	Awake: boolean,
	BladeScale: number,
	MarkAt: number, -- la technique va de là…
	CatchAt: number, -- …à là
	At: { [string]: number }, -- début de chaque plan (s)
	BlastAt: number, -- l'explosion
	RecallAt: number, -- la lame repart
	Afar: boolean, -- mode Lancer : le joueur n'est pas là
	Zenith: Vector3, -- Judge : où la lame attend, dans le ciel
	Blade: () -> (CFrame, number), -- la lame en ce moment, et sa taille
	Tip: () -> Vector3,
	Way: () -> Vector3,
}
export type Live = {
	-- `t` : temps de la scène ; `u` : avancement de la technique (négatif avant, plus de 1 après)
	Step: ((t: number, u: number) -> ())?,
	Loose: ((t: number) -> ())?, -- la lame s'arrache de la main
	Pass: (() -> ())?, -- elle a touché
	Blast: ((t: number) -> ())?, -- l'animal disparaît
	Destroy: () -> (),
}

local Elements = {}

local WHITE = Color3.fromHex(Theme.Colors.WarmWhite)
local UP = Vector3.yAxis
local TAU = math.pi * 2
local FAR_AWAY = CFrame.new(0, -500, 0) -- ce qui attend son tour

local rng = Random.new()

local function between(pair: { number }): number
	return rng:NextNumber(pair[1], pair[2])
end

local function pick(colors: { string }, index: number): Color3
	return Color3.fromHex(colors[(index - 1) % #colors + 1])
end

local function ghost(name: string, position: Vector3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.one * 0.2
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Position = position
	return part
end

local function folder(name: string): Folder
	local made = Instance.new("Folder")
	made.Name = name
	made.Parent = Workspace
	return made
end

local function attach(part: BasePart, position: Vector3?): Attachment
	local made = Instance.new("Attachment")
	made.Position = position or Vector3.zero
	made.Parent = part
	return made
end

local function middleOf(ctx: Context): Vector3
	return ctx.Model:GetBoundingBox().Position
end

-- La lame (le long de +Y) pointée vers `way`
local function pointed(at: Vector3, way: Vector3, spin: number): CFrame
	local side = if math.abs(way.Y) > 0.98 then Vector3.xAxis else UP
	return CFrame.lookAlong(at, way, side) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, spin, 0)
end

-- Demi-épaisseur d'un modèle dans une direction
local function halfOf(model: Model, dir: Vector3): number
	local frame, size = model:GetBoundingBox()
	return math.abs(frame.RightVector:Dot(dir)) * size.X / 2
		+ math.abs(frame.UpVector:Dot(dir)) * size.Y / 2
		+ math.abs(frame.LookVector:Dot(dir)) * size.Z / 2
end

local function backOut(a: number): number
	local b = a - 1
	return 1 + 2.4 * b * b * b + 1.4 * b * b
end

local builders: { [string]: (cfg: ThrowScenes.Element, ctx: Context) -> Live } = {}

----------------------------------------------------------------------------------------------------
-- Film : un dessin d'aura en très grand, tourné vers la caméra

local function sheetOf(
	cfg: ThrowScenes.Element
): ({ string }, { Cell: { number }, Columns: number, Rows: number, Rate: number })
	local aura = BladeAuras.List[cfg.Blade]
	local sheath = aura.Sheath :: BladeAuras.Sheath
	return if cfg.Over then sheath.Over or sheath.Images else sheath.Images, sheath
end

function builders.Film(cfg, ctx): Live
	local images, sheet = sheetOf(cfg)
	local part = ghost("ThrowFilm", ctx.Prey)
	local gui = Instance.new("BillboardGui")
	gui.LightInfluence = 0
	gui.Brightness = 1.4
	gui.ClipsDescendants = false
	gui.Enabled = false
	gui.StudsOffset = Vector3.zAxis * (cfg.Near or 0) * ctx.Scale
	gui.Parent = part
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Rotation = cfg.Angle or 0
	holder.Parent = gui
	local long = cfg.Width * ctx.Scale
	local tall = long * sheet.Cell[2] / sheet.Cell[1]
	local box = math.max(long, tall)
	holder.Size = UDim2.fromScale(long / box, tall / box)
	-- Un peu rentré dans sa case : en si grand, le bord des cases voisines se verrait en liseré
	local inset = Throws.Elements.FilmInset
	local film =
		Fire.film(holder, images, sheet, if cfg.Mirror then -inset else inset, sheet.Cell[1] - 2 * inset, cfg.Mirror)
	part.Parent = Workspace
	local from, to = cfg.From or 0, cfg.To or 1
	local fade = cfg.Fade or 0
	local goneAt: number? = nil
	local right = ctx.Ahead:Cross(UP)
	return {
		Step = function(t: number, u: number)
			local open = math.clamp((u - from) / (cfg.Grow or 0.25), 0, 1)
			local close = math.clamp((to - u) / 0.2, 0, 1)
			if goneAt then
				close = math.min(close, 1 - (t - goneAt) / 0.2)
			end
			gui.Enabled = open > 0 and close > 0
			if not gui.Enabled then
				return
			end
			local size = box * (0.35 + 0.65 * backOut(open)) * (if goneAt then 1 + (1 - close) * 0.6 else 1)
			gui.Size = UDim2.fromScale(size, size)
			local clear = 1 - math.min(open * 1.6, 1) * close * (1 - fade)
			for _, label in holder:GetChildren() do
				(label :: ImageLabel).ImageTransparency = clear
			end
			-- Un astre descend du ciel pendant la technique
			local fall = math.clamp((u - from) / math.max(1 - from, 0.01), 0, 1) ^ 2.2
			local high = cfg.Up + ((cfg.UpTo or cfg.Up) - cfg.Up) * fall
			part.Position = ctx.Ground + (UP * high + right * (cfg.Side or 0)) * ctx.Scale
			film:Show(math.floor(t * sheet.Rate))
		end,
		Blast = function(t: number)
			goneAt = t
		end,
		Destroy = function()
			part:Destroy()
		end,
	}
end

----------------------------------------------------------------------------------------------------
-- Spikes : pics à quatre pans. Origine du modèle : le pied ; pointe vers +Y

local function spike(width: number, height: number, color: Color3): Model
	local model = Instance.new("Model")
	model.Name = "Spike"
	for index = 0, 3 do
		local part = Instance.new("CornerWedgePart")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.Size = Vector3.new(width / 2, height, width / 2)
		-- Un pan plus clair, un plus sombre : la facette se lit même sans lumière
		part.Color = if index == 0
			then color:Lerp(WHITE, 0.35)
			elseif index == 2 then color:Lerp(Color3.new(), 0.18)
			else color
		-- L'arête haute du coin est en +X, -Z : on la ramène au centre
		part.CFrame = CFrame.Angles(0, index * math.pi / 2, 0) * CFrame.new(-width / 4, height / 2, width / 4)
		part.Parent = model
	end
	model.WorldPivot = CFrame.identity
	return model
end

function builders.Spikes(cfg, ctx): Live
	local look = Throws.Elements.Spikes
	local all = folder("ThrowSpikes")
	local ice = cfg.Ice == true
	local right = ctx.Ahead:Cross(UP)
	type Spike = { Model: Model, Foot: CFrame, Height: number, Width: number, At: number, Out: boolean, Low: number }
	local list: { Spike } = {}
	-- De combien un pic se met entre la caméra et l'animal (0 : pas du tout, 1 : en plein devant)
	local function inTheWay(item: Spike): number
		local eye = Workspace.CurrentCamera.CFrame.Position
		local line = ctx.Prey - eye
		local most = 0
		for _, share in { 0.15, 0.45, 0.8 } do
			local spot = item.Foot * Vector3.new(0, item.Height * share, 0)
			local thick = item.Width * (1 - share) * 0.7
			if (spot - eye).Magnitude < thick + look.Eye then
				return 1
			end
			local along = (spot - eye):Dot(line) / line:Dot(line)
			if along > 0 and along < 0.92 then
				local off = (eye + line * along - spot).Magnitude - thick
				most = math.max(most, 1 - off / (ctx.Height * look.Soft))
			end
		end
		return math.clamp(most, 0, 1)
	end
	local from, sweep = cfg.From or 0, cfg.Sweep or 0.1
	local start = rng:NextNumber() * TAU
	for index = 1, cfg.Count do
		local share = (index - 0.5) / cfg.Count
		local height = between(cfg.Height) * ctx.Scale
		local width = cfg.Width * ctx.Scale * rng:NextNumber(0.75, 1.25)
		local out: Vector3
		local foot: Vector3
		local line = cfg.Line
		if line then
			-- Une faille qui court de devant l'animal jusqu'à derrière lui
			local side = if index % 2 == 0 then 1 else -1
			foot = ctx.Ground
				+ ctx.Ahead * (line[1] + (line[2] - line[1]) * share) * ctx.Radius
				+ right * side * between(cfg.Radius) * ctx.Radius
			out = (right * side + ctx.Ahead * rng:NextNumber(-0.4, 0.4)).Unit
			height *= 0.55 + 0.45 * math.sin(share * math.pi)
		else
			local angle = start + (index + rng:NextNumber(-0.2, 0.2)) / cfg.Count * TAU
			out = Vector3.new(math.cos(angle), 0, math.sin(angle))
			foot = ctx.Ground + out * between(cfg.Radius) * ctx.Radius
		end
		-- Vu de loin, le joueur est devant : ceux qui le cacheraient passent de l'autre côté
		local near = math.min((foot - ctx.Ground):Dot(ctx.Ahead), 0)
		if cfg.Behind and near < 0 then
			foot -= ctx.Ahead * near * 2
			out -= ctx.Ahead * out:Dot(ctx.Ahead) * 2
		end
		local model = spike(width, height, pick(cfg.Colors, index))
		model:PivotTo(FAR_AWAY)
		model.Parent = all
		-- Lean : penché vers l'extérieur (positif) ou refermé sur l'animal
		local lean = math.rad((cfg.Lean or 0) * rng:NextNumber(0.6, 1.2))
		table.insert(list, {
			Model = model,
			Foot = CFrame.fromAxisAngle(UP:Cross(out).Unit, lean) * CFrame.Angles(0, rng:NextNumber() * TAU, 0)
				+ (foot - UP * width * 0.3),
			Height = height,
			Width = width,
			At = from + share * sweep,
			Out = false,
			Low = 0,
		})
	end
	local span = math.max(ctx.CatchAt - ctx.MarkAt, 0.1)
	return {
		Step = function(_t: number, u: number)
			for index, item in list do
				if u < item.At then
					continue
				end
				local low = inTheWay(item) * look.Sink
				if item.Out then
					if math.abs(low - item.Low) > 0.01 then
						item.Low = low
						item.Model:PivotTo(item.Foot * CFrame.new(0, -low * item.Height, 0))
					end
					continue
				end
				item.Low = low
				local a = math.clamp((u - item.At) * span / look.RiseSeconds, 0, 1)
				item.Model:PivotTo(item.Foot * CFrame.new(0, (backOut(a) - 1 - low) * item.Height, 0))
				if a >= 1 then
					item.Out = true
					if index % 4 == 1 then
						DashFx.dust(item.Foot.Position, Throws.Dust)
						SoundController:Play(if ice then "ice_spike" else "stone_spike")
						CameraShake.shake(0.25, 0.15)
					end
				end
			end
		end,
		Blast = function(_t: number)
			for index, item in list do
				if item.Out and index % 2 == 0 then
					local at = item.Foot * CFrame.new(0, item.Height * 0.4, 0)
					Fx.burst(at.Position, pick(cfg.Colors, index), look.Shards, look.ShardSize * ctx.Scale)
				end
			end
			all:Destroy()
		end,
		Destroy = function()
			all:Destroy()
		end,
	}
end

----------------------------------------------------------------------------------------------------
-- Bolts : éclairs brisés, retracés plusieurs fois pendant qu'ils durent

local function zigzag(parent: Instance, from: Vector3, to: Vector3, width: number, color: Color3, count: number)
	local cfg = Throws.Elements.Bolts
	local long = (to - from).Magnitude
	local part = ghost("Bolt", Vector3.zero)
	part.CFrame = CFrame.identity
	local last: Attachment? = nil
	for index = 0, count do
		local share = index / count
		local loose = if index == 0 or index == count then 0 else long * cfg.Jitter
		local point = attach(
			part,
			from:Lerp(to, share)
				+ Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.3, 0.3), rng:NextNumber(-1, 1)) * loose
		)
		if last then
			for layer, look in { { Color = color, Wide = 1 }, { Color = WHITE, Wide = cfg.Core } } do
				local beam = Instance.new("Beam")
				beam.Attachment0, beam.Attachment1 = last, point
				beam.Width0 = width * look.Wide * (1.15 - share * 0.5)
				beam.Width1 = beam.Width0
				beam.FaceCamera = true
				beam.Segments = 1
				beam.LightInfluence = 0
				beam.LightEmission = 0.5
				beam.ZOffset = layer * 0.2
				beam.Color = ColorSequence.new(look.Color)
				beam.Transparency = NumberSequence.new(0)
				beam.Parent = part
			end
		end
		last = point
	end
	part.Parent = parent
end

local function strike(parent: Instance, foot: Vector3, high: number, width: number, color: Color3, scale: number)
	local cfg = Throws.Elements.Bolts
	local all = Instance.new("Folder")
	all.Name = "ThrowBolt"
	all.Parent = parent
	local top = foot + Vector3.new(rng:NextNumber(-0.3, 0.3) * high, high, rng:NextNumber(-0.3, 0.3) * high)
	local flash = ghost("Flash", foot + UP * 2)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = cfg.Flare
	light.Range = 40
	light.Parent = flash
	flash.Parent = all
	local function draw()
		for _, item in all:GetChildren() do
			if item.Name == "Bolt" then
				item:Destroy()
			end
		end
		zigzag(all, top, foot, width, color, cfg.Segments)
		for _ = 1, cfg.Branches do
			local root = top:Lerp(foot, rng:NextNumber(0.3, 0.75))
			local away = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1.2, -0.2), rng:NextNumber(-1, 1)).Unit
			zigzag(all, root, root + away * high * 0.2, width * 0.4, color, 4)
		end
	end
	draw()
	task.delay(cfg.Life * 0.45, function()
		if all.Parent then
			draw()
		end
	end)
	Debris:AddItem(all, cfg.Life)
	DashFx.waves(
		{ { On = "Ground", From = 1.5 * scale, To = 13 * scale, Seconds = 0.3, Delay = 0, Ahead = 0 } },
		foot,
		foot,
		Vector3.xAxis
	)
	Fx.burst(foot + UP, color, 4, 0.35 * scale)
end

function builders.Bolts(cfg, ctx): Live
	local all = folder("ThrowBolts")
	local done = 0
	return {
		Step = function(_t: number, u: number)
			if u < 0 or u >= 1 or done >= cfg.Count or u < ((done + 0.2) / cfg.Count) ^ 0.8 then
				return
			end
			done += 1
			-- Une fois sur l'animal, une fois à côté
			local foot = ctx.Ground
			if done % 2 == 0 then
				local angle = rng:NextNumber() * TAU
				foot += Vector3.new(math.cos(angle), 0, math.sin(angle)) * ctx.Radius * cfg.Spread
			end
			strike(all, foot, cfg.Height * ctx.Scale, cfg.Width * ctx.Scale, pick(cfg.Colors, done), ctx.Scale)
			SoundController:Play("bolt_strike")
			CameraShake.shake(0.6, 0.15)
		end,
		Blast = function(_t: number)
			local wide = cfg.Width * ctx.Scale * (if ctx.Awake then 3 else 2.2)
			for index = 1, cfg.Last do
				task.delay((index - 1) * 0.07, function()
					if all.Parent then
						strike(all, ctx.Ground, cfg.Height * 1.8 * ctx.Scale, wide, pick(cfg.Colors, index), ctx.Scale)
						CameraShake.shake(1, 0.25)
					end
				end)
			end
		end,
		Destroy = function()
			all:Destroy()
		end,
	}
end

----------------------------------------------------------------------------------------------------
-- Swarm : des copies de la lame

function builders.Swarm(cfg, ctx): Live
	local look = Throws.Elements.Swarm
	local all = folder("ThrowSwarm")
	local span = math.max(ctx.CatchAt - ctx.MarkAt, 0.1)
	local from, to = cfg.From or 0, cfg.To or 1
	local size = cfg.Scale * ctx.Scale ^ 0.5
	local rain = cfg.Mode == "Rain"
	type Copy = {
		Model: Model,
		Start: Vector3,
		Finish: Vector3,
		Way: Vector3,
		At: number, -- apparaît (part de la technique)
		Hit: number, -- part
		Travel: number, -- durée du trajet, même unité
		Spin: number,
		Trail: Trail,
		State: number, -- 0 absente, 1 en place, 2 arrivée
	}
	local copies: { Copy } = {}
	local _, high = BladeAssets.span(ctx.BladeId)
	local long = (high or 3) * size
	for index = 1, cfg.Count do
		local model = BladeAssets.clone(ctx.BladeId, true)
		if not model then
			break
		end
		model:ScaleTo(size)
		if cfg.Colors then
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") then
					part.Color = pick(cfg.Colors, index)
					part.Material = Enum.Material.SmoothPlastic
					if part:IsA("MeshPart") then
						part.TextureID = ""
					end
				end
			end
		end
		-- Traînée à la couleur de la lame
		local body = model:FindFirstChildWhichIsA("BasePart", true) :: BasePart
		local edge = BladeAuras.Edges[ctx.BladeId]
		local trail = Instance.new("Trail")
		local pivot = model:GetPivot()
		local function at(height: number): Attachment
			return attach(body, body.CFrame:PointToObjectSpace(pivot * Vector3.new(0, height, 0)))
		end
		trail.Attachment0, trail.Attachment1 = at(long * 0.55), at(long * 0.55 + look.Trail.Width * size)
		trail.FaceCamera = true
		trail.Lifetime = look.Trail.Seconds
		trail.LightInfluence = 0
		trail.Color = ColorSequence.new(if cfg.Colors then pick(cfg.Colors, index) else Color3.fromHex(edge.Colors[1]))
		trail.Transparency = NumberSequence.new(0.1, 1)
		trail.WidthScale = NumberSequence.new(1, 0)
		trail.Enabled = false
		trail.Parent = body
		model:PivotTo(FAR_AWAY)
		model.Parent = all

		local share = (index - 0.5) / cfg.Count
		local angle = index * 2.4 -- jamais deux voisines de suite
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local start, finish, way
		local appear, hit, travel
		if rain then
			local spread = if index == cfg.Count then 0.1 else math.sqrt(rng:NextNumber(0.1, 1)) * look.Rain.Spread
			finish = ctx.Ground + out * spread * ctx.Radius
			start = finish + (UP * look.Rain.High + ctx.Ahead * look.Rain.Drift) * ctx.Scale
			way = (finish - start).Unit
			finish -= way * long * 0.72 -- la pointe entre dans le sol
			travel = look.Rain.Seconds / span
			hit = from + share * (to - from)
			appear = hit - travel
		else
			local tall = if cfg.Mode == "Star" then 0.55 else 0.25 + 0.75 * ((index * 0.618) % 1)
			way = -(out + UP * tall).Unit
			-- Elles s'arrêtent la pointe devant lui, tout autour : une cage, pas des lames dans son corps
			local rest = halfOf(ctx.Model, way) + look.Gap * ctx.Scale + long
			start = ctx.Prey - way * math.max(ctx.Radius * look.Dome, rest * 1.3)
			finish = ctx.Prey - way * rest
			travel = look.HitSeconds / span
			if cfg.Mode == "Star" then
				appear = from + share * (to - from) * 0.5
				hit = to
			else
				appear = from + share * (to - from) * 0.4
				hit = from + (to - from) * (0.5 + 0.5 * share)
			end
		end
		table.insert(copies, {
			Model = model,
			Start = start,
			Finish = finish,
			Way = way,
			At = appear,
			Hit = hit,
			Travel = travel,
			Spin = angle,
			Trail = trail,
			State = 0,
		})
	end
	local color = Color3.fromHex(BladeAuras.Edges[ctx.BladeId].Colors[1])
	return {
		Step = function(t: number, u: number)
			for index, copy in copies do
				if u < copy.At or copy.State == 2 then
					continue
				end
				if copy.State == 0 then
					copy.State = 1
					if not rain then
						Fx.burst(copy.Start, if cfg.Colors then pick(cfg.Colors, index) else color, 3, 0.3 * ctx.Scale)
						SoundController:Play("blade_appear", nil, 1 + index * 0.04)
					end
				end
				local go = math.clamp((u - copy.Hit + copy.Travel) / copy.Travel, 0, 1)
				local spot = copy.Start:Lerp(copy.Finish, go * go)
				local spin = copy.Spin
				if not rain and go <= 0 then
					-- En place : elle recule un peu et tourne sur elle-même en attendant
					local ready = math.clamp((u - copy.At) * span / look.AppearSeconds, 0, 1)
					spot -= copy.Way * (1 - backOut(ready)) * -2 * ctx.Scale
					spot += UP * math.sin(t * 5 + index) * 0.15 * ctx.Scale
					spin += t * 3
				end
				copy.Trail.Enabled = go > 0
				copy.Model:PivotTo(pointed(spot, copy.Way, spin))
				if go >= 1 then
					copy.State = 2
					local strong = cfg.Mode ~= "Star" or index == 1
					if strong then
						SoundController:Play("scene_cut", nil, 0.95 + index * 0.03)
						CameraShake.shake(if rain then 0.5 else 0.35, 0.15)
					end
					if rain then
						local foot = copy.Finish + copy.Way * long * 0.72
						Fx.burst(foot + UP, color, 5, 0.4 * ctx.Scale)
						DashFx.dust(foot, Throws.Dust)
						DashFx.waves(
							{ { On = "Ground", From = 1, To = 11 * ctx.Scale, Seconds = 0.32, Delay = 0, Ahead = 0 } },
							foot,
							foot,
							ctx.Ahead
						)
						SoundController:Play("star_strike")
					end
				end
			end
		end,
		Blast = function(_t: number)
			all:Destroy()
		end,
		Destroy = function()
			all:Destroy()
		end,
	}
end

----------------------------------------------------------------------------------------------------
-- Rubans : un point qui tourne et laisse sa traînée. Le dessin, c'est la traînée

local function ribbon(parent: Instance, width: number, seconds: number, color: Color3): (Part, Trail)
	local part = ghost("Ribbon", FAR_AWAY.Position)
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = attach(part, UP * width / 2), attach(part, -UP * width / 2)
	trail.FaceCamera = true
	trail.Lifetime = seconds
	trail.MinLength = 0.05
	trail.LightInfluence = 0
	trail.LightEmission = 0.15
	trail.Color = ColorSequence.new(color:Lerp(WHITE, 0.25), color)
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(0.6, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.WidthScale = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(0.22, 1),
		NumberSequenceKeypoint.new(1, 0),
	})
	trail.Enabled = false
	trail.Parent = part
	part.Parent = parent
	return part, trail
end

-- Une âme ou une étoile, en tête d'un ruban
local function soul(parent: Instance, size: number, color: Color3): Part
	local part = ghost("Soul", FAR_AWAY.Position)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(size * 2.4, size * 2.4)
	gui.LightInfluence = 0
	gui.Parent = part
	for _, look in { { Color = color, Size = 1 }, { Color = WHITE, Size = 0.5 } } do
		local label = Instance.new("ImageLabel")
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.5)
		label.Size = UDim2.fromScale(look.Size, look.Size)
		label.Image = BladeAuras.Textures.Glow
		label.ImageColor3 = look.Color
		label.Parent = gui
	end
	part.Parent = parent
	return part
end

-- Un coup de vent : des courbes recalculées à chaque image (des Beams en Bézier), et pas une Trail, qui devient un
-- polygone dès que le jeu rame. Plusieurs traits superposés : la couleur, un cœur clair, un filet qui l'accompagne.
-- `path(lag)` donne sa place il y a `lag` secondes, la tête à 0.
type Gust = { Set: (path: (lag: number) -> Vector3, width: number) -> () }

local function stroke(part: Part, seconds: number, color: Color3, look: Throws.WindStroke): Gust
	local shape = Throws.Elements.Winds
	local knots: { Attachment } = {}
	local beams: { Beam } = {}
	local tint = color:Lerp(WHITE, look.Pale)
	for index in shape.Knots do
		knots[index] = attach(part)
		if index > 1 then
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = knots[index - 1], knots[index]
			beam.FaceCamera = true
			beam.LightInfluence = 0
			beam.LightEmission = 0 -- en lumière ajoutée, le ruban laisserait voir à travers
			beam.Segments = shape.Segments
			beam.ZOffset = look.Over
			beam.Color = ColorSequence.new(tint)
			beam.Transparency = NumberSequence.new(look.Clear)
			beam.Parent = part
			beams[index - 1] = beam
		end
	end
	return {
		Set = function(path, width)
			local rise = UP * look.Rise * width
			local thick = width * look.Wide
			for index, at in shape.Knots do
				local lag = at * seconds + look.Lag
				local here = path(lag) + rise
				-- Vers la queue
				local early = math.max(lag - 0.01, 0)
				local along = (path(lag + 0.01) - path(early)) / (lag + 0.01 - early)
				local speed = along.Magnitude
				local across = along:Cross(if math.abs(along.Y) > speed * 0.95 then Vector3.xAxis else UP)
				knots[index].WorldCFrame = if speed > 0.01
					then CFrame.fromMatrix(here, along / speed, across.Unit)
					else CFrame.new(here)
				local before, after = beams[index - 1], beams[index]
				if before then
					before.CurveSize1 = speed * (at - shape.Knots[index - 1]) * seconds / 3
					before.Width1 = thick * shape.Widths[index]
				end
				if after then
					after.CurveSize0 = speed * (shape.Knots[index + 1] - at) * seconds / 3
					after.Width0 = thick * shape.Widths[index]
				end
			end
		end,
	}
end

local function gust(part: Part, seconds: number, color: Color3): Gust
	local strokes: { Gust } = {}
	for _, look in Throws.Elements.Winds.Strokes do
		table.insert(strokes, stroke(part, seconds, color, look))
	end
	return {
		Set = function(path, width)
			for _, item in strokes do
				item.Set(path, width)
			end
		end,
	}
end

function builders.Winds(cfg, ctx): Live
	local look = Throws.Elements.Winds
	local all = folder("ThrowWinds")
	type Wind = { Gust: Gust, Soul: Part?, Width: number, Angle: number, High: number, Speed: number, Phase: number }
	local list: { Wind } = {}
	local base = ghost("Winds", ctx.Ground)
	base.Parent = all
	for index = 1, cfg.Count do
		local color = pick(cfg.Colors, index)
		table.insert(list, {
			Gust = gust(base, cfg.Seconds, color),
			Soul = if cfg.Heads then soul(all, cfg.Heads * ctx.Scale ^ 0.5, color) else nil,
			Width = cfg.Width * ctx.Scale * rng:NextNumber(0.7, 1.2),
			Angle = index / cfg.Count * TAU,
			High = (index - 0.5) / cfg.Count,
			Speed = rng:NextNumber(0.85, 1.2),
			Phase = rng:NextNumber() * TAU,
		})
	end
	local blastAt: number? = nil
	local inward = cfg.Inward -- secondes d'une chute vers le centre
	return {
		Step = function(t: number, u: number)
			if u < 0 then
				return
			end
			local gone = if blastAt then t - blastAt else 0
			if gone > look.FadeSeconds then
				all:Destroy()
				return
			end
			local now = t - ctx.MarkAt
			for _, wind in list do
				-- Chacun monte en spirale, puis repart du bas (ou du bord, s'il est aspiré) ; sa queue ne remonte pas
				-- plus loin que sa naissance
				local rate = (if inward then 1 / inward else look.Climb) * wind.Speed
				local raw = now * rate + wind.High
				local born = math.floor(raw)
				local function path(lag: number): Vector3
					local clock = math.max(now - lag, 0)
					local cycle = math.max(clock * rate + wind.High - born, 0)
					clock = (cycle + born - wind.High) / rate
					local angle = wind.Angle + clock * cfg.Turns * wind.Speed * TAU
					local radius, height
					if inward then
						radius = cfg.Radius[1] * (1 - cycle) ^ 1.3 + 0.12
						height = cfg.Height * (0.4 + 0.5 * math.sin(wind.Phase)) * (1 - cycle)
							+ cycle * ctx.Height / ctx.Scale * 0.6
						angle += cycle * cycle * 5
					else
						radius = cfg.Radius[1] + (cfg.Radius[2] - cfg.Radius[1]) * cycle
						radius *= 1 + 0.1 * math.sin(clock * 6 + wind.Phase)
						height = 0.6 + cfg.Height * cycle
					end
					radius *= 1 + gone * look.BlastOut
					return ctx.Ground
						+ Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius * ctx.Radius
						+ UP * ((height + (cfg.Up or 0)) * ctx.Scale + gone * look.BlastUp)
				end
				-- Il naît et meurt en s'amincissant
				local cycle = raw - born
				local thick = math.min(cycle / look.Ends, (1 - cycle) / look.Ends, now / 0.15, 1)
					* (1 - gone / look.FadeSeconds)
				wind.Gust.Set(path, wind.Width * thick)
				if wind.Soul then
					wind.Soul.Position = if thick > 0.3 then path(0) else FAR_AWAY.Position
				end
			end
		end,
		Blast = function(t: number)
			blastAt = t
		end,
		Destroy = function()
			all:Destroy()
		end,
	}
end

function builders.Tail(cfg, ctx): Live
	local look = Throws.Elements.Tail
	local all = folder("ThrowTail")
	local list: { { Part: Part, Trail: Trail } } = {}
	local size = math.sqrt(ctx.BladeScale)
	for index = 1, cfg.Count do
		local part, trail = ribbon(all, cfg.Width * size, look.Seconds, pick(cfg.Colors, index))
		table.insert(list, { Part = part, Trail = trail })
	end
	local looseAt: number? = nil
	return {
		Loose = function(t: number)
			looseAt = t
		end,
		Step = function(t: number, _u: number)
			if not looseAt then
				return
			end
			local tip, way = ctx.Tip(), ctx.Way()
			local side = way:Cross(UP)
			side = if side.Magnitude > 0.05 then side.Unit else Vector3.xAxis
			local over = side:Cross(way)
			local grow = math.clamp((t - looseAt) / 0.2, 0, 1)
			for index, item in list do
				local angle = index / #list * TAU + (t - looseAt) * cfg.Turns * TAU
				item.Part.Position = tip
					- way * look.Back * size
					+ (side * math.cos(angle) + over * math.sin(angle)) * cfg.Radius * size * grow
				item.Trail.Enabled = t - looseAt > 0.03
			end
		end,
		Pass = function()
			looseAt = nil
			for _, item in list do
				item.Trail.Enabled = false
			end
			Debris:AddItem(all, look.Seconds)
		end,
		Destroy = function()
			all:Destroy()
		end,
	}
end

----------------------------------------------------------------------------------------------------
-- Faisceaux, colonne de lumière

local function beamOf(
	parent: Instance,
	a: Attachment,
	b: Attachment,
	color: Color3,
	texture: string,
	emission: number
): Beam
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a, b
	beam.Texture = texture
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureSpeed = 0
	beam.FaceCamera = true
	beam.LightInfluence = 0
	beam.LightEmission = emission
	beam.Segments = 1
	beam.Width0, beam.Width1 = 0, 0
	beam.Color = ColorSequence.new(color)
	beam.Transparency = NumberSequence.new(Throws.Elements.Rays.Transparency)
	beam.Parent = parent
	return beam
end

function builders.Rays(cfg, ctx): Live
	local all = folder("ThrowRays")
	local heart = ghost("Heart", ctx.Prey)
	heart.Parent = all
	local goal = attach(heart)
	local rays: { { Beam: Beam, Core: Beam } } = {}
	for index = 1, cfg.Count do
		local source = ghost("Source", ctx.Prey)
		if cfg.High then
			source.Position = ctx.Ground + UP * cfg.High * ctx.Scale -- tous partent de l'astre
			local angle = index / cfg.Count * TAU
			local foot = ghost("Foot", ctx.Ground + Vector3.new(math.cos(angle), 0, math.sin(angle)) * ctx.Radius * 0.9)
			foot.Parent = all
			goal = attach(foot)
		else
			local angle = index * 2.4
			source.Position = ctx.Prey
				+ (Vector3.new(math.cos(angle), 0.6, math.sin(angle))).Unit
					* ctx.Radius
					* Throws.Elements.Swarm.Dome
		end
		source.Parent = all
		local from = attach(source)
		local glow = Choreo.FxTextures.DashGlow
		local beam = beamOf(source, from, goal, pick(cfg.Colors, index), glow, 0.4)
		local core = beamOf(source, from, goal, WHITE, glow, 0.4)
		core.ZOffset = 0.3
		table.insert(rays, { Beam = beam, Core = core })
	end
	local from, to = cfg.From or 0, cfg.To or 1
	return {
		Step = function(t: number, u: number)
			if not cfg.High then
				heart.Position = middleOf(ctx)
			end
			for index, ray in rays do
				-- L'un après l'autre, puis tous ensemble, de plus en plus larges
				local open = math.clamp((u - from - (index - 1) / #rays * (math.min(to, 1) - from) * 0.6) / 0.08, 0, 1)
				local close = math.clamp((to - u) / 0.1, 0, 1)
				local strong = math.clamp((u - from) / (1 - from), 0, 1) ^ 2
				local wide = (cfg.Width[1] + (cfg.Width[2] - cfg.Width[1]) * strong) * ctx.Scale * open * close
				wide *= 1 + 0.15 * math.noise(t * 14, index * 3.7)
				ray.Beam.Width0, ray.Beam.Width1 = wide * 0.5, wide * 1.6
				ray.Core.Width0, ray.Core.Width1 = wide * 0.16, wide * 0.6
			end
		end,
		Blast = function(_t: number)
			all:Destroy()
		end,
		Destroy = function()
			all:Destroy()
		end,
	}
end

function builders.Pillar(cfg, ctx): Live
	local look = Throws.Elements.Pillar
	local all: Folder? = nil
	return {
		Blast = function(_t: number)
			local made = folder("ThrowPillar")
			local stay = cfg.Stay or look.Stay
			all = made
			local size = ctx.Scale * (if ctx.Awake then Throws.Awake.Blast else 1)
			local foot = ghost("Foot", ctx.Ground - UP * 2)
			foot.Parent = made
			local low, high = attach(foot), attach(foot, UP * cfg.Height * size)
			local glow = Choreo.FxTextures.DashGlow
			for layer, color in { pick(cfg.Colors, 1), pick(cfg.Colors, 2), WHITE } do
				local beam = beamOf(foot, low, high, color, glow, 0.35)
				beam.ZOffset = layer * 0.4 - 1
				beam.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.05),
					NumberSequenceKeypoint.new(0.6, 0.2),
					NumberSequenceKeypoint.new(1, 1),
				})
				local wide = cfg.Width * size * look.Core ^ (layer - 1)
				TweenService:Create(
					beam,
					TweenInfo.new(look.InSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Width0 = wide, Width1 = wide * 1.25 }
				):Play()
				task.delay(look.InSeconds + stay, function()
					if beam.Parent then
						TweenService:Create(
							beam,
							TweenInfo.new(look.OutSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
							{ Width0 = 0, Width1 = 0 }
						):Play()
					end
				end)
			end
			Debris:AddItem(made, look.InSeconds + stay + look.OutSeconds + 0.1)
		end,
		Destroy = function()
			if all then
				all:Destroy()
			end
		end,
	}
end

----------------------------------------------------------------------------------------------------
-- Orb : la sphère noire qui grossit, avale l'animal, puis s'effondre sur elle-même

function builders.Orb(cfg, ctx): Live
	local look = Throws.Elements.Orb
	local ball = ghost("ThrowOrb", ctx.Prey)
	ball.Shape = Enum.PartType.Ball
	ball.Transparency = 0
	ball.Material = Enum.Material.SmoothPlastic
	ball.Color = Color3.fromHex(look.Color)
	ball.Size = Vector3.one * 0.05
	local home = folder("ThrowOrbRings")
	local rings = {}
	for _, ring in look.Rings do
		local _, place = Shapes.make(ring.Mesh, Color3.fromHex(ring.Color), home)
		table.insert(rings, { Look = ring, Place = place })
	end
	local from = cfg.From or 0
	local full = math.max(cfg.Size * ctx.Scale, ctx.Height * 1.25)
	local blastAt: number? = nil
	return {
		Step = function(t: number, u: number)
			if u < from then
				return
			end
			ball.Parent = Workspace
			local size
			if blastAt then
				size = full * (1 - math.clamp((t - blastAt) / look.CollapseSeconds, 0, 1))
			else
				-- Une perle d'abord, au-dessus de lui, puis d'un coup elle l'avale
				local open = math.clamp((u - from) / 0.15, 0, 1)
				local eat = math.clamp((u - look.SwallowAt) / (1 - look.SwallowAt), 0, 1)
				size = full * (0.3 * backOut(open) + 0.7 * eat * eat)
				size *= 1 + look.Pulse * math.sin(t * 30)
			end
			local eaten = math.clamp((u - look.SwallowAt) / (1 - look.SwallowAt), 0, 1)
			local above = ctx.Prey + UP * (ctx.Height * 0.5 + full * 0.3)
			ball.Size = Vector3.one * math.max(size, 0.05)
			ball.Position = above:Lerp(middleOf(ctx), eaten)
			for _, ring in rings do
				local turn = CFrame.Angles(math.rad(ring.Look.Tilt), 0, 0)
					* CFrame.Angles(0, 0, t * ring.Look.Turns * TAU)
				ring.Place(CFrame.new(ball.Position) * turn, Vector3.one * size * ring.Look.Size)
			end
		end,
		Blast = function(t: number)
			blastAt = t
		end,
		Destroy = function()
			ball:Destroy()
			home:Destroy()
		end,
	}
end

----------------------------------------------------------------------------------------------------
-- Tint : l'animal prend la couleur de la technique ; Flicker : il clignote (électrocuté)

function builders.Tint(cfg, ctx): Live
	local glow = Instance.new("Highlight")
	glow.Name = "ThrowTint"
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.FillTransparency = 1
	glow.OutlineTransparency = 1
	glow.Enabled = false
	glow.Adornee = ctx.Model
	glow.Parent = Workspace
	return {
		Step = function(t: number, u: number)
			if u < 0 then
				return
			end
			glow.Enabled = true
			local beat = math.floor(t / Throws.Elements.Flicker)
			local a = math.clamp(u / 0.25, 0, 1)
			local color = pick(cfg.Colors, 1)
			if cfg.Flicker then
				a = if beat % 3 == 0 then 0.2 else 1
				color = pick(cfg.Colors, beat % #cfg.Colors + 1)
			elseif #cfg.Colors > 1 then
				-- D'une couleur à l'autre
				local pace = t * 4
				color = pick(cfg.Colors, math.floor(pace) + 1):Lerp(pick(cfg.Colors, math.floor(pace) + 2), pace % 1)
			end
			glow.FillColor = color
			glow.OutlineColor = color:Lerp(WHITE, 0.5)
			glow.FillTransparency = 1 - (1 - cfg.Fill) * a
			glow.OutlineTransparency = 1 - a
		end,
		Blast = function(_t: number)
			glow:Destroy()
		end,
		Destroy = function()
			glow:Destroy()
		end,
	}
end

----------------------------------------------------------------------------------------------------
-- Eruption : des flammes jaillissent tout autour, une grande sous lui à la fin ; Sparks : gerbes d'étincelles

function builders.Eruption(cfg, ctx): Live
	local extras: { Instance } = {}
	local done = 0
	return {
		Step = function(_t: number, u: number)
			if u < 0 or u >= 1 or done >= cfg.Count or u < 0.25 + 0.6 * done / cfg.Count then
				return
			end
			done += 1
			local angle = done * 2.4
			local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local foot = ctx.Ground + out * ctx.Radius * Throws.Elements.Eruption.Out
			table.insert(extras, Fire.burst(foot, cfg.Small * ctx.Scale))
			SoundController:Play("fire_spout", nil, 0.9 + done * 0.05)
			CameraShake.shake(0.5, 0.2)
		end,
		Blast = function(_t: number)
			local size = ctx.Scale * (if ctx.Awake then Throws.Awake.Blast else 1)
			table.insert(extras, Fire.burst(ctx.Ground, cfg.Big * size))
		end,
		Destroy = function()
			for _, item in extras do
				item:Destroy()
			end
		end,
	}
end

function builders.Sparks(cfg, ctx): Live
	local done = 0
	local size = Throws.Elements.Sparks.Size * ctx.Scale
	local function gush(at: Vector3)
		for index, hex in cfg.Colors do
			Fx.burst(at, Color3.fromHex(hex), math.ceil(cfg.Count / #cfg.Colors), size * (1 + index * 0.2))
		end
	end
	return {
		Pass = function()
			gush(ctx.Ground + UP)
		end,
		Step = function(_t: number, u: number)
			if u >= 0.1 and u < 1 and done < cfg.Times and u >= (done + 0.4) / cfg.Times then
				done += 1
				gush(middleOf(ctx))
			end
		end,
		Blast = function(_t: number)
			gush(ctx.Ground + UP * 2)
		end,
		Destroy = function() end,
	}
end

----------------------------------------------------------------------------------------------------
-- Bouquet : feu d'artifice de l'épée Bouquet Final (Config/Fireworks.Throw). La lame traîne une gerbe d'étincelles, des
-- fusées partent autour de l'animal, tout se tait, puis le bouquet éclate à sa place et remplit le ciel

function builders.Bouquet(_cfg, ctx): Live
	local look = FireworksConfig.Throw
	local part = ghost("SwordFuse", ctx.Prey)
	local point = attach(part)
	local tail = Fireworks.trail(point, "Gold", look, ctx.Scale)
	part.Parent = Workspace
	local alive, burning = true, false
	local shot = 0
	local rockets = look.Rockets
	local function burn(on: boolean)
		if burning ~= on then
			burning = on
			for _, emitter in tail do
				emitter.Enabled = on
			end
		end
	end
	return {
		Loose = function(_t: number)
			part.Position = ctx.Tip()
			burn(true)
		end,
		Step = function(_t: number, u: number)
			if burning then
				part.Position = ctx.Tip()
			end
			if u >= 1 then
				burn(false)
			end
			while shot < rockets.Count and u >= rockets.From + (rockets.To - rockets.From) * shot / rockets.Count do
				shot += 1
				local angle = shot * 2.4 -- jamais deux fois du même côté
				local out = Vector3.new(math.sin(angle), 0, math.cos(angle)) * ctx.Radius * between(rockets.Out)
				local from = ctx.Ground + out
				local to = from + out * 0.4 + UP * between(rockets.High) * ctx.Scale
				local kind = FireworksConfig.Order[(shot - 1) % #FireworksConfig.Order + 1]
				Fireworks.rocket(from, to, kind, between(rockets.Scale) * ctx.Scale, true, rockets.Rise)
				SoundController:Play("sword_rocket", nil, 0.9 + 0.05 * (shot % 5))
			end
		end,
		Blast = function(_t: number)
			burn(false)
			local frame = CFrame.lookAlong(ctx.Ground, -ctx.Ahead)
			for _, one in look.Bouquet do
				task.delay(one[1], function()
					if alive then
						local at = (frame * CFrame.new(Vector3.new(one[2], one[3], one[4]) * ctx.Scale)).Position
						Fireworks.burst(at, one[5], one[6] * ctx.Scale, true)
					end
				end)
			end
		end,
		Destroy = function()
			alive = false
			part:Destroy()
		end,
	}
end

----------------------------------------------------------------------------------------------------

function Elements.make(cfg: ThrowScenes.Element, ctx: Context): Live
	local build = builders[cfg.Kind] or Heaven.Builders[cfg.Kind]
	return build(cfg, ctx)
end

-- Le plan vu de loin (lame éveillée) : la même technique en géant, autour d'une colonne de lumière
function Elements.far(list: { ThrowScenes.Element }, colors: { string }, ctx: Context, t: number): { Live }
	local far = Throws.Awake.Far
	local big = table.clone(ctx)
	big.Scale *= far.Grow
	big.Radius *= far.Grow
	big.MarkAt, big.CatchAt = t, t + far.Seconds
	local made: { Live } = {}
	local burning = false
	for _, from in list do
		if not far.Kinds[from.Kind] then
			continue
		end
		local cfg = table.clone(from)
		if cfg.Kind ~= "Winds" then
			cfg.From, cfg.To = 0, 10 -- tout de suite, et jusqu'à la fin du plan
			cfg.Behind = true
		end
		if cfg.Kind == "Eruption" then
			cfg.Big *= Throws.Awake.FarBlast / far.Grow
			burning = true
		end
		local item = builders[cfg.Kind](cfg, big)
		if cfg.Kind == "Eruption" and item.Blast then
			item.Blast(t)
		end
		table.insert(made, {
			-- Son propre temps : la technique a déjà eu lieu
			Step = function(now: number, _u: number)
				if item.Step then
					item.Step(now, (now - t) / far.Seconds)
				end
			end,
			Destroy = item.Destroy,
		})
	end
	if not burning then
		local cfg = far.Column
		local column = builders.Pillar(
			{ Kind = "Pillar", Width = cfg.Width, Height = cfg.Height, Stay = cfg.Stay, Colors = colors },
			big
		)
		if column.Blast then
			column.Blast(t)
		end
		table.insert(made, { Destroy = column.Destroy })
	end
	DashFx.dust(ctx.Ground, far.Dust)
	return made
end

-- Les images que cette technique montrera : à charger avant la scène (Fire.warm)
function Elements.images(list: { ThrowScenes.Element }?): { string }
	local found: { string } = {}
	for _, cfg in list or {} do
		if cfg.Kind == "Film" then
			for _, id in sheetOf(cfg) do
				table.insert(found, id)
			end
		elseif cfg.Kind == "Gate" then
			for _, id in Heaven.images() do
				table.insert(found, id)
			end
		end
	end
	return found
end

return Elements
