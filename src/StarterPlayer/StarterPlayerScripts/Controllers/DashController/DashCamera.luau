--!strict
-- Caméra du décollage Sniper (Config/DashTiers : Cuts, Camera) : les plans de l'élan (visage, lame, jambes,
-- ras du sol), puis elle laisse partir le joueur et le rattrape. Elle calcule seulement :
-- SniperController l'applique, et rend la caméra quoi qu'il arrive.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DashTiers = require(ReplicatedStorage.Config.DashTiers)

-- Où est ce que le plan suit, maintenant (`along` : le long de la lame)
export type Anchor = (on: string, along: number) -> Vector3

export type Shot = {
	Windup: (self: Shot, elapsed: number) -> (CFrame, number), -- depuis le début de l'élan
	-- `t` depuis le départ ; `chase` : cadrage de poursuite voulu maintenant ; `body` : le joueur
	Flight: (self: Shot, t: number, chase: CFrame, body: Vector3) -> (CFrame, number),
}

local RUMBLE_RATE = 18 -- grondement : changements par seconde
local ROPE_SECONDS = 0.14
local GLIDE_SHARE = 0.75 -- un plan qui glisse est en place à cette part de sa durée

-- De `a` à `b` en tournant autour du centre, par le chemin le plus court
local function around(a: Vector3, b: Vector3, u: number): Vector3
	local from, to = math.atan2(a.X, a.Z), math.atan2(b.X, b.Z)
	local turn = (to - from + math.pi) % (2 * math.pi) - math.pi
	local near, far = Vector2.new(a.X, a.Z).Magnitude, Vector2.new(b.X, b.Z).Magnitude
	local angle, radius = from + turn * u, near + (far - near) * u
	return Vector3.new(math.sin(angle) * radius, a.Y + (b.Y - a.Y) * u, math.cos(angle) * radius)
end

local DashCamera = {}

local function smooth(t: number): number
	local a = math.clamp(t, 0, 1)
	return a * a * (3 - 2 * a)
end

-- Avancement d'un plan, selon son allure
local function ease(name: string?, u: number): number
	if name == "Out" then
		return 1 - (1 - u) ^ 3
	elseif name == "In" then
		return u ^ 2.2
	end
	return u
end

local function ends(pair: { any }, u: number): (any, any, number)
	return pair[1], pair[2] or pair[1], u
end

local function number(pair: { number }, u: number): number
	local a, b = ends(pair, u)
	return a + (b - a) * u
end

-- D'où elle filme le sol qui cède : direction horizontale, depuis le perso
function DashCamera.side(tier: DashTiers.Tier, dir: Vector3): Vector3
	local eye = tier.Cuts[#tier.Cuts].Eye[1]
	return (dir:Cross(Vector3.yAxis) * eye[1] + dir * eye[3]).Unit
end

-- `dir` : vers le couloir (horizontal, unitaire)
function DashCamera.new(tier: DashTiers.Tier, from: CFrame, fromFov: number, dir: Vector3, anchor: Anchor): Shot
	local cfg = tier.Camera
	local right = dir:Cross(Vector3.yAxis)

	local function offset(pair: { DashTiers.Vec3 }, u: number): Vector3
		local a, b = ends(pair, u)
		local x, y, z = a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u
		return right * x + Vector3.yAxis * y + dir * z
	end

	local held, heldFov = from, fromFov -- dernier cadrage de l'élan : elle part de là pour le rattraper

	local shot = {} :: Shot
	function shot:Windup(elapsed: number): (CFrame, number)
		local left = math.max(tier.Windup - elapsed, 0)
		for index = #tier.Cuts, 1, -1 do
			local cut = tier.Cuts[index]
			if left <= cut.At then
				local after = tier.Cuts[index + 1]
				local u = math.clamp((cut.At - left) / (cut.At - (if after then after.At else 0)), 0, 1)
				u = ease(cut.Ease, u)
				local spot = anchor(cut.On, if cut.Along then number(cut.Along, u) else 0)
				local out = offset(cut.Eye, u)
				if cut.Orbit then
					out = CFrame.Angles(0, math.rad(number(cut.Orbit, u)), 0) * out
				end
				local eye, look = spot + out, spot + offset(cut.Look, u)
				local frame = CFrame.lookAt(eye, look)
				if cut.Roll then
					frame *= CFrame.Angles(0, 0, math.rad(number(cut.Roll, u)))
				end
				local fov = number(cut.Fov, u)
				if cut.Glide then
					local slide = smooth(u / GLIDE_SHARE)
					local turned = from:Lerp(frame, slide)
					if cut.Round and slide < 1 then
						local watched = from.Position + from.LookVector * (from.Position - spot).Magnitude
						turned = CFrame.lookAt(
							spot + around(from.Position - spot, out, slide),
							watched:Lerp(look, slide)
						) * CFrame.Angles(0, 0, math.rad(if cut.Roll then number(cut.Roll, u) else 0) * slide)
					end
					frame, fov = turned, fromFov + (fov - fromFov) * slide
				end
				held, heldFov = frame, fov
				break
			end
		end
		return held, heldFov
	end
	function shot:Flight(t: number, chase: CFrame, body: Vector3): (CFrame, number)
		local u = smooth((t - cfg.Stay) / cfg.Catch)
		-- Au sol, elle le suit du regard
		local eye = held.Position
		local watch = held:Lerp(CFrame.lookAt(eye, body), smooth(t / (cfg.Stay + cfg.Catch * 0.4)))
		-- Comme tirée par une corde : jamais trop loin de lui tant qu'elle ne l'a pas rattrapé
		local near = body + (chase.Position - body) * cfg.Near
		local gap = math.max(cfg.MaxGap, (near - body).Magnitude)
		local back = held.LookVector * Vector3.new(1, 0, 1)
		local place = (eye - back * cfg.Recoil * smooth(t / math.max(cfg.Stay, 0.01))):Lerp(near, u)
		local behind = place - body
		if behind.Magnitude > gap then
			-- La corde se tend une fois qu'elle quitte le sol
			local slack = (behind.Magnitude - gap) * (1 - smooth((t - cfg.Stay) / ROPE_SECONDS))
			place = body + behind.Unit * (gap + slack)
		end
		local frame = CFrame.new(place) * watch.Rotation:Lerp(chase.Rotation, u)
		if cfg.Rumble > 0 then
			local beat = t * RUMBLE_RATE
			frame *= CFrame.new(math.noise(beat, 1.3) * 2 * cfg.Rumble, math.noise(beat, 7.9) * 2 * cfg.Rumble, 0)
		end
		local fov = if t < cfg.FovIn
			then heldFov + (cfg.LaunchFov - heldFov) * smooth(t / cfg.FovIn)
			else cfg.LaunchFov + (cfg.FlightFov - cfg.LaunchFov) * smooth((t - cfg.FovIn) / cfg.FovOut)
		return frame, fov
	end
	return shot
end

return DashCamera
