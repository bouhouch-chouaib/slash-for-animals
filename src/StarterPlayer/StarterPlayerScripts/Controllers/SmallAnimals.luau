--!strict
-- Réglage « Petits animaux » (Paramètres) : chez ce joueur seulement, les animaux des bases et ceux que portent les
-- joueurs sont ramenés à une petite taille, pour y voir clair quand la base est pleine de géants. Le couloir et
-- l'éclosion gardent les vraies tailles, et l'animal n'est pas changé. Réglages : Config/Plot.SmallAnimals.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local cfg = require(ReplicatedStorage.Config.Plot).SmallAnimals
local DataController = require(script.Parent.DataController)

local SmallAnimals = {}

-- Échelle à laquelle montrer un animal de cette hauteur (1 = sa vraie taille)
function SmallAnimals.scale(height: number): number
	local settings = DataController:Get("Settings")
	local on = type(settings) == "table" and settings.SmallAnimals == true
	return if on then math.min(cfg.Height / height, 1) else 1
end

-- À appeler à chaque image : mène l'animal en douceur à l'échelle voulue, et rend son échelle actuelle
function SmallAnimals.step(model: Model, current: number, height: number, dt: number): number
	local goal = SmallAnimals.scale(height)
	if goal == current then
		return current
	end
	local most = cfg.PerSecond * dt
	local left = math.log(goal / current)
	local scale = if math.abs(left) <= most then goal else current * math.exp(math.clamp(left, -most, most))
	model:ScaleTo(scale)
	return scale
end

return SmallAnimals
