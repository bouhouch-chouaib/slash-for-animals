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

local function reaches(moves: any, label: string)
	local right = (moves.Sword * joints.WristR - moves.Body * joints.ShoulderR).Magnitude
	local left = (joints.WristL - moves.Body * joints.ShoulderL).Magnitude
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
	check((moves.LowerL * joints.WristL - joints.WristL).Magnitude < 0.05, `{label} : la main gauche décolle`)
end

for frame = 0, 60 * 24 do
	local t = NOW + frame * DT
	reaches(BossPose.solve(BossPose.idle(t), t), `repos {frame}`)
end

for name, clip in Config.Clips do
	local before
	for frame = 0, math.ceil(clip.Seconds / DT) do
		local elapsed = frame * DT
		local moves = BossPose.solve(BossPose.clip(name, elapsed, NOW + elapsed), NOW + elapsed)
		reaches(moves, `{name} {elapsed}`)
		local wheel = moves.HaloIn * roblox.Vector3.new(50, 75, -94)
		if before then
			-- Le rouage tourne sans à-coup : le corps bouge, mais jamais de 20 studs en une image
			check((wheel - before).Magnitude < 20, `{name} {elapsed} : la couronne saute`)
		end
		before = wheel
	end
	for key = 2, #clip.Keys do
		check(clip.Keys[key].Time > clip.Keys[key - 1].Time, `{name} : clés dans le désordre`)
	end
	check(clip.Keys[1].Idle and clip.Keys[#clip.Keys].Idle, `{name} : doit partir du repos et y revenir`)
	check(clip.Keys[#clip.Keys].Time == clip.Seconds, `{name} : durée différente de la dernière clé`)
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

print(`BossPoseTest : {passed} OK, {failed} échec(s)`)
if failed > 0 then
	process.exit(1)
end
