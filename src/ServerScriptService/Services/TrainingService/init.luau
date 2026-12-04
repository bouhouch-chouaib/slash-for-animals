--!strict
-- Entraînement au mannequin (doc 02 §11). Le serveur tient la session : il compte les coups
-- (1 toutes les Dummies.StrikeInterval s), calcule la série, fait apparaître les bulles x2 et
-- donne la Range. Le client ne peut que démarrer, arrêter et cliquer une bulle : rien de ce qu'il
-- envoie ne change le nombre de coups ni leur gain.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Dummies = require(ReplicatedStorage.Config.Dummies)
local World = require(ReplicatedStorage.Config.World)
local Net = require(ReplicatedStorage.Shared.Net)
local TrainingMath = require(ReplicatedStorage.Shared.TrainingMath)
local DataService = require(ServerScriptService.Services.DataService)
local PlotService = require(ServerScriptService.Services.PlotService)
local ShopService = require(ServerScriptService.Services.ShopService)
local DummyModel = require(script.DummyModel)

type Bubble = { Id: number, ExpiresAt: number }

type Session = {
	Dummy: Dummies.Dummy,
	Model: Model,
	StartedAt: number,
	NextStrikeAt: number,
	Strikes: number,
	BoostUntil: number,
	NextBubbleAt: number,
	Bubble: Bubble?,
}

type Result = { ok: boolean, reason: string?, [string]: any }

local DUMMY_NAME = "Dummy"

local TrainingService = {}

local sessions: { [Player]: Session } = {}
local bubbleSerial = 0
local rng = Random.new()

local trainStrike: RemoteEvent
local trainBubble: RemoteEvent
local trainStopped: RemoteEvent

local function fail(reason: string): Result
	return { ok = false, reason = reason }
end

-- Racine du personnage s'il est vivant
local function aliveRoot(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- Pied du mannequin : sur le socle de dalles, tourné vers le portillon (+X du plot), là où le
-- joueur se met en garde
local function dummyPivot(plot: PlotService.Plot): CFrame
	local spot = plot.DummySpot
	return CFrame.new(spot.Position - Vector3.new(0, spot.Size.Y / 2, 0))
		* plot.CFrame.Rotation
		* CFrame.Angles(0, -math.pi / 2, 0)
end

local function horizontalDistance(a: Vector3, b: Vector3): number
	return (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude
end

local function stop(player: Player, reason: string?)
	if sessions[player] == nil then
		return
	end
	sessions[player] = nil
	-- reason = nil quand c'est le joueur qui a demandé l'arrêt : il le sait déjà
	if reason and player.Parent == Players then
		trainStopped:FireClient(player, reason)
	end
end

-- Pose (ou remplace) le mannequin du plot selon le DummyLevel du joueur
local function refreshDummy(player: Player)
	local plot = PlotService:GetPlot(player)
	local data = DataService:GetData(player)
	if not plot or not data then
		return
	end
	stop(player, "DummyChanged")

	local existing = plot.Model:FindFirstChild(DUMMY_NAME)
	local dummy = Dummies.ByLevel[data.DummyLevel]
	plot.Model:SetAttribute("DummyLevel", data.DummyLevel)
	if existing and dummy and existing:GetAttribute("DummyId") == dummy.Id then
		return
	end
	if existing then
		existing:Destroy()
	end
	if dummy then
		local model = DummyModel.build(DUMMY_NAME, dummy, dummyPivot(plot))
		CollectionService:AddTag(model, World.Tags.Dummy)
		model.Parent = plot.Model
	end
end

local function clearDummy(player: Player, plot: PlotService.Plot)
	stop(player, nil)
	local existing = plot.Model:FindFirstChild(DUMMY_NAME)
	if existing then
		existing:Destroy()
	end
	plot.Model:SetAttribute("DummyLevel", 0)
end

local function scheduleBubble(session: Session, now: number)
	session.NextBubbleAt = now + TrainingMath.bubbleDelay(rng:NextNumber(), Dummies.Bubble)
end

local function start(player: Player): Result
	local data = DataService:GetData(player)
	local plot = PlotService:GetPlot(player)
	if not data or not plot then
		return fail("NotLoaded")
	end
	if sessions[player] then
		return fail("AlreadyTraining")
	end
	local dummy = Dummies.ByLevel[data.DummyLevel]
	local model = plot.Model:FindFirstChild(DUMMY_NAME)
	if not dummy or not model or not model:IsA("Model") then
		return fail("NoDummy")
	end
	local root = aliveRoot(player)
	if not root then
		return fail("NoCharacter")
	end
	local pivot = dummyPivot(plot)
	if horizontalDistance(root.Position, pivot.Position) > Dummies.InteractDistance then
		return fail("TooFar")
	end

	-- Mise en garde : devant le mannequin (côté portillon), face à lui, à la hauteur du personnage
	local standPosition = (pivot * CFrame.new(0, 0, -Dummies.StandDistance)).Position
	local feet = Vector3.new(standPosition.X, root.Position.Y, standPosition.Z)
	local stand = CFrame.lookAt(feet, Vector3.new(pivot.X, root.Position.Y, pivot.Z))
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = stand

	local now = os.clock()
	local session: Session = {
		Dummy = dummy,
		Model = model,
		StartedAt = now,
		NextStrikeAt = now + Dummies.StrikeInterval,
		Strikes = 0,
		BoostUntil = 0,
		NextBubbleAt = 0,
		Bubble = nil,
	}
	scheduleBubble(session, now)
	sessions[player] = session
	return { ok = true, stand = stand, dummy = model, streak = Dummies.Streak.Start }
end

local function strike(player: Player, session: Session, now: number)
	session.Strikes += 1
	local streak = TrainingMath.streak(now - session.StartedAt, Dummies.Streak)
	local boosted = now < session.BoostUntil
	local gain = TrainingMath.gain(session.Dummy.Gain, streak, if boosted then Dummies.Bubble.Mult else 1)

	local data = DataService:GetData(player)
	if not data then
		return
	end
	DataService:Set(player, "Range", TrainingMath.round1(data.Range + gain))
	DataService:Set(player, "TotalRangeTrained", TrainingMath.round1(data.TotalRangeTrained + gain))

	trainStrike:FireClient(player, { gain = gain, streak = streak, boosted = boosted, count = session.Strikes })
	-- Les autres joueurs voient le mannequin réagir (leur client écoute cet attribut)
	session.Model:SetAttribute("Strikes", session.Strikes)
end

local function step(player: Player, session: Session, now: number)
	local root = aliveRoot(player)
	if not root then
		stop(player, "Died")
		return
	end
	if not session.Model.Parent then
		stop(player, "DummyChanged")
		return
	end
	local dummyPosition = (session.Model.PrimaryPart :: BasePart).Position
	if horizontalDistance(root.Position, dummyPosition) > Dummies.StopDistance then
		stop(player, "TooFar")
		return
	end

	-- Un seul coup par passage : un serveur qui rame ne rattrape pas les coups en rafale
	if now >= session.NextStrikeAt then
		session.NextStrikeAt = math.max(session.NextStrikeAt + Dummies.StrikeInterval, now)
		strike(player, session, now)
	end

	local bubble = session.Bubble
	if bubble and now > bubble.ExpiresAt + Dummies.Bubble.Grace then
		session.Bubble = nil
		bubble = nil
	end
	if not bubble and now >= session.NextBubbleAt then
		bubbleSerial += 1
		local area = Dummies.Bubble.Area
		session.Bubble = { Id = bubbleSerial, ExpiresAt = now + Dummies.Bubble.Lifetime }
		scheduleBubble(session, now)
		trainBubble:FireClient(player, {
			id = bubbleSerial,
			x = rng:NextNumber(area.MinX, area.MaxX),
			y = rng:NextNumber(area.MinY, area.MaxY),
			expiresIn = Dummies.Bubble.Lifetime,
		})
	end
end

local function popBubble(player: Player, bubbleId: any): Result
	if type(bubbleId) ~= "number" then
		return fail("BadRequest")
	end
	local session = sessions[player]
	if not session then
		return fail("NotTraining")
	end
	local bubble = session.Bubble
	local now = os.clock()
	if not bubble or bubble.Id ~= bubbleId then
		return fail("UnknownBubble")
	end
	session.Bubble = nil
	if now > bubble.ExpiresAt + Dummies.Bubble.Grace then
		return fail("Expired")
	end
	session.BoostUntil = now + Dummies.Bubble.Duration
	return { ok = true, duration = Dummies.Bubble.Duration, mult = Dummies.Bubble.Mult }
end

-- Achat du mannequin suivant (Remote Purchase {kind = "Dummy", id})
local function buyDummy(player: Player, id: string): (boolean, string?)
	local data = DataService:GetData(player)
	if not data then
		return false, "NotLoaded"
	end
	local nextDummy = Dummies.ByLevel[data.DummyLevel + 1]
	if not nextDummy or not nextDummy.V0 then
		return false, "MaxLevel"
	end
	if id ~= nextDummy.Id then
		return false, "WrongItem"
	end
	if sessions[player] then
		return false, "Training" -- il faut quitter l'entraînement pour améliorer
	end
	if not ShopService:Charge(player, nextDummy.Price) then
		return false, "NotEnoughCash"
	end
	DataService:Set(player, "DummyLevel", nextDummy.Level) -- → Changed → refreshDummy
	return true, nil
end

function TrainingService:IsTraining(player: Player): boolean
	return sessions[player] ~= nil
end

function TrainingService:Init()
	trainStrike = Net.event("TrainStrike")
	trainBubble = Net.event("TrainBubble")
	trainStopped = Net.event("TrainStopped")
	ShopService:RegisterKind("Dummy", buyDummy)
end

function TrainingService:Start()
	PlotService.PlotAssigned:Connect(refreshDummy)
	PlotService.PlotReleased:Connect(clearDummy)
	DataService.ProfileLoaded:Connect(function(player: Player)
		refreshDummy(player)
	end)
	DataService.Changed:Connect(function(player: Player, key: string)
		if key == "DummyLevel" then
			refreshDummy(player)
		end
	end)
	for _, player in Players:GetPlayers() do
		refreshDummy(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		sessions[player] = nil
	end)

	Net.func("StartTraining").OnServerInvoke = function(player: Player)
		return start(player)
	end
	Net.func("StopTraining").OnServerInvoke = function(player: Player)
		stop(player, nil)
		return { ok = true }
	end
	Net.func("PopBubble").OnServerInvoke = popBubble

	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		for player, session in sessions do
			step(player, session, now)
		end
	end)
end

return TrainingService
