--!strict
-- Cinématique du traîneau (Config/Sleigh, doc 13 §3) : la nuit tombe, l'attelage passe devant la lune, galope au-dessus des
-- nuages, rase le grand sapin qui s'allume, lâche ses cadeaux au ralenti et plonge dans le couloir. Pour les joueurs
-- libres dans le lobby seulement (`CanPlay`) ; WeatherController la lance quand le passage commence et pose la tempête à
-- la fin, sous l'éclair. Longue la première fois, courte ensuite. Rien de ce qu'on voit ici n'existe sur le serveur.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer

local Config = require(ReplicatedStorage.Config.Sleigh)
local Gifts = require(ReplicatedStorage.Config.Gifts)
local Loading = require(ReplicatedStorage.Config.Loading)
local Season = require(ReplicatedStorage.Config.Season)
local WeatherDecor = require(ReplicatedStorage.Config.WeatherDecor)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local Preloader = require(ReplicatedStorage.Shared.Preloader)
local SeasonMath = require(ReplicatedStorage.Shared.SeasonMath)
local SeasonModels = require(ReplicatedStorage.Shared.SeasonModels)
local CameraShake = require(script.Parent.CameraShake)
local ChestController = require(script.Parent.ChestController)
local CinematicController = require(script.Parent.CinematicController)
local Sequencer = require(script.Parent.CinematicController.Sequencer)
local DataController = require(script.Parent.DataController)
local HoldController = require(script.Parent.HoldController)
local LaunchController = require(script.Parent.LaunchController)
local LightingController = require(script.Parent.LightingController)
local SeasonController = require(script.Parent.SeasonController)
local SoundController = require(script.Parent.SoundController)
local UIController = require(script.Parent.UIController)
local Warmup = require(script.Parent.Warmup)
local ScreenFade = require(localPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("ScreenFade"))
local Convoy = require(script.Convoy)
local Course = require(script.Course)
local Night = require(script.Night)
local Parcels = require(script.Parcels)

-- Ce que WeatherController fait pour la scène : `Flash` blanchit l'écran et appelle quand il est couvert
export type Hooks = { Flash: (atWhite: () -> ()) -> (), Storm: () -> () }
type Shot = { Begin: () -> (), Update: (a: number, dt: number) -> CFrame }

local SleighController = {}

local UP = Vector3.yAxis
local playing = false
local seen = false -- déjà vue en entier depuis l'arrivée du joueur

local function vec(list: { number }): Vector3
	return Vector3.new(list[1], list[2], list[3])
end

local function smooth(a: number): number
	local x = math.clamp(a, 0, 1)
	return x * x * (3 - 2 * x)
end

local function between(a: number, from: number, to: number): number
	return math.clamp((a - from) / (to - from), 0, 1)
end

-- Dépasse un peu son but puis y revient
local function spring(a: number): number
	local x = math.clamp(a, 0, 1) - 1
	return 1 + 2.7 * x ^ 3 + 1.7 * x ^ 2
end

local function through(list: { { number } }, a: number): Vector3
	local at = math.clamp(a, 0, 1) * (#list - 1)
	local index = math.min(math.floor(at) + 1, #list - 1)
	return vec(list[index]):Lerp(vec(list[index + 1]), at - (index - 1))
end

local function rootOf(): BasePart?
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

function SleighController:IsPlaying(): boolean
	return playing
end

-- Libre dans le lobby : ni tir, ni scène, ni menu ouvert
function SleighController:IsFree(): boolean
	local root = rootOf()
	local camera = Workspace.CurrentCamera
	return root ~= nil
		and camera ~= nil
		and not playing
		and root.Position.Z > 0
		and camera.CameraType ~= Enum.CameraType.Scriptable
		and not DataController:InTutorial()
		and not UIController:IsBusy()
		and UIController:Current() == nil
		and not UIController:IsReserved()
		and not LaunchController:IsEngaged()
		and not ChestController:IsPlaying()
		and not LightingController:HasMood()
end

-- Libre, et sans animal dans les bras
function SleighController:CanPlay(): boolean
	return SleighController:IsFree() and HoldController:Mine() == nil
end

local function controls(): any
	local playerModule = localPlayer:WaitForChild("PlayerScripts"):FindFirstChild("PlayerModule")
	if not playerModule then
		return nil
	end
	local ok, module = pcall(function()
		return (require :: any)(playerModule)
	end)
	return if ok then module:GetControls() else nil
end

-- Neige soulevée par le passage au ras du sapin
local function gust(parent: Instance, at: Vector3)
	local flake = WeatherDecor.ById.Snow.Falls[1]
	local source = Instance.new("Part")
	source.Size = Vector3.new(26, 30, 26)
	source.Position = at
	source.Transparency = 1
	source.Anchored = true
	source.CanCollide = false
	source.CanQuery = false
	source.CanTouch = false
	source.Parent = parent
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = flake.Texture
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(1.2, 2.6)
	emitter.Speed = NumberRange.new(6, 30)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(14, -13, 22)
	emitter.Drag = 1.2
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0.4) })
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.LightEmission = 0.5
	emitter.LightInfluence = 0
	emitter.Parent = source
	emitter:Emit(Config.Tree.Gust)
end

-- La lumière de la nuit, avec les retouches du plan
local function moodOf(changes: { [string]: any }?): any
	local mood: { [string]: any } = table.clone(Config.Night.Light)
	if changes then
		local lighting = table.clone(Config.Night.Light.Lighting) :: { [string]: any }
		for prop, value in changes do
			lighting[prop] = value
		end
		mood.Lighting = lighting
	end
	return mood
end

local function shotsOf(parent: Folder, team: Convoy.Convoy, night: Night.Night): { [string]: Shot }
	local moonAt = vec(Config.Moon.At)
	local parcels: { Parcels.Parcel } = {}
	local function clearParcels()
		for _, parcel in parcels do
			parcel:Destroy()
		end
		table.clear(parcels)
	end
	local shots: { [string]: Shot } = {}

	-- 1. La nuit tombe
	do
		local cfg = Config.Hush
		local head = (rootOf() :: BasePart).Position + UP * 2.5
		local flat = (moonAt - head) * Vector3.new(1, 0, 1)
		local ahead = flat.Unit
		local right = ahead:Cross(UP)
		shots.Hush = {
			Begin = function()
				night:Moon(head, 1)
				team.Model.Parent = nil
			end,
			Update = function(a)
				local eye = head - ahead * cfg.Back + right * cfg.Side + UP * (cfg.Up + cfg.Rise * smooth(a))
				local low = cfg.From + (cfg.To - cfg.From) * smooth(a)
				return CFrame.lookAt(eye, moonAt - UP * low * 4)
			end,
		}
	end

	-- 2. Devant la lune
	do
		local cfg = Config.MoonShot
		local eye = vec(cfg.Eye)
		local toward = (moonAt - eye).Unit
		local side = toward:Cross(UP).Unit
		local center = eye + toward * cfg.Distance - UP * cfg.Below
		shots.Moon = {
			Begin = function()
				night:Moon(eye, 1)
				team.Model.Parent = parent
				team:Shadow(true)
				team:Glitter(false, false, false)
			end,
			Update = function(a, dt)
				local at = -cfg.Half + 2 * cfg.Half * a
				team:Place(function(ahead: number): CFrame
					local x = at + ahead - 15 -- le milieu du convoi, pas le traîneau, passe au centre
					local rise = cfg.Arc * (1 - (x / cfg.Half) ^ 2)
					local spot = center + side * x + UP * rise
					local slope = -2 * cfg.Arc * x / cfg.Half ^ 2
					return CFrame.lookAt(spot, spot + side + UP * slope)
				end, dt, 1)
				return CFrame.lookAt(eye, eye + toward * 100)
			end,
		}
	end

	-- 3. Au ras des rennes
	do
		local cfg = Config.Gallop
		shots.Gallop = {
			Begin = function()
				team.Model.Parent = parent
				team:Shadow(false)
				team:Glitter(true, true, false)
			end,
			Update = function(a, dt)
				local seconds = Config.Shots[3].Seconds
				local base = CFrame.new(0, cfg.Altitude, -cfg.Speed * a * seconds)
				team:Place(function(ahead: number): CFrame
					return base * CFrame.new(0, math.sin((a * 2.2 + ahead / 40) * 2) * 0.9, -ahead)
				end, dt, 1)
				team:Turn(smooth(between(a, cfg.Turn, cfg.Turn + 0.22)))
				local eye, look = through(cfg.Eye, smooth(a)), through(cfg.Look, smooth(a))
				return CFrame.lookAt((base * CFrame.new(eye)).Position, (base * CFrame.new(look)).Position)
					* CFrame.Angles(0, 0, math.rad(-7 * (1 - smooth(a))))
			end,
		}
	end

	-- 4. Le grand sapin
	do
		local cfg = Config.Tree
		local course = Course.new(cfg.Path)
		-- Distance où il est au-dessus de l'étoile : le point du milieu
		local star, over = vec(cfg.Path[3]), 0
		local nearest = math.huge
		for step = 0, 100 do
			local distance = course.Length * step / 100
			local gap = (course:At(distance).Position - star).Magnitude
			if gap < nearest then
				nearest, over = gap, distance
			end
		end
		local passed = false
		shots.Tree = {
			Begin = function()
				team.Model.Parent = parent
				team:Shadow(false)
				team:Turn(0)
				team:Glitter(true, false, true)
				night:Moon(vec(cfg.Eye), 1)
				SeasonController:LightTree(0)
			end,
			Update = function(a, dt)
				local distance = if a < cfg.Pass
					then over * between(a, cfg.From, cfg.Pass) - 40 * (1 - between(a, cfg.From, cfg.Pass))
					else over + (course.Length - over + 60) * between(a, cfg.Pass, cfg.To)
				team:Place(function(ahead: number): CFrame
					return course:At(distance + ahead)
				end, dt, 1)
				-- Six étages, puis l'étoile au moment exact du passage
				local lit = between(a, cfg.Lights[1], cfg.Lights[2]) * 6 / 7
				SeasonController:LightTree(if a >= cfg.Pass then 1 else lit)
				if a >= cfg.Pass and not passed then
					passed = true
					CameraShake.shake(cfg.Shake[1], cfg.Shake[2])
					gust(parent, star - UP * 14)
				end
				return CFrame.lookAt(vec(cfg.Eye), through(cfg.Look, smooth(between(a, 0.1, 0.75))))
			end,
		}
	end

	-- 5. Les cadeaux
	do
		local cfg = Config.Gifts
		local start = vec(cfg.At)
		local heading = vec(cfg.Heading).Unit
		shots.Gifts = {
			Begin = function()
				team.Model.Parent = parent
				team:Shadow(false)
				team:Turn(0)
				team:Glitter(true, false, false)
				SeasonController:LightTree(1)
				for _, item in cfg.List do
					local parcel = Parcels.new(item[1] :: string, item[5] :: number, parent)
					if parcel then
						table.insert(parcels, parcel)
					end
				end
			end,
			Update = function(a, dt)
				local at = start + heading * cfg.Drift * a
				local flat = CFrame.lookAt(at, at + heading)
				team:Place(function(ahead: number): CFrame
					return flat * CFrame.new(0, math.sin(ahead / 14 + a) * 0.8, -ahead)
				end, dt, cfg.Slow)
				local eye = at + through(cfg.Eye, smooth(a))
				night:Moon(eye, cfg.Moon)
				local frame = CFrame.lookAt(eye, at + through(cfg.Look, smooth(a)))
				local sack = (flat * CFrame.new(0, 8.5, 4)).Position
				local facing = CFrame.lookAt(Vector3.zero, (eye - at) * Vector3.new(1, 0, 1))
				for index, parcel in parcels do
					local item = cfg.List[index]
					local late = (index - 1) * cfg.Stagger
					local out = spring(between(a, late, cfg.Out + late))
					-- Droite et haut de l'écran, et un peu vers nous
					local goal = sack
						+ facing:VectorToWorldSpace(
							Vector3.new(-(item[2] :: number), item[3] :: number, -(item[4] :: number))
						)
					local open = spring(between(a, cfg.Chute + late, cfg.Chute + late + 0.16))
					local dip = if a > cfg.Chute + late
						then math.sin(between(a, cfg.Chute + late, cfg.Chute + late + 0.2) * math.pi) * 1.4
						else 0
					local spin = CFrame.Angles(
						math.rad(14 * math.sin(a * 5 + index)),
						a * 1.6 + index * 1.3,
						math.rad(12 * math.cos(a * 4 + index))
					)
					local pop = if open > 0 and a > cfg.Chute + late
						then CFrame.Angles(0, a * 1.6 + index * 1.3, 0)
						else spin
					parcel:Place(
						CFrame.new(sack:Lerp(goal, out) + UP * (dip + a * 1.5)) * pop,
						if a > cfg.Chute + late then open else 0
					)
				end
				return frame
			end,
		}
	end

	-- 6. Il s'en va
	do
		local cfg = Config.Away
		local course = Course.new(cfg.Path)
		local clock = 0
		shots.Away = {
			Begin = function()
				team.Model.Parent = parent
				team:Glitter(true, false, true)
				clearParcels()
				for _, item in cfg.List do
					local parcel = Parcels.new(item[1] :: string, item[5] :: number, parent)
					if parcel then
						table.insert(parcels, parcel)
					end
				end
				night:Moon(vec(cfg.Eye[1]), 1)
			end,
			Update = function(a, dt)
				clock += dt
				local distance = course.Length * a ^ cfg.Ease
				team:Place(function(ahead: number): CFrame
					return course:At(distance + ahead)
				end, dt, 1)
				for index, parcel in parcels do
					local item = cfg.List[index]
					local sway = math.sin(clock * 2.2 + index) * 0.12
					local spot =
						Vector3.new(item[2] :: number, (item[3] :: number) - cfg.Fall * clock, item[4] :: number)
					parcel:Place(CFrame.new(spot) * CFrame.Angles(sway, index * 1.1 + clock * 0.5, sway), 1)
				end
				return CFrame.lookAt(through(cfg.Eye, smooth(a)), through(cfg.Look, smooth(a)))
			end,
		}
	end
	return shots
end

-- Joue la scène ; rend la main quand la caméra est revenue au joueur. `long` : force la version entière (essais)
function SleighController:Play(hooks: Hooks, long: boolean?): boolean
	local camera = Workspace.CurrentCamera :: Camera
	local team = Convoy.new()
	if not team then
		return false -- modèles absents : l'éclair habituel
	end
	playing = true
	-- `/sleigh` (debug) redonne toujours la version entière
	local full = long == true or not seen or Workspace:GetAttribute("SleighLong") == true
	local parent = Instance.new("Folder")
	parent.Name = "SleighScene"
	parent.Parent = Workspace
	local night = Night.new(parent, full)
	local screen = CinematicController:Hud()
	local view, fov = camera.CFrame, camera.FieldOfView
	local moves = controls()
	local ended = false

	-- Sous l'éclair blanc : tout se range d'un coup, la tempête prend la place de la nuit
	local function restore()
		if ended then
			return
		end
		ended = true
		CameraShake.clear()
		LightingController:SetMood(nil, 0)
		hooks.Storm()
		SeasonController:LightTree(1)
		team:Destroy()
		night:Destroy()
		parent:Destroy()
		screen:Skip(nil)
		screen:Bars(false)
		camera.FieldOfView = fov
		camera.CFrame = view
		camera.CameraType = Enum.CameraType.Custom
		ProximityPromptService.Enabled = true
		if moves then
			moves:Enable()
		end
		playing = false
	end

	if moves then
		moves:Disable()
	end
	ProximityPromptService.Enabled = false
	-- La nuit se fait sous un fondu : l'image du ciel a le temps de changer
	ScreenFade.toBlack(Config.Dark.In)
	task.wait(Config.Dark.In)
	camera.CameraType = Enum.CameraType.Scriptable
	LightingController:SetWeather({ Skybox = Config.Night.Skybox, Light = { Hub = {}, Lane = {} }, Spin = 0 }, 0)
	LightingController:SetMood(moodOf(nil), 0)
	screen:Bars(true, true)
	task.wait(Config.Dark.Hold)
	ScreenFade.clear(Config.Dark.Out)
	local skipped = false
	screen:Skip(function()
		skipped = true
	end)

	local ok, problem = pcall(function()
		local shots = shotsOf(parent, team, night)
		local steps: { Sequencer.Step } = {}
		local begins: { [string]: { At: number, Seconds: number } } = {}
		local total = 0
		for _, look in Config.Shots do
			if not full and not look.Short then
				continue
			end
			local shot = shots[look.Name]
			begins[look.Name] = { At = total, Seconds = look.Seconds }
			local last = 0
			local seconds = look.Seconds
			table.insert(steps, {
				t = total,
				duration = seconds,
				run = function()
					LightingController:SetMood(moodOf(look.Light), 0)
					shot.Begin()
				end,
				update = function(a: number, elapsed: number)
					local dt = math.max(elapsed - last, 0)
					last = elapsed
					local frame = shot.Update(a, dt)
					camera.FieldOfView = look.Fov[1] + (look.Fov[2] - look.Fov[1]) * smooth(a)
					camera.CFrame = frame * CameraShake.offset()
					camera.Focus = camera.CFrame * CFrame.new(0, 0, -30)
				end,
			})
			total += seconds
		end
		for _, item in Config.Sounds do
			local shot = begins[item[2] :: string]
			if shot then
				table.insert(steps, {
					t = shot.At + shot.Seconds * (item[3] :: number),
					run = function()
						SoundController:Play(item[1] :: string)
					end,
				})
			end
		end
		table.insert(steps, {
			t = total - Config.FlashLead,
			run = function()
				hooks.Flash(restore)
			end,
		})
		Sequencer.play(steps, function()
			return skipped or ended
		end)
	end)
	if not ok then
		warn(`[SleighController] Passage interrompu : {problem}`)
		restore()
	elseif skipped and not ended then
		SoundController:Hush(0.2)
		hooks.Flash(restore)
	end
	seen = seen or (ok and full)
	while not ended do
		task.wait()
	end
	return true
end

-- Ciel de nuit, traîneau, cadeaux et rennes se chargent d'avance, sinon le premier passage les montre gris. Il a lieu à la
-- seconde où l'event s'ouvre : on n'attend donc pas l'ouverture
function SleighController:Start()
	local asked = false
	local function load()
		local open = (Workspace:GetAttribute("Season") or "") ~= ""
		if asked or not open and not SeasonMath.expected(Workspace:GetServerTimeNow(), Season.List) then
			return
		end
		asked = true
		local items: { any } = SeasonModels.all(Config.Folder)
		local models = table.clone(items)
		table.insert(items, AnimalRig.find(Config.Convoy.Deer.Id))
		for _, id in Config.Night.Skybox do
			table.insert(items, id)
		end
		local ticket = Preloader.add(Loading.Order.Scenes, items)
		-- Puis ce que ses cadeaux cachent : sans ça, un œuf ouvert dans la première minute sort noir
		local prizes = {}
		for _, entry in Gifts.Animals do
			table.insert(prizes, entry.Id)
		end
		local more, tickets = AnimalRig.loadPrizes(prizes, Loading.Order.Scenes)
		table.move(more, 1, #more, #models + 1, models)
		table.insert(tickets, ticket)
		Warmup.show(models, tickets)
	end
	load()
	Workspace:GetAttributeChangedSignal("Season"):Connect(load)
end

return SleighController
