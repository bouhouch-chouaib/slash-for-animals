--!strict
-- Les attaques du boss au sol (doc 14 §3) : orange tant qu'elles s'annoncent, blanches et bleues quand elles frappent.
-- Tout est redessiné à chaque image à partir de l'heure du serveur, avec le même calcul que celui qui juge (BossMath) :
-- ce qu'on voit est ce qui touche.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Boss = require(ReplicatedStorage.Config.Boss)
local Theme = require(ReplicatedStorage.Config.Theme)
local BossMath = require(ReplicatedStorage.Shared.BossMath)

export type Marks = {
	-- Faux quand il n'y a plus rien à montrer
	Step: (self: Marks, now: number) -> boolean,
	Destroy: (self: Marks) -> (),
}

local OVER = 3 -- l'onde dépasse à peine du bord de l'arène, jamais dans le vide
local LIFT = 0.2 -- au-dessus du sol
local EDGE = 0.7 -- largeur des contours
local AHEAD = 5 -- bande orange devant l'onde
local FLASH = 0.28 -- durée de l'éclat d'un coup

local WARN = Color3.fromHex(Theme.Boss.Warn)
local WARN_FILL = Color3.fromHex(Theme.Boss.WarnFill)
local FILL_FADE = 0.2 -- transparence des surfaces orange
local STRIKE = Color3.fromHex(Theme.Boss.Strike)
local BOLT = Color3.fromHex(Theme.Boss.Bolt)

local Marks = {}

local function anchor(): Part
	local part = Instance.new("Part")
	part.Name = "BossMarks"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one * 0.2
	part.CFrame = CFrame.new(Boss.Arena.X, Boss.Arena.Y, Boss.Arena.Z)
	part.Parent = Workspace
	return part
end

-- Anneau ou disque posé au sol (`inner` = 0 : plein)
local function ring(parent: Part, x: number, z: number): CylinderHandleAdornment
	local made = Instance.new("CylinderHandleAdornment")
	made.Adornee = parent
	made.CFrame = CFrame.new(x - Boss.Arena.X, LIFT, z - Boss.Arena.Z) * CFrame.Angles(math.pi / 2, 0, 0)
	made.Height = 0.12
	made.Color3 = WARN
	made.Visible = false
	made.Parent = parent
	return made
end

local function shape(mark: CylinderHandleAdornment, inner: number, outer: number, transparency: number)
	mark.Visible = outer > inner and transparency < 1
	mark.Radius = outer
	mark.InnerRadius = math.max(inner, 0)
	mark.Transparency = transparency
end

local function shockMarks(attack: BossMath.Attack): Marks
	local part = anchor()
	local core, field = ring(part, attack.X, attack.Z), ring(part, attack.X, attack.Z)
	local ahead = ring(part, attack.X, attack.Z)
	local wall, glow = ring(part, attack.X, attack.Z), ring(part, attack.X, attack.Z)
	wall.Height = Boss.Shock.Height
	wall.CFrame += Vector3.yAxis * Boss.Shock.Height / 2
	wall.Color3 = STRIKE
	glow.Color3 = BOLT
	ahead.Color3 = WARN_FILL
	local from, warn = Boss.Shock.From, Boss.Shock.Warn
	local half = Boss.Shock.Width / 2
	local edge = Boss.Arena.Radius + OVER
	local function sweep(mark: CylinderHandleAdornment, inner: number, outer: number, transparency: number)
		shape(mark, inner, math.min(outer, edge), transparency)
	end

	local marks = {} :: Marks
	function marks:Step(now: number): boolean
		local radius = BossMath.shockRadius(attack, now, Boss)
		if radius then
			shape(core, 0, 0, 1)
			shape(field, 0, 0, 1)
			sweep(wall, radius - half, radius + half, 0.1)
			sweep(glow, radius - half - 4, radius - half, 0.45)
			sweep(ahead, radius + half, radius + half + AHEAD, FILL_FADE)
			return true
		end
		if now >= attack.StartAt then
			return false
		end
		-- Annonce : un anneau grossit au milieu, et un trait file jusqu'au bord : tout le sol est visé
		local u = 1 - (attack.StartAt - now) / warn
		if u > 0 then
			sweep(core, from - 1, from + 1 + 5 * u, 0.15 + 0.15 * math.sin(now * 25))
			local reach = from + 6 + (Boss.Arena.Radius - from - 6) * u
			sweep(field, reach - EDGE, reach, 0.05)
		end
		return true
	end
	function marks:Destroy()
		part:Destroy()
	end
	return marks
end

-- La foudre et le rayon sont dessinés par Shared/BossFx, joué par Machine, annonce comprise
local function drawnElsewhere(attack: BossMath.Attack): Marks
	local marks = {} :: Marks
	function marks:Step(now: number): boolean
		return now < BossMath.endsAt(attack, Boss)
	end
	function marks:Destroy() end
	return marks
end

-- Main, épée, ou charge d'un monstre : un rectangle qui se remplit vers l'avant : plein, le coup part
local function slamMarks(attack: BossMath.Attack): Marks
	local part = anchor()
	local set = (Boss :: any)[attack.Kind]
	local zone = { Width = set.Width, Length = attack.Length or set.Length, Warn = set.Warn }
	local axis = attack.Axis
	local middle = CFrame.lookAlong(
		Vector3.new(attack.X - Boss.Arena.X, LIFT, attack.Z - Boss.Arena.Z),
		Vector3.new(axis.X, 0, axis.Z)
	)
	local function box(color: Color3): BoxHandleAdornment
		local made = Instance.new("BoxHandleAdornment")
		made.Adornee = part
		made.Color3 = color
		made.Visible = false
		made.Parent = part
		return made
	end
	local fill = box(WARN_FILL)
	local edges = {}
	for index, edge in
		{
			{ 0, zone.Length / 2 - EDGE / 2, zone.Width, EDGE },
			{ 0, -zone.Length / 2 + EDGE / 2, zone.Width, EDGE },
			{ zone.Width / 2 - EDGE / 2, 0, EDGE, zone.Length },
			{ -zone.Width / 2 + EDGE / 2, 0, EDGE, zone.Length },
		}
	do
		edges[index] = box(WARN)
		edges[index].Size = Vector3.new(edge[3], 0.14, edge[4])
		edges[index].CFrame = middle * CFrame.new(edge[1], 0.02, edge[2])
	end
	local function show(share: number, edgeFade: number, fillFade: number)
		local length = (zone.Length - EDGE * 2) * share
		fill.Visible = length > 0.1
		fill.Size = Vector3.new(zone.Width - EDGE * 2, 0.12, length)
		fill.CFrame = middle * CFrame.new(0, 0, zone.Length / 2 - EDGE - length / 2)
		fill.Transparency = fillFade
		for _, edge in edges do
			edge.Visible = true
			edge.Transparency = edgeFade
		end
	end

	local marks = {} :: Marks
	function marks:Step(now: number): boolean
		local after = now - attack.StartAt
		if after >= FLASH then
			return false
		end
		if after >= 0 then
			fill.Color3 = STRIKE
			for _, edge in edges do
				edge.Color3 = BOLT
			end
			local u = after / FLASH
			show(1, u, 0.1 + 0.9 * u)
		elseif after > -zone.Warn then
			show(1 + after / zone.Warn, 0.05, FILL_FADE)
		end
		return true
	end
	function marks:Destroy()
		part:Destroy()
	end
	return marks
end

function Marks.new(attack: BossMath.Attack): Marks
	if attack.Kind == "Claw" or attack.Kind == "Sword" or attack.Kind == "Charge" then
		return slamMarks(attack)
	end
	return if attack.Kind == "Shock" then shockMarks(attack) else drawnElsewhere(attack)
end

return Marks
