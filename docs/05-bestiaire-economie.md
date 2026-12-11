# 05 — Bestiaire et économie

Toutes ces valeurs vont dans des ModuleScripts de `ReplicatedStorage/Config` : `Zones`, `Animals`, `Blades`, `Dummies`, `Launch`, `Rolls`, `Plot`, `Products`. **Aucune valeur en dur ailleurs dans le code.** Les noms affichés passent par `Shared/Strings` (anglais par défaut, français).

> Révision du 3 déc. 2026 : plus de combat au spam-clic, donc plus de PV, de dégâts ni de pastilles de difficulté. Ajout de la config `Launch` (jauge, modes, rebond, ralenti, paliers d'attaque) et de la revente.

## 1. Formules

```
revenuAnimal   = Animals[id].income × Mutation.mult × Taille.mult × (1 + bonusTrailsCash) × boosts
Range effective  = min(Range, distanceVisée) × g / 20          (g = jauge, 0 à 20)
               = min(Range, distanceVisée) × 1,15            (g > 20 : EXCEPTIONNEL), plafonné à la fin du dernier biome débloqué
chance L       = produit des faces de tous les dés × (2 si EXCEPTIONNEL)
proba ajustée  = p × L^0,25 pour chaque issue ≠ issue de base, puis on divise tout le tableau par sa somme
cote affichée  = 1 / (pEspèce × pMutation × pTaille)        (probas ajustées par L)
prix de revente = revenuAnimal × 60
```

Conversion Range effective → position dans le couloir : voir `02-gdd.md` §4.3.

Rangs dans une zone (0 = le plus commun, 7 = le plus rare) :

| Rang | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| Poids d'apparition (1 sur N) | 2,5 | 4,1 | 6,1 | 10,2 | 18,3 | 35,6 | 81,4 | 254 |
| Multiplicateur de revenu | 1 | 1,5 | 2,2 | 3,3 | 5 | 7,5 | 11 | 17 |

Les poids sont normalisés par le code : leur somme vaut 1,005 et non 1. La cote affichée d'une espèce utilise donc sa probabilité réelle.

**Plafond de rang selon la position dans la zone** (`02` §4.3, validé le 3 déc.) :

| Tiers de la zone | Rangs possibles |
|---|---|
| 1ᵉʳ tiers (avancement < 0,33) | 0 à 4 |
| 2ᵉ tiers (0,33 à 0,66) | 0 à 6 |
| 3ᵉ tiers (> 0,66) | 0 à 7 |

Les poids des rangs exclus sont retirés, puis on renormalise.

**Animaux du mode Sniper** : à chaque saut, on tire 7 animaux indépendamment avec ces poids, et au moins 1 animal de rang ≤ 2 est garanti. **Mode Lancer** : un seul tirage, avec les mêmes poids.

## 2. Zones

| # | Biome | Range requise | Revenu de base (rang 0) |
|---|---|---|---|
| 1 | Prairie | 0 | 1 $/s |
| 2 | Savane | 500 | 30 $/s |
| 3 | Jungle | 2,5K | 900 $/s |
| 4 | Désert | 12K | 27K $/s |
| 5 | Toundra | 50K | 810K $/s |
| 6 | Marais | 200K | 24M $/s |
| 7 | Récif | 1M | 730M $/s |
| 8 | Volcan | 5M | 22B $/s |
| 9 | Ruines antiques | 25M | 650B $/s |
| 10 | Cimes célestes | 125M | 20T $/s |
| 11 | Royaume d'ombre | 600M | 590T $/s |
| 12 | Cosmos | 3B | 18Qa $/s |
| 13 | Château | 15B | 540Qa $/s |
| 14 | Japon féodal | 75B | 16Qi $/s |
| 15 | Repaire des pirates | 375B | 480Qi $/s |
| 16 | Royaume des bonbons | 2T | 14Sx $/s |
| 17 | Vallée des dinosaures | 10T | 430Sx $/s |
| 18 | Ville néon | 50T | 13Sp $/s |
| 19 | Enfer | 250T | 390Sp $/s |
| 20 | Paradis | 1,25Qa | 12Oc $/s |

Règle : le revenu est multiplié par 30 d'une zone à l'autre (Snipe et Throw Food font environ ×40 pour un même rang). **V0 = zones 1 à 3.** Les zones 4 à 20 existent dans Config avec `V0 = false` ; le jeu plafonne à la Jungle tant qu'elles n'ont pas de contenu.

## 3. Animaux de la V0

Le revenu se calcule (revenu de base de la zone × multiplicateur du rang) : on garde la valeur exacte, pas l'arrondi. Exemple : le Toucan rapporte 1 350 $/s, et non « 1,4K ».

### Prairie
| Rang | Animal | Rareté | 1 sur | Revenu | Signe distinctif (modèle) |
|---|---|---|---|---|---|
| 0 | Poussin | Commun | 2,5 | 1 | Boule jaune, crête orange |
| 1 | Lapin | Commun | 4,1 | 1,5 | Grandes oreilles, queue pompon |
| 2 | Grenouille | Commun | 6,1 | 2,2 | Yeux en haut de tête, ventre clair |
| 3 | Mouton | Peu commun | 10 | 3,3 | Laine en gros voxels blancs, tête noire |
| 4 | Cochon | Peu commun | 18 | 5 | Groin carré, queue en tire-bouchon |
| 5 | Renard | Rare | 36 | 7,5 | Queue énorme à bout blanc |
| 6 | Poney | Épique | 81 | 11 | Crinière arc-en-ciel courte |
| 7 | Cerf des clairières | Légendaire | 254 | 17 | Bois avec petites fleurs lumineuses |

### Savane
| Rang | Animal | Rareté | 1 sur | Revenu | Signe distinctif |
|---|---|---|---|---|---|
| 0 | Suricate | Commun | 2,5 | 30 | Debout, très fin |
| 1 | Phacochère | Commun | 4,1 | 45 | Défenses blanches |
| 2 | Zèbre | Peu commun | 6,1 | 66 | Rayures franches |
| 3 | Autruche | Peu commun | 10 | 99 | Long cou, plumes noires |
| 4 | Girafe | Rare | 18 | 150 | Très grande, taches |
| 5 | Rhinocéros | Rare | 36 | 225 | Corne massive |
| 6 | Éléphant | Épique | 81 | 330 | Oreilles larges, défenses dorées |
| 7 | Lion solaire | Légendaire | 254 | 510 | Crinière orange avec halo |

### Jungle
| Rang | Animal | Rareté | 1 sur | Revenu | Signe distinctif |
|---|---|---|---|---|---|
| 0 | Grenouille dard | Peu commun | 2,5 | 900 | Bleu vif à pois noirs |
| 1 | Toucan | Peu commun | 4,1 | 1 350 | Bec orange géant |
| 2 | Paresseux | Rare | 6,1 | 1 980 | Accroché à une branche |
| 3 | Singe | Rare | 10 | 2 970 | Queue en spirale |
| 4 | Tapir | Épique | 18 | 4 500 | Trompe courte, dos blanc |
| 5 | Panthère noire | Épique | 36 | 6 750 | Yeux jaunes lumineux |
| 6 | Tigre | Légendaire | 81 | 9 900 | Rayures très marquées |
| 7 | Gorille de jade | Mythique | 254 | 15 300 | Cristaux verts sur le dos |

**Œufs** : chaque espèce a le sien, fait en même temps que l'animal. La coquille (briques à tenons, zigzag, taches) est commune, avec les 2 ou 3 couleurs principales de l'espèce et un détail qui la rappelle (la crête du Poussin). Les espèces Épique et plus rares ajoutent un accessoire (couronne, cristaux…), comme chez Snipe.

## 4. Mutation et taille (valeurs de base, avant chance)

| Mutation | Revenu | Proba |
|---|---|---|
| Aucune | ×1 | 75 % |
| Argent | ×1,5 | 11 % |
| Or | ×3 | 6,5 % |
| Rubis | ×5 | 4,5 % |
| Arc-en-ciel | ×10 | 3 % |

| Taille | Revenu | Échelle | Proba |
|---|---|---|---|
| Normal | ×1 | ×1 | 40 % |
| BIG | ×2 | ×1,25 | 30 % |
| LARGE | ×3 | ×1,5 | 18 % |
| HUGE | ×5 | ×1,8 | 9 % |
| MASSIVE | ×10 | ×2,2 | 2,4 % |
| GIGANTIC | ×20 | ×2,8 | 0,5 % |
| COLOSSAL | ×30 | ×3,5 | 0,1 % |

Lucky Slash : mutation Or 30 / Rubis 30 / Arc-en-ciel 40 ; taille HUGE 10 / MASSIVE 45 / GIGANTIC 30 / COLOSSAL 15.

Effet de la chance (renormalisation de tout le tableau) :

| L | Aucune mutation | Taille Normal | Revenu moyen par capture vs L = 1 |
|---|---|---|---|
| 1 | 75 % | 40 % | ×1 |
| 8 | 64 % | 28 % | ×1,3 |
| 150 | 46 % | 16 % | ×1,8 |

## 5. Lames

Progression : du couteau de poche à des armes de légende. Chaque lame s'inspire d'un **archétype** du manga et de la pop culture (le katana de feu, l'épée géante, la faux spectrale…) mais avec un **nom, une silhouette et des couleurs originaux** (règles dans `03-art-bible.md` §4 bis). Visuels et VFX de chaque lame : `07-cinematique-vfx-sfx.md` §3 bis.

La lame donne **les dés** et **le style de l'attaque** (set, technique signature). Elle n'a plus de dégâts.

**Liste : 25 armes en 7 catégories** (décision du 4 déc.). La catégorie fixe les mouvements : toutes les armes d'une catégorie partagent la chorégraphie d'entraînement et le set d'attaque en biome ; elles ne diffèrent que par leur modèle, leurs couleurs et leurs effets. **Échelle des 25 refaite le 7 déc.** (prix et dés laissés au choix de Claude par Chouaib) : une marche de prix et de dés par arme, du Couteau de poche au Croc du Wyrm Ancien. Les lames déjà achetées restent acquises.

| # | Id | Arme | Archétype | Catégorie | Rareté | Prix | Dés | Technique (palier 3+) |
|---|---|---|---|---|---|---|---|---|
| 1 | `PocketKnife` | Couteau de poche | Couteau basique | Couteau | Commun | départ | 1 normal | Entaille blanche |
| 2 | `HunterKnife` | Couteau du chasseur | Couteau de survie | Couteau | Commun | 50 | 1 or | Double entaille en X |
| 3 | `LumberHatchet` | Hachette du bûcheron | Hachette | Hache | Commun | 400 | 1 or + 1 normal | Coup du bûcheron |
| 4 | `BushMachete` | Machette de brousse | Machette | Machette | Commun | 2K | 2 or | Pluie de feuilles |
| 5 | `DojoBokken` | Bokken du dojo | Sabre d'entraînement en bois | Katana | Peu commun | 25K | 2 or + 1 normal | Onde de choc du dojo |
| 6 | `ShadowKunai` | Kunaï de l'Ombre | Kunaï | Couteau | Peu commun | 60K | 3 or | Pas de l'ombre |
| 7 | `RidgeKukri` | Kukri des Crêtes | Kukri | Machette | Peu commun | 120K | 3 or + 1 normal | Taille des crêtes |
| 8 | `SilverWakizashi` | Wakizashi d'argent | Sabre court de samouraï | Katana | Peu commun | 300K | 4 or | Dégainage éclair |
| 9 | `EmberFang` | Croc de Braise | Katana de feu | Katana | Rare | 1,5M | 1 arc-en-ciel + 3 or | Cercle de feu |
| 10 | `NorthAxe` | Hache du Nord | Hache barbue | Hache | Rare | 10M | 1 AEC + 3 or + 1 normal | Avalanche |
| 11 | `TideEdge` | Lame des Marées | Katana d'eau (vagues d'estampe) | Katana | Rare | 70M | 1 AEC + 4 or | Grande vague |
| 12 | `LunarSickle` | Serpe Lunaire | Petite faux en croissant | Faux | Rare | 500M | 2 AEC + 3 or | Chute de lune |
| 13 | `IronCleaver` | Fendoir de Fer | Première épée géante | Épée géante | Rare | 3B | 2 AEC + 3 or + 1 normal | Séisme de fer |
| 14 | `TitanCleaver` | Couperet du Titan | Épée géante plus grande que le héros | Épée géante | Épique | 20B | 2 AEC + 4 or | Fente du sol |
| 15 | `ThunderRail` | Rail du Tonnerre | Lame de foudre | Katana | Épique | 150B | 3 AEC + 3 or | Ruée éclair |
| 16 | `ColossusAxe` | Bipenne du Colosse | Hache à double tranchant | Hache | Épique | 1T | 3 AEC + 3 or + 1 normal | Tourbillon colossal |
| 17 | `VolcanoSplitter` | Tranche-Volcan | Machette de lave | Machette | Épique | 7T | 3 AEC + 4 or | Éruption |
| 18 | `SpectralScythe` | Faux Spectrale | Faux de faucheur | Faux | Légendaire | 50T | 4 AEC + 3 or | Moisson |
| 19 | `FrostEmberTwins` | Jumelles Givre-Braise | Double lame (glace + feu) | Doubles lames | Légendaire | 300T | 4 AEC + 3 or + 1 normal | Croix élémentaire |
| 20 | `WindFangs` | Crocs du Vent | Doubles lames de vent | Doubles lames | Légendaire | 2Qa | 4 AEC + 4 or | Cyclone |
| 21 | `PrismBlade` | Lame Prisme | Lame d'énergie cristalline | Katana | Mythique | 15Qa | 6 AEC + 2 or | Réfraction |
| 22 | `VoidRender` | Déchireuse du Néant | Lame noire qui fend l'espace | Épée géante | Mythique | 100Qa | 8 AEC | Brèche |
| 23 | `Starforged` | Forgée-des-Étoiles | Épée céleste / constellations | Katana | Cosmique | 700Qa | 2 void + 6 AEC | Pluie de météores |
| 24 | `EclipseAxe` | Hache d'Éclipse | Hache céleste | Hache | Cosmique | 5Qi | 4 void + 4 AEC | Éclipse totale |
| 25 | `ElderWyrmFang` | Croc du Wyrm Ancien | Épée-dragon légendaire | Épée géante | Divin | 30Qi | 8 void | Souffle du dragon |

(AEC = arc-en-ciel.) **Prix** : calés sur le revenu des zones. Jusqu'à la Jungle, les prix V0 validés ne bougent pas et les ★ s'intercalent ; ensuite, deux lames par zone, soit environ ×7 par marche (le revenu fait ×30 par zone), jusqu'à ~2 000 s de revenu de base de la zone 12 pour la dernière. **Dés** : chaque lame ajoute un dé ou en améliore un (normal → or → arc-en-ciel → void), 8 dés au plus ; la chance moyenne (produit des moyennes des faces) monte à chaque marche. Les dés glitch restent réservés aux dés bonus achetés (§9). **V0 = 6 lames** (Couteau de poche, Couteau du chasseur, Machette, Bokken, Wakizashi, Croc de Braise) ; les autres sont modélisées mais restent hors boutique. Croc de Braise est la première « wow » et doit être la récompense de la Jungle. Les épées géantes reprennent l'archétype de l'épée colossale de manga, **jamais** la plaque de fer brute reconnaissable ni son nom (doc 03 §4 bis) : profil de couperet, encoches, garde massive.

**Modèles** : les 25 armes sont modélisées (10 déc.), dans `ReplicatedStorage/Assets/Blades`. Seules les 6 lames `V0` sont en vente.

**Catégories** (`Category` dans `Config/Blades`) : `Knife` (Couteau), `Machete` (Machette), `Axe` (Hache), `Katana`, `Greatsword` (Épée géante), `Scythe` (Faux), `Dual` (Doubles lames).

### Deux familles de mouvements, à ne jamais mélanger

| | **Entraînement (hub)** | **Attaque en biome (capture)** |
|---|---|---|
| Rôle | Gagner de la Range en rythme, pendant des minutes | Conclure une capture, une fois |
| Durée | Boucle sans fin de phrases de 2 à 4 s | Une attaque de 1,8 à 5,6 s selon le palier |
| Cible | Le mannequin à 14 studs sur son rail | Un animal au hasard dans le canyon |
| Départ | Figé au centre du cercle ; chaque phrase revient au centre | Lame lancée (Lancer) ou chute du ciel (Sniper) |
| Technique signature | Jamais (elle reste rare) | Paliers 3 et 4 |
| Caméra | Arrivée derrière l'épaule, puis un cadrage différent toutes les 2 phrases (rasant de côté, plongée large, trois-quarts avant), dérive lente, zooms aux impacts, s'ouvre pendant les ruées | Plans de cinéma, tours, ralentis |
| VFX | Traînée de ruée, étincelles, slash de la lame, croissant de coupe | Effet complet de la lame |

**Set d'attaque en biome** (un par catégorie) : 3 coups, 1 combo, 1 pose de technique, 1 idle en main, une variante **aérienne** (Sniper) et une variante **lame lancée** (Lancer).

**Set d'entraînement** (un par catégorie, détail et timings : doc 07 §1 E) :
- **Entrée** (~1 s, pendant que le mannequin recule) ;
- **3 phrases** tirées au hasard, jamais deux fois la même de suite, chacune finit au centre face au mannequin ;
- **1 trick** (geste de style, sans coup) toutes les 3 ou 4 phrases ;
- **montée avec la série** : phrases de base à x1, variante plus longue dès x1,5, la plus folle dès x2 (« +X » dorés) ;
- **bulle x2** : 2 ou 3 coups doublés, joueur recouvert de violet, chorégraphie jouée deux fois plus vite (`Choreo.BoostSpeed`) ;
- **sortie** au clic sur QUITTER : l'arme est rangée, puis le joueur est libéré.

Les 7 sets d'entraînement :
- **Couteau** (agile et joueur) : ruée-rafale en prise inversée et salto arrière ; lancer du couteau puis rappel ; slalom en zigzag. Trick : lancer en l'air, rattrapé dans le dos. Dès x2 : saut par-dessus le mannequin et rafale de 6.
- **Machette** (brute de jungle ; comme les autres sets, il rejoint le mannequin et rentre d'une ruée) : débroussaillage en deux taillades et un revers ; glissade au sol puis coup montant ; frappe sautée plantée puis arrachée. Trick : plat de la lame tapé au sol. Dès x2 : tornade de trois tours.
- **Hache** (lancer et retour) : boomerang vertical rattrapé en pivotant ; lancer de côté qui frappe à l'aller et au retour ; bond, frappe plantée, arrachée du pied, salto. Trick : rattrapée dans le dos sans regarder. Dès x2 : trois tours autour du mannequin avant de revenir.
- **Katana** (immobilité puis éclair) : traversée éclair, rengainage « tchak » et coups qui tombent après ; dégainage qui envoie une lame d'air le long du rail ; combo en trois coups. Trick : lame secouée d'un coup sec. Dès x2 : images multiples et dizaines de traits au rengainage.
- **Épée géante** (le poids ; peu d'impacts, gains groupés) : charge en traînant la lame ; grand saut et onde de choc le long du rail ; tour emporté qui le fait tituber. Trick : épée sur l'épaule, nuque qui craque. Dès x2 : deux tours emportés, double onde.
- **Faux** (rotation et allonge) : hélice qui accroche ; croissant d'énergie ; saut à la perche par-dessus le mannequin. Trick : faux roulée autour de la nuque. Dès x2 : cercle de croissants.
- **Doubles lames** (rythme et acrobaties) : vrille qui traverse ; tambour gauche-droite fini en X ; roue et saltos. Trick : lames lancées croisées, rattrapées en changeant de main. Dès x2 : la vrille reste sur le mannequin.

Les gains restent comptés par le serveur (un coup toutes les 0,45 s, sans changement d'économie) : le client les garde et affiche le « +X » cumulé au prochain impact de la chorégraphie.

## 6. Lancement (`Config/Launch`)

| Clé | Valeur | Rôle |
|---|---|---|
| `Gauge.Max` | 25 | Fin de la jauge |
| `Gauge.PowerMax` | 20 | Valeur qui donne 100 % de la Range |
| `Gauge.SweepTime` | 1,2 s | Aller simple 0 → 25 hors zone exceptionnelle |
| `Gauge.ExceptionalWidth` | 0,12 | Part de la largeur de la barre occupée par 20 → 25 |
| `Gauge.ExceptionalSpeed` | 1,6 | Vitesse du curseur dans cette zone (×) |
| `Exceptional.LuckMult` | 2 | Multiplie L |
| `Exceptional.DistanceMult` | 1,15 | Multiplie la Range, plafonné au dernier biome débloqué |
| `Rebound.Chance` | 0,25 | Probabilité qu'un lancer propose le REBOND |
| `Rebound.Window` | 1,0 s | Temps pour appuyer |
| `Rebound.DistanceMult` | 1,10 | Distance en plus si réussi, même plafond |
| `Sniper.SlowMoDuration` | 7 s | Durée réelle du mode concentration |
| `Sniper.TimeScale` | 0,2 | Vitesse du monde pendant le ralenti |
| `Sniper.AnimalCount` | 7 | Animaux autour du point d'arrivée |
| `Sniper.TimeoutPick` | `"Uniform"` | Sans clic : animal au hasard parmi les présents |
| `Sniper.AimAssistPx` | 80 | Rayon de l'aimant de visée (mobile, manette), en px à 1080p |
| `Sniper.PcHitboxScale` | 1,5 | Agrandissement de la zone de clic sur PC |
| `AttackTiers` | voir `02` §8 | Seuils de cote et de chance des paliers 2, 3, 4 : 100 / 1 000 / 10 000 et L 50 / 500 |

## 7. Mannequins d'entraînement (`Config/Dummies`)

Un mannequin par plot, amélioré sur place (voir `02` §11). Les noms sont des **propositions**. Les matières de base (paille, bois, pierre) sont génériques et se retrouvent aussi chez Snipe ; la suite (bambou, golem, armure de dojo, cristal, automate, magma) est la nôtre, sans Chevalier, Pirate, Or, Bonbon, Glace ni Corail.

| # | Id | Mannequin | Prix | Range par coup | Réaction au coup | Permet d'atteindre confortablement |
|---|---|---|---|---|---|---|
| 1 | `StrawBale` | Botte de paille | 1 | +1 | Brins de paille | — (tutoriel) |
| 2 | `WoodenDummy` | Mannequin de bois | 1,5K | +3 | Copeaux | Savane (500) |
| 3 | `BambooPost` | Poteau de bambou | 15K | +10 | Bambou qui plie + feuilles | Jungle (2,5K) |
| 4 | `StoneGolem` | Golem de pierre | 250K | +25 | Éclats de pierre | Désert (12K) |
| 5 | `DojoArmor` | Armure de dojo | 4M | +60 | Étincelles métal | Toundra (50K) |
| 6 | `CrystalTotem` | Totem de cristal | 60M | +150 | Éclats de cristal | Marais (200K) |
| 7 | `BronzeAutomaton` | Automate de bronze | 1B | +400 | Engrenages + vapeur | Récif (1M) |
| 8 | `MagmaGolem` | Golem de magma | 15B | +1K | Braises | Volcan (5M) |
| 9 | `AncientColossus` | Colosse des ruines | 35B | +1,4K | Éclats de pierre | Ruines (25M) |
| 10 | `JadeGuardian` | Gardien de jade | 80B | +2K | Éclats de cristal | Ruines (25M) |
| 11 | `LivingSarcophagus` | Sarcophage vivant | 180B | +2,8K | Brins (bandelettes) | Ruines (25M) |
| 12 | `SunIdol` | Idole solaire | 400B | +4K | Éclats de bronze | Pics célestes (125M) |
| 13 | `CloudSentinel` | Sentinelle des nuages | 900B | +5,6K | Éclats de pierre | Pics célestes (125M) |
| 14 | `StormGriffin` | Griffon de tempête | 2T | +8K | Éclats de pierre | Pics célestes (125M) |
| 15 | `ThunderGolem` | Golem de foudre | 4,5T | +11K | Éclats de cristal | Ombres (600M) |
| 16 | `SkyTitan` | Titan céleste | 10T | +16K | Étincelles métal | Ombres (600M) |
| 17 | `ShadowWraith` | Spectre d'ombre | 25T | +22K | Éclats de cristal | Ombres (600M) |
| 18 | `Gargoyle` | Gargouille | 55T | +32K | Éclats de pierre | Cosmos (3B) |
| 19 | `AbyssDemon` | Démon de l'abîme | 125T | +45K | Braises | Cosmos (3B) |
| 20 | `VoidReaper` | Faucheur du vide | 300T | +63K | Étincelles métal | Cosmos (3B) |
| 21 | `MeteorGolem` | Golem météore | 700T | +90K | Braises | — (Cosmos) |
| 22 | `NebulaTotem` | Totem nébuleuse | 1,6Qa | +125K | Éclats de cristal | — (Cosmos) |
| 23 | `StarWarden` | Gardien stellaire | 3,5Qa | +180K | Étincelles métal | — (Cosmos) |
| 24 | `PlanetColossus` | Colosse planétaire | 8Qa | +250K | Éclats de pierre | — (Cosmos) |
| 25 | `BlackHoleIdol` | Idole du trou noir | 18Qa | +350K | Éclats de cristal | — (prestige) |
| 26 | `InfinityTitan` | Titan de l'infini | 40Qa | +500K | Éclats de cristal | — (prestige) |

Niveaux 9 à 26 (décision du 7 déc., proposés par Claude, validés par Chouaib) : plus le niveau monte, plus le mannequin est spectaculaire. Niveaux 1 à 8 : matières seules ; dès le 9 : parties lumineuses (Neon) ; dès le 17 : aura de particules ; dès le 21 : pièces animées (anneaux, orbites, disque qui tourne). L'aura est posée par le serveur avec le modèle (`Config/Dummies.Auras`, un ou plusieurs émetteurs par mannequin, sur une boîte invisible un peu plus grande que le corps). Les pièces animées sont un mesh à part du modèle (`Config/Dummies.Spinners`) qui tourne autour de l'axe vertical du mannequin, ou face à nous autour de son propre centre (golem météore : boules de feu en orbite ; totem nébuleuse : cristaux en orbite ; gardien stellaire : étoile derrière la tête ; colosse planétaire : anneau incliné et lunes ; idole du trou noir : disque d'accrétion ; titan de l'infini : signe infini dans le dos et trois anneaux de cristaux, dont un à rebours). Les 26 mannequins sont modélisés (`tools/stud/dummies.py`, `BUILDERS`). Les sons d'impact réutilisent les matières existantes. La Range étant plafonnée au Cosmos (3B), les mannequins 21 à 26 servent au prestige et à la vitesse de montée.

Chaque mannequin a la même taille (6 studs, un peu plus grand que le personnage ; `Dummies.Height`, décision du 5 déc.) pour que tous les sets d'attaque le touchent au même endroit ; seuls le modèle et le son d'impact changent.

Coups **automatiques** : 1 toutes les 0,45 s (`Dummies.StrikeInterval`), comptés par le serveur.

Série (`Dummies.Streak`) : `Start = 1`, `Step = 0,1`, `StepSeconds = 10`, `Max = 3`. Remise à ×1 en quittant.

Ordre de grandeur avec le Mannequin de bois (+3) : 1 min ≈ 133 coups ≈ 520 de Range (série moyenne ×1,3), donc la Savane (500) en environ 1 min. Boosts :
- x2 coffre gratuit ;
- x2 game pass ;
- **x2 bulle d'entraînement** : double les 2 ou 3 coups suivants, joués deux fois plus vite ; première bulle 7 s après le début de la séance, puis une toutes les 7 s, visible 3 s (`Dummies.Bubble`) ;
- +% trails.

**V0 = mannequins 1 à 4.**

## 8. Plot et revente

| Agrandissement | Prix |
|---|---|
| 8 → 10 emplacements | 20K |
| 10 → 12 | 40M |
| 12 → 14 | 80B |

Revente : `Plot.SellSeconds = 60`, soit 60 s du revenu de l'animal (mutation et taille comprises).

## 9. Monétisation (après la V0)

| Produit | Type | Prix R$ |
|---|---|---|
| Lucky Slash x1 / x3 / x10 | Dev product | 15 · 39 · 119 |
| Dé Or / Arc-en-ciel / Void / Glitch (max 8 de chaque, permanents) | Dev product | 29 · 69 · 299 · 499 |
| Pack d'argent S / M / L / XL (= 10, 50, 120, 400 min du revenu actuel, min 50K) | Dev product | 24 · 59 · 79 · 199 |
| Pack de Range S / M / L (= 20 %, 50 %, 100 % du seuil du prochain biome) | Dev product | 39 · 99 · 179 |
| Œuf vedette (6 animaux exclusifs, 40/27/18/10/4/1 %) x1 / x3 / x10 | Dev product | 79 · 199 · 649 |
| x2 Argent | Game pass | 99 |
| x2 Range | Game pass | 149 |

Le game pass « Auto-Slash » est retiré, puisqu'il n'y a plus de spam-clic. « Cinématiques rapides » est retiré aussi, puisque le bouton PASSER est gratuit. « Rebond garanti » n'est pas un game pass : il devient l'événement météo **Vent arrière** (`02` §14).

Tous les produits sont offrables (CADEAU) aux joueurs du serveur.

## 10. Sauvegarde (ProfileStore)

```lua
{
  Cash = 15, Range = 0, TotalRangeTrained = 0,
  BladeOwned = { "PocketKnife" }, BladeEquipped = "PocketKnife",
  ExtraDice = { Gold = 0, Rainbow = 0, Void = 0, Glitch = 0 },
  DummyLevel = 0,                     -- 0 = pas encore de mannequin, 1 = StrawBale… (amélioré sur place, un seul à la fois)
  PlotSlots = 8,
  Animals = {},                       -- uid -> { Id = "Chick", Mutation = "Gold", Size = "Large", Placed = true, Slot = 1, CaughtAt = 0, OneIn = 214 }
  NextAnimalUid = 1,                  -- compteur pour fabriquer les uid ("a1", "a2"…)
  Index = {},                         -- espèces capturées : { Chick = true }
  TrailsUnlocked = {}, TrailEquipped = "",   -- "" = aucune (ProfileStore ne garde pas les nil)
  LuckySlash = 0,
  TutorialStep = 1,
  Stats = { Caught = 0, BestOneIn = 0, TotalEarned = 0, Exceptional = 0, Rebounds = 0 },
  Settings = { TargetDistance = 1, PreferredMode = "Throw", Music = true, Sfx = true },
}
```

Ids stables en anglais : mutations `None/Silver/Gold/Ruby/Rainbow`, tailles `Normal/Big/Large/Huge/Massive/Gigantic/Colossal`, modes `Throw/Sniper`.
