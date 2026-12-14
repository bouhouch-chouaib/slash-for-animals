# 06 — Architecture technique

## 1. Principes

- **Serveur autoritaire** : argent, stats, jauge, tirages, captures, achats sont calculés et validés côté serveur. Le client envoie des intentions (« je lâche la jauge », « je vise cet animal », « j'achète X ») et joue le spectacle.
- **Données de config séparées du code** : tout chiffre de gameplay vient de `ReplicatedStorage/Config/*`.
- **Un module = une responsabilité.** Pas de script de 1 500 lignes.
- **Typé** : `--!strict` en tête de chaque ModuleScript quand c'est possible.
- Sauvegarde avec **ProfileStore** (session locking, pas de perte de données). Ne jamais utiliser `DataStoreService` en direct ailleurs que dans `DataService`.

## 2. Arborescence

```
ReplicatedStorage
├─ Config/            Zones, Animals, AnimalAnims (marche et vie sur place de chaque animal fini, en listes de clés), AnimalMoves (comment chaque espèce traverse le couloir), Blades, BladeAuras (couches d'aura de chaque lame, doc 07 §3 bis), Dummies, Launch, SniperFocus (visée du mode Sniper : entrée, ambiance, animaux, caméra, viseur, griffes, étiquettes, verrouillage, roulette, textures), Impacts (images d'impact des lancers : encres, 15 styles, palette de chaque lame), DashConfig (décollage du mode Sniper, ce qui est commun : poses, matières du cratère, textures), DashTiers (les quatre variantes du décollage selon la distance : élan, poses, plans de caméra, cratère, lumières, sons), Cinematic (mise en scène de la capture : bandes, rouleaux de chance, paliers d'attaque coup par coup, coup final, puis mutation, œuf, crans de taille et révélation ; `outcome`, `duration` et `events` donnent les moments de la séquence), Nature (aperçu final de l'animal chez lui : sol, collines, plantes de chaque biome, caméra), ThrowScenes (lancers d'arme en plusieurs plans : la scène de chacune des 25 lames, plans, vol, fin et effets), Throws (réglages communs : lame éveillée, vols, feu, ciels, réglage de chaque effet, textures), ThrowPoses (poses du joueur pendant ces plans), Rolls, Plot, World (mesures du hub et du couloir), Biomes (couleurs, éclairage), Theme (couleurs, polices et mesures de l'UI), Sounds (interface, base et entraînement), SoundCues (partition de la capture : chaque moment est un empilement de sons, et son mixage, doc 07 §4), Provisional (modèles en blocs des mannequins, animaux, lame et œuf, remplacés à l'étape 9 bis), Shop (offres et prix de la boutique, `Open` à false tant que la vente n'existe pas), Products, Tutorial, Weather, Choreo (chorégraphies d'entraînement par catégorie d'arme : phrases, paliers de série, tours, réglages du lecteur, de la lame et des effets), ChoreoClips (GÉNÉRÉ par `tools/anim/export_clips.py` : durée et repères de chaque animation d'entraînement), TrainingWeapons (GÉNÉRÉ par le même script depuis `tools/anim/common.py` : armes provisoires en blocs tenues pendant les chorégraphies, segment qui touche, traînée, écart des deux mains, fourreau)
├─ Shared/            NaturePlan (décor de l'aperçu final de chaque zone, module pur), Crossing (trajet et allure d'une traversée, module pur), Roam (promenade d'un animal dans la base, module pur : réglages `Config/Plot.Roam`, allures `Config/AnimalMoves`), AnimalRig (animaux finis : `build`, `animate`, `preload` ; `ProvisionalAnimal.build` l'utilise et garde les blocs pour les espèces pas encore faites), AnimMath (lecture des clés, module pur), BladeAura (pose l'aura d'une lame en main : particules, deux lumières à traînée, lumière fixe ; la fait réagir au mouvement, doc 07 §3 bis), BladeTrail (traînée de chaque coup : arcs en `Beam` entre les positions successives de la lame, couleurs et bouts du tranchant dans `BladeAuras.Edges`, doc 07 § Effets de l'entraînement), NumberFormat, RollMath (chance, tirages pondérés), LaneMath (Range → position, dernier biome débloqué et son plafond, durée du vol), SniperMath (mode Sniper : point de vue de la concentration, trajectoire du saut, projection à l'écran, places des 7 animaux, groupe avec animal garanti, choix de la cible sous le pointeur — module pur, partagé client/serveur), GaugeMath (position et valeur du curseur de la jauge selon le temps écoulé, partagé client/serveur), WorldLayout (positions des plots, zones, terrasses), Wind (force du vent dans le temps, vague des toiles — module pur), PlotMath (revenu, revente, les plus rentables, place restante), TrainingMath (série, gain d'un coup, délai des bulles, prochain biome), ChoreoMath (phrases débloquées par la série, tirage sans répétition, rythme des tours, repères franchis — module pur), ShopMath (menus : état d'une lame, achat possible, lames abordables, tri du sac et du plot par valeur, progression de l'Index, biome atteint selon la distance visée, nettoyage d'un réglage reçu du client — module pur), Blocks (assemble un modèle provisoire en blocs), DummyAssets (modèle fini d'un mannequin dans ReplicatedStorage/Assets/Dummies, ou le premier modèle fini), ProvisionalAnimal (animal provisoire en blocs : taille selon le rang, couleur selon la rareté ou la mutation), Rig (articulations du bras d'épée, Motor6D ou AnimationConstraint), BiomeLighting, Strings (En, Fr), Signal, Types, Net (noms des Remotes)
├─ Remotes/           (créés par Main.server au démarrage via Shared/Net, avant les services)
├─ Assets/
│  ├─ Animals/        un Model par espèce finie : `Root` au sol (regard −Z), une MeshPart par pièce tenue par un Motor6D du même nom, attributs `Height` et `Texture<Mutation>` ; faits par `tools/stud/<zone>_animals.py`, montés par `tools/stud/rig-animal.lua`
│  ├─ Blades/         un Model par lame (pivot à la prise, lame vers +Y, tranchant vers −Z ; `<Id>_Left` pour une seconde lame différente), construits par `tools/blades`
│  ├─ Eggs/           un Model par espèce finie (pièce `Shell`, pivot dessous, attribut `ShellHeight`)
│  ├─ AttackSets/     Light, Katana, Heavy, Scythe, Dual : animations (au sol, aériennes, lame lancée, entraînement)
│  ├─ Dummies/        un Model par mannequin (même taille)
│  └─ VFX/            Attachments/ParticleEmitters prêts à :Emit()
└─ UI/                ScreenFade (fondu au noir de tout l'écran, partagé). templates (Button, Panel, Card…) si besoin

ServerScriptService
├─ Main.server        crée les Remotes, puis Init de tous les services, puis Start (DataService en premier)
├─ ServerPackages/    paquets Wally serveur (ProfileStore)
├─ Tests/             RollTest, WorldTest, EconomyTest, LaunchTest, SniperTest, CaptureTest, ShopTest, AnimalTest, CrossingTest, RoamTest, LightingTest (modules purs) + RunTests (lancé en Studio si l'attribut RunInStudio est coché)
└─ Services/
   ├─ DataService        ProfileStore, get/set, signaux de changement
   ├─ PlotService        attribution des plots, apparition devant son portillon (`SpawnCFrame`), retour d'une capture face à sa base (`HomeCFrame`), animaux posés (liste et nombre maximum), revente (un animal ou tout le sac : `SellAll`), revenu chaque seconde ; animal en main (`Hold(player, uid?)`, un seul, attribut `Carried` ; il reste dans le sac pour la sauvegarde) ; `Place(player, uid, spot?)` à l'endroit demandé, vérifié (distance, bords de la base) ; `EquipBest` ; achat de base (`Base`, enregistré par `ShopService:RegisterKind`, attributs `BaseLevel` et `UpgradedAt`) ; BaseModel (pose le modèle du niveau) ; AnimalModel (animal posé : un simple repère invisible avec ses attributs ; chaque client dessine l'animal dans `Workspace.PlotAnimals` et le fait se promener)
   ├─ TrainingService    session au mannequin, coups automatiques (1 / 0,45 s, boucle serveur), série, bulles x2 et x3, amélioration du mannequin ; DummyModel (modèle fini à sa hauteur, socle, aura de particules, groupes qui tournent)
   ├─ LaunchService      jauge (calculée côté serveur), mode Lancer/Sniper, distance/zone, rebond ; Sniper : 7 animaux d'arrivée (`DrawPrey`, dont un de rang ≤ 2 garanti), chrono 7 s, choix au hasard sans réponse du client, retour au plot ; signal `ThrowResolved(player, outcome)` (les deux modes, `Mode` dans `outcome`) (avec la capture dans `outcome.Capture`) ; il appelle CaptureService directement : `RollDice` à l'arrêt de la jauge en Lancer et au verrouillage en Sniper, `Capture` dès que la cible est fixée, y compris quand le serveur conclut seul
   ├─ CaptureService     `RollDice` (dés de la lame + dés bonus, chance L, x2 si EXCEPTIONNEL) ; `Capture` (mutation et taille tirées avec L, cote finale et ses étapes, palier d'attaque, animal donné tout de suite, dans le sac, espèce ajoutée à `Index`, Lucky Slash consommé, `Stats.Caught` / `BestOneIn`, annonce `CatchAnnounce` aux autres joueurs au-delà de `Launch.Catch.AnnounceOneIn`) ; `ForceTier` (debug : palier joué à la prochaine capture, ne change rien d'autre) ; signal `Captured(player, result, dice)`. Les calculs sont dans `Shared/RollMath` (`diceList`, `luck`, `capture`), testés par `CaptureTest`
   ├─ NatureService      au démarrage, copie les plantes de l'aperçu final de `ServerStorage` vers `ReplicatedStorage/Assets/Nature/<zone>` (rien n'est enregistré dans la place)
   ├─ ShopService        remote Purchase : chaque service enregistre son type d'achat (RegisterKind) ; lames, slots, ventes
   ├─ BladeService       publie la lame équipée dans l'attribut `Blade` du joueur ; achat d'une lame (type d'achat `Blade` : lame de la V0, pas déjà possédée, assez d'argent ; elle est équipée tout de suite) et remote `EquipBlade` (lame possédée, ou prêtée à un testeur : `Shared/Testers`, jamais sauvegardée). Pour connaître la lame en main, lire `Shared/CurrentBlade` (attribut), pas `BladeEquipped`
   ├─ SettingsService    remote `SetSetting` : distance visée (bornée), sons, musique, petits animaux ; toute autre clé est refusée (`ShopMath.cleanSetting`)
   ├─ DebugService       commandes de chat /addanimal, /cash, /range et /tier <1-4> (palier d'attaque de la prochaine capture, 0 pour annuler) (Studio ou créateur du jeu seulement)
   ├─ MonetizationService ProcessReceipt, game passes, cadeaux (après V0)
   ├─ IndexService       index, trails
   ├─ WeatherService     événements (après V0)
   └─ TutorialService    étapes, validation côté serveur

ServerStorage
└─ Builders/WorldBuilder  construit le greybox du hub et du couloir en mode édition, à partir de Config/World (`build()` : tout ; `buildLane()` : le couloir seul, sans toucher au hub). `LaneProps` pose les props des biomes (`Config/World.Lane.Props`) : modèles finis de `ServerStorage/Assets/Props/<biome>`, faits par `tools/stud/<biome>_props.py`

StarterPlayer/StarterPlayerScripts
├─ Main.client        choisit la langue (Strings ; anglais pour tous en ce moment, `Strings.Only = "en"`, la version française reste à jour), puis Init/Start des contrôleurs
└─ Controllers/
   ├─ DataController      copie locale des données (GetPlayerData + DataChanged)
   ├─ UIController        écrans de menu, construits à leur première ouverture, un seul ouvert à la fois : `Open/Close/Toggle/IsOpen/Current`, signaux `Opened`/`Closed`. Tout se ferme dès qu'une séquence prend la caméra (`IsBusy`). Entrer dans la zone d'un stand (Blade Shop, Vente) ouvre son menu, en sortir le ferme. Sous-modules : Shop (boutique Robux, vente fermée), BladeShop, Index, Animals, Sell, Settings, AnimalRow (ligne d'animal partagée), Actions (appel d'un remote, refus avec son + tremblement + toast), Unlocks (popups « nouvelle lame / nouveau mannequin disponible », une fois par objet et par session)
   ├─ HudController       cache l'UI par défaut de Roblox ; compteurs Range (avec l'engrenage des Paramètres) et argent, tuiles Shop / Index à gauche et Animals à droite avec pastille « ! », hotbar de la lame équipée ; tout s'efface pendant une séquence, la hotbar aussi sous un menu, la plateforme ou l'entraînement ; toasts (remote Notify)
   ├─ PromptController    dessine les ProximityPrompt (Style Custom) aux couleurs du jeu
   ├─ PlotController      panneau du propriétaire, étiquettes des animaux posés, leur vie sur place (respiration pour les animaux provisoires), « +$X »
   ├─ LaunchController    plateforme : détecte la bande, fige le perso dès qu'il y monte, joue la scène de préparation entre deux noirs, puis demande une jauge au serveur (et une autre avant qu'elle n'expire ou si le mode change), lance au premier appui ; RETOUR repose le joueur dans le hub ; sous-modules PrepScene (scène de préparation), PrepPose (ses gestes provisoires), Crowd (cache les autres joueurs au centre de la bande), GaugeHud (jauge verticale et texte), ModeSwitch (choix Lancer / Sniper), StandCamera (caméra derrière l'épaule), Marker (marqueur « RANGE MAX »)
   ├─ ThrowController     mode Lancer : geste et vol selon la distance (`Config/LancerTiers`, doc 07 §B1), plans de caméra, bandeaux de biome, REBOND, animal révélé à l'impact ; sous-modules ThrowHud (bandeau, traits de vitesse, bouton REBOND), BladeFlight (la vraie lame en vol : trajet, plans, traînée, anneaux, sol soulevé) ; le geste est joué par DashController avec les poses de `Config/LancerPoses`, Fx (éclats, pop), CatchTag (étiquette nom / rareté / cote de l'animal retenu, aussi utilisée par le Sniper)
   ├─ AmbientController   animaux du couloir (locaux) : traversées d'une porte à celle d'en face, par rareté, jamais deux identiques à la suite
   ├─ DashController      décollage du mode Sniper et geste du Lancer (`Config/DashTiers` et `Config/DashConfig`, doc 07 §B2) : `begin` pour son propre saut (appelé par SniperController), `show` pour celui d'un autre joueur (Remote `SniperDash`) ; sous-modules DashPose (poses calculées, écrites dans `Transform` des articulations après l'Animator : pieds et poing posés au sol, main et lame placées selon la prise de l'arme ; R15 seulement), DashFx (cratère, éclats, poussière, ondes de choc, vent, cône de Mach), DashLights (éclats, lumière, arcs d'énergie, image en deux tons, colonne de lumière, aura), DashCamera (gros plans coupés, puis caméra qui rattrape)
   ├─ SniperController    mode Sniper : saut (perso déplacé image par image), concentration en 1re personne (ralenti simulé, chrono 7 s), visée à l'écran (souris, doigt ou manette avec aimant), verrouillage, plongeon sur l'animal, fondu et retour au plot ; sous-modules FocusCamera (respiration, zoom de lunette qui garde le point visé sous le pointeur, plongée au clic), FocusTags (étiquettes de rareté et carte de l'animal visé), SniperHud (ouverture, titre, viseur + chrono, griffes, trait de lame, bandeau du nom), Prey (les 7 animaux, leur projecteur, cercle au sol, colonne de lumière, errance au ralenti). Le verrouillage se joue dès le clic, pendant que `SelectTarget` voyage ; si le serveur retient un autre animal, il se rejoue sur celui-là
   ├─ Duotone             image en deux tons plein écran (coupe les autres corrections de couleur le temps de l'impact)
   ├─ CinematicController séquenceur de la capture : `ShowDice` (rouleaux de chance, sans bloquer : mode Lancer, pendant l'élan) et `Play` (bandes, PASSER, rouleaux s'ils n'ont pas déjà tourné, attaque du palier, coup final, suite commune jusqu'à la révélation, attente du clic sur « CLIQUE POUR CONTINUER » ; rend une fonction de nettoyage et remet toujours l'écran en état, même sur erreur ou PASSER). Sous-modules : Sequencer (liste d'étapes `{t, run, duration, update}` sur une seule horloge, s'arrête dès que PASSER est cliqué), ReelShow (machine à chance : un rouleau par dé, chaque chiffre tiré bondit et multiplie le total ; tout est calculé à partir de l'heure, sans tween), CinematicHud (bandes, bouton PASSER, écran fendu, rayons, entaille d'encre, flash), Path (trajet de l'attaquant : approche, traversées, demi-tours), Attacker (qui frappe : la lame lancée en Lancer, le joueur en Sniper), ThrowScene (le lancer en plusieurs plans des lames qui ont leur scène, avec Finish pour la fin propre à chaque lame, Elements pour sa matière (glace, foudre, vents, pluie de lames, trou noir…), Fire pour le feu et Manga pour les planches et la bande), Stage (arc de slash, recul de l'animal, images rémanentes, fumée du coup final, éclatement de l'œuf en voxels, rayons tournants), Outcome (suite commune : mort de l'animal, œuf qui sort de la fumée, craquements qui montent la taille, image d'impact, explosion, animal dans la nature, fiche ; étapes comptées depuis le coup final), NatureScene (le plateau de nature loin au-dessus de la carte, chez ce joueur seulement), Egg (l'œuf : gonfle, grandit, bascule, perd ses éclats de coquille `Shard1`…`Shard9` ; fissures dessinées pour un œuf d'une pièce), CatchHud (nom de la mutation, taille en bas, gros « BIG! », flash, fiche de révélation, « CLIQUE POUR CONTINUER »)
   ├─ HoldController      animal porté au-dessus de la tête, pour tous les joueurs (attribut `Carried`) : bras levés (`Transform` après l'Animator), balancement, lame cachée (`HeldBladeController:SetHandsFull`) ; `Mine`, `MyHeight`, `LastSeen` (d'où l'animal posé saute). Réglages : `Config/Plot.Hold`
   ├─ PlaceController    poser l'animal en main : cercle au sol (Circle), clic / doigt / manette, textes et boutons (PlaceHud). Réglages : `Config/Plot.Place`
   ├─ Homecoming         fin d'une capture, commune au Lancer et au Sniper : noir, `CaptureFinished`, attente du retour et de l'animal en main, caméra face à la base qui recule selon sa hauteur (`Config/Launch.Return`)
   ├─ BaseController     panneau d'amélioration de la base (`UI/UpgradeSign`, commun avec celui du mannequin), achat, et montée du nouveau modèle pièce par pièce (`Config/Plot.Upgrade`)
   ├─ CatchController     après la capture : toast (`Present(result)`) et annonce des très grosses prises
   ├─ SeeThrough          un grand animal entre la caméra et le joueur devient transparent (`Config/Plot.SeeThrough`)
   ├─ SmallAnimals        réglage « Petits animaux » : échelle à laquelle montrer les animaux des bases et ceux que portent les joueurs (`Config/Plot.SmallAnimals`)
   ├─ CarryController   port de la lame équipée hors des séquences (`Config/Choreo.Carry`) : repos et course de sa catégorie à la place de ceux de Roblox, joués sur son propre perso (vus de tous), course accélérée selon la vitesse réelle, figée pieds levés en l'air, coupés quand une séquence prend la caméra. Clips faits dans `tools/anim/carry.py`
   ├─ HeldBladeController lame équipée de chaque joueur (attribut `Blade`), tenue en main avec son aura dans le hub et sur les plots, dessinée chez chaque client (`Workspace.HeldBlades`) ; la sienne est cachée quand une séquence prend la caméra, qui met sa propre lame en main (`TrainingController/Blade.equipCurrent`)
   ├─ TrainingController  mise en garde figée, chorégraphie de la catégorie de la lame (gains du serveur additionnés et montrés aux impacts), réaction du mannequin, « +X », série, bulle x2 (qui se balance, main qui tape, anneau du compte à rebours, éclatement au clic), QUITTER (libéré tout de suite) ; sous-modules Choreography (lecteur : entrée, garde, phrases au hasard selon la série, tours, repères des clips, arrêt sur image, phrases enchaînées en fondu, vitesse doublée pendant le x2, sortie), TrainingCamera (caméra de la séance : cadrages qui changent toutes les 2 phrases en glissant, suivi du corps, dérive, champ qui s'ouvre pendant les ruées, zooms aux impacts et à la bulle x2), Blade (arme provisoire de la catégorie tenue par un Motor6D, une par main pour les doubles lames : prises, tours entre les doigts, lancer, lancer en l'air, vols qui reviennent de la hache, faux roulée autour de la nuque, rattrapé, échange de mains, rangée et dégainée, fourreau), WeaponFx (croissant de coupe qui traverse le mannequin à l'impact, planche en particule, angle différent à chaque coup ; éclat d'impact : étoile et étincelles dans le sens de la coupe, petits éclats rouges qui jaillissent et retombent), BodyFx (traînée de déplacement selon la vitesse du bassin : filaments `Trail` sur le torse, les mains et les pieds, halo, étincelles ; voile violet du x2), Swing (gestes provisoires des catégories sans chorégraphie), Effects (réaction du mannequin : bascule et recul sur ressorts amortis, flash blanc ; pop à l'amélioration), Slide (glissade des mannequins), Signs (panneau d'amélioration), TrainingHud
   ├─ LightingController  presets par biome et météo (volumes « Bounds » tagués) ; `SetMood(mood?, seconds)` pose une ambiance par-dessus le biome (visée Sniper), `nil` la retire
   ├─ DecorController    anime le décor tagué : `DecorSpin` tourne (ailes du moulin), `DecorFlow` tombe en boucle (eau de la cascade)
   ├─ WindController     vent du hub (`Config/World.Wind`, force dans `Shared/Wind`) : toiles des stands (`DecorCloth`), herbes et arbres (`DecorSway`), feuilles emportées autour de la caméra ; ne bouge que ce qui est proche et devant la caméra
   ├─ OutlineController  contour encre autour de son propre perso, sans remplissage (`Config/Choreo.PlayerOutline`)
   ├─ WorldTextController traduit les panneaux du décor (attribut TextKey)
   ├─ CameraShake         secousses de caméra (bruit de Perlin, amplitude qui retombe) : `shake`, `offset`, `clear`
   ├─ FootstepController  bruits de pas : un son quand un pied se pose (remplace la boucle de Roblox)
   ├─ CuePlayer           joue Config/SoundCues : couches, silences, montées calées sur l'impact, mixage
   └─ SoundController     porte d'entrée de tous les sons (Play, Loop, Hush), volumes, musique
└─ UI/                   Preview (aperçus 3D), AuraSprites (aura d'une lame dans une carte, en images). UIKit : composants de l'UI (doc 04) : Button, Tile, Plate, Panel, Card, SlotReels, RarityTag, UnlockPopup, ProgressBar, Toast, FloatingText, WorldFloatingText, mise à l'échelle selon l'écran. Sur téléphone (`UIKit.isPhone()`), un Panel prend au plus 82 % de l'écran (`PhoneSize` pour une fenêtre moins haute), son titre est centré et toucher à côté le ferme. Ne jamais imbriquer deux CanvasGroup (les ViewportFrame s'y placent mal). Icons : icônes en image (`Config/Icons`), avec un dessin en code en secours. Preview : aperçus 3D dans un ViewportFrame, qui tournent (lame, animal, mannequin) ou fixes (`bladeProfile`, cartes du Blade Shop : `Highlight` n'y marche pas, le contour noir est fait de silhouettes décalées derrière la lame ; `warmBlades` dessine les lames d'avance, sinon une carte jamais vue reste vide une demi-seconde). Format : nombres et argent

StarterGui
└─ (vide : l'UI est construite par code via UIKit, ou clonée depuis ReplicatedStorage/UI)

Workspace
├─ Hub/               Ground, Cliffs, Plots/Plot_i (Floor, DummySpot invisible, Fence, DummySign ; au runtime : Animals/, Dummy, TrainingRing et TrainingRail), LaunchStrip, Center (BladeShop, SellStand avec son vendeur Seller, FreeChest ; se reconstruit seul avec `WorldBuilder.buildStands()`), Heights (nature des hauteurs) et LawnTufts (touffes d'herbe), refaits seuls avec `WorldBuilder.buildNature()`, Boards, Spawn, Bounds
├─ Lane/              couloir découpé en dossiers par zone (Zone_01_Meadow, …), chacun avec un Part « Bounds »
│                     (Hub et Lane sont construits par ServerStorage/Builders/WorldBuilder, jamais à la main)
└─ (aucun animal de capture côté serveur : le client les crée à partir des listes du serveur, voir §4)
```

## 3. Remotes (noms et sens)

| Remote | Type | Sens | Payload |
|---|---|---|---|
| `StartTraining` / `StopTraining` | RemoteFunction | C → S | — → le serveur vérifie que le joueur est près de **son** mannequin, le place en garde et renvoie `{ok, stand, dummy, streak}` |
| `TrainStrike` | RemoteEvent | S → C | `{gain, streak, mult, count}` à chaque coup : le client joue le coup, le « +X » et la série. Il n'y a **pas** de remote de clic : les coups sont automatiques |
| `TrainBubble` | RemoteEvent | S → C | `{id, x, y, expiresIn, mult}` : apparition d'une bulle x2 ou x3 (`x`, `y` entre 0 et 1 sur l'écran) |
| `TrainStopped` | RemoteEvent | S → C | `reason` : le serveur a arrêté la session (`TooFar`, `Died`, `DummyChanged`) |
| `PopBubble` | RemoteFunction | C → S | `id` → le serveur vérifie qu'il a bien fait apparaître cette bulle et qu'elle n'a pas expiré ; renvoie `{ok, strikes, mult}` (nombre de coups accordés, 2 ou 3, et leur multiplicateur, x2 ou x3) |
| `StartGauge` | RemoteFunction | C → S | `mode` (`"Throw"`/`"Sniper"`) → `{ok, startAt}` ou `{ok = false, reason}` (`NotOnStrip`, `ModeUnavailable`, `Busy`, `Cooldown`, `Training`…) : le serveur note l'heure de départ du curseur (`Workspace:GetServerTimeNow()` + un court délai), le client affiche le curseur sur la même horloge |
| `ReleaseGauge` | RemoteFunction | C → S | — (aucun argument n'est lu) → le serveur calcule `g` à partir de **ses** horloges (heure de réception − demi-ping plafonné − deux images), puis renvoie selon le mode (voir ci-dessous) |
| ↳ mode Lancer | | | `{ok, mode, g, exceptional, zoneId, distance, impact, windup, flightTime, tier, rebound = {offered, window}}` (`tier` : variante du lancer, 1 à 4), `dice = {blade, types, faces, exceptional, L}` : un rouleau par dé (`types[i]` = type du dé, `faces[i]` = sa face), tirés à ce moment-là |
| ↳ mode Sniper | | | `{ok, mode, g, exceptional, zoneId, distance, start, landing, windup, flightTime, slowMo = {duration, timeScale}, view = {from, to, look}, animals = {{uid, id, rank, oneIn, position}}}` : `view` est le point de vue de la concentration (début et fin du glissement, point regardé), le même que celui qui a servi à placer les animaux |
| `ResolveThrow` | RemoteFunction | C → S | `{rebound: boolean}` → refusé avant la fin du vol (`TooEarly`) ou sans lancer en cours (`NoThrow`) ; un rebond non proposé ou hors fenêtre est ignoré (le lancer se conclut sans rebond) ; retourne `{ok, rebound, zoneId, distance, impact, animal = {id, rank, oneIn}, result}`. Sans appel du client, le serveur conclut seul après un délai (l'animal est donné quand même) |
| `SelectTarget` | RemoteFunction | C → S | `animalUid` ou `nil` (fin du chrono) → refusé sans saut en cours (`NoHunt`) ou avant le début de la concentration (`TooEarly`) ; le serveur vérifie le chrono de 7 s (+ `SelectGrace`) ; si `nil`, uid inconnu ou en retard, il choisit au hasard (uniforme) ; retourne `{ok, uid, random, zoneId, distance, position, animal = {id, rank, oneIn}, dice, result}` (`dice` comme en mode Lancer, tiré au verrouillage). Sans appel du client, le serveur choisit seul `SelectTimeout` après la fin du chrono |
| ↳ `result` | | | `{uid, id, mutation, size, oneIn, oneInSteps = {{kind, id, oneIn}}, attackTier, luckySlash, income, newSpecies}` ; l'animal est déjà ajouté au profil ; `income` : son $/s, `newSpecies` : première capture de l'espèce. `oneInSteps` : la cote après l'espèce (`Species`), la mutation (`Mutation`), puis chaque cran de taille (`Size`) ; la dernière étape vaut `oneIn` |
| `CaptureFinished` | RemoteEvent | C → S | — (fin de cinématique ou PASSER, dans les deux modes : le serveur ramène le joueur devant sa base et lui met l'animal dans les mains ; sans cet appel, il le fait seul `ReturnTimeout` après la prise) |
| `Purchase` | RemoteFunction | C → S | `{kind, id}` → `{ok, reason?}` ; `kind = "Dummy"` : seulement le mannequin suivant ; `kind = "Blade"` : une lame de la V0 pas encore possédée ; `kind = "Base"` : seulement le niveau suivant (`Plot.Levels`) |
| `EquipBlade` | RemoteFunction | C → S | `bladeId` → `{ok, reason?}` (lame possédée) |
| `SellAll` | RemoteFunction | C → S | — → `{ok, price, count}` ou `EmptyBag` : vend tout le sac, jamais les animaux posés |
| `SetSetting` | RemoteFunction | C → S | `key, value` → `{ok, reason?}` ; clés : `TargetDistance` (nombre, borné), `Sfx`, `Music` (booléens) |
| `HoldAnimal` | RemoteFunction | C → S | `uid` (un animal du sac) ou `nil` (ranger) → `{ok, reason?}` |
| `PlaceAnimal` | RemoteFunction | C → S | `uid, x, z` (dans le repère de la base) → `{ok, reason?}` : `PlotFull`, `TooFar` (joueur trop loin de sa base), `AlreadyPlaced` ; le serveur ramène l'endroit dans la base |
| `PickUpAnimal` / `SellAnimal` / `EquipBest` | RemoteFunction | C → S | `uid` (rien pour `EquipBest`) → `{ok, reason?}` ; `SellAnimal` renvoie aussi `price`, `EquipBest` `heldPlaced` (l'animal en main a-t-il trouvé sa place) |
| `GetPlayerData` | RemoteFunction | C → S | — → copie des données du joueur une fois chargées |
| `DataChanged` | RemoteEvent | S → C | `{key, value}` (réplication de l'état du joueur) |
| `Notify` | RemoteEvent | S → C | toasts, annonces serveur |
| `SniperDash` | RemoteEvent | S → C | `{player, apex, tier, flightTime}` : un autre joueur décolle en Sniper (spectacle seulement, envoyé par le serveur quand il a accepté le saut) |
| `CatchAnnounce` | RemoteEvent | S → C | `{player, id, mutation, size, oneIn}` : très grosse prise d'un autre joueur |

**État visible de tous, sans remote** : attributs + tags CollectionService (`World.Tags`). Plot : `OwnerUserId`, `OwnerName`, `Income`, `DummyLevel`, `BaseLevel`, `UpgradedAt` ; animal posé : `Uid`, `AnimalId`, `Mutation`, `Size`, `Income`, `Height` ; mannequin : `DummyId`, `Debris`, `Strikes` (compteur de coups, lu par les autres joueurs pour faire réagir le mannequin) ; joueur : `PlotIndex`, `Carried` (animal dans ses mains : `uid:Espèce:Mutation:Taille`, vide sinon), `Blade` (lame équipée).

Toutes les entrées client sont vérifiées : types, existence, distance, cooldowns, état. Par exemple, `SelectTarget` est refusé si le joueur n'est pas en mode concentration, et `ResolveThrow` s'il n'y a pas de lancer en cours.

**Pourquoi la jauge est calculée côté serveur** : si le client envoyait sa valeur, un tricheur enverrait toujours 22 (EXCEPTIONNEL). Le serveur connaît l'heure de départ et la fonction du curseur, donc il recalcule la position. Le client affiche la même fonction pour que ce soit juste à l'écran.

## 4. Animaux de capture

- **Mode Sniper** : le serveur tire 7 animaux autour du point d'arrivée (de 8 à 36 studs). Il garde la vérité (uid → espèce, rang, position) et envoie la liste dans `ReleaseGauge`.
  - Les places sont calculées, sans raycast : le sol du couloir est plat, donc il suffit de rester dans la largeur du couloir (`WallMargin`) et dans le biome d'arrivée (`ZoneMargin`). Si le sol prend du relief un jour, c'est ici qu'il faudra un raycast vers le bas.
  - Le point de vue de la concentration est fixe (`Launch.Sniper.Focus` : au-dessus et en arrière du point d'arrivée, sous les arches). Le serveur ne garde que des places visibles de là pendant tout le ralenti, sur l'écran le plus étroit (4:3), et assez écartées à l'écran pour que les étiquettes ne se chevauchent pas (`ScreenGapX/Y`). Tout ça est dans `Shared/SniperMath.scatter`, testé par `SniperTest`.
  - La visée se fait donc à l'écran : le client projette les animaux et cherche le plus proche du pointeur (`SniperMath.pick`), avec une zone de clic agrandie à la souris et un aimant de 80 px au doigt et à la manette.
- **Mode Lancer** : le serveur tire une seule espèce à l'impact, dans `ResolveThrow`.
- Les animaux sont créés côté **client** à partir de ces listes, pour que chaque joueur ne voie que les siens. C'est plus simple et évite la réplication.
- Ils traversent le couloir pendant le saut (`SniperController/Prey`), à l'allure de leur espèce, et sont à la place donnée par le serveur quand le temps ralentit ; ils avancent encore un peu pendant la visée. `scatter` tient compte de leur gabarit (`Height`, `Long`) : ni tête coupée, ni petit caché par un gros.
- **Ralenti** : Roblox n'a pas d'échelle de temps globale. Pendant le mode concentration, le client ralentit lui-même ce qu'il anime :
  - vol du joueur ;
  - animations des animaux, avec `AdjustSpeed` ;
  - particules, avec `TimeScale` ;
  - tweens de déplacement.
  Le serveur ne fait que compter les 7 s.
  En V0 (animaux provisoires sans animation ni particules), seuls le glissement du joueur et la marche des animaux sont ralentis ; `AdjustSpeed` et `TimeScale` viendront avec les vrais modèles et les VFX (étapes 9 et 10).
- **Animaux du couloir** (`AmbientController`) : décoratifs et créés par le client, sans lien avec le tirage. Chacun sort d'une porte et va jusqu'à celle d'en face ; `Shared/Crossing` (pur, `CrossingTest`) calcule le trajet et l'allure à partir de `Config/AnimalMoves`. Environ 12 par biome. Biome à plus de 450 studs de la caméra : en pause ; pattes animées à moins de 160 studs.

## 5. Performance

- Pool d'objets pour les cubes de VoxelBurst et les textes flottants.
- `StreamingEnabled = true`, `ModelStreamingMode = Atomic` pour les animaux.
- Les animaux du plot : `Anchored`, anim `Idle` jouée côté client seulement si à moins de 150 studs de la caméra.
- Pas plus de 120 ParticleEmitters actifs à l'écran.
- Les textures d'animaux partagent une seule palette (1 requête de texture pour tout le bestiaire).

## 6. Conventions de code

- Noms : `PascalCase` pour modules/services/classes, `camelCase` pour variables et fonctions, `UPPER_CASE` pour constantes.
- Chaque service expose `:Init()` (références) et `:Start()` (connexions).
- Pas de `wait()` : `task.wait`, `task.spawn`, `task.delay`.
- Pas de `while true do` sans condition de sortie.
- Toute fonction appelée par un Remote commence par la validation des arguments.
- Commentaires en français, courts, sur le « pourquoi ».

## 7. Outils et flux de travail

- **Le code vit dans les fichiers du dépôt**, édités dans VS Code : https://github.com/bouhouch-chouaib/slash-for-animals (branche `main`). Studio ne sert qu'à tester : on n'y écrit jamais de script à la main, le prochain envoi écraserait la modification.
- **Pas de Rojo** : Claude recopie le dépôt dans Studio après chaque modification, avec `tools/studio_push.py` et `tools/push-to-studio.lua`, qui refusent une copie en retard sur `main` et un script modifié dans la place par quelqu'un d'autre (procédure dans CLAUDE.md, « Envoi du code vers Studio »). `default.project.json` garde la correspondance des dossiers :

  | Dossier | Dans Studio |
  |---|---|
  | `src/ReplicatedStorage/Config`, `Shared` | `ReplicatedStorage.Config`, `ReplicatedStorage.Shared` |
  | `src/ServerScriptService/` | `Main`, `Services`, `Tests` dans ServerScriptService |
  | `ServerPackages/` (Wally) | `ServerScriptService.ServerPackages` |
  | `src/StarterPlayer/StarterPlayerScripts/` | `Main`, `Controllers` |

  Fichiers en `.luau` ; `X.server.luau` = Script, `X.client.luau` = LocalScript, sinon ModuleScript ; un dossier avec `init.luau` = ModuleScript avec enfants.
- **Outils** (versions fixées dans `aftman.toml`) : Wally (paquets), Lune (tests hors Studio), Selene (lint), StyLua (format), Rojo 7.7 seulement pour `rojo build` / `rojo sourcemap` (vérification, autocomplétion de Luau LSP), jamais pour synchroniser.
- Les décors en greybox sont construits par du code du dépôt (`src/ServerStorage/Builders`), lancé en mode édition ; le résultat est enregistré dans la place.
- Les animations d'entraînement sont écrites en données dans `tools/anim/<catégorie>.py` (poses par clé ; tous les sets sauf le couteau chargent d'abord `tools/anim/common.py` : poses de base, `hand`/`two` pour placer la prise et viser l'arme, `stance`, `dash`/`dash_home` (ruée d'un trait, à l'aller comme au retour ; elle dure plus longtemps que la place qu'elle avait dans le clip : elle note un étirement dans `warps`, et `finalize()`, à appeler après avoir chargé un set (`export_clips.py` le fait ; dans Blender, avant de cuire), décale toutes les clés et tous les repères qui suivent), `Clip.shift` (décale la suite d'un clip), `turn_keys`, armes provisoires) et cuites dans le Blender de Ropilot par `tools/anim/rig.py` (cinématique inverse des bras et des jambes, `probe()` : écart du tranchant au mannequin à chaque impact, pointe au sol, main gauche hors d'atteinte ; planches de contrôle `sheet()`), puis importées dans Studio ; leurs KeyframeSequences vivent dans la place (`ReplicatedStorage/TrainingAnimations`), leurs repères dans `Config/ChoreoClips` (relancer `python tools/anim/export_clips.py` puis `stylua` après chaque changement de clip). Une fois publiées, leurs ids vont dans `Config/Choreo.AnimationIds`. Les textures des effets sont dessinées en numpy dans le Blender de Ropilot (`tools/vfx/slash_textures.py`, aide `ropilot.draw_texture` / `draw_flipbook`) : les textures de croissant portent déjà leurs couleurs (palettes grise et violette), celles de la traînée du corps sont blanches et teintées par `Trail.Color` ; l'aperçu local (`rbxasset://textures/ropilot/…`) sert aux essais, les ids publiés le remplacent dans `Config/Choreo.FxTextures` avant de publier le jeu.
- Les modèles finis du décor (maillages importés de Blender) vivent dans la place, pas dans le dépôt : `ServerStorage/Assets/Props` (ex. `BladeStallFrame`, `FreeChest`). La charpente du Blade Shop (`tools/stud/blade_stall.py`) n'a pas de toile : `HubStands` la pose en pans pour que le vent la fasse bouger ; l'ancien `BladeStall` complet ne sert plus. Le constructeur les copie s'ils existent (`Config/World.Hub.PropAssets`), sinon il garde la version en blocs. Les mannequins sont dans `ReplicatedStorage/Assets/Dummies/<Id>` (faits par `tools/stud/dummies.py`, lus par `Shared/DummyAssets`) : `DummyModel` met le modèle à `Dummies.Height` sur une racine « Root » et un Motor6D « Bend », `UI/Preview` l'affiche dans le popup de déblocage. À partir du niveau 17, `DummyModel` ajoute l'aura (`Config/Dummies.Auras`, textures de `tools/vfx/dummy_textures.py`, ids dans `Dummies.AuraTextures`). À partir du 21, il remplace les soudures des pièces animées (`Config/Dummies.Spinners`, y compris les `RopilotWeld` posées à l'import) par un Motor6D « Spin » tagué `DummySpin` ; `TrainingController/Spin` le fait tourner côté client (`Transform`). La pièce principale du modèle est sa PrimaryPart (c'est elle que porte « Bend »). Il n'y a plus de mannequin en blocs provisoires (décision du 5 déc.) : un mannequin pas encore modélisé prend le premier modèle fini de la liste. `ServerStorage/_Refs` garde les objets du Creator Store étudiés comme références (scripts retirés, jamais utilisés en jeu).
- **Avant chaque commit** :
  ```
  stylua src tests
  selene src tests
  lune run tests/run-tests
  ```
  zéro erreur, zéro warning, tous les tests OK. Puis playtest dans Studio (règle 6 de CLAUDE.md).
- Après un `git clone` : `aftman install` puis `wally install` (les paquets ne sont pas versionnés).
- `refs/` reste en local (vidéo de 1,9 Go, captures d'un autre jeu) : il n'est pas poussé sur le dépôt public.
