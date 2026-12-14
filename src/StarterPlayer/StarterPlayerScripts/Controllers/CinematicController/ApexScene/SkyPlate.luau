--!strict
-- Le ciel du palier 5 (Config/Apex) : un ruban tendu derrière tout, toujours face à la caméra, dont les couleurs
-- viennent de la hauteur du regard. On peut donc lever la tête, se retourner ou tomber sans jamais en voir le bord.
-- Il peut être fendu en deux, et porter des étoiles. Des Beams : Roblox les affiche même en qualité graphique basse,
-- mais il les y simplifie et ne garde que leurs deux bouts. D'où des tranches empilées, de deux couleurs chacune.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Apex = require(ReplicatedStorage.Config.Apex)
local BladeAuras = require(ReplicatedStorage.Config.BladeAuras)
local Choreo = require(ReplicatedStorage.Config.Choreo)

type Key = { At: number, Color: Color3 }
type Band = { Low: Attachment, High: Attachment, Beam: Beam }
export type Cut = { Dir: Vector3, Sky: string, Open: number } -- Dir : à l'horizontale, là où le ciel est fendu
export type SkyPlate = {
	-- `a` vers `b` selon `blend` (0 à 1) ; `stars` : 0 à 1
	Paint: (self: SkyPlate, camera: Camera, a: string, b: string, blend: number, stars: number, cut: Cut?) -> (),
	Destroy: (self: SkyPlate) -> (),
}

local SkyPlate = {}

local UP = Vector3.yAxis
local WHITE = Color3.fromHex("#FFF8EC")

local skies: { [string]: { Key } } = {}
for name, list in Apex.Skies do
	local keys: { Key } = {}
	for index, item in list do
		keys[index] = { At = item[1], Color = Color3.fromHex(item[2]) }
	end
	skies[name] = keys
end

local function colorAt(keys: { Key }, degrees: number): Color3
	local before = keys[1]
	for _, key in keys do
		if degrees < key.At then
			if key == before then
				return key.Color
			end
			return before.Color:Lerp(key.Color, (degrees - before.At) / (key.At - before.At))
		end
		before = key
	end
	return before.Color
end

local function ghost(name: string): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = Vector3.one
	part.CFrame = CFrame.identity
	return part
end

function SkyPlate.new(): SkyPlate
	local cfg = Apex.SkyPlate
	local part = ghost("ApexSky")
	local function ribbon(width: number, over: number): (Attachment, Attachment, Beam)
		local low, high = Instance.new("Attachment"), Instance.new("Attachment")
		low.Parent, high.Parent = part, part
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = low, high
		beam.Width0, beam.Width1 = width, width
		beam.FaceCamera = false -- posé à la main : un ruban décalé tournerait vers la caméra
		beam.LightInfluence = 0
		beam.Segments = 1
		beam.Transparency = NumberSequence.new(0)
		beam.ZOffset = over
		beam.Parent = part
		return low, high, beam
	end
	local function bands(): { Band }
		local made: { Band } = {}
		for index = 1, cfg.Bands do
			local low, high, beam = ribbon(cfg.Width, 0)
			made[index] = { Low = low, High = high, Beam = beam }
		end
		return made
	end
	local main, other = bands(), bands()
	local lowScar, highScar, scar = ribbon(0, 40) -- devant les deux ciels
	local lowCore, highCore, core = ribbon(0, 60)
	scar.Texture, core.Texture = Choreo.FxTextures.DashGlow, Choreo.FxTextures.DashGlow
	for _, beam in { scar, core } do
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureSpeed = 0
		beam.LightEmission = 0.4
		beam.Color = ColorSequence.new(WHITE)
	end

	-- Étoiles : des points très loin, fixes dans le monde
	local starCfg = Apex.Stars
	local dome = ghost("ApexStars")
	local rng = Random.new(5)
	local stars: { { Gui: BillboardGui, Image: ImageLabel } } = {}
	local reach = cfg.Distance * starCfg.Share
	for index = 1, starCfg.Count do
		local size = starCfg.Size[1] + (starCfg.Size[2] - starCfg.Size[1]) * rng:NextNumber() ^ 2
		local spot = Instance.new("Attachment")
		spot.Position = rng:NextUnitVector() * reach
		spot.Parent = dome
		-- Pas des Beams : si petits et si loin, Roblox ne les affiche pas en qualité basse
		local gui = Instance.new("BillboardGui")
		gui.Adornee = spot
		gui.Size = UDim2.fromScale(size, size)
		gui.LightInfluence = 0
		gui.Brightness = 2
		gui.Enabled = false
		gui.Parent = dome
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.Image = BladeAuras.Textures.Glow
		image.ImageColor3 = Color3.fromHex(starCfg.Colors[(index - 1) % #starCfg.Colors + 1])
		image.Parent = gui
		stars[index] = { Gui = gui, Image = image }
	end
	part.Parent = Workspace
	dome.Parent = Workspace

	local shown = 0
	local plate = {} :: SkyPlate
	function plate:Paint(camera: Camera, a: string, b: string, blend: number, strength: number, cut: Cut?)
		local frame, far = camera.CFrame, cfg.Distance
		local look, eye = frame.LookVector, frame.Position
		local across = look:Cross(UP)
		across = if across.Magnitude > 0.02 then across.Unit else frame.RightVector
		local over = across:Cross(look)
		local view = camera.ViewportSize
		-- Assez haut pour couvrir l'écran même penché
		local tall = far
			* math.tan(math.rad(camera.FieldOfView) / 2)
			* math.sqrt(1 + (view.X / math.max(view.Y, 1)) ^ 2)
			* cfg.Margin
		local center = eye + look * far

		local function paint(list: { Band }, first: { Key }, second: { Key })
			local function at(s: number): Color3
				local way = (look * far + over * (2 * s - 1) * tall).Unit
				local degrees = math.deg(math.asin(math.clamp(way.Y, -1, 1)))
				return colorAt(first, degrees):Lerp(colorAt(second, degrees), blend)
			end
			for index, band in list do
				band.Beam.Color = ColorSequence.new(at((index - 1) / #list), at(index / #list))
			end
		end
		paint(main, skies[a], skies[b])

		-- Fendu : deux rubans côte à côte, et la lumière entre eux
		local x, axis, side = 0, over, across
		local ahead = if cut then cut.Dir:Dot(look) else 0
		local split = cut ~= nil and ahead > 0.15
		if cut and split then
			x = far * cut.Dir:Dot(across) / ahead
			local tilt = math.rad(Apex.Scar.Tilt)
			axis = over * math.cos(tilt) + across * math.sin(tilt)
			side = across * math.cos(tilt) - over * math.sin(tilt)
			paint(other, skies[cut.Sky], skies[cut.Sky])
		end
		-- Aussi large que l'écran le demande : un grand angle penché en montre beaucoup
		local wide = math.max(cfg.Width, tall * 2)
		-- De `from` à `to` : parts de la hauteur, -1 en bas, 1 en haut
		local function place(
			first: Attachment,
			second: Attachment,
			offset: number,
			depth: number,
			from: number,
			to: number
		)
			local middle = center + across * x + side * offset - look * depth
			first.WorldCFrame = CFrame.fromMatrix(middle + axis * tall * from, axis, side) -- Y : le sens de sa largeur
			second.WorldCFrame = CFrame.fromMatrix(middle + axis * tall * to, axis, side)
		end
		local function stack(list: { Band }, offset: number, on: boolean)
			for index, band in list do
				band.Beam.Enabled = on
				band.Beam.Width0, band.Beam.Width1 = wide, wide
				if on then
					local low = 2 * (index - 1) / #list - 1
					place(band.Low, band.High, offset, 0, low, low + 2 / #list * 1.01) -- un rien de trop : pas de joint
				end
			end
		end
		scar.Enabled, core.Enabled = split, split
		if cut and split then
			stack(main, -wide / 2, true)
			stack(other, wide / 2, true)
			place(lowScar, highScar, 0, 6, -1, 1)
			place(lowCore, highCore, 0, 12, -1, 1)
			scar.Width0 = Apex.Scar.Width * cut.Open * 3
			scar.Width1 = scar.Width0
			core.Width0 = Apex.Scar.Core * cut.Open * 3
			core.Width1 = core.Width0
		else
			stack(main, 0, true)
			stack(other, 0, false)
		end

		dome.CFrame = CFrame.new(eye)
		if math.abs(strength - shown) > 0.04 or (strength <= 0) ~= (shown <= 0) then
			shown = strength
			for _, star in stars do
				star.Gui.Enabled = strength > 0
				star.Image.ImageTransparency = 1 - strength
			end
		end
	end
	function plate:Destroy()
		part:Destroy()
		dome:Destroy()
	end
	return plate
end

return SkyPlate
