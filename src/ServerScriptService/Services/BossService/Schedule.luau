--!strict
-- Heures du portail du boss (BossMath.portal, Config/Boss), et ce que les joueurs en voient, publié en attributs du Workspace :
--   BossNextAt    : prochaine ouverture ; 0 : aucune, le portail n'est pas dans le lobby
--   BossOpenUntil : ouvert jusqu'à cette heure ; 0 : fermé
-- Trois réglages, du plus fort au plus faible, comme pour les saisons : la commande /boss on|off|auto, la clé en ligne
-- (Boss.Switch), les dates. « off » n'ouvre plus rien ; un combat commencé se finit.

local ConfigService = game:GetService("ConfigService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Boss = require(ReplicatedStorage.Config.Boss)
local BossMath = require(ReplicatedStorage.Shared.BossMath)

export type Mode = "on" | "off" | "auto"

local Schedule = {}

local command: Mode? = nil -- dans ce serveur seulement
local switch: Mode = "auto"
local served = 0 -- dernière ouverture faite : une seule par créneau

local function mode(): Mode
	return command or switch
end

-- « auto » revient à la clé en ligne, puis aux dates
function Schedule.force(new: Mode)
	command = if new == "auto" then nil else new
end

-- Le portail s'ouvre-t-il maintenant ? Rend l'heure où il se ferme, une seule fois par créneau. `free` : aucun combat en cours
function Schedule.step(now: number, free: boolean): number?
	local forced = mode() == "on"
	local open, at = BossMath.portal(now, Boss, forced)
	local shown = at ~= nil and mode() ~= "off" and (forced or now >= Boss.ShowsAt)
	local next = if open and at then BossMath.after(at, Boss, forced) else at
	Workspace:SetAttribute("BossNextAt", if shown and next then next else 0)
	if shown and open and at and at ~= served and free then
		served = at
		return at + Boss.Portal.OpenSeconds
	end
	return nil
end

function Schedule.door(openUntil: number)
	Workspace:SetAttribute("BossOpenUntil", openUntil)
end

-- La clé en ligne : absente ou illisible, les dates décident
function Schedule.watch()
	local ok, snapshot = pcall(function()
		return ConfigService:GetConfigAsync()
	end)
	if not ok or not snapshot then
		return
	end
	local function read()
		local value = snapshot:GetValue(Boss.Switch)
		switch = if value == "on" or value == "off" then value else "auto"
	end
	snapshot.UpdateAvailable:Connect(function()
		snapshot:Refresh()
		read()
	end)
	read()
end

return Schedule
