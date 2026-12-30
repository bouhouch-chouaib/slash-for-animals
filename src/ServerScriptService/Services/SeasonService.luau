--!strict
-- Event de saison (doc 13) : tient l'état selon l'horloge (Shared/SeasonMath, Config/Season) et le publie en attributs du
-- Workspace, lisibles aussi par qui arrive en cours :
--   Season (« » sans event), SeasonStage (1, 2…), SeasonNextStageAt, SeasonRunning (le traîneau passe encore),
--   SeasonEnds et SeasonCloses (heures : Workspace:GetServerTimeNow())
-- Trois réglages, du plus fort au plus faible : la commande /season, la clé en ligne (Season.Switch), les dates.

-- Pendant l'event, il déplace aussi des stands de la place (Season.Moves), puis les remet.

local CollectionService = game:GetService("CollectionService")
local ConfigService = game:GetService("ConfigService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Season = require(ReplicatedStorage.Config.Season)
local World = require(ReplicatedStorage.Config.World)
local SeasonMath = require(ReplicatedStorage.Shared.SeasonMath)

export type Mode = "on" | "off" | "auto"

local CHECK = 0.5 -- secondes entre deux lectures de l'horloge
local SETTLE = 0.5 -- sans étiquettes pendant ce temps : chaque client oublie l'ancienne place (secondes)
-- Pièces que les clients animent autour de leur place de départ (GroundMarksController, WindController)
local ANIMATED = { World.Tags.MarkFrame, World.Tags.MarkFill, World.Tags.DecorCloth }

local SeasonService = {}

local command: { Mode: Mode, Stage: number?, Id: string? }? = nil -- /season, dans ce serveur seulement
local switch: Mode = "auto" -- clé en ligne

-- L'event de maintenant. Calculé à la demande : les autres services peuvent le lire dès leur Init
function SeasonService:Current(): SeasonMath.Moment
	local mode: Mode = if command then command.Mode else switch
	local now = Workspace:GetServerTimeNow()
	if mode == "on" then
		local season = Season.ById[command and command.Id or ""] or Season.List[1]
		return SeasonMath.forced(season, if command then command.Stage else nil)
	elseif mode == "off" then
		return SeasonMath.at(0, Season.List)
	end
	return SeasonMath.at(now, Season.List)
end

local arranged = "" -- event dont les déplacements sont faits
local homes: { [Model]: CFrame } = {} -- place d'origine de chaque stand déplacé
local stored: { [Instance]: Instance } = {} -- rocher rangé → son dossier

local function shift(model: Model, to: CFrame)
	local tags: { { Part: Instance, Tag: string } } = {}
	for _, part in model:GetDescendants() do
		for _, tag in ANIMATED do
			if CollectionService:HasTag(part, tag) then
				CollectionService:RemoveTag(part, tag)
				table.insert(tags, { Part = part, Tag = tag })
			end
		end
	end
	model:PivotTo(to)
	task.delay(SETTLE, function()
		for _, item in tags do
			CollectionService:AddTag(item.Part, item.Tag)
		end
	end)
end

local function arrange(id: string)
	if id == arranged then
		return
	end
	arranged = id
	for model, home in homes do
		shift(model, home)
	end
	table.clear(homes)
	for rock, folder in stored do
		rock.Parent = folder
	end
	table.clear(stored)

	local season = Season.ById[id]
	local hub = Workspace:FindFirstChild("Hub")
	local center = hub and hub:FindFirstChild("Center")
	if not season or not hub or not center then
		return
	end
	local rocks = hub:FindFirstChild("WallFoot")
	for _, move in season.Moves do
		local model = center:FindFirstChild(move.Name)
		if not model or not model:IsA("Model") then
			continue
		end
		local home = model:GetPivot()
		homes[model] = home
		shift(model, home + Vector3.xAxis * (move.X - home.X))
		for _, rock in if rocks then rocks:GetChildren() else {} do
			if rock:IsA("BasePart") then
				local gap = Vector2.new(rock.Position.X - move.X, rock.Position.Z - home.Z)
				if gap.Magnitude < move.Clear then
					stored[rock] = rock.Parent :: Instance
					rock.Parent = nil
				end
			end
		end
	end
end

local function publish()
	local moment = SeasonService:Current()
	arrange(moment.Id)
	-- « Season » en dernier : le client lit le reste quand il change
	Workspace:SetAttribute("SeasonStage", moment.Stage)
	Workspace:SetAttribute("SeasonNextStageAt", moment.NextStageAt)
	Workspace:SetAttribute("SeasonRunning", moment.Running)
	Workspace:SetAttribute("SeasonEnds", moment.EndsAt)
	Workspace:SetAttribute("SeasonCloses", moment.ClosesAt)
	Workspace:SetAttribute("Season", moment.Id)
end

-- Debug (/season) : « auto » revient aux dates
function SeasonService:Force(mode: Mode, stage: number?, id: string?)
	command = if mode == "auto" then nil else { Mode = mode, Stage = stage, Id = id }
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
