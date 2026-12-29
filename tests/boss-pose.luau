-- Vérifie les gestes du Titan de Minuit (Shared/BossPose, Config/BossScene) hors de Studio : `lune run tests/boss-pose`
-- À part de run-tests : ces modules utilisent CFrame, fourni ici par @lune/roblox.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local ROOT = "src/ReplicatedStorage/"
local shared = { CFrame = roblox.CFrame, Vector3 = roblox.Vector3, Color3 = roblox.Color3 }

local function load(path: string, extra: { [string]: any }): any
	local environment = table.clone(shared) :: any
	for name, value in extra do
		environment[name] = value
	end
	return luau.load(fs.readFile(ROOT .. path), { debugName = path, environment = environment })()
end

local Config = load("Config/BossScene.luau", {})
local BossPose = load("Shared/BossPose.luau", {
	game = {
		GetService = function()
			return { Config = { BossScene = "BossScene" } }
		end,
	},
	require = function()
		return Config
	end,
})

local passed, failed = 0, 0
local function check(condition: boolean, label: string)
	if condition then
		passed += 1
	else
		failed += 1
		print(`ÉCHEC : {label}`)
	end
end

local joints = Config.Joints
local DT = 1 / 60
local NOW = 1798909200 -- une heure de serveur réelle : les angles doivent rester précis
local TIP = roblox.Vector3.new(-34.4, 136.8, -26) -- pointe de l'épée telle qu'elle est modelée

local function reaches(moves: any, label: string, lifts: boolean?)
	local wrist = moves.HandL * joints.WristL
	local right = (moves.Sword * joints.WristR - moves.Body * joints.ShoulderR).Magnitude
	local left = (wrist - moves.Body * joints.ShoulderL).Magnitude
	check(right < BossPose.RightReach and left < BossPose.LeftReach, `{label} : un bras trop court`)
	-- Pièces qui se touchent : le coude et les deux poignets
	check(
		(moves.UpperR * joints.ElbowR - moves.LowerR * joints.ElbowR).Magnitude < 0.05,
		`{label} : coude droit ouvert`
	)
	check(
		(moves.UpperL * joints.ElbowL - moves.LowerL * joints.ElbowL).Magnitude < 0.05,
		`{label} : coude gauche ouvert`
	)
	check(
		(moves.LowerR * joints.WristR - moves.HandR * joints.WristR).Magnitude < 0.05,
		`{label} : poignet droit ouvert`
	)
	check((moves.LowerL * joints.WristL - wrist).Magnitude < 0.05, `{label} : poignet gauche ouvert`)
	if not lifts then
		check((wrist - joints.WristL).Magnitude < 0.05, `{label} : la main gauche décolle`)
	end
end

for frame = 0, 60 * 24 do
	local t = NOW + frame * DT
	reaches(BossPose.solve(BossPose.idle(t), t), `repos {frame}`)
end

local runs = {}
for name, clip in Config.Clips do
	table.insert(runs, { Name = name, Clip = clip, Way = 1 })
	if clip.Mirror then
		table.insert(runs, { Name = name, Clip = clip, Way = -1 })
	end
end
for _, run in runs do
	local name, clip = run.Name, run.Clip
	local before
	for frame = 0, math.ceil(clip.Seconds / DT) do
		local elapsed = frame * DT
		local moves = BossPose.solve(BossPose.clip(name, elapsed, NOW + elapsed, run.Way), NOW + elapsed)
		if not clip.Blast or elapsed <= clip.Blast then
			reaches(moves, `{name} {run.Way} {elapsed}`, name == "Beam" or name == "Defeat" or name == "Arrive")
		end
		local wheel = moves.HaloIn * roblox.Vector3.new(50, 75, -94)
		if before and not clip.Blast then
			-- Le rouage tourne sans à-coup : le corps bouge, mais jamais de 20 studs en une image
			check((wheel - before).Magnitude < 20, `{name} {elapsed} : la couronne saute`)
		end
		before = wheel
	end
	for key = 2, #clip.Keys do
		check(clip.Keys[key].Time > clip.Keys[key - 1].Time, `{name} : clés dans le désordre`)
	end
	local last = clip.Keys[#clip.Keys]
	check(
		(clip.Keys[1].Idle or clip.Hidden) and (last.Idle or clip.Blast),
		`{name} : doit partir du repos et y revenir`
	)
	check(last.Time == (clip.Blast or clip.Seconds), `{name} : durée différente de la dernière clé`)
end

-- L'épée est en l'air juste avant l'impact, dans les dalles près du centre à l'impact
local impact = 0
for _, event in Config.Clips.Shock.Events do
	if event.Name == "Impact" then
		impact = event.Time
	end
end
check(impact == 0.9, "Shock : l'impact doit tomber à la fin de l'annonce (doc 14 §3)")
local function tip(elapsed: number): any
	return BossPose.solve(BossPose.clip("Shock", elapsed, NOW + elapsed), NOW).Sword * TIP
end
check(tip(impact - 0.1).Y > 60, "Shock : l'épée arrive au sol trop tôt")
check(tip(impact).Y < 0 and tip(impact).Y > -12, "Shock : la pointe n'est pas dans les dalles à l'impact")
check(roblox.Vector3.new(tip(impact).X, 0, tip(impact).Z).Magnitude < 25, "Shock : l'impact est loin du centre")

-- Le rayon : il ne tire qu'après l'annonce, et passe sur toute la partie de l'arène devant lui
local ray = Config.Ray
check(ray.From == 1, "Beam : l'annonce doit durer 1 s (doc 14 §3)")
check(BossPose.ray(ray.From - 0.01) == nil and BossPose.ray(ray.To + 0.01) == nil, "Beam : tire hors de son temps")
for _, way in { 1, -1 } do
	for _, spot in { { 0, 0 }, { 0, 40 }, { 38, -14 }, { -38, -14 }, { 30, 20 }, { -30, 20 }, { 18, -16 } } do
		local near = math.huge
		for frame = 0, 60 * 3 do
			local from, to = BossPose.ray(frame * DT, way)
			if from and to then
				local at = roblox.Vector3.new(spot[1], 0, spot[2])
				local along = to - from
				local share = math.clamp((at - from):Dot(along) / along:Dot(along), 0, 1)
				near = math.min(near, (from + along * share - at).Magnitude)
			end
		end
		check(near < ray.Radius, `Beam {way} : ne passe pas sur {spot[1]}, {spot[2]} ({near})`)
	end
	-- Le cœur, d'où part le trait, reste à hauteur de joueur pendant tout le tir
	for frame = 0, math.floor((ray.To - ray.From) / DT) do
		local elapsed = ray.From + frame * DT
		local heart = BossPose.solve(BossPose.clip("Beam", elapsed, NOW, way), NOW).Body * Config.Heart
		check(heart.Y > 5 and heart.Y < 14 and heart.Z > -40, `Beam {elapsed} : cœur mal placé {heart}`)
	end
end
-- En surchauffe, le cœur est à portée de lame : bas, et au-dessus de l'arène
for elapsed = 0.95, 4.5, 0.1 do
	local heart = BossPose.solve(BossPose.clip("Overheat", elapsed, NOW), NOW).Body * Config.Heart
	check(heart.Y > 3 and heart.Y < 12 and heart.Z > -36, `Overheat {elapsed} : cœur hors de portée {heart}`)
end

-- La fin : l'aiguille arrive à minuit, les morceaux partent de leur place, et l'épée se plante au centre
local defeat = Config.Clips.Defeat
local at = {}
for _, event in defeat.Events do
	at[event.Name] = event.Time
end
local function finale(elapsed: number): any
	return BossPose.solve(BossPose.clip("Defeat", elapsed, NOW + elapsed), NOW + elapsed)
end
check(at.Blast == defeat.Blast, "Defeat : deux heures différentes pour l'explosion")
check(BossPose.clip("Defeat", at.Midnight, NOW).Midnight > 0.99, "Defeat : l'aiguille n'est pas à minuit")
local calm, blown = finale(at.Blast - 0.001), finale(at.Blast + 0.001)
for name, piece in Config.Scatter.Pieces do
	check(calm[name] ~= nil, `Defeat : pièce inconnue {name}`)
	check((calm[name] * piece.At - blown[name] * piece.At).Magnitude < 1, `Defeat : {name} saute à l'explosion`)
	check((finale(defeat.Seconds)[name] * piece.At).Y < -150, `Defeat : {name} se voit encore à la fin`)
	-- Un morceau ne traverse jamais les dalles
	for elapsed = at.Blast, defeat.Seconds, DT do
		local spot = finale(elapsed)[name] * piece.At
		local inside = roblox.Vector3.new(spot.X, 0, spot.Z).Magnitude < 47
		check(not inside or spot.Y > 6, `Defeat {elapsed} : {name} tombe sur l'arène {spot}`)
	end
end
for name in calm do
	check(name == "Sword" or Config.Scatter.Pieces[name] ~= nil, `Defeat : {name} reste en l'air`)
end
check((calm.Sword * TIP - blown.Sword * TIP).Magnitude < 3, "Defeat : l'épée saute à l'explosion")
for elapsed = at.Blast, at.Plant - 0.1, DT do
	check((finale(elapsed).Sword * TIP).Y > 0, `Defeat {elapsed} : l'épée passe sous l'arène`)
end
for elapsed = at.Plant, defeat.Seconds, 0.1 do
	local point = finale(elapsed).Sword * TIP
	check(point.Y < -4 and point.Y > -12, `Defeat {elapsed} : l'épée n'est pas plantée {point}`)
	check(roblox.Vector3.new(point.X, 0, point.Z).Magnitude < 10, `Defeat {elapsed} : l'épée est loin du centre`)
end

-- Les coups reçus : douze par seconde n'arrachent aucun bras, et la main frappée reste en place
for _, name in { "Idle", "Shock", "Overheat", "Bolts" } do
	for frame = 0, 180 do
		local now = NOW + frame * DT
		local hits = {}
		for index = 0, 11 do
			table.insert(hits, { At = now - index / 12, Force = 1.6, Side = 1 - 2 * (index % 2) })
		end
		local pose = if name == "Idle" then BossPose.idle(now) else BossPose.clip(name, frame * DT, now)
		reaches(BossPose.solve(BossPose.flinch(pose, hits, now), now), `{name} {frame} : sous les coups`)
	end
end

print(`BossPoseTest : {passed} OK, {failed} échec(s)`)
if failed > 0 then
	process.exit(1)
end
