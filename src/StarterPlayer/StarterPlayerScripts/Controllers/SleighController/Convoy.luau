--!strict
-- L'attelage : le traîneau, trois paires de rennes harnachés qui galopent, les rênes, le Père Noël quand son modèle est
-- là, la traînée d'or. `Place` le pose d'un coup sur un trajet. Réglages : Config/Sleigh.Convoy.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config.Sleigh)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local SeasonModels = require(ReplicatedStorage.Shared.SeasonModels)

type Deer = { Model: Model, Harness: Model?, Rig: AnimalRig.Rig?, Side: number, Ahead: number, Phase: number }
export type Convoy = {
	Model: Model,
	-- `path` : position à tant de studs devant le traîneau ; `pace` : 1 = galop, moins = ralenti
	Place: (self: Convoy, path: (ahead: number) -> CFrame, dt: number, pace: number) -> (),
	At: (self: Convoy) -> CFrame, -- le traîneau
	Shadow: (self: Convoy, on: boolean) -> (), -- ombre chinoise
	Glitter: (self: Convoy, dust: boolean, hooves: boolean, trail: boolean) -> (),
	Turn: (self: Convoy, share: number) -> (), -- le Père Noël se retourne vers sa droite
	Destroy: (self: Convoy) -> (),
}

local Convoy = {}

local cfg = Config.Convoy
local TAU = 2 * math.pi

local function colors(list: { string }): ColorSequence
	return ColorSequence.new(Color3.fromHex(list[1]), Color3.fromHex(list[#list]))
end

local function sparkle(
	parent: Instance,
	look: { Rate: number, Size: number, Life: { number } },
	hues: { string }
): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = cfg.Dust.Texture
	emitter.Color = colors(hues)
	emitter.Rate = look.Rate
	emitter.Lifetime = NumberRange.new(look.Life[1], look.Life[2])
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, look.Size),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Speed = NumberRange.new(1, 5)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-120, 120)
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.Enabled = false
	emitter.Parent = parent
	return emitter
end

local function socket(parent: Instance, at: Vector3): Attachment
	local attachment = Instance.new("Attachment")
	attachment.Position = at
	attachment.Parent = parent
	return attachment
end

-- Assis sur la banquette, bras tendus vers les rênes
local function santa(parent: Model): (Model?, (share: number) -> ())
	local look = cfg.Santa
	local model = SeasonModels.build(Config.Folder, "Santa", look.Height)
	if not model or not model.PrimaryPart then
		return nil, function() end
	end
	model.PrimaryPart.Anchored = true
	local rests: { [string]: { Motor: Motor6D, C0: CFrame } } = {}
	for _, motor in model:GetDescendants() do
		if motor:IsA("Motor6D") then
			rests[motor.Name] = { Motor = motor, C0 = motor.C0 }
		end
	end
	local function bend(name: string, turn: CFrame)
		local joint = rests[name]
		if joint then
			joint.Motor.C0 = joint.C0 * turn
		end
	end
	for _, side in { "L", "R" } do
		bend(`Leg{side}`, CFrame.Angles(math.rad(look.Legs), 0, 0))
		bend(`Arm{side}`, CFrame.Angles(math.rad(look.Arms), 0, 0))
	end
	model.Parent = parent
	return model,
		function(share: number)
			bend("Body", CFrame.Angles(0, math.rad(-22 * share), 0))
			bend("Head", CFrame.Angles(math.rad(4 * share), math.rad(-58 * share), 0))
			-- Il salue de la main droite
			bend("ArmR", CFrame.Angles(math.rad(look.Arms + 105 * share), 0, math.rad(18 * share)))
		end
end

-- nil : le traîneau ou le renne n'est pas dans la place. `rows` : paires de rennes (toutes par défaut)
function Convoy.new(rows: number?): Convoy?
	local sleigh = SeasonModels.build(Config.Folder, "Sleigh", cfg.Height)
	local herd = AnimalRig.find(cfg.Deer.Id)
	if not sleigh or not herd then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "SleighTeam"
	sleigh.Parent = model
	local base = Instance.new("Part")
	base.Name = "Hold"
	base.Size = Vector3.one * 0.2
	base.Transparency = 1
	base.Anchored = true
	base.CanCollide = false
	base.CanQuery = false
	base.CanTouch = false
	base.Parent = model

	-- Les lanternes éclairent l'attelage
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromHex(cfg.Lantern.Color)
	glow.Brightness = cfg.Lantern.Brightness
	glow.Range = cfg.Lantern.Range
	glow.Parent = socket(base, Vector3.new(0, 9, -9))

	-- Traînées sous les patins, poussière d'or
	local trailLook = cfg.Trail
	local trails: { Trail } = {}
	for _, side in { -1, 1 } do
		local trail = Instance.new("Trail")
		trail.Attachment0 =
			socket(base, Vector3.new(side * trailLook.Side - trailLook.Width / 2, trailLook.Y, trailLook.Z))
		trail.Attachment1 =
			socket(base, Vector3.new(side * trailLook.Side + trailLook.Width / 2, trailLook.Y, trailLook.Z))
		trail.Color = colors(trailLook.Color)
		trail.LightEmission = 1
		trail.LightInfluence = 0
		trail.FaceCamera = true
		trail.Lifetime = trailLook.Seconds
		trail.WidthScale = NumberSequence.new(1, 0)
		trail.Transparency = NumberSequence.new(0.1, 1)
		trail.Enabled = false
		trail.Parent = base
		table.insert(trails, trail)
	end
	local dust = sparkle(socket(base, Vector3.new(0, 1.5, trailLook.Z)), cfg.Dust, trailLook.Color)

	local deer: { Deer } = {}
	local hooves: { ParticleEmitter } = {}
	local unit = cfg.Deer.Height / SeasonModels.heightOf(herd)
	local ropes: { [number]: Attachment } = {
		[-1] = socket(base, Vector3.new(-1.2, cfg.Rein.Up, -4)),
		[1] = socket(base, Vector3.new(1.2, cfg.Rein.Up, -4)),
	}
	for row, ahead in cfg.Deer.Ahead do
		if rows and row > rows then
			break
		end
		for _, side in { -1, 1 } do
			local animal = AnimalRig.build("Deer", cfg.Deer.Id, nil, cfg.Deer.Height, CFrame.identity)
			if not animal or not animal.PrimaryPart then
				continue
			end
			local root = animal.PrimaryPart
			root.Anchored = true
			animal.Parent = model
			local harness = SeasonModels.find(Config.Folder, "Harness")
			local worn: Model? = nil
			if harness then
				worn = SeasonModels.build(Config.Folder, "Harness", SeasonModels.heightOf(harness) * unit)
				if worn then
					worn.Parent = model
				end
			end
			table.insert(hooves, sparkle(socket(root, Vector3.new(0, 0.3, 0)), cfg.Hoof, cfg.Hoof.Color))
			-- Rênes : d'une paire à la suivante, du même côté
			local here = socket(root, Vector3.new(-side * 0.6, cfg.Rein.Up + 0.6, 0.4))
			local rein = Instance.new("Beam")
			rein.Attachment0 = ropes[side]
			rein.Attachment1 = here
			rein.Color = ColorSequence.new(Color3.fromHex(cfg.Rein.Color))
			rein.Width0, rein.Width1 = cfg.Rein.Width, cfg.Rein.Width
			rein.FaceCamera = true
			rein.LightInfluence = 0.4
			rein.CurveSize0, rein.CurveSize1 = 0, 0
			rein.Parent = base
			ropes[side] = here
			table.insert(deer, {
				Model = animal,
				Harness = worn,
				Rig = AnimalRig.animate(animal, cfg.Deer.Id, row * 0.3 + side * 0.1),
				Side = side * cfg.Deer.Side,
				Ahead = ahead,
				Phase = row * 0.31 + (if side > 0 then 0.5 else 0),
			})
		end
	end
	local driver, turn = santa(model)

	local clock = 0
	local shadow: Highlight? = nil
	local convoy = { Model = model } :: Convoy

	function convoy:Place(path: (ahead: number) -> CFrame, dt: number, pace: number)
		local gallop = cfg.Gallop
		clock += dt * pace
		local beat = clock * gallop.PerSecond * TAU
		-- Le traîneau suit les bonds, plus mollement
		local at = path(0)
			* CFrame.new(0, math.sin(beat * 0.5) * 0.3, 0)
			* CFrame.Angles(math.sin(beat * 0.5 + 1) * 0.025, 0, 0)
		base.CFrame = at
		sleigh:PivotTo(at)
		if driver then
			local seat = cfg.Santa.Seat
			driver:PivotTo(at * CFrame.new(seat[1], seat[2], seat[3]))
		end
		for _, item in deer do
			local phase = beat + item.Phase * TAU
			local spot = path(item.Ahead)
				* CFrame.new(item.Side, math.max(math.sin(phase), -0.35) * gallop.Lift, 0)
				* CFrame.Angles(math.rad(math.cos(phase) * gallop.Pitch), 0, 0)
			item.Model:PivotTo(spot)
			if item.Harness then
				item.Harness:PivotTo(spot)
			end
			if item.Rig then
				item.Rig:Step(dt * pace, 60 * dt * pace)
			end
		end
	end

	function convoy:At(): CFrame
		return base.CFrame
	end

	function convoy:Shadow(on: boolean)
		if on and not shadow then
			local made = Instance.new("Highlight")
			made.FillColor = Color3.fromHex(cfg.Silhouette)
			made.FillTransparency = 0
			made.OutlineTransparency = 1
			made.DepthMode = Enum.HighlightDepthMode.Occluded
			made.Parent = model
			shadow = made
		elseif not on and shadow then
			shadow:Destroy()
			shadow = nil
		end
	end

	function convoy:Glitter(dustOn: boolean, hoovesOn: boolean, trailOn: boolean)
		dust.Enabled = dustOn
		for _, emitter in hooves do
			emitter.Enabled = hoovesOn
		end
		for _, trail in trails do
			trail.Enabled = trailOn
			trail:Clear()
		end
	end

	function convoy:Turn(share: number)
		turn(share)
	end

	function convoy:Destroy()
		model:Destroy()
	end
	return convoy
end

return Convoy
