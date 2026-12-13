--!strict
-- Œuf de l'espèce (doc 07 §C2) : son modèle fini, rangé dans la place sous
-- ReplicatedStorage/Assets/Eggs/<Id> (fabriqué par tools/stud) ; sinon un œuf PROVISOIRE en blocs
-- (Config/Provisional.Egg), à la couleur de la rareté. Il se pose en tournant sur lui-même, gonfle
-- puis se pose à sa nouvelle taille à chaque cran, tremble et se balance (il bascule autour de sa
-- base), se fissure, prend sa bande dorée, gonfle encore avant d'éclore, puis éclate (Stage.shatter).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local Provisional = require(ReplicatedStorage.Config.Provisional)
local Theme = require(ReplicatedStorage.Config.Theme)
local Blocks = require(ReplicatedStorage.Shared.Blocks)

export type Egg = {
	Model: Model,
	Root: BasePart,
	Height: number,
	Color: Color3, -- couleur principale de la coquille (éclats)
	Place: (self: Egg, feet: Vector3, turn: number?) -> (), -- turn : tour sur lui-même (radians)
	Tilt: (self: Egg, radians: number) -> (), -- bascule de côté, autour de la base
	Grow: (self: Egg, step: number) -> (), -- taille après `step` crans : gonfle au-delà, puis s'y pose
	Swell: (self: Egg, factor: number, seconds: number) -> (), -- gonfle avant d'éclore
	Crack: (self: Egg, index: number) -> (),
	GoldBand: (self: Egg) -> (),
	HatchCrack: (self: Egg) -> (),
	Destroy: (self: Egg) -> (),
}

type CrackSpec = { Size: { number }, Offset: { number }, Angle: number }

local BAND_SECONDS = 0.3

local Egg = {}

-- Œuf fini : une pièce « Shell » (pivot dessous), dont l'attribut `ShellHeight` donne la hauteur sans les
-- accessoires. Même montage que les blocs : racine ancrée, articulation « Bend » à la base.
local function finished(id: string, height: number, pivot: CFrame): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local eggs = assets and assets:FindFirstChild("Eggs")
	local asset = eggs and eggs:FindFirstChild(id)
	if not asset or not asset:IsA("Model") then
		return nil
	end
	local copy = asset:Clone()
	copy:ScaleTo(height / (tonumber(asset:GetAttribute("ShellHeight")) or height))
	copy:PivotTo(pivot)
	local shell = copy:FindFirstChild("Shell")
	if not shell or not shell:IsA("BasePart") then
		copy:Destroy()
		return nil
	end

	local model = Instance.new("Model")
	model.Name = "CaughtEgg"
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.one * 0.2
	root.CFrame = pivot
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CastShadow = false
	root.Parent = model
	model.PrimaryPart = root
	for _, part in copy:GetChildren() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.Parent = model
			if part ~= shell then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = shell
				weld.Part1 = part
				weld.Parent = part
			end
		end
	end
	local bend = Instance.new("Motor6D")
	bend.Name = "Bend"
	bend.Part0 = root
	bend.Part1 = shell
	bend.C1 = shell.CFrame:ToObjectSpace(pivot)
	bend.Parent = root
	copy:Destroy()
	return model
end

-- `pivot` : sous l'œuf, la face avant (-Z) vers la caméra
function Egg.new(animalId: string, rarity: string, height: number, pivot: CFrame): Egg
	local look = Provisional.Egg
	local cfg = Cinematic.Egg
	local main = Color3.fromHex(Theme.Rarity[rarity] or Theme.Rarity.Common)
	local dark = main:Lerp(Color3.new(0, 0, 0), look.Darken)
	local own = finished(animalId, height, pivot)
	local model = own
		or Blocks.build("CaughtEgg", look.Blocks :: any, pivot, {
			Scale = height,
			Colors = { Main = main, Light = main:Lerp(Color3.new(1, 1, 1), look.Lighten), Dark = dark, Band = dark },
			CanCollide = false,
		})
	local root = model.PrimaryPart :: BasePart
	local body = model:FindFirstChild(if own then "Shell" else "Body") :: BasePart
	local band = model:FindFirstChild("Band")
	local bend = root:FindFirstChild("Bend")
	local rotation = pivot.Rotation

	-- Fissures : cachées, soudées au corps, allumées une à une
	local function line(size: Vector3, at: CFrame): Part
		local part = Instance.new("Part")
		part.Name = "Crack"
		part.Size = size * height
		part.CFrame = pivot * (at.Rotation + at.Position * height)
		part.Material = Enum.Material.Neon
		part.Color = Color3.fromHex(look.CrackColor)
		part.Transparency = 1
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = body
		weld.Part1 = part
		weld.Parent = part
		part.Parent = model
		return part
	end
	local function block(spec: CrackSpec): { Part }
		local at = CFrame.new(spec.Offset[1], spec.Offset[2], spec.Offset[3])
		return {
			line(Vector3.new(spec.Size[1], spec.Size[2], spec.Size[3]), at * CFrame.Angles(0, 0, math.rad(spec.Angle))),
		}
	end
	-- Œuf fini : ligne brisée posée sur la coquille
	local function onShell(point: { number }): Vector3
		local shape = look.Finished
		local profile = shape.Profile
		local depth = profile[#profile][2]
		for index = 1, #profile - 1 do
			local a, b = profile[index], profile[index + 1]
			if point[2] <= b[1] then
				depth = a[2] + (b[2] - a[2]) * (point[2] - a[1]) / (b[1] - a[1])
				break
			end
		end
		return Vector3.new(point[1], point[2], -depth - shape.Out)
	end
	local function broken(points: { { number } }): { Part }
		local width = look.Finished.Width
		local parts = {}
		for index = 1, #points - 1 do
			local a, b = onShell(points[index]), onShell(points[index + 1])
			local span = (b - a).Magnitude
			parts[index] = line(Vector3.new(width, width, span + width / 2), CFrame.lookAt((a + b) / 2, b))
		end
		return parts
	end
	local cracks: { { Part } } = {}
	local hatch: { Part }
	if own then
		for index, points in look.Finished.Cracks do
			cracks[index] = broken(points)
		end
		hatch = broken(look.Finished.HatchCrack)
	else
		for index, spec in look.Cracks :: { CrackSpec } do
			cracks[index] = block(spec)
		end
		hatch = block(look.HatchCrack :: CrackSpec)
	end

	local scale = Instance.new("NumberValue")
	scale.Name = "Scale"
	scale.Value = 1
	scale.Changed:Connect(function(value: number)
		if model.Parent then
			model:ScaleTo(value)
		end
	end)
	scale.Parent = model

	local egg = { Model = model, Root = root, Height = height, Color = body.Color } :: Egg

	function egg:Place(feet: Vector3, turn: number?)
		root.CFrame = CFrame.new(feet) * CFrame.Angles(0, turn or 0, 0) * rotation
	end

	function egg:Tilt(radians: number)
		if bend and bend:IsA("Motor6D") then
			bend.C0 = CFrame.Angles(0, 0, radians)
		end
	end

	local growing: Tween? = nil
	local function tweenScale(value: number, seconds: number, style: Enum.EasingStyle): Tween
		if growing then
			growing:Cancel()
		end
		local tween =
			TweenService:Create(scale, TweenInfo.new(seconds, style, Enum.EasingDirection.Out), { Value = value })
		growing = tween
		tween:Play()
		return tween
	end

	function egg:Grow(step: number)
		local punch = cfg.Punch
		local size = 1 + step * cfg.StepGrow
		tweenScale(size * punch.Scale, punch.InSeconds, Enum.EasingStyle.Quad).Completed:Once(
			function(state: Enum.PlaybackState)
				if state == Enum.PlaybackState.Completed then
					tweenScale(size, punch.OutSeconds, Enum.EasingStyle.Back)
				end
			end
		)
	end

	function egg:Swell(factor: number, seconds: number)
		tweenScale(scale.Value * factor, seconds, Enum.EasingStyle.Quad)
	end

	function egg:Crack(index: number)
		for _, part in cracks[index] or {} do
			part.Transparency = 0
		end
	end

	function egg:GoldBand()
		if band and band:IsA("BasePart") then
			TweenService:Create(
				band,
				TweenInfo.new(BAND_SECONDS, Enum.EasingStyle.Quad),
				{ Color = Color3.fromHex(look.BandColor) }
			):Play()
		end
	end

	function egg:HatchCrack()
		for _, part in hatch do
			part.Transparency = 0
		end
	end

	function egg:Destroy()
		model:Destroy()
	end

	return egg
end

return Egg
