--!strict
-- Traînée de personnage gagnée dans l'Index (doc 07 §3 ter, réglages : Config/TrailLooks). Le serveur publie la traînée
-- portée dans l'attribut « Trail » de chaque joueur (TrailService) ; chaque client la dessine derrière tout le monde :
-- des objets du biome, semés en courant. Chez soi, plus rien ne sort quand une séquence prend la caméra.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local TrailLooks = require(ReplicatedStorage.Config.TrailLooks)

local ROOT_WAIT_SECONDS = 10

type Worn = {
	Character: Model,
	Id: string,
	Root: BasePart,
	Items: ParticleEmitter,
	Last: Vector3,
	Pace: number, -- vitesse lissée
}

local TrailController = {}

local localPlayer = Players.LocalPlayer
local worns: { [Player]: Worn } = {}
local away: { [Player]: boolean } = {} -- cachés sur cet écran (SetShown)

local function range(pair: { number }): NumberRange
	return NumberRange.new(pair[1], pair[2])
end

local function clear(player: Player)
	local worn = worns[player]
	if not worn then
		return
	end
	worns[player] = nil
	worn.Items:Destroy()
end

local function items(root: BasePart, look: TrailLooks.Look): ParticleEmitter
	local cfg = TrailLooks.Items
	local spread = cfg.Size * cfg.SizeSpread
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "TrailItems"
	emitter.Texture = look.Items
	emitter.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
	emitter.FlipbookMode = Enum.ParticleFlipbookMode.Loop
	emitter.FlipbookFramerate = NumberRange.new(0) -- chaque particule garde l'objet tiré au départ
	emitter.FlipbookStartRandom = true
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.12, cfg.Size * 1.15, spread),
		NumberSequenceKeypoint.new(0.22, cfg.Size, spread),
		NumberSequenceKeypoint.new(0.75, cfg.Size, spread),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Lifetime = range(cfg.Seconds)
	emitter.Rotation = NumberRange.new(-cfg.Tilt, cfg.Tilt)
	emitter.RotSpeed = NumberRange.new(-cfg.Spin, cfg.Spin)
	emitter.Speed = range(cfg.Out)
	emitter.SpreadAngle = Vector2.new(cfg.Spread, cfg.Spread)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Acceleration = Vector3.new(0, cfg.Drops[look.Drop], 0)
	emitter.LightInfluence = 0
	emitter.LightEmission = 0
	emitter.Rate = 0
	emitter.Parent = root
	return emitter
end

local function refresh(player: Player)
	local character = player.Character
	local id = tostring(player:GetAttribute("Trail"))
	local look = TrailLooks.ById[id]
	local worn = worns[player]
	if worn and worn.Character == character and worn.Id == id then
		return
	end
	clear(player)
	if not character or not look then
		return
	end
	local root = character:WaitForChild("HumanoidRootPart", ROOT_WAIT_SECONDS)
	-- Pendant l'attente, le perso ou la traînée ont pu changer, ou un autre appel la poser
	if not root or not root:IsA("BasePart") or player.Character ~= character or worns[player] then
		return
	end
	if player:GetAttribute("Trail") ~= id then
		return
	end
	worns[player] = {
		Character = character,
		Id = id,
		Root = root,
		Items = items(root, look),
		Last = root.Position,
		Pace = 0,
	}
end

local function step(dt: number)
	local camera = Workspace.CurrentCamera
	for player, worn in worns do
		local here = worn.Root.Position
		local moved = here - worn.Last
		worn.Last = here
		local free = not away[player]
			and camera ~= nil
			and (
				if player == localPlayer
					then camera.CameraType == Enum.CameraType.Custom
					else (camera.CFrame.Position - here).Magnitude < TrailLooks.Far
			)
		if not free or moved.Magnitude > TrailLooks.Jump then
			worn.Items.Rate, worn.Pace = 0, 0
			continue
		end
		local speed = if dt > 0 then Vector3.new(moved.X, 0, moved.Z).Magnitude / dt else 0
		worn.Pace += (speed - worn.Pace) * math.min(1, dt * 10)
		local low, high = TrailLooks.Speed[1], TrailLooks.Speed[2]
		worn.Items.Rate = TrailLooks.Items.Rate * math.clamp((worn.Pace - low) / (high - low), 0, 1)
	end
end

local function watch(player: Player)
	player:GetAttributeChangedSignal("Trail"):Connect(function()
		refresh(player)
	end)
	player.CharacterAdded:Connect(function()
		refresh(player)
	end)
	player.CharacterRemoving:Connect(function()
		clear(player)
	end)
	task.spawn(refresh, player)
end

-- Montre ou cache la traînée d'un joueur sur cet écran (il est caché lui aussi : LaunchController/Crowd)
function TrailController:SetShown(player: Player, shown: boolean)
	away[player] = if shown then nil else true
end

function TrailController:Start()
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(player: Player)
		clear(player)
		away[player] = nil
	end)
	RunService.PreRender:Connect(step)
end

return TrailController
