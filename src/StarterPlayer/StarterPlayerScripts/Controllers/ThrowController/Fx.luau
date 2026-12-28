--!strict
-- Petits effets du jeu : éclat d'étoiles et de brins (CinematicController/Toon/Loose), pop d'apparition.

local TweenService = game:GetService("TweenService")

local Loose = require(script.Parent.Parent.CinematicController.Toon.Loose)

local Fx = {}

-- Étoiles et brins qui partent d'un point, de la couleur donnée
function Fx.burst(position: Vector3, color: Color3, count: number, size: number)
	Loose.sparks(position, color, count, size)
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
