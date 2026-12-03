# 01 — Analyse des jeux de référence

Sources : enregistrement de gameplay de **Snipe For Animals** (Marde Studios, 26 min, analysé image par image), guides publics de Snipe For Animals et Throw Food For Animals (Goofy Chupacabra). Ce document décrit **ce qui fonctionne chez eux**. Il sert de référence ; on ne copie ni leurs noms, ni leurs modèles, ni leurs textures.

> **Corrections du 3 déc. 2026** (détail et preuves dans `09-verification-references.md`) :
> - le premier biome de Snipe est **Farm**, puis Forest ;
> - Snipe compte 18 zones de 8 animaux (les 162 de l'Index incluent des catégories spéciales) ;
> - la 2ᵉ arme du tutoriel coûte probablement 30 $ ;
> - gains des mannequins : Chevalier +15, Or +50, Bonbon +100, Glace +150, Corail +250 ;
> - revente = 60 s de revenu ;
> - l'œuf prend les couleurs de l'animal ;
> - une grosse prise dure ~25 s (révélation de la mutation sur l'animal, cote qui monte cran par cran) ;
> - « CLICK TO SKIP » est gratuit ;
> - Throw Food compte aujourd'hui 20 zones, sa jauge va de 0 à 20 en studs ajoutés, et la capture n'y passe **pas** par un œuf.

---

## 1. La boucle de base (Snipe For Animals)

```
Base (hub)
 ├─ S'entraîner (clic sur mannequin) ──► +Range
 ├─ Acheter une arme (Gun Shop) ──► + dés (chance) 
 ├─ Tirer dans le couloir ──► capture d'un animal ──► œuf ──► animal
 ├─ Poser l'animal sur son plot ──► revenu passif $/s
 └─ Dépenser l'argent ──► mannequin suivant / arme suivante / slots du plot
```

- **Range** = la stat qu'on entraîne. Elle fixe jusqu'où on peut tirer dans le couloir, donc quel biome on atteint. Un marqueur flottant « MAX RANGE » est affiché dans le couloir à la distance max du joueur.
- **Arme** = la stat qu'on achète. Chaque arme donne un **nombre de dés** (dés normaux / dés or). La chance d'un tir = **produit des faces des dés** (ex. 2 dés qui font 2 et 4 → Luck x8 ; 3 dés 5·5·6 → Luck x150).
- **Biomes** en enfilade le long d'un même couloir-canyon. Chaque biome : 8 animaux, du Commun au plus rare.
- Seuils de Range observés : Savane 750 · Jungle 3K · Désert 15K · Neige 50K · Marais 200K.

### Throw Food For Animals (même genre, même structure)
- Stat entraînée = Throw Power (barres de traction). Distance du lancer = biome atteint.
- Stat achetée = la nourriture (meilleure nourriture = animaux plus rares).
- Jauge de lancer avec zone « parfaite » (viser ~20) : bonus de distance.
- 17 zones × 8 animaux, revenus qui montent d'environ ×1,5 entre deux animaux d'une même zone et de ×30 à ×60 entre deux zones au début.

---

## 2. Déroulé exact d'une capture (chronométré sur la vidéo, à 05:28)

| t (s) | Ce qui se passe | Ce qu'on voit / entend |
|---|---|---|
| 0,0 | Vue lunette dans le couloir, le joueur clique sur un animal (étiquette de rareté « RARE » au survol) | Bandeau « SHOOT AN ANIMAL! », zoom W/S sur une jauge verticale à gauche |
| 0,75 | Transition : un **coup de pinceau / tourbillon d'encre** balaie l'écran | Gros texte central « 🍀 Luck x1 🍀 » vert |
| 1,5 → 3,75 | **Lancer de dés** : les dés apparaissent un par un, tournent, s'arrêtent ; le multiplicateur grimpe (x2… x8) | Chiffre « x2 » qui pop, puis Luck x8 passe en **doré** quand il augmente |
| 4,5 | **Caméra balle** : la caméra suit la balle qui file vers l'animal | Traînée blanche, bandeau du biome (« Forest ») + « MAX RANGE » |
| 5,25 | Impact : l'animal se fige en blanc puis **explose en voxels** | Flash blanc, éclats cubiques |
| 6,75 | Un **œuf** apparaît à la place, avec « [1 in 17] » au-dessus et la taille (« BIG », « LARGE », « HUGE ») en dessous | Rayons lumineux derrière l'œuf |
| 6,75 → 9,0 | L'œuf **tremble** de plus en plus, se fissure, des éclats colorés sortent | Bandes cinéma noires en haut et en bas |
| 9,0 | **Flash blanc plein écran** | — |
| 9,75 | **Révélation** : l'animal apparaît, rayons + confettis | Nom en grand avec dégradé de la mutation (« GOLD BEAR »), rareté en couleur dessous, « +$192/s » en vert, taille |
| 10,5 | « CLICK TO CONTINUE » | Le joueur clique |
| +1 | Retour à la base, l'animal flotte au-dessus du joueur | Toast en haut : « YOU CAUGHT GOLD LARGE CHICK — 1 in 667 » avec trèfle |

**Durée tir → révélation ≈ 10 s.** Elle ne gêne pas parce qu'il se passe quelque chose de nouveau toutes les 0,75 à 1,5 s (dés, multiplicateur, caméra balle, cote, œuf qui tremble, flash). La règle à retenir : **jamais plus de ~1,5 s sans nouvel événement visuel ou sonore.**

Gros tirage (16:10) : Luck x150 → caméra sur le désert → « RUBY EMPEROR! [1 in 6] » → œuf « [1 in 24] » BIG qui devient « [1 in 210] » HUGE pendant les tremblements (la cote **monte en direct**) → « RUBY MUMMY Rare +$42.5K/s HUGE » → toast « RUBY HUGE MUMMY 1 in 6,413 — AMAZING LUCK! ».

---

## 3. Tirages : mutation et taille (tableau officiel du jeu, menu Lucky Snipe)

| Mutation | Effet | Chance moyenne | Best roll | Lucky Snipe |
|---|---|---|---|---|
| Aucune | x1 | 75,293 % | 72,617 % | 0 % |
| Silver | x1,5 argent | 11,248 % | 12,383 % | 0 % |
| Gold | x3 | 6,016 % | 6,678 % | 30 % |
| Ruby | x5 | 4,193 % | 4,679 % | 30 % |
| Rainbow | x10 | 3,251 % | 3,642 % | 40 % |

| Taille | Effet | Chance moyenne | Best roll | Lucky Snipe |
|---|---|---|---|---|
| Normal | x1 | 15,131 % | 0 % | 0 % |
| BIG! | x2 | 46,024 % | 41,208 % | 0 % |
| LARGE! | x3 | 27,853 % | 41,468 % | 0 % |
| HUGE! | x5 | 8,793 % | 13,830 % | 10 % |
| MASSIVE!! | x10 | 1,742 % | 2,765 % | 45 % |
| GIGANTIC!! | x20 | 0,331 % | 0,527 % | 30 % |
| COLOSSAL!!! | x30 | 0,126 % | 0,201 % | 15 % |

À retenir :
- La chance (dés) **ne change qu'un peu** les probabilités (75 % → 72 %). Le joueur a l'impression que les dés comptent énormément alors que l'économie reste stable. C'est voulu.
- Revenu final d'un animal = revenu de base × mutation × taille.
- La cote affichée « 1 in N » = 1 / (chance de l'espèce dans la zone × chance de la mutation × chance de la taille).
- **Lucky Snipe** (produit Robux) : garantit au moins Gold et au moins HUGE sur le prochain kill. Il est consommé seulement sur un kill, jamais sur un tir raté.

---

## 4. Progression et prix observés

**Armes (prix en $ du jeu)** : départ (2 armes communes) → 2K → 25K → 300K → 1,5M (première à lunette) → 20M → 300M → 3B → 40B → 500B → 6T → 75T → 750T → 6Qa → 40Qa → 300Qa → 1,5Qi → 6Qi → 20Qi → 300Qi. Environ **×8 à ×15 par palier**. La rareté de la carte (Common → Uncommon → Rare → Epic → Legendary → Mythic → Cosmic) change la couleur de la carte. Une rangée de petits carrés sous l'image indique les dés fournis (blancs = normaux, dorés = or).

**Mannequins d'entraînement** (Range gagnée par clic) : Bois gratuit (+1) → Paille 1,5K → Pierre 5K (+2) → Cactus 15K (+10) → Chevalier 60K → Pirate 250K (+25) → Or 1M → Bonbon 4M (+50) → Glace 15M (+100/+150) → … (+250). Le panneau d'amélioration est planté à côté du mannequin (« WOOD > STRAW $1.5K »).

**Plot** : 8 emplacements au départ, 8→10 pour 20K, 10→12 pour 40M. Clôtures améliorables (« Fence Level 2 » 20K). Bouton « EQUIP BEST ».

**Index** : 162 animaux, ~20 biomes de 8 (Forest, Savanna, Jungle, Desert, Snow, Swamp, Ocean, Deep Sea, Dino, Spooky, Volcano, Robot City, Alien Planet, Mystery, Scaled (œuf Robux), Event…). Compléter un biome débloque une **traînée** (trail) avec bonus permanent : +2 % range, +4 % cash, +4 % range, +6 % cash… jusqu'à +18 %.

**Raretés** (couleurs des cartes) : Common (gris) · Uncommon (vert) · Rare (bleu) · Epic (violet) · Legendary (or) · Mythic (rouge) · Secret (gris foncé) · Ancient (brun) · Divine (rose) · Ethereal (turquoise) · Cosmic (violet profond) · Eternal (cyan).

---

## 5. Monétisation (Shop Robux observé)

| Produit | Prix (R$) |
|---|---|
| Œuf « Scaled » (6 animaux, 40/27/18/10/4/1 %, multiplicateurs 75 % → 600 %) | 79 · 199 (x3) · 649 (x10) |
| Œuf Rainbow (LIMITED, animal Rainbow MASSIVE garanti) | — |
| Packs d'argent (+50K, +235K, +500K, +1,41M) | 24 · 59 · 79 · 199 |
| Packs de Range (+100, +1K, +10K) | 39 · 99 · 179 |
| Dés supplémentaires : Gold / Rainbow / Void / Glitch (chacun 0/8 achetables) | 27 · 69 · 299 · 499 |
| Lucky Snipe x1 / x3 / x10 | 14 · 39 · 123 |
| Game pass x2 Cash | 99 |
| Game pass x2 Range | 149 |

Détails importants : étiquettes « Good Value » / « Most Value » sur les gros packs, bouton **GIFT** pour offrir à un joueur du serveur, champ de codes en bas du Shop, bouton Lucky Snipe permanent en haut à droite avec son prix (« 14 R$ ») et un bouton DETAILS.

**Gratuit / rétention** : coffre gratuit (aimer le jeu + rejoindre le groupe → x2 argent et x2 range pendant 10 min), événements météo toutes les ~25 min avec compte à rebours (« Soleil doré : 50 % d'or »), événement saisonnier annoncé sur un panneau (« WINTER IS COMING — 2X TRAIN 5 MIN FREE »), PNJ « Chasseur de primes » débloqué au Désert, classements physiques dans le hub (Most Animals, Top Money, Luckiest Catch).

---

## 6. Tutoriel (0:00 → 1:27, 2 captures en 85 s)

1. « HUNT YOUR FIRST ANIMAL! » : un chemin lumineux au sol + chevrons jaunes guident vers le poste de tir.
2. « SHOOT AN ANIMAL! » → première capture (poussin commun, cinématique complète).
3. Retour base, l'animal flotte au-dessus du joueur → le poser sur le plot (cercle blanc au sol).
4. « BUY A TRAINING DUMMY! » (coûte 1 $, donc immédiatement achetable).
5. Entraînement : chaque clic affiche « +1 » qui monte, la Range grimpe (3 → 9 → 17 → 24).
6. « PRESS LEAVE! » (gros bouton rouge).
7. « BUY A NEW GUN! » → Gun Shop, 2ᵉ arme à 50 $.
8. « SHOOT AGAIN! » → 2ᵉ capture (renard).
9. Barre verte « Tutorial complete! ».

Chaque étape = **un seul objectif** affiché en très gros en haut au centre, plus un guidage physique au sol. Le joueur n'a rien à lire.

---

## 7. Interface (HUD permanent)

- **Gauche** : 2 grosses tuiles carrées arrondies, icône + libellé dessous : Shop (panier rouge), Index (livre bleu).
- **Droite** : tuile patte (My Animals). En haut à droite : badge Lucky Snipe (trèfle, prix, DETAILS).
- **Bas gauche** : Range (cible rouge + nombre rouge) et argent (billets + nombre vert), gros chiffres avec contour sombre, abréviations K/M/B/T/Qa/Qi.
- **Bas centre** : hotbar d'1 slot (l'arme).
- **Bas droite** : icône météo + compte à rebours.
- **Haut centre** pendant l'entraînement : « RANGE: 410 » + « NEXT: SAVANNA » + barre de progression 410/750.
- Popups « NEW GUN UNLOCKED! / NEW DUMMY UNLOCKED! » en haut à gauche du centre : bandeau violet, icône, nom, prix, bouton BUY. Ils apparaissent **dès qu'un achat devient abordable**.
- Fenêtres : corps bleu nuit presque noir, **bandeau de titre coloré selon le menu** (Gun Shop vert, Shop violet, Index bleu, Sell rouge, My Animals jaune, Lucky Snipe vert clair), bouton fermer carré rouge avec X blanc, fond du jeu flouté derrière.
- Boutons de prix : vert = abordable, rouge = trop cher, bleu = équipé, blanc = équiper.
- Police : très grasse et arrondie, contour sombre épais, dégradés sur les titres de révélation.

---

## 8. Direction artistique observée (Snipe)

- Tout est en **voxels façon briques à tenons** (style LEGO) : sol damier à deux verts, murs de canyon terre brune avec bord d'herbe en escalier pixelisé, arches de grottes bordées de briques bleu clair, arbres cubiques.
- Animaux voxel, silhouettes très lisibles, 1 à 3 couleurs principales + yeux noirs.
- Couleurs extrêmement saturées : vert herbe ≈ `#40F71C`, terre ≈ `#784440`, ciel bleu vif, bloom fort.
- Les événements météo changent tout l'éclairage (Soleil doré : ciel orange-rouge, tout devient chaud), ce qui renouvelle la carte sans nouveau contenu.
- VFX en **2D dessinés à la main** (traits d'encre noirs et blancs façon manga, rayons de lumière, confettis) par-dessus la 3D voxel. Ce mélange 3D simple et VFX 2D expressifs donne l'aspect « pro ».

---

## 9. Ce qu'on garde pour Slash For Animals

| Snipe | Slash |
|---|---|
| Range (entraînée) | **Saut** (entraîné) : distance du saut = biome d'atterrissage |
| Arme (achetée) → dés | **Lame** (achetée) → dés **et** style d'attaque (pas de dégâts) |
| Viser dans la lunette | Mode **Sniper** : ralenti de 7 s en 1re personne avant l'atterrissage, on choisit l'animal |
| Jauge de Throw Food (viser 20) | Jauge 0–25 : 20 = distance max, 20–25 = EXCEPTIONNEL (Luck ×2, distance +15 %) |
| Lancer de nourriture (animal au hasard) | Mode **Lancer** : la lame lancée frappe un animal au hasard, avec un REBOND parfois |
| Caméra balle | Caméra qui suit la lame lancée, ou vol du saut |
| Impact | **Attaque façon anime** en 4 paliers : plus la prise est rare, plus c'est long |
| Œuf → révélation | Identique : la mutation se révèle sur l'animal, puis l'œuf **sort de l'animal** |
| Lucky Snipe | **Lucky Slash** |
| Mannequins (on tire dessus) | **Mannequin** amélioré sur place, qu'on **slashe** avec sa lame : les coups changent selon le set d'attaque de la lame, bulle x2 conservée |
