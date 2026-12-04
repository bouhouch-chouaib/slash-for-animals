--!strict
-- Étiquette au-dessus de l'animal touché (modes Lancer et Sniper) : nom, rareté, cote de l'espèce.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Animals = require(ReplicatedStorage.Config.Animals)
local Theme = require(ReplicatedStorage.Config.Theme)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Strings = require(ReplicatedStorage.Shared.Strings)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

local TAG_WIDTH, TAG_HEIGHT = 12, 4.2 -- en studs

local CatchTag = {}

-- Étiquette au-dessus de l'animal touché : nom, rareté, cote de l'espèce à cet endroit
function CatchTag.attach(model: Model, animal: Animals.Animal, oneIn: number, height: number)
	local root = model.PrimaryPart
	if not root then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "CatchTag"
	gui.Adornee = root
	gui.Size = UDim2.fromScale(TAG_WIDTH, TAG_HEIGHT)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height + TAG_HEIGHT / 2 + 0.4, 0)
	gui.LightInfluence = 0
	gui.AlwaysOnTop = true
	gui.Parent = root

	local name = UIKit.label({
		Name = "Name",
		Text = Strings.upper(Strings.get(`Animal.{animal.Id}`)),
		Title = true,
		Size = UDim2.fromScale(1, 0.48),
		Stroke = 4,
		Parent = gui,
	})
	name.Position = UDim2.fromScale(0, 0)
	local rarity = UIKit.label({
		Name = "Rarity",
		Text = Strings.get(`Rarity.{animal.Rarity}`),
		Color = Theme.Rarity[animal.Rarity],
		Size = UDim2.fromScale(1, 0.28),
		Stroke = 3,
		Parent = gui,
	})
	rarity.Position = UDim2.fromScale(0, 0.48)
	local odds = UIKit.label({
		Name = "Odds",
		Text = Strings.get("Format.OneIn", {
			n = NumberFormat.odds(oneIn, Strings.get("Format.DecimalSep")),
		}),
		Size = UDim2.fromScale(1, 0.22),
		Stroke = 3,
		Parent = gui,
	})
	odds.Position = UDim2.fromScale(0, 0.77)
end

return CatchTag
