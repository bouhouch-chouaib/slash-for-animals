--!strict
-- Qui porte les coups pendant l'attaque (doc 02 §8) : la lame seule en mode Lancer, qui
-- tournoie ; le joueur en plein vol en mode Sniper. La cinématique les déplace de la même façon.
-- Gestes PROVISOIRES (set Light) jusqu'à l'étape 9 bis.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local Projectile = require(script.Parent.Parent.ThrowController.Projectile)
local HeldBlade = require(script.Parent.Parent.TrainingController.Blade)
local Swing = require(script.Parent.Parent.TrainingController.Swing)

export type Attacker = {
	Held: HeldBlade.Handle?, -- la lame en main (mode Sniper), pour les lancers (ThrowScene)
	Place: (self: Attacker, position: Vector3, direction: Vector3, dt: number) -> (),
	Position: (self: Attacker) -> Vector3,
	Strike: (self: Attacker, index: number, seconds: number) -> (), -- un coup part (geste)
	Rest: (self: Attacker) -> (), -- l'attaque est finie
	Destroy: (self: Attacker) -> (),
}

local LEAN = math.rad(-20) -- le joueur fend l'air penché en avant
local SWING_INTERVAL = 0.3

local Attacker = {}

-- Mode Lancer : la lame lancée continue seule, en tournoyant
function Attacker.blade(projectile: Projectile.Projectile): Attacker
	local spin = 0
	local rate = Cinematic.Attack.BladeSpin * math.pi * 2
	local attacker = {} :: Attacker

	function attacker:Place(position: Vector3, _direction: Vector3, dt: number)
		spin += dt * rate
		projectile:Place(position, spin)
	end
	function attacker:Position(): Vector3
		return projectile:Position()
	end
	function attacker:Strike() end
	function attacker:Rest()
		projectile:SetVisible(false)
	end
	function attacker:Destroy() end

	return attacker
end

-- Mode Sniper : le joueur (racine ancrée par SniperController), lame en main. `stand` : où il
-- se pose à la fin, à côté de l'animal.
function Attacker.player(character: Model, root: BasePart, stand: CFrame): Attacker
	local held = HeldBlade.equipCurrent(character)
	if held then
		held:SetSwinging(true)
	end
	local swing: Swing.Handle? = nil -- au premier coup : un lancer (ThrowScene) pose le corps lui-même
	local attacker = { Held = held } :: Attacker

	function attacker:Place(position: Vector3, direction: Vector3, _dt: number)
		local flat = Vector3.new(direction.X, 0, direction.Z)
		if flat.Magnitude < 0.01 then
			flat = root.CFrame.LookVector
		end
		root.CFrame = CFrame.lookAt(position, position + flat) * CFrame.Angles(LEAN, 0, 0)
	end
	function attacker:Position(): Vector3
		return root.Position
	end
	function attacker:Strike(index: number, _seconds: number)
		swing = swing or Swing.attach(character, Cinematic.Attack.DashSeconds / 2, SWING_INTERVAL)
		if swing then
			swing:Strike((index - 1) % Swing.Count + 1)
		end
	end
	function attacker:Rest()
		root.CFrame = stand
		if held then
			held:SetSwinging(false)
		end
	end
	function attacker:Destroy()
		if swing then
			swing:Destroy()
			swing = nil
		end
		if held then
			held:Destroy()
			held = nil
			attacker.Held = nil
		end
	end

	return attacker
end

return Attacker
