# Architecture — infrastructure Roblox en cloud

Ce document est le plan technique de référence. Il décrit les objectifs, les choix,
les flux et les limites de l'infrastructure. Les détails d'utilisation sont dans les
autres fichiers de `docs/`.

## 1. Objectifs et contraintes

| Contrainte | Traduction dans l'architecture |
| --- | --- |
| Budget 0 €/mois | Outils open source, dépôt GitHub public (Actions illimitées), API Open Cloud gratuites. |
| Travail depuis un workspace cloud | Aucun besoin de Roblox Studio ni de machine personnelle. Tout passe par la ligne de commande (Rojo, Lune, GitHub Actions). |
| GitHub = stockage + versions | Dépôt Git, branches `main` / `develop`, tags de sauvegarde, Releases brouillon. |
| Rojo | `default.project.json` (jeu) et `test.project.json` (lieu de test avec les tests). |
| Open Cloud | Client Luau (Lune) limité aux endpoints documentés par Roblox. |
| GitHub Actions | Workflows build, lint, tests, vérification, tests cloud, release brouillon, publication manuelle, sauvegarde. |
| Aucune API inventée | Chaque appel est référencé dans `docs/OPEN_CLOUD.md` avec l'URL de la documentation officielle. |
| Aucun secret dans le code | Secrets uniquement dans les environnements GitHub. Le code ne lit que des variables d'environnement. |
| Aucune publication publique automatique | La publication en production exige : déclenchement manuel, vérification CI complète, environnement protégé, confirmation typée. |

Hors périmètre de cette version : le gameplay complet (biomes, Échos, crafting, DataStore,
interfaces finales, assets artistiques). L'infrastructure fournit des briques réutilisables et des
modèles. La **conception** du premier jeu, BLOCK EXPRESS (GDD sections 1 à 12, annexe budget de
polygones, démo comparative d'assets), est documentée dans
[`BLOCK_EXPRESS/README.md`](BLOCK_EXPRESS/README.md) ; le **prototype jouable de la phase 1**
(gare → trajet → île → récolte → retour, cubes colorés unis) est décrit dans
[`BLOCK_EXPRESS/PHASE_1_PROTOTYPE.md`](BLOCK_EXPRESS/PHASE_1_PROTOTYPE.md).

## 2. Vue d'ensemble

```text
                 ┌──────────────────────────────────────────────────────────────┐
                 │                     Workspace cloud / GitHub                  │
                 │                                                              │
  Agent / dev ──▶│  src/ (Luau)  tests/  scripts/  templates/  docs/            │
                 │     │                                                    │
                 │     ▼                                                    │
                 │  Rokit (Rojo, Lune, Selene, StyLua, luau-lsp, Wally)      │
                 │     │                                                    │
                 │     ├─ stylua / selene / luau-lsp  → qualité             │
                 │     ├─ lune run tests/run-unit.luau → tests unitaires    │
                 │     ├─ rojo build → build/*.rbxl                         │
                 │     └─ lune run scripts/verify-project.luau → garde-fous │
                 └──────────────────────────────────────────────────────────────┘
                                          │
                    push / pull request   │   workflow_dispatch uniquement
                                          ▼
        ┌───────────────────────┐   ┌──────────────────────┐   ┌───────────────────────────┐
        │ ci.yml                │   │ cloud-tests.yml      │   │ prepare-release.yml       │
        │ lint, types, tests,   │   │ env: test            │   │ CI + Release brouillon    │
        │ vérification, build   │   │ build test + Open    │   │ (aucune publication)      │
        │ (réutilisable)        │   │ Cloud Luau Execution │   └───────────────────────────┘
        └───────────┬───────────┘   └──────────┬───────────┘
                    │                          │
                    │ artefacts               │ logs + rapport
                    ▼                          ▼
        ┌───────────────────────────────────────────────────────────────────────────┐
        │                      scripts/cloud/main.luau (Lune)                       │
        │  inspect · create-experience · configure · publish · run-tests            │
        └───────────────────────────────┬───────────────────────────────────────────┘
                                        │ HTTPS + x-api-key (secret GitHub)
                                        ▼
        ┌───────────────────────────────────────────────────────────────────────────┐
        │                          Roblox Open Cloud                                │
        │  Univers / Place (test)  │  Univers / Place (production)                 │
        └───────────────────────────────────────────────────────────────────────────┘
```

Flux de publication en production (jamais automatique) :

1. `prepare-release.yml` (manuel) vérifie le code et crée un **Release brouillon** `vX.Y.Z` avec les artefacts.
2. `publish-production.yml` (manuel) appelle `ci.yml` sur la référence choisie.
3. Le job de publication demande l'approbation de l'environnement GitHub `production`.
4. La confirmation typée `PUBLISH-PRODUCTION` est vérifiée.
5. Le script publie le fichier `.rbxl` sur le lieu de production et écrit un rapport (version publiée).

## 3. Choix techniques

| Besoin | Outil | Version épinglée | Justification |
| --- | --- | --- | --- |
| Construction de lieux | Rojo | 7.8.1 | Standard de fait, projet en JSON, build `.rbxl` / `.rbxlx`. |
| Exécution de scripts Luau hors Roblox | Lune | 0.11.2 | Runtime Luau avec accès fichiers, réseau, processus. Utilisé pour les tests unitaires et le client Open Cloud. |
| Gestion de la chaîne d'outils | Rokit | 1.2.0 | Remplace Aftman (archivé). Installe les versions épinglées depuis `rokit.toml`. |
| Analyse statique | Selene | 0.33.0 | Lint Roblox/Luau. |
| Formatage | StyLua | 2.7.0 | Formatage déterministe, vérifié en CI avec `--check`. |
| Vérification de types | luau-lsp | 1.71.0 | `luau-lsp analyze` + sourcemap Rojo + types Roblox. |
| Dépendances | Wally | 0.3.2 | Gestionnaire de paquets Roblox ; dossiers `Packages/` ignorés par Git et réinstallés en CI. |
| CI/CD | GitHub Actions | — | Gratuit ; workflows réutilisables, environnements, artefacts. |

Tests : Jest-Lua et TestEZ ne fonctionnent pas sous Lune (Jest-Lua exige Roblox et
`run-in-roblox`). Un mini-runner maison (`tests/framework/Test.luau`) couvre les tests
unitaires sous Lune. Les tests qui ont besoin du moteur Roblox (Instances, DataModel)
tournent dans le lieu de test via **Luau Execution** (Open Cloud).

## 4. Composants

### 4.1 Code Luau et mapping Rojo

```text
src/
├── server/                      → ServerScriptService.Server (Script, via init.server.luau)
│   ├── init.server.luau         Point d'entrée serveur : charge et démarre les systèmes.
│   ├── systems/                 Systèmes serveur (contrat : name, init?, start?, stop?).
│   │   ├── Diagnostics.luau     Système d'infrastructure (journal de démarrage).
│   │   ├── ExpeditionService.luau  Prototype BLOCK EXPRESS : monde, train, phases d'expédition.
│   │   └── HarvestService.luau  Prototype BLOCK EXPRESS : nœuds, coffre, leaderstats.
│   ├── World/
│   │   ├── MapBuilder.luau      Transforme des données de carte en Instances Roblox.
│   │   ├── IslandBuilder.luau   Gare, dock, île 64 × 64, nœuds, coffre, tableaux (gray-box).
│   │   └── RailBuilder.luau     Segments de voie le long d'un RailPath.
│   ├── Train/
│   │   ├── TrainAssembler.luau  Locomotive + voitures, zones RideZone_*, slots d'embarquement.
│   │   └── TrainMotion.luau     Déplacement du train vers une distance cible.
│   └── Security/
│       ├── RemoteGuard.luau     Dossier Remotes, limite de débit, notifications limitées.
│       └── Validators.luau      getRoot / isNear : portée et personnage côté serveur.
├── client/                      → StarterPlayer.StarterPlayerScripts.Client (LocalScript)
│   ├── init.client.luau         Point d'entrée client.
│   ├── Controllers/
│   │   └── TrainRideController.luau  Maintient le personnage local dans le train en mouvement.
│   └── Screens/
│       └── HarvestHud.luau      HUD du prototype (phase, compte à rebours, compteurs, toasts).
├── shared/                      → ReplicatedStorage.Shared (ModuleScript)
│   ├── init.luau                Agrège et expose les modules partagés.
│   ├── core/
│   │   ├── Logger.luau          Journalisation structurée, sans dépendance Roblox.
│   │   ├── Signal.luau          Événements légers (Connect, Once, Fire).
│   │   └── Lifecycle.luau       Cycle de vie ordonné des systèmes (init/start/stop).
│   ├── mapgen/
│   │   ├── init.luau
│   │   ├── Random.luau          Générateur pseudo-aléatoire déterministe (LCG 32 bits).
│   │   └── Generator.luau       Génération procédurale : salles, couloirs, points d'apparition.
│   ├── Game/
│   │   └── RailPath.luau        Courbe Catmull-Rom par longueur d'arc (Luau pur, testé sous Lune).
│   └── Config/
│       └── GameConfig.luau      Constantes du prototype BLOCK EXPRESS phase 1 (Luau pur).
└── assets/                      → ReplicatedStorage.Assets (modèles, images, sons).
```

Règles de séparation :

- `shared/core` et `shared/mapgen` sont du **Luau pur** : aucune API Roblox, donc testables sous Lune.
- `server/world/MapBuilder` et les systèmes utilisent les API Roblox et sont testés dans le lieu de test.
- Un dossier avec `init.luau` / `init.server.luau` / `init.client.luau` devient l'instance Rojo du même nom.
- Les noms de dossiers et fichiers sont en PascalCase pour les modules, le reste en minuscules.

### 4.2 Briques de développement

- **Systèmes** : un module retourne `{ name, init?, start?, stop? }`. `Lifecycle` les initialise dans
  l'ordre d'enregistrement, les démarre dans le même ordre et les arrête en ordre inverse.
- **Interfaces** : composants Luau côté client (dossier `src/client/ui/` à créer selon le besoin),
  modèle fourni dans `templates/ui-component.luau`.
- **Cartes procédurales** : `MapGen.Generator.generate(config)` produit des données déterministes
  (grille de tuiles, salles, points d'apparition). `scripts/mapgen.luau` les exporte en JSON avec
  un aperçu ASCII. `MapBuilder.build(data, options)` construit les Parts et SpawnLocations en jeu.
- **Dépendances** : Wally (`wally.toml`, `wally.lock`). Les paquets atterrissent dans `Packages/`,
  mappé en option dans Rojo, installé par `wally install` en CI.
- **Analyse des erreurs** : messages structurés (Logger), erreurs de cycle de vie préfixées par le
  nom du système, erreurs Open Cloud détaillées (code HTTP + statut Roblox), guide dans
  `docs/TROUBLESHOOTING.md`.

### 4.3 Outils et scripts

```text
scripts/
├── lib/
│   ├── Http.luau                Transport HTTP injectable (Lune net.request en production).
│   ├── OpenCloud.luau           Client Open Cloud : URLs, requêtes, polling, logs, garde-fous.
│   ├── Files.luau               Aides fichiers (lecture binaire, écriture de rapports, SHA-256).
│   └── Manifest.luau            Manifeste de build JSON et fichier SHA256SUMS.
├── cloud/
│   ├── main.luau                Point d'entrée du CLI Open Cloud.
│   └── Cli.luau                 Commandes : inspect, create-experience, configure, publish, run-tests.
├── make-manifest.luau           Génère build/manifest.json et build/SHA256SUMS.
├── mapgen.luau                  CLI de génération de carte (JSON + aperçu ASCII).
└── verify-project.luau          Vérification de structure, cohérence Rojo et absence de secrets.
```

### 4.4 Intégration Roblox Open Cloud

Tous les endpoints sont documentés dans la spécification OpenAPI officielle
(`Roblox/creator-docs`, `content/en-us/reference/cloud/openapi.json`) et détaillés dans
`docs/OPEN_CLOUD.md`.

| Opération | Endpoint | Scope | Stabilité |
| --- | --- | --- | --- |
| Lire une expérience | `GET /cloud/v2/universes/{universeId}` | lecture univers | Stable |
| Lire un lieu | `GET /cloud/v2/universes/{universeId}/places/{placeId}` | lecture lieu | Stable |
| Créer une expérience | `POST /universes/v1/universes/create` | `universe:write` | Expérimental |
| Configurer l'expérience | `PATCH /cloud/v2/universes/{universeId}?updateMask=...` | `universe:write` | Stable |
| Configurer le lieu | `PATCH /cloud/v2/universes/{universeId}/places/{placeId}?updateMask=...` | `universe.place:write` | Stable |
| Publier un lieu | `POST /universes/v1/{universeId}/places/{placeId}/versions?versionType=Published\|Saved` | `universe-places:write` | Beta |
| Lancer une tâche Luau | `POST /cloud/v2/universes/{u}/places/{p}/versions/{v}/luau-execution-session-tasks` | `universe.place.luau-execution-session:write` | Stable |
| Suivre une tâche | `GET .../luau-execution-sessions/{session}/tasks/{task}` | `...:read` + `...:write` | Stable |
| Lire les logs d'une tâche | `GET .../tasks/{task}/logs` | `...:read` + `...:write` | Stable |

Limites documentées prises en compte : fichier de lieu ≤ 10 Mio sur l'endpoint de publication,
30 requêtes/minute, 10 tâches Luau non terminées par lieu, logs conservés 450 Ko et 24 h.
Roblox ne permet pas de fixer la visibilité d'une expérience via l'endpoint stable : la
visibilité privée du univers de test se vérifie dans le Creator Dashboard (voir `docs/SETUP.md`).

### 4.5 Tests

| Type | Où | Commande | Ce qui est couvert |
| --- | --- | --- | --- |
| Unitaires | Lune, hors Roblox | `lune run tests/run-unit.luau` | `shared/core`, `shared/mapgen`, `shared/Game/RailPath`, client Open Cloud avec transport simulé, parsing des args. |
| Vérification | Lune | `lune run scripts/verify-project.luau` | Structure, mapping Rojo, version, secrets, garde-fous des workflows. |
| Outillage (mock) | Lune + serveur HTTP local | `lune run tests/run-mock.luau` | Flux `publish`, `run-tests`, `configure` contre un faux serveur Open Cloud (aucune connexion Roblox). |
| Boucle serveur headless | Lune + faux moteur (`tests/headless`) | `lune run tests/run-headless.luau` | Point d'entrée serveur réel : gare → embarquement → trajet → île → récolte → retour avec 2 joueurs, gardes serveur, téléportations, reset ; sans moteur Roblox. |
| Intégration cloud | Roblox Luau Execution | workflow `cloud-tests.yml` | DataModel du lieu de test : démarrage des modules, `MapBuilder`, `Lifecycle` avec contexte réel. |
| Intégration réelle | Roblox | — | Non exécutable sans clés API et IDs : indiqué comme non vérifié. |

Les tests cloud utilisent un **lieu de test séparé** (`test.project.json`) publié uniquement dans
l'univers de test, par un workflow manuel. Les logs et le rapport JSON sont archivés en artefact.
L'environnement de test est **facultatif** : sans lui, la CI statique et les builds Rojo tournent
normalement et `cloud-tests.yml` s'arrête avec un avis, sans appel Roblox.

### 4.6 Workflows GitHub Actions

| Workflow | Déclencheur | Rôle | Publie sur Roblox ? |
| --- | --- | --- | --- |
| `ci.yml` | push `main`/`develop`, PR, `workflow_call` | Format, lint, types, vérification, tests unitaires, tests mock, build, manifeste + SHA-256 | Non |
| `cloud-tests.yml` | `workflow_dispatch` | CI, vérification de la configuration `test` (absente : avis et arrêt), build du lieu de test, publication dans l'environnement `test`, Luau Execution, logs + rapport | Lieu de **test** uniquement, et seulement si l'environnement `test` est configuré |
| `prepare-release.yml` | `workflow_dispatch` | CI complet puis Release GitHub **brouillon** avec artefacts (tag `vX.Y.Z`) | Non |
| `publish-production.yml` | `workflow_dispatch` | CI sur la référence choisie, approbation `production`, confirmation typée, publication | Oui, après validation |
| `backup.yml` | planifié (quotidien) + manuel | Release préliminaire `backup-AAAAMMJJ-HHMMSS` avec lieu compilé, manifeste et sommes SHA-256 | Non |

Toutes les actions tierces sont épinglées par SHA de commit. Les workflows ont
`permissions: contents: read` par défaut ; seuls `backup`, `prepare-release` et `prepare-deployment`
élèvent leurs permissions (`contents: write`) au niveau du job concerné. Les déclencheurs `push`,
`pull_request` et `schedule` sont interdits sur `publish-production.yml` et
`prepare-deployment.yml` (vérifié par `scripts/verify-project.luau`).

### 4.7 Environnements et secrets

| Environnement GitHub | Variables (IDs) | Secret (clé API) | Utilisé par |
| --- | --- | --- | --- |
| `test` (facultatif) | `ROBLOX_TEST_UNIVERSE_ID`, `ROBLOX_TEST_PLACE_ID` | `ROBLOX_API_KEY` | `cloud-tests.yml` |
| `production` | `ROBLOX_PRODUCTION_UNIVERSE_ID`, `ROBLOX_PRODUCTION_PLACE_ID` | `ROBLOX_API_KEY` | `publish-production.yml` |

- Les IDs (non secrets) sont lus dans `vars.*`, la clé API dans `secrets.*` ; GitHub résout les
  valeurs de l'environnement du job. Les variables du test sont préfixées `ROBLOX_TEST_` et celles
  de production `ROBLOX_PRODUCTION_` : sans configuration `test`, `cloud-tests.yml` s'arrête avec
  un avis au lieu de reprendre des identifiants de production.
- Le secret `ROBLOX_API_KEY` porte le même nom dans les deux environnements, avec des valeurs
  distinctes. Il ne doit jamais être créé au niveau du dépôt : GitHub l'utiliserait par repli dans
  un environnement qui n'en définit pas.
- `publish-production.yml` vérifie la présence des trois valeurs de `production` avant toute
  publication et n'utilise plus l'ancien secret de dépôt `API_KEYS` (plus lu par aucun workflow).
- `ci.yml`, `backup.yml`, `prepare-release.yml` et `prepare-deployment.yml` ne lisent aucune
  variable ni aucun secret Roblox (`verify-project.luau` le vérifie).
- Clés API distinctes par environnement, avec le minimum de scopes (voir `docs/SETUP.md`).
- Clé de production : `universe-places:write` uniquement, limitée au univers de production.
- `production` doit avoir des approbateurs requis (et une branche de déploiement limitée à `main`).
- Le CLI refuse de publier sans confirmation correspondant à l'environnement ; `run-tests` refuse
  tout environnement autre que `test`.

**Disponibilité GitHub (vérifiée dans la documentation GitHub, décembre 2026).** Sur un dépôt
**public**, les environnements, leurs secrets et les approbateurs requis sont disponibles avec le plan
GitHub Free. Sur un dépôt **privé** avec GitHub Free, les environnements et secrets d'environnement
ne sont pas disponibles ; avec GitHub Pro/Team, les environnements existent mais les approbateurs
requis restent réservés aux dépôts publics (sauf GitHub Enterprise). Le flux d'approbation à 0 €
suppose donc un **dépôt public** : le code est public, aucun secret n'y figure. Pour un dépôt privé
sans Enterprise, il faut retirer `environment:` et utiliser des secrets de dépôt : la confirmation
typée et les garde-fous du CLI restent actifs, mais l'approbation humaine par environnement
disparaît (voir `docs/SETUP.md`).

### 4.8 Versioning, sauvegardes, retour arrière

- Branches : `main` (stable), `develop` (intégration), `deploy/production` (pointeur de
  déploiement préparé, mis à jour uniquement par `prepare-deployment.yml`), branches de
  fonctionnalité éphémères.
- Chaque sauvegarde = tag Git + Release préliminaire contenant le lieu compilé et le manifeste
  (commit, version, SHA-256). GitHub archive aussi la source sous forme d'archive du tag.
- Retour arrière code : `git revert` sur `main` (historique conservé).
- Déploiement préparé : `prepare-deployment.yml` (manuel, depuis `main`) exécute toute la CI puis
  pointe `deploy/production` sur le commit vérifié, sans publier sur Roblox ni modifier `main`.
- Publication : `publish-production.yml` (manuel, depuis `main`, confirmation `PUBLISH-PRODUCTION`,
  approbation de l'environnement `production`) vérifie par défaut `deploy/production`, ou la
  référence donnée dans `release_ref`.
- Retour arrière publication : `publish-production.yml` avec `release_ref` = ancien tag de
  sauvegarde ou ancien commit, après CI et approbation.
- Retour arrière côté Roblox : l'historique des versions du lieu reste disponible dans le Creator
  Dashboard ; l'API de rollback d'asset est documentée mais son effet sur la version en ligne n'est
  pas garanti par la documentation, elle n'est donc pas automatisée.

### 4.9 Sécurité

- Aucune clé dans le dépôt : uniquement `secrets.*` et `vars.*` mappés en variables d'environnement
  au niveau du job. `verify-project.luau` échoue si un motif de secret connu est trouvé.
- Entrées de workflow passées par `env:` et non par interpolation directe dans `run:`.
- Confirmation typée et approbation humaine pour la production ; aucune publication sur `push`,
  `pull_request` ou `schedule`.
- Clés API à portée limitée (univers, scopes) ; rotation documentée.
- `.gitignore` exclut `build/`, `Packages/`, `sourcemap.json`, `.env*`.

### 4.10 Limites et éléments non testables ici

Sans identifiants Roblox réels, il est impossible de vérifier la connexion Open Cloud réelle,
la création d'expérience, la publication et Luau Execution. Ces parties sont testées avec un
transport simulé et un serveur mock local ; elles sont signalées « non vérifiées en conditions
réelles » tant que les workflows n'ont pas tourné avec de vrais secrets. L'endpoint de création
d'expérience est marqué **expérimental** par Roblox : un repli manuel via le Creator Dashboard
est documenté.

## 5. Coûts

| Poste | Coût |
| --- | --- |
| Outils (Rojo, Lune, Selene, StyLua, luau-lsp, Wally, Rokit) | 0 € (open source) |
| GitHub (dépôt public : Actions illimitées ; dépôt privé : quota gratuit) | 0 € |
| Roblox Open Cloud (dans les limites de débit documentées) | 0 € |
| Registre Wally | 0 € |
| Runner local/workspace cloud | 0 € |

## 6. Plan de réalisation

1. **Plan** : ce document.
2. **Chaîne d'outils** : `rokit.toml`, configuration StyLua/Selene/luau-lsp, `.luaurc`, Wally.
3. **Code Luau** : `src/shared/core`, `src/shared/mapgen`, `src/server`, `src/client`, `src/assets`, modèles.
4. **Tests** : framework, tests unitaires, tests cloud, runner.
5. **Outils** : client Open Cloud, CLI, générateur de carte, vérification de projet, manifeste.
6. **Workflows** : CI, tests cloud, release brouillon, publication production, sauvegarde.
7. **Documentation** : README et guides.
8. **Vérification** : lint, format, types, tests, builds, tests mock, puis commits sur `develop` et `main`.

### État de la première version

- Implémenté et vérifié dans le workspace cloud : formatage, lint, typecheck strict, 70 tests
  unitaires, 9 tests mock de bout en bout, 5 tests headless de la boucle serveur, vérification de
  structure (179 contrôles), builds `.rbxl` du jeu et du lieu de test, manifeste + SHA-256,
  validation YAML par actionlint.
- Prototype BLOCK EXPRESS phase 1 (gare → trajet → île → récolte → retour) : code serveur et client
  inclus dans `place.rbxl`, vérifié par les contrôles statiques, le test unitaire `RailPath` et le
  test headless de la boucle serveur (faux moteur Lune, 2 joueurs) ; **pas encore exécuté dans
  Roblox Studio** (voir `BLOCK_EXPRESS/PHASE_1_PROTOTYPE.md`).
- CI GitHub Actions verte sur `main` et `develop` (jobs `Quality` et `Build (Rojo)`), branche
  `main` protégée par PR obligatoire et checks requis, sauvegarde `backup.yml` vérifiée par
  exécution manuelle (release préliminaire).
- `cloud-tests.yml` vérifié sur GitHub Actions sans configuration `test` (runs `51352427013` puis
  `51358237050` après renommage des variables) : CI verte, job `cloud-tests` ignoré (`skipped`),
  avis « Cloud tests skipped », aucune requête Roblox.
- `prepare-deployment.yml` vérifié sur GitHub Actions (run `51358237124`) : branche
  `deploy/production` créée sur le commit de `main` vérifié par la CI, aucun appel Roblox, `main`
  inchangée.
- Non vérifié en conditions réelles : appels Open Cloud (aucune clé API ni ID de test fournis),
  exécution Luau Execution, exécution réelle de `cloud-tests.yml` avec un lieu de test, publication
  réelle via `publish-production.yml` (et `prepare-release.yml`). Voir `docs/TESTING.md` et
  `docs/SETUP.md` pour la procédure de validation réelle.
