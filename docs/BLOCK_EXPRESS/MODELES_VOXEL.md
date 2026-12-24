# BLOCK EXPRESS — Modèles voxel GeoMeshy (revue visuelle)

**Statut (24/12/2026)** : les **127 modèles 3D du jeu** sont refaits en voxel avec **GeoMeshy**
(sources Rhai → GLB + aperçus PNG). Ils sont prêts pour tes retours visuels ; **aucun n'est encore
importé ni uploadé dans Roblox Studio** (pas de PC/Studio ni de clés Roblox dans le workspace).

- **Galerie interactive** : [MODELES_VOXEL.html](MODELES_VOXEL.html) (page statique, aperçus,
  filtres par famille via ancres, liens GLB et Rhai ; s'ouvre sans serveur).
- **Manifeste audité** : [models-manifest.json](../../assets/BLOCK_EXPRESS/models/models-manifest.json).
- **Sources, GLB et aperçus** : `assets/BLOCK_EXPRESS/models/<famille>/<id>.rhai|.glb` et
  `assets/BLOCK_EXPRESS/models/previews/<famille>/<id>.png`.
- **Générateur du catalogue** : `node scripts/build-voxel-catalog.mjs` (relit les définitions du
  jeu, les rapports GeoMeshy et les GLB pour régénérer le manifeste et la galerie).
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

- **Pas d'import Roblox Studio** : ni `MeshPart` dans le jeu, ni upload d'assets, ni vérification
  des couleurs par sommet / `SurfaceAppearance` dans Studio. Les scripts actuels
  (`IslandBuilder`, `TrainAssembler`, `CreatureBuilder`, etc.) construisent toujours les Parts
  procédurales ; ils ne consomment pas encore ces GLB.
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
