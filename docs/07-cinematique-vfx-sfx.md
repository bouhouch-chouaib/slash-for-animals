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
| 2,4 | **U** l'image s'ouvre : jauge 0–25, « CLIQUE POUR LANCER ! », choix `LANCER` / `SNIPER` et RETOUR glissent de la droite (0,25 s), mur rouge « RANGE MAX » dans le couloir : voile qui s'efface vers le haut, bandes en biais qui défilent, trait lumineux au sol et le long des falaises. |
| ≈ 2,8 | Le curseur part en aller-retour et accélère dans la zone 20–25 (dorée, étroite). **S** tic léger quand il passe 20. |
| clic | La lame s'arrête et prend son élan. **S** `gauge_stop`. Dès la réponse du serveur, **V** elle tranche le bambou à la valeur obtenue, le haut glisse et tombe, des feuilles volent. **S** `gauge_cut`. Si g > 20 : **U** « EXCEPTIONNEL ! » (doré, pop) + **V** `PerfectBurst` (la pointe dorée saute, rayons, étoiles) + **S** `perfect_ding`. Détail : doc 04 §5. |

### B1. Mode LANCER (≈ 4,5 à 9 s avant l'impact, selon la lame, la jauge et la distance)
| t | Événement |
|---|---|
| 0,0–2,0 (3,6 avec 8 dés) | **Rouleaux de chance** (voir C1, rythme rapide ; l'élan dure au moins 1,9 s et s'allonge avec le nombre de dés, compté par le serveur) pendant que le joueur arme. Ici il n'y a ni bandes cinéma ni PASSER : ils arrivent à l'impact, avec l'attaque. |
| après les rouleaux | **Le geste** : quatre variantes selon la lame et la jauge, voir le tableau plus bas. |
| le vol | **C** plans de la variante, avec la lame ou au bord de son trajet. **V** croissants brossés qui tournent autour de la lame, traînée unie de sa couleur, traits de vitesse. **S** `throw_flight`. À chaque frontière de biome : **U** bandeau du biome + **S** `biome_chime` ; 0,5 s avant l'arrivée, celui du biome de destination (`Launch.Show.Banner`). |
| fin de course | **REBOND** (si proposé, 25 %) : la lame heurte un rocher, **C** ralenti 25 %, **U** gros bouton « REBOND ! » qui pulse 2,0 s + anneau de chrono. **S** `rebound_prompt`. Pressé → **S** `rebound_hit` + étincelles, la lame repart 0,6 s plus loin. Pas pressé → elle retombe. |
| impact | La lame fond sur l'animal (espèce tirée par le serveur, créé à cet endroit) et joue sa technique. → **C1 Attaque**. |

**Lancer : quatre variantes (14 déc. 2026)**. Depuis le 17 déc., c'est la **lame et la jauge** qui choisissent (`Launch.ShowTiers`, `02` §8), comme pour le décollage du Sniper. Le palier 5 garde la quatrième : c'est l'attaque qui y change.

| Palier | Dès la lame (jauge 15 à 20) | Geste | Corps | Caméra du geste | Vol | Effets |
|---|---|---|---|---|---|---|
| 1 **Jet sec** (`Snap`) | 1 | 0,6 s | Un pas, le bras part | Elle passe devant lui, de côté | En cloche, 1 plan derrière la lame | Quelques éclats, une onde |
| 2 **À pleine jambe** (`Heave`) | 6 | 1,05 s | Lame qui traîne au sol, jambe levée, grand pas | 2 plans au ras du sol | 3 plans : derrière, de profil, derrière | Couronne de dalles, double onde, anneau autour de la lame |
| 3 **Toupie** (`Cyclone`) | 11 | 1,7 s | Enroulé sur lui-même, puis deux tours et demi | 4 plans, dont un gros plan sur la lame | 5 plans ; elle plonge et rase le canyon | Deux couronnes, arcs d'énergie, **étoile d'impact** de la lame (0,16 s), ondes traversées, sol soulevé derrière elle |
| 4 **Le ciel** (`Skyfall`) | 16 | 2,6 s | Lame dressée, il s'enfonce, saute en vrille et la jette d'en haut | 5 plans, dont un sur les yeux | 6 plans ; elle rase le canyon en serpentant | Trois couronnes, dalles qui flottent, **colonne de lumière**, étoile d'impact, trois anneaux, terre et poussière arrachées |

Chiffres : `Config/LancerTiers` (geste au format de `DashTiers`, joué par DashController ; vol joué par `ThrowController/BladeFlight`) ; poses : `Config/LancerPoses`. Le serveur choisit le palier et compte le geste et le vol : la prise ne change pas. La couleur des effets est celle de la lame. La caméra reste dans le canyon, sous les arches. Entrer dans un biome fait une onde, une secousse et un coup de champ, de plus en plus forts. Arrivée : la scène de la lame (C1) commence au vol, sans le joueur ; la lame peut s'éveiller comme en Sniper. Le sol n'est soulevé que dans le couloir : sur la plateforme, la poussière passait dans la caméra et blanchissait l'écran. Les autres joueurs ne voient pas encore ce lancer.

**Élan de la lame lancée** (25 déc. ; refait sans encre le 28 déc. 2026 ; `LancerTiers.Aura` et `Flight.Aura`, `ThrowController/BladeAuraFx`) : trois croissants brossés et une vrille blanche tournent autour de la lame, à sa couleur. Ils s'allument dans la main pendant le geste, éclatent quand la lame part, puis filent avec elle. Mêmes formes 3D que les attaques (`CinematicController/Toon`), donc un seul langage du lancer à l'impact. Autour d'une grande lame l'élan reste serré, pour ne pas cacher le couloir. Au premier palier, la caméra est plus près et le couteau plus grand.

### B2. Mode SNIPER (≈ 3 s de vol, puis visée sans limite de temps depuis le 17 déc.)
| t | Événement |
|---|---|
| élan (0,65 à 2,1 s) | **Élan et départ** : quatre variantes selon la lame et la jauge, voir le tableau « Décollage » plus bas. |
| 0,3–1,4 (plus long si c'est loin) | **Silhouette de vol** : presque à plat, bras en arrière, jambes jointes ; la vitesse monte puis retombe. **C** derrière/au-dessus, léger roulis. **V** `SpeedLines`, traînée courte, vent plus discret qui s'efface quand il ralentit. **S** `wind_loop` qui monte. Bandeaux des biomes traversés, puis de celui d'arrivée ; le texte du mur rouge est caché. |
| fin du vol | **Mode concentration** : image figée 0,16 s, **V** trait de lame en biais (−18°) sur fond d'encre, les deux moitiés s'ouvrent sur la 1ʳᵉ personne ; **C** le champ arrive large et se resserre. Les animaux du couloir continuent à leur vitesse. **V** crépuscule, un projecteur et un cercle de rareté par animal à portée, le mur rouge au fond, colonne de lumière dès Épique, lignes d'encre sur les bords. **S** `focus_enter`. **U** « CHOISIS TA PROIE ! » + chrono 7 s autour du réticule + `RarityTag`. 3 dernières secondes : rouge, battement, **S** `focus_beat`. |
| survol | **C** zoom de lunette (champ × 0,84) centré sur le pointeur. **V** contour de rareté, deux griffes de lame qui se referment, cercle au sol qui accélère. **U** carte : nom, « 1 sur N », revenu, « NOUVEAU ! ». **S** `hover_tick`. Mobile : le viseur se colle à l'animal le plus proche du doigt (aimant 80 px) ; relâcher verrouille. Animal au-delà du mur : **V** silhouette et viseur rouges, **U** « TROP LOIN ! » au-dessus du viseur ; clic : **S** `error_buzz`, le message se secoue. |
| clic | 0,85 s. **V** image d'impact 0,14 s (deux tons à la couleur de la rareté, proie blanche, puis l'inverse), griffes qui claquent (le trait de lame en travers de l'écran est retiré, demande du 13 déc.) ; **C** fond sur la proie en 0,16 s, secousse ; les autres tombent dans l'ombre, ceux qui la cachent s'effacent. **U** son nom en grand, sans fond. **S** `target_lock`. Fin du chrono : le viseur saute 9 fois d'un animal à l'autre en ralentissant, puis même chose, avec **U** « AU HASARD ! » dans le bandeau. → **C1 Attaque**. |

**Décollage : quatre variantes (13 déc. 2026)**. Depuis le 17 déc., c'est la **lame et la jauge** qui choisissent (`Launch.ShowTiers`, `02` §8) ; le palier 5 garde la quatrième. La durée du vol, elle, suit toujours la distance : au plus grand dès la fin de la Jungle (`Launch.Lane.ShowZones`), puis jusqu'à 1,5 s de plus au Paradis (`FarSeconds`).

| Palier | Dès la lame (jauge 15 à 20) | Élan | Caméra | Corps et lame | Sol, lumière, air |
|---|---|---|---|---|---|
| 1 **Pas éclair** (`Quick`) | 1 | 0,65 s | Un seul plan serré dans son dos, sans coupe | Petit appui, lame tirée le long de la jambe | Quelques fissures et éclats, un peu de poussière |
| 2 **Grand bond** (`Heavy`) | 6 | 0,9 s | Descend au ras du sol, du côté opposé à la lame | Accroupi, poing au sol, lame tendue derrière | Couronne de dalles, onde au sol et onde traversée |
| 3 **Éclair supersonique** (`Supersonic`) | 11 | 1,35 s | Gros plan sur la main et la garde, puis les pieds | Dégaine bas, corps qui tremble, vol lame pointée | Cratère à deux couronnes, arcs d'énergie, **image en deux tons** à la couleur de la lame à l'impact, cône de Mach |
| 4 **Cataclysme** (`Cataclysm`) | 16 | 2,1 s | Visage, puis travelling le long de la lame, puis plan large sur le cratère ; reste 0,34 s au sol après le départ | Lame levée devant le visage, puis il s'enfonce dans le sol | Cratère à trois couronnes et fond noir, éclats qui flottent, lame qui s'illumine, **colonne de lumière**, double onde de choc, aura en vol |

Chiffres propres à chaque variante : `Config/DashTiers` ; ce qui est commun (poses, matières, textures) : `Config/DashConfig`. La couleur des effets est celle de la lame équipée (`BladeAuras`) ; sans lame, ils sont blancs et la main reste vide. Le serveur choisit le palier et compte l'élan : le point d'arrivée et le résultat ne changent pas. Si le perso meurt ou disparaît pendant le saut, tout s'arrête et la caméra est rendue. Les autres joueurs voient le décollage sans les plans de caméra ni l'image noir et blanc, puis le perso disparaît au loin jusqu'à son retour au plot. La vrille en l'air a été retirée (décision de Chouaib). Textures : `tools/vfx/dash_textures.py` et `tools/vfx/dash_tier_textures.py`. Les images sont dessinées presque invisibles devant la caméra pendant l'élan : sans ça, Roblox montre des rectangles blancs le temps de les charger en grand.

**Jamais de lame à l'écran pendant la visée** (25 déc., demande de Chouaib) : le joueur, sa lame, son aura et sa traînée sont cachés jusqu'à ce que la caméra quitte ses yeux pour l'attaque.

**Visée refaite le 13 déc. 2026** : tout est réglé dans `Config/SniperFocus`. L'ambiance passe par `LightingController:SetMood` (lumière basse et presque neutre, pour que les animaux gardent leurs vraies couleurs) et reste pendant les rouleaux de chance ; les couleurs du biome reviennent quand le joueur plonge. Un animal petit ou loin est grossi pendant la visée, jusqu'à 1,9 fois, puis reprend sa taille. Les lumières s'allument dès le décollage, sinon Roblox les fait apparaître par morceaux. L'`EqualizerEffect` et les boucles `wind_loop` / `heartbeat_loop` viennent à l'étape 11. Après le verrouillage, le joueur fond sur l'animal, qui est seulement présenté (nom, rareté, cote) : les rouleaux et l'attaque sont arrivés à l'étape 6 (C1).

### C1. Rouleaux de chance et attaque (commun ; durée selon le palier)
| t | Événement |
|---|---|
| 0,00–0,30 | **U** bandes cinéma (0,25 s), l'écran s'assombrit. La **machine à chance** tombe du haut et s'écrase (**S** `reel_drop`). Total affiché : « x1 ». |
| 0,35 | Les rouleaux reculent puis partent ensemble, chiffres filés par la vitesse (**S** `reel_spin`). |
| 0,95, puis toutes les 0,46 s | **Un rouleau s'arrête** : il dépasse et revient, éclair blanc, lampe allumée, la machine encaisse (**S** `dice_land`). Le dernier se fait attendre 0,4 s de plus. |
| + 0,24 s après chaque arrêt | **La multiplication** : le chiffre bondit hors de sa fenêtre (« x5 », avec traînée) et percute le total, qui s'écrase, grossit et grimpe jusqu'au nouveau produit ; étoile, onde, éclats, lignes de vitesse sur les bords, secousse et son plus aigu à chaque fois (**S** `luck_hit`). Un « x1 » frappe mollement. EXCEPTIONNEL : un jeton doré « x2 » claque à droite 0,5 s après le dernier rouleau et multiplie à son tour. |
| + 0,5 s | **Total** jeté au centre, en très grand, sur une étoile plein écran à ses couleurs (0,165 s) ; la machine dégage par le bas (**S** `luck_total`, ou `luck_big` dès 10). Il se lit 0,85 s, puis il est tranché en deux. En Lancer, il remonte en haut de l'écran et y reste. |
| 2,9 (1 dé) à 5,2 (8 dés) | **Attaque** selon le palier calculé par le serveur (`02` §8) : |
| palier 1 (~1,0 s) | Un coup du set. **V** croissant brossé couleur de la lame. **S** `slash_1`. |
| palier 2 (~2,0 s) | 3 coups enchaînés (alternance gauche/droite/haut), **C** micro-secousses, arrêt sur image 0,3 s au dernier. **S** `slash_1..3` puis `slash_heavy`. |
| palier 3 (~2,3 s) | Rafale de coups, sans nom de technique à l'écran (décision de Chouaib, 13 déc.). **V** effet signature de la lame (§3 bis). **C** caméra qui tourne autour de l'action. **S** son signature. |
| palier 4 (~3,9 s) | Ralenti extrême, **V** l'écran se fend en deux, fond de rayons à la couleur de la lame, technique signature en version longue. **S** silence 0,3 s puis impact énorme + chœur. |
| fin de l'attaque | **Coup final** : **C** arrêt sur image 0,4 s, FOV −10. **V** grand croissant blanc brossé en diagonale à travers tout l'écran, l'animal devient blanc 0,1 s et **disparaît dans un nuage de fumée** (blocs biseautés blancs qui gonflent, s'écartent, montent et rapetissent en 1,5 s ; décision du 28 déc. 2026). **S** `slash_finisher` puis `voxel_shatter`. |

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
| Le départ | Image figée, étoile d'impact aux couleurs de la lame derrière lui |
| Le vol | La caméra est aspirée derrière la lame, traînée de feu, traits de vitesse |
| L'impact | Elle traverse l'animal : étoile, croissant et anneaux brossés, puis elle se plante derrière lui |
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

**Style des coups (28 déc. 2026, remplace les images d'impact à l'encre du 14 déc.)** : Roblox a classé deux fois le jeu « sang léger » à cause des taches et des gouttes d'encre. Plus aucune encre, tache, goutte ni éclaboussure. Tout est fait de **formes 3D nettes** (`ReplicatedStorage/Assets/Vfx`, dessinées par `tools/vfx/toon_meshes.py`, jouées par `CinematicController/Toon`) :

| Rôle | Forme |
|---|---|
| L'élan | croissants brossés et vrille autour de la lame, ruban blanc derrière elle |
| Le contact | étoile à pointes et cœur blanc, un court arrêt sur image |
| La coupe | un grand croissant brossé, plus large que l'animal |
| L'onde | anneaux brossés au sol et en travers du vol |
| L'animal sonné | petites étoiles à quatre branches au-dessus de sa tête |
| La poussière et la fumée | nuages en **blocs biseautés**, ombres bleu lavande |

Règles : traits à **bords brossés, jamais cernés de noir** ; une couleur A (la lame) et une couleur B claire (l'étoile), dans `Config/Impacts.Blades` ; le contact ne laisse rien sur l'animal ni au sol ; une forme disparaît en s'amincissant, jamais en fondu ; pas de briques ni de cubes qui volent. Les moments (qui part quand, taille, durée) sont dans `Config/Strikes`, les coups de caméra dans `ThrowScene/Impact`. Contrôle : une image arrêtée au hasard ne doit jamais pouvoir passer pour une blessure.

**La lame ne reste jamais dans l'animal.** Au moment du coup, sa pointe s'arrête au contact, cachée par l'étoile ; ensuite elle passe à côté et se plante plus loin, du côté opposé à la caméra (`Throws.Flight.Aside` et `Touch` ; à l'arrêt : `Apex.Stop.Gap`, `Diamond.Stop.Gap`). Les copies de lame (Kunaï, Prisme) s'arrêtent autour de lui, la pointe à distance. Les teintes posées sur l'animal sont claires et froides (lilas, bleu), jamais brunes ni roses. Un pic qui passe entre la caméra et l'animal s'enfonce dans le sol (`Throws.Elements.Spikes.Sink`), et une étoile ne remplit jamais tout l'écran (`Strikes.Room`).

**Auras des lames** : les nappes dessinées en rouge, en brun ou en encre (`BladeAuras.Quiet`) restent en main dans le lobby et au shop, mais s'éteignent à l'entraînement et pendant les attaques.

**Les 19 autres lames (mode Sniper, pas encore en vente)** : mêmes plans. Certaines ajoutent **le présage**, après l'impact : la caméra se lève vers le ciel, où la technique apparaît (lune, éclipse, galaxie, porte du ciel). Durées pour une prise commune, hors rouleaux ; plus longues sur une grosse prise ou si la lame s'éveille.

| Lame | L'élan | Le trajet | Ce qui arrive à l'animal | Durée |
|---|---|---|---|---|
| Hachette du bûcheron | Au-dessus de la tête | Culbute, se plante derrière lui | Le sol se fend, éclats de bois | 3,8 s |
| Kunaï de l'Ombre | Pointe à côté de l'oreille | Droit, se plante derrière lui | Des doubles d'ombre surgissent de partout et l'encerclent, pointes vers lui, croissants violets | 4,2 s |
| Kukri des Crêtes | Ramené en travers du corps | À plat, revient | Des crocs de roche sortent en cercle, feuilles d'automne | 4,3 s |
| Hache du Nord | Au-dessus de la tête | Culbute, se plante | Un cercle de pics de glace l'enferme, il gèle | 5,1 s |
| Lame des Marées | Lame devant lui | Droit, se plante derrière lui | L'eau tourne autour de lui, un geyser le soulève | 5,1 s |
| Serpe Lunaire | De côté | Tourne autour de lui et revient | Une lune géante descend du ciel | 5,6 s |
| Fendoir de Fer | Au-dessus de la tête | Monte hors de vue, retombe sur lui | Le sol s'ouvre en couronne, étincelles | 5,1 s |
| Couperet du Titan | Au-dessus de la tête | Pareil, en géant | Une faille court sous lui, hérissée de roche violette | 5,3 s |
| Rail du Tonnerre | Contre la hanche | Six passages en zigzag, trop vite pour l'œil | La foudre tombe coup après coup | 5,2 s |
| Bipenne du Colosse | De côté | Toupie géante, revient | Une tornade de sable l'emporte | 5,3 s |
| Tranche-Volcan | Au-dessus de la tête | Se plante | La lave jaillit autour, puis sous lui | 5,3 s |
| Faux Spectrale | De côté | Tourne autour de lui | Les âmes sortent, il devient fantôme | 5,9 s |
| Jumelles Givre-Braise | Les deux bras ouverts | Les deux se croisent en lui | Cercle de feu et pics de glace ensemble | 5,5 s |
| Crocs du Vent | Les deux bras ouverts | Les deux tournent et reviennent | Un cyclone le soulève très haut | 5,5 s |
| Lame Prisme | Lame devant lui | Droit, se plante | Sept lames de couleur convergent et s'arrêtent autour de lui, cristaux | 6,1 s |
| Déchireuse du Néant | Au-dessus de la tête | Se plante | Un trou noir s'ouvre, aspire tout et l'avale | 5,8 s |
| Forgée-des-Étoiles | Lame devant lui | Monte au ciel, retombe | Une galaxie tourne au-dessus, onze épées en tombent, et elle la dernière | 6,4 s |
| Hache d'Éclipse | Au-dessus de la tête | Monte couvrir le soleil, s'abat | Éclipse géante, rayons qui le clouent | 6,4 s |
| Ailes du Paradis | Ailes ouvertes, lame levée, puis au-dessus de la tête | Traverse, monte au ciel, se retourne, retombe géante | **Jugement céleste** (voir plus bas) | 13,9 s (Lancer : 9,9 s) |

**Cadrage des plans de fin** (rappel, explosion, vu de loin) : caméra à hauteur du joueur ou un peu au-dessus, presque à plat, jamais en contre-plongée. Le joueur est entier sur un côté, l'explosion est à côté de lui, pas derrière son corps, et la lumière ambiante monte (`Throws.EndLight`) pour qu'il ne soit pas une ombre. Les barres noires cachent 12 % de l'image en haut et en bas : vérifier les pieds dans le vrai jeu.

**Vu de loin** (lame éveillée, à partir de la Hache du Nord) : la technique se rejoue en géant (`Throws.Awake.Far`) : ailes, lune, trou noir, foudre, cercle de glace ; sans éruption, une colonne de lumière aux couleurs de la lame l'accompagne.

**Jugement céleste** (Ailes du Paradis, demandé par Chouaib le 16 déc. : « ultra épique, effets paradisiaques, VFX lumineux, cinématographie poussée »). Plans dans `Config/ThrowScenes`, réglages dans `Config/Heaven`, dessins dans `ThrowScene/Heaven`. Aucun nom de technique à l'écran.
1. *Yeux, main* : les yeux en bandeau, puis la garde dorée qui s'illumine.
2. *Ailes* (Sniper) : deux grandes ailes blanches bordées d'or s'ouvrent dans son dos, une auréole apparaît, la lame est levée vers le ciel ; contre-plongée qui recule.
3. *Lancer, poursuite, traversée* : il arme, lance, la caméra suit la lame ; étoile d'impact quand elle traverse l'animal.
4. *Présage* : la caméra se lève de l'animal vers le ciel, où les nuages s'ouvrent en anneau autour d'une rosace de lumière. La lame y monte, toute petite.
5. *Marque* : là-haut, au-dessus d'une mer de nuages, la lame se retourne et devient géante (`Throws.Flight.Judge`) ; ses ailes et son auréole s'ouvrent, huit lames se rangent autour d'elle, plumes et rais de lumière.
6. *Jugement* : vue plongeante derrière la lame, l'animal tout petit dans le trou des nuages ; un temps d'arrêt, puis elle tombe, lignes de vitesse.
7. *Frappe* : images d'impact avec les ailes dessinées ; la lame géante est plantée dans l'animal, la rosace s'imprime au sol, les huit lames se plantent en arc derrière lui.
8. *Rappel, explosion, vu de loin* : il reprend sa lame ailes repliées, tout explose en plumes, puis deux ailes immenses s'ouvrent de chaque côté de la colonne de lumière.

Le ciel (`Skies.Heaven`) est un ciel complet (`Plate`, le même système que le palier 5), car la caméra regarde aussi d'en haut. Arches, rochers et animaux de passage sont cachés pendant la scène, sur l'écran du joueur seulement (`Throws.Clearing`). Avec cette lame, une jauge à 15 ou plus donne le palier 5, donc l'apocalypse : cette scène se voit quand la jauge s'arrête avant 15.

Les effets (`ThrowScene/Elements`) se combinent par données : film d'aura en géant, pics, éclairs, essaim de lames, vents, faisceaux, colonne de lumière, trou noir, éruption, étincelles. Aucune image nouvelle : ils réutilisent les dessins des auras. Les vents sont des courbes de `Beam` recalculées à chaque image, en trois traits (couleur, cœur clair, filet) ; une `Trail` devient un polygone dès que le jeu rame.

Images : `tools/vfx/throw_fire.py` (mur de flammes, éruption, comète, brûlure au sol). Sons : emplacements déjà existants, à remplacer à l'étape 11.

#### Mutation Diamant : l'Impératrice (16 déc. 2026, demande de Chouaib)

« Un perso dans le style du bankai de Rukia, qui descend du ciel et choisit ton animal, avec des débris de diamants qui tournent, un truc bien épique. » Elle remplace l'attaque dès que la mutation est Diamant, quels que soient la lame et le palier. Réglages : `Config/Diamond` ; jeu : `CinematicController/DiamondScene` (`Empress` le corps, `Gems` les éclats et les cristaux, `Gate` le ciel). 15,4 s.

| Plan | Durée | Ce qui se passe |
|---|---|---|
| `Flake` (Sniper) ou `Freeze` (Lancer) | 1,1 s | Un diamant tombe devant les yeux du joueur ; en Lancer, la lame gèle en plein vol |
| `Frost` | 1 s | Le givre gagne le sol sous l'animal, le jour s'éteint |
| `Gate` | 1,5 s | Un sceau de cristal s'ouvre dans la nuit, elle est au milieu |
| `Descend` | 2 s | Elle descend, yeux fermés, les éclats tournent autour d'elle |
| `Eyes` | 1,15 s | Gros plan : elle ouvre les yeux |
| `Touch` | 1 s | Son pied touche le sol, les cristaux jaillissent |
| `Choose` | 1,5 s | Elle tend la main : c'est lui |
| `Whirl` | 1,6 s | Les éclats fondent sur l'animal, il se change en diamant |
| `Still`, `Close` | 1,2 + 0,75 s | Silence, puis sa main se referme |
| `Hit`, `Blast` | 0,62 + 2 s | Images d'impact de glace, une fleur de cristal perce le ciel, elle s'en va en poussière |

- **Voix** (demande de Chouaib : « des voix angéliques douces, chorales ») : un chœur naît tout bas quand le ciel s'ouvre et monte pendant la descente ; son sommet tombe sur le changement en diamant. Il se tait avant l'impact et revient sur la fleur. La couche est `Through` : les petits silences de la partition (`Hush`) la laissent passer, seul un `Silence` l'arrête.
- **Images nettes dès qu'elles apparaissent** : une image du monde dessinée pour la première fois arrive floue. L'autre visage et l'animal en diamant sont donc déjà là, presque invisibles (`Diamond.Warm`), et les grands dessins passent d'abord devant la caméra (`Gate.Warm`). L'interface se charge à part : la préchauffer ne sert à rien pour eux.
- **Elle est blanche, la scène est donc de nuit** : en plein jour, sa robe brûle et perd ses facettes.

#### Palier 5 : l'apocalypse (14 déc. 2026, demande de Chouaib)
« D'un spectacle inoubliable… des plans de malades mentaux… des couleurs folles. » Depuis le 17 déc. : lames 21 à 25 avec une jauge à 15 ou plus, lames 16 à 20 sur un EXCEPTIONNEL, et les animaux d'événement (avant : les 4 derniers biomes). Même scène en Sniper et en Lancer (en Lancer, on entre directement sur le choc : le joueur n'est pas là). Durées et cadrages dans `Config/Apex`, Terre dans `Config/Globe`.

| Plan | Ce qu'on voit |
|---|---|
| 1. Les yeux (Sniper) | Bande penchée, éclat dans l'œil |
| 2. L'élan, le lancer (Sniper) | Ciel violet, la lame s'allume, il la lance, la caméra la poursuit |
| 3. Le temps s'arrête | La lame figée bien avant l'animal (`Apex.Stop.Gap`), brins de lumière suspendus, tout se tait |
| 4. La montée | La lame file vers le ciel, traverse les nuages roses |
| 5. L'espace | La Terre en briques à studs, vrais continents, nuages, montagnes ; le soleil se lève derrière elle |
| 6. Le demi-tour et la chute | La caméra tourne autour de la lame, qui pique vers la Terre, puis un tunnel de couleurs |
| 7. Vue de l'animal | Ciel rouge, soleil, l'ombre : la lame géante tombe |
| 8. Le choc | Images d'impact en couleur, un trait coupe l'image en deux, explosion aux couleurs de la lame |
| 9. Vue de l'espace | L'onde soulève les briques de la Terre et la repeint aux couleurs de la lame ; sous l'impact elles disparaissent, rien ne vole |
| 10. Le ciel coupé | Le ciel reste ouvert en deux ; en Sniper, le joueur de dos rappelle sa lame |

- **Une lame très large** (hache, faux) est réduite dans les plans de l'espace et du tunnel, pour ne pas cacher la Terre (`Apex.Blade.Slim`, `Least`).
- **Technique** : `camera.Focus` doit suivre la caméra, sinon Roblox ne dessine pas ce qui est loin du joueur (écran vide dans l'espace). Le ciel est fait de bandes empilées de deux couleurs et les étoiles sont des BillboardGui : c'est ce qui tient en qualité graphique basse.
- **Photosensibilité** : jamais plus de 3 bascules d'image par choc (`Impacts.MaxFlips`).
- **Tester** : `/tier 5` dans le chat, puis lancer.

### C2. Mort, fumée en blocs, œuf, éclosion, animal dans la nature (commun)
> Révision du 14 déc. 2026, demande de Chouaib d'après le premier tir de Snipe : **l'animal meurt pour de bon**, l'œuf sort de son corps dans une **fumée en gros cubes**, il gonfle avant chaque cran (et une dernière fois pour rien), sa coquille tombe **par vrais morceaux** et laisse sortir la lumière ; l'aperçu final ne se fait plus dans le couloir mais **dans la nature**, chez l'animal. Remplace les versions des 12 et 13 déc. (rayons et confettis retirés).

Temps comptés depuis le coup final (`Config/Cinematic`, calculés par `Cinematic.outcome`).

| t | Événement |
|---|---|
| 0 | **Mort** : l'animal retombe en tournant sur lui-même, rebondit et reste **couché sur le flanc**, poussière au sol. **S** `animal_fall`, `animal_land`. Le joueur disparaît. |
| ≈ +0,95 | **Fumée en blocs biseautés** (28 déc.) qui jaillit du corps et le remplace ; **l'œuf en sort** d'un bond et se pose. « NORMAL » dessous. **S** `animal_poof`, `egg_pop`. |
| puis, à chaque cran de taille | L'œuf **gonfle 0,45 s avant** (`egg_tense`), puis **saute à sa nouvelle taille**, sa vraie taille d'éclosion : « BIG! / LARGE! / HUGE!… » sur le côté, écran et cote à la couleur de la taille, coup de zoom, un ou plusieurs **morceaux de coquille tombent** et un faisceau de lumière sort par le trou (`egg_shake_1/2/3`, `rank_up`). Une taille Normal craque une fois sans libellé. Les intervalles raccourcissent au fil des crans. |
| après le dernier | **Faux espoir** : il gonfle encore… et se dégonfle (`egg_relax`). |
| derniers craquements | Deux craquements rapprochés ; la lumière **prend la couleur de la mutation** : premier indice. |
| juste avant l'éclosion | **Silence** (0,16 s, l'œuf se ramasse), puis une **étoile d'impact** aux couleurs de la mutation ou de la rareté (`hatch_impact`). |
| éclosion | L'œuf **vole en éclats**, l'animal bondit vers la caméra, tout blanc (`hatch_blast`) ; flash. |
| puis | **Aperçu dans la nature** (`NatureScene`) : le poussin dans sa prairie, le lion dans sa savane, le manchot dans la neige. L'animal, à sa vraie taille et déjà muté (au-delà de `Nature.MaxReach`, toute la scène est une maquette réduite : même image, mais ses pièces restent sous la limite de Roblox), entre en marchant, s'arrête et regarde la caméra, qui avance doucement. Mutation : « OR ! » + cote finale (`mutation_reveal`). |
| +0,55 (+1,4 avec mutation) | **Fiche** : nom, rareté, « +$X/s », taille (`reveal_<rareté>`), puis « CLIQUE POUR CONTINUER ». Exotique : `reveal_Exotic`, plus riche, reflet qui défile sur le nom de la rareté et 4 gerbes d'éclats en plus autour de l'animal (`Cinematic.Reveal.ExtraBursts`). Éthéré : `reveal_Ethereal`, encore plus fort, nom rose → bleu avec le même reflet, 6 gerbes. Céleste : `reveal_Celestial`, tout à pleine force, nom or → bleu ciel avec le même reflet, 8 gerbes. Secret : le même jingle, nom blanc → gris acier avec un reflet plus fréquent, 10 gerbes. Divin : `reveal_Divine`, un gong de temple à la place des tambours et une cloche grave qui lui répond, nom rose → or avec un reflet encore plus fréquent, 12 gerbes. Omega : `reveal_Omega`, la terre tremble sous le gong, puis une cloche très grave et le tonnerre lui répondent, nom violet → rouge avec un reflet presque continu, 14 gerbes. Cosmique : `reveal_Cosmic`, le ciel s'ouvre : un souffle d'espace très grave sous le gong, puis une cloche et une gerbe de magie au loin, nom lavande → bleu nuit avec un reflet continu, 16 gerbes. Suprême : `reveal_Supreme`, le plus fort du jeu : la terre tremble sous un gong plus grave, puis la cloche la plus basse et le tonnerre répondent au loin, nom or blanc → noir rubis avec un reflet sans pause, 18 gerbes. |

**La nature** : un plateau de briques à tenons loin au-dessus de la carte (1 500 studs), visible du seul joueur. Sol et collines en gradins aux couleurs du biome, plantes du couloir posées autour (`Config/Nature`, choix par `Shared/NaturePlan`), un repère au fond (moulin, baobab, arche, pic gelé), plantes qui se balancent et poussières dans l'air. Une zone sans réglage reprend les plantes de son couloir (`World.Lane.Props`). `NatureService` copie ces modèles de `ServerStorage` vers `ReplicatedStorage` au démarrage du serveur. Le décor est construit pendant la mort de l'animal, donc prêt même avec PASSER. `Camera.Focus` doit suivre la scène : sans cela Roblox ne dessine pas le décor.

**Les œufs** : un modèle par espèce, en petites briques (`tools/stud/egg_kit.py`) : `Shell` et neuf éclats `Shard1` à `Shard9`. Un ancien œuf (une seule pièce) marche encore : fissures dessinées à la place des éclats. **Contour noir** autour de l'œuf (`Cinematic.Egg.Outline`, demande du 14 déc.), de son apparition à l'explosion ; éteint pendant l'étoile d'impact.

**PASSER** : un bouton discret « PASSER » est visible dans la bande noire du bas dès le début de C1 (après 3 s pendant le tutoriel, depuis le 23 déc.). Il saute directement à la révélation. Sans clic pendant 6 s sur la révélation, la séquence continue toute seule.

**Toute première capture** (25 déc., accord de Chouaib ; `Cinematic.First`) : des nouveaux joueurs partaient pendant ce spectacle, qui durait 20 s. Pas de rouleaux de chance, vol plus court, œuf sans faux espoir, annonce de la mutation plus brève, et la fiche s'en va seule sans « CLIQUE POUR CONTINUER ». PASSER est visible dès le lancer : comme la prise est la même pour tous, le serveur la donne tout de suite. Les captures suivantes ne changent pas.

Durées obtenues :
- du coup final à l'animal dans la nature : environ 4,5 s pour une taille Normal, 7 s pour deux crans, 11 s pour six ;
- grosse prise complète (palier 4, mutation, 4 crans de taille) : 30 s au plus en Sniper.

#### Œuf de la boutique (16 déc. 2026)

`CinematicController:Egg`, réglages `Config/ChestScene.Shop`. La boutique se ferme, l'œuf tombe devant Kitsu, et la suite est celle d'une capture : craquements, taille qui monte, explosion, l'animal dans le décor du Château. Aucune cote affichée. Pour un lot, seul le plus rentable joue la scène ; le récapitulatif montre les autres. Son de la révélation : `reveal_Exclusive` (fanfare, lame dégainée, deux coups d'enclume).

#### Glitch des animaux mystère (16 déc. 2026, demande de Chouaib)

`UI/Glitch`, réglages `Config/Mystery.Glitch`. Pendant une rafale, l'image change toutes les 0,07 s : le vrai modèle est caché et remplacé par des copies, coupées en 7 tranches décalées de côté, avec deux fantômes cyan et rouge et 12 pixels autour. Une image sur cinq redevient normale. Ses animations continuent dessous.

- **Couloir** : il se forme tranche après tranche (0,9 s), bugue toutes les 1 à 3 s, et se défait avant la porte (0,8 s). Pareil parmi les proies du Sniper.
- **Annonce** : l'écran saute 0,55 s (bandes fines décalées, sursaut de la caméra). Jamais d'éclair plein écran.
- **Œuf** : il bugue à son arrivée et à chaque craquement, de plus en plus aigu ; il redevient net au silence, juste avant d'exploser.
- **Révélation** : l'animal sort en glitchant (1,1 s), puis bugue de temps en temps.
- **Sons** : parasites vidéo de Pro Sound Effects (`mystery_glitch`, `mystery_guest`, `reveal_Mystery`).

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

### D bis. Ouverture d'un coffre (`Config/ChestScene`, 16 déc.)
Caméra basse, de trois quarts ; bandes et PASSER comme une capture. Les joueurs proches, le joueur lui-même et les noms des stands sont cachés.
1. **Quête** : le coffre tombe du ciel à côté de Kitsu, penché, rebondit (poussière, secousse). **Gratuit** : il est déjà là.
2. **Trois coups** venus de l'intérieur, de plus en plus forts ; le couvercle s'entrouvre à chacun, la caméra avance.
3. Il tremble, puis **0,14 s de silence**.
4. Le couvercle claque : éclair, lumière à la couleur du coffre, rayons, gerbes de pièces ; Kitsu saute de joie.
5. Les lots (argent, Range, Lucky Slash) jaillissent l'un après l'autre sur des plaques.
6. **Avec un œuf** : il saute du coffre, se pose devant, et l'éclosion de la capture prend la suite (C2), sans mort ni fumée et sans cote. Sans œuf : CLIQUE POUR CONTINUER.
7. Message « SORTI DU COFFRE » et l'animal dans les mains.

Sons (`SoundCues`) : `chest_fall`, `chest_land`, `chest_knock`, `chest_open`, `chest_reward`, `chest_egg`.

### E. Entraînement au mannequin (hub) : chorégraphie par catégorie d'arme

**Refait le 16 décembre 2026** (demande de Chouaib : plus épique, plus beaux effets, **aucune pause** dans les mouvements ; mannequin rapproché, rail raccourci).

À ne pas confondre avec les attaques de capture (C1) : boucle infinie, mannequin à **7 studs** du centre du cercle (14 avant), jamais la technique signature. Le serveur compte toujours un coup toutes les 0,45 s, et le premier à 1,36 s (`Dummies.FirstStrikeSeconds`, comme avec l'ancien rail) : les gains n'ont pas changé. Le client additionne ces gains et sort un « +X » à chaque impact de l'animation.

**Règle d'or : aucun temps mort.**

- Déroulé : **entrée** (≈ 0,95 s, il bondit sur le mannequin pendant que celui-ci recule) → **phrases** tirées au hasard parmi celles que la série débloque, jamais deux fois la même de suite → **QUITTER** (libre tout de suite, 0,12 s de fondu).
- Plus de retour au centre du cercle, plus de garde visible entre deux phrases, plus de « tour » sans coup. Le joueur reste au contact, tourne autour du mannequin, le traverse, passe par-dessus.
- Une phrase commence et finit au contact, par une **finition** (`Heavy`). La suivante part 0,14 s avant la fin, en fondu (`Choreo.ChainEarly`).
- Deux coups ne sont jamais séparés de plus de 0,5 s dans une phrase (vérifié par `EconomyTest`). Mesuré en jeu : plus long silence de 0,5 à 0,7 s selon l'arme, contre 3,1 à 6,3 s avant.
- Le joueur ne quitte pas sa place : sa racine est tenue au centre du cercle pendant toute la séance, seul son corps bouge (animation).
- **Arrêt sur image** : 0,02 s par coup, 0,07 s sur une finition (`Choreo.HitStop`), divisé par la vitesse de lecture ; sauté si l'image dure plus longtemps que lui (téléphone lent) ou si deux coups sont à moins de 0,12 s.
- **Bulle x2 ou x3** : les 2 ou 3 coups suivants comptent double ou triple et la chorégraphie va deux fois plus vite (`Choreo.BoostSpeed`), même en pleine phrase.

Phrases de chaque arme :

**Couteau** (prise inversée, il ne tient pas en place) :

| Clip | Série | Durée (s) | Coups | Finitions (s) | Déroulé |
|---|---|---|---|---|---|
| `KnifeRush` | x1 | 2,57 | 11 | 2,33 | Rafale, traversée, rafale dans le dos, traversée, lame plantée |
| `KnifeStick` | x1 | 2,47 | 9 | 2,23 | Lame lancée et plantée, arrachée en passant, salto de retour |
| `KnifeSlither` | x1 | 2,8 | 11 | 2,57 | D'un côté à l'autre, passage au ras du sol |
| `KnifeRushPlus` | x1,05 (remplace KnifeRush) | 3,73 | 18 | 3,5 | Rafale doublée, tour complet au milieu, salto |
| `KnifeSwarm` | x1,1 | 4,5 | 22 | 2,93 / 4,27 | Traversées et saltos de tous les côtés, rafale de huit |

**Machette** (brute de jungle) :

| Clip | Série | Durée (s) | Coups | Finitions (s) | Déroulé |
|---|---|---|---|---|---|
| `MacheteClear` | x1 | 2,43 | 8 | 1,33 / 2,2 | Taillades larges qui tournent autour du mannequin, hachoir |
| `MacheteSlide` | x1 | 2,83 | 9 | 1,2 / 2,6 | Passage au ras du sol, montante de l'autre côté, retraversée |
| `MacheteTwister` | x1 | 2,37 | 7 | 1,23 / 2,13 | Deux tours lame tendue, hachoir |
| `MacheteClearPlus` | x1,05 (remplace MacheteClear) | 3,63 | 15 | 1,97 / 3,4 | Huit taillades d'affilée, bond, hachoir |
| `MacheteHurricane` | x1,1 | 4,73 | 17 | 1,4 / 3,37 / 4,5 | Trois tours en l'air, traversées, hachoir |

**Hache** (la cognée, et la hache qui tourne autour du mannequin) :

| Clip | Série | Durée (s) | Coups | Finitions (s) | Déroulé |
|---|---|---|---|---|---|
| `AxeHew` | x1 | 2,43 | 7 | 1,5 / 2,2 | Il l'abat des deux côtés, l'arrache, saute et cogne |
| `AxeOrbitShort` | x1 | 2,37 | 8 | 1,5 / 2,13 | La hache fait deux tours du mannequin pendant qu'il donne un coup de pied, cueillie, cognée |
| `AxeCross` | x1 | 2,3 | 6 | 0,93 / 2,07 | Traversée, cognée dans le dos, retour par les airs |
| `AxeHewPlus` | x1,05 (remplace AxeHew) | 4,13 | 13 | 1,9 / 2,6 / 3,9 | Toupie de bûcheron, traversées |
| `AxeTempest` | x1,1 | 4,73 | 16 | 2,73 / 3,37 / 4,5 | Hache en orbite, toupie en l'air, salto, cognée |

**Katana** (l'éclair) :

| Clip | Série | Durée (s) | Coups | Finitions (s) | Déroulé |
|---|---|---|---|---|---|
| `KatanaWaltz` | x1 | 2,2 | 8 | 1,47 / 1,97 | Six coupes liées qui tournent autour de lui, la dernière tombe du ciel |
| `KatanaLightning` | x1 | 2,23 | 11 | 2 | Quatre traversées ; il rengaine en glissant en arrière pendant que les coupes éclatent, puis dégaine |
| `KatanaMoon` | x1 | 2,9 | 9 | 2,67 | Tour complet, salto, traversée |
| `KatanaWaltzPlus` | x1,05 (remplace KatanaWaltz) | 3,6 | 16 | 1,93 / 3,37 | Douze coupes sans respirer |
| `KatanaTempest` | x1,1 | 4,37 | 24 | 1 / 3,3 / 4,13 | Tours en l'air, six traversées, pluie de coupes, dégainage |

**Épée géante** (le poids : chaque coup lance le suivant) :

| Clip | Série | Durée (s) | Coups | Finitions (s) | Déroulé |
|---|---|---|---|---|---|
| `GreatswordHammer` | x1 | 2,73 | 6 | 1,63 / 2,5 | Fauchage, retour, montant qui le soulève, l'épée s'abat |
| `GreatswordWheel` | x1 | 2,7 | 6 | 1,53 / 2,47 | Deux tours emportés, elle finit dans le mannequin |
| `GreatswordPlow` | x1 | 2,37 | 5 | 1,23 / 2,13 | Il traverse lame traînante, se retourne et abat, retraverse |
| `GreatswordHammerPlus` | x1,05 (remplace GreatswordHammer) | 4,83 | 12 | 1,67 / 2,5 / 3,77 / 4,6 | Marteau enragé |
| `GreatswordCataclysm` | x1,1 | 5,3 | 14 | 1,67 / 2,47 / 3,67 / 4,63 / 5,07 | Toupie en l'air, salto, quatre abattus |

**Faux** (rotation et allonge) :

| Clip | Série | Durée (s) | Coups | Finitions (s) | Déroulé |
|---|---|---|---|---|---|
| `ScytheHarvest` | x1 | 2,77 | 7 | 1,8 / 2,53 | Balayages croisés, la pointe soulève, puis tombe |
| `ScytheWhirl` | x1 | 3,07 | 8 | 1,4 / 2,4 / 2,83 | Hélice de deux tours, la lame accroche à chaque passage |
| `ScytheLeap` | x1 | 2,9 | 7 | 1,2 / 2,67 | Salto au-dessus de son épaule, fauchée dans le dos |
| `ScytheHarvestPlus` | x1,05 (remplace ScytheHarvest) | 4,3 | 13 | 2,3 / 3,03 / 4,07 | Moisson en ronde |
| `ScytheReaper` | x1,1 | 4,77 | 14 | 1,77 / 2,53 / 3,8 / 4,53 | Quatre tours en l'air, voltiges, moisson |

**Doubles lames** (rythme et acrobaties) :

| Clip | Série | Durée (s) | Coups | Finitions (s) | Déroulé |
|---|---|---|---|---|---|
| `DualRoll` | x1 | 2,67 | 14 | 1,73 / 2,43 | Tambour gauche-droite autour de lui, croix |
| `DualSpiral` | x1 | 3,07 | 14 | 1,3 / 2,83 | Vrille, les deux lames tranchent à chaque demi-tour |
| `DualVault` | x1 | 2,73 | 11 | 1,17 / 2,5 | Saltos aller et retour par-dessus son épaule |
| `DualRollPlus` | x1,05 (remplace DualRoll) | 3,7 | 23 | 2,1 / 3,47 | Seize coups de tambour |
| `DualMaelstrom` | x1,1 | 4,87 | 26 | 1,67 / 3,73 / 4,63 | La vrille reste en l'air sur lui, saltos, rafale |

**Montée en puissance avec la série** (`Choreo.Power`) : chaque palier se voit. Au passage d'un palier, la caméra donne un coup de zoom.

| Série | Traînée de lame | Impacts | Secousse | Éclats | Braises autour du joueur | Silhouettes par ruée | Champ |
|---|---|---|---|---|---|---|---|
| x1 | ×1 | ×1 | ×1 | ×1 | — | 2 | — |
| x1,05 (1 min) | ×1,2 | ×1,12 | ×1,15 | ×1,3 | 8/s | 3 | +2° |
| x1,1 (2 min) | ×1,35 | ×1,25 | ×1,3 | ×1,6 | 18/s | 4 | +4° |
| x1,2 (4 min) | ×1,5 | ×1,4 | ×1,45 | ×2 | 30/s | 5 | +6° |

**Effets de l'entraînement** (réglages dans `Config/Choreo`, textures de `tools/vfx/slash_textures.py`). Les couleurs viennent de la lame équipée, violettes ou orange pendant la bulle.

| Effet | Quoi |
|---|---|
| Traînée de la lame (`Blade`, `Shared/BladeTrail`) | **Une seule traînée, unie, à la couleur de la lame** (décision du 12 déc., inchangée). Elle balaie l'espace parcouru par le tranchant ; plus longue à chaque palier de série |
| Croissant de coupe (`WeaponFx`) | À chaque coup, un croissant à la couleur de la lame traverse le mannequin, dans le sens réel du geste (une liste d'angles quand la lame est trop lente, et pour les mannequins des autres joueurs) |
| Finition (`WeaponFx`) | Très grand croissant, trait de lumière effilé, éclat en étoile, sol fissuré sous le mannequin, flash blanc du mannequin, forte secousse. Le flash est réservé aux finitions : à chaque coup, il clignotait |
| Croissant et étoile (`WeaponFx`) | Un croissant brossé à la couleur de la lame à chaque coup, quelques éclats dans le sens du coup ; une étoile et un grand trait à la finition. Plus de cubes arrachés au mannequin (28 déc.) |
| Silhouettes (`Ghosts`) | Pendant une ruée, le corps laisse des silhouettes à la couleur de la lame. Elles s'arrêtent si le jeu tourne trop lentement (`Choreo.Ghosts.MinFps`) |
| Traînée du corps et braises (`BodyFx`) | Traînée de filaments pendant les ruées (`Choreo.TrainTrail`) ; braises qui montent autour du joueur dès la série x1,05 |
| Réception et coup au sol (`WeaponFx`) | Poussière et fissures sous le joueur ou à la pointe de l'arme |
| Réaction du mannequin (`Effects`) | Ressorts amortis sur le moteur `Bend` : il bascule et recule dans le sens du coup ; ×0,6 sur un coup simple, ×1,7 sur une finition (`Dummies.Show.Impact`) |
| « +X » | À côté du mannequin, à gauche puis à droite, jamais sur la barre de Range ni sur la série |

Les autres joueurs voient le mannequin réagir avec croissants et finitions, à moins de 70 studs (`Choreo.Slash.OthersWithin`), et les mouvements du joueur quand les clips sont publiés.

**Caméra de l'entraînement** (`TrainingCamera`, réglages `Choreo.Camera`) :

| Mouvement | Détail |
|---|---|
| Arrivée | Glissement de 0,6 s vers le premier cadrage |
| Cadrages | Toutes les 2 phrases, un autre au hasard : trois quarts arrière (68°), rasant de côté (64°), plongée (60°), trois quarts avant (58°). **Tous surtout de côté** : le joueur frappe collé au mannequin, de face ou de dos l'un cacherait l'autre. Côté portillon seulement, sans toucher la clôture |
| Suivi | 12 % du déplacement du bassin : il tourne près du mannequin, elle bouge à peine |
| Dérive | ±4° sur 10 s autour du point visé |
| Ruées | Le champ s'ouvre jusqu'à +4° entre 20 et 60 studs/s |
| Impacts | Zoom de 1,2° et secousse de 0,05 stud ; ×4 et ×4,5 sur une finition |
| Bulle x2 cliquée | Grand coup de zoom de 14° sur 0,7 s, dès le clic |
| Palier de série | Coup de zoom de 8° sur 0,45 s |
| Sortie | Le champ de vision d'avant est rendu |

**Voile du x2** (`BodyFx.aura`, réglages `Choreo.BoostAura`) : `Highlight` sur tout le personnage, lame comprise, violet `#8A3FFC` couvrant à 65 % (transparence 0,35 ; à l'allumage, un flash couvrant à 90 % qui retombe en 0,35 s), contour `#F2DEFF` ; étincelles violettes qui montent du torse (26/s, gerbe de 16 à l'allumage). Il s'éteint en 0,3 s après le dernier coup x2 montré.

Repères des clips : `Hit` (coup), `Heavy` (finition), `Dash`/`DashEnd`, `Slide`/`SlideEnd`, `Spin`/`SpinEnd`, `Jump`, `Land` (réception), `Ground` (l'arme frappe le sol), `Slashes`, `Sheathe`/`Draw`, `Throw`/`Stick`/`Orbit`/`Catch` (arme lancée, plantée, en orbite, rattrapée), `Grip`.

Fabrication : les clips sont écrits en données dans `tools/anim/<set>.py`, après `common.py` (classe `Flow` : coups liés, rafales, traversées, tours, saltos, voltiges ; la position repart toujours d'où elle est), et cuits dans le Blender de Ropilot avec `tools/anim/rig.py`. Les repères partent dans `Config/ChoreoClips` avec `python tools/anim/export_clips.py`. Les 49 clips publiés ont leur id dans `Config/Choreo.AnimationIds` ; un clip retouché doit être republié et son id remplacé. Sans id, Studio le joue depuis sa KeyframeSequence (`ReplicatedStorage.TrainingAnimations`) : visible du seul joueur, et seulement dans Studio.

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
| `Assets/Vfx` (25 formes) | MeshPart, `tools/vfx/toon_meshes.py` | Croissants, étoiles, anneaux, vrille, nuage ; teintés par la lame (voir « Style des coups ») |
| `HitSparks` | ParticleEmitter (étoiles 4 branches) | Chaque coup |
| `ScreenSplit` | 2 ImageLabels qui s'écartent | Palier 4 |
| `LightRays` | ImageLabel rotatif (rayons) + BillboardGui | Œuf, révélation |
| `EggCracks` | 3 textures de fissures + bande dorée | Tremblements |
| `MutationTint` | Recoloration de la silhouette + particules | Révélation de mutation |
| `Confetti` | ParticleEmitter (carrés colorés, rotation) | Révélation, couleurs de la mutation |
| `MutationGold/Ruby/Rainbow/Silver/Diamond` | Particules + PointLight | Permanents sur l'animal |
| `PerfectBurst` | Étoiles dorées | Jauge EXCEPTIONNELLE |
| `CoinPop` | « +$X » + pièces | Revenu du plot (toutes les 5 s) |
| `TrainPop` | « +X » qui sort du mannequin et monte | Entraînement |
| `DummyHit` | Flexion du modèle 0,3 s + croissant de coupe (gris, violet au x2 ; voir §1 E) | Chaque coup sur le mannequin |
| `DummyAura` | ParticleEmitter sur la pièce principale du mannequin (texture `aura_wisp`, `tools/vfx/dummy_textures.py`, + étincelles `Sparkle`) | Mannequins du niveau 17 et plus, permanent ; réglages par mannequin dans `Config/Dummies.Auras` (spectre d'ombre : volutes violettes qui montent du corps, quelques étincelles) |
| `DummySpin` | Mesh à part du modèle (Neon ou non ; les meshes « <Pièce>_… » tournent avec elle) qui tourne autour du mannequin, ou face à nous sur son centre (`Axis = "Front"`) (Motor6D « Spin », client) | Mannequins du niveau 21 et plus ; vitesse dans `Config/Dummies.Spinners` |
| `TrainBubble` | Bulle violette « x2 » cliquable qui se balance, main qui tape, anneau du compte à rebours ; au clic flash, gonflement et onde de choc (doc 04 §3) | Boost d'entraînement |

Toutes les textures 2D générées via Ropilot doivent suivre la palette (`03-art-bible.md`) et un style **bords nets ou brossés, sans contour noir ni dégradé réaliste**.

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
| 6 | Croc de Braise | Orange feu `#F2600C`, orange `#FF8A1F`, jaune `#FFD23F` | Flammes qui montent de la lame, braises, gouttes de lave (`Sheath`) | Arc de flammes + traînée de feu / brûlure noire + braises | **Cercle de feu** qui se referme sur l'animal puis explose | `slash_fire`, crépitement |
| 7 | Lame des Marées | Bleu `#2E9BFF`, blanc écume `#FFF8EC` | Nappe d'eau animée : vagues qui filent de la garde à la pointe, doigts et gouttes | Arc en **vague d'estampe** (courbe + écume en boucles) / éclaboussures | Grande vague qui déferle à travers l'écran | `slash_water`, ressac |
| 8 | Couperet du Titan | Roche et acier sombres, fissures et tranchant violets `#9B3DFF`, comme ses effets | Roche fissurée qui bat comme un cœur : énergie violette aux deux bords, blocs de roche flottants (`Sheath`) | Croissant d'onde de choc énorme / roches qui sautent, secousse forte | **Coup vertical** : le sol se fend, éclats en hauteur | `slash_heavy`, impact grave |
| 9 | Rail du Tonnerre | Jaune `#FFE14D`, cyan `#5BE8FF` | Arcs ramifiés qui jaillissent au passage d'une charge, de la garde à la pointe (`Sheath`) | Arc en zigzag + éclairs / éclair qui tombe du ciel sur l'animal | **Ruée éclair** : le joueur traverse l'écran en un trait de lumière, l'éclair tombe après | `slash_electric`, tonnerre |
| 10 | Faux Spectrale | Violet `#A24BFF`, vert spectral `#7CFFB2` | Feu spectral sur le dos de la lame, d'où s'échappent de petites âmes (`Sheath`), deux lumières verte et violette | Arc circulaire large / âmes qui s'échappent | **Moisson** : rotation de 360°, des spectres traversent l'animal | `slash_scythe`, chuchotements |
| 11 | Jumelles Givre-Braise | Cyan `#9FD3F5` + orange `#FF6A2B` | Cristaux de glace qui poussent et éclatent sur une lame (`Sheath`), flammes sur l'autre (`Sheath`, avec les deux lumières des légendaires) | Arcs alternés bleu / orange, cristaux de glace puis flammes | **Croix élémentaire** : un X mi-glace mi-feu qui explose en vapeur | `slash_ice` + `slash_fire` alternés |
| 12 | Lame Prisme | Blanc + spectre arc-en-ciel | Lumière blanche décomposée au cœur de la lame : faisceaux arc-en-ciel, quatorze cristaux taillés qui flottent et étincellent (`Sheath`) | Arc de lumière décomposé en couleurs / éclats de cristal hexagonaux | **Réfraction** : 7 faisceaux colorés convergent sur l'animal | `slash_energy`, carillon cristallin |
| 13 | Déchireuse du Néant | Noir `#0B0E1A` + violet `#5B2BFF` | Fissures violettes qui pulsent sur la lame noire | Les arcs laissent des **déchirures dans l'espace** qui se referment / particules qui sont aspirées | **Brèche** : l'écran se fend, tout devient négatif 0,3 s, l'animal est aspiré puis recraché en voxels | `slash_void`, basse inversée |
| 14 | Forgée-des-Étoiles | Bleu nuit `#1F2A6B` + or `#FFD23F` | Rivière de nébuleuse bleue et violette qui serpente autour de la lame, deux constellations d'or qui s'allument tour à tour, étoile d'or à la pointe (`Sheath`) | Arc étoilé + poussière d'étoiles / étoiles qui éclatent | **Pluie de météores** sur l'animal | `slash_cosmic`, chœur |
| 15 | Ailes du Paradis | Blanc `#FFF8EC` + or `#FFD257`, ombres lavande | Un courant de lumière monte en spirale du pommeau à la pointe et emporte rubans d'or, étoiles et plumes (`tools/vfx/element_heaven.py`, deux calques) ; des étoiles et quelques plumes restent derrière le joueur | Arcs blancs bordés d'or et plumes / éclats dorés | **Jugement céleste** : la lame géante tombe du ciel ouvert | `heaven_wings`, `heaven_gate`, `heaven_judge`, `heaven_fall`, `heaven_smite`, `heaven_blast` |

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
- **Dessin des Ailes du Paradis** : modèle et texture dans `tools/blades`, plume et auréole de la scène dans `tools/blades/heaven_props.py`, images de la scène (rosace, gloire, rais, nuages, étoile, ailes des images d'impact) dans `tools/vfx/heaven_scene.py`.
- **Dessin du dragon** (ancienne lame 25, plus utilisé) : dans `tools/vfx/element_wyrm.py`, le dragon d'or est calculé en 3D. Son corps est une spirale de sphères gardées dans un tampon de profondeur, qui tourne d'un tour par boucle autour de l'axe de la lame. Les écailles, le ventre tourné vers la lame et la crête tournée vers l'extérieur suivent son relief. La tête, de profil, fait le tour de la pointe et souffle une flamme une fois par boucle. Deux calques : derrière la lame, tout ce qui est dessiné (flammes, lueur, étincelles, dragon), découpé au ras de la lame ; devant la lame (`Over`), seulement les parties du dragon tournées vers la caméra. 48 images à 16 par seconde (3 s), 6 planches par calque. Textures assorties (`wyrm_blade`, `wyrm_grip` dans `tools/blades/designs.py`) : cadre d'or ciselé, cœur d'écailles d'émeraude serties d'or, fils blancs aux tranchants, ailes de la garde en or.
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

En cours (références du 11 déc., `lames-14-a.webp` et `lames-14-b.webp`) : les 14 autres lames, une par une, avec la même méthode. La **Faux Spectrale** est validée (11 déc.). Le **Kunaï de l'Ombre** aussi. La **Déchireuse du Néant** aussi. Le **Fendoir de Fer** aussi, avec son fer repeint. Le **Couperet du Titan** aussi. La **Bipenne du Colosse** aussi. La **Serpe Lunaire** aussi. La **Forgée-des-Étoiles** aussi. La **Hache d'Éclipse** aussi. Le **Wakizashi d'argent** aussi. La **Lame Prisme** aussi. Le **Bokken du dojo** aussi. Le **Kukri des Crêtes** aussi. Le **Croc du Wyrm Ancien** aussi, avec son dragon qui tourne en 3D autour de la lame ; il a été remplacé le 16 déc. par les **Ailes du Paradis** (pas encore validées). Les 14 lames sont faites.

**Production** :
- les textures 2D (arcs, éclairs, vagues, fissures) se font via Ropilot `generate_vfx_texture`, en style brossé, sans contour noir, et dans les couleurs ci-dessus ;
- les particules et les Beams sont assemblés dans `ReplicatedStorage/Assets/VFX/Blades/<Id>/` (dossiers `Trail`, `Arc`, `Impact`, `Signature` ; l'aura vient de `Config/BladeAuras`) ;
- le `CinematicController` lit la lame équipée et le palier, puis joue les couches correspondantes. Il ne doit jamais y avoir de VFX codé en dur pour une lame précise.

**Moment « nouvelle lame »** : à l'achat, petite cinématique de 3 s dans le hub. La lame tourne devant la caméra sur fond de rayons de sa couleur, avec son nom en grand et son son signature. C'est un moment fort de la progression, il doit être fêté.

## 3 ter. Traînées de personnage

Gagnées dans l'Index (doc 02 §13). **Des objets, pas de bande** (décision de Chouaib du 15 déc., après un premier essai avec trois bandes de couleur) : en courant, le joueur sème derrière lui de petits objets en briques de son biome (pétales, bananes, flocons, crânes, sucettes…), quatre modèles par biome tirés au hasard. Selon le biome ils retombent, flottent ou montent (`Drop`). Ils sortent à partir de 5 studs/s, au rythme plein à la vitesse de marche, et s'arrêtent quand une séquence prend la caméra, quand le joueur est caché sur l'écran ou téléporté.

Réglages : `Config/TrailLooks`. Dessin : `TrailController`. Images : `python tools/ui/trail_sprites.py <sortie>` (une planche 2 × 2 par biome et les icônes de l'Index) ; un objet est un dessin en lettres, une lettre par brique. Celle de Noël (étoiles, cadeaux, cloches, sucres d'orge, qui retombent) a sa planche et son icône à elle.

## 4. Liste des SFX à trouver

Source principale : **Creator Store de Roblox, onglet Audio** (gratuit et déjà autorisé). Compléments : Freesound.org (licence CC0 uniquement), jsfxr pour les sons d'UI.

**Fabriqués à partir de packs** (13 déc. 2026) : « 400+ Sounds Pack » de Chequered Ink (https://ci.itch.io/400-sounds-pack, licence CC0). Les packs vont dans `refs/sons/packs/` (hors dépôt) et `tools/sfx/build_sounds.py` assemble chaque son (découpe, hauteur, filtres, niveau commun) dans `refs/sons/pret/`. Interface, base, mannequins et mouvements d'entraînement (47 fichiers) : versions choisies à l'écoute par Chouaib. Chaque matière de mannequin a **deux** sons de choc, joués en alternance (`Others` dans `Config/Sounds`) ; par-dessus, `train_impact` ajoute un coup puissant en **trois** versions qui tournent, au volume 0,35 (« doux », choisi par Chouaib). La hauteur de ces coups varie de ±6 % (`Vary`) pour ne pas sonner comme une mitraillette.

**Pas de métal entre les coups** (demande de Chouaib) : pendant les déplacements de l'entraînement, la lame rangée, dégainée, rattrapée ou secouée est muette ; `blade_sheathe`, `blade_draw`, `train_flick` et `train_wave` restent en réserve dans `Config/Sounds`.

**Du métal sur les coups** (16 déc. 2026, demande de Chouaib) : quand la lame tranche le mannequin, `train_slash` (ou `train_slash_heavy` sur un coup lourd) ajoute le « shing » de l'acier, par-dessus le souffle et la matière. Quatre coups de lame très courts tournent (banque gratuite de Roblox, dans `Config/SoundCues`), avec une traîne de 0,35 s au plus sur un coup simple. Une arme en bois (`Wood` dans `Config/Blades` : le Bokken) n'en a pas.

**Bruits de pas** (13 déc. 2026) : la boucle « plastique » de Roblox est muette. `FootstepController` joue `step_grass` à chaque fois qu'un pied se pose (un pas toutes les 0,17 s à la vitesse du jeu), pour tous les joueurs et sur tous les sols : **huit** pas pris dans un vrai enregistrement de course dans l'herbe, « Panicked Running Footsteps on Grass » de sillygrizzlies (https://freesound.org/people/sillygrizzlies/sounds/635052/, licence CC0), au volume 0,13 (réglé en jeu par Chouaib, très bas). Source rangée dans `refs/sons/packs/Freesound/` (hors dépôt).

**Petits bruits des animaux** (23 déc. 2026, demande d'Alexandre : un son de cloche très léger) : `Config/AnimalSounds` cale des sons sur les animations. Le Bœuf-carillon fait tinter un grelot (`ox_jingle`) à chaque pas, et son clocher sonne (`ox_bell`, `ox_peal`) quand il secoue la tête et retombe. Environ 20 dB sous un coup de lame, muet à plus de 50 studs de la caméra, et coupé avec les effets sonores.

**Capture : la partition** (14 déc. 2026, demande de Chouaib : des sons d'anime, épiques et impactants). De la jauge à la révélation, tout est dans `Config/SoundCues`, joué par `CuePlayer` (toujours appelé par `SoundController:Play`) :
- **Un grand moment est un empilement** de 3 à 8 sons joués ensemble : le claquement, le corps, la sous-basse, la traîne. Environ 90 sons de la banque gratuite de Roblox (Pro Sound Effects, APM), utilisés par leur ID : rien à publier.
- **Le silence avant le coup** (`Hush`) : tout se tait quelques centièmes de seconde, puis l'impact tombe. C'est lui qui rend le coup énorme : ne pas le remplir.
- **Ce qui monte s'arrête pile sur l'impact** (`Land` dans la source, `lead` à l'appel) : élan du saut, vol, rouleaux, charge de la lame, éclosion.
- **Graduation** : 4 décollages selon la lame et la jauge, 3 forces de coup aux rouleaux, 3 explosions selon la rareté de la lame, une révélation par rareté. Chaque matière de lame (feu, glace, foudre, ombre…) a sa marque et son explosion.
- **Mixage** : impacts, espace (écho et réverbération) et fonds sont séparés ; les fonds s'effacent sous les impacts, puis un limiteur empêche la saturation. Le volume final se règle après le limiteur, à part pour les attaques et pour le reste (`Mix.Volume.Attack` 0,55 et `Rest` 0,75 depuis le 14 déc. : Chouaib les trouvait trop fortes). Chaque son est ramené à la même force grâce à sa mesure (`Peak`). Tout se règle dans `SoundCues.Mix`.
- Les traînes sont raccourcies (`For`) : sans cela les graves s'empilent et plus aucun coup ne ressort.

**Musiques de fond** (16 déc. 2026, demande de Chouaib) : quatre morceaux de la banque gratuite de Roblox (APM), en boucle, joués par `MusicController`. ID, niveaux, points de boucle et fondus sont dans `Config/Music`.

| Quand | Morceau | ID | Boucle |
|---|---|---|---|
| Météo normale | « Classic Easter », Sylvain Michel Ott (choix de Chouaib) | 1836009208 | 121 s |
| Tempête de neige | « Jingle Bells », Sammy Burdson (choix de Chouaib) | 1846489582 | 157 s |
| Pluie de météores | « Fire And Hell D », Udi Harpaz | 1848198372 | 117 s |
| Lancer | « Epic Rock Action (No Choir) », Guillaume Roussel | 1838627304 | 110 s |

- **La météo** vient de l'attribut `Weather` du serveur : qui arrive en plein événement entend tout de suite la bonne musique. Au changement, l'ancienne s'efface (1,5 s), puis la nouvelle monte (2,5 s) : jamais deux morceaux à la fois.
- **L'action** part dès que le joueur passe la ligne de lancer, dure pendant la jauge et l'attaque, et s'arrête à la mort de l'animal (ou au RETOUR). L'œuf, la révélation et l'ouverture des coffres se jouent sans musique. Ensuite, la musique de la météo reprend où elle en était.
- **Les silences de la partition sont gardés** : à chaque `Hush`, et quand un son qui monte s'arrête net (`lead`), `CuePlayer` coupe la musique, laisse passer l'impact, puis la ramène en une demi-seconde (`Music.Breath`).
- **Niveaux** : chaque fichier est ramené à la force voulue grâce à sa mesure (`Loudness`) : −28 dB pour la météo, −26 dB pour l'action.
- Le réglage **Musique** du joueur les coupe toutes.
- **Nouvel An** : un morceau pour le lobby, un pour le combat du boss ; détail et sons de l'event dans la doc 14, §13.

| Catégorie | Sons |
|---|---|
| UI | `ui_click`, `ui_hover`, `ui_open`, `ui_close`, `purchase_success` (caisse + pièces), `error_buzz`, `unlock_popup`, `toast`, `freeze_leap`, `freeze_save` (le gel sauve la flamme) |
| Plateforme | `gauge_tick`, `gauge_stop`, `gauge_cut`, `perfect_ding` ; `mode_switch` reste dans `Config/Sounds` |
| Lancer | `throw_whoosh`, `throw_flight` (boucle), `flight_rise`, `rebound_prompt`, `rebound_hit`, `slash_1` à `slash_3`, `slash_heavy`, `slash_finisher` |
| Sniper | `jump_charge`, `jump_glint`, `jump_crack`, `jump_go_1` à `jump_go_4`, `flight_wind` (boucle), `flight_rise`, `focus_enter`, `focus_drone` (boucle), `focus_heart`, `focus_beat`, `hover_tick`, `focus_hop`, `target_lock` |
| Rouleaux | `reel_drop`, `reel_spin` (boucle), `dice_land`, `luck_leap`, `luck_hit` à `luck_hit_3`, `luck_dud`, `luck_rise`, `luck_total`, `luck_big`, `luck_cut` |
| Scènes de lancer | `scene_…` (dégainer, charge, départ, vol, traversée, rafale, atterrissage, explosion) et `<matière>_mark` / `<matière>_blast` |
| Œuf | `animal_fall`, `animal_land`, `animal_poof`, `egg_pop`, `egg_tense`, `egg_relax`, `egg_shake_1/2/3`, `rank_up`, `hatch_impact`, `hatch_blast`, `nature_in`, `mutation_reveal`, `reveal_Common` … `reveal_Mythic`, `reveal_Exotic`, `reveal_Ethereal`, `catch_toast`, `catch_lucky` |
| Base | `coin_tick` (très discret), `step_grass` (pas dans l'herbe), son de coup de la lame (colonne « Sons » du §3 bis) + `dummy_hit_<matière>` (paille, bois, bambou, pierre, métal, cristal, bronze, magma) + `train_slash` / `train_slash_heavy` (l'acier qui tranche) + `train_impact` à chaque coup, `train_bubble` (la bulle éclate au clic ; son apparition joue `toast`), `dummy_upgrade`, `dummy_slide` (poussée du mannequin sur son rail), `dummy_bump` (arrivée en bout de rail), chorégraphie d'entraînement : `train_dash` (ruée), `train_land` (réception), `blade_throw` (lame lancée), `blade_catch` (rattrapée, préparation au lancer seulement), `place_animal`, `sell` |
| Animaux | 1 cri court par espèce (ou 4 cris génériques pitchés : petit / moyen / grand / géant) |
| Musique | Une par météo et une pour les lancers (`Config/Music`, ci-dessous) ; idée pour plus tard : 1 boucle par biome, 1 stinger de victoire |

Volumes de départ : UI 0,4 · capture et révélation : `SoundCues.Mix` · musique : `Config/Music`.
