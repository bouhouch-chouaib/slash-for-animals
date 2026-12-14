--!strict
-- Qui attaque (doc 02 §8) : la lame seule en mode Lancer, déjà en vol ; le joueur en plein vol en mode Sniper.
-- Les deux finissent par la scène de leur lame (ThrowScene).
-- Gestes PROVISOIRES (set Light) jusqu'à l'étape 9 bis.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local HeldBlade = require(script.Parent.Parent.TrainingController.Blade)
local Swing = require(script.Parent.Parent.TrainingController.Swing)

export type Attacker = {
	Held: HeldBlade.Handle?, -- la vraie lame, pour les lancers (ThrowScene)
	From: Vector3?, -- mode Lancer : elle est déjà en vol et arrive de là
	Place: (self: Attacker, position: Vector3, direction: Vector3, dt: number) -> (),
	Position: (self: Attacker) -> Vector3,
	Strike: (self: Attacker, index: number, seconds: number) -> (), -- un coup part (geste)
	Rest: (self: Attacker) -> (), -- l'attaque est finie
	Destroy: (self: Attacker) -> (),
}

local LEAN = math.rad(-20) -- le joueur fend l'air penché en avant
local SWING_INTERVAL = 0.3

local Attacker = {}

-- Mode Lancer : la vraie lame, déjà en vol, arrive de `from` ; le joueur est resté sur la plateforme
function Attacker.thrown(held: HeldBlade.Handle, from: Vector3): Attacker
	local spin = 0
	local rate = Cinematic.Attack.BladeSpin * math.pi * 2
	local frame = CFrame.new(from)
	local attacker = { Held = held, From = from } :: Attacker

	-- Seulement si cette lame n'a pas sa scène (ThrowScene) : elle tournoie d'un coup à l'autre
	function attacker:Place(position: Vector3, _direction: Vector3, dt: number)
		if spin == 0 then
			held:Fly(function()
				return frame
			end, math.huge)
		end
		spin += dt * rate
		frame = CFrame.new(position) * CFrame.Angles(spin, 0, 0)
	end
	function attacker:Position(): Vector3
		return from
	end
	function attacker:Strike() end
	function attacker:Rest()
		held:SetSwinging(false)
		held:SetScale(1)
		held:Catch()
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
