--!strict
-- L'espace du palier 5 (Config/Apex) : la Terre en briques (Globe), son air, un soleil qui se lève derrière.
-- Quand la lame la frappe, l'éclat grandit et une onde de couleur recouvre le monde. Tout est local.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Apex = require(ReplicatedStorage.Config.Apex)
local BladeAuras = require(ReplicatedStorage.Config.BladeAuras)
local Bloom = require(script.Parent.Bloom)
local Globe = require(script.Parent.Globe)

export type Space = {
	Hit: Vector3, -- où la lame frappe
	At: (self: Space, v: Apex.Vec3) -> Vector3, -- { droite, haut, devant } → monde
	Sun: (self: Space, rise: number) -> (), -- 0 : sous l'horizon, 1 : levé
	Drift: (self: Space, t: number) -> (), -- les nuages glissent
	Strike: (self: Space) -> (), -- l'impact
	Step: (self: Space, since: number) -> (), -- secondes depuis l'impact
	Destroy: (self: Space) -> (),
}

local Space = {}

function Space.new(origin: Vector3, right: Vector3, ahead: Vector3, palette: Bloom.Palette, hero: string): Space
	local cfg = Apex.Space
	local up = Vector3.yAxis
	local folder = Instance.new("Folder")
	folder.Name = "ApexSpace"
	folder.Parent = Workspace
	local extras: { Instance } = {}
	local function at(v: Apex.Vec3): Vector3
		return origin + right * v[1] + up * v[2] + ahead * v[3]
	end
	local center, radius = at(cfg.Planet.At), cfg.Planet.Radius
	local strike = (right * cfg.Hit[1] + up * cfg.Hit[2] + ahead * cfg.Hit[3]).Unit
	local hit = center + strike * radius

	-- Les couleurs de la lame recouvrent le monde : d'abord celle qui tranche le plus sur la mer, puis l'autre
	local a, b, paper = Color3.fromHex(palette.A), Color3.fromHex(palette.B), Color3.fromHex(palette.Paper)
	local sea = Color3.fromHex(cfg.Ocean)
	local function apart(color: Color3): number
		return (Vector3.new(color.R, color.G, color.B) - Vector3.new(sea.R, sea.G, sea.B)).Magnitude
	end
	local hot, cold = a, b
	if apart(b) > apart(a) then
		hot, cold = b, a
	end
	if apart(cold) <= 0.6 then
		cold = hot:Lerp(paper, 0.55)
	end
	-- D'où on la regarde : les plans de l'espace, et le plongeon
	local eyes: { Vector3 } = { at(cfg.Rise.To) - center }
	for _, shot in Apex.Shots do
		if shot.On == "Space" then
			for _, eye in shot.Eye do
				table.insert(eyes, at(eye) - center)
			end
		end
	end
	local globe = Globe.new(center, radius, right, ahead, eyes, strike, {
		SeaFirst = hot,
		SeaLast = cold,
		LandFirst = paper,
		LandLast = { hot, paper, hot:Lerp(paper, 0.5) },
		Core = paper,
	}, folder)

	-- Une lueur ronde, en studs
	local function glow(
		position: Vector3,
		layers: { { Image: boolean, Color: string, Size: number, Tall: number?, Clear: number } }
	): Part
		local part = Bloom.ghost("Glow", position)
		for layer, look in layers do
			local gui = Instance.new("BillboardGui")
			gui.Size = UDim2.fromScale(look.Size, look.Tall or look.Size)
			gui.Brightness = 1.3
			gui.LightInfluence = 0
			gui.StudsOffset = Vector3.zAxis * layer * 6 -- assez écartées pour rester dans l'ordre, même de loin
			gui.Parent = part
			local item: GuiObject
			if look.Image then
				local image = Instance.new("ImageLabel")
				image.Image = BladeAuras.Textures.Glow
				image.ImageColor3 = Color3.fromHex(look.Color)
				image.ImageTransparency = look.Clear
				image.BackgroundTransparency = 1
				item = image
			else
				item = Instance.new("Frame")
				item.BackgroundColor3 = Color3.fromHex(look.Color)
				item.BorderSizePixel = 0
				local corner = Instance.new("UICorner")
				corner.CornerRadius = UDim.new(0.5, 0)
				corner.Parent = item
			end
			item.Size = UDim2.fromScale(1, 1)
			item.Parent = gui
		end
		part.Parent = folder
		return part
	end
	glow(center, { { Image = true, Color = cfg.Halo.Color, Size = radius * cfg.Halo.Size * 2, Clear = 0.1 } })
	local star = cfg.Sun
	local sun = glow(at(star.From), {
		{ Image = true, Color = star.Colors[3], Size = star.Size * star.Glow, Clear = 0.25 },
		{ Image = true, Color = star.Colors[2], Size = star.Size * star.Glow * 0.6, Clear = 0 },
		{ -- le trait de lumière qui traverse l'écran
			Image = true,
			Color = star.Colors[2],
			Size = star.Size * star.Flare[1],
			Tall = star.Size * star.Flare[2],
			Clear = 0.15,
		},
		{ Image = false, Color = star.Colors[1], Size = star.Size * 0.62, Clear = 0 },
	})

	local space = { Hit = hit } :: Space
	function space:At(v: Apex.Vec3): Vector3
		return at(v)
	end
	function space:Sun(rise: number)
		sun.Position = at(star.From):Lerp(at(star.To), rise)
	end
	function space:Strike()
		local bloom = cfg.Bloom
		table.insert(extras, Bloom.burst(hit + strike * 10, hero, palette, bloom.Size, bloom.Seconds * 1.5, 30))
		table.insert(extras, Bloom.pillar(hit, strike, palette, bloom.Beam.Width, bloom.Beam.Long, 1.2))
	end
	function space:Drift(t: number)
		globe:Drift(t)
	end
	function space:Step(since: number)
		if since >= 0 then
			globe:Wave(since)
		end
	end
	function space:Destroy()
		folder:Destroy()
		for _, item in extras do
			item:Destroy()
		end
	end
	space:Sun(0)
	return space
end

return Space
