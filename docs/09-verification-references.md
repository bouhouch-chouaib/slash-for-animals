# 09 — Vérification des docs contre les références (3 déc. 2026)

Sources vérifiées :
- la vidéo `refs/Gameplay snipeforanimals.mp4` (26 min 28 s, coupée par Chouaib). Planches horodatées : `refs/_analyse/s*.jpg` (0:00–8:57), `refs/_analyse/suite/a_*.jpg` (9:00–15:52, une image toutes les 6 s), `r_*.jpg` (15:52–16:40, une par seconde, tir rare), `z_*.jpg` (16:40–fin, une toutes les 8 s) ;
- l'API Roblox des deux jeux (chiffres officiels) ;
- les guides allthings.how, game.guide, ofzenandcomputing, eldorado.gg ;
- les wikis de fans snipeforanima.wiki, snipeforanimalsdb.wiki et snipeforanimalsguide.wiki.

Les sites `snipeforanimals.wiki` et `snipeforanimals.com` fournis au départ sont du remplissage SEO (noms d'armes inventés) : je ne les ai pas utilisés. La page IGN a refusé la lecture automatique.

Légende : ✅ confirmé · ⚠️ à corriger · ❌ faux · ➕ manquant dans nos docs.

---

## 1. Snipe For Animals : doc 01 point par point

### Boucle, stats, biomes
| Affirmation du doc 01 | Verdict | Preuve |
|---|---|---|
| Range = stat entraînée, fixe le biome atteignable, marqueur MAX RANGE dans le couloir | ✅ | Vidéo 0:12, 5:17, 16:16 |
| Seuils Savane 750 · Jungle 3K · Désert 15K · Neige 50K · Marais 200K | ✅ | Barres « NEXT: SAVANNA 370/750 » (6:12), « JUNGLE 1.4K/3K » (7:05), « DESERT 7.82K/15K » (11:54), « SNOW 15.4K/50K » (17:04) ; Marais : allthings.how |
| Le premier biome est Forest | ❌ | Le premier est **Farm** (bandeau « Farm » à 0:18 et 5:35), puis Forest |
| ~20 biomes de 8, 162 animaux | ⚠️ | **18 zones** × 8 = 144 (Farm → Alien Planet). Le compteur « 3/162 » est réel : les 18 de plus sont des catégories Mystery / Scaled / Event, pas des zones |
| Chance = produit des faces des dés | ✅ | Dés 5·5·6 → x150 (16:13), 1 dé à 6 → x6 (2:00) |

### Armes et entraînement
| Affirmation du doc 01 | Verdict | Preuve |
|---|---|---|
| Échelle des prix des armes (2K → 300Qi, ×8 à ×15) | ✅ | Gun Shop 4:31–4:55 : 21 armes |
| Dés par arme | ✅ | Motif : 1 normal → 1 or → 1 or + 1 normal → 2 or → 2 or + 1 normal… Les dés arc-en-ciel remplacent les dés or à partir de Phoenix |
| 2ᵉ arme du tutoriel à 50 $ | ⚠️ | Probablement **30 $** : l'argent passe de 137 à 125 en 3 s pendant l'achat (1:00 → 1:03), et le wiki indique 30 |
| Mannequins : gains par tir | ⚠️ | Vus dans la vidéo : Caisse/Bois 1 $ (+1) · Cactus 15K (+10) · Chevalier 60K (**+15**) · Or 1M (**+50**, et non Bonbon) · Bonbon 4M (**+100**) · Glace 15M (**+150**) · Corail 60M (**+250**) · Électrique 250M |
| On entraîne en cliquant sur le mannequin | ⚠️ | On **tire sur le mannequin avec son arme** : « +15 ⌖ / shot ». Pour nous : le personnage **slashe un mannequin** avec sa lame, coups selon le set de la lame (décision du 3 déc., `02` §11) |

### Plot, tirages, cinématique, monétisation
| Affirmation du doc 01 | Verdict | Preuve |
|---|---|---|
| Plot 8 → 10 (20K), 10 → 12 (40M), ÉQUIPER LE MEILLEUR | ✅ | 2:31, 16:37, 18:56 |
| Tables de mutation et de taille + Lucky Snipe | ✅ | Menu Lucky Snipe 9:51–9:55 (mêmes chiffres que `f_593.5.jpg`) |
| Révélation commune ≈ 10 s | ✅ | Ours Or : clic 5:30,5 → révélation 5:41 |
| Trails de l'Index (+2 % → +18 %) | ✅ | Index 3:25–4:13 : Leaf +2 % portée, Stampede +4 % argent, Vine +4 % portée, Sand +6 % argent… Scaled +18 % |
| Shop Robux : packs, dés 27/69/299/499 (0/8), Lucky Snipe 14/39/123, x2 Cash 99, x2 Range 149, œuf Scaled 79/199/649, CADEAU, codes | ✅ | Shop 2:43–3:16 ; API Roblox pour les passes |
| Coffre gratuit (aimer + groupe → x2 argent et x2 portée pendant 10 min) | ✅ | 6:03 |
| Météo « Soleil doré : 50 % d'or », durée 5 min | ✅ | 4:19 et compte à rebours 4:57 |
| Tutoriel en 9 étapes | ✅ | 0:00–1:27, ordre identique |
| PNJ Chasseur de primes débloqué au Désert | ✅ | 5:54, quêtes quotidiennes (wiki) |

**Éléments absents du doc 01, vus dans la vidéo :**

- ➕ **Prix de revente = 60 s de revenu** : Renard 10 $/s « Sell for $600? », Sanglier 115 $/s « $6.9K? » (19:04–19:20). Nos docs n'ont **aucune formule de revente**.
- ➕ **Bulle « x2 » cliquable pendant l'entraînement** (main violette qui apparaît à une place aléatoire, 0:48, 9:36, 12:00…). Un clic dessus double les gains un moment (« RANGE: 4.61K x2 »). Elle récompense le joueur actif plutôt que l'AFK. Throw Food a la même chose.
- ➕ **« CLICK TO SKIP »** pendant la cinématique (24:00). On peut passer la séquence gratuitement, alors que le doc 05 en fait un game pass.
- ➕ **Vue 1ʳᵉ personne avec l'arme en main** pour viser (13:48, 18:24) ; lunette ronde avec zoom W/S pour les armes à lunette.
- ➕ **Les joueurs restent longtemps à viser** : de 13:48 à 16:09, plus de 2 min dans la lunette à chercher un animal rare. Il n'y a pas de limite de temps.
- ➕ **Badges** (API) : Rookie Hunter, Chasing Rainbows, Collector, Lucky Shot (< 1 sur 25 000), Big Game Hunter (Colossal), One in a Million, Master Hunter.

## 2. La cinématique de capture rare (15:52–16:40, image par image)

C'est le point le plus utile pour notre doc 07. La séquence complète dure **25 s**, et non 10 s, car elle s'allonge avec la rareté :

| t | Ce qu'on voit |
|---|---|
| 16:09 | Clic → coup de pinceau + « Luck x1 » |
| 16:10–16:12 | 3 dés tombent, **un multiplicateur par dé apparaît au-dessus** (« x5 x5 »), puis le total |
| 16:13 | **« x150 » énorme, en dégradé arc-en-ciel, au centre** ; il remonte ensuite en haut de l'écran |
| 16:15 | Caméra balle. Les bandeaux de biome défilent (« Savanna » puis « Desert ») et le gros logo MAX RANGE apparaît |
| 16:16 | Impact : flash blanc, l'animal en silhouette blanche |
| 16:17 | Éclatement en **gros cubes blancs** (plein écran) |
| 16:18–16:19 | **Révélation de la mutation sur l'animal** : sa silhouette réapparaît **teintée rubis**, avec le texte « RUBY EMPEROR! » et une 1ʳᵉ cote « [1 in 6] ». Sur l'Ours Or commun (5:36), cette étape n'existe pas. Elle semble réservée aux tirages chanceux ; le mot « EMPEROR » n'est pas élucidé |
| 16:20 | **L'œuf sort de la silhouette** et se pose à côté, qui reste debout. « BIG! » saute en gros sur le côté, la cote passe à 1 sur 10 |
| 16:21–16:25 | La cote monte par paliers (24 → 35 → 60 → 140 → 210). Chaque nouvelle taille fait **sauter un gros mot sur le côté** (« LARGE! », « HUGE! ») et la couleur du libellé sous l'œuf change |
| 16:26–16:28 | Une bande dorée se dessine sur l'œuf, qui grossit et tremble |
| 16:29–16:30 | Fissure verticale, flash rose (couleur de la mutation), éclatement |
| 16:31–16:34 | Nom lettre par lettre « RUBY MUMMY », rareté, « +$42.5K/s », « HUGE », confettis aux couleurs de la mutation |
| 16:35 | Noir |
| 16:36 | Base ; toast « YOU CAUGHT RUBY HUGE MUMMY — 1 in 6,413 » + « AMAZING LUCK! » |

**L'œuf reprend les couleurs de l'animal, pas celles du biome**, dans toutes les captures vues :
- Poussin : œuf jaune ;
- Renard : orange et blanc ;
- Sanglier : brun ;
- Gorille : marine et blanc, avec la couronne ;
- Momie : blanc avec la bande dorée ;
- Mammouth : brun.

Le doc 07 dit « couleur de l'œuf = biome » : c'est à trancher.

## 3. Throw Food For Animals

| Affirmation du doc 01 | Verdict | Détail |
|---|---|---|
| Stat entraînée = Throw Power (barres de traction), distance = zone | ✅ | +5 par niveau. Un lancer court atterrit dans une zone antérieure |
| Stat achetée = la nourriture, meilleure nourriture = animaux plus rares | ✅ | La nourriture **vise un rang** dans la zone. Elle ne touche pas aux mutations : celles-ci dépendent d'une chance qui monte avec la distance |
| Jauge « parfaite » à viser vers 20 | ✅ | Jauge **0 → 20** qu'on arrête au plus près de 20. 19–20 = « PERFECT! », 17–18 = « GREAT! ». La valeur **s'ajoute en studs** à la distance (une zone fait environ 168 studs) |
| 17 zones × 8 animaux | ⚠️ | Aujourd'hui **20 zones, 176 animaux** (les 4 dernières en ont 12) |
| Revenus ×1,5 dans une zone, ×30 à ×60 entre zones | ✅ | ×1,55 en moyenne dans une zone ; ×40 pour le même rang d'une zone à l'autre. Mais le meilleur d'une zone et le premier de la suivante ne sont qu'à ×1,5 : la progression est continue |

Détails à connaître :
- **Pas d'œuf à la capture** : l'animal vient manger, la rareté défile, une carte résultat s'affiche. Les œufs n'existent qu'en produits Robux ou d'événement.
- **La position dans la zone plafonne la rareté** : le premier tiers donne au mieux le rang 4, le tiers du milieu le rang 6. Seul le fond de la zone donne les rangs 7 et 8.
- **Anti-répétition** : la dernière espèce capturée voit sa chance divisée par 200, l'avant-dernière par 2,5.
- Mutations propres au jeu : Or ×1,5 (13 %), Diamant ×3, Émeraude ×5, Rubis ×10, Arc-en-ciel ×20 (0,5 %). 10 tailles, de Normal (80 %) à Infinite (×712).
- Serveurs de 5 joueurs, revenu hors ligne (vendu en x2), pas de codes, 3 zones ajoutées en 2,5 mois.

## 4. Progression mesurée dans la vidéo (Snipe, vidéo coupée donc temps minimaux)

| Seuil | Atteint à | Nos cibles (doc 08) |
|---|---|---|
| Savane (750) | ~6:20 | 3–5 min |
| Jungle (3K) | ~7:50 | 12–18 min |
| Désert (15K) | ~13:36 | — |
| Neige (50K) | ~22:08 | — |

Paliers complets de Snipe (relevés le 12 déc. sur snipeforanimals.top, snipeforanimalsdb.wiki et beebom.com, qui concordent ; seuls 750 à 50K sont confirmés par la vidéo) : Farm 0, Forest 25, Savanna 750, Jungle 3K, Desert 15K, Snow 50K, Swamp 200K, Ocean 750K, Deep Sea 2,5M, Dino 10M, Circus 40M, Spooky 200M, Volcano 750M, Sakura 3B, Robot City 15B, Kingdom 75B, Myth 300B, Alien Planet 2T. Nos seuils (`05` §2) sont calés dessus.

Leurs mannequins (snipeforanimals.top, prix → Range par tir) : 1 $ +1, 1,5K +2, 5K +5, 15K +10, 60K +15, 250K +25, 1M +50, 4M +100, 15M +150, 60M +250, 250M +500, 1B +1K, 4B +1,5K, 15B +2,5K, 250B +10K, 1T +15K, 3T +25K, 10T +50K, 50T +100K, 1Qa +250K, 4Qa +500K, 15Qa +1M, 50Qa +1,5M, 200Qa +2,5M, 750Qa +5M, 2,5Qi +10M, 7,5Qi +15M, 25Qi +25M, 100Qi +50M, 400Qi +100M.

Cadence d'entraînement de Snipe, mesurée dans la vidéo (0:43 à 0:50, une image tous les 1/10 s) : 1 tir toutes les 0,5 s, soit 2 par seconde ; environ 2,4 par seconde en moyenne avec leurs bulles x2 (vérifié avec +15, +50, +150 et +250). Pas de série visible. Chez nous : 2,2 coups par seconde, et avec la série et toutes les bulles l'équivalent de 3,3 coups par seconde sur 1 min, 4,9 sur 3 min, 8 à la série max.

À revoir avant d'ouvrir les biomes hors V0 : nos revenus montent en ×30 par biome contre environ ×4 à ×10 chez eux (estimation), donc les prix des mannequins 27 à 38 sont provisoires. Leurs gains, eux, sont calés sur les derniers paliers (doc 05 §7).

Revenu affiché :

| Moment | Revenu |
|---|---|
| 2:31 | 131 $/s |
| 8:35 | 5,6K $/s |
| 16:40 | 102K $/s |
| 24:24 | 343K $/s |
| 26:24 | 475K $/s |

Notre cible Jungle (12–18 min) est nettement plus lente que la référence, qui l'atteint en ~8 min même vidéo coupée. À revoir à l'étape 13.

## 5. Les chiffres de nos docs face aux références

- **Mutation et taille (doc 05)** : nos tables sont **différentes** de Snipe (nous : Normal 40 % / BIG 30 % ; Snipe : BIG 46 % / Normal 15 %). C'est voulu et c'est très bien. Mais la remarque du doc 01 (« les dés changent peu les probas ») ne vaut que pour la formule de Snipe, inconnue. Avec notre formule p × L^0,25, « aucune mutation » tombe de 75 % à 64 % à L = 8 (calcul de la phase 1).
- **Lames (doc 05)** : les prix et les dés reprennent **exactement** l'échelle des armes de Snipe :
  - Couteau du chasseur 50 / 1 or ;
  - Machette 2K / 1 or + 1 normal ;
  - Bokken 25K / 2 or ;
  - etc.
  Les chiffres ne sont pas protégés, mais c'est à savoir.
- **Revente** : aucune règle dans nos docs. La référence vend pour 60 s de revenu.
- **Saut parfait** : notre +20 % de distance est beaucoup plus fort que Throw Food, où il vaut +20 studs sur des zones de ~168 studs, soit environ 12 % d'une zone en début de jeu et presque rien ensuite.

## 6. Ce que change la nouvelle mécanique de Chouaib (message du 3 déc.)

Nouvelle mécanique :
- jauge de précision **0 → 20** ;
- saut depuis la ligne du couloir ;
- **avant l'atterrissage**, passage en douceur en **1ʳᵉ personne** avec un **mode concentration au ralenti** (façon Dead Eye) ;
- on vise un animal, on clique ;
- **animation de slash propre à la lame** ;
- puis l'œuf sort de l'animal, comme chez Snipe.

Sections des docs à réécrire :

| Doc | Section | Changement |
|---|---|---|
| 02 | §4.1 jauge | Va-et-vient avec zone verte centrale → jauge 0–20 (valeur et bonus à préciser) |
| 02 | §4.4 atterrissage, §5 affût (15 s au sol) | Remplacés par le mode concentration en l'air |
| 02 | §6 combat spam-clic | Supprimé (décision du 3 déc.) |
| 05 | PV, `HP_RANK`, dégâts des lames, pastilles de difficulté | Supprimés |
| 06 | Remotes `RequestJump`, `SelectTarget`, `CombatClick` | Refaits |

**Fait le 3 déc. 2026** : Chouaib a tranché, et les docs 01 à 08 ainsi que CLAUDE.md sont réécrits en conséquence :
- spam-clic supprimé ;
- deux modes, Lancer à l'aveugle avec REBOND et Sniper avec ralenti de 7 s ;
- jauge 0–25 avec EXCEPTIONNEL 20–25 (Luck ×2, distance +15 %) ;
- animal au hasard en fin de chrono ;
- aimant de visée sur mobile ;
- attaque anime qui s'allonge avec la rareté ;
- mutation révélée sur l'animal, œuf aux couleurs de l'espèce, PASSER gratuit ;
- formule de chance renormalisée sur tout le tableau.
| 07 | Parties A, B et C | Nouvelle timeline : saut → ralenti → visée → dés → plongée et slash → mutation → œuf |
| 08 | Étapes 4 à 6 | Réordonnées |
