--!strict
-- Capture (doc 02 §7, §8). Le serveur décide de tout ce qui compte :
--   • les dés du joueur (ceux de sa lame + ses dés bonus), leurs faces et la chance L ;
--   • la mutation et la taille, tirées avec la chance (ou dans les tables du Lucky Slash) ;
--   • la cote finale, les marches de la cote pour la révélation, et le palier d'attaque (lame et jauge) ;
--   • la remise de l'animal, tout de suite : une capture ne peut pas échouer. Il est dans le
--     sac et suit le joueur jusqu'à son plot (PlotService) ; l'espèce entre dans l'Index ;
--   • l'annonce à tout le serveur d'une très grosse prise.
-- LaunchService l'appelle aux deux moments fixés par le GDD : RollDice quand les dés roulent
-- (après la jauge en Lancer, après le choix en Sniper), Capture quand la cible est fixée
-- (à l'impact en Lancer, au verrouillage en Sniper). Le client ne fait que montrer le résultat.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local Launch = require(ReplicatedStorage.Config.Launch)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local CurrentBlade = require(ReplicatedStorage.Shared.CurrentBlade)
local Net = require(ReplicatedStorage.Shared.Net)
local PlotMath = require(ReplicatedStorage.Shared.PlotMath)
local RollMath = require(ReplicatedStorage.Shared.RollMath)
local AdminAbuse = require(ReplicatedStorage.Config.AdminAbuse)
local AdminMath = require(ReplicatedStorage.Shared.AdminMath)
local Signal = require(ReplicatedStorage.Shared.Signal)
local BerryService = require(ServerScriptService.Services.BerryService)
local DataService = require(ServerScriptService.Services.DataService)
local PlotService = require(ServerScriptService.Services.PlotService)

-- Dés lancés pour une capture
export type Dice = {
	Blade: string,
	Types: { string },
	Faces: { number },
	Exceptional: boolean,
	Luck: number, -- produit des faces × bonus EXCEPTIONNEL
}

-- Ce que le client reçoit pour scénariser la cinématique (doc 06 §3, `result`)
export type Result = {
	uid: string,
	id: string,
	mutation: string,
	size: string,
	oneIn: number,
	oneInSteps: { { kind: string, id: string, oneIn: number } },
	attackTier: number,
	luckySlash: boolean,
	income: number, -- $/s de l'animal, pour la révélation
	newSpecies: boolean, -- première capture de cette espèce (Index)
	range: number?, -- Range gagnée avec la prise, versée au retour (LaunchService)
	biome: string?, -- biome que cette Range débloque
}

local TIER_COUNT = Launch.ShowTiers.Count

local CaptureService = {}

-- (player, result, dice) : un animal vient d'être capturé et remis
CaptureService.Captured = Signal.new()

local rng = Random.new()
local announceRemote: RemoteEvent
local forcedTier: { [Player]: number } = {} -- commande de debug /tier
local forcedMutation: { [Player]: string } = {} -- commande de debug /mutation
local forcedSize: { [Player]: string } = {} -- commande de debug /clip

-- Chance offerte à tout le serveur (/luck) ; ses clients la lisent dans les attributs LuckMult et LuckUntil du Workspace
local luckMult, luckUntil = 1, 0

local function random(): number
	return rng:NextNumber()
end

-- Lance les dés du joueur. `exceptional` : jauge arrêtée dans la zone EXCEPTIONNELLE.
function CaptureService:RollDice(player: Player, exceptional: boolean): Dice?
	local data = DataService:GetData(player)
	if not data then
		return nil
	end
	local blade = CurrentBlade.get(player)
	local types = RollMath.diceList(blade.Dice, data.ExtraDice :: any, Rolls.DiceOrder)
	local faces, product = RollMath.rollDice(types, Rolls.DiceFaces, random)
	return {
		Blade = blade.Id,
		Types = types,
		Faces = faces,
		Exceptional = exceptional,
		Luck = RollMath.luck(product, exceptional, Launch.Exceptional.LuckMult),
	}
end

-- Copie des dés pour le client (`dice` des réponses de ReleaseGauge et SelectTarget)
function CaptureService.dicePayload(dice: Dice): { [string]: any }
	return {
		blade = dice.Blade,
		types = dice.Types,
		faces = dice.Faces,
		exceptional = dice.Exceptional,
		L = dice.Luck,
	}
end

-- Tire la mutation et la taille de l'animal touché, le remet au joueur et renvoie le résultat
-- à montrer. `speciesOneIn` : cote de l'espèce à cet endroit (LaunchService) ; `zone` : biome de la capture.
-- `showTier` : palier du spectacle de ce lancer (Launch.ShowTiers).
-- `fixed` : mutation et taille imposées (tutoriel) ; la cote montrée reste celle du vrai tirage.
function CaptureService:Capture(
	player: Player,
	animalId: string,
	speciesOneIn: number,
	dice: Dice,
	zone: string,
	showTier: number,
	fixed: { Mutation: string, Size: string }?
): Result?
	local data = DataService:GetData(player)
	if not data or not Animals.ById[animalId] then
		return nil
	end

	-- Lucky Slash : consommé par cette capture (doc 02 §7)
	local luckySlash = not fixed and data.LuckySlash > 0
	local tables: any = Rolls
	local wished = if fixed then fixed.Mutation else forcedMutation[player]
	local wishedSize = if fixed then fixed.Size else forcedSize[player]
	local forced = wished ~= nil or wishedSize ~= nil
	if forced then
		forcedMutation[player] = nil
		forcedSize[player] = nil
		tables = table.clone(Rolls :: any)
		tables.LuckySlash = {
			Mutations = if wished
				then { { Id = wished, P = 1 } }
				elseif luckySlash then Rolls.LuckySlash.Mutations
				else nil,
			Sizes = if wishedSize
				then { { Id = wishedSize, P = 1 } }
				elseif luckySlash then Rolls.LuckySlash.Sizes
				else nil,
		}
	end
	-- Baies de chance : elles servent à cette capture (pas au tutoriel, dont le résultat est imposé)
	local berries = if fixed then nil else BerryService:Boost(player)
	local boost = berries
	if not fixed and not luckySlash and Workspace:GetServerTimeNow() < luckUntil then
		boost = AdminMath.withLuck(berries, AdminAbuse.Luck.Targets, luckMult)
	end
	-- La malchance ne compte que sur les vrais tirages : ni Lucky Slash, ni prise imposée
	local debts = if luckySlash or forced then nil else data.Pity
	local capture =
		RollMath.capture(animalId, speciesOneIn, dice.Luck, luckySlash or forced, tables, random, boost, debts)

	local uid = PlotService:GiveAnimal(player, animalId, capture.Mutation, capture.Size, capture.OneIn, zone)
	if not uid then
		return nil
	end
	if debts then
		debts.Mutation = capture.MutationDebt or debts.Mutation
		debts.Size = capture.SizeDebt or debts.Size
		DataService:Replicate(player, "Pity") -- les chances affichées avant un achat en tiennent compte (OddsPanel)
	end
	if luckySlash then
		DataService:Set(player, "LuckySlash", data.LuckySlash - 1)
	end
	if berries then
		BerryService:Consume(player)
	end
	-- Il est dans le sac ; LaunchService le met dans ses mains au retour devant sa base (doc 02 §10)

	local newSpecies = data.Index[animalId] ~= true
	if newSpecies then
		data.Index[animalId] = true
		DataService:Replicate(player, "Index")
	end

	data.Stats.Caught += 1
	data.Stats.BestOneIn = math.max(data.Stats.BestOneIn, capture.OneIn)
	DataService:Replicate(player, "Stats")

	-- Le palier vient de la lame et de la jauge, pas de la cote ; un animal d'événement a toujours le plus grand
	local show = Launch.ShowTiers
	local tier = if show.EventRarities[Animals.ById[animalId].Rarity] then show.Count else showTier
	local forcedShow = forcedTier[player]
	if forcedShow then
		forcedTier[player] = nil
		tier = forcedShow
	end

	local steps = table.create(#capture.Steps)
	for i, step in capture.Steps do
		steps[i] = { kind = step.Kind, id = step.Id, oneIn = step.OneIn }
	end
	local result: Result = {
		uid = uid,
		id = animalId,
		mutation = capture.Mutation,
		size = capture.Size,
		oneIn = capture.OneIn,
		oneInSteps = steps,
		attackTier = tier,
		luckySlash = luckySlash,
		income = PlotMath.animalIncome(
			{ Id = animalId, Mutation = capture.Mutation, Size = capture.Size, Placed = false, Zone = zone },
			Animals,
			Rolls
		),
		newSpecies = newSpecies,
	}
	-- Très grosse prise : tous les autres joueurs du serveur sont prévenus (doc 07 §D)
	-- Pas pour une prise imposée par le debug (/mutation, /clip) : le serveur croirait à une vraie
	if capture.OneIn >= Launch.Catch.AnnounceOneIn and not (forced and not fixed) then
		local announce = {
			player = player.DisplayName,
			id = animalId,
			mutation = capture.Mutation,
			size = capture.Size,
			oneIn = capture.OneIn,
		}
		for _, other in Players:GetPlayers() do
			if other ~= player then
				announceRemote:FireClient(other, announce)
			end
		end
	end
	CaptureService.Captured:Fire(player, result, dice)
	return result
end

-- Chance de tout le serveur pendant `seconds` (AdminService) ; 1 : arrêt. La cote affichée reste la vraie rareté.
function CaptureService:SetLuck(mult: number, seconds: number)
	luckMult = mult
	luckUntil = if mult > 1 then Workspace:GetServerTimeNow() + seconds else 0
	Workspace:SetAttribute("LuckMult", luckMult)
	Workspace:SetAttribute("LuckUntil", luckUntil)
end

-- Debug : la prochaine capture du joueur jouera ce palier d'attaque (nil : annule).
-- Seule la mise en scène change : le tirage reste normal.
function CaptureService:ForceTier(player: Player, tier: number?): boolean
	if tier == nil then
		forcedTier[player] = nil
		return true
	end
	if tier ~= math.floor(tier) or tier < 1 or tier > TIER_COUNT then
		return false
	end
	forcedTier[player] = tier
	return true
end

-- Debug : la prochaine capture du joueur aura cette mutation (nil : annule). L'animal est gardé comme un vrai.
function CaptureService:ForceMutation(player: Player, mutation: string?): boolean
	if mutation ~= nil and not Rolls.MutationById[mutation] then
		return false
	end
	forcedMutation[player] = mutation :: any
	return true
end

-- Debug : la prochaine capture du joueur aura cette taille (nil : annule). L'animal est gardé comme un vrai.
function CaptureService:ForceSize(player: Player, size: string?): boolean
	if size ~= nil and not Rolls.SizeById[size] then
		return false
	end
	forcedSize[player] = size :: any
	return true
end

function CaptureService:Init()
	announceRemote = Net.event("CatchAnnounce")
end

function CaptureService:Start()
	Players.PlayerRemoving:Connect(function(player: Player)
		forcedTier[player] = nil
		forcedMutation[player] = nil
		forcedSize[player] = nil
	end)
end

return CaptureService
