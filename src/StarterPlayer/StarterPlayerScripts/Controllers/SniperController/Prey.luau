--!strict
-- Les 7 animaux du mode Sniper : créés par le client à partir de la
-- liste du serveur, ils errent autour de leur place. Chacun porte une étiquette de rareté ; au
-- survol : contour blanc, nom et cote. Le serveur garde la vérité (uid → espèce).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local Launch = require(ReplicatedStorage.Config.Launch)
local Theme = require(ReplicatedStorage.Config.Theme)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local SniperMath = require(ReplicatedStorage.Shared.SniperMath)
local Strings = require(ReplicatedStorage.Shared.Strings)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

export type Target = { x: number, y: number, radius: number }

export type Item = {
	Uid: number,
	Animal: Animals.Animal,
	OneIn: number,
	Height: number,
	Model: Model,
	Root: BasePart,
	Rig: AnimalRig.Rig?, -- animal fini : marche et vie sur place, au ralenti comme le monde
	Home: Vector3,
	Position: Vector3,
	Goal: Vector3,
	PauseUntil: number,
	Tag: BillboardGui,
	Details: Frame,
	Highlight: Highlight,
}

export type Pack = {
	Items: { Item },
	Update: (self: Pack, dt: number, timeScale: number) -> (),
	Targets: (self: Pack, camera: Camera) -> { Target },
	ShowTags: (self: Pack, visible: boolean) -> (),
	SetHover: (self: Pack, index: number?) -> (),
	Find: (self: Pack, uid: number) -> Item?,
	Keep: (self: Pack, kept: Item) -> (),
	Destroy: (self: Pack) -> (),
}

local FOLDER_NAME = "SniperPrey"
local BODY_RADIUS = 0.65 -- rayon de la zone de clic, en part de la hauteur de l'animal
local TAG_GAP = 0.5 -- entre le dos de l'animal et son étiquette (studs)

local Prey = {}

-- `list` : réponse du serveur ({ uid, id, rank, oneIn, position }). `faceTo` : d'où regarde le joueur.
function Prey.new(list: { any }, faceTo: Vector3): Pack?
	local show = Launch.SniperShow
	local rng = Random.new()
	local scale = UIKit.screenScale() -- étiquettes en px, à l'échelle de l'écran
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME

	local items: { Item } = {}
	for _, entry in list do
		local animal = if type(entry) == "table" then Animals.ById[tostring(entry.id)] else nil
		local position = if type(entry) == "table" then entry.position else nil
		local uid = if type(entry) == "table" then tonumber(entry.uid) else nil
		if not animal or typeof(position) ~= "Vector3" or not uid then
			folder:Destroy()
			return nil
		end
		local height = ProvisionalAnimal.height(animal.Id, "Normal")
		local toward = Vector3.new(faceTo.X, position.Y, faceTo.Z)
		local model = ProvisionalAnimal.build(`Prey_{uid}`, animal.Id, nil, "Normal", CFrame.lookAt(position, toward))
		model.Parent = folder
		local root = model.PrimaryPart :: BasePart

		-- Étiquette de taille fixe à l'écran : lisible de près comme de loin
		local tag = Instance.new("BillboardGui")
		tag.Name = "RarityTag"
		tag.Adornee = root
		tag.Size = UDim2.fromOffset(show.Tag.Width * scale, show.Tag.HoverHeight * scale)
		tag.SizeOffset = Vector2.new(0, 0.5) -- posée sur le point, pas centrée dessus
		tag.StudsOffsetWorldSpace = Vector3.new(0, height + TAG_GAP, 0)
		tag.LightInfluence = 0
		tag.AlwaysOnTop = true
		tag.Enabled = false
		tag.Parent = root
		local rarity = UIKit.label({
			Name = "Rarity",
			Text = Strings.get(`Rarity.{animal.Rarity}`),
			Color = Theme.Rarity[animal.Rarity],
			Size = UDim2.new(1, 0, 0, show.Tag.Height * scale),
			Stroke = 3,
			Parent = tag,
		})
		rarity.AnchorPoint = Vector2.new(0, 1)
		rarity.Position = UDim2.fromScale(0, 1)

		-- Au survol : nom et cote, au-dessus de la rareté
		local details = UIKit.frame(tag, "Details", UDim2.new(1, 0, 1, -show.Tag.Height * scale))
		details.Visible = false
		local name = UIKit.label({
			Name = "Name",
			Text = Strings.upper(Strings.get(`Animal.{animal.Id}`)),
			Title = true,
			Size = UDim2.fromScale(1, 0.58),
			Stroke = 3,
			Parent = details,
		})
		name.Position = UDim2.fromScale(0, 0)
		local odds = UIKit.label({
			Name = "Odds",
			Text = Strings.get("Format.OneIn", {
				n = NumberFormat.odds(tonumber(entry.oneIn) or 1, Strings.get("Format.DecimalSep")),
			}),
			Size = UDim2.fromScale(1, 0.4),
			Stroke = 3,
			Parent = details,
		})
		odds.Position = UDim2.fromScale(0, 0.6)

		local highlight = Instance.new("Highlight")
		highlight.FillColor = Color3.new(1, 1, 1)
		highlight.FillTransparency = 0.8
		highlight.OutlineColor = Color3.new(1, 1, 1)
		highlight.OutlineTransparency = 0
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.Enabled = false
		highlight.Parent = model

		table.insert(items, {
			Uid = uid,
			Animal = animal,
			OneIn = tonumber(entry.oneIn) or 1,
			Height = height,
			Model = model,
			Root = root,
			Rig = AnimalRig.animate(model, animal.Id, rng:NextNumber()),
			Home = position,
			Position = position,
			Goal = position,
			PauseUntil = rng:NextNumber() * show.Wander.PauseMax,
			Tag = tag,
			Details = details,
			Highlight = highlight,
		})
	end
	folder.Parent = Workspace

	local pack = { Items = items } :: Pack
	local clock = 0 -- temps du monde : avance moins vite pendant le ralenti
	local hovered: number? = nil

	function pack:Update(dt: number, timeScale: number)
		local wander = show.Wander
		clock += dt * timeScale
		for _, item in items do
			local rig = item.Rig
			if clock < item.PauseUntil then
				if rig then
					rig:Step(dt * timeScale, 0)
				end
				continue
			end
			local toGoal = item.Goal - item.Position
			local step = wander.Speed * dt * timeScale
			if toGoal.Magnitude <= step then
				-- Arrivé : petite pause, puis un nouveau but tout près de sa place
				item.Position = item.Goal
				local angle = rng:NextNumber() * math.pi * 2
				local distance = rng:NextNumber() * wander.Radius
				item.Goal = item.Home + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)
				item.PauseUntil = clock + wander.PauseMin + rng:NextNumber() * (wander.PauseMax - wander.PauseMin)
			else
				item.Position += toGoal.Unit * step
				item.Root.CFrame = CFrame.lookAt(item.Position, item.Position + toGoal.Unit)
				if rig then
					rig:Step(dt * timeScale, step)
				end
			end
		end
	end

	-- Où chaque animal se trouve à l'écran, avec le rayon de son corps (px)
	function pack:Targets(camera: Camera): { Target }
		local viewport = camera.ViewportSize
		local targets: { Target } = {}
		for index, item in items do
			local point = camera:WorldToViewportPoint(item.Position + Vector3.new(0, item.Height / 2, 0))
			if point.Z > 0 then
				local radius =
					SniperMath.screenRadius(item.Height * BODY_RADIUS, point.Z, camera.FieldOfView, viewport.Y)
				targets[index] = { x = point.X, y = point.Y, radius = radius }
			else
				targets[index] = { x = math.huge, y = math.huge, radius = 0 }
			end
		end
		return targets
	end

	function pack:ShowTags(visible: boolean)
		for _, item in items do
			item.Tag.Enabled = visible
		end
	end

	function pack:SetHover(index: number?)
		if index == hovered then
			return
		end
		local previous = if hovered then items[hovered] else nil
		if previous then
			previous.Highlight.Enabled = false
			previous.Details.Visible = false
		end
		hovered = index
		local current = if index then items[index] else nil
		if current then
			current.Highlight.Enabled = true
			current.Details.Visible = true
			UIKit.playSound("hover_tick")
		end
	end

	function pack:Find(uid: number): Item?
		for _, item in items do
			if item.Uid == uid then
				return item
			end
		end
		return nil
	end

	-- Ne garde que l'animal choisi : les autres disparaissent, son étiquette de visée aussi
	function pack:Keep(kept: Item)
		pack:SetHover(nil)
		for index = #items, 1, -1 do
			local item = items[index]
			if item ~= kept then
				item.Model:Destroy()
				table.remove(items, index)
			end
		end
		kept.Tag.Enabled = false
		kept.Highlight.Enabled = false
	end

	function pack:Destroy()
		folder:Destroy()
		table.clear(items)
	end

	return pack
end

return Prey
