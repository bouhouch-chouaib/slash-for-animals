# 03 — Art Bible

Ce document fait autorité pour tout ce qui est visuel. Quand une demande est floue, on applique ces règles. Quand on hésite entre « plus de détails » et « plus lisible », on choisit **plus lisible**.

## 1. Direction : « Voxel net, lumière généreuse, slash manga »

- **Monde et animaux en voxels** (cubes), comme les jeux du genre qui marchent. C'est aussi le style le plus fiable à produire avec Claude + Ropilot/Blender : un animal voxel se construit par script, se rigge en pièces rigides et s'anime facilement.
- **Différence avec Snipe For Animals** (pour ne pas être une copie) :
  - des **formes, des couleurs et des noms à nous** : les briques à tenons sont le langage commun du genre (voir « Matière » ci-dessous), ce qui nous distingue est ce qu'on construit avec ;
  - chaque couleur du décor en **deux tons, un foncé et un clair**, qui alternent : sol du hub en damier de dalles de 8 studs, falaises en damier de blocs, dents d'herbe une sur deux (`Config/World.Hub.Tones`) ;
  - VFX de combat en **traits d'encre manga colorés** (noir + couleur de la lame), là où Snipe est en noir et blanc ;
  - un **accent orange « slash »** (`#FF6A2B`) dans l'UI, qui devient la couleur signature du jeu.
- Saturation élevée, contrastes francs, silhouettes lisibles à 50 m. Rien de réaliste, rien de terne.

### Matière : briques à tenons (décision du 4 déc. 2026, après le test du coffre)

Le test du coffre (`refs/_analyse/test-coffre.jpg`) a montré que des blocs lisses se lisent comme un décor « fait par IA » à côté des jeux publiés. Depuis :

- **Tout le décor et tous les objets portent des tenons** : blocs chanfreinés (0,1 à 0,35 stud) + texture de tenons Roblox, avec trois tons par matière (base, sombre, clair) et les faces du dessus éclaircies.
- **Filière** : le kit `ropilot.model(..., studs=True)` dans le Blender de Ropilot (lire `ropilot.MODEL_GUIDE` avant de modéliser), puis `ropilot_blender_import`. Les objets qui partagent un matériau sont joints avant l'import, puis rangés dans `ServerStorage/Assets/Props` avec leur pivot sur le repère du stand ou du coffre (`Config/World.Hub.PropAssets`). Les mannequins (`tools/stud/dummies.py`, un mesh unique par mannequin pour qu'il bascule d'un bloc) vont dans `ReplicatedStorage/Assets/Dummies/<Id>` (le client en a besoin pour l'aperçu du popup de déblocage), pivot aux pieds et `LookVector` dans le sens du visage (sur la `PrimaryPart`, via `PivotOffset`). À partir du niveau 9, les parties lumineuses (rôle `glow`) forment un second mesh, importé en Neon et soudé au premier ; la `PrimaryPart` reste le mesh principal. Chaque mannequin porte une entaille de lame peinte (`slash_marks`), signature de la série.
- Les blocs du décor construits par le code (sol, falaises, plots…) sont en `Plastic` avec les **surfaces à tenons de Roblox** (`World.Studs`). Jamais de `MaterialVariant` à texture de tenons : en jeu, le client l'affiche blanc, sans la couleur de la pièce (constaté le 4 déc.).
- **Références de construction** : avant de modéliser un objet, regarder 3 ou 4 objets bien faits du Creator Store (insérés dans `ServerStorage/_Refs`, scripts retirés, jamais publiés avec le jeu) pour relever ce qui les rend finis : découpe des volumes, nombre de détails, proportions. On **refait l'objet à notre style**, on ne garde pas l'asset et on ne reprend pas un objet reconnaissable d'un autre jeu (§4 bis s'applique à tout).
- Les animaux sont aussi **en briques à tenons** (test refait sur le Poussin, 11 déc. 2026) : proportions, yeux, pièces rigides et budget du §4, mais construits avec `tools/stud/animal_kit.py` et un fichier par zone (`meadow_animals.py`). Ventre, bec, yeux et joues restent lisses. **Un animal est fini quand il a** : son modèle, sa marche (couloir et suiveur), sa vie sur place (base), ses 4 textures de mutation et son œuf ; on ne passe pas au suivant avant. Les animations sont des listes de clés dans `Config/AnimalAnims`, jouées par `Shared/AnimalRig` ; chaque espèce a ses propres gestes (le Poussin regarde autour, picore, bat des ailes en sautillant).

## 2. Palette globale

| Rôle | Hex |
|---|---|
| Accent signature (slash) | `#FF6A2B` |
| Accent secondaire (énergie) | `#FFD23F` |
| Encre (contours UI, traits VFX) | `#0B0E1A` |
| Blanc chaud (textes, flashes) | `#FFF8EC` |
| Argent (UI) | `#3BE36B` |
| Range (UI) | `#FF4D6D` |
| Corps des fenêtres (dégradé haut → bas) | `#262C47` → `#151A2B` |
| Ombre portée des fenêtres | `#05060C` |
| Piste des barres, pastilles, encadrés | `#2A3050` |

### Boutons, tuiles et bandeaux (`Theme.Gloss`, 12 déc.)

Chaque couleur a trois tons (haut → milieu → bas) et une lèvre foncée.

| Rôle | Couleur | Dégradé | Lèvre |
|---|---|---|---|
| Acheter, valider | `#2BD94A` | `#D6FF5A` → `#5BEA2E` → `#1FC83C` | `#0B7A1E` |
| Verrouillé, refus | `#FF4040` | `#FF6FA0` → `#FF3B4E` → `#E0142C` | `#8A0616` |
| Fermer, danger, Vente | `#FF3B4E` | `#FF6FA0` → `#FF3B4E` → `#E0142C` | `#8A0616` |
| Équipé, offres | `#2F9BFF` | `#8FE3FC` → `#3FA8FF` → `#1273EE` | `#06417F` |
| Index | `#2E8BFF` | `#8FE3FC` → `#3FA8FF` → `#1273EE` | `#06417F` |
| Action principale, Blade Shop, bulle x3 | `#FF6A2B` | `#FFC24D` → `#FF8A2B` → `#F5560F` | `#8F2E00` |
| Animals, meilleures offres | `#FFC21A` | `#FFF082` → `#FFCE32` → `#FFA000` | `#8F5200` |
| Déblocage, Lucky Slash, bulle x2 | `#8A3FFC` | `#E282FF` → `#A63CFF` → `#7414E6` | `#3F0675` |
| Shop | `#FF2E7A` | `#FF8CC6` → `#FF2E7A` → `#E30F45` | `#86062F` |
| Barre de Range | `#FF4D6D` | `#FF9FB6` → `#FF4D6D` → `#E0183F` | `#86062F` |
| Équiper, engrenage | `#B4BBC8` | `#EEF1F6` → `#B4BBC8` → `#8E98AA` | `#4A5261` |
| Bronze (3e des classements) | `#E08A4A` | `#FFC79A` → `#E08A4A` → `#B45C22` | `#5E2A08` |
| Neutre | `#4A4E60` | `#8B92A6` → `#5C6276` → `#434759` | `#23273A` |

Bambou de la jauge (`tools/ui/gauge_bamboo.py`) : rouge, orange et brique dans les tons ci-dessus ; segment citron `#F3FF8A` → `#C9F53F` → `#8FDE22` (lèvre `#3F7A0B`), vert `#9BF56A` → `#3FDD3A` → `#14B53A` (lèvre `#0B6A1E`), pointe `#FFF8C4` → `#FFDC4A` → `#FFB000` (lèvre `#8F5200`).

### Couleurs de rareté (utilisées partout : cartes, étiquettes, index, toasts)
| Rareté | Couleur | Fond de carte (dégradé haut → bas) |
|---|---|---|
| Commun | `#C9CED6` | `#E6E9EE` → `#9AA3AF` |
| Peu commun | `#4CE05A` | `#7CF07F` → `#25A83A` |
| Rare | `#2E9BFF` | `#64B8FF` → `#1F6FD1` |
| Épique | `#A24BFF` | `#C17DFF` → `#7024D6` |
| Légendaire | `#FFC21A` | `#FFDB5C` → `#E89A00` |
| Mythique | `#FF3B4E` | `#FF6B78` → `#C8142A` |
| Exotique | `#18E6C8` (reflet blanc qui défile sur le nom) | `#7DF7E4` → `#0A9C8F` |
| Éthéré | `#FFA3EA` → `#6CC6FF` de gauche à droite (même reflet blanc) ; `#B9C6FF` pour les lumières | `#FFB8EE` → `#5AA8F2` |
| Céleste | `#FFD54A` → `#4FC3FF` de gauche à droite (même reflet blanc) ; `#FFE27A` pour les lumières | `#FFE07A` → `#3FA0E8` |
| Secret | `#FFFFFF` → `#7C849C` de gauche à droite (même reflet blanc) ; `#B4BEDC` pour les lumières | `#4A4E60` → `#16181F` |
| Divin | `#FF5CC8` → `#FFD75A` de gauche à droite (même reflet blanc) ; `#FF7BD5` pour les lumières | `#FFA6E3` → `#D9409F` |
| Omega | `#A53BFF` → `#FF2E4D` de gauche à droite (même reflet blanc) ; `#E0358F` pour les lumières | `#A53BFF` → `#C2183A` |
| Cosmique | `#C9A8FF` → `#4F5BFF` de gauche à droite (même reflet blanc) ; `#5B2BFF` pour les lumières | `#8D6BFF` → `#2B0FA8` |
| Suprême | `#FFF4D2` → `#A50E34` de gauche à droite (même reflet blanc) ; `#FFE3A0` pour les lumières | `#FFE7A6` → `#6E0A22` |
| Météo (hors échelle : animaux des événements) | `#6FE3FF` → `#FF8A3C` de gauche à droite, de la glace à la braise (même reflet blanc) ; `#8FE3FF` pour les lumières | `#8FE9FF` → `#E2552B` |
| Mystère (hors échelle : animaux mystère) | `#35E6FF` → `#FF2E57` de gauche à droite, comme un écran décalé (même reflet blanc, plus sec) ; `#F2F4FF` pour les lumières | `#3B3A50` → `#0D0C14`, le noir de leur œuf |

Nom d'un animal écrit sur fond sombre (lignes de « Mes animaux » et de la Vente) : dégradé clair → couleur de la rareté, `Theme.RarityName` (Secret : blanc → `#7C849C` ; Cosmique : `#DCD0FF` → `#8D6BFF` ; Suprême : `#FFF6DC` → `#FF4A6E`, plus lisibles que leur couleur de base). S'il a une mutation, il prend la couleur de la mutation.

À partir d'Exotique, le nom de la rareté a un **reflet blanc qui défile** en boucle (`Theme.RarityShine`, `UIKit.shine`) : sur la fiche de capture, les étiquettes, les cartes de l'Index et de l'enclos. Turquoise choisi le 14 déc. : aucune autre rareté ni la mutation Rainbow n'utilise cette teinte. L'**Éthéré**, le **Céleste**, le **Secret**, le **Divin**, l'**Omega**, le **Cosmique** et le **Suprême** sont les raretés à **deux couleurs** (`Theme.RarityDuo`) : rose vers bleu clair comme une perle pour l'Éthéré (choisi par Chouaib le 14 déc.), or soleil vers bleu ciel pour le Céleste (choisi le 15 déc.), blanc vers gris de nuit pour le Secret, rose vif vers or pour le Divin (choisi par Chouaib le 15 déc.), violet vers rouge pour l'Omega (choisi par Chouaib le 15 déc.), lavande vers bleu nuit étoilée pour le Cosmique (16 déc.), or blanc vers noir rubis pour le Suprême, la plus haute (choisi par Alexandre le 16 déc. ; reflet presque sans pause).

### Mutations
| Mutation | Teinte modèle | Effet |
|---|---|---|
| Argent | `#D8DEE9` (texture désaturée + éclaircie) | Lumière froide qui tourne autour de lui, étoiles blanches |
| Or | `#FFD23F` | Lumière dorée qui tourne, étoiles dorées |
| Rubis | `#FF2E63` | Lumière rouge qui tourne, étoiles roses, éclats plus fréquents |
| Arc-en-ciel | Dégradé de 6 teintes qui **coule le long du corps** (1 tour/2 s) | Lumières qui changent de couleur, étoiles de toutes les couleurs |
| Diamant | Facettes bleu glacé et blanches qui coulent sur le corps argenté (`#CDEFFF`) | Lumière blanche et bleue, sept éclats taillés tournent autour de lui |

**Les mutations vivent** (14 déc. : « les plus luisantes, brillantes et vivantes »). Réglages `Config/MutationGlow`, joué par `UI/MutationShine` dans la base, dans les mains et à la sortie de l'œuf : des lumières tournent autour du corps et le font briller comme du métal poli, de petites étoiles sautent de lui, et un grand éclat s'ouvre de temps en temps. La force baisse pour les grands animaux, sinon leurs couleurs brûlent ; seuls les 8 plus proches sont éclairés. **Arc-en-ciel** : le dégradé est projeté sur toute la pièce et défile (`AnimalRig`), sous un calque par espèce qui garde les yeux, les bandes et le relief (`Assets/RainbowSkins/<Id>`, `rainbow_mask` de `animal_kit.py` puis `tools/stud/rainbow-skins.lua`). Dans ce calque, une ombre reste sous la moitié de l'opacité : en qualité graphique basse, Roblox rend plein tout ce qui la dépasse. Sans calque, l'espèce garde sa texture fixe. Essayés et écartés : voiles ForceField (délavent), `EditableImage` en jeu (réglage de sécurité, images d'un autre compte refusées).

Le nom affiché en révélation prend le **dégradé de la mutation** (Or : `#FFF1A8` → `#FFB300`, Rubis : `#FF9AAE` → `#E0103F`, Arc-en-ciel : 6 couleurs, Diamant : `#FFFFFF` → `#A8ECFF` → `#5CC8FF`), contour encre.

**L'Impératrice de diamant** (scène de la mutation Diamant) est un personnage à nous : couronne de cristaux, robe en pétales à facettes, longues tresses de glace, pupilles en losange. De l'idée de départ (le bankai blanc de Rukia), on ne garde que l'ambiance : silence, blanc, descente lente. Ni nom, ni silhouette, ni tenue. Modèle et images : `tools/diamond`.

## 3. Biomes : couleurs et éclairage

Le couloir est un seul monde continu. L'éclairage est piloté **côté client** : quand la caméra du joueur entre dans un biome, `Lighting` et `Atmosphere` sont interpolés (tween 1,5 s) vers le preset du biome.

| Biome | Sol (2 tons de bande) | Murs / falaises | Accents props | Ciel / ambiance |
|---|---|---|---|---|
| Hub | `#3EBA2E` / `#35AE26` | Terre `#89625A`, herbe `#3EA522` | Bois `#B39A62` (foncé `#76461C`), feuillage `#33981E`, fleurs `#A8359F` | Ciel bleu profond façon anime, midi |
| Prairie | `#6BEA4F` / `#5DD944` | `#8A5A3C` | Fleurs `#FF7BD5`, `#FFD23F` | Midi doux |
| Savane | `#F2C14E` / `#E6B03E` | Ocre `#C9783A` | Acacias `#5E9E3A` | Fin d'après-midi chaud |
| Jungle | `#3FBF4A` / `#33AA3E` | Roche moussue `#4E6B4A` | Lianes `#2E8B57`, fleurs `#FF3B4E` | Lumière filtrée, brume verte |
| Désert | `#F7D98B` / `#EBC976` | Grès `#D98C4A` | Cactus `#3FA34D` | Soleil dur, ciel pâle |
| Toundra | `#EAF4FF` / `#D6E8FA` | Glace `#9FD3F5` (foncée `#6FB4E6`, claire `#CDEBFF`) | Sapins `#2F6B4F`, aurore `#4CE05A` / `#2E9BFF` / `#A24BFF` | Froid, haze bleutée |
| Marais | `#5E7F4A` / `#527242` | Boue `#7A6450` (troncs `#5A4A3A`, foncée `#463A2E`) | Saules `#7FA05A` (foncé `#5F8246`, clair `#9DBF6E`), eau trouble `#3E7F6B` / `#2F6657`, roseaux `#8FA65A`, bois mort `#8A7A6A` / `#6A5C4E`, lanternes `#FFD23F` | Crépuscule, brume verdâtre |
| Récif | `#FFE9B8` / `#F2D79A` | Roche bleutée `#4A7FA8` (foncée `#3A678C`) | Coraux `#FF7BD5`, `#FF6A2B`, `#A24BFF`, algues `#2E8B57`, coquillages `#FFF8EC`, reflets `#7FE3FF` | Fond marin, voile bleu clair |
| Volcan | `#5A5058` / `#4A4048` | Basalte `#4A4450` (foncé `#2A2D3A`, clair `#6A6470`) | Lave `#FF6A2B` (chaude `#FFD23F`, sombre `#E0531A`), braises `#FF3B4E`, obsidienne `#3A2A5A` à reflets `#A24BFF`, bois calciné `#3A3030` | Fin de journée rougeoyante, cendres |
| Ruines antiques | `#8FB86A` / `#7FA85C` | Pierre dorée `#C9B48C` (foncée `#A8946E`, claire `#E0CFA8`) | Lierre `#3FA34D`, mousse `#6BEA4F`, jade `#2EC4A0` / `#7FF0D0`, or `#FFD23F`, argile `#C9783A` | Après-midi doré, air calme |
| Cimes célestes | `#EAF4FF` / `#DCE8FA` | Pierre du ciel `#A9B6DC` (foncée `#8090C0`, claire `#CDD6F0`) | Nuages `#FFFFFF`, herbe pâle `#8FE6A0`, or `#FFD23F`, rose `#FFB8D9`, cristal `#9FD3F5`, arc-en-ciel | Matin clair au-dessus des nuages |
| Royaume d'ombre | `#3A2D55` / `#33264D` | Pierre d'ombre `#4A3A6A` (foncée `#33264D`, claire `#6A5A8E`) | Violet `#A24BFF` / `#7A2FD6`, magenta `#FF4FD8`, cyan `#3FE8D0`, écorce `#2A2038` | Crépuscule violet, lueurs ; mystérieux, jamais macabre |
| Cosmos | `#C9CED6` / `#B8BEC8` | Bleu nuit `#2A2F6A` (foncé `#141A3A`) | Roche lunaire `#C9CED6`, étoiles `#FFD23F`, cyan `#7FE3FF`, planètes `#FF8A3C` / `#FF7BD5`, violet `#A24BFF` | Nuit étoilée, sol lunaire clair |
| Château | `#7FD45A` / `#70C44E` | Pierre grise `#8A93A6` (props `#A4ADBC`, foncée `#7C8698`, claire `#C6CDD8`) | Toits bleus `#2E6BD6`, bannières `#E03B3B`, or `#FFD23F`, bois `#B39A62` / `#76461C`, chênes `#4FB84A`, paille `#F2C14E` | Fin de matinée claire, conte de chevaliers |
| Japon féodal | `#9FD68A` / `#90C87C` | Ardoise `#6E7F8C` | Vermillon `#E0452B`, cerisiers `#FFB7D0` / `#FF8FB8`, toits `#3A5566`, bois sombre `#6A4630`, bambou `#7CC850`, pins `#2F7D4F`, papier `#FFF3D6`, or `#FFD23F` | Fin d'après-midi rosée, air calme |
| Repaire des pirates | Planches `#B98A56` / `#A87A48` | Roche sombre `#3E5668` (props `#4A5A6C`, foncée `#36434F`), herbe `#3F8F6A` | Bois `#8A5A34` / `#5A3722`, voiles noires `#2B2C3A`, os `#FFF3DC`, or `#FFD23F`, rouge `#C8323A`, lanternes `#FFA23C`, palmes `#3FA86A`, eau `#1F8A96` | Nuit bleue de pleine lune, bois chaud, lanternes orange ; à distinguer du Récif (clair) et du Cosmos (violet) |
| Royaume des bonbons | Glaçage `#FFB8DA` / `#FFA6CF` | Chocolat `#8A5238` (props `#7A4632`, foncé `#5A3022`), dessus en crème `#FFF0F6` | Rose `#FF7BC0`, menthe `#7FE8C8`, citron `#FFE066`, rouge `#F0405A`, bleu `#6AC8FF`, violet `#B98AFF`, caramel `#E0A050` | Plein jour sucré, voile rose pâle |
| Vallée des dinosaures | Terre cuite `#D9885A` / `#CC7C50` | Roche rouge sombre `#8A4A3A` (props `#A85A44`, foncée `#7E4034`, claire `#CC7C5A`), herbe `#9CC44A` | Os `#FFF0D2` / `#DCC59A`, fougères `#5FB04A` / `#9BD05A`, ambre `#FF9E2C`, eau `#5CC8D8` | Fin d'après-midi orangée et brumeuse |
| Ville néon | Asphalte bleuté `#626AA2` / `#565E94` | Béton bleu nuit `#434C88` (props `#3A4670`, foncé `#252E50`, clair `#5A689A`, façades lilas `#6E5FB0` et bleu canard `#2E6E8A`), bordure lumineuse `#2FE6F5`, plateau `#4A528C` | Tubes cyan `#2FF3FF`, magenta `#FF3FB4`, jaune `#FFE04A`, violet `#9A5BFF`, vert `#5BFF8A`, orange `#FF8A3C`, fenêtres `#FFE9A8` | Nuit violette, néons très vifs ; à distinguer du Cosmos (sol lunaire clair) et du Royaume d'ombre (violet, sans ville) |
| Enfer | Pierre cramoisie sombre `#6E3A3E` / `#5C2C34` | Roche sombre `#4E2230`, bordure de braise `#FF7A1E`, plateau `#45222C` (props : pierre `#8C2434`, foncée `#561424`, claire `#B84452`, fer `#3E3644`, pierre pâle de la tête géante `#D8A090`) | Flammes et lave `#FF7A1E` / `#FFD23F` / `#F0401E`, os `#FFF0D2`, potion `#9CFF4A`, diablotins `#E8384A` | Nuit rouge, grosse lune ; murs plus sombres que les props pour qu'ils ressortent ; à distinguer du Volcan : une citadelle, des chaînes, des cornes et des rochers flottants, la lave ne coule que de la tête de pierre, dans les bassins et les douves (pas de basalte ni d'obsidienne) ; tête de bête en pierre et diablotins rigolos, jamais de vrai crâne |
| Paradis | Marbre blanc `#FAF6F0` / `#EFE8F6` | Roche lavande `#B4AEDC`, bordure d'or `#FFCB3A`, plateau blanc nuage `#F6F2FF` (props : marbre `#FBF7F2`, ombre lavande `#DCD6EC`, roche `#8E88C4`) | Or `#FFCB3A` / `#FFE58A`, eau `#6CD4F4`, lumière `#FFF0B0`, rose des statues `#FFB6CC` | Le dernier biome, la récompense : tout en blanc et or, cascades, îles flottantes, palais au bout du couloir ; à distinguer des Cimes célestes (pas d'arc-en-ciel ni de pierre bleue) ; statues d'animaux ailés, aucun personnage ni symbole religieux. Exception pour les pets (16 déc.) : anges, chérubins et paladin sont permis comme créatures de légende, avec ailes et auréoles, mais ni croix, ni mains jointes, ni texte sacré |

Chaque couleur de prop a un ton foncé de la même teinte pour les dessous et les ombres dessinées (par exemple cactus `#3FA34D` / `#2F8A3D`, sapins `#2F6B4F` / `#24553E`, acacias `#5E9E3A` / `#4A8530`) : il est défini dans `tools/stud/<biome>_props.py`.

### Cartes de biome de l'Index (`Theme.BiomeCard`, 15 déc.)

Dégradé haut → bas, plus vif que le sol du biome : Prairie `#9BF56A` → `#2FA81E` · Savane `#FFE07A` → `#E08A1E` · Jungle `#5FD86A` → `#1B7A3A` · Désert `#FFEBA8` → `#E39A4A` · Toundra `#E9F8FF` → `#6FB4EE` · Marais `#B4CF6A` → `#5A7A2E` · Récif `#7DEBE6` → `#1F7FB8` · Volcan `#FF9A4A` → `#8E1E1E` · Ruines antiques `#E8DCA6` → `#8F7A42` · Cimes célestes `#D6F0FF` → `#7C9CE6` · Royaume d'ombre `#9A6BE0` → `#32205E` · Cosmos `#7C86F0` → `#1E1F66` · Château `#A9C4E8` → `#4A6296` · Japon féodal `#FFC9DE` → `#E0628E` · Repaire des pirates `#5FA8B8` → `#1E4658` · Royaume des bonbons `#FFC6E6` → `#F062A8` · Vallée des dinosaures `#F2A66A` → `#9E4A2A` · Ville néon `#8A6BFF` → `#E0309A` · Enfer `#FF6A4A` → `#7A1020` · Paradis `#FFF3C8` → `#F0B94A`.

### Presets `Lighting` (valeurs de départ)
Communs : `Technology = Future`, `GlobalShadows = true` et `ShadowSoftness = 0.25` (ombres portées douces), `EnvironmentDiffuseScale = 0.2`, `EnvironmentSpecularScale = 0.1`.

| Biome | ClockTime | Brightness | Ambient | OutdoorAmbient | ColorShift_Top | Atmosphere Density / Haze / Color | Bloom Int. / Size / Threshold | CC Saturation / Contrast / Tint |
|---|---|---|---|---|---|---|---|---|
| Hub | 12.7 (latitude 52) | 2.5 | `#8E8A86` | `#969492` | `#33230A` | 0.2 (offset 0.25) / 0.4 / `#BFDFFF` | 0.35 / 24 / 1.5 | 0.08 / 0.08 / `#FFFDF8` |
| Prairie | 12.6 (latitude 42) | 2.4 | `#778090` | `#9AA6B8` | `#33302B` | 0.25 / 1 / `#C8E4FF` | 0.6 / 24 / 1.6 | 0.28 / 0.08 / `#FFFFFF` |
| Savane | 12.6 (latitude 42) | 2.3 | `#8E7760` | `#B89A7A` | `#332B20` | 0.3 / 1.5 / `#FFD9A8` | 0.7 / 28 / 1.5 | 0.3 / 0.1 / `#FFF1DD` |
| Jungle | 12.6 (latitude 42) | 2.4 | `#5B7C64` | `#7FA58A` | `#2E332B` | 0.4 / 2 / `#BFE8C2` | 0.6 / 24 / 1.6 | 0.3 / 0.12 / `#F0FFF2` |
| Désert | 12.6 (latitude 42) | 1.7 | `#9F8B6B` | `#CDB48C` | `#333028` | 0.2 / 2.5 / `#FFE9C2` | 0.8 / 30 / 1.4 | 0.2 / 0.1 / `#FFF6E6` |
| Toundra | 12.6 (latitude 42) | 1.35 | `#8093AB` | `#AFC4E0` | `#2E3133` | 0.35 / 2 / `#DDEEFF` | 0.7 / 28 / 1.5 | 0.15 / 0.06 / `#F2F8FF` |
| Marais | 12.6 (latitude 42) | 2.4 | `#849584` | `#A8BCA4` | `#2D2E26` | 0.38 / 2.2 / `#B8CCA8` | 0.8 / 28 / 1.4 | 0.2 / 0.1 / `#EEF5E6` |
| Récif | 12.6 (latitude 42) | 2.3 | `#678DB1` | `#8AB8E0` | `#283033` | 0.42 / 2.4 / `#7FC8F0` | 0.8 / 28 / 1.4 | 0.25 / 0.08 / `#E0F4FF` |
| Volcan | 15.5 | 2.4 | `#6A4A44` | `#B08070` | `#FFB080` | 0.4 / 2.4 / `#C87858` | 1 / 30 / 1.3 | 0.25 / 0.14 / `#FFE6D6` |
| Ruines antiques | 12.6 (latitude 42) | 2.1 | `#8A8A71` | `#B0B090` | `#333026` | 0.3 / 1.6 / `#E0E0B8` | 0.7 / 26 / 1.5 | 0.25 / 0.08 / `#FFFBEA` |
| Cimes célestes | 12.6 (latitude 42) | 1 | `#8F99B8` | `#ACB6CE` | `#33302A` | 0.3 / 1.4 / `#D0E0FF` | 0.8 / 26 / 1.4 | 0.2 / 0.05 / `#F4F8FF` |
| Royaume d'ombre | 12.6 (latitude 42) | 2.6 | `#806FA9` | `#9A88C8` | `#282033` | 0.42 / 2.4 / `#8A70C0` | 1.1 / 30 / 1.2 | 0.25 / 0.12 / `#F0E6FF` |
| Cosmos | 22 | 2 | `#7078B0` | `#A0A8E0` | `#C0D0FF` | 0.3 / 1.2 / `#404890` | 1.1 / 30 / 1.2 | 0.2 / 0.1 / `#EEF0FF` |
| Château | 12.6 (latitude 42) | 2.2 | `#7C889A` | `#A0AEC4` | `#33312C` | 0.26 / 1.2 / `#CFE4FF` | 0.6 / 24 / 1.6 | 0.26 / 0.08 / `#FFFFFF` |
| Japon féodal | 12.6 (latitude 42) | 2.1 | `#9A7F8D` | `#C0A0B0` | `#735E61` | 0.32 / 1.6 / `#FFD6E0` | 0.8 / 28 / 1.4 | 0.25 / 0.08 / `#FFF2F4` |
| Repaire des pirates | 20 | 2.4 | `#A8A4B0` | `#DCD2D0` | `#FFD9A8` | 0.32 / 1.6 / `#2F6A80` | 1 / 30 / 1.2 | 0.14 / 0.06 / `#FFF8F0` |
| Royaume des bonbons | 12.6 (latitude 42) | 1.9 | `#968493` | `#B8A4B4` | `#332F31` | 0.26 / 1.2 / `#FFD9EC` | 0.6 / 24 / 1.6 | 0.2 / 0.06 / `#FFF8FC` |
| Vallée des dinosaures | 12.6 (latitude 42) | 2.3 | `#98806D` | `#BCA088` | `#332B20` | 0.34 / 2 / `#FFCFA0` | 0.7 / 26 / 1.5 | 0.2 / 0.08 / `#FFF6EA` |
| Ville néon | 20.5 | 2.6 | `#C4C0DC` | `#F0ECFF` | `#C8B8FF` | 0.32 / 2 / `#8A4AC0` | 1.2 / 34 / 0.95 | 0.08 / 0.03 / `#FFFAFF` |
| Enfer | 19.2 | 2.6 | `#C8B0AC` | `#F4E0D8` | `#FFB080` | 0.42 / 3.4 / `#FF1E2E` | 1.1 / 32 / 1 | 0.02 / 0.05 / `#FFF2EA` |
| Paradis | 12.6 (latitude 42) | 1.1 | `#9C96B2` | `#A9A4BC` | `#332D22` | 0.36 / 2.4 / `#FFE6C0` | 1.3 / 40 / 1.05 | 0.12 / 0.04 / `#FFFBF0` |

**Lumière du 12 déc. (validée par Chouaib, remplace la lumière plate sans ombres)** : la lumière est pilotée par le code, donc tout réglage fait à la main dans `Lighting` est écrasé au lancement. Règles :
- **Ombres douces sur ambiance claire** : le soleil dessine les ombres, l'ambiance neutre garde les murs à l'ombre lisibles. Baisser l'ambiance ne calme pas les verts, ça noircit seulement les falaises.
- **Aucune couleur de sol au maximum** : un vert pur (`#42FF2A`) sature sous n'importe quelle lumière et les plots disparaissent. Les verts du hub ont une valeur d'environ 73 %, la terre a été éclaircie.
- **Soleil** : vers midi (ClockTime 12,6, latitude 42) dans les couloirs de jour, les deux murs sont éclairés pareil. Les sols blancs (Toundra, Cimes célestes, Paradis) ont une Brightness de 1 à 1,35, sinon ils brûlent. Volcan, Cosmos, Pirates, Ville néon et Enfer gardent leur lumière rasante ou de nuit.
- **Contour du perso** : contour encre sans remplissage sur son propre perso (`Config/Choreo.PlayerOutline`).
- **Vérifier à deux qualités graphiques** : en qualité basse, Roblox coupe les ombres et le bloom, la scène doit rester belle.

Historique, hub (étude du 4 déc. sur les captures de référence) : on a mesuré à l'écran, zone par zone, les couleurs de la référence, puis les nôtres dans la même vue, et corrigé jusqu'à l'écart minimal. Ce qui en ressort : la référence n'a **pas d'ombres portées** et sa lumière est neutre, donc la couleur à l'écran ≈ la couleur de base de la pièce. On règle donc les couleurs de base, pas la lumière : ambiance grise neutre, soleil blanc, aucun voile, peu de bloom et de saturation. Cibles mesurées à l'écran : sol `#3DFF16` (vert pur, H 110–112, saturation > 90 %), terre `#674139` (damier `#603C34` / `#785147`), herbe des murs `#48EC0F`, bois de l'étal `#836F3D` à `#AD965E`, ciel `#0D73E6`. Obtenu avec le ciel actuel : sol `#32F513`, terre `#6A413A`, herbe `#3AE40A`, bois `#AF9856`. Le ciel compte aussi dans la lumière ambiante : en changer oblige à remesurer. Toute nouvelle couleur de décor se vérifie de la même façon (capture, mesure, comparaison). Les autres biomes gardent leurs valeurs de départ jusqu'à la reprise du couloir.

Ciel commun : « Sunny Day » de blaster7532 (Creator Store 11025915253, gratuit, sans script), bleu profond à petits nuages blancs dessinés et espacés, comme la référence (le ciel « Anime Sky » essayé avant avait de trop gros bancs de nuages), qui tourne lentement pour faire défiler les nuages (`Config/Biomes.Common.Sky`). Aucun nuage modélisé en blocs.

Toujours ajouter `SunRaysEffect` (Intensity 0.08, Spread 0.7) et `DepthOfFieldEffect` **désactivé** en jeu (activé seulement pendant les menus pour flouter le fond : FarIntensity 0.6, FocusDistance 5).

### Éclairages d'événements météo (changent tout le monde pendant 5 min)
- **Tempête de neige** et **Pluie de météores** (en jeu) : ciel, lumière, sol du lobby, décor et particules dans `Config/WeatherDecor`. Le couloir garde ses biomes, sous le ciel de l'événement.
- Idées pour plus tard :
- **Pluie d'or** : ClockTime 17.8, ColorShift_Top `#FF9A3C`, Atmosphere Color `#FF8A4C`, CC Tint `#FFE2C2`, particules dorées qui tombent.
- **Pleine lune** : ClockTime 0, Brightness 1.6, OutdoorAmbient `#6E7BB8`, grosse lune, lucioles.
- **Tempête** : nuages gris, CC Saturation −0.1, éclairs (flash 0,1 s + son) toutes les 8 à 15 s.

## 4. Animaux (règles de modélisation)

- **Voxel**, unité = 0,25 stud. Gabarits : petit (poussin, lapin) 8–10 voxels de haut, moyen (renard, mouton) 12–16, grand (ours, éléphant) 20–26, géant (légendaires) 28–36.
- **On garde le style en blocs des premières zones** (décision de Chouaib du 15 déc. 2026, après un essai plus rond sur les deux premiers animaux du Cosmos) : gros blocs à tenons aux coins peu coupés (chanfrein de 12 à 22 % du plus petit côté), membres carrés et trapus, yeux rectangulaires à reflet carré (`eyes`), bouche en trait, joues carrées. Les bons exemples : le Poulpe, l'Axolotl, la Baleine des nuages. Le Petit extraterrestre et le Chien astronaute gardent leurs formes plus rondes tant que Chouaib ne demande pas de les refaire.
- **Proportions chibi** : tête = 35 à 45 % de la hauteur totale, pattes courtes, regard vers l'avant.
- **Yeux** : 2×2 voxels noirs `#0B0E1A` + 1 voxel blanc de reflet en haut à gauche de chaque œil. Toujours visibles de face et de 3/4. Exception (14 déc. 2026) : le Requin-marteau et le Léviathan de corail du Récif sont **féroces, pas mignons** : fentes lumineuses sous une arcade en colère, dents, cicatrices, ni joues ni sourire.
- **4 couleurs principales max** par animal + yeux. Une couleur d'accent saturée pour la reconnaissance (crête rouge, ventre blanc, rayures).
- **Silhouette avant tout** : un animal doit être reconnaissable en ombre chinoise noire (c'est ce qu'on voit dans l'Index). Oreilles, cornes, queues : exagérées.
- Plus l'animal est rare, plus il a d'**éléments distinctifs** : Commun = animal simple ; Rare = accessoire ou motif (bandana, rayures dorées) ; Épique+ = élément fantastique (cristaux, ailes, aura) et légère émission.
- **Pièces rigides** pour le rig : `Root`, `Body`, `Head`, `LegFL`, `LegFR`, `LegBL`, `LegBR`, `Tail` (option), `WingL`/`WingR` (option). Pivots aux articulations.
- **Pipeline** : construction voxel dans Blender via Ropilot (script Python qui place les cubes, fusionne, supprime les faces internes), **une seule texture-palette 32×32 partagée par tous les animaux** (UV de chaque face sur une case de couleur), export par pièce, import Roblox en `MeshPart`. Budget : **< 1 500 triangles** par animal.
- Mutations : variantes de la texture-palette (Argent, Or, Rubis) générées par recoloration de la palette, pas de nouveau modèle.
- **Tailles** à l'écran (les multiplicateurs d'argent restent ceux du tableau) : Normal ×1 · BIG ×1,25 · LARGE ×1,5 · HUGE ×1,8 · MASSIVE ×3 · GIGANTIC ×5 · COLOSSAL ×8 (agrandies à partir de MASSIVE, demande de Chouaib du 14 déc. 2026 : un géant peut couvrir la moitié du lobby).
- Animations (Ropilot/Blender, rigides donc rebonds et rotations) : `Idle` (respiration, 2 s), `Walk` (dandinement, 0,6 s), `Hit` (recul, 0,2 s), `Roar` (0,6 s), `Spawn` (pop 0,3 s, squash & stretch).

## 4 bis. Lames (inspirées d'archétypes, jamais copiées)

Les lames s'inspirent des **grands archétypes** du manga et de la pop culture : le katana de feu, l'épée plus grande que son porteur, la faux de faucheur, la lame d'énergie, la double lame… On reprend **l'idée et l'émotion**, jamais une arme précise.

**Interdit** (risque de retrait du jeu par Roblox pour atteinte à la propriété intellectuelle) :
- le nom d'une arme, d'un personnage, d'une technique ou d'une franchise existante, même déformé ;
- une silhouette, une garde, une poignée, des motifs ou une combinaison de couleurs qui feraient reconnaître une arme précise d'une œuvre existante ;
- un son ou une phrase emblématique d'une œuvre.

**Test avant validation** : montrer la lame à quelqu'un sans le nom. S'il répond « c'est l'épée de [personnage] », on la redessine.

**Règles de design** :
- Lames en **low-poly lisse** (choix de Chouaib du 7 déc., après le test du Croc de Braise en lisse et en voxel : `refs/_analyse/test-lame-croc-de-braise.jpg`), comme les armes du jeu de référence (s09) : volumes en biseau, lame courbe ou facettée, quelques pièces par couleur, **texture peinte** sur la lame et la poignée (dégradé, motif de l'élément, tressage) ; pas de voxels. Moins de 1 000 triangles (exception : les **Ailes du Paradis**, la dernière lame, 4 806 triangles pour ses ailes plume par plume). Construites par script dans Blender (`tools/blades/`), importées en `MeshPart` dans `ReplicatedStorage/Assets/Blades/<Id>` : pivot sur la prise de la main droite, lame le long de +Y, tranchant vers −Z. Les épées géantes et les faux suivent le gabarit de leur catégorie (`Config/TrainingWeapons` : prise à deux mains, tête de la faux vers −Z). Les parties lumineuses forment la pièce `Glow`, passée en `Neon` après l'import. Doubles lames : si la lame de la main gauche diffère, elle a son propre modèle `<Id>_Left` (Jumelles Givre-Braise : feu à droite, glace à gauche) ; l'aperçu du Blade Shop montre alors les deux croisées.
- Couleurs **franches et claires** : une lame doit rester lisible dans l'aperçu du Blade Shop (ViewportFrame, plus sombre que le monde). Pas de grande surface presque noire sans liseré ni reflet.
- La silhouette doit être **lisible en icône de 64 px** : formes exagérées, garde marquée, lame qui dit tout de suite son élément.
- Taille croissante avec la progression : le couteau de poche fait 1,5 stud, les lames finales 6 à 8 studs (le Couperet du Titan est plus grand que le joueur).
- Plus la lame est rare, plus elle **vit** : Commun = métal nu ; Rare = élément visible (braises, gouttes) ; Épique+ = aura permanente, parties émissives (`Material = Neon` sur de petites zones) ; Mythique+ = particules qui orbitent.
- Couleur signature par lame (tableau dans `07` §3 bis), reprise dans ses VFX et dans le fond de sa carte au Blade Shop.
- Rendu en main : attachée à la main droite (Motor6D `Grip`), sauf `Dual` (une dans chaque main) et `Heavy` (portée sur l'épaule en idle).
- **Port et marche selon l'arme** (demande de Chouaib du 11 déc.) : chaque catégorie a son repos et sa course (`tools/anim/carry.py`, `Config/Choreo.Carry`), et la taille choisit la variante (à la main ou sur l'épaule). Validés : **épée géante**, sur l'épaule droite, lame à plat vers l'arrière à 40°, bras gauche libre, foulées appuyées ; **katana**, porté devant lui (Chouaib : « en avant, pas rangé ») : bras droit détendu qui pend, coude un peu plié vers l'arrière, main basse sur le côté de la cuisse, poignet droit, lame vers l'avant relevée de 30°, tranchant en bas ; le manche passe à l'extérieur de la jambe et ne traverse jamais le corps (vérifié pièce par pièce sur toute la boucle) ; refusés : main devant la hanche (pommeau dans la cuisse), bras levé coude écarté (pas naturel) ; en course, la pointe mène, relevée de 20° ; plus la lame est courte, plus elle est tenue droite (`Short`). À faire, une catégorie à la fois : couteau (prise inversée), doubles lames (course de ninja), machette (tenue basse ; Tranche-Volcan sur l'épaule), hache (petites au bout du bras, grandes sur l'épaule), faux (manche en travers des épaules). Validée aussi : **hache**, deux variantes selon la taille (`Big`, seuil 2,8 studs de la main au haut de la tête) : petites (Hachette, Nord) tenues comme le katana, bras détendu, tête haute devant lui, manche relevé de 30° ; grandes (Colosse, Éclipse) en port du bûcheron, manche sur l'épaule droite, tête à plat derrière, bras gauche libre. Écartée : la petite hache pendue tête en bas (le bout du manche rentrait dans le bras). Validé aussi : **couteau**, en prise inversée comme à l'entraînement (`Reverse`, la lame sort du poing côté petit doigt) : bras détendu, poing sur le côté de la cuisse, lame vers l'arrière, 15° vers le bas, le long de la jambe ; en course, le coude un peu plus plié. Écartée : la lame couchée le long de l'avant-bras levé (elle rentrait dans le haut du bras). Validée aussi : **machette**, sur l'épaule pour toutes (choix de Chouaib entre la main basse et l'épaule) : main devant l'épaule droite, lame à plat posée sur l'épaule, qui monte vers l'arrière à 40°, bras gauche libre. Validée aussi : **faux**, la faucheuse : debout à côté de lui comme un bâton, tenue d'une main à la poitrine, talon près du sol, lame au-dessus de la tête tournée vers l'avant (silhouette de la garde d'entraînement) ; en course, le manche penche de 35° et la lame mène (Chouaib l'a gardée telle quelle plutôt que sur l'épaule). Validées aussi : **doubles lames** : au repos, le katana des deux côtés (bras détendus, mains basses au côté des cuisses, lames devant lui relevées de 25° et tournées de 30° vers l'extérieur) ; en course, la course du ninja, buste penché, les deux bras tendus en arrière, lames derrière lui presque à l'horizontale, tranchant en haut.

## 4 ter. Kitsu et les coffres (16 déc.)

- **Kitsu**, gardien des quêtes du jour : renard ronin au kit stud, bandeau violet dans l'UI. Chapeau de paille conique à rayures rouges, veste bleu nuit à liseré or, ceinture rouge, rouleau de quêtes dans le dos, queue orange à bout blanc. Il a des articulations (tête, bras, jambes, queue en deux pièces, oreilles) : il respire, suit le joueur des yeux, salue, hoche la tête en parlant, saute de joie (`Config/QuestGiver`). Son panneau d'affichage est derrière lui.
- **Père Noël** (event de Noël, doc 13 §5, `tools/stud/santa.py`) : à la place de Kitsu pendant la saison. Un pilote de traîneau dessiné par nous : lunettes dorées sur le bonnet, moufles vertes, ceinture à étoile, liste des quêtes à la ceinture, hotte rapiécée dans le dos, cloche dans la main droite. Mêmes noms de pièces que Kitsu, donc mêmes gestes : `TailA` et `TailB` sont la pointe du bonnet, `EarL` et `EarR` les deux moitiés de la moustache ; il sonne sa cloche quand il salue. Modèle : `ServerStorage/Assets/Props/Santa`, attribut `Height` comme Kitsu.
- **Coffres** : cinq modèles de la même famille, de plus en plus riches. Bois cerclé de fer, argent et bleu, or et rouge, dragon (cornes, crocs, regard qui luit), et le coffre gratuit doré à gemme rose. Couvercle articulé (`Lid`).
- **Icônes « aimer » et « inviter »** : dessinées **à plat, en 2D** (choix de Chouaib), aplats, une ombre franche, contour encre ; même dessin pour l'œuf (`tools/ui/chest_steps.py`).

## 5. Environnement

- **Couloir-canyon** : largeur 70 studs, zones de 104 studs (3 portes par côté), en contrebas du hub (son sol est 15 studs plus bas). De chaque côté, une falaise verticale de 25 studs (celle des portes), puis 4 terrasses d'herbe qui montent jusqu'au plateau, à 45 studs. Rebord d'herbe qui déborde en haut de chaque marche.
- Sur les murs, les **portes des animaux** : 3 par côté, face à face, espacées de 28 studs, à 24 studs au moins des frontières de biome. **Une forme par biome, jamais un rectangle** (23 déc., demande de Chouaib) : on doit reconnaître le biome à ses portes. Terrier d'herbe (Prairie), dalles de grès et défenses (Savane), racines et lianes (Jungle), fer à cheval à bulbes dorés (Désert), igloo (Toundra), cabane de travers (Marais), coquillage (Récif), faille de lave (Volcan), fronton à colonnes (Ruines), arc-en-ciel sur nuages (Cimes), ogive à griffes (Royaume d'ombre), sas rond (Cosmos), porte fortifiée (Château), porte de lune sous un portique rouge (Japon), tonneau aux sabres croisés (Pirates), donut (Bonbons), gueule de crâne (Dinosaures), hexagone de néon (Ville néon), gueule de démon (Enfer), arc ailé (Paradis). Construites en code (`Builders/WorldBuilder/LaneDoors`), couleurs dans `Config/Doors`, au plus 17 studs de large et 22 de haut.
- **Transition entre biomes** sur 24 studs : bandes de sol qui se mélangent. **Plus d'arches ni de pancartes** (23 déc. 2026, demande de Chouaib) : rien ne barre la vue du couloir ; le nom du biome est sur le bandeau du lancer (`Config/World.Lane.Arches = false`). *Avant, et si on les remet :* **arche-portail** au-dessus du couloir avec une pancarte du nom du biome (lisible depuis la base, en Fredoka One). Chaque arche est un modèle au **thème du biome dans lequel on entre** (`tools/stud/arch_props.py`) : chaume et rondins pour la Savane, roche moussue et lianes pour la Jungle, tours de grès pour le Désert, glace et stalactites pour la Toundra, troncs morts et lanternes pour le Marais, roche à coraux pour le Récif, basalte et lave pour le Volcan, colonnes et fronton pour les Ruines antiques, nuages et arc-en-ciel pour les Cimes célestes, runes et pointes violettes pour le Royaume d'ombre, pylônes et planète pour le Cosmos, porte fortifiée à deux tours et herse pour le Château, grand portique vermillon à lanternes pour le Japon féodal, mâts à vigies et voile noire à crâne pour le Repaire des pirates, sucres d'orge et poutre de chocolat nappée pour le Royaume des bonbons, roche rouge, côtes et crâne à trois cornes pour la Vallée des dinosaures, gratte-ciel allumés, tubes néon et patte d'animal pour la Ville néon, piliers de brique à visages, herse et tête de diablotin à cornes pour l'Enfer, colonnes de marbre à guirlandes d'or et soleil ailé à auréole et patte d'animal pour le Paradis. Sans modèle dans la place, le code construit une arche en blocs de bois.
- 5 à 8 **props** par biome, répétés et variés (rotation, échelle ±15 %) : Prairie = arbres ronds, arbres en fleurs, buissons, massifs de fleurs, barrières, rochers, et un **moulin à vent** comme repère au bord du plateau (ailes qui tournent) ; Savane = acacias, termitières, herbes hautes, rochers de grès, arbustes épineux, ossements, et un **baobab géant** avec son point d'eau au bord du plateau ; Jungle = arbres géants à lianes, palmiers, fleurs géantes, champignons, fougères, roches moussues, et une **cascade** qui descend du plateau au sol, avec de l'écume qui tombe en boucle ; Désert = cactus, palmiers dattiers, dunes, cheminées de grès, crâne à cornes, et une **arche de grès** avec son oasis ; Toundra = sapins enneigés, stalagmites de glace, igloo, rochers enneigés, bonhomme de neige, et un **pic de glace** avec son lac gelé sous une aurore ; Marais = saules pleureurs, roseaux, mares à nénuphars, pontons, souches moussues, arbres morts, et un **arbre mort géant** aux lanternes ; Récif = coraux branchus, cerveaux et tubes, algues, coquillage géant, rochers en arche, et une **épave de voilier** ; Volcan = rochers fissurés, flaques de lave, obsidienne, arbres calcinés, cheminées, orgues de basalte, et un **volcan** à coulées ; Ruines antiques = colonnes brisées, portiques, tête de pierre, jarres, murs gravés, arbres sur blocs, et un **temple à gradins** ; Cimes célestes = nuages, aiguilles de pierre, mâts à fanions, cristaux, arbres roses, autels, et une **île flottante** à arc-en-ciel ; Royaume d'ombre = arbres noirs, cristaux violets, pierres à runes, lanternes, champignons lumineux, ronces, et un **grand portail** ; Cosmos = rochers lunaires, quelques planètes sur tige (annelée orange, de glace, violette à lune), étoiles, comètes, plantes d'ailleurs, balises, et une **fusée** ; Château = chênes, tourelles de guet, mâts à bannière, catapultes, puits, cibles de tir, râteliers d'armes, et un **château** à toits bleus ; Japon féodal = cerisiers en fleurs, pins taillés en nuages, bambous, lanternes de pierre, jardins secs, ponts rouges, et une **pagode** à cinq étages ; Repaire des pirates = palmiers penchés, cabanes sur pilotis, canons, tonneaux et caisses, coffres d'or, pavillons noirs, ancres, longues-vues, et un **galion** à voiles noires ; Royaume des bonbons = arbres en barbe à papa, maisons en pain d'épices, sucettes, sucres d'orge, boules de gomme, cupcakes, donuts, et un **château-gâteau** ; Vallée des dinosaures = arbres à écailles, fougères géantes, geysers, nids, squelettes, ambre, empreintes, et un **crâne géant** ; Ville néon = trois immeubles (cyan, magenta, jaune ; un seul accent chacun, fenêtres en bandeaux) sur le plateau seulement, props bas sur les marches et tournés vers le couloir : échoppes de nouilles, arbres-hologrammes, lampadaires, distributeurs, bornes d'arcade, panneaux fléchés, voitures volantes, et une **grande tour** à écran géant ; Enfer = braseros, bassins de lave, chaudrons, diablotins sur socle, tridents, grilles à pointes, cages à flamme, puis piliers à chaîne, défenses géantes, tours à cornes et flèches sur le plateau, des **rochers flottants** à chaînes dans le ciel, et deux repères face à face : la **forteresse** au visage de diablotin, dont la porte rayonne, et la **tête de bête en pierre** dont la lave coule dans un bassin (`Landmarks` et `Sky` dans `Config/World`) ; Paradis = bancs de nuages, lanternes à étoile, colonnes à guirlande, lapins ailés, harpes, bannières à étoile, fontaines, cloches, puis arbres de perles, gardiens ailés, murs d'eau, kiosques et clochers sur le plateau, une **grande porte d'or**, des **îles flottantes** à cascades dans le ciel, et au bout du couloir le **palais céleste** qui remplace le mur du fond : grand escalier, cascades en gradins, porte de lumière, ailes géantes et auréole (`Sky` et `Finale` dans `Config/World`). Le décor est construit pour les 20 biomes (`Config/World.Lane.DecorZones`), même ceux qui ne sont pas encore jouables.
- **Hub** (disposition validée le 4 déc. sur captures de référence) : une **cuvette** rectangulaire (240 × 135 studs) entourée de falaises de terre coiffées d'herbe, qui débordent en dents irrégulières, souvent terminées par une pointe plus étroite et décalée, d'où pendent quelques lianes en blocs ; elle s'ouvre sur le canyon, et le mur avant descend vers l'entrée en marches (pas de coupe droite), dont l'herbe est un damier de carreaux à fleur ; le couloir sera refait pour prolonger ces marches. Dents et lianes s'arrêtent au-dessus des stands et des panneaux ; aucune pièce n'en chevauche une autre et rien ne laisse de trou aux angles. **6 plots clôturés en rangée**, face au canyon (derrière eux, rien que de l'herbe), tous identiques : clôture en bois brun (pas de couleur par joueur), un simple portillon sans portique, un panneau en bois (mannequin) un peu tourné vers le portillon, et, à droite du portillon, son **coin d'entraînement** : un cercle blanc en pointillés au sol, un **rail façon rail de placard** (une bande de métal `#9DA3B4` encastrée à fleur du sol, fente sombre `#2B2D36` pile au milieu, ni traverses ni butée) et le **mannequin d'entraînement** sur un socle carré qui change avec le mannequin (couleurs dans `Config/Dummies.Plinths`) et glisse sur le rail. Le sol d'un plot est celui du lobby : ni dalles, ni socles, ni liseré ; les animaux se promènent librement sur l'herbe. **Nature sur les hauteurs, tout autour** (demande du 12 déc. ; avant, aucun arbre là-haut) : buissons, fleurs et rochers au bord des falaises, arbres ronds et arbres en fleurs derrière, puis des collines en marches et de grands arbres au fond, assez hauts pour se voir depuis la pelouse (`Config/World.Hub.Heights`, modèles de la Prairie, aucune collision). Une seule **bande de lancement** orange `#FF6A2B`, commune à tous, barre l'entrée du canyon et le surplombe. Les mannequins sont en voxel comme le reste, un peu plus grands que le personnage (6 studs), cernés comme dans le jeu de référence d'un fin contour encre `#0B0E1A` qui fait aussi le tour du socle (`Highlight` sans remplissage, `Dummies.Outline`), avec une silhouette lisible de loin (paille ronde, bois en croix, bambou fin, golem massif…). Adossés au mur avant, de part et d'autre de l'entrée du canyon : Blade Shop (une seule toile en pente à larges bandes orange et blanc, sans enseigne : son nom flotte au-dessus en Fredoka One, lettres orange et contour encre) à droite avec le coffre gratuit à côté, stand de vente (auvent rouge et blanc, sans enseigne lui non plus : « Sell » flotte au-dessus, même police, même contour et même hauteur que « Blade Shop », en rouge ; `World.Hub.StandLabel`) à gauche, **plus petit** (70 %, `SellStandScale`, 12 déc.), tenu par le **perso de base de Roblox** (rig R6 à la taille d'un joueur, tête et bras jaunes, haut bleu, jambes vertes : `Config/World.Hub.Seller`), animé au repos et éclairé par une petite lampe sous l'auvent. Sur le mur de droite : 3 grands panneaux de classement (refaits le 16 déc.) sur une estrade de pierre commune, séparés par des poteaux de bois à bagues d'or et lanterne comme au tableau d'événements d'en face ; cadre d'or épais, bandeau et pieds à la couleur du panneau (vert, rouge, violet), et au-dessus un **emblème en briques** cerné d'encre qui dit de loin ce qu'il classe : liasse de billets, cible, œuf couronné (`BoardEmblems`). Sur le mur de gauche : le panneau d'événement.

**Les 5 bases** (`Config/PlotBases` pour les couleurs, `Builders/WorldBuilder/PlotBases` pour les modèles) : on doit reconnaître le niveau de loin, à la silhouette et à la couleur, sans lire le panneau. Enclos : clôture de bois clair ; Ranch : croisillons, lanternes, bottes de paille ; Manoir : remparts de pierre, tours à toit bleu, bannières ; Palais : marbre et or, dômes, tapis rouge ; Sanctuaire céleste : pierre bleu nuit et or, étoiles à huit branches, cristaux qui flottent. L'entrée reste ouverte vers le ciel : des poteaux, tours ou colonnes de chaque côté, **jamais d'arche ni de portique** au-dessus du passage (14 déc.). Ces poteaux avancent d'au plus 2 studs devant la clôture (`World.Hub.BaseReach`) : les deux panneaux d'amélioration sont plantés devant eux, jamais dedans (16 déc.). Le sol reste dégagé : les animaux s'y promènent. Même façade à tous les niveaux ; chaque niveau est plus long vers l'arrière (doc 05 §8).

## 6. Règles anti-« AI slop » (à respecter à chaque tâche)

1. **Aucun personnage ni animal en Parts primitives** (boules, cylindres) : seulement des voxels propres, construits selon §4.
2. **Pas de couleur hors palette.** Si une nouvelle couleur est nécessaire, l'ajouter d'abord dans ce document.
3. **Pas d'UI par défaut de Roblox** : jamais de `TextButton` gris, de police `SourceSans` ou de coins carrés. Toujours les composants de `04-ui-spec.md`.
4. **Chaque action a un retour** : son + mouvement (tween) + particule ou texte. Un clic sans retour est un bug.
5. **Rien de statique** : un vent léger passe sur le lobby (`Config/World.Wind`) : une brise constante et, à peu près toutes les 12 s, une rafale ; les toiles des stands ondulent, les touffes d'herbe et les arbres penchent, quelques feuilles vertes ou roses s'envolent. Au sol, les flèches de la ligne de départ avancent vers le canyon ; les cadres blancs des boutiques et le cercle d'entraînement en pointillés respirent lentement, et le cercle tourne (`Config/World.GroundMarks`). Les animaux respirent, les panneaux de prix rebondissent quand ils deviennent abordables, les icônes du HUD ont un léger flottement.
6. **Cohérence d'échelle** : le joueur fait 5 studs ; un poussin 1,5 ; un ours 4 ; la bande de lancement 70×8 ; un plot 38×38.
7. **Lisibilité > détail** : si un prop gêne la vue d'un animal pendant le mode concentration (vue d'en haut en 1re personne) ou la caméra qui suit la lame, on l'enlève.
8. **Avant de valider un écran ou une scène** : prendre une capture (`ropilot_studio_screenshot`), la comparer à ce document et aux captures de `refs/_analyse`, lister les écarts, corriger.
