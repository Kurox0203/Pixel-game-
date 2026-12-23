# Installation et configuration

Guide pas à pas pour brancher l'infrastructure sur GitHub et Roblox. Aucune étape ne demande
Roblox Studio ni de machine personnelle.

## 1. Prérequis

- Un compte GitHub (plan Free suffit) et un compte Roblox avec accès au Creator Dashboard.
- Un workspace cloud avec `git`, `curl`, `unzip` (ou une machine Linux équivalente).
- Un dépôt GitHub **public** pour bénéficier à 0 € des environnements protégés (voir § 5).

## 2. Dépôt GitHub et branches

1. Créez un dépôt **public** vide (par exemple `roblox-cloud-infra`), sans README ni licence.
2. Poussez les branches fournies par ce workspace :

   ```bash
   git remote add origin https://github.com/<votre-compte>/roblox-cloud-infra.git
   git push -u origin main
   git push -u origin develop
   ```

3. Protégez `main` : **Settings → Branches → Add branch protection rule** (ou Rulesets).
   - cocher « Require a pull request before merging » ;
   - cocher « Require status checks to pass before merging » et sélectionner les jobs `Quality
     (format, lint, types, verify, tests)` et `Build (Rojo)` (ils apparaissent après le premier
     passage de la CI) ;
   - décocher les force-push et suppressions.

   Le plan Free autorise les règles de protection sur les dépôts publics.

4. Travail courant : branche de fonctionnalité → PR vers `develop` → PR de `develop` vers `main`.
   La CI tourne sur les PR et sur les pushes vers `develop` et `main`.

## 3. Outils locaux (workspace cloud)

```bash
curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | bash
export PATH="$HOME/.rokit/bin:$PATH"
rokit install --no-trust-check   # installe les versions épinglées de rokit.toml
wally install                    # gère Packages/ (aucune dépendance pour l'instant)
```

En CI, l'action composite `.github/actions/setup` fait exactement ces deux étapes.

## 4. Créer les expériences Roblox (test et production)

Il faut **deux expériences séparées** : une pour les tests, une pour la production. Chacune a son
propre couple `Universe ID` / `Place ID`.

### Option A — Creator Dashboard (recommandée pour démarrer)

1. Creator Dashboard → **Creations** → créer une expérience (par exemple « MonJeu (test) »).
2. Dans l'URL de configuration `.../experiences/<UNIVERSE_ID>/places/<PLACE_ID>/configure`, relevez
   l'**Universe ID** et le **Place ID**. L'Universe ID est aussi visible dans l'URL de l'expérience.
3. Onglet **Places** : cliquez sur le lieu racine pour obtenir son Place ID.
4. Mettez l'expérience de test en **privé** : onglet **Settings / Basic Info** de l'expérience,
   section de visibilité (« Private » / « Playability »). Vérifiez ensuite avec `inspect` (le CLI
   avertit si la visibilité du univers de test n'est pas `PRIVATE`).
5. Répétez pour l'expérience de production (elle sera publiée uniquement par le workflow manuel).

Note : le build `test-place.rbxl` du lieu de test n'est jamais envoyé à l'expérience de production ;
les secrets sont séparés par environnement GitHub.

### Option B — CLI (endpoint expérimental)

L'API officielle documente `POST /universes/v1/universes/create` comme **expérimentale**. Le CLI
l'utilise avec `isPublish: false` (expérience non publiée).

1. Créez une clé API utilisateur (pas groupe) avec le scope `universe:write` et l'accès à la
   création d'expériences.
2. Lancez, sans écrire la clé dans un fichier du dépôt :

   ```bash
   export ROBLOX_API_KEY='<votre-cle>'   # ou via les secrets GitHub
   lune run scripts/cloud/main.luau create-experience --name "MonJeu (test)" --confirm-create
   unset ROBLOX_API_KEY
   ```

3. Le CLI affiche `ROBLOX_UNIVERSE_ID=...` et `ROBLOX_PLACE_ID=...`. Vérifiez dans le Creator
   Dashboard que l'expérience créée est privée. En cas d'échec de l'endpoint expérimental, utilisez
   l'option A.

## 5. Environnements GitHub et secrets

### Pourquoi un dépôt public ?

D'après la documentation GitHub (décembre 2026) :

- dépôt **public**, plan Free : environnements, secrets d'environnement, branches de déploiement et
  **approbateurs requis** disponibles gratuitement ;
- dépôt **privé**, plan Free : environnements et secrets d'environnement indisponibles ;
- dépôt **privé**, plans Pro/Team : environnements disponibles, mais les approbateurs requis
  restent réservés aux dépôts publics (sauf GitHub Enterprise).

Le dépôt ne contient aucun secret : il peut être public sans risque. Si vous devez absolument
garder un dépôt privé sans plan Enterprise, voir le repli en fin de section.

### Environnement `test`

Settings → Environments → **New environment** → nom `test` :

- **Deployment branches** : `main` uniquement.
- **Environment variables** (les IDs ne sont pas secrets) :
  - `ROBLOX_UNIVERSE_ID` — Universe ID de l'expérience de test ;
  - `ROBLOX_PLACE_ID` — Place ID du lieu de test.
- **Environment secrets** :
  - `ROBLOX_API_KEY` — clé API dédiée au test (voir § 6).
- Pas d'approbateur requis nécessaire : le workflow `cloud-tests` est déjà manuel et exige la
  confirmation `PUBLISH-TEST`.

### Environnement `production`

Settings → Environments → **New environment** → nom `production` :

- **Deployment branches** : `main` uniquement.
- **Required reviewers** : ajoutez votre compte (un seul approbateur suffit ; « Prevent self-review »
  est optionnel et n'a de sens qu'avec plusieurs personnes).
- **Environment variables** (les IDs ne sont pas secrets) :
  - `ROBLOX_UNIVERSE_ID` — Universe ID de l'expérience de production ;
  - `ROBLOX_PLACE_ID` — Place ID du lieu de production.
- **Environment secrets** :
  - `ROBLOX_API_KEY` — clé API dédiée à la production (voir § 6).

Les workflows lisent `vars.ROBLOX_UNIVERSE_ID`, `vars.ROBLOX_PLACE_ID` et
`secrets.ROBLOX_API_KEY` : GitHub résout d'abord les valeurs de l'environnement du job.
En attendant la création du secret d'environnement de production, `publish-production.yml` accepte
le secret de dépôt `API_KEYS` comme repli temporaire. Le workflow de test n'utilise jamais ce repli.
Supprimez `API_KEYS` dès que les secrets d'environnement sont en place.

Ne créez pas les clés API au niveau du dépôt : elles seraient accessibles à tous les workflows.

### Repli dépôt privé (sans approbation par environnement)

Sur un dépôt privé sans environnements, le job qui référence `environment: production` ne
fonctionne pas. Pour un usage privé :

1. créez les variables de dépôt `ROBLOX_UNIVERSE_ID`, `ROBLOX_PLACE_ID` et le secret de dépôt
   `ROBLOX_API_KEY` ;
2. retirez les lignes `environment: test` et `environment: production` des workflows
   `cloud-tests.yml` et `publish-production.yml`.

Il reste : déclenchement manuel uniquement, CI complète obligatoire, confirmation typée
`PUBLISH-PRODUCTION` ou `PUBLISH-TEST`, refus de l'environnement `test` pour la production.
L'approbation humaine par un tiers n'est plus garantie par GitHub. Cette variante n'est pas
recommandée pour un usage à plusieurs.

## 6. Clés API Open Cloud

Créez les clés dans le Creator Dashboard → **API Keys** (documentation :
<https://create.roblox.com/docs/cloud/auth/api-keys>). Utilisez des clés **utilisateur** (les clés
de groupe ne peuvent pas recevoir la permission de publication utilisée par les guides Roblox).
Une clé n'est affichée qu'une fois : copiez-la directement dans le secret GitHub correspondant.

### Clé `test-ci` (secret de l'environnement `test`)

Accès limité à l'**expérience de test** uniquement. Scopes :

| Scope | Usage |
| --- | --- |
| `universe-places:write` | Publier le lieu de test (`POST /universes/v1/.../versions`) |
| `universe.place.luau-execution-session:write` | Créer les tâches Luau Execution |
| `universe.place.luau-execution-session:read` | Lire l'état des tâches et les logs |
| `universe:write` | `configure` : paramètres de l'expérience (optionnel) |
| `universe.place:write` | `configure` : nom, description, taille de serveur du lieu (optionnel) |
| lecture univers/lieu (`universe:read`, `universe.place:read` selon le dashboard) | `inspect` (optionnel) |

Pour les tests cloud seuls, les trois premiers scopes suffisent. Ajoutez les suivants si vous
utilisez `configure` et `inspect` avec cette clé.

### Clé `production-ci` (secret de l'environnement `production`)

Accès limité à l'**expérience de production** uniquement, scope unique :

| Scope | Usage |
| --- | --- |
| `universe-places:write` | Publier le lieu de production lors du workflow manuel |

N'ajoutez pas de scope d'écriture de configuration ni de Luau Execution à cette clé.

### Restrictions d'IP

Les runners GitHub Actions utilisent des adresses IP dynamiques : ne configurez pas de restriction
d'IP sur ces clés, sauf si vous passez par des runners auto-hébergés à IP fixe. Limitez plutôt la
portée par univers et par scopes.

## 7. Première validation

1. **CI** : poussez une modification sur `develop` (ou lancez `CI` manuellement). Les jobs
   `Quality` et `Build` doivent passer.
2. **Inspection Open Cloud** (facultatif, local ou via un job manuel) : exportez les variables de
   l'environnement de test et lancez :

   ```bash
   lune run scripts/cloud/main.luau inspect
   ```

   Attendu : `Environment: test`, `visibility=PRIVATE` (sinon avertissement), noms du univers et du
   lieu. Une erreur HTTP 401/403 indique une clé ou des scopes incorrects ; 404 indique un ID erroné.
3. **Tests cloud** : Actions → **Cloud tests (Luau Execution)** → *Run workflow* sur `main` →
   confirmation `PUBLISH-TEST`. Le workflow vérifie la CI, publie `test-place.rbxl` dans le lieu de
   test, lance Luau Execution, puis archive `cloud-test-report` (logs + rapport JSON).
4. **Sauvegarde** : Actions → **Automatic backup** → *Run workflow* sur `main`. Vérifiez la
   prérelease `backup-AAAAMMJJ-HHMMSS` dans Releases.
5. **Release brouillon** : Actions → **Prepare release (draft only)**. Un brouillon `v0.1.0` est créé
   avec les artefacts. Ne le publiez pas encore.
6. **Publication production** : après avoir vérifié le lieu de test et le brouillon de release,
   Actions → **Publish production** → confirmation `PUBLISH-PRODUCTION` → approuvez le job dans
   l'environnement `production`. Le log indique la version publiée (`version N`).

## 8. Rotation et hygiène des secrets

- Pour changer une clé : créez la nouvelle dans le Dashboard, mettez à jour le secret GitHub,
  vérifiez avec `cloud-tests` (ou `inspect`), puis supprimez l'ancienne clé.
- Ne collez jamais une clé dans une issue, une PR, un fichier ou un message de commit.
  `scripts/verify-project.luau` (exécuté en CI) détecte plusieurs motifs de secrets et refuse les
  valeurs `x-api-key` en dur ainsi que les fichiers `.env`.
- Si une clé est exposée : révoquez-la immédiatement dans le Creator Dashboard, créez-en une autre,
  mettez à jour le secret. Si un secret de production a fuité, vérifiez l'historique des versions du
  lieu dans le Creator Dashboard.
- En cas de fuite de secret sur GitHub, activez « Secret scanning » et « Push protection »
  (gratuits pour les dépôts publics) dans Settings → Code security.
