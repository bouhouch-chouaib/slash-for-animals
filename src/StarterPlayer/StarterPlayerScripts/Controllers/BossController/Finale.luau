--!strict
-- La fin du combat gagné, à partir du ciel de 2027 (doc 14 §5) : ce joueur s'essuie le front, l'Œuf 2027 lui descend du ciel,
-- l'arène se brise, il tombe avec lui jusqu'au lobby, sonné ; il retrouve son œuf, géant, planté dans le sol, et le casse à
-- l'épée ; une roue de six médaillons en fait sortir l'animal. Chacun voit la sienne : rien n'est décidé ici, l'animal est
-- déjà dans son sac. Images, poses, sons et durées : Config/BossFinale. Acteurs : Puppet ; accessoires : Props.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local Boss = require(ReplicatedStorage.Config.Boss)
local Config = require(ReplicatedStorage.Config.BossFinale)
local Theme = require(ReplicatedStorage.Config.Theme)
local World = require(ReplicatedStorage.Config.World)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local BossFx = require(ReplicatedStorage.Shared.BossFx)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Controllers = script.Parent.Parent
local CameraShake = require(Controllers.CameraShake)
local ChestController = require(Controllers.ChestController)
local CinematicController = require(Controllers.CinematicController)
local CatchHud = require(Controllers.CinematicController.CatchHud)
local Egg = require(Controllers.CinematicController.Egg)
local Crowd = require(Controllers.LaunchController.Crowd)
local SoundController = require(Controllers.SoundController)
local UIController = require(Controllers.UIController)
local Body = require(script.Parent.Body)
local Controls = require(script.Parent.Controls)
local Props = require(script.Parent.Props)
local Puppet = require(script.Parent.Puppet)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local MutationShine = require(UI:WaitForChild("MutationShine"))
local Preview = require(UI:WaitForChild("Preview"))
local UIKit = require(UI:WaitForChild("UIKit"))

export type Cast = {
	Mine: { [string]: Puppet.Puppet },
	Others: { Puppet.Puppet },
	Waiting: number,
	Gone: boolean,
}
export type Order = {
	Egg: any, -- l'animal gagné, tel que le serveur l'envoie
	Leave: () -> (), -- demande à rentrer au lobby
	Home: () -> BasePart?, -- son perso, une fois au lobby
	Released: () -> (), -- l'arène peut être rangée : on ne la voit plus
}

local Finale = {}

local localPlayer = Players.LocalPlayer
local STEP = "BossFinale"
local LATE = 0.3 -- un son en retard de plus que ça ne part pas
local BACK = CFrame.Angles(0, math.pi, 0) -- un acteur regarde -Z, la caméra est vers +Z
local MOODS = { "Smile", "Awe", "Joy", "Dizzy" }
local HIT_KEYS = { [Enum.KeyCode.ButtonR2] = true, [Enum.KeyCode.ButtonX] = true }

----------------------------------------------------------------------------------------------------
-- Outils

local function turned(turn: Vector3): CFrame
	return CFrame.Angles(0, math.rad(turn.Y), 0)
		* CFrame.Angles(0, 0, math.rad(turn.Z))
		* CFrame.Angles(math.rad(turn.X), 0, 0)
end

local function smooth(from: number, to: number, x: number): number
	local share = math.clamp((x - from) / (to - from), 0, 1)
	return share * share * (3 - 2 * share)
end

-- Où en est un accessoire sur son chemin : place et rotation
local function along(path: { any }, time: number): (Vector3, Vector3)
	for index = 2, #path do
		local a, b = path[index - 1], path[index]
		if time < b.Time then
			local u = Puppet.ease(b.Ease, math.clamp((time - a.Time) / (b.Time - a.Time), 0, 1))
			return a.At:Lerp(b.At, u), a.Turn:Lerp(b.Turn, u)
		end
	end
	local last = path[#path]
	return last.At, last.Turn
end

-- La vue à cet instant : une courbe sans à-coup d'une clé à l'autre
local function viewAt(keys: { Config.View }, time: number): (Vector3, Vector3, number, number)
	local last = keys[#keys]
	if time >= last.Time or #keys == 1 then
		return last.From, last.To, last.Fov, last.Roll or 0
	end
	local index = 2
	while keys[index].Time <= time do
		index += 1
	end
	local b, c = keys[index - 1], keys[index]
	local a, d = keys[index - 2], keys[index + 1]
	local long = c.Time - b.Time
	local x = math.clamp((time - b.Time) / long, 0, 1)
	if c.Ease then
		x = Puppet.ease(c.Ease, x)
	end
	local function blend(pick: (any) -> any): any
		local from, to = pick(b), pick(c)
		local out = if a then (to - pick(a)) / (c.Time - a.Time) else (to - from) / long * 0.6
		local into = if d then (pick(d) - from) / (d.Time - b.Time) else (to - from) / long * 0.4
		if c.Ease then
			return from + (to - from) * x
		end
		return from * (1 + 2 * x) * (1 - x) ^ 2
			+ out * (long * x * (1 - x) ^ 2)
			+ to * (x * x * (3 - 2 * x))
			+ into * (long * x * x * (x - 1))
	end
	return blend(function(key)
		return key.From
	end),
		blend(function(key)
			return key.To
		end),
		blend(function(key)
			return key.Fov
		end),
		blend(function(key)
			return key.Roll or 0
		end)
end

----------------------------------------------------------------------------------------------------
-- Les acteurs, demandés dès la mort du titan : il faut presque une seconde à Roblox pour chacun

function Finale.cast(others: { Player }): Cast
	local cast: Cast = { Mine = {}, Others = {}, Waiting = 0, Gone = false }
	local function add(player: Player, mood: string, keep: (Puppet.Puppet) -> ())
		cast.Waiting += 1
		task.spawn(function()
			local ok, made = pcall(Puppet.new, player, mood)
			cast.Waiting -= 1
			if not ok then
				warn(`[Finale] acteur {mood} : {made}`)
			elseif made and cast.Gone then
				(made :: Puppet.Puppet):Destroy()
			elseif made then
				keep(made :: Puppet.Puppet)
			end
		end)
	end
	for _, mood in MOODS do
		add(localPlayer, mood, function(made)
			cast.Mine[mood] = made
		end)
	end
	for index, player in others do
		if index > Config.Others then
			break
		end
		add(player, if index % 2 == 1 then "Awe" else "Joy", function(made)
			table.insert(cast.Others, made)
		end)
	end
	return cast
end

function Finale.dismiss(cast: Cast)
	cast.Gone = true
	for _, puppet in cast.Mine do
		puppet:Destroy()
	end
	for _, puppet in cast.Others do
		puppet:Destroy()
	end
	cast.Mine, cast.Others = {}, {}
end

----------------------------------------------------------------------------------------------------

-- Joue tout, et rend la main quand l'animal est montré et la caméra revenue
function Finale.play(cast: Cast, order: Order)
	local camera = Workspace.CurrentCamera :: Camera
	local screen = CinematicController:Hud()
	local rng = Random.new()
	local fov = camera.FieldOfView
	local origin = CFrame.new(Boss.Arena.X, Boss.Arena.Y, Boss.Arena.Z)

	local set = Instance.new("Folder")
	set.Name = "BossFinale"
	set.Parent = Workspace
	local gui = UIKit.screen("BossFinale", 60)
	UIKit.bleed(gui)
	local veil = UIKit.frame(gui, "Veil", UDim2.fromScale(1, 1), Config.White.Color)
	veil.BackgroundTransparency = 1
	local blur = Instance.new("DepthOfFieldEffect")
	blur.Name, blur.Enabled, blur.NearIntensity = "FinaleFocus", false, 0
	blur.Parent = Lighting
	-- La lumière chaude qui suit le héros de près
	local key = Props.point(set)
	local keyLight = Props.lamp(key, 22, Color3.fromRGB(255, 226, 180))

	local frame: (() -> ())? = nil
	local problem: any = nil
	local skipped = false
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 40, function()
		local step = frame
		if step then
			camera.CameraType = Enum.CameraType.Scriptable
			local ok, why = pcall(step)
			if not ok then
				problem, frame = why, nil
			end
		end
	end)

	local function look(base: CFrame, keys: { Config.View }, time: number)
		local from, to, wide, roll = viewAt(keys, time)
		-- Tenue à l'épaule : jamais tout à fait immobile
		local clock = os.clock()
		local drift = CFrame.Angles(
			math.rad(math.noise(clock * 0.5, 1.7) * 0.5),
			math.rad(math.noise(clock * 0.45, 6.3) * 0.5),
			math.rad(roll)
		)
		camera.FieldOfView = wide
		camera.CFrame = CFrame.lookAt((base * CFrame.new(from)).Position, (base * CFrame.new(to)).Position)
			* drift
			* CameraShake.offset()
	end

	local function focus(name: string?)
		local cfg = if name then Config.Focus[name] else nil
		blur.Enabled = cfg ~= nil
		if cfg then
			blur.FocusDistance, blur.InFocusRadius, blur.FarIntensity = cfg.Distance, cfg.Radius, cfg.Far
		end
	end

	-- Joue un plan ; faux si le joueur l'a passé. La dernière image reste jusqu'au plan suivant
	local function run(name: string, seconds: number, step: (number) -> ()): boolean
		local cues, shakes = Config.Cues[name] or {}, Config.Shakes[name] or {}
		local played, shaken = 0, 0
		local start = os.clock()
		focus(name)
		local done = false
		frame = function()
			local time = os.clock() - start
			while played < #cues and time >= cues[played + 1][2] do
				played += 1
				if time < cues[played][2] + LATE then
					SoundController:Play(cues[played][1], nil, nil, cues[played][3])
				end
			end
			while shaken < #shakes and time >= shakes[shaken + 1][1] do
				shaken += 1
				CameraShake.shake(shakes[shaken][2], shakes[shaken][3])
			end
			step(time)
			done = done or time >= seconds
		end
		while not done and not skipped and not problem do
			RunService.RenderStepped:Wait()
		end
		if problem then
			error(problem, 0)
		end
		return not skipped
	end

	local species = Animals.ById[tostring(order.Egg.id)]
	local shown: Puppet.Puppet? = nil
	-- Un seul visage à la fois : les autres attendent loin
	local function face(mood: string): Puppet.Puppet?
		local wanted = cast.Mine[mood] or cast.Mine.Smile or cast.Mine.Joy or cast.Mine.Awe or cast.Mine.Dizzy
		if shown and shown ~= wanted then
			shown:Hide()
		end
		shown = wanted
		return wanted
	end
	local function clear()
		if shown then
			shown:Hide()
			shown = nil
		end
		for _, puppet in cast.Others do
			puppet:Hide()
		end
	end

	local function cover(on: boolean, seconds: number)
		UIKit.tween(veil, seconds, { BackgroundTransparency = if on then 0 else 1 })
	end
	local function flash(seconds: number)
		veil.BackgroundTransparency = 0
		cover(false, seconds)
	end

	local arena = Workspace:FindFirstChild("BossArena")
	local cloudSource = arena and arena:FindFirstChild("Arena__Cloud", true)
	local cloud: MeshPart? = if cloudSource and cloudSource:IsA("MeshPart") then cloudSource:Clone() else nil
	-- Le décor d'un plan : celui du plan d'avant s'en va
	local floating: Folder? = nil
	local function sweep()
		if floating then
			floating:Destroy()
			floating = nil
		end
	end
	local function folder(name: string): Folder
		sweep()
		local made = Instance.new("Folder")
		made.Name = name
		made.Parent = set
		floating = made
		return made
	end

	-- Des particules en un point du monde
	local function spray(parent: Instance, name: string, scale: number?): (BasePart, ParticleEmitter)
		local point = Props.point(parent)
		return point, Props.emitter(name, point, scale)
	end

	------------------------------------------------------------------------------------------------
	-- 1 à 4 : dans l'arène

	AnimalRig.fetch(species.Id, tostring(order.Egg.mutation), Boss.EggLook) -- prêt pour l'éclosion
	for _, pet in Boss.Pets do
		AnimalRig.fetch(pet.Id) -- ceux de la roue
	end

	local function brow(): boolean
		local cfg = Config.Brow
		local place = folder("Brow")
		local sky = Props.point(place)
		sky.CFrame = origin
		local show = BossFx.fireworks(sky, rng, Config.Sky)
		local head, sweat = spray(place, "Sweat")
		local feet = origin * CFrame.new(cfg.At) * CFrame.Angles(0, math.rad(cfg.Turn), 0) * BACK
		keyLight.Range, keyLight.Brightness = 16, 1.6
		key.CFrame = feet * CFrame.new(2.5, 6.4, -6)
		local flicked = false
		return run("Brow", Config.Shots[1].Seconds, function(time)
			look(origin, Config.Views.Brow, time)
			show(time)
			local hero = face("Smile")
			if hero then
				hero:Pose(
					feet,
					Puppet.breathe(Puppet.sample(cfg.Keys :: any, time), time, 2.2 - 1.2 * smooth(0, 2.5, time))
				)
				head.CFrame = CFrame.lookAlong(hero.HandR.Position, feet.RightVector + feet.UpVector * 0.4)
					* CFrame.Angles(-math.pi / 2, 0, 0)
			end
			if time >= cfg.Flick and not flicked then
				flicked = true
				sweat:Emit(16)
			end
		end)
	end

	-- Ceux du plan, le joueur d'abord
	local function crew(mood: string): { Puppet.Puppet }
		local list: { Puppet.Puppet } = {}
		local mine = face(mood)
		if mine then
			table.insert(list, mine)
		end
		for _, puppet in cast.Others do
			table.insert(list, puppet)
		end
		return list
	end

	local function gift(): boolean
		local cfg = Config.Gift
		local place = folder("Gift")
		local actors = crew("Awe")
		local lights = {}
		for index in actors do
			local spot = if #actors == 1 then cfg.Alone else cfg.Spots[index]
			local holder = Props.point(place)
			local dust, glitter = spray(place, "Glitter")
			local twinkle = Props.emitter("Twinkle", Props.point(place), 1.6)
			table.insert(lights, {
				Spot = spot,
				Ray = Props.ray(holder),
				Egg = Props.egg(place, cfg.Egg.Nimbus, 1),
				Dust = dust,
				Glitter = glitter,
				Twinkle = twinkle,
				Feet = origin * CFrame.new(spot.At) * CFrame.Angles(0, math.rad(spot.Turn), 0),
			})
			glitter.EmissionDirection = Enum.NormalId.Bottom
			dust.Size = Vector3.new(7, 1, 7)
		end
		local clouds = {}
		for index = 1, if cloud then cfg.Clouds.Count else 0 do
			local tint = Color3.fromHex(cfg.Clouds.Color):Lerp(Color3.fromHex(cfg.Clouds.Lit), rng:NextNumber(0, 0.7))
			local made = Props.cloud(cloud :: MeshPart, place, cfg.Clouds.Size * rng:NextNumber(0.7, 1.4), tint)
			local angle = index * 2.39996
			local reach = cfg.Clouds.Reach * math.sqrt((index - 0.4) / cfg.Clouds.Count)
			table.insert(clouds, {
				Part = made,
				At = Vector3.new(
					math.cos(angle) * reach,
					cfg.Clouds.High + rng:NextNumber(-6, 9),
					math.sin(angle) * reach
				),
				Turn = rng:NextNumber(0, 6),
			})
		end
		keyLight.Brightness = 0
		-- Ce qui reste du titan
		local remains: { BasePart } = {}
		for _, item in if arena then arena:GetDescendants() else {} do
			if item:IsA("BasePart") and string.sub(item.Name, 1, 7) == "Titan__" then
				table.insert(remains, item)
			end
		end
		local blade, ember = spray(place, "Glitter", 1.8)
		blade.Size = Vector3.new(14, cfg.Melt.High, 4)
		blade.CFrame = origin * CFrame.new(0, cfg.Melt.High / 2, 0)
		ember.Acceleration = Vector3.yAxis * 34
		return run("Gift", Config.Shots[2].Seconds, function(time)
			look(origin, Config.Views.Gift, time)
			local melted = smooth(cfg.Melt.From, cfg.Melt.To, time)
			ember.Enabled, ember.Rate = melted > 0 and melted < 0.9, 160
			for _, item in remains do
				-- Sa lumière d'abord, sinon elle resterait seule, en aplat
				local glow = item.Material == Enum.Material.Neon
				item.LocalTransparencyModifier = if glow then smooth(0, 0.35, time) else melted
			end
			for _, item in clouds do
				item.Part.CFrame = origin
					* CFrame.Angles(0, time * 0.02, 0)
					* CFrame.new(item.At)
					* CFrame.Angles(0, item.Turn, 0)
			end
			for index, light in lights do
				local own = time - (index - 1) * cfg.Beside
				local spot = light.Spot
				actors[index]:Pose(
					light.Feet,
					Puppet.breathe(Puppet.sample(cfg.Keys, math.max(own, 0)), time + index, 1)
				)
				local open = smooth(cfg.Ray.From, cfg.Ray.From + cfg.Ray.Open, own)
				local foot = (origin * CFrame.new(spot.At)).Position - Vector3.zAxis * 2
				local top = foot + Vector3.new(-spot.At.X * 0.2, cfg.Ray.Top, -cfg.Ray.Aside)
				light.Ray:Set(foot, top, open * (0.92 + 0.08 * math.sin(time * 5 + index)))
				local set2 = cfg.Egg
				local u = math.clamp((own - set2.From) / (set2.To - set2.From), 0, 1)
				local down = 1 - (1 - u) ^ 2.6
				local high = set2.Top + (spot.High - set2.Top) * down
				local at = foot:Lerp(top, high / cfg.Ray.Top)
				local sway = math.sin(time * 1.7 + index) * set2.Sway * (1 - down * 0.6)
				local egg = CFrame.new(at.X + sway, foot.Y + high, at.Z)
					* CFrame.Angles(0, math.rad(set2.Spin * (1 - down)), math.rad(math.sin(time * 1.3 + index) * 6))
					* BACK
				light.Egg:Set(egg, set2.Scale, time)
				light.Dust.CFrame = CFrame.new(at.X, foot.Y + math.min(high + 12, 46), at.Z)
				light.Glitter.Enabled, light.Glitter.Rate = open > 0.5, 26
				local around = light.Twinkle.Parent :: BasePart
				around.Size = Vector3.one * 6
				around.CFrame = egg * CFrame.new(0, 2.6, 0)
				light.Twinkle.Enabled, light.Twinkle.Rate = u > 0, 22
			end
		end)
	end

	local function hold(): boolean
		local cfg = Config.Hold
		local place = folder("Hold")
		for _, puppet in cast.Others do
			puppet:Hide()
		end
		local egg = Props.egg(place, 0, 0)
		local ray = Props.ray(Props.point(place), 13)
		local dust, glitter = spray(place, "Glitter", 0.42)
		dust.Size = Vector3.new(9, 8, 5)
		glitter.Rate, glitter.Enabled = 46, true
		local spark = Props.emitter("Twinkle", Props.point(place), 0.6)
		local feet = origin * CFrame.new(cfg.At) * BACK
		dust.CFrame = feet * CFrame.new(0, 5, -0.5)
		key.CFrame = feet * CFrame.new(1.5, 7, -5.5)
		keyLight.Range, keyLight.Brightness = 15, 0.7
		local landed = false
		return run("Hold", Config.Shots[3].Seconds, function(time)
			look(origin, Config.Views.Hold, time)
			local hero = face(if time < cfg.Rumble + 0.1 then "Joy" else "Awe")
			local at, turn = along(cfg.Path, time)
			-- L'œuf suit le buste qui le berce
			if hero then
				hero:Pose(feet, Puppet.breathe(Puppet.sample(cfg.Keys, time), time, 1))
			end
			local rock = if time > 1.6 then math.sin((time - 1.6) * 9) * 3 * (1 - smooth(2.2, 2.4, time)) else 0
			egg:Set(feet * CFrame.new(at) * turned(turn + Vector3.new(0, 0, rock)), cfg.Scale, time)
			local foot = feet.Position + Vector3.new(0, 0, -8)
			ray:Set(foot, foot + Vector3.new(0, 60, -8), 0.6 - 0.3 * smooth(2.3, 3, time))
			if time >= cfg.Land and not landed then
				landed = true
				local around = spark.Parent :: BasePart
				around.Size = Vector3.one * 2.6
				around.CFrame = feet * CFrame.new(at) * CFrame.new(0, 1.4, 0)
				spark:Emit(26)
			end
		end)
	end

	local function shatter(): boolean
		local cfg = Config.Break
		local place = folder("Break")
		local actors = crew("Awe")
		local eggs = {}
		for index in actors do
			eggs[index] = Props.egg(place, 0, 0)
		end
		-- Le vrai sol, le titan et l'épée s'effacent ; les dalles prennent leur place
		local source = arena and arena:FindFirstChild("NewYearShatter")
		local pieces = {}
		local slow = cfg.Slow
		if arena and source and source:IsA("Model") then
			for _, item in arena:GetDescendants() do
				if item:IsA("BasePart") and not item:IsDescendantOf(source) then
					local name = item.Name
					if name ~= "Arena__Cloud" then
						item.LocalTransparencyModifier = 1
					end
				end
			end
			local pivot = source:GetPivot()
			local groups: { [string]: any } = {}
			local rocks: { BasePart } = {}
			for _, item in source:GetChildren() do
				if item:IsA("BasePart") then
					local word = string.split(item.Name, "__")[2]
					if string.sub(word, 1, 4) == "Rock" then
						table.insert(rocks, item)
						continue
					end
					local group = groups[word]
					if not group then
						group = { Parts = {}, Centre = Vector3.zero, Big = 0 }
						groups[word] = group
						table.insert(pieces, group)
					end
					local copy = item:Clone()
					copy.LocalTransparencyModifier = 0
					copy.Parent = place
					local rest = pivot:ToObjectSpace(item.CFrame)
					table.insert(group.Parts, { Part = copy, Rest = rest })
					if item.Size.Magnitude > group.Big then
						group.Big, group.Centre = item.Size.Magnitude, rest.Position
					end
				end
			end
			for index = 1, if #rocks > 0 then cfg.Rocks.Count else 0 do
				local rock = rocks[index % #rocks + 1]:Clone()
				rock.Size *= rng:NextNumber(cfg.Rocks.Size[1], cfg.Rocks.Size[2])
				rock.Parent = place
				local angle, reach = rng:NextNumber(0, 6.28), cfg.Rocks.Reach * math.sqrt(rng:NextNumber())
				local at = Vector3.new(math.cos(angle) * reach, -4, math.sin(angle) * reach)
				local rest = CFrame.new(at) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
				table.insert(pieces, { Parts = { { Part = rock, Rest = rest } }, Centre = at, Small = true })
			end
			for _, group in pieces do
				local flat = group.Centre * Vector3.new(1, 0, 1)
				local reach = flat.Magnitude
				local small = group.Small
				group.After = cfg.Spread * reach / 48 + rng:NextNumber(0, cfg.Late)
				local way = if reach > 1 then flat.Unit else Vector3.zero
				group.Speed = way * rng:NextNumber(cfg.Out[1], cfg.Out[2]) * (if small then 1.6 else 1)
					+ Vector3.yAxis * rng:NextNumber(cfg.Up[1], cfg.Up[2]) * (if small then 1.7 else 1)
				group.Axis = rng:NextUnitVector()
				group.Spin = math.rad(cfg.Spin) * rng:NextNumber(0.4, 1) * (if small then 2.6 else 1)
			end
		end
		local rays = {}
		for index = 1, cfg.Rays do
			local angle = index / cfg.Rays * 6.28 + 0.4
			local reach = if index == cfg.Rays then 0 else 24
			rays[index] = {
				Ray = Props.ray(Props.point(place), if reach == 0 then 46 else 16, true),
				At = Vector3.new(math.cos(angle) * reach, -70, math.sin(angle) * reach),
			}
		end
		local dust = {}
		for index = 1, 7 do
			local point, puff = spray(place, "Dust", 2)
			point.CFrame = origin * CFrame.new(math.cos(index * 0.9) * 26, 1, math.sin(index * 0.9) * 26)
			puff.LightInfluence = 0.3
			dust[index] = puff
		end
		local streak, rush = spray(place, "Rush", 0.8)
		streak.Size = Vector3.new(60, 1, 40)
		streak.CFrame = origin * CFrame.new(0, -30, 62)
		key.CFrame = origin * CFrame.new(-6, 16, 76)
		keyLight.Range, keyLight.Brightness = 46, 1.5
		local burst, left = false, false

		return run("Break", Config.Shots[4].Seconds, function(time)
			look(origin, Config.Views.Break, time)
			-- L'heure des morceaux : elle ralentit, puis repart
			local clock = math.min(time, slow.From)
				+ math.clamp(time - slow.From, 0, slow.To - slow.From) * slow.Speed
				+ math.max(time - slow.To, 0)
			local fall = clock - cfg.At
			for _, group in pieces do
				local own = math.max(fall - group.After, 0)
				local move = CFrame.new(group.Speed * own - Vector3.yAxis * cfg.Fall * own * own / 2)
				-- Avant de sauter, les dalles tremblent
				local tremble = if own == 0
					then math.noise(time * 14, group.After * 90) * 0.35 * smooth(0, 0.5, time)
					else 0
				local spin = CFrame.new(group.Centre)
					* CFrame.fromAxisAngle(group.Axis, group.Spin * own)
					* CFrame.new(-group.Centre)
				local all = origin * move * CFrame.new(0, tremble, 0) * spin
				for _, item in group.Parts do
					item.Part.CFrame = all * item.Rest
				end
			end
			local shine = smooth(cfg.Crack, cfg.At + 0.1, time)
			for _, item in rays do
				local foot = (origin * CFrame.new(item.At)).Position
				item.Ray:Set(foot, foot + Vector3.new(item.At.X * 0.5, 170, item.At.Z * 0.5), shine)
			end
			for index, puppet in actors do
				local at, turn = along(cfg.Paths[index], time)
				local kick = math.sin(time * 6 + index * 1.7) * cfg.Flail * smooth(0.9, 1.4, time)
				local pose = Puppet.sample(cfg.Keys, math.max(time - (index - 1) * 0.08, 0))
				pose.LegR += Vector3.new(kick, 0, 0)
				pose.LegL -= Vector3.new(kick, 0, 0)
				pose.Neck += Vector3.new(0, math.sin(time * 2 + index) * 5, 0)
				local feet = origin * CFrame.new(at) * turned(turn) * BACK * CFrame.new(0, -3, 0)
				puppet:Pose(feet, pose)
				eggs[index]:Set(feet * CFrame.new(0, 2.05, -2.05) * CFrame.Angles(math.rad(9), 0, 0), cfg.Scale, time)
			end
			if time >= cfg.At and not burst then
				burst = true
				for _, puff in dust do
					puff:Emit(5)
				end
			end
			rush.Enabled, rush.Rate = time > slow.To, 60
			if time >= Config.LeaveAt and not left then
				left = true
				order.Leave()
			end
		end)
	end

	------------------------------------------------------------------------------------------------
	-- 5 à 7 : la chute et le réveil

	local stand = CFrame.new(0, World.Hub.FloorY, Config.Lobby.Z)
	local egg: Egg.Egg? = nil
	-- Ses cratères et l'œuf géant : ils n'existent qu'une fois qu'il est tombé, jamais vus d'en haut pendant la chute
	local landing: Folder? = nil
	local aura: Props.Aura? = nil
	local tone = Color3.new(1, 1, 1) -- la couleur du sol, là où il tombe
	local rest = CFrame.identity -- le pied de l'œuf, depuis sa racine
	local giant = Config.Giant
	local unit = Config.Egg.Unit * giant.Scale

	local function impact()
		if landing then
			landing.Parent = set
		end
	end

	-- Sous le voile blanc : l'arène est rangée, le lobby est là ; ses cratères et l'œuf sont prêts, hors du monde
	local function arrive()
		local since = os.clock()
		cover(true, Config.White.In)
		task.wait(Config.White.In)
		frame = nil
		clear()
		sweep()
		keyLight.Brightness = 0
		local home = order.Home()
		while not home and os.clock() - since < Config.Dive.Wait do
			task.wait()
			home = order.Home()
		end
		order.Released()
		UIController:SetEngaged(true)
		ChestController:Reserve(true)
		local most = Config.Lobby.Most
		local x = if home then math.clamp(home.Position.X, -most, most) else 0
		stand = CFrame.new(x, World.Hub.FloorY, Config.Lobby.Z)
		Crowd.start(stand.Position, Config.Lobby.Hide)

		local place = Instance.new("Folder")
		place.Name = "Landing"
		landing = place
		local below = Workspace:Raycast(stand.Position + Vector3.yAxis * 4, Vector3.yAxis * -12)
		tone = if below and below.Instance:IsA("BasePart") then below.Instance.Color else Color3.new(1, 1, 1)
		Props.crater(place, stand * CFrame.new(Config.Seat), Config.Crater.Radius, Config.Crater.Clods, tone, rng)
		local foot = stand * CFrame.new(giant.At)
		local ground = stand * CFrame.new(giant.At * Vector3.new(1, 0, 1))
		Props.crater(place, ground, giant.Crater, giant.Clods, tone, rng)
		local pivot = foot * turned(giant.Turn) * BACK
		local made = Egg.new(Boss.EggLook, species.Rarity, unit * 8, pivot)
		made.Model.Parent = place
		rest = made.Root.CFrame:ToObjectSpace(pivot)
		egg = made
		aura = Props.aura(place, giant.Nimbus, 1)
		-- L'œuf ne se traverse pas
		local wall = Instance.new("Part")
		wall.Name, wall.Shape = "Solid", Enum.PartType.Cylinder
		wall.Size = Vector3.new(30, Config.Strike.Solid * 2, Config.Strike.Solid * 2)
		wall.CFrame = ground * CFrame.new(0, 14, 0) * CFrame.Angles(0, 0, math.pi / 2)
		wall.Transparency, wall.Anchored, wall.CanQuery, wall.CanTouch = 1, true, false, false
		wall.Parent = place
	end

	local function shine(time: number)
		if aura and egg then
			aura:Set(egg.Root.CFrame * rest, unit, time)
		end
	end

	local function dive(): boolean
		local cfg = Config.Dive
		local place = folder("Dive")
		local own = Props.egg(place, 0, 0)
		local seat = Config.Seat
		local puffs = {}
		for index = 1, if cloud then cfg.Clouds.Count else 0 do
			local size = rng:NextNumber(cfg.Clouds.Size[1], cfg.Clouds.Size[2])
			local angle = rng:NextNumber(0, 6.28)
			local reach = rng:NextNumber(cfg.Clouds.Reach[1], cfg.Clouds.Reach[2])
			puffs[index] = Props.cloud(cloud :: MeshPart, place, size, Color3.new(1, 1, 1))
			puffs[index].CFrame = stand
				* CFrame.new(
					seat.X + math.cos(angle) * reach,
					cfg.Low + 40 + (cfg.Top - cfg.Low) * index / cfg.Clouds.Count,
					seat.Z + math.sin(angle) * reach
				)
				* CFrame.Angles(0, rng:NextNumber(0, 6), 0)
		end
		local streak, rush = spray(place, "Rush", 0.7)
		streak.Size = Vector3.new(34, 1, 34)
		rush.Enabled, rush.Rate = true, 90
		local trail, spark = spray(place, "Twinkle", 1.2)
		trail.Size = Vector3.one * 2
		spark.Enabled, spark.Rate = true, 40
		keyLight.Range, keyLight.Brightness = 18, 1
		cover(false, Config.White.Out)
		return run("Dive", cfg.Seconds, function(time)
			local u = math.clamp(time / cfg.Seconds, 0, 1)
			local high = cfg.Top + (cfg.Low - cfg.Top) * (0.75 * u + 0.25 * u * u)
			local centre = stand * CFrame.new(seat.X, high, seat.Z)
			look(centre, cfg.Views, time)
			key.CFrame = centre * CFrame.new(-4, 9, 4)
			streak.CFrame = centre * CFrame.new(0, -30, 0)
			local shake = Vector3.new(
				math.noise(time * 5, 1) * cfg.Shiver,
				math.noise(time * 1.2, 5) * 14,
				math.noise(time * 1.4, 9) * 12
			)
			local feet = centre * turned(cfg.Turn + shake) * BACK * CFrame.new(0, -3.4, 0)
			local pose = Puppet.sample(cfg.Keys, time)
			local kick = math.sin(time * 11) * cfg.Shiver
			pose.LegR += Vector3.new(kick, 0, 0)
			pose.LegL -= Vector3.new(kick, 0, 0)
			local hero = face("Awe")
			if hero then
				hero:Pose(feet, pose)
			end
			-- L'œuf lui échappe, tombe devant lui et devient géant
			local held = feet * CFrame.new(0, 2.05, -2.05) * CFrame.Angles(math.rad(9), 0, 0)
			local slip = math.clamp((time - cfg.Slip) / (cfg.Seconds - cfg.Slip), 0, 1)
			local gone = slip * slip
			local free = centre * CFrame.new(cfg.Away) * CFrame.Angles(math.rad(-50 + 60 * slip), slip * 3, 0) * BACK
			local at = held:Lerp(free, gone)
			own:Set(at, cfg.Scale + (cfg.Grown - cfg.Scale) * gone, time)
			trail.CFrame = at
		end)
	end

	local function dazed(): boolean
		local cfg = Config.Dazed
		local place = folder("Dazed")
		local feet = stand * CFrame.new(Config.Seat) * CFrame.Angles(0, math.rad(Config.SeatTurn), 0) * BACK
		local stars: { BasePart } = {}
		for index = 1, cfg.Stars.Count do
			local star = Props.piece("Star", place)
			if star then
				star.Size *= cfg.Stars.Size
				stars[index] = star
			end
		end
		local dust, puff = spray(place, "Dust", 0.45)
		dust.Size = Vector3.new(9, 1, 9)
		dust.CFrame = feet * CFrame.new(0, 0.6, 0)
		key.CFrame = stand * CFrame.new(3, 6.5, 8)
		keyLight.Range, keyLight.Brightness = 17, 1.1
		puff.Color = ColorSequence.new(tone)
		impact()
		flash(0.35)
		local landed = false
		return run("Dazed", cfg.Seconds, function(time)
			if not landed then
				landed = true
				puff:Emit(14)
			end
			look(stand, cfg.Views, time)
			shine(time)
			local pose = Puppet.sample(cfg.Keys, time)
			local dizzy = smooth(0.4, 0.8, time) * (1 - smooth(cfg.Until - 0.25, cfg.Until, time))
			local spin = time * cfg.Wobble.Speed
			pose.Neck += Vector3.new(
				math.cos(spin) * cfg.Wobble.Back,
				math.sin(spin * 0.5) * cfg.Wobble.Turn,
				math.sin(spin) * cfg.Wobble.Side
			) * dizzy
			pose.Waist += Vector3.new(math.cos(spin) * 3, 0, math.sin(spin - 0.5) * 5) * dizzy
			local hero = face("Dizzy")
			if hero then
				hero:Pose(feet, pose)
				local ring = hero.Head * CFrame.new(0, cfg.Stars.Lift, 0) * CFrame.Angles(math.rad(cfg.Stars.Tip), 0, 0)
				local grown = smooth(0.35, 0.6, time)
				local away = 1 + 2.4 * smooth(cfg.Until, cfg.Until + 0.3, time)
				local small = grown * (1 - smooth(cfg.Until + 0.05, cfg.Until + 0.3, time))
				for index, star in stars do
					local angle = math.rad(cfg.Stars.Speed * time + index * 360 / #stars)
					star.Size = Vector3.new(1.9, 1.81, 0.76) * cfg.Stars.Size * math.max(small, 0.001)
					star.CFrame = ring
						* CFrame.Angles(0, angle, 0)
						* CFrame.new(0, 0.14 * math.sin(angle * 2), -cfg.Stars.Radius * away)
						* CFrame.Angles(0, time * 3, 0)
				end
			end
		end)
	end

	local function find(): boolean
		local cfg = Config.Find
		local place = folder("Find")
		local feet = stand * CFrame.new(Config.Seat) * CFrame.Angles(0, math.rad(Config.SeatTurn), 0) * BACK
		local dust, glitter = spray(place, "Glitter", 1.4)
		dust.Size = Vector3.new(26, 1, 14)
		dust.CFrame = stand * CFrame.new(giant.At * Vector3.new(1, 0, 1)) * CFrame.new(0, 26, 8)
		glitter.EmissionDirection = Enum.NormalId.Bottom
		glitter.Enabled, glitter.Rate = true, 34
		return run("Find", cfg.Seconds, function(time)
			look(stand, cfg.Views, time)
			shine(time + Config.Dazed.Seconds)
			local hero = face(if time < cfg.Turns + 0.12 then "Dizzy" else "Awe")
			if hero then
				hero:Pose(feet, Puppet.breathe(Puppet.sample(cfg.Keys, time), time, 1))
			end
		end)
	end

	------------------------------------------------------------------------------------------------
	-- 8 : il le casse

	local function strike()
		local cfg = Config.Strike
		local character = localPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local shell = egg
		if not shell then
			return
		end
		local middle = stand * CFrame.new(giant.At * Vector3.new(1, 0, 1))
		screen:Skip(nil)
		screen:Bars(false)
		frame = nil
		focus(nil)
		clear()
		sweep()
		keyLight.Brightness = 0
		CameraShake.clear()

		local body: Body.Body? = nil
		if character and root and root:IsA("BasePart") then
			local at = (stand * CFrame.new(cfg.Start)).Position + Vector3.yAxis * 3
			root.CFrame = CFrame.lookAt(at, Vector3.new(middle.X, at.Y, middle.Z))
			root.AssemblyLinearVelocity = Vector3.zero
			Crowd.stop()
			body = Body.new(character, root)
			-- La caméra du joueur, dans son dos, tournée vers l'œuf
			local target = middle.Position + Vector3.yAxis * 9
			local back = (at - target) * Vector3.new(1, 0, 1)
			camera.CFrame = CFrame.lookAt(at + back.Unit * cfg.Aim.Distance + Vector3.yAxis * cfg.Aim.High, target)
			camera.FieldOfView = cfg.Aim.Fov
			for _ = 1, 2 do
				RunService.RenderStepped:Wait()
			end
		end
		camera.CameraType = Enum.CameraType.Custom
		Controls.set(true)

		local call = UIKit.chunkyLabel({
			Name = "Call",
			Text = Strings.get("Boss.BreakEgg"),
			TextSize = 72,
			Size = UDim2.fromOffset(1400, 90),
			Color = Theme.Colors.Energy,
			Parent = gui,
		})
		call.AnchorPoint = Vector2.new(0.5, 0.5)
		call.Position = UDim2.fromScale(0.5, 0.16)
		UIKit.autoScale(call)
		local holder = UIKit.frame(gui, "Holder", UDim2.fromOffset(0, 0))
		holder.Position = UDim2.fromScale(0.5, 0.86)
		UIKit.autoScale(holder)
		local button = UIKit.Button("buy", Strings.get("Boss.Hit"), 300, 96)
		button.Root.AnchorPoint = Vector2.new(0.5, 0.5)
		button.Root.Parent = holder

		shell:Glow(Config.Shell.Glow)
		local hits, nextAt = 0, 0
		local wobbleAt, wobble = -10, 0
		local began = os.clock()
		local function hit(own: boolean)
			hits += 1
			local count = hits
			local function land()
				local first = (count - 1) * 3 + 1
				shell:Crack(count, first, first + 2)
				if count < cfg.Hits then
					shell:Grow(1)
				end
				wobbleAt, wobble = os.clock(), cfg.Wobble[count]
				SoundController:Play(Config.Sounds.Hits[count])
				CameraShake.shake(cfg.Shake[count], 0.35)
				UIKit.pulse(call:FindFirstChildOfClass("UIScale") or Instance.new("UIScale"), 1.1)
			end
			if own then
				task.delay(cfg.Delay, land)
			else
				land()
			end
		end
		local function press()
			local now = os.clock()
			if hits >= cfg.Hits or now < nextAt or not body or not root or not root.Parent then
				return
			end
			nextAt = now + cfg.Gap
			local at = (root :: BasePart).Position
			local flat = Vector3.new(middle.X - at.X, 0, middle.Z - at.Z)
			if flat.Magnitude > 0.1 then
				(root :: BasePart).CFrame = CFrame.lookAlong(at, flat.Unit)
			end
			body:Swing()
			SoundController:Play(Config.Sounds.Swing)
			if flat.Magnitude <= cfg.Reach then
				hit(true)
			end
		end
		button.Face.Activated:Connect(press)
		local input = UserInputService.InputBegan:Connect(function(object: InputObject, processed: boolean)
			local tap = object.UserInputType == Enum.UserInputType.MouseButton1
				or object.UserInputType == Enum.UserInputType.Touch
			if not processed and (tap or HIT_KEYS[object.KeyCode]) then
				press()
			end
		end)
		while true do
			local now = os.clock()
			if hits >= cfg.Hits and now > nextAt + 0.15 then
				break
			end
			if hits < cfg.Hits and now - began > cfg.Alone and now >= nextAt then
				nextAt = now + cfg.Gap * 1.4
				hit(false)
			end
			local since = now - wobbleAt
			shell:Tilt(math.rad(wobble) * math.sin(since * 26) * math.exp(-since * 6))
			shine(now - began + Config.Dazed.Seconds + Config.Find.Seconds)
			if CameraShake.offset() ~= CFrame.identity then
				camera.CFrame *= CameraShake.offset()
			end
			RunService.RenderStepped:Wait()
		end
		input:Disconnect()
		if body then
			body:Destroy()
		end
		call:Destroy()
		holder:Destroy()
	end

	------------------------------------------------------------------------------------------------
	-- 9 : l'éclosion

	local function hatch()
		local cfg = Config.Wheel
		local place = folder("Wheel")
		local id = tostring(order.Egg.id)
		local shell = egg :: Egg.Egg
		local base = stand * CFrame.new(giant.At * Vector3.new(1, 0, 1))
		local centre = base * CFrame.new(cfg.Centre)
		Controls.set(false)
		Crowd.start(stand.Position, Config.Lobby.Hide)
		skipped = false
		screen:Bars(true)
		screen:Skip(function()
			skipped = true
		end)

		local holder = Props.point(place)
		local ray = Props.ray(holder, 26)
		local wheel = Props.piece("Nimbus", place)
		local wheelSize = if wheel then wheel.Size else Vector3.one
		local wheelRest = if wheel then wheel:GetPivot():ToObjectSpace(wheel.CFrame) else CFrame.identity
		local bricks = Props.burst(place, base.Position + Vector3.yAxis * unit * 3.4, unit, rng)
		local heart = Instance.new("Part")
		heart.Shape, heart.Material, heart.Color = Enum.PartType.Ball, Enum.Material.Neon, Color3.fromRGB(255, 236, 178)
		heart.Anchored, heart.CanCollide, heart.CanQuery, heart.CastShadow = true, false, false, false
		heart.Size, heart.Parent = Vector3.one * 0.05, place
		-- Les six animaux de 2027, chacun sur son médaillon ; le sien tombe n'importe où dans la roue
		local count = #Boss.Pets
		local first, chosen = rng:NextInteger(0, count - 1), 0
		local medals: { { Part: BasePart, Size: Vector3 } } = {}
		local plates: { { Gui: SurfaceGui, Id: string } } = {}
		-- Hors du médaillon : une vue 3D ne s'affiche pas sur une plaque rangée dans le monde
		local faces = Instance.new("Folder")
		faces.Name, faces.Parent = "BossMedals", localPlayer:WaitForChild("PlayerGui")
		place.Destroying:Once(function()
			faces:Destroy()
		end)
		for index = 1, count do
			local pet = Boss.Pets[(first + index - 1) % count + 1].Id
			if pet == id then
				chosen = index - 1
			end
			local medal = Props.piece("Medal", place)
			if medal then
				local plate = Instance.new("SurfaceGui")
				plate.Face, plate.LightInfluence = Enum.NormalId.Front, 0
				plate.CanvasSize = Vector2.new(cfg.Canvas, cfg.Canvas)
				plate.Adornee, plate.ResetOnSpawn, plate.Parent = medal, false, faces
				medals[index] = { Part = medal, Size = medal.Size }
				table.insert(plates, { Gui = plate, Id = pet })
			end
		end
		-- Un par image : leurs six modèles d'un coup feraient un à-coup ; la roue ne s'ouvre qu'après
		task.spawn(function()
			for _, plate in plates do
				RunService.Heartbeat:Wait()
				if plate.Gui:IsDescendantOf(localPlayer) then
					local spot = UIKit.frame(plate.Gui, "Pet", UDim2.fromScale(cfg.Portrait, cfg.Portrait))
					spot.AnchorPoint, spot.Position = Vector2.one / 2, UDim2.fromScale(0.5, 0.5)
					Preview.animalThumb(spot, plate.Id, nil, cfg.Canvas * cfg.Portrait)
				end
			end
		end)
		local around, twinkle = spray(place, "Twinkle", 2.4)
		around.Size = Vector3.new(20, 20, 2)
		around.CFrame = centre
		local pop, confetti = spray(place, "Confetti", 1.5)
		pop.CFrame = base * CFrame.new(0, 3, 0)
		local dust, puff = spray(place, "Dust", 0.7)
		dust.CFrame = base * CFrame.new(0, 1, 0)

		local tall = ProvisionalAnimal.height(id, order.Egg.size, "Caught")
		local facing = base * BACK
		local animal = ProvisionalAnimal.build("FinaleAnimal", id, order.Egg.mutation, order.Egg.size, facing, "Caught")
		MutationShine.attach(animal, order.Egg.mutation, tall)
		local shown2 = false
		local rig: AnimalRig.Rig? = nil
		local before = os.clock()
		-- La caméra finale, à la taille de l'animal
		local hero = cfg.Hero
		local size = math.max(tall, hero.Least)
		local close = {
			Time = cfg.Reveal + 0.15,
			From = Vector3.new(size * hero.Aside, size * hero.High, size * hero.Back),
			To = Vector3.new(0, tall * hero.Look, 0),
			Fov = hero.Fov,
			Roll = 0,
		}
		local last = table.clone(close)
		last.Time, last.From = cfg.Seconds, close.From * Vector3.new(-0.7, 1.05, 0.92)
		local views = table.clone(cfg.Views) :: { Config.View }

		local total = cfg.Turns * 360 - chosen * 360 / count
		local ticked, burst, landed, named = 0, false, false, false
		local card = CatchHud.new(gui)
		local function present()
			local mutation, gained = tostring(order.Egg.mutation), tonumber(order.Egg.income)
			local decimal = Strings.get("Format.DecimalSep")
			local wide = tostring(order.Egg.size)
			card:Reveal({
				Name = Strings.upper(Strings.catchName(id, mutation, nil)),
				Tint = Theme.Mutation[mutation],
				Rarity = Strings.get(`Rarity.{species.Rarity}`),
				RarityHex = Theme.Rarity[species.Rarity],
				RarityId = species.Rarity,
				Income = if gained
					then Strings.get("Capture.Income", { n = NumberFormat.abbreviate(gained, decimal) })
					else nil,
				Size = if wide ~= "Normal" then Strings.upper(Strings.get(`Size.{wide}`)) else nil,
				SizeHex = Theme.Size[wide],
			})
		end
		-- Face à l'œuf, jamais à la caméra
		local feet = base * CFrame.lookAt(cfg.Actor.At, Vector3.zero)

		local function scene(time: number)
			look(base, if time < cfg.Reveal then views else { close, last } :: { Config.View }, time)
			local actor = face(if time < cfg.Reveal then "Awe" else "Joy")
			if actor then
				local spot = feet
				if time >= cfg.Reveal then
					-- Il saute à côté de son animal, tourné vers lui
					local beside = cfg.Actor.Beside
					local at = Vector3.new(size * beside.X + beside.Gap, 0, size * beside.Z)
					spot = base * CFrame.lookAt(at, Vector3.zero)
				end
				actor:Pose(spot, Puppet.breathe(Puppet.sample(cfg.Keys, time), time, 1))
			end
			if not burst then
				shine(time + 20)
				shell:Tilt(math.rad(4) * math.sin(time * 34) * smooth(0, cfg.Tremble, time))
				if time >= cfg.Burst then
					burst = true
					flash(0.45)
					shell.Model.Parent = nil
					if aura then
						aura:Set(CFrame.new(0, 6000, 0), 0.001, 0)
					end
					confetti:Emit(60)
				end
			end
			if burst then
				bricks(time - cfg.Burst)
			end
			local lit = smooth(0.2, cfg.Burst, time) * 0.5 + smooth(cfg.Burst, cfg.Burst + 0.2, time) * 0.5
			lit *= 1 - 0.75 * smooth(cfg.Reveal, cfg.Reveal + 0.8, time)
			ray:Set(base.Position, base.Position + Vector3.yAxis * 100, lit)

			-- La roue s'ouvre, tourne, ralentit, s'arrête
			local open = Puppet.ease("Back", math.clamp((time - cfg.Burst) / cfg.Open, 0, 1))
				* (1 - smooth(cfg.Reveal - 0.12, cfg.Reveal + 0.12, time))
			local u = math.clamp((time - cfg.Burst) / (cfg.Stop - cfg.Burst), 0, 1)
			local angle = total * (1 - (1 - u) ^ 3)
			local tick = math.floor(angle * count / 360)
			if tick ~= ticked then
				ticked = tick
				if time < cfg.Stop then
					SoundController:Play(Config.Sounds.Tick, nil, 0.8 + 0.5 * u)
				end
			end
			twinkle.Enabled, twinkle.Rate = open > 0.5, 40
			if wheel then
				local scale = math.max(cfg.Nimbus * open, 0.001)
				wheel.Size = wheelSize * scale
				wheel.CFrame = centre
					* CFrame.Angles(0, 0, math.rad(-angle * 0.5))
					* BACK
					* CFrame.new((wheelRest.Position - Vector3.new(0, 4.4, 2.4)) * scale)
					* wheelRest.Rotation
			end
			heart.Size = Vector3.one * math.max(5.4 * open * (1 + 0.05 * math.sin(time * 9)), 0.05)
			heart.CFrame = centre
			local pick = smooth(cfg.Stop + 0.1, cfg.Stop + 0.55, time)
			for index, medal in medals do
				local turn = math.rad((index - 1) * 360 / count + angle)
				local at = Vector3.new(math.sin(turn), math.cos(turn), 0) * cfg.Radius * open + Vector3.zAxis * 1.4
				local grow = cfg.Medal * open
				local flip = 0
				if index - 1 == chosen then
					at = at:Lerp(Vector3.new(0, 0, 6), pick)
					grow *= 1 + (cfg.Grow - 1) * pick
					flip = pick * 2 * math.pi
				else
					grow *= 1 - 0.25 * pick
				end
				medal.Part.Size = medal.Size * math.max(grow, 0.001)
				medal.Part.CFrame = centre * CFrame.new(at) * CFrame.Angles(0, flip, 0) * BACK
			end

			-- L'animal sort de la lumière et tombe devant lui
			if time >= cfg.Reveal then
				if not shown2 then
					shown2 = true
					flash(0.4)
					animal.Parent = place
					rig = AnimalRig.animate(animal, id)
				end
				local down = math.clamp((time - cfg.Reveal) / (cfg.Land - cfg.Reveal), 0, 1)
				local after = math.max(time - cfg.Land, 0)
				local hop = math.abs(math.sin(after * 9)) * math.exp(-after * 5) * tall * 0.18
				local high = (1 - down * down) * (cfg.Centre.Y * 0.6) + (if down >= 1 then hop else 0)
				animal:PivotTo(facing * CFrame.new(0, high, 0))
				local clock = os.clock()
				if rig then
					rig:Step(math.min(clock - before, 0.1), 0)
				end
				before = clock
				if time >= cfg.Name and not named then
					named = true
					present()
				end
				if down >= 1 and not landed then
					landed = true
					puff:Emit(16)
					confetti:Emit(70)
				end
			end
		end
		local whole = run("Wheel", cfg.Seconds, scene)
		if not whole and not shown2 then
			-- Passé : l'animal tout de suite
			skipped = false
			local start = cfg.Reveal
			run("Skipped", cfg.Seconds - start, function(time)
				scene(time + start)
			end)
		end
		screen:Skip(nil)
		animal:Destroy()
	end

	------------------------------------------------------------------------------------------------

	local ok, why = pcall(function()
		Controls.set(false)
		Crowd.start(origin.Position, Boss.Arena.Radius * 3)
		screen:Bars(true)
		screen:Skip(function()
			skipped = true
		end)
		local whole = brow() and gift() and hold() and shatter()
		if not whole then
			order.Leave()
		end
		arrive()
		if whole then
			whole = dive() and dazed() and find()
		else
			cover(false, Config.White.Out)
		end
		impact()
		if not whole then
			SoundController:Hush(0.25)
		end
		strike()
		hatch()
	end)
	RunService:UnbindFromRenderStep(STEP)
	frame = nil
	Crowd.stop()
	screen:Skip(nil)
	screen:Bars(false)
	CameraShake.clear()
	blur:Destroy()
	gui:Destroy()
	if egg then
		egg:Destroy()
	end
	set:Destroy()
	Finale.dismiss(cast)
	Controls.set(true)
	ChestController:Reserve(false)
	order.Released()
	-- La caméra revient dans le dos du joueur
	local root = order.Home()
	camera.FieldOfView = if fov > 1 then fov else camera.FieldOfView
	if root then
		local at = root.Position + Vector3.yAxis * 2
		camera.CFrame = CFrame.lookAt(at - root.CFrame.LookVector * 14 + Vector3.yAxis * 5, at)
	end
	camera.CameraType = Enum.CameraType.Custom
	if not ok then
		warn(`[Finale] interrompue : {why}`)
	end
end

return Finale
