--!strict
-- Carte de la rangée Noël de l'Index (doc 04 §4.3) : une petite scène de nuit. Le vrai attelage (SleighController/Convoy)
-- passe en boucle, au loin derrière le sapin devant la lune, puis tout près, et le Père Noël salue. Tout s'arrête quand
-- la carte est détruite. Sans les modèles de l'event, il reste le mini-décor. Mesures : Theme.SleighCard.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sleigh = require(ReplicatedStorage.Config.Sleigh)
local Theme = require(ReplicatedStorage.Config.Theme)
local Convoy = require(script.Parent.Parent.SleighController.Convoy)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Icons = require(UI:WaitForChild("Icons"))
local UIKit = require(UI:WaitForChild("UIKit"))

export type Card = {
	Root: Frame,
	Start: () -> (), -- construit l'attelage et lance la boucle
}

type Spark = { Image: ImageLabel, X: number, Y: number, Size: number, Age: number }

local SleighCard = {}

local cfg = Theme.SleighCard
local TAU = 2 * math.pi

local function disc(parent: Instance, name: string, x: number, y: number, size: number, color: string): Frame
	local dot = UIKit.frame(parent, name, UDim2.fromOffset(size, size), color)
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromOffset(x, y)
	UIKit.corner(dot, 999)
	return dot
end

local function glint(parent: Instance, name: string, color: string): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = name
	image.BackgroundTransparency = 1
	image.Image = Sleigh.Convoy.Dust.Texture
	image.ImageColor3 = UIKit.hex(color)
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Parent = parent
	return image
end

-- Courbe à trois points ; elle continue au-delà de ses bouts
local function curve(points: { Vector3 }, t: number): Vector3
	local a, b, c = points[1], points[2], points[3]
	return a * (1 - t) * (1 - t) + b * 2 * t * (1 - t) + c * t * t
end

function SleighCard.build(width: number, height: number): Card
	local root = UIKit.frame(nil, "SleighCard", UDim2.fromOffset(width, height))
	root.ClipsDescendants = true
	local random = Random.new(cfg.Seed)

	------------------------------------------------------------------------------------------------
	-- Le ciel, la lune, le mini-décor

	local stars: { ImageLabel } = {}
	for index = 1, cfg.Stars.Count do
		local star = glint(root, "Star", cfg.Stars.Color)
		local size = random:NextNumber(cfg.Stars.Size[1], cfg.Stars.Size[2])
		star.Size = UDim2.fromOffset(size, size)
		star.Position = UDim2.fromScale(random:NextNumber(0.05, 0.95), (index - 0.5) / cfg.Stars.Count * cfg.Stars.Low)
		stars[index] = star
	end
	local moon = cfg.Moon
	local moonX, moonY = moon.X * width, moon.Y * height
	for _, halo in moon.Halo do
		disc(root, "Halo", moonX, moonY, moon.Size * halo[1], moon.Color).BackgroundTransparency = halo[2]
	end
	local face = disc(root, "Moon", moonX, moonY, moon.Size, moon.Color)
	for _, crater in Sleigh.Moon.Craters do
		local half = moon.Size / 2
		disc(face, "Crater", half * (1 + crater[1]), half * (1 - crater[2]), half * crater[3], moon.Crater)
	end
	local scene = Icons.build("IndexChristmas", 0)
	scene.Name = "Scene"
	scene.Size = UDim2.fromOffset(width - 8, (width - 8) * cfg.Scene.Tall)
	scene.AnchorPoint = Vector2.new(0.5, 0.5)
	scene.Position = UDim2.fromScale(0.5, cfg.Scene.Y)
	scene.ZIndex = 3
	scene.Parent = root

	------------------------------------------------------------------------------------------------
	-- La neige, la poussière d'or

	local flakes: { { Dot: Frame, X: number, Y: number, Speed: number, Sway: number } } = {}
	for index = 1, cfg.Snow.Count do
		local dot =
			disc(root, "Flake", 0, 0, random:NextInteger(cfg.Snow.Size[1], cfg.Snow.Size[2]), Theme.Colors.WarmWhite)
		dot.BackgroundTransparency = 0.15
		dot.ZIndex = if index % 3 == 0 then 5 else 2
		flakes[index] = {
			Dot = dot,
			X = random:NextNumber(0, width),
			Y = random:NextNumber(0, height),
			Speed = random:NextNumber(cfg.Snow.Speed[1], cfg.Snow.Speed[2]),
			Sway = random:NextNumber(0, TAU),
		}
	end
	local sparks: { Spark } = {}
	for index = 1, cfg.Dust.Count do
		local image = glint(root, "Dust", Sleigh.Convoy.Trail.Color[index % 2 + 1])
		image.Visible = false
		sparks[index] = { Image = image, X = 0, Y = 0, Size = 0, Age = math.huge }
	end

	------------------------------------------------------------------------------------------------
	-- Le passage

	local function start()
		local convoy = Convoy.new(cfg.Rows)
		local viewport = Instance.new("ViewportFrame")
		viewport.Name = "Sleigh"
		viewport.BackgroundTransparency = 1
		viewport.Size = UDim2.fromScale(1, 1)
		viewport.Ambient = UIKit.hex(cfg.Light.Ambient)
		viewport.LightColor = UIKit.hex(cfg.Light.Sun)
		viewport.LightDirection = Vector3.new(cfg.Light.From[1], cfg.Light.From[2], cfg.Light.From[3])
		viewport.Parent = root
		local camera = Instance.new("Camera")
		camera.FieldOfView = cfg.Fov
		camera.CFrame = CFrame.identity
		camera.Parent = viewport
		viewport.CurrentCamera = camera
		-- WorldModel : sans lui, les pattes ne suivent pas leurs articulations
		local world = Instance.new("WorldModel")
		world.Parent = viewport
		if convoy then
			convoy.Model.Parent = world
		end

		local slope = 2 * math.tan(math.rad(cfg.Fov / 2)) -- hauteur vue à un stud de la caméra
		-- Point de la carte (parts de sa largeur et de sa hauteur) où l'attelage occupe `span` de la largeur
		local function spot(point: { number }): Vector3
			local seen = cfg.Length / point[3] * height / width
			return Vector3.new((point[1] - 0.5) * seen * width / height, (0.5 - point[2]) * seen, -seen / slope)
		end
		local function onCard(at: Vector3): (number, number)
			local seen = -at.Z * slope
			return width / 2 + at.X / seen * height, height / 2 - at.Y / seen * height
		end

		local passes = {}
		local total = 0
		for index, pass in cfg.Passes do
			local points = {}
			for at, point in pass.Path do
				points[at] = spot(point)
			end
			local long, before = 0, points[1]
			for step = 1, 12 do
				local here = curve(points, step / 12)
				long += (here - before).Magnitude
				before = here
			end
			passes[index] = { Points = points, Long = long, From = total, Look = pass }
			total += pass.Seconds + pass.Rest
		end

		local clock, owed, next = 0, 0, 1
		local link: RBXScriptConnection
		link = RunService.RenderStepped:Connect(function(dt: number)
			clock += dt
			for index, star in stars do
				star.ImageTransparency = 0.45 + 0.4 * math.sin(clock * cfg.Stars.Pace + index * 2.4)
			end
			for _, flake in flakes do
				flake.Y = (flake.Y + flake.Speed * dt) % height
				local x = flake.X + math.sin(clock * 1.3 + flake.Sway) * cfg.Snow.Drift
				flake.Dot.Position = UDim2.fromOffset(x, flake.Y)
			end
			local now = clock % total
			local shown = false
			for _, pass in passes do
				local t = (now - pass.From) / pass.Look.Seconds
				if t < 0 or t > 1 or not convoy then
					continue
				end
				shown = true
				viewport.ZIndex = if pass.Look.Front then 4 else 2
				convoy:Place(function(ahead: number): CFrame
					local at = t + ahead / pass.Long
					local here = curve(pass.Points, at)
					return CFrame.lookAt(here, curve(pass.Points, at + 0.01))
				end, dt, 1)
				convoy:Turn(if pass.Look.Front then math.clamp(math.sin(t * math.pi) * 2 - 0.7, 0, 1) else 0)
				-- Poussière d'or derrière les patins
				owed += dt * cfg.Dust.Rate
				while owed >= 1 do
					owed -= 1
					local tail = convoy:At() * Vector3.new(0, 1, Sleigh.Convoy.Trail.Z)
					local x, y = onCard(tail)
					local size = cfg.Dust.Size / (-tail.Z * slope) * height
					local spark = sparks[next]
					next = next % #sparks + 1
					spark.X = x + (math.random() - 0.5) * size
					spark.Y = y + (math.random() - 0.5) * size
					spark.Size, spark.Age = size * (0.6 + math.random() * 0.8), 0
					spark.Image.Rotation = math.random(0, 90)
					spark.Image.ZIndex = viewport.ZIndex
				end
			end
			viewport.Visible = shown
			for _, spark in sparks do
				spark.Age += dt
				local left = 1 - spark.Age / cfg.Dust.Seconds
				spark.Image.Visible = left > 0
				if left > 0 then
					spark.Image.Position = UDim2.fromOffset(spark.X, spark.Y + cfg.Dust.Fall * (1 - left) * (1 - left))
					spark.Image.Size = UDim2.fromOffset(spark.Size * left, spark.Size * left)
				end
			end
		end)
		root.Destroying:Once(function()
			link:Disconnect()
			if convoy then
				convoy:Destroy()
			end
		end)
	end

	return { Root = root, Start = start }
end

return SleighCard
