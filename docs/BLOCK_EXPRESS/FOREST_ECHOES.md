# BLOCK EXPRESS — Échos de la Forêt (phase 5, créatures)

Référence GDD partie 1 § 5 et partie 2 § 6.6 (quête 3 « Un Écho à bord »).
Système complet côté serveur, sans asset externe : 10 rigs procéduraux (5 Forêt, 5 Désert prêts
pour le futur biome), spawns pondérés, appâts, apprivoisement, bestiaire, variantes chromatiques,
VFX de rareté, animation de fête et affichage dans le Wagon Exposition.

## Données (`src/shared/Config/CreatureDefs.luau`)

| Biome | Id | Nom | Rareté | Zone | Appât | Parties | Tris |
| --- | --- | --- | --- | --- | --- | ---: | ---: |
| Forêt | `Sporrin` | Sporrin | Commun | Clairière sud | Appât de Sylve | 19 | 228 |
| Forêt | `Brindille` | Brindille | Commun | Lisière ouest | Appât de Sylve | 19 | 228 |
| Forêt | `Chantelune` | Chantelune | Rare | Clairière nord | Appât de Sylve | 20 | 240 |
| Forêt | `Sylvocorne` | Sylvocorne | Épique | Lisière est | Appât de Sylve | 23 | 276 |
| Forêt | `Moussarbre` | Moussarbre | Légendaire | Cœur de la Sylve | Appât de Sylve | 23 | 276 |
| Désert | `Sablix` | Sablix | Commun | Dunes | Appât Minéral | 18 | 216 |
| Désert | `Cristou` | Cristou | Commun | Champ de cristal | Appât Minéral | 19 | 228 |
| Désert | `Miragelle` | Miragelle | Rare | Oasis | Appât Minéral | 20 | 240 |
| Désert | `Dunodon` | Dunodon | Épique | Arche de sable | Appât Minéral | 20 | 240 |
| Désert | `Solarion` | Solarion | Légendaire | Cratère solaire | Appât Minéral | 23 | 276 |

- Chaque rig fait 12–25 Parties (1 Part = 12 triangles, **0 MeshPart**, **4 teintes par face** via
  `TonesPerFace = 4` et `Tint1..Tint4`), sous le budget de sa rareté (commun ≤ 450, rare ≤ 650,
  épique ≤ 1 000, légendaire ≤ 1 500). Les VFX de rareté (0 à 2 Parties) et les 3 Parties de
  traînée chromatique sont comptés dans le budget.
- Le total de 10 créatures actives (2 × les 5 espèces de la Forêt) fait 2 496 triangles ≤ 9 000.
- Attributs du Model : `SpeciesId`, `EchoName`, `Biome`, `Zone`, `Rarity`, `Bait`, `Chroma`,
  `Active`, `State`, `AnimState`, `PartCount`, `Triangles`, `MeshParts = 0`, `TonesPerFace = 4`,
  `SpawnSeed`, `Tamed`, `Celebrating`, `Curious`, `TamedCount`, `LastTamedBy`, `SpawnerActive`.
- Les spawns de la Forêt sont placés à l'écart des nœuds, coffres, totems et tableaux pour ne pas
  déclencher le bestiaire pendant les tests de quêtes existants.

## Règles pures (`src/shared/Game/TameRules.luau`)

- **Raretés** : poids 60 / 27 / 10 / 3 % (Commun, Rare, Épique, Légendaire) ; XP de première
  découverte 20 / 50 / 100 / 250 ; chroma 1/64 (1/100 pour les légendaires) ; +100 XP pour la
  première variante chromatique découverte.
- `rollSpawn(seed, defs, biomeId, secretSolved)` : tire d'abord la rareté (légendaire retiré et
  poids renormalisés sur 97 % tant que le secret du biome n'est pas résolu), puis une espèce
  uniforme dans la rareté. Déterministe (LCG 32 bits + sel).
- `rollChroma(seed, rarity)` : déterministe ; `rollRespawn(seed)` : 60–90 s.
- `consumeBait(baits, preferredBait)` : bon appât (préféré) → consommé, curieux 10 s ; autre appât
  → consommé, mauvais appât, la créature repart 30 s ; aucun appât → rien consommé.
- **Bestiaire** (`profile.bestiary[speciesId]`) : `{ discovered, tamed, chroma, chromaTamed,
  count, chromaCount }`. `discover` paie l'XP une seule fois ; `canTame` / `tame` autorisent une
  fois l'espèce et une fois sa variante chromatique par joueur. Aucun changement de schéma de
  sauvegarde (le champ `bestiary` existait déjà dans `ProfileTemplate`).
- `animPose(state, t, chroma)` : repos (oscillation douce), curieux (petits sauts), fuite
  (oscillation), fête (sauts 1,3 stud + rotation), teinte arc-en-ciel et traînée chromatique.

## Service (`src/server/systems/CreatureService.luau`, `src/server/World/CreatureBuilder.luau`)

- Construit les 10 rigs dans `Island/Echoes` (Désert inactif, sans prompt). Les 5 espèces de la
  Forêt reçoivent `BaitPrompt` (« Poser un appât », maintien 0,3 s, portée 12) et `TamePrompt`
  (« Apprivoiser », maintien 1,5 s, portée 12, activé seulement quand la créature est curieuse).
- **Spawners** : au départ (nouvelle expédition) les 4 espèces non légendaires réapparaissent
  quand un joueur est à moins de 120 studs et que la phase est `Exploring`. Le légendaire
  Moussarbre n'apparaît qu'après résolution du secret `Foret` d'au moins un joueur. Chroma tiré
  au spawn, traînée arc-en-ciel visible et couleurs prismatiques.
- **Découverte** : à 15 studs d'un Écho actif, `profile.bestiary` est mis à jour, XP créditée
  dans `profile.quests.xp` (compteur provisoire) et notification « Bestiaire : … découvert ».
- **Appât** : consomme 1 appât dans `profile.items.baits` (bon : curieux 10 s, prompt
  Apprivoiser activé ; mauvais : repart 30 s puis respawn 60–90 s plus tard).
- **Apprivoisement** : vérifie distance, phase, état curieux et bestiaire ; met à jour
  `bestiary`, `stats.tames`, l'XP ; notifie ; joue l'animation de fête (1,5 s) puis retire le
  spawn et le fait revenir après 60–90 s. Appelle `QuestService.onTamed(player, speciesId)` :
  la quête 3 « Un Écho à bord » se termine désormais par un vrai apprivoisement.
- **Exposition** : si le joueur possède le Wagon Exposition, l'Écho apprivoisé est assigné
  automatiquement au premier socle libre (`ExpositionRules.autoAssign`, 4 socles en N1, 6 en N2).
- **VFX / animations** : Spark (Rare), colonne de lumière (Épique), aura + couronne (Légendaire),
  traînée arc-en-ciel + rotation de teinte (chroma) ; chaque tick applique `animPose` aux Parties
  (les Parties restent non collisionnables et ancrées, `CFrame.Angles` pour l'orientation).
- **API** : `context.creatures = { reset, getActiveCount, getSpeciesState }`. `ExpeditionService`
  appelle `creatures.reset()` à l'embarquement. Aucun change de `ProfileTemplate` (schéma v1).

## Wagon Exposition (`src/shared/Game/ExpositionRules.luau`, `src/server/Train/TrainAssembler.luau`)

- `ExpositionRules.normalize/assign/clear/autoAssign` : 4 socles en N1, 6 en N2+, ids d'Échos
  valides, unicité, remplacement d'un socle.
- `TrainService.trainView` transporte `exposition.slots` du profil ; `TrainAssembler` ajoute
  `ExpositionPedestal5_6`/`6_6` et `ExpositionPad5_6`/`6_6` en N2, et une figurine
  `ExpositionFigure<slot>_<index>` (couleur de rareté, attributs `EchoId`, `Rarity`) sur chaque
  socle occupé ; les figurines sont dans `train.parts` donc suivent le convoi.

## Tests

- `tests/unit/TameRules.test.luau` (5 tests) : 10 000 tirages (60/27/10/3 ±1,2 %), verrouillage
  légendaire sans secret, pool Désert, chroma 1/64 et 1/100, respawn 60–90 s, appâts, bestiaire,
  XP uniques, chroma séparé, 10 rigs/budgets/poids, 10 actifs ≤ 9 000 tris, poses d'animation,
  règles du Wagon Exposition.
- `tests/headless/Creature.test.luau` (2 tests) : 10 rigs construits, 4 espèces actives + légendaire
  verrouillé, quête 1→2 puis découverte (+20 XP), bon appât, apprivoisement → quête 3 complétée via
  `onTamed`, Exposition auto-assignée, animation de fête, respawn 60–90 s, même espèce une fois
  par joueur (chroma à part), Bob peut apprivoiser au spawn suivant, bestiaire persistant,
  mauvais appât 30 s, Moussarbre après le secret, rig chroma + traînée + `applyHue`.
- `tests/headless/TrainAssembly.test.luau` : Exposition N2 (6 socles, figurines, budget wagon),
  N1 (4 socles, 5e slot ignoré).
- Suites existantes inchangées et vertes (Quest 2, FullLoop, Event, Secret, Forest…).

## Limites

- Les 5 rigs du Désert ne sont pas encore spawnés (le biome Désert n'existe pas ; phase biomes).
- Pas d'écran Bestiaire ni de pose manuelle des appâts au sol : l'appât se pose via le prompt de
  la créature ; l'assignation d'un Écho à un socle est automatique (pas encore d'UI de choix).
- Les rigs restent des boîtes colorées (12 tris/Part) avec teintes simulées par attributs ; aucun
  test Studio/visuel réel n'a été fait (pas de PC).
