# BLOCK EXPRESS — Assemblage du train depuis le profil (phase 2)

Le train est reconstruit depuis l'instantané du profil du chef de convoi : palier de locomotive
(T0–T5), chargement des wagons et palettes de couleurs. Références : GDD partie 1 § 4.1–4.3,
GDD partie 2 § 6.3, GDD partie 3 § 9.4.

## Modules

| Fichier | Rôle |
| --- | --- |
| `src/shared/Game/TrainRules.luau` | Module pur (Lune + Roblox) : table des paliers T0–T5, soute, rendement, trajet, couleurs de locomotive, palettes des 6 wagons, résolution du chargement, calcul des statistiques et plan des voitures. |
| `src/server/Train/TrainAssembler.luau` | Construit le modèle `ActiveTrain` ancré : locomotive détaillée (couleur du palier + bande d'accent), jusqu'à 6 voitures (coque de 13 studs, couleur de palette, attributs de wagon, intérieur Maison/Atelier/Stockage), zones de trajet et slots d'embarquement. Sans instantané, construit le train T0 par défaut (Maison + Atelier). |
| `src/server/systems/TrainService.luau` | `getTrain(key)` fournit l'instantané `{ tier, loadout, wagons, appearance }` (copie isolée du profil, palettes comprises). |
| `src/server/systems/ExpeditionService.luau` | Au départ (déclenchement en gare), reconstruit le train depuis le profil du chef qui lance l'expédition, crée le nouveau `TrainMotion` et publie `TrainTier` / `TrainWagons` dans `ExpeditionState`. |

## Règles (GDD partie 1 § 4.3)

| Palier | Nom | Wagons max | Soute | Rendement | Trajet |
| --- | --- | --- | --- | --- | --- |
| T0 | Vapeur de Bois | 3 | +0 | +0 % | base |
| T1 | Charbon Vif | 4 | +40 | +10 % | −10 % |
| T2 | Éclat d'Ambre | 5 | +80 | +20 % | −15 % |
| T3 | Souffle de Givre | 6 | +120 | +30 % | −20 % |
| T4 | Aile d'Éther | 6 | +160 | +40 % | −35 % |
| T5 | Block Express Originel | 6 | +200 | +50 % | −40 % |

- **Soute** : `150 + bonus du palier + bonus Stockage` (N1 +80, N2 +140, N3 +200), plafonnée à
  **550** ; un Stockage non possédé ne donne rien.
- **Chargement** : les noms de `wagons.loadout` sont résolus vers les 6 types (`Maison`, `Atelier`,
  `Stockage`, `Laboratoire`, `Jardin`, `Exposition`), dans l'ordre du chargement ; les wagons non
  possédés, inconnus ou en double sont ignorés ; le nombre de voitures est plafonné par le palier
  (3 à 6). Sans entrée valide, repli sur les wagons possédés (puis Maison) : le train n'est jamais
  vide.
- **Plan** : locomotive de z = −13 à 0, voitures de 13 studs centrées à −19,5, −32,5, …, −84,5
  (1 locomotive + 6 voitures = 7 véhicules). Chaque voiture porte `WagonId`, `WagonName`,
  `WagonLevel`.
- **Couleurs** : chaque palier a une couleur de corps et une couleur d'accent (distinctes) ; chaque
  wagon a une palette `{ primary (sol), secondary (murs), accent (bandeau) }`. Le profil peut
  surcharger une palette via `appearance.palettes["Maison"]` (ou la clé minuscule) ; les canaux
  manquants ou invalides reprennent la valeur par défaut, les valeurs sont arrondies et bornées à
  0–255.
- **Attributs du modèle `ActiveTrain`** : `Tier`, `TierName`, `MaxWagons`, `WagonCount`,
  `CargoCapacity`, `YieldBonusPercent`, `TravelFactor`, `LocomotiveModel` (`Steam`).

## Modèles procéduraux de voitures (phase 2)

Quatre modèles sont construits en code (blocs `SmoothPlastic`, sans mesh ni texture) : la
locomotive et les voitures **Maison**, **Atelier** et **Stockage**. Toutes les pièces de détail
sont ajoutées à `train.parts` (elles suivent le train via `TrainMotion`), ancrées, et à
`CanCollide = false` pour que les joueurs marchent librement dans les 7 véhicules. L'attribut
`CarModel` de chaque voiture vaut `Maison`, `Atelier`, `Stockage` ou `Standard` (coque seule pour
Laboratoire, Jardin et Exposition, en attendant leurs modèles).

- **Locomotive** (couleurs du palier) : `Cab`, `CabRoof`, `CabWindowLeft/Right`, `Chimney`,
  `ChimneyTop`, `SteamDome`, `Headlamp`, `Cowcatcher`, `LocoNumberPlate`. La vapeur de
  `CarEffects` sort de la cheminée (`SteamEmitter` à (0 ; 10,2 ; −2,6)).
- **Maison** : 4 fenêtres (`MaisonWindow{Left,Right}{Rear,Front}_i`), `MaisonBed`, `MaisonMattress`,
  `MaisonPillow` (couleur d'accent), `MaisonTable`, `MaisonLamp`, `MaisonRug`.
- **Atelier** : 4 fenêtres (`AtelierWindow…`), `AtelierWorkbench`, `AtelierVise`, `AtelierToolBoard`,
  `AtelierTool1/2`, `AtelierCrate` + `AtelierCrateBand` (accent), `AtelierAnvilBase`, `AtelierAnvil`.
- **Stockage** : pas de fenêtre, 8 nervures murales (`StockageRib{Left,Right}{1..4}_i`, accent),
  caisses `StockageCrate1..4` (dont une empilée) et bandes `StockageCrateBand1/2`.

Le mobilier est placé aux extrémités des voitures (z local ≈ carZ ± 4 à 5,7) pour laisser
l'allée centrale, la porte latérale (z = carZ ± 1,5) et les slots d'embarquement (z = carZ ± 2,5)
librés.

## Limites

- Laboratoire, Jardin et Exposition restent des coques génériques (sol, murs, porte, bandeau) :
  seuls la locomotive et les 3 voitures Maison/Atelier/Stockage ont un modèle procédural.
- Les modèles sont faits de blocs unis (pas de mesh, texture, décalcomanie ni siège assis) et le
  rendu n'a pas été vérifié dans Roblox Studio (pas de PC) ; les pièces sont testées en headless.
- Les statistiques de `TrainRules` pilotent la boucle de jeu : rendement (`yieldBonusPercent` ×
  rendement de base 10 par coup, via `HarvestRules.computeYield`), soute (`cargoCapacity` plafonne
  les ressources du profil, 150 à 550, surplus perdu avec alerte) et trajet (`travelFactor` divise
  la vitesse de base : T5 = 100 studs/s, 6 s pour 600 studs). Voir `HARVEST_RULES.md`. Aucune
  interface d'achat de palier ni de personnalisation n'existe encore.
- L'assemblage se fait au départ de l'expédition par le chef qui déclenche le départ ; le train
  affiché en gare avant le départ reste le train par défaut.

## Vérifier

```bash
lune run tests/run-unit.luau     # TrainRules.test : 6 tests
lune run tests/run-headless.luau # TrainAssembly.test : 3 tests + FullLoop (5 tests)
lune run tests/run-save.luau     # instantané du train et palettes copiées
```
