# Intégration Roblox Open Cloud

Toutes les requêtes de ce dépôt utilisent uniquement des endpoints documentés par Roblox. La
référence de vérité est la spécification OpenAPI officielle du dépôt `Roblox/creator-docs` :

- Spécification OpenAPI : <https://raw.githubusercontent.com/Roblox/creator-docs/main/content/en-us/reference/cloud/openapi.json>
- Référence Luau Execution : <https://create.roblox.com/docs/cloud/reference/features/luau-execution>
- Guide de publication de lieu : <https://create.roblox.com/docs/cloud/guides/usage-place-publishing>
- Références Places / Universes / Assets : <https://create.roblox.com/docs/cloud/reference/features/places>,
  <https://create.roblox.com/docs/cloud/reference/features/universes>,
  <https://create.roblox.com/docs/cloud/reference/features/assets>
- Scopes : <https://create.roblox.com/docs/cloud/reference/scopes>
- Clés API : <https://create.roblox.com/docs/cloud/auth/api-keys>

Base URL : `https://apis.roblox.com`. Authentification : en-tête `x-api-key` (secret GitHub, jamais
dans le code).

Vérification documentaire du 23/12/2026 : chemins, méthodes, scopes et formats ci-dessous relus
dans la documentation officielle et la démo `Roblox/place-ci-cd-demo`. Aucun appel réel à Roblox
n'a été effectué depuis ce dépôt à cette date : le comportement en conditions réelles reste à
valider avec de vraies clés (voir le statut dans `README.md`).

## Endpoints utilisés

| Opération | Méthode et chemin | Scope(s) | Stabilité (OpenAPI) | Utilisé par |
| --- | --- | --- | --- | --- |
| Lire une expérience | `GET /cloud/v2/universes/{universeId}` | lecture (aucun scope spécifique listé) | Stable | `inspect` |
| Lire un lieu | `GET /cloud/v2/universes/{universeId}/places/{placeId}` | lecture (aucun scope spécifique listé) | Stable | `inspect` |
| Créer une expérience | `POST /universes/v1/universes/create` | `universe:write` | **Expérimental** | `create-experience` |
| Configurer l'expérience | `PATCH /cloud/v2/universes/{universeId}?updateMask=...` | `universe:write` | Stable | `configure` |
| Configurer le lieu | `PATCH /cloud/v2/universes/{universeId}/places/{placeId}?updateMask=...` | `universe.place:write` | Stable | `configure` |
| Publier / sauvegarder un lieu | `POST /universes/v1/{universeId}/places/{placeId}/versions?versionType=Published\|Saved` | `universe-places:write` | Beta | `publish`, `run-tests` |
| Créer une tâche Luau | `POST /cloud/v2/universes/{u}/places/{p}/versions/{v}/luau-execution-session-tasks` | `universe.place.luau-execution-session:write` | Stable | `run-tests` |
| Lire une tâche Luau | `GET /cloud/v2/{taskPath}` | `universe.place.luau-execution-session:read` + `:write` | Stable | `run-tests` |
| Lire les logs d'une tâche | `GET /cloud/v2/{taskPath}/logs` | `universe.place.luau-execution-session:read` + `:write` | Stable | `run-tests` |

Détails vérifiés dans la spécification officielle :

### Publier un lieu

- Corps : **octets bruts** du fichier (pas de base64, pas de multipart).
  `application/octet-stream` pour `.rbxl`, `application/xml` pour `.rbxlx`.
- `versionType=Saved` : enregistre sans publier. `versionType=Published` : enregistre et publie.
- Réponse : `{"versionNumber": N}`. La spécification v1 déclare aussi `text/plain` ; le CLI accepte
  les deux formes.
- Limite déclarée dans l'OpenAPI v1 : **10 485 760 octets** (10 Mio) par requête. Le CLI refuse les
  fichiers plus gros avant l'envoi. Limite de débit documentée : 30 requêtes/minute.
- L'API de publication ne met pas à jour `EditableImage`, `EditableMesh`, `PartOperation`,
  `SurfaceAppearance` et `BaseWrap` (documentation Roblox : publier ces changements depuis Studio).
- Le guide Roblox (page place-publishing, décembre 2026) privilégie désormais une autre voie :
  `PATCH /assets/v1/assets/{placeId}` (multipart, opération asynchrone, scope `universe:publish`).
  L'endpoint v1 ci-dessus reste documenté et c'est celui qu'utilise la démo officielle
  `Roblox/place-ci-cd-demo` ; ce dépôt l'utilise aussi (plus simple et synchrone).

### Luau Execution

- Création : corps JSON `{"script": "...", "timeout": "180s"}`. `timeout` est une durée au format
  `Ns` ; les tâches peuvent tourner jusqu'à 5 minutes. Réponse : ressource
  `LuauExecutionSessionTask` avec `path`, `state`, `createTime`, `updateTime`, etc.
- `state` : `QUEUED`, `PROCESSING`, `COMPLETE`, `FAILED`, `CANCELLED`.
- Le `path` renvoyé ressemble à
  `universes/{u}/places/{p}/versions/{v}/luau-execution-sessions/{session}/tasks/{task}`.
  Le suivi et les logs s'appellent avec `/cloud/v2/{path}` et `/cloud/v2/{path}/logs`
  (`pageToken` / `nextPageToken` pour la pagination).
- Succès : `output.results` contient les valeurs retournées par le script (JSON). Échec :
  `state` vaut `FAILED`/`CANCELLED` et `error` contient `code` (`SCRIPT_ERROR`, `DEADLINE_EXCEEDED`,
  `OUTPUT_SIZE_LIMIT_EXCEEDED`, `INTERNAL_ERROR`) et `message`.
- Logs : `luauExecutionSessionTaskLogs[].messages[]` (vue `FLAT` par défaut). Limites documentées :
  10 tâches non terminées par lieu, 4 Mo de script et de résultats, 450 Ko de logs conservés,
  rétention des tâches 24 h.
- Le script s'exécute avec accès au DataModel et aux API Luau du moteur. Les modifications du
  DataModel ne persistent pas. Les valeurs non sérialisables en JSON sont renvoyées à `null`.
- Les références officielles ne précisent pas si le lieu doit être publié : notre flux publie
  d'abord le lieu de **test** (`Published`) puis exécute la tâche sur le numéro de version obtenu.
- Documentation Luau Execution relue le 23/12/2026 (`features/luau-execution.md`, mise à jour du
  07/12/2026) : création sur `.../versions/{v}/luau-execution-session-tasks`, suivi
  `GET /cloud/v2/{taskPath}`, logs `GET /cloud/v2/{taskPath}/logs` (`view`
  `BASIC`/`FULL`, `FLAT`/`STRUCTURED`, `pageToken`), scopes lecture + écriture. La démo
  `Roblox/place-ci-cd-demo` crée la tâche puis sonde le `path` renvoyé et ses logs, comme le CLI.

### Créer une expérience

- `POST /universes/v1/universes/create` (paramètre de requête optionnel `groupId`),
  corps `{"templatePlaceId": 0, "isPublish": false}`, réponse `{"universeId": ..., "rootPlaceId": ...}`.
- Documenté dans la page Universes (vérifiée le 23/12/2026) ; l'OpenAPI le marque encore
  **Expérimental** et le comportement réel n'a pas été testé ici. Le CLI envoie toujours
  `isPublish: false`.
- Repli documenté : créer l'expérience dans le Creator Dashboard (voir `docs/SETUP.md`).

### Configurer

- Univers : `PATCH /cloud/v2/universes/{universeId}?updateMask=desktopEnabled,mobileEnabled,...`
  avec un corps JSON contenant les mêmes champs. Champs modifiables utilisés par le CLI :
  `desktopEnabled`, `mobileEnabled`, `tabletEnabled`, `consoleEnabled`, `vrEnabled`.
- Lieu : `PATCH /cloud/v2/universes/{universeId}/places/{placeId}?updateMask=displayName,description,serverSize`.
- La visibilité (`PUBLIC`/`PRIVATE`) n'est pas un champ modifiable de l'endpoint stable : elle se
  règle dans le Creator Dashboard. `inspect` lit la visibilité et avertit si le univers de test
  n'est pas privé.

### Non automatisé volontairement

- **Rollback d'asset par API** : `POST /assets/v1/assets/{assetId}/versions:rollback` existe (Beta,
  scope `universe-places:write`), mais la documentation ne précise pas si restaurer une version non
  publiée la remet en ligne. Le retour arrière passe par le redéploiement d'un ancien tag
  (`publish-production` avec `release_ref`) ou par l'historique du lieu dans le Creator Dashboard.
- **Création d'un lieu supplémentaire** : `POST /universes/v1/user/universes/{universeId}/places`
  est documenté (Expérimental) mais non intégré au CLI ; une expérience de test séparée suffit.

## CLI `scripts/cloud`

```text
lune run scripts/cloud/main.luau <commande> [options]
```

Variables d'environnement lues (jamais de valeur par défaut secrète) :

| Variable | Rôle |
| --- | --- |
| `ROBLOX_API_KEY` | Clé API (obligatoire pour toutes les commandes sauf `help`) |
| `ROBLOX_UNIVERSE_ID` | Universe ID (entier) |
| `ROBLOX_PLACE_ID` | Place ID (entier) |
| `ROBLOX_ENVIRONMENT` | `test` ou `production` |
| `ROBLOX_API_BASE_URL` | **Tests mock uniquement** : remplace `https://apis.roblox.com`. Un avertissement est affiché. Jamais défini dans les workflows. |

Dans les workflows GitHub, les noms préfixés sont mappés vers les variables génériques du CLI :

- `cloud-tests.yml` (environnement `test`) : `vars.ROBLOX_TEST_UNIVERSE_ID` →
  `ROBLOX_UNIVERSE_ID`, `vars.ROBLOX_TEST_PLACE_ID` → `ROBLOX_PLACE_ID`, et le secret
  d'environnement `secrets.ROBLOX_API_KEY` → `ROBLOX_API_KEY` ;
- `publish-production.yml` (environnement `production`) : `vars.ROBLOX_PRODUCTION_UNIVERSE_ID` →
  `ROBLOX_UNIVERSE_ID`, `vars.ROBLOX_PRODUCTION_PLACE_ID` → `ROBLOX_PLACE_ID`, et
  `secrets.ROBLOX_API_KEY` → `ROBLOX_API_KEY`.

En local, utilisez les noms génériques ci-dessus avec les identifiants de l'expérience de test.

### Commandes

| Commande | Options | Effet |
| --- | --- | --- |
| `inspect` | — | Lit univers + lieu, affiche les métadonnées, avertit si le univers de test est public. |
| `create-experience` | `--name <nom>` `--confirm-create` `[--template-place-id N]` `[--group-id N]` | Crée une expérience non publiée, affiche les IDs à stocker en secrets. |
| `configure` | `[--display-name <nom>]` `[--description <texte>]` `[--server-size N]` `[--desktop true\|false]` `[--mobile ...]` `[--tablet ...]` `[--console ...]` `[--vr ...]` | Envoie uniquement les `PATCH` correspondant aux champs fournis. |
| `publish` | `--file <chemin.rbxl\|.rbxlx>` `[--mode saved\|published]` `[--confirm PUBLISH-<ENV>]` | `saved` par défaut. En mode `published`, exige `--confirm PUBLISH-TEST` ou `--confirm PUBLISH-PRODUCTION` selon `ROBLOX_ENVIRONMENT`. |
| `run-tests` | `--file <test-place.rbxl>` `--confirm PUBLISH-TEST` `[--timeout 180s]` `[--poll-interval 2]` `[--report-dir build/reports]` | Refuse tout environnement autre que `test`. Publie le lieu de test, crée la tâche Luau, attend la fin, récupère tous les logs, écrit `cloud-tests.log` et `cloud-test-report.json` (même en cas d'échec précoce : `state: "ERROR"`, `error.code`, `error.message`), code de sortie 1 en cas d'échec. |

### Garde-fous

- `run-tests` exige `ROBLOX_ENVIRONMENT=test` **avant** toute requête réseau.
- Le workflow `cloud-tests.yml` ne lit que `vars.ROBLOX_TEST_*` et le secret d'environnement
  `ROBLOX_API_KEY` ; si la configuration `test` manque, il affiche « Cloud tests skipped » et
  n'envoie aucune requête à Roblox.
- `publish --mode published` exige la confirmation exacte `PUBLISH-<ENVIRONNEMENT>` en majuscules.
- `publish` en mode `saved` n'exige pas de confirmation et ne publie rien.
- Les IDs doivent être numériques ; les valeurs manquantes produisent un message explicite sans
  afficher la clé.
- Les erreurs HTTP sont rapportées avec le code et le corps de réponse tronqué (500 caractères).
  Les tests unitaires vérifient qu'une erreur HTTP n'expose pas la clé API.
- Le CLI ne fait jamais `process.exit` lui-même : `Cli.run` retourne un code, ce qui permet de le
  tester en mémoire. `main.luau` termine le processus avec ce code.

### Exemples

```bash
export ROBLOX_ENVIRONMENT=test
export ROBLOX_UNIVERSE_ID=<id-test>
export ROBLOX_PLACE_ID=<place-test>
export ROBLOX_API_KEY='<cle-test>'

lune run scripts/cloud/main.luau inspect
lune run scripts/cloud/main.luau configure --display-name "MonJeu (test)" --desktop true
lune run scripts/cloud/main.luau publish --file build/test-place.rbxl --mode saved
lune run scripts/cloud/main.luau publish --file build/place.rbxl --mode published --confirm PUBLISH-TEST
```

En production, la commande n'est jamais lancée à la main en local : le workflow
`publish-production.yml` s'en charge après CI, approbation et confirmation (voir `docs/CI_CD.md`).
