--!strict
-- Portail du boss dans le lobby (Config/Boss.Portal) : fermé avec son compte à rebours, ouvert avec la touche pour entrer,
-- et les annonces. Chaque joueur dessine le sien, d'après les heures publiées par le serveur (BossService/Schedule) : celui
-- qui est dans le tutoriel n'en voit rien. Le modèle : Assets/NewYear/NewYearPortal (pivot au sol, face vers -Z ; ses pièces
-- « Veil… » ne se voient qu'ouvert, « Face » que fermé), sinon un portail provisoire en blocs.
-- C'est une horloge : ses aiguilles comptent les vraies minutes avant l'ouverture, et arrivent à minuit quand il s'ouvre.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Boss = require(ReplicatedStorage.Config.Boss)
local FireworksConfig = require(ReplicatedStorage.Config.Fireworks)
local NewYear = require(ReplicatedStorage.Config.NewYear)
local Quests = require(ReplicatedStorage.Config.Quests)
local Theme = require(ReplicatedStorage.Config.Theme)
local World = require(ReplicatedStorage.Config.World)
local BossMath = require(ReplicatedStorage.Shared.BossMath)
local BossWave = require(ReplicatedStorage.Shared.BossWave)
local QuestMath = require(ReplicatedStorage.Shared.QuestMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.Parent.DataController)
local Fireworks = require(script.Parent.Parent.Fireworks)
local SoundController = require(script.Parent.Parent.SoundController)
local UIController = require(script.Parent.Parent.UIController)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

-- Une pièce qui tourne autour de l'axe du cadran. Turn : degrés par seconde (voile), ou par minute restante (aiguille)
type Spinner = { Part: BasePart, Rest: CFrame, Turn: number, Seen: number }
type Door = {
	Model: Model,
	Ground: CFrame,
	Veils: { Spinner },
	Hands: { Spinner },
	Faces: { Spinner },
	Fountains: { ParticleEmitter },
	Light: PointLight,
	Shown: number, -- 0 : fermé, 1 : ouvert
	Beaten: number, -- dernière seconde entendue avant l'ouverture
	Prompt: ProximityPrompt,
	Sign: BillboardGui,
	Line: TextLabel,
	Eggs: TextLabel,
	Hint: TextLabel,
}

local TICK = 0.2
local WOOD, LIGHT = "#8A5A34", "#8FE3FF" -- portail provisoire

local Portal = {}

local cfg = Boss.Portal
local look = Theme.Boss.Portal

local function clockText(seconds: number): string
	local left = math.max(math.ceil(seconds), 0)
	return string.format("%d:%02d", left // 60, left % 60)
end

local function place(): CFrame
	return CFrame.new(cfg.X, World.Hub.FloorY, cfg.Z) * CFrame.Angles(0, math.rad(cfg.Yaw), 0)
end

local function block(parent: Instance, name: string, size: Vector3, cframe: CFrame, hex: string): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = Color3.fromHex(hex)
	part.Material = Enum.Material.SmoothPlastic
	part.Parent = parent
	return part
end

local function standIn(ground: CFrame): Model
	local model = Instance.new("Model")
	for side = -1, 1, 2 do
		block(model, "Pillar", Vector3.new(2, 12, 2), ground * CFrame.new(side * 5, 6, 0), WOOD)
	end
	block(model, "Top", Vector3.new(14, 2, 2.4), ground * CFrame.new(0, 13, 0), WOOD)
	local veil = block(model, "Veil", Vector3.new(8, 12, 0.4), ground * CFrame.new(0, 6, 0), LIGHT)
	veil.Material = Enum.Material.Neon
	veil.Transparency = 0.35
	return model
end

local function line(parent: Instance, name: string, y: number, height: number, hex: string): TextLabel
	local label = UIKit.label({
		Name = name,
		Font = Theme.Fonts.Button,
		Color = hex,
		Size = UDim2.fromScale(1, height),
		Stroke = 3,
		Parent = parent,
	})
	label.Position = UDim2.fromScale(0, y)
	return label
end

local function build(enter: () -> ()): Door
	local ground = place()
	local folder = ReplicatedStorage.Assets:FindFirstChild("NewYear")
	local source = folder and folder:FindFirstChild("NewYearPortal")
	local model: Model
	if source and source:IsA("Model") then
		model = source:Clone()
		model:PivotTo(ground)
	else
		model = standIn(ground)
	end
	model.Name = "BossPortal"
	local motion = look.Motion
	local veils: { Spinner }, hands: { Spinner }, faces: { Spinner } = {}, {}, {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
			local item: Spinner = { Part = part, Rest = part:GetPivot(), Turn = 0, Seen = part.Transparency }
			if string.match(part.Name, "^Veil") then
				item.Turn = motion.Veils[string.sub(part.Name, 5, 5)] or 0
				part.Transparency = 1
				table.insert(veils, item)
			elseif string.match(part.Name, "^HandHour") then
				item.Turn = 0.5
				table.insert(hands, item)
			elseif string.match(part.Name, "^HandMinute") then
				item.Turn = 6
				table.insert(hands, item)
			elseif part.Name == "Face" then
				table.insert(faces, item)
			end
		end
	end

	-- Hors des pièces du modèle : la touche et le panneau restent à leur place, quel qu'il soit
	local spot = block(model, "Spot", Vector3.one, ground * CFrame.new(0, 3, -cfg.Front), LIGHT)
	spot.Transparency = 1
	spot.Anchored = true
	spot.CanCollide, spot.CanTouch, spot.CanQuery = false, false, false
	local prompt = Instance.new("ProximityPrompt")
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.ActionText = Strings.get("Boss.Enter")
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = cfg.Distance
	prompt.Enabled = false
	prompt.Triggered:Connect(enter)
	prompt.Parent = spot

	local sign = Instance.new("BillboardGui")
	sign.Name = "Sign"
	sign.Adornee = spot
	sign.Size = UDim2.fromScale(look.Width, look.Tall)
	sign.StudsOffsetWorldSpace = ground.Position + Vector3.yAxis * look.Height - spot.Position
	sign.LightInfluence = 0
	sign.MaxDistance = look.MaxDistance
	line(sign, "Title", 0, 0.29, look.Title).Text = Strings.get("Boss.Name")
	-- Deux fontaines d'étincelles au pied des piliers, et la lumière du passage
	local fountains = {}
	for side = -1, 1, 2 do
		local foot = Instance.new("Attachment")
		foot.Position = Vector3.new(side * motion.Fountain.Side, motion.Fountain.High, motion.Fountain.Deep)
		foot.Parent = spot
		local fountain = Fireworks.fountain(foot, motion.Fountain.Scale, if side < 0 then "Gold" else "Cyan")
		fountain.Rate = motion.Fountain.Rate
		table.insert(fountains, fountain)
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = UIKit.hex(look.Closed), motion.Light.Range, 0, false
	light.Parent = spot
	local door: Door = {
		Model = model,
		Ground = ground,
		Veils = veils,
		Hands = hands,
		Faces = faces,
		Fountains = fountains,
		Light = light,
		Shown = 0,
		Beaten = math.huge,
		Prompt = prompt,
		Sign = sign,
		Line = line(sign, "Line", 0.29, 0.31, look.Closed),
		Eggs = line(sign, "Eggs", 0.62, 0.2, look.Eggs),
		Hint = line(sign, "Hint", 0.83, 0.17, look.Hint),
	}
	sign.Parent = spot
	model.Parent = Workspace
	return door
end

local function hour(name: string): number
	return tonumber(Workspace:GetAttribute(name)) or 0
end

-- Tourne cette pièce autour de l'axe du cadran, dans le sens des aiguilles pour qui la regarde
local function turn(door: Door, item: Spinner, degrees: number)
	local way = door.Ground.Rotation
	local spun = way * CFrame.Angles(0, 0, math.rad(degrees)) * way:Inverse()
	item.Part:PivotTo(CFrame.new(item.Rest.Position) * spun * item.Rest.Rotation)
end

-- À chaque image : les voiles tournent, les aiguilles avancent
local function animate(door: Door, dt: number)
	local camera = Workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - door.Ground.Position).Magnitude > look.MaxDistance then
		return
	end
	local motion = look.Motion
	local now = Workspace:GetServerTimeNow()
	local open = now < hour("BossOpenUntil")
	local step = dt / motion.Seconds
	door.Shown = math.clamp(door.Shown + (if open then step else -step), 0, 1)
	local shown = door.Shown * door.Shown * (3 - 2 * door.Shown)
	for _, veil in door.Veils do
		veil.Part.Transparency = 1 - (1 - veil.Seen) * shown
		if shown > 0 then
			-- Il s'ouvre en tourbillon, puis tourne tranquille
			turn(door, veil, os.clock() * veil.Turn + (1 - shown) * motion.Whirl * math.sign(veil.Turn))
		end
	end
	for _, face in door.Faces do
		face.Part.Transparency = 1 - (1 - face.Seen) * (1 - shown)
	end
	door.Light.Brightness = shown * motion.Light.Bright
	-- L'aiguille avance d'un cran par seconde, et tremble un peu en s'arrêtant, comme une vraie
	local left = if open then 0 else math.max(hour("BossNextAt") - now, 0)
	local whole = math.ceil(left)
	local since = whole - left
	local shake = if open then 0 else motion.Shake * math.exp(-since * 9) * math.cos(since * 60)
	for _, hand in door.Hands do
		turn(door, hand, -(whole / 60) * hand.Turn + shake * hand.Turn / 6)
	end
	if not open and whole <= cfg.Beat and whole > 0 and whole ~= door.Beaten then
		door.Beaten = whole
		if DataController:IsLoaded() and UIController:Current() == nil and not UIController:IsBusy() then
			SoundController:Play("portal_beat", door.Prompt.Parent, 1 + (cfg.Beat - whole) * motion.BeatRise)
		end
	end
end

local function today(): number
	return QuestMath.day(math.floor(Workspace:GetServerTimeNow()), Quests.DaySeconds)
end

local function announce(key: string, detail: string, args: { [string]: any }?)
	SoundController:Play(if key == "Boss.Soon" then Boss.Sounds.Soon else Boss.Sounds.Open)
	UIKit.Toast(Strings.get(key), "announce", { Icon = "Egg", Detail = Strings.get(detail, args), Stay = look.Stay })
end

-- `enter` : le joueur passe le portail ; `fighting` : il est déjà dans un combat
function Portal.start(enter: () -> (), fighting: () -> boolean)
	local door: Door? = nil
	local toldSoon, toldOpen, wasOpen, rocketAt = 0, 0, false, 0
	local midnight, cheered = FireworksConfig.Midnight, false
	RunService.RenderStepped:Connect(function(dt)
		if door then
			animate(door, dt)
		end
	end)
	while true do
		local now = Workspace:GetServerTimeNow()
		local nextAt, openUntil = hour("BossNextAt"), hour("BossOpenUntil")
		local open = now < openUntil
		local wanted = (open or nextAt > 0) and DataController:IsLoaded() and not DataController:InTutorial()
		if wanted and not door then
			door = build(enter)
		elseif door and not wanted then
			door.Model:Destroy()
			door = nil
		end
		local free = not fighting() and not UIController:IsBusy()
		-- Minuit suit l'event, pas le portail : BossMode sur « off » ne l'éteint pas
		local party = Workspace:GetAttribute("Season") == NewYear.Season
			and DataController:IsLoaded()
			and not DataController:InTutorial()
		if party and not cheered and now >= midnight.At and now < midnight.At + midnight.Late then
			cheered = true
			UIKit.Toast(
				Strings.get("NewYear.Midnight"),
				"announce",
				{ Icon = "Egg", Detail = Strings.get("NewYear.MidnightText"), Stay = look.Stay }
			)
			task.spawn(Fireworks.midnight, function()
				return not fighting() and not UIController:IsBusy()
			end)
		end
		if door then
			door.Prompt.Enabled = open and free and UIController:Current() == nil
			door.Sign.Enabled = free
			door.Line.Text = Strings.get(
				if open then "Boss.PortalOpen" else "Boss.PortalIn",
				{ time = clockText((if open then openUntil else nextAt) - now) }
			)
			door.Line.TextColor3 = UIKit.hex(if open then look.Open else look.Closed)
			local big = BossMath.bigToday(DataController:Get("Boss"), today())
			door.Eggs.Text = Strings.get("Boss.BigToday", { n = big, max = Boss.BigPerDay })
			door.Hint.Text = if big < Boss.BigPerDay
				then Strings.get("Boss.PortalBig", { n = BossMath.bigScore(Boss) })
				else Strings.get("Boss.PortalDone", { n = Boss.BigPerDay })
			for _, fountain in door.Fountains do
				fountain.Enabled = open
			end
			-- Il s'ouvre sous les yeux du joueur : la salve de fusées ; puis une de temps en temps. Rien pendant un combat
			local ground = door.Ground
			local function there(): boolean
				return door ~= nil and not fighting()
			end
			if open and not wasOpen and there() then
				SoundController:Play("portal_open", door.Prompt.Parent)
				Fireworks.salvo(ground, FireworksConfig.Opening, there)
				rocketAt = now + 5
			elseif wasOpen and not open and there() then
				SoundController:Play("portal_close", door.Prompt.Parent)
			end
			wasOpen = open
			if open and now > rocketAt and there() then
				local rest = FireworksConfig.Between
				rocketAt = now + rest.Every[1] + math.random() * (rest.Every[2] - rest.Every[1])
				local side = (math.random() * 2 - 1) * rest.Side
				local high = rest.High[1] + math.random() * (rest.High[2] - rest.High[1])
				local scale = rest.Scale[1] + math.random() * (rest.Scale[2] - rest.Scale[1])
				Fireworks.salvo(ground, { { 0, side, high, rest.Deep, Fireworks.anyKind(), scale } }, there)
			end
			-- Pendant une scène, l'annonce attend ; elle se perd si son moment est passé
			-- Les vagues le gardent ouvert plus longtemps : c'est la même ouverture, annoncée une seule fois
			local new = openUntil - toldOpen
				> Boss.Flow.LoadSeconds + Boss.Flow.ReadySeconds + BossWave.longest(Boss) + 1
			if open and not new then
				toldOpen = openUntil
			elseif free and open then
				toldOpen = openUntil
				if openUntil - now > look.TooLate then
					announce("Boss.Opened", "Boss.OpenedText", { n = math.ceil(openUntil - now) })
				end
			elseif free and not open and nextAt - now <= cfg.Soon and nextAt ~= toldSoon then
				toldSoon = nextAt
				if nextAt - now > look.TooLate then
					announce("Boss.Soon", "Boss.SoonText", { n = math.ceil(nextAt - now) })
				end
			end
		end
		task.wait(TICK)
	end
end

return Portal
