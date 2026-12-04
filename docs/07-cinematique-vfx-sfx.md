# 07 — Cinématique Slash, VFX et SFX

Règle d'or tirée de l'analyse de Snipe : **la séquence peut durer 10 à 25 s si un nouvel événement visuel ou sonore arrive au moins toutes les 1,5 s.** Chaque ligne ci-dessous en est un. Plus la prise est rare, plus la séquence est longue (palier d'attaque, révélation de mutation, crans de taille) : la longueur elle-même annonce la rareté.

> Révision du 3 déc. 2026 : modes Lancer et Sniper, attaque en 4 paliers, révélation de la mutation sur l'animal, œuf aux couleurs de l'espèce, bouton PASSER. Plus de spam-clic. Timeline de capture rare mesurée sur Snipe : `09-verification-references.md` §2.

## 1. Séquences (timelines)

Temps en secondes. « C » = caméra, « V » = VFX, « S » = son, « U » = UI.

### A. Plateforme et jauge (commun)
| t | Événement |
|---|---|
| — | Sur la plateforme : **U** sélecteur `LANCER` / `SNIPER`, marqueur « RANGE MAX » dans le couloir. **C** derrière le joueur. |
| 0,0 | **U** jauge 0–25 qui glisse du bas (0,2 s). Curseur en aller-retour, qui accélère dans la zone 20–25 (dorée, étroite). **S** tic léger quand il passe 20. |
| clic | Arrêt du curseur. **S** `gauge_stop`. Si g > 20 : **U** « EXCEPTIONNEL ! » (LuckiestGuy, doré, pop) + **V** `PerfectBurst` + **S** `perfect_ding`. Sinon, la valeur s'affiche (« 17 / 20 »). |

### B1. Mode LANCER (≈ 4 à 6 s avant l'impact)
| t | Événement |
|---|---|
| 0,0–1,9 | **Rouleaux de chance** (voir C1) pendant que le joueur prend son élan. Ici il n'y a ni bandes cinéma ni PASSER : ils arrivent à l'impact, avec l'attaque. |
| 1,6 | Animation de lancer (set de la lame, 0,3 s). **S** `throw_whoosh`. **V** traînée de la couleur de la lame. |
| 1,9–4,0 | **C** caméra qui suit la lame en tournoiement au-dessus du couloir, légèrement derrière (durée selon la distance). **V** lignes de vitesse. **S** `blade_spin_loop`. À chaque frontière de biome : **U** bandeau du biome + **S** `biome_chime`. |
| fin de course | **REBOND** (si proposé, 25 %) : la lame heurte un rocher, **C** ralenti 25 %, **U** gros bouton « REBOND ! » qui pulse 1,0 s + anneau de chrono. **S** `rebound_prompt`. Pressé → **S** `rebound_hit` + étincelles, la lame repart 0,6 s plus loin. Pas pressé → elle retombe. |
| impact | La lame plonge sur l'animal (espèce tirée par le serveur, créé à cet endroit). → **C1 Attaque**. |

### B2. Mode SNIPER (≈ 3 s de vol + 7 s de ralenti max)
| t | Événement |
|---|---|
| 0,0–0,3 | Joueur accroupi puis décollage (`Jump_Launch`). **V** anneau de poussière + cubes. **C** FOV 70 → 85. **S** `jump_charge_release`. |
| 0,3–1,5 | Montée en cloche. **C** derrière/au-dessus, léger roulis. **V** `SpeedLines`, `JumpTrail`. **S** `wind_loop` qui monte. Bandeaux de biome. Vrille `Jump_Flip`. |
| 1,5 (sommet) | **Mode concentration** : **C** transition fluide en 1ʳᵉ personne (0,4 s, Sine InOut). Ralenti du monde (20 %). **V** vignette sombre, désaturation sauf les animaux, **C** léger flou des bords. **S** le son se feutre (EqualizerEffect), `heartbeat_loop`. **U** « CHOISIS TA PROIE ! » + anneau de chrono 7 s autour du réticule + `RarityTag` au-dessus des 7 animaux. |
| survol | **V** Highlight blanc (FillTransparency 0,8, OutlineTransparency 0) + **U** nom + « 1 sur N ». **S** `hover_tick`. Mobile : le viseur se colle à l'animal le plus proche du doigt (aimant 80 px) ; relâcher verrouille. |
| clic (ou fin des 7 s) | **V** marque rouge qui se resserre sur l'animal (0,25 s). **S** `target_lock` (lame qui sort du fourreau). Fin du chrono : même chose sur un animal au hasard, avec **U** « AU HASARD ! ». → **C1 Attaque**. |

**V0 (étape 5)** : la caméra reste fixe pendant le ralenti et la visée se fait à l'écran. La désaturation est un `ColorCorrectionEffect` global : les animaux ressortent par leur étiquette et leur Highlight, toujours au premier plan. Le flou des bords, l'`EqualizerEffect` et les boucles `wind_loop` / `heartbeat_loop` viennent à l'étape 11 ; `JumpTrail` et les animations `Jump_Launch` / `Jump_Flip` à l'étape 10 (la vrille est une rotation du perso en attendant). Après le verrouillage, le joueur fond sur l'animal, qui est seulement présenté (nom, rareté, cote) : les rouleaux et l'attaque sont arrivés à l'étape 6 (C1).

### C1. Rouleaux de chance et attaque (commun ; durée selon le palier)
| t | Événement |
|---|---|
| 0,00 | **U** bandes cinéma (0,25 s). **V** **coup de pinceau** (trait d'encre noir et orange qui balaie l'écran en 0,35 s). **U** « 🍀 CHANCE x1 🍀 » (vert, LuckiestGuy 80). **S** `brush_swipe`. |
| 0,30–1,60 | **Rouleaux** (décision du 4 déc. : les dés sont montrés comme des rouleaux de machine à sous) : un boîtier sombre avec un rouleau par dé, de la couleur du dé, qui fait défiler ses faces (1 à 6 pour un dé normal, 2 à 6 pour un dé or…). Tous tournent ensemble, puis s'arrêtent de gauche à droite (le premier après 0,6 s, puis un toutes les 0,15 s, resserré s'il y en a beaucoup) avec un rebond et **S** `dice_land` ; **un multiplicateur apparaît au-dessus de chaque rouleau** (« x5 ») et le titre « CHANCE x… » monte à chaque arrêt. Si EXCEPTIONNEL : un jeton « x2 » doré se pose à droite. Plus la lame est haute, plus il y a de rouleaux (1 à 8) et plus leurs chiffres sont hauts. |
| 1,60 | **Total** en très grand au centre (« x150 »), doré si ≥ 10, arc-en-ciel si ≥ 100 (+ **S** `luck_big`), puis il remonte en haut de l'écran et y reste. |
| 1,90 | **Attaque** selon le palier calculé par le serveur (`02` §8) : |
| palier 1 (~1,0 s) | Un coup du set. **V** `SlashArc` couleur de la lame. **S** `slash_1`. |
| palier 2 (~2,0 s) | 3 coups enchaînés (alternance gauche/droite/haut), **C** micro-secousses, arrêt sur image 0,3 s au dernier. **S** `slash_1..3` puis `slash_heavy`. |
| palier 3 (~3,2 s) | **U** nom de la technique en grand (« CERCLE DE FEU ! », LuckiestGuy, couleurs de la lame). **V** effet signature de la lame (§3 bis). **C** caméra qui tourne autour de l'action. **S** son signature. |
| palier 4 (~4,5 s) | Ralenti extrême, **V** l'écran se fend en deux (trait d'encre), fond de rayons à la couleur de la lame, technique signature en version longue. **S** silence 0,3 s puis impact énorme + chœur. |
| fin de l'attaque | **Coup final** : **C** arrêt sur image 0,4 s, FOV −10. **V** grande entaille d'encre en diagonale à travers tout l'écran, l'animal devient blanc 0,1 s et **éclate en voxels** (40–60 cubes de ses couleurs, physique, disparaissent en 1 s). **S** `slash_finisher` puis `voxel_shatter`. |

En mode Lancer, c'est la lame seule qui exécute le palier (tournoiements, images rémanentes du joueur aux paliers 3–4). En mode Sniper, c'est le joueur en plein vol, qui atterrit à l'endroit de l'animal.

**V0 (étape 6)** : tous les chiffres sont dans `Config/Cinematic`. Les rouleaux n'ont rien d'un casino (pas de mise, pas de symboles, pas de levier) : ce sont les dés de la lame, montrés autrement. Les paliers sont provisoires : coups du set Light sans animation ni son (emplacements vides dans `Config/Sounds` jusqu'à l'étape 11), couleurs et nom de technique de la lame équipée, caméra qui fait un tour complet aux paliers 3 et 4. Après l'éclatement vient la suite commune C2 (étape 7). PASSER saute à la révélation. Durée de l'attaque seule, de l'impact à l'éclatement : 1,8 s au palier 1, 5,6 s au palier 4.

### C2. Mutation, œuf, révélation (commun)
| t (après l'éclatement) | Événement |
|---|---|
| +0,3 | **Révélation de la mutation** (si mutation ≠ aucune) : la silhouette de l'animal réapparaît, **teintée** de la mutation (Argent, Or, Rubis, Arc-en-ciel animé). **U** « OR ! » / « RUBIS ! » en grand au dégradé de la mutation + première cote « [1 sur N] ». **V** particules de la mutation. **S** `mutation_reveal`. (+1,2 s) |
| +0,3 ou +1,5 | **Œuf** : il **sort de la silhouette** (ou du point d'éclatement s'il n'y a pas de mutation) avec un rebond (squash & stretch) et se pose à côté. **Couleurs de l'espèce** (gabarit recoloré + accessoire pour Épique+). **U** cote au-dessus, taille en dessous. **V** `LightRays` qui tournent. **S** `egg_pop`. |
| +1 cran | **Montée de taille**, un cran à la fois jusqu'à la taille finale (0,8 s par cran) : l'œuf tremble, **U** un gros « BIG! » / « LARGE! » / « HUGE! » saute sur le côté de l'écran, le libellé sous l'œuf change de couleur, la cote monte (`oneInSteps` envoyés par le serveur). **S** `rank_up` (pitch qui monte à chaque cran). |
| puis | 3 tremblements de plus en plus forts (0,5 s chacun). **V** fissures lumineuses, bande dorée qui se dessine pour Légendaire+, éclats couleur de la rareté. **S** `egg_shake_1/2/3`. |
| puis | **Éclatement** : fissure verticale, flash de la couleur de la mutation (blanc sans mutation) (0,25 s). **S** `hatch_burst`. **V** confettis aux couleurs de la mutation. |
| +0,3 | **Révélation** : l'animal apparaît (`Spawn`), face caméra, rayons + confettis + particules de la mutation. **U** nom (lettre par lettre, 0,03 s par lettre), rareté, « +$X/s », taille. **S** `reveal_<rareté>` (plus la rareté est haute, plus le jingle est long ; Mythique+ = jingle 2 s + chœur). **C** léger travelling avant. |
| +0,7 | **U** « CLIQUE POUR CONTINUER » (clignote). |

**PASSER** : un bouton discret « PASSER » est visible dans la bande noire du bas dès le début de C1, sauf pendant le tutoriel. Il saute directement à la révélation. Sans clic pendant 6 s sur la révélation, la séquence continue toute seule.

Durées obtenues :
- prise commune sans mutation : environ 10 s après la jauge en Lancer ;
- grosse prise (palier 4, mutation, 4 crans de taille) : environ 25 s, comme chez Snipe.

### D. Retour
- **Lancer** : la caméra revient au joueur sur la plateforme (0,4 s). L'animal apparaît à côté de lui et le suit.
- **Sniper** : fondu au noir 0,3 s → téléportation au plot → fondu entrant 0,3 s.
- L'animal capturé flotte au-dessus de la tête du joueur (ou le suit en trottant) jusqu'au plot.
- **U** toast en haut : trèfle + « TU AS CAPTURÉ » + « POUSSIN OR LARGE » (couleur mutation) + « 1 sur 214 ».
  - Cote ≥ 1 000 : « QUELLE CHANCE ! ».
  - Cote ≥ 10 000 : annonce à tout le serveur.
- Si le plot a un emplacement libre : le cercle de l'emplacement pulse.

Il n'y a plus de séquence d'échec : chaque lancer et chaque saut donnent un animal.

**V0 (étape 7)** : tous les moments de C2 sont calculés par `Cinematic.outcome(mutation, crans)` et les mesures sont dans `Config/Cinematic` (`Mutation`, `Egg`, `Reveal`, `MaxQuiet`). Provisoire jusqu'aux étapes 9 à 11 : l'œuf est en blocs à la **couleur de la rareté** de l'espèce (pas encore ses couleurs propres ni d'accessoire), sans squash & stretch (il saute et rebondit une fois) ; rayons, confettis et fissures sont des formes simples ; aucun son (emplacements vides). L'Arc-en-ciel est animé en faisant glisser les teintes d'un bloc au suivant. La cote affichée sur l'œuf part de celle de l'espèce (ou de la mutation) et défile à chaque cran. « CLIQUE POUR CONTINUER » accepte le clic, le toucher, Entrée, Espace et le bouton A ; sans réponse, la suite part 6 s après le début de la révélation. Retour : l'animal apparaît à côté du joueur une fois la caméra revenue (Lancer) ou le fondu rouvert (Sniper), puis le suit en trottant ; il est posé par le serveur dès que le joueur entre dans son plot, sur l'emplacement libre **le plus proche de lui** (celui qui pulse), ou reste dans le sac si le plot est plein (toast). Le trèfle du toast est un emoji en attendant l'icône de l'étape 8. L'annonce des cotes ≥ 10 000 est un toast doré chez les autres joueurs du serveur.

## 2. Implémentation (côté client, pilotée par un `CinematicController`)

- La séquence est une **liste d'étapes** (table Lua) jouée par un petit séquenceur : `{ t = 0.6, run = function() ... end }`. Les étapes facultatives (rebond, mutation, crans de taille, palier) s'insèrent selon le résultat. C'est facile à régler sans réécrire le code.
- Caméra : `Camera.CameraType = Scriptable` pendant les séquences, CFrames calculées à partir des positions joueur, lame et animal, tweens `TweenService`. Rendre la caméra au joueur à la fin, quoi qu'il arrive (même en cas d'erreur → `pcall`).
- Secousses : module `CameraShake` (bruit de Perlin, amplitude + durée).
- Ralenti : voir `06` §4 (pas d'échelle de temps globale dans Roblox).
- Le serveur décide de tout ce qui compte : valeur de la jauge, rebond, espèce, mutation, taille, cote, palier, gain. Le client ne fait que jouer le spectacle à partir du résultat, qu'il reçoit **au début** de C1. L'animal est déjà donné côté serveur à ce moment-là.
- Tous les VFX réutilisables sont dans `ReplicatedStorage/Assets/VFX` (Attachments + ParticleEmitters préconfigurés, `:Emit(n)`).

## 3. Liste des VFX à produire

| Nom | Type | Notes |
|---|---|---|
| `DustRing` | ParticleEmitter + anneau (MeshPart plat) | Décollage, atterrissage, couleurs du biome |
| `VoxelBurst` | Cubes physiques (pool de 60 Parts) | Atterrissage, éclatement d'un animal |
| `SpeedLines` | ImageLabel plein écran, 4 frames | Vol, lame lancée |
| `JumpTrail` | Trail sur le joueur | Blanc → transparent |
| `FocusVignette` | ImageLabel plein écran + ColorCorrection | Mode concentration (Sniper) |
| `LockMark` | BillboardGui (cercle rouge qui se resserre) | Verrouillage de la cible |
| `ReboundSpark` | Étincelles + onde | Rebond de la lame |
| `BrushSwipe` | Spritesheet 2D 6 frames (texture Ropilot `generate_vfx_texture`) | Transitions, coup final |
| `SlashArc` | Texture d'arc d'encre + Beam ou BillboardGui | 3 orientations, teinté par la lame |
| `HitSparks` | ParticleEmitter (étoiles 4 branches) | Chaque coup |
| `ScreenSplit` | 2 ImageLabels qui s'écartent + trait d'encre | Palier 4 |
| `LightRays` | ImageLabel rotatif (rayons) + BillboardGui | Œuf, révélation |
| `EggCracks` | 3 textures de fissures + bande dorée | Tremblements |
| `MutationTint` | Recoloration de la silhouette + particules | Révélation de mutation |
| `Confetti` | ParticleEmitter (carrés colorés, rotation) | Révélation, couleurs de la mutation |
| `MutationGold/Ruby/Rainbow/Silver` | Particules + PointLight | Permanents sur l'animal |
| `PerfectBurst` | Étoiles dorées | Jauge EXCEPTIONNELLE |
| `CoinPop` | « +$X » + pièces | Revenu du plot (toutes les 5 s) |
| `TrainPop` | « +X » qui sort du mannequin et monte | Entraînement |
| `DummyHit` | Débris propres au mannequin (paille, copeaux, éclats…) + flexion du modèle 0,3 s | Chaque coup sur le mannequin |
| `TrainBubble` | Bulle violette « x2 » cliquable | Boost d'entraînement |

Toutes les textures 2D générées via Ropilot doivent suivre la palette (`03-art-bible.md`) et un style **trait d'encre épais, bords nets, sans dégradé réaliste**.

## 3 bis. VFX par lame

Chaque lame a 5 couches d'effets. Plus elle est haute dans la progression, plus les couches sont riches. La secousse caméra et l'arrêt sur image augmentent aussi avec le palier de la lame (×1 → ×2,5), pour que le joueur **sente** la puissance de sa nouvelle lame dès la première capture.

| Couche | Quand | Rôle |
|---|---|---|
| Aura | En main, tout le temps (hub, plot, plateforme) | Montrer sa lame aux autres joueurs (statut social) |
| Traînée | Pendant chaque coup (capture **et** entraînement au mannequin) et pendant le vol de la lame lancée | Trail sur 2 Attachments le long de la lame |
| Arc de slash | À chaque coup de l'attaque, et à chaque coup sur le mannequin (version courte, 60 % de taille) | Texture d'arc teintée + forme propre à l'élément |
| Impact | Sur l'animal touché | Particules de l'élément |
| Technique signature | Paliers 3 et 4 (jamais à l'entraînement) | Effet unique de la lame (remplace la grande entaille générique), version longue au palier 4 |

| # | Lame | Couleurs | Aura | Arc de slash / impact | Technique signature | Sons |
|---|---|---|---|---|---|---|
| 1 | Couteau de poche | Acier `#C9CED6` | Aucune | Arc blanc fin / petites étincelles | Entaille blanche simple | `slash_light` |
| 2 | Couteau du chasseur | Acier + cuir `#8A5A3C` | Aucune | Arc blanc plus large / étincelles | Double entaille en X | `slash_light` |
| 3 | Machette de brousse | Acier + vert `#3FA34D` | Aucune | Arc blanc / feuilles coupées qui volent | Trois entailles + pluie de feuilles | `slash_light` + froissement |
| 4 | Bokken du dojo | Bois `#C98A4B` | Aucune | Arc brun épais / éclats de bois + étoiles d'impact BD | Coup de massue : onde de choc au sol | `thwack` (bois) |
| 5 | Wakizashi d'argent | Argent `#E8EEF5` + bleu `#2E9BFF` | Reflet qui passe sur la lame toutes les 3 s | Arc fin très net + flash métallique / étincelles bleues | Dégainage éclair : l'écran se fige, une ligne fine, puis l'animal se coupe | `slash_metal`, `sheathe` |
| 6 | Croc de Braise | Rouge `#FF3B1F`, orange `#FF6A2B`, jaune `#FFD23F` | Braises qui montent de la lame | Arc de flammes + traînée de feu / brûlure noire + braises | **Cercle de feu** qui se referme sur l'animal puis explose | `slash_fire`, crépitement |
| 7 | Lame des Marées | Bleu `#2E9BFF`, blanc écume `#FFF8EC` | Gouttes qui tombent de la pointe | Arc en **vague d'estampe** (courbe + écume en boucles) / éclaboussures | Grande vague qui déferle à travers l'écran | `slash_water`, ressac |
| 8 | Couperet du Titan | Acier sombre `#4A4E60` + rouge `#C8142A` | Lame posée sur l'épaule, fumée lourde au sol | Croissant d'onde de choc énorme / roches qui sautent, secousse forte | **Coup vertical** : le sol se fend, éclats en hauteur | `slash_heavy`, impact grave |
| 9 | Rail du Tonnerre | Jaune `#FFE14D`, cyan `#5BE8FF` | Petits arcs électriques qui sautent sur la lame | Arc en zigzag + éclairs / éclair qui tombe du ciel sur l'animal | **Ruée éclair** : le joueur traverse l'écran en un trait de lumière, l'éclair tombe après | `slash_electric`, tonnerre |
| 10 | Faux Spectrale | Violet `#A24BFF`, vert spectral `#7CFFB2` | Feux follets qui tournent autour | Arc circulaire large / âmes qui s'échappent | **Moisson** : rotation de 360°, des spectres traversent l'animal | `slash_scythe`, chuchotements |
| 11 | Jumelles Givre-Braise | Cyan `#9FD3F5` + orange `#FF6A2B` | Givre sur une lame, braises sur l'autre | Arcs alternés bleu / orange, cristaux de glace puis flammes | **Croix élémentaire** : un X mi-glace mi-feu qui explose en vapeur | `slash_ice` + `slash_fire` alternés |
| 12 | Lame Prisme | Blanc + spectre arc-en-ciel | Lame cristalline lumineuse, reflets arc-en-ciel | Arc de lumière décomposé en couleurs / éclats de cristal hexagonaux | **Réfraction** : 7 faisceaux colorés convergent sur l'animal | `slash_energy`, carillon cristallin |
| 13 | Déchireuse du Néant | Noir `#0B0E1A` + violet `#5B2BFF` | Fissures violettes qui pulsent sur la lame noire | Les arcs laissent des **déchirures dans l'espace** qui se referment / particules qui sont aspirées | **Brèche** : l'écran se fend, tout devient négatif 0,3 s, l'animal est aspiré puis recraché en voxels | `slash_void`, basse inversée |
| 14 | Forgée-des-Étoiles | Bleu nuit `#1F2A6B` + or `#FFD23F` | Constellations qui scintillent sur la lame | Arc étoilé + poussière d'étoiles / étoiles qui éclatent | **Pluie de météores** sur l'animal | `slash_cosmic`, chœur |
| 15 | Croc du Wyrm Ancien | Or `#FFC21A` + émeraude `#3DDC84` | Silhouette de dragon en lumière qui s'enroule autour du joueur | Arcs en forme d'écailles / explosions dorées | **Souffle du dragon** : un dragon de lumière traverse l'écran et emporte l'animal | `slash_dragon`, rugissement |

**Production** :
- les textures 2D (arcs, éclairs, vagues, fissures) se font via Ropilot `generate_vfx_texture`, en style trait d'encre épais et dans les couleurs ci-dessus ;
- les particules et les Beams sont assemblés dans `ReplicatedStorage/Assets/VFX/Blades/<Id>/` (dossiers `Aura`, `Trail`, `Arc`, `Impact`, `Signature`) ;
- le `CinematicController` lit la lame équipée et le palier, puis joue les couches correspondantes. Il ne doit jamais y avoir de VFX codé en dur pour une lame précise.

**Moment « nouvelle lame »** : à l'achat, petite cinématique de 3 s dans le hub. La lame tourne devant la caméra sur fond de rayons de sa couleur, avec son nom en grand et son son signature. C'est un moment fort de la progression, il doit être fêté.

## 4. Liste des SFX à trouver

Source principale : **Creator Store de Roblox, onglet Audio** (gratuit et déjà autorisé). Compléments : Freesound.org (licence CC0 uniquement), jsfxr pour les sons d'UI.

| Catégorie | Sons |
|---|---|
| UI | `ui_click`, `ui_hover`, `ui_open`, `ui_close`, `purchase_success` (caisse + pièces), `error_buzz`, `unlock_popup`, `toast` |
| Plateforme | `gauge_stop`, `perfect_ding`, `mode_switch` |
| Lancer | `throw_whoosh`, `blade_spin_loop`, `rebound_prompt`, `rebound_hit` |
| Sniper | `jump_charge_release`, `wind_loop`, `heartbeat_loop`, `hover_tick`, `target_lock`, `land_impact` |
| Commun | `biome_chime`, `brush_swipe`, `dice_roll`, `dice_land`, `luck_big`, `slash_1` à `slash_3`, `slash_heavy`, `slash_finisher`, `voxel_shatter`, sons signature des lames |
| Œuf | `mutation_reveal`, `egg_pop`, `rank_up`, `egg_shake_1/2/3`, `hatch_burst`, `reveal_common` … `reveal_mythic` |
| Base | `coin_tick` (très discret), son de coup de la lame (colonne « Sons » du §3 bis) + `dummy_hit_<matière>` (paille, bois, bambou, pierre, métal, cristal, bronze, magma), `train_bubble`, `dummy_upgrade`, `place_animal`, `sell` |
| Animaux | 1 cri court par espèce (ou 4 cris génériques pitchés : petit / moyen / grand / géant) |
| Musique | 1 boucle hub joyeuse, 1 boucle par biome (ou 1 commune), 1 stinger de victoire |

Volumes de départ : UI 0,4 · capture 0,6 · révélation 0,7 · musique 0,25 (baissée à 0,1 pendant la cinématique).
