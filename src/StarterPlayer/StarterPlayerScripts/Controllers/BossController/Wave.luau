--!strict
-- Les monstres des vagues, dessinés chez chaque joueur (doc 14 §3) : des animaux du jeu, bleutés, couverts de petits éclairs.
-- Leur place vient de BossWave, à l'heure du serveur : ce qu'on voit est ce qu'on frappe. Sans vie, l'électricité s'échappe et
-- l'animal, libéré, s'enfuit hors de l'arène.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local Boss = require(ReplicatedStorage.Config.Boss)
local Theme = require(ReplicatedStorage.Config.Theme)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local BossWave = require(ReplicatedStorage.Shared.BossWave)
local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local Strings = require(ReplicatedStorage.Shared.Strings)
local CameraShake = require(script.Parent.Parent.CameraShake)
local SoundController = require(script.Parent.Parent.SoundController)
local Fx = require(script.Parent.Parent.ThrowController.Fx)

local UIKit = require(
	game:GetService("Players").LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit")
)

export type Wave = {
	-- `mobs` : ceux qui restent, d'après le dernier état reçu ; `late` : temps écoulé, les autres disparaissent sans être libérés
	Step: (self: Wave, mobs: { BossWave.Mob }, now: number, dt: number, late: boolean) -> (),
	Struck: (self: Wave, id: number) -> BasePart?, -- la lame l'a touché ; rend d'où part le son
	Destroy: (self: Wave) -> (),
}

-- Une ligne brisée : ses coudes, et les traits qui les relient
type Arc = { Points: { Attachment }, Beams: { Beam } }
type Creature = {
	Model: Model,
	Root: BasePart,
	Rig: AnimalRig.Rig?,
	Height: number,
	Girth: number, -- hauteur et longueur mêlées : la mesure de ses éclairs et de sa barre de vie
	Mob: any, -- sa sorte (Config/Boss.Mobs)
	Arcs: { Arc },
	Veil: Highlight,
	Bar: BillboardGui,
	Fill: Frame,
	Place: Vector3?, -- au sol
	Facing: Vector3,
	StruckAt: number,
	Drawn: number, -- dernier dessin des éclairs
	Charging: boolean,
}

local look = Theme.Boss.Mob
local POP = 0.35
local KNEES = 4 -- points d'un éclair
local TURN = 12 -- vitesse à laquelle il se tourne
local FLASH = 0.12 -- éclat d'un coup, et recul
local RECOIL = 1.1 -- studs
local GIRTH = 1.15 -- pour un animal d'allure moyenne, Girth vaut sa hauteur
local LEAN = 16 -- penché en avant quand il charge, tassé en arrière quand il s'annonce (degrés)

-- L'animal libéré file droit vers le bord, puis disparaît
local FLEE = { Speed = 34, Hop = 1.6, HopSeconds = 0.32, Out = 3, Seconds = 2.2 }

local Wave = {}

local function hex(value: string): Color3
	return Color3.fromHex(value)
end

local function electrify(root: BasePart, girth: number): { Arc }
	local arcs: { Arc } = {}
	for index = 1, look.Arcs do
		local points: { Attachment }, beams: { Beam } = {}, {}
		for knee = 1, KNEES do
			local point = Instance.new("Attachment")
			point.Name = "Spark"
			point.Parent = root
			points[knee] = point
		end
		for knee = 1, KNEES - 1 do
			local beam = Instance.new("Beam")
			beam.Color = ColorSequence.new(hex(look.Arc))
			beam.LightEmission, beam.LightInfluence, beam.FaceCamera = 1, 0, true
			-- Il finit en pointe
			beam.Width0 = look.ArcWidth * girth * (1 - (knee - 1) / (KNEES - 1))
			beam.Width1 = look.ArcWidth * girth * (1 - knee / (KNEES - 1))
			beam.Segments = 1
			beam.Attachment0, beam.Attachment1 = points[knee], points[knee + 1]
			beam.Parent = root
			beams[knee] = beam
		end
		arcs[index] = { Points = points, Beams = beams }
	end
	return arcs
end

-- Chaque éclair monte le long du corps en zigzag, à un endroit au hasard
local function redraw(creature: Creature)
	local height = creature.Height
	for _, arc in creature.Arcs do
		local shown = math.random() < 0.75
		local angle = math.random() * math.pi * 2
		local low = math.random() * 0.4
		for knee, point in arc.Points do
			local out = creature.Girth * (0.56 + math.random() * 0.16)
			local turn = angle + (if knee % 2 == 0 then 0.45 else -0.2) + math.random() * 0.4
			local up = height * (low + (knee - 1) * 0.19 + math.random() * 0.06)
			point.Position = Vector3.new(math.cos(turn) * out, up, math.sin(turn) * out)
		end
		for _, beam in arc.Beams do
			beam.Enabled = shown
		end
	end
end

local function lifeBar(root: BasePart, height: number, girth: number): (BillboardGui, Frame)
	local cfg = look.Bar
	local gui = Instance.new("BillboardGui")
	gui.Name = "Life"
	gui.Adornee = root
	gui.Size = UDim2.fromScale(cfg.Width * girth, cfg.Height * girth)
	gui.StudsOffsetWorldSpace = Vector3.yAxis * (height + cfg.Lift)
	gui.LightInfluence = 0
	gui.Enabled = false
	local track = UIKit.frame(gui, "Track", UDim2.fromScale(1, 1), Theme.Colors.Ink)
	UIKit.corner(track, Theme.Corner.Panel)
	local fill = UIKit.frame(track, "Fill", UDim2.fromScale(1, 0.64), Theme.Boss.Bar.Color)
	fill.AnchorPoint = Vector2.new(0, 0.5)
	fill.Position = UDim2.fromScale(0.04, 0.5)
	UIKit.corner(fill, Theme.Corner.Panel)
	gui.Parent = root
	return gui, fill
end

local function create(mob: BossWave.Mob): Creature?
	local set = (Boss.Mobs :: any)[mob.Kind]
	local long = Animals.ById[mob.Look].Long
	local height = BossWave.height(mob.Kind, long, Boss)
	local girth = height * math.sqrt(long) / GIRTH
	local model = AnimalRig.build("BossMob", mob.Look, nil, height, CFrame.identity)
		or ProvisionalAnimal.build("BossMob", mob.Look, nil, nil, CFrame.identity)
	local root = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not root then
		model:Destroy()
		return nil
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		end
	end
	root.Anchored = true
	local veil = Instance.new("Highlight")
	veil.DepthMode = Enum.HighlightDepthMode.Occluded
	veil.FillColor = hex(look.Fill)
	veil.FillTransparency = look.Veil
	veil.OutlineColor = hex(look.Outline)
	veil.Parent = model
	local bar, fill = lifeBar(root, height, girth)
	return {
		Model = model,
		Root = root,
		Rig = AnimalRig.animate(model, mob.Look, mob.Id * 0.37),
		Height = height,
		Girth = girth,
		Mob = set,
		Arcs = electrify(root, girth),
		Veil = veil,
		Bar = bar,
		Fill = fill,
		Facing = Vector3.zAxis,
		StruckAt = -math.huge,
		Drawn = -math.huge,
		Charging = false,
	}
end

-- L'électricité s'échappe ; `free` : il s'enfuit, sinon il disparaît sur place (fin de la vague)
local function release(creature: Creature, free: boolean)
	local model, root = creature.Model, creature.Root
	local place = creature.Place
	if not place then
		model:Destroy()
		return
	end
	creature.Veil:Destroy()
	creature.Bar:Destroy()
	for _, arc in creature.Arcs do
		for _, beam in arc.Beams do
			beam:Destroy()
		end
	end
	local middle = place + Vector3.yAxis * creature.Height * 0.5
	Fx.burst(middle, hex(Theme.Boss.Bolt), 16, 1.3)
	SoundController:Play(Boss.Sounds.Freed, root)
	if not free then
		Fx.pop(model, POP, false)
		task.delay(POP, model.Destroy, model)
		return
	end
	UIKit.WorldFloatingText(
		place + Vector3.yAxis * (creature.Height + 2),
		Strings.get("Boss.Freed"),
		Theme.Colors.Energy,
		1.8
	)
	local center = Vector3.new(Boss.Arena.X, Boss.Arena.Y, Boss.Arena.Z)
	local out = (place - center) * Vector3.new(1, 0, 1)
	local way = if out.Magnitude > 1 then out.Unit else Vector3.zAxis
	local far = math.max(Boss.Arena.Radius - FLEE.Out - out.Magnitude, 4)
	local since, done = 0, false
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function(dt: number)
		since += dt
		local gone = math.min(since * FLEE.Speed, far)
		if not model.Parent then
			connection:Disconnect()
			return
		end
		local hop = math.abs(math.sin(since / FLEE.HopSeconds * math.pi)) * FLEE.Hop
		local at = (place :: Vector3) + way * gone + Vector3.yAxis * hop
		root.CFrame = CFrame.lookAlong(at, creature.Facing:Lerp(way, math.min(since * 6, 1)).Unit)
		if creature.Rig then
			creature.Rig:Step(dt, FLEE.Speed * dt)
		end
		if not done and (gone >= far or since > FLEE.Seconds) then
			done = true
			Fx.burst(at + Vector3.yAxis * 2, hex(Theme.Colors.WarmWhite), 8, 1)
			Fx.pop(model, POP, false)
			task.delay(POP, function()
				connection:Disconnect()
				model:Destroy()
			end)
		end
	end)
end

function Wave.new(): Wave
	local holder = Instance.new("Folder")
	holder.Name = "BossWave"
	holder.Parent = Workspace
	local creatures: { [number]: Creature } = {}

	local function animate(creature: Creature, mob: BossWave.Mob, now: number, dt: number)
		local spot, axis, dashing = BossWave.at(mob, now)
		if not spot then
			return
		end
		local place = Vector3.new(spot.X, Boss.Arena.Y, spot.Z)
		local before = creature.Place
		if not before then
			-- La foudre le dépose
			creature.Model.Parent = holder
			Fx.pop(creature.Model, POP, true)
			Fx.burst(place + Vector3.yAxis * 2, hex(Theme.Boss.Bolt), 18, 1.6)
			SoundController:Play(Boss.Sounds.Land, creature.Root)
			if creature.Mob.Shake then
				CameraShake.shake(creature.Mob.Shake, 0.35)
			end
			before = place
			creature.Facing = Vector3.new(Boss.Arena.X - spot.X, 0, Boss.Arena.Z - spot.Z).Unit
		end
		creature.Place = place
		local toward = Vector3.new(axis.X, 0, axis.Z)
		if #mob.Legs > 1 then
			local facing = creature.Facing:Lerp(toward, math.min(dt * TURN, 1))
			creature.Facing = if facing.Magnitude > 0.05 then facing.Unit else toward
		end
		-- Sa charge est annoncée : il se tasse, puis fonce tête baissée
		local last = mob.Legs[#mob.Legs]
		local lean = 0
		creature.Charging = last.Dash == true and now < last.Until
		if dashing then
			lean = -LEAN
		elseif creature.Charging then
			lean = LEAN * math.clamp(1 - (last.At - now) / (Boss :: any)[creature.Mob.Move].Warn, 0, 1)
		end
		local struck = (now - creature.StruckAt) / FLASH
		local shiver = if creature.Charging and not dashing then math.sin(now % 100 * 60) * 0.12 else 0
		local back = if struck < 1 then RECOIL * math.sin(struck * math.pi) else 0
		creature.Root.CFrame = CFrame.lookAlong(
			place - creature.Facing * back + Vector3.new(shiver, 0, 0),
			creature.Facing
		) * CFrame.Angles(math.rad(lean), 0, 0)
		if creature.Rig then
			creature.Rig:Step(dt, (place - (before :: Vector3)).Magnitude)
		end
		creature.Veil.FillColor = hex(if struck < 1 then look.Flash else look.Fill)
		creature.Veil.FillTransparency = if struck < 1
			then 0.1
			elseif creature.Charging then look.Veil - 0.2
			else look.Veil
		creature.Bar.Enabled = mob.Life < 1
		creature.Fill.Size = UDim2.fromScale(0.92 * math.max(mob.Life, 0.02), 0.64)
		local step = math.floor(now % 1000 * look.ArcRate)
		if step ~= creature.Drawn then
			creature.Drawn = step
			redraw(creature)
		end
	end

	local wave = {} :: Wave
	function wave:Step(mobs: { BossWave.Mob }, now: number, dt: number, late: boolean)
		local alive: { [number]: boolean } = {}
		for _, mob in mobs do
			alive[mob.Id] = true
			local creature = creatures[mob.Id] or create(mob)
			if creature then
				creatures[mob.Id] = creature
				animate(creature, mob, now, dt)
			end
		end
		for id, creature in creatures do
			if not alive[id] then
				creatures[id] = nil
				release(creature, not late)
			end
		end
	end
	function wave:Struck(id: number): BasePart?
		local creature = creatures[id]
		if not creature then
			return nil
		end
		creature.StruckAt = Workspace:GetServerTimeNow()
		Fx.burst(
			(creature.Place or creature.Root.Position) + Vector3.yAxis * creature.Height / 2,
			hex(look.Outline),
			6,
			0.9
		)
		return creature.Root
	end
	function wave:Destroy()
		holder:Destroy()
	end
	return wave
end

return Wave
