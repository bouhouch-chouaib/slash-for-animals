--!strict
-- Réaction du mannequin à un coup (doc 07 §3, Config/Dummies.Show.Impact) : physique simple à deux
-- ressorts amortis sur le Motor6D « Bend » (pivot aux pieds, par C0 ; la glissade passe par
-- Transform) : le corps bascule et recule dans le sens où il est poussé, puis revient en oscillant.
-- Chaque coup ajoute une impulsion : les coups rapprochés s'accumulent. Flash blanc très court sur
-- tout le mannequin. Pop à l'amélioration.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Dummies = require(ReplicatedStorage.Config.Dummies)

local POP_SECONDS = 0.3
local MAX_STEP = 1 / 240 -- pas d'intégration (ressorts raides : petits pas)
local REST = 1e-3 -- en dessous (rad, studs et leurs vitesses), il est revenu droit

-- État d'un mannequin secoué : bascule (vecteur horizontal, dans le repère de son socle : le haut
-- part de cet angle dans cette direction) et recul (décalage horizontal du corps), avec leurs vitesses
type Body = {
	Motor: Motor6D,
	Root: BasePart,
	Tilt: Vector3,
	TiltV: Vector3,
	Push: Vector3,
	PushV: Vector3,
	Flash: Highlight?,
	FlashAt: number,
	Flashing: boolean,
}

local Effects = {}

local bodies: { [Model]: Body } = {}
local connection: RBXScriptConnection? = nil

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- Ressort amorti : accélération vers 0
local function spring(x: Vector3, v: Vector3, frequency: number, damping: number, h: number): (Vector3, Vector3)
	local a = -x * frequency * frequency - v * 2 * damping * frequency
	local nv = v + a * h
	return x + nv * h, nv
end

local function place(body: Body)
	local tilt = body.Tilt
	local angle = tilt.Magnitude
	-- Axe = haut × direction : la rotation amène le haut vers la direction
	local rotation = if angle > 1e-6
		then CFrame.fromAxisAngle(Vector3.new(tilt.Z, 0, -tilt.X) / angle, angle)
		else CFrame.identity
	body.Motor.C0 = CFrame.new(body.Push) * rotation
end

local function update(dt: number)
	local now = os.clock()
	local cfg = Dummies.Show.Impact
	local tiltCfg, recoilCfg = cfg.Tilt, cfg.Recoil
	local maxTilt = math.rad(tiltCfg.MaxDegrees)
	dt = math.min(dt, 0.1)
	local steps = math.max(1, math.ceil(dt / MAX_STEP))
	local h = dt / steps
	for model, body in bodies do
		if not body.Motor.Parent or not model.Parent then
			bodies[model] = nil
			continue
		end
		for _ = 1, steps do
			body.Tilt, body.TiltV = spring(body.Tilt, body.TiltV, tiltCfg.Frequency, tiltCfg.Damping, h)
			body.Push, body.PushV = spring(body.Push, body.PushV, recoilCfg.Frequency, recoilCfg.Damping, h)
		end
		if body.Tilt.Magnitude > maxTilt then
			body.Tilt = body.Tilt.Unit * maxTilt
		end
		if body.Push.Magnitude > recoilCfg.Max then
			body.Push = body.Push.Unit * recoilCfg.Max
		end
		place(body)

		local flash = body.Flash
		if flash then
			local u = (now - body.FlashAt) / cfg.Flash.Seconds
			if u >= 1 then
				-- Le contour du mannequin reste : on n'efface que le remplissage
				flash.FillTransparency = 1
				body.Flashing = false
			else
				flash.FillTransparency = cfg.Flash.Transparency + (1 - cfg.Flash.Transparency) * u * u
			end
		end

		local resting = body.Tilt.Magnitude < REST
			and body.TiltV.Magnitude < REST
			and body.Push.Magnitude < REST
			and body.PushV.Magnitude < REST
			and not body.Flashing
		if resting then
			body.Motor.C0 = CFrame.identity
			bodies[model] = nil
		end
	end
	if next(bodies) == nil and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function bodyOf(model: Model): Body?
	local existing = bodies[model]
	if existing then
		return existing
	end
	local root = model.PrimaryPart
	local motor = root and root:FindFirstChild("Bend")
	if not root or not motor or not motor:IsA("Motor6D") then
		return nil
	end
	local body: Body = {
		Motor = motor,
		Root = root,
		Tilt = Vector3.zero,
		TiltV = Vector3.zero,
		Push = Vector3.zero,
		PushV = Vector3.zero,
		Flash = nil,
		FlashAt = 0,
		Flashing = false,
	}
	bodies[model] = body
	if not connection then
		connection = RunService.RenderStepped:Connect(update)
	end
	return body
end

-- Flash blanc sur tout le mannequin : le remplissage du Highlight « Outline » posé par le serveur
-- (son contour reste), sinon un Highlight créé ici ; caché derrière ce qui le masque
local function flash(model: Model, body: Body)
	local cfg = Dummies.Show.Impact.Flash
	local highlight = body.Flash
	if not highlight or not highlight.Parent then
		local outline = model:FindFirstChild("Outline")
		if outline and outline:IsA("Highlight") then
			highlight = outline
		else
			local made = Instance.new("Highlight")
			made.Name = "HitFlash"
			made.DepthMode = Enum.HighlightDepthMode.Occluded
			made.FillTransparency = 1
			made.OutlineTransparency = 1
			made.Adornee = model
			made.Parent = model
			highlight = made
		end
		body.Flash = highlight
	end
	local h = highlight :: Highlight
	h.FillColor = Color3.fromHex(cfg.Color)
	h.FillTransparency = cfg.Transparency
	h.Enabled = true
	body.Flashing = true
	body.FlashAt = os.clock()
end

-- Coup sur le mannequin. `push` : direction (monde) où il est poussé ; sans elle (coups des autres
-- joueurs), une direction de la liste à tour de rôle. `force` : 1 par défaut ; `light` : coup de rafale, sans flash
function Effects.hit(model: Model, strikeIndex: number, push: Vector3?, force: number?, light: boolean?)
	local body = bodyOf(model)
	if not body then
		return
	end
	local cfg = Dummies.Show.Impact
	local direction: Vector3
	local given = if push then flat(push) else Vector3.zero
	if given.Magnitude > 1e-3 then
		direction = flat(body.Root.CFrame:VectorToObjectSpace(given.Unit))
	else
		local pick = cfg.Directions[(strikeIndex - 1) % #cfg.Directions + 1]
		direction = Vector3.new(pick[1], 0, pick[2])
	end
	if direction.Magnitude < 1e-3 then
		return
	end
	direction = direction.Unit
	local scale = force or 1
	body.TiltV += direction * cfg.Tilt.Kick * scale
	body.PushV += direction * cfg.Recoil.Kick * scale
	if not light then
		flash(model, body)
	end
end

-- Nouveau mannequin : il surgit en grossissant
function Effects.pop(model: Model)
	local scale = Instance.new("NumberValue")
	scale.Value = 0.3
	local changed = scale.Changed:Connect(function(value)
		if model.Parent then
			model:ScaleTo(value)
		end
	end)
	model:ScaleTo(scale.Value)
	local tween = TweenService:Create(
		scale,
		TweenInfo.new(POP_SECONDS, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Value = 1 }
	)
	tween.Completed:Once(function()
		changed:Disconnect()
		scale:Destroy()
		if model.Parent then
			model:ScaleTo(1)
		end
	end)
	tween:Play()
end

return Effects
