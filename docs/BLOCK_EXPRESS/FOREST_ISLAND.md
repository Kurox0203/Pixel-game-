# BLOCK EXPRESS — Île Forêt : plan, terrain voxel, 4 ressources et 2 coffres (phase 3)

Premier biome jouable de la phase 3, « La Sylve des Murmures » (Forêt de Sylve). Références :
GDD partie 1 § 3.1, partie 2 § 6.7, partie 4 § 11 (phase 3). Les données du biome sont pures et
réutilisables pour les 4 autres biomes.

## Plan conçu à la main (`src/shared/Config/BiomeDefs.luau`)

- Île de **160 × 160 studs**, grille de **20 × 20 colonnes voxel de 8 studs**, centre
  `(44 ; 5 ; 600)`, hauteur de niveau 4 studs.
- `heightPlan` : 20 lignes de 20 caractères écrites à la main (`.` = niveau 0, `1` = +4 studs,
  `2` = +8 studs) : rebord rocheux sur tout le pourtour (`1`) et quatre pics aux coins (`2`),
  clairière centrale plate de 18 × 18 colonnes (144 × 144 studs) à y = 5.
- Régions déclarées : clairière `(44 ; 600)` rayon 34, clairière cachée `(80 ; 628)` rayon 16,
  ruisseau lumineux de `(92 ; 5 ; 560)` à `(92 ; 5 ; 648)`, cascade `(98 ; 7 ; 628)`, dock
  `(8 ; 3 ; 580)`, tableau de retour `(18 ; 7 ; 600)`. La clairière cachée contient aussi les
  3 totems, la voûte et Moussarbre du secret (voir `FOREST_SECRET_EVENT.md`).
- Helpers purs : `cellAt`, `levelAt`, `surfaceY`, `terrainTriangles` (400 colonnes × 12 = 4 800).

## Terrain voxel (`IslandBuilder.buildIsland`)

- Chaque colonne de la grille est un bloc `Part` ancré et verrouillé, nommé `Ground_<col>_<row>`
  (400 blocs), de hauteur 4 × (niveau + 1), dessus à y = 5 / 9 / 13. Couleurs : herbe alternée
  dans la clairière, vert soutenu sur le rebord, roche grise aux pics.
- `Stream` : bande d'eau turquoise translucide (0,12 stud) non collisionnable le long du côté est.
- Attributs de l'île : `BiomeId = "Foret"`, `BiomeName = "Forêt de Sylve"`, `Width = 160`,
  `Depth = 160`, `Grid = 20`, `Cell = 8`.
- Budget de triangles : `AssetBudget.validateIslandTriangles` (cible 25 000, plafond 30 000,
  avertissement au-dessus de la cible, erreur au-dessus du plafond). Le monde booté complet
  (terrain + dock + ruisseau + nœuds + coffres + tableau) mesure moins de 6 000 triangles ;
  le test headless compte 12 triangles par `BasePart` et exige zéro erreur et zéro
  avertissement.

## 4 ressources

| Nœud | Ressource | Rare | Couleur | Position |
| --- | --- | --- | --- | --- |
| `Node_BoisDeSylve` | Bois de Sylve | non | (150, 108, 66) | (28 ; 7 ; 584) |
| `Node_Sporange` | Sporange | non | (235, 140, 72) | (36 ; 7 ; 616) |
| `Node_FibreDeMousse` | Fibre de Mousse | non | (104, 160, 96) | (56 ; 7 ; 584) |
| `Node_SeveCristalline` | Sève Cristalline | **oui** | (110, 220, 210) | (66 ; 7 ; 612) |

Chaque nœud a 3 coups, les attributs `HitsLeft`, `ResourceId`, `Rare`, et un prompt « Récolter »
(1 s, 8 studs). La récolte crédite `profile.resources[resourceId]` selon `HarvestRules`
(rendement du palier, soute du train actif).

## 2 coffres et butin (`LootRules`)

| Partie | Type | Nom | Position | Garanti 1re fois |
| --- | --- | --- | --- | --- |
| `Chest` | `path` (or) | Coffre du chemin | (38 ; 6,5 ; 592) | Plan du Wagon Stockage (`items.blueprints.Stockage`) |
| `ChestHidden` | `hidden` (violet) | Coffre caché | (70 ; 6,5 ; 630) | Graine de Sylve (`items.seeds.GraineDeSylve`) |

- `LootRules.roll(kind, seed, options)` (pur, déterministe, LCG 16 bits) : 25–35 ressources
  communes réparties 40 % Bois de Sylve / 35 % Sporange / reste Fibre de Mousse, 1 Sève
  Cristalline avec 75 % de chance, 1–2 Appâts de Sylve (`AppatDeSylve`), plan ou graine garantis
  à la première possession. Résumé texte prêt pour la notification et les tests.
- `HarvestService` gère les deux coffres : une ouverture par joueur et par coffre et par
  expédition, distance et phase validées, butin appliqué au profil via `updateProfile` (soute du
  train actif respectée, surplus perdu avec « Soute pleine, X perdu(s) »), `stats.chests` et
  compteur `Coffres` incrémentés. Le plan et la graine sont accordés même si la soute est pleine.
  Les coffres se réinitialisent à l'embarquement suivant.

## Tests

- `tests/unit/BiomeDefs.test.luau` (3 tests) : plan 20 × 20 valide, rebord et pics, clairière
  plate, helpers de cellule, 4 ressources/2 coffres sur sol plat, budget d'île 25 000 / 30 000.
- `tests/unit/LootRules.test.luau` (3 tests) : déterminisme, bornes 25–35 / 1–2 / 75 %, plan et
  graine garantis une seule fois, résumé.
- `tests/headless/Forest.test.luau` (4 tests) : boot de l'île (400 colonnes, reliefs, ruisseau,
  budget réel, 4 nœuds, 2 coffres), butin des 2 coffres pour 2 joueurs, plafond de soute sur le
  butin, reset à l'expédition suivante sans doubler plan/graine.
- `tests/headless/FullLoop.test.luau` adapté aux 4 nœuds Forêt (400 colonnes, `ChestHidden`).

## Limites

- Pas de rendu dans Roblox Studio (pas de PC) : reliefs, couleurs et ruisseau sont vérifiés par
  les tests headless.
- Un seul nœud par ressource (la phase 4 ajoutera 20 nœuds, 5 nœuds rares et 5 grandes veines) ;
  pas encore de Graine de Sylve plantable, de cascade physique ni de particules.
- Le coffre caché n'a pas de condition de révélation dans le décor (prompt actif, distance 8).
