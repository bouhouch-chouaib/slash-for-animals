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

Règle : le revenu est multiplié par 30 d'une zone à l'autre (Snipe et Throw Food font environ ×40 pour un même rang). **V0 = zones 1 à 3.** Les zones 4 à 12 existent dans Config avec `V0 = false` ; le jeu plafonne à la Jungle tant qu'elles n'ont pas de contenu.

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

**Œufs** : un seul gabarit d'œuf en voxels, recoloré avec les 2 ou 3 couleurs principales de chaque espèce. Les espèces Épique et plus rares ajoutent un accessoire (couronne, cristaux…), comme chez Snipe.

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

| # | Id | Lame | Archétype | Rareté | Prix | Dés | Set d'attaque | Technique (palier 3+) |
|---|---|---|---|---|---|---|---|---|
| 1 | `PocketKnife` | Couteau de poche | Couteau basique | Commun | départ | 1 normal | Light | Entaille blanche |
| 2 | `HunterKnife` | Couteau du chasseur | Couteau de survie | Commun | 50 | 1 or | Light | Double entaille en X |
| 3 | `BushMachete` | Machette de brousse | Machette | Commun | 2K | 1 or + 1 normal | Light | Pluie de feuilles |
| 4 | `DojoBokken` | Bokken du dojo | Sabre d'entraînement en bois | Peu commun | 25K | 2 or | Katana | Onde de choc du dojo |
| 5 | `SilverWakizashi` | Wakizashi d'argent | Sabre court de samouraï | Peu commun | 300K | 2 or + 1 normal | Katana | Dégainage éclair |
| 6 | `EmberFang` | Croc de Braise | Katana de feu | Rare | 1,5M | 3 or | Katana | Cercle de feu |
| 7 | `TideEdge` | Lame des Marées | Katana d'eau (vagues d'estampe) | Rare | 20M | 3 or + 1 normal | Katana | Grande vague |
| 8 | `TitanCleaver` | Couperet du Titan | Épée géante plus grande que le héros | Épique | 300M | 4 or | Heavy | Fente du sol |
| 9 | `ThunderRail` | Rail du Tonnerre | Lame de foudre | Épique | 3B | 4 or + 1 normal | Katana | Ruée éclair |
| 10 | `SpectralScythe` | Faux Spectrale | Faux de faucheur | Légendaire | 40B | 5 or | Scythe | Moisson |
| 11 | `FrostEmberTwins` | Jumelles Givre-Braise | Double lame (glace + feu) | Légendaire | 500B | 5 or + 1 normal | Dual | Croix élémentaire |
| 12 | `PrismBlade` | Lame Prisme | Lame d'énergie cristalline | Mythique | 6T | 6 or | Katana | Réfraction |
| 13 | `VoidRender` | Déchireuse du Néant | Lame noire qui fend l'espace | Mythique | 80T | 6 or + 1 normal | Heavy | Brèche |
| 14 | `Starforged` | Forgée-des-Étoiles | Épée céleste / constellations | Cosmique | 1Qa | 7 or | Katana | Pluie de météores |
| 15 | `ElderWyrmFang` | Croc du Wyrm Ancien | Épée-dragon légendaire | Divin | 15Qa | 8 or | Heavy | Souffle du dragon |

Les prix augmentent de ×8 à ×15 par palier. Les prix et les dés reprennent l'échelle des armes de Snipe ; les chiffres ne sont pas protégés, mais les noms et les visuels doivent rester les nôtres. **V0 = lames 1 à 6** : la 6, Croc de Braise, est la première « wow » et doit être la récompense de la Jungle.

Sets d'attaque (5 au total). Chacun contient :
- 3 coups ;
- 1 combo ;
- 1 pose de technique ;
- 1 idle en main ;
- une variante **aérienne** pour le mode Sniper ;
- une variante **lame lancée** (tournoiements) pour le mode Lancer ;
- une variante **entraînement** pour le mannequin : 3 coups courts qui bouclent tout seuls (≤ 0,4 s chacun, pour tenir la cadence de 0,45 s) + 1 pose de garde.

Les sets :
- **Light** : coups rapides au poignet ;
- **Katana** : coups amples, dégainage ;
- **Heavy** : gros coups lents à deux mains, l'arme pèse ;
- **Scythe** : rotations larges ;
- **Dual** : enchaînements alternés gauche/droite.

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

Chaque mannequin a la même taille (≈ hauteur du personnage) pour que tous les sets d'attaque le touchent au même endroit ; seuls le modèle, les débris et le son d'impact changent.

Coups **automatiques** : 1 toutes les 0,45 s (`Dummies.StrikeInterval`), comptés par le serveur.

Série (`Dummies.Streak`) : `Start = 1`, `Step = 0,1`, `StepSeconds = 10`, `Max = 3`. Remise à ×1 en quittant.

Ordre de grandeur avec le Mannequin de bois (+3) : 1 min ≈ 133 coups ≈ 520 de Range (série moyenne ×1,3), donc la Savane (500) en environ 1 min. Boosts :
- x2 coffre gratuit ;
- x2 game pass ;
- **x2 bulle d'entraînement** : 10 s, apparaît en moyenne toutes les 20 s et reste 4 s (`Dummies.Bubble`) ;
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
