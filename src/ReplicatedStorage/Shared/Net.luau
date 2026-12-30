--!strict
-- Noms des Remotes (doc 06 §3). Le serveur les crée au démarrage (Main.server), avant les services ;
-- le client les attend. Ajouter un Remote = l'ajouter ici, nulle part ailleurs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = {}

Net.FolderName = "Remotes"
Net.WaitTimeout = 15

Net.Events = {
	"DataChanged", -- S → C {key, value}
	"Notify", -- S → C toasts, annonces
	"TrainStrike", -- S → C {gain, streak, mult, count}
	"TrainBubble", -- S → C {id, x, y, expiresIn, mult}
	"TrainStopped", -- S → C reason : le serveur a arrêté la session (éloigné, mort)
	"CaptureFinished", -- C → S
	"LobbyReady", -- C → S : le lobby est chargé, les biomes lointains peuvent partir
	"FirstSteps", -- C → S "ClientStarted" | "ControllersReady" | "TextShown" | "FirstTouch" : mesures (MetricsService), sans effet sur le jeu
	"SniperDash", -- S → C {player, apex, tier, flightTime} : un autre joueur décolle en Sniper
	"Purchased", -- S → C {id, credit?, from?, intent?} : achat livré, gardé en crédit, ou pass reçu en cadeau
	"AdminEvent", -- S → C {kind, by, …} : cadeau ou annonce du créateur (AdminService)
	"GiftCaught", -- S → C cadeau : à ouvrir tout de suite (commande de debug /gift)
	"CatchAnnounce", -- S → C {player, id, mutation, size, oneIn} : grosse prise d'un autre joueur
	-- Boss du Nouvel An (doc 14 §7)
	"BossEnter", -- C → S ready : false, je passe le portail ; true, l'arène est chargée chez moi
	"BossLeave", -- C → S : bouton QUITTER
	"BossSwing", -- C → S shownAt : un coup, à l'heure serveur de l'image vue
	"BossRoll", -- C → S shownAt : une roulade
	"BossTouched", -- C → S id, shownAt : l'attaque m'a touché
	"BossSkip", -- C → S : bouton PASSER pendant une cinématique
	"BossState", -- S → C {phase, …} : où en est le combat (BossService, `stateFor`)
	"BossAttack", -- S → C attaque annoncée (BossMath.Attack)
	"BossResult", -- S → C {attack, outcome, claimed, hits, dodged, attacks} : une attaque jugée par le serveur
	"BossReward", -- S → C {score, …} : fin du combat, son score et son œuf (BossService, `reward`)
}

Net.Functions = {
	"GetPlayerData", -- C → S : copie des données au chargement
	"StartTraining",
	"StopTraining",
	"PopBubble",
	"StartGauge", -- mode → {ok, startAt} (heure serveur du départ du curseur)
	"ReleaseGauge", -- shownAt (heure serveur de l'image vue en appuyant) → {ok, g, exceptional, zoneId, distance, impact, flightTime, rebound}
	"ResolveThrow", -- {rebound} → {ok, rebound, zoneId, distance, impact, animal = {id, rank, oneIn}}
	"SelectTarget",
	"CancelAim", -- — → {ok, reason?} : annule la visée Sniper, le serveur ramène le joueur au hub sans capture
	"Purchase",
	"HoldAnimal", -- uid (en main) ou nil (dans le sac) → {ok, reason?}
	"PlaceAnimal", -- uid, x, z (repère de la base) → {ok, reason?}
	"PickUpAnimal",
	"SellAnimal",
	"EquipBest", -- — → {ok, reason?, heldPlaced} : les plus rentables dans la base, les autres dans le sac
	"ClaimOffline", -- — → {ok, reason?, cash} : verse le gain hors ligne
	"SellAll", -- — → {ok, price, count} : vend tout le sac
	"EquipBlade", -- id → {ok, reason?}
	"EquipTrail", -- biome de la traînée, ou "" (aucune) → {ok, reason?}
	"SetSetting", -- key, value → {ok, reason?}
	"ClaimQuestChest", -- tier → {ok, reason?, reward} : reward = {cash, range, luckySlash, egg?}
	"FreeChestStep", -- id, "start" | "done" → {ok, reason?}
	"RequestPurchase", -- id (Config/Products), arg → {ok, reason?, delivered? | asset, pass} : achat Robux
	"OpenFreeChest", -- — → {ok, reason?, reward}
	"ClaimDaily", -- — → {ok, reason?, egg, look?, streak} : fait éclore l'œuf du jour et ravive la flamme
	"ClaimSeasonQuest", -- — → {ok, reason?, step} : récompense suivante de la quête de Noël
	"ClaimNewYear", -- — → {ok, reason?, step, reward?, blade?} : récompense suivante des quêtes 2027
	"ClaimReminder", -- — → {ok, reason?, cash} : récompense du panneau de rappel
	"CandyAnimal", -- uid → {ok, reason?} : cet animal passe dans la machine du pôle Nord
	"CollectGift", -- key → {ok, reason?, gift = {key, kind, candy, egg?}} : cadeau de Noël ramassé dans le lobby
	"EatBerry", -- id (Config/Berries) → {ok, reason?} : mange une baie du stock pour la prochaine capture
}

-- Serveur uniquement : crée le dossier Remotes et tous les Remotes
function Net.createRemotes(): Folder
	assert(RunService:IsServer(), "Net.createRemotes est réservé au serveur")
	local folder = ReplicatedStorage:FindFirstChild(Net.FolderName) :: Folder?
	if not folder then
		local newFolder = Instance.new("Folder")
		newFolder.Name = Net.FolderName
		newFolder.Parent = ReplicatedStorage
		folder = newFolder
	end
	assert(folder, "Dossier Remotes non créé")
	for _, name in Net.Events do
		if not folder:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
	end
	for _, name in Net.Functions do
		if not folder:FindFirstChild(name) then
			local remote = Instance.new("RemoteFunction")
			remote.Name = name
			remote.Parent = folder
		end
	end
	return folder
end

local function getRemote(name: string): Instance
	local folder
	if RunService:IsServer() then
		folder = ReplicatedStorage:FindFirstChild(Net.FolderName)
	else
		folder = ReplicatedStorage:WaitForChild(Net.FolderName, Net.WaitTimeout)
	end
	assert(folder, "Dossier Remotes introuvable")
	local remote = if RunService:IsServer()
		then folder:FindFirstChild(name)
		else folder:WaitForChild(name, Net.WaitTimeout)
	assert(remote, `Remote introuvable : {name}`)
	return remote
end

function Net.event(name: string): RemoteEvent
	local remote = getRemote(name)
	assert(remote:IsA("RemoteEvent"), `{name} n'est pas un RemoteEvent`)
	return remote
end

function Net.func(name: string): RemoteFunction
	local remote = getRemote(name)
	assert(remote:IsA("RemoteFunction"), `{name} n'est pas une RemoteFunction`)
	return remote
end

return Net
