--!strict
-- Aura manga de la lame lancée (Config/LancerTiers.Aura, images de tools/vfx/throw_aura.py) : elle s'allume autour de
-- la lame encore en main, éclate quand elle part, puis file avec elle. Deux dessins de la même flamme, de côté et de
-- derrière, en fondu selon l'angle de la caméra. Teintée à la couleur de la lame. Local, rangé par Destroy.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LancerTiers = require(ReplicatedStorage.Config.LancerTiers)

local DEPTH = 0.05
local HIDDEN = 0.985 -- presque invisible : les images se chargent avant qu'on les voie

-- Où est la lame : son milieu, le sens de la pointe, sa longueur (studs)
export type Place = () -> (Vector3, Vector3, number)
export type Aura = {
	Light: (self: Aura, seconds: number) -> (), -- elle s'allume en autant
	Burst: (self: Aura) -> (), -- la lame part : elle éclate, puis se resserre
	SetShown: (self: Aura, shown: boolean) -> (),
	Destroy: (self: Aura) -> (),
}

type Card = { Part: Part, Labels: { ImageLabel }, Columns: number, Cell: { number } }

local BladeAuraFx = {}

local function smooth(range: { number }, x: number): number
	local t = math.clamp((x - range[1]) / (range[2] - range[1]), 0, 1)
	return t * t * (3 - 2 * t)
end

local function newCard(look: LancerTiers.AuraSheet, faces: { Enum.NormalId }, tint: Color3, parent: Instance): Card
	local part = Instance.new("Part")
	part.Name = "ThrowAura"
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = Vector3.new(1, 1, DEPTH)
	local labels: { ImageLabel } = {}
	for _, face in faces do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(look.Cell[1], look.Cell[2])
		gui.LightInfluence = 0
		gui.Brightness = LancerTiers.Aura.Brightness
		for index, image in look.Images do
			local label = Instance.new("ImageLabel")
			label.BackgroundTransparency = 1
			label.Size = UDim2.fromScale(1, 1)
			label.Image = image
			label.ImageColor3 = if index == 1 then tint else Color3.new(1, 1, 1)
			label.ImageRectSize = Vector2.new(look.Cell[1], look.Cell[2])
			label.ZIndex = index
			label.Parent = gui
			table.insert(labels, label)
		end
		gui.Parent = part
	end
	part.Parent = parent
	return { Part = part, Labels = labels, Columns = look.Columns, Cell = look.Cell }
end

local function show(card: Card, frame: number, transparency: number)
	local at = Vector2.new(frame % card.Columns * card.Cell[1], frame // card.Columns * card.Cell[2])
	for _, label in card.Labels do
		label.ImageRectOffset = at
		label.ImageTransparency = transparency
	end
end

-- `size` : taille du palier (Flight.Aura)
function BladeAuraFx.new(camera: Camera, tint: Color3, size: number, place: Place): Aura
	local cfg = LancerTiers.Aura
	local folder = Instance.new("Folder")
	folder.Name = "ThrowAura"
	folder.Parent = Workspace
	local side = newCard(cfg.Side, { Enum.NormalId.Front }, tint, folder)
	local back = newCard(cfg.Back, { Enum.NormalId.Front, Enum.NormalId.Back }, tint, folder)

	local lit, lightAt, lightSeconds = false, 0, 1
	local burstAt = -math.huge
	local shown = true
	local bornAt = os.clock()

	local connection = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local middle, way, reach = place()
		local grown = if lit then 1 - (1 - math.clamp((now - lightAt) / lightSeconds, 0, 1)) ^ 3 else 0
		local pop = 1 + cfg.Burst.Grow * (1 - math.clamp((now - burstAt) / cfg.Burst.Seconds, 0, 1)) ^ 2
		if not (lit and shown) then
			-- Chargement des images : devant la caméra, presque invisibles
			local ahead = camera.CFrame * CFrame.new(0, 0, -3) * CFrame.Angles(0, math.pi, 0)
			side.Part.CFrame, back.Part.CFrame = ahead, ahead
			show(side, 0, if lit then 1 else HIDDEN)
			show(back, 0, if lit then 1 else HIDDEN)
			return
		end
		local frame = math.floor((now - bornAt) * cfg.Rate) % (cfg.Side.Columns * cfg.Side.Rows)
		local toCamera = camera.CFrame.Position - middle
		local view = if toCamera.Magnitude > 0.01 then toCamera.Unit else Vector3.yAxis
		local facing = math.abs(view:Dot(way))

		-- De côté : la carte tourne autour de la lame pour rester face à la caméra
		local unit = reach / cfg.Blade * size
		local swell = math.max(grown * pop, DEPTH)
		local long = math.min(unit, (reach + cfg.Tail) / cfg.Drawn) * swell
		local tall = math.min(unit, cfg.Tall) * swell
		local normal = view - way * view:Dot(way)
		if normal.Magnitude < 0.01 then
			normal = way:Cross(Vector3.xAxis)
		end
		normal = normal.Unit
		side.Part.Size = Vector3.new(long * 2, tall, DEPTH)
		local nose = middle + way * (reach / 2 + long * cfg.NoseAhead)
		-- La droite de l'image est −X, face avant −Z vers la caméra
		side.Part.CFrame = CFrame.fromMatrix(nose - way * long * cfg.Nose, -way, normal:Cross(way), -normal)
		show(side, frame, smooth(cfg.SideFade, facing))

		-- De derrière : une couronne en travers de la lame
		local wide = tall * cfg.BackSize
		back.Part.Size = Vector3.new(wide, wide, DEPTH)
		local up = if math.abs(way.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
		back.Part.CFrame = CFrame.lookAlong(middle - way * reach * cfg.BackAt, way, up)
		show(back, frame, 1 - smooth(cfg.BackFade, facing))
	end)

	local aura = {} :: Aura
	function aura:Light(seconds: number)
		lit, lightAt, lightSeconds = true, os.clock(), math.max(seconds, 0.01)
	end
	function aura:Burst()
		if not lit then
			aura:Light(0)
		end
		burstAt = os.clock()
	end
	function aura:SetShown(on: boolean)
		shown = on
	end
	function aura:Destroy()
		connection:Disconnect()
		folder:Destroy()
	end
	return aura
end

return BladeAuraFx
