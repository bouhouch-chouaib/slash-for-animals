--!strict
-- Caméra du décollage Sniper (Config/DashConfig.Camera) : elle descend au ras du sol pendant l'accroupi,
-- laisse partir le joueur, puis le rattrape. Elle calcule seulement : SniperController l'applique.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DashConfig = require(ReplicatedStorage.Config.DashConfig)
local Launch = require(ReplicatedStorage.Config.Launch)

export type Shot = {
	-- `elapsed` depuis le début de l'élan, qui dure `seconds`
	Windup: (self: Shot, elapsed: number, seconds: number) -> (CFrame, number),
	-- `t` depuis le départ ; `chase` : cadrage de poursuite voulu maintenant ; `body` : le joueur
	Flight: (self: Shot, t: number, chase: CFrame, body: Vector3) -> (CFrame, number),
}

local DashCamera = {}

local function smooth(t: number): number
	local a = math.clamp(t, 0, 1)
	return a * a * (3 - 2 * a)
end

-- `center` : centre du perso au départ ; `dir` : vers le couloir (horizontal, unitaire)
function DashCamera.new(from: CFrame, fromFov: number, center: Vector3, dir: Vector3): Shot
	local cfg = DashConfig.Camera
	local low = cfg.Low
	local right = dir:Cross(Vector3.yAxis)
	local eye = center + right * low.Side + Vector3.yAxis * low.Height - dir * low.Back
	local look = center + right * low.LookSide + Vector3.yAxis * low.LookHeight + dir * low.LookAhead
	local ground = CFrame.lookAt(eye, look)

	local shot = {} :: Shot
	function shot:Windup(elapsed: number, seconds: number): (CFrame, number)
		-- En place quand il a fini de s'accroupir
		local u = smooth(elapsed / math.max(seconds - DashConfig.Timing.Hold, 0.01))
		return from:Lerp(ground, u), fromFov + (low.Fov - fromFov) * u
	end
	function shot:Flight(t: number, chase: CFrame, body: Vector3): (CFrame, number)
		local u = smooth((t - cfg.Stay) / cfg.Catch)
		-- Au sol, elle le suit du regard
		local watch = ground:Lerp(CFrame.lookAt(eye, body), smooth(t / (cfg.Stay + cfg.Catch * 0.4)))
		-- Comme tirée par une corde : jamais trop loin de lui tant qu'elle ne l'a pas rattrapé
		local gap = math.max(cfg.MaxGap, (chase.Position - body).Magnitude)
		local place = eye:Lerp(chase.Position, u)
		local behind = place - body
		if behind.Magnitude > gap then
			place = body + behind.Unit * gap
		end
		local frame = CFrame.new(place) * watch.Rotation:Lerp(chase.Rotation, u)
		local flightFov = Launch.SniperShow.FlightFov
		local fov = if t < cfg.FovIn
			then low.Fov + (cfg.LaunchFov - low.Fov) * smooth(t / cfg.FovIn)
			else cfg.LaunchFov + (flightFov - cfg.LaunchFov) * smooth((t - cfg.FovIn) / cfg.FovOut)
		return frame, fov
	end
	return shot
end

return DashCamera
