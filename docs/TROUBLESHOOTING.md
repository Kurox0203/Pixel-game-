# Dépannage

## Outils et workspace

| Symptôme | Cause probable | Correction |
| --- | --- | --- |
| `Failed to find tool 'lune' in any project manifest file` | Le répertoire courant n'est pas dans le dépôt (Rokit lit `rokit.toml` depuis le dossier courant et ses parents). | `cd` à la racine du dépôt, `export PATH="$HOME/.rokit/bin:$PATH"`. |
| `rokit install` ne fait rien ou échoue | Réseau GitHub bloqué ou version inexistante. | Vérifier l'accès à `api.github.com` et les versions de `rokit.toml` ; relancer avec `GITHUB_PAT` si limite de débit. |
| `wally install` échoue | Index Wally inaccessible ou réseau bloqué. | Vérifier l'accès à `github.com/UpliftGames/wally-index` ; relancer. |
| `stylua --check .` échoue | Fichier non formaté. | `stylua .` puis relancer. |
| Selene signale des milliers de `parse_error` | Un fichier généré (par exemple types téléchargés) est scanné. | Vérifier `exclude` dans `selene.toml` (`.cache/**`, `build/**`, `Packages/**`). |
| Selene : `undefined_variable` sur un global Roblox | `std = "roblox"` absent de `selene.toml`. | Le remettre ; ne pas ajouter de `--allow-warnings` pour masquer. |
| luau-lsp : erreurs de types Roblox inconnus | Fichier de définitions absent ou mauvaise option. | Télécharger `globalTypes.d.luau` (tag 1.71.0) dans `.cache/` et passer `--definitions=.cache/globalTypes.d.luau`. |
| luau-lsp ne trouve pas `ReplicatedStorage.Shared...` | `sourcemap.json` absent ou périmé. | `rojo sourcemap default.project.json --output sourcemap.json` après tout ajout de fichier ou paquet Wally. |
| Lune : `require path must start with a valid prefix: ./, ../, or @` | `require` avec un chemin absolu ou nu. | Utiliser un chemin relatif au fichier script (`./`, `../`) ou un module Lune (`@lune/...`). |
| Lune : `could not resolve child component "init" (ambiguous)` | `require("../dossier/init")` alors que le dossier contient `init.luau`. | Requérir le dossier : `require("../dossier")`. |
| Lune : `script is nil` en important un module Roblox | Le module utilise `script.Parent...` ou des API Roblox. | Garder les modules testés sous Lune en Luau pur et autonomes ; tester le reste dans une suite cloud. |
| Tests unitaires : `No unit test files found` | Lancé depuis le mauvais dossier ou fichier mal nommé. | Lancer depuis la racine ; nommer les fichiers `tests/unit/<Nom>.test.luau`. |
| Test mock : échec au démarrage du serveur | Port 38412 déjà utilisé. | Libérer le port ou modifier `PORT` dans `tests/run-mock.luau`. |
| Golden test MapGen en échec après modification | L'algorithme ou le RNG a changé. | Si le changement est voulu, mettre à jour les valeurs golden (RNG et carte) et le signaler : les cartes existantes changent. |

## Garde-fous et workflows

| Symptôme | Cause probable | Correction |
| --- | --- | --- |
| Job bloqué sur `environment: production` | Approbateur requis non configuré ou approbation en attente. | Configurer les relecteurs dans Settings → Environments (`docs/SETUP.md`) et approuver le déploiement. |
| Workflow en échec : environnement introuvable / secrets vides | Dépôt privé sur GitHub Free (environnements indisponibles) ou environnement non créé. | Dépôt public (recommandé) ou repli décrit dans `docs/SETUP.md` § 5. |
| `ERROR: Confirmation must be exactly PUBLISH-PRODUCTION` | Entrée `confirmation` incorrecte (casse, espaces). | Relancer avec exactement `PUBLISH-PRODUCTION` (ou `PUBLISH-TEST`). |
| `Refusing to publish to ... without explicit confirmation` | CLI lancé sans `--confirm` ou avec la mauvaise valeur. | Passer `--confirm PUBLISH-TEST` en test, `--confirm PUBLISH-PRODUCTION` en production. |
| `This command only targets the 'test' environment` | `run-tests` avec `ROBLOX_ENVIRONMENT=production` ou secrets inversés. | Vérifier l'environnement du job et les valeurs `ROBLOX_TEST_*` de l'environnement `test`. |
| `Cloud tests skipped` dans le résumé du run | Environnement `test` sans variables ni secret : normal tant qu'il n'existe pas d'expérience de test séparée. | Aucune action : la CI a tourné et rien n'a été envoyé à Roblox. Ajouter plus tard `ROBLOX_TEST_UNIVERSE_ID`, `ROBLOX_TEST_PLACE_ID` et le secret d'environnement `ROBLOX_API_KEY` dans `test` (`docs/SETUP.md` § 4-5). |
| `Main branch` check en échec | Workflow lancé depuis une autre branche. | Relancer depuis `main` ; pour un ancien état, utiliser `release_ref`. |
| `Production environment configuration is incomplete ... Missing in the production environment: ...` | Un des trois éléments manque dans l'environnement `production` (`ROBLOX_PRODUCTION_UNIVERSE_ID`, `ROBLOX_PRODUCTION_PLACE_ID`, secret `ROBLOX_API_KEY`). | Ajouter l'élément manquant dans Settings → Environments → `production` (`docs/SETUP.md` § 5). Rien n'a été publié. |
| `deploy/production` introuvable lors de `publish-production` | La branche de déploiement n'a jamais été préparée ou a été supprimée. | Lancer d'abord **Prepare deployment (separate branch)** sur `main`, puis relancer la publication (ou renseigner `release_ref`). |
| `prepare-deployment` : le job `prepare-branch` échoue | Workflow lancé depuis une branche autre que `main`. | Relancer depuis `main`. |
| `prepare-deployment` : `sha256sum -c` en échec | L'artefact `build` ne correspond pas au commit vérifié. | Relancer le workflow ; vérifier que le job `verify` est vert. |
| Ancien secret `API_KEYS` encore présent | Il n'est plus lu par aucun workflow. | Copier sa valeur dans le secret d'environnement `ROBLOX_API_KEY` de `production`, vérifier, puis supprimer `API_KEYS`. |
| Secret `ROBLOX_API_KEY` introuvable dans `test` alors qu'il existe au niveau du dépôt | Un secret de dépôt du même nom est utilisé par repli si l'environnement n'en définit pas. | Ne jamais créer `ROBLOX_API_KEY` au niveau du dépôt ; le définir dans chaque environnement (`test`, `production`). |
| `download-artifact` : artefact `build` introuvable | Le job `verify`/CI n'a pas produit l'artefact ou porte un autre nom. | Vérifier que le job `build` de `ci.yml` a réussi ; l'artefact s'appelle `build`. |
| `gh release create` : tag ou release existe déjà | `VERSION` non incrémentée ou sauvegarde lancée deux fois dans la même seconde. | Incrémenter `VERSION` + `wally.toml` ; relancer la sauvegarde. |
| Le workflow planifié `backup` ne tourne plus | GitHub désactive les schedules après 60 jours sans activité. | Lancer `backup.yml` manuellement ou pousser un commit sur `main`. |
| `scripts/verify-project.luau` : « action must be pinned » | Action ajoutée avec un tag (`@v4`) au lieu d'un SHA. | Épingler le SHA complet du commit et mettre la version en commentaire. |
| `verify-project` : « possible secret » | Motif de secret détecté ou faux positif (valeur après `x-api-key:`). | Ne jamais mettre de valeur réelle ; utiliser un placeholder `<...>`. Un faux positif dans un test doit être évité en construisant l'en-tête autrement. |

## Open Cloud

| Symptôme | Cause probable | Correction |
| --- | --- | --- |
| `HTTP 401` / `UNAUTHENTICATED` | Clé absente, révoquée ou erronée. | Recréer la clé et mettre à jour le secret de l'environnement concerné. |
| `HTTP 403` / `UNAUTHORIZED` / `PERMISSION_DENIED` | Scope manquant ou clé sans accès à ce univers. | Comparer avec `docs/SETUP.md` § 6 ; vérifier que la clé est utilisateur (pas groupe) et limitée au bon univers. |
| `HTTP 404` | Universe ID ou Place ID erroné, ou lieu n'appartenant pas au univers. | Relire les IDs dans le Creator Dashboard ; lancer `inspect`. |
| `publishPlace: place file is ... above the documented ... limit` | Fichier `.rbxl` > 10 Mio. | Réduire les assets embarqués (voir la limite OpenAPI de 10 485 760 octets) ; éviter les gros binaires dans `src/assets`. |
| `publishPlace: expected a .rbxl or .rbxlx file` | Extension du fichier non reconnue. | Construire avec `rojo build ... --output build/place.rbxl`. |
| Erreur de publication : `Invalid request / Invalid file content` | Fichier corrompu ou mauvaise construction. | Refaire `rojo build` ; vérifier la taille et l'extension. |
| `Refus` / `Publish not allowed on place` | Clé non autorisée à publier ce lieu (mauvais univers, clé de groupe). | Utiliser une clé utilisateur avec `universe-places:write` sur le bon univers. |
| `HTTP 429` | Limite de 30 requêtes/minute atteinte. | Attendre et relancer ; ne pas boucler agressivement. |
| `create-experience` échoue | Endpoint expérimental indisponible ou scope `universe:write` absent. | Créer l'expérience via le Creator Dashboard (`docs/SETUP.md` option A). |
| `WARNING: test universe visibility is PUBLIC` | L'expérience de test n'est pas privée. | Passer l'expérience de test en privé dans le Creator Dashboard. |
| `Open Cloud ... returned an invalid JSON response` | Réponse inattendue (proxy, erreur HTML, mauvaise base URL). | Vérifier que `ROBLOX_API_BASE_URL` n'est pas définie en CI et lire le corps tronqué affiché. |

## Luau Execution et tests cloud

| Symptôme | Cause probable | Correction |
| --- | --- | --- |
| `Timed out waiting for Luau execution task` | Script trop long, tâche bloquée ou `--timeout` trop court. | Augmenter `--timeout` (max 5 min côté Roblox) ; noter que la tâche peut continuer côté Roblox (10 tâches non terminées max par lieu). |
| `state FAILED`, `SCRIPT_ERROR` | Erreur Luau au chargement ou à l'exécution du script de tâche. | Lire `cloud-tests.log` ; vérifier que `ServerStorage.CloudTests.Run` existe dans le lieu de test et que les `require` sont valides. |
| `state FAILED`, `DEADLINE_EXCEEDED` | Script au-delà du timeout. | Réduire les tests ou augmenter `--timeout`. |
| `state FAILED`, `OUTPUT_SIZE_LIMIT_EXCEEDED` | Résultat retourné trop volumineux (script + résultats ≤ 4 Mo). | Retourner un résumé compact, pas les logs ni les données de carte complètes. |
| `returned no test summary` | `CloudTests.Run` ne retourne pas de table, ou le lieu de test n'inclut pas les tests. | Vérifier `test.project.json` (`tests/cloud`, `tests/framework`) et le `return` de `Run.luau`. |
| Logs tronqués | Limite de 450 Ko de logs conservés. | Réduire les impressions dans les tests ; le rapport JSON local contient les logs reçus. |
| `Cloud tests failed: X passed, Y failed` | Des assertions cloud ont échoué. | Ouvrir l'artefact `cloud-test-report`, lire `cloud-tests.log` (`FAIL ... :: message`), corriger, relancer. |
| Le CLI a publié le lieu de test mais la tâche échoue à se créer | Scope `universe.place.luau-execution-session:write` manquant ou lieu non pris en charge. | Vérifier les scopes de la clé de test ; vérifier que le numéro de version existe. |

## Bonnes pratiques en cas de doute

- Ne jamais affaiblir un test, un lint ou un garde-fou pour faire passer la CI.
- Ne jamais exécuter un workflow de publication avec des identifiants de test ou inversement.
- Ne jamais simuler une connexion Roblox : si une clé ou un ID manque, le dire clairement et
  renvoyer vers `docs/SETUP.md`.
