# BLOCK EXPRESS — Modèles voxel GeoMeshy (revue visuelle)

**Statut (24/12/2026)** : les **127 modèles 3D du jeu** sont refaits en voxel avec **GeoMeshy**
(sources Rhai → GLB + aperçus PNG). Le jeu charge désormais les MeshParts importés dans
`ReplicatedStorage.Assets.VoxelModels` et garde les formes procédurales en secours ; **aucun GLB
n'est encore importé dans Roblox Studio** (pas de PC/Studio ni de clés Roblox dans le workspace),
l'import reste à faire sur PC (voir [GUIDE_TEST_STUDIO.md](GUIDE_TEST_STUDIO.md) § 1.2).

- **Galerie interactive** : [MODELES_VOXEL.html](MODELES_VOXEL.html) (page statique, aperçus,
  filtres par famille via ancres, liens GLB et Rhai ; s'ouvre sans serveur).
- **Manifeste audité** : [models-manifest.json](../../assets/BLOCK_EXPRESS/models/models-manifest.json).
- **Sources, GLB et aperçus** : `assets/BLOCK_EXPRESS/models/<famille>/<id>.rhai|.glb` et
  `assets/BLOCK_EXPRESS/models/previews/<famille>/<id>.png`.
- **Générateur du catalogue** : `node scripts/build-voxel-catalog.mjs` (relit les définitions du
  jeu, les rapports GeoMeshy et les GLB pour régénérer le manifeste, la galerie et
  `src/shared/Game/VoxelModelDefs.luau`, la table de correspondance id de jeu → id GLB).
- **Chargeur jeu** : `src/server/World/VoxelModels.luau` (clone le template MeshPart, le place
  base au sol, couleur blanche ; `nil` si le template manque → repli procédural).
- **Audit** : `lune run scripts/audit-assets.luau --manifest assets/BLOCK_EXPRESS/models/models-manifest.json`
  → **127 assets, 12 textures, 0 erreur, 114 avertissements** (modèles au-dessus de la cible
  indicative mais **tous sous le max strict**). L'étape est aussi exécutée par la CI.

## Ce qui a été refait

| Famille | Modèles | Catégories de budget (cible / max) | Triangles | GLB |
| --- | ---: | --- | ---: | ---: |
| Forêt — kit de décor | 15 | giant_tree 350/500, giant_mushroom 250/350, standard_tree 60/120, basalt_rock 60/200, small_prop 30/80, interactive 100/300, chest 150/350, biome_dock 400/800 | 3 480 | 380 Ko |
| Désert — kit de décor | 8 | crystal_arch 60/200, small_prop 30/80, standard_tree 60/120 | 1 104 | 124 Ko |
| Royaume glacé — kit de décor | 8 | ice_stalagmite 100/250, small_prop 30/80, standard_tree 60/120 | 1 296 | 144 Ko |
| Îles célestes — kit de décor | 8 | cloud_islet 80/200, small_prop 30/80, standard_tree 60/120 | 1 068 | 120 Ko |
| Monde volcanique — kit de décor | 8 | basalt_rock 60/200, crystal_arch 60/200, small_prop 30/80 | 1 236 | 137 Ko |
| Échos (5 biomes) | 25 | echo_common 300/450, echo_rare 500/650, echo_epic 750/1000, echo_legendary 1100/1500 | 15 756 | 1 684 Ko |
| Train | 7 | locomotive_t0 1800/2500, wagon 1100/1600 | 11 448 | 1 214 Ko |
| Gare et quai | 2 | station_building 4000/6000, station_module 150/400 | 4 392 | 465 Ko |
| Territoires (5 îles) | 5 | island_terrain 8000/12000 | 57 864 | 6 107 Ko |
| Ressources et veines | 25 | resource_node 60/150, rare_node 150/300, coop_vein 300/500 | 4 980 | 547 Ko |
| Secrets et interactifs | 16 | interactive 100/300 | 4 524 | 491 Ko |
| **Total** | **127** | **0 dépassement de max ; 114 au-dessus de la cible** | **107 148** | **11,14 Mo** |

Détail par famille :

- **Forêt (15)** : 2 arbres géants, 2 champignons géants, arbre standard, buisson, rocher moussu,
  fleur lumen, panneau, totem, voûte, kit Moussarbre (`moussarbre_kit`), 2 coffres de kit et quai
  de biome.
- **Désert / Royaume glacé / Îles célestes / Monde volcanique (8 chacun)** : les 32 modèles de
  `BiomeKits.luau` (cristaux, arches, piliers, dunes, palmiers, pics de glace, sapins, îlots de
  nuage, cloches, geysers, basalte, lave, etc.).
- **Échos (25)** : les 25 créatures de `CreatureDefs.luau`, du Commun au Légendaire, avec
  silhouettes, yeux, cornes/ailes/queues et accents propres à chaque espèce.
- **Train (7)** : locomotive T0 « Vapeur de Bois » (2 184 tris) et les 6 wagons Maison, Atelier,
  Stockage, Laboratoire, Jardin, Exposition (1 428–1 596 tris chacun). Les aménagements
  intérieurs sont dans le GLB, mais la coque fermée les cache sur l'aperçu 4 vues.
- **Gare et quai (2)** : `gare_station` (hall à colombages, toit étagé, horloge, auvent, tableau
  des départs, lampadaires, bancs, dalle de spawn) et `quai_gare` (tablier 9 × 70, mât, fanion,
  panneau, lampadaires, banc).
- **Territoires (5)** : `ile_foret`, `ile_desert`, `ile_royaume_glace`, `ile_iles_celestes`,
  `ile_monde_volcanique`. Chaque île garde le `heightPlan` 20 × 20 exact de `BiomeDefs.luau`
  (160 × 160 studs, niveaux 0/1/2), le dock à l'ouest, le ruisseau et la cascade, avec en plus des
  repères de biome lisibles hors du centre : arbres/rochers/bassin (Forêt), palmiers/cactus/
  ruines/oasis (Désert), sapins/pics/arches/bassin gelé (Royaume glacé), bancs de nuages/arbres en
  fleurs/lanternes/arches (Îles célestes), pics de basalte/mares de lave/obsidienne/soufre/arbres
  calcinés (Monde volcanique). 11 448 à 11 796 tris chacune (max 12 000).
- **Ressources (25)** : 15 nœuds communs, 5 nœuds rares et 5 grandes veines co-op, chacun avec
  une silhouette distincte (bois, champignons, mousse, cristaux, sable, ambre, glace, neige,
  nuage, éther, basalte, soufre, braise, magma).
- **Secrets (16)** : 5 totems, 5 voûtes, 5 gardiens (Moussarbre, Solarion, Stellacorne, Éthérion,
  Volkanos) et la cloche de vent des Îles célestes.

## Formats et conventions

- Chaque GLB contient **1 mesh / 1 primitive** (`MeshPart` à l'import Roblox) avec les attributs
  `COLOR_0 + NORMAL + POSITION`, sans texture externe. Couleurs par sommet, 0 arête ouverte,
  `checks=OK` dans GeoMeshy.
- 1 unité GeoMeshy = 1 stud ; Y vers le haut ; +Z vers l'avant ; base à `y = 0` ; centré en x/z.
  Les tailles sont dans `sizeStuds` du manifeste.
- **Aperçus** : PNG 4 vues (`previews/<famille>/<id>.png`, 1680 × 484) générés par GeoMeshy. Les
  5 territoires, la locomotive, les 6 wagons et la gare/quai ont aussi un **zoom 3/4**
  (`<id>_zoom.png`, 1000–1100 × 700–760) utilisé comme image principale dans la galerie.
  Pour les territoires, obtenir ce zoom :
  `geomeshy render assets/BLOCK_EXPRESS/models/territoires/ile_foret.rhai -o assets/BLOCK_EXPRESS/models/previews/territoires/ile_foret_zoom.png --view 35,-32 --size 1100x760`.
- **Sources Rhai** : un fichier par modèle, à côté de son GLB. Deux helpers sont inclus dans les
  dossiers mais ne sont pas des modèles : `echos/voxel_kit.rhai` et `train/_wagon_lib.rhai`.
- **Identifiants** : `moussarbre_kit` désigne le kit de décor Forêt (id de jeu `moussarbre`),
  distinct de l'Écho légendaire `moussarbre`. Les ids de jeu accentués sont translittérés en
  fichiers ASCII : `glace_stelle_runique` (`glace_stèle_runique`) et `volcan_stelle_magma`
  (`volcan_stèle_magma`). Le champ `gameId` du manifeste conserve l'id d'origine.

## Chargement dans le jeu (MeshPart voxel ou procédural)

Roblox ne lit pas un `.glb` à l'exécution. Chaque GLB s'importe **une fois dans Studio**
(File → Import 3D, réglages par défaut, couleurs par sommet conservées) puis se range dans
`ReplicatedStorage.Assets.VoxelModels`, nommé **exactement comme le fichier GLB** (par exemple
`arbre_geant_sylve`, `wagon_maison`, `totem_foret`, `ile_foret`). Un `Model` nommé comme l'id et
contenant un `MeshPart` est aussi accepté (le chargeur prend le premier MeshPart du nœud).

À chaque construction de monde, `VoxelModels.spawn(id, parent, base, options)` (module
`src/server/World/VoxelModels.luau`) cherche le template, le clone, met sa couleur sur blanc
(255, 255, 255) pour laisser voir les couleurs par sommet, l'ancre et le place base au centre
(`y = base.y + hauteur / 2`). Il porte les attributs `VoxelModelId` et `VoxelTriangles`. Si le
template manque (ou si le MeshPart n'est pas dans le dossier), le builder construit exactement la
forme procédurale d'avant : le jeu démarre et se joue avec 0 template importé, ou avec un mélange.

| Élément en jeu | Template(s) utilisé(s) | Repli procédural |
| --- | --- | --- |
| Sol, quai, cascade des 5 îles | `ile_foret`, `ile_desert`, `ile_royaume_glace`, `ile_iles_celestes`, `ile_monde_volcanique` (1 MeshPart `Terrain`, dock et cascade inclus) | 400 cubes `Ground_*` + `Dock` + `Stream` + `Waterfall` |
| Décors Forêt (15) et biomes 2–5 (8 chacun) | kit du biome (`forKit` ; `moussarbre` → `moussarbre_kit`, `glace_stèle_runique` → `glace_stelle_runique`) | boîtes `Part` teintées `Kit_*` |
| Nœuds, nœuds rares, veines, coffres | `node_*`, `veine_*`, `coffre_chemin`, `coffre_cache` | cubes colorés + prompts |
| Totems, voûte, gardien, cloche de vent | `totem_<biome>`, `voute_<biome>`, `gardien_<biome>`, `cloche_vent` | Parts colorés + prompts |
| Quai 1 et modules 2–8 de la gare | `quai_gare` (base calée pour un tablier à y = 5,02) | quai détaillé et modules compacts |
| Locomotive | `locomotive_t0` (T0 « Vapeur de Bois » seulement) | bloc + détails ; tiers 1–5 toujours procéduraux |
| Wagons | `wagon_maison`, `wagon_atelier`, `wagon_stockage`, `wagon_laboratoire`, `wagon_jardin`, `wagon_exposition` | coque, murs, portes, trims, détails |
| Échos (25) | `<id>` en minuscules (`sporrin`, `moussarbre`, …), MeshPart `Body` | 12–25 boîtes `Part` + VFX + traînées chroma |

Choix de gameplay conservés :

- **Sol de wagon** : `CarFloor_<n>` (collision) et `RideZone_<n>` (zone de trajet invisible)
  restent procéduraux ; le MeshPart `WagonMesh_<n>` a `CanCollide = false` pour ne jamais bloquer
  ni expulser les joueurs. Le MeshPart est placé pour poser le sol du GLB (y local 1,85) sur le
  plan du sol procédural.
- **Échos** : le MeshPart `Body` reste `PrimaryPart` et la cible des animations, prompts et
  chroma ; les VFX de rareté et les 3 traînées `VFX_RainbowTrail*` restent des Parts. La couleur
  de base est blanche ; la chroma teinte le MeshPart comme les anciennes boîtes.
- **Secrets** : les totems, la cloche et la voûte gardent leur couleur blanche au repos (couleurs
  voxel visibles) ; activés/ouverts, ils prennent la teinte active de la palette ; au reset, ils
  redeviennent blancs.
- **`gare_station` (bâtiment de gare) volontairement non remplacé** : le tableau des départs, les
  prompts et le point d'apparition procéduraux ont des positions critiques différentes de celles
  du GLB ; il reste procédural.
- **Attributs de diagnostic** : chaque modèle porte `Source` (`Voxel`, `Procedural` ou `Mixed`
  pour les dossiers de kit), `MeshParts` (nombre réel), `VoxelModelId` et `Triangles` (somme des
  `VoxelTriangles` et des 12 triangles par Part). Avec 0 template, `MeshParts = 0` et les valeurs
  d'attributs d'avant sont inchangées.

Vérifié dans le workspace cloud (tests headless avec faux moteur) :

- `tests/headless/VoxelModels.test.luau` : 127 templates simulés → terrain, kits, quais, train et
  25 Échos en MeshParts, totem activé teinté ; 3 templates seulement → repli procédural modèle
  par modèle ; template rangé dans un `Model` → accepté.
- `tests/unit/VoxelModelDefs.test.luau` : 127 ids uniques, 107 148 triangles, correspondances
  complètes (kits, biomes, Échos, ressources, veines, secrets, territoires, train).
- Non vérifié : import réel dans Studio et rendu visuel (pas de PC/Studio dans le workspace).

## Rebuilder un modèle

Le binaire GeoMeshy se trouve dans `build/asset-compare/GeoMeshy/target/debug/geomeshy`
(checkout local ignoré par git) :

```bash
build/asset-compare/GeoMeshy/target/debug/geomeshy build \
  assets/BLOCK_EXPRESS/models/echos/sporrin.rhai --out build/geo-models/echos/sporrin
cp build/geo-models/echos/sporrin/sporrin.glb assets/BLOCK_EXPRESS/models/echos/sporrin.glb
cp build/geo-models/echos/sporrin/sporrin.png assets/BLOCK_EXPRESS/models/previews/echos/sporrin.png
node scripts/build-voxel-catalog.mjs
lune run scripts/audit-assets.luau --manifest assets/BLOCK_EXPRESS/models/models-manifest.json
```

Vérifications faites dans le workspace cloud :

- `node scripts/build-voxel-catalog.mjs` : 127 entrées, cohérence GLB / rapports GeoMeshy / fichiers.
- `lune run scripts/audit-assets.luau --manifest assets/BLOCK_EXPRESS/models/models-manifest.json` :
  127 assets (1 MeshPart chacun), 0 erreur, 114 avertissements de cible, 12 textures existantes.
- Revue visuelle des 127 aperçus GeoMeshy (planches-contact) et des zooms 3/4 des territoires,
  du train et de la gare ; itérations sur les modèles mal reliés ou trop plats avant validation.

## Limites et suite

- **Pas d'import Roblox Studio** : les GLB ne sont pas encore importés en MeshParts dans
  `ReplicatedStorage.Assets.VoxelModels` ni uploadés ; le rendu des couleurs par sommet dans
  Studio reste à vérifier. Tant que les templates manquent, le jeu affiche les formes
  procédurales de secours (comportement et budgets inchangés).
- Les **budgets de scène** (somme des modèles dans une scène) restent à vérifier au moment de
  l'intégration, en particulier pour les îles (11,4–11,8 k tris de terrain + kits + Échos + train).
- Les **114 avertissements** sont des modèles au-dessus de la cible indicative (souvent 72–84 tris
  pour une cible de 30–60, ou 11,5 k pour une cible de 8 k), jamais au-dessus du max. La cible
  pourra être ajustée dans `AssetBudget.luau` ou les modèles allégés après tes retours.
- Les **intérieurs de wagons** ne sont pas visibles sur l'aperçu 4 vues (coque fermée) : à ouvrir
  dans un visualiseur GLB/Blender ou à vérifier après import.
- Le rendu GeoMeshy est un aperçu studio (éclairage neutre) : les couleurs finales dépendront de
  l'éclairage et des matériaux Roblox.

## Retours attendus

Ouvre [MODELES_VOXEL.html](MODELES_VOXEL.html), puis note par famille ou par modèle : silhouette,
couleurs, proportions, détails à ajouter/enlever, priorité. Les GLB peuvent être ouverts dans un
visualiseur glTF ou Blender pour tourner autour avant l'import Studio.
