--!strict
-- Animal en main (doc 02 §10) : le joueur le porte au-dessus de sa tête, bras levés, à sa vraie taille. Le serveur
-- publie l'animal dans l'attribut « Carried » de chaque joueur (PlotService) ; chaque client le dessine chez lui,
-- pour tout le monde. Réglages : Config/Plot.Hold. La pose se choisit dans PlaceController.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local PlotConfig = require(ReplicatedStorage.Config.Plot)
local Theme = require(ReplicatedStorage.Config.Theme)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local Rig = require(ReplicatedStorage.Shared.Rig)
local Signal = require(ReplicatedStorage.Shared.Signal)
local HeldBladeController = require(script.Parent.HeldBladeController)
local SeeThrough = require(script.Parent.SeeThrough)
local SmallAnimals = require(script.Parent.SmallAnimals)
local Fx = require(script.Parent.ThrowController.Fx)
local MutationShine =
	require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("MutationShine"))

export type Entry = { Uid: string, Id: string, Mutation: string, Size: string, Candy: boolean }
type View = {
	Entry: Entry,
	Model: Model,
	Root: BasePart,
	Rig: AnimalRig.Rig?,
	Reach: number, -- demi-longueur, à sa vraie taille
	Height: number,
	Scale: number, -- 1 = sa vraie taille (réglage « Petits animaux »)
	GrownAt: number, -- fin de son apparition
	Lift: number?, -- hauteur de ses pattes, depuis la racine du perso
	Lean: number,
	Feet: Vector3,
	Facing: Vector3,
}
type Arms = { Character: Model, Joints: { { Joint: Rig.Joint, Pose: CFrame } }, Blend: number, Up: boolean }
type Seen = { Position: Vector3, Facing: Vector3, At: number }

-- Articulation → membre qui la porte
local LIMBS = {
	RightShoulder = "RightUpperArm",
	RightElbow = "RightLowerArm",
	RightWrist = "RightHand",
	LeftShoulder = "LeftUpperArm",
	LeftElbow = "LeftLowerArm",
	LeftWrist = "LeftHand",
}
local LEFT_SECONDS = 3 -- un animal posé part des mains où il était, s'il vient de les quitter
local BURST_COUNT = 8

local HoldController = {}

HoldController.Changed = Signal.new() -- () : l'animal en main du joueur local a changé

local localPlayer = Players.LocalPlayer
local cfg = PlotConfig.Hold
local folder: Folder
local views: { [Player]: View } = {}
local arms: { [Player]: Arms } = {}
local left: { [string]: Seen } = {}
local letGo: string? = nil -- animal posé par le joueur local, en attendant que le serveur vide sa main

local function parse(text: any): Entry?
	if type(text) ~= "string" then
		return nil
	end
	local uid, id, mutation, size, more = string.match(text, "^([^:]+):([^:]+):([^:]+):([^:]+)(.*)$")
	if uid and id and mutation and size and Animals.ById[id] then
		return { Uid = uid, Id = id, Mutation = mutation, Size = size, Candy = more == ":Candy" }
	end
	return nil
end

-- Ce que ce joueur a en main. Pour soi, sans l'animal qu'on vient de poser
local function carriedBy(player: Player): Entry?
	local entry = parse(player:GetAttribute("Carried"))
	return if entry and player == localPlayer and entry.Uid == letGo then nil else entry
end

local function rootOf(character: Model?): BasePart?
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Le perso est-il montré sur cet écran ? (séquence en cours chez soi, joueurs cachés pendant un lancer)
local function isShown(player: Player, character: Model): boolean
	local camera = Workspace.CurrentCamera
	if player == localPlayer and camera and camera.CameraType == Enum.CameraType.Scriptable then
		return false
	end
	local torso = character:FindFirstChild("UpperTorso")
	return not (torso and torso:IsA("BasePart") and torso.LocalTransparencyModifier >= 1)
end

----------------------------------------------------------------------------------------------------
-- Bras levés, par-dessus l'animation en cours

local function armsOf(player: Player, character: Model): Arms
	local current = arms[player]
	if current and current.Character == character then
		return current
	end
	local joints = {}
	for name, limb in LIMBS do
		local joint = Rig.joint(character, limb, name)
		if joint then
			local a = cfg.Arms[name]
			local pose = CFrame.Angles(math.rad(a[1]), math.rad(a[2]), math.rad(a[3]))
			table.insert(joints, { Joint = joint, Pose = pose })
		end
	end
	local made: Arms = { Character = character, Joints = joints, Blend = 0, Up = false }
	arms[player] = made
	return made
end

local function poseArms(dt: number)
	for player, state in arms do
		if state.Character.Parent == nil then
			arms[player] = nil
			continue
		end
		local step = dt / cfg.RaiseSeconds
		state.Blend = math.clamp(state.Blend + (if state.Up then step else -step), 0, 1)
		local eased = state.Blend * state.Blend * (3 - 2 * state.Blend)
		for _, item in state.Joints do
			item.Joint.Transform = if eased > 0 then item.Joint.Transform:Lerp(item.Pose, eased) else CFrame.identity
		end
		if state.Blend == 0 and not state.Up then
			arms[player] = nil
		end
	end
end

----------------------------------------------------------------------------------------------------
-- L'animal

local function drop(player: Player)
	local view = views[player]
	if not view then
		return
	end
	views[player] = nil
	left[`{player.UserId}:{view.Entry.Uid}`] = { Position = view.Feet, Facing = view.Facing, At = os.clock() }
	view.Model:Destroy()
	local state = arms[player]
	if state then
		state.Up = false
	end
	HeldBladeController:SetHandsFull(player, false)
end

local function take(player: Player, entry: Entry)
	local root = rootOf(player.Character)
	local at = if root then root.CFrame else CFrame.identity
	local model = ProvisionalAnimal.build("Held", entry.Id, entry.Mutation, entry.Size, at, "Caught", entry.Candy)
	local modelRoot = model.PrimaryPart
	if not modelRoot then
		model:Destroy()
		return
	end
	local height = ProvisionalAnimal.height(entry.Id, entry.Size, "Caught")
	local scale = SmallAnimals.scale(height)
	MutationShine.attach(model, entry.Mutation, height, entry.Candy)
	views[player] = {
		Entry = entry,
		Model = model,
		Root = modelRoot,
		Rig = AnimalRig.animate(model, entry.Id, math.random()),
		Reach = model:GetExtentsSize().Z / 2,
		Height = height,
		Scale = scale,
		GrownAt = os.clock() + cfg.AppearSeconds + 0.1,
		Lift = nil,
		Lean = 0,
		Feet = at.Position,
		Facing = at.LookVector,
	}
	HeldBladeController:SetHandsFull(player, true)
	Fx.pop(model, cfg.AppearSeconds, true, scale)
	if player == localPlayer and root then
		local rarity = Color3.fromHex(Theme.Rarity[Animals.ById[entry.Id].Rarity])
		Fx.burst(root.Position + Vector3.new(0, 4, 0), rarity, BURST_COUNT, 0.3)
	end
end

local function refresh(player: Player)
	local entry = carriedBy(player)
	local view = views[player]
	-- Le même animal, mais devenu sucre d'orge : à redessiner aussi
	local changed = view and entry and view.Entry.Candy ~= entry.Candy
	if changed or (view and view.Entry.Uid) ~= (entry and entry.Uid) then
		drop(player)
		if entry then
			take(player, entry)
		end
	end
	if player == localPlayer then
		HoldController.Changed:Fire()
	end
end

-- Hauteur des paumes levées au-dessus de la racine du perso
local function palms(character: Model, root: BasePart): number?
	local right, other = character:FindFirstChild("RightHand"), character:FindFirstChild("LeftHand")
	if not (right and right:IsA("BasePart") and other and other:IsA("BasePart")) then
		return nil
	end
	local a, b = root.CFrame:PointToObjectSpace(right.Position), root.CFrame:PointToObjectSpace(other.Position)
	return (a.Y + b.Y) / 2 + right.Size.Y / 2
end

-- Une image de l'animal porté : sur les paumes, il suit le perso et ballotte quand il court
local function carry(player: Player, view: View, dt: number)
	local character = player.Character
	local root = rootOf(character)
	if not character or not root or not isShown(player, character) then
		view.Model.Parent = nil
		local state = arms[player]
		if state then
			state.Up = false
		end
		return
	end
	view.Model.Parent = folder
	armsOf(player, character).Up = true
	if os.clock() > view.GrownAt then
		view.Scale = SmallAnimals.step(view.Model, view.Scale, view.Height, dt)
	end

	local sway = cfg.Sway
	local ease = math.min(dt * sway.Ease, 1)
	local top = root.Size.Y / 2 + 2.5 -- sans mains (R6) : au-dessus de la tête
	local wanted = palms(character, root) or top
	-- Les bras se lèvent encore : il attend déjà en haut
	local lift = math.max(view.Lift or top, top - 1)
	lift += (math.max(wanted, top - 1) - lift) * ease
	view.Lift = lift

	local velocity = root.AssemblyLinearVelocity
	local speed = math.min(Vector3.new(velocity.X, 0, velocity.Z).Magnitude / 16, 1)
	view.Lean += (speed - view.Lean) * ease
	local roll = math.sin(os.clock() * sway.Speed) * sway.Degrees * view.Lean
	local frame = root.CFrame * CFrame.new(0, lift + cfg.PalmGap, 0)
	view.Root.CFrame = frame * CFrame.Angles(math.rad(sway.Lean * view.Lean), 0, math.rad(roll))
	view.Feet, view.Facing = frame.Position, frame.LookVector
	if view.Rig then
		view.Rig:Step(dt, 0)
	end
	SeeThrough.above(view.Model, frame.Position, view.Reach * view.Scale, view.Height * view.Scale, dt)
end

----------------------------------------------------------------------------------------------------

-- L'animal que le joueur local a en main
function HoldController:Mine(): Entry?
	return carriedBy(localPlayer)
end

-- Le joueur local pose cet animal : il quitte ses mains sans attendre le serveur
function HoldController:LetGo(uid: string)
	letGo = uid
	refresh(localPlayer)
end

-- Le serveur a refusé la pose : l'animal revient dans ses mains
function HoldController:TakeBack()
	letGo = nil
	refresh(localPlayer)
end

-- Hauteur de l'animal affiché dans ses propres mains (0 sans animal)
function HoldController:MyHeight(): number
	local view = views[localPlayer]
	return if view then view.Height * view.Scale else 0
end

-- Où était, et où regardait, cet animal dans les mains de ce joueur au moment d'être posé (nil s'il ne le portait pas)
function HoldController:LastSeen(userId: number, uid: string): (Vector3?, Vector3?)
	local player = Players:GetPlayerByUserId(userId)
	local view = player and views[player]
	if view and view.Entry.Uid == uid then
		return view.Feet, view.Facing
	end
	local key = `{userId}:{uid}`
	local spot = left[key]
	left[key] = nil
	if spot and os.clock() - spot.At < LEFT_SECONDS then
		return spot.Position, spot.Facing
	end
	return nil, nil
end

function HoldController:Init()
	folder = Instance.new("Folder")
	folder.Name = "HeldAnimals"
	folder.Parent = Workspace
end

function HoldController:Start()
	if not game:IsLoaded() then
		game.Loaded:Wait() -- les modèles des animaux doivent être arrivés
	end
	local function watch(player: Player)
		player:GetAttributeChangedSignal("Carried"):Connect(function()
			if player == localPlayer then
				local entry = parse(player:GetAttribute("Carried"))
				if not entry or entry.Uid ~= letGo then
					letGo = nil -- le serveur a vidé sa main, ou y a mis un autre animal
				end
			end
			refresh(player)
		end)
		refresh(player)
	end
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(player: Player)
		drop(player)
		arms[player] = nil
	end)

	RunService.Stepped:Connect(function(_, dt: number)
		poseArms(dt)
	end)
	RunService.RenderStepped:Connect(function(dt: number)
		for player, view in views do
			carry(player, view, dt)
		end
	end)
end

return HoldController
