--!strict
-- Lecteur de chorégraphie d'entraînement (Config/Choreo, doc 07 §1 E) : mise en garde, puis des
-- phrases tirées au hasard selon la série (jamais deux fois la même d'affilée), un tour toutes les
-- 3 à 4 phrases, la garde en boucle entre deux. Chaque phrase part du centre du cercle face au
-- mannequin et y revient : le déplacement est dans l'animation (bassin), la racine reste ancrée.
-- Les repères des clips (Config/ChoreoClips) sont lus sur la position de lecture et renvoyés au
-- contrôleur (impact, ruée, lancer…). À l'impact, court arrêt sur image. Les phrases s'enchaînent
-- sans attendre : la suivante part un peu avant la fin de la précédente (Choreo.ChainEarly), en
-- fondu. Pendant le x2, tout se joue plus vite (Choreo.BoostSpeed). QUITTER : la phrase en cours
-- s'efface et la sortie se joue.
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
	Phrase: (clip: string?) -> (), -- une phrase commence (nil : retour en garde)
	Streak: () -> number,
	Boosted: () -> boolean,
}

export type Handle = {
	Stop: (self: Handle, done: () -> ()) -> (),
	Destroy: (self: Handle) -> (),
}

type Playing = {
	Name: string,
	Track: AnimationTrack,
	Clip: ChoreoClips.Clip,
	Last: number, -- position déjà lue
	Speed: number,
	FrozenUntil: number, -- arrêt sur image en cours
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
	local names = { set.Entry, set.Guard, set.Exit }
	for _, phrase in set.Phrases do
		table.insert(names, phrase.Clip)
	end
	for _, trick in set.Tricks do
		table.insert(names, trick)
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
	local stopping = false
	local current: Playing? = nil
	local lastPhrase: string? = nil
	local phrasesUntilTrick = ChoreoMath.trickGap(set.TrickEvery, math.random())

	local function speed(): number
		return Choreo.PlaySpeed * (if hooks.Boosted() then Choreo.BoostSpeed else 1)
	end

	-- Lit les repères franchis depuis la dernière image
	local function dispatch(playing: Playing, upTo: number)
		for _, event in ChoreoMath.crossed(playing.Clip.Events, playing.Last, upTo) do
			if not alive then
				return
			end
			if event.Name == "Hit" then
				-- Arrêt sur image : l'impact « pèse »
				playing.FrozenUntil = os.clock() + Choreo.HitStop
				playing.Track:AdjustSpeed(0)
			end
			hooks.Event(event.Name, { Clip = playing.Name, Time = event.Time, Speed = playing.Speed })
		end
		playing.Last = math.max(playing.Last, upTo)
	end

	local stepped = RunService.RenderStepped:Connect(function()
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
		if wanted ~= playing.Speed and not stopping and playing.Name ~= set.Exit then
			playing.Speed = wanted
			if playing.FrozenUntil == 0 then
				playing.Track:AdjustSpeed(wanted)
			end
		end
		if playing.Track.IsPlaying then
			dispatch(playing, playing.Track.TimePosition)
		end
	end)

	-- Joue un clip jusqu'au bout (les repères restants sont lus à la fin). `chain` : on rend la main
	-- ChainEarly s avant la fin, le clip s'efface pendant que le suivant arrive en fondu
	local function play(name: string, playSpeed: number, chain: boolean?)
		local clip = ChoreoClips[name]
		local loaded = track(name)
		local playing: Playing =
			{ Name = name, Track = loaded, Clip = clip, Last = -1, Speed = playSpeed, FrozenUntil = 0 }
		current = playing
		loaded:Play(Choreo.FadeSeconds, 1, playSpeed)
		local cut = clip.Length - (if chain then Choreo.ChainEarly else 0)
		while alive and current == playing and loaded.IsPlaying do
			if stopping and name ~= set.Exit then
				break -- QUITTER : la phrase s'efface déjà (handle:Stop)
			end
			if chain and not stopping and loaded.TimePosition >= cut then
				loaded:Stop(Choreo.FadeSeconds)
				break
			end
			RunService.Heartbeat:Wait()
		end
		if current == playing then
			-- Fin normale : les derniers repères ; phrase coupée par QUITTER : on les saute (le
			-- contrôleur remet la lame en main au retour en garde)
			local interrupted = stopping and name ~= set.Exit
			if alive and not interrupted then
				dispatch(playing, clip.Length + 1)
			end
			current = nil
		end
	end

	local function nextPhrase(): string?
		if phrasesUntilTrick <= 0 and #set.Tricks > 0 then
			phrasesUntilTrick = ChoreoMath.trickGap(set.TrickEvery, math.random())
			return set.Tricks[math.random(1, #set.Tricks)]
		end
		phrasesUntilTrick -= 1
		local options = ChoreoMath.available(set.Phrases, hooks.Streak())
		local picked = ChoreoMath.pick(options, lastPhrase, math.random())
		lastPhrase = picked
		return picked
	end

	local stopDone: (() -> ())? = nil

	task.spawn(function()
		play(set.Entry, 1)
		if alive and not stopping then
			track(set.Guard):Play(Choreo.FadeSeconds)
		end
		while alive and not stopping do
			hooks.Phrase(nil)
			local pause = Choreo.GuardPause
			task.wait(pause.Min + math.random() * (pause.Max - pause.Min))
			if not alive or stopping then
				break
			end
			local name = nextPhrase()
			if not name then
				break
			end
			hooks.Phrase(name)
			play(name, speed(), true)
		end
		-- QUITTER : la sortie, puis la main au contrôleur
		if alive and stopping then
			hooks.Phrase(nil)
			local guard = tracks[set.Guard]
			if guard then
				guard:Stop(Choreo.FadeSeconds * 2)
			end
			play(set.Exit, 1)
			local done = stopDone
			stopDone = nil
			if done and alive then
				done()
			end
		end
	end)

	local handle = {} :: Handle
	function handle:Stop(done: () -> ())
		if stopping or not alive then
			return
		end
		stopping = true
		stopDone = done
		-- La phrase en cours s'efface (son Stopped relance la boucle, qui joue la sortie)
		local playing = current
		if playing then
			playing.Track:Stop(Choreo.FadeSeconds * 2)
		end
	end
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
