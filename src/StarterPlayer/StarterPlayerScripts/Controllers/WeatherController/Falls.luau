--!strict
-- Ce qui tombe du ciel pendant un événement météo (Config/WeatherDecor) : flocons et braises autour de la caméra,
-- et météores qui éclatent au sol. Rien ne tombe pendant une scène (caméra prise par le jeu).

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local WeatherDecor = require(ReplicatedStorage.Config.WeatherDecor)
local LightingController = require(script.Parent.Parent.LightingController)
local SoundController = require(script.Parent.Parent.SoundController)

type Meteor = { Root: Part, From: Vector3, To: Vector3, Age: number, Seconds: number, Size: number }

local CEILING = 400 -- plus haut, la caméra est dans une scène à part (studs)

local Falls = {}

local cfg = WeatherDecor.Meteor
local random = Random.new()
local sheet: Part? = nil -- nappe au-dessus de la caméra, d'où tout part
local meteors: { Meteor } = {}
local raining = false
local hubOnly = false
local nextAt = 0
local clock = 0

local function between(range: { number }): number
	return random:NextNumber(range[1], range[2])
end

local function ghost(name: string, size: Vector3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	return part
end

local function colors(hexes: { string }): ColorSequence
	if #hexes == 1 then
		return ColorSequence.new(Color3.fromHex(hexes[1]))
	end
	local keys = {}
	for index, hex in hexes do
		table.insert(keys, ColorSequenceKeypoint.new((index - 1) / (#hexes - 1), Color3.fromHex(hex)))
	end
	return ColorSequence.new(keys)
end

function Falls.set(look: WeatherDecor.Look?)
	if sheet then
		-- Coupé net : l'éclair du changement de ciel cache ce qui était en l'air
		sheet:Destroy()
		sheet = nil
	end
	raining = look ~= nil and look.Meteors == true
	hubOnly = look ~= nil and look.FallsInHub == true
	if not look then
		return
	end
	local part = ghost("WeatherFall", WeatherDecor.FallArea.Size)
	part.Transparency = 1
	for _, fall in look.Falls do
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = fall.Texture
		emitter.Color = colors(fall.Colors)
		emitter.Rate = fall.Rate
		emitter.Lifetime = NumberRange.new(fall.Life * 0.8, fall.Life)
		emitter.Speed = NumberRange.new(fall.Speed[1], fall.Speed[2])
		emitter.Acceleration = fall.Wind * 0.25
		emitter.EmissionDirection = Enum.NormalId.Bottom
		emitter.SpreadAngle = Vector2.new(14, 14)
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, (fall.Size[1] + fall.Size[2]) / 2, (fall.Size[2] - fall.Size[1]) / 2),
			NumberSequenceKeypoint.new(1, (fall.Size[1] + fall.Size[2]) / 2, (fall.Size[2] - fall.Size[1]) / 2),
		})
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.08, 0),
			NumberSequenceKeypoint.new(0.85, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.RotSpeed = NumberRange.new(-70, 70)
		emitter.LightEmission = fall.Glow
		emitter.LightInfluence = 1 - fall.Glow
		emitter.Parent = part
	end
	part.Parent = Workspace
	sheet = part
end

-- Le sol sous ce point, vu du ciel
local function groundAt(x: number, z: number): Vector3?
	local hit = Workspace:Raycast(Vector3.new(x, cfg.Height, z), Vector3.new(0, -cfg.Height - 40, 0))
	return if hit then hit.Position else nil
end

local function launch(camera: Camera)
	local look = camera.CFrame.LookVector
	local facing = math.atan2(look.X, look.Z) + math.rad(random:NextNumber(-cfg.Spread, cfg.Spread))
	local away = between(cfg.Distance)
	local eye = camera.CFrame.Position
	local ground = groundAt(eye.X + math.sin(facing) * away, eye.Z + math.cos(facing) * away)
	if not ground then
		return
	end
	local size = between(cfg.Size)
	local root = ghost("Meteor", Vector3.one * size)
	root.Color = Color3.fromHex(cfg.Rock)
	root.Material = Enum.Material.Plastic
	root.TopSurface = Enum.SurfaceType.Studs
	local core = ghost("Core", Vector3.one * size * 0.78)
	core.Color = Color3.fromHex(cfg.Fire[2])
	core.Material = Enum.Material.Neon
	core.Parent = root

	local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
	top.Position, bottom.Position = Vector3.new(0, size * 0.55, 0), Vector3.new(0, -size * 0.55, 0)
	top.Parent, bottom.Parent = root, root
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = top, bottom
	trail.Color = colors(cfg.Fire)
	trail.Lifetime = 0.55
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.FaceCamera = true
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Transparency = NumberSequence.new(0.05, 1)
	trail.Parent = root
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex(cfg.Fire[2])
	light.Range = size * 8
	light.Brightness = 3
	light.Parent = root

	local from = ground + cfg.Slant + Vector3.yAxis * cfg.Height
	root.CFrame = CFrame.new(from)
	core.CFrame = root.CFrame
	root.Parent = Workspace
	table.insert(
		meteors,
		{ Root = root, From = from, To = ground, Age = 0, Seconds = between(cfg.Seconds), Size = size }
	)
end

-- Au sol : éclair, anneau de braise qui s'éteint, éclats de roche
local function burst(meteor: Meteor, eye: Vector3)
	local size, at = meteor.Size, meteor.To
	local crater = ghost("MeteorCrater", Vector3.new(0.12, size * 1.2, size * 1.2))
	crater.Shape = Enum.PartType.Cylinder
	crater.Material = Enum.Material.Neon
	crater.Color = Color3.fromHex(cfg.Crater.Hot)
	crater.CFrame = CFrame.new(at + Vector3.yAxis * 0.06) * CFrame.Angles(0, 0, math.pi / 2)
	crater.Parent = Workspace
	local wide = size * cfg.Crater.Width
	TweenService:Create(crater, TweenInfo.new(0.22, Enum.EasingStyle.Quad), {
		Size = Vector3.new(0.12, wide, wide),
	}):Play()
	TweenService:Create(crater, TweenInfo.new(cfg.Crater.Seconds * 0.6), {
		Color = Color3.fromHex(cfg.Crater.Color),
	}):Play()
	TweenService:Create(
		crater,
		TweenInfo.new(
			cfg.Crater.Seconds * 0.4,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In,
			0,
			false,
			cfg.Crater.Seconds * 0.6
		),
		{ Transparency = 1 }
	):Play()
	Debris:AddItem(crater, cfg.Crater.Seconds + 0.2)

	local flash = Instance.new("PointLight")
	flash.Color = Color3.fromHex(cfg.Fire[2])
	flash.Range = math.min(size * 9, 40)
	flash.Brightness = 4
	flash.Parent = crater
	TweenService:Create(flash, TweenInfo.new(0.6), { Brightness = 0 }):Play()

	local debris = cfg.Debris
	for index = 1, debris.Count do
		local bit = ghost("MeteorBit", Vector3.one * size * debris.Size * random:NextNumber(0.6, 1.3))
		bit.Color = Color3.fromHex(if index % 2 == 0 then cfg.Rock else cfg.Fire[2])
		bit.Material = if index % 2 == 0 then Enum.Material.Plastic else Enum.Material.Neon
		bit.CFrame = CFrame.new(at + Vector3.yAxis * 0.5)
		bit.Parent = Workspace
		local angle = index / debris.Count * math.pi * 2 + random:NextNumber()
		local speed = between(debris.Speed)
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle)) * speed * 0.5
		task.spawn(function()
			local age = 0
			while age < debris.Seconds do
				age += task.wait()
				local p = at + out * age + Vector3.yAxis * math.max(speed * age - 45 * age * age, 0)
				bit.CFrame = CFrame.new(p) * CFrame.Angles(age * 9, age * 7 + index, 0)
				bit.Transparency = math.clamp(age / debris.Seconds * 2 - 1, 0, 1)
			end
			bit:Destroy()
		end)
	end

	if (at - eye).Magnitude < cfg.Near then
		SoundController:Play("weather_meteor_hit", crater)
	end
end

-- À chaque image. `quiet` : une scène est en cours, rien ne tombe
function Falls.step(dt: number, quiet: boolean)
	clock += dt
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local still = quiet or eye.Y > CEILING or hubOnly and LightingController:GetBiome() ~= "Hub"
	local area = WeatherDecor.FallArea
	if sheet then
		local flat = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
		local ahead = if flat.Magnitude > 0.05 then flat.Unit * area.Ahead else Vector3.zero
		sheet.CFrame = CFrame.new(eye + ahead + Vector3.yAxis * area.Up)
		for _, emitter in sheet:GetChildren() do
			if emitter:IsA("ParticleEmitter") and emitter.Enabled == still then
				emitter.Enabled = not still
				if still then
					emitter:Clear()
				end
			end
		end
	end
	if raining and not still and clock >= nextAt and #meteors < cfg.Max then
		nextAt = clock + between(cfg.Every)
		launch(camera)
	end
	for index = #meteors, 1, -1 do
		local meteor = meteors[index]
		meteor.Age += dt
		local a = meteor.Age / meteor.Seconds
		if a >= 1 or still then
			table.remove(meteors, index)
			meteor.Root:Destroy()
			if not still then
				burst(meteor, eye)
			end
		else
			local spin = CFrame.Angles(meteor.Age * 5, meteor.Age * 3, 0)
			meteor.Root.CFrame = CFrame.new(meteor.From:Lerp(meteor.To, a)) * spin
			local core = meteor.Root:FindFirstChild("Core") :: BasePart
			core.CFrame = meteor.Root.CFrame * CFrame.Angles(0.6, 0.6, 0.6)
		end
	end
end

return Falls
