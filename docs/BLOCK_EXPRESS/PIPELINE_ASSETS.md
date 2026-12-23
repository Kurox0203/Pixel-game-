# BLOCK EXPRESS — Pipeline d'assets voxel (GeoMeshy en Rhai)

[Sommaire](README.md) · [Partie 1](GDD_1_MONDE_TRAIN_ECHOS.md) ·
[Partie 2](GDD_2_GAMEPLAY_MULTIJOUEUR_MONETISATION.md) · [Partie 3](GDD_3_ARCHITECTURE_TECHNIQUE.md) ·
[Partie 4](GDD_4_UI_PHASES_PUBLICATION.md) · [Annexe — Budget de polygones](ANNEXE_BUDGET_POLYGONES.md) ·
[Démo coffre](demo/README.md)

Pipeline retenu pour tous les assets 3D du jeu : une source **Rhai** lue par **GeoMeshy**, un GLB
par asset, suivi dans Git, puis importé à la main dans Roblox Studio. Le coffre est le premier asset
du pipeline.

## 1. Pourquoi GeoMeshy (Rhai)

Mesures sur le coffre BLOCK EXPRESS comparé à Sculta (mêmes 11 pièces, mêmes 6 couleurs, même
palette du [GDD](README.md)) :

| Mesure | GeoMeshy Rhai fusionné | Sculta |
| --- | ---: | ---: |
| Triangles | **132** (cible 150, plafond 350) | 368 (au-dessus du plafond) |
| Mesh / nœuds GLB | 1 / 1 | 1 / 6 primitives |
| Couleurs | par sommet (`COLOR_0`), plusieurs teintes par voxel | 6 matériaux nommés |
| Taille GLB | 15 128 octets | 18 392 octets |
| Build | 258–275 ms | 41–73 ms |
| Installation | Rust + compilation (1 min 58 s, 1,2 Go) | binaire immédiat |

Le budget de triangles prime : GeoMeshy le respecte. Ses couleurs par sommet donnent plusieurs
teintes par voxel sans matériau ni texture supplémentaire. GeoMeshy garde en revanche les volumes
fermés des pièces qui se chevauchent (pas de booléen) : le mesh contient 11 composants dans un seul
nœud. Sculta reste l'outil de référence pour un solide unique étanche ; il n'est pas utilisé pour
produire les assets du jeu.

## 2. Fichiers

| Chemin | Rôle | Suivi Git |
| --- | --- | --- |
| `assets/BLOCK_EXPRESS/chest/chest.rhai` | source Rhai du coffre (11 boîtes, 6 couleurs, `join(...).named("chest")`) | oui |
| `assets/BLOCK_EXPRESS/chest/chest.glb` | GLB généré : 1 mesh `chest`, 1 primitive, 132 triangles, `COLOR_0` | oui |
| `scripts/build-asset.luau` | rebuild GeoMeshy + copie du GLB à côté de la source + mise à jour du manifeste | oui |
| `assets/assets-budget.json` | manifeste des assets (catégorie, source, GLB, triangles, MeshParts, teintes, taille) | oui |
| `scripts/audit-assets.luau` | audit manifeste + GLB contre les budgets de l'annexe (CI) | oui |
| `scripts/lib/Glb.luau` | lecture GLB (triangles, primitives, attributs) pour l'audit et les tests | oui |
| `src/shared/Game/AssetBudget.luau` | règles de budgets § 4 et § 6 de l'annexe (Luau pur) | oui |
| `build/asset-build/chest/` | aperçu PNG, rapport JSON, OBJ, STL, HTML | non (ignoré) |

Règle : la source et le GLB vivent dans `assets/<jeu>/<asset>/`, hors de `src/` (Rojo ne mappe que
`src/`). Le script remplace le GLB suivi à chaque build réussi.

## 3. Rebuild du GLB

Prérequis : le binaire GeoMeshy. Ordre de recherche du script :

1. variable d'environnement `GEOMESHY_BIN` (chemin du binaire) ;
2. `geomeshy` dans le `PATH` ;
3. clone local compilé : `build/asset-compare/GeoMeshy/target/release/geomeshy`, puis
   `.../target/debug/geomeshy` ;
4. `build/GeoMeshy/target/release/geomeshy`, puis `build/GeoMeshy/target/debug/geomeshy`.

Compilation dans le workspace cloud (déjà faite ici ; à refaire dans un autre workspace) :

```bash
git clone https://github.com/LucasLuchetta/GeoMeshy.git build/asset-compare/GeoMeshy
cd build/asset-compare/GeoMeshy && git checkout 38ff421
cargo build --locked -p geomeshy-cli --bin geomeshy   # debug : ~2 min sur 2 vCPU
```

Rust s'installe avec rustup (`curl https://sh.rustup.rs -sSf | sh -s -- -y --profile minimal`).
Le profil `release` (`lto = true`) est beaucoup plus long à compiler ; les temps de build ci-dessus
utilisent le binaire debug.

Commande, depuis la racine du dépôt :

```bash
lune run scripts/build-asset.luau                                   # coffre par défaut
lune run scripts/build-asset.luau assets/BLOCK_EXPRESS/chest/chest.rhai
```

Sortie attendue :

```text
Asset built: assets/BLOCK_EXPRESS/chest/chest.glb (15128 bytes) in ~250–360 ms
  GLB: triangles=132 primitives=1 attributes=COLOR_0+NORMAL+POSITION generator=…
  triangles=132 parts=11 colors=6 open_edges=0 nonmanifold_edges=0
  size=20.40 x 16.01 x 9.39 (W x H x D studs)
  manifest: assets/assets-budget.json (chest updated)
  work dir: build/asset-build/chest (preview, report, OBJ, STL, HTML; ignored by Git)
```

`parts=11` compte les composants connexes : les 11 boîtes restent des volumes fermés dans un seul
mesh. Après un rebuild réussi : commiter la source, le GLB et `assets/assets-budget.json` (le script
met à jour triangles, MeshParts, couleurs, taille et date du manifeste). Ne pas éditer `chest.glb`
à la main.
Ne pas remplacer `join(parts).named("chest")` par `mesh_union_many` : l'union volumétrique donne
63 200 triangles en 13 s, une seule couleur et des arêtes arrondies (hors budget).

## 4. Import dans Roblox Studio

Non testé dans Studio à ce jour (pas de PC disponible) ; la procédure suit la documentation Roblox
et doit être validée au premier import.

1. Studio → **File → Import 3D…** → choisir `assets/BLOCK_EXPRESS/chest/chest.glb`.
2. Laisser les réglages par défaut ci-dessous (volet Import Settings de l'aperçu) :

| Groupe | Réglage | Valeur | Effet |
| --- | --- | --- | --- |
| File General | Import Only As Model | activé (défaut) | un seul asset importé |
| File Transform | World Forward / World Up | Front / Top (défauts) | coffre debout, façade vers l'avant |
| File Geometry | Scale Unit | **Studs** (défaut) | 1 unité du GLB = 1 stud : 20,4 × 16,01 × 9,39 studs |
| File Geometry | Merge Meshes | désactivé (défaut) | inutile : le GLB a déjà 1 mesh |
| Object Geometry | **Ignore Vertex Colors** | **désactivé (défaut)** | garde les couleurs par sommet (`COLOR_0`) |
| Object Geometry | Make Double Sided | désactivé (défaut) | faces simples, moins coûteux |

3. Cliquer **Import**. Résultat attendu : un `Model` avec un seul `MeshPart` nommé `chest`.
4. **Après import** : sélectionner le MeshPart et mettre `Color` sur **blanc (255, 255, 255)**.
   Roblox multiplie la couleur par sommet par la couleur du MeshPart : un `Color` non blanc
   assombrit ou teinte le coffre.

### Sources Roblox

- [3D Importer](https://create.roblox.com/docs/art/modeling/3d-importer) (mis à jour le 31/03/2026) :
  la compatibilité gLTF/GLB inclut « Vertex colors » ; `Object Geometry → Ignore Vertex Colors` :
  « If enabled, ignores the vertex color data in the child object. By default, this is disabled. »
- [Importer](https://create.roblox.com/docs/studio/importer) : `.gltf` et `.glb` supportent les
  « vertex colors ».
- [Open Cloud Upload Support for More Asset Types](https://devforum.roblox.com/t/open-cloud-upload-support-for-more-asset-types/4022082)
  (équipe Roblox, 28/10/2025) : un `.glb` d'exemple à couleurs par sommet (`BoxVertexColors.glb`,
  attribut `COLOR_0`) s'importe « as expected ».
- [Vertex Colored Meshes using Blender and Studio](https://devforum.roblox.com/t/vertex-colored-meshes-using-blender-and-studio/3050119)
  (équipe Roblox, 02/07/2024) : les couleurs par sommet s'affichent dans Studio et sont
  multipliées par `Color` / `BrickColor` du MeshPart.

La documentation Roblox ne nomme pas l'attribut `COLOR_0` : c'est le nom standard de la
spécification glTF 2.0, et c'est celui que GeoMeshy écrit dans le GLB.

### Contrôle du premier import (à faire une fois)

| Point | Attendu |
| --- | --- |
| Hiérarchie | 1 `Model` → 1 `MeshPart` nommé `chest` |
| Taille | ≈ 20,4 × 16,01 × 9,39 studs (plus grand côté ≈ 20 studs) |
| Triangles | 132 |
| Couleurs | couvercle bois clair, corps bois foncé, sangles gris bleuté, coins et plaque or, loquet jaune clair, trou de serrure sombre |
| Couleurs ternes ou sombres | `MeshPart.Color` n'est pas blanc → le remettre sur blanc |
| Couleurs absentes | vérifier `Ignore Vertex Colors` désactivé à l'import ; sinon repli : atlas de textures 4 teintes par face ([annexe](ANNEXE_BUDGET_POLYGONES.md)) |

### Limites connues

- Le GLB ne contient ni matériaux nommés ni textures : seulement des couleurs par sommet.
- Le mesh contient 11 volumes fermés jointifs (faces internes conservées), dans 1 seul nœud et
  132 triangles.
- Les réglages ci-dessus n'ont pas encore été vérifiés dans Roblox Studio : le tableau de contrôle
  est à valider au premier import.

## 5. Manifeste et audit des budgets

`assets/assets-budget.json` est le manifeste suivi des assets. Chaque entrée déclare :

| Champ | Rôle |
| --- | --- |
| `id`, `name`, `category` | identifiant (= nom du fichier source), libellé, ligne de budget § 4 de l'annexe (`chest`, `brio`, `locomotive_t0`, `wagon`, `echo_common`…) |
| `source`, `glb` | chemins de la source Rhai et du GLB |
| `triangles`, `meshParts`, `colors`, `bytes`, `sizeStuds` | champs mesurés, réécrits par `scripts/build-asset.luau` |
| `tonesPerFace`, `placeholder` | déclarés à la main : 4 par défaut, 2 pour un petit décor (max ≤ 80 triangles), 1 pour un placeholder, 16 pour la liste fermée des assets héros |
| `notes` | commentaire libre |

Une nouvelle entrée doit d'abord être déclarée à la main dans le manifeste (catégorie et
`tonesPerFace`) ; `build-asset` refuse de construire un asset non déclaré.

Audit (même commande que dans la CI) :

```bash
lune run scripts/audit-assets.luau
lune run scripts/audit-assets.luau --manifest assets/assets-budget.json
```

L'audit lit chaque GLB augmenté du manifeste (`scripts/lib/Glb.luau` : triangles, primitives =
MeshParts, attributs), exige que les valeurs déclarées correspondent au GLB, puis applique
`src/shared/Game/AssetBudget.luau` :

- triangles > maximum de la catégorie → erreur ; > cible → avertissement ;
- MeshParts > maximum de la catégorie → erreur ;
- teintes par face hors règle → erreur ;
- catégorie inconnue, GLB absent ou invalide, source absente → erreur ;
- `scenes` déclarées dans le manifeste : somme des `parts[].triangles` + `avatars × 2 000`,
  plafond mobile dépassé → erreur, cible dépassée → avertissement.

Code de sortie 1 en cas d'erreur, 0 sinon (les avertissements n'échouent pas). Les tests
`tests/unit/AssetBudget.test.luau` couvrent les règles et le coffre réel du dépôt (132 triangles,
1 MeshPart, `COLOR_0`, 0 avertissement).
