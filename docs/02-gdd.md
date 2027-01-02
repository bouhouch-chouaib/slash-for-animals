# 02 — Game Design Document : Slash For Animals

> Les chiffres sont des **valeurs de départ**. Ils vivent tous dans `ReplicatedStorage/Config` (voir `05-bestiaire-economie.md`) pour être réglés après les playtests sans toucher au code.
>
> Révision du 3 déc. 2026 : le combat au spam-clic est supprimé. Il est remplacé par deux modes de capture, **Lancer** et **Sniper**, choisis par Chouaib. Les passages marqués **[À VALIDER]** sont des propositions de Claude qui attendent son accord (un seul au 4 déc. : la cote d'une prise Lucky Slash, §7). La stat d'entraînement s'appelle **Range**.

## 1. Pitch

Tu t'entraînes au mannequin pour gagner de la **Range** (ta portée), puis tu captures depuis le bord du couloir-canyon, de deux façons :
- **Lancer** : tu jettes ta lame depuis la base. Elle file dans le couloir et frappe un animal au hasard là où elle tombe. Parfois un bouton **REBOND** lui permet d'aller un peu plus loin.
- **Sniper** : tu sautes. Avant l'atterrissage, la vue passe en 1ʳᵉ personne : tu **choisis** ta proie parmi les animaux qui traversent le couloir et tu fonds sur elle avec une attaque aérienne façon anime.

L'animal frappé meurt, un **œuf sort de son corps** et éclot sur place. Tu rentres poser ton nouvel animal sur ton plot pour qu'il te rapporte de l'argent. Plus tu vas loin, plus les animaux sont rares et rentables ; plus la prise est rare, plus l'attaque est longue et spectaculaire.

## 2. Boucle principale

```
            ┌────────────── Argent $/s ◄──────────── Plot (animaux posés)
            ▼                                                   ▲
  Acheter : mannequin / lame / slots                            │
            │                                                   │
            ▼                                                   │
  Mannequin (coups auto) ──► RANGE ──► Plateforme : mode + jauge 0–25
                                         │
                ┌────────────────────────┴───────────────────────┐
           LANCER (lame lancée)                       SNIPER (saut + visée sans limite)
           animal au hasard + REBOND parfois          animal choisi en 1re personne
                └────────────────────────┬───────────────────────┘
                     Dés de chance ──► Attaque (longueur selon la rareté)
                                         │
                Révélation mutation ──► Œuf qui sort de l'animal ──► Éclosion
                                         │
                               Retour base, l'animal suit ─┘
```

Une boucle complète dure **15 à 30 s** : environ 15 s en Lancer pour une prise commune, jusqu'à 30 s en Sniper pour une prise rare. Le joueur doit pouvoir enchaîner 100 boucles sans lassitude : chaque étape a son petit pic de dopamine.

## 3. Stats du joueur

| Stat | Comment elle monte | Ce qu'elle fait |
|---|---|---|
| **Range** (`Range`) | Entraînement : le personnage slashe son **mannequin** automatiquement (paille, bois, bambou…) | Distance max du lancer et du saut, donc biome atteint |
| **Lame** (`Blade`, objet équipé) | Achat au Blade Shop (on commence avec un couteau de poche) | Dés de chance **et** style d'attaque : son set d'animation (à l'entraînement comme en capture), ses VFX et sa technique signature (voir `07` §3 bis). La lame n'a **pas** de stat de dégâts |
| **Dés** (`Dice`) | Fournis par la lame (les dés Robux ne se vendent plus depuis le 17 déc. ; ceux déjà achetés restent) | Chance = produit des faces → améliore mutation et taille |
| **Baies de chance** (`Berries`) | Achetées dans la boutique Robux, mangées sur la bande de lancement | Chances d'une mutation (Or, Arc-en-ciel, Diamant) ou de la taille MASSIVE x2 pour la prochaine capture |
| **Argent** (`Cash`) | Revenu passif des animaux posés | Tout acheter |

## 4. La plateforme et la jauge (commun aux deux modes)

### 4.1 Plateforme de lancement
- Au bout de la base, une **bande de lancement** commune à tous les joueurs, en travers de l'entrée du grand couloir-canyon qu'elle surplombe (appelée « plateforme » dans la suite). Il n'y a pas de bouton à presser pour commencer : passer la ligne suffit.
- **En passant la ligne, le joueur perd la main** (demande du 13 déc., comme la référence) : il ne marche, ne tourne et ne saute plus jusqu'à la fin du lancer. L'écran passe au noir, puis s'ouvre sur une courte **scène de préparation** (2 s) : le perso, toujours placé au **centre de la bande**, de face, lance sa lame en l'air, la rattrape et la pointe vers le couloir. Noir de nouveau, puis la jauge. Un appui pendant la scène la passe. Tous les joueurs se préparent donc au même point : ils se traversent, et chacun ne voit que lui.
- Écran de la jauge :
  - la caméra passe **basse derrière l'épaule droite** : le perso à gauche de l'écran, la jauge à droite, le couloir devant. La caméra est fixe, le perso tient sa lame ;
  - **mur rouge** en travers du couloir à la limite de la Range (16 studs après le point d'arrivée à pleine puissance, `Launch.Wall.Ahead`), translucide, avec « RANGE MAX » et le nom du biome au-dessus. Chaque joueur voit le sien. En Sniper, il reste jusqu'au choix de la proie, mais son texte s'efface dès le saut (23 déc.) : les bandeaux annoncent d'abord les biomes traversés, puis celui d'arrivée ;
  - **sélecteur de mode** au bord droit, à côté de la jauge : `LANCER` / `SNIPER`. Le dernier choix est mémorisé dans `Settings.PreferredMode` ;
  - bouton **RETOUR** dessous (touche X, B à la manette) : noir, le joueur est reposé dans le hub, dos au couloir, et reprend la main. C'est la seule façon de quitter sans lancer.
- Les deux modes sont disponibles dès le départ. Seul le tutoriel impose l'ordre (Lancer d'abord, Sniper ensuite).

### 4.2 Jauge de précision 0 → 25
- Barre **verticale** graduée de 0 à 25. Un curseur fait l'aller-retour 0 → 25 → 0 (aller simple en 1,2 s). **Un seul appui**, n'importe où (ou E, Espace, A), l'arrête et lance. On note `g` la valeur obtenue.
- **De 0 à 20** : c'est la puissance. **20 = la distance max du joueur** (sa Range). Plus `g` est bas, moins on va loin : `Range effective = Range × g / 20`.
- **De 20 à 25 : zone EXCEPTIONNELLE.** Elle est étroite à l'écran (12 % de la hauteur de la barre) et le curseur y va 1,6 fois plus vite, donc elle est dure à attraper. Si le joueur s'y arrête :
  - **bonus de distance** : Range effective = Range × 1,15, plafonné à la fin du dernier biome débloqué ;
  - **bonus de chance** : la Luck des dés est **multipliée par 2** pour cette capture ;
  - retour : texte « EXCEPTIONNEL ! » + son `perfect_ding` + étoiles.
- Le joueur ne peut jamais dépasser la fin du dernier biome débloqué, quel que soit le bonus.
- Option dans les paramètres : un **curseur « Distance visée »** pour viser volontairement moins loin (viser un biome précédent pour compléter l'index). Sa barre a un segment par biome débloqué (doc 04 §4.7). Il plafonne la Range utilisée à une **Range fixe** (`Settings.TargetRange`, 0 = toute sa Range) : le joueur reste sur le biome choisi même quand l'entraînement fait monter sa Range. La jauge s'applique ensuite.

### 4.3 Conversion Range effective → position dans le couloir
Le couloir est découpé en zones de **104 studs** (3 portes par côté ; 23 déc., demande de Chouaib : depuis la base, on voit d'un coup d'œil plusieurs biomes d'avance ; 200 avant). La Prairie commence à la ligne du lobby (`Zones.Layout.Head = 0`, 23 déc., demande de Chouaib) : ses premières portes sont à 24 studs, et les caméras des scènes restent du côté du couloir (`WorldLayout.offHub`). Seuils `T[i]` de chaque zone (doc 05 §2), avec `T[1] = 0` pour la Prairie.

```
J = Range effective (après jauge, bonus et plafonds)
zone i = la plus grande telle que T[i] <= J
si i = 1 (Prairie) : avancement = J / T[2]                                  -- linéaire, car T[1] = 0
sinon              : avancement = log(J / T[i]) / log(T[i+1] / T[i])         -- entre 0 et 1
  -- pour la dernière zone ouverte (Paradis), T[i+1] = T[i] × (T[i] / T[i-1])
distanceStuds = 200 × (i - 1) + 40 + avancement × 120                          -- jamais collé aux bords
```

**Position dans la zone et rareté** (demande de Chouaib du 16 déc., remplace la répartition du 13 déc.) : chaque zone a **3 paires de portes** face à face, et tous les animaux du biome y passent, à deux exceptions près :
- **1ʳᵉ paire** : tous sauf les deux plus rares (rangs 0 à 5) ;
- **2ᵉ paire** : tous (rangs 0 à 7) ;
- **3ᵉ paire** : tous sauf les deux plus communs (rangs 2 à 7).

On capture une espèce de la paire où l'on arrive. Le **dernier animal de chaque biome** (rang 7) est de loin le plus dur à trouver, pour que l'attraper soit un événement. Plus une espèce est rare, moins elle traverse et moins on a de chances de l'avoir (doc 05 §1).

Ainsi, viser 20 sur la jauge, réussir l'EXCEPTIONNEL et le REBOND ont tous un intérêt concret : aller plus loin dans la zone donne accès aux animaux les plus rares.

## 5. Mode LANCER

1. Le joueur arrête la jauge.
2. Les dés roulent tout de suite (voir §7).
3. Animation de lancer : **plus la lame est forte et la jauge bien arrêtée, plus elle est épique** (demande de Chouaib, 17 déc. 2026 ; avant : selon la distance, puis le biome). Quatre variantes (§8) : le geste (0,6 à 2,6 s), les plans de caméra, le vol (1,5 à 3,7 s) et les effets montent ensemble, détail dans `07` §B1. La caméra suit ensuite la lame dans le couloir. Le bandeau de chaque biome traversé glisse en haut de l'écran.
4. **REBOND** : à chaque lancer, une chance sur 4 (`Launch.Rebound.Chance`) qu'en fin de course la lame frappe un rocher.
   - Le temps ralentit et un gros bouton **REBOND !** apparaît pendant 2,0 s.
   - S'il est pressé, la lame rebondit et va **10 % plus loin**, sans dépasser la fin du dernier biome débloqué.
   - S'il ne l'est pas, elle retombe au point prévu.
5. **Impact** : la lame frappe un animal du point d'arrivée. Son espèce est tirée au sort par le serveur selon les poids d'apparition de la zone, selon la paire de portes atteinte (§4.3). Le joueur ne choisit pas.
6. Attaque (§8) avec la lame seule : elle arrive de loin et joue sa technique, la même qu'en Sniper, sans les plans du joueur.
7. Suite commune : révélation de la mutation, œuf, éclosion (§9).

Le joueur reste sur la plateforme pendant tout le mode Lancer ; il n'y a pas de téléportation. À la fin, la jauge revient aussitôt, sans rejouer la scène de préparation : il peut relancer, ou appuyer sur RETOUR pour rapporter sa prise.

Animaux du couloir : à leur taille par défaut, ils traversent d'une porte à celle d'en face, chacun à sa façon et toujours seul, jamais en troupeau (doc 05 §3 bis). Tous les joueurs voient les mêmes (doc 06 §4). En Lancer, ils ne servent que de décor : l'animal frappé est créé à l'impact par le client, avec l'espèce choisie par le serveur.

## 6. Mode SNIPER

1. Le joueur arrête la jauge.
2. **Saut** : il s'accroupit, décolle (`Jump_Launch`) et vole en cloche au-dessus du couloir. La trajectoire est calculée côté serveur et jouée côté client.
   - La caméra est derrière le joueur.
   - Le FOV passe de 70 à 85.
   - Des lignes de vitesse apparaissent sur les bords de l'écran.
   - Le bandeau de chaque biome traversé s'affiche.
   - Le joueur prend son élan, le sol éclate, il part en diagonale puis file à plat, lame en main. **Quatre variantes selon la lame et la jauge** (§8), de plus en plus épiques (doc 07 §B2). L'élan dure 0,65 / 0,9 / 1,35 / 2,1 s.
3. **Les proies sont les animaux du couloir** (demande de Chouaib, 16 déc.) : rien n'est créé pour le saut. Le joueur arrive et vise ceux qui étaient déjà en train de traverser ; ils continuent leur route, et d'autres peuvent sortir d'une porte pendant la visée. Chaque espèce passe aussi souvent que sa cote le dit (§4.3).
4. **Mode concentration** (au sommet de la cloche, avant d'atterrir) :
   - l'image se fige, un trait de lame la coupe en biais et les deux moitiés d'encre s'ouvrent sur la **1ʳᵉ personne** (0,45 s) ;
   - **pas de ralenti** : les animaux marchent à leur vitesse normale. La vue est prise d'assez loin et d'assez haut pour en voir plusieurs portes à la fois ;
   - le couloir passe au crépuscule et chaque animal à portée est éclairé par son projecteur, sur un cercle à la couleur de sa rareté ; les Épiques et plus ont une colonne de lumière ;
   - **trop loin** : au-delà du mur rouge, les animaux restent dans l'ombre, sans étiquette. Le message « TROP LOIN ! » n'apparaît que si le joueur en vise un : viseur et silhouette rouges, et le clic est refusé (son d'erreur, le message se secoue) sans perdre le tour ;
   - durée : **sans limite** (17 déc. 2026, demande d'Alexandre) : plus de chrono, le joueur vise tant qu'il veut. Un petit bouton **RETOUR** en bas à droite (X au clavier, B à la manette) annule la visée : le serveur ramène le joueur au hub, sans capture, sans dés, ticket et appât gardés. Le bouton disparaît dès qu'il a tiré, et n'existe pas dans le tutoriel. Une visée oubliée est annulée d'office après 3 min (`Launch.Sniper.AimIdleSeconds`) ;
   - au-dessus de chaque animal : `RarityTag`. Au survol, l'animal continue sa route (il ne s'arrête pas et ne se retourne pas) : la vue se resserre comme une lunette, deux griffes de lame l'encadrent, une carte donne nom, cote « 1 sur N », revenu et « NOUVEAU ! » si l'espèce manque à l'Index ;
   - **barre de recul** (22 déc. 2026, demande de Chouaib) : une barre verticale au bord gauche. Curseur en haut : le point d'arrivée ; plus on le baisse, plus le point de vue recule dans le couloir, jusqu'à **l'entrée de la Prairie**, même depuis le Paradis (23 déc. ; avant : 3 biomes au plus), pour prendre un animal déjà passé. Souris ou doigt sur la barre, molette, flèches ou S / W, croix haut / bas à la manette. L'animal rapporte ce que vaut son propre biome. Absente du tutoriel. Le serveur borne le recul (`Launch.Sniper.Rewind`) ;
   - **aimant de visée** sur mobile et manette : un toucher ou un viseur à moins de 80 px de l'écran d'un animal se colle à lui. Sur PC, la zone de clic d'un animal est 1,5 fois plus grande que son modèle ;
   - **clic** : verrouillage immédiat, sans attendre le serveur : image d'impact aux couleurs de la rareté (proie blanche), la caméra fond sur la proie, son nom s'affiche en grand, sans fond, les autres tombent dans l'ombre.
5. **Pas de chrono** : il n'y a donc plus de tirage au hasard en fin de visée. Si l'animal verrouillé n'est plus valable quand le serveur répond (parti, déjà pris), le serveur en prend un au hasard parmi ceux à portée et la capture continue : un tir ne rate jamais.
6. Les dés roulent (tout reste figé), puis **attaque aérienne** (§8) : le joueur fond sur l'animal et le frappe en plein vol. Il atterrit à l'endroit de l'animal.
7. Suite commune (§9), puis retour à la base.

## 7. Dés et chance

- La chance **L** = produit des faces de tous les dés, multiplié par 2 si la jauge est EXCEPTIONNELLE.
- Types de dés et faces : dé normal 1 à 6, or 2 à 6, arc-en-ciel 3 à 6, void 4 à 6, glitch 5 à 6.
- **Moment du lancer de dés** :
  - en Lancer, juste après la jauge ;
  - en Sniper, juste après le choix de l'animal.
- Mise en scène (refaite le 14 déc.) : une **machine à chance** avec un rouleau par dé, dont les chiffres sont les faces du dé. Une meilleure lame a donc plus de rouleaux, avec des chiffres plus hauts. **La multiplication est le spectacle** : à chaque arrêt, le chiffre bondit hors de son rouleau, percute le total et le multiplie (x3, puis x12, puis x60…), de plus en plus fort ; le total est le nombre par lequel la chance est multipliée. Il change de couleur à 4, 10, 40 et 100 (arc-en-ciel), puis explose au centre dans une image d'impact.
- **Espèce** :
  - en Sniper, c'est le joueur qui la choisit parmi celles présentes ;
  - en Lancer, elle est tirée au sort.
  Dans les deux cas, la rareté de l'espèce vient de son poids d'apparition (« 1 sur N »).
- **Mutation** et **taille** : tirées côté serveur **au moment où la cible est fixée**, c'est-à-dire à l'impact en Lancer et au verrouillage en Sniper. Le résultat est envoyé au client au début de la cinématique pour qu'il la scénarise. L'animal est donné tout de suite côté serveur : il n'y a plus d'échec possible.
- Effet de L :
  1. pour chaque issue autre que la plus commune, `p' = p × L^0,25` ;
  2. **puis on renormalise tout le tableau** (on divise chaque p' par la somme).

  Ordres de grandeur : « aucune mutation » vaut 75 % à L = 1, 64 % à L = 8, 46 % à L = 150. La plus rare, **Diamant**, sort 1 fois sur 1 250 à L = 1. Un animal énorme sort toujours plus souvent qu'un animal Rubis ou Diamant (17 déc., doc 05 §4).
- **Fin des longues séries de malchance** (23 déc. 2026, demande de Chouaib ; `Rolls.Pity`, `RollMath.pity`) : « on ne change pas la chance, on change la malchance ». La chance de départ reste la même. Chaque prise sans rien de rare ajoute sa chance à la malchance du joueur, sauvegardée ; au-delà de 0,75, la chance monte à chaque prise jusqu'à ce que ça tombe, puis tout repart de zéro. Trois compteurs : **mutation** (Rubis et plus), **taille** (GIGANTIC et plus), et en Lancer le **dernier animal du biome**. Un Lucky Slash, une prise du tutoriel ou un animal de passage n'y touchent pas. La cote affichée reste la vraie rareté ; les chances montrées avant un achat, elles, sont celles du moment. Rien ne l'annonce à l'écran. Chiffres : doc 05 §4.
- **Baies de chance** (17 déc. 2026, demande d'Alexandre ; `Config/Berries`, à la place des dés en plus de la boutique) : quatre baies, **Or**, **Arc-en-ciel** et **Diamant** pour la mutation, **Massive** pour la taille. Une baie multiplie par 2 les chances de son issue pour la **prochaine capture**, puis le tableau est renormalisé (Or 6 % → ~11 %, Diamant 0,08 % → ~0,16 % à L = 1). Elle marche aussi avec un Lucky Slash (dans ses tables). La cote affichée reste la vraie rareté du résultat, sans la baie.
  - Achetées dans la boutique, elles vont dans un **stock** sauvegardé. Sur la bande de lancement, un panneau à gauche les montre avec leur nombre ; le joueur choisit d'en **manger** une ou non. Sans baie, EN ACHETER le ramène au hub et ouvre la boutique sur les baies.
  - Au plus **une baie de mutation et une baie de taille** à la fois : une baie mangée attend la capture suivante, qui la consomme (même si le joueur quitte la bande ou le jeu). Le tutoriel ne les consomme pas.
  - **Scène** (2 s au plus, demi-tours compris ; chez le joueur, elle part au clic sans attendre le serveur) : il se tourne vers sa caméra, la baie surgit dans la main gauche, trois bouchées (elle rétrécit, miettes), puis elle est avalée : bras levés en V, onde au sol, gerbe d'étoiles, nom de la baie au-dessus de la tête. Il se remet face au couloir. Ensuite le joueur **brille** tant que la baie attend : voile de couleur qui défile vite (inspiré des bonus d'invincibilité des jeux de plateforme), lumière et étoiles. **Tout le serveur le voit** (attributs du joueur `BerryMutation`, `BerrySize`, `BerryEaten`).
- **Lucky Slash** (consommable) : la prochaine capture est au moins Or et au moins HUGE, avec ces répartitions (Or 36 / Rubis 32 / Arc-en-ciel 27 / Diamant 5 ; HUGE 10 / MASSIVE 45 / GIGANTIC 30 / COLOSSAL 15). Comme chaque capture réussit, il est consommé à la capture suivante. **[À VALIDER]** La cote affichée d'une prise Lucky Slash est calculée avec les répartitions normales (à la chance L du lancer) : elle dit la vraie rareté du résultat, pas « 1 sur 3 ».

## 8. L'attaque : le palier vient de la lame et de la jauge

**Révision du 17 déc. 2026, demande de Chouaib** : le spectacle dépend de la **jauge** et du **niveau de la lame**, plus du biome (du 14 au 16 déc. : la distance et la rareté, puis un palier tous les 4 biomes).

Le serveur calcule le palier au moment où la jauge s'arrête (`Config/Launch.ShowTiers`, `GaugeMath.showTier`). Ce seul numéro règle le geste et le vol du Lancer, le décollage du Sniper et l'attaque.

1. **La lame donne le palier de départ** : un de plus toutes les 5 lames.
2. **La jauge le décale** : arrêtée avant 15, un palier de moins ; de 15 à 20, rien ne change ; EXCEPTIONNEL, un de plus. Toujours entre 1 et 5.

| Lames | Jauge sous 15 | Jauge de 15 à 20 | EXCEPTIONNEL |
|---|---|---|---|
| 1 à 5 | 1 | 1 | 2 |
| 6 à 10 | 1 | 2 | 3 |
| 11 à 15 | 2 | 3 | 4 |
| 16 à 20 | 3 | 4 | 5 |
| 21 à 25 | 4 | 5 | 5 |

| Palier | Lancer (`07` §B1) | Décollage Sniper (`07` §B2) | Attaque |
|---|---|---|---|
| 1 | Jet sec | Pas éclair | La scène de la lame |
| 2 | À pleine jambe | Grand bond | La scène de la lame |
| 3 | Toupie | Éclair supersonique | La scène de la lame, en **version longue** |
| 4 | Le ciel | Cataclysme | La scène de la lame, en version longue |
| 5 | Le ciel | Cataclysme | **L'apocalypse** : ~15,5 s en Sniper, ~13,3 s en Lancer (détail dans `07` §C1) |

La rareté ne change pas le palier. Elle compte encore autrement :
- une **grosse prise** (cote d'au moins 1 sur 1 000, `Throws.LongOneIn`) joue la version longue de la scène, même avec une petite lame ;
- les **animaux d'événement** (Météo, Mystère), qui ne sont d'aucun biome, gardent toujours l'apocalypse (`ShowTiers.EventRarities`).

En mode Lancer, c'est la lame seule qui joue la scène. En mode Sniper, c'est le joueur en plein vol.

**Nouvelle direction (13 déc. 2026, décision de Chouaib) : le joueur LANCE son arme, il ne frappe plus au contact.** Chaque lancer est une petite scène de manga en plusieurs plans. Quatre choses la font varier :
- **le type d'arme** : le katana part tout droit comme une flèche et traverse l'animal ; le couteau file pointe en avant ; la machette tourne à plat et revient ; l'épée géante part vers le ciel et retombe sur l'animal ;
- **la lame** : une lame rare joue sa technique à chaque capture (Croc de Braise : le Cercle de feu) ;
- **la chance tirée aux rouleaux** : dans les 20 % meilleurs tirages possibles de la lame, ou sur un EXCEPTIONNEL, elle **s'éveille** (gros plan sur les yeux, lame géante, explosion vue de loin). Même le premier couteau peut s'éveiller ;
- **le palier** (lame et jauge) : à partir du palier 3, ou sur une grosse prise, les plans durent plus longtemps ; au palier 5, c'est une autre scène, la même pour toutes les lames, aux couleurs de chacune ;
- **la mutation Diamant** : quelle que soit la prise, l'Impératrice de diamant descend du ciel et choisit l'animal (doc 07).

Le résultat reste décidé par le serveur, la scène n'y change rien. Fait : les 25 lames, en mode Sniper (`Config/ThrowScenes`, détail dans `07` §C1) ; les 19 qui ne sont pas encore en vente ont été faites en avance, à la demande de Chouaib. Le mode Lancer joue les mêmes scènes depuis le 14 déc. : la lame arrive de loin, le joueur n'y apparaît pas.

## 9. Suite commune : mort, fumée, œuf, craquements, éclosion, animal dans la nature

Timeline détaillée dans `07-cinematique-vfx-sfx.md` §C2 (révisée le 14 déc. 2026).

1. Coup final : arrêt sur image, l'animal **meurt** : il retombe et reste couché.
2. **Un œuf sort de son corps** dans une fumée en gros cubes. Il a les couleurs et les traits **de l'espèce**. La cote de l'espèce est affichée au-dessus, la taille en dessous.
3. **Craquements** : l'œuf gonfle, se secoue et **grandit d'un cran de taille à chaque fois**, jusqu'à sa vraie taille : « BIG! / LARGE! / HUGE! » saute sur le côté, la cote monte, des morceaux de coquille tombent et la lumière sort. Une taille Normal craque une fois. Le nombre de crans dépend de la taille finale, donc une grosse prise dure plus longtemps. Un dernier gonflement pour rien fait douter.
4. **L'œuf explose** et l'on voit l'animal **dans son milieu naturel** (prairie, savane, jungle, désert, toundra), **avec sa mutation** (Argent, Or, Rubis, Arc-en-ciel, Diamant), annoncée en grand avec la cote finale ; la lumière de l'œuf en donne la couleur juste avant.
5. Fiche : nom avec dégradé de mutation, rareté, « +$X/s », taille. « CLIQUE POUR CONTINUER ».
6. Un bouton **PASSER** est disponible gratuitement, tutoriel compris : il y arrive après 3 s (23 déc. ; `Cinematic.Skip.TutorialAfter`), le temps de voir l'attaque partir. **Toute première capture** (25 déc., accord de Chouaib ; `Cinematic.First`) : PASSER est là dès le lancer, et la séquence est environ deux fois plus courte (`07` §C2).
7. Fondu au noir (0,3 s) → dans les deux modes, le joueur est **devant sa base, l'animal porté au-dessus de la tête, bras levés** (demande de Chouaib du 14 déc.). Toast en haut : « TU AS CAPTURÉ : POUSSIN OR LARGE — 1 sur 214 ». Il le pose dans sa base (§10).

## 10. Base et plot

- Chaque joueur (6 max par serveur) a un **plot** clôturé dans le hub, avec son nom et son revenu total flottant au-dessus (« 1,2K $/s »). Les plots sont attribués **du centre vers les côtés** (3, 4, 2, 5, 1, 6) : le nouveau joueur reçoit le plot libre le plus proche du centre.
- **5 niveaux de base**, achetés sur le panneau à droite du portillon (« 🐾 8 > 10 » et le prix) : Enclos 8 animaux, Ranch 10 (80K), Manoir 12 (20B), Palais 14 (60Qa), Sanctuaire céleste 16 (7Sp) — mêmes places que le jeu de référence, prix à nous depuis le 17 déc. (doc 05 §8). Chaque niveau a **son propre modèle**, qui sort du sol pièce par pièce, et **agrandit la base vers l'arrière** (de 38 à 70 studs de long, doc 05 §8 ; 23 déc.). Aucune place attitrée pour les animaux. Au dernier niveau, le panneau montre juste le nombre d'animaux.
- **Poser un animal** : un cercle au sol montre l'endroit, sous la souris, ou devant le joueur au doigt et à la manette ; clic (ou bouton POSER) : l'animal saute des mains jusqu'au cercle. On peut marcher avec, le ranger dans le sac (RANGER) et le reprendre plus tard. Lancer une jauge ou l'entraînement le range tout seul ; rien n'est jamais perdu.
- **Base pleine** : trois boutons. **ÉQUIPER LES MEILLEURS** : l'animal de la base qui rapporte le moins va dans le sac et le nouveau prend sa place (s'il rapporte moins que tous les autres, il reste en main). **MES ANIMAUX** : choisir soi-même lesquels ranger. **RANGER** : le garder dans le sac.
- **Sac à dos** : un animal du sac ne rapporte rien ; on peut le laisser, le reposer ou le vendre.
- **Les animaux posés se promènent où ils veulent** dans la clôture, chacun à sa façon (allure, arrêts, courses et bonds de son espèce) : ils contournent ceux de leur taille, et les petits passent sous les grands.
- **Un animal garde la taille qu'il avait en sortant de l'œuf**, dans les mains du joueur comme dans la base, même colossal : à partir de MASSIVE, il déborde de la base et peut couvrir la moitié du lobby, c'est voulu. S'il passe entre la caméra et le joueur, il devient transparent pour ce joueur ; sous le ventre d'un géant, seules ses pattes comptent. Le réglage « Petits animaux » (Paramètres) les montre tous en petit à celui qui le veut.
- Menu **Mes animaux** : Ranger / Poser / Vendre / **ÉQUIPER LES MEILLEURS**.
- Quand la base est pleine : les animaux vont dans l'**inventaire** (sac), vendables au PNJ Vente. **Prix de revente = 60 s du revenu de l'animal** (valeur de Snipe, à régler dans Config).
- Chaque animal posé affiche son nom, sa taille et son « $X/s ». Il marche, s'arrête et joue son `Idle`.
- Le revenu tombe chaque seconde directement dans l'argent (pas de collecte manuelle), avec un petit « +$X » qui flotte au-dessus du plot toutes les 5 s.
- **Hors ligne** (16 déc. 2026, demande de Chouaib) : les animaux posés rapportent autant que si le joueur était là, jusqu'à **12 h** par absence (`Plot.Offline`). À son retour, le panneau « WELCOME BACK! » montre le gain et le verse (`04` §4.8) ; une absence de moins d'une minute est versée sans panneau. Un gain pas encore encaissé n'est jamais perdu. Quand le joueur ouvre le menu de Roblox, « YOU EARN MONEY WHILE OFFLINE » s'affiche (`04` §4.9). Essai : `/away <minutes>`.

## 11. Entraînement au mannequin

Même principe que les mannequins de Snipe, mais **les coups sont automatiques** : le joueur lance l'entraînement, son personnage slashe le mannequin tout seul, et la Range monte de plus en plus vite. Il n'a que deux actions possibles : cliquer la **bulle x2** (ou x3) et **QUITTER**. (Décision du 3 déc.)

- **Un mannequin par plot**, dans le **coin d'entraînement** à droite du portillon, à côté de son panneau d'amélioration. Il est posé sur un **socle qui change avec le mannequin** (bois clair, planches, bambou, pierre…). Il est **amélioré sur place** : acheter le suivant remplace le modèle et son socle (pop + son `dummy_upgrade`). Le joueur commence sans mannequin ; le 1er coûte 1 $ (tutoriel).
- Un **cercle blanc en pointillés** est tracé au sol devant la clôture ; au repos, le mannequin attend au bord du cercle, côté pelouse, tout près. **Entrer dans le cercle lance l'entraînement** (pas de touche à presser ; si le serveur ne le voit pas encore dedans, le client redemande) : le personnage se met en garde au centre, face à la pelouse, **figé** (plus de déplacement, de saut ni de réinitialisation : seul **QUITTER** le fait sortir ; ses gestes seront une cinématique, plus tard). Le mannequin **glisse sur un rail encastré dans le sol** (façon rail de placard : une fente métal au milieu) jusqu'à sa place de combat, tout proche du joueur (7 studs du centre, 14 avant le 16 déc.) : poussée d'un coup, freinage par frottement, arrêt en ressort au bout du rail ; son corps part vers l'avant au départ, bascule au freinage et oscille avant de se redresser. La caméra passe derrière l'épaule et un gros bouton rouge **QUITTER** apparaît. Le joueur bondit dessus pendant ce temps. QUITTER libère le joueur **tout de suite**, même en plein coup (12 déc.). Le mannequin revient alors sur le rail de la même façon ; pour relancer, il faut sortir du cercle puis y revenir. (Décisions du 4 déc.)
- **Un coup toutes les 0,45 s** (`Dummies.StrikeInterval`), sans rien toucher. C'est le **serveur** qui compte les coups et donne la Range ; le client ne fait que jouer le spectacle.
  - Les mouvements viennent de la **catégorie de la lame** (7 chorégraphies, `07` §1 E) : un **enchaînement continu, sans aucune pause** (demande de Chouaib du 16 déc.). Le joueur reste au contact du mannequin, tourne autour, le traverse, saute par-dessus. Changer de lame change tout de suite la façon de frapper : c'est une vitrine pour les lames achetées.
  - La lame laisse sa **traînée** et son **arc** (couches 2 et 3 de ses VFX, `07` §3 bis) ; à l'impact, petit éclat aux couleurs de la lame. Pas de technique signature : elle reste réservée aux captures.
  - Le mannequin **réagit** : il bascule et recule dans le sens où il est poussé puis revient en oscillant (les coups rapprochés s'accumulent), un croissant à la couleur de la lame le traverse (violet pendant le x2, orange pendant le x3) avec étincelles et petits cubes arrachés. Chaque phrase finit par une **finition** : très grand croissant, trait de lumière, flash blanc, sol fissuré, secousse.
  - Un texte « +X » sort du mannequin, monte et se fond vers le compteur Range.
- **Gains de plus en plus grands (série)** : plus la session dure, plus chaque coup rapporte.
  - Gain d'un coup = `Range par coup du mannequin × multiplicateur de série × boosts`.
  - La série commence à ×1 et prend +0,05 par minute d'entraînement continu, jusqu'à **×2 après 20 minutes** (demande de Chouaib du 17 déc. ; avant : ×3 en 3 min 20, trop fort). Valeurs dans `Config/Dummies.Streak`.
  - Affichage sous la barre du haut : « SÉRIE x1,05 » qui grossit à chaque palier ; à partir de ×1,1 (2 min) les « +X » deviennent dorés. Le spectacle monte aussi à ×1,05, ×1,1 et ×1,2 (1, 2 et 4 min) : traînée plus longue, impacts plus gros, braises autour du joueur, silhouettes pendant les ruées (`Choreo.Power`). Cela ne change aucun gain.
  - **QUITTER remet la série à ×1.** S'éloigner du mannequin ou mourir aussi.
- **Bulle « x2 »** (décision du 5 déc.) : 7 s après le début de la séance, puis toutes les 7 s, une bulle violette (main dorée, « x2 ») apparaît à une place aléatoire de l'écran pendant 3 s. Un clic dessus double les gains des **2 ou 3 coups suivants** (tirés par le serveur, cumulable avec la série) et le personnage enchaîne **deux fois plus vite** jusqu'au dernier coup x2 (décision du 5 déc.). La bulle se balance de gauche à droite, une main tape dessus et un anneau autour se vide en 3 s (rouge la dernière seconde) ; au clic elle gonfle, flashe en blanc et éclate en onde de choc, et la caméra zoome d'un coup. Le personnage est alors recouvert de violet (voile, contour clair, étincelles qui montent) jusqu'au dernier coup x2 ; la traînée devient bleue, slash et croissants violets, les « +X » plus gros, et le HUD affiche « x2 · 3 COUPS » qui décompte. C'est le seul geste qui récompense le joueur présent.
- **Bulle « x3 »** (décision du 12 déc.) : elle remplace la bulle qui suit trois x2 (cliquées ou non), en orange, et ne reste que **1,5 s**. Un clic triple les gains des 2 ou 3 coups suivants.
- En haut au centre : « RANGE : 130 », « PROCHAIN : JUNGLE » et la barre 130 / 400 (violette pendant le x2, orange pendant le x3). **La barre ne revient jamais à zéro** (demande de Chouaib du 27 déc. 2026 ; avant, elle repartait de zéro à chaque biome) : elle montre toute la Range du joueur sur celle du biome suivant. Nouveau mannequin, nouvelle séance ou nouveau biome : ce qu'il a déjà fait reste dedans. Elle vise toujours le biome suivant, même s'il n'est pas encore ouvert au lancer : l'entraînement n'est jamais « fini ».
- Panneau d'amélioration planté à côté du mannequin (« PAILLE > BOIS 1,5K ») : achat sur place (il faut quitter l'entraînement pour l'utiliser). Le **prix se clique** (souris ou doigt) en plus de la touche E, et de bien plus loin : 40 studs contre 8 pour E (17 déc., demande d'Alexandre ; `Dummies.SignClickDistance`, `Plot.Upgrade.ClickDistance`). Même chose pour le panneau de la base. Seul son propre panneau répond ; le serveur décide de l'achat comme avant. Il montre toujours le mannequin suivant et son prix, vert si on peut payer, rouge sinon ; jamais « MAX ». Les 38 mannequins sont en vente.
- Popup « NOUVEAU MANNEQUIN DISPONIBLE ! » dès qu'il devient abordable.
- Les autres joueurs voient les coups (animation répliquée, VFX locaux), ce qui montre leurs lames dans le hub.
- Roblox déconnecte un joueur inactif après 20 min ; on ne cherche pas à l'empêcher.

## 12. Shops

- **Blade Shop** (stand physique dans le hub ; plus de bouton dans l'interface depuis le 12 déc.) : carrousel horizontal de cartes (couleur = rareté de la lame), dés fournis sous l'image, en rouleaux de machine à sous, bouton prix vert/rouge/bleu/blanc. (Le bouton APERÇU de l'attaque a été retiré le 12 déc.)
- **Shop Robux** (bouton Shop) : voir `05` section Monétisation. Achats faits le 16 déc. : 2 passes, 25 produits, offres au bon moment (`04` §4.2 et §4.2 bis) ; vente ouverte, œuf de lames compris.
- **PNJ Vente** : vendre le sac (« TOUT VENDRE »).
- **Coffre gratuit** (fait le 16 déc., demande de Chouaib ; `Config/FreeChest`) : dans le hub, à droite du Blade Shop (déplacé le 24 déc., demande d'Alexandre). Deux étapes, **aimer le jeu** et **inviter un ami**, puis le coffre s'ouvre **une seule fois par joueur** : un œuf qui éclot tout de suite (`Quests.Eggs.Welcome`) et de l'argent. Remplace l'idée « x2 pendant 10 min ».
  - Roblox ne dit à aucun jeu qui l'a aimé, ni si une invitation est partie (`GameInvitePromptClosed` rend toujours une liste vide) : les deux étapes se font sur l'honneur, et le menu ne prétend jamais les avoir vérifiées. Récompenser un « like » est une zone grise des règles de Roblox : pour retirer l'étape, enlever sa ligne dans `FreeChest.Steps`.

## 13. Index

- Grille par biome (8 cases), silhouettes noires « ??? » tant que l'animal n'est pas capturé, couleur de fond = rareté.
- Barre de progression par biome (« 3/8 ») et total (« Débloqués : 3/96 »).
- Compléter un biome = **traînée** avec bonus permanent (alternance +% argent / +% Range, de +2 % à +18 %), demandée par Chouaib le 15 déc. Le joueur sème en courant les petits objets du biome (aucune bande derrière lui). Le bonus compte dès que la traînée est gagnée et les bonus **s'ajoutent** ; l'équiper, depuis la popup « NOUVELLE TRAÎNÉE ! » ou l'Index, ne change que l'apparence. Elle reste acquise si de nouvelles espèces arrivent dans le biome.

## 14. Systèmes de rétention

- **Événements météo** (faits le 16 déc., demande de Chouaib ; `Config/Weather`, `WeatherDecor`) : un cycle de **30 min** calé sur l'horloge, le même sur tous les serveurs, dont les **5 dernières minutes** sous un événement, à tour de rôle. C'est le rythme de Snipe (en arrivant, on attend 12 min en moyenne). Compte à rebours en bas à droite et tableau « EVENTS » du lobby.
  - **Tempête de neige** : lobby enneigé (sapins, igloo, bonhomme de neige), flocons, ciel blanc. Animaux : Hérisson-glaçon et Yack du blizzard.
  - **Pluie de météores** : ciel de feu, cratères et cristaux, météores qui tombent. Animaux : Pangolin météore et Tamanoir-comète.
  - Pendant l'événement, ses deux animaux passent à tour de rôle dans **tous les biomes** du couloir, environ 45 s ; le plus rare vient au moins une fois. Une **annonce** dit à tous qu'il est là. Tant qu'il y est, un tirage a une petite chance de tomber sur lui (`Weather.Guests.Draw`).
  - Leur rareté est à part : **Météo** (« Weather »), avec sa catégorie dans l'Index. Leur prise joue toujours la scène Apocalypse.
  - Idées pour plus tard : Pluie d'or (Or x2 plus probable), Pleine lune (x2 chance), Vent arrière (REBOND proposé à **chaque** lancer ; c'est la place du « Rebond garanti », qui n'est pas un game pass).
- **Animaux mystère** (faits le 16 déc., demande de Chouaib ; `Config/Mystery`) : quatre erreurs du jeu, Caméléon en erreur, Ornithorynque mal assemblé, Cheval de Troie et Cerbère désynchronisé. Ils surgissent **au hasard**, sans calendrier ni compte à rebours : le serveur tire une attente de 2 à 18 min (10 en moyenne), puis l'un des quatre, du plus fréquent au plus rare.
  - Il reste 40 s, dans **un seul biome** (demande de Chouaib) : le serveur tire un joueur présent, puis l'un de ses 2 derniers biomes débloqués (`Mystery.Biomes`). La prise ne compte que si la lame tombe dans ce biome. Il apparaît au milieu du couloir en glitchant et s'y dissout. L'écran saute un instant et un message « ¿¿¿ Jungle » dit dans quel biome quelque chose bugue, sans dire lequel c'est.
  - Tant qu'il est là, il prend une petite part des tirages du Lancer (`Mystery.List.Draw`) et se vise en Sniper, en plus de l'animal météo s'il y en a un.
  - Même œuf noir marqué d'un « ¿ » pour les quatre. Leur rareté est à part : **Mystère**, avec sa catégorie dans l'Index. Leur prise joue la scène Apocalypse.
- **Bêtes-lames** (faites le 16 déc.) : trois animaux qu'on n'obtient que par l'Œuf de lames de la boutique, rareté **Exclusif** (`05` §3 quinquies et §9).
- **Classements** physiques dans le hub (faits le 16 déc. ; `Config/Leaderboards`) : **Top argent** (argent gagné en tout, revenus et ventes : dépenser ne fait pas reculer), **Top Range**, **Prise la plus rare** (cote la plus haute). Top 10 **mondial**, relu toutes les 2 min ; les joueurs présents sont reclassés toutes les 3 s. En bas de chaque panneau, le joueur voit toujours sa place et son score (« 100+ » au-delà de la 100e). Les comptes qui ont les commandes de test ne sont jamais enregistrés dans le classement mondial.
- **Quêtes du jour** (faites le 16 déc., demande de Chouaib ; `Config/Quests`, `Shared/QuestMath`) : **Kitsu**, un renard ronin, les garde devant son panneau, entre la Vente et le couloir. On lui parle (touche E) pour ouvrir le menu ; Roblox propose alors d'activer les notifications (doc 14 §11).
  - **4 coffres par jour, 3 quêtes par coffre**. Un coffre à la fois : finir ses trois quêtes lance tout de suite celles du suivant, plus dures. Un coffre fini peut attendre, on l'ouvre quand on veut dans la journée. Nouveau jour à minuit UTC pour tous ; les coffres finis mais pas ouverts sont alors donnés d'office, avec un message.
  - Les trois quêtes d'un coffre viennent chacune d'une famille : la **chasse** (animaux, dans un biome, d'une rareté), l'**adresse** (jauge exceptionnelle, Sniper, mutation, taille), l'**entraînement et l'argent** (Range, bulles, gains, ventes). Jamais deux fois de suite la même sorte.
  - **Adaptées au joueur** au moment où elles sont tirées : son dernier biome débloqué (biome et rareté demandés), son mannequin (Range à gagner), son revenu (argent à gagner).
  - Récompenses, elles aussi à sa mesure : argent ; argent + Range ; argent + Lucky Slash ; argent + **œuf** rare de son dernier biome (doc 05 §8 bis).
  - Commandes d'essai : `/quests` finit les quêtes en cours, `/quests reset` change de jour, `/chest` referme le coffre gratuit.
- **La flamme du jour** (faite le 28 déc., idée de Chouaib ; `Config/Daily`, `Shared/DailyMath`, `DailyService`) : elle remplace le calendrier de sept jours et l'œuf du lendemain. Chaque jour, **un œuf est prêt à éclore devant la base** ; l'ouvrir ravive la flamme, qui compte un jour de plus.
  - **Plus elle dure, plus l'œuf est rare** : Or ou mieux dès le premier, puis de meilleures chances aux jours 3, 5 et 15. Tous les 7 jours, un œuf géant (Rubis ou mieux) ; tous les 14, **Arc-en-ciel garanti** ; tous les 30, **Diamant garanti** (doc 05 §8 ter). Un grand œuf n'est donné qu'une fois par jour atteint : laisser la flamme faiblir puis remonter n'en redonne pas.
  - **Un bonus d'argent et de Range** tant qu'elle brûle : +10 % au jour 2, jusqu'à +50 % au jour 30.
  - **Un jour raté ne l'éteint pas** : elle perd 2 jours (`Daily.Weaken`), jamais sous le jour 1. Nouveau jour à minuit UTC, comme les quêtes.
  - **Le gel** (idée d'Alexandre, 2 janv. 2027 ; `Daily.FreezeDays`) : le premier jour raté ne fait pas reculer la flamme, sans la faire avancer non plus. Un seul en réserve, donné à tous dès le départ, anciens joueurs compris ; il part tout seul, et seulement s'il sert. Il revient après **3 œufs ouverts sans rater un jour**, celui du retour compris ; un jour raté pendant la recharge la remet à zéro. Deux jours ratés de suite : le deuxième coûte 2 jours. Simulé : en venant 6 jours sur 7, le jour 30 arrive vers le 39ᵉ jour au lieu du 50ᵉ.
  - Elle s'allume à la fin du tutoriel : jour 1, œuf posé avec son compte à rebours, prêt le lendemain et jamais avant 6 h. Un débutant peut l'ouvrir : c'est sa raison de revenir.
  - Les joueurs d'avant gardent leur série ; ceux qui n'en avaient pas ont un œuf dès leur retour.
  - **L'œuf est à la mesure du joueur** : tiré quand il l'ouvre, dans son dernier biome, et son animal rapporte au moins une part du revenu de sa base (`Egg.Worth`).
  - L'écran s'ouvre seul une fois par connexion quand l'œuf est prêt, après le gain hors ligne, puis reste à un clic : tuile **Flamme** à droite. Si le jour change en pleine partie, un simple message. Rien pendant le tutoriel.
  - **Une fois, juste après le tutoriel** (28 déc., accord de Chouaib) : la frise s'ouvre seule, dès que l'écran est libre et que le joueur n'a plus d'animal à poser. Sa flamme s'allume au jour 1, et il voit l'œuf de demain et celui du jour 7. Bouton « COMPRIS ! ». La tuile Flamme reste visible ensuite, même pour un débutant.
  - L'écran est une **frise jour après jour** dont la barre se remplit (doc 04 §4.12).
  - Le serveur seul connaît le jour et l'œuf ; le client demande, sans rien préciser.
  - Commandes d'essai : `/daily [jours]` avance, `/daily miss` saute un jour (le gel sert s'il est prêt ; `/daily [jours]` le rend), `/daily reset` repart de zéro, `/egg [secondes]` règle l'heure de l'œuf.
- **Admin abuse** (codé le 22 déc., demande de Chouaib ; `Config/AdminAbuse`, `Shared/AdminMath`) : le créateur offre des choses à tout le serveur depuis le chat, chacune annoncée par une grande bannière. Rien pour les autres joueurs, qui n'ont pas ces commandes.
  - `/all cash [minutes]` (ce que la base de **chacun** gagne en ce temps, 60 min au plus), `/all berry <baie> [nombre]`, `/all boost [minutes]` (x2 Range).
  - `/luck [2-10] [minutes]` : chances de Gold, Ruby, Rainbow, Diamond et des tailles Massive et plus multipliées, comme une baie ; le temps restant est à droite de l'argent. Sans effet sur un Lucky Slash, dont les chances sont affichées à l'achat. `/luck off` arrête.
  - `/say <texte>` : message en grand, filtré par Roblox, un par minute. `/rain [nombre]` : une vague toutes les 25 s, animal mystère et rare de la météo ; `/rain off` arrête.
  - `/global <commande>` : la même chose dans tous les serveurs (`/global luck 5 10`, et aussi `/global weather snow`, `/global mystery`). Dans Studio, rien ne part vers les vrais serveurs.
  - Pendant le tutoriel, le cadeau est donné sans bannière.
- **Badges Roblox** (23 déc., demande de Chouaib ; `Config/Badges`, `Shared/BadgeMath`, `AwardService` ; images de Chouaib dans `tools/ui/badges`). Roblox montre lui-même le message, et le badge reste sur le profil du joueur.
  - **OG** : être venu avant le 1er février 2027 (date choisie par Claude). Il ne pourra plus jamais être gagné ensuite.
  - **First Slash** : première prise. Presque tout le monde l'a, donc le jeu s'affiche sur beaucoup de profils.
  - **Pure Diamond** : attraper un animal Diamant dans le couloir. Un animal sorti d'un œuf ne compte pas.
  - **Sept de plus** (24 déc., demande d'Alexandre). Ils se lisent dans la sauvegarde : un joueur qui remplit déjà la condition a son badge en arrivant. Sauf Colossal et LivingRainbow : comme Pure Diamond, il faut **attraper l'animal dans le couloir** après l'arrivée des badges, un œuf ne compte pas (décision d'Alexandre, 25 déc. ; la sauvegarde ne dit pas d'où vient un animal). Pour l'Index et Suprême, un œuf compte. Les badges d'une prise, Pure Diamond compris, tombent à la fin du spectacle, pour ne pas dévoiler l'animal ; seuls First Slash et 100 Catches tombent tout de suite. Créés sur Roblox par Alexandre les 25 et 26 déc. Textes, et image `tools/ui/badges/<Id>.png` :

    | Id | Nom | Description | Condition |
    |---|---|---|---|
    | `Colossal` | Absolutely Colossal | Catch a COLOSSAL animal, the biggest size in the game! | prise COLOSSAL |
    | `LivingRainbow` | LivingRainbow | Catch a Rainbow animal. | prise Arc-en-ciel |
    | `DreamBase` | DreamBase | Upgrade your base to the very last level. | dernier niveau de `Plot.Levels` |
    | `FullIndex` | Full Index | Discover every animal from every biome. Event, weather, mystery and shop animals are not needed. | les 160 espèces de `Animals.List` |
    | `Hunter100` | 100 Catches | Catch 100 animals. | 100 prises (`Stats.Caught`, sans les œufs ni les cadeaux) |
    | `Paradise` | Welcome To Paradise | Train enough Range to unlock Paradise, the final biome for now... | Range du Paradis ; un ticket ne suffit pas |
    | `Supreme` | Supreme Catch | Get a Supreme animal, the highest rarity of all. | une espèce Suprême dans l'Index |
  - **Cinq de plus** (27 déc., demande d'Alexandre). Créés sur Roblox par Alexandre le 27 déc. :

    | Id | Nom | Description | Condition |
    |---|---|---|---|
    | `Supporter` | Supporter | Thank you for supporting the game! | avoir payé un article en Robux (reçus gardés, ou pass possédé) ; pour un cadeau, celui qui paie |
    | `Hunter1000` | Hunter 1000 | Catch 1,000 animals. | 1000 prises (`Stats.Caught`) |
    | `LastBlade` | Last Blade | Own the Wings of Paradise, the final blade for now. | dernière lame de `Blades.List` |
    | `Top10` | Top 10 | Reach the top 10 of any global leaderboard. | une des 10 places affichées, une fois le classement mondial lu ; jamais le compte créateur (`Testers`), qui n'y est pas enregistré. Gardé à vie |
    | `ColossalDiamond` | Colossal Diamond | Catch an animal that is both COLOSSAL and Diamond! | les deux sur la même prise, dans le couloir |
- **Codes** (champ dans le Shop).
- **Annonce serveur** quand quelqu'un capture un animal 1 sur 10 000 ou plus (bandeau en haut pour tous).

## 14 bis. Une raison de revenir demain, et des prises qui font avancer (26 déc. 2026)

Demande de Chouaib : la rétention J1 est à 4,95 %. Deux changements dans la même version (`v4-oeuf`), à publier après les mesures de `v3-noel`.

- **L'œuf devant la base** (`Config/BaseEgg`, `BaseEggController`), depuis le 28 déc. l'œuf de la flamme du jour (§14) : posé à la fin du tutoriel puis chaque jour, à côté du panneau d'amélioration de la base et un peu plus avancé que lui : il ne cache ni le panneau ni le chemin (27 déc., demande de Chouaib).
  - Une silhouette sombre avec un « ? », sa flamme et ses jours au-dessus, le compte à rebours, et une **aura manga** d'après une image de Chouaib, allégée le 27 déc. parce qu'elle encombrait : un éclat rouge et magenta qui tourne au sol, des griffes d'énergie qui se referment, quelques petits tourbillons blancs. Prêt, tout s'accélère et s'étend, et l'œuf s'agite. Quand la flamme dure, l'œuf change de forme et de couleur, grandit un peu et gagne une ou deux griffes (`BaseEgg.Tiers`).
  - Il s'ouvre avec E, sur place, ou depuis l'écran de la flamme, avec la scène d'éclosion des autres œufs. Puis un message : « Ta flamme : jour 3 ! », avec le bonus.
  - Un message dit qu'elle est allumée, un autre que l'œuf est prêt, quand l'écran est libre. Dans le menu de Roblox : « Reviens demain raviver ta flamme ! ».
  - Il se dessine chez son joueur seulement ; le serveur décide de l'heure et du contenu.
- **Range gagnée à chaque prise** (`Launch.CatchRange`) : une prise vaut quelques secondes d'entraînement avec son mannequin, sa lame et ses bonus : 5 s, 11 s à partir du milieu de la jauge, 18 s pour une jauge exceptionnelle. Payée au retour dans la base, écrite sur le bandeau (« +79 de Range »). Si elle ouvre un biome, un message le dit une fois le bandeau parti. Rien pendant le tutoriel. S'entraîner reste toujours plus rapide.

## 15. Tutoriel (objectif : 2 captures en moins de 90 s)

Demandé et validé par Chouaib le 16 déc. 2026. Une seule chose à faire à la fois : un texte court en haut au centre, un chemin de flèches jaunes au sol jusqu'au but, une grosse flèche qui rebondit au-dessus, et une main sur le bouton à toucher. À chaque nouveau but, la caméra se tourne vers lui.

**Tutoriel plus lisible** (demande de Chouaib du 26 déc. 2026) : on garde les mêmes étapes, sans petite fête à chacune, et on guide le regard.
- **L'ombre et la lumière** (`Tutorial.Light`) : tout l'écran s'assombrit sauf ce qu'il doit rejoindre (ligne orange, base, panneau, cercle, Blade Shop) ou toucher (jauge, POSER, QUITTER, carte du couteau). Pas d'ombre pendant l'entraînement, une cinématique, la visée, ni quand le but est hors de l'écran. L'ombre n'arrête aucun clic.
- **Il apparaît juste devant la ligne orange**, pas dessus (`Tutorial.SpawnBehind`) : c'est en y marchant qu'il comprend où l'on tire. Le but est décalé de quelques pas vers le milieu de la bande (`Tutorial.StripAside`) : tout droit, son corps cachait les flèches au sol.
- **Au doigt, on lui montre comment marcher** (27 déc. ; `Tutorial.Stick`, `StickHint`) : une copie claire du joystick, posée sur le vrai par-dessus l'ombre, la main qui le pousse vers l'avant, et « GLISSE POUR AVANCER ». Elle part au premier pas et revient s'il s'arrête 5 s.
- **Jamais bloqué avant la jauge** (27 déc.) : une erreur pendant l'écran noir rend l'image et la main, et la jauge s'ouvre sans la scène ; s'il a passé la ligne avant que son jeu soit prêt, il y est ramené.
- **Une seule chose à toucher à l'entraînement** : ni bulle x2, et la phrase prend la place de QUITTER pour ne pas cacher le mannequin.

| # | Étape (`Config/Tutorial.Steps`) | Texte | Ce qui se passe |
|---|---|---|---|
| 1 | `Hunt` | AVANCE JUSQU'À LA LIGNE ORANGE ! puis ATTRAPE TON PREMIER ANIMAL ! | Il est juste devant la ligne, face au couloir. Mode **Lancer imposé** : la jauge seule, ni choix du mode ni RETOUR. Prise fixe : **Poussin OR BIG, 4,5 $/s** |
| 2 | `Place` | POSE-LE : IL RAPPORTE DE L'ARGENT ! puis CLIQUE POUR LE POSER ! | Vue de trois quarts ; il ne peut ni le ranger ni le reprendre |
| 3 | `Dummy` | ACHÈTE UN MANNEQUIN POUR T'ENTRAÎNER ! | Panneau à 1 $, seul panneau qui répond pendant le tutoriel |
| 4 | `Train` | ENTRE DANS LE CERCLE ! puis ENTRAÎNE-TOI POUR LANCER PLUS LOIN ! puis APPUIE SUR QUITTER ! | QUITTER n'apparaît qu'à **10 de Range** (5 à 8 s), avec la main ; le texte est juste au-dessus du bouton |
| 5 | `Blade` | ACHÈTE UN MEILLEUR COUTEAU ! | Blade Shop ; main sur le Couteau du chasseur (50 $) ; la boutique se ferme toute seule après l'achat |
| 6 | `HuntAgain` | RETOURNE SUR LA LIGNE ORANGE ! puis SAUTE ET CHOISIS TON ANIMAL ! puis TOUCHE (ou CLIQUE SUR) UN ANIMAL ! | Mode **Sniper imposé** ; une flèche au-dessus de chaque animal à portée, il choisit |
| 7 | `Home` | — | De retour devant sa base : barre verte **TUTORIEL TERMINÉ !**, confettis, et dessous, une seule fois, le but du jeu : **ENTRAÎNE-TOI ET ATTEINS LA SAVANE !** Plus de cadeau en argent |

- **Menus dès le début** (23 déc., demande de Chouaib) : Boutique, Index et Mes animaux sont affichés et s'ouvrent dès la première étape (`Tutorial.Menus`). L'engrenage, les Cadeaux et le stand de vente attendent la fin : il ne peut pas vendre l'animal dont le tutoriel a besoin.
- **Pas d'objectif affiché après le tutoriel** (refusé par Chouaib le 23 déc.).
- **Débutant : la boucle du jeu seule jusqu'à la Jungle** (demande de Chouaib du 26 déc. ; jusqu'à la Savane avant le 27 déc., elle arrive maintenant dès 2 min ; `Tutorial.Beginner`, `Shared/Beginner`). Tant qu'il n'a pas la Range de la Jungle (400, 4 à 6 min de jeu), l'argent et la Range ne viennent que de ses animaux et de son entraînement : coffre gratuit, coffres de Kitsu, machine du pôle Nord, cadeaux du traîneau et offres Robux attendent (« Atteins la Jungle d'abord ! »). Les baies ne s'affichent à la jauge que s'il en a déjà. La Boutique reste ouverte. Ce qu'il a fait pour ses quêtes compte et l'attend. L'œuf de sa flamme, lui, s'ouvre dès le lendemain. Un joueur dont la flamme a deux jours ou plus garde tout.
- **Silence** : jusqu'à la fin, ni offres, ni annonces (déblocages, météo, mystère, quêtes, revenu hors ligne). Restent les messages de ce qu'il vient de faire (prise, refus) et les indications.
- Le joueur reçoit 15 $ au départ ; avec 4,5 $/s, la lame à 50 $ est payée en quelques secondes. Il découvre tout de suite une mutation et une taille.
- **La deuxième prise sort toujours Arc-en-ciel**, à la taille normale (28 déc., demande de Chouaib ; `Tutorial.SecondCatch`) : un moment rare dès les premières minutes. Baies et Lucky Slash ne sont pas dépensés ce coup-là, et les chances des prises suivantes ne changent pas.
- Le **serveur** fait avancer les étapes d'après ce que le joueur a vraiment fait (`TutorialStep` sauvegardé : il reprend où il en était). Une sauvegarde qui a déjà joué ne le voit jamais.
- Essai : `/tutorial` le rejoue avec une sauvegarde neuve, seulement en mémoire. Quitter et revenir rend la vraie sauvegarde.

## 16. Périmètre de la vertical slice (V0)

**Inclus :**
- hub + 1 plot ;
- plateforme avec jauge 0–25 et les **deux modes** (Lancer avec REBOND, Sniper avec vrais animaux du couloir, mur de la Range et aimant de visée) ;
- 3 biomes (Prairie, Savane, Jungle), 24 animaux ;
- attaques en 4 paliers pour les sets Light et Katana ;
- révélation de mutation, œuf + éclosion ;
- plot avec revenu et revente ;
- 4 mannequins avec série et bulle x2, 6 lames (coups d'entraînement des sets Light et Katana) ;
- Index, HUD, tutoriel, sauvegarde.

**Exclus de V0 :** la vente en Robux (faite après la V0), météo, classements, événements, trails, sets d'attaque Heavy / Scythe / Dual.
