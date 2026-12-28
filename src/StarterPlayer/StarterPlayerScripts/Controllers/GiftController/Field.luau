--!strict
-- Les cadeaux de Noël dans le monde, chez ce joueur (Config/Gifts) : ceux du lobby descendent sur la pelouse et
-- sautillent, ceux du couloir pendent sous leur parachute. Leurs places viennent de Shared/GiftMath, comme sur le
-- serveur. Module à part de GiftController : la visée du Sniper (SniperController/Prey) s'en sert aussi.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Focus = require(ReplicatedStorage.Config.SniperFocus)
local Gifts = require(ReplicatedStorage.Config.Gifts)
local Sleigh = require(ReplicatedStorage.Config.Sleigh)
local World = require(ReplicatedStorage.Config.World)
local Zones = require(ReplicatedStorage.Config.Zones)
local GiftMath = require(ReplicatedStorage.Shared.GiftMath)
local SeasonModels = require(ReplicatedStorage.Shared.SeasonModels)
local Signal = require(ReplicatedStorage.Shared.Signal)
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)
local AmbientController = require(script.Parent.Parent.AmbientController)
local Fx = require(script.Parent.Parent.ThrowController.Fx)
local Parcels = require(script.Parent.Parent.SleighController.Parcels)

export type Floating = {
	Key: string,
	Gift: GiftMath.Gift,
	Kind: Gifts.Kind,
	Model: Model, -- paquet et parachute ; repère au bas du paquet, échelle 1
	Height: number, -- du paquet seul : c'est lui qu'on vise, pas les ficelles
	Chute: { BasePart }, -- pièces du parachute
}
type Ground =
	{ Gift: GiftMath.Gift, Kind: Gifts.Kind, Parcel: Parcels.Parcel, Spot: BasePart, Beam: Beam, Down: boolean }

local Field = {}

-- (prize) : un cadeau du Sniper ou du Lancer, à ouvrir une fois rentré (GiftController)
Field.Caught = Signal.new()
-- (gift) : un cadeau du lobby vient de toucher le sol
Field.Landed = Signal.new()

local folder: Folder? = nil
local floating: { Floating } = {}
local ground: { Ground } = {}

local function build(gift: GiftMath.Gift, parent: Instance): Floating?
	local kind = Gifts.ById[gift.Kind]
	local parcel = SeasonModels.build(Sleigh.Folder, gift.Kind, kind.Size)
	local cloth = SeasonModels.build(Sleigh.Folder, "GiftChute", kind.Size * Sleigh.Chute.Height)
	if not parcel or not cloth then
		return nil -- modèles pas encore là
	end
	parcel:PivotTo(CFrame.identity)
	cloth:PivotTo(CFrame.new(0, kind.Size * Sleigh.Chute.Up, 0))
	-- Un seul modèle, à l'échelle 1 : la visée le grossit comme un animal
	local whole = Instance.new("Model")
	whole.Name = gift.Kind
	local root = parcel.PrimaryPart
	local chute: { BasePart } = {}
	for _, part in cloth:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(chute, part)
			part.CastShadow = false
		end
	end
	for _, from in { parcel, cloth } do
		for _, item in from:GetChildren() do
			item.Parent = whole
		end
		from:Destroy()
	end
	whole.PrimaryPart = root
	whole.Parent = parent
	return {
		Key = gift.Key,
		Gift = gift,
		Kind = kind,
		Model = whole,
		Height = kind.Size,
		Chute = chute,
	}
end

-- Colonne de lumière : on voit de loin où il est tombé
local function pillar(gift: GiftMath.Gift, kind: Gifts.Kind, parent: Instance): (BasePart, Beam)
	local cfg = Gifts.Lobby.Beam
	local spot = Instance.new("Part")
	spot.Name = "GiftSpot"
	spot.Size = Vector3.one * 0.2
	spot.Position = Vector3.new(gift.X, gift.Y, gift.Z)
	spot.Transparency = 1
	spot.Anchored = true
	spot.CanCollide = false
	spot.CanQuery = false
	spot.CanTouch = false
	local low = Instance.new("Attachment")
	low.Parent = spot
	local high = Instance.new("Attachment")
	high.Position = Vector3.new(0, cfg.Height, 0)
	high.Parent = spot
	local beam = Instance.new("Beam")
	beam.Attachment0 = low
	beam.Attachment1 = high
	beam.Texture = Focus.Textures.Pillar
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureSpeed = 0
	beam.Color = ColorSequence.new(Color3.fromHex(kind.Color))
	beam.Transparency = NumberSequence.new(cfg.Transparency, 1)
	beam.Width0 = cfg.Width
	beam.Width1 = cfg.Width
	beam.FaceCamera = true
	beam.LightEmission = 0.6
	beam.LightInfluence = 0
	beam.Parent = spot
	spot.Parent = parent
	return spot, beam
end

-- Pose ceux d'un passage. `zones` : biomes où ce joueur peut aller ; `taken` : ceux qu'il a déjà pris
function Field.open(startsAt: number, zones: number, taken: { string })
	Field.clear(false)
	local into = Instance.new("Folder")
	into.Name = "Gifts"
	into.Parent = Workspace
	folder = into
	local list = GiftMath.layout(startsAt, Gifts, Zones.lastPlayableIndex(), function(zone: number)
		return WorldLayout.zoneSpan(zone, Zones.Layout)
	end, World.Hub.FloorY)
	for _, gift in list do
		if gift.Zone > zones or table.find(taken, gift.Key) then
			continue
		end
		if gift.Zone == 0 then
			local kind = Gifts.ById[gift.Kind]
			local parcel = Parcels.new(gift.Kind, kind.Size, into)
			if parcel then
				local spot, beam = pillar(gift, kind, into)
				table.insert(ground, {
					Gift = gift,
					Kind = kind,
					Parcel = parcel,
					Spot = spot,
					Beam = beam,
					Down = false,
				})
			end
		else
			local item = build(gift, into)
			if item then
				item.Model:PivotTo(CFrame.new(0, -500, 0))
				table.insert(floating, item)
			end
		end
	end
end

local function poof(at: Vector3, color: string)
	Fx.burst(at, Color3.fromHex(color), Gifts.Poof.Count, Gifts.Poof.Size)
end

-- Fin du passage : ceux qui restent disparaissent (`burst` : dans un petit nuage, au lobby)
function Field.clear(burst: boolean)
	for _, item in ground do
		if burst and item.Down then
			poof(item.Spot.Position + Vector3.new(0, item.Kind.Size / 2, 0), item.Kind.Bits[1])
		end
		item.Parcel:Destroy()
	end
	table.clear(ground)
	table.clear(floating)
	if folder then
		folder:Destroy()
		folder = nil
	end
end

function Field.count(): number
	return #ground + #floating
end

-- Un cadeau posé dans le lobby à portée de main
function Field.touched(at: Vector3): GiftMath.Gift?
	for _, item in ground do
		local away = item.Spot.Position - at
		if item.Down and Vector3.new(away.X, 0, away.Z).Magnitude <= Gifts.Lobby.Near and math.abs(away.Y) < 14 then
			return item.Gift
		end
	end
	return nil
end

-- Le joueur vient de toucher ce cadeau du lobby : des éclats de papier, en attendant qu'il s'ouvre
function Field.poke(key: string)
	for _, item in ground do
		if item.Gift.Key == key then
			poof(item.Spot.Position + Vector3.new(0, item.Kind.Size / 2, 0), item.Kind.Bits[1])
		end
	end
end

-- Un cadeau du lobby est pris : il quitte le monde. Rend sa place
function Field.pick(key: string): Vector3?
	for index, item in ground do
		if item.Gift.Key == key then
			local at = item.Spot.Position
			item.Parcel:Destroy()
			item.Spot:Destroy()
			table.remove(ground, index)
			return at
		end
	end
	return nil
end

-- Ceux du couloir entre ces deux distances (studs depuis son entrée), déjà descendus
function Field.near(from: number, to: number): { Floating }
	local list = {}
	for _, item in floating do
		local root = item.Model.PrimaryPart :: BasePart
		local distance = -root.Position.Z
		if root.Position.Y > 0 and distance >= from and distance <= to then
			table.insert(list, item)
		end
	end
	return list
end

-- Celui-ci est pris : il ne bouge plus et son modèle passe à qui le demande (à détruire)
function Field.take(key: string): Floating?
	for index, item in floating do
		if item.Key == key then
			table.remove(floating, index)
			return item
		end
	end
	return nil
end

-- Place tout pour cette heure. `hidden` : une cinématique joue
function Field.step(time: number, hidden: boolean)
	local into, camera = folder, Workspace.CurrentCamera
	if not into or not camera then
		return
	end
	local shown = not hidden and AmbientController:IsVisible()
	if (into.Parent ~= nil) ~= shown then
		into.Parent = if shown then Workspace else nil
	end
	if not shown then
		return
	end
	local eye = camera.CFrame.Position
	for _, item in floating do
		if math.abs(item.Gift.Z - eye.Z) > Gifts.Lane.Range then
			continue
		end
		local x, y, z = GiftMath.at(item.Gift, time, Gifts)
		if x then
			item.Model:PivotTo(CFrame.new(x, y, z) * CFrame.Angles(0, item.Gift.Phase * 6 + time % 3600 * 0.3, 0))
		end
	end
	local cfg = Gifts.Lobby
	for _, item in ground do
		local x, y, z, down = GiftMath.at(item.Gift, time, Gifts)
		item.Beam.Enabled = down
		if not x then
			continue
		end
		local turn = CFrame.Angles(0, math.rad(cfg.Turn) * (time % 3600) + item.Gift.Phase * 6, 0)
		if not down then
			item.Parcel:Place(CFrame.new(x, y, z) * turn, 1)
			continue
		end
		if not item.Down then
			item.Down = true
			Field.Landed:Fire(item.Gift)
		end
		local hop = (time + item.Gift.Phase * cfg.Hop.Every) % cfg.Hop.Every / cfg.Hop.Seconds
		local arc = if hop < 1 then math.sin(hop * math.pi) else 0
		item.Parcel:Place(CFrame.new(x, y + arc * cfg.Hop.Height, z) * turn * CFrame.Angles(0, 0, math.rad(8) * arc), 0)
	end
end

return Field
