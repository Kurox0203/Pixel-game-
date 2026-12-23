# BLOCK EXPRESS — Modèles procéduraux (kit Forêt, train, quais)

Complète `TRAIN_ASSEMBLY.md` (phase 2). Tous les modèles restent des boîtes (Parts) :
**12 triangles par Part, 0 MeshPart**, avec un maillage de 4 teintes par face exposé par les
attributs `TonesPerFace = 4` et `Tint1..Tint4` (du plus sombre au plus clair). Aucun asset
externe n'est requis ; les budgets sont ceux de `AssetBudget` (annexe GDD).

## Kit Forêt (`src/shared/Game/ProceduralKit.luau`, `src/server/World/ForestKit.luau`)

15 modèles purs (données + validation de budget), construits sur l'île Forêt dans le Model
`KitForet` (sous `Island`) par `ForestKit.buildAll(island)`.

| Modèle (`id`) | Catégorie budget | Parts | Tris | Usage |
| --- | --- | ---: | ---: | --- |
| `arbre_geant_sylve` | `giant_tree` | 28 | 336 | arbre géant de la Sylve |
| `arbre_geant_ancien` | `giant_tree` | 26 | 312 | arbre géant ancien |
| `champignon_geant_sporange` | `giant_mushroom` | 20 | 240 | champignon géant (Sporange) |
| `champignon_geant_bois` | `giant_mushroom` | 18 | 216 | champignon géant (bois) |
| `arbre_standard_sylve` | `standard_tree` | 5 | 60 | arbre standard |
| `buisson_mousse` | `small_prop` | 4 | 48 | buisson de mousse |
| `rocher_mousse` | `basalt_rock` | 5 | 60 | rocher moussu |
| `fleur_lumen` | `small_prop` | 2 | 24 | fleur lumineuse |
| `panneau_sylve` | `small_prop` | 2 | 24 | panneau indicateur |
| `totem_sylve` | `interactive` | 7 | 84 | totem du secret (×3 sur l'île) |
| `voute_sylve` | `interactive` | 8 | 96 | voûte de Sylve (après le secret) |
| `moussarbre` | `interactive` | 8 | 96 | Moussarbre (source de Sève) |
| `coffre_chemin` | `chest` | 11 | 132 | coffre du chemin |
| `coffre_cache` | `chest` | 11 | 132 | coffre caché de la clairière |
| `quai_biome_foret` | `biome_dock` | 26 | 312 | quai de biome de l'île |

- Total : **181 Parts, 2 172 triangles**, très en dessous du budget île de 25 000 triangles
  (plafond 30 000) ; le test headless recompte tous les triangles de l'île (terrain + props +
  jeu + kit).
- Chaque Part du kit est `Anchored = true`, `CanCollide = false`, `CanQuery = false`,
  `CanTouch = false` : pur décor, aucun blocage de gameplay. Attributs de Part : `TonesPerFace`,
  `ColorKey`, `Tint1..4` (Color3).
- Chaque modèle porte `KitId`, `KitName`, `Category`, `PartCount`, `Triangles`, `MeshParts = 0`,
  `TonesPerFace = 4`, `PositionX/Y/Z` ; le Model parent porte `KitModelCount`, `Triangles`,
  `PartCount`, `MeshParts = 0`, `TonesPerFace = 4`.
- Palette : 24 couleurs (écorce, feuillages, Sporange, mousse, pierre, bois, or, lueur) ;
  `ProceduralKit.tint(rgb, level)` éclaircit/assombrit (niveaux 0,78 / 0,90 / 1 / 1,12) pour
  produire les 4 teintes ; `ProceduralKit.tones(model)` et `color(model, key)` exposent la
  même logique.
- Validation : `ProceduralKit.validateModel(model, AssetBudget)` et `validateAll(AssetBudget)`
  vérifient catégorie, `triangles = parts × 12`, `meshParts = 0`, `tonesPerFace = 4`, budget de
  triangles de la catégorie et palette connue.
- Placement : 15 positions sur l'île (clairière et abords), hors des nœuds de récolte
  collisionnables ; les 3 `totem_sylve`, la `voute_sylve` et le `moussarbre` sont placés aux
  coordonnées du secret.

## Train (`src/server/Train/TrainAssembler.luau`)

- **Laboratoire** (`CarModel = "Laboratoire"`) : 4 fenêtres, établi, scanner, console, écran,
  étagère, 2 fioles, 2 bocaux, tapis (couleurs `LAB_FLASK`, `LAB_GLOW`, `PEDESTAL`).
- **Jardin** (`CarModel = "Jardin"`) : 4 fenêtres, 4 bacs de culture (`SOIL`), 4 pousses
  (`SPROUT`), arrosoir, sac de graines, treillage, lampe.
- **Exposition** (`CarModel = "Exposition"`) : 4 fenêtres, 4 socles, 4 pads lumineux (`TEAL`),
  bannière, 2 projecteurs, arche d'entrée.
- Toutes les pièces de détail sont `Anchored = true`, `CanCollide = false`, rattachées au
  wagon et ajoutées à `train.parts` (entraînées par TrainMotion).
- Chaque Part du train porte `TonesPerFace = 4` + `Tint1..4` ; chaque wagon `Triangles`,
  `MeshParts = 0`, `TonesPerFace = 4` ; le Model du convoi porte `Triangles`,
  `LocomotiveTriangles`, `ConvoyTriangles`, `MeshParts = 0`, `TonesPerFace = 4`,
  `BudgetCategory = "train_convoy"`.
- Budgets vérifiés par test : locomotive ≤ budget `locomotive_t0`, chaque wagon ≤ budget
  `wagon` (cible 1 100 tris), convoi complet ≤ budget `train_convoy`.

## Quais 2 à 8 (`src/server/World/IslandBuilder.luau`)

- Le quai 1 (`Quay`) garde son modèle détaillé de la phase 2 (tablier, bandeau, mât, fanion,
  panneau, 2 lampadaires, banc).
- `buildModuleQuay(parent, number)` construit `Quay_2` à `Quay_8` (Model sous `Station`) :
  10 Parts compactes (12 triangles chacune, 120 tris), tablier bois, bandeaux corail, poutres,
  poteaux, panneau numéroté, fanion, lampe, banc ; aucun ProximityPrompt, aucune Part
  collisionnable ajoutée au gameplay.
- Attributs : `Number`, `Length = 70`, `TopY = 5.02`, `ModuleType = "StationModule"`,
  `PartCount = 10`, `Triangles = 120`, `MeshParts = 0`, `TonesPerFace = 4` ; les Parts portent
  `TonesPerFace` + `Tint1..4`. Le Model `Station` expose `QuayCount = 8`.
- Les modules restent dans le budget `station_module` (cible 300, max 900 triangles).

## Tests

- `tests/unit/ProceduralKit.test.luau` (3 tests) : 15 modèles, parts/triangles/4 teintes,
  validation de budget, teintes (`tint`, `tones`, `color`), détection de dépassement, de mesh
  interdit et de 4 teintes manquantes, palette inconnue et nombre de teintes invalide.
- `tests/headless/ForestKit.test.luau` (2 tests) : `KitForet` (15 modèles, 4 teintes ordonnées
  par Part, 0 MeshPart, budget île ≤ 25 000 tris), quais 2 à 8 (10 Parts, 120 tris, attributs,
  budget `station_module`, pas de prompt).
- `tests/headless/TrainAssembly.test.luau` : intérieurs Laboratoire/Jardin/Exposition, pièces
  entraînées par le train, `TonesPerFace`/`Tint1..4`, `Triangles`/`MeshParts` par wagon et
  budgets locomotive / wagon / convoi.

## Limites

- Modèles en boîtes (pas de mesh ni de textures) : le maillage 4 teintes/face est simulé par
  les attributs `Tint1..4` ; le rendu réel dans Studio (et l'éventuel shader/atlas) reste à
  vérifier avec un PC.
- Les positions du kit sont fixes (pas de génération aléatoire ni de variantes au-delà des
  15 modèles).
