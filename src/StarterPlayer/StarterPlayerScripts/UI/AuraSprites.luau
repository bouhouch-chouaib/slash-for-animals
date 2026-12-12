--!strict
-- Aura d'une lame dans une carte du shop (Config/BladeAuras, mêmes réglages qu'en main). Un
-- ViewportFrame n'affiche ni particules ni lumières : on simule les particules dans le monde du
-- cadre et on les dessine en images, projetées par sa caméra. Celles qui naissent derrière la lame
-- passent derrière elle. Les deux lumières (Wisps) sont un chapelet serré d'images douces posées sur
-- leur chemin récent. La nappe d'un élément (Sheath) est couchée derrière la lame, le long de son axe.
-- Un halo de la couleur de la lumière bat derrière la lame.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BladeAuras = require(ReplicatedStorage.Config.BladeAuras)
local BladeAssets = require(ReplicatedStorage.Shared.BladeAssets)
local BladeAura = require(ReplicatedStorage.Shared.BladeAura)

local SPEED_JITTER = 1e-3
local MAX_STEP = 0.05 -- une image trop longue ne doit pas vider d'un coup toute l'émission
local HALO_SIZE = 1.9 -- diamètre du halo (part de la longueur de la lame)
local HALO_TRANSPARENCY = 0.35

export type Sprites = {
	SetRunning: (self: Sprites, on: boolean) -> (),
	Destroy: (self: Sprites) -> (),
}

type Particle = {
	Label: ImageLabel,
	Layer: BladeAuras.Layer,
	Colors: { Color3 },
	Position: Vector3, -- dans le monde du cadre ; dans le repère de la lame si Locked
	Velocity: Vector3,
	Age: number,
	Life: number,
	Turn: number,
	Scale: number,
}

type Source = {
	Layer: BladeAuras.Layer,
	Colors: { Color3 },
	Center: Vector3,
	Size: Vector3,
	Debt: number, -- fraction de particule en attente
}

type Dot = { Label: ImageLabel, Index: number, Alpha: number, Head: boolean }

local AuraSprites = {}

-- Grossissement d'une couche dans la carte (Config/BladeAuras.Shop)
local function scaleOf(layer: BladeAuras.Layer): number
	local cfg = BladeAuras.Shop
	local small = not layer.Locked and math.max(table.unpack(layer.Size)) < cfg.SmallBelow
	return if small then cfg.SmallScale else cfg.SizeScale
end

local rng = Random.new()

local function along(values: { number }, alpha: number): number
	local at = alpha * (#values - 1) + 1
	local low = math.clamp(math.floor(at), 1, #values)
	local high = math.min(low + 1, #values)
	return values[low] + (values[high] - values[low]) * (at - low)
end

local function colorAlong(colors: { Color3 }, alpha: number): Color3
	local at = alpha * (#colors - 1) + 1
	local low = math.clamp(math.floor(at), 1, #colors)
	local high = math.min(low + 1, #colors)
	return colors[low]:Lerp(colors[high], at - low)
end

local function layerFrame(viewport: ViewportFrame, name: string, zIndex: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(1, 1)
	frame.ZIndex = zIndex
	frame.Parent = viewport.Parent
	return frame
end

-- `pivot` : place actuelle de la lame dans le cadre. nil si cette lame n'a pas d'aura
function AuraSprites.attach(viewport: ViewportFrame, id: string, pivot: () -> CFrame): Sprites?
	local aura = BladeAura.find(id)
	local _, tip = BladeAssets.span(id)
	if not aura or not tip then
		return nil
	end
	local cfg = BladeAuras.Shop
	local behind = layerFrame(viewport, "AuraBehind", viewport.ZIndex - 1)
	local front = layerFrame(viewport, "AuraFront", viewport.ZIndex + 1)

	local sources: { Source } = {}
	for _, layer in aura.Layers do
		local center, size = BladeAura.region(aura, layer, tip)
		local colors = {}
		for _, hex in layer.Color do
			table.insert(colors, Color3.fromHex(hex))
		end
		table.insert(sources, { Layer = layer, Colors = colors, Center = center, Size = size, Debt = rng:NextNumber() })
	end

	-- Les deux lumières : de la tête (1) au bout de la traînée
	local dots: { Dot } = {}
	local wisps = aura.Wisps
	local wispLow, wispHigh = 0, 0
	if wisps then
		wispLow, wispHigh = BladeAura.wispSpan(wisps, tip)
		for index, hexes in wisps.Colors do
			local colors = {}
			for _, hex in hexes do
				table.insert(colors, Color3.fromHex(hex))
			end
			for rank = BladeAuras.Wisp.ShopDots, 1, -1 do
				local alpha = (rank - 1) / (BladeAuras.Wisp.ShopDots - 1)
				local image = Instance.new("ImageLabel")
				image.Name = "Wisp"
				image.BackgroundTransparency = 1
				image.AnchorPoint = Vector2.new(0.5, 0.5)
				image.Image = if rank == 1 then BladeAuras.Textures.Glow else BladeAuras.Textures.Halo
				image.ImageColor3 = if rank == 1 then colors[1] else colorAlong(colors, alpha)
				image.ImageTransparency = if rank == 1 then 0 else 0.35 + 0.65 * alpha
				image.ZIndex = 2
				table.insert(dots, { Label = image, Index = index, Alpha = alpha, Head = rank == 1 })
			end
		end
	end

	-- Nappe animée : un seul dessin, centré sur la lame
	local sheath = aura.Sheath
	local slices: { { Holder: Frame, Labels: { ImageLabel } } } = {}
	local flipped = false
	local function newHolder(): Frame
		local holder = Instance.new("Frame")
		holder.Name = "Sheath"
		holder.BackgroundTransparency = 1
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.ZIndex = 3
		holder.Parent = behind
		return holder
	end
	-- La même vue en bout de lame (Sheath.End), pour quand la lame tourne sur elle-même
	local ending: { Sheath: BladeAuras.Sheath, Holder: Frame, Labels: { ImageLabel }, At: Vector3 }? = nil
	-- Le calque de devant (Sheath.Over) : au-dessus de la lame
	local over: { Sheath: BladeAuras.Sheath, Holder: Frame, Labels: { ImageLabel } }? = nil
	if sheath then
		for index = 1, sheath.Slices do
			local holder = newHolder()
			table.insert(slices, { Holder = holder, Labels = BladeAura.sheathLabels(sheath, holder, index) })
		end
		local view, cfgEnd = BladeAura.sheathEnd(sheath), sheath.End
		if view and cfgEnd then
			local holder = newHolder()
			ending = {
				Sheath = view,
				Holder = holder,
				Labels = BladeAura.sheathLabels(view, holder, 1),
				At = Vector3.new(0, cfgEnd.At, 0),
			}
		end
		local ahead = BladeAura.sheathOver(sheath)
		if ahead then
			local holder = newHolder()
			holder.Parent = front
			over = { Sheath = ahead, Holder = holder, Labels = BladeAura.sheathLabels(ahead, holder, 1) }
		end
	end

	local halo: ImageLabel? = nil
	local shine = aura.Light
	if shine then
		local image = Instance.new("ImageLabel")
		image.Name = "Halo"
		image.BackgroundTransparency = 1
		image.Image = BladeAuras.Textures.Halo
		image.ImageColor3 = Color3.fromHex(shine.Color)
		image.AnchorPoint = Vector2.new(0.5, 0.5)
		image.ZIndex = 0
		image.Parent = behind
		halo = image
	end

	local particles: { Particle } = {}
	local pool: { ImageLabel } = {}
	local connection: RBXScriptConnection? = nil

	-- Position à l'écran (parts du cadre), taille d'un stud (part de la hauteur) et profondeur
	local function project(camera: Camera, point: Vector3): (number, number, number, number)
		local seen = camera.CFrame:PointToObjectSpace(point)
		local depth = math.max(-seen.Z, 0.1)
		local perStud = 1 / (2 * math.tan(math.rad(camera.FieldOfView / 2)) * depth)
		local size = viewport.AbsoluteSize
		local aspect = if size.Y > 0 then size.X / size.Y else 1
		return 0.5 + seen.X * perStud / aspect, 0.5 - seen.Y * perStud, perStud, depth
	end

	-- `ago` : naissance il y a tant de secondes (plusieurs naissances par image)
	local function spawnOne(source: Source, at: CFrame, ago: number)
		local layer = source.Layer
		local half = source.Size / 2
		local localPoint = source.Center
			+ Vector3.new(
				rng:NextNumber(-half.X, half.X),
				rng:NextNumber(-half.Y, half.Y),
				rng:NextNumber(-half.Z, half.Z)
			)
		local world = at * localPoint
		local label = table.remove(pool)
		if not label then
			label = Instance.new("ImageLabel")
			label.BackgroundTransparency = 1
			label.AnchorPoint = Vector2.new(0.5, 0.5)
		end
		local sprite = label :: ImageLabel
		sprite.Image = BladeAuras.Textures[layer.Texture]
		sprite.Parent = front
		local colors = source.Colors
		if layer.Mix then
			colors = { colors[rng:NextInteger(1, #colors)] }
		end
		table.insert(particles, {
			Label = sprite,
			Layer = layer,
			Colors = colors,
			Position = if layer.Locked then localPoint else world,
			Velocity = rng:NextUnitVector() * rng:NextNumber(layer.Speed[1], layer.Speed[2] + SPEED_JITTER),
			Age = ago,
			Life = rng:NextNumber(layer.Lifetime[1], layer.Lifetime[2]),
			Scale = scaleOf(layer),
			Turn = if layer.Upright then 0 else rng:NextNumber(0, 360),
		})
	end

	local function step(rawDt: number)
		local camera = viewport.CurrentCamera
		if not camera or not viewport:IsDescendantOf(game) then
			return
		end
		-- Carte hors de la partie visible du carrousel : rien à dessiner
		local scroll = viewport:FindFirstAncestorOfClass("ScrollingFrame")
		if scroll then
			local left = viewport.AbsolutePosition.X - scroll.AbsolutePosition.X
			if left > scroll.AbsoluteSize.X or left + viewport.AbsoluteSize.X < 0 then
				return
			end
		end
		local dt = math.min(rawDt, MAX_STEP)
		local now = os.clock()
		local at = pivot()
		local middle = at * Vector3.new(0, tip * 0.5, 0)
		local midX, midY, midStud, midDepth = project(camera, middle)
		local size = viewport.AbsoluteSize
		local aspect = if size.Y > 0 then size.X / size.Y else 1

		if halo and shine then
			local beat = 1 + 0.08 * math.sin(now * (shine.Pulse or 0.3) * math.pi * 2)
			local height = tip * HALO_SIZE * midStud * beat
			halo.Position = UDim2.fromScale(midX, midY)
			halo.Size = UDim2.fromScale(height / aspect, height)
			halo.ImageTransparency = HALO_TRANSPARENCY
		end

		if wisps then
			for _, dot in dots do
				local point = BladeAura.wispPoint(wisps, dot.Index, wispLow, wispHigh, now - dot.Alpha * wisps.Tail)
				local x, y, stud, depth = project(camera, at * point)
				local width = if dot.Head then 1.1 else 1 - 0.8 * dot.Alpha
				local height = wisps.Size * width * cfg.SizeScale * stud
				dot.Label.Position = UDim2.fromScale(x, y)
				dot.Label.Size = UDim2.fromScale(height / aspect, height)
				dot.Label.Parent = if depth > midDepth then behind else front
			end
		end

		if sheath then
			-- Couchée le long de la lame telle que la caméra la voit : raccourcie quand la lame fuit
			local frame = BladeAura.sheathFrame(sheath, now)
			local height = BladeAura.sheathHeight(sheath) * midStud
			local base = at * BladeAura.sheathMount(sheath)
			local x1, y1 = project(camera, base * BladeAura.sheathPoint(sheath, 0))
			local tipX, tipY = project(camera, base * BladeAura.sheathPoint(sheath, sheath.Slices))
			local runX, runY = (tipX - x1) * aspect, tipY - y1
			-- Côté voulu pour le haut du dessin, à l'écran : le ciel, ou le dos de la lame (faux, kukri)
			local skyX, skyY = 0, -1
			if sheath.Mount or sheath.Spine then
				local footX, footY = project(camera, base.Position)
				local backX, backY = project(camera, base * Vector3.zAxis)
				skyX, skyY = (backX - footX) * aspect, backY - footY
			end
			local run = math.max(math.sqrt(runX ^ 2 + runY ^ 2), 1e-3)
			local rise = (runY * skyX - runX * skyY) / run
			flipped = BladeAura.sheathFlip(sheath, flipped, rise / math.max(math.sqrt(skyX ^ 2 + skyY ^ 2), 1e-3))
			height *= BladeAura.sheathTall(sheath, rise / midStud)
			for index, slice in slices do
				local x2, y2 = project(camera, base * BladeAura.sheathPoint(sheath, index))
				local across, down = (x2 - x1) * aspect, y2 - y1
				local wide, shift = BladeAura.sheathSpill(sheath, index)
				slice.Holder.Position = UDim2.fromScale(x1 + (x2 - x1) * (0.5 + shift), y1 + (y2 - y1) * (0.5 + shift))
				slice.Holder.Size = UDim2.fromScale(wide * math.sqrt(across ^ 2 + down ^ 2) / aspect, height)
				slice.Holder.Rotation = math.deg(math.atan2(down, across))
				BladeAura.showSheath(sheath, slice.Labels, frame, index, flipped)
				if over and index == 1 then
					over.Holder.Position = slice.Holder.Position
					over.Holder.Size = slice.Holder.Size
					over.Holder.Rotation = slice.Holder.Rotation
					BladeAura.showSheath(over.Sheath, over.Labels, frame, 1, flipped)
				end
				x1, y1 = x2, y2
			end
			if ending then
				local root = base * ending.At
				local x, y, stud = project(camera, root)
				local tall = BladeAura.sheathHeight(ending.Sheath) * stud
				ending.Holder.Position = UDim2.fromScale(x, y)
				ending.Holder.Size = UDim2.fromScale(ending.Sheath.Width * stud / aspect, tall)
				ending.Holder.Rotation = math.deg(math.atan2(skyX, -skyY))
				BladeAura.showSheath(ending.Sheath, ending.Labels, frame, 1, false)
				local view = (camera.CFrame.Position - root).Unit
				local share = BladeAura.sheathEndShare(sheath, math.abs(view:Dot(base.UpVector)))
				BladeAura.fadeSheath(ending.Labels, share)
				for _, slice in slices do
					BladeAura.fadeSheath(slice.Labels, 1 - share)
				end
			end
		end

		for _, source in sources do
			local rate = source.Layer.Rate * cfg.RateScale
			source.Debt += rate * dt
			while source.Debt >= 1 do
				source.Debt -= 1
				if #particles < cfg.MaxSprites then
					local ago = source.Debt / rate
					spawnOne(source, at, ago)
				end
			end
		end

		for index = #particles, 1, -1 do
			local particle = particles[index]
			local layer = particle.Layer
			particle.Age += dt
			local alpha = particle.Age / particle.Life
			if alpha >= 1 then
				particle.Label.Parent = nil
				table.insert(pool, particle.Label)
				particles[index] = particles[#particles]
				particles[#particles] = nil
				continue
			end
			particle.Velocity += Vector3.new(0, layer.Rise * dt, 0)
			particle.Position += particle.Velocity * dt
			local x, y, stud = project(camera, if layer.Locked then at * particle.Position else particle.Position)
			local height = along(layer.Size, alpha) * particle.Scale * stud
			local label = particle.Label
			label.Position = UDim2.fromScale(x, y)
			label.Size = UDim2.fromScale(height / aspect, height)
			label.Rotation = particle.Turn + layer.Spin * particle.Age
			label.ImageColor3 = colorAlong(particle.Colors, alpha)
			local shown = if alpha < layer.FadeIn
				then alpha / layer.FadeIn
				else 1 - (alpha - layer.FadeIn) / (1 - layer.FadeIn)
			label.ImageTransparency = 1 - (1 - layer.Transparency) * shown
		end
	end

	local sprites = {} :: Sprites
	function sprites:SetRunning(on: boolean)
		if on and not connection then
			connection = RunService.RenderStepped:Connect(step)
		elseif not on and connection then
			connection:Disconnect()
			connection = nil
		end
	end
	function sprites:Destroy()
		sprites:SetRunning(false)
		behind:Destroy()
		front:Destroy()
		for _, label in pool do
			label:Destroy()
		end
		for _, dot in dots do
			dot.Label:Destroy()
		end
	end
	viewport.Destroying:Once(function()
		sprites:Destroy()
	end)
	return sprites
end

return AuraSprites
