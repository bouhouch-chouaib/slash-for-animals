--!strict
-- Panneau d'amélioration planté à côté de chaque mannequin (doc 02 §11) : « PAILLE > BOIS » et le prix, d'après
-- l'attribut DummyLevel du plot. Dessin commun avec le panneau de la base : UI/UpgradeSign.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dummies = require(ReplicatedStorage.Config.Dummies)
local Strings = require(ReplicatedStorage.Shared.Strings)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UpgradeSign = require(UI:WaitForChild("UpgradeSign"))

local Signs = {}

local sign: UpgradeSign.UpgradeSign? = nil

-- Mannequin suivant d'un plot (nil s'il a déjà le tout dernier)
function Signs.nextDummy(level: number): Dummies.Dummy?
	return Dummies.ByLevel[level + 1]
end

local function describe(plot: Model): UpgradeSign.Look
	local level = tonumber(plot:GetAttribute("DummyLevel")) or 0
	local current = Dummies.ByLevel[level]
	local nextDummy = Signs.nextDummy(level)
	if not nextDummy then
		-- Le tout dernier mannequin : juste son nom, plus rien à acheter
		return { Title = if current then Strings.get(`DummyShort.{current.Id}`) else "" }
	end
	local nextName = Strings.get(`DummyShort.{nextDummy.Id}`)
	return {
		Title = if current
			then Strings.get("Sign.Upgrade", { from = Strings.get(`DummyShort.{current.Id}`), to = nextName })
			else nextName,
		Price = nextDummy.Price,
	}
end

-- À appeler quand l'argent du joueur change
function Signs.refreshAll()
	if sign then
		sign:RefreshAll()
	end
end

-- Achat refusé : le panneau tressaute
function Signs.shake(plot: Model)
	if sign then
		sign:Shake(plot)
	end
end

-- `buy` : l'achat du mannequin suivant, le même que la touche E
function Signs.start(cash: () -> number, buy: () -> ())
	sign = UpgradeSign.new({
		Sign = "DummySign",
		Attribute = "DummyLevel",
		Describe = describe,
		Cash = cash,
		OnClick = buy,
		ClickDistance = Dummies.SignClickDistance,
	})
end

return Signs
