--!strict
-- Animaux finis (kit stud, doc 03 §4), rangés dans la place sous ReplicatedStorage/Assets/Animals/<Id>
-- (fabriqués par tools/stud/<zone>_animals.py) : une pièce « Root » au sol, regard vers -Z, et une
-- MeshPart par pièce, tenue par un Motor6D du même nom à son articulation. Attributs du modèle :
-- `Height` et une texture par mutation (`TextureGold`… ; le diamant réutilise celle de l'argent).
-- Les pièces lumineuses (attribut `Glow`, en Neon, soudées à leur pièce) gardent leur couleur quelle que
-- soit la mutation.
-- `build` pose une copie à la bonne taille (serveur et client) ; `animate` la fait vivre (client) avec
-- les animations de Config/AnimalAnims. Une espèce pas encore modélisée rend nil.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalAnims = require(ReplicatedStorage.Config.AnimalAnims)
local MutationGlow = require(ReplicatedStorage.Config.MutationGlow)
local Provisional = require(ReplicatedStorage.Config.Provisional)
local AnimMath = require(script.Parent.AnimMath)

type Joint = { Motor: Motor6D, Rest: CFrame, OnRoot: boolean }

export type Rig = {
	-- À chaque image : `moved` = distance parcourue depuis la précédente (0 = sur place)
	Step: (self: Rig, dt: number, moved: number) -> (),
}

local FIND_EVERY = 0.5 -- avec le streaming, des pièces peuvent arriver après le modèle (secondes)
local PRELOAD_WAIT = 30

local AnimalRig = {}

function AnimalRig.find(id: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local animals = assets and assets:FindFirstChild("Animals")
	local found = animals and animals:FindFirstChild(id)
	return if found and found:IsA("Model") and found.PrimaryPart then found else nil
end

-- Calque d'une espèce, pour les mutations qui coulent (nil : pas encore fait, elle garde une texture fixe)
local function flowSkin(id: string): SurfaceAppearance?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local skins = assets and assets:FindFirstChild("RainbowSkins")
	local found = skins and skins:FindFirstChild(id)
	return if found and found:IsA("SurfaceAppearance") then found else nil
end

-- Habille une pièce d'une image qui coule (Config/MutationGlow) : elle est posée sur ses six faces,
-- calée sur la hauteur de la pièce dans l'animal pour passer d'une pièce à l'autre sans cassure, et par-dessus son calque, soudé. Mis en mouvement
-- par UI/MutationShine (textures « Flow », attribut « Top » à l'échelle du modèle fini)
local function flow(part: MeshPart, skin: SurfaceAppearance?, root: BasePart, height: number, look: MutationGlow.Flow)
	if skin then
		local cover = part:Clone()
		cover:ClearAllChildren()
		cover.Name = `{part.Name}Skin`
		cover:SetAttribute("Skin", true)
		cover.TextureID = ""
		cover.CastShadow = false
		cover.Size = part.Size * MutationGlow.SkinSize
		skin:Clone().Parent = cover
		local weld = Instance.new("Weld")
		weld.Part0 = part
		weld.Part1 = cover
		weld.Parent = cover
		cover.Parent = part.Parent
		part.TextureID = ""
		part.Color = Color3.new(1, 1, 1)
	end
	local top = root.CFrame:PointToObjectSpace(part.Position).Y + part.Size.Y / 2
	local tile = height * look.Tile
	for _, face in Enum.NormalId:GetEnumItems() do
		local texture = Instance.new("Texture")
		texture.Name = "Flow"
		texture.Face = face
		texture.Texture = look.Image
		texture.Transparency = if skin then 0 else look.Veil or 0
		texture.StudsPerTileU = tile
		texture.StudsPerTileV = tile
		texture.OffsetStudsV = -top
		texture:SetAttribute("Top", top)
		texture.Parent = part
	end
end

-- Charge d'avance les modèles finis, les textures des mutations et les œufs (client) : sans ça, ils
-- apparaissent gris la première fois. Attend la fin du chargement.
function AnimalRig.preload()
	local assets = ReplicatedStorage:WaitForChild("Assets", PRELOAD_WAIT)
	local animals = assets and assets:WaitForChild("Animals", PRELOAD_WAIT)
	local eggs = assets and assets:WaitForChild("Eggs", PRELOAD_WAIT)
	local list: { any } = {}
	if eggs then
		table.insert(list, eggs)
	end
	local skins = assets and assets:FindFirstChild("RainbowSkins")
	if skins then
		table.insert(list, skins)
	end
	for _, look in MutationGlow.ById do
		if look.Flow then
			table.insert(list, look.Flow.Image)
		end
	end
	if animals then
		table.insert(list, animals)
		for _, animal in animals:GetChildren() do
			for name, value in animal:GetAttributes() do
				if string.find(name, "^Texture") and type(value) == "string" then
					table.insert(list, value)
				end
			end
		end
	end
	ContentProvider:PreloadAsync(list)
end

function AnimalRig.build(name: string, id: string, mutation: string?, height: number, pivot: CFrame): Model?
	local asset = AnimalRig.find(id)
	if not asset then
		return nil
	end
	local copy = asset:Clone()
	copy:ScaleTo(height / (tonumber(asset:GetAttribute("Height")) or height))

	-- Les pièces passent dans un modèle neuf, à l'échelle 1 : les apparitions le grossissent de 0 à 1
	local model = Instance.new("Model")
	model.Name = name
	local root = copy.PrimaryPart
	local glow = if mutation then MutationGlow.ById[mutation] else nil
	local look = if glow then glow.Flow else nil
	local texture = if mutation then asset:GetAttribute(`Texture{look and look.Base or mutation}`) else nil
	local tints = Provisional.Animal.RainbowTints
	local index = 0
	local skin = if look then flowSkin(id) else nil
	for _, part in copy:GetChildren() do
		part.Parent = model
		if part:IsA("MeshPart") and mutation and mutation ~= "None" and not part:GetAttribute("Glow") then
			-- La couleur de la pièce ne se voit pas sous la texture : elle sert aux éclats
			index += 1
			if type(texture) == "string" then
				part.TextureID = texture
			end
			part.Color = Color3.fromHex(Provisional.Animal.MutationTint[mutation] or tints[(index - 1) % #tints + 1])
			if look and root and (skin or look.Veil) then
				flow(part, skin, root, height, look)
			end
		end
	end
	model.PrimaryPart = root
	model:SetAttribute("Height", height)
	model:PivotTo(pivot)
	copy:Destroy()
	return model
end

-- `phase` : avance dans l'animation sur place (0 à 1), pour que deux voisins ne bougent pas ensemble
function AnimalRig.animate(model: Model, id: string, phase: number?): Rig?
	local set = AnimalAnims.ById[id]
	local asset = AnimalRig.find(id)
	if not set or not asset then
		return nil
	end
	local wanted = 0
	for _, item in asset:GetDescendants() do
		if item:IsA("Motor6D") then
			wanted += 1
		end
	end
	local height = tonumber(model:GetAttribute("Height")) or 1

	local joints: { Joint } = {}
	local sinceFind = FIND_EVERY
	local function find()
		local root = model.PrimaryPart
		local scale = model:GetScale()
		local known: { [Instance]: boolean } = {}
		for _, joint in joints do
			known[joint.Motor] = true
		end
		for _, item in model:GetDescendants() do
			if item:IsA("Motor6D") and not known[item] then
				table.insert(joints, {
					Motor = item,
					Rest = item.C0.Rotation + item.C0.Position / scale,
					OnRoot = item.Parent == root,
				})
			end
		end
	end

	local rests = AnimMath.rests(set.Idle)
	local idleClock = (phase or 0) % 1 * set.Idle.Seconds
	local resting = true
	local cycle = 0 -- cycles de marche parcourus
	local walking = 0 -- 0 = sur place, 1 = en marche
	local spins: { [string]: number } = set.Spin or {}
	local alive = 0 -- secondes depuis le début, pour les pièces qui tournent sans s'arrêter
	local whole = table.create(AnimMath.CHANNELS, 0)
	local pose = table.create(AnimMath.CHANNELS, 0)

	local function read(piece: string, into: { number })
		for channel = 1, AnimMath.CHANNELS do
			into[channel] = 0
		end
		local idle, walk = set.Idle.Tracks[piece], set.Walk.Tracks[piece]
		if idle and walking < 1 then
			AnimMath.sample(idle, idleClock, 1 - walking, into)
		end
		if walk and walking > 0 then
			AnimMath.sample(walk, cycle % 1 * set.Walk.Seconds, walking, into)
		end
	end

	local rig = {} :: Rig
	function rig:Step(dt: number, moved: number)
		if #joints < wanted then
			sinceFind += dt
			if sinceFind >= FIND_EVERY then
				sinceFind = 0
				find()
			end
		end
		alive += dt
		local scale = model:GetScale()
		local size = height * scale
		local moving = moved > 0.001
		local change = dt / AnimalAnims.BlendSeconds
		walking = math.clamp(walking + (if moving then change else -change), 0, 1)
		if moving then
			cycle += math.min(moved / (set.Stride * size), AnimalAnims.MaxStepsPerSecond * dt)
			resting = false
		else
			if not resting then
				-- Il vient de s'arrêter : il reprend à un de ses moments calmes
				resting = true
				idleClock = rests[math.random(#rests)]
			end
			idleClock = (idleClock + dt) % set.Idle.Seconds
		end

		read("Root", whole)
		for _, joint in joints do
			read(joint.Motor.Name, pose)
			local offset = Vector3.new(pose[4], pose[5], pose[6])
			if joint.OnRoot then
				offset += Vector3.new(whole[4], whole[5], whole[6])
			end
			-- Décalage et rotation se font dans le repère de l'animal, à l'articulation
			joint.Motor.C0 = (joint.Rest.Rotation + joint.Rest.Position * scale)
				* CFrame.new(offset * size)
				* CFrame.fromEulerAnglesYXZ(math.rad(pose[1]), math.rad(pose[2]), math.rad(pose[3]))
				* CFrame.Angles(0, math.rad((spins[joint.Motor.Name] or 0) * alive % 360), 0)
		end
	end
	return rig
end

return AnimalRig
