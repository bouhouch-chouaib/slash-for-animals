--!strict
-- Kitsu, le gardien des quêtes du jour (doc 02 §14), ou le Père Noël pendant son event (doc 13 §5) : il respire, balance sa
-- queue, suit le joueur des yeux et le salue quand il arrive. Au Nouvel An, le Professeur Minuit et le panneau des quêtes 2027
-- (Config/NewYear). Lui parler ouvre son menu (UIController/Quests) et propose les notifications. « ! » au-dessus de sa tête quand un coffre attend,
-- et un message quand une quête ou un coffre est fini. Ses gestes : Config/QuestGiver. Rien n'est répliqué.

local CollectionService = game:GetService("CollectionService")
local ExperienceNotificationService = game:GetService("ExperienceNotificationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Boss = require(ReplicatedStorage.Config.Boss)
local Config = require(ReplicatedStorage.Config.QuestGiver)
local Fireworks = require(ReplicatedStorage.Config.Fireworks)
local Gifts = require(ReplicatedStorage.Config.Gifts)
local NewYear = require(ReplicatedStorage.Config.NewYear)
local Quests = require(ReplicatedStorage.Config.Quests)
local Season = require(ReplicatedStorage.Config.Season)
local SeasonQuest = require(ReplicatedStorage.Config.SeasonQuest)
local Sleigh = require(ReplicatedStorage.Config.Sleigh)
local Theme = require(ReplicatedStorage.Config.Theme)
local World = require(ReplicatedStorage.Config.World)
local BladeAssets = require(ReplicatedStorage.Shared.BladeAssets)
local BladeAura = require(ReplicatedStorage.Shared.BladeAura)
local GiftMath = require(ReplicatedStorage.Shared.GiftMath)
local NewYearMath = require(ReplicatedStorage.Shared.NewYearMath)
local QuestMath = require(ReplicatedStorage.Shared.QuestMath)
local SeasonModels = require(ReplicatedStorage.Shared.SeasonModels)
local Strings = require(ReplicatedStorage.Shared.Strings)
local CameraShake = require(script.Parent.CameraShake)
local CatchController = require(script.Parent.CatchController)
local ChestController = require(script.Parent.ChestController)
local DataController = require(script.Parent.DataController)
local FireworksController = require(script.Parent.Fireworks)
local SoundController = require(script.Parent.SoundController)
local UIController = require(script.Parent.UIController)
local Actions = require(script.Parent.UIController.Actions)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))

type Joint = { Motor: Motor6D, Rest: CFrame }
type Giver = {
	Model: Model,
	Root: BasePart,
	Feet: CFrame,
	Height: number,
	Joints: { [string]: Joint },
	Mark: BillboardGui,
	Raise: { Wave: number, Right: number, Left: number }, -- jusqu'où montent ses bras (degrés)
}
-- Ce que la place contient, et ce que l'event met à la place
type Stand = {
	Model: Model,
	Event: string, -- celui pour lequel il est arrangé
	Kitsu: Model,
	Feet: CFrame,
	Board: Model?,
	Sign: BasePart?,
	Guest: Model?, -- le Père Noël ou le professeur, à la place de Kitsu
	House: Model?,
}

local MENU = "Quests"
local CHECK_SECONDS = 0.2
local LONG_AGO = -1000 -- date d'un geste pas encore fait (secondes)
local CALM_SECONDS = 0.6 -- écran libre depuis ce temps avant un message remis à plus tard
local spotCfg = World.Hub.Quests

local QuestController = {}

local giver: Giver? = nil
local stand: Stand? = nil
-- Leurs places d'origine, notées la première fois : cachés, ils sont déplacés sous la carte (jamais retirés de leur
-- modèle, sinon le streaming ne les ramènerait pas)
local places: { [string]: CFrame } = {}
local HIDDEN = CFrame.new(0, -400, 0)
local prompt: ProximityPrompt? = nil
local yaw, pitch = 0, 0
-- Pas -math.huge : sin(inf) vaut nan, et la tête et les bras perdaient leur place jusqu'au premier mot
local waveAt, talkAt, cheerAt = LONG_AGO, LONG_AGO, LONG_AGO
local twitchAt, twitchSide = 0, 1
local near = false
local marked = false -- un coffre attend
local asked = false -- notifications déjà proposées dans cette partie
local untold = false -- une nouvelle attend la fin de la cinématique
local seen: { Finished: number, Done: number }? = nil -- pour dire ce qui vient d'être fini
local seenFound: number? = nil -- animaux de Noël, ou résolutions tenues, déjà annoncés

local function rootOf(): BasePart?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function ready(): number?
	local state = DataController:Get("Quests")
	return if type(state) == "table" then QuestMath.ready(state) else nil
end

-- Quête de l'event : animaux de Noël trouvés, ou résolutions tenues ; et la récompense à prendre
local function seasonState(): (number, number?)
	if workspace:GetAttribute("Season") == NewYear.Season then
		local save = DataController:Get("NewYear")
		if type(save) ~= "table" then
			return 0, nil
		end
		return NewYearMath.done(save, NewYear.Quests), NewYearMath.claimable(save, NewYear.Quests, NewYear.Steps)
	end
	local season = DataController:Get("Season")
	if workspace:GetAttribute("Season") ~= Gifts.Season or type(season) ~= "table" or season.Id ~= Gifts.Season then
		return 0, nil
	end
	return GiftMath.found(season.Found, Gifts.Animals),
		GiftMath.claimable(season.Found, season.Claimed, Gifts.Animals, #SeasonQuest.Steps)
end

local function refresh()
	if giver then
		local _, reward = seasonState()
		marked = ready() ~= nil or reward ~= nil
	end
	if prompt then
		prompt.Enabled = not ChestController:IsPlaying() and not UIController:IsOpen(MENU)
	end
end

-- Il parle (bulle du menu)
function QuestController:Talk()
	talkAt = os.clock()
end

-- Ouvre un coffre fini : le serveur donne, le coffre tombe devant Kitsu. `button` : tremble si c'est refusé
function QuestController:OpenChest(tier: number, button: GuiObject?)
	local result = Actions.invoke("ClaimQuestChest", tier)
	if not result.ok then
		Actions.refuse(result.reason, button)
		return
	end
	UIController:Close(MENU)
	local at = Vector3.new(spotCfg.X, World.Hub.FloorY, spotCfg.Z)
	local facing = CFrame.lookAt(at, at + Vector3.zAxis) * CFrame.Angles(0, math.rad(spotCfg.Yaw), 0)
	ChestController:Play({
		Look = Quests.Tiers[tier].Id,
		At = facing * CFrame.new(spotCfg.Chest.Side, 0, -spotCfg.Chest.Ahead),
		Gift = result.reward,
		OnOpen = function()
			cheerAt = os.clock()
		end,
	})
	refresh()
	-- Un autre coffre attend : il reprend la parole. Pas après un œuf : le message de l'animal cacherait le menu
	if ready() and not result.reward.egg then
		UIController:Open(MENU)
	end
end

-- Prend la récompense suivante de la quête de Noël : le serveur donne, le Père Noël saute de joie
function QuestController:ClaimSeason(button: GuiObject?)
	local result = Actions.invoke("ClaimSeasonQuest")
	if not result.ok then
		Actions.refuse(result.reason, button)
		return
	end
	local step = SeasonQuest.Steps[result.step]
	cheerAt = os.clock()
	SoundController:Play("unlock_popup")
	local icon, text
	if step.Candy then
		icon, text = "Candy", Strings.get("Chest.Candy", { n = step.Candy })
	elseif step.LuckySlash then
		icon, text = "Clover", Strings.get("Chest.LuckySlash", { n = step.LuckySlash })
	elseif step.Berry then
		icon, text = `Berry{step.Berry}`, Strings.get(`Berry.{step.Berry}`)
	else
		icon, text = `Trail{step.Trail}`, Strings.get(`Trail.{step.Trail}`)
	end
	UIKit.Toast(Strings.get("Season.Taken"), "announce", { Icon = icon, Detail = text })
	refresh()
end

-- L'épée sort du coffre en tournant et monte dans le ciel, au milieu d'un bouquet ; la caméra plonge pour la suivre et son
-- nom s'affiche. Reste là jusqu'à « CONTINUER ». Rend de quoi l'enlever
local function raise(bladeId: string, chest: CFrame): () -> ()
	local cfg = Fireworks.Reveal
	local model = BladeAssets.clone(bladeId, true)
	if not model then
		return function() end
	end
	local _, reach = BladeAssets.span(bladeId)
	local root = Instance.new("Part")
	root.Name = "Reveal"
	root.Size = Vector3.one * 0.1
	root.Transparency = 1
	root.Anchored, root.CanCollide, root.CanQuery, root.CanTouch = true, false, false, false
	root.Parent = model
	model:ScaleTo(cfg.Scale)
	model.Parent = Workspace
	local aura = BladeAura.attach(root, bladeId, (reach or 6) * cfg.Scale)

	local gui = UIKit.screen("SwordReveal", 60)
	local holder = UIKit.frame(gui, "Holder", UDim2.fromScale(1, 1))
	local scale = UIKit.screenScale()
	local big, small = math.floor(cfg.Title.Size * scale), math.floor(cfg.Title.Text * scale)
	local name = UIKit.chunkyLabel({
		Name = "Name",
		Title = true,
		Text = Strings.get(`Blade.{bladeId}`),
		TextSize = big,
		Color = Theme.Colors.Energy,
		Size = UDim2.new(1, 0, 0, big + 10),
		Parent = holder,
	})
	UIKit.center(name, 0.5, cfg.Title.Y)
	local detail = UIKit.chunkyLabel({
		Name = "Detail",
		Text = Strings.get("NewYear.SwordText"),
		TextSize = small,
		Size = UDim2.new(1, 0, 0, small + 8),
		Parent = holder,
	})
	detail.AnchorPoint = Vector2.new(0.5, 0)
	detail.Position = UDim2.new(0.5, 0, cfg.Title.Y, big / 2 + 6)
	holder.Visible = false
	local pop = Instance.new("UIScale")
	pop.Parent = name

	local camera = Workspace.CurrentCamera :: Camera
	local from, fovFrom = camera.CFrame, camera.FieldOfView
	local eye = cfg.Camera.Eye
	local start = os.clock()
	local function pose()
		local t = os.clock() - start
		local u = math.min(t / cfg.Seconds, 1)
		local up = 1 - (1 - u) ^ 3
		local bob = math.sin(t * cfg.BobSpeed) * cfg.Bob * u
		local at = chest * CFrame.new(0, cfg.From + (cfg.To - cfg.From) * up + bob, 0)
		at *= CFrame.Angles(0, math.rad(cfg.Turns * 360 * up + cfg.Spin * t), 0)
		root.CFrame = at
		model:PivotTo(at)
		local v = math.min(t / cfg.Camera.Seconds, 1)
		v = v * v * (3 - 2 * v)
		local place = chest * (eye + Vector3.new(cfg.Camera.Drift * t, 0, 0))
		local goal = CFrame.lookAt(place, chest * Vector3.new(0, cfg.Camera.Look, 0))
		camera.CFrame = from:Lerp(goal, v) * CameraShake.offset()
		camera.FieldOfView = fovFrom + (cfg.Camera.Fov - fovFrom) * v
		camera.Focus = CFrame.new(chest.Position)
		if not holder.Visible and t >= cfg.Title.At then
			holder.Visible = true
			UIKit.pulse(pop, 1.25)
		end
	end
	pose()
	local moving = RunService.RenderStepped:Connect(pose)
	local alive = true
	SoundController:Play("sword_reveal")
	FireworksController.salvo(chest, cfg.Shots, function()
		return alive
	end)
	return function()
		alive = false
		moving:Disconnect()
		if aura then
			aura:Destroy()
		end
		model:Destroy()
		gui:Destroy()
	end
end

-- Prend la récompense suivante des quêtes 2027 : le coffre tombe devant Kitsu ; en sortent les Lucky Slash, un œuf ou
-- l'épée
function QuestController:ClaimNewYear(button: GuiObject?)
	local result = Actions.invoke("ClaimNewYear")
	if not result.ok then
		Actions.refuse(result.reason, button)
		return
	end
	UIController:Close(MENU)
	local at = Vector3.new(spotCfg.X, World.Hub.FloorY, spotCfg.Z)
	local facing = CFrame.lookAt(at, at + Vector3.zAxis) * CFrame.Angles(0, math.rad(spotCfg.Yaw), 0)
	local chest = facing * CFrame.new(spotCfg.Chest.Side, 0, -spotCfg.Chest.Ahead)
	local lower: (() -> ())? = nil
	ChestController:Play({
		Look = NewYear.Steps[result.step].Chest,
		At = chest,
		Gift = result.reward or {},
		EggLook = Boss.EggLook,
		Lifts = result.blade ~= nil,
		OnOpen = function()
			cheerAt = os.clock()
			if result.blade then
				lower = raise(result.blade, chest)
			end
		end,
	})
	if lower then
		lower()
	end
	refresh()
end

----------------------------------------------------------------------------------------------------
-- Gestes

-- Monte, tient, redescend : 0 → 1 → 0
local function envelope(u: number): number
	if u <= 0 or u >= 1 then
		return 0
	end
	return math.min(math.sin(math.min(u / 0.22, 1) * math.pi / 2), math.sin(math.min((1 - u) / 0.22, 1) * math.pi / 2))
end

local function wave(seconds: number, lag: number?): number
	return math.sin((os.clock() / seconds - (lag or 0)) * 2 * math.pi)
end

local function turn(joint: Joint?, x: number, y: number, z: number)
	if joint then
		joint.Motor.C0 = joint.Rest * CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
	end
end

local function animate(dt: number)
	local item = giver
	local camera = Workspace.CurrentCamera
	if not item or not item.Model.Parent or not camera then
		return
	end
	if (camera.CFrame.Position - item.Feet.Position).Magnitude > Config.ShowDistance then
		return
	end
	local now = os.clock()
	local joints = item.Joints

	-- Regard : vers le joueur, ou droit devant. Pendant une scène, vers le coffre
	local wantYaw, wantPitch = 0, 0
	local root = rootOf()
	local head = joints.Head
	if ChestController:IsPlaying() then
		wantPitch = -Config.Look.Pitch
	elseif root and head and (root.Position - item.Feet.Position).Magnitude < Config.LookDistance then
		local eyes = item.Feet * CFrame.new(0, item.Height * 0.75, 0)
		local to = eyes:PointToObjectSpace(root.Position + Vector3.new(0, 1.5, 0))
		if to.Z < 0 then
			local look = Config.Look
			wantYaw = math.clamp(math.deg(math.atan2(-to.X, -to.Z)), -look.Yaw, look.Yaw)
			wantPitch = math.clamp(math.deg(math.atan2(to.Y, math.sqrt(to.X ^ 2 + to.Z ^ 2))), -look.Pitch, look.Pitch)
		end
	end
	local follow = 1 - math.exp(-Config.Look.Speed * dt)
	yaw += (wantYaw - yaw) * follow
	pitch += (wantPitch - pitch) * follow

	local breath = Config.Breath
	local swell = wave(breath.Seconds)
	local talk = envelope((now - talkAt) / Config.Talk.Seconds)
	local beat = math.sin((now - talkAt) * Config.Talk.Frequency * 2 * math.pi)
	local greet = envelope((now - waveAt) / Config.Wave.Seconds)
	local cheerU = (now - cheerAt) / Config.Cheer.Seconds
	local cheer = envelope(cheerU)

	-- Il saute de joie quand un coffre s'ouvre
	local jump = if cheerU > 0 and cheerU < 1 then math.abs(math.sin(cheerU * Config.Cheer.Jumps * math.pi)) else 0
	item.Root.CFrame = item.Feet * CFrame.new(0, jump * Config.Cheer.Height, 0)

	local lean = Config.Look.Lean
	turn(joints.Body, swell * breath.Body, yaw * lean, greet * -3)
	turn(head, pitch + swell * breath.Head + talk * beat * Config.Talk.Nod, yaw * (1 - lean), greet * 5)
	local hand = math.sin((now - waveAt) / Config.Wave.Seconds * Config.Wave.Times * 2 * math.pi)
	turn(
		joints.ArmR,
		talk * (Config.Talk.Arm + beat * 8),
		0,
		greet * (item.Raise.Wave + hand * Config.Wave.Swing) + cheer * item.Raise.Right + (swell + 1) * breath.Arm / 2
	)
	turn(joints.ArmL, talk * (Config.Talk.Arm - beat * 8), 0, -cheer * item.Raise.Left - (swell + 1) * breath.Arm / 2)
	-- Queue : le bout suit avec un peu de retard, plus vite quand il est content
	local tail = Config.Tail
	local joy = 1 + (greet + cheer) * 0.8
	turn(joints.TailA, wave(tail.Seconds) * 3, wave(tail.Seconds) * tail.Base * joy, 0)
	turn(joints.TailB, 0, wave(tail.Seconds, tail.Lag) * tail.Tip * joy, 0)
	-- Oreilles : un petit tressaillement de temps en temps, une à la fois
	local ear = Config.Ear
	if now > twitchAt + ear.Seconds then
		twitchAt = now + ear.Every[1] + math.random() * (ear.Every[2] - ear.Every[1])
		twitchSide = if math.random() < 0.5 then -1 else 1
	end
	local flick = if now >= twitchAt then math.sin((now - twitchAt) / ear.Seconds * 2 * math.pi) * ear.Angle else 0
	turn(joints.EarL, 0, 0, if twitchSide < 0 then flick else 0)
	turn(joints.EarR, 0, 0, if twitchSide > 0 then flick else 0)

	item.Mark.Enabled = marked and not ChestController:IsPlaying() and DataController:SeesQuests()
	local mark = Config.Mark
	item.Mark.StudsOffsetWorldSpace = Vector3.new(0, mark.Gap + jump * 1.5 + wave(mark.BobSeconds) * mark.Bob, 0)
end

-- « ! » rouge dans un rond cerné d'encre, comme les pastilles du HUD
local function markOver(root: BasePart, height: number): BillboardGui
	local cfg = Config.Mark
	local anchor = Instance.new("Attachment")
	anchor.Name = "MarkAnchor"
	anchor.Position = Vector3.new(0, height, 0)
	anchor.Parent = root
	local gui = Instance.new("BillboardGui")
	gui.Name = "ChestMark"
	gui.Size = UDim2.fromScale(cfg.Size, cfg.Size)
	gui.LightInfluence = 0
	gui.MaxDistance = cfg.MaxDistance
	gui.Enabled = false
	gui.Adornee = anchor
	local dot = UIKit.frame(gui, "Dot", UDim2.fromScale(0.86, 0.86), Theme.Colors.Close)
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	UIKit.corner(dot, 999)
	UIKit.stroke(dot, 4, nil, true)
	local text = UIKit.label({ Name = "Mark", Text = "!", Font = Theme.Fonts.Button, Parent = dot })
	text.Size = UDim2.fromScale(0.8, 0.8)
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = UDim2.fromScale(0.5, 0.5)
	gui.Parent = anchor
	return gui
end

-- Ses articulations au repos, son « ! » : c'est lui qui bouge maintenant
local function play(home: Model, actor: Model, height: number, feet: CFrame, guest: { [string]: any }?)
	local root = actor.PrimaryPart
	if not root or giver and giver.Root == root then
		return
	end
	local old = giver
	if old then
		-- Celui qui s'en va reprend sa pose, pour repartir de là à son retour
		for _, joint in old.Joints do
			joint.Motor.C0 = joint.Rest
		end
		old.Mark.Parent = nil
		old.Mark:Destroy()
	end
	local joints: { [string]: Joint } = {}
	for _, item in actor:GetDescendants() do
		if item:IsA("Motor6D") then
			joints[item.Name] = { Motor = item, Rest = item.C0 }
		end
	end
	giver = {
		Model = home,
		Root = root,
		Feet = feet,
		Height = height,
		Joints = joints,
		Mark = markOver(root, height),
		Raise = {
			Wave = guest and guest.Raise or Config.Wave.Raise,
			Right = guest and guest.Raise or Config.Cheer.Raise,
			Left = guest and guest.Free or Config.Cheer.Raise,
		},
	}
end

-- La couleur du nom flottant ; sans couleur, celle de la carte
local function signTint(sign: BasePart, hex: string?)
	local label = sign:FindFirstChildWhichIsA("TextLabel", true)
	if not label then
		return
	end
	local own = label:GetAttribute("OwnColor") or label.TextColor3
	label:SetAttribute("OwnColor", own)
	label.TextColor3 = if hex then Color3.fromHex(hex) else own :: any
end

-- Le panneau de quêtes de l'event, à la place de celui de la carte : `look` le place, `Sign` est la hauteur de son nom
local function house(here: Stand, folder: string, look: { [string]: any })
	if here.House then
		return
	end
	local made = SeasonModels.build(folder, look.Model, look.Height)
	if not made then
		return
	end
	for _, part in made:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
		end
	end
	made:PivotTo(CFrame.new(look.X, World.Hub.FloorY, look.Z) * CFrame.Angles(0, math.rad(look.Yaw), 0))
	made.Parent = here.Model
	here.House = made
	if here.Board then
		here.Board:PivotTo(HIDDEN)
	end
	if here.Sign then
		here.Sign.CFrame = CFrame.new(look.X, World.Hub.FloorY + look.Sign, look.Z)
		signTint(here.Sign, look.SignColor)
	end
end

-- Ce que l'event avait ajouté s'en va
local function strike(here: Stand)
	for _, added in { here.Guest or false, here.House or false } do
		if added then
			(added :: Model):Destroy()
		end
	end
	here.Guest, here.House = nil, nil
end

-- Celui qui remplace Kitsu pendant l'event ; nil : personne, ou son modèle n'est pas encore dans la place
local function invite(here: Stand, folder: string, cfg: { [string]: any }): Model?
	if not here.Guest then
		local made = SeasonModels.build(folder, cfg.Model, cfg.Height)
		local root = made and made.PrimaryPart
		if not made or not root then
			return nil
		end
		root.Anchored = true
		made:PivotTo(here.Feet)
		made.Parent = here.Model
		here.Guest = made
	end
	here.Kitsu:PivotTo(HIDDEN)
	play(here.Model, here.Guest :: Model, cfg.Height, here.Feet, cfg)
	return here.Guest
end

-- Le Père Noël et son chalet pendant son event, le professeur et le panneau des quêtes 2027 au Nouvel An, Kitsu et son
-- panneau le reste de l'année
local function cast()
	local here = stand
	if not here or not here.Model:IsDescendantOf(Workspace) then
		return
	end
	local id = tostring(workspace:GetAttribute("Season"))
	if here.Event ~= id then
		here.Event = id
		strike(here) -- d'un event à l'autre, sans jour entre les deux
	end
	local folder: string?, who, look
	if id == Gifts.Season then
		folder, who, look = Sleigh.Folder, Config.Santa, Config.Santa.House
	elseif id == NewYear.Season then
		folder, who, look = Season.ById[id].Folder, Config.Professor, NewYear.Board
	end
	if folder then
		house(here, folder, look)
	end
	if not folder or not invite(here, folder, who) then
		here.Kitsu:PivotTo(here.Feet)
		play(here.Model, here.Kitsu, spotCfg.Height, here.Feet)
	end
	if not here.House then
		if here.Board then
			here.Board:PivotTo(places.Board)
		end
		if here.Sign then
			here.Sign.CFrame = places.Sign
			signTint(here.Sign, nil)
		end
	end
	refresh()
end

-- La fenêtre de Roblox « Activer les notifications ? », par-dessus le menu. Roblox décide à qui la montrer : 13 ans et
-- plus, pas encore activées, une fois tous les 30 jours au plus. Jamais pendant le tutoriel
local function askNotifications()
	if asked or DataController:InTutorial() then
		return
	end
	asked = true
	local ok, can = pcall(function()
		return ExperienceNotificationService:CanPromptOptInAsync()
	end)
	if not ok then
		asked = false -- le réseau a lâché : on redemandera à la prochaine visite
	elseif can then
		pcall(function()
			ExperienceNotificationService:PromptOptIn()
		end)
	end
end

local function bind(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local body = model:WaitForChild("Spot", 10)
	local kitsu = model:WaitForChild("Kitsu", 10)
	if
		not body
		or not kitsu
		or not kitsu:IsA("Model")
		or not kitsu.PrimaryPart
		or not model:IsDescendantOf(Workspace)
	then
		return
	end
	local sign = model:FindFirstChild("Sign")
	local board = model:FindFirstChild("Board")
	places.Kitsu = places.Kitsu or kitsu.PrimaryPart.CFrame
	if board and board:IsA("Model") then
		places.Board = places.Board or board:GetPivot()
	end
	if sign and sign:IsA("BasePart") then
		places.Sign = places.Sign or sign.CFrame
	end
	local feet = places.Kitsu
	giver = nil
	stand = {
		Model = model,
		Event = "",
		Kitsu = kitsu,
		Feet = feet,
		Board = if board and board:IsA("Model") then board else nil,
		Sign = if sign and sign:IsA("BasePart") then sign else nil,
	}
	play(model, kitsu, spotCfg.Height, feet)
	cast()

	local made = Instance.new("ProximityPrompt")
	made.Name = "TalkPrompt"
	made.Style = Enum.ProximityPromptStyle.Custom -- dessiné par PromptController
	made.ActionText = Strings.get("Prompt.Talk")
	made.HoldDuration = 0
	made.MaxActivationDistance = spotCfg.PromptDistance
	made.RequiresLineOfSight = false
	made.KeyboardKeyCode = Enum.KeyCode.E
	made.Triggered:Connect(function()
		if stand and stand.Guest then
			SoundController:Play(if stand.Event == NewYear.Season then "professor_talk" else "santa_talk")
		end
		UIController:Open(MENU)
		askNotifications()
	end)
	made.Parent = body
	prompt = made
	refresh()
end

----------------------------------------------------------------------------------------------------
-- Ce qui vient d'être fini

-- Une séquence ou le message de prise occupe l'écran
local function occupied(): boolean
	return UIController:IsBusy() or CatchController:IsShowing()
end

local function announce()
	-- Pas pendant une capture : le message dirait la mutation ou la taille avant l'éclosion
	untold = occupied()
	if untold then
		return
	end
	local state = DataController:Get("Quests")
	if type(state) ~= "table" then
		return
	end
	local done = 0
	for _, quest in state.List do
		if QuestMath.isDone(quest) then
			done += 1
		end
	end
	local before = seen
	seen = { Finished = state.Finished, Done = done }
	refresh()
	if not before or DataController:IsBeginner() then
		return
	end
	if state.Finished > before.Finished then
		SoundController:Play("unlock_popup")
		UIKit.Toast(Strings.get("Quests.ChestReady"), "announce", {
			Icon = `Chest{Quests.Tiers[state.Finished].Id}`,
			Detail = Strings.get("Quests.ChestReadyText"),
		})
	elseif state.Finished == before.Finished and done > before.Done then
		UIKit.Toast(Strings.get("Quests.QuestDone"), "success", {
			Icon = `Chest{Quests.Tiers[state.Finished + 1].Id}`,
			Detail = `{done}/{#state.List}`,
		})
	end
end

-- Un nouvel animal de Noël vient d'éclore ou de rejoindre la base : où en est la quête
local function announceFound()
	local count, reward = seasonState()
	refresh()
	if occupied() then
		return -- watchDistance rappellera quand l'écran sera libre
	end
	local before = seenFound
	seenFound = count
	if before and count > before and DataController:SeesQuests() then
		if workspace:GetAttribute("Season") == NewYear.Season then
			SoundController:Play("resolution_kept")
			UIKit.Toast(Strings.get("NewYear.New", { n = count, max = #NewYear.Quests }), "announce", {
				Icon = "ModeThrow",
				Detail = if reward then Strings.get("NewYear.NewText") else nil,
			})
			return
		end
		SoundController:Play("unlock_popup")
		UIKit.Toast(Strings.get("Season.New", { n = count, max = #Gifts.Animals }), "announce", {
			Icon = "WeatherSleigh",
			Detail = if reward then Strings.get("Season.NewText") else nil,
		})
	end
end

-- Saluer en arrivant ; s'éloigner ferme le menu
local function watchDistance()
	local at = Vector3.new(spotCfg.X, 0, spotCfg.Z)
	local calm = 0
	while true do
		task.wait(CHECK_SECONDS)
		calm = if occupied() then 0 else calm + CHECK_SECONDS
		if untold and calm >= CALM_SECONDS then
			announce()
		end
		if calm >= CALM_SECONDS and (seenFound or 0) ~= (seasonState()) then
			announceFound()
		end
		local root = rootOf()
		local distance = if root then (Vector3.new(root.Position.X, 0, root.Position.Z) - at).Magnitude else math.huge
		if UIController:IsOpen(MENU) and distance > spotCfg.LeaveDistance then
			UIController:Close(MENU)
		end
		local close = distance < Config.GreetDistance and not UIController:IsBusy()
		if close and not near and os.clock() - waveAt > Config.GreetAgain then
			waveAt = os.clock()
		end
		near = close
	end
end

-- Son rire résonne dans le ciel de temps en temps, jamais pendant une séquence
local function laughAfar()
	while true do
		local wait = Config.Santa.Laugh
		task.wait(math.random() * (wait[2] - wait[1]) + wait[1])
		if Workspace:GetAttribute("Season") ~= Gifts.Season or DataController:IsBeginner() then
			continue
		end
		while occupied() do
			task.wait(1)
		end
		SoundController:Play("santa_far")
	end
end

function QuestController:Start()
	task.spawn(laughAfar)
	local tag = World.Tags.QuestGiver
	CollectionService:GetInstanceAddedSignal(tag):Connect(bind)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(model: Instance)
		if stand and stand.Model == model then
			strike(stand)
			giver, stand, prompt = nil, nil, nil
		end
	end)
	for _, model in CollectionService:GetTagged(tag) do
		task.spawn(bind, model)
	end
	UIController.Opened:Connect(refresh)
	UIController.Closed:Connect(refresh)
	workspace:GetAttributeChangedSignal("Season"):Connect(function()
		cast()
		seenFound = (seasonState()) -- l'event s'allume : rien de neuf à annoncer
	end)
	local function first()
		announce()
		announceFound()
	end
	DataController.Loaded:Connect(first)
	if DataController:IsLoaded() then
		first()
	end
	DataController.Changed:Connect(function(key: string)
		if key == "Quests" then
			announce()
		elseif key == "Season" or key == "NewYear" then
			announceFound()
		end
	end)
	RunService.RenderStepped:Connect(animate)
	watchDistance()
end

return QuestController
