--!strict
-- Lecteur de chorégraphie d'entraînement (Config/Choreo, doc 07 §1 E) : mise en garde, puis des
-- phrases tirées au hasard selon la série (jamais deux fois la même d'affilée). Aucun temps mort : chaque
-- phrase commence et finit au contact du mannequin, dans la même pose, et la suivante part en fondu un
-- peu avant la fin de la précédente (Choreo.ChainEarly), dès la mise en garde. La garde en boucle reste
-- dessous : elle ne se voit que si une animation tarde à charger.
-- Le déplacement est dans l'animation (bassin), la racine reste ancrée au centre du cercle.
-- Les repères des clips (Config/ChoreoClips) sont lus sur la position de lecture et renvoyés au
-- contrôleur (impact, ruée, lancer…). À l'impact, arrêt sur image très bref (Choreo.HitStop).
-- Pendant le x2, tout se joue plus vite (Choreo.BoostSpeed). QUITTER (Destroy) :
-- la phrase en cours s'efface en fondu, le joueur est libre tout de suite.
-- Les animations jouées par le joueur sur son personnage sont répliquées aux autres joueurs.

local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Choreo = require(ReplicatedStorage.Config.Choreo)
local ChoreoClips = require(ReplicatedStorage.Config.ChoreoClips)
local ChoreoMath = require(ReplicatedStorage.Shared.ChoreoMath)

export type EventInfo = {
	Clip: string,
	Time: number, -- position du repère dans le clip (s)
	Speed: number, -- vitesse de lecture du clip
}

export type Hooks = {
	Event: (name: string, info: EventInfo) -> (),
	Phrase: (clip: string) -> (), -- une phrase commence
	Streak: () -> number,
	Boosted: () -> boolean,
}

export type Handle = {
	Destroy: (self: Handle) -> (),
}

type Playing = {
	Name: string,
	Track: AnimationTrack,
	Clip: ChoreoClips.Clip,
	Last: number, -- position déjà lue
	Speed: number,
	FrozenUntil: number, -- arrêt sur image en cours
	LastHit: number, -- position du dernier coup
}

local Choreography = {}

-- Animation d'un clip : l'id publié s'il existe, sinon (Studio) sa KeyframeSequence enregistrée
local registered: { [string]: string } = {}
local function animationId(name: string): string?
	local published = Choreo.AnimationIds[name]
	if published then
		return published
	end
	if registered[name] then
		return registered[name]
	end
	local folder = ReplicatedStorage:FindFirstChild(Choreo.KeyframeFolder)
	local sequence = folder and folder:FindFirstChild(name)
	if not sequence or not sequence:IsA("KeyframeSequence") then
		return nil
	end
	local ok, id = pcall(function()
		return KeyframeSequenceProvider:RegisterKeyframeSequence(sequence)
	end)
	if not ok then
		return nil
	end
	registered[name] = id
	return id
end

-- Tous les clips d'un set, ou nil s'il en manque un (la séance garde alors les gestes provisoires)
function Choreography.supports(setName: string): boolean
	local set = Choreo.Sets[setName]
	if not set then
		return false
	end
	local names = { set.Entry, set.Guard }
	for _, phrase in set.Phrases do
		table.insert(names, phrase.Clip)
	end
	for _, name in names do
		if not ChoreoClips[name] or not animationId(name) then
			return false
		end
	end
	return true
end

function Choreography.start(character: Model, setName: string, hooks: Hooks): Handle?
	local set = Choreo.Sets[setName]
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not set or not animator or not Choreography.supports(setName) then
		return nil
	end

	local tracks: { [string]: AnimationTrack } = {}
	local function track(name: string): AnimationTrack
		local existing = tracks[name]
		if existing then
			return existing
		end
		local animation = Instance.new("Animation")
		animation.AnimationId = animationId(name) :: string
		local loaded = (animator :: Animator):LoadAnimation(animation)
		local clip = ChoreoClips[name]
		loaded.Looped = clip.Loop
		-- La garde reste dessous ; les phrases passent par-dessus
		loaded.Priority = if name == set.Guard then Enum.AnimationPriority.Action else Enum.AnimationPriority.Action2
		tracks[name] = loaded
		return loaded
	end

	local alive = true
	local current: Playing? = nil
	local lastPhrase: string? = nil
	local frameSeconds = 1 / 60 -- durée de la dernière image

	local function speed(): number
		return Choreo.PlaySpeed * (if hooks.Boosted() then Choreo.BoostSpeed else 1)
	end

	-- Lit les repères franchis depuis la dernière image
	local function dispatch(playing: Playing, upTo: number)
		for _, event in ChoreoMath.crossed(playing.Clip.Events, playing.Last, upTo) do
			if not alive then
				return
			end
			if ChoreoMath.isHit(event.Name) then
				-- Arrêt sur image : l'impact « pèse », la finition surtout. Plus court quand tout va plus vite
				-- Pas d'arrêt plus court qu'une image (il durerait l'image entière sur un petit téléphone), ni en
				-- pleine pluie de coups : le geste se figerait
				local heavy = event.Name == "Heavy"
				local stop = (if heavy then Choreo.HitStop.Heavy else Choreo.HitStop.Hit) / playing.Speed
				local apart = event.Time - playing.LastHit
				playing.LastHit = event.Time
				if stop >= frameSeconds and (heavy or apart >= Choreo.HitStop.MinGap) then
					playing.FrozenUntil = os.clock() + stop
					playing.Track:AdjustSpeed(0)
				end
			end
			hooks.Event(event.Name, { Clip = playing.Name, Time = event.Time, Speed = playing.Speed })
		end
		playing.Last = math.max(playing.Last, upTo)
	end

	local stepped = RunService.RenderStepped:Connect(function(dt: number)
		frameSeconds = dt
		local playing = current
		if not playing then
			return
		end
		local now = os.clock()
		if playing.FrozenUntil > 0 and now >= playing.FrozenUntil then
			playing.FrozenUntil = 0
			playing.Track:AdjustSpeed(playing.Speed)
		end
		-- Le x2 peut commencer ou finir en pleine phrase
		local wanted = speed()
		if wanted ~= playing.Speed then
			playing.Speed = wanted
			if playing.FrozenUntil == 0 then
				playing.Track:AdjustSpeed(wanted)
			end
		end
		if playing.Track.IsPlaying then
			dispatch(playing, playing.Track.TimePosition)
		end
	end)

	-- Joue un clip (les repères restants sont lus à la fin) et rend la main ChainEarly s avant la fin : il
	-- s'efface pendant que le suivant arrive en fondu
	local function play(name: string, playSpeed: number)
		local clip = ChoreoClips[name]
		local loaded = track(name)
		local playing: Playing =
			{ Name = name, Track = loaded, Clip = clip, Last = -1, Speed = playSpeed, FrozenUntil = 0, LastHit = -1 }
		current = playing
		loaded:Play(Choreo.FadeSeconds, 1, playSpeed)
		local cut = clip.Length - Choreo.ChainEarly
		while alive and current == playing and loaded.IsPlaying do
			if loaded.TimePosition >= cut then
				loaded:Stop(Choreo.FadeSeconds)
				break
			end
			RunService.Heartbeat:Wait()
		end
		if current == playing then
			if alive then
				dispatch(playing, clip.Length + 1)
			end
			current = nil
		end
	end

	local function nextPhrase(): string?
		local options = ChoreoMath.available(set.Phrases, hooks.Streak())
		local picked = ChoreoMath.pick(options, lastPhrase, math.random())
		lastPhrase = picked
		return picked
	end

	task.spawn(function()
		-- Toutes les animations se préparent pendant la mise en garde : aucune ne charge en pleine série
		for _, phrase in set.Phrases do
			track(phrase.Clip)
		end
		track(set.Guard):Play(Choreo.FadeSeconds)
		hooks.Phrase(set.Entry)
		play(set.Entry, 1)
		while alive do
			local name = nextPhrase()
			if not name then
				break
			end
			hooks.Phrase(name)
			play(name, speed())
		end
	end)

	local handle = {} :: Handle
	function handle:Destroy()
		alive = false
		stepped:Disconnect()
		for _, loaded in tracks do
			loaded:Stop(Choreo.FadeSeconds)
		end
		current = nil
	end
	return handle
end

return Choreography
