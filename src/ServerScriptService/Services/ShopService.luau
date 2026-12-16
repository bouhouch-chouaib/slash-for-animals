--!strict
-- Achats (Remote Purchase {kind, id}). Chaque service enregistre la sorte d'achat qu'il gère
-- (« Dummy » par TrainingService ; lames et emplacements aux étapes suivantes) : ici on ne fait que
-- valider la demande et l'aiguiller. Le prix est toujours lu côté serveur, jamais reçu du client.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(ServerScriptService.Services.DataService)

-- Retourne (réussi, raison de l'échec)
export type Handler = (player: Player, id: string) -> (boolean, string?)

local ID_MAX_LENGTH = 40

local ShopService = {}

local handlers: { [string]: Handler } = {}

function ShopService:RegisterKind(kind: string, handler: Handler)
	assert(handlers[kind] == nil, `Sorte d'achat déjà enregistrée : {kind}`)
	handlers[kind] = handler
end

-- Retire `price` de l'argent du joueur s'il en a assez
function ShopService:Charge(player: Player, price: number): boolean
	local data = DataService:GetData(player)
	if not data or price < 0 or data.Cash < price then
		return false
	end
	DataService:Increment(player, "Cash", -price)
	return true
end

function ShopService:Init() end

function ShopService:Start()
	Net.func("Purchase").OnServerInvoke = function(player: Player, request: any)
		if type(request) ~= "table" then
			return { ok = false, reason = "BadRequest" }
		end
		local kind, id = request.kind, request.id
		if type(kind) ~= "string" or type(id) ~= "string" or #id > ID_MAX_LENGTH then
			return { ok = false, reason = "BadRequest" }
		end
		local handler = handlers[kind]
		if not handler then
			return { ok = false, reason = "UnknownKind" }
		end
		local data = DataService:GetData(player)
		if not data then
			return { ok = false, reason = "NotLoaded" }
		end
		-- Tutoriel : seulement l'achat de l'étape en cours, pour qu'il garde de quoi faire les suivants
		local step = data.TutorialStep
		if step < Tutorial.Steps.Done and Tutorial.Purchases[step] ~= kind then
			return { ok = false, reason = "Tutorial" }
		end
		local ok, reason = handler(player, id)
		return { ok = ok, reason = reason }
	end
end

return ShopService
