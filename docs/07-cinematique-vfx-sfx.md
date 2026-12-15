# 07 — Cinématique Slash, VFX et SFX

Règle d'or tirée de l'analyse de Snipe : **la séquence peut durer 10 à 25 s si un nouvel événement visuel ou sonore arrive au moins toutes les 1,5 s.** Chaque ligne ci-dessous en est un. Plus la prise est rare, plus la séquence est longue (palier d'attaque, révélation de mutation, crans de taille) : la longueur elle-même annonce la rareté.

> Révision du 3 déc. 2026 : modes Lancer et Sniper, attaque en 4 paliers, révélation de la mutation sur l'animal, œuf aux couleurs de l'espèce, bouton PASSER. Plus de spam-clic. Timeline de capture rare mesurée sur Snipe : `09-verification-references.md` §2.

## 1. Séquences (timelines)

Temps en secondes. « C » = caméra, « V » = VFX, « S » = son, « U » = UI.

### A. Plateforme et jauge (commun)
| t | Événement |
|---|---|
| 0,0 | Le joueur passe la ligne : il est bloqué. **U** fondu au noir (0,14 s, noir 0,1 s). Le perso est posé au centre de la bande, face au couloir, où qu'il ait passé la ligne. |
| 0,24 | **Scène de préparation** (2,05 s, réglages `Launch.Show.Prep`). **U** bandes cinéma, compteurs cachés. **C** de face, basse, en pied ; elle avance un peu. Un appui passe la scène. |
| 0,94 | Le bras arme puis lance la lame en l'air, deux tours. **C** lève les yeux avec elle. **V** traînée de la lame. **S** `blade_throw`. |
| 1,3–1,6 | La lame retombe, **C** tourne sur le flanc du perso. |
| 1,62 | Rattrapée, pointée vers le couloir, jambes fendues. **C** petite secousse. **V** éclats blancs. **S** `blade_catch`. Pose tenue 0,5 s. |
| 2,15 | **U** fondu au noir. **C** se place derrière l'épaule droite. |
| 2,4 | **U** l'image s'ouvre : jauge 0–25, « CLIQUE POUR LANCER ! », choix `LANCER` / `SNIPER` et RETOUR glissent de la droite (0,25 s), marqueur « RANGE MAX » dans le couloir. |
| ≈ 2,8 | Le curseur part en aller-retour et accélère dans la zone 20–25 (dorée, étroite). **S** tic léger quand il passe 20. |
| clic | Arrêt du curseur. **S** `gauge_stop`. Si g > 20 : **U** « EXCEPTIONNEL ! » (LuckiestGuy, doré, pop) + **V** `PerfectBurst` + **S** `perfect_ding`. Sinon, la valeur s'affiche (« 17 »). |

### B1. Mode LANCER (≈ 4,5 à 9 s avant l'impact, selon la distance)
| t | Événement |
|---|---|
| 0,0–2,0 (3,6 avec 8 dés) | **Rouleaux de chance** (voir C1, rythme rapide ; l'élan dure au moins 1,9 s et s'allonge avec le nombre de dés, compté par le serveur) pendant que le joueur arme. Ici il n'y a ni bandes cinéma ni PASSER : ils arrivent à l'impact, avec l'attaque. |
| après les rouleaux | **Le geste** : quatre variantes selon la distance, voir le tableau plus bas. |
| le vol | **C** plans de la variante, avec la lame ou au bord de son trajet. **V** traînée unie de la couleur de la lame, traits de vitesse. **S** `throw_flight`. À chaque frontière de biome : **U** bandeau du biome + **S** `biome_chime`. |
| fin de course | **REBOND** (si proposé, 25 %) : la lame heurte un rocher, **C** ralenti 25 %, **U** gros bouton « REBOND ! » qui pulse 2,0 s + anneau de chrono. **S** `rebound_prompt`. Pressé → **S** `rebound_hit` + étincelles, la lame repart 0,6 s plus loin. Pas pressé → elle retombe. |
| impact | La lame fond sur l'animal (espèce tirée par le serveur, créé à cet endroit) et joue sa technique. → **C1 Attaque**. |

**Lancer : quatre variantes selon la distance (14 déc. 2026)**. Mêmes seuils que le décollage du Sniper, en parts des trois premiers biomes (`Launch.Lane.ShowZones`).

| Palier | Dès | Geste | Corps | Caméra du geste | Vol | Effets |
|---|---|---|---|---|---|---|
| 1 **Jet sec** (`Snap`) | 0 | 0,6 s | Un pas, le bras part | Elle passe devant lui, de côté | En cloche, 1 plan derrière la lame | Quelques éclats, une onde |
| 2 **À pleine jambe** (`Heave`) | 15 % (90 studs) | 1,05 s | Lame qui traîne au sol, jambe levée, grand pas | 2 plans au ras du sol | 3 plans : derrière, de profil, derrière | Couronne de dalles, double onde, anneau autour de la lame |
| 3 **Toupie** (`Cyclone`) | 40 % (240 studs) | 1,7 s | Enroulé sur lui-même, puis deux tours et demi | 4 plans, dont un gros plan sur la lame | 5 plans ; elle plonge et rase le canyon | Deux couronnes, arcs d'énergie, **image d'impact** de la lame (0,16 s), ondes traversées, sol soulevé derrière elle |
| 4 **Le ciel** (`Skyfall`) | 75 % (450 studs) | 2,6 s | Lame dressée, il s'enfonce, saute en vrille et la jette d'en haut | 5 plans, dont un sur les yeux | 6 plans ; elle rase le canyon en serpentant | Trois couronnes, dalles qui flottent, **colonne de lumière**, image d'impact, trois anneaux, terre et poussière arrachées |

Chiffres : `Config/LancerTiers` (geste au format de `DashTiers`, joué par DashController ; vol joué par `ThrowController/BladeFlight`) ; poses : `Config/LancerPoses`. Le serveur choisit le palier et compte le geste et le vol : la prise ne change pas. La couleur des effets est celle de la lame. La caméra reste dans le canyon, sous les arches. Entrer dans un biome fait une onde, une secousse et un coup de champ, de plus en plus forts. Arrivée : la scène de la lame (C1) commence au vol, sans le joueur ; la lame peut s'éveiller comme en Sniper. Le sol n'est soulevé que dans le couloir : sur la plateforme, la poussière passait dans la caméra et blanchissait l'écran. Les autres joueurs ne voient pas encore ce lancer.

### B2. Mode SNIPER (≈ 3 s de vol + 7 s de ralenti max)
| t | Événement |
|---|---|
| élan (0,65 à 2,1 s) | **Élan et départ** : quatre variantes selon la distance, voir le tableau « Décollage » plus bas. |
| 0,3–1,4 (plus long si c'est loin) | **Silhouette de vol** : presque à plat, bras en arrière, jambes jointes ; la vitesse monte puis retombe. **C** derrière/au-dessus, léger roulis. **V** `SpeedLines`, traînée courte, vent plus discret qui s'efface quand il ralentit. **S** `wind_loop` qui monte. Bandeaux de biome. |
| fin du vol | **Mode concentration** : image figée 0,16 s, **V** trait de lame en biais (−18°) sur fond d'encre, les deux moitiés s'ouvrent sur la 1ʳᵉ personne ; **C** le champ arrive large et se resserre. Ralenti du monde (20 %). **V** crépuscule, un projecteur et un cercle de rareté par animal, colonne de lumière dès Épique, lignes d'encre sur les bords. **S** `focus_enter`. **U** « CHOISIS TA PROIE ! » + chrono 7 s autour du réticule + `RarityTag`. 3 dernières secondes : rouge, battement, **S** `focus_beat`. |
| survol | **C** zoom de lunette (champ × 0,84) centré sur le pointeur. **V** contour de rareté, deux griffes de lame qui se referment, cercle au sol qui accélère. **U** carte : nom, « 1 sur N », revenu, « NOUVEAU ! ». **S** `hover_tick`. Mobile : le viseur se colle à l'animal le plus proche du doigt (aimant 80 px) ; relâcher verrouille. |
| clic (ou fin des 7 s) | 0,85 s. **V** image d'impact 0,14 s (deux tons à la couleur de la rareté, proie blanche, puis l'inverse), griffes qui claquent (le trait de lame en travers de l'écran est retiré, demande du 13 déc.) ; **C** fond sur la proie en 0,16 s, secousse ; les autres tombent dans l'ombre, ceux qui la cachent s'effacent. **U** son nom en grand, sans fond. **S** `target_lock`. Fin du chrono : le viseur saute 9 fois d'un animal à l'autre en ralentissant, puis même chose, avec **U** « AU HASARD ! » dans le bandeau. → **C1 Attaque**. |

**Décollage : quatre variantes selon la distance (13 déc. 2026)**. Les seuils sont des parts des trois premiers biomes (`Launch.Lane.ShowZones`) : avec 20 biomes ouverts, un débutant n'aurait sinon jamais vu que la première. Au-delà de la Jungle, c'est toujours la quatrième, et le vol dure jusqu'à 1,5 s de plus au Paradis (`FarSeconds`).

| Palier | Dès | Élan | Caméra | Corps et lame | Sol, lumière, air |
|---|---|---|---|---|---|
| 1 **Pas éclair** (`Quick`) | 0 | 0,65 s | Un seul plan serré dans son dos, sans coupe | Petit appui, lame tirée le long de la jambe | Quelques fissures et éclats, un peu de poussière |
| 2 **Grand bond** (`Heavy`) | 15 % (90 studs) | 0,9 s | Descend au ras du sol, du côté opposé à la lame | Accroupi, poing au sol, lame tendue derrière | Couronne de dalles, onde au sol et onde traversée |
| 3 **Éclair supersonique** (`Supersonic`) | 40 % (240 studs) | 1,35 s | Gros plan sur la main et la garde, puis les pieds | Dégaine bas, corps qui tremble, vol lame pointée | Cratère à deux couronnes, arcs d'énergie, **image en deux tons** à la couleur de la lame à l'impact, cône de Mach |
| 4 **Cataclysme** (`Cataclysm`) | 75 % (450 studs) | 2,1 s | Visage, puis travelling le long de la lame, puis plan large sur le cratère ; reste 0,34 s au sol après le départ | Lame levée devant le visage, puis il s'enfonce dans le sol | Cratère à trois couronnes et fond noir, éclats qui flottent, lame qui s'illumine, **colonne de lumière**, double onde de choc, aura en vol |

Chiffres propres à chaque variante : `Config/DashTiers` ; ce qui est commun (poses, matières, textures) : `Config/DashConfig`. La couleur des effets est celle de la lame équipée (`BladeAuras`) ; sans lame, ils sont blancs et la main reste vide. Le serveur choisit le palier et compte l'élan : le point d'arrivée et le résultat ne changent pas. Si le perso meurt ou disparaît pendant le saut, tout s'arrête et la caméra est rendue. Les autres joueurs voient le décollage sans les plans de caméra ni l'image noir et blanc, puis le perso disparaît au loin jusqu'à son retour au plot. La vrille en l'air a été retirée (décision de Chouaib). Textures : `tools/vfx/dash_textures.py` et `tools/vfx/dash_tier_textures.py`. Les images sont dessinées presque invisibles devant la caméra pendant l'élan : sans ça, Roblox montre des rectangles blancs le temps de les charger en grand.

**Visée refaite le 13 déc. 2026** : tout est réglé dans `Config/SniperFocus`. L'ambiance passe par `LightingController:SetMood` (lumière basse et presque neutre, pour que les animaux gardent leurs vraies couleurs) et reste pendant les rouleaux de chance ; les couleurs du biome reviennent quand le joueur plonge. Un animal petit ou loin est grossi pendant la visée, jusqu'à 1,9 fois, puis reprend sa taille. Les lumières s'allument dès le décollage, sinon Roblox les fait apparaître par morceaux. L'`EqualizerEffect` et les boucles `wind_loop` / `heartbeat_loop` viennent à l'étape 11. Après le verrouillage, le joueur fond sur l'animal, qui est seulement présenté (nom, rareté, cote) : les rouleaux et l'attaque sont arrivés à l'étape 6 (C1).

### C1. Rouleaux de chance et attaque (commun ; durée selon le palier)
| t | Événement |
|---|---|
| 0,00–0,30 | **U** bandes cinéma (0,25 s), l'écran s'assombrit. La **machine à chance** tombe du haut et s'écrase (**S** `reel_drop`). Total affiché : « x1 ». |
| 0,35 | Les rouleaux reculent puis partent ensemble, chiffres filés par la vitesse (**S** `reel_spin`). |
| 0,95, puis toutes les 0,46 s | **Un rouleau s'arrête** : il dépasse et revient, éclair blanc, lampe allumée, la machine encaisse (**S** `dice_land`). Le dernier se fait attendre 0,4 s de plus. |
| + 0,24 s après chaque arrêt | **La multiplication** : le chiffre bondit hors de sa fenêtre (« x5 », avec traînée) et percute le total, qui s'écrase, grossit et grimpe jusqu'au nouveau produit ; éclaboussure d'encre, onde, éclats, lignes de vitesse sur les bords, secousse et son plus aigu à chaque fois (**S** `luck_hit`). Un « x1 » frappe mollement. EXCEPTIONNEL : un jeton doré « x2 » claque à droite 0,5 s après le dernier rouleau et multiplie à son tour. |
| + 0,5 s | **Total** jeté au centre, en très grand, dans une image d'impact de trois dessins à sa couleur (0,165 s) ; la machine dégage par le bas (**S** `luck_total`, ou `luck_big` dès 10). Il se lit 0,85 s, puis il est tranché en deux. En Lancer, il remonte en haut de l'écran et y reste. |
| 2,9 (1 dé) à 5,2 (8 dés) | **Attaque** selon le palier calculé par le serveur (`02` §8) : |
| palier 1 (~1,0 s) | Un coup du set. **V** `SlashArc` couleur de la lame. **S** `slash_1`. |
| palier 2 (~2,0 s) | 3 coups enchaînés (alternance gauche/droite/haut), **C** micro-secousses, arrêt sur image 0,3 s au dernier. **S** `slash_1..3` puis `slash_heavy`. |
| palier 3 (~2,3 s) | Rafale de coups, sans nom de technique à l'écran (décision de Chouaib, 13 déc.). **V** effet signature de la lame (§3 bis). **C** caméra qui tourne autour de l'action. **S** son signature. |
| palier 4 (~3,9 s) | Ralenti extrême, **V** l'écran se fend en deux (trait d'encre), fond de rayons à la couleur de la lame, technique signature en version longue. **S** silence 0,3 s puis impact énorme + chœur. |
| fin de l'attaque | **Coup final** : **C** arrêt sur image 0,4 s, FOV −10. **V** grande entaille d'encre en diagonale à travers tout l'écran, l'animal devient blanc 0,1 s et **disparaît dans un nuage de fumée** (boules blanches qui gonflent, s'écartent, montent et s'effacent en 1,5 s ; décision du 12 déc. 2026). **S** `slash_finisher` puis `voxel_shatter`. |

En mode Lancer, c'est la lame seule qui joue sa scène (`Throws.Afar` : elle commence au vol, et les plans du rappel et de l'explosion se passent du joueur). En mode Sniper, c'est le joueur en plein vol, qui atterrit à l'endroit de l'animal.

**V0 (étape 6)** : tous les chiffres sont dans `Config/Cinematic`. Le rythme des rouleaux vient de `Cinematic.reels(dés, exceptionnel, rapide)`. Si le joueur a demandé moins d'animations (Roblox), il n'y a ni secousse, ni éclats, ni image d'impact plein écran. Les rouleaux n'ont rien d'un casino (pas de mise, pas de symboles, pas de levier) : ce sont les dés de la lame, montrés autrement. Les paliers sont provisoires : coups du set Light sans animation ni son (emplacements vides dans `Config/Sounds` jusqu'à l'étape 11), couleurs de la lame équipée, caméra qui fait un tour complet aux paliers 3 et 4. Après le coup final vient la suite commune C2 (étape 7). PASSER saute à la révélation. Durée de l'attaque seule, de l'impact à l'éclatement : 1,8 s au palier 1, 5 s au palier 4.

#### Le lancer en plusieurs plans (13 déc. 2026)
Remplace les paliers ci-dessus pour les lames qui ont leur scène (`02` §8). Scènes (plans, durées, effets) : `Config/ThrowScenes` ; réglages communs : `Config/Throws` ; poses du joueur : `Config/ThrowPoses`. Les rouleaux, la fumée remplacée par l'explosion, puis C2 s'enchaînent comme avant. Pendant la scène, la nuit tombe et un ciel de braise remplace le ciel du biome ; tout revient à la fin, sur PASSER ou en cas d'erreur. En qualité graphique basse, Roblox coupe les lumières posées et les `SurfaceGui` lointains : la lumière ambiante suffit donc à lire les visages, et le ciel est un `Beam`. Toujours vérifier une scène en Level03 et en Level21.

**Croc de Braise (katana, mode Sniper)** :

| Plan | Ce qu'on voit |
|---|---|
| Les yeux *(lame éveillée)* | Gros plan sur le regard, l'image se referme en une bande penchée |
| La main | La lame devant lui, elle s'embrase |
| L'élan | Vu d'en dessous : tordu en arrière, lame armée, main gauche qui vise |
| Le départ | Image figée, silhouettes blanches sur noir puis noires sur blanc |
| Le vol | La caméra est aspirée derrière la lame, traînée de feu, traits de vitesse |
| L'impact | Elle traverse l'animal : deuxième planche en silhouettes, trait orange, puis elle se plante derrière lui |
| Le cercle | Un anneau de feu se dessine autour de l'animal et se referme sur lui |
| Le rappel | Le joueur atterrit dos à l'animal, tend la main, la lame revient |
| L'explosion | Un temps de silence, puis tout explose derrière lui |
| De loin *(lame éveillée)* | La colonne de feu vue de loin, caméra un peu en hauteur |

**Les 5 autres lames en vente (mode Sniper)** : mêmes plans, plus courts pour les lames de départ. Une lame simple se joue de jour ; la nuit et son ciel viennent avec le Wakizashi, ou quand la lame s'éveille. Sans feu, l'animal part dans la fumée dessinée.

| Lame | L'élan | Le trajet | Ce qui arrive à l'animal | Durée |
|---|---|---|---|---|
| Canif | Pointe à côté de l'oreille | Droit, pointe en avant, se plante derrière lui | Un grand trait | 2,8 s |
| Couteau de chasse | Pareil | Traverse, fait demi-tour en l'air, retraverse | Deux traits en croix | 3,6 s |
| Machette | Ramenée en travers du corps | À plat, en courbe, tourne autour de lui et revient | Tempête de feuilles, trois traits | 4,2 s |
| Bokken | À deux mains derrière la tête | Cogne (du bois ne coupe pas) et rebondit très haut | Le sol éclate, il est soulevé dans les pétales | 4,4 s |
| Wakizashi d'argent | Lame tirée contre la hanche | Un éclair d'acier | Sept coupes apparaissent une à une, après son passage | 5,0 s |

**Images d'impact (14 déc.)** : plus de noir et blanc. Chaque lame a son style de dessin (15 styles : pinceau, croix, feuilles, flammes, éclair, glace, lune, vague, vide…) et sa palette de cinq couleurs, dans `Config/Impacts`. Elles claquent à trois moments : quand la lame part (0,16 s), quand elle traverse l'animal (0,36 s) et à l'explosion (0,24 s), trois changements d'image au plus à chaque fois. Les encres sont dessinées par `tools/vfx/impact_textures.py` et jouées par `ThrowScene/Impact`.

**Les 19 autres lames (mode Sniper, pas encore en vente)** : mêmes plans. Certaines ajoutent **le présage**, après l'impact : la caméra se lève vers le ciel, où la technique apparaît (lune, éclipse, galaxie, dragon). Durées pour une prise commune, hors rouleaux ; plus longues sur une grosse prise ou si la lame s'éveille.

| Lame | L'élan | Le trajet | Ce qui arrive à l'animal | Durée |
|---|---|---|---|---|
| Hachette du bûcheron | Au-dessus de la tête | Culbute, se plante derrière lui | Le sol se fend, éclats de bois | 3,8 s |
| Kunaï de l'Ombre | Pointe à côté de l'oreille | Droit, se plante derrière lui | Des doubles d'ombre surgissent de partout et le criblent, encre violette | 4,2 s |
| Kukri des Crêtes | Ramené en travers du corps | À plat, revient | Des crocs de roche sortent en cercle, feuilles d'automne | 4,3 s |
| Hache du Nord | Au-dessus de la tête | Culbute, se plante | Un cercle de pics de glace l'enferme, il gèle | 5,1 s |
| Lame des Marées | Lame devant lui | Droit, se plante derrière lui | L'eau tourne autour de lui, un geyser le soulève | 5,1 s |
| Serpe Lunaire | De côté | Tourne autour de lui et revient | Une lune géante descend du ciel | 5,6 s |
| Fendoir de Fer | Au-dessus de la tête | Monte hors de vue, retombe sur lui | Le sol s'ouvre en couronne, étincelles | 5,1 s |
| Couperet du Titan | Au-dessus de la tête | Pareil, en géant | Une faille court sous lui, hérissée de roche rouge | 5,3 s |
| Rail du Tonnerre | Contre la hanche | Six passages en zigzag, trop vite pour l'œil | La foudre tombe coup après coup | 5,2 s |
| Bipenne du Colosse | De côté | Toupie géante, revient | Une tornade de sable l'emporte | 5,3 s |
| Tranche-Volcan | Au-dessus de la tête | Se plante | La lave jaillit autour, puis sous lui | 5,3 s |
| Faux Spectrale | De côté | Tourne autour de lui | Les âmes sortent, il devient fantôme | 5,9 s |
| Jumelles Givre-Braise | Les deux bras ouverts | Les deux se croisent en lui | Cercle de feu et pics de glace ensemble | 5,5 s |
| Crocs du Vent | Les deux bras ouverts | Les deux tournent et reviennent | Un cyclone le soulève très haut | 5,5 s |
| Lame Prisme | Lame devant lui | Droit, se plante | Sept lames de couleur convergent, cristaux | 6,1 s |
| Déchireuse du Néant | Au-dessus de la tête | Se plante | Un trou noir s'ouvre, aspire tout et l'avale | 5,8 s |
| Forgée-des-Étoiles | Lame devant lui | Monte au ciel, retombe | Une galaxie tourne au-dessus, onze épées en tombent, et elle la dernière | 6,4 s |
| Hache d'Éclipse | Au-dessus de la tête | Monte couvrir le soleil, s'abat | Éclipse géante, rayons qui le clouent | 6,4 s |
| Croc du Wyrm Ancien | Au-dessus de la tête | Se plante | Un dragon d'or s'enroule autour de lui et crache le feu | 6,7 s |

**Cadrage des plans de fin** (rappel, explosion, vu de loin) : caméra à hauteur du joueur ou un peu au-dessus, presque à plat, jamais en contre-plongée. Le joueur est entier sur un côté, l'explosion est à côté de lui, pas derrière son corps, et la lumière ambiante monte (`Throws.EndLight`) pour qu'il ne soit pas une ombre. Les barres noires cachent 12 % de l'image en haut et en bas : vérifier les pieds dans le vrai jeu.

**Vu de loin** (lame éveillée, à partir de la Hache du Nord) : la technique se rejoue en géant (`Throws.Awake.Far`) : dragon, lune, trou noir, foudre, cercle de glace ; sans éruption, une colonne de lumière aux couleurs de la lame l'accompagne.

Les effets (`ThrowScene/Elements`) se combinent par données : film d'aura en géant, pics, éclairs, essaim de lames, vents, faisceaux, colonne de lumière, trou noir, éruption, étincelles. Aucune image nouvelle : ils réutilisent les dessins des auras. Les vents sont des courbes de `Beam` recalculées à chaque image, en trois traits (couleur, cœur clair, filet) ; une `Trail` devient un polygone dès que le jeu rame.

Images : `tools/vfx/throw_fire.py` (mur de flammes, éruption, comète, brûlure au sol). Sons : emplacements déjà existants, à remplacer à l'étape 11.

#### Palier 5 : l'apocalypse (14 déc. 2026, demande de Chouaib)
« D'un spectacle inoubliable… des plans de malades mentaux… des couleurs folles. » Réservé aux prises Exotiques et au-dessus. Même scène en Sniper et en Lancer (en Lancer, on entre directement sur le choc : le joueur n'est pas là). Durées et cadrages dans `Config/Apex`, Terre dans `Config/Globe`.

| Plan | Ce qu'on voit |
|---|---|
| 1. Les yeux (Sniper) | Bande penchée, éclat dans l'œil |
| 2. L'élan, le lancer (Sniper) | Ciel violet, la lame s'allume, il la lance, la caméra la poursuit |
| 3. Le temps s'arrête | La lame figée contre l'animal, débris suspendus, tout se tait |
| 4. La montée | La lame file vers le ciel, traverse les nuages roses |
| 5. L'espace | La Terre en briques à studs, vrais continents, nuages, montagnes ; le soleil se lève derrière elle |
| 6. Le demi-tour et la chute | La caméra tourne autour de la lame, qui pique vers la Terre, puis un tunnel de couleurs |
| 7. Vue de l'animal | Ciel rouge, soleil, l'ombre : la lame géante tombe |
| 8. Le choc | Images d'impact en couleur, un trait coupe l'image en deux, explosion aux couleurs de la lame |
| 9. Vue de l'espace | L'onde soulève les briques de la Terre et la repeint aux couleurs de la lame, des briques s'envolent |
| 10. Le ciel coupé | Le ciel reste ouvert en deux ; en Sniper, le joueur de dos rappelle sa lame |

- **Une lame très large** (hache, faux) est réduite dans les plans de l'espace et du tunnel, pour ne pas cacher la Terre (`Apex.Blade.Slim`, `Least`).
- **Technique** : `camera.Focus` doit suivre la caméra, sinon Roblox ne dessine pas ce qui est loin du joueur (écran vide dans l'espace). Le ciel est fait de bandes empilées de deux couleurs et les étoiles sont des BillboardGui : c'est ce qui tient en qualité graphique basse.
- **Photosensibilité** : jamais plus de 3 bascules d'image par choc (`Impacts.MaxFlips`).
- **Tester** : `/tier 5` dans le chat, puis lancer.

### C2. Mort, fumée en cubes, œuf, éclosion, animal dans la nature (commun)
> Révision du 14 déc. 2026, demande de Chouaib d'après le premier tir de Snipe : **l'animal meurt pour de bon**, l'œuf sort de son corps dans une **fumée en gros cubes**, il gonfle avant chaque cran (et une dernière fois pour rien), sa coquille tombe **par vrais morceaux** et laisse sortir la lumière ; l'aperçu final ne se fait plus dans le couloir mais **dans la nature**, chez l'animal. Remplace les versions des 12 et 13 déc. (rayons et confettis retirés).

Temps comptés depuis le coup final (`Config/Cinematic`, calculés par `Cinematic.outcome`).

| t | Événement |
|---|---|
| 0 | **Mort** : l'animal retombe en tournant sur lui-même, rebondit et reste **couché sur le flanc**, poussière au sol. **S** `animal_fall`, `animal_land`. Le joueur disparaît. |
| ≈ +0,95 | **Fumée en cubes** qui jaillit du corps et le remplace ; **l'œuf en sort** d'un bond et se pose. « NORMAL » dessous. **S** `animal_poof`, `egg_pop`. |
| puis, à chaque cran de taille | L'œuf **gonfle 0,45 s avant** (`egg_tense`), puis **saute à sa nouvelle taille**, sa vraie taille d'éclosion : « BIG! / LARGE! / HUGE!… » sur le côté, écran et cote à la couleur de la taille, coup de zoom, un ou plusieurs **morceaux de coquille tombent** et un faisceau de lumière sort par le trou (`egg_shake_1/2/3`, `rank_up`). Une taille Normal craque une fois sans libellé. Les intervalles raccourcissent au fil des crans. |
| après le dernier | **Faux espoir** : il gonfle encore… et se dégonfle (`egg_relax`). |
| derniers craquements | Deux craquements rapprochés ; la lumière **prend la couleur de la mutation** : premier indice. |
| juste avant l'éclosion | **Silence** (0,16 s, l'œuf se ramasse), puis une **image d'impact manga** aux couleurs de la mutation ou de la rareté (`hatch_impact`). |
| éclosion | L'œuf **vole en éclats**, l'animal bondit vers la caméra, tout blanc (`hatch_blast`) ; flash. |
| puis | **Aperçu dans la nature** (`NatureScene`) : le poussin dans sa prairie, le lion dans sa savane, le manchot dans la neige. L'animal, à sa vraie taille et déjà muté (au-delà de `Nature.MaxReach`, toute la scène est une maquette réduite : même image, mais ses pièces restent sous la limite de Roblox), entre en marchant, s'arrête et regarde la caméra, qui avance doucement. Mutation : « OR ! » + cote finale (`mutation_reveal`). |
| +0,55 (+1,4 avec mutation) | **Fiche** : nom, rareté, « +$X/s », taille (`reveal_<rareté>`), puis « CLIQUE POUR CONTINUER ». Exotique : `reveal_Exotic`, plus riche, reflet qui défile sur le nom de la rareté et 4 gerbes d'éclats en plus autour de l'animal (`Cinematic.Reveal.ExtraBursts`). Éthéré : `reveal_Ethereal`, encore plus fort, nom rose → bleu avec le même reflet, 6 gerbes. Céleste : `reveal_Celestial`, tout à pleine force, nom or → bleu ciel avec le même reflet, 8 gerbes. Secret : le même jingle, nom blanc → gris acier avec un reflet plus fréquent, 10 gerbes. Divin : `reveal_Divine`, un gong de temple à la place des tambours et une cloche grave qui lui répond, nom rose → or avec un reflet encore plus fréquent, 12 gerbes. Omega : `reveal_Omega`, la terre tremble sous le gong, puis une cloche très grave et le tonnerre lui répondent, nom violet → rouge avec un reflet presque continu, 14 gerbes. Cosmique : `reveal_Cosmic`, le ciel s'ouvre : un souffle d'espace très grave sous le gong, puis une cloche et une gerbe de magie au loin, nom lavande → bleu nuit avec un reflet continu, 16 gerbes. |

**La nature** : un plateau de briques à tenons loin au-dessus de la carte (1 500 studs), visible du seul joueur. Sol et collines en gradins aux couleurs du biome, plantes du couloir posées autour (`Config/Nature`, choix par `Shared/NaturePlan`), un repère au fond (moulin, baobab, arche, pic gelé), plantes qui se balancent et poussières dans l'air. Une zone sans réglage reprend les plantes de son couloir (`World.Lane.Props`). `NatureService` copie ces modèles de `ServerStorage` vers `ReplicatedStorage` au démarrage du serveur. Le décor est construit pendant la mort de l'animal, donc prêt même avec PASSER. `Camera.Focus` doit suivre la scène : sans cela Roblox ne dessine pas le décor.

**Les œufs** : un modèle par espèce, en petites briques (`tools/stud/egg_kit.py`) : `Shell` et neuf éclats `Shard1` à `Shard9`. Un ancien œuf (une seule pièce) marche encore : fissures dessinées à la place des éclats. **Contour noir** autour de l'œuf (`Cinematic.Egg.Outline`, demande du 14 déc.), de son apparition à l'explosion ; éteint pendant l'image d'impact.

**PASSER** : un bouton discret « PASSER » est visible dans la bande noire du bas dès le début de C1, sauf pendant le tutoriel. Il saute directement à la révélation. Sans clic pendant 6 s sur la révélation, la séquence continue toute seule.

Durées obtenues :
- du coup final à l'animal dans la nature : environ 4,5 s pour une taille Normal, 7 s pour deux crans, 11 s pour six ;
- grosse prise complète (palier 4, mutation, 4 crans de taille) : 30 s au plus en Sniper.

### D. Retour
- **Lancer et Sniper** (14 déc.) : fondu au noir 0,3 s → le joueur est devant sa base, tourné vers elle, l'animal au-dessus de la tête et les bras levés → fondu entrant 0,3 s. La caméra est derrière lui et recule pour que l'animal tienne à l'écran (45 studs au plus).
- **Pose** : l'animal quitte les mains en cloche (0,5 s), atterrit dans le cercle avec de la poussière et le son `place_animal`.
- **Amélioration de la base** : le nouveau modèle sort du sol pièce par pièce, du portillon vers le fond (1,9 s), poussière le long de la clôture, son `dummy_upgrade`.
- **U** message de prise en haut (`UI/CatchBanner`, doc 04 §2), l'animal en médaillon : « TU AS CAPTURÉ » + « POUSSIN OR LARGE » (couleur mutation) + « 1 sur 214 ».
  - Cote ≥ 1 000 : « QUELLE CHANCE ! ».
  - Cote ≥ 10 000 : annonce à tout le serveur.
- L'animal garde la taille qu'il vient d'avoir en sortant de l'œuf.

Il n'y a plus de séquence d'échec : chaque lancer et chaque saut donnent un animal.

**V0 (étape 7)** : tous les moments de C2 sont calculés par `Cinematic.outcome(mutation, crans)` (craquements : `Cinematic.cracks`, fissure montrée : `Cinematic.crackLevel`, éclats qui tombent : `Cinematic.shards`) et les mesures sont dans `Config/Cinematic` (`Death`, `Smoke`, `Mutation`, `Egg`, `Reveal`, `MaxQuiet`). Provisoire jusqu'aux étapes 9 à 11 : l'œuf est celui de l'espèce s'il est fait (`Assets/Eggs`, fissures qui suivent la coquille), sinon en blocs à la **couleur de la rareté**. L'Arc-en-ciel est animé en faisant glisser les teintes d'un bloc au suivant. La cote affichée sur l'œuf part de celle de l'espèce et défile à chaque cran, sans la part de la mutation ; la cote finale s'affiche avec la mutation. « CLIQUE POUR CONTINUER » accepte le clic, le toucher, Entrée, Espace et le bouton A ; sans réponse, la suite part 6 s après le début de la révélation. Retour : l'animal apparaît à côté du joueur une fois la caméra revenue (Lancer) ou le fondu rouvert (Sniper), puis le suit en trottant ; il est posé par le serveur dès que le joueur entre dans son plot (il entre derrière lui puis se promène), ou va dans le sac si le plot est plein (toast). Le trèfle du toast est un emoji en attendant l'icône de l'étape 8. L'annonce des cotes ≥ 10 000 est un toast doré chez les autres joueurs du serveur.

### E. Entraînement au mannequin (hub) : chorégraphie par catégorie d'arme

À ne pas confondre avec les attaques de capture (C1) : boucle infinie, mannequin à 14 studs, jamais la technique signature, caméra qui change de cadrage (voir « Caméra de l'entraînement » plus bas), effets : traînée de ruée, slash de la lame, croissant de coupe, éclat et réaction du mannequin à l'impact (voir « Effets de l'entraînement » plus bas). Le serveur compte toujours un coup toutes les 0,45 s ; le client additionne ces gains et sort un seul « +X » à chaque impact de l'animation.

Déroulé : **entrée** (mise en garde) → **garde** en boucle → une **phrase** tirée au hasard parmi celles débloquées par la série (jamais deux fois la même d'affilée), enchaînée à la suivante sans garde : elle part 0,25 s avant la fin de la précédente, en fondu (`Choreo.ChainEarly`, `GuardPause` à 0) → un **tour** toutes les 3 à 4 phrases → … → **QUITTER** : le joueur est libre tout de suite, la phrase en cours s'efface en fondu (0,12 s ; décision du 12 déc., les clips `*Exit` ne sont plus joués). Chaque phrase part du centre du cercle face au mannequin et y revient. **Tous les déplacements entre le cercle et le mannequin sont des ruées d'un seul trait** (`dash()` de `tools/anim/common.py` : ramassé 0,12 s, buste penché très en avant, ruée basse à 36 studs/s en 0,22 à 0,4 s, freinage en glissade ; au retour il glisse à reculons, face au mannequin). La ruée vers le mannequin part dans l'axe de la caméra : au-delà de 6 studs, elle décrit un léger arc (2,4 studs sur le côté au milieu) pour qu'on la voie de trois quarts et que sa traînée se lise : jamais de marche, de course à petits pas ni de petits bonds. Les grands sauts et saltos signatures restent. Impact : arrêt sur image de 60 ms. Bulle x2 (décision du 5 déc.) : les 2 ou 3 coups suivants comptent double et la chorégraphie se joue deux fois plus vite (`Choreo.BoostSpeed`, aussi en pleine phrase), le joueur est recouvert de violet jusqu'au dernier, traînée du corps bleue, croissants violets (la traînée de la lame garde sa couleur).

Durées des tableaux ci-dessous : celles d'avant l'allongement des ruées (5 déc.). Les clips qui contiennent une ruée durent 0,2 à 0,5 s de plus et leurs repères sont décalés d'autant ; les vrais temps sont dans `Config/ChoreoClips`. Le couteau garde ses ruées d'origine.

**Couteau** (prise inversée, agile ; clips `Knife*`, temps en secondes) :

| Clip | Durée | Déroulé |
|---|---|---|
| Entrée | 1,0 | La main monte, la lame tourne entre les doigts (0,13–0,5), passe en prise inversée (0,5), il plonge en garde basse. |
| Garde | 1,2 (boucle) | Garde basse, pied gauche devant, lame devant la poitrine ; respiration. |
| A. Ruée-rafale (x1) | 2,17 | Ramassé (0–0,16), ruée très basse bras en arrière avec images rémanentes (0,17–0,4), crochet (0,53), revers (0,7), taille montante (0,87), salto arrière groupé jusqu'au cercle (0,97), réception accroupie (1,57). |
| A+. Rafale de cinq (x1,5, remplace A) | 2,43 | Comme A avec crochet, revers, crochet, revers, montante (0,53 / 0,67 / 0,83 / 0,97 / 1,13). |
| B. Lancer-rappel (x1) | 1,6 | Armé au-dessus de l'épaule, main gauche pointée (0,16), lâcher (0,27) : la lame vole en tournant et se plante (0,43 = impact), ruée vers elle (0,5–0,67), il l'arrache (0,7) en faisant un tour complet bras tendu (impact 0,83), ruée à reculons jusqu'au cercle (1,1–1,33). |
| C. Slalom (x1) | 1,62 | Ruée en biais qui finit à droite du mannequin (0,07–0,27), un coup à chaque changement d'appui (0,43 / 0,6 / 0,77), glissade éclair sur le genou en arrière jusqu'au cercle avec poussière (0,87–1,17). |
| Saut par-dessus (x2) | 2,9 | Ruée (0,17–0,4), salto avant au-dessus du mannequin, tête en bas, coup vers le bas (0,67), réception derrière (0,93) et demi-tour, rafale de six dans son dos (1,2 → 1,8), ruée à côté du socle jusqu'au cercle (1,97–2,4), demi-tour en garde. |
| Tour | 1,7 | La lame part en l'air (0,27), pirouette sautée, rattrapée dans le dos (0,93), regard par-dessus l'épaule, elle repasse devant en tournant (1,2–1,47). |
| Sortie | 1,1 | Il se redresse, la lame virevolte (0,27–0,63) et rentre à la hanche (0,77). |

Les six autres sets suivent la même structure (impacts entre parenthèses, en secondes). Les armes tenues sont provisoires, en blocs (`Config/TrainingWeapons`, généré depuis `tools/anim/common.py`), en attendant les modèles voxel.

**Machette** (brute de jungle : ruée d'un trait vers le mannequin, coups lourds, ruée à reculons pour rentrer) :

| Clip | Durée | Déroulé |
|---|---|---|
| Entrée / Garde | 1,1 / 1,4 | Moulinet à côté de la jambe, garde basse, poing gauche ouvert. |
| A. Débroussaillage (x1) | 1,63 | Ruée (0,07–0,27), coup droit, coup droit, revers montant (0,43 / 0,7 / 0,97), ruée à reculons (1,17–1,4). |
| A+. (x1,5, remplace A) | 2,13 | Cinq taillades alternées (0,43 → 1,5). |
| B. Glissade (x1) | 1,67 | Ruée (0,07–0,23) qui finit en glissade sur la hanche avec poussière (0,3–0,63), il se relève en taillant vers le haut, sauté (0,87), ruée à reculons (1,23–1,43). |
| C. Frappe plantée (x1) | 1,8 | Ruée et saut, machette plantée (0,6), deux coups de reins, arrachée en revers (1,1), ruée à reculons machette sur l'épaule (1,37–1,57). |
| Tornade (x2) | 2,13 | Ruée, trois tours bras tendu en avançant (0,4 / 0,77 / 1,1), ruée à reculons (1,67–1,9). |
| Tour / Sortie | 2,0 / 1,3 | Plat de la lame tapé deux fois au sol, sautée sur l'épaule ; essuyée sur l'avant-bras, rangée (0,87). |

**Hache** (lancer et retour : elle revient toujours dans la main) :

| Clip | Durée | Déroulé |
|---|---|---|
| Entrée / Garde | 1,3 / 1,4 | Quitte l'épaule, grand moulinet, la tête frappe le sol (poussière 0,87) ; garde, tête haute, poing gauche levé. |
| A. Boomerang (x1) | 2,27 | Ruée (0,07–0,23), lancer par-dessus la tête (0,43), elle frappe en bout par-dessus bout (0,83), il pivote d'un tour et la cueille (1,23), ruée à reculons (1,87–2,03). |
| A+. Relancée (x1,5, remplace A) | 3,43 | Rattrapée et relancée dans le même pivot : deux allers-retours (0,83 / 2,0). |
| B. Lancer de côté (x1) | 2,27 | Ruée, corps tordu, lancer à plat (0,47) : elle traverse le mannequin à l'aller (0,83), boucle derrière lui, le retraverse au retour (1,2), cueillie d'un revers (1,57), ruée à reculons. |
| C. Bond (x1) | 2,03 | Ruée et saut, hache plantée (0,63), pied posé sur le mannequin, arrachée (1,03), salto arrière (1,03–1,47), ruée à reculons (1,63–1,8). |
| Orbite (x2) | 3,97 | Ruée, demi-tour d'élan, lancer à plat (0,57) : trois tours du mannequin (1,2 / 1,77 / 2,33), traits de coupe (2,6), il la guide du bras tendu, pivot et rattrapé (2,97), ruée à reculons. |
| Tour / Sortie | 2,3 / 1,3 | Lancée par-dessus l'épaule (0,37), rattrapée dans le dos sans regarder (1,33) ; sur l'épaule, rangée à la ceinture (0,87). |

**Katana** (immobilité, puis l'éclair ; fourreau à la hanche gauche) :

| Clip | Durée | Déroulé |
|---|---|---|
| Entrée / Garde | 1,3 / 1,6 | Salut d'un signe de tête, mise en garde lente ; garde immobile, seule la pointe vit. |
| B. Dégainé (x1) | 2,2 | Dégaine (0,83), lame d'air le long du rail (0,9 → impact 1,2), coup sec pour secouer la lame (1,6). |
| C. Combo (x1) | 1,63 | Ruée (0,13–0,43), trois coups (0,53 / 0,73 / 0,97), court zanshin, ruée à reculons (1,17–1,4). |
| C+. (x1,5, remplace C) | 2,07 | Cinq coups (0,53 → 1,4). |
| A. Éclair (x1) | 3,1 | Rengaine, traverse le mannequin d'un éclair en dégainant (0,47–0,8), coup sec, rengaine (1,63) : les coupes tombent après (1,67 / 1,77 / 1,87), ruée retour. |
| Tempête (x2) | 3,53 | Images multiples, quatre éclairs autour du mannequin (0,17–1,33), rengaine (2,3) : 24 traits de coupe, six impacts (2,37 → 2,8). |
| Tour / Sortie | 2,3 / 1,5 | Chiburi d'un coup sec, rengainage lent (1,27), redégainé (1,73) ; chiburi, rengainage (0,73), main posée sur la poignée. |

**Épée géante** (poids, onde de choc ; à deux mains) :

| Clip | Durée | Déroulé |
|---|---|---|
| Entrée / Garde | 1,4 / 1,8 | Il soulève l'épée posée pointe au sol, la hisse sur l'épaule, la laisse retomber (1,03) ; souffle lourd, les épaules montent et descendent. |
| A. Charge (x1) | 2,0 | Ruée pointe traînant au sol (0,27–0,43), coup montant (0,7), ruée à reculons (1,27–1,47), épée reposée au sol (1,7). |
| A+. (x1,5, remplace A) | 3,03 | Montant, abattu au sol, balayage (0,7 / 1,2 / 1,73). |
| B. Bond (x1) | 2,57 | Saut, abattu au sol : onde de choc vers le mannequin (0,87 → 1,17), ruée à reculons (1,87–2,03). |
| C. Tour emporté (x1) | 3,17 | Ruée, tour épée tendue (0,5 / 1,07), emporté par le poids, il titube, ruée à reculons (2,43–2,63). |
| Furie (x2) | 4,5 | Double onde de choc depuis le cercle (0,47 → 0,77 / 0,9 → 1,2), ruée pointe traînant (1,1–1,27), trois coups en tournant (1,53 / 2,03 / 2,57), ruée à reculons (3,77–3,97). |
| Tour / Sortie | 2,4 / 1,6 | Épée sur l'épaule, la nuque craque deux fois ; sur l'épaule, puis passée dans le dos (0,77). |

**Faux** (ample, tournante ; à deux mains) :

| Clip | Durée | Déroulé |
|---|---|---|
| Entrée / Garde | 1,4 / 1,8 | Moulinet devant lui comme un bâton, talon posé au sol ; garde de faucheur, la lame oscille à peine. |
| A. Hélice (x1) | 3,03 | Ruée (0,07–0,23), deux tours qui accrochent le mannequin (0,47 / 0,9 / 1,33 / 1,73), saut arrière, ruée à reculons (2,13–2,27). |
| A+. (x1,5, remplace A) | 3,47 | Un tour de plus (→ 2,17). |
| B. Croissant (x1) | 2,33 | Sur place, grand balayage sauté : croissant d'énergie vers le mannequin (0,57 → 0,87). |
| C. Saut à la perche (x1) | 2,97 | Ruée, lame plantée, appui renversé par-dessus le mannequin, coup vers le bas (0,87), réception derrière, ruée qui le contourne jusqu'au cercle (1,53–1,87). |
| Cercle (x2) | 3,57 | Il tourne sur place et lâche un croissant à chaque tour (quatre, impacts 0,73 → 2,07). |
| Tour / Sortie | 2,4 / 1,5 | La faux roule autour de sa nuque (0,3 → 1,33) ; passée dans son dos (0,67). |

**Doubles lames** (rythme et acrobaties ; une lame par main) :

| Clip | Durée | Déroulé |
|---|---|---|
| Entrée / Garde | 1,2 / 1,2 | La lame droite tourne entre les doigts, puis les deux en garde ; sautillement de boxeur. |
| A. Vrille (x1) | 2,23 | Ruée, vrille en l'air qui frôle le mannequin (0,67 / 0,83 / 0,97), ruée qui le contourne jusqu'au cercle (1,4–1,73). |
| B. Tambour (x1) | 3,1 | Ruée, gauche-droite six fois (0,5 → 1,27), coup en X (1,53), deux saltos arrière, ruée à reculons (2,73–2,87). |
| B+. (x1,5, remplace B) | 3,7 | Dix coups avant le X (→ 2,13). |
| C. Roue (x1) | 3,0 | Ruée, roue qui frappe (0,8), X (1,37), trois saltos arrière jusqu'au cercle. |
| Tempête (x2) | 3,27 | La vrille reste sur le mannequin : dix impacts (0,57 → 1,8), deux saltos, ruée à reculons. |
| Tour / Sortie | 2,2 / 1,3 | Les lames lancées se croisent en l'air (0,37) et reviennent dans l'autre main (1,37) ; elles tournent et rentrent aux hanches (0,73). |

**Effets de l'entraînement** (décision du 5 déc., d'après les références de Chouaib : traînée de course lumineuse ; traînée de la lame refaite le 12 déc.). Tous les anciens effets (bouffées et anneau de poussière, images rémanentes, traits de vitesse, cubes de débris, lames d'air et ondes de choc en blocs, traits de coupe, poussière de glissade des mannequins) ont été retirés ; il ne reste que ceux-ci. Textures dessinées par `tools/vfx/slash_textures.py`, ids dans `Config/Choreo.FxTextures`, réglages dans `Config/Choreo.DashTrail`, `Choreo.Slash` et `Config/BladeAuras.Trail`. Sans éclairage (`LightInfluence` 0).

| Effet | Quoi | Normal | x2 |
|---|---|---|---|
| Traînée de ruée (`BodyFx`) | Sur le haut et le bas du torse (1,6 / 1,2 studs de large), les mains et les pieds (0,7) : un `Trail` de cinq filaments ondulés qui s'effilochent vers la queue, sur un halo doux 1,8 fois plus large ; 0,42 s, la queue s'amincit à 25 % et s'efface. Étincelles à quatre branches (45/s, 0,3–0,5 s) semées derrière lui | Filaments blancs, halo gris clair `#C9D2E0` | Filaments `#D6ECFF`, halo bleu `#2F7DFF` |
| Quand | Dès que le bassin dépasse 14 studs/s (ruées, éclairs, sauts, saltos) ; s'éteint 0,06 s après être retombé sous 8,4 studs/s | | |
| Traînée de la lame (`Blade`, `Shared/BladeTrail`) | **Une seule traînée, unie, à la couleur de la lame** (décision de Chouaib du 12 déc., à la place du faisceau gris). Elle balaie exactement l'espace parcouru par le tranchant : un `Beam` courbé entre deux positions successives de la lame, sans texture (lue de travers en mouvement rapide, elle laissait un jour entre deux morceaux). 0,16 s, jusqu'à 1,8 fois plus à la série max ; large contre la lame, la queue finit en pointe et s'efface. Elle n'apparaît que si la lame va vite **en travers** d'elle-même : rien quand elle glisse ou recule. Réglages dans `BladeAuras.Trail`, couleurs et bouts du tranchant de chaque lame dans `BladeAuras.Edges` | La couleur de la lame | La même couleur ; deux fois plus brève, puisque les gestes vont deux fois plus vite |
| Croissant de coupe (`WeaponFx`) | À chaque impact, une particule qui traverse le mannequin : sa partie la plus épaisse passe sur le torse (mi-hauteur, ±0,2 stud), vue de la caméra. Chaque coup prend l'angle suivant d'une liste (0°, 140°, -35°, 190°, 60°, -90°) à ±15° près : la coupe change de sens d'un coup à l'autre. Planche 4×4 jouée une fois en 0,3 s, le croissant se trace en un tiers de sa vie puis s'efface depuis sa base en s'effilochant ; 4,6 → 5,6 studs (la largeur du mannequin), dessiné devant le joueur (`ZOffset` 4). Décision du 5 déc. : pas de suivi du mouvement de la lame, trop mal placé | Bord blanc, intérieur gris puis noir | Bord blanc, rose, violet, prune |
| Éclat d'impact (`WeaponFx.impact`) | Au point de coupe : une étoile à quatre branches (texture `Sparkle`) qui gonfle à 2,2 studs puis disparaît en 0,12 s, et 5 étincelles (0,55 stud, 0,16–0,26 s, 14–22 studs/s, freinées) lancées dans le sens où file le croissant (±35°). Devant le joueur (`ZOffset` 4,5). Réglages `Choreo.Slash.Impact` | Blanc | Violet clair `#E9B8FF` |
| Éclats rouges (`WeaponFx.impact`) | À chaque coup, 8 petits éclats (texture `Sparkle`, 0,6 stud, un peu allongés dans le sens de leur vitesse) qui jaillissent vers le haut (±75°) à 10–17 studs/s et retombent (gravité 70) en 0,25–0,4 s. Ils naissent 1,5 stud devant le mannequin côté caméra, sinon son corps et le joueur les cachent. Réglages `Choreo.Slash.Impact.Bits` | Rouge `#FF3B3B` → `#B3122A` | Pareil |
| Réaction du mannequin (`Effects`) | Physique à deux ressorts amortis sur le moteur `Bend` (pivot aux pieds) : il bascule (≈12° au pic, rebond ≈4°, droit en 0,6 s, 28° au plus) et recule (≈0,3 stud) dans le sens où il est poussé : loin du joueur, dévié de 55 % vers le sens de la coupe. Chaque coup ajoute son impulsion, les coups rapprochés s'accumulent. Flash blanc de tout le mannequin (`Highlight`, 0,25 → invisible en 0,09 s) : l'image d'impact. Les mannequins des autres joueurs réagissent aussi, dans une direction de la liste. Réglages `Dummies.Show.Impact` | | Poussée ×1,25 |
| Secousse de caméra | 0,07 stud, 0,12 s (`Choreo.Camera.HitShake`), avec l'arrêt sur image de 60 ms | | ×1,5 |

**Caméra de l'entraînement** (`TrainingCamera`, réglages `Choreo.Camera`, décision du 5 déc.) :

| Mouvement | Détail |
|---|---|
| Arrivée | Glissement de 0,6 s vers le cadrage derrière l'épaule (côté portillon, jamais dans la falaise) |
| Cadrages | Toutes les 2 phrases, un autre au hasard (jamais le même deux fois) vers lequel elle glisse : derrière l'épaule (champ 70°), rasant de côté (66°), plongée large (58°), trois-quarts avant (68°) |
| Suivi | Elle suit 40 % du déplacement du bassin |
| Dérive | Tourne lentement autour du point visé, ±4° sur 10 s |
| Ruées | Le champ s'ouvre jusqu'à +6° entre 12 et 34 studs/s |
| Impacts | Coup de zoom de 2,5° (×1,6 au x2) qui revient en 0,16 s, secousse de 0,07 stud, arrêt sur image |
| Bulle x2 cliquée | Grand coup de zoom de 14° sur 0,7 s, dès le clic |
| Sortie | Le champ de vision d'avant est rendu |

**Voile du x2** (`BodyFx.aura`, réglages `Choreo.BoostAura`) : `Highlight` sur tout le personnage, lame comprise, violet `#8A3FFC` couvrant à 65 % (transparence 0,35 ; à l'allumage, un flash couvrant à 90 % qui retombe en 0,35 s), contour `#F2DEFF` ; étincelles violettes qui montent du torse (26/s, gerbe de 16 à l'allumage). Il s'éteint en 0,3 s après le dernier coup x2 montré.

Repères des clips qui ne jouent plus qu'un son (leurs effets ont été retirés avec les anciens) : `Ground` (`train_ground`), `Wave`/`Crescent` (`train_dash`), `Shock` (`train_shock`) ; `Jump`, `DashEnd`, `Slide`/`SlideEnd`, `Drag`/`DragEnd`, `Slashes` ne font plus rien. Les autres repères : `Draw` (dégainée), `Boomerang`/`Sidearm`/`Orbit` (vols de la hache, `blade_throw`, retour à `Catch`, réglages `Config/Choreo.Blade`), `Roll` (faux autour de la nuque), `Swap` (les deux lames changent de main), `Crack` (nuque, `train_crack`), `Flick` (lame secouée, muet).

Fabrication : les clips sont écrits en données dans `tools/anim/<set>.py` (`knife.py`, puis `common.py` + `machete.py`, `axe.py`, `katana.py`, `greatsword.py`, `scythe.py`, `dual.py` ; poses par clé, mains placées par position et visée de l'arme, pieds en cinématique inverse) et cuits image par image dans le Blender de Ropilot avec `tools/anim/rig.py`. Contrôle avant import : `probe()` mesure l'écart entre le tranchant et le mannequin à chaque impact, la hauteur de la pointe aux repères au sol et la main gauche hors d'atteinte ; planches `sheet()` à l'œil. Puis import dans Studio (`ropilot_blender_import_animation`), playtest, publication. Les repères partent dans `Config/ChoreoClips` (et les armes dans `Config/TrainingWeapons`) avec `python tools/anim/export_clips.py`. Les 63 clips des sept sets sont publiés (ids dans `Config/Choreo.AnimationIds`, visibles de tous). Un clip retouché doit être republié et son id remplacé ; sans id, Studio le joue depuis sa KeyframeSequence (`ReplicatedStorage.TrainingAnimations`), visible du seul joueur et seulement dans Studio. Aucune lame de catégorie Hache n'existe encore dans `Config/Blades` : le set Hache a été vérifié en playtest en changeant la catégorie de la lame équipée dans la mémoire du client.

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
| `focus_*` (8 textures) | Images d'écran + SurfaceGui au sol (`tools/vfx/focus_textures.py`) | Mode concentration (Sniper) |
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
| `DummyHit` | Flexion du modèle 0,3 s + croissant de coupe (gris, violet au x2 ; voir §1 E) | Chaque coup sur le mannequin |
| `DummyAura` | ParticleEmitter sur la pièce principale du mannequin (texture `aura_wisp`, `tools/vfx/dummy_textures.py`, + étincelles `Sparkle`) | Mannequins du niveau 17 et plus, permanent ; réglages par mannequin dans `Config/Dummies.Auras` (spectre d'ombre : volutes violettes qui montent du corps, quelques étincelles) |
| `DummySpin` | Mesh à part du modèle (Neon ou non ; les meshes « <Pièce>_… » tournent avec elle) qui tourne autour du mannequin, ou face à nous sur son centre (`Axis = "Front"`) (Motor6D « Spin », client) | Mannequins du niveau 21 et plus ; vitesse dans `Config/Dummies.Spinners` |
| `TrainBubble` | Bulle violette « x2 » cliquable qui se balance, main qui tape, anneau du compte à rebours ; au clic flash, gonflement et onde de choc (doc 04 §3) | Boost d'entraînement |

Toutes les textures 2D générées via Ropilot doivent suivre la palette (`03-art-bible.md`) et un style **trait d'encre épais, bords nets, sans dégradé réaliste**.

## 3 bis. VFX par lame

Chaque lame a 5 couches d'effets. Plus elle est haute dans la progression, plus les couches sont riches. La secousse caméra et l'arrêt sur image augmentent aussi avec le palier de la lame (×1 → ×2,5), pour que le joueur **sente** la puissance de sa nouvelle lame dès la première capture.

| Couche | Quand | Rôle |
|---|---|---|
| Aura | En main, tout le temps (hub, plot, plateforme) | Montrer sa lame aux autres joueurs (statut social). **Faite pour les 25 lames** (10 déc., voir « Auras » plus bas) |
| Traînée | Pendant chaque coup (capture **et** entraînement au mannequin) et pendant le vol de la lame lancée | `Shared/BladeTrail`, une couleur par lame (`BladeAuras.Edges`) |
| Arc de slash | À chaque coup de l'attaque, et à chaque coup sur le mannequin (version courte, 60 % de taille) | Texture d'arc teintée + forme propre à l'élément |
| Impact | Sur l'animal touché | Particules de l'élément |
| Technique signature | Paliers 3 et 4 (jamais à l'entraînement) | Effet unique de la lame (remplace la grande entaille générique), version longue au palier 4 |

| # | Lame | Couleurs | Aura | Arc de slash / impact | Technique signature | Sons |
|---|---|---|---|---|---|---|
| 1 | Couteau de poche | Acier `#C9CED6` | Aucune | Arc blanc fin / petites étincelles | Entaille blanche simple | `slash_light` |
| 2 | Couteau du chasseur | Acier + cuir `#8A5A3C` | Aucune | Arc blanc plus large / étincelles | Double entaille en X | `slash_light` |
| 3 | Machette de brousse | Acier + vert `#3FA34D` | Aucune | Arc blanc / feuilles coupées qui volent | Trois entailles + pluie de feuilles | `slash_light` + froissement |
| 4 | Bokken du dojo | Bois `#C98A4B` + rose `#FFBDD0` | Brise de printemps qui s'enroule de la garde à la pointe et emporte fleurs et pétales de cerisier, une rafale toutes les 3 s (`Sheath`) | Arc brun épais / éclats de bois + étoiles d'impact BD | Coup de massue : onde de choc au sol | `thwack` (bois) |
| 5 | Wakizashi d'argent | Argent `#E8EEF5` + bleu `#2E9BFF` | Rubans de vent bleu qui s'enroulent de la garde à la pointe, étoile à la pointe, éclat qui file sur le tranchant toutes les 3 s (`Sheath`) | Arc fin très net + flash métallique / étincelles bleues | Dégainage éclair : l'écran se fige, une ligne fine, puis l'animal se coupe | `slash_metal`, `sheathe` |
| 6 | Croc de Braise | Rouge `#FF3B1F`, orange `#FF6A2B`, jaune `#FFD23F` | Flammes qui montent de la lame, braises, gouttes de lave (`Sheath`) | Arc de flammes + traînée de feu / brûlure noire + braises | **Cercle de feu** qui se referme sur l'animal puis explose | `slash_fire`, crépitement |
| 7 | Lame des Marées | Bleu `#2E9BFF`, blanc écume `#FFF8EC` | Nappe d'eau animée : vagues qui filent de la garde à la pointe, doigts et gouttes | Arc en **vague d'estampe** (courbe + écume en boucles) / éclaboussures | Grande vague qui déferle à travers l'écran | `slash_water`, ressac |
| 8 | Couperet du Titan | Acier sombre `#4A4E60` + rouge `#C8142A` | Roche fissurée qui bat comme un cœur : énergie rouge aux deux bords, blocs de roche flottants (`Sheath`) | Croissant d'onde de choc énorme / roches qui sautent, secousse forte | **Coup vertical** : le sol se fend, éclats en hauteur | `slash_heavy`, impact grave |
| 9 | Rail du Tonnerre | Jaune `#FFE14D`, cyan `#5BE8FF` | Arcs ramifiés qui jaillissent au passage d'une charge, de la garde à la pointe (`Sheath`) | Arc en zigzag + éclairs / éclair qui tombe du ciel sur l'animal | **Ruée éclair** : le joueur traverse l'écran en un trait de lumière, l'éclair tombe après | `slash_electric`, tonnerre |
| 10 | Faux Spectrale | Violet `#A24BFF`, vert spectral `#7CFFB2` | Feu spectral sur le dos de la lame, d'où s'échappent de petites âmes (`Sheath`), deux lumières verte et violette | Arc circulaire large / âmes qui s'échappent | **Moisson** : rotation de 360°, des spectres traversent l'animal | `slash_scythe`, chuchotements |
| 11 | Jumelles Givre-Braise | Cyan `#9FD3F5` + orange `#FF6A2B` | Cristaux de glace qui poussent et éclatent sur une lame (`Sheath`), flammes sur l'autre (`Sheath`, avec les deux lumières des légendaires) | Arcs alternés bleu / orange, cristaux de glace puis flammes | **Croix élémentaire** : un X mi-glace mi-feu qui explose en vapeur | `slash_ice` + `slash_fire` alternés |
| 12 | Lame Prisme | Blanc + spectre arc-en-ciel | Lumière blanche décomposée au cœur de la lame : faisceaux arc-en-ciel, quatorze cristaux taillés qui flottent et étincellent (`Sheath`) | Arc de lumière décomposé en couleurs / éclats de cristal hexagonaux | **Réfraction** : 7 faisceaux colorés convergent sur l'animal | `slash_energy`, carillon cristallin |
| 13 | Déchireuse du Néant | Noir `#0B0E1A` + violet `#5B2BFF` | Fissures violettes qui pulsent sur la lame noire | Les arcs laissent des **déchirures dans l'espace** qui se referment / particules qui sont aspirées | **Brèche** : l'écran se fend, tout devient négatif 0,3 s, l'animal est aspiré puis recraché en voxels | `slash_void`, basse inversée |
| 14 | Forgée-des-Étoiles | Bleu nuit `#1F2A6B` + or `#FFD23F` | Rivière de nébuleuse bleue et violette qui serpente autour de la lame, deux constellations d'or qui s'allument tour à tour, étoile d'or à la pointe (`Sheath`) | Arc étoilé + poussière d'étoiles / étoiles qui éclatent | **Pluie de météores** sur l'animal | `slash_cosmic`, chœur |
| 15 | Croc du Wyrm Ancien | Or `#FFC21A` + émeraude `#3DDC84` | Un dragon d'or en spirale qui tourne en 3D autour de la lame et souffle une flamme, flammes d'or et étincelles d'émeraude ; deux traînées de lumière, or et émeraude, tournent autour | Arcs en forme d'écailles / explosions dorées | **Souffle du dragon** : un dragon de lumière traverse l'écran et emporte l'animal | `slash_dragon`, rugissement |

**Les 10 lames ★** (aura faite, les quatre autres couches restent à dessiner avec leur lame ; techniques : doc 05 §5) :

| Lame ★ | Aura |
|---|---|
| Hachette du bûcheron | Aucune (commune) |
| Kunaï de l'Ombre | Encre d'ombre violette qui suinte des tranchants, s'enroule en volutes et lâche des gouttes (`Sheath`) |
| Kukri des Crêtes | Vent d'automne chargé de braises et de feuilles mortes qui épouse la courbe de la lame, tranchant chauffé à blanc, onde de chaleur une fois par boucle |
| Hache du Nord | Neige posée sur le haut du fer (modèle), qu'une rafale emporte en rubans de poudre, flocons et paquets (`Sheath`) |
| Serpe Lunaire | Comète qui tourne autour du croissant ; sa queue de fils bleus en dessine un second, semé d'étoiles (`Sheath`) |
| Fendoir de Fer | Fer sorti de la forge : une onde de chaleur blanchit le tranchant et crache une gerbe d'étincelles, fumée chaude au dos (`Sheath`) |
| Bipenne du Colosse | Tourbillon de sable en hélice autour du manche, blocs de roche qui tournent dedans, braises et tranchant d'or (`Sheath`) |
| Tranche-Volcan | Grandes flammes sur la crête de roche, coulures de lave sous le tranchant (`Sheath`) |
| Crocs du Vent | Voiles d'air qui s'enroulent autour de chaque croc et emportent des feuilles (`Sheath`), deux lumières turquoise à traînée courte |
| Hache d'Éclipse | Éclipse de soleil : couronne de feu en spirale autour de la lune noire, ombre violette trouée de noir vers le manche (`Sheath`) ; deux lumières, or et violette |

**Auras** (`Config/BladeAuras`, aucun effet en dur) : une aura est une liste de couches (texture, couleurs, débit, taille, zone de la lame) et une lumière. Le nombre de couches monte avec la rareté : Commun rien ; Peu commun un reflet ; Rare la matière de la lame ; Épique plusieurs matières et une lumière ; Légendaire et plus : **deux lumières** qui se poursuivent autour de la lame (`Wisps`), de plus en plus grandes. Chacune est une tête lumineuse qui laisse une traînée, perd un peu de poussière et éclaire vraiment autour d'elle ; son chemin varie en distance, en vitesse et en hauteur. **Jamais d'anneau ni de cercle dessiné** (décision de Chouaib du 10 déc. : « pas très quali »). Les mêmes réglages servent :
- **en main** (hub, plot, entraînement, lancer, attaque), vus par tous les joueurs : particules, rubans et lumière (`Shared/BladeAura`) ;
- **dans la carte du Blade Shop** : un ViewportFrame n'affiche pas les particules, elles y sont dessinées en images, au plus 130 par carte et seulement menu ouvert, avec un halo doux derrière la lame (`UI/AuraSprites`).
Textures blanches teintées par la couche, dessinées par `tools/vfx/blade_aura_textures.py`.

**Matières naturelles** (références de Chouaib du 10 déc., `refs/elements-lames/`) : la matière colle à la lame, projette des morceaux et reste lisible sur l'herbe. **Un seul dessin animé** (`Sheath` dans `Config/BladeAuras`), jamais des couches séparées superposées (rubans + gerbes + gouttes : refusé, leurs mouvements se contredisent).
- **Dessin de l'eau** : `tools/vfx/element_sheath.py` calcule la trajectoire de la matière (courant, éjection, retombée) ; plis, doigts et gouttes viennent donc du même mouvement. 40 images en boucle exacte de 1,67 s, sur 5 planches de 1024 px.
- **Dessin de la glace** : dans `tools/vfx/element_ice.py`, une vague de gel parcourt la lame de la garde à la pointe. À son passage, les cristaux se fendent et éclatent en leurs propres morceaux, puis des cristaux neufs jaillissent à la même place ; givre et brume avancent avec elle. Les deux bords sont décalés d'une demi-boucle : il reste toujours des cristaux debout. 48 images en 2,67 s, sur 6 planches. La glace est rigide : elle traîne à peine (`MaxLag` 2°).
- **Dessin du feu** : dans `tools/vfx/element_fire.py`, un courant chaud monte du bord haut de la lame. Il courbe les langues de feu, les amincit, en arrache des bouts et emporte les braises ; la couleur est la chaleur (blanc au pied, rouge au bout). Sur les lames de lave, des gouttes s'étirent sous le bord bas et tombent. Un dessin par lame, 40 images en 1,67 s, sur 5 planches.
- **Dessin de la neige** : deux parties. La **neige posée** sur le fer est en volume, une pièce `Snow` du modèle (`heap` dans `tools/blades/kit.py`) : elle tient sous tous les angles. La **rafale** (`tools/vfx/element_snow.py`) est un seul vent à tourbillons, de la main vers la pointe : il arrache la neige en filets de poudre, grains et flocons ; les paquets, trop lourds, retombent. 60 images en 3 s, sur 5 planches. Elle part au-delà de la pointe et penche vers le tranchant (`Bend`) : jamais sur le bras ni le visage.
- **Dessin de la foudre** : dans `tools/vfx/element_thunder.py`, une charge court sur la lame, de la garde à la pointe. Chaque éclair part quand elle passe à son pied, pousse en deux images, se ramifie, se rallume dans le même canal puis s'amincit ; des arcs rampent sur le bord avec elle et elle se décharge à la pointe. Jaune pâle au contact de la lame, cyan plus loin, contour indigo pour rester lisible sur l'herbe. 48 images en 2 s, sur 6 planches.
- **Dessin du vent** : dans `tools/vfx/element_wind.py`, un tourbillon file de la garde à la pointe en tournant autour de la lame. Des bouffées s'y suivent ; chacune est un voile d'air en 3D, effilé aux deux bouts, qui s'enroule, dépasse la pointe et se dissipe. Feuilles (contour sombre, lisibles sur l'herbe) et poussières suivent les mêmes lignes. Les deux lumières tournent à la même vitesse et leur traînée est limitée en longueur (`Wisps.Reach`) : sans cela, elle s'étire en longs traits quand le joueur court. 48 images en 2 s, sur 6 planches.
- **Dessin du feu spectral** : dans `tools/vfx/element_spectral.py`, un courant froid sort de l'orbe de la Faux Spectrale, passe sur le dos de la lame et file après la pointe. Les âmes naissent dans le feu, s'en détachent, montent avec le même courant et se dissolvent. Blanc menthe au pied, vert, puis violet sombre au bout (lisible sur l'herbe). 60 images en 3 s, sur 5 planches.
- **Dessin de l'encre d'ombre** : dans `tools/vfx/element_shadow.py`, l'encre suinte des deux tranchants du Kunaï de l'Ombre. Un courant la porte vers la pointe et des tourbillons qui descendent le long des bords l'arrachent et l'enroulent ; les gouttes suivent le même courant. Violet clair au ras de la lame, indigo transparent en vieillissant. 54 images en 2,7 s, sur 3 planches ; pas de lumière (Peu commun).
- **Dessin du néant** : dans `tools/vfx/element_void.py`, un trou noir s'ouvre au-dessus de la Déchireuse (côté ciel, `Rise`). L'énergie des tranchants court vers la pointe, se recourbe et y tombe en spirale ; des éclats de roche noire, plus lourds, suivent le même courant ; sous la lame, il se défait en volutes. Le dedans de la lame est plein d'énergie : de dos, on la voit par la tranche, et les deux tranchants flotteraient sinon de chaque côté. 42 images en 2,6 s, sur 7 planches.
- **Dessin du fer de forge** : dans `tools/vfx/element_iron.py`, une onde de chaleur par seconde parcourt le tranchant du Fendoir de Fer, de la garde à la pointe. Là où elle passe, le bord blanchit et crache des étincelles, qui retombent et éclatent en étoile. L'air chaud longe la lame, monte au dos et s'enroule : orange jeune, fumée brune en vieillissant. À la différence des trois lames de feu, pas de langues de flamme. 36 images en 2 s, sur 6 planches. La texture du fer est peinte assortie (`iron_paint` dans `tools/blades/designs.py`) : dos sombre martelé, ventre rougi, nervures qui remontent du tranchant jaune. Elle est fixe, seule l'onde autour bouge.
- **Dessin de l'énergie du Titan** : dans `tools/vfx/element_titan.py`, une pulsation par boucle (2,25 s) part de la garde du Couperet du Titan et file vers la pointe. Sur son passage, les deux bords blanchissent, l'énergie jaillit en filaments déchirés, des éclats sautent et seize blocs de roche sont poussés au large, puis reviennent en se balançant. Les blocs sont de vrais solides à facettes : gris du côté du ciel, rougis du côté de la lame. Sous la lame, l'énergie file vers la pointe : si elle pendait, on croirait voir du sang couler. 36 images sur 6 planches. Texture assortie (`titan_paint` dans `tools/blades/designs.py`) : plaques de roche sombre, fissures ardentes, tranchant en fusion.
- **Dessin du tourbillon du Colosse** : dans `tools/vfx/element_colossus.py`, le sable est un vrai volume (angle autour du manche, distance, hauteur), dessiné tranche par tranche du fond vers l'avant. Deux bras montent en hélice et font un demi-tour par boucle de 3 s ; des blocs jumeaux se relaient pour que la boucle soit exacte sans tourner trop vite. Comme tout est rond autour du manche, la même scène est vue de côté et en bout de lame (`End`), et le passage de l'une à l'autre se fait tôt. 48 images par vue, sur 4 planches chacune. Texture assortie (`colossus_head` dans `tools/blades/designs.py`) : pierre taillée, joints noirs, l'or dans la grande fissure et le fil.
- **Dessin de la comète lunaire** : dans `tools/vfx/element_lunar.py`, une tête en étoile fait le tour du croissant en 3 s sur une orbite penchée. Sa queue est faite de 130 fils, chacun étant la trace laissée par la tête, élargie puis effilochée avec l'âge ; elle couvre les trois quarts du tour, donc jamais un cercle fermé. Même scène vue de côté et en bout de lame (`End`). 48 images par vue, sur 4 planches chacune. Texture assortie (`lunar_moon` dans `tools/blades/designs.py`) : pierre de lune laiteuse, cratères groupés au ventre, veines blanches, métal doré.
- **Dessin de la voie lactée** : dans `tools/vfx/element_star.py`, deux rivières ondulent de la garde à la pointe. Chaque pixel est rangé sur la rivière (chemin parcouru, écart au milieu) : nuages et étoiles suivent donc les courbes. Au creux des virages, où deux morceaux sont à égale distance, on fait la moyenne de leurs chemins, sinon le dessin se casse. Les constellations sont inventées et se dessinent trait par trait. 42 images à 14 par seconde (3 s), 7 planches. Textures assorties (`star_blade`, `star_grip` dans `tools/blades/designs.py`) : nuit étoilée, constellation sur toute la lame, tranchant d'or fondu.
- **Dessin de l'éclipse** : dans `tools/vfx/element_eclipse.py`, tout part de la lune. Le feu et l'ombre suivent des spirales de sens contraire ; l'ombre repasse devant le feu du côté du manche. 45 images à 15 par seconde (3 s), 5 planches. Le dessin est rond autour de la lune : les mêmes planches servent en bout de lame (`End`), où l'on voit l'éclipse entière. Hache assortie (`eclipse_head`, `eclipse_handle`, `eclipse_moon` dans `tools/blades/designs.py`) : croissants d'or en fusion, lune bombée à cratères.
- **Dessin du souffle d'argent** : dans `tools/vfx/element_silver.py`, huit rubans se relaient. Chacun est un faisceau de 34 fils posés en travers d'une spirale allongée ; sa largeur passe par zéro quand il se tourne, ses bords se croisent. Il part de la garde et s'éteint dans la pointe : un trait ouvert, jamais un cercle. Une fois par boucle, un éclat file sur le tranchant et embrase l'étoile de la pointe. 54 images à 18 par seconde (3 s), 3 planches. Textures assorties (`silver_blade`, `silver_grip` dans `tools/blades/designs.py`) : acier sombre, trempe en vagues, tranchant d'argent.
- **Dessin de la réfraction** : dans `tools/vfx/element_prism.py`, une lumière blanche court dans la lame, frappe son cœur et s'y décompose : un éventail de faisceaux, une couleur par angle. Les cristaux sont de vrais prismes à six pans, calculés en 3D ; chacun étincelle quand l'onde de lumière l'atteint. 42 images à 14 par seconde (3 s), 7 planches. Textures assorties (`prism_crystal`, `prism_grip` dans `tools/blades/designs.py`) : facettes arc-en-ciel aux teintes du halo, tressage violet à losanges nacrés.
- **Dessin de la brise** : dans `tools/vfx/element_dojo.py`, huit souffles se relaient, chacun un large coup de pinceau de 64 poils le long d'une spirale ouverte. Les fleurs et les pétales sont calculés en 3D, en coupe, avec un contour rose foncé pour rester lisibles sur l'herbe. 45 images à 15 par seconde (3 s), 3 planches. Le plan du dessin est droit et la lame courbe : `Bend.Depth` vaut la moitié de la courbure, sinon la lueur dépasse du côté du dos. Textures assorties (`dojo_oak`, `dojo_grip` dans `tools/blades/designs.py`) : chêne veiné, tressage noir à losanges d'or, viroles dorées.
- **Dessin du vent des crêtes** : dans `tools/vfx/element_ridge.py`, deux nuées de fumée brune longent le dos et le ventre du kukri. Des filaments de feu étirés dans le sens du vent y courent. Les feuilles mortes sont calculées en 3D. Le dessin connaît la silhouette de la lame : `Spine` garde son haut du côté du dos et l'aplatit quand la lame est vue de biais. Il est découpé au ras de la lame, car son plan passe parfois devant elle. 48 images à 16 par seconde (3 s), 4 planches. Textures assorties (`ridge_steel`, `ridge_grip` dans `tools/blades/designs.py`) : acier martelé, chaîne de montagnes dorée en relief, biseau rougi de forge, cuir brun lacé.
- **Dessin du dragon** : dans `tools/vfx/element_wyrm.py`, le dragon d'or est calculé en 3D. Son corps est une spirale de sphères gardées dans un tampon de profondeur, qui tourne d'un tour par boucle autour de l'axe de la lame. Les écailles, le ventre tourné vers la lame et la crête tournée vers l'extérieur suivent son relief. La tête, de profil, fait le tour de la pointe et souffle une flamme une fois par boucle. Deux calques : derrière la lame, tout ce qui est dessiné (flammes, lueur, étincelles, dragon), découpé au ras de la lame ; devant la lame (`Over`), seulement les parties du dragon tournées vers la caméra. 48 images à 16 par seconde (3 s), 6 planches par calque. Textures assorties (`wyrm_blade`, `wyrm_grip` dans `tools/blades/designs.py`) : cadre d'or ciselé, cœur d'écailles d'émeraude serties d'or, fils blancs aux tranchants, ailes de la garde en or.
- **Lame en travers du manche** (`Mount`, faux) : le dessin est couché le long de la lame et son haut reste du côté de son dos. De dos, le joueur voit cette lame par la tranche : un second dessin du même feu, au même instant, vu en bout de lame (`End`, 3 planches), prend le relais en fondu selon l'angle de la caméra.
- **Sens du ciel** (`Rise`) : pour le feu, le jeu retourne l'image quand la lame change de côté. Les flammes montent et la lave coule toujours vers le bas, sauf quand la lame est presque verticale.
- **En main** (`Shared/BladeAura`) : la nappe est tournée vers la caméra, juste derrière la lame qui reste nette. Elle est faite de 8 tronçons (un seul pour une matière transparente sur une lame droite, neige, foudre et vent : la lueur se doublerait en bandes sombres à chaque joint) : elle suit la cambrure (`Bend`) et sa pointe traîne un peu quand la lame bouge (`Lag`, 5° au plus, seulement de côté à l'écran).
- **Réaction au geste** (`Motion` dans `Config/BladeAuras`, une base commune et les écarts de chaque lame) : demandée par Chouaib le 12 déc., une aura ne reste jamais figée sur l'arme. C'est toujours le même dessin, avec de l'inertie :
  - **élan** : la pointe est une masse au bout d'un ressort. Elle traîne derrière la lame, la dépasse quand elle s'arrête, puis revient ;
  - **vent** : en course et au saut, la matière se couche à l'opposé du déplacement ;
  - **frappe** : le dessin s'allonge vers la pointe, s'anime plus vite, et sa lumière monte ;
  - **deux lumières** : leur traînée raccourcit dans une frappe, sinon elle dessine des cercles.
- **Dans le menu** (`UI/AuraSprites`) : les mêmes images, couchées derrière l'aperçu.

Fait : l'**eau** (Lame des Marées, validée le 11 déc.) et la **glace** (lame gauche des Jumelles Givre-Braise, validée le 11 déc.) ; le **feu** (lame droite des Jumelles) et le **feu avec lave** (Croc de Braise, Tranche-Volcan), validés le 11 déc. ; la **neige** (Hache du Nord), validée le 11 déc. ; la **foudre** (Rail du Tonnerre), validée le 11 déc. ; le **vent** (Crocs du Vent), validé le 11 déc. Les six matières de la planche sont faites.

En cours (références du 11 déc., `lames-14-a.webp` et `lames-14-b.webp`) : les 14 autres lames, une par une, avec la même méthode. La **Faux Spectrale** est validée (11 déc.). Le **Kunaï de l'Ombre** aussi. La **Déchireuse du Néant** aussi. Le **Fendoir de Fer** aussi, avec son fer repeint. Le **Couperet du Titan** aussi. La **Bipenne du Colosse** aussi. La **Serpe Lunaire** aussi. La **Forgée-des-Étoiles** aussi. La **Hache d'Éclipse** aussi. Le **Wakizashi d'argent** aussi. La **Lame Prisme** aussi. Le **Bokken du dojo** aussi. Le **Kukri des Crêtes** aussi. Le **Croc du Wyrm Ancien** aussi, avec son dragon qui tourne en 3D autour de la lame. Les 14 lames sont faites.

**Production** :
- les textures 2D (arcs, éclairs, vagues, fissures) se font via Ropilot `generate_vfx_texture`, en style trait d'encre épais et dans les couleurs ci-dessus ;
- les particules et les Beams sont assemblés dans `ReplicatedStorage/Assets/VFX/Blades/<Id>/` (dossiers `Trail`, `Arc`, `Impact`, `Signature` ; l'aura vient de `Config/BladeAuras`) ;
- le `CinematicController` lit la lame équipée et le palier, puis joue les couches correspondantes. Il ne doit jamais y avoir de VFX codé en dur pour une lame précise.

**Moment « nouvelle lame »** : à l'achat, petite cinématique de 3 s dans le hub. La lame tourne devant la caméra sur fond de rayons de sa couleur, avec son nom en grand et son son signature. C'est un moment fort de la progression, il doit être fêté.

## 3 ter. Traînées de personnage

Gagnées dans l'Index (doc 02 §13). **Des objets, pas de bande** (décision de Chouaib du 15 déc., après un premier essai avec trois bandes de couleur) : en courant, le joueur sème derrière lui de petits objets en briques de son biome (pétales, bananes, flocons, crânes, sucettes…), quatre modèles par biome tirés au hasard. Selon le biome ils retombent, flottent ou montent (`Drop`). Ils sortent à partir de 5 studs/s, au rythme plein à la vitesse de marche, et s'arrêtent quand une séquence prend la caméra, quand le joueur est caché sur l'écran ou téléporté.

Réglages : `Config/TrailLooks`. Dessin : `TrailController`. Images : `python tools/ui/trail_sprites.py <sortie>` (une planche 2 × 2 par biome et les icônes de l'Index) ; un objet est un dessin en lettres, une lettre par brique.

## 4. Liste des SFX à trouver

Source principale : **Creator Store de Roblox, onglet Audio** (gratuit et déjà autorisé). Compléments : Freesound.org (licence CC0 uniquement), jsfxr pour les sons d'UI.

**Fabriqués à partir de packs** (13 déc. 2026) : « 400+ Sounds Pack » de Chequered Ink (https://ci.itch.io/400-sounds-pack, licence CC0). Les packs vont dans `refs/sons/packs/` (hors dépôt) et `tools/sfx/build_sounds.py` assemble chaque son (découpe, hauteur, filtres, niveau commun) dans `refs/sons/pret/`. Interface, base, mannequins et mouvements d'entraînement (47 fichiers) : versions choisies à l'écoute par Chouaib. Chaque matière de mannequin a **deux** sons de choc, joués en alternance (`Others` dans `Config/Sounds`) ; par-dessus, `train_impact` ajoute un coup puissant en **trois** versions qui tournent, au volume 0,35 (« doux », choisi par Chouaib). La hauteur de ces coups varie de ±6 % (`Vary`) pour ne pas sonner comme une mitraillette.

**Pas de métal entre les coups** (demande de Chouaib) : pendant les déplacements de l'entraînement, la lame rangée, dégainée, rattrapée ou secouée est muette ; `blade_sheathe`, `blade_draw`, `train_flick` et `train_wave` restent en réserve dans `Config/Sounds`.

**Bruits de pas** (13 déc. 2026) : la boucle « plastique » de Roblox est muette. `FootstepController` joue `step_grass` à chaque fois qu'un pied se pose (un pas toutes les 0,17 s à la vitesse du jeu), pour tous les joueurs et sur tous les sols : **huit** pas pris dans un vrai enregistrement de course dans l'herbe, « Panicked Running Footsteps on Grass » de sillygrizzlies (https://freesound.org/people/sillygrizzlies/sounds/635052/, licence CC0), au volume 0,13 (réglé en jeu par Chouaib, très bas). Source rangée dans `refs/sons/packs/Freesound/` (hors dépôt).

**Capture : la partition** (14 déc. 2026, demande de Chouaib : des sons d'anime, épiques et impactants). De la jauge à la révélation, tout est dans `Config/SoundCues`, joué par `CuePlayer` (toujours appelé par `SoundController:Play`) :
- **Un grand moment est un empilement** de 3 à 8 sons joués ensemble : le claquement, le corps, la sous-basse, la traîne. Environ 90 sons de la banque gratuite de Roblox (Pro Sound Effects, APM), utilisés par leur ID : rien à publier.
- **Le silence avant le coup** (`Hush`) : tout se tait quelques centièmes de seconde, puis l'impact tombe. C'est lui qui rend le coup énorme : ne pas le remplir.
- **Ce qui monte s'arrête pile sur l'impact** (`Land` dans la source, `lead` à l'appel) : élan du saut, vol, rouleaux, charge de la lame, éclosion.
- **Graduation** : 4 décollages selon la distance, 3 forces de coup aux rouleaux, 3 explosions selon la rareté de la lame, une révélation par rareté. Chaque matière de lame (feu, glace, foudre, ombre…) a sa marque et son explosion.
- **Mixage** : impacts, espace (écho et réverbération) et fonds sont séparés ; les fonds s'effacent sous les impacts, puis un limiteur empêche la saturation. Le volume final se règle après le limiteur, à part pour les attaques et pour le reste (`Mix.Volume.Attack` 0,55 et `Rest` 0,75 depuis le 14 déc. : Chouaib les trouvait trop fortes). Chaque son est ramené à la même force grâce à sa mesure (`Peak`). Tout se règle dans `SoundCues.Mix`.
- Les traînes sont raccourcies (`For`) : sans cela les graves s'empilent et plus aucun coup ne ressort.

| Catégorie | Sons |
|---|---|
| UI | `ui_click`, `ui_hover`, `ui_open`, `ui_close`, `purchase_success` (caisse + pièces), `error_buzz`, `unlock_popup`, `toast` |
| Plateforme | `gauge_tick`, `gauge_stop`, `perfect_ding` ; `mode_switch` reste dans `Config/Sounds` |
| Lancer | `throw_whoosh`, `throw_flight` (boucle), `flight_rise`, `rebound_prompt`, `rebound_hit`, `slash_1` à `slash_3`, `slash_heavy`, `slash_finisher` |
| Sniper | `jump_charge`, `jump_glint`, `jump_crack`, `jump_go_1` à `jump_go_4`, `flight_wind` (boucle), `flight_rise`, `focus_enter`, `focus_drone` (boucle), `focus_heart`, `focus_beat`, `hover_tick`, `focus_hop`, `target_lock` |
| Rouleaux | `reel_drop`, `reel_spin` (boucle), `dice_land`, `luck_leap`, `luck_hit` à `luck_hit_3`, `luck_dud`, `luck_rise`, `luck_total`, `luck_big`, `luck_cut` |
| Scènes de lancer | `scene_…` (dégainer, charge, départ, vol, traversée, rafale, atterrissage, explosion) et `<matière>_mark` / `<matière>_blast` |
| Œuf | `animal_fall`, `animal_land`, `animal_poof`, `egg_pop`, `egg_tense`, `egg_relax`, `egg_shake_1/2/3`, `rank_up`, `hatch_impact`, `hatch_blast`, `nature_in`, `mutation_reveal`, `reveal_Common` … `reveal_Mythic`, `reveal_Exotic`, `reveal_Ethereal`, `catch_toast`, `catch_lucky` |
| Base | `coin_tick` (très discret), `step_grass` (pas dans l'herbe), son de coup de la lame (colonne « Sons » du §3 bis) + `dummy_hit_<matière>` (paille, bois, bambou, pierre, métal, cristal, bronze, magma) + `train_impact` à chaque coup, `train_bubble` (la bulle éclate au clic ; son apparition joue `toast`), `dummy_upgrade`, `dummy_slide` (poussée du mannequin sur son rail), `dummy_bump` (arrivée en bout de rail), chorégraphie d'entraînement : `train_dash` (ruée), `train_land` (réception), `blade_throw` (lame lancée), `blade_catch` (rattrapée, préparation au lancer seulement), `place_animal`, `sell` |
| Animaux | 1 cri court par espèce (ou 4 cris génériques pitchés : petit / moyen / grand / géant) |
| Musique | 1 boucle hub joyeuse, 1 boucle par biome (ou 1 commune), 1 stinger de victoire |

Volumes de départ : UI 0,4 · capture et révélation : `SoundCues.Mix` · musique 0,25 (baissée à 0,1 pendant la cinématique).
