# Démo — Un coffre voxel : 1, 2 ou 4 teintes par face

Cette démo compare quatre façons de colorer **un seul asset simple de BLOCK EXPRESS, le coffre**
(budget : cible 150 triangles, maximum 350 triangles, 2 MeshParts maximum). La géométrie de base est
identique dans les variantes A, B et C ; seule la couleur change.

![Comparaison des quatre variantes du coffre voxel](comparaison_coffre.png)

## Variantes

| Variante | Principe | Image |
| --- | --- | --- |
| **A · 1 couleur par voxel** | Une teinte unie par face (palette « base »). | [coffre_1_couleur.png](coffre_1_couleur.png) |
| **B · 2 teintes par face** | Moitié haute claire, moitié basse foncée (2 des 4 teintes). | [coffre_2_teintes.png](coffre_2_teintes.png) |
| **C · 4 teintes par face (2 × 2)** | Quatre quadrants par face : clair (haut-gauche), base (haut-droit), foncé (bas-gauche), très foncé (bas-droit). | [coffre_4_teintes.png](coffre_4_teintes.png) |
| **D · Référence haute densité** | Vrais voxels de 2 studs (grille × 2, soit 8 × plus de voxels), 1 teinte unie par voxel. | [coffre_reference_haute_densite.png](coffre_reference_haute_densite.png) |

## Modèle et méthode de comptage

- **Coffre** : grille de 5 × 4 × 2 voxels de 4 studs (20 × 16 × 8 studs), soit 36 voxels : corps
  5 × 3 × 2, couvercle bombé 3 × 1 × 2, deux colonnes de ferrures (métal sombre), coins dorés et
  serrure + loquet dorés sur la façade.
- **Triangles** : seules les faces exposées sont comptées (une face entre deux voxels voisins est
  supprimée), sur les 6 orientations, et chaque face carrée vaut 2 triangles. Aucune face n'est
  ajoutée par les teintes.
- **4 teintes en Roblox** : chaque face de 4 studs reçoit une tuile de texture 2 × 2 (4 quadrants
  de 2 studs). La tuile vient d'un atlas (SurfaceAppearance, `ColorMap`, `ResamplerMode = Pixelated`) :
  **0 triangle en plus**. Dans cette démo, les quadrants sont dessinés directement pour montrer le
  rendu attendu (ce n'est pas de la géométrie de jeu).
- **Palettes** (clair / base / foncé / très foncé) :
  - Bois : `#C99A63` / `#A97845` / `#83592F` / `#5E3D1F`
  - Métal : `#8D96A3` / `#6A7380` / `#4A525E` / `#2F3540`
  - Or : `#FFE98A` / `#F2C14E` / `#C9922D` / `#8E6418`
- **Référence D** : chaque voxel de 4 studs est remplacé par 8 sous-voxels de 2 studs ; chaque
  sous-voxel reçoit une teinte unie de sa palette selon sa position (clair en haut à gauche et à
  l'arrière, très foncé en bas à droite et à l'avant).
- **Ombrage** : léger ombrage par orientation de face (dessus × 1,00 ; façade × 0,88 ; côté droit
  × 0,76), identique pour toutes les variantes, pour la lisibilité 3D.

## Mesures

| Variante | Voxels | Faces exposées | Triangles | Zones de couleur perçues | Triangles / zone | Budget coffre (max 350) |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| A · 1 couleur par voxel (4 studs) | 36 | 72 | **144** | 72 | 2,00 | OK (cible 150) |
| B · 2 teintes par face (4 studs) | 36 | 72 | **144** | 144 | 1,00 | OK (cible 150) |
| C · 4 teintes par face (4 studs) | 36 | 72 | **144** | **288** | **0,50** | OK (cible 150) |
| D · Référence 2 studs (1 teinte) | 288 | 288 | **576** | 288 | 2,00 | Hors budget (démonstration) |

Lecture : « zones de couleur perçues » = nombre de zones visibles par face × faces exposées
(1 par face en A, 2 en B, 4 en C). Pour D, ce sont les faces réelles de 2 studs.

## Ce que la comparaison montre

- **A (1 couleur)** : 144 triangles, mais chaque face est un aplat uniforme. Le coffre reste lisible
  grâce aux matériaux, mais il paraît grossier. **À éviter hors placeholder.**
- **B (2 teintes)** : même coût (144 triangles). Le contraste haut/bas donne un effet de planches et
  un volume correct en petit. C'est **suffisant pour les tout petits décors** (≤ 80 triangles, props
  de fond, clôtures, cailloux) où 4 teintes seraient trop petites à l'écran ou trop bruitées.
- **C (4 teintes)** : même coût que A et B (144 triangles), mais **288 zones de couleur perçues**,
  soit 4 × plus de détail perçu que A et 2 × plus que B. Chaque face se lit comme 4 sous-blocs de
  2 studs. C'est le **meilleur rapport détail / triangle** : à utiliser par défaut pour tout asset
  vu de près (coffres, wagons, créatures, nœuds de ressources, props ≥ 100 triangles).
- **C face à D** : D montre ce que coûterait une vraie finesse géométrique de 2 studs avec une
  couleur unie par voxel : **576 triangles** (4 × plus que C) et 288 faces réelles de 2 studs. C
  affiche le même nombre de zones perçues (288) pour **144 triangles**, soit **4 × moins de
  triangles**. Le rendu de D est un peu plus irrégulier (mosaïque), celui de C plus ordonné
  (dégradé haut-gauche → bas-droit) ; les deux se ressemblent à distance de jeu.

**Conclusion honnête** : 4 teintes par face = meilleure illusion de polygones, recommandée par
défaut et retenue pour le coffre (144 triangles, sous la cible de 150). 2 teintes = repli acceptable
pour les petits décors. 1 couleur = uniquement pour les placeholders ou les faces jamais vues de
près. La référence haute densité (D) prouve le coût évité : 576 triangles au lieu de 144 pour le
même niveau de détail perçu.

## Fichiers

| Fichier | Rôle | Poids |
| --- | --- | ---: |
| `comparaison_coffre.png` | Planche 2 × 2 (A–D) + zoom sur une face de bois | 289 Ko |
| `coffre_1_couleur.png` | Variante A seule (900 × 760 px) | 44 Ko |
| `coffre_2_teintes.png` | Variante B seule (900 × 760 px) | 66 Ko |
| `coffre_4_teintes.png` | Variante C seule (900 × 760 px) | 78 Ko |
| `coffre_reference_haute_densite.png` | Variante D seule (900 × 760 px) | 73 Ko |
| `generer_comparaison.py` | Script générateur reproductible (imprime les mesures) | — |

## Relancer la génération

```bash
python3 docs/BLOCK_EXPRESS/demo/generer_comparaison.py
```

Prérequis :

- **Pillow** (`python3 -m pip install pillow`).
- Une **police TrueType avec les accents français** (DejaVuSans, Arial, Liberation Sans…). Le script
  cherche dans `DEMO_FONT_DIR` (variable d'environnement), `~/.fonts`, `~/.local/share/fonts`, puis
  les dossiers système usuels (Linux, macOS, Windows). Sans police trouvée, un avertissement
  s'affiche et les accents peuvent manquer. Exemple : `DEMO_FONT_DIR=/chemin/vers/fontes`.

## Limites

- Une seule mesure sur un seul asset (le coffre) ; les autres budgets sont dans l'annexe budget de
  polygones de `docs/BLOCK_EXPRESS/`.
- Démo hors moteur Roblox : rendu orthographique simplifié (pas d'éclairage PBR, pas de NormalMap,
  pas de streaming). Les comptes de triangles suivent la règle faces exposées × 2 et n'incluent ni
  LOD ni skinning.
- En Roblox, les quadrants d'une face proviennent d'une tuile de texture 2 × 2 fixe (UV de la face) ;
  ici, les quadrants sont alignés à l'écran (haut-gauche clair) pour une lecture identique sur les
  trois orientations visibles.
