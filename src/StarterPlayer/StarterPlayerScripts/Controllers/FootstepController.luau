--!strict
-- Bruits de pas (doc 07 §4) : remplace la boucle « plastique » de Roblox par un pas dans l'herbe à
-- chaque appui. Un pied se pose quand l'écart avant-arrière entre les deux pieds atteint son maximum :
-- le son suit donc l'animation, quelle que soit la vitesse. Vaut pour tous les joueurs.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Controllers = script.Parent
local SoundController = require(Controllers.SoundController)
local Sounds = require(game:GetService("ReplicatedStorage").Config.Sounds)

local FootstepController = {}

local STEP = "step_grass"
local MIN_STRIDE = 0.6 -- écart entre les pieds (studs) à partir duquel c'est un pas
local JITTER = 0.02 -- mouvement plus petit : ignoré

type Walker = { Root: BasePart, Left: BasePart, Right: BasePart, Loop: Sound, Gap: number, Way: number }

local walkers: { [Model]: Walker } = {}

local function add(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local left = character:WaitForChild("LeftFoot", 10)
	local right = character:WaitForChild("RightFoot", 10)
	local loop = root and root:WaitForChild("Running", 10) -- boucle de pas créée par Roblox
	if
		not (root and root:IsA("BasePart"))
		or not (left and left:IsA("BasePart"))
		or not (right and right:IsA("BasePart"))
		or not (loop and loop:IsA("Sound"))
		or not character.Parent
	then
		return
	end
	loop.Volume = 0 -- muette, mais Roblox la lance et l'arrête toujours : elle dit si le joueur court au sol
	walkers[character] = { Root = root, Left = left, Right = right, Loop = loop, Gap = 0, Way = 0 }
end

local function watch(player: Player)
	player.CharacterAdded:Connect(add)
	player.CharacterRemoving:Connect(function(character)
		walkers[character] = nil
	end)
	if player.Character then
		task.spawn(add, player.Character)
	end
end

local function step()
	for character, walker in walkers do
		if not character.Parent then
			walkers[character] = nil
			continue
		end
		local gap = (walker.Left.Position - walker.Right.Position):Dot(walker.Root.CFrame.LookVector)
		local change = gap - walker.Gap
		if math.abs(change) > JITTER then
			local way = math.sign(change)
			if way ~= walker.Way and walker.Gap * walker.Way > MIN_STRIDE and walker.Loop.Playing then
				SoundController:Play(STEP, walker.Root)
			end
			walker.Way = way
		end
		walker.Gap = gap
	end
end

function FootstepController:Start()
	if Sounds.List[STEP].Id == "" then
		return -- pas de fichier : on garde les pas de Roblox
	end
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerAdded:Connect(watch)
	RunService.PreRender:Connect(step)
end

return FootstepController
