-- Vérifie la pose du titan pendant le combat (BossController/Gesture) hors de Studio : `lune run tests/boss-gestures`
-- Ses bras atteignent tout ce qu'il frappe, ce qu'on voit est là où l'on frappe, et il ne saute jamais d'un geste à l'autre.
-- À part de run-tests : ces modules utilisent CFrame, fourni ici par @lune/roblox.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local ROOT = "src/ReplicatedStorage/"
local modules: { [string]: any } = {}
local environment = {
	CFrame = roblox.CFrame,
	Vector3 = roblox.Vector3,
	Color3 = roblox.Color3,
	game = {
		GetService = function()
			return {
				Config = { Boss = "Boss", BossScene = "BossScene" },
				Shared = { BossMath = "BossMath", BossPose = "BossPose" },
			}
		end,
	},
	require = function(name: string): any
		return modules[name]
	end,
}
local function load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = table.clone(environment) :: any })()
end
modules.Boss = load(ROOT .. "Config/Boss.luau")
modules.BossScene = load(ROOT .. "Config/BossScene.luau")
modules.BossMath = load(ROOT .. "Shared/BossMath.luau")
modules.BossPose = load(ROOT .. "Shared/BossPose.luau")
local Gesture = load("src/StarterPlayer/StarterPlayerScripts/Controllers/BossController/Gesture.luau")
local Boss, BossScene, BossMath, BossPose = modules.Boss, modules.BossScene, modules.BossMath, modules.BossPose

local passed, failed = 0, 0
local function check(condition: boolean, label: string)
	if condition then
		passed += 1
	else
		failed += 1
		if failed <= 20 then
			print(`ÉCHEC : {label}`)
		end
	end
end

local NOW = 1798909200 -- une heure de serveur réelle : les angles doivent rester précis
local joints, arena = BossScene.Joints, Boss.Arena

-- Rien si l'épée ne peut pas viser cette place
local function attack(kind: string, at: number, x: number, z: number): any
	local spot, axis = BossMath.slamSpot(kind, { X = arena.X + x, Z = arena.Z + z }, Boss)
	if not spot then
		return nil
	end
	return { Id = 1, Kind = kind, Seed = 7, StartAt = at, X = spot.X, Z = spot.Z, Axis = axis, Targets = {} }
end

-- Studs qui manquent à chaque bras (0 : il y arrive)
local function gaps(moves: any): (number, number)
	local left = (moves.HandL * joints.WristL - moves.Body * joints.ShoulderL).Magnitude - BossPose.LeftReach
	local right = (moves.Sword * joints.WristR - moves.Body * joints.ShoulderR).Magnitude - BossPose.RightReach
	return math.max(left, 0), math.max(right, 0)
end

local worst = { Hand = 0, Sword = 0, Double = 0, Jump = 0 }
local function play(wanted: { [number]: any }, from: number, to: number, label: string, double: boolean)
	local list = {}
	for index = 1, 3 do
		if wanted[index] then
			table.insert(list, wanted[index])
		end
	end
	local limbs, clips = {}, {}
	for _, item in list do
		for _, clip in Gesture.clipsOf(item) do
			table.insert(clips, clip)
		end
	end
	local before
	for frame = 0, math.ceil((to - from) * 30) do
		local time = from + frame / 30
		for _, item in list do
			-- Comme chez le joueur : l'attaque arrive avec son avance
			if time >= item.StartAt - Boss[item.Kind].Warn - Boss.Attacks.Lead then
				for _, limb in BossMath.limbsOf(item.Kind) do
					limbs[limb] = item
				end
			end
		end
		local moves = BossPose.solve(Gesture.pose(clips, time), time)
		local left, right = gaps(moves)
		if double then
			worst.Double = math.max(worst.Double, left, right)
		else
			worst.Hand, worst.Sword = math.max(worst.Hand, left), math.max(worst.Sword, right)
		end
		local head = moves.Head * roblox.Vector3.new(0, 78, -52)
		if before then
			local jump = (head - before).Magnitude
			worst.Jump = math.max(worst.Jump, jump)
			check(jump < 24, `{label} {time - NOW} : la tête saute de {jump}`)
		end
		before = head
		-- Coincée : le poignet, et la lame, là où BossMath dit de frapper
		for _, limb in BossMath.limbsAt(limbs, time, Boss) do
			if limb.Name == "Hand" then
				local wrist = moves.HandL * joints.WristL
				local off = roblox.Vector3.new(
					wrist.X - joints.WristL.X + Boss.Hand.X - (limb.X - arena.X),
					0,
					wrist.Z - joints.WristL.Z + Boss.Hand.Z - (limb.Z - arena.Z)
				)
				-- Au moment où elle décolle, quelques studs d'écart le temps d'une image
				check(
					off.Magnitude < (if limb.Weak then 0.5 else 5),
					`{label} {time - NOW} : la main est à {off.Magnitude} studs de sa zone`
				)
			elseif limb.Name == "Sword" and limbs.Sword.Kind == "Sword" then
				local tip = moves.Sword * BossScene.SwordTip
				local along = (tip.X - (limb.X - arena.X)) * limb.Axis.X + (tip.Z - (limb.Z - arena.Z)) * limb.Axis.Z
				check(math.abs(along - Boss.Sword.Length / 2) < 3, `{label} : la pointe est à {along} du milieu`)
				check(tip.Y < 1, `{label} {time - NOW} : la pointe est à {tip.Y} du sol`)
			end
		end
	end
end

local spots = {}
for ring = 0, 3 do
	for turn = 0, 11 do
		local angle = turn / 12 * math.pi * 2
		table.insert(spots, { X = math.cos(angle) * ring * 14, Z = math.sin(angle) * ring * 14 })
	end
end
for index, spot in spots do
	local at = NOW + 2
	play({ attack("Claw", at, spot.X, spot.Z) }, NOW, NOW + 6, `main {index}`, false)
	play({ attack("Sword", at, spot.X, spot.Z) }, NOW, NOW + 6, `épée {index}`, false)
	local other = spots[(index * 7) % #spots + 1]
	for _, order in { { "Claw", "Sword" }, { "Sword", "Claw" } } do
		play({
			attack(order[1], at, spot.X, spot.Z),
			attack(order[2], at + Boss.Attacks.DoubleGap, other.X, other.Z),
			attack("Bolts", at + Boss.Attacks.DoubleGap + Boss.Attacks.AfterDouble, 0, 0),
		}, NOW, NOW + 10, `{order[1]} puis {order[2]} {index}`, true)
	end
end
-- Une onde, sa surchauffe, puis la suite aussitôt
local wave = {
	Id = 1,
	Kind = "Shock",
	Seed = 7,
	StartAt = NOW + 2,
	X = arena.X,
	Z = arena.Z,
	Axis = { X = 1, Z = 0 },
	Targets = {},
}
local over = BossMath.freeAt({ Sword = wave }, "Sword", Boss)
play({ wave, attack("Bolts", over + Boss.Attacks.AfterHot, 0, 0) }, NOW, over + 5, "onde", false)
play({ wave, attack("Claw", over + Boss.Attacks.AfterHot, 10, 20) }, NOW, over + 5, "onde puis main", false)

-- Un rayon, dans les deux sens, entre une volée et le coup suivant. Le trait dessiné est celui qui touche
for _, way in { 1, -1 } do
	local pivot = Boss.Beam.Pivot
	local beam = {
		Id = 1,
		Kind = "Beam",
		Seed = 7,
		StartAt = NOW + 4,
		X = arena.X + pivot.X,
		Z = arena.Z + pivot.Z,
		Axis = { X = 0, Z = 1 },
		Targets = {},
		Way = way,
	}
	local after = beam.StartAt + Boss.Beam.Back + Boss.Attacks.AfterBeam
	for _, kind in { "Claw", "Sword", "Bolts" } do
		local next = attack(kind, after + Boss[kind].Warn, 10, 5)
		play({ attack("Bolts", NOW + 1.5, 0, 0), beam, next }, NOW, after + 5, `rayon {way} puis {kind}`, false)
	end
	for step = 0, 17 do
		local since = step / 10
		local from, to = BossPose.ray(math.min(Boss.Beam.Warn + since, BossScene.Ray.To), way)
		local axis = BossMath.beamAxis(beam, beam.StartAt + since, Boss)
		local drawn = (to - from).Unit
		check(math.abs(drawn.X - axis.X) + math.abs(drawn.Z - axis.Z) < 1e-3, `rayon {way} {since} : dessiné ailleurs`)
		check(from.X == pivot.X and from.Z == pivot.Z, "rayon : dessiné depuis un autre point")
	end
end

print(
	string.format(
		"Bras trop court, au pire : main %.1f, épée %.1f, l'une après l'autre %.1f studs ; tête %.1f studs par image",
		worst.Hand,
		worst.Sword,
		worst.Double,
		worst.Jump
	)
)
check(worst.Hand < 1.5 and worst.Sword < 1.5, "un bras n'atteint pas ce qu'il frappe")
check(worst.Double < 1.5, "l'une après l'autre : un bras se détache")
print(`BossGestureTest : {passed} OK, {failed} échec(s)`)
process.exit(if failed > 0 then 1 else 0)
