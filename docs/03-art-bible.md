# 03 — Art Bible

Ce document fait autorité pour tout ce qui est visuel. Quand une demande est floue, on applique ces règles. Quand on hésite entre « plus de détails » et « plus lisible », on choisit **plus lisible**.

## 1. Direction : « Voxel net, lumière généreuse, slash manga »

- **Monde et animaux en voxels** (cubes), comme les jeux du genre qui marchent. C'est aussi le style le plus fiable à produire avec Claude + Ropilot/Blender : un animal voxel se construit par script, se rigge en pièces rigides et s'anime facilement.
- **Différence avec Snipe For Animals** (pour ne pas être une copie) :
  - **pas de tenons LEGO** : faces lisses, avec une variation de teinte de ±4 % d'un voxel à l'autre pour donner de la matière ;
  - sol en **bandes de pelouse tondue** (alternance de deux verts en bandes de 8 studs), pas en damier ;
  - VFX de combat en **traits d'encre manga colorés** (noir + couleur de la lame), là où Snipe est en noir et blanc ;
  - un **accent orange « slash »** (`#FF6A2B`) dans l'UI, qui devient la couleur signature du jeu.
- Saturation élevée, contrastes francs, silhouettes lisibles à 50 m. Rien de réaliste, rien de terne.

## 2. Palette globale

| Rôle | Hex |
|---|---|
| Accent signature (slash) | `#FF6A2B` |
| Accent secondaire (énergie) | `#FFD23F` |
| Encre (contours UI, traits VFX) | `#0B0E1A` |
| Blanc chaud (textes, flashes) | `#FFF8EC` |
| Argent (UI) | `#3BE36B` |
| Range (UI) | `#FF4D6D` |

### Couleurs de rareté (utilisées partout : cartes, étiquettes, index, toasts)
| Rareté | Couleur | Fond de carte (dégradé haut → bas) |
|---|---|---|
| Commun | `#C9CED6` | `#E6E9EE` → `#9AA3AF` |
| Peu commun | `#4CE05A` | `#7CF07F` → `#25A83A` |
| Rare | `#2E9BFF` | `#64B8FF` → `#1F6FD1` |
| Épique | `#A24BFF` | `#C17DFF` → `#7024D6` |
| Légendaire | `#FFC21A` | `#FFDB5C` → `#E89A00` |
| Mythique | `#FF3B4E` | `#FF6B78` → `#C8142A` |
| Secret | `#2A2D3A` (texte blanc) | `#4A4E60` → `#16181F` |
| Divin | `#FF7BD5` | `#FFA6E3` → `#D9409F` |
| Cosmique | `#5B2BFF` | `#8D6BFF` → `#2B0FA8` |

### Mutations
| Mutation | Teinte modèle | Effet |
|---|---|---|
| Argent | `#D8DEE9` (texture désaturée + éclaircie) | Petites étincelles blanches |
| Or | `#FFD23F` | Yeux lumineux, PointLight jaune (portée 8), paillettes dorées |
| Rubis | `#FF2E63` | PointLight rouge, éclats cristallins |
| Arc-en-ciel | Texture qui cycle sur 6 teintes (1 cycle/2 s) | Traînée arc-en-ciel, PointLight qui change de couleur |

Le nom affiché en révélation prend le **dégradé de la mutation** (Or : `#FFF1A8` → `#FFB300`, Rubis : `#FF9AAE` → `#E0103F`, Arc-en-ciel : 6 couleurs), contour encre.

## 3. Biomes : couleurs et éclairage

Le couloir est un seul monde continu. L'éclairage est piloté **côté client** : quand la caméra du joueur entre dans un biome, `Lighting` et `Atmosphere` sont interpolés (tween 1,5 s) vers le preset du biome.

| Biome | Sol (2 tons de bande) | Murs / falaises | Accents props | Ciel / ambiance |
|---|---|---|---|---|
| Hub | `#5BE14A` / `#4FCF3F` | Terre `#8A5A3C`, herbe `#5BE14A` | Bois `#C98A4B` | Ciel bleu clair, midi |
| Prairie | `#6BEA4F` / `#5DD944` | `#8A5A3C` | Fleurs `#FF7BD5`, `#FFD23F` | Midi doux |
| Savane | `#F2C14E` / `#E6B03E` | Ocre `#C9783A` | Acacias `#5E9E3A` | Fin d'après-midi chaud |
| Jungle | `#3FBF4A` / `#33AA3E` | Roche moussue `#4E6B4A` | Lianes `#2E8B57`, fleurs `#FF3B4E` | Lumière filtrée, brume verte |
| Désert | `#F7D98B` / `#EBC976` | Grès `#D98C4A` | Cactus `#3FA34D` | Soleil dur, ciel pâle |
| Toundra | `#EAF4FF` / `#D6E8FA` | Glace `#9FD3F5` | Sapins `#2F6B4F` | Froid, haze bleutée |

### Presets `Lighting` (valeurs de départ)
Communs : `Technology = Future`, `GlobalShadows = true`, `EnvironmentDiffuseScale = 1`, `EnvironmentSpecularScale = 0.6`.

| Biome | ClockTime | Brightness | Ambient | OutdoorAmbient | ColorShift_Top | Atmosphere Density / Haze / Color | Bloom Int. / Size / Threshold | CC Saturation / Contrast / Tint |
|---|---|---|---|---|---|---|---|---|
| Hub | 13 | 3 | `#5A6170` | `#9AA6B8` | `#FFF2D6` | 0.25 / 1 / `#C8E4FF` | 0.6 / 24 / 1.6 | 0.25 / 0.08 / `#FFFFFF` |
| Prairie | 12 | 3 | `#5A6170` | `#9AA6B8` | `#FFF2D6` | 0.25 / 1 / `#C8E4FF` | 0.6 / 24 / 1.6 | 0.28 / 0.08 / `#FFFFFF` |
| Savane | 16.5 | 2.8 | `#6B5A4A` | `#B89A7A` | `#FFD9A0` | 0.3 / 1.5 / `#FFD9A8` | 0.7 / 28 / 1.5 | 0.3 / 0.1 / `#FFF1DD` |
| Jungle | 14 | 2.4 | `#3E5A44` | `#7FA58A` | `#E6FFD9` | 0.4 / 2 / `#BFE8C2` | 0.6 / 24 / 1.6 | 0.3 / 0.12 / `#F0FFF2` |
| Désert | 13 | 3.4 | `#7A6A50` | `#CDB48C` | `#FFF0C8` | 0.2 / 2.5 / `#FFE9C2` | 0.8 / 30 / 1.4 | 0.2 / 0.1 / `#FFF6E6` |
| Toundra | 10 | 2.6 | `#5A6A80` | `#AFC4E0` | `#E8F3FF` | 0.35 / 2 / `#DDEEFF` | 0.7 / 28 / 1.5 | 0.15 / 0.06 / `#F2F8FF` |

Toujours ajouter `SunRaysEffect` (Intensity 0.08, Spread 0.7) et `DepthOfFieldEffect` **désactivé** en jeu (activé seulement pendant les menus pour flouter le fond : FarIntensity 0.6, FocusDistance 5).

### Éclairages d'événements météo (changent tout le monde pendant 5 min)
- **Pluie d'or** : ClockTime 17.8, ColorShift_Top `#FF9A3C`, Atmosphere Color `#FF8A4C`, CC Tint `#FFE2C2`, particules dorées qui tombent.
- **Pleine lune** : ClockTime 0, Brightness 1.6, OutdoorAmbient `#6E7BB8`, grosse lune, lucioles.
- **Tempête** : nuages gris, CC Saturation −0.1, éclairs (flash 0,1 s + son) toutes les 8 à 15 s.

## 4. Animaux (règles de modélisation)

- **Voxel**, unité = 0,25 stud. Gabarits : petit (poussin, lapin) 8–10 voxels de haut, moyen (renard, mouton) 12–16, grand (ours, éléphant) 20–26, géant (légendaires) 28–36.
- **Proportions chibi** : tête = 35 à 45 % de la hauteur totale, pattes courtes, regard vers l'avant.
- **Yeux** : 2×2 voxels noirs `#0B0E1A` + 1 voxel blanc de reflet en haut à gauche de chaque œil. Toujours visibles de face et de 3/4.
- **4 couleurs principales max** par animal + yeux. Une couleur d'accent saturée pour la reconnaissance (crête rouge, ventre blanc, rayures).
- **Silhouette avant tout** : un animal doit être reconnaissable en ombre chinoise noire (c'est ce qu'on voit dans l'Index). Oreilles, cornes, queues : exagérées.
- Plus l'animal est rare, plus il a d'**éléments distinctifs** : Commun = animal simple ; Rare = accessoire ou motif (bandana, rayures dorées) ; Épique+ = élément fantastique (cristaux, ailes, aura) et légère émission.
- **Pièces rigides** pour le rig : `Root`, `Body`, `Head`, `LegFL`, `LegFR`, `LegBL`, `LegBR`, `Tail` (option), `WingL`/`WingR` (option). Pivots aux articulations.
- **Pipeline** : construction voxel dans Blender via Ropilot (script Python qui place les cubes, fusionne, supprime les faces internes), **une seule texture-palette 32×32 partagée par tous les animaux** (UV de chaque face sur une case de couleur), export par pièce, import Roblox en `MeshPart`. Budget : **< 1 500 triangles** par animal.
- Mutations : variantes de la texture-palette (Argent, Or, Rubis) générées par recoloration de la palette, pas de nouveau modèle.
- **Tailles** à l'écran (les multiplicateurs d'argent restent ceux du tableau) : Normal ×1 · BIG ×1,25 · LARGE ×1,5 · HUGE ×1,8 · MASSIVE ×2,2 · GIGANTIC ×2,8 · COLOSSAL ×3,5.
- Animations (Ropilot/Blender, rigides donc rebonds et rotations) : `Idle` (respiration, 2 s), `Walk` (dandinement, 0,6 s), `Hit` (recul, 0,2 s), `Roar` (0,6 s), `Spawn` (pop 0,3 s, squash & stretch).

## 4 bis. Lames (inspirées d'archétypes, jamais copiées)

Les lames s'inspirent des **grands archétypes** du manga et de la pop culture : le katana de feu, l'épée plus grande que son porteur, la faux de faucheur, la lame d'énergie, la double lame… On reprend **l'idée et l'émotion**, jamais une arme précise.

**Interdit** (risque de retrait du jeu par Roblox pour atteinte à la propriété intellectuelle) :
- le nom d'une arme, d'un personnage, d'une technique ou d'une franchise existante, même déformé ;
- une silhouette, une garde, une poignée, des motifs ou une combinaison de couleurs qui feraient reconnaître une arme précise d'une œuvre existante ;
- un son ou une phrase emblématique d'une œuvre.

**Test avant validation** : montrer la lame à quelqu'un sans le nom. S'il répond « c'est l'épée de [personnage] », on la redessine.

**Règles de design** :
- Lames en **voxels** (cohérence avec le monde), mais plus fines et plus détaillées que les animaux (unité 0,1 stud), < 800 triangles.
- La silhouette doit être **lisible en icône de 64 px** : formes exagérées, garde marquée, lame qui dit tout de suite son élément.
- Taille croissante avec la progression : le couteau de poche fait 1,5 stud, les lames finales 6 à 8 studs (le Couperet du Titan est plus grand que le joueur).
- Plus la lame est rare, plus elle **vit** : Commun = métal nu ; Rare = élément visible (braises, gouttes) ; Épique+ = aura permanente, parties émissives (`Material = Neon` sur de petites zones) ; Mythique+ = particules qui orbitent.
- Couleur signature par lame (tableau dans `07` §3 bis), reprise dans ses VFX et dans le fond de sa carte au Blade Shop.
- Rendu en main : attachée à la main droite (Motor6D `Grip`), sauf `Dual` (une dans chaque main) et `Heavy` (portée sur l'épaule en idle).

## 5. Environnement

- **Couloir-canyon** : largeur 70 studs, zones de 400 studs, en contrebas du hub (son sol est 15 studs plus bas). De chaque côté, une falaise verticale de 25 studs (celle des grottes), puis 4 terrasses d'herbe qui montent jusqu'au plateau, à 45 studs. Rebord d'herbe qui déborde en haut de chaque marche.
- Sur les murs, des **arches de grotte** tous les ~60 studs, bordées d'une couleur claire du biome.
- **Transition entre biomes** sur 40 studs : bandes de sol qui se mélangent, **arche-portail** au-dessus du couloir avec une pancarte du nom du biome (lisible depuis la base).
- 5 à 8 **props** par biome, répétés et variés (rotation, échelle ±15 %) : Prairie = arbres ronds, fleurs, barrières, rochers ; Savane = acacias, termitières, herbes hautes ; Jungle = arbres géants, lianes, fleurs géantes, champignons ; etc.
- **Hub** (disposition validée le 4 déc. sur captures de référence) : une **cuvette** rectangulaire (240 × 135 studs) entourée de falaises de terre coiffées d'herbe, qui débordent en dents irrégulières ; elle s'ouvre sur le canyon. **6 plots clôturés en rangée**, face au canyon, chacun avec un portillon, deux panneaux en bois (mannequin, emplacements) et son **mannequin d'entraînement** devant, sur un petit socle de dalles. Une seule **bande de lancement** orange `#FF6A2B`, commune à tous, barre l'entrée du canyon et le surplombe. Les mannequins sont en voxel comme le reste, à la hauteur du personnage, avec une silhouette lisible de loin (paille ronde, bois en croix, bambou fin, golem massif…). Adossés au mur avant, de part et d'autre de l'entrée du canyon : Blade Shop (auvent orange et blanc) à droite avec le coffre gratuit à côté, PNJ Vente (auvent rouge et blanc) à gauche. Sur le mur de droite : 3 grands panneaux de classement. Sur le mur de gauche : le panneau d'événement.

## 6. Règles anti-« AI slop » (à respecter à chaque tâche)

1. **Aucun personnage ni animal en Parts primitives** (boules, cylindres) : seulement des voxels propres, construits selon §4.
2. **Pas de couleur hors palette.** Si une nouvelle couleur est nécessaire, l'ajouter d'abord dans ce document.
3. **Pas d'UI par défaut de Roblox** : jamais de `TextButton` gris, de police `SourceSans` ou de coins carrés. Toujours les composants de `04-ui-spec.md`.
4. **Chaque action a un retour** : son + mouvement (tween) + particule ou texte. Un clic sans retour est un bug.
5. **Rien de statique** : les animaux respirent, les panneaux de prix rebondissent quand ils deviennent abordables, les icônes du HUD ont un léger flottement.
6. **Cohérence d'échelle** : le joueur fait 5 studs ; un poussin 1,5 ; un ours 4 ; la bande de lancement 70×8 ; un plot 38×38.
7. **Lisibilité > détail** : si un prop gêne la vue d'un animal pendant le mode concentration (vue d'en haut en 1re personne) ou la caméra qui suit la lame, on l'enlève.
8. **Avant de valider un écran ou une scène** : prendre une capture (`ropilot_studio_screenshot`), la comparer à ce document et aux captures de `refs/_analyse`, lister les écarts, corriger.
