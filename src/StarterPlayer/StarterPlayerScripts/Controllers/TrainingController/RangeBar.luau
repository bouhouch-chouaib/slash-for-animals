--!strict
-- Barre de Range de l'entraînement (doc 04 §3, réglages : Theme.TrainBar) : la barre brillante du HUD, plus tout ce qui
-- la rend agréable à remplir. À chaque gain, son bout s'allume et jette des petits blocs ; elle chauffe pendant la
-- séance (halo de plus en plus fort, plus de blocs) ; un éclat à chaque quart ; elle bat quand le biome est tout près ;
-- et elle explose quand il est atteint. Avec les mouvements réduits (réglage de l'appareil) : ni blocs, ni secousse.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Config.Theme)
local TrainingMath = require(ReplicatedStorage.Shared.TrainingMath)
local SoundController = require(script.Parent.Parent.SoundController)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))

export type Bar = {
	Root: Frame, -- place fixe dans la mise en page ; la barre grossit dedans sans pousser les textes
	SetText: (self: Bar, text: string) -> (),
	Set: (self: Bar, done: number, needed: number, text: string) -> (),
	Gain: (self: Bar) -> (), -- un coup vient de rapporter
	Complete: (self: Bar, text: string) -> (), -- biome atteint : pleine, éclat, son nom dessus
	Continue: (self: Bar) -> (), -- après un biome : le prochain Set la fait redescendre au chemin déjà fait vers le suivant
	Paint: (self: Bar, colorHex: string, boosted: boolean) -> (),
	Reset: (self: Bar) -> (), -- nouvelle séance : froide ; le prochain Set la remplit d'un coup
	Step: (self: Bar, dt: number) -> (), -- à chaque image, tant que l'écran est ouvert
}

-- Petit bloc jeté par la barre
type Crumb = {
	Frame: Frame,
	X: number,
	Y: number,
	VX: number,
	VY: number,
	Spin: number,
	Age: number,
	Life: number,
	Size: number,
}

local RangeBar = {}

function RangeBar.new(width: number, height: number): Bar
	local cfg = Theme.TrainBar
	local inset = Theme.GlossBar.Inset
	local full = Vector2.new(width, height + Theme.GlossBar.Lip)
	local root = UIKit.frame(nil, "RangeBar", UDim2.fromOffset(full.X, full.Y))
	local body = UIKit.frame(root, "Body", UDim2.fromScale(1, 1))
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Parent = body

	-- Halo derrière la barre : deux cadres emboîtés, aux couleurs de la barre
	local halos: { Frame } = {}
	for index, spread in cfg.Halo.Spread do
		local halo =
			UIKit.frame(body, `Halo{index}`, UDim2.fromOffset(full.X + spread * 2, full.Y + spread * 2), "#FFFFFF")
		halo.AnchorPoint = Vector2.new(0.5, 0.5)
		halo.Position = UDim2.fromScale(0.5, 0.5)
		halo.BackgroundTransparency = 1
		halo.ZIndex = 0
		UIKit.corner(halo, Theme.Corner.Panel + spread)
		table.insert(halos, halo)
	end

	local gloss = UIKit.GlossBar(width, height, Theme.Colors.Range)
	gloss.Root.Parent = body
	local room = width - inset * 2

	-- Repères des quarts, sous le texte
	for _, part in cfg.Quarters do
		local mark = UIKit.frame(
			gloss.Track,
			"Quarter",
			UDim2.fromOffset(cfg.QuarterWidth, height - inset * 2),
			Theme.Colors.Ink
		)
		mark.AnchorPoint = Vector2.new(0.5, 0)
		mark.Position = UDim2.fromOffset(inset + room * part, inset)
		mark.BackgroundTransparency = cfg.QuarterTransparency
		mark.ZIndex = 2
	end

	-- Bout chaud : un dégradé blanc collé au bord du remplissage, qui s'allume à chaque gain
	local tip = UIKit.frame(gloss.Fill, "Tip", UDim2.new(0, cfg.Tip.Width, 1, 0), "#FFFFFF")
	tip.AnchorPoint = Vector2.new(1, 0)
	tip.Position = UDim2.fromScale(1, 0)
	tip.BackgroundTransparency = 1
	tip.ZIndex = 3
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new(1, 0)
	fade.Parent = tip

	-- Reflet qui traverse le remplissage
	local gleam = UIKit.frame(gloss.Fill, "Gleam", UDim2.new(0, cfg.Gleam.Width, 2, 0), "#FFFFFF")
	gleam.AnchorPoint = Vector2.new(0.5, 0.5)
	gleam.Position = UDim2.new(0, -cfg.Gleam.Width, 0.5, 0)
	gleam.Rotation = cfg.Gleam.Tilt
	gleam.BackgroundTransparency = cfg.Gleam.Transparency
	gleam.ZIndex = 4

	-- Éclair blanc sur toute la barre (quart passé, biome atteint)
	local flash = UIKit.frame(gloss.Track, "Flash", UDim2.fromScale(1, 1), "#FFFFFF")
	flash.BackgroundTransparency = 1
	flash.ZIndex = 5
	UIKit.corner(flash, Theme.Corner.Panel)

	local layer = UIKit.frame(body, "Crumbs", UDim2.fromScale(1, 1))
	layer.ZIndex = 6

	local rng = Random.new()
	local crumbs: { Crumb } = {}
	local spare: { Frame } = {}
	local ratio = 0
	local filled = false -- biome atteint : le reste attend le biome suivant
	local fresh = true -- ouverture : déjà remplie, sans monter depuis zéro
	local color = UIKit.hex(Theme.Colors.Range)
	local boost = false
	local warm = 0 -- secondes de séance
	local kick = 0 -- 1 au moment du gain, puis retombe
	local beat = 0

	local bar = { Root = root } :: Bar

	local function heat(): number
		return if boost then 1 else math.min(warm / cfg.WarmSeconds, 1)
	end

	-- `from`, `to` : part de la barre d'où ils partent ; `colors` : sinon la couleur de la barre
	local function throw(count: number, from: number, to: number, force: number, colors: { string }?)
		if GuiService.ReducedMotionEnabled then
			return
		end
		local look = cfg.Crumb
		for _ = 1, math.min(count, look.Most - #crumbs) do
			local frame = table.remove(spare)
			if not frame then
				frame = UIKit.frame(layer, "Crumb", UDim2.fromOffset(look.Size[2], look.Size[2]), "#FFFFFF")
				frame.AnchorPoint = Vector2.new(0.5, 0.5)
				UIKit.stroke(frame, 2, nil, true)
			end
			local size = rng:NextNumber(look.Size[1], look.Size[2])
			frame.BackgroundColor3 = if colors
				then UIKit.hex(colors[rng:NextInteger(1, #colors)])
				else color:Lerp(Color3.new(1, 1, 1), rng:NextNumber(0, look.White))
			frame.Visible = true
			table.insert(crumbs, {
				Frame = frame,
				X = inset + room * rng:NextNumber(from, to),
				Y = height * rng:NextNumber(0.15, 0.85),
				VX = rng:NextNumber(look.Side[1], look.Side[2]) * force,
				VY = -rng:NextNumber(look.Up[1], look.Up[2]) * force,
				Spin = rng:NextNumber(-look.Spin, look.Spin),
				Age = 0,
				Life = rng:NextNumber(look.Life[1], look.Life[2]),
				Size = size,
			})
		end
	end

	local function light(strength: number, seconds: number)
		flash.BackgroundTransparency = 1 - strength
		UIKit.tween(flash, seconds, { BackgroundTransparency = 1 })
	end

	local function sweep()
		if GuiService.ReducedMotionEnabled then
			return
		end
		gleam.Position = UDim2.new(0, -cfg.Gleam.Width, 0.5, 0)
		UIKit.tween(
			gleam,
			cfg.Gleam.Seconds,
			{ Position = UDim2.new(1, cfg.Gleam.Width, 0.5, 0) },
			Enum.EasingStyle.Sine,
			Enum.EasingDirection.InOut
		)
	end

	function bar:SetText(text: string)
		if not filled and gloss.Label.Text ~= text then
			gloss.Label.Text = text
		end
	end

	function bar:Set(done: number, needed: number, text: string)
		local before = ratio
		ratio = if needed > 0 then math.clamp(done / needed, 0, 1) else 1
		gloss:Set(done, needed, text, fresh)
		local quarter = TrainingMath.passed(before, ratio, cfg.Quarters)
		if quarter and not fresh then
			light(cfg.Flash.Quarter, cfg.Flash.Seconds)
			sweep()
			throw(cfg.Burst.Quarter, math.max(ratio - 0.06, 0), ratio, 1.25)
			UIKit.pulse(scale, cfg.Pulse.Quarter)
			SoundController:Play("train_quarter", nil, 1 + (quarter - 1) * cfg.QuarterPitch)
		end
		fresh = false
	end

	function bar:Gain()
		if filled then
			return
		end
		kick = 1
		local count = cfg.Burst.Gain[1] + (cfg.Burst.Gain[2] - cfg.Burst.Gain[1]) * heat()
		throw(math.round(count), ratio, ratio, 1)
		if not GuiService.ReducedMotionEnabled then
			UIKit.pulse(scale, 1 + (cfg.Pulse.Gain - 1) * (0.5 + heat() / 2))
		end
	end

	function bar:Complete(text: string)
		gloss:Set(1, 1, text)
		gloss.Label.TextSize = UIKit.fitText(text, math.floor(height * Theme.GlossBar.Text), 14, room - 20)
		filled = true
		ratio = 1
		kick = 1
		light(cfg.Flash.Biome, cfg.Flash.Seconds * 2)
		sweep()
		throw(cfg.Burst.Biome, 0, 1, 1.6, cfg.Confetti)
		UIKit.pulse(scale, cfg.Pulse.Biome)
		SoundController:Play("train_biome")
	end

	function bar:Continue()
		filled = false
		gloss.Label.TextSize = math.floor(height * Theme.GlossBar.Text)
	end

	function bar:Paint(colorHex: string, boosted: boolean)
		gloss:Paint(colorHex)
		color = UIKit.hex(colorHex)
		if boosted and not boost then
			sweep()
		end
		boost = boosted
	end

	function bar:Reset()
		bar:Continue()
		fresh = true
		warm, kick, beat = 0, 0, 0
		for _, crumb in crumbs do
			crumb.Frame.Visible = false
			table.insert(spare, crumb.Frame)
		end
		table.clear(crumbs)
	end

	function bar:Step(dt: number)
		warm += dt
		kick *= math.exp(-cfg.KickFall * dt)
		-- Le biome est tout près : le halo bat comme un cœur, couleur or
		local near = ratio >= cfg.Near.From
		beat = if near then beat + dt * cfg.Near.Beats else 0
		local pulse = if near then (1 + math.sin(beat * 2 * math.pi)) / 2 else 0
		local glow = math.clamp(heat() * cfg.Halo.Warm + kick * cfg.Halo.Kick + pulse * cfg.Halo.Near, 0, 1)
		local tone = if near then color:Lerp(UIKit.hex(Theme.Colors.Energy), 0.35 + pulse * 0.65) else color
		for index, halo in halos do
			halo.BackgroundColor3 = tone
			halo.BackgroundTransparency = 1 - glow * cfg.Halo.Opacity[index]
		end
		tip.BackgroundTransparency = 1 - math.clamp(heat() * cfg.Tip.Warm + kick, 0, 1) * cfg.Tip.Opacity

		local look = cfg.Crumb
		for index = #crumbs, 1, -1 do
			local crumb = crumbs[index]
			crumb.Age += dt
			local part = crumb.Age / crumb.Life
			if part >= 1 then
				crumb.Frame.Visible = false
				table.insert(spare, crumb.Frame)
				crumbs[index] = crumbs[#crumbs]
				crumbs[#crumbs] = nil
				continue
			end
			crumb.VY += look.Gravity * dt
			crumb.X += crumb.VX * dt
			crumb.Y += crumb.VY * dt
			local size = crumb.Size * (1 - part * part)
			crumb.Frame.Size = UDim2.fromOffset(size, size)
			crumb.Frame.Position = UDim2.fromOffset(crumb.X, crumb.Y)
			crumb.Frame.Rotation = crumb.Spin * crumb.Age
		end
	end

	return bar
end

return RangeBar
