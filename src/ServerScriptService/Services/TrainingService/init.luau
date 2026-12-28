--!strict
-- Entraînement au mannequin (doc 02 §11). Coin d'entraînement à droite du portillon : un cercle en
-- pointillés au sol, un rail et le mannequin sur son socle, au bord du cercle. Quand le joueur entre
-- dans le cercle, il est figé en garde au centre (racine ancrée : seul QUITTER le libère) et le
-- mannequin glisse sur le rail jusqu'à sa place de combat ; il revient quand la session s'arrête.
-- Le serveur ne bouge pas le mannequin : il donne la distance visée (attribut RailDistance) et
-- chaque client joue la glissade (TrainingController/Slide). Le serveur tient la session : il
-- compte les coups (1 toutes les Dummies.StrikeInterval s), calcule la série, fait apparaître les
-- bulles x2 et x3 et donne la Range. Le client ne peut que démarrer, arrêter et cliquer une bulle : rien
-- de ce qu'il envoie ne change le nombre de coups ni leur gain.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Dummies = require(ReplicatedStorage.Config.Dummies)
local Trails = require(ReplicatedStorage.Config.Trails)
local World = require(ReplicatedStorage.Config.World)
local Net = require(ReplicatedStorage.Shared.Net)
local Signal = require(ReplicatedStorage.Shared.Signal)
local TrailMath = require(ReplicatedStorage.Shared.TrailMath)
local TrainingMath = require(ReplicatedStorage.Shared.TrainingMath)
local BonusService = require(ServerScriptService.Services.BonusService)
local DataService = require(ServerScriptService.Services.DataService)
local PlotService = require(ServerScriptService.Services.PlotService)
local ShopService = require(ServerScriptService.Services.ShopService)
local DummyModel = require(script.DummyModel)
local TrainingRail = require(script.TrainingRail)
local TrainingRing = require(script.TrainingRing)

type Bubble = { Id: number, Mult: number, ExpiresAt: number }

type Session = {
	Dummy: Dummies.Dummy,
	Model: Model,
	Plot: PlotService.Plot,
	Stand: CFrame,
	Fight: CFrame,
	StartedAt: number,
	NextStrikeAt: number,
	Strikes: number,
	BoostLeft: number, -- coups multipliés restants…
	BoostMult: number, -- …et leur multiplicateur (2 ou 3)
	Bubbles: number, -- bulles apparues depuis le début de la séance
	NextBubbleAt: number,
	Bubble: Bubble?,
}

type Result = { ok: boolean, reason: string?, [string]: any }

local DUMMY_NAME = "Dummy"
local RING_NAME = "TrainingRing"
local RAIL_NAME = "TrainingRail"

local TrainingService = {}

TrainingService.Trained = Signal.new() -- (player, gain) : un coup a donné de la Range
TrainingService.BubblePopped = Signal.new() -- (player)
TrainingService.Stopped = Signal.new() -- (player) : sorti du cercle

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

-- Centre du cercle, au sol, orienté comme le plot (-Z = vers la pelouse et le canyon)
local function ringCenter(plot: PlotService.Plot): CFrame
	local spot = plot.DummySpot
	return CFrame.new(spot.Position - Vector3.new(0, spot.Size.Y / 2, 0)) * plot.CFrame.Rotation
end

-- Pied du socle à `distance` du centre, posé sur le rail côté pelouse, tourné vers le centre
local function dummyGround(plot: PlotService.Plot, distance: number): CFrame
	return ringCenter(plot) * CFrame.new(0, Dummies.Rail.Height, -distance) * CFrame.Angles(0, math.pi, 0)
end

-- Racine du mannequin à la distance 0 du rail : à la distance d, elle est en RailOrigin * (0, 0, d)
-- (le mannequin regarde le centre, son +Z part vers la pelouse)
local function railOrigin(plot: PlotService.Plot): CFrame
	return dummyGround(plot, 0) * CFrame.new(0, Dummies.Plinth.Height, 0)
end

-- Distance visée sur le rail : chaque client fait glisser le mannequin jusque-là
local function slide(model: Model, distance: number)
	model:SetAttribute("RailDistance", distance)
end

-- Fige (ou libère) le personnage : pendant la séance, seul QUITTER le fait sortir
local function freeze(player: Player, frozen: boolean)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.Anchored = frozen
	end
end

local function horizontalDistance(a: Vector3, b: Vector3): number
	return (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude
end

local function stop(player: Player, reason: string?)
	local session = sessions[player]
	if session == nil then
		return
	end
	sessions[player] = nil
	-- Le mannequin revient attendre au bord du cercle, le joueur est libéré
	if session.Model.Parent then
		slide(session.Model, Dummies.RestDistance)
	end
	freeze(player, false)
	-- reason = nil quand c'est le joueur qui a demandé l'arrêt : il le sait déjà
	if reason and player.Parent == Players then
		trainStopped:FireClient(player, reason)
	end
	TrainingService.Stopped:Fire(player)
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

	-- Le cercle et le rail ne sont posés que s'il y a un mannequin à frapper
	for name, build in { [RING_NAME] = TrainingRing.build, [RAIL_NAME] = TrainingRail.build } do
		local piece = plot.Model:FindFirstChild(name)
		if dummy and not piece then
			build(name, ringCenter(plot)).Parent = plot.Model
		elseif not dummy and piece then
			piece:Destroy()
		end
	end

	if existing and dummy and existing:GetAttribute("DummyId") == dummy.Id then
		return
	end
	if existing then
		existing:Destroy()
	end
	if dummy then
		local model = DummyModel.build(DUMMY_NAME, dummy, dummyGround(plot, Dummies.RestDistance))
		model:SetAttribute("RailOrigin", railOrigin(plot))
		model:SetAttribute("RailDistance", Dummies.RestDistance)
		CollectionService:AddTag(model, World.Tags.Dummy)
		model.Parent = plot.Model
	end
end

local function clearDummy(player: Player, plot: PlotService.Plot)
	stop(player, nil)
	for _, name in { DUMMY_NAME, RING_NAME, RAIL_NAME } do
		local existing = plot.Model:FindFirstChild(name)
		if existing then
			existing:Destroy()
		end
	end
	plot.Model:SetAttribute("DummyLevel", 0)
end

-- Bulle à heure fixe : la première FirstDelay s après le début, puis une toutes les Interval s
local function scheduleBubble(session: Session, now: number, first: boolean?)
	session.NextBubbleAt = now + (if first then Dummies.Bubble.FirstDelay else Dummies.Bubble.Interval)
end

local function start(player: Player): Result
	local data = DataService:GetData(player)
	local plot = PlotService:GetPlot(player)
	if not data or not plot then
		return fail("NotLoaded")
	end
	local current = sessions[player]
	if current then
		-- Le client a perdu le fil (réponse perdue, contrôleur relancé) : on lui redonne sa séance
		freeze(player, true)
		return {
			ok = true,
			stand = current.Stand,
			fight = current.Fight,
			dummy = current.Model,
			streak = TrainingMath.streak(os.clock() - current.StartedAt, Dummies.Streak),
		}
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
	-- Il faut être dans le cercle (marge pour la latence)
	local center = ringCenter(plot)
	if horizontalDistance(root.Position, center.Position) > Dummies.Ring.Radius + Dummies.Ring.EnterTolerance then
		return fail("TooFar")
	end

	-- Mise en garde au centre du cercle, face à la pelouse ; le mannequin recule à sa place de combat
	local fight = dummyGround(plot, Dummies.StandDistance)
	-- Hauteur prise au sol et pas sur le personnage : entré en sautant, il ne reste pas figé en l'air
	local humanoid = (player.Character :: Model):FindFirstChildOfClass("Humanoid") :: Humanoid
	local y = center.Y + humanoid.HipHeight + root.Size.Y / 2
	local feet = Vector3.new(center.X, y, center.Z)
	local stand = CFrame.lookAt(feet, Vector3.new(fight.X, y, fight.Z))
	PlotService:Hold(player, nil) -- l'animal en main va dans le sac
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = stand
	freeze(player, true)
	slide(model, Dummies.StandDistance)

	-- Le premier coup part quand le mannequin est arrivé au bout du rail (Dummies.FirstStrikeSeconds)
	local now = os.clock()
	local session: Session = {
		Dummy = dummy,
		Model = model,
		Plot = plot,
		Stand = stand,
		Fight = fight,
		StartedAt = now,
		NextStrikeAt = now + Dummies.FirstStrikeSeconds,
		Strikes = 0,
		BoostLeft = 0,
		BoostMult = 1,
		Bubbles = 0,
		NextBubbleAt = 0,
		Bubble = nil,
	}
	scheduleBubble(session, now, true)
	sessions[player] = session
	return { ok = true, stand = stand, fight = fight, dummy = model, streak = Dummies.Streak.Start }
end

-- Les traînées de l'Index gagnées, les bonus achetés et la flamme du jour augmentent chaque gain de Range
local function bonusOf(player: Player, data: any): number
	return TrailMath.multiplier(data.TrailsUnlocked, Trails.List, "Range")
		* BonusService:RangeMult(player)
		* BonusService:FlameMult(player)
end

-- Range que lui rapporteraient `seconds` secondes avec son mannequin (prises : LaunchService)
function TrainingService:Worth(player: Player, seconds: number): number
	local data = DataService:GetData(player)
	if not data then
		return 0
	end
	local dummy = Dummies.ByLevel[math.max(data.DummyLevel, 1)]
	return TrainingMath.worth(seconds, dummy.Gain, Dummies.StrikeInterval, bonusOf(player, data))
end

local function strike(player: Player, session: Session, now: number)
	session.Strikes += 1
	local streak = TrainingMath.streak(now - session.StartedAt, Dummies.Streak)
	local mult = 1
	if session.BoostLeft > 0 then
		session.BoostLeft -= 1
		mult = session.BoostMult
	end

	local data = DataService:GetData(player)
	if not data then
		return
	end
	local gain = TrainingMath.gain(session.Dummy.Gain, streak, mult * bonusOf(player, data))
	DataService:Set(player, "Range", TrainingMath.round1(data.Range + gain))
	DataService:Set(player, "TotalRangeTrained", TrainingMath.round1(data.TotalRangeTrained + gain))

	trainStrike:FireClient(player, { gain = gain, streak = streak, mult = mult, count = session.Strikes })
	TrainingService.Trained:Fire(player, gain)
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
	if horizontalDistance(root.Position, session.Stand.Position) > Dummies.StopDistance then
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
		session.Bubbles += 1
		local area = Dummies.Bubble.Area
		local mult, lifetime = TrainingMath.bubble(session.Bubbles, Dummies.Bubble)
		session.Bubble = { Id = bubbleSerial, Mult = mult, ExpiresAt = now + lifetime }
		scheduleBubble(session, now)
		trainBubble:FireClient(player, {
			id = bubbleSerial,
			x = rng:NextNumber(area.MinX, area.MaxX),
			y = rng:NextNumber(area.MinY, area.MaxY),
			expiresIn = lifetime,
			mult = mult,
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
	local strikes = rng:NextInteger(Dummies.Bubble.Strikes.Min, Dummies.Bubble.Strikes.Max)
	-- Les coups de la bulle d'avant sont toujours finis (Interval) : un seul multiplicateur à la fois
	session.BoostLeft = strikes
	session.BoostMult = bubble.Mult
	TrainingService.BubblePopped:Fire(player)
	return { ok = true, strikes = strikes, mult = bubble.Mult }
end

-- Achat du mannequin suivant (Remote Purchase {kind = "Dummy", id})
local function buyDummy(player: Player, id: string): (boolean, string?)
	local data = DataService:GetData(player)
	if not data then
		return false, "NotLoaded"
	end
	local nextDummy = Dummies.ByLevel[data.DummyLevel + 1]
	if not nextDummy then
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
