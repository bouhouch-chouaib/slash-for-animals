--!strict
-- Ce qui arrive à l'animal entre l'impact et l'œuf (Config/Throws, Scene.Finish) : feu, traits de lame, feuilles
-- ou pétales, sol qui éclate. Chaque lame combine ce qu'elle veut ; la scène prévient à chaque moment (Moment).
-- Tout est local et rangé par Destroy.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Blades = require(ReplicatedStorage.Config.Blades)
local Focus = require(ReplicatedStorage.Config.SniperFocus)
local Theme = require(ReplicatedStorage.Config.Theme)
local Throws = require(ReplicatedStorage.Config.Throws)
local CameraShake = require(script.Parent.Parent.Parent.CameraShake)
local SoundController = require(script.Parent.Parent.Parent.SoundController)
local DashFx = require(script.Parent.Parent.Parent.DashController.DashFx)
local Fx = require(script.Parent.Parent.Parent.ThrowController.Fx)
local Stage = require(script.Parent.Parent.Stage)
local Elements = require(script.Parent.Elements)
local Fire = require(script.Parent.Fire)

export type Context = {
	Scene: Throws.Scene,
	BladeId: string,
	Character: Model,
	Model: Model, -- l'animal
	Height: number,
	Ground: Vector3, -- ses pieds
	Prey: Vector3, -- son milieu
	Ahead: Vector3,
	Scale: number,
	Radius: number, -- de la scène autour de lui
	Awake: boolean,
	BladeScale: number,
	MarkAt: number, -- début de la technique
	CatchAt: number, -- le joueur se pose
	At: { [string]: number }, -- début de chaque plan (s)
	BlastAt: number, -- l'explosion
	RecallAt: number, -- la lame repart
	Afar: boolean, -- mode Lancer : le joueur n'est pas là
	Zenith: Vector3, -- Judge : où la lame attend, dans le ciel
	Blade: () -> (CFrame, number), -- la lame en ce moment, et sa taille
	Total: number,
	Tip: () -> Vector3, -- pointe de la lame
	Way: () -> Vector3, -- sens du vol
}
-- Loose : la lame s'arrache de la main ; Pass : elle a traversé (ou cogné) ; Again : elle repasse ; Mark : la
-- technique ; Quake : la lame géante s'abat ; Catch : le joueur se pose ; Blast : l'animal disparaît ; Far : vu de loin
export type Moment = "Loose" | "Pass" | "Again" | "Mark" | "Quake" | "Catch" | "Blast" | "Far"
export type Finish = {
	Moment: (self: Finish, name: Moment, t: number) -> (),
	Step: (self: Finish, t: number) -> (), -- à chaque image
	Destroy: (self: Finish) -> (),
}

local Finish = {}

local WHITE = Color3.fromHex(Theme.Colors.WarmWhite)
local UP = Vector3.yAxis

local rng = Random.new()

local function between(pair: { number }): number
	return rng:NextNumber(pair[1], pair[2])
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

-- Trait de lame devant l'animal : il file d'un bout à l'autre, puis s'amincit. `angle` : pente à l'écran (degrés) ;
-- `near` : avancé de tant de studs vers la caméra, mais caché par ce qui est devant (le joueur) ; sans : par-dessus tout
function Finish.cut(at: Vector3, angle: number, length: number, color: Color3, stay: number, near: number?)
	local cfg = Throws.Cuts
	local part = ghost("BladeCut", at)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(length, length)
	gui.AlwaysOnTop = near == nil
	gui.StudsOffset = Vector3.zAxis * (near or 0)
	gui.LightInfluence = 0
	gui.ClipsDescendants = false
	gui.Parent = part
	local holder = Instance.new("Frame") -- tourne avec le trait : il se dessine depuis son bout
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(1, 1)
	holder.Rotation = angle
	holder.Parent = gui
	for layer, look in { { Color = color, Wide = 1.9 }, { Color = WHITE, Wide = 1 } } do
		local label = Instance.new("ImageLabel")
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0, 0.5)
		label.Position = UDim2.fromScale(0, 0.5)
		label.Size = UDim2.fromScale(0.02, cfg.Width * look.Wide)
		label.Image = Focus.Textures.Slash
		label.ImageColor3 = look.Color
		label.ZIndex = layer
		label.Parent = holder
		TweenService:Create(label, TweenInfo.new(cfg.Draw), { Size = UDim2.fromScale(1, cfg.Width * look.Wide) }):Play()
		task.delay(cfg.Draw, function()
			if label.Parent then
				TweenService:Create(
					label,
					TweenInfo.new(stay, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
					{ Size = UDim2.fromScale(1, 0), ImageTransparency = 0.3 }
				):Play()
			end
		end)
	end
	part.Parent = Workspace
	Debris:AddItem(part, cfg.Draw + stay + 0.05)
end

type Flake = {
	Part: Part,
	Angle: number,
	Out: number,
	High: number,
	Spin: number,
	Tumble: Vector3,
	Away: Vector3,
}

function Finish.new(ctx: Context): Finish
	local finish = ctx.Scene.Finish
	local fireCfg = Throws.RingOfFire
	local color = Color3.fromHex(ctx.Scene.Colors[2])
	local extras: { Instance } = {}
	local comet: Fire.Comet? = nil
	local ring: Fire.Ring? = nil
	local looseAt, blastAt = 0, math.huge
	local over = false -- scène rangée
	local lines = 0 -- traits déjà donnés pendant la technique
	local voice = finish.Voice
	local blade = Blades.ById[ctx.BladeId]
	local blastCue = `scene_blast_{Throws.BlastSounds[if blade then blade.Rarity else "Common"] or 3}`

	-- La matière de la lame. Un élément qui échoue ne casse pas la cinématique : il manque, c'est tout
	local live: { Elements.Live } = {}
	for _, element in finish.Elements or {} do
		local ok, made = pcall(Elements.make, element, ctx)
		if ok then
			table.insert(live, made)
		else
			warn(`[Finish] {ctx.BladeId}, {element.Kind} : {made}`)
		end
	end
	local function say(name: string?)
		if name then
			SoundController:Play(name, nil, if voice then voice.Pitch else nil)
		end
	end

	-- Tourbillon
	local flakes: { Flake } = {}
	local whirl: Folder? = nil
	local function makeWhirl()
		local cfg, look = Throws.Flakes, finish.Flakes
		if not look then
			return
		end
		local folder = Instance.new("Folder")
		folder.Name = "Whirl"
		for index = 1, look.Count do
			local part = ghost("Flake", ctx.Ground)
			part.Transparency = 0
			part.Size = Vector3.new(cfg.Size[1], cfg.Size[2], cfg.Size[3]) * rng:NextNumber(0.7, 1.25)
			part.Color = Color3.fromHex(look.Colors[(index - 1) % #look.Colors + 1])
			local oval = Instance.new("SpecialMesh")
			oval.MeshType = Enum.MeshType.Sphere
			oval.Parent = part
			part.Parent = folder
			local angle = rng:NextNumber() * math.pi * 2
			table.insert(flakes, {
				Part = part,
				Angle = angle,
				Out = between(cfg.Radius) * ctx.Radius,
				High = rng:NextNumber(0.02, 1) ^ 1.3 * look.Height * ctx.Scale,
				Spin = between(cfg.Spin) * math.pi * 2,
				Tumble = rng:NextUnitVector() * rng:NextNumber(4, 9),
				Away = Vector3.new(0, rng:NextNumber(0.1, 0.9), 0) * between(cfg.BlastSpeed),
			})
		end
		folder.Parent = Workspace
		whirl = folder
	end
	local function stepWhirl(t: number)
		local cfg = Throws.Flakes
		if not whirl then
			return
		end
		local grow = 1 - (1 - math.clamp((t - ctx.MarkAt) / cfg.GrowSeconds, 0, 1)) ^ 2
		local tight = math.clamp((t - ctx.CatchAt + 0.3) / 0.4, 0, 1)
		local near = 1 + (cfg.Tight - 1) * tight
		local gone = math.max(t - blastAt, 0)
		for _, flake in flakes do
			-- Elles tournent de plus en plus vite, puis l'explosion les souffle
			local clock = math.min(t, blastAt) - ctx.MarkAt
			local angle = flake.Angle + flake.Spin * clock * (1 + 0.35 * tight)
			local out = Vector3.new(math.sin(angle), 0, math.cos(angle))
			local wave = math.sin(clock * 5 + flake.Angle * 3) * 0.5
			local position = ctx.Ground
				+ out * flake.Out * near * (0.35 + 0.65 * grow)
				+ UP * (0.4 + flake.High * grow + wave * grow)
			if gone > 0 then
				local slow = (1 - math.exp(-3 * gone)) / 3 -- l'air les freine
				position += (out * flake.Away.Y * 1.3 + flake.Away) * slow * 1.6 - UP * 5 * gone * gone
			end
			local turn = flake.Tumble * t
			flake.Part.CFrame = CFrame.new(position) * CFrame.Angles(turn.X, turn.Y, turn.Z)
		end
	end

	local function shock(strength: number)
		local cfg = Throws.Shock
		DashFx.waves(cfg.Waves, ctx.Ground, ctx.Prey, ctx.Ahead)
		DashFx.bits(ctx.Ground, cfg.Bits, ctx.Character)
		DashFx.dust(ctx.Ground, Throws.Puff.Dust)
		CameraShake.shake(strength, 0.5)
		SoundController:Play("scene_shock")
	end

	-- Le sol se fend sous lui, jusqu'à la fin
	local function split(t: number)
		local cfg = Throws.Shock
		local stay = ctx.Total - t
		DashFx.cracks(ctx.Ground, ctx.Ahead, cfg.Cracks, stay, color, ctx.Character)
		DashFx.ring(ctx.Ground, cfg.Ring, stay, -ctx.Ahead, ctx.Character)
	end

	local made = {} :: Finish
	function made:Moment(name: Moment, t: number)
		local cuts = finish.Cuts
		if name == "Loose" then
			looseAt = t
			for _, item in live do
				if item.Loose then
					item.Loose(t)
				end
			end
			if finish.Fire then
				comet = Fire.comet()
			end
		elseif name == "Pass" then
			if comet then
				comet:Destroy()
				comet = nil
			end
			for _, item in live do
				if item.Pass then
					item.Pass()
				end
			end
			say(if voice then voice.Pass else nil)
			if finish.Shock then
				Fx.burst(ctx.Prey, WHITE, Throws.Puff.Cubes, Throws.Puff.Size)
				DashFx.waves(Throws.Shock.Hit, ctx.Ground, ctx.Prey, ctx.Ahead)
				SoundController:Play("scene_shock")
				CameraShake.shake(0.9, 0.3)
			end
		elseif name == "Again" then
			if cuts then
				Finish.cut(ctx.Prey, cuts.Last[#cuts.Last], cuts.Length * ctx.Scale, color, Throws.Cuts.Stay)
				SoundController:Play("scene_again")
				CameraShake.shake(0.4, 0.2)
			end
		elseif name == "Mark" then
			makeWhirl()
			say(if voice then voice.Mark else nil)
			if finish.Fire then
				ring = Fire.ring(ctx.Ground, ctx.Ahead)
				table.insert(
					extras,
					Fire.scorch(
						ctx.Ground,
						ctx.Radius * fireCfg.Scorch,
						fireCfg.DrawSeconds * 1.4,
						ctx.Total - ctx.MarkAt + Throws.ScorchStay
					)
				)
				SoundController:Play("fire_mark")
				CameraShake.shake(0.35, 0.4)
			end
			if finish.Shock and not ctx.At.Quake then
				shock(0.8)
				split(ctx.MarkAt)
			elseif finish.Flakes then
				DashFx.dust(ctx.Ground, Throws.Puff.Dust)
				SoundController:Play("leaf_mark")
			end
		elseif name == "Quake" then
			shock(1.6)
			split(t)
		elseif name == "Catch" then
			if finish.Fire or finish.Flakes then
				SoundController:Play("wind_mark")
			end
		elseif name == "Blast" then
			blastAt = t
			for _, item in live do
				if item.Blast then
					item.Blast(t)
				end
			end
			SoundController:Play(blastCue)
			if ctx.Awake then
				SoundController:Play("scene_awake")
			end
			say(if voice then voice.Blast else nil)
			if finish.Fire then
				local width = fireCfg.Blast.Width * ctx.Scale * (if ctx.Awake then Throws.Awake.Blast else 1)
				table.insert(extras, Fire.burst(ctx.Ground, width))
				Stage.hide(ctx.Model)
				if ring then
					ring:Destroy()
					ring = nil
				end
				CameraShake.shake(if ctx.Awake then 1.6 else 1, 0.7)
				SoundController:Play("fire_blast")
				return
			end
			-- Sans feu : les grands traits, puis il part en fumée
			local puff = Throws.Puff
			local middle = ctx.Model:GetBoundingBox().Position
			if cuts then
				for index, angle in cuts.Last do
					local long = cuts.Length * Throws.Cuts.LastScale * ctx.Scale
					if ctx.Awake then
						long *= Throws.Awake.Blast
					end
					task.delay((index - 1) * 0.05, function()
						Finish.cut(middle, angle, long, color, Throws.Cuts.LastSeconds, ctx.Radius)
					end)
				end
				SoundController:Play("scene_cut", nil, 0.85)
			end
			Stage.hide(ctx.Model)
			local cloud, size = puff.Cloud, ctx.Height
			local function smoke(center: Vector3, grow: number)
				DashFx.dust(center, {
					Count = cloud.Count,
					Ring = cloud.Ring * size * grow,
					Size = { cloud.Size[1] * size * grow, cloud.Size[2] * size * grow },
					Speed = cloud.Speed,
				})
			end
			smoke(ctx.Ground, 1)
			smoke(middle, 1)
			for _, again in puff.Again do
				task.delay(again.At, function()
					if not over then
						smoke(ctx.Ground, again.Grow)
					end
				end)
			end
			for _, hex in { ctx.Scene.Colors[1], ctx.Scene.Colors[2] } do
				Fx.burst(middle, Color3.fromHex(hex), puff.Cubes * (if ctx.Awake then 2 else 1), puff.Size * ctx.Scale)
			end
			DashFx.waves(puff.Waves, ctx.Ground, ctx.Prey, ctx.Ahead)
			DashFx.dust(ctx.Ground, puff.Dust)
			if finish.Shock then
				shock(1)
			end
			CameraShake.shake(if ctx.Awake then 1.2 else 0.7, 0.5)
		elseif name == "Far" then
			if finish.Fire then
				table.insert(
					extras,
					Fire.burst(ctx.Ground, fireCfg.Blast.Width * ctx.Scale * Throws.Awake.Blast * Throws.Awake.FarBlast)
				)
			else
				local ok, giant = pcall(Elements.far, finish.Elements or {}, ctx.Scene.Colors, ctx, t)
				if ok then
					for _, item in giant do
						table.insert(live, item)
					end
				else
					warn(`[Finish] {ctx.BladeId}, de loin : {giant}`)
				end
			end
			SoundController:Play("scene_far")
			CameraShake.shake(0.8, 0.8)
		end
	end

	function made:Step(t: number)
		local progress = (t - ctx.MarkAt) / math.max(ctx.CatchAt - ctx.MarkAt, 0.1)
		for _, item in live do
			if item.Step then
				item.Step(t, progress)
			end
		end
		if ring then
			local since = t - ctx.MarkAt
			local draw = math.clamp(since / fireCfg.DrawSeconds, 0, 1)
			local close = math.clamp((t - (ctx.CatchAt - fireCfg.CloseSeconds)) / fireCfg.CloseSeconds, 0, 1)
			close = close * close * (3 - 2 * close)
			local middle = ctx.Model:GetBoundingBox().Position -- il se referme sur lui, où qu'il soit
			ring:Step(
				since,
				draw,
				ctx.Radius * (1 + (fireCfg.CloseRadius - 1) * close),
				fireCfg.Height * ctx.Scale * (1 + (fireCfg.CloseHeight - 1) * close),
				ctx.Ground:Lerp(Vector3.new(middle.X, ctx.Ground.Y, middle.Z), close)
			)
		end
		if comet then
			local grow = math.clamp((t - looseAt) / 0.2, 0, 1)
			comet:Step(t, ctx.Tip(), ctx.Way(), math.max(grow * ctx.BladeScale, 0.02))
		end
		-- Les coupes apparaissent une à une, de plus en plus vite
		local cuts = finish.Cuts
		if cuts and lines < cuts.Count and t < ctx.CatchAt then
			local u = (t - ctx.MarkAt) / ((ctx.CatchAt - ctx.MarkAt) * Throws.Cuts.Share)
			if u >= ((lines + 0.4) / cuts.Count) ^ 0.75 then
				lines += 1
				local spread = Throws.Cuts.Spread * ctx.Height
				local at = ctx.Model:GetBoundingBox().Position
					+ Vector3.new(0, rng:NextNumber(-1, 1), rng:NextNumber(-0.5, 0.5)) * spread
				-- D'une pente à l'autre, jamais deux fois la même
				local angle = (lines * 67) % 180 - 90 + rng:NextNumber(-8, 8)
				Finish.cut(at, angle, cuts.Length * ctx.Scale, color, Throws.Cuts.Stay)
				SoundController:Play("scene_cut", nil, 1 + lines * 0.04)
				CameraShake.shake(0.3, 0.12)
			end
		end
		stepWhirl(t)
	end

	function made:Destroy()
		over = true
		if ring then
			ring:Destroy()
			ring = nil
		end
		if comet then
			comet:Destroy()
			comet = nil
		end
		if whirl then
			whirl:Destroy()
			whirl = nil
		end
		for _, item in live do
			item.Destroy()
		end
		for _, item in extras do
			if item.Name ~= "Scorch" then -- la brûlure s'efface d'elle-même, sous l'œuf
				item:Destroy()
			end
		end
	end
	return made
end

return Finish
