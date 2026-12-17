--!strict
-- Le bambou de la jauge (doc 04 §5) : ses nœuds sont les graduations, il s'allume jusqu'à la lame qui monte et
-- descend, et l'appui le tranche à la valeur obtenue. Images : tools/ui/gauge_bamboo.py ; mesures : Theme.Gauge.
-- Ne fait que dessiner une position (0 = pied, 1 = sommet) : la jauge elle-même est dans GaugeHud.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local IconConfig = require(ReplicatedStorage.Config.Icons)
local Launch = require(ReplicatedStorage.Config.Launch)
local Loading = require(ReplicatedStorage.Config.Loading)
local Theme = require(ReplicatedStorage.Config.Theme)
local GaugeMath = require(ReplicatedStorage.Shared.GaugeMath)
local Preloader = require(ReplicatedStorage.Shared.Preloader)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))

export type Bamboo = {
	Root: Frame, -- le tube : graduations et valeur se placent par rapport à lui
	Reset: (self: Bamboo) -> (),
	Set: (self: Bamboo, position: number, ghosts: { number }?) -> (), -- `ghosts` : où était la lame juste avant
	Ready: (self: Bamboo) -> (), -- la lame prend son élan
	Cut: (self: Bamboo, position: number, exceptional: boolean) -> (),
	Step: (self: Bamboo, dt: number) -> (),
}

type Particle = {
	Image: ImageLabel,
	X: number,
	Y: number,
	SpeedX: number,
	SpeedY: number,
	Spin: number,
	Age: number,
	Life: number,
}
-- Le morceau tranché qui part : il tourne sur lui-même, autour de Pivot (depuis le milieu de son cadre)
type Flight = {
	Group: CanvasGroup,
	At: UDim2,
	Pivot: Vector2,
	Move: { X: number, Y: number, Turn: number, Seconds: number },
	Up: boolean,
	Age: number,
}
type Leaf = { Image: ImageLabel, Angle: number, Phase: number }

local Bamboo = {}

local look = Theme.Gauge
local art = look.Bamboo
local cutLook = look.Cut
local CENTER = Vector2.new(0.5, 0.5)

-- Couleur du segment où se trouve cette valeur de jauge
function Bamboo.toneAt(value: number): string
	local tone = look.Segments[1].Color
	for _, segment in look.Segments do
		if value > segment.Over then
			tone = segment.Color
		end
	end
	return tone
end

local function image(parent: Instance, name: string, id: string, size: UDim2, zIndex: number): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Image = IconConfig.Images[id]
	label.Size = size
	label.ZIndex = zIndex
	label.Parent = parent
	return label
end

local function ease(object: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle, out: boolean)
	UIKit.tween(object, seconds, goal, style, if out then Enum.EasingDirection.Out else Enum.EasingDirection.In)
end

function Bamboo.new(parent: Instance): Bamboo
	local gauge = Launch.Gauge
	local goldFrom = 1 - gauge.ExceptionalWidth

	local root = UIKit.frame(parent, "Tube", UDim2.fromOffset(look.Width, look.Height))
	root.AnchorPoint = Vector2.new(0.5, 0)
	root.Position = UDim2.fromScale(0.5, 0)

	-- Cadre du bambou : plus grand que le tube, il contient aussi la brique du pied et les feuilles
	local bodySize = Vector2.new(look.Width + art.Side * 2, look.Height + art.Crown + art.Foot)
	local bodyAt = UDim2.fromOffset(-art.Side, -art.Crown)
	local body = UIKit.frame(root, "Body", UDim2.fromOffset(bodySize.X, bodySize.Y))
	body.Position = bodyAt
	body.ZIndex = 2

	local pictureSize = UDim2.fromOffset(art.Image.X, art.Image.Y)
	local pictureX = (bodySize.X - art.Image.X) / 2
	local pictureY = art.Crown - art.ImageTop

	local function heightOf(position: number): number
		return art.Crown + look.Height * (1 - position)
	end

	local dim = image(body, "Dim", "GaugeBamboo", pictureSize, 2)
	dim.Position = UDim2.fromOffset(pictureX, pictureY)
	dim.ImageColor3 = UIKit.hex(art.Dim)

	-- Partie allumée entre deux hauteurs du cadre : une fenêtre sur la même image
	local function window(name: string): (Frame, (top: number, bottom: number) -> ())
		local clip = UIKit.frame(body, name, UDim2.new())
		clip.ClipsDescendants = true
		clip.ZIndex = 3
		local picture = image(clip, "Picture", "GaugeBamboo", pictureSize, 1)
		return clip,
			function(top: number, bottom: number)
				clip.Position = UDim2.fromOffset(0, top)
				clip.Size = UDim2.fromOffset(bodySize.X, math.max(bottom - top, 0))
				picture.Position = UDim2.fromOffset(pictureX, pictureY - top)
			end
	end
	local lit, setLit = window("Lit")
	local gold, setGold = window("Gold")
	local _, setFoot = window("Foot")
	local goldBottom = heightOf(goldFrom) + art.Node.Height / 2
	setGold(0, goldBottom)
	setFoot(heightOf(0), bodySize.Y)

	-- Sous la lame, le bambou est chauffé à blanc
	local heat = UIKit.frame(lit, "Heat", UDim2.fromOffset(art.Heat.Width, art.Heat.Height), "#FFFFFF")
	heat.AnchorPoint = Vector2.new(0.5, 0)
	heat.Position = UDim2.fromScale(0.5, 0)
	heat.ZIndex = 2
	local heatFade = Instance.new("UIGradient")
	heatFade.Rotation = 90
	heatFade.Transparency = NumberSequence.new(art.Heat.Transparency, 1)
	heatFade.Parent = heat

	-- La pointe dorée bat doucement, et plus fort quand la lame y passe
	local shine = UIKit.frame(gold, "Shine", UDim2.fromOffset(art.Heat.Width, look.Height), Theme.Colors.WarmWhite)
	shine.AnchorPoint = Vector2.new(0.5, 0)
	shine.Position = UDim2.new(0.5, 0, 0, art.Crown)
	shine.ZIndex = 2
	UIKit.corner(shine, art.Dome)

	local nodes: { { At: number, Flash: Frame } } = {}
	for _, tick in gauge.Ticks do
		local at = GaugeMath.positionOf(tick, gauge)
		if at > 0 then
			local flash = UIKit.frame(
				body,
				`Node{tick}`,
				UDim2.fromOffset(art.Node.Width, art.Node.Height),
				Theme.Colors.WarmWhite
			)
			flash.AnchorPoint = CENTER
			flash.Position = UDim2.new(0.5, 0, 0, heightOf(at))
			flash.BackgroundTransparency = 1
			flash.ZIndex = 4
			UIKit.corner(flash, art.Node.Height / 2)
			table.insert(nodes, { At = at, Flash = flash })
		end
	end

	local leaves: { Leaf } = {}
	for index, leaf in art.Leaves do
		local picture = image(
			body,
			`Leaf{index}`,
			"GaugeLeaf",
			UDim2.fromOffset(art.Leaf.X * leaf.Scale, art.Leaf.Y * leaf.Scale),
			1
		)
		picture.AnchorPoint = CENTER
		picture.ImageColor3 = UIKit.hex(leaf.Color)
		table.insert(leaves, { Image = picture, Angle = leaf.Angle, Phase = index * 1.7 })
	end

	-- Une feuille tourne autour de sa tige, plantée dans le bambou : Roblox tourne autour du centre, on déplace donc celui-ci
	local function placeLeaves(clock: number, wind: number)
		for index, leaf in leaves do
			local cfg = art.Leaves[index]
			local angle = leaf.Angle + math.sin(clock * art.Sway.Speed + leaf.Phase) * art.Sway.Degrees * wind
			local reach = art.Leaf.Y * cfg.Scale * art.LeafStem
			local radians = math.rad(angle)
			leaf.Image.Rotation = angle
			leaf.Image.Position =
				UDim2.new(0.5, cfg.X + math.sin(radians) * reach, 0, art.Crown + cfg.Y - math.cos(radians) * reach)
		end
	end

	-- La lame et les traces qu'elle laisse en bougeant
	local bladeCfg = look.Blade
	local bladeSize = UDim2.fromOffset(bladeCfg.Width, bladeCfg.Height)
	local ghosts: { ImageLabel } = {}
	for index, transparency in bladeCfg.Ghosts do
		local ghost = image(root, `Ghost{index}`, "GaugeBlade", bladeSize, 4)
		ghost.AnchorPoint = Vector2.new(0, 0.5)
		ghost.ImageTransparency = transparency
		table.insert(ghosts, ghost)
	end
	local blade = image(root, "Blade", "GaugeBlade", bladeSize, 6)
	blade.AnchorPoint = Vector2.new(0, 0.5)

	-- La coupe : rayons derrière, trait blanc devant ; toujours là, donc déjà chargés quand il les faut
	local rays = image(root, "Rays", "GaugeRays", UDim2.new(), 0)
	rays.AnchorPoint = CENTER
	rays.ImageColor3 = UIKit.hex(Theme.Colors.Energy)
	rays.ImageTransparency = 1
	local slash = image(root, "Slash", "GaugeSlash", UDim2.new(), 7)
	slash.AnchorPoint = CENTER
	slash.Rotation = cutLook.Tilt
	slash.ImageTransparency = 1
	local face = image(root, "Face", "GaugeCut", UDim2.new(), 3)
	face.AnchorPoint = CENTER
	face.Rotation = cutLook.Tilt
	face.Visible = false
	Preloader.add(Loading.Order.Screen, { dim, blade, rays, slash, face, leaves[1].Image })

	local halves: { CanvasGroup } = {}
	local particles: { Particle } = {}
	local flight: Flight? = nil
	local level = 0
	local clock = 0
	local serial = 0 -- une nouvelle jauge annule la fin de la coupe précédente
	local running = true

	local function clearCut()
		flight = nil
		for _, half in halves do
			half:Destroy()
		end
		table.clear(halves)
		for _, particle in particles do
			particle.Image:Destroy()
		end
		table.clear(particles)
	end

	-- Moitié du bambou de ce côté du trait de coupe : une copie, masquée par un dégradé en biais
	local function half(name: string, position: number, upper: boolean): CanvasGroup
		local group = Instance.new("CanvasGroup")
		group.Name = name
		group.BackgroundTransparency = 1
		group.Size = body.Size
		group.AnchorPoint = CENTER
		group.Position = UDim2.fromOffset(bodyAt.X.Offset + bodySize.X / 2, bodyAt.Y.Offset + bodySize.Y / 2)
		group.ZIndex = if upper then 4 else 2
		local copy = body:Clone()
		copy.Position = UDim2.new()
		copy.Visible = true
		for _, node in nodes do
			(copy:FindFirstChild(node.Flash.Name) :: Frame):Destroy()
		end
		if upper then
			-- Ce morceau va pivoter, et un cadre incliné ne découpe plus rien : la pointe allumée devient une image recadrée
			for _, piece in { "Lit", "Foot", "Gold" } do
				(copy:FindFirstChild(piece) :: Frame):Destroy()
			end
			local tall = goldBottom - pictureY
			local tip = image(copy, "Tip", "GaugeBamboo", UDim2.fromOffset(art.Image.X, tall), 3)
			tip.Position = UDim2.fromOffset(pictureX, pictureY)
			tip.ImageRectSize = Vector2.new(art.ImagePixels.X, math.round(tall * art.ImagePixels.Y / art.Image.Y))
		end
		copy.Parent = group

		-- Le dégradé est perpendiculaire au trait. Mesuré dans Studio : il va d'un bord à l'autre du cadre (haut et bas)
		-- en passant par son milieu, pas d'un coin à l'autre
		local tilt = math.rad(cutLook.Tilt)
		local normal = Vector2.new(-math.sin(tilt), math.cos(tilt))
		local span = bodySize.Y / normal.Y
		local offset = (heightOf(position) - bodySize.Y / 2) * normal.Y
		local at = math.clamp(0.5 + offset / span, 0.002, 0.997)
		local above, below = if upper then 0 else 1, if upper then 1 else 0
		local mask = Instance.new("UIGradient")
		mask.Rotation = 90 + cutLook.Tilt
		mask.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, above),
			NumberSequenceKeypoint.new(at, above),
			NumberSequenceKeypoint.new(at + 0.001, below),
			NumberSequenceKeypoint.new(1, below),
		})
		mask.Parent = group
		group.Parent = root
		table.insert(halves, group)
		return group
	end

	local function burst(id: string, count: number, size: Vector2, colors: { string }, y: number, power: number)
		local cfg = cutLook.Burst
		for index = 1, count do
			local angle = math.rad(math.random(cfg.From, cfg.To))
			local speed = power * (0.45 + math.random() * 0.55)
			local scale = 0.6 + math.random() * 0.5
			local picture = image(root, "Bit", id, UDim2.fromOffset(size.X * scale, size.Y * scale), 8)
			picture.AnchorPoint = CENTER
			picture.ImageColor3 = UIKit.hex(colors[(index - 1) % #colors + 1])
			picture.Rotation = math.random(0, 360)
			table.insert(particles, {
				Image = picture,
				X = look.Width * math.random(),
				Y = y,
				SpeedX = math.cos(angle) * speed,
				SpeedY = -math.sin(angle) * speed,
				Spin = (math.random() - 0.5) * 2 * cfg.Spin,
				Age = 0,
				Life = cfg.Life * (0.7 + math.random() * 0.3),
			})
		end
	end

	local bamboo = { Root = root } :: Bamboo

	function bamboo:Set(position: number, trail: { number }?)
		for _, node in nodes do
			if (level < node.At) ~= (position < node.At) then
				node.Flash.BackgroundTransparency = art.Node.Flash
				ease(node.Flash, art.Node.Seconds, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, true)
			end
		end
		level = position
		setLit(heightOf(position), heightOf(0))
		blade.Position = UDim2.new(0, bladeCfg.X, 1 - position, 0)
		for index, ghost in ghosts do
			local at = if trail then trail[index] else nil
			ghost.Visible = at ~= nil
			ghost.Position = UDim2.new(0, bladeCfg.X, 1 - (at or position), 0)
		end
	end

	function bamboo:Reset()
		serial += 1
		running = true
		clearCut()
		body.Visible = true
		body.Position = bodyAt
		face.Visible = false
		rays.ImageTransparency = 1
		slash.ImageTransparency = 1
		blade.ImageTransparency = 0
		blade.Rotation = 0
		bamboo:Set(0)
	end

	function bamboo:Ready()
		running = false
		body.Position = bodyAt
		bamboo:Set(level)
		ease(blade, cutLook.ReadySeconds, {
			Position = UDim2.new(0, bladeCfg.X + cutLook.ReadyPull, 1 - level, 0),
			Rotation = cutLook.Tilt / 2,
		}, Enum.EasingStyle.Quad, true)
	end

	function bamboo:Cut(position: number, exceptional: boolean)
		serial += 1
		local current = serial
		clearCut()
		bamboo:Set(position)
		local y = look.Height * (1 - position)
		local at = UDim2.new(0.5, 0, 0, y)
		local tone = Bamboo.toneAt(GaugeMath.valueAt(position, gauge))

		setLit(heightOf(position) - cutLook.LitOver, heightOf(0)) -- le trait est en biais : allumé jusqu'à son point haut
		local lower = half("Lower", position, false)
		local upper = half("Upper", position, true)
		body.Visible = false
		local upperAt = upper.Position
		local lowerAt = lower.Position

		-- Le sommet est arrondi : la coupe y est moins large
		local dome = math.clamp((art.Dome - y) / art.Dome, 0, 1)
		local wide = math.max(1 - (1 - math.sqrt(1 - dome * dome)) * art.Dome * 2 / look.Width, cutLook.FaceMin)
		face.Size = UDim2.fromOffset(cutLook.Face.X * wide, cutLook.Face.Y * wide)
		face.Position = at
		face.Visible = true
		local edge = UIKit.frame(
			upper,
			"Edge",
			UDim2.fromOffset(cutLook.Face.X * wide - look.Stroke * 2, look.Stroke * 2),
			Theme.Colors.Ink
		)
		edge.AnchorPoint = CENTER
		edge.Position = UDim2.new(0.5, 0, 0, heightOf(position))
		edge.Rotation = cutLook.Tilt
		edge.ZIndex = 9

		-- La lame traverse d'un coup, le trait reste
		blade.Rotation = cutLook.Tilt
		blade.Position = UDim2.new(0, bladeCfg.X + cutLook.ReadyPull, 1 - position, 0)
		ease(blade, cutLook.StrikeSeconds, {
			Position = UDim2.new(0, bladeCfg.X - cutLook.Reach, 1 - position, cutLook.Drop),
			ImageTransparency = 1,
		}, Enum.EasingStyle.Quad, true)
		local long = cutLook.Slash * (if exceptional then cutLook.ExceptionalSlash else 1)
		slash.Position = at
		slash.ImageTransparency = 0
		slash.ImageColor3 = UIKit.hex(if exceptional then Theme.Colors.Energy else Theme.Colors.WarmWhite)
		slash.Size = UDim2.fromOffset(long * 0.3, long * cutLook.SlashThick)
		ease(slash, cutLook.StrikeSeconds, {
			Size = UDim2.fromOffset(long, long * cutLook.SlashThick),
		}, Enum.EasingStyle.Quart, true)

		-- Un battement d'arrêt, puis les deux moitiés se séparent
		task.delay(cutLook.HoldSeconds, function()
			if serial ~= current then
				return
			end
			ease(slash, cutLook.FadeSeconds, {
				Size = UDim2.fromOffset(long * 1.15, 0),
				ImageTransparency = 1,
			}, Enum.EasingStyle.Quad, false)
			local fall = if exceptional then cutLook.Fly else cutLook.Fall
			ease(upper, cutLook.SlideSeconds, {
				Position = upperAt + UDim2.fromOffset(cutLook.Slide.X, cutLook.Slide.Y),
			}, Enum.EasingStyle.Quad, true)
			lower.Position = lowerAt + UDim2.fromOffset(cutLook.Recoil, 0)
			ease(lower, cutLook.FadeSeconds, { Position = lowerAt }, Enum.EasingStyle.Elastic, true)

			local share = GaugeMath.valueAt(position, gauge) / gauge.Max
			local count = math.floor(cutLook.Leaves.Min + (cutLook.Leaves.Max - cutLook.Leaves.Min) * share + 0.5)
			burst("GaugeLeaf", count, cutLook.LeafSize, { tone, art.Leaves[1].Color }, y, cutLook.Burst.Power)
			if exceptional then
				burst(
					"GaugeStar",
					cutLook.Stars,
					cutLook.StarSize,
					{ Theme.Colors.Energy, "#FFFFFF" },
					y,
					cutLook.Burst.Power * 1.3
				)
				rays.Position = at
				rays.Rotation = 0
				rays.Size = UDim2.fromOffset(cutLook.Rays * 0.3, cutLook.Rays * 0.3)
				rays.ImageTransparency = 0
				ease(rays, cutLook.RaysSeconds * 0.35, {
					Size = UDim2.fromOffset(cutLook.Rays, cutLook.Rays),
				}, Enum.EasingStyle.Back, true)
			end

			task.wait(cutLook.SlideSeconds)
			if serial ~= current then
				return
			end
			flight = {
				Group = upper,
				At = upperAt + UDim2.fromOffset(cutLook.Slide.X, cutLook.Slide.Y),
				Pivot = Vector2.new(0, (art.Crown + heightOf(position) - bodySize.Y) / 2),
				Move = fall,
				Up = exceptional,
				Age = 0,
			}
		end)
	end

	function bamboo:Step(dt: number)
		clock += dt
		local inGold = running and level > goldFrom
		placeLeaves(clock, if inGold then art.Sway.Gold else 1)
		local beat = (math.sin(clock * math.pi / art.Shine.Seconds) + 1) / 2
		shine.BackgroundTransparency = if inGold
			then art.Shine.Gold
			else art.Shine.Low + (art.Shine.High - art.Shine.Low) * beat
		if running then
			local shiver = if inGold then (math.random() - 0.5) * 2 * art.Shiver else 0
			body.Position = bodyAt + UDim2.fromOffset(shiver, 0)
		end

		local piece = flight
		if piece then
			piece.Age += dt
			local move = piece.Move
			local t = math.min(piece.Age / move.Seconds, 1)
			local rise = if piece.Up then 1 - (1 - t) ^ 2 else t * t
			local angle = math.rad(move.Turn * t)
			local pivot = piece.Pivot
			local turned = Vector2.new(
				pivot.X * math.cos(angle) - pivot.Y * math.sin(angle),
				pivot.X * math.sin(angle) + pivot.Y * math.cos(angle)
			)
			piece.Group.Rotation = move.Turn * t
			piece.Group.Position = piece.At
				+ UDim2.fromOffset(move.X * t + pivot.X - turned.X, move.Y * rise + pivot.Y - turned.Y)
			piece.Group.GroupTransparency = t ^ 3
		end
		if rays.ImageTransparency < 1 then
			rays.Rotation += cutLook.RaysSpin * dt
			rays.ImageTransparency = math.min(rays.ImageTransparency + dt / cutLook.RaysSeconds, 1)
		end
		for index = #particles, 1, -1 do
			local particle = particles[index]
			particle.Age += dt
			if particle.Age >= particle.Life then
				particle.Image:Destroy()
				table.remove(particles, index)
				continue
			end
			local drag = math.exp(-cutLook.Burst.Drag * dt)
			particle.SpeedX *= drag
			particle.SpeedY = particle.SpeedY * drag + cutLook.Burst.Gravity * dt
			particle.X += particle.SpeedX * dt
			particle.Y += particle.SpeedY * dt
			particle.Image.Position = UDim2.fromOffset(particle.X, particle.Y)
			particle.Image.Rotation += particle.Spin * dt
			particle.Image.ImageTransparency = math.clamp((particle.Age / particle.Life - 0.6) / 0.4, 0, 1)
		end
	end

	bamboo:Reset()
	placeLeaves(0, 1)
	return bamboo
end

return Bamboo
