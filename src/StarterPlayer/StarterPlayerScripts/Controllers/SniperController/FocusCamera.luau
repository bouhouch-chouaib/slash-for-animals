--!strict
-- Caméra de la visée Sniper (Config/SniperFocus.Camera) : la 1re personne glisse au ralenti, respire, suit
-- un peu le viseur et se resserre sur l'animal survolé sans que le point visé bouge à l'écran, comme une
-- lunette. Au clic, elle fond sur la proie.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Focus = require(ReplicatedStorage.Config.SniperFocus)

export type FocusCamera = {
	-- `pointer` : viseur à l'écran, en demi-hauteurs depuis le centre, y vers le haut
	Aim: (self: FocusCamera, dt: number, eye: Vector3, look: Vector3, pointer: Vector2, onTarget: boolean) -> (),
	-- Fond sur la proie. `elapsed` : temps depuis le clic ; `center` et `height` : son milieu et sa hauteur
	Strike: (self: FocusCamera, elapsed: number, center: Vector3, height: number) -> (),
	StrikeFrom: (self: FocusCamera) -> (),
}

local FocusCamera = {}

-- Part du chemin à faire cette image pour un suivi amorti, quelle que soit la cadence
local function follow(speed: number, dt: number): number
	return 1 - math.exp(-speed * dt)
end

-- `fov` : champ de la visée (Launch.Sniper.Focus.Fov), celui pour lequel le serveur a placé les animaux
function FocusCamera.new(camera: Camera, fov: number): FocusCamera
	local cfg, enter, lock = Focus.Camera, Focus.Enter, Focus.Lock
	local clock = 0
	local aim = Vector2.zero -- viseur suivi en douceur
	local zoom = 1 -- part du champ gardée
	local strikeFrame, strikeFov = camera.CFrame, fov

	local scope = {} :: FocusCamera

	function scope:Aim(dt: number, eye: Vector3, look: Vector3, pointer: Vector2, onTarget: boolean)
		clock += dt
		aim = aim:Lerp(pointer, follow(cfg.Follow, dt))
		zoom += ((if onTarget then cfg.HoverFov else 1) - zoom) * follow(cfg.Zoom, dt)

		local breath = math.rad(cfg.Breath.Degrees)
		local turn = clock / cfg.Breath.Seconds * math.pi * 2
		local pan = math.rad(cfg.Pan)
		local base = CFrame.lookAt(eye, look)
			* CFrame.Angles(
				math.sin(turn) * breath + aim.Y * pan,
				math.sin(turn * 0.5 + 1) * breath * 0.7 - aim.X * pan,
				math.sin(turn * 0.37) * breath * 0.5
			)

		-- Ouverture : le champ arrive large et se resserre d'un coup
		local open = math.clamp(clock / enter.Settle, 0, 1)
		local settle = (1 - open) ^ 4
		local shown = (fov + (enter.WideFov - fov) * settle) * zoom

		-- Même rayon sous le viseur avec ce champ qu'avec celui de la visée
		local wide, tight = math.tan(math.rad(fov) / 2), math.tan(math.rad(shown) / 2)
		local wanted = Vector3.new(aim.X * wide, aim.Y * wide, -1).Unit
		local seen = Vector3.new(aim.X * tight, aim.Y * tight, -1).Unit
		camera.CFrame = base * CFrame.fromRotationBetweenVectors(seen, wanted)
		camera.FieldOfView = shown
	end

	function scope:StrikeFrom()
		strikeFrame, strikeFov = camera.CFrame, camera.FieldOfView
	end

	function scope:Strike(elapsed: number, center: Vector3, height: number)
		local blend = 1 - (1 - math.clamp(elapsed / lock.ZoomSeconds, 0, 1)) ^ 4
		local eye = strikeFrame.Position
		local distance = (center - eye).Magnitude
		local close = math.max(lock.MinFov, math.deg(2 * math.atan(height / lock.Fill / 2 / distance)))
		local drift = 1 + (lock.Drift - 1) * math.clamp(elapsed / lock.Seconds, 0, 1)
		camera.CFrame = strikeFrame:Lerp(CFrame.lookAt(eye, center - Vector3.new(0, height * lock.Low, 0)), blend)
		camera.FieldOfView = strikeFov + (close * drift - strikeFov) * blend
	end

	return scope
end

return FocusCamera
