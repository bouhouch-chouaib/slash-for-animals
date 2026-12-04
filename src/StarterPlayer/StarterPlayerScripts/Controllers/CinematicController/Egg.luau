--!strict
-- Œuf PROVISOIRE en blocs (Config/Provisional.Egg), à la couleur de la rareté de l'espèce en
-- attendant les œufs recolorés de l'étape 9 (doc 07 §C2). Il se pose, grossit à chaque cran de
-- taille, tremble (il bascule autour de sa base), se fissure, prend sa bande dorée, puis éclate
-- (Stage.shatter).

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
	Place: (self: Egg, feet: Vector3) -> (),
	Tilt: (self: Egg, radians: number) -> (), -- bascule de côté, autour de la base
	Grow: (self: Egg, step: number) -> (), -- taille après `step` crans
	Crack: (self: Egg, index: number) -> (),
	GoldBand: (self: Egg) -> (),
	HatchCrack: (self: Egg) -> (),
	Destroy: (self: Egg) -> (),
}

type CrackSpec = { Size: { number }, Offset: { number }, Angle: number }

local BAND_SECONDS = 0.3

local Egg = {}

-- `pivot` : sous l'œuf, la face avant (-Z) vers la caméra
function Egg.new(rarity: string, height: number, pivot: CFrame): Egg
	local look = Provisional.Egg
	local cfg = Cinematic.Egg
	local main = Color3.fromHex(Theme.Rarity[rarity] or Theme.Rarity.Common)
	local dark = main:Lerp(Color3.new(0, 0, 0), look.Darken)
	local model = Blocks.build("CaughtEgg", look.Blocks :: any, pivot, {
		Scale = height,
		Colors = { Main = main, Light = main:Lerp(Color3.new(1, 1, 1), look.Lighten), Dark = dark, Band = dark },
		CanCollide = false,
	})
	local root = model.PrimaryPart :: BasePart
	local body = model:FindFirstChild("Body") :: BasePart
	local band = model:FindFirstChild("Band")
	local bend = root:FindFirstChild("Bend")
	local rotation = pivot.Rotation

	-- Fissures : cachées, soudées au corps, allumées une à une
	local function crack(spec: CrackSpec): Part
		local part = Instance.new("Part")
		part.Name = "Crack"
		part.Size = Vector3.new(spec.Size[1], spec.Size[2], spec.Size[3]) * height
		part.CFrame = pivot
			* CFrame.new(Vector3.new(spec.Offset[1], spec.Offset[2], spec.Offset[3]) * height)
			* CFrame.Angles(0, 0, math.rad(spec.Angle))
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
	local cracks: { Part } = {}
	for index, spec in look.Cracks :: { CrackSpec } do
		cracks[index] = crack(spec)
	end
	local hatch = crack(look.HatchCrack :: CrackSpec)

	local scale = Instance.new("NumberValue")
	scale.Name = "Scale"
	scale.Value = 1
	scale.Changed:Connect(function(value: number)
		if model.Parent then
			model:ScaleTo(value)
		end
	end)
	scale.Parent = model

	local egg = { Model = model, Root = root, Height = height } :: Egg

	function egg:Place(feet: Vector3)
		root.CFrame = CFrame.new(feet) * rotation
	end

	function egg:Tilt(radians: number)
		if bend and bend:IsA("Motor6D") then
			bend.C0 = CFrame.Angles(0, 0, radians)
		end
	end

	function egg:Grow(step: number)
		TweenService:Create(
			scale,
			TweenInfo.new(cfg.GrowSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Value = 1 + step * cfg.StepGrow }
		):Play()
	end

	function egg:Crack(index: number)
		local part = cracks[index]
		if part then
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
		hatch.Transparency = 0
	end

	function egg:Destroy()
		model:Destroy()
	end

	return egg
end

return Egg
