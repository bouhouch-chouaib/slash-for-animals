--!strict
-- Étiquette au-dessus de l'animal touché (modes Lancer et Sniper) : nom, rareté, cote de
-- l'espèce ; et, une fois la prise présentée, sa mutation, sa taille et sa cote finale.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Animals = require(ReplicatedStorage.Config.Animals)
local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local Theme = require(ReplicatedStorage.Config.Theme)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Strings = require(ReplicatedStorage.Shared.Strings)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

local TAG_WIDTH, TAG_HEIGHT = 12, 4.2 -- en studs, pour un animal ordinaire ; au-dessus, elle grandit avec lui (Cinematic.scaleFor)
local SIZE_ROW = 1.2 -- ligne de la taille, en plus

local CatchTag = {}

-- Étiquette au-dessus de l'animal : nom, rareté, cote. Sans `mutation` ni `size` : l'animal
-- touché, avec la cote de l'espèce à cet endroit. Avec : la prise, son nom teinté par la
-- mutation, sa taille et sa cote finale.
function CatchTag.attach(
	model: Model,
	animal: Animals.Animal,
	oneIn: number,
	height: number,
	mutation: string?,
	size: string?
)
	local root = model.PrimaryPart
	if not root then
		return
	end
	local grow = Cinematic.scaleFor(height)
	local sized = size ~= nil and size ~= "Normal"
	local tagHeight = (TAG_HEIGHT + (if sized then SIZE_ROW else 0)) * grow
	-- Parts de la hauteur : nom, rareté, taille (s'il y en a une), cote
	local rows = if sized then { 0.4, 0.21, 0.21, 0.18 } else { 0.48, 0.28, 0, 0.22 }

	local gui = Instance.new("BillboardGui")
	gui.Name = "CatchTag"
	gui.Adornee = root
	gui.Size = UDim2.fromScale(TAG_WIDTH * grow, tagHeight)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height + tagHeight / 2 + 0.4 * grow, 0)
	gui.LightInfluence = 0
	gui.AlwaysOnTop = true
	gui.Parent = root

	local title = Strings.get(`Animal.{animal.Id}`)
	local mutationName = if mutation then Strings.get(`Mutation.{mutation}`) else ""
	if mutationName ~= "" then
		title = Strings.get("Capture.MutatedName", { mutation = mutationName, animal = title })
	end
	local name = UIKit.label({
		Name = "Name",
		Text = Strings.upper(title),
		Title = true,
		Size = UDim2.fromScale(1, rows[1]),
		Stroke = 4,
		Parent = gui,
	})
	name.Position = UDim2.fromScale(0, 0)
	-- Nom teinté par la mutation (dégradé, doc 03 §2)
	local tint = if mutation then Theme.Mutation[mutation] else nil
	if tint and #tint >= 2 then
		local keys = {}
		for i, hex in tint do
			table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#tint - 1), UIKit.hex(hex)))
		end
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(keys)
		gradient.Rotation = if #tint > 2 then 0 else 90
		gradient.Parent = name
		name.TextColor3 = Color3.new(1, 1, 1)
	elseif tint then
		name.TextColor3 = UIKit.hex(tint[1])
	end

	local rarity = UIKit.label({
		Name = "Rarity",
		Text = Strings.get(`Rarity.{animal.Rarity}`),
		Color = Theme.Rarity[animal.Rarity],
		Size = UDim2.fromScale(1, rows[2]),
		Stroke = 3,
		Parent = gui,
	})
	rarity.Position = UDim2.fromScale(0, rows[1])
	UIKit.shine(rarity, animal.Rarity)
	if sized and size then
		local sizeLabel = UIKit.label({
			Name = "Size",
			Text = Strings.get(`Size.{size}`),
			Title = true,
			Color = Theme.Size[size],
			Size = UDim2.fromScale(1, rows[3]),
			Stroke = 3,
			Parent = gui,
		})
		sizeLabel.Position = UDim2.fromScale(0, rows[1] + rows[2])
	end
	local odds = UIKit.label({
		Name = "Odds",
		Text = Strings.get("Format.OneIn", {
			n = NumberFormat.odds(oneIn, Strings.get("Format.DecimalSep")),
		}),
		Size = UDim2.fromScale(1, rows[4]),
		Stroke = 3,
		Parent = gui,
	})
	odds.Position = UDim2.fromScale(0, rows[1] + rows[2] + rows[3] + 0.01)
end

return CatchTag
