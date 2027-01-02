--!strict
-- Commandes de debug dans le chat, pour tester sans attendre. Réservées à Studio et au créateur
-- du jeu : pour tous les autres joueurs elles ne font rien.
--   /addanimal [Espèce] [Mutation] [Taille]   pose un animal sur ton plot (défaut : Chick Gold Large)
--   /cash <montant>                           ajoute de l'argent
--   /away <minutes>                           compte une absence : ouvre le panneau « WELCOME BACK! »
--   /range <montant>                          fixe la Range (pour tester les biomes du couloir)
--   /trail [biome]                            porte une traînée pour l'essayer (sans nom : la suivante ; off : arrête)
--   /tier <1-5>                               palier d'attaque de la prochaine capture (0 : annule)
--   /mutation <nom>                           mutation de la prochaine capture (off : annule)
--   /weather <snow|meteors|off>               lance un événement météo tout de suite (off : calendrier normal)
--   /season <on [étape]|off|auto>             event de saison dans ce serveur (auto : selon les dates)
--   /remind                                   récompense du panneau de rappel à reprendre
--   /gift <red|gold|star>                     ouvre un cadeau de Noël tout de suite
--   /found <n>                                fait comme si n animaux de Noël étaient trouvés (quête à refaire)
--   /candy <n>                                ajoute des sucres d'orge (négatif : en retire)
--   /sleigh                                   le traîneau de Noël passe tout de suite
--   /guest <Espèce>                           fait venir un animal de l'événement en cours dans le couloir
--   /mystery [Espèce] [Biome]                 fait surgir un animal mystère tout de suite (sans nom : au hasard)
--   /quests [reset]                           finit les quêtes du coffre en cours (reset : nouveau jour)
--   /chest                                    referme le coffre gratuit, étapes à refaire
--   /daily [jours|miss|reset]                 l'œuf du jour est prêt (13 : flamme de 13 jours, l'œuf du 14e attend ;
--                                             miss : un jour raté, le gel sert s'il est prêt ; un nombre le rend ;
--                                             reset : flamme jamais allumée)
--   /egg [secondes]                           l'œuf du jour est prêt dans tant de secondes (sans nombre : 10)
--   /tutorial                                 rejoue le tutoriel avec une sauvegarde neuve, jamais enregistrée :
--                                             quitter et revenir rend la vraie
--   /offers                                   refait apparaître le pack de départ, oublie tickets, appâts et crédits
--   /buy <produit>                            achète sans payer (Config/Products) : lots, dés, passes, pack
--   /berry <baie> [nombre]                    ajoute des baies de chance au stock (Config/Berries ; défaut : 3)
--   /dummy <niveau>                           donne le mannequin de ce niveau (Config/Dummies ; 0 : aucun)
--   /clip [Espèce] [Taille] [Mutation] [Biome]  tournage d'un clip « first throw » : sauvegarde neuve jamais
--                                             enregistrée (tutoriel passé), plus grande lame prêtée, et le prochain
--                                             Lancer va dans ce biome, sur cette espèce, avec la plus grande attaque.
--                                             Sans mots : la plus rare du dernier biome, Colossal, Diamond (ClipMath).
--                                             Chat et liste des joueurs cachés jusqu'au retour à la base, ou à la
--                                             mort du perso (Échap puis R). Quitter et revenir rend la vraie sauvegarde.
--   /boss [1|fight|win|reset|egg|on|off|auto] [coups] [% esquives]  ouvre le portail du boss du Nouvel An, dans le lobby
--                                             (1 : seul, tout de suite, depuis la vague ; fight : pareil, sans la vague ; reset : l'arrête ;
--                                             on : le portail s'ouvre à ses heures sans attendre la date ; off : jamais ; auto : dates) ;
--                                             win : l'explosion du titan et toute la fin, sans le combat ; egg : le
--                                             score et l'œuf seulement). Pendant le tutoriel, passe sur
--                                             une sauvegarde neuve jamais enregistrée, tutoriel fini

-- Cadeaux à tout le serveur (/all, /luck, /say, /rain, /global) : voir AdminService.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")
local TextChatService = game:GetService("TextChatService")

local Animals = require(ReplicatedStorage.Config.Animals)
local Berries = require(ReplicatedStorage.Config.Berries)
local Blades = require(ReplicatedStorage.Config.Blades)
local Dummies = require(ReplicatedStorage.Config.Dummies)
local Products = require(ReplicatedStorage.Config.Products)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Season = require(ReplicatedStorage.Config.Season)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local TrailLooks = require(ReplicatedStorage.Config.TrailLooks)
local Trails = require(ReplicatedStorage.Config.Trails)
local Gifts = require(ReplicatedStorage.Config.Gifts)
local Weather = require(ReplicatedStorage.Config.Weather)
local Zones = require(ReplicatedStorage.Config.Zones)
local ClipMath = require(ReplicatedStorage.Shared.ClipMath)
local Net = require(ReplicatedStorage.Shared.Net)
local Testers = require(ReplicatedStorage.Shared.Testers)
local AdminService = require(ServerScriptService.Services.AdminService)
local BerryService = require(ServerScriptService.Services.BerryService)
local BladeService = require(ServerScriptService.Services.BladeService)
local BossService = require(ServerScriptService.Services.BossService)
local CaptureService = require(ServerScriptService.Services.CaptureService)
local DailyService = require(ServerScriptService.Services.DailyService)
local DataService = require(ServerScriptService.Services.DataService)
local FreeChestService = require(ServerScriptService.Services.FreeChestService)
local GiftService = require(ServerScriptService.Services.GiftService)
local LaunchService = require(ServerScriptService.Services.LaunchService)
local MonetizationService = require(ServerScriptService.Services.MonetizationService)
local MysteryService = require(ServerScriptService.Services.MysteryService)
local NewYearQuestService = require(ServerScriptService.Services.NewYearQuestService)
local OfflineService = require(ServerScriptService.Services.OfflineService)
local PlotService = require(ServerScriptService.Services.PlotService)
local QuestService = require(ServerScriptService.Services.QuestService)
local TrainingService = require(ServerScriptService.Services.TrainingService)
local ReminderService = require(ServerScriptService.Services.ReminderService)
local SeasonService = require(ServerScriptService.Services.SeasonService)
local TrailService = require(ServerScriptService.Services.TrailService)
local TutorialService = require(ServerScriptService.Services.TutorialService)
local WeatherService = require(ServerScriptService.Services.WeatherService)

local DEFAULT_ANIMAL = { "Chick", "Gold", "Large" }
local MAX_CASH = 1e15
local MAX_AWAY = 1e5 -- minutes
local MAX_BERRIES = 99
local MAX_EGG = 7 * 86_400 -- secondes
local MAX_FLAME = 365 -- jours
local MAX_CANDY = 1e6
local MAX_RANGE = 1e15 -- au-delà du seuil du Paradis : les 20 biomes et leurs 5 paliers s'essaient
-- /clip : reprises de la vraie sauvegarde, sinon un joueur neuf verrait s'ouvrir ses panneaux d'arrivée
local CLIP_KEEP = { "Daily", "Quests", "FreeChest", "Starter", "Offline", "Settings", "Passes" }
local CLIP_ATTRIBUTE = "Clip" -- vrai pendant le tournage : le client cache le chat (ClipController)

local DebugService = {}

local notify: RemoteEvent

-- Retrouve une clé de config sans tenir compte de la casse ("chick" → "Chick")
local function matchKey(source: { [string]: any }, text: string?): string?
	if not text then
		return nil
	end
	for key in source do
		if string.lower(key) == string.lower(text) then
			return key
		end
	end
	return nil
end

local function reply(player: Player, key: string, vars: { [string]: any }?)
	notify:FireClient(player, { key = key, vars = vars })
end

local commands: { [string]: (player: Player, args: { string }) -> () } = {}

commands["/addanimal"] = function(player, args)
	local id = matchKey(Animals.ById, args[1] or DEFAULT_ANIMAL[1])
	local mutation = matchKey(Rolls.MutationById, args[2] or DEFAULT_ANIMAL[2])
	local size = matchKey(Rolls.SizeById, args[3] or DEFAULT_ANIMAL[3])
	if not (id and mutation and size) then
		reply(player, "Debug.BadAnimal")
		return
	end
	local uid = PlotService:GiveAnimal(player, id, mutation, size, 1, Zones.List[1].Id)
	if not uid then
		reply(player, "Debug.BadAnimal")
		return
	end
	local placed = PlotService:Place(player, uid)
	reply(player, if placed.ok then "Debug.AnimalPlaced" else "Debug.AnimalInBag", { id = id })
end

commands["/cash"] = function(player, args)
	local amount = tonumber(args[1])
	if not amount or amount ~= amount or math.abs(amount) > MAX_CASH or not DataService:IsLoaded(player) then
		reply(player, "Debug.BadAmount")
		return
	end
	DataService:Increment(player, "Cash", amount)
end

commands["/away"] = function(player, args)
	local minutes = tonumber(args[1])
	if not minutes or minutes ~= minutes or minutes <= 0 or minutes > MAX_AWAY then
		reply(player, "Debug.BadAmount")
		return
	end
	OfflineService:Credit(player, minutes * 60)
end

-- Force le palier d'attaque de la prochaine capture (1 à 5) ; « /tier 0 » annule
commands["/tier"] = function(player, args)
	local tier = tonumber(args[1])
	if tier == 0 then
		CaptureService:ForceTier(player, nil)
		reply(player, "Debug.TierCleared")
	elseif tier and tier == tier and CaptureService:ForceTier(player, tier) then
		reply(player, "Debug.TierForced", { tier = tier })
	else
		reply(player, "Debug.BadTier")
	end
end

-- Force la mutation de la prochaine capture ; « /mutation off » annule
commands["/mutation"] = function(player, args)
	if args[1] and string.lower(args[1]) == "off" then
		CaptureService:ForceMutation(player, nil)
		reply(player, "Debug.MutationCleared")
		return
	end
	local id = matchKey(Rolls.MutationById, args[1])
	if id and CaptureService:ForceMutation(player, id) then
		reply(player, "Debug.MutationForced", { id = id })
	else
		reply(player, "Debug.BadMutation")
	end
end

commands["/weather"] = function(player, args)
	if args[1] and string.lower(args[1]) == "off" then
		WeatherService:Force(nil)
		reply(player, "Debug.WeatherCleared")
		return
	end
	local id = matchKey(Weather.ById, args[1])
	if not id then
		reply(player, "Debug.BadWeather")
		return
	end
	WeatherService:Force(id)
end

commands["/season"] = function(player, args)
	local mode = string.lower(args[1] or "")
	if mode ~= "on" and mode ~= "off" and mode ~= "auto" then
		reply(player, "Debug.BadSeason")
		return
	end
	SeasonService:Force(mode :: any, tonumber(args[2]), matchKey(Season.ById, args[2] or ""))
	reply(player, "Debug.Season", { mode = mode })
end

commands["/gift"] = function(player, args)
	local kind = matchKey(Gifts.ById, `Gift{args[1] or "Red"}`)
	if kind then
		GiftService:Drop(player, kind)
	else
		reply(player, "Debug.BadGift")
	end
end

commands["/found"] = function(player, args)
	local count = tonumber(args[1])
	local state = GiftService:State(player)
	if not count or not state then
		reply(player, "Debug.BadAmount")
		return
	end
	state.Claimed = 0
	state.Found = {}
	for index, entry in Gifts.Animals do
		if index <= count then
			state.Found[entry.Id] = true
		end
	end
	GiftService:AddCandy(player, 0) -- envoie la sauvegarde
end

commands["/candy"] = function(player, args)
	local count = tonumber(args[1])
	if not count or count ~= count or math.abs(count) > MAX_CANDY then
		reply(player, "Debug.BadAmount")
		return
	end
	GiftService:AddCandy(player, count)
end

commands["/sleigh"] = function(player)
	Workspace:SetAttribute("SleighLong", true) -- toujours la cinématique entière (SleighController)
	WeatherService:Force("Sleigh")
	reply(player, "Debug.Sleigh")
end

commands["/guest"] = function(player, args)
	local id = matchKey(Animals.ById, args[1])
	if not id or not WeatherService:CallGuest(id) then
		reply(player, "Debug.BadGuest")
	end
end

commands["/mystery"] = function(player, args)
	-- L'un, l'autre, les deux ou rien : « /mystery Jungle » marche aussi
	local id, zone: string? = nil, nil
	for _, arg in args do
		local animal, biome = matchKey(Animals.ById, arg), matchKey(Zones.ById, arg)
		if arg ~= "" and not animal and not biome then
			reply(player, "Debug.BadMystery")
			return
		end
		id, zone = animal or id, biome or zone
	end
	if not MysteryService:Call(id, zone) then
		reply(player, "Debug.BadMystery")
	end
end

-- Fait défiler les traînées sans les gagner ; rien n'est sauvegardé
commands["/trail"] = function(player, args)
	if args[1] and string.lower(args[1]) == "off" then
		TrailService:Try(player, nil)
		return
	end
	local id = matchKey(TrailLooks.ById, args[1])
	if args[1] and not id then
		reply(player, "Debug.BadTrail")
		return
	end
	if not id then
		local worn = Trails.ByZone[tostring(player:GetAttribute("Trail"))]
		local index = if worn then table.find(Trails.List, worn) or 0 else 0
		id = Trails.List[index % #Trails.List + 1].Zone
	end
	TrailService:Try(player, id)
	reply(player, "Debug.Trail", { id = id })
end

commands["/range"] = function(player, args)
	local amount = tonumber(args[1])
	if not amount or amount ~= amount or amount < 0 or amount > MAX_RANGE or not DataService:IsLoaded(player) then
		reply(player, "Debug.BadRange")
		return
	end
	DataService:Set(player, "Range", amount)
end

commands["/quests"] = function(player, args)
	if args[1] and string.lower(args[1]) == "reset" then
		QuestService:Reset(player)
		reply(player, "Debug.QuestsReset")
	elseif not QuestService:Complete(player) then
		reply(player, "Debug.QuestsOver")
	end
end

commands["/chest"] = function(player)
	FreeChestService:Reset(player)
	reply(player, "Debug.ChestReset")
end

commands["/remind"] = function(player)
	ReminderService:Reset(player)
	reply(player, "Debug.Reminder")
end

commands["/daily"] = function(player, args)
	local word = string.lower(args[1] or "")
	local streak = tonumber(word)
	if streak and (streak ~= streak or streak < 1 or streak > MAX_FLAME) then
		reply(player, "Debug.BadAmount")
		return
	end
	-- « /daily 13 » : flamme de 13 jours, l'œuf du 14e est prêt
	local lit = if word == "reset" then 0 elseif streak then math.floor(streak) else nil
	DailyService:Pass(player, if word == "miss" then 1 else 0, 0, lit)
	reply(player, "Debug.Daily")
end

commands["/egg"] = function(player, args)
	local seconds = tonumber(args[1])
	if not DataService:IsLoaded(player) or (seconds and (seconds ~= seconds or seconds < 0 or seconds > MAX_EGG)) then
		reply(player, "Debug.BadAmount")
		return
	end
	DailyService:Pass(player, 0, math.floor(seconds or 10))
end

commands["/tutorial"] = function(player)
	TutorialService:Try(player)
end

commands["/offers"] = function(player)
	MonetizationService:Reset(player)
	reply(player, "Debug.OffersReset")
end

commands["/buy"] = function(player, args)
	local id = matchKey(Products.ById, args[1])
	local result = if id then MonetizationService:Request(player, id, args[2]) else nil
	if not result or not result.ok then
		reply(player, "Debug.BadProduct")
	end
end

commands["/berry"] = function(player, args)
	local id = matchKey(Berries.ById, args[1])
	local count = tonumber(args[2] or "3")
	if not id or not count or count ~= count or count < 1 or count > MAX_BERRIES then
		reply(player, "Debug.BadBerry")
		return
	end
	BerryService:Give(player, id, count)
	reply(player, "Debug.Berry", { id = id, count = math.floor(count) })
end

commands["/dummy"] = function(player, args)
	local level = tonumber(args[1])
	if not level or (level ~= 0 and not Dummies.ByLevel[level]) or not DataService:IsLoaded(player) then
		reply(player, "Debug.BadDummy", { max = #Dummies.List })
		return
	end
	DataService:Set(player, "DummyLevel", level) -- → Changed → le mannequin du plot est reposé
	reply(player, "Debug.Dummy", { level = level })
end

-- Fin du tournage : le chat revient
local function endClip(player: Player)
	LaunchService:ForceClip(player, nil, nil)
	CaptureService:ForceMutation(player, nil)
	CaptureService:ForceSize(player, nil)
	player:SetAttribute(CLIP_ATTRIBUTE, nil)
end

commands["/clip"] = function(player, args)
	if args[1] and string.lower(args[1]) == "off" then
		endClip(player)
		return
	end
	if LaunchService:IsBusy(player) or TrainingService:IsTraining(player) or not DataService:IsLoaded(player) then
		reply(player, "Debug.ClipBusy")
		return
	end
	local clip = ClipMath.resolve(args, {
		Animals = Animals,
		Zones = Zones,
		Rolls = Rolls,
		lastZone = Zones.lastPlayableIndex(),
	})
	if not clip then
		reply(player, "Debug.BadClip")
		return
	end

	-- Un joueur tout neuf, tutoriel passé, devant sa base vide
	PlotService:Hold(player, nil)
	DataService:StartTrial(player, CLIP_KEEP, { TutorialStep = Tutorial.Steps.Done })
	local top = Blades.List[1]
	for _, blade in Blades.List do
		if blade.Order > top.Order then
			top = blade
		end
	end
	BladeService:Equip(player, top.Id)
	CaptureService:ForceMutation(player, clip.Mutation)
	CaptureService:ForceSize(player, clip.Size)
	LaunchService:ForceClip(player, clip.Species, clip.Zone)
	local home = PlotService:HomeCFrame(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if home and root and root:IsA("BasePart") then
		root.CFrame = home
	end
	-- Pas de message de réussite : il s'afficherait au début du clip
	player:SetAttribute(CLIP_ATTRIBUTE, true)
end

-- « /newyear 6 » : six résolutions tenues, aucune récompense prise ; « /newyear 0 » : repart de zéro
commands["/newyear"] = function(player, args)
	NewYearQuestService:Fill(player, math.clamp(tonumber(args[1]) or 0, 0, 8))
	reply(player, "Debug.NewYear", { n = tonumber(args[1]) or 0 })
end

commands["/boss"] = function(player, args)
	local word = string.lower(args[1] or "")
	if word == "reset" then
		BossService:Reset()
		reply(player, "Debug.BossReset")
		return
	elseif word == "on" or word == "off" or word == "auto" then
		BossService:Force(word :: any)
		reply(player, "Debug.BossMode", { mode = word })
		return
	elseif word ~= "" and not BossService.Rounds[word] and word ~= "fight" and word ~= "egg" and word ~= "win" then
		reply(player, "Debug.BadBoss")
		return
	end
	local data = DataService:GetData(player)
	if data and data.TutorialStep < Tutorial.Steps.Done then
		DataService:StartTrial(player, CLIP_KEEP, { TutorialStep = Tutorial.Steps.Done })
	end
	if word == "egg" or word == "win" then
		local hits, share = tonumber(args[2]) or 100, tonumber(args[3]) or 100
		if hits ~= hits or share ~= share then
			reply(player, "Debug.BadBoss")
			return
		end
		hits, share = math.clamp(math.floor(hits), 0, 1000), math.clamp(share, 0, 100) / 100
		if word == "egg" then
			BossService:Prize(player, hits, share)
		elseif not BossService:Win(player, hits, share) then
			reply(player, "Debug.BossBusy")
		end
		return
	end
	if not BossService:Open(player, if word == "fight" then "Fight" else BossService.Rounds[word]) then
		reply(player, "Debug.BossBusy")
	end
end

for _, verb in { "all", "luck", "say", "rain" } do
	commands[`/{verb}`] = function(player, args)
		AdminService:Order(player, verb, args, false)
	end
end

-- « /global luck 5 10 » : la même commande dans tous les serveurs
commands["/global"] = function(player, args)
	local verb = string.lower(table.remove(args, 1) or "")
	AdminService:Order(player, verb, args, true)
end

function DebugService:Init()
	notify = Net.event("Notify")
end

function DebugService:Start()
	for alias, run in commands do
		local command = Instance.new("TextChatCommand")
		command.Name = "Debug" .. string.sub(alias, 2)
		command.PrimaryAlias = alias
		command.Triggered:Connect(function(source: TextSource, message: string)
			local player = Players:GetPlayerByUserId(source.UserId)
			if not player or not Testers.allowed(player) then
				return
			end
			local args = string.split(message, " ")
			table.remove(args, 1) -- l'alias lui-même
			run(player, args)
		end)
		command.Parent = TextChatService
	end

	-- /clip : le tournage finit au retour du Lancer imposé, ou à la mort du perso
	LaunchService.Returned:Connect(function(player: Player)
		if player:GetAttribute(CLIP_ATTRIBUTE) and not LaunchService:HasClip(player) then
			endClip(player)
		end
	end)
	local function watch(player: Player)
		player.CharacterAdded:Connect(function()
			if player:GetAttribute(CLIP_ATTRIBUTE) then
				endClip(player)
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return DebugService
