# Infrastructure Roblox cloud (Rojo + Lune + Open Cloud + GitHub Actions)

Infrastructure réutilisable pour développer, tester et publier des projets Roblox depuis un
workspace cloud, sans Roblox Studio et sans machine personnelle. Budget cible : **0 €/mois**.

Le dépôt contient l'infrastructure, des briques réutilisables, la **conception** du jeu BLOCK
EXPRESS ([`docs/BLOCK_EXPRESS/`](docs/BLOCK_EXPRESS/README.md)) et le **prototype jouable de la
phase 1** : boucle gare → trajet → île → récolte → retour en cubes colorés unis
([`docs/BLOCK_EXPRESS/PHASE_1_PROTOTYPE.md`](docs/BLOCK_EXPRESS/PHASE_1_PROTOTYPE.md)).

## Contenu

| Dossier | Rôle |
| --- | --- |
| `src/server`, `src/client`, `src/shared`, `src/assets` | Code Luau structuré et mappé par Rojo (`default.project.json`). |
| `assets/` | Sources Rhai et GLB générés des assets BLOCK EXPRESS (GeoMeshy), hors Rojo : `assets/BLOCK_EXPRESS/chest/`. |
| `src/shared/Core` | `Logger`, `Signal`, `Lifecycle` — Luau pur, testable sous Lune. |
| `src/shared/MapGen` | Génération procédurale déterministe de cartes (salles, couloirs, spawns). |
| `src/shared/Game`, `src/shared/Config` | `RailPath` (courbe échantillonnée par longueur d'arc, testée sous Lune) et `GameConfig` (constantes du prototype). |
| `src/server/World` | `MapBuilder` (carte → Parts) et `IslandBuilder` / `RailBuilder` (gare, île, voie du prototype). |
| `src/server/Train`, `src/server/Security` | `TrainAssembler`, `TrainMotion`, `RemoteGuard`, `Validators` (train, garde de remote, contrôles serveur). |
| `src/server/systems` | `Diagnostics`, `ExpeditionService` (machine à états gare → trajet → île → retour), `HarvestService` (nœuds, coffre, leaderstats). |
| `src/client` | `TrainRideController` (personnage maintenu dans le train) et HUD `BlockExpressHud`. |
| `tests/` | Framework de test, tests unitaires (Lune), test headless serveur (faux moteur Lune), tests cloud (Luau Execution), test mock Open Cloud. |
| `scripts/` | CLI Open Cloud, générateur de carte, manifeste, build d'assets (GeoMeshy), vérification du projet. |
| `templates/` | Modèles : système serveur/client, composant UI, module partagé, test unitaire. |
| `.agents/skills/sculta` | Guide d'utilisation de Sculta (modélisation 3D headless) pour les agents. |
| `.github/workflows` | CI, tests cloud, release brouillon, publication production, sauvegarde. |
| `docs/` | Architecture, installation, Open Cloud, développement, tests, CI/CD, versioning, dépannage. |
| `docs/BLOCK_EXPRESS` | Conception complète du jeu BLOCK EXPRESS : GDD en 4 parties, annexe budget de polygones, démo comparative du coffre, pipeline d'assets GeoMeshy. |

## Ce qui est automatisé

```text
push / PR ──▶ CI : StyLua, Selene, luau-lsp (strict), vérification projet, tests unitaires,
              tests mock, build place.rbxl + test-place.rbxl, manifeste + SHA-256
workflow_dispatch ──▶ cloud-tests : CI → vérifie la config `test` (absente : avis + arrêt, aucun appel
                      Roblox) → lieu de TEST → Luau Execution → logs + rapport
workflow_dispatch ──▶ prepare-release : CI → Release GitHub BROUILLON vX.Y.Z (aucune publication)
workflow_dispatch ──▶ publish-production : CI → approbation `production` → confirmation typée → publication
schedule (quotidien) ──▶ backup : Release préliminaire backup-AAAAMMJJ-HHMMSS (lieu + manifeste + SHA-256)
```

Aucune publication en production n'est déclenchable par `push`, `pull_request` ou `schedule`.
Les secrets ne vivent que dans les environnements GitHub ; le code ne lit que des variables
d'environnement.

L'environnement Roblox de test est **facultatif** : sans expérience de test séparée, la CI statique,
les builds Rojo, les sauvegardes et les brouillons de release fonctionnent normalement ;
`cloud-tests.yml` vérifie la CI puis s'arrête avec un avis, sans aucune requête Roblox. Le workflow
de test ne lit que des noms préfixés `ROBLOX_TEST_*` : il ne peut pas reprendre les identifiants de
production. Aucun identifiant n'est inventé quand la configuration manque.

## Démarrage rapide

Depuis un workspace cloud (ou toute machine Linux avec `curl`, `unzip`, `git`) :

```bash
# 1. Outils épinglés (Rojo 7.8.1, Lune 0.11.2, Selene 0.33.0, StyLua 2.7.0, luau-lsp 1.71.0, Wally 0.3.2)
curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | bash
export PATH="$HOME/.rokit/bin:$PATH"
rokit install --no-trust-check
wally install

# 2. Vérifications locales (les mêmes que la CI)
stylua --check .
selene .
rojo sourcemap default.project.json --output sourcemap.json
mkdir -p .cache
curl -fsSL "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/1.71.0/scripts/globalTypes.d.luau" -o .cache/globalTypes.d.luau
luau-lsp analyze --platform=roblox --sourcemap=sourcemap.json --definitions=.cache/globalTypes.d.luau --base-luaurc=.luaurc --ignore="**/Packages/**" src
lune run scripts/verify-project.luau
lune run tests/run-unit.luau
lune run tests/run-mock.luau
lune run tests/run-headless.luau

# 3. Builds
mkdir -p build
rojo build default.project.json --output build/place.rbxl
rojo build test.project.json --output build/test-place.rbxl
lune run scripts/make-manifest.luau --commit "$(git rev-parse --short HEAD)" --output-dir build build/place.rbxl build/test-place.rbxl

# 4. Générateur de carte (exemple)
lune run scripts/mapgen.luau --seed 42 --width 48 --height 48 --output build/maps/arena.json --ascii
```

La configuration GitHub (dépôt public, environnements, secrets, clés API, première exécution) est
décrite pas à pas dans [`docs/SETUP.md`](docs/SETUP.md).

## Documentation

- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — plan technique, composants, flux, sécurité, limites.
- [`docs/SETUP.md`](docs/SETUP.md) — GitHub, environnements, secrets, clés API, checklist initiale.
- [`docs/OPEN_CLOUD.md`](docs/OPEN_CLOUD.md) — endpoints vérifiés, scopes, limites, commandes du CLI.
- [`docs/DEVELOPMENT.md`](docs/DEVELOPMENT.md) — structure, systèmes, UI, cartes, dépendances, erreurs.
- [`docs/TESTING.md`](docs/TESTING.md) — tests unitaires, mock, cloud, logs et rapports.
- [`docs/CI_CD.md`](docs/CI_CD.md) — workflows, déclencheurs, artefacts, garde-fous.
- [`docs/VERSIONING.md`](docs/VERSIONING.md) — branches, sauvegardes, releases, retour arrière.
- [`docs/TROUBLESHOOTING.md`](docs/TROUBLESHOOTING.md) — erreurs fréquentes et corrections.
- [`docs/BLOCK_EXPRESS/README.md`](docs/BLOCK_EXPRESS/README.md) — plan complet de BLOCK EXPRESS (GDD sections 1–12, décisions de cadrage, budgets).
- [`docs/BLOCK_EXPRESS/ANNEXE_BUDGET_POLYGONES.md`](docs/BLOCK_EXPRESS/ANNEXE_BUDGET_POLYGONES.md) — budgets de triangles, de MeshParts et de textures, règle des 4 teintes par voxel.
- [`docs/BLOCK_EXPRESS/demo/README.md`](docs/BLOCK_EXPRESS/demo/README.md) — démo comparative du coffre voxel : 1 couleur, 2 teintes ou 4 teintes par face.
- [`.agents/skills/sculta/SKILL.md`](.agents/skills/sculta/SKILL.md) — guide d'utilisation de Sculta
  (modélisation 3D headless) pour les agents, copie du guide officiel `wrong-nebula/sculta`.

## Statut de vérification

Vérifié dans le workspace cloud le 24/12/2026 (CI GitHub Actions : voir les derniers runs) :

- `stylua --check .`, `selene .`, `luau-lsp analyze` (mode strict) : OK ;
- 211 tests unitaires (41 suites, dont `PerformanceConfig`, `ContentValidator`, viewmodels FR/EN et client Open Cloud simulé) : OK ;
- tests mock de bout en bout (CLI ↔ faux serveur Open Cloud local, sans réseau Roblox) : OK ;
- 95 tests headless (27 suites, faux moteur Lune : boucle serveur, phase 8 UI, robustesse phase 9, audit d'exploits/fuites, écrans historiques FR/EN) : OK ;
- `scripts/validate-content.luau` : 0 erreur, 7 avertissements attendus (biomes 2–5) ;
- `scripts/audit-assets.luau` : GLB, WAV, SVG, 12 PNG et streaming valides ;
- `scripts/audit-exploits.luau` : 29 remotes gardés, 0 erreur ;
- `scripts/verify-project.luau` : contrôles OK sauf 2 erreurs préexistantes `.env.local` (fichiers d'environnement présents dans le workspace, absents du dépôt) ;
- builds Rojo `build/place.rbxl` (infrastructure + prototype BLOCK EXPRESS phase 1) et `build/test-place.rbxl` : OK ;
- manifeste + `sha256sum -c` : OK ;
- syntaxe et expressions des workflows : actionlint 1.7.12, 0 erreur ;
- **CI GitHub Actions verte** (jobs `Quality` et `Build (Rojo)`, artefact `build` téléversé) :
  run `51329580009` sur `main` et run `51330230514` sur `develop` ;
- branche `main` protégée : PR obligatoire, checks `Quality` et `Build (Rojo)` requis, force-push et
  suppression bloqués (administrateurs inclus) ;
- sauvegarde `backup.yml` exécutée manuellement sur `main` : run `51347609421`, release préliminaire
  `backup-20261223-134706` (commit `2d886c3`) avec `place.rbxl`, `test-place.rbxl`, `manifest.json`
  et `SHA256SUMS` (vérifiés par `sha256sum -c`) ;
- `cloud-tests.yml` exécuté sur `main` sans configuration de test (run `51352427013`) : CI verte,
  job `Cloud tests (environment test)` ignoré (`skipped`), avis « Cloud tests skipped », aucune
  requête Roblox ; chemin « non configuré » revérifié après le renommage des variables : run
  `51358237050`, CI verte, `test-config` vert, job `Cloud tests (environment test)` ignoré
  (`skipped`), aucune requête Roblox.
- `prepare-deployment.yml` exécuté sur `main` (run `51358237124`) : jobs `Verify (CI)`,
  `Update deploy/production branch` verts, branche `deploy/production` créée sur le commit `c39347a`
  (= `main`), aucun appel Roblox, `main` inchangée.
- Configuration Roblox attendue (noms uniquement, aucune valeur dans les fichiers) : variables
  `ROBLOX_PRODUCTION_UNIVERSE_ID`, `ROBLOX_PRODUCTION_PLACE_ID` (environnement `production`) et
  `ROBLOX_TEST_UNIVERSE_ID`, `ROBLOX_TEST_PLACE_ID` (environnement `test`) ; secret
  `ROBLOX_API_KEY` défini dans chaque environnement (`test` et `production`).

**Prototype BLOCK EXPRESS phase 1** : code, formatage, lint, typecheck strict, tests unitaires
(`RailPath`), test headless de la boucle serveur (`tests/run-headless.luau`), vérification projet
et build Rojo vérifiés dans le workspace cloud et en CI. La **logique serveur** de la boucle
(gare → embarquement → trajet → île → récolte → retour, 2 joueurs) est couverte par le test
headless ; **pas encore testé en jeu** : le maintien des joueurs dans le train (client), le HUD et
le test « 2 clients dans le train » doivent être essayés dans Roblox Studio avec `build/place.rbxl`
(procédure dans [`docs/BLOCK_EXPRESS/PHASE_1_PROTOTYPE.md`](docs/BLOCK_EXPRESS/PHASE_1_PROTOTYPE.md)).

**Non vérifié en conditions réelles** (aucune clé API ni ID Roblox de test fournis à ce jour) :
appels réels à Roblox Open Cloud (`inspect`, `create-experience`, `configure`, `publish`), Luau
Execution dans le lieu de test, exécution réelle de `cloud-tests.yml` avec un lieu de test (seul le
chemin « non configuré » est vérifié), publication réelle via `publish-production.yml` (vérifié par
actionlint, `verify-project` et les tests du CLI, pas par un run réel) ni `prepare-release.yml`.
Voir [`docs/SETUP.md`](docs/SETUP.md) pour les valider et [`docs/CI_CD.md`](docs/CI_CD.md) § 11 pour
lancer chaque workflow depuis GitHub mobile.
