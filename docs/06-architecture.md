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
├─ Config/            Zones, Animals, Blades, Dummies, Launch, Rolls, Plot, World (mesures du hub et du couloir), Biomes (couleurs, éclairage), Theme (couleurs, polices et mesures de l'UI), Sounds (emplacements nommés, ID vides jusqu'à l'étape 11), Provisional (modèles en blocs des mannequins, animaux et lame, remplacés à l'étape 9 bis), Products, Tutorial, Weather
├─ Shared/            NumberFormat, RollMath (chance, tirages pondérés), LaneMath (Range → position, dernier biome débloqué et son plafond, durée du vol), GaugeMath (position et valeur du curseur de la jauge selon le temps écoulé, partagé client/serveur), WorldLayout (positions des plots, zones, terrasses), PlotMath (revenu, revente, meilleur placement), TrainingMath (série, gain d'un coup, délai des bulles, prochain biome), Blocks (assemble un modèle provisoire en blocs), ProvisionalAnimal (animal provisoire en blocs : taille selon le rang, couleur selon la rareté ou la mutation), Rig (articulations du bras d'épée, Motor6D ou AnimationConstraint), BiomeLighting, Strings (En, Fr), Signal, Types, Net (noms des Remotes)
├─ Remotes/           (créés par Main.server au démarrage via Shared/Net, avant les services)
├─ Assets/
│  ├─ Animals/        un Model par espèce (MeshParts + rig Motor6D + AnimationController)
│  ├─ Blades/         modèles des lames
│  ├─ Eggs/           un gabarit d'œuf voxel, recoloré par espèce au runtime
│  ├─ AttackSets/     Light, Katana, Heavy, Scythe, Dual : animations (au sol, aériennes, lame lancée, entraînement)
│  ├─ Dummies/        un Model par mannequin (même taille, débris propres)
│  └─ VFX/            Attachments/ParticleEmitters prêts à :Emit()
└─ UI/                templates (Button, Panel, Card…) si besoin

ServerScriptService
├─ Main.server        crée les Remotes, puis Init de tous les services, puis Start (DataService en premier)
├─ ServerPackages/    paquets Wally serveur (ProfileStore)
├─ Tests/             RollTest, WorldTest, EconomyTest, LaunchTest (modules purs) + RunTests (lancé en Studio si l'attribut RunInStudio est coché)
└─ Services/
   ├─ DataService        ProfileStore, get/set, signaux de changement
   ├─ PlotService        attribution des plots, apparition devant son portillon, slots, placement, revente, revenu chaque seconde ; AnimalModel (animal provisoire posé)
   ├─ TrainingService    session au mannequin, coups automatiques (1 / 0,45 s, boucle serveur), série, bulle x2, amélioration du mannequin ; DummyModel (mannequin provisoire)
   ├─ LaunchService      jauge (calculée côté serveur), mode Lancer/Sniper, distance/zone, rebond, animaux d'arrivée, chrono 7 s ; signal `ThrowResolved(player, outcome)` et `DrawSpecies(zoneIndex, progress)` pour CaptureService (étape 6)
   ├─ CaptureService     dés, tirage espèce/mutation/taille, palier d'attaque, remise de l'animal, Lucky Slash
   ├─ ShopService        remote Purchase : chaque service enregistre son type d'achat (RegisterKind) ; lames, slots, ventes
   ├─ DebugService       commandes de chat /addanimal, /cash et /range (Studio ou créateur du jeu seulement)
   ├─ MonetizationService ProcessReceipt, game passes, cadeaux (après V0)
   ├─ IndexService       index, trails
   ├─ WeatherService     événements (après V0)
   └─ TutorialService    étapes, validation côté serveur

ServerStorage
└─ Builders/WorldBuilder  construit le greybox du hub et du couloir en mode édition, à partir de Config/World

StarterPlayer/StarterPlayerScripts
├─ Main.client        choisit la langue (Strings), puis Init/Start des contrôleurs
└─ Controllers/
   ├─ DataController      copie locale des données (GetPlayerData + DataChanged)
   ├─ UIController        monte les écrans, popups (à venir)
   ├─ HudController       compteurs Range et argent en bas à gauche, toasts (remote Notify)
   ├─ PromptController    dessine les ProximityPrompt (Style Custom) aux couleurs du jeu
   ├─ PlotController      panneau du propriétaire, étiquettes des animaux posés, respiration, « +$X »
   ├─ LaunchController    plateforme : détecte la bande, sélecteur de mode, bouton LANCER, jauge 0–25, fige le perso pendant la jauge et le lancer ; sous-modules GaugeHud (UI), Marker (marqueur « RANGE MAX »)
   ├─ ThrowController     mode Lancer : geste, vol de la lame, caméra qui la suit, bandeaux de biome, REBOND, animal révélé à l'impact ; sous-modules ThrowHud (bandeau, traits de vitesse, bouton REBOND), ThrowPose (geste provisoire), Projectile (lame en vol), Fx (éclats, pop)
   ├─ AmbientController   animaux d'ambiance du couloir (provisoires, locaux, rangs bas), qui errent près de la caméra
   ├─ SniperController    mode Sniper : vol, ralenti, 1re personne, visée + aimant, chrono 7 s
   ├─ CinematicController séquenceur : dés, attaque par palier, éclatement, mutation, œuf, révélation, PASSER
   ├─ TrainingController  mise en garde, caméra 3/4, joue les coups annoncés par le serveur (set de la lame, variante entraînement), réaction du mannequin, VFX traînée/arc, « +X », série, bulle x2, QUITTER ; sous-modules Swing (3 coups provisoires), Blade (lame provisoire en main), Effects (pli du mannequin, débris), Signs (panneau d'amélioration), TrainingHud
   ├─ LightingController  presets par biome et météo (volumes « Bounds » tagués)
   ├─ WorldTextController traduit les panneaux du décor (attribut TextKey)
   ├─ CameraShake
   └─ SoundController     banque de sons, volumes, musique
└─ UI/UIKit              composants de l'UI (doc 04) : Button, ProgressBar, Toast, FloatingText, WorldFloatingText, mise à l'échelle selon l'écran

StarterGui
└─ (vide : l'UI est construite par code via UIKit, ou clonée depuis ReplicatedStorage/UI)

Workspace
├─ Hub/               Ground, Cliffs, Plots/Plot_i (Fence, Slots/Slot_k, DummySpot, DummySign, SlotSign ; au runtime : Animals/ et Dummy), LaunchStrip, Center (BladeShop, SellStand, FreeChest), Boards, Spawn, Bounds
├─ Lane/              couloir découpé en dossiers par zone (Zone_01_Meadow, …), chacun avec un Part « Bounds »
│                     (Hub et Lane sont construits par ServerStorage/Builders/WorldBuilder, jamais à la main)
└─ (aucun animal de capture côté serveur : le client les crée à partir des listes du serveur, voir §4)
```

## 3. Remotes (noms et sens)

| Remote | Type | Sens | Payload |
|---|---|---|---|
| `StartTraining` / `StopTraining` | RemoteFunction | C → S | — → le serveur vérifie que le joueur est près de **son** mannequin, le place en garde et renvoie `{ok, stand, dummy, streak}` |
| `TrainStrike` | RemoteEvent | S → C | `{gain, streak, boosted, count}` à chaque coup : le client joue le coup, le « +X » et la série. Il n'y a **pas** de remote de clic : les coups sont automatiques |
| `TrainBubble` | RemoteEvent | S → C | `{id, x, y, expiresIn}` : apparition d'une bulle x2 (`x`, `y` entre 0 et 1 sur l'écran) |
| `TrainStopped` | RemoteEvent | S → C | `reason` : le serveur a arrêté la session (`TooFar`, `Died`, `DummyChanged`) |
| `PopBubble` | RemoteFunction | C → S | `id` → le serveur vérifie qu'il a bien fait apparaître cette bulle et qu'elle n'a pas expiré ; renvoie `{ok, duration}` |
| `StartGauge` | RemoteFunction | C → S | `mode` (`"Throw"`/`"Sniper"`) → `{ok, startAt}` ou `{ok = false, reason}` (`NotOnStrip`, `ModeUnavailable`, `Busy`, `Cooldown`, `Training`…) : le serveur note l'heure de départ du curseur (`Workspace:GetServerTimeNow()` + un court délai), le client affiche le curseur sur la même horloge |
| `ReleaseGauge` | RemoteFunction | C → S | — (aucun argument n'est lu) → le serveur calcule `g` à partir de **ses** horloges (heure de réception − demi-ping plafonné − deux images), puis renvoie selon le mode (voir ci-dessous) |
| ↳ mode Lancer | | | `{ok, mode, g, exceptional, zoneId, distance, impact, windup, flightTime, rebound = {offered, window}}` ; les dés (`dice = {faces, L}`) s'ajoutent à l'étape 6 |
| ↳ mode Sniper | | | `{g, exceptional, zone, landingPos, flightTime, slowMoStart, animals = {uid, id, rank, pos}}` |
| `ResolveThrow` | RemoteFunction | C → S | `{rebound: boolean}` → refusé avant la fin du vol (`TooEarly`) ou sans lancer en cours (`NoThrow`) ; un rebond non proposé ou hors fenêtre est ignoré (le lancer se conclut sans rebond) ; retourne `{ok, rebound, zoneId, distance, impact, animal = {id, rank, oneIn}}` (+ `result` à l'étape 6). Sans appel du client, le serveur conclut seul après un délai |
| `SelectTarget` | RemoteFunction | C → S | `animalUid` ou `nil` (fin du chrono) → le serveur vérifie le chrono de 7 s (+ tolérance) ; si `nil` ou en retard, il choisit au hasard ; retourne `{dice = {faces, L}, result}` |
| ↳ `result` | | | `{uid, id, mutation, size, oneIn, oneInSteps = {…}, attackTier}` ; l'animal est déjà ajouté au profil |
| `CaptureFinished` | RemoteEvent | C → S | — (fin de cinématique ou PASSER : le serveur ramène le joueur Sniper à la base) |
| `Purchase` | RemoteFunction | C → S | `{kind, id}` → `{ok, reason?}` ; `kind = "Dummy"` : seulement le mannequin suivant |
| `PlaceAnimal` / `PickUpAnimal` / `SellAnimal` / `EquipBest` | RemoteFunction | C → S | `uid` (rien pour `EquipBest`) → `{ok, reason?}` ; `PlaceAnimal` pose sur le premier emplacement libre, `SellAnimal` renvoie aussi `price` |
| `GetPlayerData` | RemoteFunction | C → S | — → copie des données du joueur une fois chargées |
| `DataChanged` | RemoteEvent | S → C | `{key, value}` (réplication de l'état du joueur) |
| `Notify` | RemoteEvent | S → C | toasts, annonces serveur |

**État visible de tous, sans remote** : attributs + tags CollectionService (`World.Tags`). Plot : `OwnerUserId`, `OwnerName`, `Income`, `DummyLevel` ; animal posé : `Uid`, `AnimalId`, `Mutation`, `Size`, `Income`, `Slot` ; mannequin : `DummyId`, `Debris`, `Strikes` (compteur de coups, lu par les autres joueurs pour faire réagir le mannequin) ; joueur : `PlotIndex`.

Toutes les entrées client sont vérifiées : types, existence, distance, cooldowns, état. Par exemple, `SelectTarget` est refusé si le joueur n'est pas en mode concentration, et `ResolveThrow` s'il n'y a pas de lancer en cours.

**Pourquoi la jauge est calculée côté serveur** : si le client envoyait sa valeur, un tricheur enverrait toujours 22 (EXCEPTIONNEL). Le serveur connaît l'heure de départ et la fonction du curseur, donc il recalcule la position. Le client affiche la même fonction pour que ce soit juste à l'écran.

## 4. Animaux de capture

- **Mode Sniper** : le serveur tire 7 animaux autour du point d'arrivée (rayon 15–45 studs, pas dans les murs : raycast vers le bas). Il garde la vérité (uid → espèce, rang, position) et envoie la liste dans `ReleaseGauge`.
- **Mode Lancer** : le serveur tire une seule espèce à l'impact, dans `ResolveThrow`.
- Les animaux sont créés côté **client** à partir de ces listes, pour que chaque joueur ne voie que les siens. C'est plus simple et évite la réplication.
- Ils errent avec un petit script client (marche aléatoire, `Humanoid:MoveTo` ou tween sur CFrame + anim `Walk`).
- **Ralenti** : Roblox n'a pas d'échelle de temps globale. Pendant le mode concentration, le client ralentit lui-même ce qu'il anime :
  - vol du joueur ;
  - animations des animaux, avec `AdjustSpeed` ;
  - particules, avec `TimeScale` ;
  - tweens de déplacement.
  Le serveur ne fait que compter les 7 s.
- **Animaux d'ambiance du couloir** (mode Lancer) : purement décoratifs et créés par le client, environ 4 par zone visible, sans lien avec le tirage.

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
- **Pas de Rojo** : Claude recopie le dépôt dans Studio après chaque modification, avec `tools/studio_push.py` et `tools/push-to-studio.lua` (procédure dans CLAUDE.md, « Envoi du code vers Studio »). `default.project.json` garde la correspondance des dossiers :

  | Dossier | Dans Studio |
  |---|---|
  | `src/ReplicatedStorage/Config`, `Shared` | `ReplicatedStorage.Config`, `ReplicatedStorage.Shared` |
  | `src/ServerScriptService/` | `Main`, `Services`, `Tests` dans ServerScriptService |
  | `ServerPackages/` (Wally) | `ServerScriptService.ServerPackages` |
  | `src/StarterPlayer/StarterPlayerScripts/` | `Main`, `Controllers` |

  Fichiers en `.luau` ; `X.server.luau` = Script, `X.client.luau` = LocalScript, sinon ModuleScript ; un dossier avec `init.luau` = ModuleScript avec enfants.
- **Outils** (versions fixées dans `aftman.toml`) : Wally (paquets), Lune (tests hors Studio), Selene (lint), StyLua (format), Rojo 7.7 seulement pour `rojo build` / `rojo sourcemap` (vérification, autocomplétion de Luau LSP), jamais pour synchroniser.
- Les décors en greybox sont construits par du code du dépôt (`src/ServerStorage/Builders`), lancé en mode édition ; le résultat est enregistré dans la place.
- **Avant chaque commit** :
  ```
  stylua src tests
  selene src tests
  lune run tests/run-tests
  ```
  zéro erreur, zéro warning, tous les tests OK. Puis playtest dans Studio (règle 6 de CLAUDE.md).
- Après un `git clone` : `aftman install` puis `wally install` (les paquets ne sont pas versionnés).
- `refs/` reste en local (vidéo de 1,9 Go, captures d'un autre jeu) : il n'est pas poussé sur le dépôt public.
