--!strict
-- Caméra de l'entraînement (Config/Choreo.Camera) : elle part derrière l'épaule, puis change de
-- cadrage toutes les quelques phrases en glissant de l'un à l'autre (épaule, rasant de côté,
-- plongée large, trois-quarts). Par-dessus : elle suit un peu le corps, dérive lentement autour de
-- l'action, s'ouvre pendant les ruées, donne un petit coup de zoom à chaque impact et un plus grand
-- quand la bulle x2 est cliquée. Les secousses (CameraShake) s'ajoutent à la fin.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Choreo = require(ReplicatedStorage.Config.Choreo)
local CameraShake = require(script.Parent.Parent.CameraShake)
local UIKit = require(
	game:GetService("Players").LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit")
)

export type Handle = {
	Phrase: (self: Handle) -> (), -- une phrase commence
	Hit: (self: Handle, boosted: boolean, heavy: boolean) -> (), -- impact sur le mannequin
	Punch: (self: Handle) -> (), -- bulle x2 cliquée
	Power: (self: Handle, fov: number, punch: boolean) -> (), -- palier de puissance : champ ouvert en plus
	Stop: (self: Handle) -> (), -- fin de séance : rend le champ de vision d'avant
}

type Angle = { Back: number, Side: number, Height: number, LookUp: number, Focus: number, Fov: number }

local KEYS = { "Back", "Side", "Height", "LookUp", "Focus", "Fov" }

local TrainingCamera = {}

local function copy(angle: Angle): Angle
	return {
		Back = angle.Back,
		Side = angle.Side,
		Height = angle.Height,
		LookUp = angle.LookUp,
		Focus = angle.Focus,
		Fov = angle.Fov,
	}
end

-- `stand` : mise en garde (regarde le mannequin), `fight` : place de combat du mannequin,
-- `body` : partie du corps suivie (le bassin bouge dans l'animation, la racine reste ancrée)
function TrainingCamera.start(camera: Camera, stand: CFrame, fight: CFrame, body: () -> BasePart?): Handle
	local cfg = Choreo.Camera
	local angles = cfg.Angles :: { Angle }
	local savedFov = camera.FieldOfView
	local target = Vector3.new(fight.X, stand.Position.Y, fight.Z)

	local current = copy(angles[1])
	local wanted = angles[1]
	local index = 1
	local phrases = 0
	local shift = Vector3.zero
	local lastBody: Vector3? = nil
	local speed = 0
	local startedAt = os.clock()
	local hitAt, hitFov = -math.huge, 0
	local punchAt = -math.huge
	local punch = cfg.BoostPunch
	local powerFov, powerNow = 0, 0
	local connection: RBXScriptConnection? = nil
	local alive = true

	-- Cadrage : l'œil dans le repère de la mise en garde, le point visé entre le joueur et le mannequin.
	-- La dérive fait tourner l'œil autour du point visé.
	local function frame(a: Angle, sway: number): CFrame
		local focus = stand.Position:Lerp(target, a.Focus) + Vector3.new(0, a.LookUp, 0) + shift
		local eye = (stand * CFrame.new(a.Side, a.Height, a.Back)).Position + shift
		eye = focus + CFrame.Angles(0, sway, 0):VectorToWorldSpace(eye - focus)
		return CFrame.lookAt(eye, focus)
	end

	local function update(dt: number)
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			return
		end
		local now = os.clock()
		local glide = 1 - math.exp(-cfg.Glide * dt)
		for _, key in KEYS do
			local from = (current :: any)[key] :: number
			(current :: any)[key] = from + (((wanted :: any)[key] :: number) - from) * glide
		end

		-- Suivi du corps (un peu) et vitesse mesurée du bassin
		local part = body()
		if part then
			local position = part.Position
			local offset = (position - stand.Position) * cfg.Follow
			shift = shift:Lerp(Vector3.new(offset.X, 0, offset.Z), 1 - math.exp(-cfg.Smooth * dt))
			if lastBody and dt > 0 then
				local raw = (position - lastBody).Magnitude / dt
				speed += (math.min(raw, 80) - speed) * (1 - math.exp(-10 * dt))
			end
			lastBody = position
		end

		local sway = math.rad(cfg.Sway.Degrees) * math.sin((now - startedAt) * 2 * math.pi / cfg.Sway.Period)
		powerNow += (powerFov - powerNow) * glide
		local fov = current.Fov + powerNow

		-- Ruée : le champ s'ouvre avec la vitesse
		local run = cfg.SpeedFov
		fov += run.Max * math.clamp((speed - run.From) / (run.To - run.From), 0, 1)

		-- Impact : le champ se resserre d'un coup puis revient
		local u = (now - hitAt) / cfg.HitZoom.Seconds
		if u < 1 then
			fov -= hitFov * (1 - u) * (1 - u)
		end
		-- Bulle x2, ou palier de puissance : grand coup de zoom
		local p = (now - punchAt) / punch.Seconds
		if p < 1 then
			fov -= punch.Fov * math.sin(math.min(p * 4, 1) * math.pi / 2) * (1 - p)
		end

		camera.FieldOfView = fov
		camera.CFrame = frame(current, sway) * CameraShake.offset()
	end

	-- Arrivée : glissement vers le premier cadrage, puis la caméra vit
	camera.CameraType = Enum.CameraType.Scriptable
	UIKit.tween(camera, cfg.IntroSeconds, { CFrame = frame(current, 0), FieldOfView = current.Fov })
	task.delay(cfg.IntroSeconds, function()
		if alive then
			startedAt = os.clock()
			connection = RunService.RenderStepped:Connect(update)
		end
	end)

	local handle = {} :: Handle
	function handle:Phrase()
		phrases += 1
		if phrases % cfg.ChangeEvery ~= 0 or #angles < 2 then
			return
		end
		-- Cadrage suivant au hasard, jamais le même deux fois de suite
		local pick = math.random(1, #angles - 1)
		index = if pick >= index then pick + 1 else pick
		wanted = angles[index]
	end
	function handle:Hit(boosted: boolean, heavy: boolean)
		local zoom = cfg.HitZoom
		hitAt = os.clock()
		hitFov = zoom.Fov * (if boosted then zoom.BoostScale else 1) * (if heavy then zoom.HeavyScale else 1)
	end
	function handle:Punch()
		punch = cfg.BoostPunch
		punchAt = os.clock()
	end
	function handle:Power(fov: number, punched: boolean)
		powerFov = fov
		if punched then
			punch = cfg.PowerPunch
			punchAt = os.clock()
		end
	end
	function handle:Stop()
		alive = false
		if connection then
			connection:Disconnect()
			connection = nil
		end
		camera.FieldOfView = savedFov
	end
	return handle
end

return TrainingCamera
