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
| Poids d'apparition (1 sur N) | 2,5 | 4,1 | 6,1 | 10,2 | 18,3 | 35,6 | 81,4 | 600 |
| Multiplicateur de revenu | 1 | 1,5 | 2,2 | 3,3 | 5 | 7,5 | 11 | 17 |

Les poids sont normalisés par le code : leur somme vaut 1,003 et non 1. La cote affichée d'une espèce utilise donc sa probabilité réelle.

**Portes : la rareté selon la position dans la zone** (`02` §4.3, demande de Chouaib du 16 déc. ; `Rolls.DoorPairs`) : tous les animaux du biome passent par toutes les portes, sauf les deux derniers à la première paire et les deux premiers à la dernière.

| Paire de portes | Avancement dans la zone | Rangs qui y traversent | Chances de capture, du plus commun au plus rare |
|---|---|---|---|
| 1ʳᵉ | < 0,33 | 0 à 5 | 40 / 25 / 17 / 10 / 5,5 / 2,8 % |
| 2ᵉ | 0,33 à 0,66 | 0 à 7 | 40 / 24 / 16 / 10 / 5,5 / 2,8 / 1,2 / 0,17 % |
| 3ᵉ | > 0,66 | 2 à 7 | 46 / 27 / 15 / 8 / 3,4 / 0,46 % |

On prend un animal de la paire où l'on arrive. **Le dernier de chaque biome est à part** : 1 prise sur 600 à la 2ᵉ paire, 1 sur 220 à la 3ᵉ (1 sur 110 avant le 16 déc.), pour que l'attraper soit un événement. Partout, plus un animal est rare, moins il sort (vérifié par `RollTest`).

**Animaux du mode Sniper** : ce sont ceux qui traversent le couloir. Ils sortent de chaque paire de portes avec ces poids (`Shared/LaneTraffic`) : un animal rare passe rarement. **Mode Lancer** : un seul tirage, avec les mêmes poids.

## 2. Zones

| # | Biome | Range requise | Revenu de base (rang 0) |
|---|---|---|---|
| 1 | Prairie | 0 | 1 $/s |
| 2 | Savane | 50 | 30 $/s |
| 3 | Jungle | 400 | 900 $/s |
| 4 | Désert | 2,5K | 27K $/s |
| 5 | Toundra | 14K | 810K $/s |
| 6 | Marais | 65K | 24M $/s |
| 7 | Récif | 400K | 730M $/s |
| 8 | Volcan | 2,5M | 22B $/s |
| 9 | Ruines antiques | 10M | 650B $/s |
| 10 | Cimes célestes | 40M | 20T $/s |
| 11 | Royaume d'ombre | 200M | 590T $/s |
| 12 | Cosmos | 750M | 18Qa $/s |
| 13 | Château | 3B | 540Qa $/s |
| 14 | Japon féodal | 15B | 16Qi $/s |
| 15 | Repaire des pirates | 75B | 480Qi $/s |
| 16 | Royaume des bonbons | 300B | 14Sx $/s |
| 17 | Vallée des dinosaures | 2T | 430Sx $/s |
| 18 | Ville néon | 10T | 13Sp $/s |
| 19 | Enfer | 50T | 390Sp $/s |
| 20 | Paradis | 250T | 12Oc $/s |

**Seuils de Range** (décision du 12 déc.) : calés sur ceux de Snipe For Animals, par position dans la progression (leur Savane = notre zone 2 … leur dernier biome, 2T = notre zone 17 ; leur Forêt à 25 n'a pas d'équivalent chez nous). Zones 18 à 20 : on continue en ×5. Sources et limites : `09` §4. **Zones 2 à 6 abaissées le 23 déc. 2026** (demande de Chouaib : un début plus rapide ; §12), puis zones 3 à 6 un peu remontées le même jour, avec le couloir raccourci.

Règle : le revenu est multiplié par 30 d'une zone à l'autre (Snipe et Throw Food font environ ×40 pour un même rang). **Les 20 zones sont ouvertes au lancer** (demande de Chouaib du 14 déc. 2026 ; `Open` dans `Config/Zones`). Les zones 6 à 20 n'ont pas encore d'animaux : on y trouve ceux de la Toundra, avec leurs revenus (`Animals.Guests`), jusqu'à ce que chacune ait les siens.

## 3. Animaux

Le revenu se calcule (revenu de base de la zone × multiplicateur du rang) : on garde la valeur exacte, pas l'arrondi. Exemple : le Toucan rapporte 1 350 $/s, et non « 1,4K ».

### Prairie
| Rang | Animal | Rareté | 1 sur | Revenu | Signe distinctif (modèle) |
|---|---|---|---|---|---|
| 0 | Poussin | Commun | 2,5 | 1 | Boule jaune, crête orange |
| 1 | Lapin | Peu commun | 4,1 | 1,5 | Grandes oreilles, queue pompon |
| 2 | Grenouille | Peu commun | 6,1 | 2,2 | Yeux en haut de tête, ventre clair |
| 3 | Mouton | Rare | 10 | 3,3 | Laine en gros voxels blancs, tête noire |
| 4 | Cochon | Rare | 18 | 5 | Groin carré, queue en tire-bouchon |
| 5 | Renard | Épique | 36 | 7,5 | Queue énorme à bout blanc |
| 6 | Poney | Épique | 81 | 11 | Crinière arc-en-ciel courte |
| 7 | Cerf des clairières | Légendaire | 600 | 17 | Bois avec petites fleurs lumineuses |

### Savane
| Rang | Animal | Rareté | 1 sur | Revenu | Signe distinctif |
|---|---|---|---|---|---|
| 0 | Suricate | Peu commun | 2,5 | 30 | Debout, très fin |
| 1 | Phacochère | Peu commun | 4,1 | 45 | Défenses blanches |
| 2 | Zèbre | Rare | 6,1 | 66 | Rayures franches |
| 3 | Autruche | Rare | 10 | 99 | Long cou, plumes noires |
| 4 | Girafe | Épique | 18 | 150 | Très grande, taches |
| 5 | Rhinocéros | Épique | 36 | 225 | Corne massive |
| 6 | Éléphant | Légendaire | 81 | 330 | Oreilles larges, défenses dorées |
| 7 | Lion solaire | Légendaire | 600 | 510 | Crinière orange avec halo |

### Jungle
| Rang | Animal | Rareté | 1 sur | Revenu | Signe distinctif |
|---|---|---|---|---|---|
| 0 | Grenouille dard | Peu commun | 2,5 | 900 | Bleu vif à pois noirs |
| 1 | Toucan | Rare | 4,1 | 1 350 | Bec orange géant |
| 2 | Paresseux | Rare | 6,1 | 1 980 | Accroché à une branche |
| 3 | Singe | Épique | 10 | 2 970 | Queue en spirale |
| 4 | Tapir | Épique | 18 | 4 500 | Trompe courte, dos blanc |
| 5 | Panthère noire | Légendaire | 36 | 6 750 | Yeux jaunes lumineux |
| 6 | Tigre | Légendaire | 81 | 9 900 | Rayures très marquées |
| 7 | Gorille de jade | Mythique | 600 | 15 300 | Cristaux verts sur le dos |

### Désert

| Rang | Animal | Rareté | 1 sur | Revenu | Signe distinctif |
|---|---|---|---|---|---|
| 0 | Gerboise | Rare | 2,5 | 27 000 | Grandes pattes arrière, queue à pompon |
| 1 | Fennec | Rare | 4,1 | 40 500 | Oreilles immenses |
| 2 | Lézard à collerette | Épique | 6,1 | 59 400 | Collerette qui s'ouvre |
| 3 | Tortue du désert | Épique | 10 | 89 100 | Carapace en dôme à motifs de grès |
| 4 | Dromadaire | Légendaire | 18 | 135 000 | Une bosse, longues pattes |
| 5 | Serpent à sonnette | Légendaire | 36 | 202 500 | Enroulé, sonnette au bout de la queue |
| 6 | Chat momie | Mythique | 81 | 297 000 | Bandelettes, yeux turquoise lumineux, collier d'or |
| 7 | Scorpion d'ambre | Mythique | 600 | 459 000 | Dard et pinces en ambre lumineux |

**Raretés** (règle du 14 déc., qui remplace les précédentes) : **jamais plus de 2 fois la même rareté dans une zone**, et **chaque zone décale d'un rang** par rapport à la précédente. Les raretés se suivent par paires (Commun, Peu commun ×2, Rare ×2, Épique ×2, Légendaire ×2, Mythique ×2, Exotique ×2…) et chaque zone en prend 8 à la suite, un cran plus loin que la zone d'avant : Prairie : Commun, Peu commun ×2, Rare ×2, Épique ×2, Légendaire ; Savane : Peu commun ×2, Rare ×2, Épique ×2, Légendaire ×2 ; Jungle : Peu commun, Rare ×2, Épique ×2, Légendaire ×2, Mythique ; Désert : Rare ×2, Épique ×2, Légendaire ×2, Mythique ×2 ; Toundra : Rare, Épique ×2, Légendaire ×2, Mythique ×2, Exotique. Une nouvelle rareté apparaît donc au rang 7 une zone sur deux (Toundra, Récif, Ruines antiques…). Revenus et chances de tirage ne dépendent pas de la rareté. La momie du Désert est un **chat** momifié (comme ceux de l'Égypte antique), et non la momie humanoïde du jeu de référence (doc 03 §4 bis). **Ordre des raretés au-dessus de Mythique** (14 déc.) : Exotique (« Exotic », Toundra), Éthéré (« Ethereal », Récif), Céleste (« Celestial », Ruines antiques), Secret (« Secret », Royaume d'ombre), Divin (« Divine », Château), Omega (« Omega », Repaire des pirates), Cosmique (« Cosmic », Vallée des dinosaures), Suprême (« Supreme », Enfer), la plus haute du jeu.

**Œufs** : chaque espèce a le sien, fait en même temps que l'animal. La coquille (briques à tenons, zigzag, taches) est commune, avec les 2 ou 3 couleurs principales de l'espèce et un détail qui la rappelle (la crête du Poussin). Les espèces Épique et plus rares ajoutent un accessoire (couronne, cristaux…), comme chez Snipe.

### Toundra

| Rang | Animal | Rareté | 1 sur | Revenu | Signe distinctif |
|---|---|---|---|---|---|
| 0 | Lemming | Rare | 2,5 | 810 000 | Boule de fourrure brune et crème, joues rondes |
| 1 | Harfang des neiges | Épique | 4,1 | 1 215 000 | Chouette blanche mouchetée de noir, grands yeux jaunes |
| 2 | Manchot | Épique | 6,1 | 1 782 000 | Ventre blanc, bec et pattes orange, se dandine |
| 3 | Bébé phoque | Légendaire | 10 | 2 673 000 | Fourrure blanche duveteuse, grands yeux noirs, glisse sur le ventre |
| 4 | Renne | Légendaire | 18 | 4 050 000 | Grands bois ramifiés, collier de fourrure blanche (pas de nez rouge) |
| 5 | Ours polaire | Mythique | 36 | 6 075 000 | Énorme et menaçant, armure de cristal de glace lumineuse (casque, épaulières, crête, griffes) |
| 6 | Mammouth de givre | Mythique | 81 | 8 910 000 | Colosse à fourrure bleu nuit, défenses en cristal de glace lumineux, couronne de cristaux, rideau d'aurore sur les flancs et bouts des mèches aux couleurs d'aurore |
| 7 | Dragon de givre | Exotique | 600 | 13 770 000 | Gros dragon adulte sur quatre pattes, écailles bleu glace, grandes ailes de cristal turquoise repliées, cornes et griffes de cristal, queue dressée finie par un flocon de cristal hérissé ; se cabre ailes ouvertes et souffle des flocons |

**Raretés** : Rare, Épique ×2, Légendaire ×2, Mythique ×2, Exotique. Le Manchot vient du pôle Sud, gardé parce que les joueurs l'aiment. La rareté **Exotique** (« Exotic ») est créée (14 déc.) : turquoise `#18E6C8` avec un reflet qui défile sur son nom (doc 03 §2), noms anglais et français, jingle `reveal_Exotic` et éclats en plus à la révélation (doc 07), colonne de lumière au Sniper. Son attaque dépend du biome, comme pour les autres raretés (16 déc. ; doc 02 §8).

### Marais
Liste choisie le 14 déc. Ses animaux peuplent aussi les zones suivantes tant qu'elles n'ont pas les leurs (`Animals.Guests`). Ceux qui ne sont pas encore modélisés prennent un modèle provisoire.

| Rang | Animal | Rareté | 1 sur | Revenu | Signe distinctif |
|---|---|---|---|---|---|
| 0 | Escargot nénuphar | Épique | 2,5 | 24 000 000 | Coquille faite d'une feuille de nénuphar enroulée, fleur de lotus rose au sommet |
| 1 | Castor | Épique | 4,1 | 36 000 000 | Queue plate, dents orange, tient une branche |
| 2 | Libellule géante | Légendaire | 6,1 | 52 800 000 | Ailes de verre irisées, corps bleu métal |
| 3 | Héron cendré | Légendaire | 10 | 79 200 000 | Debout sur une patte, long bec, aigrette |
| 4 | Alligator | Mythique | 18 | 120 000 000 | Long, bas sur pattes, yeux jaunes lumineux, dos en crêtes |
| 5 | Hippopotame des marais | Mythique | 36 | 180 000 000 | Massif, bouche énorme, roseaux et plantes sur le dos |
| 6 | Saule ancien | Exotique | 81 | 264 000 000 | Saule pleureur vivant au tronc noueux et massif, qui marche sur ses racines ; branches qui pendent comme une chevelure, barbe de mousse, yeux et bouche creusés dans l'écorce et éclairés de l'intérieur en turquoise, lucioles dans les branches, champignons lumineux sur les racines |
| 7 | Hydre des marais | Exotique | 600 | 408 000 000 | Trois têtes sur de longs cous, écailles vert mousse, gorges et yeux lumineux |

**Raretés** : Épique ×2, Légendaire ×2, Mythique ×2, Exotique ×2. L'**Axolotl**, d'abord proposé ici, ira au Récif. Le **Saule ancien** remplace un crapaud géant, pour ne pas faire une 3e grenouille. C'est un arbre-monstre, idée courante, mais il ne reprend pas l'allure des arbres-boss connus (tronc noirci, bave vert-jaune acide qui coule du sommet, bouche dentelée lumineuse ; doc 03 §4 bis) : c'est un saule, l'arbre du Marais dans l'art bible, en écorce brune et feuillage vert saule, avec une lumière turquoise.

### Récif
Liste choisie le 14 déc., ajoutée un animal à la fois. Les rangs qui manquent sont empruntés au Marais (`Animals.forZone`).

| Rang | Animal | Rareté | 1 sur | Revenu | Signe distinctif |
|---|---|---|---|---|---|
| 0 | Poisson-clown | Épique | 2,5 | 730 000 000 | Sans pattes : il nage en flottant au-dessus du sol ; deux bandes blanches (pas trois, doc 03 §4 bis), anémone violette aux bouts turquoise lumineux sur la tête |
| 1 | Axolotl | Légendaire | 4,1 | 1 095 000 000 | Grosse tête plate et grand sourire, six branchies en branches de corail rose vif à perle dorée lumineuse, longue queue bordée d'une nageoire violette |
| 2 | Hippocampe | Légendaire | 6,1 | 1 606 000 000 | Sans pattes : il flotte debout et avance penché, la queue enroulée qui pousse ; vert menthe à anneaux, plastron crème, crête et nageoires corail, couronne de corail à cinq cristaux roses lumineux |
| 3 | Tortue marine | Mythique | 10 | 2 409 000 000 | Elle nage avec de longues nageoires qui battent comme des ailes ; peau turquoise tachée de bleu, carapace prune aux joints de lumière dorée, branches de corail et coquille ouverte sur une grosse perle lumineuse |
| 4 | Poulpe | Mythique | 18 | 3 650 000 000 | Grosse tête ronde violette, huit bras à ventouses roses, anneaux turquoise lumineux sur la peau ; il tient levée une vieille lanterne de bronze allumée ; il nage par poussées, bras ouverts puis serrés sous lui |
| 5 | Raie manta | Exotique | 36 | 5 475 000 000 | Immense et plate, ventre blanc, deux cornes souples ; elle porte le ciel de nuit sur ses ailes, constellations lumineuses, bouts roses comme l'aube, et un croissant de lune brille au bout de sa queue |
| 6 | Requin-marteau | Exotique | 81 | 8 030 000 000 | Féroce, pas mignon : ardoise et dos noir, gueule pleine de dents, marteau blindé de plaques d'épave rivetées, yeux étroits et ouïes d'un rouge lumineux, vieux harpon dans le dos, chaîne brisée au flanc |
| 7 | Léviathan de corail | Éthéré | 600 | 12 410 000 000 | Roi du Récif, féroce : serpent des abysses dressé comme un cobra, grosse tête couronnée de bois de corail, large collerette et nageoires voilées de pourpre, côtes d'os d'où sort une lumière verte, quatre yeux, crocs en sabre, queue en éventail |

### Volcan
Liste choisie le 14 déc., ajoutée un animal à la fois. Les rangs qui manquent sont empruntés (`Animals.forZone`). Le décor est noir et orange : chaque animal a **sa propre couleur de lumière** pour s'en détacher. Mignons au début, féroces à partir du Loup.

| Rang | Animal | Rareté | 1 sur | Revenu | Signe distinctif |
|---|---|---|---|---|---|
| 0 | Salamandre de feu | Légendaire | 2,5 | 22 000 000 000 | Petite, violet très sombre, gros yeux cernés de clair ; ses taches jaunes sont de la lave qui brille et coule sur ses flancs, crête de flammes sur le dos ; elle court par à-coups |
| 1 | Tatou de basalte | Légendaire | 4,1 | 33 000 000 000 | Boule de roche sur pattes : carapace en orgues de basalte, lave orange dans les joints ; long museau rose, grandes oreilles ; il se ferme vraiment en boule et rebondit |
| 2 | Chauve-souris de cendres | Mythique | 6,1 | 48 400 000 000 | Boule de fourrure cendre, oreilles immenses ; le bord de ses ailes et la pointe de ses oreilles rougeoient comme du papier brûlé ; elle dort enroulée dans ses ailes |
| 3 | Bélier d'obsidienne | Mythique | 10 | 72 600 000 000 | Énormes cornes en spirale, en verre noir à reflets violets ; éclats d'obsidienne sur le dos ; il gratte le sol, charge et se cabre |
| 4 | Bernard-l'ermite volcan | Exotique | 18 | 110 000 000 000 | Crabe rouge vif, yeux sur tiges, une grosse pince et une petite ; sa coquille est un volcan en pierres montées en spirale, lave rose, qui fume ; il se cache dedans, le volcan tremble, entre en éruption et il en jaillit |
| 5 | Loup des flammes bleues | Exotique | 36 | 165 000 000 000 | Féroce ; pelage charbon fendu de braise, crinière, queue et talons en feu bleu (bleu aussi sous les mutations) ; il gratte le sol, grogne, puis hurle un jet de feu vers le ciel |
| 6 | Phénix | Éthéré | 81 | 242 000 000 000 | Grand rapace dressé, plumes or, corail et rose, crête et longue traîne de feu, lumière blanc doré ; il vole, s'enroule dans ses ailes et s'écroule en cendres, puis renaît dans un cri |
| 7 | Béhémoth de magma | Éthéré | 600 | 374 000 000 000 | Le roi du Volcan, féroce : taureau géant en roche noire fendu de lave rouge, grandes cornes à la pointe en fusion, couronne d'orgues basaltiques, anneau de bronze ; il se cabre et frappe, le sol éclate |

### Ruines antiques
Liste choisie le 14 déc., ajoutée un animal à la fois. Les rangs qui manquent sont empruntés (`Animals.forZone`). **À partir de cette zone, les listes sont faites de créatures de légende** plutôt que d'animaux réels avec une variante (demande d'Alexandre du 14 déc.) : des archétypes libres, jamais la sélection ni le design d'un autre jeu (doc 03 §4 bis). Décor de pierre dorée, lierre, jade et or : mignonnes au début, féroces à partir de la Dévoreuse.

| Rang | Créature | Rareté | 1 sur | Revenu | Signe distinctif |
|---|---|---|---|---|---|
| 0 | Mandragore | Légendaire | 2,5 | 650 000 000 000 | Petite racine vivante, touffe de feuilles sur la tête ; elle se trémousse et pousse un cri quand on la tire du sol |
| 1 | Golem de mousse | Mythique | 4,1 | 975 000 000 000 | Petite statue de pierre dorée trapue couverte de mousse, runes de jade qui s'allument sur le ventre ; il marche lourdement |
| 2 | Basilic | Mythique | 6,1 | 1 430 000 000 000 | Petit serpent-roi, crête en couronne, yeux de jade lumineux ; ce qu'il fixe se change en pierre |
| 3 | Griffon | Exotique | 10 | 2 145 000 000 000 | Avant d'aigle, arrière de lion, ailes aux plumes dorées repliées ; il gratte le sol comme un chat |
| 4 | Chimère | Exotique | 18 | 3 250 000 000 000 | Lion avec une petite tête de chèvre sur le dos et une queue-serpent, chacune son caractère ; elle crache une petite flamme |
| 5 | Lionne-dragon de jade | Éthéré | 36 | 4 875 000 000 000 | Gardienne de temple : corps de lionne à écailles de jade, crinière en volutes de pierre dorée, boule sculptée sous la patte |
| 6 | Dévoreuse | Éthéré | 81 | 7 150 000 000 000 | Féroce : gueule de crocodile, crinière de lion, arrière d'hippopotame ; elle claque des mâchoires |
| 7 | Serpent à plumes | Céleste | 600 | 11 050 000 000 000 | Le roi des Ruines : long serpent dressé, plumes vert jade et or, collerette de plumes en soleil, ailes déployées |

### Cimes célestes
Liste choisie le 15 déc., ajoutée un animal à la fois. Les rangs qui manquent sont empruntés (`Animals.forZone`). Des créatures de légende, comme dans les Ruines. Décor blanc, bleu pâle et or au-dessus des nuages : des robes **franches et colorées**, jamais blanches, et chacune **sa propre couleur de lumière**. Mignonnes au début, féroces à partir du Tigre-foudre. La rareté Céleste n'existe pas encore dans `Config` : à ajouter avant le rang 6.

| Rang | Créature | Rareté | 1 sur | Revenu | Signe distinctif |
|---|---|---|---|---|---|
| 0 | Wolpertinger | Mythique | 2,5 | 20 000 000 000 000 | Petit lièvre caramel des légendes alpines : bois de cerf à la pointe bleu ciel lumineuse, ailes de canard trop petites, deux petits crocs ; il saute, bat des ailes et retombe |
| 1 | Alicanto | Mythique | 4,1 | 30 000 000 000 000 | Oiseau bleu nuit tout rond qui mange de l'or ; son ventre brille, il est trop lourd pour voler |
| 2 | Dahu | Exotique | 6,1 | 44 000 000 000 000 | Chèvre des montagnes aux pattes plus courtes d'un côté, laine rose en nuage ; elle marche penchée et finit par basculer |
| 3 | Pégase | Exotique | 10 | 66 000 000 000 000 | Cheval ailé bleu roi, crinière en aurore boréale verte ; il galope puis décolle |
| 4 | Baleine des nuages | Éthéré | 18 | 100 000 000 000 000 | Elle flotte, une petite île avec un arbre rose et une cascade sur le dos ; elle souffle un arc-en-ciel |
| 5 | Tigre-foudre | Éthéré | 36 | 150 000 000 000 000 | Féroce : violet sombre, rayures en éclairs jaunes, deux ailes d'orage ; il bondit et la foudre tombe |
| 6 | Roc des tempêtes | Céleste | 81 | 220 000 000 000 000 | Féroce : rapace géant gris orage, nuages noirs sous les ailes, serres rougies par la foudre |
| 7 | Dragon du zénith | Céleste | 600 | 340 000 000 000 000 | Le roi des Cimes : dragon à plaques bleu nuit et or, six ailes, un soleil brisé qui tourne derrière sa tête |

### Royaume d'ombre
Liste choisie le 15 déc. avec Alexandre, ajoutée un pet à la fois. Les rangs qui manquent sont empruntés (`Animals.forZone`). **Morts-vivants et créatures, surtout humanoïdes** plutôt que des animaux : chibi, mignons et rigolos, jamais gores ; des archétypes libres (pas de momie humanoïde : c'est un pet du jeu de référence, doc 03 §4 bis). Décor violet sombre, lumières cyan : mignons au début, féroces à partir du Cavalier sans tête.

| Rang | Pet | Rareté | 1 sur | Revenu | Signe distinctif |
|---|---|---|---|---|---|
| 0 | Petit squelette | Mythique | 2,5 | 590 000 000 000 000 | Chibi farceur à gros crâne rond, yeux cyan au fond des orbites, petite cape violette en lambeaux, lanterne cyan ; sa mâchoire se décroche quand il rit |
| 1 | Fantôme en drap | Exotique | 4,1 | 885 000 000 000 000 | Drap blanc flottant aux bords ondulés, deux trous pour les yeux, petite lanterne cyan à la main |
| 2 | Zombie recousu | Exotique | 6,1 | 1 298 000 000 000 000 | Peau vert pâle, coutures, un bouton à la place d'un œil, bras tendus ; il marche en traînant les pieds |
| 3 | Épouvantail-citrouille | Éthéré | 10 | 1 947 000 000 000 000 | Tête de citrouille sculptée qui brille, corps de paille, chapeau pointu, un corbeau sur l'épaule |
| 4 | Vampire | Éthéré | 18 | 2 950 000 000 000 000 | Petit comte à cape à col haut, deux crocs, yeux rouges ; il s'enveloppe dans sa cape et se change en chauves-souris |
| 5 | Dame blanche | Céleste | 36 | 4 425 000 000 000 000 | Spectre flottant, longs cheveux en volutes de brume, robe en lambeaux ; son cri fait trembler l'air |
| 6 | Cavalier sans tête | Céleste | 81 | 6 490 000 000 000 000 | Féroce et massif : cavalier en armure noire sur un gros cheval, une flamme sort de son cou, il tient sa tête sous le bras ; aura de feux follets violets qui tournent autour de lui, braises et brume aux sabots |
| 7 | Dragon d'os | Secret | 600 | 10 030 000 000 000 000 | Le roi : immense squelette de dragon, ailes en lambeaux, flammes vertes dans la cage thoracique et les orbites |

### Cosmos
Liste choisie le 15 déc. avec Chouaib, ajoutée un animal à la fois. Les rangs qui manquent sont empruntés (`Animals.forZone`). Décor de nuit bleu foncé sur un sol lunaire clair : des couleurs vives, et chacun **sa propre couleur de lumière**. Mignons au début, féroces à partir de la Mante. Même style en blocs que les zones d'avant (doc 03 §4) ; seuls les deux premiers ont gardé des formes plus rondes. Le roi n'est pas un dragon : il y en a déjà trois. La rareté Secret est dans `Config` depuis le Dragon d'os (Royaume d'ombre).

| Rang | Créature | Rareté | 1 sur | Revenu | Signe distinctif |
|---|---|---|---|---|---|
| 0 | Petit extraterrestre | Exotique | 2,5 | 18 000 000 000 000 000 | Grosse bille vert citron sur deux pieds dodus, trois yeux sur tiges qui regardent chacun de leur côté, deux antennes à boule rose lumineuse ; il trottine et fait coucou |
| 1 | Chien astronaute | Exotique | 4,1 | 27 000 000 000 000 000 | Chiot crème et chocolat en combinaison orange, oreilles tombantes qui sortent du casque blanc, visière de verre bleu qui lui retombe sur les yeux, deux réacteurs à flamme cyan sur le dos ; il décolle sans le vouloir et pédale dans le vide |
| 2 | Méduse nébuleuse | Éthéré | 6,1 | 39 600 000 000 000 000 | Elle flotte : grosse cloche en blocs du rose au bleu nuit, à taches carrées, jupon à festons qui s'ouvre, quatre tentacules carrés finis par une boule dorée lumineuse ; elle se gonfle et lâche une pluie d'étoiles |
| 3 | Chat-planète | Éthéré | 10 | 59 400 000 000 000 000 | Gros chat rond en blocs, rayé caramel et crème comme une planète ; un anneau violet tourne autour de lui sans s'arrêter ; il guette la petite lune qui lui tourne autour, bondit, la rate, et elle se pose sur sa tête |
| 4 | Paon galactique | Céleste | 18 | 90 000 000 000 000 000 | Bleu canard et or ; sa queue s'ouvre en galaxie qui tourne |
| 5 | Mante des comètes | Céleste | 36 | 135 000 000 000 000 000 | Féroce : carapace rouge, deux grandes faux vert acide à traînée de comète ; elle guette sans bouger, puis frappe d'un coup |
| 6 | Centaure des constellations | Secret | 81 | 198 000 000 000 000 000 | Féroce : archer à la robe châtaigne, armure bleu roi bordée d'or, casque à cimier, barbe blanche, une constellation de lumière blanche sur chaque flanc ; il bande son arc, tire, et la flèche fait demi-tour dans le ciel pour retomber dans son carquois |
| 7 | Dévoreur d'étoiles | Secret | 600 | 306 000 000 000 000 000 | Le roi : colosse violet sombre à quatre bras et quatre yeux de braise, cornes en croissant, un trou noir dans la poitrine cerclé d'un disque de feu orange ; trois petites planètes tournent autour de ses cornes : il les aspire une à une, rugit et les recrache |

### Château
Liste choisie le 15 déc. avec Alexandre, ajoutée un pet à la fois. Les rangs qui manquent sont empruntés (`Animals.forZone`). **Créatures des légendes médiévales et françaises** (bestiaires, blasons, contes), pas de dragon : il y en a déjà trois. Décor de conte de chevaliers en fin de matinée (herbe verte, pierre grise, toits bleus, bannières rouges et or) : des couleurs franches. Mignons au début, féroces à partir de la Bête du Gévaudan. La rareté Divin est prête pour le rang 7 (15 déc.).

| Rang | Pet | Rareté | 1 sur | Revenu | Signe distinctif |
|---|---|---|---|---|---|
| 0 | Mimique | Exotique | 2,5 | 540 000 000 000 000 000 | Petit coffre au trésor vivant, bois cerclé d'or, langue rose et dents, deux yeux dans la serrure ; il sautille, claque son couvercle et crache des pièces |
| 1 | Éale | Éthéré | 4,1 | 810 000 000 000 000 000 | Chèvre des blasons, bleu ciel à taches dorées ; ses deux cornes tournent chacune de leur côté ; elle fonce tête baissée |
| 2 | Amphisbène | Éthéré | 6,1 | 1 188 000 000 000 000 000 | Serpent vert pomme avec une tête à chaque bout ; les deux têtes se disputent, puis il se mord la queue et roule comme un cerceau |
| 3 | Gargouille | Céleste | 10 | 1 782 000 000 000 000 000 | Petite gargouille en pierre bleu ardoise, ailes de chauve-souris, yeux orange ; figée comme une statue, puis elle s'ébroue et bat des ailes |
| 4 | Licorne | Céleste | 18 | 2 700 000 000 000 000 000 | Lilas, crinière et queue en vagues rose et or, corne en spirale dorée qui brille ; elle se cabre et lance un arc d'étincelles |
| 5 | Bête du Gévaudan | Secret | 36 | 4 050 000 000 000 000 000 | Féroce : énorme loup roux, raie noire sur le dos, gueule immense ; elle rôde tête basse puis bondit |
| 6 | Mélusine | Secret | 81 | 5 940 000 000 000 000 000 | Féroce : moitié femme en corset d'écailles, cheveux violets, longue queue émeraude, ailes de chauve-souris pourpres, yeux magenta ; elle s'enroule, ondule comme un cobra et pousse un cri strident |
| 7 | Tarasque | Divin | 600 | 9 180 000 000 000 000 000 | Le roi : carapace vert bronze à pointes ivoire, tête de lion à crinière brune, six pattes trapues, queue à dard vert acide ; elle se cabre, frappe le sol, rugit et charge |

### Japon féodal
Liste choisie le 15 déc. avec Chouaib, ajoutée un animal à la fois. Les rangs qui manquent sont empruntés (`Animals.forZone`). **Créatures des légendes japonaises**, des archétypes libres. Décor rosé de fin d'après-midi (vermillon, cerisiers, toits ardoise, herbe verte) : chacune **sa propre couleur de lumière**, et pas de robe toute dorée, argentée ou rouge, à cause des mutations. Mignonnes au début, féroces à partir du Poisson-chat. Écartés : le dragon (déjà trois), le kappa (une tortue de plus), l'oni (déjà un mannequin), le serpent à huit têtes (trop proche de l'Hydre des marais). La Renarde ne reprend ni l'orange, ni le crème doré, ni le blanc-bleu de renards d'autres œuvres (doc 03 §4 bis).

| Rang | Créature | Rareté | 1 sur | Revenu | Signe distinctif |
|---|---|---|---|---|---|
| 0 | Parapluie hanté | Éthéré | 2,5 | 16 000 000 000 000 000 000 | Vieux parapluie de papier violet à bande crème, un seul gros œil, la langue qui pend, une seule jambe et une sandale de bois, perles de lumière rose au bout des baleines ; il sautille, s'ouvre d'un coup et redescend en planant |
| 1 | Tanuki tambour | Éthéré | 4,1 | 24 000 000 000 000 000 000 | Boule caramel, gros ventre crème, chapeau de paille, une feuille lumineuse sur la tête ; il tape sur son ventre, et le dernier coup le fait tomber en arrière |
| 2 | Belette des vents | Céleste | 6,1 | 35 200 000 000 000 000 000 | Longue belette crème et bleu-vert, une lame en croissant à chaque patte avant, au tranchant de lumière bleu ciel, écharpe vermillon qui flotte ; elle file, tourne en tourbillon et tranche l'air |
| 3 | Scarabée samouraï | Céleste | 10 | 52 800 000 000 000 000 000 | Armure laquée bleu nuit, cordons turquoise et filets d'or, masque de fer à moustache blanche, corne immense en croissant, emblème orange braise ; il salue, ouvre sa carapace, déplie ses ailes ambrées et décolle, retombe et donne un coup de corne ; dans le couloir, il charge |
| 4 | Poisson-chat des séismes | Secret | 18 | 80 000 000 000 000 000 000 | Féroce : énorme, gris-mauve, gueule à crocs, plaques de roche fendues de lumière sur le dos, longues moustaches lumineuses jaunes, corde sacrée au cou ; il rampe en ondulant au ras du sol, se cabre, rugit et retombe en faisant jaillir des roches du sol |
| 5 | Tengu | Secret | 36 | 120 000 000 000 000 000 000 | Féroce : guerrier-corbeau aux ailes noires, masque rouge au long nez, sourcils et barbe blancs, robe ivoire et pantalon vert, hautes sandales à une dent, éventail de plumes blanches au bord de jade ; il s'envole, puis d'un coup d'éventail lâche trois tourbillons devant lui et éclate de rire |
| 6 | Araignée-démon | Divin | 81 | 176 000 000 000 000 000 000 | Féroce : huit pattes en faux à genoux d'épines, masque de démon en os à grandes cornes cerclées de vermillon, yeux vert acide (deux grands, quatre petits), crochets à venin ; sur l'abdomen, un second visage qui luit et des papiers sacrés arrachés à un temple ; elle guette sans bouger, penche la tête par à-coups, se dresse les pattes avant en l'air et frappe trois fois ; dans le couloir, elle se fige puis fonce |
| 7 | Renarde à neuf queues | Divin | 600 | 272 000 000 000 000 000 000 | La reine : robe prune, poitrail crème, yeux et flamme au front turquoise, fleur de cerisier et épingles d'or à l'oreille, collier de perles en virgule, neuf queues en éventail à bout crème ; ses queues s'ouvrent une à une, une flamme s'allume sur chacune, puis d'un coup de fouet elle les lance toutes devant elle ; dans le couloir, elle trotte toutes flammes allumées |

### Repaire des pirates
Liste choisie le 15 déc. avec Chouaib, ajoutée par lots. Les rangs qui manquent sont empruntés (`Animals.forZone`). **Les légendes de marins**, des archétypes libres. Décor de nuit bleue, planches claires, lanternes orange et or : ni marron bois, ni bleu nuit, ni lumière orange ou dorée, et chacun **sa propre couleur de lumière**. Mignons au début, féroces à partir du Morse. Écartés : le kraken (déjà le mannequin de la zone, et le Poulpe), le coffre vivant (Mimique), le squelette, le fantôme, le perroquet (Toucan), la sirène (Mélusine) ; trop proches de personnages connus : le crocodile à l'horloge, le capitaine à barbe de tentacules, le crabe couvert d'or, le singe pirate, la tortue à canons (doc 03 §4 bis). Le Galion maudit ne doit pas ressembler au galion du décor (coque brune, voiles noires). La rareté Omega n'existe pas encore dans `Config` : à ajouter avant le rang 7.

| Rang | Créature | Rareté | 1 sur | Revenu | Signe distinctif |
|---|---|---|---|---|---|
| 0 | Poisson-globe | Éthéré | 2,5 | 480 000 000 000 000 000 000 | Petite boule rose corail à ventre crème, cache-œil noir, piquants au bout de lumière rose vif ; il flotte, se gonfle d'un coup, rebondit trois fois, puis se dégonfle en filant partout comme un ballon |
| 1 | Pélican chapardeur | Céleste | 4,1 | 720 000 000 000 000 000 000 | Turquoise, bandana vermillon, énorme bec à poche saumon où il cache une gemme volée, d'un bleu électrique lumineux ; il ouvre le bec, l'admire, la lance en l'air et la gobe, puis s'étouffe et la recrache dans son bec |
| 2 | Lutin de cale | Céleste | 6,1 | 1 056 000 000 000 000 000 000 | Le kobold des navires : ciré violet trop grand, barbe blanche, gros maillet à tête de lumière vert citron ; il tend l'oreille, tape au sol, un jet d'eau le soulève et il rebouche la fuite en s'asseyant dessus |
| 3 | Narval bretteur | Secret | 10 | 1 584 000 000 000 000 000 000 | Bleu glacier tacheté, bicorne, écharpe magenta, longue dent en rapière d'une lumière blanc glacé ; il salue en ôtant son chapeau, enchaîne trois estocs, plonge en vrille et reste planté par la dent, bat des nageoires, puis se dévisse et remet son chapeau d'une tape |
| 4 | Morse canonnier | Secret | 18 | 2 400 000 000 000 000 000 000 | Féroce : colosse vieux rose, une défense cassée cerclée de bronze, canon vert-de-gris sur le dos, mèche violette lumineuse ; un œil crevé, une ancre de bronze sur la poitrine ; il frappe le sol, la mèche se consume, il se bouche les oreilles, le canon tire et le recul le fait glisser jusqu'au demi-tour ; étourdi, il revient de face en trois coups de reins |
| 5 | Baudroie des épaves | Divin | 36 | 3 600 000 000 000 000 000 000 | Féroce : gueule géante pourpre, crocs d'os croisés ; mât brisé et sa voile, bordés, harpon et chaîne plantés dans la peau, l'œil droit pris dans un hublot ; son leurre est une lanterne de navire volée, d'une lumière cyan ; elle se fige, seul le leurre se balance, claque trois fois des mâchoires, s'étrangle et recrache une barre de navire, la regarde tournoyer, puis la réaspire et l'avale |
| 6 | Charybde | Divin | 81 | 5 280 000 000 000 000 000 000 | Féroce : tourbillon vivant, anneaux d'eau turquoise et d'écume qui tournent sans arrêt, trois rangées de crocs dont deux en meules, lumière rouge corail au fond de la gorge et dans les yeux, deux vagues griffues pour bras ; elle s'enfonce en vrille jusqu'à n'être qu'un remous qui rôde au ras du sol, puis rejaillit en trombe, retombe et rugit |
| 7 | Galion maudit | Omega | 600 | 8 160 000 000 000 000 000 000 | Le roi : navire-monstre ivoire et prune à couronne de laiton, voiles pourpres en lambeaux, proue fendue en gueule, yeux, cale et fenêtres d'une lumière vert absinthe ; il marche sur ses six rames, se cabre comme sur une vague, retombe et rugit, puis présente son flanc, ouvre ses sabords et tire une bordée de trois coups qui le fait rouler |

### Royaume des bonbons
Liste choisie le 15 déc. avec Alexandre, ajoutée par lots. Les rangs qui manquent sont empruntés (`Animals.forZone`). **Les créatures de contes et de légendes, en confiserie**, des archétypes libres. Décor en glaçage rose et chocolat, accents rose, menthe, citron, rouge, bleu, violet et caramel : ni rose glaçage ni marron chocolat en couleur principale, et chacune **sa propre couleur de lumière**. Mignonnes au début, féroces à partir du Krampus. Écartés : l'ourson gélifié (trop proche d'une marque), le bonhomme de pain d'épices d'un film connu (glaçage et boutons de dragées du personnage), la licorne (Château), le golem (Ruines). La rareté Oméga doit exister dans `Config` avant le rang 6.

| Rang | Créature | Rareté | 1 sur | Revenu | Signe distinctif |
|---|---|---|---|---|---|
| 0 | Bonhomme de pain d'épices | Céleste | 2,5 | 14 000 000 000 000 000 000 000 | Le biscuit du conte qui s'enfuit : pâte caramel au bord plus cuit, glaçage menthe en zigzag, sourire en coin et sourcil narquois, trois boutons en sucre d'orge d'une lumière rouge cerise ; il court, nargue en agitant la main, perd son bras droit, le ramasse et le recolle |
| 1 | Gelée tremblotante | Céleste | 4,1 | 21 000 000 000 000 000 000 000 | Gelée menthe démoulée en trois étages à crans, chantilly en spirale, une cerise confite lumineuse dans son ventre clair ; elle avance par bonds, frissonne, se coupe en deux (la cerise saute, la chantilly s'envole) et se recolle d'un coup |
| 2 | Fée Dragée | Secret | 6,1 | 30 800 000 000 000 000 000 000 | Petite fée à grosse tête, tutu lilas en sucre filé, chignon blanc piqué de dragées ; ailes de sucre glace au bord bleu pâle lumineux, baguette-sucette jaune citron qui brille. Elle volette, fait une pirouette, puis fait tourner sa baguette et lâche une pluie de dragées |
| 3 | Yéti barbe-à-papa | Secret | 10 | 46 200 000 000 000 000 000 000 | Le yéti de la légende, grand et voûté aux longs bras, en fourrure de barbe à papa bleu ciel ; épaules roses, visage et paumes lilas, cornes en sucre d'orge, yeux bleu glacier qui brillent. Il se frappe la poitrine, puis se secoue et perd des touffes |
| 4 | Krampus en sucre d'orge | Divin | 18 | 70 000 000 000 000 000 000 000 | Féroce : voûté et hirsute, fourrure de réglisse noire, ventre et visage rouge cerise, grandes cornes en sucre d'orge, crocs et longue langue ; chaîne de bonbons menthe, citron et bleu en bandoulière, hotte en osier pleine de sucreries, fouets de réglisse rouge, sabots ; yeux violets qui brillent. Il agite ses fouets, frappe deux fois le sol du sabot et rugit, bras écartés |
| 5 | Manticore acidulée | Divin | 36 | 105 000 000 000 000 000 000 000 | Féroce : lion mandarine givré de sucre, crinière en lacets de réglisse noire, petites ailes de chauve-souris en gélatine violette ; queue de scorpion en bonbons rose, citron et menthe, hérissée de bonbons acides et d'un dard qui brillent en vert acide. Elle rugit, frappe par-dessus sa tête et lance trois bonbons acides |
| 6 | Maison de pain d'épices | Oméga | 81 | 154 000 000 000 000 000 000 000 | Féroce : la maison du conte, en pain d'épices caramel sous un toit de glaçage semé de gommes, marche sur deux pattes d'oiseau en sucre d'orge ; ses fenêtres sont des yeux et sa porte une gueule à dents de réglisse, d'un feu de four orange. Elle souffle de la barbe à papa par sa cheminée, bondit, retombe et rugit |
| 7 | Dragon de sucre filé | Oméga | 600 | 238 000 000 000 000 000 000 000 | Le roi : dragon en sucre cristallisé blanc nacré aux éclats rose et bleu, crête de cristaux, cornes en sucre d'orge, grandes ailes en sucre filé rose ; yeux et cœur d'ambre. Il se cabre, crache trois éclats de caramel et rugit, ailes ouvertes |

### Vallée des dinosaures
Liste choisie le 15 déc. avec Alexandre, ajoutée par lots. Les rangs qui manquent sont empruntés (`Animals.forZone`). **De vrais types de dinosaures, chacun transformé** par une matière ou un pouvoir (géode, ambre, basalte, orage…), jamais un simple dinosaure recoloré. Décor en terre cuite, roche rouge sombre, os, fougères et ambre : ni terre cuite ni ambre en couleur principale (sauf le Stégosaure, dont l'ambre est le sujet), et chacun **sa propre couleur de lumière**. Mignons au début, féroces à partir du Ptéranodon. Écartés : le T. rex et le tricératops (les mannequins Tyran fossile et Titan cornu), le vélociraptor d'un film connu. La rareté Cosmique doit exister pour les animaux avant le rang 7.

| Rang | Créature | Rareté | 1 sur | Revenu | Signe distinctif |
|---|---|---|---|---|---|
| 0 | Compsognathus des fougères | Céleste | 2,5 | 430 000 000 000 000 000 000 000 | Mignon : tout petit, collerette et queue en feuilles de fougère ; il gambade et fait des bonds |
| 1 | Pachycéphalosaure géode | Secret | 4,1 | 645 000 000 000 000 000 000 000 | Son dôme crânien est une géode ouverte, pleine de cristaux violets ; il fonce tête baissée |
| 2 | Parasaurolophus flûtiste | Secret | 6,1 | 946 000 000 000 000 000 000 000 | Vert mousse ; sa crête est un cor en bois doré sculpté : il joue un air, des anneaux de son et des notes s'envolent |
| 3 | Stégosaure d'ambre | Divin | 10 | 1 419 000 000 000 000 000 000 000 | Plaques de dos en ambre lumineux, des feuilles de fougère figées dedans (pas d'insecte : le moustique dans l'ambre est la marque d'un film) |
| 4 | Ankylosaure de basalte | Divin | 18 | 2 150 000 000 000 000 000 000 000 | Carapace de basalte noir en orgues hexagonales, fendue de lave bleue ; massue de queue en magma bleu |
| 5 | Ptéranodon d'orage | Oméga | 36 | 3 225 000 000 000 000 000 000 000 | Féroce : gris d'orage, ailes bleu nuit chargées d'éclairs jaunes, crête en paratonnerre ; il appelle la foudre |
| 6 | Spinosaure des marées | Oméga | 81 | 4 730 000 000 000 000 000 000 000 | Bleu-vert profond, voile en vague figée turquoise à crête d'écume, coraux rose-orangé à sa base ; il crache un jet d'eau |
| 7 | Brachiosaure-forêt | Cosmique | 600 | 7 310 000 000 000 000 000 000 000 | Le roi : si colossal qu'une jungle préhistorique pousse sur son dos (palmiers, fougères, lianes), une cascade coule de son cou ; il barrit vers le ciel et des oiseaux s'envolent |

### Ville néon
Liste choisie le 16 déc. avec Alexandre, ajoutée par lots. Les rangs qui manquent sont empruntés (`Animals.forZone`). **Des créatures de légende, de légendes urbaines et de l'écran, version néon**, et un mécha pour roi ; aucun dragon (la zone en avait trop autour d'elle) et rien de trop japonais (le Chat porte-bonheur a été remplacé par le Chat glitch). Décor bleu nuit, asphalte bleuté et tubes cyan, magenta, jaune, violet, vert, orange : ni bleu nuit ni asphalte en couleur principale, et chacun **sa propre couleur de lumière**. Mignons au début, féroces à partir du Raijū. Écartés : l'oni et l'hydre (les mannequins Oni néon et Hydre holographique), l'alligator, la licorne et le lion (déjà faits ailleurs), le génie bleu d'un film connu (le nôtre est magenta et violet), le Qilin (trop dragon).

| Rang | Créature | Rareté | 1 sur | Revenu | Signe distinctif |
|---|---|---|---|---|---|
| 0 | Chat glitch | Secret | 2,5 | 13 000 000 000 000 000 000 000 000 | Mignon : petit chat noir-violet en gros pixels, yeux carrés cyan, lignes de balayage cyan et magenta ; il bugue et se téléporte en pixels |
| 1 | Gremlin des câbles | Secret | 4,1 | 19 500 000 000 000 000 000 000 000 | Lutin vert aux oreilles-antennes, lunettes de soudeur, ceinture d'outils ; il croque un câble et prend une décharge verte |
| 2 | Homme-papillon des enseignes | Divin | 6,1 | 28 600 000 000 000 000 000 000 000 | Petit et duveteux, gros yeux rouges lumineux, ailes-enseignes noires bordées de magenta ; il s'envole autour d'une ampoule |
| 3 | Génie d'enseigne | Divin | 10 | 42 900 000 000 000 000 000 000 000 | Hologramme magenta sur une borne-projecteur chromée : tête-écran au visage en pixels, bras robotiques, queue de données en néon violet ; il claque des doigts et un nuage de pixels fait pleuvoir des jetons d'arcade |
| 4 | Raijū | Oméga | 18 | 65 000 000 000 000 000 000 000 000 | Féroce : loup d'éclairs bleu électrique, crête et queue en éclairs néon cyan, plaques d'acier sur l'échine ; il se cabre, la foudre tombe sur lui et il allume trois lampadaires d'un arc électrique |
| 5 | Minotaure de l'arcade | Oméga | 36 | 97 500 000 000 000 000 000 000 000 | Taureau brun dont le poitrail est une borne d'arcade violette (écran au labyrinthe, joystick, boutons), cornes en tubes néon orange, anneau au museau, sabots chromés ; un labyrinthe s'allume sous ses sabots, il charge, souffle de la vapeur et brandit les poings |
| 6 | Sphinx-écran | Cosmique | 81 | 143 000 000 000 000 000 000 000 000 | Lion de chrome coiffé d'un némès noir et or, visage-écran encadré d'or aux yeux en pixels jaunes, cobra au néon, ailes repliées en panneaux de circuits ; il se couche, affiche un « ? », puis une coche verte, rugit, ouvre ses ailes et des carrés jaunes montent autour de lui |
| 7 | Mécha géant | Cosmique | 600 | 221 000 000 000 000 000 000 000 000 | Le roi : robot de combat massif noir et chrome (pas chibi), visière en V néon rouge, épaulières à enseignes de chevrons rouges, gros poing à gauche, canon au bras droit, deux tuyères ; il lève le canon, charge une boule d'énergie et tire un rayon vers le ciel, puis lève le poing |

### Enfer
Liste choisie le 16 déc. avec Alexandre, ajoutée par lots. Les rangs qui manquent sont empruntés (`Animals.forZone`). **Les gardiens des Enfers de la mythologie grecque** (le Styx, le Tartare, les forges sous l'Etna), après deux ou trois petits rigolos. Décor de pierre cramoisie, lave orange et jaune, chaînes, diablotins rouges : ni cramoisi ni orange en couleur principale, **jamais de vrai crâne**, et chacun **sa propre couleur de lumière**. Mignons au début, féroces à partir du Cauchemar. La rareté **Suprême** (la plus haute du jeu) arrive au rang 7 : à compléter avant le Cerbère (doc 11 §5). Écartés : le phénix et le roi démon (les mannequins Phénix des braises et Roi de la fournaise), et ce qui est déjà fait ailleurs (Phénix, Salamandre, Hydre, Chimère, Minotaure, Krampus, loups). En réserve si on change : Typhon, Géryon, le ver Olgoï-Khorkhoï.

| Rang | Créature | Rareté | 1 sur | Revenu | Signe distinctif |
|---|---|---|---|---|---|
| 0 | Diablotin à la guimauve | Secret | 2,5 | 390 000 000 000 000 000 000 000 000 | Mignon : petit diable dodu violet au ventre lilas, cornes crème, ailes de chauve-souris, fourche vert acide ; sa guimauve prend feu (flammes vertes), il panique, souffle dessus et croque la croûte brûlée |
| 1 | Feu follet | Divin | 4,1 | 585 000 000 000 000 000 000 000 000 | Mignon : petite flamme bleu-turquoise au cœur blanc et aux grands yeux, pointes recourbées au bout cyan ; il tourbillonne, se divise en trois pour une ronde et se réunit dans un pouf d'étincelles |
| 2 | Kobold des forges | Divin | 6,1 | 858 000 000 000 000 000 000 000 000 | Petit lutin des mines gris ardoise, gros nez rose, barbe blanche tressée, tablier de cuir, casque de cuivre à lampe jaune, pioche sur l'épaule ; une enclume tombe du ciel, il y frappe sa pépite de trois coups de pioche, elle se change en or et il la brandit |
| 3 | Passeur du Styx | Oméga | 10 | 1 287 000 000 000 000 000 000 000 000 | Silhouette encapuchonnée sans visage (deux yeux violets, pas de crâne), cape violette en lambeaux, barque de bois sombre sur un nuage de brume, rame et lanterne à flamme violette ; il rame sur une vague de brume, puis lève sa lanterne et des âmes-lucioles s'envolent |
| 4 | Cauchemar | Oméga | 18 | 1 950 000 000 000 000 000 000 000 000 | Féroce : cheval noir charbon, élancé, cornes noires recourbées, yeux rouges incandescents sous une arcade lourde, gueule ouverte sur deux crocs et un fond qui rougeoie ; crinière, queue et sabots en flammes rouge sang, fêlures de braise sur les flancs. Il gratte le sol, souffle deux jets de fumée, se cabre en hennissant et retombe : un cercle d'empreintes de fer à cheval en feu s'allume autour de lui, puis s'éteint |
| 5 | Cyclope forgeron | Cosmique | 36 | 2 925 000 000 000 000 000 000 000 000 | Géant trapu à la peau bleu-gris, un seul grand œil rouge feu plissé sous un sourcil froncé, dents serrées et défenses, cicatrice sur la joue, barbe noire, épaulière de fer à pointes, tablier de cuir, brassards de bronze cloutés ; son gros marteau rougeoie blanc chaud. Il tend un métal chauffé dans son poing, le frappe trois fois dans des gerbes d'étincelles ; au dernier coup le métal devient un éclair qu'il brandit, puis lance au ciel |
| 6 | Hécatonchire | Cosmique | 81 | 4 290 000 000 000 000 000 000 000 000 | Féroce : le colosse de granit gris chaud qui garde le Tartare, torse voûté couvert de rochers et de plaques de roche sombre, pics sur le dos, petite tête à crête de pics, yeux magenta, grimace aux dents carrées ; au milieu du torse, le cœur du Tartare, un noyau magenta d'où partent des fêlures. Six bras : deux poings levés, deux mains ouvertes griffues, deux poings agrippés à la ceinture, chacun avec sa menotte et sa chaîne brisée ; collier de fer, cadenas brisé, pagne prune ; à chaque cheville, une chaîne qui traîne jusqu'à un boulet. Il tire sur ses chaînes en tremblant, elles cassent dans une gerbe d'étincelles magenta, il ouvre les six bras en rugissant puis frappe le sol de ses poings |
| 7 | Cerbère | Suprême | 600 | 6 630 000 000 000 000 000 000 000 000 | Le roi : molosse colossal gris charbon à trois têtes, marques rouge sang (bringeures, crête, collerette de poils, oreilles), museau et pattes anthracite, griffes couleur os, cicatrices sur les museaux ; armure de gardien (épaulières de fer à pointes, harnais riveté, médaillon sur le collier du milieu), collier à pointes à chaque cou, fers brisés aux pattes avant et chaînes qui traînent. Chaque tête a sa flamme : bleu roi à gauche, or blanc au milieu, vert émeraude à droite. Les têtes guettent chacune de leur côté, il gratte le sol, puis chaque tête crache sa flamme à son tour et il hurle des trois gueules |

### Paradis
Liste choisie le 16 déc. avec Alexandre, ajoutée par lots de deux (les mignons d'abord, le roi en dernier). Les rangs qui manquent sont empruntés (`Animals.forZone`). **La cour céleste des légendes** : petits anges, bêtes sacrées dorées, gardiens ailés, jusqu'au souverain sur son trône de nuages. Les anges et le paladin sont permis comme créatures de légende (doc 03, ligne Paradis) : ailes et auréoles oui, ni croix, ni mains jointes, ni texte sacré. Décor blanc, or et lavande : ni blanc ni or en robe principale sans un contraste qui les détache du couloir très clair, et chacun **sa propre couleur de lumière**. Mignons au début, féroces à partir du Paladin. Écartés : le lion solaire et le Faiseur de mondes (mannequins du Paradis), et ce qui est déjà fait ailleurs (Licorne, Pégase, Phénix, Griffon). En réserve si on change : Simurgh, Biche aux bois d'or, Cygne d'or, Pixiu.

| Rang | Créature | Rareté | 1 sur | Revenu | Signe distinctif |
|---|---|---|---|---|---|
| 0 | Angelot | Divin | 2,5 | 12 000 000 000 000 000 000 000 000 000 | Mignon : petit ange tout rond, toge de nuage, ailes minuscules, auréole trop grande ; il souffle dans sa trompette d'or, fait une fausse note et l'auréole lui tombe sur le nez |
| 1 | Chaton chérubin | Divin | 4,1 | 18 000 000 000 000 000 000 000 000 000 | Mignon : chaton crème à ailes de plumes, petite auréole penchée ; il chasse une plume d'or, saute, la rate et reste suspendu en l'air |
| 2 | Qilin d'or | Oméga | 6,1 | 26 400 000 000 000 000 000 000 000 000 | Cerf-dragon vert jade aux écailles bordées d'or (pas de robe dorée, qui se confondrait avec la mutation Or), bois blancs, crinière de nuage, sabots d'or posés sur de petits nuages, yeux menthe ; il se cabre et un cercle de fleurs d'or au cœur menthe pousse autour de lui |
| 3 | Lamassu | Oméga | 10 | 39 600 000 000 000 000 000 000 000 000 | Taureau ailé colossal bleu lapis à tête de roi barbu (barbe tressée bleu nuit, haute couronne d'or à joyau turquoise), ailes blanches et or, gardien de la grande porte d'or ; il frappe du sabot, ouvre les ailes et un mur de lumière turquoise se lève en arc devant lui |
| 4 | Paladin céleste | Cosmique | 18 | 60 000 000 000 000 000 000 000 000 000 | Féroce : chevalier en armure d'acier bleuté aux filets d'or (ni argent ni or en armure, qui se confondraient avec les mutations), cape et tabard lavande, ailes blanches repliées, bouclier au soleil ailé, épée de lumière bleu ciel à garde en ailes (jamais une croix), yeux bleu ciel ; il plante l'épée en fente, lève le bouclier et un dôme de cadres de lumière bleu ciel monte du sol autour de lui |
| 5 | Roue céleste | Cosmique | 36 | 90 000 000 000 000 000 000 000 000 000 | Féroce : trois anneaux d'or imbriqués en gyroscope, face bleu nuit couverte d'yeux aux iris violets, paupières d'or, flamme blanche au cœur violet ; le petit anneau penché (jamais une croix vue de face) ; elle roule sur le grand anneau ; elle s'élève les yeux fermés, ses anneaux accélèrent, tous les yeux s'ouvrent et un rayon violet monte vers le ciel |
| 6 | Séraphin | Suprême | 81 | 132 000 000 000 000 000 000 000 000 000 | Féroce : grand ange guerrier en armure prune profond aux filets d'or, jupe de plumes prune, joyau corail au plastron, visage caché par un masque d'or aux fentes corail, longs cheveux ivoire, six ailes blanches au bout ambre, épée de flammes blanches au cœur corail à garde en ailes (jamais une croix) ; il déploie ses ailes paire par paire, lève l'épée, la rabat en diagonale et une gerbe de plumes jaillit de son plastron puis retombe à plat |
| 7 | Souverain céleste | Suprême | 600 | 204 000 000 000 000 000 000 000 000 000 | Le roi : titan à peau bleu ciel, cheveux de nuage, yeux ambre, assis sur un trône de nuages blanc et lavande bordé d'or, couronne-auréole d'or à rayons, manteau pourpre royal bordé d'or (le blanc reste au trône), quatre ailes immenses blanches au bout ambre, sceptre-soleil ; il se lève, lève le sceptre, un soleil ambre monte derrière lui et ouvre ses rayons, et il pleut des plumes d'or |

### 3 bis. Taille et façon de se déplacer (13 déc.)

Chaque espèce a **sa taille par défaut** (`Config/Animals`, `Height` en studs, et `Long` = sa longueur en parts de sa hauteur). La porte fait 14 studs de haut, un joueur environ 5. C'est la taille du couloir et de la visée. Un animal **capturé** a une seule taille partout (sorti de l'œuf, derrière le joueur, dans la base) : `Animals.caughtHeight`, la même, sauf que jusqu'à HUGE, au-delà de 14 studs, il ne grandit plus que de 45 % (`Animals.Giant`), pour tenir dans l'enclos. **À partir de MASSIVE, plus aucun frein** (demande de Chouaib du 14 déc. 2026) : un COLOSSAL mesure de 30 studs (poussin) à 116 studs (mammouth de givre) et peut couvrir la moitié du lobby.

| Biome | Hauteurs, du moins au plus rare (studs) |
|---|---|
| Prairie | Chick 3,8 · Bunny 4,8 · Frog 3,8 · Sheep 5,8 · Pig 5,4 · Fox 5,8 · Pony 8,2 · GladeStag 12 |
| Savane | Meerkat 4,8 · Warthog 5,6 · Zebra 8,2 · Ostrich 10,5 · Giraffe 13,8 · Rhino 7,8 · Elephant 9,8 · SolarLion 9,4 |
| Jungle | DartFrog 3,6 · Toucan 5,2 · Sloth 6,8 · Monkey 6,2 · Tapir 6,4 · NightPanther 6,6 · Tiger 8 · JadeGorilla 10,5 |
| Désert (à confirmer animal par animal) | Jerboa 4 · Fennec 4,4 · FrilledLizard 4,2 · DesertTortoise 4,4 · Dromedary 10 · Rattlesnake 4 · MummyCat 6 · AmberScorpion 10 |
| Toundra (à confirmer animal par animal) | Lemming 3,6 · SnowyOwl 4,6 · Penguin 4,8 · SealPup 3,6 · Reindeer 9,5 · PolarBear 10 · FrostMammoth 14,5 · FrostDragon 14,5 (queue dressée pour passer les portes) |

**Traversées** (`Config/AnimalMoves`) : un animal sort d'une porte et traverse jusqu'à celle d'en face, à sa façon : vitesse, trajet (droit, sinueux, zigzag, détour, tour sur lui-même), arrêts, pointes de vitesse, bonds. Chacun est **seul, jamais en troupeau** : deux identiques ne se suivent pas (elles se croisent, ou presque). Depuis le 16 déc., chaque espèce passe **aussi souvent que sa cote** (§1), puisque le Sniper vise ces animaux-là : 3 à 6 animaux par paire de portes, et le dernier du biome environ une fois toutes les 7 min dans tout le biome (toutes les 130 s par porte avant, quand ce n'était qu'un décor).

### 3 ter. Animaux des événements météo (16 déc.)

Rareté **Météo** pour les quatre, hors de l'échelle des autres raretés. On les prend dans tous les biomes : leur revenu = leur multiplicateur × le revenu de base **du biome où on les a pris** (`Shared/PlotMath`). Ils ne comptent ni dans les biomes ni dans les traînées.

| Événement | Animal | Vient | Revenu | Hauteur | Description |
|---|---|---|---|---|---|
| Tempête de neige | Hérisson-glaçon | souvent | × 12 | 6,2 | Piquants en glaçons, masque blanc ; il roule deux tours en boule et se déplie tous glaçons dehors |
| Tempête de neige | Yack du blizzard | rare | × 40 | 12,5 | Toison en plaques brunes, neige sur le dos, cornes de glace ; il se cabre, retombe en mugissant et s'ébroue |
| Pluie de météores | Pangolin météore | souvent | × 12 | 6 | Écailles violettes, braise entre les plaques ; il bondit en boule et retombe comme une météore |
| Pluie de météores | Tamanoir-comète | rare | × 40 | 12 | Pelage nuit, crinière et queue de cristal ; il se dresse griffes ouvertes, sa comète en éventail |

Tant que l'animal est dans le couloir, chance qu'un tirage tombe sur lui : 12 % pour le premier de chaque événement, 3 % pour le rare (`Config/Weather.Guests.Draw`).

### 3 quater. Animaux mystère (16 déc.)

Rareté **Mystère**, hors de l'échelle elle aussi. Même règle de revenu que la météo : multiplicateur × revenu de base du biome où on les a pris. Attente entre deux : 2 à 18 min au hasard ; présence : 40 s, dans un seul des 2 derniers biomes débloqués d'un joueur présent (`Config/Mystery`).

| Animal | Part des apparitions | Chance par tirage | Revenu | Hauteur | Description |
|---|---|---|---|---|---|
| Caméléon en erreur | 50 % | 14 % | × 25 | 7,5 | Sa peau n'a pas fini de charger ; il tire la langue |
| Ornithorynque mal assemblé | 30 % | 10 % | × 40 | 6,5 | Des morceaux d'autres animaux ; sa tête fait un tour complet |
| Cheval de Troie | 14 % | 6 % | × 70 | 13 | Cheval de bois à roulettes ; sa trappe s'ouvre sur des yeux rouges |
| Cerbère désynchronisé | 6 % | 3,5 % | × 150 | 13 | Trois têtes qui n'ont pas le même temps ; elles hurlent l'une après l'autre |

Les quatre partagent l'œuf `Assets/Eggs/Mystery` (`Egg` dans leur fiche).

### 3 quinquies. Bêtes-lames, animaux de la boutique (16 déc.)

Rareté **Exclusif**, hors de l'échelle. Elles n'apparaissent dans aucun couloir : seulement dans l'Œuf de lames (§9). Revenu : multiplicateur × revenu de base du **dernier biome débloqué** au moment de l'achat.

| Animal (`Id`) | Rang | Multiplicateur | Hauteur | Chance |
|---|---|---|---|---|
| Sanglier-hache (`AxeBoar`) | 5 | ×20 | 9 | 70 % |
| Faucon-sabre (`SaberFalcon`) | 6 | ×45 | 13 | 25 % |
| Ours aux mille épées (`ThousandSwordBear`) | 7 | ×150 | 14,5 | 5 % |

Les trois partagent l'œuf `Assets/Eggs/Blade` (acier fendu de rouge, épée plantée). La révélation les montre au Château (`Home`).

### 3 sexies. Animaux de l'event de Noël (doc 13)

Rareté **Exclusif**, hors de l'échelle. Ils ne sortent que des cadeaux du traîneau. Revenu : multiplicateur × revenu de base du biome. Les chances et les dates sont dans le doc 13 §2.

| Animal | Revenu | Hauteur | Description |
|---|---|---|---|
| Rouge-gorge à la couronne | × 8 | 6,4 | Boule brune au poitrail orange, couronne de houx à baies lumineuses et cloche ; il bondit et chante, sa couronne tourne autour de son cou |
| Oie-cadeau | × 12 | 8 | Oie sauvage dont le corps est un paquet à ruban ; le couvercle saute, un oison en sort et piaille, elle le fait rentrer et cacarde |
| Écureuil casse-noisette | × 18 | 10 | Petit soldat à shako, énorme mâchoire à dents carrées ; il lance sa noix, l'attrape entre ses dents et la broie |
| Tortue boule à neige | × 26 | 11 | Ancêtre à barbe de neige, un village allumé sous le dôme de verre de sa carapace ; elle secoue sa boule, se dresse et retombe en grondant |
| Bœuf-carillon | × 40 | 14 | Taureau de minuit qui porte un clocher enneigé sur le dos, une cloche à chaque corne ; il gratte le sol en soufflant, se cabre et mugit pendant que tout sonne |
| Élan-sapin | × 60 | 14 | Bois en sapins enneigés, ampoules allumées ; il pelle la neige avec ses bois, la jette en l'air et brame dessous |

### 3 septies. Animaux du boss du Nouvel An (doc 14)

Rareté **Exclusif**, hors de l'échelle. Ils ne sortent que de l'Œuf 2027, qui en donne **toujours un** : le total de chaque colonne fait 100 %. Les deux plus rares sont aussi garantis une fois, au moins en Or, même si on les a déjà eus par chance. Boss enfui : un des quatre premiers.

| Animal | Bronze | Argent | Or | Minuit | Garanti |
|---|---|---|---|---|---|
| Porc-épic fusées | 55 % | 42 % | 30 % | 20 % | — |
| Panda disco | 28 % | 30 % | 28 % | 24 % | — |
| Coq de l'aube | 11 % | 16 % | 21 % | 23 % | — |
| Cobra-sablier | 5 % | 9 % | 14 % | 18 % | — |
| Hibou-horloge | 1 % | 3 % | 5 % | 10 % | 10ᵉ victoire |
| Mini-Titan de Minuit | — | — | 2 % | 5 % | 25ᵉ victoire |

| Animal | Revenu | Hauteur | Description |
|---|---|---|---|
| Mini-Titan de Minuit | × 100 | 15 | Le boss en modèle réduit, posé sur deux bottes à griffes : heaume à cornes, couronne d'aiguilles, cadran noir sur la poitrine, cadran brisé dans le dos, épée levée ; deux coups d'épée, ses griffes claquent, il bondit, plante l'épée et quatre aiguilles géantes jaillissent du sol |
| Hibou-horloge | × 60 | 14 | Grand hibou indigo aux yeux électriques, cadran bloqué à minuit moins une sur le ventre, roue dentée derrière la tête, plumes en aiguilles de laiton ; il se tasse, minuit sonne, il s'ouvre d'un coup, décolle et ses éclairs tombent au sol |
| Cobra-sablier | × 20 | 14 | Cobra émeraude dressé, coiffe d'aiguilles de laiton, un sablier encadré sur la poitrine ; il hypnotise, se dresse, frappe d'un coup, puis retourne son sablier |
| Coq de l'aube | × 12 | 14 | Coq corail au torse bombé, soleil levant dans le dos, longues plumes roses et violettes ; il guette par à-coups, gratte le sol, se gonfle et chante, ailes ouvertes |
| Panda disco | × 7,5 | 15 | Panda violet debout, casque de musique et médaille « 27 », la boule de minuit à bout de bras ; il danse, se tasse, la lance et la rattrape |
| Porc-épic fusées | × 5 | 12 | Porc-épic magenta trapu, un fagot de fusées à la place des piquants, sangle « 27 » ; il s'arc-boute, cinq fusées partent l'une après l'autre et retombent à leur place |

## 4. Mutation et taille (valeurs de base, avant chance)

**Rééquilibrage du 17 déc. 2026, demande de Chouaib** : un animal énorme doit sortir plus souvent qu'un animal Rubis ou Diamant. Deux règles, vérifiées à toute chance par `RollTest` : MASSIVE sort plus que Rubis, GIGANTIC plus qu'Arc-en-ciel, COLOSSAL plus que Diamant ; et ce qui est plus rare rapporte plus.

| Mutation | Revenu | Proba |
|---|---|---|
| Aucune | ×1 | 75 % |
| Argent | ×1,5 | 17 % |
| Or | ×3 | 6,02 % |
| Rubis | ×8 | 1,4 % (1 sur 71) |
| Arc-en-ciel | ×16 | 0,5 % (1 sur 200) |
| Diamant | ×50 | 0,08 % (1 sur 1 250) |

**Sucre d'orge** : ×3 en plus de la mutation et de la taille, une fois par animal, contre 60 sucres d'orge à la machine du pôle Nord (event de Noël, doc 13 §6).

| Taille | Revenu | Échelle | Proba |
|---|---|---|---|
| Normal | ×1 | ×1 | 42 % |
| BIG | ×1,5 | ×1,25 | 28 % |
| LARGE | ×2 | ×1,5 | 16,8 % |
| HUGE | ×3 | ×1,8 | 8,5 % (1 sur 12) |
| MASSIVE | ×6 | ×3 | 3,3 % (1 sur 30) |
| GIGANTIC | ×12 | ×5 | 1,2 % (1 sur 83) |
| COLOSSAL | ×25 | ×8 | 0,2 % (1 sur 500) |

Lucky Slash : mutation Or 36 / Rubis 32 / Arc-en-ciel 27 / Diamant 5 ; taille HUGE 10 / MASSIVE 45 / GIGANTIC 30 / COLOSSAL 15.

**Malchance** (23 déc. 2026, `Rolls.Pity`) : chance = p + 0,6 × (malchance − 0,75), où la malchance est la somme des chances des prises ratées. Mêmes réglages pour tout, quelle que soit la chance :

| Chance de départ | Rien ne bouge pendant | Puis, à chaque prise | La moitié attend | 99 % attendent au plus | Le pire (20 000 essais) |
|---|---|---|---|---|---|
| 5 % | 15 prises | +3 points | 14 (comme avant) | 29 (avant : 90) | 36 |
| 2 % | 38 prises | +1,2 point | 35 (comme avant) | 61 (avant : 228) | 73 |

Les très longues attentes disparaissent, donc ces raretés tombent un peu plus souvent au total. Effet mesuré par le simulateur : une partie complète va environ 4 % plus vite (Paradis en 22 h 44 au lieu de 23 h 36 pour le profil normal).

Effet de la chance (renormalisation de tout le tableau) :

| L | Aucune mutation | Taille Normal | Revenu moyen par capture vs L = 1 |
|---|---|---|---|
| 1 | 75 % | 42 % | ×1 |
| 8 | 64 % | 30 % | ×1,2 |
| 150 | 46 % | 17 % | ×1,6 |

Avec les dés de chaque lame, en moyenne :

| Lame | Rubis | Arc-en-ciel | Diamant | HUGE | MASSIVE | GIGANTIC | COLOSSAL |
|---|---|---|---|---|---|---|---|
| 1 | 1,7 % | 0,6 % | 0,10 % | 9,4 % | 3,7 % | 1,3 % | 0,22 % |
| 9 | 3,2 % | 1,1 % | 0,18 % | 12,3 % | 4,8 % | 1,7 % | 0,29 % |
| 25 | 5,0 % | 1,8 % | 0,28 % | 14,2 % | 5,5 % | 2,0 % | 0,33 % |

## 5. Lames

Progression : du couteau de poche à des armes de légende. Chaque lame s'inspire d'un **archétype** du manga et de la pop culture (le katana de feu, l'épée géante, la faux spectrale…) mais avec un **nom, une silhouette et des couleurs originaux** (règles dans `03-art-bible.md` §4 bis). Visuels et VFX de chaque lame : `07-cinematique-vfx-sfx.md` §3 bis.

La lame donne **les dés** et **le style de l'attaque** (set, technique signature). Elle n'a plus de dégâts.

**Liste : 25 armes en 7 catégories** (décision du 4 déc.). La catégorie fixe les mouvements : toutes les armes d'une catégorie partagent la chorégraphie d'entraînement et le set d'attaque en biome ; elles ne diffèrent que par leur modèle, leurs couleurs et leurs effets. **Échelle des 25 refaite le 7 déc.** (prix et dés laissés au choix de Claude par Chouaib) : une marche de prix et de dés par arme, du Couteau de poche au Croc du Wyrm Ancien. Les lames déjà achetées restent acquises.

| # | Id | Arme | Archétype | Catégorie | Rareté | Prix | Dés | Technique (palier 3+) |
|---|---|---|---|---|---|---|---|---|
| 1 | `PocketKnife` | Couteau de poche | Couteau basique | Couteau | Commun | départ | 1 normal | Entaille blanche |
| 2 | `HunterKnife` | Couteau du chasseur | Couteau de survie | Couteau | Commun | 50 | 1 or | Double entaille en X |
| 3 | `LumberHatchet` | Hachette du bûcheron | Hachette | Hache | Commun | 300 | 1 or + 1 normal | Coup du bûcheron |
| 4 | `BushMachete` | Machette de brousse | Machette | Machette | Commun | 1,5K | 2 or | Pluie de feuilles |
| 5 | `DojoBokken` | Bokken du dojo | Sabre d'entraînement en bois | Katana | Peu commun | 9K | 2 or + 1 normal | Onde de choc du dojo |
| 6 | `ShadowKunai` | Kunaï de l'Ombre | Kunaï | Couteau | Peu commun | 40K | 3 or | Pas de l'ombre |
| 7 | `RidgeKukri` | Kukri des Crêtes | Kukri | Machette | Peu commun | 250K | 3 or + 1 normal | Taille des crêtes |
| 8 | `SilverWakizashi` | Wakizashi d'argent | Sabre court de samouraï | Katana | Peu commun | 1,2M | 4 or | Dégainage éclair |
| 9 | `EmberFang` | Croc de Braise | Katana de feu | Katana | Rare | 6M | 1 arc-en-ciel + 3 or | Cercle de feu |
| 10 | `NorthAxe` | Hache du Nord | Hache barbue | Hache | Rare | 350M | 1 AEC + 3 or + 1 normal | Avalanche |
| 11 | `TideEdge` | Lame des Marées | Katana d'eau (vagues d'estampe) | Katana | Rare | 15B | 1 AEC + 4 or | Grande vague |
| 12 | `LunarSickle` | Serpe Lunaire | Petite faux en croissant | Faux | Rare | 700B | 2 AEC + 3 or | Chute de lune |
| 13 | `IronCleaver` | Fendoir de Fer | Première épée géante | Épée géante | Rare | 30T | 2 AEC + 3 or + 1 normal | Séisme de fer |
| 14 | `TitanCleaver` | Couperet du Titan | Épée géante plus grande que le héros | Épée géante | Épique | 1,2Qa | 2 AEC + 4 or | Fente du sol |
| 15 | `ThunderRail` | Rail du Tonnerre | Lame de foudre | Katana | Épique | 50Qa | 3 AEC + 3 or | Ruée éclair |
| 16 | `ColossusAxe` | Bipenne du Colosse | Hache à double tranchant | Hache | Épique | 2Qi | 3 AEC + 3 or + 1 normal | Tourbillon colossal |
| 17 | `VolcanoSplitter` | Tranche-Volcan | Machette de lave | Machette | Épique | 80Qi | 3 AEC + 4 or | Éruption |
| 18 | `SpectralScythe` | Faux Spectrale | Faux de faucheur | Faux | Légendaire | 3,5Sx | 4 AEC + 3 or | Moisson |
| 19 | `FrostEmberTwins` | Jumelles Givre-Braise | Double lame (glace + feu) | Doubles lames | Légendaire | 150Sx | 4 AEC + 3 or + 1 normal | Croix élémentaire |
| 20 | `WindFangs` | Crocs du Vent | Doubles lames de vent | Doubles lames | Légendaire | 5Sp | 4 AEC + 4 or | Cyclone |
| 21 | `PrismBlade` | Lame Prisme | Lame d'énergie cristalline | Katana | Mythique | 200Sp | 6 AEC + 2 or | Réfraction |
| 22 | `VoidRender` | Déchireuse du Néant | Lame noire qui fend l'espace | Épée géante | Mythique | 8Oc | 8 AEC | Brèche |
| 23 | `Starforged` | Forgée-des-Étoiles | Épée céleste / constellations | Katana | Cosmique | 300Oc | 2 void + 6 AEC | Pluie de météores |
| 24 | `EclipseAxe` | Hache d'Éclipse | Hache céleste | Hache | Cosmique | 12No | 4 void + 4 AEC | Éclipse totale |
| 25 | `ElderWyrmFang` (Id gardé pour les sauvegardes) | Ailes du Paradis / Wings of Paradise | Épée céleste blanche et or, à quatre ailes et auréole (refaite le 16 déc., avant : Croc du Wyrm Ancien) | Épée géante | Divin | 15Dc | 8 void | Jugement céleste |

(AEC = arc-en-ciel.) **Prix** (refaits le 17 déc., §12) : quatre lames en Prairie, deux en Savane, trois en Jungle, puis une par biome, la dernière au Paradis. Chaque prix suit le revenu du biome où la lame s'achète. **Dés** : chaque lame ajoute un dé ou en améliore un (normal → or → arc-en-ciel → void), 8 dés au plus ; la chance moyenne (produit des moyennes des faces) monte à chaque marche. Les dés glitch restent réservés aux dés bonus achetés (§9). **Les 25 lames sont en vente** (demande de Chouaib du 17 déc. 2026, avant sa session de test ; avant : 6 dans la V0). Les prix des 19 nouvelles n'ont pas encore été essayés par de vrais joueurs. Croc de Braise est la première « wow » et doit être la récompense de la Jungle. Les épées géantes reprennent l'archétype de l'épée colossale de manga, **jamais** la plaque de fer brute reconnaissable ni son nom (doc 03 §4 bis) : profil de couperet, encoches, garde massive.

**Modèles** : les 25 armes sont modélisées (10 déc.), dans `ReplicatedStorage/Assets/Blades`. Toutes sont en vente (`V0 = true` dans `Config/Blades`).

**Catégories** (`Category` dans `Config/Blades`) : `Knife` (Couteau), `Machete` (Machette), `Axe` (Hache), `Katana`, `Greatsword` (Épée géante), `Scythe` (Faux), `Dual` (Doubles lames).

### Deux familles de mouvements, à ne jamais mélanger

| | **Entraînement (hub)** | **Attaque en biome (capture)** |
|---|---|---|
| Rôle | Gagner de la Range en rythme, pendant des minutes | Conclure une capture, une fois |
| Durée | Boucle sans fin de phrases de 2 à 5 s, sans pause | Une attaque de 1,8 à 5,6 s selon le palier |
| Cible | Le mannequin à 7 studs sur son rail | Un animal au hasard dans le canyon |
| Départ | Au contact du mannequin ; chaque phrase enchaîne sur la suivante | Lame lancée (Lancer) ou chute du ciel (Sniper) |
| Technique signature | Jamais (elle reste rare) | Paliers 3 et 4 |
| Caméra | Un cadrage différent toutes les 2 phrases, surtout de côté, dérive lente, zooms aux impacts, s'ouvre pendant les ruées | Plans de cinéma, tours, ralentis |
| VFX | Traînée et croissants à la couleur de la lame, finitions, cubes, silhouettes, braises | Effet complet de la lame |

**Set d'attaque en biome** (un par catégorie) : 3 coups, 1 combo, 1 pose de technique, 1 idle en main, une variante **aérienne** (Sniper) et une variante **lame lancée** (Lancer).

**Set d'entraînement** (un par catégorie, détail et timings : doc 07 §1 E) :
- **Entrée** (~1 s, il bondit sur le mannequin pendant que celui-ci recule) ;
- **3 phrases** tirées au hasard, jamais deux fois la même de suite, chacune commence et finit au contact du mannequin, par une finition ;
- **aucune pause** : jamais plus de 0,5 s entre deux coups d'une phrase ; plus de geste de style sans coup (16 déc.) ;
- **montée avec la série** : phrases de base à x1, variante plus longue dès x1,05 (1 min), la plus folle dès x1,1 (2 min) (« +X » dorés) ;
- **bulle x2 ou x3** : 2 ou 3 coups doublés ou triplés, joueur recouvert de violet ou d'orange (`Choreo.BoostLooks`), chorégraphie jouée deux fois plus vite (`Choreo.BoostSpeed`) ;
- **sortie** au clic sur QUITTER : immédiate, même en plein coup (décision du 12 déc. ; avant, l'arme était d'abord rangée, 1,3 à 1,8 s).

Les 7 sets d'entraînement (phrases détaillées : doc 07 §1 E) :
- **Couteau** (prise inversée, il ne tient pas en place) : rafale, traversée, rafale dans le dos, traversée, lame plantée ; lame lancée et plantée, arrachée en passant, salto de retour ; d'un côté à l'autre, passage au ras du sol. Dès x1,1 : traversées et saltos de tous les côtés, rafale de huit.
- **Machette** (brute de jungle) : taillades larges qui tournent autour du mannequin, hachoir ; passage au ras du sol, montante de l'autre côté, retraversée ; deux tours lame tendue, hachoir. Dès x1,1 : trois tours en l'air, traversées, hachoir.
- **Hache** (la cognée, et la hache qui tourne autour du mannequin) : il l'abat des deux côtés, l'arrache, saute et cogne ; la hache fait deux tours du mannequin pendant qu'il donne un coup de pied, cueillie, cognée ; traversée, cognée dans le dos, retour par les airs. Dès x1,1 : hache en orbite, toupie en l'air, salto, cognée.
- **Katana** (l'éclair) : six coupes liées qui tournent autour de lui, la dernière tombe du ciel ; quatre traversées ; il rengaine en glissant en arrière pendant que les coupes éclatent, puis dégaine ; tour complet, salto, traversée. Dès x1,1 : tours en l'air, six traversées, pluie de coupes, dégainage.
- **Épée géante** (le poids : chaque coup lance le suivant) : fauchage, retour, montant qui le soulève, l'épée s'abat ; deux tours emportés, elle finit dans le mannequin ; il traverse lame traînante, se retourne et abat, retraverse. Dès x1,1 : toupie en l'air, salto, quatre abattus.
- **Faux** (rotation et allonge) : balayages croisés, la pointe soulève, puis tombe ; hélice de deux tours, la lame accroche à chaque passage ; salto au-dessus de son épaule, fauchée dans le dos. Dès x1,1 : quatre tours en l'air, voltiges, moisson.
- **Doubles lames** (rythme et acrobaties) : tambour gauche-droite autour de lui, croix ; vrille, les deux lames tranchent à chaque demi-tour ; saltos aller et retour par-dessus son épaule. Dès x1,1 : la vrille reste en l'air sur lui, saltos, rafale.

Les gains restent comptés par le serveur (un coup toutes les 0,45 s, sans changement d'économie) : le client les garde et affiche le « +X » cumulé au prochain impact de la chorégraphie.

## 6. Lancement (`Config/Launch`)

| Clé | Valeur | Rôle |
|---|---|---|
| `Gauge.Max` | 25 | Fin de la jauge |
| `Gauge.PowerMax` | 20 | Valeur qui donne 100 % de la Range |
| `Gauge.SweepTime` | 1,2 s | Aller simple 0 → 25 hors zone exceptionnelle |
| `Gauge.ExceptionalWidth` | 0,12 | Part de la hauteur de la barre occupée par 20 → 25 |
| `Gauge.ExceptionalSpeed` | 1,6 | Vitesse du curseur dans cette zone (×) |
| `Gauge.MaxPressAge` | 1 s | Âge maximal de l'heure d'appui envoyée par le client ; au-delà, le serveur l'estime (28 déc.) |
| `Exceptional.LuckMult` | 2 | Multiplie L |
| `Exceptional.DistanceMult` | 1,15 | Multiplie la Range, plafonné au dernier biome débloqué |
| `Rebound.Chance` | 0,25 | Probabilité qu'un lancer propose le REBOND |
| `Rebound.Window` | 2,0 s | Temps pour appuyer |
| `Rebound.DistanceMult` | 1,10 | Distance en plus si réussi, même plafond |
| `Sniper.FocusSeconds` | 7 s | Durée de la lente avancée du point de vue pendant la visée (elle ne limite plus le choix, 17 déc.) |
| `Sniper.AimIdleSeconds` | 180 s | Visée laissée sans tir ni annulation : annulée d'office (retour au hub, sans capture) |
| `Wall.Ahead` | 16 studs | Le mur rouge, après le point d'arrivée à pleine puissance : au-delà, un animal est trop loin |
| `Wall.Slack` | 4 studs | Marge du serveur sur cette limite |
| `Ambient.Flow` | 0,34 | Animaux qui sortent par seconde de chaque paire de portes (en voulant sortir : jamais deux identiques à la suite) |
| `Sniper.TimeoutPick` | `"Uniform"` | Animal verrouillé devenu invalide : animal au hasard parmi ceux à portée devant le joueur |
| `Sniper.AimAssistPx` | 80 | Rayon de l'aimant de visée (mobile, manette), en px à 1080p |
| `Sniper.PcHitboxScale` | 1,5 | Agrandissement de la zone de clic sur PC |
| `ShowTiers.Blades` | 5 | Un palier de spectacle de plus toutes les 5 lames (`02` §8, 17 déc.) |
| `ShowTiers.Weak` | 15 | Jauge arrêtée avant 15 : un palier de moins ; EXCEPTIONNEL : un de plus |
| `ShowTiers.EventRarities` | Météo, Mystère | Toujours le palier 5 |

## 7. Mannequins d'entraînement (`Config/Dummies`)

Un mannequin par plot, amélioré sur place (voir `02` §11). Les noms sont des **propositions**. Les matières de base (paille, bois, pierre) sont génériques et se retrouvent aussi chez Snipe ; la suite (bambou, golem, armure de dojo, cristal, automate, magma) est la nôtre, sans Chevalier, Pirate, Or, Bonbon, Glace ni Corail.

| # | Id | Mannequin | Prix | Range par coup | Réaction au coup | Sert à passer de… à… |
|---|---|---|---|---|---|---|
| 1 | `StrawBale` | Botte de paille | 1 | +1 | Brins de paille | Prairie → Savane |
| 2 | `WoodenDummy` | Mannequin de bois | 100 | +2 | Copeaux | Prairie → Savane |
| 3 | `BambooPost` | Poteau de bambou | 2K | +5 | Bambou qui plie + feuilles | Savane → Jungle |
| 4 | `StoneGolem` | Golem de pierre | 12K | +9 | Éclats de pierre | Savane → Jungle |
| 5 | `DojoArmor` | Armure de dojo | 90K | +14 | Étincelles métal | Jungle → Désert |
| 6 | `CrystalTotem` | Totem de cristal | 700K | +20 | Éclats de cristal | Jungle → Désert |
| 7 | `BronzeAutomaton` | Automate de bronze | 22M | +26 | Engrenages + vapeur | Désert → Toundra |
| 8 | `MagmaGolem` | Golem de magma | 200M | +37 | Braises | Désert → Toundra |
| 9 | `AncientColossus` | Colosse des ruines | 3B | +50 | Éclats de pierre | Toundra → Marais |
| 10 | `JadeGuardian` | Gardien de jade | 20B | +100 | Éclats de cristal | Toundra → Marais |
| 11 | `LivingSarcophagus` | Sarcophage vivant | 120B | +150 | Brins (bandelettes) | Marais → Récif |
| 12 | `SunIdol` | Idole solaire | 800B | +300 | Éclats de bronze | Marais → Récif |
| 13 | `CloudSentinel` | Sentinelle des nuages | 5T | +450 | Éclats de pierre | Récif → Volcan |
| 14 | `StormGriffin` | Griffon de tempête | 35T | +900 | Éclats de pierre | Récif → Volcan |
| 15 | `ThunderGolem` | Golem de foudre | 250T | +1,2K | Éclats de cristal | Volcan → Ruines antiques |
| 16 | `SkyTitan` | Titan céleste | 1,5Qa | +2,5K | Étincelles métal | Volcan → Ruines antiques |
| 17 | `ShadowWraith` | Spectre d'ombre | 10Qa | +4K | Éclats de cristal | Ruines antiques → Cimes célestes |
| 18 | `Gargoyle` | Gargouille | 60Qa | +8K | Éclats de pierre | Ruines antiques → Cimes célestes |
| 19 | `AbyssDemon` | Démon de l'abîme | 400Qa | +20K | Braises | Cimes célestes → Royaume d'ombre |
| 20 | `VoidReaper` | Faucheur du vide | 2,5Qi | +35K | Étincelles métal | Cimes célestes → Royaume d'ombre |
| 21 | `MeteorGolem` | Golem météore | 15Qi | +50K | Braises | Royaume d'ombre → Cosmos |
| 22 | `NebulaTotem` | Totem nébuleuse | 100Qi | +100K | Éclats de cristal | Royaume d'ombre → Cosmos |
| 23 | `StarWarden` | Gardien stellaire | 600Qi | +200K | Étincelles métal | Cosmos → Château |
| 24 | `PlanetColossus` | Colosse planétaire | 4Sx | +350K | Éclats de pierre | Cosmos → Château |
| 25 | `BlackHoleIdol` | Idole du trou noir | 25Sx | +800K | Éclats de cristal | Château → Japon féodal |
| 26 | `InfinityTitan` | Titan de l'infini | 200Sx | +1,5M | Éclats de cristal | Château → Japon féodal |
| 27 | `KrakenLord` | Seigneur kraken | 1Sp | +3,5M | Brins | Japon féodal → Repaire des pirates |
| 28 | `GhostHelmsman` | Timonier fantôme | 7Sp | +7M | Copeaux | Japon féodal → Repaire des pirates |
| 29 | `CakeColossus` | Gâteau colossal | 40Sp | +12M | Brins | Repaire des pirates → Royaume des bonbons |
| 30 | `SundaeQueen` | Reine Sundae | 250Sp | +25M | Éclats de cristal | Repaire des pirates → Royaume des bonbons |
| 31 | `FossilTyrant` | Tyran fossile | 1,5Oc | +80M | Bambou | Royaume des bonbons → Vallée des dinosaures |
| 32 | `HornedTitan` | Titan cornu | 10Oc | +150M | Éclats de pierre | Royaume des bonbons → Vallée des dinosaures |
| 33 | `NeonOni` | Oni néon | 60Oc | +300M | Étincelles métal | Vallée des dinosaures → Ville néon |
| 34 | `HoloHydra` | Hydre holographique | 400Oc | +600M | Éclats de cristal | Vallée des dinosaures → Ville néon |
| 35 | `EmberPhoenix` | Phénix des braises | 2No | +1,5B | Braises | Ville néon → Enfer |
| 36 | `InfernalKing` | Roi de la fournaise | 15No | +3B | Étincelles métal | Ville néon → Enfer |
| 37 | `SolarLion` | Lion solaire | 80No | +6B | Éclats de pierre | Enfer → Paradis |
| 38 | `WorldMaker` | Faiseur de mondes | 600No | +12B | Éclats de cristal | Enfer → Paradis |

Niveaux 9 à 26 (décision du 7 déc., proposés par Claude, validés par Chouaib) : plus le niveau monte, plus le mannequin est spectaculaire. Niveaux 1 à 8 : matières seules ; dès le 9 : parties lumineuses (Neon) ; dès le 17 : aura de particules ; dès le 21 : pièces animées (anneaux, orbites, disque qui tourne). L'aura est posée par le serveur avec le modèle (`Config/Dummies.Auras`, un ou plusieurs émetteurs par mannequin, sur une boîte invisible un peu plus grande que le corps). Les pièces animées sont un mesh à part du modèle (`Config/Dummies.Spinners`) qui tourne autour de l'axe vertical du mannequin, ou face à nous autour de son propre centre (golem météore : boules de feu en orbite ; totem nébuleuse : cristaux en orbite ; gardien stellaire : étoile derrière la tête ; colosse planétaire : anneau incliné et lunes ; idole du trou noir : disque d'accrétion ; titan de l'infini : signe infini dans le dos et trois anneaux de cristaux, dont un à rebours). Les 26 mannequins sont modélisés (`tools/stud/dummies.py`, `BUILDERS`). Les sons d'impact réutilisent les matières existantes.

Niveaux 27 à 38 (décision du 12 déc., modèles validés par Chouaib) : deux par biome, du Repaire des pirates au Paradis, nettement plus spectaculaires que les 26 premiers (`tools/stud/dummies_epic.py`, `dummies_epic2.py`, `dummies_epic3.py`, `BUILDERS` puis `finish()`) : silhouettes vivantes, grande pièce dans le dos, un à trois groupes qui tournent. Le dernier, le Faiseur de mondes, fait tourner autour de lui les 20 biomes du jeu en îles miniatures. Les thèmes pirate et bonbon, écartés plus haut pour les premiers niveaux, reviennent ici parce que ce sont nos biomes ; les personnages sont à nous. Gains et prix refaits avec les autres le 17 déc. (§12).

Les mannequins 1 à 26 ont la même taille (6 studs, un peu plus grands que le personnage ; `Dummies.Height`, décision du 5 déc.) pour que tous les sets d'attaque les touchent au même endroit ; les 27 à 38 ont la leur (champ `Height`, 7,5 à 9 studs, décision du 12 déc.), car leurs ornements dépassent beaucoup du corps, et seul un pilier invisible au milieu (`Dummies.CoreSize`) arrête les joueurs ; seuls le modèle et le son d'impact changent.

**Prix et gains refaits le 17 déc. 2026** (§12) : deux mannequins par biome. Les niveaux 2n − 1 et 2n s'achètent dans le biome n et mènent au suivant. Avant, les prix montaient de ×2,2 par niveau quand le revenu monte de ×30 par biome : dès le Volcan, tous les mannequins étaient presque gratuits. Les gains ne sont plus calés sur Snipe For Animals.

Coups **automatiques** : 1 toutes les 0,45 s (`Dummies.StrikeInterval`), comptés par le serveur.

Série (`Dummies.Streak`, demande de Chouaib du 17 déc.) : `Start = 1`, `Step = 0,05`, `StepSeconds = 60`, `Max = 2`, soit +0,05 par minute et **×2 après 20 minutes**. Remise à ×1 en quittant. Avant : ×3 en 3 min 20, trop fort.

Ordre de grandeur avec le Mannequin de bois (+2) : 1 min ≈ 133 coups ≈ 267 de Range. Boosts :
- ~~x2 coffre gratuit~~ (il donne un œuf et de l'argent, §8 bis) ;
- x2 game pass ;
- **x2 bulle d'entraînement** : double les 2 ou 3 coups suivants, joués deux fois plus vite ; première bulle 7 s après le début de la séance, puis une toutes les 7 s, visible 3 s (`Dummies.Bubble`) ; **une bulle sur quatre est une x3** (après trois x2, cliquées ou non) : gains triplés sur 2 ou 3 coups, visible 1,5 s (décision du 12 déc.) ;
- +% trails.

**Les 38 mannequins sont en vente** (demande de Chouaib du 14 déc. 2026 ; avant : 1 à 4 dans la V0).

## 8. Plot et revente

| Niveau | Base (`Config/Plot.Levels`) | Animaux | Longueur | Prix |
|---|---|---|---|---|
| 1 | Enclos | 8 | 38 | de départ |
| 2 | Ranch | 10 | 46 | 80K |
| 3 | Manoir | 12 | 54 | 20B |
| 4 | Palais | 14 | 62 | 60Qa |
| 5 | Sanctuaire céleste | 16 | 70 | 7Sp |

Longueur en studs, du portillon au fond (largeur : 38 partout). Chaque niveau s'agrandit **vers l'arrière**, sur l'herbe laissée libre derrière les bases (23 déc., demande de Chouaib) ; la façade ne bouge pas.

Places relevées sur le jeu de référence (14 déc. 2026) ; rien trouvé au-delà de 16. Prix refaits le 17 déc. pour suivre notre revenu (§12) ; avant, les siens : 20K, 40M, 50B, 50T, tous payés en quelques minutes.

Revente : `Plot.SellSeconds = 60`, soit 60 s du revenu de l'animal (mutation et taille comprises).

## 8 bis. Quêtes du jour et coffres (`Config/Quests`, `Config/FreeChest`)

Objectifs par coffre (1 bois, 2 argent, 3 or, 4 dragon) :

| Sorte | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| Animaux capturés | 2 | 5 | 9 | 15 |
| …dans son dernier biome | 2 | 4 | 7 | 12 |
| …de la rareté de ce rang dans ce biome, ou mieux | 1 × rang 2 | 2 × rang 3 | 2 × rang 4 | 1 × rang 5 |
| Jauge exceptionnelle | 1 | 2 | 4 | 6 |
| Captures en Sniper | 1 | 3 | 5 | 8 |
| Animaux mutés | 1 | 2 | 3 | 5 |
| Taille, ou plus grand | 2 Gros | 2 Large | 4 Large | 2 Énorme |
| Range : secondes d'entraînement avec son mannequin | 45 | 120 | 240 | 420 |
| Bulles | 2 | 5 | 10 | 16 |
| Argent : secondes de son revenu | 120 | 300 | 600 | 1 200 |
| Ventes | 1 | 3 | 6 | 10 |

Argent d'un coffre : le plus grand de trois montants, des minutes de son revenu, des secondes du revenu de base de son dernier biome, un minimum.

| Coffre | Minutes de revenu | Secondes du biome | Au moins | En plus |
|---|---|---|---|---|
| 1 Bois | 8 | 120 | 500 | — |
| 2 Argent | 8 | 120 | 1 500 | Range : 15 % de l'écart entre son biome et le suivant |
| 3 Or | 15 | 240 | 4 000 | 1 Lucky Slash |
| 4 Dragon | 25 | 480 | 10 000 | Œuf : rangs 4 à 7 de son dernier biome (50 / 34 / 15 / 1 %), Large à Massif, muté 7 fois sur 10 |
| Gratuit | 15 | 300 | 2 500 | Œuf : rangs 3 à 5 (45 / 35 / 20 %), Gros à Énorme, muté 2 fois sur 3 |

Le gain hors ligne ne compte pas dans la quête d'argent. L'animal d'un œuf ne montre pas de cote : il n'a pas été tiré comme une capture.

## 8 ter. La flamme du jour (`Config/Daily`, contenu dans `Config/Quests`, `Eggs`)

Un œuf par jour, tiré dans le dernier biome du joueur. L'œuf suit le jour de la flamme ; un grand œuf passe avant les autres.

| Jour | Œuf | Rangs 4 / 5 / 6 / 7 | Mutation | Taille | Au moins (part du revenu de la base) |
|---|---|---|---|---|---|
| 1, 2 | `FlameSpark` | 50 / 38 / 12 / 0 % | Or 75, Rubis 20, Arc-en-ciel 5 % | Large 60, Énorme 40 % | 20 % |
| 3, 4 | `FlameWarm` | 42 / 42 / 16 / 0 % | Or 62, Rubis 30, Arc-en-ciel 8 % | Large 50, Énorme 50 % | 20 % |
| 5 à 14 | `FlameHot` | 32 / 45 / 22 / 1 % | Or 49, Rubis 38, Arc-en-ciel 12, Diamant 1 % | Large 35, Énorme 55, Massif 10 % | 22 % |
| 15 et plus | `FlameWild` | 25 / 45 / 28 / 2 % | Or 33, Rubis 48, Arc-en-ciel 17, Diamant 2 % | Large 20, Énorme 60, Massif 20 % | 25 % |
| tous les 7 | `FlameGiant` | 40 / 40 / 18 / 2 % | Rubis 80, Arc-en-ciel 17, Diamant 3 % | Énorme 70, Massif 30 % | 30 % |
| tous les 14 | `FlameRainbow` | 30 / 45 / 22 / 3 % | **Arc-en-ciel** | Énorme 70, Massif 30 % | 35 % |
| tous les 30 | `FlameDiamond` | 0 / 60 / 35 / 5 % | **Diamant** | Énorme 60, Massif 40 % | 40 % |

« Au moins » (`Worth`, 23 déc.) : si l'animal tiré rapporte moins que cette part du revenu des animaux posés, sa taille et sa mutation montent d'un cran chacune son tour, sans dépasser MASSIVE et Arc-en-ciel (GIGANTIC pour les grands œufs, Diamant pour celui du jour 30). Un meilleur tirage n'est jamais baissé.

**Bonus d'argent et de Range** (`Daily.Bonus`), sur le revenu des animaux posés et les gains d'entraînement : jour 2 +10 %, jour 3 +15 %, jour 5 +20 %, jour 7 +30 %, jour 14 +40 %, jour 30 +50 %. Il se multiplie avec les passes.

## 9. Monétisation (`Config/Products`)

Liste validée par Chouaib le 16 déc. : 2 passes et 25 produits (33 depuis les 8 baies du 17 déc.), prix calés sur Snipe For Animals. **Vente ouverte** le 16 déc. (`Products.Open`) : tout le monde paie, testeurs compris ; dans Studio, Roblox simule le paiement. Œuf de lames en vente aussi, prix validés par Chouaib : 79, 199 et 599 Robux pour 1, 3 et 10. Icônes des passes : `tools/ui/pass_icons.py`.

**Passes** (pour toujours)

| Pass | R$ | Effet |
|---|---|---|
| x2 Argent | 99 | revenu des animaux posés ×2 |
| x2 Range | 149 | gains d'entraînement ×2 |

**Dans la boutique**

| Produit | R$ | Effet |
|---|---|---|
| Lucky Slash x1 / x3 / x10 | 15 · 39 · 119 | prochaine prise au moins Or et Énorme |
| Argent S / M / L / XL | 24 · 59 · 79 · 199 | 10, 50, 120, 400 min du revenu actuel ; au moins 50K, 100K, 500K, 1M |
| Range S / M / L | 39 · 99 · 179 | 20, 50, 100 % du seuil du prochain biome |
| Baie Or / Arc-en-ciel / Diamant / Massive | x1 : 5 · 9 · 15 · 9 ; x3 : 12 · 24 · 39 · 24 | chances de cette mutation (ou de MASSIVE) x2 pour la prochaine capture (`Config/Berries`, 17 déc., à la place des dés : prix choisis par Alexandre, Massive au prix de l'Arc-en-ciel en attendant son avis) |
| Cadeau x2 Argent / x2 Range | 99 · 149 | le pass, à un joueur du serveur |

**Au bon moment** (`Products.Moments`)

| Produit | R$ | Quand | Effet |
|---|---|---|---|
| Pack de départ | 49 | à partir de la 8ᵉ prise, pendant 24 h, une fois | 1 Lucky Slash, 1 dé Or (montré comme un « rouleau en or »), x2 Range 15 min |
| Mutation +1 | 49 | prise à 1 sur 1 000 ou mieux, en main devant la base | mutation suivante, jusqu'à Arc-en-ciel (Diamant ne s'achète pas) |
| Jumeau | 99 | prise à 1 sur 10 000 ou mieux, en main | un deuxième animal identique |
| Ticket | 49 | sur la bande de lancement | le prochain lancer arrive dans le biome suivant ; une fois par biome |
| x2 Range 15 min | 29 | après 2 min d'entraînement | compte le temps de jeu ; s'ajoute au temps restant ; ×4 avec le pass |
| Hors ligne x2 | 39 | panneau « WELCOME BACK! » | double le gain hors ligne |
| 4 nouveaux coffres | 29 | les 4 coffres du jour sont ouverts | une nouvelle série de quêtes |

**Produits retirés le 23 déc. 2026** (demande de Chouaib : trop d'offres ; `Retired = true` dans `Config/Products`) : Dé Or, Dé Arc-en-ciel, Appât, Grand appât, Rappel, Changer une quête (le changement gratuit par jour reste). Le jeu ne les propose plus et refuse de les vendre ; ils restent dans la liste pour livrer un reçu ou un crédit en retard. Mutation +1 et Jumeau attendent une prise dix fois plus rare qu'avant : leurs boutons revenaient plus d'une prise sur trois.

**Règles**
- Jamais d'argent pris pour rien : un achat payé trop tard (animal vendu, événement fini…) devient un **crédit**, utilisé gratuitement par le même bouton.
- **Hasard payant** : tout achat dont le résultat est tiré au sort a un bouton **ODDS** qui donne chaque résultat en %, calculé par `Shared/Odds` avec les mêmes chiffres que le tirage. Il est bloqué dans les pays où Roblox l'interdit (`ArePaidRandomItemsRestricted`).
- Dés : plus vendus depuis le 17 déc. (remplacés par les baies). Les produits Dé Or et Dé Arc-en-ciel restent dans `Config/Products` pour livrer un reçu ou un crédit en retard ; les dés déjà achetés restent dans les sauvegardes.
- Pas de pass « Auto-Slash » (plus de spam-clic) ni « Cinématiques rapides » (PASSER est gratuit). « Rebond garanti » devient l'événement météo **Vent arrière** (`02` §14).

**Œuf de lames** (`Products.Eggs.Blade`, tout en haut de la boutique) : x1 79, x3 199, x10 599. Prix de Snipe, **à valider** : ces trois produits ne sont pas dans la liste validée.
- Espèces : Sanglier-hache 70 %, Faucon-sabre 25 %, Ours aux mille épées 5 % (§3 quinquies).
- Mutations : aucune 50 %, Argent 22 %, Or 17 %, Rubis 7 %, Arc-en-ciel 3,5 %, Diamant 0,5 %. Tailles : Normal 30 %, Big 28 %, Large 20 %, Huge 13 %, Massive 9 % (refaites le 17 déc., même revenu moyen). Chiffres proposés par Claude, affichés par ODDS.
- Tirage par le serveur (`OfferMath.hatch`), un œuf à la fois ; les animaux sont dans le sac avant l'éclosion, donc rien ne se perd si le joueur part.

**Œufs de mutation** (`Products.Eggs.Rainbow` et `.Diamond`, 23 déc., demande de Chouaib) : Arc-en-ciel x1 79, x3 199 ; Diamant x1 199, x3 499. Prix et chances proposés par Claude, validés par Chouaib le 23 déc.. En vente dès la prochaine publication : quatre produits créés sur Roblox, modèles importés dans la place.
- Mutation : toujours celle de l'œuf. Espèces : les quatre plus rares du biome le plus loin que sa Range ouvre, rang 4 45 %, rang 5 33 %, rang 6 17 %, rang 7 5 % (`Ranks`, `OfferMath.species`).
- Tailles : Large 25 %, Huge 35 %, Massive 25 %, Gigantic 12 %, Colossal 3 %.
- Force : en moyenne ×620 (Arc-en-ciel) et ×1 940 (Diamant) le revenu de base du biome, soit ×8 et ×10 par Robux. Un Lucky Slash fait plus par Robux, mais ne garantit ni la mutation ni un animal rare. Un biome plus loin vaut ×30 : l'œuf aide, il ne remplace pas la progression.
- Modèles : `tools/stud/mutation_eggs.py` (`Assets/Eggs/RainbowEgg` et `DiamondEgg`). Leur attribut `ShellHeight` vaut 10 au lieu de 8 (7e valeur de `import-eggs.lua`) : ils sont plus hauts que les autres, et la bande noire coupait leur sommet à l'éclosion. C'est l'œuf acheté qu'on voit éclore, pas celui de l'espèce.

## 10. Sauvegarde (ProfileStore)

Nom du DataStore : `PlayerData_v2` (`DataService`). Remise à zéro générale le 12 déc., avec les nouveaux seuils de Range ; les anciennes sauvegardes restent intactes sous `PlayerData_v1`.

```lua
{
  Cash = 15, Range = 0, TotalRangeTrained = 0,
  BladeOwned = { "PocketKnife" }, BladeEquipped = "PocketKnife",
  ExtraDice = { Gold = 0, Rainbow = 0, Void = 0, Glitch = 0 },
  DummyLevel = 0,                     -- 0 = pas encore de mannequin, 1 = StrawBale… (amélioré sur place, un seul à la fois)
  PlotSlots = 8,
  Animals = {},                       -- uid -> { Id = "Chick", Mutation = "Gold", Size = "Large", Placed = true, CaughtAt = 0, OneIn = 214 }
  NextAnimalUid = 1,                  -- compteur pour fabriquer les uid ("a1", "a2"…)
  Index = {},                         -- espèces capturées : { Chick = true }
  TrailsUnlocked = {}, TrailEquipped = "",   -- "" = aucune (ProfileStore ne garde pas les nil)
  LuckySlash = 0,
  Berries = { Gold = 0, Rainbow = 0, Diamond = 0, Massive = 0 }, -- baies de chance en stock
  BerryActive = { Mutation = "", Size = "" },  -- baies mangées, pour la prochaine capture ("" : aucune)
  Pity = { Mutation = 0, Size = 0, Species = 0 }, -- malchance en cours (Rolls.Pity)
  TutorialStep = 1,
  Quests = { Day = 0, Finished = 0, Claimed = { false, false, false, false }, List = {}, Last = {}, Swaps = 0 }, -- List : { Kind, Goal, Progress, Param } ; Swaps : changements du jour
  FreeChest = { Steps = { Like = false, Invite = false }, Opened = false },
  Daily = { Day = 0, Streak = 0, Best = 0, Freeze = 3 }, -- flamme : dernier jour où l'œuf a été ouvert (0 : jamais), jours, plus haut atteint, œufs d'affilée vers le gel (3 : en réserve)
  Boss = { Day = 0, Big = 0, Wins = 0, Pet = false }, -- boss du Nouvel An (doc 14 §4) : jour, gros œufs de ce jour, victoires, animal du boss déjà eu
  Offline = { SeenAt = 0, Cash = 0, Seconds = 0, Capped = false }, -- dernière présence, gain hors ligne à encaisser
  Receipts = {}, Intents = {}, Credits = {}, Passes = {}, -- achats Robux : reçus livrés, achats en cours, crédits, passes offerts
  RangeBoost = 0,                     -- x2 Range : secondes de jeu restantes
  Ticket = 0, TicketZones = {},       -- tickets à utiliser, biomes déjà essayés
  Lure = { Id = "", Zone = "" },      -- espèce de la prochaine prise
  Starter = { Since = 0, Bought = false }, -- pack de départ : heure où il est apparu
  Stats = { Caught = 0, BestOneIn = 0, TotalEarned = 0, Exceptional = 0, Rebounds = 0 },
  Settings = { TargetRange = 0, PreferredMode = "Throw", Music = true, Sfx = true, SmallAnimals = false },
}
```

Ids stables en anglais : mutations `None/Silver/Gold/Ruby/Rainbow/Diamond`, tailles `Normal/Big/Large/Huge/Massive/Gigantic/Colossal`, modes `Throw/Sniper`.

## 11. Traînées de récompense de l'Index (`Config/Trails`)

Une par biome, gagnée quand toutes ses espèces sont capturées ; bonus permanent, équipée ou non. Les bonus s'ajoutent (`TrailMath.multiplier`) : toutes gagnées, +105 % d'argent par seconde et +105 % de Range par coup ; le prix de vente des animaux ne change pas. Un biome doit avoir ses 8 espèces (`Trails.SpeciesNeeded`) pour donner la sienne. Noms et valeurs proposés par Claude le 15 déc., à ajuster si besoin. Essai d'un testeur : `/trail [biome]`, sans rien sauvegarder.

| Biome | Traînée | Bonus |
|---|---|---|
| Prairie | Traînée de pétales | +2 % argent |
| Savane | Traînée du couchant | +2 % Range |
| Jungle | Traînée fleurie | +4 % argent |
| Désert | Traînée de cactus | +4 % Range |
| Toundra | Traînée de givre | +6 % argent |
| Marais | Traînée de roseaux | +6 % Range |
| Récif | Traînée de corail | +8 % argent |
| Volcan | Traînée de lave | +8 % Range |
| Ruines antiques | Traînée de reliques | +10 % argent |
| Cimes célestes | Traînée de nuages | +10 % Range |
| Royaume d'ombre | Traînée d'ombre | +12 % argent |
| Cosmos | Traînée d'orbite | +12 % Range |
| Château | Traînée royale | +14 % argent |
| Japon féodal | Traînée de sakura | +14 % Range |
| Repaire des pirates | Traînée au trésor | +15 % argent |
| Royaume des bonbons | Traînée de bonbons | +15 % Range |
| Vallée des dinosaures | Traînée de dino | +16 % argent |
| Ville néon | Traînée de néon | +16 % Range |
| Enfer | Traînée de flammes | +18 % argent |
| Paradis | Traînée céleste | +18 % Range |

**Traînées d'event** (`Trails.Seasonal`) : celle de Noël vient de la quête du Père Noël (doc 13 §5), sans bonus.

## 12. Rythme de la partie (17 déc. 2026)

**Demande de Chouaib** : en 20 minutes, un joueur arrivait au Royaume d'ombre avec beaucoup d'argent. Tout a été refait autour d'une idée : **chaque biome rapporte ×30, donc tout ce qui s'achète doit suivre**. Les seuils de Range et les revenus des animaux n'avaient pas bougé ; les prix des mannequins, des lames et des bases, et la Range par coup, si.

Le simulateur joue des parties entières avec les vrais fichiers `Config` : `lune run tools/balance/simulate 30` (30 parties par profil). À relancer après chaque changement de prix, de gain ou de chance. Il ne compte ni le revenu hors ligne, ni les achats Robux (sauf le pass x2 du troisième profil). Limite des événements : une prise d'animal météo joue la scène Apocalypse, plus longue qu'une prise ordinaire, et le simulateur lui garde la durée d'une prise normale ; le bonus est donc un peu surestimé.

**Les événements sont comptés (17 déc., demande d'Alexandre)** : ils donnent un bonus important, surtout à celui qui joue au Sniper (la visée n'a plus de limite de temps : il attend l'invité). Le simulateur suit le calendrier météo du serveur (`WeatherMath.at`, un événement de 5 min tous les 30 min, `WeatherMath.visits`), le joueur arrive à un moment quelconque du cycle et attrape l'invité présent avec `EVENT_AIM = 0,9`. Les animaux mystère (`Config/Mystery`) comptent aussi : un seul biome à la fois, parmi les deux derniers débloqués. `lune run tools/balance/simulate 30 --sans-evenements` rejoue sans eux, pour comparer. Au total, le joueur normal arrive **environ 15 % plus tôt** au Paradis, et le joueur pressé 8 % (moins : il passe moins de temps à chasser).

**Début accéléré le 23 déc. 2026** (demande de Chouaib) : sur 91 nouveaux joueurs mesurés, beaucoup partaient avant la Savane. Seuils des zones 2 à 6 abaissés, mannequins 2 à 8 et lames 3 à 9 moins chers, gains des mannequins 3 à 8 un peu plus forts. À partir du Récif, seuils, prix et gains n'ont pas bougé. Tableaux refaits avec `simulate 60`. Pour le joueur normal, ce qui limite le début est le nombre de prises, pas l'entraînement.

**Couloir raccourci le même jour** (demande de Chouaib : on ne voyait pas assez les biomes suivants) : chaque biome passe de 200 à 104 studs. La place dans le couloir ne dépend que de la Range : un biome plus court ne se passe pas plus vite. Pour que le début ne soit pas une ligne droite, les seuils de la Jungle au Marais ont été un peu remontés (2K, 11K, 45K, 200K), toujours au plus à ceux d'avant le 23 déc. : aucun joueur ne perd un biome. Chaque biome demande plus de temps que le précédent : pour le joueur normal 5, 11, 16, 20, puis environ 30 minutes.

| Arrivée | Joueur normal | Joueur pressé | Pressé + pass x2 Range |
|---|---|---|---|
| Savane | 5 min | 3 min | 2 min |
| Jungle | 15 min | 7 min | 6 min |
| Désert | 31 min | 13 min | 10 min |
| Toundra | 50 min | 23 min | 17 min |
| Volcan | 2 h 28 | 1 h 30 | 1 h 00 |
| Royaume d'ombre | 5 h 04 | 3 h 34 | 2 h 21 |
| Château | 7 h 28 | 5 h 28 | 3 h 41 |
| Paradis | 23 h 34 | 18 h 12 | 12 h 35 |

**Une prise rapporte de la Range (26 déc. 2026, demande de Chouaib)** : `Launch.CatchRange`, 5 à 18 secondes d'entraînement selon la jauge. L'effet est fort au début, puis s'efface. Avant et après, avec `simulate 10`, donc un peu différent du tableau ci-dessus. Le joueur normal gagne un tiers du temps jusqu'à la Toundra ; le début est encore plus rapide que le 23 déc. Pour ralentir, baisser `CatchRange`.

| Arrivée, joueur normal | Avant | Après |
|---|---|---|
| Savane | 5 min | 4 min |
| Jungle | 15 min | 9 min |
| Désert | 29 min | 18 min |
| Toundra | 48 min | 32 min |
| Volcan | 2 h 23 | 1 h 48 |
| Royaume d'ombre | 4 h 41 | 4 h 08 |
| Paradis | 22 h 39 | 20 h 57 |

**Les trois premiers biomes s'enchaînent (27 déc. 2026, demande de Chouaib)** : la Savane s'ouvre à 50 de Range (300 avant), juste après la première amélioration du mannequin et quelques secondes d'entraînement. La Jungle et le Désert sont un peu plus longs, puis chaque biome dure un peu plus que le précédent. Seuils des zones 2 à 7 abaissés (jamais remontés : aucun joueur ne perd un biome), mannequins 2 à 8 et lames 3 à 9 moins chers, gains des mannequins 3 à 7, 13 et 14 un peu plus forts. À partir du Volcan, les seuils n'ont pas bougé. Nouveau profil dans le simulateur, « Débutant sur téléphone » : lent, vise mal, s'entraîne par petits bouts. Jusqu'au Désert, le joueur normal du simulateur avance sans s'entraîner après le tutoriel : ses prises suffisent, l'entraînement va seulement plus vite. Mesures avec `simulate 30` (avant) et `simulate 60` (après) ; elles remplacent les tableaux ci-dessus.

| Arrivée | Débutant sur téléphone : avant | après | Joueur normal : avant | après | Pressé : avant | après |
|---|---|---|---|---|---|---|
| Savane | 3 min | 2 min | 4 min | 2 min | 3 min | 1 min |
| Jungle | 11 min | 6 min | 9 min | 4 min | 7 min | 3 min |
| Désert | 25 min | 9 min | 17 min | 8 min | 12 min | 5 min |
| Toundra | 47 min | 19 min | 31 min | 14 min | 21 min | 9 min |
| Marais | 1 h 23 | 37 min | 53 min | 25 min | 36 min | 17 min |
| Récif | 1 h 59 | 1 h 07 | 1 h 18 | 44 min | 57 min | 32 min |
| Volcan | 2 h 54 | 1 h 55 | 1 h 50 | 1 h 14 | 1 h 22 | 55 min |
| Paradis | 31 h 59 | 31 h 01 | 21 h 08 | 20 h 36 | 17 h 11 | 17 h 05 |

La Savane et la Jungle sont atteintes par la boucle du jeu seule : cadeaux, coffres et quêtes attendent la Jungle (la Savane avant le 27 déc.) (doc 02 §15).

Sans événements (mesure du 17 déc., avant l'accélération du début), le Paradis arrive à 28 h 01, 19 h 54 et 13 h 44 (avant l'équilibrage : 3 h 11 et 1 h 22 pour les deux premiers profils).

Heure d'achat de chaque lame, avec événements. Les prix des lames 3 à 9, relevés le 17 déc. à la demande d'Alexandre (×5, sauf le Kunaï ×4 ; Hachette 2K, Machette 10K, Bokken 150K, Kunaï 400K, Kukri 3M, Wakizashi 8M, Croc de Braise 20M), sont redescendus en partie le 23 déc. (§5) (la première où il a celle-ci ou une meilleure : il achète toujours la plus chère qu'il peut payer, donc il en saute parfois) :

| # | Lame | Normal | Pressé | Pressé + pass x2 Range |
|---|---|---|---|---|
| 2 | Couteau du chasseur | 1 min | 1 min | 1 min |
| 3 | Hachette du bûcheron | 2 min | 3 min | 2 min |
| 4 | Machette de brousse | 5 min | 4 min | 3 min |
| 5 | Bokken du dojo | 7 min | 7 min | 6 min |
| 6 | Kunaï de l'Ombre | 10 min | 8 min | 7 min |
| 7 | Kukri des Crêtes | 18 min | 10 min | 8 min |
| 8 | Wakizashi d'argent | 26 min | 14 min | 10 min |
| 9 | Croc de Braise | 30 min | 15 min | 11 min |
| 10 | Hache du Nord | 48 min | 24 min | 18 min |
| 11 | Lame des Marées | 1 h 09 | 38 min | 30 min |
| 12 | Serpe Lunaire | 1 h 42 | 1 h 01 | 44 min |
| 13 | Fendoir de Fer | 2 h 16 | 1 h 28 | 1 h 01 |
| 14 | Couperet du Titan | 2 h 51 | 1 h 57 | 1 h 24 |
| 15 | Rail du Tonnerre | 3 h 46 | 2 h 36 | 1 h 55 |
| 16 | Bipenne du Colosse | 4 h 32 | 3 h 19 | 2 h 16 |
| 17 | Tranche-Volcan | 5 h 35 | 4 h 14 | 2 h 56 |
| 18 | Faux Spectrale | 6 h 58 | 5 h 10 | 3 h 47 |
| 19 | Jumelles Givre-Braise | 8 h 13 | 6 h 12 | 4 h 32 |
| 20 | Crocs du Vent | 9 h 52 | 7 h 38 | 5 h 21 |
| 21 | Lame Prisme | 11 h 46 | 9 h 19 | 6 h 20 |
| 22 | Déchireuse du Néant | 13 h 42 | 10 h 47 | 7 h 40 |
| 23 | Forgée-des-Étoiles | 16 h 03 | 12 h 50 | 9 h 03 |
| 24 | Hache d'Éclipse | 18 h 37 | 14 h 45 | 10 h 24 |

Les **Ailes du Paradis** (15 De) ne sont jamais achetées avant le Paradis : la partie simulée s'arrête à l'arrivée dans ce biome.

« Pressé » : il ne chasse que pour payer son prochain achat et s'entraîne le reste du temps. `EconomyTest` garde ce rythme : il échoue si un biome redevient trop rapide ou si un prix n'est plus à la hauteur du revenu.
