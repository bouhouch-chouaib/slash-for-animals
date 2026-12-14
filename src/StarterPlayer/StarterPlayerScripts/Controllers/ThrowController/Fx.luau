--!strict
-- Petits effets PROVISOIRES du lancer : éclat de cubes à l'impact, pop d'apparition.
-- Remplacés par les VFX du doc 07 §3 (VoxelBurst, étincelles) à l'étape 10.

local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local BURST_SECONDS = 0.7
local BURST_SPEED = 26

local Fx = {}

-- Cubes qui giclent d'un point, de la couleur donnée
function Fx.burst(position: Vector3, color: Color3, count: number, size: number)
	for _ = 1, count do
		local cube = Instance.new("Part")
		cube.Name = "Burst"
		cube.Size = Vector3.one * size * (0.6 + math.random() * 0.8)
		cube.Color = color
		cube.Material = Enum.Material.SmoothPlastic
		cube.CanCollide = false
		cube.CanQuery = false
		cube.CanTouch = false
		cube.CastShadow = false
		cube.CFrame = CFrame.new(position) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		cube.Parent = Workspace
		local direction = Vector3.new(math.random() - 0.5, 0.4 + math.random() * 0.8, math.random() - 0.5).Unit
		cube.AssemblyLinearVelocity = direction * BURST_SPEED * (0.5 + math.random() * 0.7)
		cube.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 30
		TweenService:Create(
			cube,
			TweenInfo.new(BURST_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Transparency = 1 }
		):Play()
		Debris:AddItem(cube, BURST_SECONDS)
	end
end

-- Fait grossir un modèle de presque rien à sa taille (apparition), ou l'inverse. `full` : échelle pleine (1 par défaut)
function Fx.pop(model: Model, seconds: number, appear: boolean, full: number?)
	local whole = full or 1
	local value = Instance.new("NumberValue")
	value.Value = if appear then 0.05 else whole
	local connection = value.Changed:Connect(function(scale: number)
		if model.Parent then
			model:ScaleTo(math.max(scale, 0.05))
		end
	end)
	if appear then
		model:ScaleTo(0.05)
	end
	local tween = TweenService:Create(
		value,
		TweenInfo.new(
			seconds,
			Enum.EasingStyle.Back,
			if appear then Enum.EasingDirection.Out else Enum.EasingDirection.In
		),
		{ Value = if appear then whole else 0.05 }
	)
	tween.Completed:Once(function()
		connection:Disconnect()
		value:Destroy()
	end)
	tween:Play()
end

return Fx
