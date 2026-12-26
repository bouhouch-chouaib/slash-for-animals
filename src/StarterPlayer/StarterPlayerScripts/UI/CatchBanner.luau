--!strict
-- Message de prise, au retour devant la base (doc 04 §2, doc 07 §D) : plaque à tenons aux couleurs de la rareté,
-- l'animal capturé dans un médaillon à rayons qui déborde à gauche, son nom en grand aux couleurs de la mutation,
-- « TU AS CAPTURÉ » à cheval sur le haut, la cote et « nouvelle espèce » à cheval sur le bas.
-- Réglages : Config/Theme.CatchBanner.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Animals = require(ReplicatedStorage.Config.Animals)
local Theme = require(ReplicatedStorage.Config.Theme)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Strings = require(ReplicatedStorage.Shared.Strings)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Format = require(UI:WaitForChild("Format"))
local Icons = require(UI:WaitForChild("Icons"))
local Preview = require(UI:WaitForChild("Preview"))
local UIKit = require(UI:WaitForChild("UIKit"))

local DISPLAY_ORDER = 50
local ROUND = 999

export type Catch = {
	AnimalId: string,
	Mutation: string,
	Size: string,
	OneIn: number, -- pas affichée quand `Top` est donné
	Lucky: boolean, -- très belle cote : « QUELLE CHANCE ! » sur une étiquette dorée
	NewSpecies: boolean,
	Range: number?, -- Range gagnée avec la prise
	Top: string?, -- clé du texte du haut (défaut : « TU AS CAPTURÉ »)
}

local CatchBanner = {}

local gui: ScreenGui? = nil
local current: Frame? = nil

-- Apparaît en rebondissant après `delaySeconds`
local function popIn(object: GuiObject, delaySeconds: number)
	local pop = Instance.new("UIScale")
	pop.Scale = 0
	pop.Parent = object
	task.delay(delaySeconds, function()
		UIKit.tween(pop, Theme.Motion.ToastIn, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
end

-- Étiquette ronde : texte, et icône qui déborde un peu à gauche. Rend aussi sa largeur
local function chip(
	parent: Instance,
	name: string,
	text: string,
	height: number,
	textSize: number,
	fill: string,
	color: string,
	iconName: string?
): (Frame, number)
	local cfg = Theme.CatchBanner.Chip
	local _, width = UIKit.fitText(text, textSize, textSize, math.huge)
	local left = if iconName then cfg.Icon else cfg.Pad
	local full = left + width + cfg.Pad
	local frame = UIKit.frame(parent, name, UDim2.fromOffset(full, height), fill)
	frame.ZIndex = 5
	UIKit.corner(frame, ROUND)
	UIKit.stroke(frame, Theme.Outline, nil, true)
	local label = UIKit.label({
		Name = "Text",
		Text = text,
		TextSize = textSize,
		Font = Theme.Fonts.Capture,
		Color = color,
		Stroke = if fill == Theme.Colors.Ink then 0 else nil,
		Size = UDim2.new(0, width, 1, 0),
		Parent = frame,
	})
	label.Position = UDim2.fromOffset(left, 0)
	if iconName then
		local icon = Icons.build(iconName, cfg.Icon)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.new(0, cfg.Icon * 0.45, 0.5, 0)
		icon.Rotation = Theme.Toast.Icon.Rotation
		icon.Parent = frame
	end
	return frame, full
end

-- Médaillon : rayons qui tournent lentement sur la couleur de la rareté, animal de trois quarts par-dessus
local function medal(parent: Instance, catch: Catch, colors: { string }): Frame
	local cfg = Theme.CatchBanner.Medal
	local disc = UIKit.frame(parent, "Medal", UDim2.fromOffset(cfg.Size, cfg.Size), "#FFFFFF")
	disc.AnchorPoint = Vector2.new(0.5, 0.5)
	disc.Position = UDim2.fromOffset(cfg.X, Theme.CatchBanner.Height * cfg.Y)
	disc.ZIndex = 4
	UIKit.corner(disc, ROUND)
	UIKit.stroke(disc, Theme.Outline + 1, nil, true)
	UIKit.gradient(disc, colors)

	local burst = Instance.new("ImageLabel")
	burst.Name = "Burst"
	burst.BackgroundTransparency = 1
	burst.Image = Theme.Images.CardBurst
	burst.Size = UDim2.fromScale(1, 1)
	burst.Parent = disc
	UIKit.corner(burst, ROUND)
	TweenService:Create(burst, TweenInfo.new(cfg.SpinSeconds, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), {
		Rotation = 360,
	}):Play()

	local size = cfg.Size * cfg.Animal
	local holder = UIKit.frame(disc, "Animal", UDim2.fromOffset(size, size))
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Rotation = cfg.Rotation
	holder.ZIndex = 2
	Preview.animalThumb(holder, catch.AnimalId, catch.Mutation, size)
	return disc
end

function CatchBanner.isShown(): boolean
	return current ~= nil and current.Parent ~= nil
end

function CatchBanner.show(catch: Catch)
	local animal = Animals.ById[catch.AnimalId]
	if not animal then
		return
	end
	if current then
		current:Destroy()
	end
	local cfg = Theme.CatchBanner
	local motion = Theme.Motion
	local ink = Theme.Colors.Ink
	local colors = Theme.RarityCard[animal.Rarity] or Theme.RarityCard.Common

	local screen = gui or UIKit.screen("CatchToast", DISPLAY_ORDER)
	gui = screen

	local name = Strings.upper(Strings.catchName(catch.AnimalId, catch.Mutation, catch.Size))
	-- La plaque entière doit tenir dans l'écran, médaillon compris (il dépasse à gauche)
	local around = cfg.TextX + cfg.Pad + math.max(0, cfg.Medal.Size / 2 - cfg.Medal.X) * 2
	local nameRoom = math.min(cfg.Name.MaxWidth, UIKit.room(math.huge, Theme.Design.PhoneText) - around)
	local nameSize, nameWidth = UIKit.fitText(name, cfg.Name.Size, cfg.Name.Min, nameRoom)

	local root = UIKit.frame(screen, "Panel", UDim2.fromOffset(0, cfg.Height + cfg.Lip))
	root.AnchorPoint = Vector2.new(0.5, 0)
	root.Position = UDim2.fromScale(0.5, cfg.Y)
	current = root
	UIKit.autoScale(root, Theme.Design.PhoneText)
	local body = UIKit.frame(root, "Body", UDim2.fromScale(1, 1))
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = UDim2.new(0.5, 0, 0.5, -cfg.Drop)
	local pop = Instance.new("UIScale")
	pop.Scale = 0.6
	pop.Parent = body

	-- Étiquettes du bas d'abord : leur largeur compte dans celle de la plaque
	local odds = Strings.get("Format.OneIn", { n = NumberFormat.odds(catch.OneIn, Strings.get("Format.DecimalSep")) })
	local chips = {}
	local x = cfg.TextX
	local function addChip(id: string, text: string, color: string, icon: string?)
		local frame, width = chip(body, id, text, cfg.Chip.Height, cfg.Chip.TextSize, ink, color, icon)
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.fromOffset(x + width / 2, cfg.Height + cfg.Lip - cfg.Chip.Overlap + cfg.Chip.Height / 2)
		x += width + cfg.Chip.Gap
		table.insert(chips, frame)
	end
	-- Sorti d'un coffre, il n'a pas été tiré comme une capture : pas de cote
	if not catch.Top then
		addChip("Odds", odds, Theme.Colors.Energy, "Clover")
	end
	if catch.Range and catch.Range > 0 then
		addChip("Range", Strings.get("Chest.Range", { n = Format.number(catch.Range) }), Theme.Colors.Range, "Range")
	end
	if catch.NewSpecies then
		addChip("NewSpecies", Strings.get("Capture.NewSpecies"), Theme.Colors.Cash, "Index")
	end
	local width = math.max(cfg.MinWidth, cfg.TextX + nameWidth + cfg.Pad, x - cfg.Chip.Gap + cfg.Pad)
	root.Size = UDim2.fromOffset(width, cfg.Height + cfg.Lip)

	local lip = UIKit.frame(body, "Lip", UDim2.fromOffset(width, cfg.Height), "#FFFFFF")
	lip.BackgroundColor3 = UIKit.hex(colors[#colors]):Lerp(UIKit.hex(ink), Theme.Card.LipInk)
	lip.Position = UDim2.fromOffset(0, cfg.Lip)
	UIKit.corner(lip, Theme.Corner.Panel)
	UIKit.stroke(lip, Theme.Outline, nil, true)
	local plate = UIKit.Plate(body, "Plate", width, cfg.Height, colors[#colors])
	plate.ZIndex = 2
	local shade = plate:FindFirstChildOfClass("UIGradient")
	if shade then
		shade.Color = ColorSequence.new(UIKit.hex(colors[1]), UIKit.hex(colors[#colors]))
	end

	local label = UIKit.chunkyLabel({
		Name = "AnimalName",
		Text = name,
		TextSize = nameSize,
		XAlign = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -cfg.TextX, 1, 0),
		Parent = body,
	})
	label.Position = UDim2.fromOffset(cfg.TextX, 0)
	label.ZIndex = 3
	local front = label:FindFirstChild("Front")
	local tint = Theme.Mutation[catch.Mutation] or Theme.Mutation.None
	if front and front:IsA("TextLabel") then
		-- Le dégradé se pose sur les lettres seulement : le cadre a la largeur du nom
		label.Size = UDim2.new(0, nameWidth, 1, 0)
		UIKit.gradient(front, tint, if #tint > 2 then 0 else 90)
	end

	local top = chip(
		body,
		"Caught",
		Strings.get(if catch.Lucky then "Capture.Lucky" else catch.Top or "Capture.Caught"),
		cfg.Top.Height,
		cfg.Top.TextSize,
		if catch.Lucky then Theme.Colors.Energy else ink,
		Theme.Colors.WarmWhite,
		nil
	)
	top.Position = UDim2.fromOffset(cfg.TextX, cfg.Top.Overlap - cfg.Top.Height)

	popIn(medal(body, catch, colors), cfg.Medal.PopDelay)
	for index, frame in chips do
		popIn(frame, cfg.Chip.PopDelay + (index - 1) * cfg.Chip.PopStep)
	end

	UIKit.tween(pop, motion.ToastIn, { Scale = 1 }, Enum.EasingStyle.Back)
	UIKit.tween(body, motion.ToastIn, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
	task.delay(motion.ToastStay, function()
		if not root.Parent then
			return
		end
		UIKit.tween(pop, motion.Close, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(motion.Close)
		root:Destroy()
	end)
end

return CatchBanner
