--!strict
-- Textes de la suite de la capture (doc 04 §5, doc 07 §C2), par-dessus les bandes cinéma :
-- nom de la mutation et première cote, taille en bas de l'écran, gros « BIG! » sur le côté,
-- flash de l'éclosion, fiche de révélation (nom lettre par lettre, rareté, revenu, taille) et
-- « CLIQUE POUR CONTINUER » dans la bande du bas. Mesures dans Config/Cinematic.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local Theme = require(ReplicatedStorage.Config.Theme)
local Strings = require(ReplicatedStorage.Shared.Strings)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

export type RevealInfo = {
	Name: string,
	Tint: { string }, -- couleurs de la mutation
	Rarity: string,
	RarityHex: string,
	RarityId: string?, -- pour le reflet qui défile des plus hautes raretés (UIKit.shine)
	Income: string?,
	Size: string?, -- nil pour une taille Normal
	SizeHex: string?,
}

export type Hud = {
	Shout: (self: Hud, text: string, hexes: { string }, odds: string?) -> (),
	HideShout: (self: Hud) -> (),
	SizeLabel: (self: Hud, text: string?, colorHex: string?) -> (), -- nil : l'enlève
	SizePop: (self: Hud, text: string, colorHex: string, side: number) -> (), -- side : 1 à droite, -1 à gauche
	Flash: (self: Hud, colorHex: string, seconds: number, start: number?) -> (), -- start : transparence au départ
	Reveal: (self: Hud, info: RevealInfo) -> (),
	Continue: (self: Hud, shown: boolean) -> (),
	Clear: (self: Hud) -> (),
}

local TEXT_WIDTH = 1700 -- au plus ; moins sur un écran étroit (UIKit.room)
local MIN_TEXT = 30
local STROKE_ROOM = 16 -- contour des lettres, des deux côtés
local SLAM_FROM = 2.2 -- un texte qui claque arrive de cette taille
local SLAM_SECONDS = 0.16
local LINE_FROM = 1.5
local FLASH_START = 0.2
local FLASH_TAIL = 0.2 -- le flash finit de s'effacer après l'éclatement

local CatchHud = {}

-- Teinte un texte aux couleurs d'une mutation (dégradé s'il y en a plusieurs, doc 03 §2)
local function applyTint(label: TextLabel, hexes: { string })
	if #hexes >= 2 then
		local keys = {}
		for i, hex in hexes do
			table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#hexes - 1), UIKit.hex(hex)))
		end
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(keys)
		gradient.Rotation = if #hexes > 2 then 0 else 90
		gradient.Parent = label
		label.TextColor3 = Color3.new(1, 1, 1)
	elseif hexes[1] then
		label.TextColor3 = UIKit.hex(hexes[1])
	end
end

function CatchHud.new(gui: ScreenGui): Hud
	local mutation, egg, reveal = Cinematic.Mutation, Cinematic.Egg, Cinematic.Reveal
	local layer = UIKit.frame(gui, "Catch", UDim2.fromScale(1, 1))
	layer.ZIndex = 3

	local shout: Frame? = nil
	local sizeLabel: TextLabel? = nil
	local sizeScale: UIScale? = nil
	local continueLabel: TextLabel? = nil
	local serial = 0 -- change à chaque Clear : les suites différées s'arrêtent

	-- Texte centré en (0.5, y), réduit s'il dépasse de l'écran (ou de `width`) ; renvoie aussi son UIScale (réglé sur l'écran)
	local function text(
		parent: Instance,
		name: string,
		content: string,
		textSize: number,
		y: number,
		title: boolean,
		colorHex: string?,
		width: number?
	): (TextLabel, UIScale)
		local room = UIKit.room(width or TEXT_WIDTH)
		local label = UIKit.label({
			Font = Theme.Fonts.Capture,
			Name = name,
			Text = content,
			Title = title,
			TextSize = (UIKit.fitText(content, textSize, MIN_TEXT, room - STROKE_ROOM)),
			Color = colorHex,
			Size = UDim2.fromOffset(room, textSize + 30),
			Stroke = if textSize >= 90 then 6 else nil,
			Parent = parent,
		})
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, y)
		local scale = Instance.new("UIScale")
		scale.Scale = UIKit.screenScale()
		scale.Parent = label
		return label, scale
	end

	local function slam(scale: UIScale, from: number)
		local screen = UIKit.screenScale()
		scale.Scale = screen * from
		UIKit.tween(scale, SLAM_SECONDS, { Scale = screen }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end

	local function fade(label: TextLabel, seconds: number)
		local stroke = label:FindFirstChildOfClass("UIStroke")
		if stroke then
			UIKit.tween(stroke, seconds, { Transparency = 1 })
		end
		UIKit.tween(label, seconds, { TextTransparency = 1 }).Completed:Once(function()
			label:Destroy()
		end)
	end

	local hud = {} :: Hud

	-- Nom de la mutation : il claque à l'écran, la première cote dessous
	function hud:Shout(content: string, hexes: { string }, odds: string?)
		self:HideShout()
		gui.Enabled = true
		local holder = UIKit.frame(layer, "Shout", UDim2.fromScale(1, 1))
		shout = holder
		local name, scale = text(holder, "Name", content, mutation.NameSize, mutation.NameY, true)
		name.Rotation = -3
		applyTint(name, hexes)
		slam(scale, SLAM_FROM)
		if odds then
			local _, oddsScale = text(holder, "Odds", odds, mutation.OddsSize, mutation.OddsY, false)
			slam(oddsScale, LINE_FROM)
		end
	end

	function hud:HideShout()
		local holder = shout
		shout = nil
		if holder then
			for _, child in holder:GetChildren() do
				if child:IsA("TextLabel") then
					fade(child, Theme.Motion.Close)
				end
			end
			task.delay(Theme.Motion.Close, function()
				holder:Destroy()
			end)
		end
	end

	-- Taille, en bas de l'écran : elle change de texte et de couleur à chaque cran
	function hud:SizeLabel(content: string?, colorHex: string?)
		if not content then
			if sizeLabel then
				sizeLabel:Destroy()
			end
			sizeLabel, sizeScale = nil, nil
			return
		end
		gui.Enabled = true
		if not sizeLabel then
			sizeLabel, sizeScale = text(layer, "Size", content, egg.SizeLabel.TextSize, egg.SizeLabel.Y, true)
		end
		local label, scale = sizeLabel :: TextLabel, sizeScale :: UIScale
		label.Text = content
		label.TextColor3 = UIKit.hex(colorHex or Theme.Colors.WarmWhite)
		slam(scale, LINE_FROM)
	end

	-- Gros « BIG! » qui saute sur le côté de l'écran, penché
	function hud:SizePop(content: string, colorHex: string, side: number)
		gui.Enabled = true
		local pop = egg.SizePop
		-- Centré à pop.X du bord : au-delà de deux fois cette distance, il sortirait de l'écran
		local width = UIKit.room(math.huge) * pop.X * 2
		local label, scale = text(layer, "SizePop", content, pop.TextSize, pop.Y, true, colorHex, width)
		label.Position = UDim2.fromScale(0.5 + side * (0.5 - pop.X), pop.Y)
		label.Rotation = side * pop.Rotation
		slam(scale, SLAM_FROM)
		task.delay(pop.Seconds - Theme.Motion.Close, function()
			if label.Parent then
				fade(label, Theme.Motion.Close)
			end
		end)
	end

	function hud:Flash(colorHex: string, seconds: number, start: number?)
		gui.Enabled = true
		local flash = UIKit.cover(layer, "Flash", colorHex)
		flash.ZIndex = 4
		flash.BackgroundTransparency = start or FLASH_START
		UIKit.tween(
			flash,
			seconds + FLASH_TAIL,
			{ BackgroundTransparency = 1 },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		).Completed
			:Once(function()
				flash:Destroy()
			end)
	end

	-- Fiche de révélation : le nom s'écrit lettre par lettre, les autres lignes arrivent une à une
	function hud:Reveal(info: RevealInfo)
		gui.Enabled = true
		local holder = UIKit.frame(layer, "Reveal", UDim2.fromScale(1, 1))
		local mine = serial

		local name = text(holder, "Name", info.Name, reveal.NameSize, reveal.NameY, true)
		applyTint(name, info.Tint)
		local letters = utf8.len(info.Name) or #info.Name
		name.MaxVisibleGraphemes = 0
		task.spawn(function()
			for shown = 1, letters do
				if serial ~= mine or not name.Parent then
					return
				end
				name.MaxVisibleGraphemes = shown
				task.wait(reveal.LetterSeconds)
			end
			name.MaxVisibleGraphemes = -1
		end)

		local lines = {
			{
				Name = "Rarity",
				Text = info.Rarity,
				Size = reveal.RaritySize,
				Y = reveal.RarityY,
				Hex = info.RarityHex,
				Shine = info.RarityId,
			},
		}
		if info.Income then
			table.insert(lines, {
				Name = "Income",
				Text = info.Income,
				Size = reveal.IncomeSize,
				Y = reveal.IncomeY,
				Hex = Theme.Colors.Cash,
			})
		end
		if info.Size then
			table.insert(lines, {
				Name = "Size",
				Text = info.Size,
				Size = reveal.SizeSize,
				Y = reveal.SizeY,
				Hex = info.SizeHex or Theme.Colors.WarmWhite,
				Title = true,
			})
		end
		for index, line in lines do
			task.delay(index * reveal.LineSeconds, function()
				if serial ~= mine or not holder.Parent then
					return
				end
				local label, scale = text(holder, line.Name, line.Text, line.Size, line.Y, line.Title == true, line.Hex)
				if line.Shine then
					UIKit.shine(label, line.Shine)
				end
				slam(scale, LINE_FROM)
			end)
		end
	end

	-- « CLIQUE POUR CONTINUER », qui clignote dans la bande du bas
	function hud:Continue(shown: boolean)
		if continueLabel then
			continueLabel:Destroy()
			continueLabel = nil
		end
		if not shown then
			return
		end
		gui.Enabled = true
		local label = text(
			layer,
			"Continue",
			Strings.get("Capture.Continue"),
			reveal.ContinueSize,
			1 - Cinematic.Bars.Height / 2,
			false
		)
		continueLabel = label
		TweenService:Create(
			label,
			TweenInfo.new(reveal.BlinkSeconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ TextTransparency = 0.75 }
		):Play()
	end

	function hud:Clear()
		serial += 1
		shout, sizeLabel, sizeScale, continueLabel = nil, nil, nil, nil
		layer:ClearAllChildren()
	end

	return hud
end

return CatchHud
