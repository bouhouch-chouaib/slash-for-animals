--!strict
-- Lame équipée, tenue en main tout le temps dans le hub et sur les plots, avec son aura (doc 07
-- §3 bis) : on montre sa lame aux autres joueurs. Le serveur publie la lame équipée dans l'attribut
-- « Blade » de chaque joueur (BladeService) ; chaque client la dessine dans la main de tout le monde.
-- Chez soi, elle disparaît quand une séquence prend la caméra (entraînement, lancer, saut, capture) :
-- ces séquences mettent leur propre lame en main (TrainingController/Blade). Le décollage Sniper, lui, la
-- garde (Hold) et s'en sert dans ses poses et ses effets (Grip).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Blades = require(ReplicatedStorage.Config.Blades)
local Choreo = require(ReplicatedStorage.Config.Choreo)
local FireworksConfig = require(ReplicatedStorage.Config.Fireworks)
local BladeAssets = require(ReplicatedStorage.Shared.BladeAssets)
local BladeAura = require(ReplicatedStorage.Shared.BladeAura)
local Fireworks = require(script.Parent.Fireworks)
local SoundController = require(script.Parent.SoundController)

local HAND_WAIT_SECONDS = 10

type Piece =
	{ Model: Model, Root: BasePart, Offset: CFrame, Tip: number?, Parts: { BasePart }, Aura: BladeAura.Handle? }
type Held = { Character: Model, BladeId: string, Pieces: { Piece } }

-- Lame tenue, vue par une séquence. Offset : la prise dans la main (lame le long de +Y) ; Tip : la pointe
-- (studs depuis la main)
export type Grip = { BladeId: string, Root: BasePart, Offset: CFrame, Tip: number, Dual: boolean }

local HeldBladeController = {}

local localPlayer = Players.LocalPlayer
local folder: Folder
local helds: { [Player]: Held } = {}
local kept = false -- la sienne reste visible malgré la caméra prise (Hold)
local aiming = false -- il choisit sa proie en 1re personne (SetAiming)
local away: { [Player]: boolean } = {} -- cachés sur cet écran (SetShown)
local full: { [Player]: boolean } = {} -- mains prises par un animal (SetHandsFull)

local function clear(player: Player)
	local held = helds[player]
	if not held then
		return
	end
	helds[player] = nil
	for _, piece in held.Pieces do
		if piece.Aura then
			piece.Aura:Destroy()
		end
		piece.Model:Destroy()
	end
end

-- Pose le modèle `modelId` dans la main : il sort du poing vers l'avant, pointe relevée
local function hold(hand: BasePart, modelId: string, category: string): Piece?
	local model = BladeAssets.clone(modelId, false)
	if not model then
		return nil
	end
	local cfg = Choreo.Held
	local grip = hand:FindFirstChild(if hand.Name == "LeftHand" then "LeftGripAttachment" else "RightGripAttachment")
	-- Catégorie qui a son port (Choreo.Carry) : prise de l'entraînement, l'animation pose la lame ;
	-- une lame plus courte que celle de l'animation a la pointe un peu tournée vers le dos de la lame
	local carry = Choreo.Carry.Sets[category]
	local tilt = if carry then 0 else cfg.Tilt[category] or cfg.Tilt.Default
	local turn = 0
	local _, reach = BladeAssets.span(modelId)
	if carry and carry.Short and reach then
		turn = math.max(0, carry.Short.Length - reach) * carry.Short.PerStud
	end
	-- Prise inversée : la lame retournée dans le poing (côté petit doigt), comme à l'entraînement
	local flip = if carry and carry.Reverse then 180 else 0
	local offset = (if grip and grip:IsA("Attachment") then CFrame.new(grip.Position) else CFrame.identity)
		* CFrame.Angles(math.rad(tilt - 90 + flip), 0, 0)
		* CFrame.Angles(math.rad(turn), 0, 0)

	-- Racine invisible posée au pivot de la lame : tout y est soudé
	local root = Instance.new("Part")
	root.Name = "Grip"
	root.Size = Vector3.new(0.1, 0.1, 0.1)
	root.Transparency = 1
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Massless = true
	root.CFrame = hand.CFrame * offset
	model:PivotTo(root.CFrame)
	local parts: { BasePart } = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = part
			weld.Parent = part
			table.insert(parts, part)
		end
	end
	root.Parent = model
	local weld = Instance.new("Weld")
	weld.Name = "HeldGrip"
	weld.Part0 = hand
	weld.Part1 = root
	weld.C0 = offset
	weld.Parent = root
	model.Parent = folder

	local _, tip = BladeAssets.span(modelId)
	return {
		Model = model,
		Root = root,
		Offset = offset,
		Tip = tip,
		Parts = parts,
		Aura = if tip then BladeAura.attach(root, modelId, tip) else nil,
	}
end

-- Chez soi : cachée tant que la caméra est prise par une séquence
local function refreshVisible(player: Player)
	local held = helds[player]
	if not held then
		return
	end
	local camera = Workspace.CurrentCamera
	local free = player ~= localPlayer or kept or not camera or camera.CameraType == Enum.CameraType.Custom
	local shown = free and not away[player] and not full[player] and not (aiming and player == localPlayer)
	for _, piece in held.Pieces do
		for _, part in piece.Parts do
			part.LocalTransparencyModifier = if shown then 0 else 1
		end
		if piece.Aura then
			piece.Aura:SetVisible(shown, true)
		end
	end
end

local function refresh(player: Player)
	local character = player.Character
	local blade = Blades.ById[tostring(player:GetAttribute("Blade"))]
	local held = helds[player]
	if held and held.Character == character and blade and held.BladeId == blade.Id then
		return
	end
	clear(player)
	if not character or not blade then
		return
	end
	local right = character:WaitForChild("RightHand", HAND_WAIT_SECONDS)
	-- Pendant l'attente, le perso ou la lame ont pu changer, ou un autre appel la poser
	if not right or not right:IsA("BasePart") or player.Character ~= character or helds[player] then
		return
	end
	if player:GetAttribute("Blade") ~= blade.Id then
		return
	end
	local pieces: { Piece } = {}
	local main = hold(right, blade.Id, blade.Category)
	if main then
		table.insert(pieces, main)
	end
	local left = character:FindFirstChild("LeftHand")
	if blade.Category == "Dual" and left and left:IsA("BasePart") then
		local second = hold(left, BladeAssets.leftId(blade.Id), blade.Category)
		if second then
			table.insert(pieces, second)
		end
	end
	helds[player] = { Character = character, BladeId = blade.Id, Pieces = pieces }
	if player == localPlayer or away[player] or full[player] then -- une lame posée pendant la visée reste cachée
		refreshVisible(player)
	end
end

local function watch(player: Player)
	player:GetAttributeChangedSignal("Blade"):Connect(function()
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

-- Montre ou cache la lame d'un joueur sur cet écran (il est caché lui aussi : LaunchController/Crowd)
function HeldBladeController:SetShown(player: Player, shown: boolean)
	local hide = if shown then nil else true
	if away[player] ~= hide then
		away[player] = hide
		refreshVisible(player)
	end
end

-- Le joueur porte un animal à bout de bras : sa lame est rangée (HoldController)
function HeldBladeController:SetHandsFull(player: Player, on: boolean)
	local value = if on then true else nil
	if full[player] ~= value then
		full[player] = value
		refreshVisible(player)
	end
end

-- Garde sa propre lame visible pendant une séquence qui s'en sert
function HeldBladeController:Hold(on: boolean)
	if kept ~= on then
		kept = on
		refreshVisible(localPlayer)
	end
end

-- Visée Sniper : sa propre lame n'est jamais à l'écran, quoi qu'il arrive à la caméra
function HeldBladeController:SetAiming(on: boolean)
	if aiming ~= on then
		aiming = on
		refreshVisible(localPlayer)
	end
end

-- La lame que tient ce perso ; nil s'il n'en a pas
function HeldBladeController:Grip(character: Model): Grip?
	local player = Players:GetPlayerFromCharacter(character)
	local held = player and helds[player]
	local main = held and held.Pieces[1]
	if not held or held.Character ~= character or not main then
		return nil
	end
	return {
		BladeId = held.BladeId,
		Root = main.Root,
		Offset = main.Offset,
		Tip = main.Tip or 3,
		Dual = #held.Pieces > 1,
	}
end

-- L'épée Bouquet Final : de temps en temps, un tout petit feu d'artifice part de sa pointe (Config/Fireworks.Held)
local function crackle()
	local random = Random.new()
	local function between(range: { number }): number
		return random:NextNumber(range[1], range[2])
	end
	local nextAt: { [Player]: number } = {}
	while true do
		task.wait(0.25)
		local camera = Workspace.CurrentCamera
		for player in nextAt do
			if not helds[player] then
				nextAt[player] = nil
			end
		end
		for player, held in helds do
			local cfg = FireworksConfig.Held[held.BladeId]
			local piece = held.Pieces[1]
			if not cfg or not piece or not piece.Tip or not camera then
				continue
			end
			local now = os.clock()
			local due = nextAt[player] or 0
			if now < due then
				continue
			end
			nextAt[player] = now + between(cfg.Every)
			local part = piece.Parts[1]
			local tip = (piece.Root.CFrame * CFrame.new(0, piece.Tip, 0)).Position
			local seen = part and part.LocalTransparencyModifier < 1
			if due > 0 and seen and (camera.CFrame.Position - tip).Magnitude < cfg.Range then
				local to = tip
					+ Vector3.new(
						random:NextNumber(-1, 1) * cfg.Side,
						between(cfg.Up),
						random:NextNumber(-1, 1) * cfg.Side
					)
				Fireworks.rocket(tip, to, Fireworks.anyKind(), between(cfg.Scale), true, cfg.Rise)
				SoundController:Play("sword_pop", piece.Root)
			end
		end
	end
end

function HeldBladeController:Start()
	task.spawn(crackle)
	local function refreshMine()
		refreshVisible(localPlayer)
	end
	local made = Instance.new("Folder")
	made.Name = "HeldBlades"
	made.Parent = Workspace
	folder = made

	local connection: RBXScriptConnection? = nil
	local function watchCamera()
		if connection then
			connection:Disconnect()
		end
		local camera = Workspace.CurrentCamera
		if camera then
			connection = camera:GetPropertyChangedSignal("CameraType"):Connect(refreshMine)
		end
		refreshMine()
	end
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
	watchCamera()

	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(player: Player)
		clear(player)
		away[player] = nil
		full[player] = nil
	end)
end

return HeldBladeController
