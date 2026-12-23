# BLOCK EXPRESS — Assemblage du train depuis le profil (phase 2)

Le train est reconstruit depuis l'instantané du profil du chef de convoi : palier de locomotive
(T0–T5), chargement des wagons et palettes de couleurs. Références : GDD partie 1 § 4.1–4.3,
GDD partie 2 § 6.3, GDD partie 3 § 9.4.

## Modules

| Fichier | Rôle |
| --- | --- |
| `src/shared/Game/TrainRules.luau` | Module pur (Lune + Roblox) : table des paliers T0–T5, soute, rendement, trajet, couleurs de locomotive, palettes des 6 wagons, résolution du chargement, calcul des statistiques et plan des voitures. |
| `src/server/Train/TrainAssembler.luau` | Construit le modèle `ActiveTrain` ancré : locomotive (couleur du palier + bande d'accent), jusqu'à 6 voitures (coque grise de 13 studs, couleur de palette, attributs de wagon), zones de trajet et slots d'embarquement. Sans instantané, construit le train T0 par défaut (Maison + Atelier), identique au prototype de la phase 1. |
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
  `CargoCapacity`, `YieldBonusPercent`, `TravelFactor`.

## Limites

- Les voitures restent des coques grises (sol, murs, porte, bandeau) : les 4 modèles de voitures
  détaillés et leurs intérieurs sont une autre tâche de la phase 2.
- Les statistiques sont exposées en attributs et via `TrainRules` ; elles ne pilotent pas encore la
  récolte (rendement), la soute ou la durée de trajet. Aucune interface d'achat de palier ni de
  personnalisation n'existe encore.
- L'assemblage se fait au départ de l'expédition par le chef qui déclenche le départ ; le train
  affiché en gare avant le départ reste le train par défaut.

## Vérifier

```bash
lune run tests/run-unit.luau     # TrainRules.test : 6 tests
lune run tests/run-headless.luau # TrainAssembly.test : 3 tests + FullLoop (5 tests)
lune run tests/run-save.luau     # instantané du train et palettes copiées
```
