--!strict
-- Joue la partition de Config/SoundCues : chaque moment empile plusieurs sons, mélangés dans le même bus
-- (compresseur puis limiteur) ; les attaques ont le leur, pour régler leur volume à part. Trois entrées : Hit (impacts), Space (grande réverbération et écho) et Bed (fonds,
-- qui s'effacent sous les impacts). Les lecteurs sont réutilisés : aucun son ne part en retard.
-- La musique (MusicController) a sa propre sortie ; elle se coupe à chaque silence de la partition.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Loading = require(ReplicatedStorage.Config.Loading)
local Music = require(ReplicatedStorage.Config.Music)
local SoundCues = require(ReplicatedStorage.Config.SoundCues)
local Preloader = require(ReplicatedStorage.Shared.Preloader)

local Mix = SoundCues.Mix

type Voice = {
	Player: AudioPlayer,
	Wire: Wire,
	Busy: boolean,
	Turn: number,
	Through: boolean,
	Bend: Tween?,
}
export type Options = {
	At: Instance?, -- d'où vient le son : plus faible de loin
	Speed: number?,
	Lead: number?, -- secondes avant l'impact : les sons qui montent s'arrêtent net à ce moment-là
}

local CuePlayer = {}

local folder: Folder? = nil
local buses: { [string]: AudioFader } = {}
local pool: { [string]: { Voice } } = {}
local live: { [Voice]: boolean } = {}
local turns: { [any]: number } = {}
local epoch = 0 -- monte à chaque silence : une couche encore en attente ne part plus
local ducks = 0
local music: AudioFader? = nil
local breaths = 0

local function make(class: string, properties: { [string]: any }?): any
	local item = Instance.new(class :: any) :: any
	for key, value in properties or {} do
		item[key] = value
	end
	item.Parent = folder
	return item
end

local function wire(from: Instance, to: Instance): Wire
	return make("Wire", { SourceInstance = from, TargetInstance = to })
end

local function chain(items: { Instance })
	for index = 2, #items do
		wire(items[index - 1], items[index])
	end
end

local function newVoice(name: string): Voice
	local source = SoundCues.Sources[name]
	local player = make("AudioPlayer", { Name = name, Asset = `rbxassetid://{source.Id}` })
	local voice: Voice =
		{ Player = player, Wire = wire(player, buses.RestHit), Busy = false, Turn = 0, Through = false }
	player.Ended:Connect(function()
		voice.Busy = false
		live[voice] = nil
	end)
	pool[name] = pool[name] or {}
	table.insert(pool[name], voice)
	return voice
end

local function release(voice: Voice, turn: number)
	if voice.Turn == turn then
		voice.Player:Stop()
		voice.Player.Looping = false
		voice.Busy = false
		live[voice] = nil
	end
end

local function fadeOut(voice: Voice, seconds: number)
	local turn = voice.Turn
	if not voice.Busy then
		return
	end
	live[voice] = nil
	TweenService:Create(voice.Player, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Volume = 0 }):Play()
	task.delay(seconds + 0.02, release, voice, turn)
end

local function count(): number
	local n = 0
	for _ in live do
		n += 1
	end
	return n
end

local function start(
	layer: SoundCues.Layer,
	loud: number,
	speed: number,
	rise: number?,
	cue: SoundCues.Cue,
	slide: number
): Voice?
	if count() >= Mix.MaxVoices then
		return nil
	end
	local name = layer.Sound
	if layer.Others then
		local turn = (turns[layer] or 0) % (#layer.Others + 1)
		turns[layer] = turn + 1
		name = if turn > 0 then layer.Others[turn] else name
	end
	local voice: Voice? = nil
	for _, candidate in pool[name] or {} do
		if not candidate.Busy then
			voice = candidate
			break
		end
	end
	local chosen = voice or newVoice(name)
	local source = SoundCues.Sources[name]
	local player = chosen.Player
	chosen.Busy = true
	chosen.Turn += 1
	chosen.Through = layer.Through == true
	live[chosen] = true
	chosen.Wire.TargetInstance = buses[(if cue.Attack then "Attack" else "Rest") .. (layer.Bus or "Hit")]
	player.Looping = cue.Loop == true
	if chosen.Bend then
		chosen.Bend:Cancel()
		chosen.Bend = nil
	end
	player.PlaybackSpeed = speed
	player.Volume = math.min(layer.Level * loud * 10 ^ ((Mix.Reference - source.Peak) / 20), Mix.MaxVolume)
	player.TimePosition = rise or (source.From or 0) + (layer.Skip or 0) -- le blanc du début est sauté
	player:Play()
	if layer.Bend then
		local info = TweenInfo.new(slide, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		local tween = TweenService:Create(player, info, { PlaybackSpeed = speed * layer.Bend })
		chosen.Bend = tween
		tween:Play()
	end
	return chosen
end

-- Le fader de la musique, à couper aux silences
function CuePlayer.follow(fader: AudioFader)
	music = fader
end

-- Un silence : la musique se coupe net, laisse passer l'impact, puis revient
local function breathe()
	local fader = music
	if not fader then
		return
	end
	breaths += 1
	local mine = breaths
	local cfg = Music.Breath
	TweenService:Create(fader, TweenInfo.new(cfg.Out), { Volume = 0 }):Play()
	task.delay(cfg.Out + cfg.Hold, function()
		if mine == breaths then
			TweenService:Create(fader, TweenInfo.new(cfg.Back), { Volume = 1 }):Play()
		end
	end)
end

-- Ce qui joue se tait, et ce qui attendait de partir ne part plus ; `spare` : sauf les nappes (Layer.Through)
function CuePlayer.hush(seconds: number?, spare: boolean?)
	epoch += 1
	breathe()
	for voice in table.clone(live) do
		if not (spare and voice.Through) then
			fadeOut(voice, seconds or Mix.Fade)
		end
	end
end

local function duck(seconds: number)
	ducks += 1
	local mine = ducks
	local cfg = Mix.Duck
	local function beds(volume: number, fade: number)
		for group in Mix.Volume do
			TweenService:Create(buses[group .. "Bed"], TweenInfo.new(fade), { Volume = volume }):Play()
		end
	end
	beds(cfg.To, cfg.In)
	task.delay(seconds, function()
		if mine == ducks then
			beds(1, cfg.Out)
		end
	end)
end

local function loudness(at: Instance?, reach: number): number
	local camera = Workspace.CurrentCamera
	if not (at and at:IsA("BasePart") and camera) then
		return 1
	end
	local distance = (at.Position - camera.CFrame.Position).Magnitude
	return math.min(reach / math.max(distance, 1), 1)
end

-- Joue un moment ; renvoie de quoi l'arrêter (utile aux sons qui tournent en boucle)
function CuePlayer.play(name: string, options: Options?): (seconds: number?) -> ()
	local cue = SoundCues.List[name]
	local opts: Options = options or {}
	if not folder then
		return function() end
	end
	local ours = opts.At == nil -- un son placé dans le monde ne fait pas taire les nôtres
	if cue.Hush and ours then
		CuePlayer.hush(cue.Hush, not cue.Silence)
	end
	if cue.Duck and ours then
		duck(cue.Duck)
	end
	local born = epoch
	local stopped = false
	local mine: { { Voice: Voice, Turn: number } } = {}
	local loud = loudness(opts.At, cue.Reach or Mix.FullDistance)
	if opts.Lead and ours and not cue.Flow then
		-- Ce qui monte s'arrête net juste avant l'impact : la musique aussi
		task.delay(opts.Lead, function()
			if not stopped and epoch == born then
				breathe()
			end
		end)
	end
	for _, layer in cue.Layers do
		local vary = layer.Vary or 0
		local speed = (layer.Speed or 1) * (opts.Speed or 1) * (1 + (math.random() * 2 - 1) * vary)
		local source = SoundCues.Sources[layer.Sound]
		local rise: number? = nil
		local wait, lasts = layer.At or 0, layer.For or source.For
		if source.Land then
			-- Un son qui monte : son arrêt net tombe sur l'impact
			local lead = opts.Lead or 1
			local from = source.Land - lead * speed
			rise = math.max(from, 0)
			wait = math.max(-from, 0) / speed
			lasts = nil
		end
		local function go()
			if stopped or epoch ~= born then
				return
			end
			local voice = start(layer, loud, speed, rise, cue, lasts or opts.Lead or 1)
			if not voice then
				return
			end
			local turn = voice.Turn
			table.insert(mine, { Voice = voice, Turn = turn })
			if lasts then
				local fade = layer.Fade or if layer.For then Mix.Fade else lasts * Mix.Tail
				task.delay(math.max(lasts - fade, 0), function()
					if voice.Turn == turn then
						fadeOut(voice, fade)
					end
				end)
			end
		end
		if wait > 0 then
			task.delay(wait, go)
		else
			go()
		end
	end
	return function(seconds: number?)
		stopped = true
		for _, item in mine do
			if item.Voice.Turn == item.Turn then
				fadeOut(item.Voice, seconds or Mix.Fade)
			end
		end
	end
end

-- Construit le mélangeur et un lecteur par son, puis charge tout
function CuePlayer.init()
	if folder then
		return
	end
	local root = Instance.new("Folder")
	root.Name = "SoundCues"
	root.Parent = SoundService
	folder = root
	local output = make("AudioDeviceOutput", { Player = Players.LocalPlayer })
	for group, volume in Mix.Volume do
		for _, name in { "Hit", "Space", "Bed" } do
			buses[group .. name] = make("AudioFader", { Name = group .. name })
		end
		local compressor = make("AudioCompressor", Mix.Compressor)
		local limiter = make("AudioLimiter", Mix.Limiter)
		local master = make("AudioFader", { Name = `{group}Master`, Volume = volume })
		local echo, reverb = make("AudioEcho", Mix.Space.Echo), make("AudioReverb", Mix.Space.Reverb)
		chain({ buses[`{group}Space`], echo, reverb, compressor })
		chain({ buses[`{group}Bed`], compressor })
		chain({ buses[`{group}Hit`], compressor, limiter, master, output })
	end
	-- Ceux d'une saison attendent la leur : le reste de l'année, personne ne les télécharge
	local function load(season: string?)
		local sources = {}
		for name, source in SoundCues.Sources do
			if source.Season == season and not pool[name] then
				table.insert(sources, newVoice(name).Player)
			end
		end
		if #sources > 0 then
			Preloader.add(Loading.Order.Scenes, sources)
		end
	end
	load(nil)
	local function follow()
		local season = Workspace:GetAttribute("Season")
		if type(season) == "string" and season ~= "" then
			load(season)
		end
	end
	Workspace:GetAttributeChangedSignal("Season"):Connect(follow)
	follow()
end

return CuePlayer
