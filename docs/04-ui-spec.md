# 04 — Spécification UI

Référence visuelle : captures `refs/_analyse/s05.jpg` (Shop), `s06–s08` (Index), `s09–s10` (Gun Shop, My Animals), `s13` (Sell, Free Chest), `f_593.5.jpg` (Lucky Snipe). Couleurs : `03-art-bible.md`.

## 1. Fondations

- Une seule `ScreenGui` par écran, `ResetOnSpawn = false`, `IgnoreGuiInset = true`, `ZIndexBehavior = Sibling`.
- **Mise à l'échelle** (revue le 12 déc.) : concevoir en 1920×1080 ; chaque groupe d'UI porte un `UIScale` (`UIKit.autoScale`) qui suit l'écran : `(min(viewport.X / 1920, viewport.Y / 1080)) ^ 0,75`, au plus 1,25 (`Theme.Design`). La puissance 0,75 rétrécit l'UI un peu moins vite que l'écran, pour des textes lisibles sur téléphone (environ 0,46 sur un iPhone, 0,73 sur un iPad). **Aucune taille fixe par appareil** ; sur téléphone, les boutons de la plateforme et QUITTER sont grossis de 10 %, les toasts de 25 %. Les marges sont en part de l'écran. Recalculé quand l'écran change.
- **Polices** (décision du 7 déc. 2026, choisie sur planche parmi 3) : **Luckiest Guy** pour les titres (popups, très gros titres : révélations, objectifs du tutoriel, « EXCEPTIONNEL ! »), **toujours en capitales** (ses minuscules sont ratées) ; **Builder Sans ExtraBold** (`rbxasset://fonts/families/BuilderSans.json`) pour tout le reste. Dans `Theme.Fonts`, posées en `FontFace`. **Exception** (12 déc., demande de Chouaib) : les titres de toutes les fenêtres de menu, celui de `UnlockPopup` et les noms au-dessus des stands (« Blade Shop », « Sell ») sont en **Fredoka One** (`Theme.Fonts.Shop`), comme **tous les textes de boutons et de tuiles** (`Theme.Fonts.Button`) et le **panneau d'amélioration** à côté du mannequin (nom et prix, 13 déc.) et **toute la capture** : visée, rouleaux, œuf, révélation, message de prise (`Theme.Fonts.Capture`, 13 déc.), et le **nom du biome** sur les arches du couloir et sur le bandeau du lancer (`Theme.Fonts.Biome`, 16 déc., choisie par Chouaib sur planche parmi 6).
- **Contour de texte** : `UIStroke` couleur `#0B0E1A`, épaisseur 2,5 (texte ≤ 22 px), 3 (≤ 34 px), 4 (≤ 56 px), 5 (au-delà). `LineJoinMode = Round`.
- **Contour des surfaces** : 4 px encre, le **même partout** (boutons, tuiles, fenêtres, cartes, barres, vignettes) ; une sélection passe à 6 px blanc.
- **Coins** : `UICorner` 12 px (panneaux, cartes), 8 px (boutons), 10 px (tuiles HUD) ; messages 12 px ; barres et pastilles entièrement arrondies.
- **Relief** (12 déc., d'après les captures et le kit open source Stud-UI choisis par Chouaib) : boutons, tuiles et bandeaux de fenêtre ont la même surface **brillante à tenons** : dégradé de trois tons, deux reflets obliques, liseré clair à l'intérieur et tenons carrés qui apparaissent vers la droite (texture `Theme.Images.Studs`, dessinée par `tools/ui/button_studs.py`, toujours un nombre entier de tenons). Dessous, une lèvre foncée de 7 px ; au clic, le bouton s'enfonce. Couleurs dans `Theme.Gloss`, mesures dans `Theme.Button`. Les textes ont un contour encre et une petite ombre (`UIKit.chunkyLabel`). Les cartes gardent leur lèvre de 6 px.
- **Dégradés** : une couleur absente de `Theme.Gloss` prend un `UIGradient` vertical calculé (haut vers le blanc, bas vers le noir). Les fenêtres : corps `#262C47` → `#151A2B` et **ombre portée** `#05060C` décalée de 8 px.
- **Verre fumé** (16 déc. 2026, demande de Chouaib) : les fonds sombres sont translucides, le jeu flouté se devine derrière : fenêtres 35 %, cadres et lignes posés dessus 45 %, popup de déblocage, touches et choix du mode 18 % (pas de flou derrière) (`Theme.Glass`). Bandeaux, boutons et textes restent opaques. L'ombre des fenêtres est un contour, sans fond.
- **Images** : rayons de lumière des cartes (`card_burst`, dessinée par `tools/ui/ui_textures.py`, `Theme.Images`), tenons des boutons, et icônes du HUD et de la boutique (`Config/Icons`, registre public sous licence MIT). Le reste (croix, coches) est dessiné par code.
- Abréviation des nombres : `1 234` → `1,23K`, puis M, B, T, Qa, Qi, Sx, Sp, Oc, No, Dc. Module `NumberFormat`.

## 2. Composants (module `UIKit`)

| Composant | Description |
|---|---|
| `Button(variant, text, width, height, icon?)` | Variantes : `buy` vert `#2BD94A`, `locked` rouge `#FF4040`, `equipped` bleu `#2F9BFF`, `equip` gris `#B4BBC8` (texte blanc), `primary` orange `#FF6A2B`, `danger` rouge, `idle` gris encre. Hauteur 56 px. Icône facultative devant le texte (`SetIcon`) : les prix portent les **billets** et le nombre seul (« 2K »). Survol : scale 1,05 (0,12 s, Back Out), sans gagner plus de 20 px en largeur (`Motion.HoverGrow`) ; un bouton large est accroché par son milieu. Clic : enfoncement 7 px + scale 0,95 puis 1,0 (0,15 s) + son `ui_click`. |
| `Panel(title, headerColor)` | Corps en dégradé `#262C47` → `#151A2B`, contour 4 px encre, ombre portée. Bandeau titre 68 px en dégradé de la couleur du menu, trait encre dessous, titre à gauche, après l'icône (Fredoka One 42, capitales, blanc, contour 4). Bouton fermer : carré 50 px rouge `#FF3B4E` à relief, croix blanche dessinée (deux barres arrondies), en haut à droite. `Icon` : une icône de 104 px déborde du bandeau à gauche, sur tous les menus (Shop : panier, Blade Shop : épée, Index : livre, Vente : billets, Paramètres : engrenage) ; pas sur téléphone, où le titre est centré, sauf avec `Badge` (mesures propres de l'icône ; Index). `Look` : mesures propres à une fenêtre (Mes animaux : `Theme.TallPanel`, sans icône). Une fenêtre ne dépasse jamais 95 % de l'écran. Ouverture : scale 0,85 → 1 + transparence 1 → 0 en 0,2 s (Back Out) ; fond du jeu flouté (`BlurEffect` Size 12) ; fermeture inverse en 0,12 s. |
| `Plate(width, height, color)` | Plaque brillante à tenons, non cliquable : fond d'une offre de la boutique (§4.2). |
| `Card(rarity)` | Carte du Blade Shop (refaite le 16 déc.). Fond vif en dégradé de trois tons de la rareté (`Theme.BladeCard`), brillant comme les boutons (reflets obliques, liseré clair, tenons discrets), **rayons de lumière** légers centrés sur l'objet (`FocusBurst`), lèvre dessous, coins 12, contour 4 encre. En haut, nom en Fredoka One 34 en relief (`SetName` le rétrécit s'il est trop long), puis rareté en Fredoka One 23 blanche, sans pastille. Survol : scale 1,03, et inclinaison de 2° si `CanTilt` le permet. Valeurs : `Theme.Card`. |
| `Well(width, height, shiny?)` | Cadre sombre posé dans une fenêtre : dégradé `#262C47` → `#0B0E1A`, contour 4 encre, liseré gris de 3 px, coins 16 ; `shiny` ajoute des reflets discrets. |
| `SectionPill(text)` | Pastille encre à 75 %, entièrement arrondie, texte 22 centré : intitulé de section (« DANS TA BASE 3/8 », « SAC À DOS 12 »). |
| `GlossBar(width, height, color)` | Grande barre du HUD (12 déc.) : piste encre posée sur sa lèvre, contour 4 px, coins 12 px ; remplissage en dégradé trois tons, bande claire en haut, tenons que l'avancée découvre, trait clair au bout, texte en relief au centre. `Paint` change sa couleur. |
| `SlotReels(dice)` | Petite machine à sous, celle de la capture en miniature (refaite le 16 déc.) : boîtier en laque bleu encre à filet d'or et oreilles orange, rendu dans Blender (`tools/ui/shop_reels.py`). Un rouleau **bombé** par dé dans son cadre d'or (50 × 54 au plus, rétréci pour que 8 rouleaux tiennent dans 238 px), aux couleurs et aux chiffres de la capture (`Cinematic.Reels`) : blanc, or, arc-en-ciel qui coule, void sombre aux chiffres violets, glitch. Des lampes remplissent la place libre de chaque côté et courent pendant un tour. Les rouleaux tournent à l'ouverture du menu (en cascade, carte après carte) et au survol, chiffres filés, puis s'arrêtent un par un avec un éclair blanc, de gauche à droite, sur leur meilleure face ; chacun fait des tours entiers, donc part du chiffre affiché. **Jamais sur une carte qui penche** : `ClipsDescendants` ne rogne plus rien dès qu'un parent est tourné. Écran à trèfle à cheval sur le haut : « x24 - x7.77K », produits des plus petites et des meilleures faces ; pendant un tour, il multiplie les faces à mesure qu'elles tombent. Le maximum seul ne suffit pas : toutes les faces plafonnent à 6, donc huit dés donnent toujours x1,67M. Valeurs : `Theme.ShopReels`. |
| `Toast(text, kind, {Icon, Detail})` | Message court en haut au centre (refait le 13 déc., `Theme.Toast`) : plaque brillante à tenons de 70 px posée sur sa lèvre, comme les boutons, texte en relief Fredoka One 36. Une **icône de 96 px déborde à gauche**, penchée, avec une petite pastille croix ou coche. Sortes : `error` rouge (refus ; il secoue la tête), `success` vert (achat, vente), `info` violet (bientôt, au hasard), `announce` doré (grosse prise d'un joueur, trèfle). `Detail` : étiquette encre à cheval sur le bas, texte jaune (« Il te manque 1,4K $ » quand l'argent manque). Tombe du haut et rebondit (0,25 s), reste 3 s, rétrécit. Pile de 3 au plus ; le même message redemandé ne s'empile pas, il rebondit et reste. Un long texte rétrécit (24 au moins). Pile à 20 % de l'écran, à 6 % quand un menu est ouvert. |
| `CatchBanner.show(catch)` | Message de prise, au retour devant la base (refait le 16 déc., demande de Chouaib ; `Theme.CatchBanner`) : plaque à tenons aux couleurs de la **rareté**, posée sur sa lèvre, en haut au centre. L'**animal capturé** dans un médaillon à rayons tournants qui déborde à gauche, son nom en relief aux couleurs de la mutation. Étiquettes encre à cheval sur les bords : « TU AS CAPTURÉ » en haut (dorée, « QUELLE CHANCE ! », dès 1 sur 1 000), la cote avec un trèfle et « Nouvelle espèce dans ton Index ! » avec le livre en bas. Tombe et rebondit, le médaillon puis les étiquettes éclatent l'un après l'autre, reste 3 s. |
| `UnlockPopup(kind, item, price)` | Cadre violet `#8A3FFC`, titre « NOUVELLE LAME DISPONIBLE ! » ou « NOUVEAU MANNEQUIN DISPONIBLE ! », icône, nom, prix, bouton ACHETER, X. Apparaît **en haut au milieu de l'écran** (688 × 269 px, agrandie de 1,6 le 16 déc. 2026, demande de Chouaib ; `Theme.Unlock`) ; les messages courts passent dessous. Elle vient quand un achat devient abordable, titre en Fredoka One (16 déc., demande de Chouaib). Elle attend la fin des séquences, du toast de capture et des menus ouverts, et se ferme si l'un d'eux commence. Disparaît après 8 s. |
| `ProgressBar(value, max, color)` | Piste `#2A3050` entièrement arrondie, contour 4 encre, remplissage en dégradé (jamais plus étroit que sa hauteur, caché à 0), texte centré « 410 / 750 », tween du remplissage 0,2 s. |
| `FloatingText(text, color)` | Texte qui monte de 60 px et disparaît en 0,8 s (gains « +3 », « +$120 »). |
| `RarityTag(rarity)` | Texte majuscule couleur de rareté, contour encre, utilisé au-dessus des animaux (`BillboardGui`). |

## 3. HUD permanent

| Zone | Contenu |
|---|---|
| Gauche, centré verticalement | Tuiles carrées 124 px empilées, espacement 14, grande icône et nom dessous : **Shop** (panier, rose-rouge `#FF2E7A`) puis **Index** (livre, bleu). **Immobiles** : elles ne bougent qu'au survol (elles grossissent, l'icône penche) et au clic. Pastille rouge « ! » quand quelque chose de nouveau est disponible. Pas de tuile Lames : les lames s'achètent au stand. |
| Droite, centrée | Tuile **Animals** (patte, jaune), cachée pendant que « Mes animaux » est ouvert ; dessous, tuile **Daily** (calendrier, violette) et sa pastille « ! » quand la récompense du jour attend. |
| Haut droite | Après la V0 : badge **Lucky Slash** (trèfle, « LUCKY SLASH », prix Robux, compteur possédé, bouton DÉTAILS). |
| Bas gauche | **Range** : cible + nombre en `#FF4D6D`, avec le bouton **Paramètres** (engrenage 68 px) juste à côté. **Argent** : billets + nombre en `#3BE36B`. Grands (12 déc.) : nombre 70, icône 76 (`Theme.Hud.Stat`). Les nombres « pulsent » (scale 1,15 → 1) à chaque gain. |
| Bas centre | Hotbar 1 case : image de la lame équipée, simple affichage (pas cliquable). **Quand le joueur porte un animal**, elle laisse la place à `PlaceHud` : nom, « $X/s », consigne (« Clique dans ta base pour le poser »), et les boutons POSER (doigt ou manette seulement) et RANGER ; base pleine : « TA BASE EST PLEINE 8/8 » en rouge, ÉQUIPER LES MEILLEURS (vert), MES ANIMAUX (bleu), RANGER (gris). |
| Bas droite | Icône météo + compte à rebours « 4:57 ». |
| Haut centre | Annonce d'un animal d'événement : plaque à la couleur de l'événement, l'animal qui déborde à gauche, « Un Yack du blizzard est dans le couloir ! », rareté et secondes restantes. |
| Tableau « EVENTS » du lobby (`WeatherController/EventBoard`, `Theme.Weather.Board`) | En-tête en Fredoka One, comme « Sell ». À gauche : état, nom, compte à rebours, barre. À droite : une carte par animal. **En attente** : fond bleu nuit, cartes assombries, pastilles grises « EN ATTENTE DU PROCHAIN ÉVÉNEMENT » et « BIENTÔT ». **Dernière minute** : pastille orange « ÇA COMMENCE BIENTÔT ! ». **En cours** : couleurs de l'événement, pastille verte, « DANS LE COULOIR ! » sur la carte de l'animal présent. |
| Classements du lobby (`LeaderboardController`, `Theme.Leaderboard`) | Tout en Fredoka One. Bandeau brillant à la couleur du panneau : titre, puis ce qu'il compte. **Podium** des 3 premiers sur des marches or, argent, bronze : portrait à anneau, rang, nom, score ; couronne qui se balance et rayons qui tournent derrière le 1er. **Lignes 4 à 10** sur fond bleu nuit, celle du joueur en bleu vif. **Plaque bleue en bas** : « TOI #12 » et son score, toujours visible. Place libre : « ? » et ligne estompée. Une place qui change de joueur fait un « pop ». |
| Haut centre | Zone réservée aux **objectifs** du tutoriel (Fredoka One, blanc contour encre, il respire ; pendant l'entraînement, juste au-dessus de QUITTER, sans jamais le couvrir), à la barre « RANGE : X · PROCHAIN : BIOME » et à « SÉRIE x1,6 » pendant l'entraînement et aux toasts. |

Sur mobile : même disposition, réduite avec l'écran (tuiles d'environ 57 px). Tout est collé aux bords : marge de 12 px dans la maquette et, sur un téléphone à encoche, les tuiles s'arrêtent juste avant l'encoche tandis que la Range et l'argent vont dans le coin (`Theme.Hud.NotchTiles`, `NotchStats`). Les fenêtres prennent au plus 82 % de l'écran (`Theme.Panel.PhoneFill`). Le reste : bouton d'action contextuel (Lancer) en bas à droite 140 px. L'entraînement se lance en entrant dans le cercle au sol ; pendant la séance il n'y a rien à taper : seuls la bulle x2 et QUITTER sont actifs.

**Entraînement, haut centre** (`TrainingHud`, refait le 12 déc.) : cible + « RANGE : » (42, blanc) et le nombre (58, rouge Range) sur une ligne ; « PROCHAIN : » et le nom du biome (30, couleur de son sol éclaircie) ; la **barre** (`GlossBar`, 620 × 50) avec « 890 / 2 250 », la Range gagnée depuis le dernier biome sur ce qu'il faut jusqu'au suivant : elle est entière et complète sous le million (`NumberFormat.range`), pour que chaque coup se voie ; au-delà elle est abrégée. Biome atteint : la barre reste pleine 0,35 s, puis repart de zéro et le nom du biome suivant rebondit. Après le Paradis : « PROCHAIN PALIER », la barre continue en ×5. Dessous, « SÉRIE x1,6 » (34, doré à partir de ×2) ; pendant un bonus, la barre passe à sa couleur (violet en x2, orange en x3). Le nombre pulse à chaque gain.

**Bulle x2** (`TrainingHud`, `Theme.TrainBubble`, refaite le 12 déc.) : gros bouton rond violet, finition des boutons (disque 156 px à reflets et tenons, contour encre, 9 px d'épaisseur dessous). Au centre, une **main dorée qui appuie** (image `Tap`, 104 px, dessinée par `tools/ui/tap_hand.py`) ; « x2 » en blanc (Fredoka One 68) déborde en bas à droite. Le disque se balance de ±12° (0,45 s par aller, Sine). Collé autour, l'**anneau du temps restant** (13 px, doré sur une piste violet foncé, bord encre) se vide dans le sens inverse des aiguilles depuis midi ; il vire au rouge `Close` dans le dernier tiers du temps. La main tape toutes les 0,7 s : elle s'enfonce (0,1 s) et le disque s'écrase à 92 % puis rebondit. Apparition en pop (Back). **Au clic** : la bulle gonfle à 125 % avec un éclair blanc (0,08 s), puis se referme (Back In, 0,2 s) ; deux anneaux, blanc puis violet, s'ouvrent jusqu'à 2,3 à 2,0 fois sa taille et s'effacent (0,45 s) ; la caméra zoome au même instant. Expirée sans clic : elle se referme simplement. **Bulle x3** (12 déc.) : la même en orange (`BubbleTriple` #FF6A2B), « x3 » ; elle vient après trois x2 et ne reste que 1,5 s.

## 4. Écrans

### 4.1 Blade Shop (bandeau orange `#FF6A2B`)
Carrousel horizontal de `Card` (3,5 visibles, défilement à la molette / swipe, flèches). Chaque carte : **nom et rareté seulement** en haut, grande lame en `ViewportFrame` dans un halo clair, dés en `SlotReels`, bouton prix (12 déc. : plus de set d'attaque ni de bouton APERÇU). La lame est **de profil, en biais** (pointe en haut à droite, 42°), **cernée de noir** et remplit presque son cadre (de 78 % pour la plus petite à 94 %) ; elle flotte doucement de quelques pixels et son aura bouge, rognée aux bords de la carte et derrière le nom et la machine (`Preview.bladeProfile`, réglages dans `Theme.ShopBlade`). Au survol, la carte et la lame grossissent un peu, sans pencher. À l'ouverture, les premières cartes surgissent l'une après l'autre. La lame équipée est encadrée en blanc.

**Essai (testeurs)** : dans Studio et pour le créateur du jeu (`Shared/Testers`), le carrousel montre les 25 lames. Celles qui ne sont pas encore en vente ont un bouton orange **ESSAYER** : la lame est prêtée, gratuite et jamais sauvegardée (on retrouve la sienne en revenant). Les autres joueurs ne voient que les lames en vente.

### 4.2 Shop Robux (bandeau rose-rouge `#FF2E7A`, panier qui déborde)
**Vente ouverte** (`Products.Open`) le 16 déc. Un produit `Soon` (aucun en ce moment) se montre avec « SOON » à la place du prix ; le toucher répond « Coming soon! ». Fenêtre 960 × 700, offres dans `Config/Shop`, prix dans `Config/Products` (celui de Roblox dès qu'il est connu), dans cet ordre :
- **Œuf vedette** (`Theme.Shop.Egg`) : toujours tout en haut. Carte bleu acier, œuf 3D qui remue par à-coups sur des rayons de braise ; à côté, une vignette par animal possible (couleur de sa rareté, nom, % en jaune), bouton ODDS, puis x1 / x3 / x10. Œuf de lames et ses trois bêtes-lames (`05` §9) ;
- **Pack de départ** : seulement pendant ses 24 h, avec le temps restant ;
- **Lucky Slash** : bannière violette pleine largeur, trèfle, x1 / x3 / x10 ;
- **Game passes** : x2 Cash, x2 Range ; « OWNED » une fois achetés ;
- **Cash** : 4 lots, montant calculé sur le revenu du joueur ; **Range** : 3 lots, sur le seuil du prochain biome ;
- **Dés en plus** : Gold, Rainbow.

Autocollants penchés « GOOD VALUE! » et « BEST VALUE! » sur les gros lots. Bouton **GIFT!** dans le bandeau.

- **Chances** (`OddsPanel`, bandeau bleu, dé) : ouvert par un bouton **ODDS**, toujours avec le mot. Une ligne par résultat, % à droite ; pour un dé, deux colonnes « NOW » et « WITH IT » ; pour le ticket, trois selon l'endroit d'arrivée. En bas, la phrase sur les arrondis. S'ouvre par-dessus le menu ou l'offre, sans les fermer.
- **Cadeau** (`GiftPanel`) : les joueurs du serveur, et pour chacun x2 Cash et x2 Range (« OWNED » s'il les a).

À faire ensuite : refonte du reste de la boutique d'après les captures de Snipe, codes.

**Lot d'œufs éclos** (`UIController/HatchPanel`, écran `Hatch`, mesures `Theme.Hatch`) : après l'éclosion du plus beau, une vignette par animal, du plus rentable au moins rentable (mutation et taille en haut, nom et revenu en bas), qui arrivent l'une après l'autre. Jusqu'à 3, elles sont plus grandes, sur une ligne au milieu.

### 4.2 bis Offres au bon moment
Règles : **une seule offre à la fois**, jamais pendant une cinématique, la bande de lancement, l'entraînement ou la pose d'un animal ; une offre fermée ne revient pas de la session.
- **En haut de l'écran** (`Offers`, dans le cadre de `UnlockPopup`, 18 s) : rappel d'un animal météo, pack de départ, appât. Bouton ODDS si le résultat est tiré au sort.
- **Animal en main** (`PlaceHud`) : bouton orange « UPGRADE MUTATION » ou « TWIN IT! » au-dessus du nom.
- **Bande de lancement** (`GaugeHud`) : carte du ticket sous RETOUR ; sur téléphone, au-dessus du choix Lancer / Sniper. Ticket ou appât prêt : « Next launch: JUNGLE ».
- **Entraînement** : « x2 RANGE 15 MIN » à droite de QUITTER, après 2 min.
- **Compte à rebours du x2 Range** : « x2 14:58 » à droite de l'engrenage, chiffres jaunes de 54 **sans cadre** (demande de Chouaib).
- **WELCOME BACK!** : bouton x2 à côté de CLAIM. **Kitsu** : SWAP sur chaque quête (FREE, puis le prix), « 4 NEW CHESTS » quand tout est fini.

### 4.3 Index (bandeau bleu `#2E8BFF`)
Refait le 15 déc. d'après les captures choisies par Chouaib. Fenêtre de 1300 × 800, bandeau haut de « Mes animaux » (titre en relief), avec le **livre** qui déborde à gauche comme le panier du Shop. Mesures : `Theme.Index` (`Badge` : le livre). Téléphone : 1200 × 600, bandeau habituel, le livre juste devant le titre centré.
- **Liste** (cadre sombre `UIKit.Well`) : une seule, qui défile, une rangée par biome qui a des animaux. À gauche, la **carte du biome** sur toute la hauteur de la rangée (`Theme.BiomeCard`) : nom, **mini-décor** (cube de sol à damier et vrais éléments du couloir), « (37%) » ; bord blanc quand le biome est choisi. À droite, la **grille 4 × 2** : tuile brillante à la couleur de la rareté, nom en haut, animal cerné de noir au centre ou silhouette noire « ??? », rareté en bas à sa couleur (avec son reflet à partir d'Exotique). Dessous, la **barre** verte « 3/8 » et, au bout, la traînée à gagner.
- **Barre du bas** : livre qui déborde à gauche, « Débloqués : 66/121 ».
- **Colonne de droite** : fiche de l'animal choisi (en grand, il arrive en grossissant ; nom, rareté, revenu ou « Pas encore capturé »), puis **récompense du biome choisi** : traînée sur des rayons, nom, bonus (argent ou Range), bouton gris VERROUILLÉ qui dit combien d'espèces il manque. Traînée gagnée : vert ÉQUIPER, ou bleu ÉQUIPÉE (un clic l'enlève). Biome qui n'a pas encore ses 8 espèces (`Config/Trails.SpeciesNeeded`) et dont tout est capturé : BIENTÔT. Icône de la traînée : ses quatre objets à la file (`tools/ui/trail_sprites.py`). Quand un biome est complété, la popup de déblocage (§2) annonce « NOUVELLE TRAÎNÉE ! » avec son bonus et le bouton ÉQUIPER, après la cinématique.
- **Catégorie Météo**, après le dernier biome : les quatre animaux des événements sur une ligne, sans traînée à gagner. À droite, à la place de la récompense : l'événement de l'animal choisi et quand il revient. Leur revenu s'affiche « Selon le biome ».
- **Catégorie Mystère**, tout en bas : les quatre animaux mystère, « ¿¿¿ » tant qu'ils ne sont pas pris. À droite, un grand « ¿ » et « ¿ QUAND ? » : personne ne sait quand ils viennent. Le « ¿ » (`UI/MysteryMark`, `Theme.Mystery`) est blanc avec deux fantômes cyan et rouge ; il sert aussi d'icône au message « ¿¿¿ », sombre (`Toast.Kinds.Mystery`).
- **Catégorie Exclusif**, après Mystère : les trois bêtes-lames de la boutique. À droite, l'Œuf de lames et où le trouver. Payantes, elles ne comptent pas dans le total « Débloqués ».
- Choisir un animal choisit aussi son biome. **En défilant, le biome choisi suit** : bord blanc et récompense passent à la rangée qu'on voit le plus ; la fiche de l'animal ne bouge pas. Seules les rangées proches de ce qu'on voit existent ; les aperçus 3D se montent deux par image.
- Images : `tools/ui/biome_dioramas.py` (rendu dans un Blender à part) puis `tools/ui/index_images.py` ; trois planches, `Config/Icons.Sheets`.

### 4.4 Mes animaux (bandeau jaune `#FFC21A`)
Panneau latéral droit, haut (620×900, `Theme.TallPanel`), affiché à 85 % sur ordinateur pour laisser voir la base (`Theme.AnimalsPanelScale`, 16 déc.) ; les mesures ci-dessous sont celles d'avant réduction : coins de 24 px, bandeau de 100 px, titre « Mes animaux » en minuscules et en relief, sans icône. Disposition revue le 14 déc. d'après la capture choisie par Chouaib. Téléphone : 760×500, bandeau habituel.
- **Parties** : « DANS TA BASE **3/8** », puis « SAC À DOS **2** » : texte calé à gauche, le compte en vert, sans pastille.
- **Ligne d'un animal** (`AnimalRow`, mesures dans `Theme.AnimalRow`, partagée avec la Vente) : carte sombre de 160 px à bord blanc de 5 px. À gauche, vignette brillante à la couleur de la rareté, étincelles, animal de trois quarts qui la remplit, cerné de noir. Au milieu, en Fredoka One : **nom**, taille (sauf Normal), revenu en vert (« 115 $/s »). **La mutation n'est pas écrite : le nom prend sa couleur** (arc-en-ciel, rubis, or, argent) ; sans mutation, il prend le dégradé de sa rareté (`Theme.RarityName`). Un nom trop long rétrécit.
- **Boutons** à droite, l'un sur l'autre (côte à côte sur téléphone) : RANGER (bleu) / VENDRE (rouge, confirmation dans la ligne « Vendre pour 6,9K $ ? OUI / NON ») ; pour un animal du sac : POSER (vert : le panneau se ferme et l'animal passe dans les mains) / VENDRE.
- En bas, sur toute la largeur : **ÉQUIPER LES MEILLEURS** (vert, 92 px).

### 4.5 Vente (bandeau rouge `#FF3B4E`)
Refait le 14 déc., même présentation que Mes animaux (§4.4) : panneau haut de 620 × 900 au centre (760 × 500 sur téléphone). En haut, une carte à bord blanc : billets, « VALEUR DU SAC » et le total en vert. Dessous, la liste du sac, mêmes lignes en grand : prix de vente en vert et VENDRE (rouge), confirmé dans la ligne (OUI / NON). En bas, TOUT VENDRE (n) sur toute la largeur, gris quand le sac est vide. Cette vente-là part sans confirmation.

### 4.6 Lucky Slash — détails (bandeau vert `#3DDC84`)
Texte explicatif, puis tableau Mutation et Taille avec 3 colonnes : « Moyenne », « Meilleur lancer », « Lucky Slash ». Ligne d'info : « Tes dés : 2 Or + 1 Normal ». Bouton COMPRIS !

### 4.7 Paramètres (engrenage à côté de la Range)
**Distance visée** (refaite le 16 déc.) : le nom du biome visé en grand entre deux flèches `<` `>` (un appui = un biome), un bouton MAX, et une barre découpée en **un segment par biome débloqué**, tous de la même largeur, à la couleur de leur sol. Au-dessus, le nom des biomes (leur numéro quand ils sont trop nombreux pour la place) ; dessous, la Range demandée par chacun, et celle du joueur au bout. Le curseur a 5 crans par biome : plus loin dans un biome, animaux plus rares. En haut à droite, la Range utilisée. Puis sons on/off ; musique ; **« Petits animaux »** (éteint par défaut : chez ce joueur seulement, aucun animal des bases ni porté ne dépasse 3,5 studs, pour y voir clair quand la base est pleine de géants ; le couloir et l'éclosion gardent les vraies tailles) ; « Cinématiques rapides » (si game pass).

### 4.8 Retour au jeu (bandeau violet `#8A3FFC`)
`UIController/WelcomeBack`, mesures `Theme.WelcomeBack`. S'ouvre seul une seconde après le chargement, dès que l'écran est libre : « Welcome Back! » centré, la phrase, le gain en vert sur une bande qui s'efface vers les bords (il monte de zéro en 0,9 s), la durée de l'absence (« 12h max » si elle est plafonnée) et un gros bouton CLAIM. Pas de croix : toute fermeture encaisse. Encaisser : son d'achat, message « +$X », billets qui filent vers le compteur.

### 4.9 Message du menu de Roblox
`LeaveController`, mesures `Theme.Leave`. Tant que le menu de Roblox est ouvert, « YOU EARN MONEY WHILE OFFLINE » en Fredoka One arc-en-ciel, contour encre, en haut et en bas de l'écran ; les teintes glissent et le texte respire. Roblox dessine son menu par-dessus et assombrit le jeu : on n'y peut rien. Rien ne peut s'afficher quand la fenêtre est fermée sans passer par ce menu.

### 4.10 Quêtes du jour (bandeau violet `#8A3FFC`)
Ouvert en parlant à Kitsu, fermé quand on s'éloigne. 1240 × 780 (1120 × 560 sur téléphone), mesures dans `Theme.Quests`.
- **À gauche**, plaque violette à rayons : Kitsu en pied, sa bulle écrite lettre par lettre (accueil, coffre prêt, dernier coffre, journée finie), et « NOUVELLES QUÊTES DANS 07:44:35 » sur une bande encre.
- **En haut**, les quatre coffres reliés par un trait. Ouvert : tuile sombre, coffre vide, coche verte. Prêt : tuile dorée, rayons, coffre qui bat, bouton vert OUVRIR !. En cours : tuile violette. Pas encore atteint : sombre et terni. Dessous, ce qu'il contient en petites icônes.
- **Dessous**, trois lignes à bord blanc : icône sur plaque (orange la chasse, bleu l'adresse, vert l'entraînement et l'argent), texte, barre de progression ; FAIT ! et coche verte une fois finie. Quand tout est fait : « TOUT EST FAIT POUR AUJOURD'HUI ! ».
- Hors du menu (jamais pendant une séquence ni sous le message de prise) : toast quand une quête est finie, toast doré quand un coffre est prêt, et « ! » rouge au-dessus de la tête de Kitsu.
- Après un coffre, le menu se rouvre si un autre attend, sauf si un animal vient d'éclore.

### 4.11 Coffre gratuit (bandeau vert `#2BD94A`)
1080 × 680 (1000 × 520 sur téléphone), mesures dans `Theme.FreeChest`. À gauche, plaque verte : le coffre qui se balance sur ses rayons, puis « UN ŒUF RARE » et l'argent. À droite, deux cartes à bord blanc avec icône 2D et bouton : AIMER (la consigne s'affiche, le bouton devient « C'EST FAIT ») et INVITER (fenêtre de Roblox ; si elle est indisponible, l'étape passe avec un message). En bas, sur toute la largeur : « ENCORE 2 ÉTAPES » gris, puis OUVRIR LE COFFRE vert. Une fois vidé, le coffre du hub reste ouvert et ne propose plus rien.

### 4.12 Récompenses du jour (bandeau violet `#8A3FFC`)
1240 × 760 (1120 × 560 sur téléphone), mesures dans `Theme.Daily`, écran `UIController/Daily`.
- **En haut** : « SÉRIE : JOUR 3 » en or à gauche, la règle à droite (« Un jour raté, et tu repars au jour 1 ! »).
- **Le calendrier** : six cases sur trois colonnes, et le jour 7 en grand à droite, sur toute la hauteur, avec ses rayons. Case du jour : plaque dorée, rayons, icône qui bat. À venir : plaque violette ; celle qui suit dit « DEMAIN ». Prise : verre sombre, contenu terni, coche verte. Les montants d'argent sont ceux que le joueur recevra vraiment, bonus compris.
- **En bas**, sur toute la largeur : RÉCUPÉRER ! vert, puis « PROCHAINE DANS 02:07:06 » gris. Toucher la case dorée fait pareil.
- **La prise** : la coche se pose d'un rebond, son d'achat, message vert avec le gain et « Reviens demain pour la suite ! », une volée d'icônes file jusqu'au compteur (`UI/FlyIcons`, aussi pour le gain hors ligne). Un œuf ferme le menu et éclot devant Kitsu, puis l'animal est en main.

## 5. UI en jeu (BillboardGui / écrans de séquence)

- **Écran de la plateforme** : après la scène de préparation (bandes cinéma noires de 12 % en haut et en bas, compteurs cachés), tout est visible en même temps, à droite du perso. Mesures dans `Config/Theme` (`Gauge`, `ModeSwitch`).
- **Sélecteur de mode** : au bord droit, à mi-hauteur, un cadre encre de 310 px avec deux lignes, `LANCER` (icône lame qui file) et `SNIPER` (icône réticule). Une pastille bleu clair glisse sous la ligne active (0,18 s), l'autre ligne est grise. Son `mode_switch`.
- **RETOUR** : bouton gris de 220×56 px sous le sélecteur, aligné à droite, avec sa touche devant (« X RETOUR », « B RETOUR » à la manette, rien sur tactile).
- **Jauge 0–25 : le bambou à trancher** (16 déc. 2026, demande de Chouaib : un design à nous). Images `tools/ui/gauge_bamboo.py`, dessin `LaunchController/Bamboo`, mesures `Theme.Gauge`. Un bambou vertical (tube gradué de 100×512 px, contour encre de 6 px) planté dans une **brique orange à tenons**, centré à 68,5 % de la largeur (61 % sur téléphone), avec des rameaux d'un côté puis de l'autre (jamais en bouquet au sommet : ça fait un ananas).
  - **Ses nœuds sont les graduations** 5, 10, 15 et 20 (chiffres à gauche). Cinq segments : rouge, orange, citron, vert, et la **pointe dorée** 20 → 25 (12 % de la hauteur, zone EXCEPTIONNELLE), toujours allumée, qui bat.
  - **Curseur : un tantō couché**, dont l'axe est la valeur, suivi de deux traces. Le bambou est sombre au-dessus de lui et s'allume en dessous, chauffé à blanc sous la lame. Chaque nœud passé fait un éclair et son chiffre saute. Dans l'or, le bambou tremble et les feuilles s'agitent.
  - La valeur suit le manche, à droite, de la couleur du segment.
  - Dessous, en gros : « CLIQUE POUR LANCER ! » (« APPUIE » sur tactile, « APPUIE SUR A » à la manette), qui bat doucement.
  - **L'appui tranche le bambou** : la lame recule, puis, dès que le serveur a donné la valeur exacte, elle traverse à cette hauteur ; trait blanc en biais, 0,1 s d'arrêt, le haut glisse le long de la coupe et tombe à gauche, la tranche claire et creuse apparaît, des feuilles volent (5 à 14, plus la valeur est haute). La valeur fait un pop.
  - **Au-dessus de 20** : trait doré plus long, la pointe saute en l'air en tournoyant, rayons dorés, étoiles, « EXCEPTIONNEL ! » dessous. La jauge s'efface au bout de 0,9 s pour laisser la place aux dés.
- **Lancer** : bouton **REBOND !** au centre, refait le 14 déc. : même gros bouton rond que la bulle x2 (`UI/RoundButton`, mesures dans `Theme.ReboundButton`), disque orange brillant de 210 px à tenons, texte en Fredoka One 62 qui déborde du disque, anneau doré du temps restant (2 s) qui vire au rouge. Il pulse ; pressé, il a un éclair blanc et gonfle. Sur mobile, toute la partie basse de l'écran compte aussi comme le bouton.
- **Mode concentration (Sniper)** :
  - mesures et couleurs : `Config/SniperFocus` ; textures : `tools/vfx/focus_textures.py` ;
  - voile sombre dans les coins et lignes d'encre sur les bords, plus fortes au survol et dans les 3 dernières secondes ; les compteurs (Range, argent) s'effacent ;
  - réticule de 92 px : quatre arcs et lames fines, entourés de l'anneau de chrono doré (7 s), secondes dessous ; il suit la souris, le stick de la manette ou le doigt. Les 3 dernières secondes passent au rouge et battent ;
  - « CHOISIS TA PROIE ! » en relief, sans aucun fond (demande du 14 déc.), en haut pendant 1,5 s (moins si un animal est visé), puis en petit tout en bas, loin des étiquettes ;
  - au-dessus de chaque animal : `RarityTag`. Au survol : deux griffes de lame à la couleur de rareté, penchées de 18°, et une carte sans fond (nom, « 1 sur 17 », revenu, « NOUVEAU ! »). Les étiquettes ne se recouvrent jamais ; celles que la carte couvrirait s'effacent ;
  - mobile : poser le doigt colle le viseur à l'animal le plus proche (aimant 80 px) et montre son nom et sa cote, glisser change d'animal, relâcher verrouille ; un simple toucher suffit ;
  - la vignette et le fondu du retour vont jusqu'aux bords de l'écran (encoche comprise) ;
  - verrouillage : griffes qui claquent, nom de l'animal en grand avec rareté et cote, sans aucun fond (demande du 13 déc.) ;
  - fin du chrono sans choix : le viseur saute d'un animal à l'autre, puis le bandeau porte « AU HASARD ! ».
- **Rouleaux de chance et attaque** :
  - bandes cinéma noires, 12 % de la hauteur en haut et en bas, qui glissent en 0,25 s ;
  - machine à chance dessinée dans Blender (`tools/vfx/reel_machine.py`) : laque bleu encre, bords dorés, oreilles de chat, trèfle, joues à empreintes, pieds en pattes ; un module de 150 px par rouleau (8 au plus), bande aux couleurs du dé, lampe sous chaque fenêtre ; écran du fronton qui écrit l'opération (« 3 x 4 x 5 », ou « 480 x 6 » au-delà de 4 chiffres) ; jeton doré « x2 » à droite si EXCEPTIONNEL ;
  - au-dessus, le total (police Capture, 175 px et plus), de plus en plus gros, sur une éclaboussure d'encre à la couleur de son palier ; à la fin il prend le centre de l'écran avec « CHANCE » au-dessus, puis il est tranché en deux (Sniper) ou remonte en haut de l'écran (Lancer) ;
  - bouton **PASSER** discret dans la bande noire du bas, à droite.
- **Mutation et œuf** : nom de la mutation en Fredoka One 110 avec son dégradé. Les crans de taille (« BIG! », « LARGE! », « HUGE! ») sautent sur le côté de l'écran en Fredoka One 96, couleur de la taille, avec une légère rotation.
- **Révélation** : nom (Fredoka One 110, dégradé mutation, contour 5), rareté (Fredoka One 48, couleur rareté), « +$192/s » (vert, 56), taille (couleur par taille : BIG vert, LARGE bleu, HUGE violet, MASSIVE orange, GIGANTIC rouge, COLOSSAL arc-en-ciel), « CLIQUE POUR CONTINUER » dans la bande noire du bas, qui clignote doucement.
- **Au-dessus des animaux du plot** : nom (+ mutation), taille, « 115 $/s » en vert, petit et propre.
- **Au-dessus du plot** : avatar du joueur dans un cercle + « 1,2K $/s ».

## 6. Mouvement (règles)

- Ouvertures : 0,2 s Back Out. Fermetures : 0,12 s Quad In.
- Survol : 0,12 s. Clic : 0,15 s.
- Gains de stats : pulse 0,18 s.
- Rien n'apparaît sans animation. Rien ne bouge plus de 0,4 s quand le joueur attend une réponse.
- Chaque ouverture/fermeture/achat/erreur a son son (voir `07`).
