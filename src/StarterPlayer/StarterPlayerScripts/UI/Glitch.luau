--!strict
-- Glitch d'un modèle (animaux mystère et leur œuf, doc 07 §C4) : pendant une rafale, l'image saute. Le vrai modèle est
-- caché et remplacé par des copies : ses pièces, décalées de côté par tranches de hauteur, deux fantômes cyan et
-- rouge, et des pixels autour. On ne touche ni à ses articulations ni à sa taille : ses animations continuent.
-- Réglages : Config/Mystery.Glitch.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Mystery = require(ReplicatedStorage.Config.Mystery)

export type Glitch = {
	Burst: (self: Glitch, seconds: number) -> (),
	Appear: (self: Glitch, seconds: number) -> (), -- il se forme, tranche après tranche
	Vanish: (self: Glitch, seconds: number, done: () -> ()) -> (), -- il se défait ; à `done` de le détruire
	Calm: (self: Glitch) -> (), -- arrête la rafale en cours, il redevient normal
	Destroy: (self: Glitch) -> (),
}

type Piece = { Part: BasePart, Copy: BasePart, Ghosts: { BasePart } }
type Mode = "Burst" | "Appear" | "Vanish"

local FOLDER_NAME = "Glitches"
local AWAY = CFrame.new(0, -2000, 0) -- les copies qu'on ne voit pas attendent là

local Glitch = {}

local rng = Random.new()

local function colors(hexes: { string }): { Color3 }
	local list = {}
	for index, hex in hexes do
		list[index] = Color3.fromHex(hex)
	end
	return list
end

local cfg = Mystery.Glitch
local ghostColors = colors(cfg.Ghost.Colors)
local pixelColors = colors(cfg.Pixels.Colors)

local function container(): Instance
	local found = Workspace:FindFirstChild(FOLDER_NAME)
	if found then
		return found
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = Workspace
	return folder
end

local function inert(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.LocalTransparencyModifier = 0
	part.CFrame = AWAY
end

-- Copie d'une pièce, sans ses articulations ; `tint` : fantôme de cette couleur
local function copyOf(part: BasePart, tint: Color3?): BasePart
	local copy = part:Clone()
	for _, child in copy:GetChildren() do
		if tint or not (child:IsA("SurfaceAppearance") or child:IsA("Texture") or child:IsA("Decal")) then
			child:Destroy()
		end
	end
	inert(copy)
	if tint then
		if copy:IsA("MeshPart") then
			copy.TextureID = ""
		end
		copy.Material = Enum.Material.Neon
		copy.Color = tint
		copy.Transparency = cfg.Ghost.Transparency
	end
	return copy
end

-- `idle` : il bugue aussi tout seul de temps en temps (Config/Mystery.Glitch.Every)
function Glitch.attach(model: Model, idle: boolean): Glitch
	local glitch = {} :: Glitch
	local folder: Folder? = nil
	local pieces: { Piece } = {}
	local pixels: { Part } = {}
	local mode: Mode? = nil
	local startAt, endAt, frameAt = 0, 0, 0
	local finished: (() -> ())? = nil
	local hidden = false
	local seen = false -- le modèle a été posé quelque part : sans parent, il est détruit
	local idleAt = os.clock() + rng:NextNumber(cfg.Every[1], cfg.Every[2])

	-- Les copies ne sont faites qu'à la première rafale
	local function build()
		if folder then
			return
		end
		local into = Instance.new("Folder")
		into.Name = model.Name
		local tall = model:GetExtentsSize().Y
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") and part.Transparency < 1 then
				local ghosts = {}
				if math.max(part.Size.X, part.Size.Y, part.Size.Z) > tall * cfg.Ghost.MinSize then
					for index, color in ghostColors do
						ghosts[index] = copyOf(part, color)
						ghosts[index].Parent = into
					end
				end
				local copy = copyOf(part)
				copy.Parent = into
				table.insert(pieces, { Part = part, Copy = copy, Ghosts = ghosts })
			end
		end
		for index = 1, cfg.Pixels.Count do
			local pixel = Instance.new("Part")
			pixel.Name = "Pixel"
			pixel.Material = Enum.Material.Neon
			inert(pixel)
			pixel.Parent = into
			pixels[index] = pixel
		end
		folder = into
	end

	local function setHidden(on: boolean)
		if on == hidden then
			return
		end
		hidden = on
		for _, piece in pieces do
			-- Un éclat de coquille déjà tombé reste visible
			local hide = on and piece.Part:IsDescendantOf(model)
			piece.Part.LocalTransparencyModifier = if hide then 1 else 0
		end
	end

	local function clean()
		setHidden(false)
		if folder then
			folder.Parent = nil
		end
	end

	-- Une image cassée ; `presence` : part des tranches qu'on voit
	local function broken(presence: number)
		local into = folder
		local camera = Workspace.CurrentCamera
		if not into or not camera then
			return
		end
		local box, size = model:GetBoundingBox()
		local tall = math.max(size.Y, 0.1)
		local low = box.Position.Y - tall / 2
		local side = camera.CFrame.RightVector
		local shifts, shows = {}, {}
		for band = 0, cfg.Bands do
			-- Une tranche sur deux reste presque en place : on reconnaît encore l'animal
			local most = if rng:NextNumber() < 0.5 then cfg.Shift else cfg.Shift * 0.2
			shifts[band] = side * rng:NextNumber(-most, most) * tall
			shows[band] = rng:NextNumber() < presence
		end
		local split = side * cfg.Split * tall * rng:NextNumber(0.5, 1)
		local back = camera.CFrame.LookVector * cfg.Ghost.Back * tall
		setHidden(true)
		for _, piece in pieces do
			local part = piece.Part
			-- Une pièce partie (éclat de coquille) ou cachée par une scène n'a plus de copie
			local band = math.clamp(math.floor((part.Position.Y - low) / tall * cfg.Bands), 0, cfg.Bands)
			local shown = shows[band] and part.Transparency < 1 and part:IsDescendantOf(model)
			local at = part.CFrame + shifts[band]
			piece.Copy.Size = part.Size
			piece.Copy.CFrame = if shown then at else AWAY
			for index, ghost in piece.Ghosts do
				ghost.Size = part.Size
				ghost.CFrame = if shown then at + back + split * (if index == 1 then 1 else -1) else AWAY
			end
		end
		local px = cfg.Pixels
		for _, pixel in pixels do
			local edge = rng:NextNumber(px.Size[1], px.Size[2]) * tall
			pixel.Size = Vector3.one * edge
			pixel.Color = pixelColors[rng:NextInteger(1, #pixelColors)]
			local out = side * rng:NextNumber(-px.Spread, px.Spread) * math.max(size.X, size.Z, tall * 0.6)
			pixel.CFrame = CFrame.new(box.Position + out + Vector3.yAxis * rng:NextNumber(-0.5, 0.6) * tall)
		end
		into.Parent = container()
	end

	local function begin(new: Mode, seconds: number)
		build()
		mode = new
		startAt = os.clock()
		endAt = startAt + seconds
		frameAt = 0
	end

	local connection: RBXScriptConnection? = nil
	function glitch:Destroy()
		if connection then
			connection:Disconnect()
			connection = nil
		end
		mode = nil
		setHidden(false)
		if folder then
			folder:Destroy()
			folder = nil
		end
		table.clear(pieces)
	end

	connection = RunService.RenderStepped:Connect(function()
		if not model.Parent then
			if seen then
				glitch:Destroy()
			end
			return
		end
		seen = true
		local now = os.clock()
		if not mode then
			if idle and now >= idleAt then
				idleAt = now + rng:NextNumber(cfg.Every[1], cfg.Every[2])
				local camera = Workspace.CurrentCamera
				if camera and (camera.CFrame.Position - model:GetPivot().Position).Magnitude < cfg.MaxDistance then
					begin("Burst", rng:NextNumber(cfg.Burst[1], cfg.Burst[2]))
				end
			end
			return
		end
		if now >= endAt then
			local ended, done = mode, finished
			mode, finished = nil, nil
			if ended == "Vanish" then
				-- Il reste caché jusqu'à sa destruction
				if folder then
					folder.Parent = nil
				end
				if done then
					done()
				end
			else
				clean()
			end
			return
		end
		if not model:IsDescendantOf(Workspace) then
			clean() -- le couloir est caché par une scène
			return
		end
		if now < frameAt then
			return
		end
		frameAt = now + cfg.Frame
		local alpha = (now - startAt) / (endAt - startAt)
		if mode == "Burst" then
			if rng:NextNumber() < cfg.Clean then
				clean()
			else
				broken(1)
			end
		else
			broken(if mode == "Appear" then 0.15 + 0.85 * alpha else 1 - 0.9 * alpha)
		end
	end)

	function glitch:Burst(seconds: number)
		if mode ~= "Vanish" and mode ~= "Appear" then
			begin("Burst", seconds)
		end
	end

	function glitch:Appear(seconds: number)
		begin("Appear", seconds)
		setHidden(true)
	end

	function glitch:Vanish(seconds: number, done: () -> ())
		finished = done
		begin("Vanish", seconds)
	end

	function glitch:Calm()
		if mode == "Burst" or mode == "Appear" then
			mode = nil
			clean()
		end
	end

	return glitch
end

return Glitch
