--!strict
-- Lobby traversable (23 déc., demande de Chouaib) : bases, clôtures, panneaux, stands, coffres et mannequins n'arrêtent
-- plus personne. Le sol, la bande de lancement, les falaises et les murs invisibles du tour restent solides.
-- La liste des dossiers est dans Config/World.Hub.Passable. Ce qui s'y ajoute en jeu (base améliorée, nouveau mannequin)
-- suit la même règle : rien à faire dans le constructeur ni dans les autres services.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local World = require(ReplicatedStorage.Config.World)

local LobbyService = {}

local function open(item: Instance)
	if item:IsA("BasePart") then
		item.CanCollide = false
	end
end

function LobbyService:Init()
	local hub = Workspace:WaitForChild("Hub")
	for _, name in World.Hub.Passable do
		local folder = hub:FindFirstChild(name)
		if folder then
			folder.DescendantAdded:Connect(open)
			for _, item in folder:GetDescendants() do
				open(item)
			end
		else
			warn(`[LobbyService] Hub/{name} introuvable`)
		end
	end
end

return LobbyService
