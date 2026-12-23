--!strict
-- Event de saison (doc 13) : tient l'état selon l'horloge (Shared/SeasonMath, Config/Season) et le publie en attributs du
-- Workspace, lisibles aussi par qui arrive en cours :
--   Season (« » sans event), SeasonStage (1, 2…), SeasonNextStageAt, SeasonRunning (le traîneau passe encore),
--   SeasonEnds et SeasonCloses (heures : Workspace:GetServerTimeNow())
-- Trois réglages, du plus fort au plus faible : la commande /season, la clé en ligne (Season.Switch), les dates.

local ConfigService = game:GetService("ConfigService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Season = require(ReplicatedStorage.Config.Season)
local SeasonMath = require(ReplicatedStorage.Shared.SeasonMath)

export type Mode = "on" | "off" | "auto"

local CHECK = 0.5 -- secondes entre deux lectures de l'horloge

local SeasonService = {}

local command: { Mode: Mode, Stage: number? }? = nil -- /season, dans ce serveur seulement
local switch: Mode = "auto" -- clé en ligne

-- L'event de maintenant. Calculé à la demande : les autres services peuvent le lire dès leur Init
function SeasonService:Current(): SeasonMath.Moment
	local mode: Mode = if command then command.Mode else switch
	local now = Workspace:GetServerTimeNow()
	if mode == "on" then
		return SeasonMath.forced(Season.List[1], if command then command.Stage else nil)
	elseif mode == "off" then
		return SeasonMath.at(0, Season.List)
	end
	return SeasonMath.at(now, Season.List)
end

local function publish()
	local moment = SeasonService:Current()
	-- « Season » en dernier : le client lit le reste quand il change
	Workspace:SetAttribute("SeasonStage", moment.Stage)
	Workspace:SetAttribute("SeasonNextStageAt", moment.NextStageAt)
	Workspace:SetAttribute("SeasonRunning", moment.Running)
	Workspace:SetAttribute("SeasonEnds", moment.EndsAt)
	Workspace:SetAttribute("SeasonCloses", moment.ClosesAt)
	Workspace:SetAttribute("Season", moment.Id)
end

-- Debug (/season) : « auto » revient aux dates
function SeasonService:Force(mode: Mode, stage: number?)
	command = if mode == "auto" then nil else { Mode = mode, Stage = stage }
	publish()
end

-- La clé en ligne : absente ou illisible, les dates décident
local function watchSwitch()
	local ok, snapshot = pcall(function()
		return ConfigService:GetConfigAsync()
	end)
	if not ok or not snapshot then
		return
	end
	local function read()
		local value = snapshot:GetValue(Season.Switch)
		switch = if value == "on" or value == "off" then value else "auto"
		publish()
	end
	snapshot.UpdateAvailable:Connect(function()
		snapshot:Refresh()
		read()
	end)
	read()
end

function SeasonService:Init()
	publish()
end

function SeasonService:Start()
	task.spawn(watchSwitch)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed >= CHECK then
			elapsed = 0
			publish()
		end
	end)
end

return SeasonService
