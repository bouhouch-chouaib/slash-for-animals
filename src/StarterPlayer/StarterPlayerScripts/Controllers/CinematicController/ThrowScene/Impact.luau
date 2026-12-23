--!strict
-- Images d'impact (Config/Impacts) : le monde s'efface une fraction de seconde derrière quelques dessins
-- d'encre aux couleurs de la lame, les acteurs en silhouette par-dessus, comme dans un anime.
-- Le fond est une plaque devant la caméra (les silhouettes, des Highlight, passent devant) ; les calques
-- « Front » sont dans l'écran, devant tout. Rien ne touche au résultat.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Impacts = require(ReplicatedStorage.Config.Impacts)

local Duotone = require(script.Parent.Parent.Parent.Duotone)
local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

export type Actor = { Model: Instance, Blade: boolean? }
export type Impact = {
	Zoom: number, -- champ de la caméra × …, pendant un dessin
	Roll: number, -- roulis en plus (radians)
	-- Prépare un moment : tout est là, presque invisible, pour que Roblox ait chargé les images
	Ready: (self: Impact, moment: string, actors: { Actor }, point: Vector3) -> (),
	Play: (self: Impact, moment: string, actors: { Actor }, point: Vector3) -> (),
	Step: (self: Impact) -> (), -- à chaque image, une fois la caméra posée
	Cut: (self: Impact) -> (),
	Destroy: (self: Impact) -> (),
}

local PLATE_AHEAD = 1.2 -- studs devant la caméra
local PLATE_PIXELS = 1080
local PLATE_MARGIN = 1.35 -- la plaque déborde de l'écran, encoches comprises
local WARM = 0.985 -- transparence des images en attente
local WIDE = 16 / 9 -- au-delà, un écran plus large agrandit moins les dessins
local HALF_SIZE = 4 -- « Half » : côté du carré qui recouvre la moitié de l'image

type Sheet = { Back: Frame, Holder: Frame, Front: Frame, Images: { { Item: GuiObject, Layer: Impacts.Layer } } }
type Plate = {
	Moment: string,
	Part: Part,
	Drawings: { Impacts.Drawing },
	Sheets: { Sheet },
	Bodies: { Highlight },
	Blades: { Highlight },
	Echoes: { { Model: Model, Highlight: Highlight, X: number, Y: number, Sheet: number, Base: CFrame } },
	Point: Vector3,
	Tall: number, -- hauteur de l'acteur principal (studs)
	StartedAt: number?, -- nil : en attente
	Shown: number,
}

local Impact = {}

-- `source` : d'autres dessins que ceux de la lame (éclosion de l'œuf)
function Impact.new(
	camera: Camera,
	gui: Instance,
	bladeId: string,
	source: ((moment: string) -> ({ Impacts.Drawing }, Impacts.Palette))?
): Impact
	local function drawingsOf(moment: string): ({ Impacts.Drawing }, Impacts.Palette)
		if source then
			return source(moment)
		end
		return Impacts.of(bladeId, moment)
	end
	local root = UIKit.frame(gui, "Impact", UDim2.fromScale(1, 1))
	root.ZIndex = 4
	local duotone = Duotone.new("ImpactTone")
	local plate: Plate? = nil
	local quiet: { Highlight } = {} -- contours du jeu éteints pendant la planche
	local impact = { Zoom = 1, Roll = 0 } :: Impact

	local function clear()
		impact.Zoom, impact.Roll = 1, 0
		duotone:Hide()
		for _, outline in quiet do
			outline.Enabled = true
		end
		table.clear(quiet)
		local old = plate
		if not old then
			return
		end
		plate = nil
		old.Part:Destroy() -- et ses Highlight
		for _, sheet in old.Sheets do
			sheet.Front:Destroy()
		end
		for _, echo in old.Echoes do
			echo.Model:Destroy()
		end
	end

	local function shape(layer: Impacts.Layer, parent: Instance, color: Color3): GuiObject
		local item: GuiObject
		if layer.Art == "Disc" or layer.Art == "Half" then
			item = Instance.new("Frame")
			item.BackgroundColor3 = color
			item.BorderSizePixel = 0
			item.BackgroundTransparency = WARM
			if layer.Art == "Disc" then
				local corner = Instance.new("UICorner")
				corner.CornerRadius = UDim.new(0.5, 0)
				corner.Parent = item
			end
		else
			local image = Instance.new("ImageLabel")
			image.BackgroundTransparency = 1
			image.Image = Impacts.Textures[layer.Art] or ""
			image.ImageColor3 = color
			image.ImageTransparency = WARM
			item = image
		end
		item.Name = layer.Art
		item.AnchorPoint = if layer.Art == "Half" then Vector2.new(0.5, 0) else Vector2.new(0.5, 0.5)
		item.Rotation = layer.Rot
		item.Parent = parent
		return item
	end

	local function silhouette(adornee: Instance, parent: Instance): Highlight
		local highlight = Instance.new("Highlight")
		highlight.Name = "ImpactSilhouette"
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.FillTransparency = 0
		highlight.OutlineTransparency = 0
		highlight.Adornee = adornee
		highlight.Enabled = false
		highlight.Parent = parent
		return highlight
	end

	-- Pose la plaque devant la caméra et les calques autour du point d'impact
	local function place(current: Plate)
		local view = camera.ViewportSize
		local high = 2 * PLATE_AHEAD * math.tan(math.rad(camera.FieldOfView) / 2) * PLATE_MARGIN
		current.Part.Size = Vector3.new(high * view.X / math.max(view.Y, 1), high, 0.05)
		current.Part.CFrame = camera.CFrame * CFrame.new(0, 0, -PLATE_AHEAD) * CFrame.Angles(0, math.pi, 0)
		local seen, ahead = camera:WorldToViewportPoint(current.Point)
		local x, y = 0.5, 0.5
		if ahead then
			x, y = seen.X / view.X, seen.Y / math.max(view.Y, 1)
		end
		local inPlate = UDim2.fromScale(0.5 + (x - 0.5) / PLATE_MARGIN, 0.5 + (y - 0.5) / PLATE_MARGIN)
		local drawing = current.Drawings[math.max(current.Shown, 1)]
		local share = if current.StartedAt
			then math.clamp((os.clock() - current.StartedAt) / Impacts.Seconds[current.Moment], 0, 1)
			else 0
		local from = 0
		for index = 1, current.Shown - 1 do
			from += current.Drawings[index].Hold
		end
		local a = math.clamp((share - from) / drawing.Hold, 0, 1)
		-- Les tailles sont en parts de la largeur d'un écran 16/9
		local wide = math.min(1, math.sqrt(WIDE * view.Y / view.X))
		for index, sheet in current.Sheets do
			if current.StartedAt and index ~= current.Shown then
				continue
			end
			for _, image in sheet.Images do
				local layer = image.Layer
				local size = layer.Size * wide * (1 + (layer.Grow or 0) * a)
				if layer.Art == "Half" then
					size = HALF_SIZE
				end
				local front = layer.Front == true
				image.Item.Position = if front then UDim2.fromScale(x, y) else inPlate
				-- En parts de la largeur de l'écran ; le carré garde sa forme (SizeConstraint)
				image.Item.SizeConstraint = Enum.SizeConstraint.RelativeXX
				image.Item.Size = UDim2.fromScale(
					size / (if front then 1 else PLATE_MARGIN),
					size / (if front then 1 else PLATE_MARGIN)
				)
				image.Item.Rotation = layer.Rot + (layer.Turn or 0) * a
			end
		end
		for _, echo in current.Echoes do
			local side = camera.CFrame.RightVector * echo.X + camera.CFrame.UpVector * echo.Y
			echo.Model:PivotTo(echo.Base + side * current.Tall)
		end
	end

	local function show(current: Plate, index: number)
		local drawing = current.Drawings[index]
		local _, palette = drawingsOf(current.Moment)
		local function ink(key: string?): Color3
			return UIKit.hex(palette[key or "Ink"] or palette.A)
		end
		current.Shown = index
		for number, sheet in current.Sheets do
			local on = number == index
			sheet.Holder.Visible = on
			sheet.Front.Visible = on
			if on then
				sheet.Back.BackgroundTransparency = if drawing.Real then 1 else 0
				for _, image in sheet.Images do
					local item = image.Item
					if item:IsA("ImageLabel") then
						item.ImageTransparency = 0
					else
						item.BackgroundTransparency = 0
					end
				end
			end
		end
		local cfg = Impacts.Duotone
		duotone:Show(if drawing.Real then ink(drawing.Real) else nil, cfg.Contrast, cfg.Brightness)
		for _, highlight in current.Bodies do
			highlight.Enabled = not drawing.Real
			highlight.FillColor = ink(drawing.Body)
			highlight.OutlineColor = ink(drawing.Edge or drawing.Body)
		end
		for _, highlight in current.Blades do
			highlight.Enabled = not drawing.Real
			highlight.FillColor = ink(drawing.Blade or "B")
			highlight.OutlineColor = ink(drawing.Edge or drawing.Blade or "B")
		end
		for _, echo in current.Echoes do
			echo.Highlight.Enabled = echo.Sheet == index
		end
		impact.Zoom = drawing.Zoom or 1
		impact.Roll = math.rad(drawing.Roll or 0)
	end

	function impact:Ready(moment: string, actors: { Actor }, point: Vector3)
		clear()
		local drawings, palette = drawingsOf(moment)
		if GuiService.ReducedMotionEnabled then
			drawings = { table.clone(drawings[#drawings]) } -- un seul dessin, sans éclairs
			drawings[1].Hold = 1
		end
		local part = Instance.new("Part")
		part.Name = "ImpactPlate"
		part.Transparency = 1
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		local view = camera.ViewportSize
		local surface = Instance.new("SurfaceGui")
		surface.Face = Enum.NormalId.Front
		surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		surface.CanvasSize = Vector2.new(PLATE_PIXELS * view.X / math.max(view.Y, 1), PLATE_PIXELS)
		surface.LightInfluence = 0
		surface.ClipsDescendants = true
		surface.Parent = part

		local current: Plate = {
			Moment = moment,
			Part = part,
			Drawings = drawings,
			Sheets = {},
			Bodies = {},
			Blades = {},
			Echoes = {},
			Point = point,
			Tall = 4,
			StartedAt = nil,
			Shown = 0,
		}
		for index, drawing in drawings do
			local holder = UIKit.frame(surface, `Drawing{index}`, UDim2.fromScale(1, 1), palette[drawing.Back])
			holder.BackgroundTransparency = 1
			local front = UIKit.frame(root, `Front{index}`, UDim2.fromScale(1, 1))
			local sheet: Sheet = { Back = holder, Holder = holder, Front = front, Images = {} }
			for order, layer in drawing.Layers do
				local item = shape(layer, if layer.Front then front else holder, UIKit.hex(palette[layer.Color]))
				item.ZIndex = order
				table.insert(sheet.Images, { Item = item, Layer = layer })
			end
			current.Sheets[index] = sheet
		end
		for _, actor in actors do
			local highlight = silhouette(actor.Model, part)
			table.insert(if actor.Blade then current.Blades else current.Bodies, highlight)
		end
		local main = actors[1].Model
		if main:IsA("Model") then
			local _, box = main:GetBoundingBox()
			current.Tall = box.Y
			for index, drawing in drawings do
				for _, echo in drawing.Echo or {} do
					local double = main:Clone()
					for _, item in double:GetDescendants() do
						if item:IsA("BasePart") then
							item.Anchored = true
							item.CanCollide = false
							item.CanQuery = false
						elseif item:IsA("LuaSourceContainer") or item:IsA("BillboardGui") or item:IsA("Highlight") then
							item:Destroy()
						end
					end
					double.Name = "ImpactEcho"
					-- Caché derrière la plaque : on n'en voit que la silhouette
					local highlight = silhouette(double, part)
					highlight.FillColor = UIKit.hex(palette[echo.Color])
					highlight.OutlineColor = highlight.FillColor
					table.insert(current.Echoes, {
						Model = double,
						Highlight = highlight,
						X = echo.X,
						Y = echo.Y,
						Sheet = index,
						Base = main:GetPivot(),
					})
				end
			end
		end
		plate = current
		place(current)
		part.Parent = Workspace
	end

	function impact:Play(moment: string, actors: { Actor }, point: Vector3)
		local current = plate
		if not current or current.Moment ~= moment or current.StartedAt then
			impact:Ready(moment, actors, point)
			current = plate
		end
		local now = current :: Plate
		now.Point = point
		for _, echo in now.Echoes do
			local main = actors[1].Model
			if main:IsA("Model") then
				echo.Base = main:GetPivot()
			end
			echo.Model.Parent = Workspace
		end
		-- Les contours du jeu se verraient à travers la plaque
		local function hush(outline: Instance?)
			if outline and outline:IsA("Highlight") and outline.Enabled then
				outline.Enabled = false
				table.insert(quiet, outline)
			end
		end
		for _, player in Players:GetPlayers() do
			hush(player.Character and player.Character:FindFirstChild("PlayerOutline"))
		end
		for _, actor in actors do
			hush(actor.Model:FindFirstChild("Outline"))
		end
		now.StartedAt = os.clock()
		show(now, 1)
		place(now)
	end

	function impact:Step()
		local current = plate
		if not current then
			return
		end
		local started = current.StartedAt
		if started then
			local share = (os.clock() - started) / Impacts.Seconds[current.Moment]
			if share >= 1 then
				clear()
				return
			end
			local index, sum = 1, 0
			for number, drawing in current.Drawings do
				sum += drawing.Hold
				index = number
				if share < sum then
					break
				end
			end
			if index ~= current.Shown then
				show(current, index)
			end
		end
		place(current)
	end
	function impact:Cut()
		clear()
	end
	function impact:Destroy()
		clear()
		duotone:Destroy()
		root:Destroy()
	end
	return impact
end

return Impact
