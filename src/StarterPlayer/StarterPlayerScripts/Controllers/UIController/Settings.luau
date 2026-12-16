--!strict
-- Paramètres (doc 04 §4.7) : « Distance visée » (le biome visé entre deux flèches, un bouton MAX et une barre
-- avec un segment par biome débloqué), effets sonores, musique, petits animaux. Chaque réglage est envoyé au serveur, qui le vérifie.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Biomes = require(ReplicatedStorage.Config.Biomes)
local Launch = require(ReplicatedStorage.Config.Launch)
local Theme = require(ReplicatedStorage.Config.Theme)
local Zones = require(ReplicatedStorage.Config.Zones)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.Parent.DataController)
local Actions = require(script.Parent.Actions)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Format = require(UI:WaitForChild("Format"))
local UIKit = require(UI:WaitForChild("UIKit"))
local Icons = require(UI:WaitForChild("Icons"))

local PANEL = Vector2.new(660, 510)
local PICK_Y = 46 -- ligne du biome visé
local ARROW = 56
local MAX_WIDTH = 110
local NAME_SIZE = 34
local TRACK_Y = 142
local TRACK_HEIGHT = 30
local KNOB = 46
local KNOB_WIDTH = 22
local SEGMENT_GAP = 3
local MARK_SIZE = 18 -- noms et seuils le long de la barre…
local MARK_MIN = 13 -- …un nom plus petit que ça laisse la place au numéro du biome
local LAST_ZONE = Zones.lastPlayableIndex()

local SettingsScreen = {}

function SettingsScreen.build(_ui: any): { Panel: UIKit.Panel }
	local panel = UIKit.Panel({
		Name = "Settings",
		Title = Strings.get("Settings.Title"),
		Icon = "Settings",
		Header = Theme.Headers.Settings,
		Size = PANEL,
	})
	local body = panel.Body
	local width = PANEL.X - 32
	local function setting(key: string): any
		local settings = DataController:Get("Settings")
		return if type(settings) == "table" then settings[key] else nil
	end

	----------------------------------------------------------------------------------------------
	-- Distance visée

	local icon = Icons.build("Range", 34)
	icon.Position = UDim2.fromOffset(0, 2)
	icon.Parent = body
	local aimLabel = UIKit.label({
		Name = "Aim",
		Text = Strings.get("Settings.Aim"),
		TextSize = 24,
		XAlign = Enum.TextXAlignment.Left,
		Size = UDim2.fromOffset(340, 34),
		Parent = body,
	})
	aimLabel.Position = UDim2.fromOffset(44, 2)
	-- Range utilisée, en haut à droite
	local used = UIKit.label({
		Name = "Used",
		TextSize = 26,
		Color = Theme.Colors.Range,
		XAlign = Enum.TextXAlignment.Right,
		Size = UDim2.fromOffset(200, 34),
		Parent = body,
	})
	used.Position = UDim2.fromOffset(width - 200, 2)

	-- Biome visé, entre ses deux flèches, puis MAX
	local previous = UIKit.Button("equipped", "<", ARROW, 44)
	previous.Root.Name = "Previous"
	previous.Root.Position = UDim2.fromOffset(0, PICK_Y)
	previous.Root.Parent = body
	local following = UIKit.Button("equipped", ">", ARROW, 44)
	following.Root.Name = "Next"
	following.Root.Position = UDim2.fromOffset(width - MAX_WIDTH - 14 - ARROW, PICK_Y)
	following.Root.Parent = body
	local maxButton = UIKit.Button("buy", Strings.get("Settings.Max"), MAX_WIDTH, 44)
	maxButton.Root.Name = "MaxButton"
	maxButton.Root.Position = UDim2.fromOffset(width - MAX_WIDTH, PICK_Y)
	maxButton.Root.Parent = body
	local nameWidth = width - MAX_WIDTH - 14 - ARROW * 2 - 20
	local biome = UIKit.label({
		Name = "Biome",
		Font = Theme.Fonts.Biome,
		TextSize = NAME_SIZE,
		Color = Theme.Colors.Energy,
		Size = UDim2.fromOffset(nameWidth, 48),
		Parent = body,
	})
	biome.Position = UDim2.fromOffset(ARROW + 10, PICK_Y)

	-- Barre : un segment par biome débloqué, à la couleur de son sol
	local trackWidth = width - KNOB
	local track = UIKit.frame(body, "Track", UDim2.fromOffset(trackWidth, TRACK_HEIGHT), Theme.Colors.Track)
	track.Position = UDim2.fromOffset(KNOB / 2, TRACK_Y)
	UIKit.corner(track, 8)
	UIKit.stroke(track, Theme.Outline, nil, true)
	local segments = UIKit.frame(track, "Segments", UDim2.fromScale(1, 1))
	-- Ce qui est au-delà du curseur n'est pas utilisé : assombri
	local beyond = UIKit.frame(track, "Beyond", UDim2.fromScale(0, 1), Theme.Colors.Ink)
	beyond.BackgroundTransparency = 0.4
	beyond.AnchorPoint = Vector2.new(1, 0)
	beyond.Position = UDim2.fromScale(1, 0)
	beyond.ZIndex = 2
	UIKit.corner(beyond, 8)
	local knob = UIKit.frame(track, "Knob", UDim2.fromOffset(KNOB_WIDTH, KNOB), "#FFFFFF")
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Position = UDim2.fromScale(1, 0.5)
	knob.ZIndex = 3
	UIKit.corner(knob, 8)
	UIKit.stroke(knob, Theme.Outline, nil, true)
	local white = UIKit.hex(Theme.Colors.WarmWhite)
	UIKit.gradient(knob, { Theme.Colors.WarmWhite, white:Lerp(Color3.new(0, 0, 0), 0.2):ToHex() })
	local knobScale = Instance.new("UIScale")
	knobScale.Parent = knob
	-- Zone d'appui : les noms et les seuils comptent aussi comme la barre
	local touch = Instance.new("TextButton")
	touch.Name = "Touch"
	touch.Text = ""
	touch.AutoButtonColor = false
	touch.BackgroundTransparency = 1
	touch.Size = UDim2.new(1, KNOB, 1, 52)
	touch.AnchorPoint = Vector2.new(0.5, 0.5)
	touch.Position = UDim2.fromScale(0.5, 0.5)
	touch.ZIndex = 4
	touch.Parent = track

	local dragging = false
	local pending = 0 -- réglages envoyés, sans réponse encore
	local shown = 0 -- Range visée affichée (0 : MAX)
	local shownZone = 1
	local marks: { TextLabel } = {} -- nom (ou numéro) de chaque biome, au-dessus de la barre
	local numbered = false
	local built = "" -- ce que la barre montre déjà

	local function rangeNow(): number
		return tonumber(DataController:Get("Range")) or 0
	end

	local function zoneName(index: number): string
		return Strings.upper(Strings.get(`Zone.{Zones.List[index].Id}`))
	end

	-- Refait la barre quand un biome s'ouvre ou que la Range affichée au bout change
	local function rebuild(range: number)
		local unlocked = LaneMath.unlockedIndex(range, Zones.List, LAST_ZONE)
		local reach = Format.number(math.floor(range))
		local key = `{unlocked}/{reach}`
		if key == built then
			return
		end
		built = key
		segments:ClearAllChildren()
		table.clear(marks)
		local share = trackWidth / unlocked

		-- Les noms, si tous tiennent au-dessus de leur segment ; sinon les numéros
		local size = MARK_SIZE
		numbered = false
		for index = 1, unlocked do
			local fitted, taken = UIKit.fitText(zoneName(index), MARK_SIZE, MARK_MIN, 10_000)
			local wanted = math.floor(fitted * (share - 8) / taken)
			size = math.min(size, wanted)
		end
		if size < MARK_MIN then
			numbered = true
			size = MARK_SIZE
		end

		local _, reachWidth = UIKit.fitText(reach, MARK_SIZE, MARK_SIZE, 10_000)
		local free = 0 -- premier pixel libre sous la barre
		for index = 1, unlocked do
			local zone = Zones.List[index]
			local left = (index - 1) * share
			local segment =
				UIKit.frame(segments, zone.Id, UDim2.fromOffset(share - SEGMENT_GAP, TRACK_HEIGHT), "#FFFFFF")
			segment.Position = UDim2.fromOffset(left + SEGMENT_GAP / 2, 0)
			UIKit.corner(segment, 6)
			UIKit.gradient(segment, Biomes.ById[zone.Id].Ground)

			local mark = UIKit.label({
				Name = `{zone.Id}Mark`,
				Text = if numbered then tostring(index) else zoneName(index),
				Font = Theme.Fonts.Biome,
				TextSize = size,
				Size = UDim2.fromOffset(share, 22),
				Parent = segments,
			})
			mark.Position = UDim2.fromOffset(left, -32)
			marks[index] = mark

			-- Range demandée par le biome, sous son début, quand elle ne touche pas ses voisines
			local text = Format.number(zone.RangeRequired)
			local _, taken = UIKit.fitText(text, MARK_SIZE, MARK_SIZE, 10_000)
			local start = if index == 1 then -KNOB / 2 else left - taken / 2
			if index == 1 or (start >= free and start + taken <= trackWidth + KNOB / 2 - reachWidth - 12) then
				free = start + taken + 12
				local required = UIKit.label({
					Name = `{zone.Id}Range`,
					Text = text,
					Font = Theme.Fonts.Biome,
					TextSize = MARK_SIZE,
					XAlign = Enum.TextXAlignment.Left,
					Size = UDim2.fromOffset(taken, 22),
					Parent = segments,
				})
				required.Position = UDim2.fromOffset(start, TRACK_HEIGHT + 10)
			end
		end
		local mine = UIKit.label({
			Name = "Mine",
			Text = reach,
			Font = Theme.Fonts.Biome,
			TextSize = MARK_SIZE,
			Color = Theme.Colors.Range,
			XAlign = Enum.TextXAlignment.Right,
			Size = UDim2.fromOffset(reachWidth, 22),
			Parent = segments,
		})
		mine.Position = UDim2.fromOffset(trackWidth + KNOB / 2 - reachWidth, TRACK_HEIGHT + 10)
	end

	local function show(target: number)
		local range = rangeNow()
		rebuild(range)
		local position, zone = LaneMath.aimPosition(target, range, Zones.List, LAST_ZONE)
		local isMax = position >= 1
		shown, shownZone = target, zone
		knob.Position = UDim2.fromScale(position, 0.5)
		beyond.Size = UDim2.fromScale(1 - position, 1)
		used.Text = Format.number(math.floor(if isMax then range else target))
		local name = if numbered then `{zone}. {zoneName(zone)}` else zoneName(zone)
		biome.Text = name
		biome.TextSize = UIKit.fitText(name, NAME_SIZE, 18, nameWidth)
		for index, mark in marks do
			local aimed = index == zone
			mark.TextColor3 = UIKit.hex(if aimed then Theme.Colors.Energy else Theme.Colors.WarmWhite)
		end
		previous:SetVariant(if zone > 1 then "equipped" else "idle")
		following:SetVariant(if zone < #marks then "equipped" else "idle")
		maxButton:SetVariant(if isMax then "idle" else "buy")
	end

	local function send(target: number)
		show(target)
		pending += 1
		task.spawn(function()
			local result = Actions.invoke("SetSetting", "TargetRange", target)
			pending -= 1
			if not result.ok then
				Actions.refuse(result.reason, track)
				show(tonumber(setting("TargetRange")) or 0)
			end
		end)
	end

	-- Position du pointeur → Range visée, par crans
	local function targetAt(x: number): number
		local alpha = (x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1)
		return LaneMath.aimTarget(alpha, rangeNow(), Zones.List, LAST_ZONE, Launch.TargetRange.StepsPerBiome)
	end

	local function isPointer(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	end

	touch.InputBegan:Connect(function(input: InputObject)
		if isPointer(input) then
			dragging = true
			UIKit.tween(knobScale, Theme.Motion.Hover, { Scale = 1.15 }, Enum.EasingStyle.Back)
			show(targetAt(input.Position.X))
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		local moved = input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch
		if dragging and moved then
			local target = targetAt(input.Position.X)
			if target ~= shown then
				UIKit.playSound("ui_hover")
				show(target)
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if dragging and isPointer(input) then
			dragging = false
			UIKit.tween(knobScale, Theme.Motion.Hover, { Scale = 1 })
			UIKit.playSound("ui_click")
			send(shown)
		end
	end)

	-- Un appui sur une flèche = un biome
	local function step(by: number)
		local zone = shownZone + by
		if zone < 1 or zone > #marks then
			return
		end
		send(LaneMath.aimZone(zone, rangeNow(), Zones.List, LAST_ZONE, Launch.TargetRange.BiomeAim))
	end
	previous.Face.Activated:Connect(function()
		step(-1)
	end)
	following.Face.Activated:Connect(function()
		step(1)
	end)
	maxButton.Face.Activated:Connect(function()
		send(0)
	end)

	----------------------------------------------------------------------------------------------
	-- Sons, musique, petits animaux

	local rule = UIKit.frame(body, "Rule", UDim2.new(1, 0, 0, 4), Theme.Colors.Track)
	rule.Position = UDim2.fromOffset(0, 218)
	UIKit.corner(rule, 999)

	-- `default` : valeur tant que le joueur n'a rien choisi
	local function isOn(key: string, default: boolean): boolean
		local value = setting(key)
		return if type(value) == "boolean" then value else default
	end

	local function toggle(key: string, textKey: string, y: number, default: boolean): () -> ()
		local label = UIKit.label({
			Name = key,
			Text = Strings.get(textKey),
			TextSize = 24,
			XAlign = Enum.TextXAlignment.Left,
			Size = UDim2.fromOffset(width - 150, 48),
			Parent = body,
		})
		label.Position = UDim2.fromOffset(0, y)
		local button = UIKit.Button("buy", "", 130, 44)
		button.Root.Name = `{key}Toggle`
		button.Root.Position = UDim2.fromOffset(width - 130, y)
		button.Root.Parent = body

		local function paint(on: boolean)
			button:SetVariant(if on then "buy" else "idle")
			button:SetText(Strings.get(if on then "Settings.On" else "Settings.Off"))
		end
		button.Face.Activated:Connect(function()
			local wanted = not isOn(key, default)
			paint(wanted)
			task.spawn(function()
				local result = Actions.invoke("SetSetting", key, wanted)
				if not result.ok then
					Actions.refuse(result.reason, button.Root)
					paint(isOn(key, default))
				end
			end)
		end)
		return function()
			paint(isOn(key, default))
		end
	end
	local paintSfx = toggle("Sfx", "Settings.Sfx", 238, true)
	local paintMusic = toggle("Music", "Settings.Music", 300, true)
	local paintSmall = toggle("SmallAnimals", "Settings.SmallAnimals", 362, false)

	local function refresh()
		if not dragging then
			show(if pending > 0 then shown else tonumber(setting("TargetRange")) or 0)
		end
		paintSfx()
		paintMusic()
		paintSmall()
	end

	panel.OnOpen = refresh
	DataController.Changed:Connect(function(key: string)
		if panel.IsOpen and (key == "Settings" or key == "Range") then
			refresh()
		end
	end)

	return { Panel = panel }
end

return SettingsScreen
