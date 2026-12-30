--!strict
-- Tests des animations des animaux (Config/AnimalAnims) : pistes complètes, boucles propres, pièces
-- connues. Module pur, dépendances injectées (lancé aussi hors de Studio, tests/run-tests).

local AnimalTest = {}

-- Pièces qu'un animal peut avoir (doc 03 §4, plus les oreilles et les bras des animaux debout comme le
-- Suricate), et « Root » pour tout l'animal
local PIECES: { [string]: boolean } = {
	Root = true,
	Body = true,
	Head = true,
	LegFL = true,
	LegFR = true,
	LegBL = true,
	LegBR = true,
	Tail = true,
	WingL = true,
	WingR = true,
	EarL = true,
	EarR = true,
	ArmL = true,
	ArmR = true,
	ForearmL = true, -- avant-bras tenus par le bras (Paresseux)
	ForearmR = true,
	Trunk = true, -- trompe tenue par la tête (Tapir)
	Jaw = true, -- mâchoire tenue par la tête (Lézard à collerette)
	FrillL = true, -- moitiés de collerette tenues par la tête (Lézard à collerette)
	FrillR = true,
	StalkL = true, -- yeux sur tiges tenus par la tête (Escargot nénuphar)
	StalkR = true,
	Shell = true, -- coquille portée sur le dos (Escargot nénuphar)
	Orb = true, -- la boule sculptée sous la patte (Lionne-dragon de jade)
	TuftL = true, -- touffes d'anémone tenues par la tête (Poisson-clown)
	TuftM = true,
	TuftR = true,
	GillL = true, -- branchies de corail tenues par la tête (Axolotl)
	GillR = true,
	TailTip = true, -- bout de la queue, tenu par elle (Axolotl, Hippocampe)
	Dorsal = true, -- nageoire du dos (Hippocampe)
	PaddleL = true, -- nageoires arrière (Tortue marine)
	PaddleR = true,
	LobeL = true, -- cornes souples tenues par la tête (Raie manta)
	LobeR = true,
	WingTipL = true, -- bout de chaque aile, tenu par elle (Raie manta)
	WingTipR = true,
	Neck = true, -- cou dressé, qui porte la tête (Léviathan de corail)
	Front = true, -- boucliers des épaules et de la croupe, qui se ferment en boule (Tatou de basalte)
	Rear = true,
	PincerL = true, -- doigts mobiles des pinces, tenus par l'avant-bras (Bernard-l'ermite volcan)
	PincerR = true,
	Bell = true, -- cloche pendue au cou (Dahu)
	Mane = true, -- crinière qui flotte, tenue par la tête (Pégase)
	Tree = true, -- arbre planté sur le dos (Baleine des nuages)
	Puff1 = true, -- bouffées de fumée, gerbe de lave et bombes de son éruption
	Puff2 = true,
	Puff3 = true,
	Plume = true,
	Bomb1 = true,
	Bomb2 = true,
	Bomb3 = true,
	Bomb4 = true,
	Flare1 = true, -- flammes du dos et jets de la gorge, sortis pour hurler (Loup des flammes bleues)
	Flare2 = true,
	Flare3 = true,
	Breath1 = true,
	Breath2 = true,
	Breath3 = true,
	Ash1 = true, -- tas de cendre sur lesquels il s'écroule avant de renaître (Phénix)
	Ash2 = true,
	Ash3 = true,
	Ash4 = true,
	Rift1 = true, -- roches qui jaillissent du sol (Béhémoth de magma, Poisson-chat des séismes)
	Rift2 = true,
	Rift3 = true,
	Crow = true, -- corbeau perché sur l'épaule, tenu par le corps (Épouvantail-citrouille)
	Bat1 = true, -- chauve-souris compagne, et deux autres cachées dans le torse, tenues par le corps (Vampire)
	Bat2 = true,
	Bat3 = true,
	Cloak = true, -- pan de devant de la cape, rangé dans le dos et tenu par le corps (Vampire)
	Wisp1 = true, -- feux follets qui tournent autour d'elle, tenus par le corps (Dame blanche)
	Wisp2 = true,
	Rider = true, -- le cavalier assis sur son cheval, tenu par le corps (Cavalier sans tête)
	EyeL = true, -- yeux sur tiges, tenus par la tête (Petit extraterrestre)
	EyeM = true,
	EyeR = true,
	Visor = true, -- visière du casque, tenue par la tête, et flammes des réacteurs (Chien astronaute)
	FlameL = true,
	FlameR = true,
	FlapF = true, -- volants du jupon, tenus par la cloche, et étoiles cachées dedans (Méduse nébuleuse)
	FlapB = true,
	FlapL = true,
	FlapR = true,
	Ring = true, -- l'anneau et la lune (Chat-planète)
	Moon = true,
	Star1 = true,
	Star2 = true,
	Star3 = true,
	Star4 = true,
	Tongue = true, -- langue qui pend (Mimique)
	Coin1 = true, -- pièces d'or crachées par la Mimique
	Coin2 = true,
	Coin3 = true,
	HornL = true, -- cornes qui pivotent chacune de son côté, tenues par la tête (Éale)
	HornR = true,
	NeckB = true, -- second cou, au bout arrière, qui porte la seconde tête et sa langue (Amphisbène)
	HeadB = true,
	TongueB = true,
	Ledge = true, -- bout de corniche posé au sol sous elle (Gargouille)
}
for _, side in { "L", "M", "R" } do -- trois cous tenus par le corps, chacun porte sa tête (Hydre des marais)
	PIECES[`Neck{side}`] = true
	PIECES[`Head{side}`] = true
end
for _, side in { "L", "R" } do
	for n = 1, 4 do -- les huit bras, en deux moitiés : Arm1L tenu par le corps, Tip1L par Arm1L (Poulpe)
		PIECES[`Arm{n}{side}`] = true
		PIECES[`Tip{n}{side}`] = true
	end
end
-- buste, arc, cordes et flèche (Centaure des constellations)
for _, piece in { "Torso", "Bow", "BowU", "BowD", "StringU", "StringD", "Arrow" } do
	PIECES[piece] = true
end
-- petits bras, disque du trou noir et planètes (Dévoreur d'étoiles)
for _, piece in { "ArmBL", "ArmBR", "ForearmBL", "ForearmBR", "Disk", "Moon1", "Moon2", "Moon3" } do
	PIECES[piece] = true
end
PIECES.Leg = true -- son unique jambe, et les pans qui s'écartent autour du manche (Parapluie hanté)
for n = 1, 7 do
	PIECES[`Flap{n}`] = true
end
PIECES.ScarfL = true -- pans de l'écharpe, tenus par le cou (Belette des vents)
PIECES.ScarfR = true
-- pattes du milieu et moitiés de la carapace, qui s'ouvrent sur ses ailes (Scarabée samouraï)
for _, piece in { "LegML", "LegMR", "ElytraL", "ElytraR" } do
	PIECES[piece] = true
end
for _, piece in { "BarbL", "BarbR", "BarbTipL", "BarbTipR" } do -- longues moustaches (Poisson-chat des séismes)
	PIECES[piece] = true
end
for _, piece in { "Fan", "Gust1", "Gust2", "Gust3" } do -- éventail, et tourbillons cachés dans le buste (Tengu)
	PIECES[piece] = true
end
for n = 1, 14 do -- plumes de la queue, tenues par elle (Paon galactique)
	PIECES[`Fan{n}`] = true
end
for _, piece in { "Abdomen", "FangL", "FangR", "LegNL", "LegNR", "ShinFL", "ShinFR" } do -- Araignée-démon
	PIECES[piece] = true
end
for n = 1, 9 do -- Renarde à neuf queues
	PIECES[`Tail{n}`] = true
	PIECES[`Flame{n}`] = true
end
for _, piece in
	{
		"PuffL",
		"PuffR",
		"PuffT",
		"PuffB",
		"PuffK",
		"PuffA",
		"PuffC",
		"PuffD",
		"PuffE",
		"SpineL",
		"SpineR",
		"SpineT",
		"SpineB",
		"SpineK",
	}
do -- Poisson-globe
	PIECES[piece] = true
end
for _, piece in { "Gem", "Scarf" } do -- Pélican chapardeur
	PIECES[piece] = true
end
for _, piece in { "Beard", "Hammer", "Jet1", "Jet2", "Jet3" } do -- Lutin de cale
	PIECES[piece] = true
end
for _, piece in { "Hat", "ScarfTip", "Chip1", "Chip2", "Chip3", "Chip4", "Chip5" } do -- Narval bretteur
	PIECES[piece] = true
end
for _, piece in { "Cannon", "Fuse", "Ball", "Puff4" } do -- Morse canonnier
	PIECES[piece] = true
end
for _, piece in { "HalfL", "HalfR", "Cream" } do -- Gelée tremblotante
	PIECES[piece] = true
end
for _, piece in { "Rod", "RodTip", "Lure", "Sail", "Wheel" } do -- Baudroie des épaves
	PIECES[piece] = true
end
for _, piece in { "Collar", "MawA", "MawB", "RingA", "RingB", "Spout1", "Spout2", "Jet4" } do -- Charybde
	PIECES[piece] = true
end
for n = 1, 6 do -- ses paquets d'eau
	PIECES[`Drop{n}`] = true
end
for _, piece in { "Tuft1", "Tuft2", "Tuft3" } do -- Yéti barbe-à-papa
	PIECES[piece] = true
end
for _, piece in { "Sour1", "Sour2", "Sour3" } do -- Manticore acidulée
	PIECES[piece] = true
end
for _, piece in
	{ "Anchor", "MastA", "SailA", "Flag", "MastB", "LidL", "Gun1", "Gun2", "Gun3", "Ball1", "Ball2", "Ball3" }
do -- Galion maudit
	PIECES[piece] = true
end
for _, piece in { "Smoke1", "Smoke2", "Smoke3" } do -- Maison de pain d'épices
	PIECES[piece] = true
end
for _, piece in { "Shard1", "Shard2", "Shard3" } do -- Dragon de sucre filé
	PIECES[piece] = true
end
for _, piece in { "Rock1", "Rock2" } do -- Pachycéphalosaure géode
	PIECES[piece] = true
end
for _, piece in { "Note1", "Note2", "Note3", "Ring1", "Ring2" } do -- Parasaurolophus flûtiste
	PIECES[piece] = true
end
for _, piece in { "Spark1", "Spark2", "Spark3", "Spark4", "Spark5", "Spark6", "Amber1", "Amber2", "Amber3" } do -- Stégosaure d'ambre
	PIECES[piece] = true
end
for _, piece in { "Splash1", "Splash2", "Splash3", "Splash4" } do -- Ankylosaure de basalte
	PIECES[piece] = true
end
for _, piece in { "Bolt1", "Bolt2", "Bolt3", "Arc1", "Arc2" } do -- Ptéranodon d'orage
	PIECES[piece] = true
end
for _, piece in { "Bird1", "Bird2", "Bird3", "Gush1", "Gush2", "Gush3" } do -- Brachiosaure-forêt
	PIECES[piece] = true
end
for _, piece in { "Wisp3", "Wisp4", "Ember1", "Ember2", "Ember3", "Ember4", "Ember5" } do -- Cavalier sans tête
	PIECES[piece] = true
end
for _, piece in { "Slice", "Pix1", "Pix2", "Pix3", "Pix4", "Pix5", "Pix6", "Pix7", "Pix8" } do -- Chat glitch
	PIECES[piece] = true
end
for _, piece in { "Hair", "Zap1", "Zap2" } do -- Gremlin des câbles
	PIECES[piece] = true
end
for _, piece in { "Bulb" } do -- Homme-papillon des enseignes
	PIECES[piece] = true
end
for _, piece in { "Cloud", "Coin4", "Coin5", "Coin6", "Coin7" } do -- Génie d'enseigne
	PIECES[piece] = true
end
for _, piece in { "Bolt", "Arc3", "Lamp1", "Lamp2", "Lamp3", "Bulb1", "Bulb2", "Bulb3" } do -- Raijū
	PIECES[piece] = true
end
for _, piece in { "Maze", "Steam1", "Steam2" } do -- Minotaure de l'arcade
	PIECES[piece] = true
end
for _, piece in { "Quills", "QuillL", "QuillR" } do -- Hérisson-glaçon
	PIECES[piece] = true
end
for _, piece in { "SkirtL", "SkirtR" } do -- Yack du blizzard
	PIECES[piece] = true
end
for _, piece in { "Quiz", "Check", "Sq1", "Sq2", "Sq3", "Sq4", "Sq5", "Sq6" } do -- Sphinx-écran
	PIECES[piece] = true
end
for _, piece in { "JetL", "JetR", "Orb1", "Orb2", "Orb3", "Ray1", "Ray2", "Ray3", "Ray4", "Ray5", "Ray6" } do -- Mécha géant
	PIECES[piece] = true
end
for _, piece in { "Burnt" } do -- Diablotin à la guimauve
	PIECES[piece] = true
end
for _, piece in { "Mini1", "Mini2" } do -- Feu follet
	PIECES[piece] = true
end
for _, piece in { "Pick", "Anvil", "Nugget", "Gold" } do -- Kobold des forges
	PIECES[piece] = true
end
for _, piece in { "Oar", "Lantern", "Soul1", "Soul2", "Soul3", "Soul4", "Soul5" } do -- Passeur du Styx
	PIECES[piece] = true
end
for _, piece in { "Ear" } do -- Ornithorynque mal assemblé
	PIECES[piece] = true
end
for _, piece in { "Hatch" } do -- Cheval de Troie
	PIECES[piece] = true
end
for _, piece in { "HeadL", "HeadR", "JawL", "JawR" } do -- Cerbère désynchronisé
	PIECES[piece] = true
end
for _, piece in { "Print1", "Print2", "Print3", "Print4", "Print5", "Print6" } do -- Cauchemar
	PIECES[piece] = true
end
for _, piece in { "Bar" } do -- Cyclope forgeron
	PIECES[piece] = true
end
for _, piece in { "ArmL2", "ArmR2", "ArmL3", "ArmR3", "Link1", "Link2", "Link3", "Link4", "Link5", "Link6" } do -- Hécatonchire
	PIECES[piece] = true
end
for _, piece in { "Blaze1", "Blaze2", "Blaze3", "BlazeL1", "BlazeL2", "BlazeL3", "BlazeR1", "BlazeR2", "BlazeR3" } do -- Cerbère
	PIECES[piece] = true
end
for _, piece in { "AxeL", "AxeR" } do -- Sanglier-hache
	PIECES[piece] = true
end
for _, piece in { "Sword1", "Sword2", "Sword3", "Sword4", "Sword5" } do -- Ours aux mille épées
	PIECES[piece] = true
end
for _, piece in { "Feather" } do -- Chaton chérubin
	PIECES[piece] = true
end
for _, piece in { "Halo", "Horn" } do -- Angelot
	PIECES[piece] = true
end
for _, piece in { "Flower1", "Flower2", "Flower3", "Flower4", "Flower5", "Flower6" } do -- Qilin d'or
	PIECES[piece] = true
end
for _, piece in { "Wall1", "Wall2", "Wall3", "Wall4", "Wall5", "Wall6", "Wall7", "Wall8" } do -- Lamassu
	PIECES[piece] = true
end
for _, piece in
	{
		"Sword",
		"Ward1",
		"Ward2",
		"Ward3",
		"Ward4",
		"Ward5",
		"Ward6",
		"Ward7",
		"Ward8",
		"Ward9",
		"Ward10",
		"Ward11",
		"Ward12",
		"Ward13",
		"Ward14",
		"Ward15",
		"Ward16",
	}
do -- Paladin céleste
	PIECES[piece] = true
end
for _, piece in { "RingC", "LidA", "LidB", "LidC" } do -- Roue céleste
	PIECES[piece] = true
end
for _, piece in
	{
		"WingTopL",
		"WingTopR",
		"WingLowL",
		"WingLowR",
		"Feather1",
		"Feather2",
		"Feather3",
		"Feather4",
		"Feather5",
		"Feather6",
		"Feather7",
		"Feather8",
		"Feather9",
		"Feather10",
	}
do -- Séraphin
	PIECES[piece] = true
end
for _, piece in
	{
		"ThighL",
		"ThighR",
		"ShinL",
		"ShinR",
		"Scepter",
		"Sun",
		"SunRay1",
		"SunRay2",
		"SunRay3",
		"SunRay4",
		"SunRay5",
		"SunRay6",
		"SunRay7",
		"SunRay8",
		"GoldFeather1",
		"GoldFeather2",
		"GoldFeather3",
		"GoldFeather4",
		"GoldFeather5",
		"GoldFeather6",
		"GoldFeather7",
		"GoldFeather8",
	}
do -- Souverain céleste
	PIECES[piece] = true
end
for _, piece in { "Wreath" } do -- Rouge-gorge à la couronne
	PIECES[piece] = true
end
for _, piece in { "AntlerL", "AntlerR", "Snow1", "Snow2", "Snow3", "Snow4" } do -- Élan-sapin
	PIECES[piece] = true
end
for _, piece in { "Lid", "Tag", "Gosling" } do -- Oie-cadeau
	PIECES[piece] = true
end
for _, piece in { "NutL", "NutR" } do -- Écureuil casse-noisette
	PIECES[piece] = true
end
for _, piece in { "Flake1", "Flake2", "Flake3", "Flake4" } do -- Tortue boule à neige
	PIECES[piece] = true
end
for _, piece in { "ChimeL", "ChimeR", "Bell1", "Bell2", "Bell3" } do -- Bœuf-carillon
	PIECES[piece] = true
end
for _, piece in { "HandH", "HandM", "Pendulum", "Bolt4" } do -- Hibou-horloge
	PIECES[piece] = true
end
for _, piece in { "ForeL", "ForeR", "Spire1", "Spire2", "Spire3", "Spire4" } do -- Mini-Titan de Minuit
	PIECES[piece] = true
end
for _, piece in { "Rocket1", "Rocket2", "Rocket3", "Rocket4", "Rocket5" } do -- Porc-épic fusées
	PIECES[piece] = true
end
for _, piece in { "Hood", "Glass" } do -- Cobra-sablier
	PIECES[piece] = true
end
local EPSILON = 1e-6

function AnimalTest.run(deps: any): { passed: number, failed: number }
	local passed, failed = 0, 0
	local function check(condition: boolean, label: string)
		if condition then
			passed += 1
		else
			failed += 1
			deps.log(`ÉCHEC : {label}`)
		end
	end
	local AnimalAnims, AnimMath, Animals = deps.AnimalAnims, deps.AnimMath, deps.Animals

	for _, animal in Animals.List do
		check(animal.Height >= 2 and animal.Height <= 15, `{animal.Id} : hauteur raisonnable ({animal.Height})`)
		-- Jusqu'à 3 fois la hauteur pour les animaux plats (Tortue marine, ailes ouvertes), mais jamais plus de 18 studs
		local long = animal.Height * animal.Long
		check(animal.Long > 0.5 and animal.Long < 3 and long <= 18, `{animal.Id} : longueur raisonnable ({long} studs)`)
	end
	-- Un animal de biome rangé dans Animals.Event n'apparaîtrait jamais chez lui (arrivé aux premiers de l'Enfer)
	for _, animal in Animals.List do
		check(animal.Event == nil, `{animal.Id} : animal d'événement rangé dans Animals.List`)
	end
	for _, animal in Animals.Event do
		check(animal.Event ~= nil, `{animal.Id} : animal de biome rangé dans Animals.Event`)
	end
	for id, set in AnimalAnims.ById do
		check(Animals.ById[id] ~= nil, `{id} : espèce connue`)
		check(set.Stride > 0, `{id} : longueur de pas positive`)
		check(set.JoyAt >= 0 and set.JoyAt < set.Idle.Seconds, `{id} : moment joyeux dans Idle`)
		for piece in set.Spin or {} do
			check(PIECES[piece] == true, `{id} {piece} : pièce qui tourne, connue`)
		end
		for name, clip in { Walk = set.Walk, Idle = set.Idle } do
			check(clip.Seconds > 0, `{id} {name} : durée positive`)
			for piece, track in clip.Tracks do
				local label = `{id} {name} {piece}`
				check(PIECES[piece] == true, `{label} : pièce connue`)
				check(#track >= 2 and track[1][1] == 0, `{label} : commence à 0`)
				check(math.abs(track[#track][1] - clip.Seconds) < EPSILON, `{label} : finit avec l'animation`)
				for i, key in track do
					check(#key == AnimMath.CHANNELS + 1, `{label} : clé {i} complète`)
					check(i == 1 or key[1] > track[i - 1][1], `{label} : clé {i} dans l'ordre`)
				end
				for channel = 2, AnimMath.CHANNELS + 1 do
					-- Un angle peut finir un nombre entier de tours plus loin (roue qui roule) : même pose
					local gap = track[#track][channel] - track[1][channel]
					local turns = channel <= 4 and gap % 360 == 0
					check(gap == 0 or turns, `{label} : boucle propre (canal {channel})`)
				end
			end
		end
	end

	-- Moments calmes : toujours le début, et jamais au-delà de la fin
	for id, set in AnimalAnims.ById do
		local rests = AnimMath.rests(set.Idle)
		check(rests[1] == 0 and rests[#rests] < set.Idle.Seconds, `{id} : moments calmes dans Idle`)
	end

	-- Lecture : sur une clé, entre deux clés, avec un poids, et au-delà de la fin
	local track = { { 0, 0, 0, 0, 0, 0, 0 }, { 1, 10, 0, 0, 0, 2, 0 }, { 2, 0, 0, 0, 0, 0, 0 } }
	local function at(t: number, weight: number): { number }
		local into = { 0, 0, 0, 0, 0, 0 }
		AnimMath.sample(track, t, weight, into)
		return into
	end
	check(math.abs(at(1, 1)[1] - 10) < EPSILON, "lecture sur une clé")
	check(math.abs(at(0.5, 1)[1] - 5) < EPSILON, "lecture à mi-chemin")
	check(at(0.1, 1)[1] < 1, "départ en douceur")
	check(math.abs(at(1, 0.5)[5] - 1) < EPSILON, "lecture avec un poids")
	check(math.abs(at(5, 1)[1]) < EPSILON, "au-delà de la fin : dernière clé")

	deps.log(`AnimalTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return AnimalTest
