--!strict
-- Musique de fond (Config/Music). Dans le monde, elle suit la météo publiée par WeatherService (attribut Weather du
-- Workspace, lu aussi par qui arrive en plein événement). Dès que le joueur passe la ligne de lancer, une musique
-- d'action la remplace, jusqu'à la mort de l'animal (ou au RETOUR) ; l'œuf, la révélation et les coffres se jouent sans musique. Une seule à la fois : l'ancienne
-- s'efface, puis la nouvelle commence. Le réglage « Musique » les coupe toutes.
-- Aux silences de la partition, CuePlayer coupe la sortie commune (`follow`).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Music = require(ReplicatedStorage.Config.Music)
local Season = require(ReplicatedStorage.Config.Season)
local BossController = require(script.Parent.BossController)
local ChestController = require(script.Parent.ChestController)
local CinematicController = require(script.Parent.CinematicController)
local CuePlayer = require(script.Parent.CuePlayer)
local DataController = require(script.Parent.DataController)
local LaunchController = require(script.Parent.LaunchController)
local SleighController = require(script.Parent.SleighController)

local MusicController = {}

local players: { [string]: AudioPlayer } = {}
local current: string? = nil -- la musique en cours, même en pause
local ambience: string? = nil -- la dernière musique de météo : après un lancer, elle reprend où elle en était
local playing = false
local level = 0 -- 0 à 1, avant le volume du morceau
local killed = false -- l'animal de ce lancer est mort

local function build()
	local folder = Instance.new("Folder")
	folder.Name = "Music"
	local function wire(from: Instance, to: Instance)
		local item = Instance.new("Wire")
		item.SourceInstance = from
		item.TargetInstance = to
		item.Parent = folder
	end
	local output = Instance.new("AudioDeviceOutput")
	output.Player = Players.LocalPlayer
	output.Parent = folder
	local fader = Instance.new("AudioFader")
	fader.Parent = folder
	wire(fader, output)
	for name, track in Music.Tracks do
		local player = Instance.new("AudioPlayer")
		player.Name = name
		player.Asset = `rbxassetid://{track.Id}`
		player.PlaybackRegion = NumberRange.new(track.From, track.To)
		player.Looping = true
		player.Volume = 0
		player.Parent = folder
		wire(player, fader)
		players[name] = player
	end
	folder.Parent = SoundService
	CuePlayer.follow(fader)
end

-- La musique qu'il faut, et le temps pour y passer ; nil : silence
local function wanted(): (string?, number)
	killed = killed and LaunchController:IsActive()
	local fade = Music.Fade
	local weather = Workspace:GetAttribute("Weather")
	local settings = DataController:Get("Settings")
	if type(weather) ~= "string" or not settings or settings.Music == false then
		return nil, fade.Launch -- la météo ou la sauvegarde ne sont pas arrivées, ou le joueur l'a coupée
	end
	local boss = BossController:Music()
	if boss then
		return if boss == "" then nil else boss, fade.Launch
	elseif killed then
		return nil, fade.Kill
	elseif LaunchController:IsEngaged() then
		return Music.Launch, fade.Launch
	elseif ChestController:IsPlaying() or SleighController:IsPlaying() then
		return nil, fade.Launch
	end
	local season = Season.ById[Workspace:GetAttribute("Season") or ""]
	return Music.pick(weather, if season then season.Music else nil), fade.Out
end

local function step(dt: number)
	local name, fade = wanted()
	if name ~= current and level == 0 and name then
		current = name
		local action = name == Music.Launch or name == Music.Boss
		if action or name ~= ambience then
			players[name].TimePosition = Music.Tracks[name].From
		end
		if not action then
			ambience = name
		end
	end
	local player = current and players[current]
	if not player then
		return
	end
	local goal = if name == current then 1 else 0
	if goal == 1 and current ~= Music.Launch and current ~= Music.Boss then
		fade = Music.Fade.In
	end
	if goal == 0 or player.IsReady then -- pas encore chargée : son fondu l'attend
		level += math.clamp(goal - level, -dt / fade, dt / fade)
	end
	if goal == 1 and not playing then
		player:Play()
		playing = true
	elseif goal == 0 and level == 0 and playing then
		player:Stop() -- garde sa place dans le morceau
		playing = false
	end
	player.Volume = level * level * Music.volume(Music.Tracks[current :: string])
end

function MusicController:Start()
	build()
	CinematicController.Killed:Connect(function()
		killed = true
	end)
	RunService.Heartbeat:Connect(step)
end

return MusicController
