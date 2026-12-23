# CI/CD (GitHub Actions)

## 1. Workflows

| Fichier | Déclencheurs | Jobs | Permissions | Publie sur Roblox ? |
| --- | --- | --- | --- | --- |
| `ci.yml` | `push` (`main`, `develop`), `pull_request`, `workflow_dispatch`, `workflow_call` | `quality`, `build` | `contents: read` | Non |
| `cloud-tests.yml` | `workflow_dispatch` uniquement | `verify` (appelle `ci.yml`), `guard`, `test-config` (environnement `test`), `cloud-tests` (environnement `test`, seulement si configuré) | `contents: read` | Lieu de **test** uniquement, et seulement si l'environnement `test` est configuré, avec confirmation `PUBLISH-TEST` |
| `prepare-release.yml` | `workflow_dispatch` uniquement | `verify` (appelle `ci.yml`), `draft-release` | job `draft-release` : `contents: write` | Non (Release GitHub **brouillon**) |
| `publish-production.yml` | `workflow_dispatch` uniquement | `verify` (appelle `ci.yml` avec `release_ref`), `publish` (environnement `production`) | `contents: read` | Oui, après CI, approbation et confirmation `PUBLISH-PRODUCTION` |
| `backup.yml` | `schedule` (03:17 UTC chaque jour) + `workflow_dispatch` | `backup` | job `backup` : `contents: write` | Non |

Les workflows de publication, release et sauvegarde vérifient que `GITHUB_REF` vaut `refs/heads/main`
(la sauvegarde et les releases doivent partir de `main` ; `publish-production` accepte une autre
référence via l'entrée `release_ref`).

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
   `vars.ROBLOX_TEST_PLACE_ID` et `secrets.ROBLOX_TEST_API_KEY`. S'il en manque un, le job écrit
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

5. téléverse `build/reports` (artefact `cloud-test-report`, 14 jours) même en cas d'échec.

Le workflow ne lit que des noms préfixés `ROBLOX_TEST_*` : il ne peut pas reprendre les variables
`ROBLOX_UNIVERSE_ID` / `ROBLOX_PLACE_ID` ni le secret `ROBLOX_API_KEY` de la production (même par
repli au niveau du dépôt), et il n'utilise jamais `secrets.API_KEYS`. Le CLI refuse en plus de
poursuivre si `ROBLOX_ENVIRONMENT` n'est pas `test`, si la confirmation est absente, ou si une
valeur est vide.

Vérifié le 23/12/2026 sur `main` sans configuration `test` (run `51352427013`) : CI verte, jobs
`guard` et `test-config` verts, job `cloud-tests` ignoré (`skipped`), avis `Cloud tests skipped`
dans le résumé, aucune publication Roblox.

## 5. `prepare-release.yml`

Entrée : `notes` (texte optionnel).

1. `verify` exécute toute la CI sur le commit courant.
2. `draft-release` lit `VERSION`, construit le tag `v<VERSION>`, vérifie qu'aucune release de ce nom
   n'existe, puis crée une **Release GitHub brouillon** (`gh release create ... --draft`) ciblée sur
   `GITHUB_SHA` avec `place.rbxl`, `test-place.rbxl`, `manifest.json`, `SHA256SUMS`.

Une Release brouillon n'est pas publique et ne déploie rien sur Roblox. Publier la Release GitHub
reste une décision manuelle séparée. Pour préparer une nouvelle version : mettez à jour `VERSION`
et `wally.toml` (même numéro), committez sur `main` via PR, puis relancez le workflow.

## 6. `publish-production.yml`

Entrées :

- `confirmation` (obligatoire) : doit valoir exactement `PUBLISH-PRODUCTION` ;
- `release_ref` (optionnel) : commit, tag ou branche à vérifier et construire ; vide = `main`.
  Pour un retour arrière, indiquez un tag `backup-*`, un tag `v*` ou un ancien commit.

Déroulement :

1. `verify` appelle `ci.yml` avec `ref: release_ref` : la référence choisie passe format, lint,
   types, tests, vérification et build. Aucune publication n'a lieu.
2. `publish` référence l'environnement `production` : le job attend l'approbation des relecteurs
   requis avant d'exécuter la moindre étape.
3. Vérifie `GITHUB_REF == refs/heads/main`, puis `confirmation == PUBLISH-PRODUCTION`.
4. Checkout de `main` (scripts et manifeste d'outils), installe la chaîne d'outils, télécharge
   l'artefact `build` **produit par `verify`**, vérifie `sha256sum -c SHA256SUMS`.
5. Publie via le CLI :

   ```bash
   lune run scripts/cloud/main.luau publish \
     --file build/place.rbxl --mode published --confirm "$CONFIRMATION"
   ```

   avec `ROBLOX_ENVIRONMENT=production` et les secrets de l'environnement `production`.
6. Le numéro de version publié apparaît dans le log (`Published place ... version N`).

Garde-fous cumulés : déclenchement manuel uniquement, branche `main`, CI complète sur la référence
publiée, approbation humaine de l'environnement, confirmation typée, vérification SHA-256, CLI qui
refuse l'absence de confirmation. Aucun workflow `push`/`pull_request`/`schedule` ne peut publier.

## 7. `backup.yml`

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

## 8. Variables et secrets par job

| Workflow / job | Environnement | Variables (IDs) | Secret (clé API) |
| --- | --- | --- | --- |
| `cloud-tests` (facultatif) | `test` | `vars.ROBLOX_TEST_UNIVERSE_ID`, `vars.ROBLOX_TEST_PLACE_ID` | `secrets.ROBLOX_TEST_API_KEY` |
| `publish-production` / `publish` | `production` | `vars.ROBLOX_UNIVERSE_ID`, `vars.ROBLOX_PLACE_ID` | `secrets.ROBLOX_API_KEY` (repli temporaire : `secrets.API_KEYS`) |

GitHub résout `vars.*` et `secrets.*` dans l'environnement du job avant le dépôt. Les noms du test
sont volontairement distincts de ceux de la production : si la configuration `test` manque, le
workflow de test s'arrête proprement au lieu de reprendre une variable de dépôt ou de production.
Le repli `API_KEYS` (secret de dépôt) n'existe que pour la production et doit être supprimé dès que
le secret `ROBLOX_API_KEY` est créé dans l'environnement `production`. `ci.yml`, `backup.yml` et
`prepare-release.yml` ne lisent aucune variable ni aucun secret Roblox (`verify-project.luau` le
vérifie). `ROBLOX_API_BASE_URL` n'est jamais défini dans les workflows.
Les entrées utilisateur passent par `env:` (`CONFIRMATION`, `NOTES`, `GH_TOKEN`) et ne sont jamais
interpolées directement dans un script shell.

## 9. Reproduire la CI localement

```bash
export PATH="$HOME/.rokit/bin:$PATH"
stylua --check . && selene .
mkdir -p .cache && curl -fsSL "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/1.71.0/scripts/globalTypes.d.luau" -o .cache/globalTypes.d.luau
rojo sourcemap default.project.json --output sourcemap.json
luau-lsp analyze --platform=roblox --sourcemap=sourcemap.json --definitions=.cache/globalTypes.d.luau --base-luaurc=.luaurc --ignore="**/Packages/**" src
lune run scripts/verify-project.luau
lune run tests/run-unit.luau
lune run tests/run-mock.luau
rojo build default.project.json --output build/place.rbxl
rojo build test.project.json --output build/test-place.rbxl
```

Pour valider la syntaxe des workflows : `actionlint` (outil externe, non requis par la CI).

## 10. Mise à jour des outils

1. Modifier les versions dans `rokit.toml`.
2. Pour luau-lsp, mettre à jour aussi l'URL `globalTypes.d.luau` dans `ci.yml` (le tag doit
   correspondre à la version de `rokit.toml`).
3. Pour une action GitHub, remplacer le SHA et le commentaire de version dans les workflows.
4. Lancer la CI locale puis pousser sur `develop` ; vérifier la CI GitHub avant de fusionner sur
   `main`.
