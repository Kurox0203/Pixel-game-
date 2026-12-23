# CI/CD (GitHub Actions)

## 1. Workflows

| Fichier | Déclencheurs | Jobs | Permissions | Publie sur Roblox ? |
| --- | --- | --- | --- | --- |
| `ci.yml` | `push` (`main`, `develop`), `pull_request`, `workflow_dispatch`, `workflow_call` | `quality`, `build` | `contents: read` | Non |
| `cloud-tests.yml` | `workflow_dispatch` uniquement | `verify` (appelle `ci.yml`), `guard`, `test-config` (environnement `test`), `cloud-tests` (environnement `test`, seulement si configuré) | `contents: read` | Lieu de **test** uniquement, et seulement si l'environnement `test` est configuré, avec confirmation `PUBLISH-TEST` |
| `prepare-release.yml` | `workflow_dispatch` uniquement | `verify` (appelle `ci.yml`), `draft-release` | job `draft-release` : `contents: write` | Non (Release GitHub **brouillon**) |
| `prepare-deployment.yml` | `workflow_dispatch` uniquement | `verify` (appelle `ci.yml`), `prepare-branch` | job `prepare-branch` : `contents: write` | Non (met à jour la branche `deploy/production`) |
| `publish-production.yml` | `workflow_dispatch` uniquement | `verify` (appelle `ci.yml` avec `release_ref` ou `deploy/production`), `publish` (environnement `production`) | `contents: read` | Oui, après CI, approbation, contrôle de configuration et confirmation `PUBLISH-PRODUCTION` |
| `backup.yml` | `schedule` (03:17 UTC chaque jour) + `workflow_dispatch` | `backup` | job `backup` : `contents: write` | Non |

Les workflows de publication, release, déploiement préparé et sauvegarde vérifient que `GITHUB_REF`
vaut `refs/heads/main` (la sauvegarde et les releases doivent partir de `main` ;
`publish-production` accepte une autre référence via l'entrée `release_ref`).

## 2. Action composite `.github/actions/setup`

Toutes les CI l'utilisent pour installer la chaîne d'outils :

1. `CompeyDev/setup-rokit@b6ae4cc687c3e594f679977282191d4719daaf17` (v0.2.2, cache activé) :
   installe Rokit puis exécute `rokit install --no-trust-check` à partir de `rokit.toml`.
2. `wally install` : restaure les paquets Wally dans `Packages/`.

Actions tierces épinglées par SHA de commit :

| Action | Version | SHA |
| --- | --- | --- |
| `actions/checkout` | v7.0.1 | `3d3c42e5aac5ba805825da76410c181273ba90b1` |
| `actions/upload-artifact` | v7.0.2 | `cf430e030ddbb5b0abf93d22962f4752f3646cd9` |
| `actions/download-artifact` | v8.0.2 | `9000827ccba6bdab643e8b6fd33ac0654aef8333` |
| `CompeyDev/setup-rokit` | v0.2.2 | `b6ae4cc687c3e594f679977282191d4719daaf17` |

`scripts/verify-project.luau` refuse toute action non épinglée par un SHA de 40 caractères.

## 3. `ci.yml`

### Job `quality`

1. `stylua --check .`
2. `selene .` (bibliothèque standard Roblox téléchargée par Selene ; `.cache`, `build`, `Packages`
   exclus par `selene.toml`)
3. `rojo sourcemap default.project.json --output sourcemap.json`
4. Téléchargement des types Roblox pour luau-lsp 1.71.0 depuis
   `raw.githubusercontent.com/JohnnyMorganz/luau-lsp/1.71.0/scripts/globalTypes.d.luau` vers
   `.cache/globalTypes.d.luau`
5. `luau-lsp analyze --platform=roblox ... src` (mode strict de `.luaurc`)
6. `lune run scripts/verify-project.luau`
7. `lune run tests/run-unit.luau`
8. `lune run tests/run-mock.luau`
9. `lune run tests/run-headless.luau` (faux moteur Lune : boucle serveur BLOCK EXPRESS)

### Job `build`

1. `rojo build default.project.json --output build/place.rbxl`
2. `rojo build test.project.json --output build/test-place.rbxl`
3. `lune run scripts/make-manifest.luau --commit "$(git rev-parse HEAD)" --output-dir build build/place.rbxl build/test-place.rbxl`
   → `build/manifest.json` (nom, version, commit, date, fichiers avec taille et SHA-256) et
   `build/SHA256SUMS` (format `sha256sum -c`).
4. Artefact `build` (14 jours) : `place.rbxl`, `test-place.rbxl`, `manifest.json`, `SHA256SUMS`.

`ci.yml` est réutilisable (`workflow_call`) avec l'entrée optionnelle `ref` : les jobs checkoutent
cette référence. C'est ce que `publish-production.yml` utilise pour vérifier et construire un tag de
sauvegarde ou un ancien commit lors d'un retour arrière.

`sourcemap.json`, `.cache/` et `build/` sont ignorés par Git.

## 4. `cloud-tests.yml`

Entrée : `confirmation` (texte). Le workflow est **facultatif** : il ne contacte Roblox que si
l'environnement GitHub `test` possède sa propre configuration.

1. `verify` exécute toute la CI (`ci.yml`) : format, lint, types, vérification, tests unitaires,
   tests mock, builds et artefact `build`. C'est vrai même sans configuration de test.
2. `guard` vérifie `GITHUB_REF == refs/heads/main` puis `confirmation == PUBLISH-TEST`.
3. `test-config` (environnement `test`) vérifie la présence de `vars.ROBLOX_TEST_UNIVERSE_ID`,
   `vars.ROBLOX_TEST_PLACE_ID` et `secrets.ROBLOX_API_KEY`. S'il en manque un, le job écrit
   l'avis `Cloud tests skipped` dans le résumé et le job `cloud-tests` est ignoré : le run réussit,
   aucun fichier n'est publié et aucune requête Roblox n'est envoyée. Aucun identifiant n'est
   inventé ou repris d'un autre environnement.
4. `cloud-tests` (environnement `test`) ne s'exécute que si `test-config` a trouvé la configuration
   complète. Il :
   - télécharge l'artefact `build` et vérifie `sha256sum -c SHA256SUMS` ;
   - exécute, avec `ROBLOX_ENVIRONMENT=test` :

   ```bash
   lune run scripts/cloud/main.luau run-tests \
     --file build/test-place.rbxl \
     --confirm PUBLISH-TEST \
     --timeout 240s \
     --poll-interval 3 \
     --report-dir build/reports
   ```

5. écrit un résumé dans `GITHUB_STEP_SUMMARY` (état, version publiée, tests passés/échoués, erreur
   éventuelle) à partir de `build/reports/cloud-test-report.json`, puis téléverse `build/reports`
   (artefact `cloud-test-report`, 14 jours) même en cas d'échec. Si la publication ou la tâche
   échoue, le CLI écrit quand même le rapport JSON (`state: "ERROR"`, `error.code`,
   `error.message`) et `cloud-tests.log`.

Le workflow lit les variables préfixées `vars.ROBLOX_TEST_*` (jamais un nom de production) et le
secret d'environnement `secrets.ROBLOX_API_KEY` résolu dans l'environnement `test`. Il n'utilise
jamais `secrets.API_KEYS`. Le CLI refuse en plus de poursuivre si `ROBLOX_ENVIRONMENT` n'est pas
`test`, si la confirmation est absente, ou si une valeur est vide.

Vérifié le 23/12/2026 sur `main` sans configuration `test` : run `51352427013` avant le renommage
des variables, puis run `51358237050` après renommage (variables `ROBLOX_TEST_*` et secret
`ROBLOX_API_KEY` de `test` absents). Dans les deux cas : CI verte, jobs `Verify (CI)`,
`Check dispatch guards` et `Check optional test configuration` verts, job `Cloud tests (environment
test)` ignoré (`skipped`), avis `Cloud tests skipped` (manquant : `ROBLOX_TEST_UNIVERSE_ID`,
`ROBLOX_TEST_PLACE_ID`, `ROBLOX_API_KEY`), aucune requête Roblox.

## 5. `prepare-release.yml`

Entrée : `notes` (texte optionnel).

1. `verify` exécute toute la CI sur le commit courant.
2. `draft-release` lit `VERSION`, construit le tag `v<VERSION>`, vérifie qu'aucune release de ce nom
   n'existe, puis crée une **Release GitHub brouillon** (`gh release create ... --draft`) ciblée sur
   `GITHUB_SHA` avec `place.rbxl`, `test-place.rbxl`, `manifest.json`, `SHA256SUMS`.

Une Release brouillon n'est pas publique et ne déploie rien sur Roblox. Publier la Release GitHub
reste une décision manuelle séparée. Pour préparer une nouvelle version : mettez à jour `VERSION`
et `wally.toml` (même numéro), committez sur `main` via PR, puis relancez le workflow.

## 6. `prepare-deployment.yml`

Workflow manuel (aucune entrée) qui prépare un déploiement sur une branche séparée, sans jamais
publier sur Roblox ni modifier `main`.

1. `verify` exécute toute la CI (`ci.yml`) sur le commit de `main` : format, lint, types,
   vérification, tests unitaires, tests mock, builds et artefact `build`.
2. `prepare-branch` vérifie `GITHUB_REF == refs/heads/main`, checkout `main`, télécharge
   l'artefact `build` et vérifie `sha256sum -c SHA256SUMS`.
3. Il force la branche **`deploy/production`** sur le commit vérifié
   (`git push --force origin "HEAD:refs/heads/deploy/production"`). Aucun commit, aucun binaire et
   aucun tag ne sont créés ; la branche n'est qu'un pointeur vers un commit déjà présent sur `main`.
4. Le résumé indique le commit, la version et rappelle qu'aucune publication n'a eu lieu.

Le workflow ne lit aucune variable ni aucun secret Roblox (`verify-project.luau` le vérifie) et
n'appelle jamais `scripts/cloud/main.luau`. `main` reste protégée : seul ce workflow possède
`contents: write` pour cette branche de déploiement.

Vérifié le 23/12/2026 sur `main` (run `51358237124`) : jobs `Verify (CI)` et
`Update deploy/production branch` verts, `sha256sum -c` OK, branche `deploy/production` créée sur le
commit `c39347a` (= `main`), aucun appel Roblox, `main` inchangée.

## 7. `publish-production.yml`

Entrées :

- `confirmation` (obligatoire) : doit valoir exactement `PUBLISH-PRODUCTION` ;
- `release_ref` (optionnel) : commit, tag ou branche à vérifier et construire ; vide =
  `deploy/production` (branche préparée par `prepare-deployment.yml`). Pour un retour arrière,
  indiquez un tag `backup-*`, un tag `v*` ou un ancien commit.

Déroulement :

1. `verify` appelle `ci.yml` avec `ref: release_ref || 'deploy/production'` : la référence choisie
   passe format, lint, types, tests, vérification et build. Aucune publication n'a lieu. Si la
   branche `deploy/production` n'existe pas encore, le run échoue ici : lancez d'abord
   `prepare-deployment.yml`.
2. `publish` référence l'environnement `production` : le job attend l'approbation des relecteurs
   requis avant d'exécuter la moindre étape.
3. Vérifie `GITHUB_REF == refs/heads/main`, puis `confirmation == PUBLISH-PRODUCTION`.
4. « Check production configuration » vérifie la présence de `vars.ROBLOX_PRODUCTION_UNIVERSE_ID`,
   `vars.ROBLOX_PRODUCTION_PLACE_ID` et `secrets.ROBLOX_API_KEY` dans l'environnement
   `production`, sans afficher leurs valeurs. S'il en manque un, le job s'arrête sans rien
   publier.
5. Checkout de `main` (scripts et manifeste d'outils), installe la chaîne d'outils, télécharge
   l'artefact `build` **produit par `verify`**, vérifie `sha256sum -c SHA256SUMS`.
6. Publie via le CLI :

   ```bash
   lune run scripts/cloud/main.luau publish \
     --file build/place.rbxl --mode published --confirm "$CONFIRMATION"
   ```

   avec `ROBLOX_ENVIRONMENT=production` et les secrets de l'environnement `production`.
7. Le numéro de version publié apparaît dans le log (`Published place ... version N`).

Garde-fous cumulés : déclenchement manuel uniquement, branche `main`, CI complète sur la référence
publiée, approbation humaine de l'environnement, contrôle de configuration, confirmation typée,
vérification SHA-256, CLI qui refuse l'absence de confirmation. Aucun workflow
`push`/`pull_request`/`schedule` ne peut publier.

## 8. `backup.yml`

- Planifié chaque jour à 03:17 UTC (`cron: "17 3 * * *"`) et lançable manuellement depuis `main`.
- Construit les deux lieux et le manifeste, puis crée une **Release préliminaire** (prerelease)
  `backup-AAAAMMJJ-HHMMSS` (UTC) avec `place.rbxl`, `test-place.rbxl`, `manifest.json`,
  `SHA256SUMS`.
- Le tag pointe sur `GITHUB_SHA` : GitHub archive aussi la source du commit (archives zip/tar.gz du
  tag). Aucun secret Roblox n'est utilisé.
- Les Releases ne sont pas supprimées automatiquement. GitHub peut désactiver les workflows planifiés
  après 60 jours sans activité du dépôt : dans ce cas, relancez le workflow manuellement (ou poussez
  un commit) pour réactiver le planificateur.
- Vérifié le 23/12/2026 par exécution manuelle sur `main` (run `51347609421`) : release préliminaire
  `backup-20261223-134706` créée avec les 4 fichiers, `sha256sum -c` OK.

## 9. Variables et secrets par job

| Workflow / job | Environnement | Variables (IDs) | Secret (clé API) |
| --- | --- | --- | --- |
| `cloud-tests` (facultatif) | `test` | `vars.ROBLOX_TEST_UNIVERSE_ID`, `vars.ROBLOX_TEST_PLACE_ID` | `secrets.ROBLOX_API_KEY` |
| `publish-production` / `publish` | `production` | `vars.ROBLOX_PRODUCTION_UNIVERSE_ID`, `vars.ROBLOX_PRODUCTION_PLACE_ID` | `secrets.ROBLOX_API_KEY` |
| `prepare-deployment`, `ci`, `backup`, `prepare-release` | — | aucune | aucun |

GitHub résout `vars.*` et `secrets.*` dans l'environnement du job avant le dépôt.

- Le secret porte le même nom `ROBLOX_API_KEY` dans les environnements `test` et `production` :
  chaque environnement doit définir sa propre valeur. Ne créez jamais de secret **de dépôt** nommé
  `ROBLOX_API_KEY` : GitHub l'utiliserait par repli dans un environnement qui n'en définit pas
  (par exemple `test`).
- Les variables de test restent préfixées `ROBLOX_TEST_*` et celles de production
  `ROBLOX_PRODUCTION_*` : si la configuration `test` manque, le workflow de test s'arrête
  proprement au lieu de reprendre une variable de production ou de dépôt.
- `secrets.API_KEYS` (ancien secret de dépôt) n'est plus lu par aucun workflow ; supprimez-le une
  fois sa valeur copiée dans le secret d'environnement `ROBLOX_API_KEY` de `production`.
- `ROBLOX_API_BASE_URL` n'est jamais défini dans les workflows.

Les entrées utilisateur passent par `env:` (`CONFIRMATION`, `NOTES`, `GH_TOKEN`) et ne sont jamais
interpolées directement dans un script shell.

## 10. Reproduire la CI localement

```bash
export PATH="$HOME/.rokit/bin:$PATH"
stylua --check . && selene .
mkdir -p .cache && curl -fsSL "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/1.71.0/scripts/globalTypes.d.luau" -o .cache/globalTypes.d.luau
rojo sourcemap default.project.json --output sourcemap.json
luau-lsp analyze --platform=roblox --sourcemap=sourcemap.json --definitions=.cache/globalTypes.d.luau --base-luaurc=.luaurc --ignore="**/Packages/**" src
lune run scripts/verify-project.luau
lune run tests/run-unit.luau
lune run tests/run-mock.luau
lune run tests/run-headless.luau
rojo build default.project.json --output build/place.rbxl
rojo build test.project.json --output build/test-place.rbxl
```

Pour valider la syntaxe des workflows : `actionlint` (outil externe, non requis par la CI).

## 11. Lancer les workflows depuis GitHub mobile

Application GitHub pour iOS/Android (ou site mobile) → dépôt `Kurox0203/Pixel-game-` → onglet
**Actions** → choisir le workflow dans la liste → bouton **Run workflow** en haut à droite.

| Workflow (nom affiché) | Branche à choisir | Champs à remplir | Étape suivante |
| --- | --- | --- | --- |
| **CI** (`ci.yml`) | `main` ou `develop` (ou automatique sur push/PR) | aucun | Lire les jobs `Quality` et `Build (Rojo)` |
| **Prepare deployment (separate branch)** (`prepare-deployment.yml`) | `main` | aucun | Attendre la fin : la branche `deploy/production` est mise à jour, rien n'est publié |
| **Cloud tests (Luau Execution)** (`cloud-tests.yml`) | `main` | `confirmation` = `PUBLISH-TEST` | Si `test` n'est pas configuré : avis « Cloud tests skipped ». Sinon ouvrir l'artefact `cloud-test-report` |
| **Prepare release (draft only)** (`prepare-release.yml`) | `main` | `notes` (optionnel) | La Release brouillon apparaît dans l'onglet Releases |
| **Publish production (manual, approval required)** (`publish-production.yml`) | `main` | `confirmation` = `PUBLISH-PRODUCTION` ; `release_ref` vide (ou tag `backup-*` pour un retour arrière) | Ouvrir le run → **Review deployments** → cocher `production` → **Approve and deploy** |
| **Automatic backup** (`backup.yml`) | `main` | aucun | Vérifier la nouvelle prérelease dans Releases |

Détails utiles sur mobile :

- Les champs `confirmation`, `release_ref` et `notes` sont des zones de texte du formulaire
  **Run workflow** ; respectez la casse exacte (`PUBLISH-PRODUCTION`, `PUBLISH-TEST`).
- Pour l'approbation de `production` : ouvrir le run en attente (icône jaune), descendre jusqu'à
  la carte du job `Publish production (environment production)`, toucher **Review deployments**,
  sélectionner l'environnement `production`, puis **Approve and deploy**. Refuser avec **Reject**.
- Pour lire les résultats : dans le run, toucher un job pour voir ses logs ; le résumé est en haut
  du run (onglet **Summary** sur le site mobile).
- Pour télécharger le rapport de tests cloud : page du run → section **Artifacts** → `cloud-test-report`
  (ZIP contenant `cloud-test-report.json` et `cloud-tests.log`, conservé 14 jours).
- Sur mobile, l'onglet **Actions** peut être masqué dans le menu « Plus »/« … » selon la version de
  l'application ; vous pouvez aussi ouvrir `github.com/Kurox0203/Pixel-game-/actions` dans le
  navigateur du téléphone.

## 12. Mise à jour des outils

1. Modifier les versions dans `rokit.toml`.
2. Pour luau-lsp, mettre à jour aussi l'URL `globalTypes.d.luau` dans `ci.yml` (le tag doit
   correspondre à la version de `rokit.toml`).
3. Pour une action GitHub, remplacer le SHA et le commentaire de version dans les workflows.
4. Lancer la CI locale puis pousser sur `develop` ; vérifier la CI GitHub avant de fusionner sur
   `main`.
