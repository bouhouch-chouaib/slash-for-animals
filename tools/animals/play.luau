--!nocheck
-- Essai d'animaux en jeu, côté client (doc 11). Posé dans ReplicatedStorage par A.try (studio.lua), enlevé par A.finish :
-- il ne fait pas partie du jeu. Dans un playtest, par ropilot_test_run_client_lua :
--   T = require(game.ReplicatedStorage.AtelierAnimaux_<ton compte>)   -- la ligne exacte est affichée par A.try
--   T.show({ { "Tengu", "walk" }, { "Tengu", 3.2 }, { "Tengu", 6.0, "Gold" } })   -- marche, ou instant d'Idle
--   T.reveal("Tengu")       -- l'œuf (capture à +2,6 s), puis T.wait() : la carte de révélation
-- Les réglages du dépôt remplacent ceux du jeu chez ce seul joueur : on essaie un animal avant sa fusion, sans toucher
-- à la sauvegarde ni au code de la place commune.

local TRIED = {}

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Animals = require(RS.Config.Animals)
local AnimalAnims = require(RS.Config.AnimalAnims)
local Moves = require(RS.Config.AnimalMoves)
local Zones = require(RS.Config.Zones)
local Strings = require(RS.Shared.Strings)
local AnimalRig = require(RS.Shared.AnimalRig)
local Build = require(RS.Shared.ProvisionalAnimal)

for id, new in TRIED do
	Animals.ById[id] = new.Animal
	AnimalAnims.ById[id] = new.Anims
	if Moves.ById then
		Moves.ById[id] = new.Move
	end
	Strings.Languages.en["Animal." .. id] = new.Name
end

local T = {}
local shown, done = {}, true
local camera = workspace.CurrentCamera

local function scene(id, back)
	for _, gui in Players.LocalPlayer.PlayerGui:GetChildren() do
		if gui:IsA("ScreenGui") then
			gui.Enabled = false
		end
	end
	local ambient = workspace:FindFirstChild("AmbientAnimals")
	if ambient then
		ambient.Parent = nil
	end
	for _, item in shown do
		item.Model:Destroy()
	end
	table.clear(shown)
	local z = -((Zones.ById[Animals.ById[id].Zone] or Zones.List[1]).Index - 1) * Zones.Layout.ZoneLength - Zones.Layout.Head - 52
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 60
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 9, z + back), Vector3.new(0, 6, z))
	return z
end

function T.show(list)
	local width = 0
	for _, item in list do
		width = math.max(width, Animals.ById[item[1]].Height * 1.45)
	end
	local z = scene(list[1][1], math.max(28, width * #list * 0.75))
	for i, item in list do
		local id, what = item[1], item[2]
		local x = (i - (#list + 1) / 2) * width
		local pivot = CFrame.new(x, 0.1, z) * CFrame.Angles(0, math.pi - x / 60, 0)
		local model = Build.build("Essai" .. i, id, item[3], "Normal", pivot, "Caught")
		model.Parent = workspace
		local walks = what == "walk"
		local rig = AnimalRig.animate(model, id, if walks then 0 else what / AnimalAnims.ById[id].Idle.Seconds)
		local move = (Moves.ById or Moves)[id]
		table.insert(shown, { Model = model, Rig = rig, Speed = if walks then (move and move.Speed or 5) else 0 })
	end
	return #shown
end

function T.reveal(id, mutation)
	local z = scene(id, 28)
	local C = Players.LocalPlayer.PlayerScripts.Controllers.CinematicController
	local hud = require(C.CinematicHud).new()
	local catch = require(C.CatchHud).new(hud.Gui)
	hud.Gui.Enabled = true
	local animal, spot = Animals.ById[id], Vector3.new(0, 0.1, z)
	local prey = Build.build("Prey", id, nil, "Normal", CFrame.new(spot))
	prey.Parent = workspace
	done = false
	task.delay(1, function()
		local outcome = require(C.Outcome).new({
			Camera = camera,
			Hud = hud,
			Catch = catch,
			Animal = animal,
			Model = prey,
			Gui = hud.Gui,
			Spot = spot,
			Height = animal.Height,
			Toward = Vector3.zAxis,
			Right = Vector3.xAxis,
			Fov = 60,
			Result = { mutation = mutation, size = "Normal", income = animal.Income, oneIn = 18, oneInSteps = { { kind = "Species", id = id, oneIn = 18 } } },
		})
		require(C.Sequencer).play(outcome.Steps)
		prey:Destroy()
		done = true
	end)
	task.wait(3.6)
end

-- Attend la fin de la révélation, sans dépasser les 10 s d'un appel
function T.wait()
	local start = os.clock()
	while not done and os.clock() - start < 8 do
		task.wait(0.05)
	end
	task.wait(0.6)
	return done
end

game:GetService("RunService").Heartbeat:Connect(function(dt)
	for _, item in shown do
		item.Rig:Step(dt, dt * item.Speed)
	end
end)

return T
