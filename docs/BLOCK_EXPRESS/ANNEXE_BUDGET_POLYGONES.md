# BLOCK EXPRESS — Annexe : budget de polygones et règle des 4 teintes par voxel

[Sommaire](README.md) · [Partie 1](GDD_1_MONDE_TRAIN_ECHOS.md) ·
[Partie 2](GDD_2_GAMEPLAY_MULTIJOUEUR_MONETISATION.md) ·
[Partie 3](GDD_3_ARCHITECTURE_TECHNIQUE.md) · [Partie 4](GDD_4_UI_PHASES_PUBLICATION.md) ·
[Démo coffre](demo/README.md)

Cette annexe complète le § 9.6 de la [partie 3](GDD_3_ARCHITECTURE_TECHNIQUE.md). Elle fixe deux
règles obligatoires pour tout asset voxel de BLOCK EXPRESS :

1. **Détail par la couleur** : les assets sont détaillés en couleurs, sans ajouter de géométrie
   (4 teintes par face de voxel par défaut, 16 teintes au maximum pour la liste fermée des assets
   héros, 0 triangle en plus ; limites chiffrées au § 2).
2. **Budget** : chaque asset et chaque scène reste dans les budgets de triangles ci-dessous.

La [démo comparative du coffre](demo/README.md) vérifie la règle sur un asset réel de la liste :
144 triangles, 288 zones perçues avec 4 teintes par face (1 152 zones avec 16 teintes), contre
576 triangles pour la même finesse réelle en voxels de 2 studs.

## 1. Règles de comptage

- L'unité de compte est le **triangle** (Roblox rend des triangles). 1 face carrée = 2 triangles.
- Un `Part` cubique Roblox = **12 triangles** (6 faces, aucune face cachée n'est retirée).
- Un `MeshPart` voxel = uniquement les **faces exposées** : 2 triangles par face visible.
- Limite Roblox : **20 000 triangles par mesh** (Studio décime au-delà). Nos assets restent tous
  sous 2 500 triangles, sauf le terrain d'île (12 000 max).
- Repère Roblox : le staff recommande environ **500 000 triangles et 500 draw calls « in scene »**
  pour 60 i/s sur 90 % des téléphones. Nos plafonds internes sont bien plus bas pour garder de la
  marge.
- Les collisions ne comptent pas dans le rendu : `CollisionFidelity = Box` ou `Hull`, jamais
  `Default`.
- En Roblox, les MeshParts d'un même biome partagent un atlas : le coût réel est le nombre de
  triangles visibles, pas le nombre de couleurs.

## 2. Technique : 4 couleurs par voxel, sans triangle en plus

Un voxel mesure 4 studs. Une face = 1 quad = 2 triangles = **4 teintes** grâce à une texture dédiée.

- **Tuile 2 × 2** : chaque tuile fait 8 × 8 px, avec 4 quadrants de 4 × 4 px (clair, base, foncé,
  très foncé). Appliquée sur une face de 4 studs, elle montre 4 sous-blocs de 2 studs.
- **Variante 16 teintes (assets héros)** : même principe avec une tuile **4 × 4** (16 quadrants,
  face perçue en 16 cases de 1 stud). La tuile fait 16 × 16 px dans l'atlas **héros dédié**
  128 × 128 px (64 tuiles de 16 × 16 px). Les 16 teintes sont interpolées entre les 4 teintes du
  matériau. 0 triangle en plus. Démo : 1 152 zones perçues pour 144 triangles (0,125 triangle par
  zone).
- **Résultat** : le cerveau lit 4 voxels au lieu d'un. La densité perçue est multipliée par 4, avec
  0 triangle ajouté.
- **Atlas** : 64 × 64 px par biome (64 tuiles de 8 × 8 px) et 128 × 128 px pour les trains, Échos et
  props communs (256 tuiles de 8 × 8 px). Les assets héros à 16 teintes ont leur **atlas héros
  dédié** : 128 × 128 px, 64 tuiles de 16 × 16 px. `SurfaceAppearance.ColorMap`,
  `ResamplerMode = Pixelated`, roughness 0,9, metallic 0.
- **Par matériau** : 3 tuiles (dessus plus clair, côté médian, dessous plus sombre) + 1 tuile
  « biseau » (clair en haut à gauche, foncé en bas à droite, liseré sombre) pour les arêtes clés. Un
  matériau = 4 teintes fixes.
- **NormalMap optionnelle** (64 × 64 px) sur les assets héros (locomotive, Échos épiques et
  légendaires, coffres) : simule le biseau et le relief. Désactivée en qualité Performance.
- **Contraintes** : UV dans [0, 1] uniquement (donc pas de fusion gloutonne sur les faces
  texturées), faces cachées supprimées du maillage, pas de volumes intérieurs maillés. Tous les
  matériaux d'un biome vivent dans le même atlas : un seul `SurfaceAppearance` par MeshPart.
- **Lave, cristaux lumineux et néons** : MeshParts/Parts en matériau `Neon` (couleur ou 2–3 teintes
  par petits blocs). Budget compté à part, très faible.
- **Limites de teintes par face (règle chiffrée)** :

  | Niveau | Limite (teintes / face) | Tuile | Atlas | Assets concernés |
  | --- | --- | --- | --- | --- |
  | Héros (exception) | **16 maximum**, jamais plus | 4 × 4 (16 × 16 px, 4 × 4 px par case) | **Atlas héros dédié** : 128 × 128 px, 64 tuiles de 16 × 16 px | Liste fermée : les 3 coffres (Bois, Verre, Or), la locomotive T0 et ses kits T1–T5, Brio, les 5 Échos légendaires (10 assets max) |
  | Défaut | **4** | 2 × 2 (8 × 8 px, 4 × 4 px par case) | Atlas biome 64 × 64 px (64 tuiles) ou atlas commun 128 × 128 px (256 tuiles) | Tous les autres assets vus de près : wagons, Échos communs, rares et épiques, nœuds, interactifs, props ≥ 100 tris |
  | Petit décor | **2** | 2 × 2 (2 teintes utilisées, 8 × 8 px) | Atlas biome ou atlas commun | Petits décors ≤ 80 triangles (clôtures, cailloux, props de fond) |
  | Placeholder | **1** (couleur unie) | — | — | Développement uniquement, à remplacer avant la phase 8 |

- **Liste fermée des assets héros (V1)** : 3 coffres + locomotive T0 (kits T1–T5 compris) + Brio +
  5 Échos légendaires = **10 assets**. Leurs matériaux partagés (bois, métal sombre, or, cuivre, et
  2 matériaux par Écho légendaire, soit 14 matériaux) tiennent dans l'atlas héros : 14 × 4 tuiles
  (3 orientations + biseau) = 56 tuiles sur 64. Tout nouvel asset héros passe par une mise à jour
  de cette liste ; un asset hors liste reste à 4 teintes.
- **Maximum absolu : 16 teintes par face.** Au-delà (8 × 8 = 64 cases), les cases feraient 0,5 stud :
  illisibles en jeu et effacées par le filtrage. Aucun asset ne dépasse 16.

- **Repli temporaire** pendant le développement, si les textures ne sont pas encore téléversées :
  4 quads colorés par face (8 triangles) ou 4 voxels séparés. À remplacer avant la phase 8.

**Gain chiffré**

| Cas | Méthode géométrique | Méthode 4 teintes | Gain |
| --- | --- | --- | --- |
| 1 face de 4 studs | 4 cubes de 2 studs = 48 tris | 1 face = 2 tris = 4 sous-faces de 2 studs | ÷ 24 |
| 1 cube isolé | — | 12 tris = 24 sous-faces apparentes | 0,5 tri par sous-face |
| Mur de 8 × 4 voxels, 1 face vue | 32 Parts = 384 tris | 32 faces × 2 = 64 tris, 128 sous-faces | ÷ 6 |
| Dessus d'île 40 × 40 voxels | 1 600 Parts = 19 200 tris, ou 12 800 tris pour la même densité perçue à 2 studs | 3 200 tris, 6 400 sous-faces de 2 studs apparentes | ÷ 6, × 4 de détail perçu |
| Arbre géant (90 cubes) | 90 Parts = 1 080 tris, 90 instances | 1 MeshPart ≈ 300 tris, 1 instance | ÷ 3,6 tris, ÷ 90 instances, × 4 perçu |
| Écho (110 faces exposées) | 110 cubes = 1 320 tris | 220 tris, 440 sous-faces apparentes | ÷ 6, × 4 perçu |
| Coffre (démo, 36 voxels, 72 faces) | Référence 2 studs : 576 tris | 144 tris, 288 zones perçues | ÷ 4, × 4 perçu |
| Coffre en 16 teintes (démo) | Référence 2 studs : 576 tris, 288 zones | 144 tris, 1 152 zones perçues | ÷ 4 tris, × 4 zones (16× le rapport) |

## 3. Palettes : 4 teintes par matériau (exemples)

| Matériau | Clair | Base | Foncé | Très foncé |
| --- | --- | --- | --- | --- |
| Feuillage Sylve | `#8FE08A` | `#5FBF6B` | `#3E9A57` | `#2A6E44` |
| Bois de Sylve | `#C99A63` | `#A97845` | `#83592F` | `#5E3D1F` |
| Terre | `#9B7653` | `#7A5A3E` | `#5C422D` | `#3F2D1E` |
| Pierre | `#A8B0BA` | `#838D99` | `#626C78` | `#454E59` |
| Sable / Verre | `#FFE3A3` | `#F2C36B` | `#D19A45` | `#A6742C` |
| Cristal ambre | `#FFD27A` | `#F2A83B` | `#C77A1F` | `#8C5012` |
| Quartz | `#B8F2E6` | `#7FD9CC` | `#4FB3A9` | `#2F817C` |
| Glace | `#DDF6FF` | `#A8E1F5` | `#74BEDB` | `#4A92B3` |
| Neige | `#FFFFFF` | `#EAF4FA` | `#CFE1EE` | `#AEC7DB` |
| Nuage | `#FFFFFF` | `#F4ECF9` | `#E2D4F0` | `#C9B4DF` |
| Basalte | `#5C5A66` | `#403E4A` | `#2B2933` | `#19181F` |
| Cuivre | `#F2C29B` | `#D68F5C` | `#A8623A` | `#733D22` |
| Or | `#FFE98A` | `#F2C14E` | `#C9922D` | `#8E6418` |
| Métal sombre (fers) | `#8D96A3` | `#6A7380` | `#4A525E` | `#2F3540` |

Règle : 4 teintes par matériau, jamais plus ; les teintes suivent l'orientation de la face
(dessus = clair, côté = base/foncé, dessous = très foncé).

## 4. Budget par asset

| Asset | Cible (tris) | Max (tris) | MeshParts max | Couleurs et remarques |
| --- | --- | --- | --- | --- |
| Voxel unité (Part cube, 4 studs) | 12 | 12 | — | 4 teintes/face via atlas ; mesh censuré : 2–10 tris |
| Terrain d'île (sol, falaises, strates) | 8 000 | 12 000 | 2 | 4 teintes/face, 1 atlas biome, faces exposées seulement |
| Quai de biome | 400 | 800 | 2 | 4 teintes/face |
| Grand prop : arbre géant | 350 | 500 | 2 | 4 teintes/face (feuillage + bois) |
| Grand prop : champignon géant | 250 | 350 | 1 | 4 teintes/face |
| Arbre / buisson standard | 60 | 120 | 1 | 4 teintes (2 admis si ≤ 80 tris) |
| Cristal / flèche / arche | 60 | 200 | 1 | 4 teintes + `Neon` si lumineux |
| Bloc de glace / stalagmite | 100 | 250 | 1 | 4 teintes |
| Nuage / îlot décoratif | 80 | 200 | 1 | 4 teintes |
| Roche / colonne de basalte | 60 | 200 | 1 | 4 teintes |
| Petit prop (fleur, lanterne, panneau, banc, clôture) | 30 | 80 | 1 | 2 teintes admises ; 4 si le budget suit |
| Nœud de ressource commun | 60 | 150 | 1 | 4 teintes |
| Nœud rare | 150 | 300 | 1 | 4 teintes + halo `Neon` |
| Grande veine co-op | 300 | 500 | 1 | 4 teintes + `Neon` |
| Coffre (asset héros) | 150 | 350 | 2 | 16 teintes (atlas héros) + NormalMap 64 px (démo : 144 tris ; 288 zones à 4 teintes, 1 152 à 16) |
| Interactif (totem, cloche, socle, vanne, autel, girouette) | 100 | 300 | 2 | 4 teintes (+ `Neon` si actif) |
| Gare : bâtiment principal | 4 000 | 6 000 | 4 | 4 teintes, 1 atlas commun |
| Gare : module (quai, tableau, horloge, lampadaire, banc, panneau, clôture) | 150 | 400 | 1–2 | 4 teintes |
| Brio (PNJ, asset héros) | 800 | 1 500 | 4 | 16 teintes (atlas héros) |
| Locomotive T0 (asset héros) | 1 800 | 2 500 | 6 | 16 teintes (atlas héros) + NormalMap ; modules T1–T5 : ≤ 300 tris chacun |
| Wagon (coque + intérieur fixe) | 1 100 | 1 600 | 5 | 4 teintes + NormalMap coque ; 6 types |
| Objet d'intérieur interactif (établi, lit, coffre, cheminée, parcelle, socle, siège) | 60 | 250 | 1–2 | 4 teintes |
| Topper / décoration de wagon | 40 | 150 | 1 | 2–4 teintes |
| Convoi complet (7 voitures) | 9 500 | 12 000 | 30 | Somme locomotive + 6 wagons |
| Écho commun | 300 | 450 | ≤ 4 | 4 teintes, ≤ 25 parties |
| Écho rare | 500 | 650 | ≤ 4 | 4 teintes + particules |
| Écho épique | 750 | 1 000 | ≤ 4 | 4 teintes + NormalMap |
| Écho légendaire (asset héros) | 1 100 | 1 500 | ≤ 4 | 16 teintes (atlas héros) + NormalMap + aura |
| Variante chroma | +0 | +0 | 0 | Même maillage, autre tuile + particules |
| VFX (mesh d'émetteur) | 0–20 | 60 | — | Pool de 24, ≤ 6 émetteurs actifs par île |
| UI (icônes, illustrations) | 0 | 0 | — | 45 icônes 48 × 48 px, 3 illustrations 512 × 512 px |

## 5. Budget d'une île (par biome)

| Poste | Quantité | Tris unitaires | Sous-total |
| --- | --- | --- | --- |
| Terrain | 1 | 8 000 | 8 000 |
| Grands props (arbres, champignons, structures) | 12 | 400 | 4 800 |
| Props moyens | 20 | 130 | 2 600 |
| Petits props | 40 | 40 | 1 600 |
| Nœuds de ressources (rares inclus) | 20 | 100 | 2 000 |
| Interactifs | 8 | 180 | 1 440 |
| Coffres | 2 | 250 | 500 |
| Quai | 1 | 600 | 600 |
| **Total** | | | **21 540** |

Budget île : **cible 25 000 triangles, plafond 30 000**. Marge de 15–25 % pour les variantes de
plan et les événements.

## 6. Budget par scène (ce qui est rendu à l'écran)

| Scène | Contenu | Cible | Plafond mobile | Plafond PC |
| --- | --- | --- | --- | --- |
| Gare | Gare 12 000 + 8 locomotives garées 14 400 + PNJ 1 200 + props 2 000 + VFX 1 000 + 8 avatars 16 000 | 47 000 | 100 000 | 200 000 |
| Exploration d'île | Île 21 500 + convoi 9 500 + 8 Échos actifs 5 600 + VFX 2 000 + 8 avatars 16 000 | 55 000 | 120 000 | 250 000 |
| Voyage | Convoi 9 500 + voie 1 500 + corridor 2 000 + île qui approche 15 000 + VFX 1 000 + 8 avatars 16 000 | 45 000 | 90 000 | 180 000 |

Les avatars Roblox (8 × 2 000 triangles forfaitaires) sont comptés par prudence : ils ne dépendent
pas de nos assets. On garde ainsi 60 à 70 % de marge sous le repère Roblox de 500 000 triangles.

## 7. Budget des textures

| Ressource | Format | Poids décompressé | Quantité | Total |
| --- | --- | --- | --- | --- |
| Atlas de biome (ColorMap) | 64 × 64 PNG, 64 tuiles de 8 × 8 px | 16 Ko | 5 | 80 Ko |
| Atlas commun (trains, Échos, props) | 128 × 128 PNG, 256 tuiles de 8 × 8 px | 64 Ko | 1 | 64 Ko |
| Atlas héros dédié (16 teintes) | 128 × 128 PNG, 64 tuiles de 16 × 16 px | 64 Ko | 1 | 64 Ko |
| NormalMap héros (option) | 64 × 64 PNG | 16 Ko | 4 | 64 Ko |
| Atlas d'icônes UI | 512 × 512 PNG | 1 Mo | 1 | 1 Mo |

Règles : aucune texture 3D au-dessus de 128 × 128 px en V1, `Pixelated` obligatoire, pas de jeux de
textures multiples par mesh. Les deux atlas 128 × 128 px sont distincts : atlas commun (4 teintes) et
atlas héros (16 teintes, réservé à la liste fermée). Téléversement des PNG via Studio (Asset Manager) ou Open Cloud Assets
une fois la clé disponible ; les fichiers sources restent dans le dépôt (`src/assets/textures/`).

## 8. Démo comparative : un coffre voxel en 1, 2, 4 ou 16 teintes par face

![Comparaison des quatre variantes du coffre voxel](demo/comparaison_coffre.png)

![Coffre voxel : 4 teintes par face, 16 teintes par face, référence haute densité](demo/comparaison_coffre_4_16_hp.png)

- Variantes **A** (1 couleur par voxel), **B** (2 teintes par face) et **C** (4 teintes par face)
  partagent exactement la même géométrie : 36 voxels de 4 studs, 72 faces exposées, **144 triangles**.
- **D** est la référence « vrais polygones » : 288 voxels de 2 studs, 1 teinte unie par voxel,
  **576 triangles**.
- Avec 4 teintes par face, **C** affiche 288 zones de couleur perçues pour 144 triangles, soit
  4 × moins de triangles que **D** pour le même nombre de zones ; **0,5 triangle par zone perçue**.
- Variante **E** (16 teintes par face, tuile 4 × 4) : même maillage, **144 triangles**, 16 zones
  par face = **1 152 zones perçues** (0,125 triangle par zone), 4 × plus que D pour 4 × moins de
  triangles. Variante réservée à la liste fermée des assets héros (atlas héros dédié).
- Conclusion : 4 teintes par face = règle par défaut (coffre : 144 tris, sous la cible de 150) ;
  16 teintes = maximum de détail perçu (0 triangle en plus) réservé à la liste fermée des assets héros ; 2 teintes =
  repli acceptable pour les petits décors ; 1 couleur = réservée aux placeholders.

Détail complet, images séparées et script reproductible : [`demo/README.md`](demo/README.md).

## 9. Contrôle et pipeline

- **Manifeste** : chaque mesh exporté déclare son nombre de triangles (`assets-budget.json` généré
  par le script voxel).
- **Script** : `scripts/audit-assets.luau` vérifie chaque asset contre la table du § 4, les limites
  de teintes (4 par défaut, 16 au plus pour la liste fermée héros avec l'atlas héros dédié, 2 pour
  les décors ≤ 80 tris, 1 pour les placeholders) et chaque scène contre les plafonds du § 6 (les
  budgets de scène additionnent les assets et les avatars forfaitaires).
- **Test** : `tests/unit/AssetBudget.test.luau` échoue si un budget est dépassé ; intégré à la CI
  existante (`verify-project` + tests unitaires).
- **Export voxel** : grille → suppression des faces internes → UV vers les tuiles de l'atlas → `.glb`
  → import Studio → `SurfaceAppearance` (ColorMap + NormalMap éventuelle) → `MeshPart` avec
  `RenderFidelity = Automatic` (sauf locomotive et Échos héros : `Precise`).
- **En cas de dépassement** : supprimer des voxels décoratifs, remplacer la géométrie par une tuile
  4 teintes, partager l'atlas, couper les ombres des petits props (`CastShadow = false`), simplifier
  la collision (`Box`/`Hull`).
- **Portes de validation** : phase 3 (île de la Forêt ≤ 25 000 tris et manifeste valide), phase 5
  (chaque Écho ≤ 1 500 tris), chantier des biomes 2–5 (chaque île ≤ 25 000 tris), phase 9 (mesures
  des scènes complètes dans l'onglet Performance de Studio, sur mobile et PC).

[Retour au sommaire](README.md)
