# BLOCK EXPRESS — Phase 9 : optimisation et robustesse

Référence : roadmap phase 9. Cette phase regroupe le budget de triangles/textures et le streaming,
les tests d'endurance et de pannes, l'audit d'exploits et de fuites de connexions, la validation de
contenu et les budgets de performance. Les mesures en conditions réelles (MicroProfiler, onglet
Performance, mémoire mobile, 3 passes de QA, mobile réel) restent bloquées sans PC/Studio.

## Budget de triangles, textures et streaming (tâche 9.2)

- `src/shared/Game/PerformanceConfig.luau` : contrat pur partagé serveur/client.
  - Streaming : `StreamingEnabled = true`, `StreamingMinRadius = 256`, `StreamingTargetRadius = 1024`,
    `workspaceProperties()`, `validateStreaming(props)` (rayons autorisés 256 / 1024, min < cible).
  - Limites : CPU serveur moyen < 8 ms, construction d'île < 2 s, mémoire mobile < 1 200 Mo,
    plafonds de scènes mobiles (gare ≤ 100 000 triangles, exploration ≤ 120 000, voyage ≤ 90 000).
    `validateMetrics(report)` renvoie `{ ok, errors, warnings }` (un dépassement mémoire produit une
    erreur et un avertissement de marge).
  - Textures § 7 : `TEXTURE_ROLES`, `validateTextures(entries, measured)` vérifie dimensions ≤ 128 px
    pour la 3D, `Pixelated = true`, PNG, un seul set par mesh, nombre de sets par rôle (5 biomes,
    1 commun, 1 héros, 4 normales, 1 UI), budgets par rôle et taille totale, et cohérence avec les
    dimensions/octets mesurés dans les fichiers réels.
- `default.project.json` et `test.project.json` déclarent `Workspace.$properties` avec le streaming
  (256 / 1024). `rojo build` propage ces propriétés dans les lieux générés.
- `scripts/generate-textures.py` génère 12 PNG procéduraux déterministes dans `src/assets/textures/` :
  5 atlas de biome 64×64 (`biome_foret`, `biome_desert`, `biome_volcan`, `biome_glace`,
  `biome_celestes`), `atlas_commun` 128×128, `atlas_heros` 128×128, 4 normal maps 64×64
  (`normal_foret`, `normal_desert`, `normal_volcan`, `normal_glace`) et `ui_atlas` 512×512.
  La section `textures` de `assets/assets-budget.json` décrit chaque fichier (rôle, mesh, taille,
  octets, format, `pixelated`, canvas).
- `scripts/lib/Png.luau` : lecture pure des en-têtes PNG (signature, dimensions IHDR, octets) sans
  dépendance. `scripts/audit-assets.luau` mesure les PNG réels et valide le manifeste et le
  streaming des deux projets Rojo : il échoue si un fichier manque, si une dimension ou un octet
  diffère, ou si `Pixelated` n'est pas vrai.

## Endurance, pannes et verrou de session (tâche 9.3)

- `tests/headless/FakeRoblox.luau` : `DataModel:BindToClose(callback)` capturé, `Host:bindToClose()`
  exécute les callbacks, `Host:fireBindToClose()` retourne `{ callbacks, errors }`,
  `Host:connectionCount()` / `Host:connectionReport()` comptent les connexions des signaux.
- `tests/headless/Phase9Robustness.test.luau` :
  1. **Endurance 8 joueurs (1 h simulée)** : 8 profils chargés, 3 600 pas d'une seconde, 20
     autosaves, `BindToClose` déclenché → sauvegarde de tous les profils puis libération des
     verrous, compteur de connexions stable.
  2. **Panne DataStore** : les sauvegardes échouent proprement (`failSave`), les données restent en
     mémoire, la reprise réussit, l'arrêt persiste l'état et un redémarrage le relit.
  3. **Reprise de verrou de session** : un store partagé simule un serveur mort ; le second
     adaptateur termine la session périmée (`EndSession`) puis acquiert le verrou avec les données
     sauvegardées.
- Le flux réel s'appuie sur `TrainService` (autosave périodique, `flushAll`), `ProfileStoreAdapter`
  (sessions, verrous, reprise) et la fermeture serveur (`game:BindToClose` → flush avant arrêt).

## Audit d'exploits et fuites de connexions (tâche 9.4)

- `scripts/audit-exploits.luau` : scan statique de `src/` (100 fichiers). Il vérifie que chaque
  remote déclaré est gardé par `RemoteGuard`, liste les appels client `FireServer` (16) et les
  diffusions serveur (10), et signale les remotes non gardés ou les accès directs non autorisés.
  Résultat attendu : 29 remotes gardés, 0 erreur.
- `tests/headless/Phase9Audit.test.luau` :
  - 3 cycles d'ajout/retrait de 8 joueurs : `getLoadedCount()` revient à 0, `getSessionCount()` à 0
    et `Host:connectionCount()` / `connectionReport()` reviennent exactement à la ligne de base
    (aucune fuite de connexion signal).
  - Rafale d'abus : tous les remotes existants reçoivent, pour les 8 joueurs, des payloads invalides
    (`math.huge`, chaîne de 500 caractères, table profonde, 7 arguments, fonction) ; aucun
    « handler failed », puis les requêtes légitimes (`QuestRequest`, `CraftRequest`, `GardenPlant`,
    `QuestClaim`) fonctionnent encore et les 8 joueurs reçoivent `QuestSync`.
- Le test mobile réel sur téléphone et l'audit d'exploits en jeu (exploiteur réel) ne sont pas
  réalisables sans PC/appareil : notés comme restant.

## Validation de contenu et audit d'assets (tâche 9.5)

- `src/shared/Game/ContentValidator.luau` : validateur pur du bundle de contenu :
  biomes et plans d'île (dimensions, caractères, nœuds, ressources, Échos attendus), quêtes
  (ids uniques, objectifs, récompenses connues, clés FR/EN), Échos (biome, rareté, appât, clés,
  triangles sous le budget), recettes (ingrédients, quantités, noyau, sortie, doublons), icônes et
  manifeste UI (45 entrées, glyphes/tonalités, fichiers SVG), cues audio et manifeste audio
  (21 cues), clés de chaînes FR/EN (parité, clés de contenu, `item.*`, `res.*`, `biome.*`, `quest.*`,
  `creature.*`).
- `scripts/validate-content.luau` exécute le validateur sur le contenu réel et sort en erreur si
  `ok` est faux. Résultat : `biomes=1 quests=25 creatures=10 recipes=34 icons=45 audioCues=21`,
  0 erreur, 7 avertissements attendus (biomes 2–5 non construits).
- `scripts/audit-assets.luau` couvre le GLB du coffre, les WAV, les SVG, les 12 PNG de textures et
  le streaming Rojo. `tests/unit/ContentValidator.test.luau` et
  `tests/unit/PerformanceConfig.test.luau` testent le bundle réel et des corruptions ciblées.
- La validation de contenu a détecté `NoyauDeMagma` (strings et `InventoryView` repris de
  `NoyauDeBraise`), corrigé vers la clé `item.NoyauDeMagma` (« Noyau de Magma » / « Magma Core »).

## Budgets et QA (tâche 9.6, partielle)

- Automatisé : `PerformanceConfig.validateMetrics` encode les seuils (CPU moyen < 8 ms,
  construction d'île < 2 s, mémoire mobile < 1 200 Mo, plafonds gare/exploration/voyage) et
  `tests/unit/PerformanceConfig.test.luau` vérifie les seuils et les dépassements ; les budgets de
  triangles par scène sont contrôlés par `AssetBudget` / `PerformanceConfig`.
- Non fait sans PC/Studio : mesure CPU réelle, chronométrage de construction d'île en jeu, mémoire
  mobile réelle, 3 passes de QA complètes, reprise après coupure réseau réelle. La tâche 9.6 reste
  donc non cochée.

## Tests et CI

- Nouveaux tests : `tests/unit/PerformanceConfig.test.luau`,
  `tests/unit/ContentValidator.test.luau`, `tests/headless/Phase9Robustness.test.luau`,
  `tests/headless/Phase9Audit.test.luau`.
- `.github/workflows/ci.yml` ajoute `lune run scripts/validate-content.luau` et
  `lune run scripts/audit-exploits.luau` au job `Quality` (après `audit-assets`).
- `scripts/verify-project.luau` vérifie la présence des nouveaux fichiers, scripts, tests, textures
  et de ce document.
