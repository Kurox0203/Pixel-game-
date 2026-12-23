# Gestion des versions, sauvegardes et retour arrière

## 1. Branches

| Branche | Rôle | Règles |
| --- | --- | --- |
| `main` | Version stable, base des publications et sauvegardes | Protégée : PR obligatoire, checks CI verts, pas de force-push |
| `develop` | Intégration continue | CI à chaque push |
| `deploy/production` | Déploiement préparé : pointeur vers un commit vérifié de `main` | Mise à jour uniquement par `prepare-deployment.yml` ; jamais fusionnée dans `main` |
| `feat/<sujet>`, `fix/<sujet>`, `chore/<sujet>` | Travail en cours | Fusion par PR vers `develop` |

Cycle : branche de fonctionnalité → PR vers `develop` (CI) → PR `develop` → `main` (CI) → version
stable. Après chaque étape structurante de l'infrastructure, un commit stable est conservé sur
`develop`, puis fusionné sur `main`. Avant une publication, `prepare-deployment.yml` exécuté sur
`main` pointe `deploy/production` sur le commit vérifié par la CI.

Messages de commit : impératif court, orienté intention (par exemple « Add Open Cloud Luau Execution
client » ou « Harden production publish guards »). Chaque commit sur `main` correspond à un état
testé par la CI.

## 2. Numéro de version

- `VERSION` (racine) contient `x.y.z`.
- `wally.toml` contient le même numéro dans `[package] version`.
- `scripts/verify-project.luau` échoue si les deux divergent ou si le format n'est pas `x.y.z`.
- Le manifeste de build (`build/manifest.json`) enregistre version, commit, date et SHA-256 des
  fichiers.

Pour une nouvelle version : modifier `VERSION` et `wally.toml` dans la même PR, puis suivre le
processus de release.

## 3. Tags et Releases GitHub

| Type de tag | Créé par | Contenu | Statut |
| --- | --- | --- | --- |
| `backup-AAAAMMJJ-HHMMSS` | `backup.yml` (quotidien ou manuel) | `place.rbxl`, `test-place.rbxl`, `manifest.json`, `SHA256SUMS`, archives source GitHub | Release **préliminaire** (prerelease), jamais déployée sur Roblox |
| `vX.Y.Z` | `prepare-release.yml` (manuel) | mêmes artefacts + notes | Release **brouillon**, non publique ; publication GitHub manuelle séparée |

Les Releases GitHub servent d'historique durable et de sauvegarde téléchargeable. Les artefacts de
workflow (`build`, `cloud-test-report`) expirent au bout de 14 jours ; ne comptez pas sur eux pour
les sauvegardes à long terme.

Vérifier une sauvegarde téléchargée :

```bash
sha256sum -c SHA256SUMS
```

## 4. Sauvegardes automatiques

`backup.yml` s'exécute chaque jour à 03:17 UTC sur `main` :

1. checkout de `main` ;
2. installation de la chaîne d'outils ;
3. build des lieux `place.rbxl` et `test-place.rbxl` et génération du manifeste ;
4. création de la release préliminaire `backup-<horodatage UTC>` ciblée sur le commit courant.

Chaque sauvegarde contient le lieu compilé, le lieu de test, les sommes SHA-256 et le commit exact.
La source est archivée par GitHub sous forme des archives du tag. Pour restaurer une sauvegarde :
télécharger les fichiers de la release, vérifier `SHA256SUMS`, et si besoin republier via le
workflow de production avec `release_ref` = tag de sauvegarde (ou lancer `prepare-deployment.yml`
sur le commit voulu puis publier avec `release_ref` vide, qui utilise `deploy/production`).

Note : GitHub peut désactiver un workflow planifié après 60 jours sans activité dans le dépôt.
Relancer `backup.yml` manuellement (ou pousser un commit) réactive la planification.

Vérifié le 23/12/2026 par exécution manuelle sur `main` (run `51347609421`) : release préliminaire
`backup-20261223-134706` créée avec les 4 fichiers, `sha256sum -c` OK.

## 5. Retour arrière

### 5.1 Code (bug introduit sur `main`)

1. Créer une branche depuis `main`.
2. `git revert <commit>` (ou revert de la PR) — l'historique est conservé, pas de réécriture.
3. PR vers `main`, CI verte, fusion.

### 5.2 Publication Roblox (mauvaise version publiée)

Utiliser `publish-production.yml` avec `release_ref` (si `release_ref` est vide, le workflow publie
`deploy/production` ; pour un retour arrière, renseignez le tag de sauvegarde) :

1. identifier un tag de sauvegarde `backup-...` antérieur (ou un tag `vX.Y.Z` / commit sain) ;
2. Actions → **Publish production** → *Run workflow* sur `main` avec :
   - `release_ref` = le tag choisi (par exemple `backup-20261223-031700`) ;
   - `confirmation` = `PUBLISH-PRODUCTION` ;
3. le job `verify` exécute toute la CI et reconstruit les lieux **depuis ce tag** ;
4. approuver le job dans l'environnement `production` ;
5. le CLI publie le `place.rbxl` reconstruit avec `versionType=Published`.

Le numéro de version publié est affiché dans le log. Cette procédure ne réécrit pas l'historique
Git : elle redéploie un état antérieur connu et testé.

### 5.3 Côté Roblox (Creator Dashboard)

L'historique des versions d'un lieu reste consultable dans le Creator Dashboard (onglet du lieu →
versions / historique). Une version antérieure peut y être restaurée manuellement si nécessaire.
L'API de rollback d'asset existe (`POST /assets/v1/assets/{assetId}/versions:rollback`, Beta), mais
la documentation ne garantit pas son effet sur la version en ligne : elle n'est pas automatisée
(voir `docs/OPEN_CLOUD.md`).

### 5.4 Secret exposé

1. Révoquer la clé dans le Creator Dashboard immédiatement.
2. Créer une nouvelle clé, mettre à jour le secret GitHub de l'environnement concerné.
3. Vérifier qu'aucune publication non désirée n'a eu lieu (historique des versions du lieu).
4. Si un secret de production a été utilisé à mauvais escient, redéployer un tag de sauvegarde sain
   via `publish-production.yml`.
5. Ne jamais réécrire l'historique public pour « effacer » un secret : une fois exposé, il doit être
   révoqué.

## 6. Politique de publication

- `push`, `pull_request`, `schedule` : aucune publication Roblox (vérifié par
  `scripts/verify-project.luau`).
- Environnement de test : publication du lieu de test uniquement via `cloud-tests.yml`, manuel,
  confirmation `PUBLISH-TEST`.
- Déploiement préparé : `prepare-deployment.yml` manuel sur `main` ; met à jour la branche
  `deploy/production` après CI complète, sans aucune publication Roblox et sans modifier `main`.
- Production : `publish-production.yml` uniquement, manuel, environnement `production` avec
  approbateurs requis, confirmation `PUBLISH-PRODUCTION`, contrôle de la configuration
  (`ROBLOX_PRODUCTION_*` et `ROBLOX_API_KEY`), CI complète sur la référence publiée
  (`deploy/production` par défaut, ou `release_ref`), vérification des sommes SHA-256.
- Une Release GitHub brouillon n'est jamais publiée automatiquement.
