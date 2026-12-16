--!strict
-- Glissade des mannequins sur leur rail (spectacle client, doc 07 §3). Le serveur donne la distance
-- visée (attribut RailDistance) et l'axe du rail (attribut RailOrigin) ; chaque client simule le même
-- mouvement pour tous les mannequins (Config/Dummies.Slide) :
--   1. poussée : le socle reçoit d'un coup la vitesse qu'il faut (TrainingMath.slideKick) ;
--   2. glissade : le frottement cinétique du socle sur le rail le freine à décélération constante ;
--   3. butée : arrivé à sa place encore lancé, un ressort amorti l'arrête, il rebondit un peu ;
--   4. inertie du corps : pivot aux pieds (Motor6D « Bend », via Transform pour ne pas gêner la
--      flexion des coups qui passe par C0), le corps est poussé à l'opposé de l'accélération du
--      socle puis revient droit en ressort. Il part vers l'avant au départ, bascule au freinage.
-- Le mouvement est local : le serveur ne déplace jamais le mannequin.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Dummies = require(ReplicatedStorage.Config.Dummies)
local TrainingMath = require(ReplicatedStorage.Shared.TrainingMath)

local MAX_STEP = 1 / 240 -- pas d'intégration (ressort raide : petits pas)
local REST_POSITION = 0.003 -- en dessous (studs, studs/s, rad), il est arrivé
local REST_SPEED = 0.03
local REST_LEAN = 0.002

type State = {
	Model: Model,
	Root: BasePart,
	Motor: Motor6D?,
	Origin: CFrame,
	Target: number,
	X: number, -- distance du socle sur le rail
	V: number,
	Lean: number, -- bascule du corps (rad, > 0 : vers l'arrière)
	LeanV: number,
	Direction: number, -- sens de la glissade en cours (+1 : vers la pelouse)
	Stopped: boolean, -- la butée a pris le relais du frottement
	Active: boolean,
}

export type Events = {
	Kicked: (model: Model) -> (),
	Bumped: (model: Model, speed: number) -> (),
}

local Slide = {}

local states: { [Model]: State } = {}
local waiting: { [Model]: boolean } = {} -- mannequins arrivés sans toutes leurs pièces
local connection: RBXScriptConnection? = nil
local events: Events? = nil

local function place(state: State)
	state.Root.CFrame = state.Origin * CFrame.new(0, 0, state.X)
	local motor = state.Motor
	if motor and motor.Parent then
		motor.Transform = CFrame.Angles(state.Lean, 0, 0)
	end
end

local function simulate(state: State, dt: number)
	local cfg = Dummies.Slide
	local k = cfg.StopFrequency ^ 2
	local c = 2 * cfg.StopDamping * cfg.StopFrequency
	local kl = cfg.LeanFrequency ^ 2
	local cl = 2 * cfg.LeanDamping * cfg.LeanFrequency
	local maxLean = math.rad(cfg.MaxLeanDegrees)

	local steps = math.max(1, math.ceil(dt / MAX_STEP))
	local h = dt / steps
	for _ = 1, steps do
		local a
		if state.Stopped then
			a = -k * (state.X - state.Target) - c * state.V
		else
			-- Frottement cinétique : décélération constante, opposée à la vitesse
			a = -cfg.Friction * math.sign(state.V)
		end
		local v = state.V + a * h
		local x = state.X + v * h
		if not state.Stopped then
			local passed = (x - state.Target) * state.Direction >= 0
			local stalled = v * state.Direction <= 0
			if passed or stalled then
				-- Butée atteinte (ou freiné juste avant) : le ressort de la butée prend le relais
				state.Stopped = true
				local handlers = events
				if handlers and passed then
					handlers.Bumped(state.Model, math.abs(v))
				end
			end
		end
		-- Le corps est poussé à l'opposé de l'accélération du socle, et revient droit en ressort
		local leanA = -kl * state.Lean - cl * state.LeanV - cfg.LeanGain * a
		state.LeanV += leanA * h
		state.Lean = math.clamp(state.Lean + state.LeanV * h, -maxLean, maxLean)
		state.V, state.X = v, x
	end

	if
		state.Stopped
		and math.abs(state.X - state.Target) < REST_POSITION
		and math.abs(state.V) < REST_SPEED
		and math.abs(state.Lean) < REST_LEAN
		and math.abs(state.LeanV) < REST_SPEED
	then
		state.X, state.V, state.Lean, state.LeanV = state.Target, 0, 0, 0
		state.Active = false
	end
	place(state)
end

local function update(dt: number)
	local anyActive = false
	for model, state in states do
		if not model.Parent or not state.Root.Parent then
			states[model] = nil
		elseif state.Active then
			simulate(state, math.min(dt, 0.1))
			anyActive = true
		end
	end
	if not anyActive and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function ensureRunning()
	if not connection then
		connection = RunService.RenderStepped:Connect(update)
	end
end

-- Nouvelle distance visée : poussée d'un coup vers elle
local function kick(state: State)
	local target = tonumber(state.Model:GetAttribute("RailDistance"))
	if not target then
		return
	end
	state.Target = target
	local distance = target - state.X
	if math.abs(distance) < REST_POSITION then
		return
	end
	local direction = math.sign(distance)
	local speed = direction * TrainingMath.slideKick(distance, Dummies.Slide)
	-- Poussée instantanée : le corps encaisse le choc d'un coup (vitesse angulaire)
	state.LeanV -= Dummies.Slide.LeanGain * (speed - state.V)
	state.V = speed
	state.Direction = direction
	state.Stopped = false
	state.Active = true
	local handlers = events
	if handlers then
		handlers.Kicked(state.Model)
	end
	ensureRunning()
end

function Slide.setEvents(handlers: Events)
	events = handlers
end

-- Prend le mannequin en charge s'il est arrivé en entier. Faux : il manque encore sa racine ou son rail
local function begin(model: Model): boolean
	local root = model.PrimaryPart
	local origin = model:GetAttribute("RailOrigin")
	local target = tonumber(model:GetAttribute("RailDistance"))
	if not root or typeof(origin) ~= "CFrame" or not target then
		return false
	end
	local motor = root:FindFirstChild("Bend")
	local state: State = {
		Model = model,
		Root = root,
		Motor = if motor and motor:IsA("Motor6D") then motor else nil,
		Origin = origin,
		Target = target,
		X = target,
		V = 0,
		Lean = 0,
		LeanV = 0,
		Direction = 1,
		Stopped = true,
		Active = false,
	}
	states[model] = state
	place(state)
	model:GetAttributeChangedSignal("RailDistance"):Connect(function()
		if states[model] == state then
			kick(state)
		end
	end)
	return true
end

-- Suit un mannequin : posé tout de suite à sa distance (arrivée en cours de séance), puis il glisse
-- à chaque changement de RailDistance. Le modèle peut arriver du serveur avant sa racine : on l'attend,
-- sinon il resterait au bord du cercle et le joueur frapperait à côté
function Slide.track(model: Model)
	if states[model] or waiting[model] then
		return
	end
	if begin(model) then
		return
	end
	waiting[model] = true
	task.spawn(function()
		repeat
			RunService.Heartbeat:Wait()
		until not model.Parent or begin(model)
		waiting[model] = nil
	end)
end

return Slide
