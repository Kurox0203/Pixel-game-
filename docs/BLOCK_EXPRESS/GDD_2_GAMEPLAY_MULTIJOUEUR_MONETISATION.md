# BLOCK EXPRESS — Partie 2 : gameplay, multijoueur, monétisation

[Sommaire](README.md) · [Partie 1](GDD_1_MONDE_TRAIN_ECHOS.md) ·
[Partie 3](GDD_3_ARCHITECTURE_TECHNIQUE.md) · [Partie 4](GDD_4_UI_PHASES_PUBLICATION.md) ·
[Annexe budget polygones](ANNEXE_BUDGET_POLYGONES.md) · [Démo coffre](demo/README.md)

## 6. Gameplay

### 6.1 Récolte

- Nœuds de ressource cubiques (arbres, filons, blocs de glace, nuages, basalte). Approche →
  `ProximityPrompt` « Maintenir pour récolter » (1,2 s, maintenu).
- Outil : Maillet d'Éclats T0, Maillet Serti T1 (0,9 s), Maillet Prismatique T2 (0,7 s, +1 ressource
  sur 3). Temps et rendement validés côté serveur.
- Chaque nœud a une réserve de 3 coups puis se recharge en 30 s. Un seul joueur peut frapper à la
  fois (état visible : fissures, puis pousse).
- Nœuds rares : 2–4 par île, rendement ×2, halo visible. Nœuds co-op : « Grande veine » qui demande
  2 joueurs en même temps pour un bonus (jamais obligatoire).
- Feedback : éclats de particules à la couleur de la ressource, son par matière, popup « +2 Bois de
  Sylve » côté client.

### 6.2 Inventaire et soute

- Deux espaces : **Ressources** (comptées, capacité de soute commune) et **Objets** (outil, appâts,
  graines, plans, billets, Noyaux, cosmétiques débloqués).
- Capacité : 150 + bonus locomotive + bonus Stockage (max 550). Si la soute est pleine, le surplus est
  perdu avec un avertissement clair (« Soute pleine, retourne à l'atelier »), jamais de blocage :
  les quêtes et apprivoisements ne consomment pas de soute.
- UI : grille avec icône, nom, quantité ; barre « Soute 143/200 » ; panneau de détail ; tri par
  biome/type ; favoris.

### 6.3 Crafting

Tout se fabrique à l'**Atelier**, à l'arrêt (gare ou quai d'île). Aucun artisanat en pleine
exploration, aucun échange entre joueurs en V1.

**Anatomie d'une recette** (données pures dans `RecipeDefs`) : identifiant, catégorie (Wagon, Outil,
Billet, Appât, Graine, Décoration), ingrédients (id + quantité), plan requis ou non, condition
(palier, biome, quête), sortie, durée d'animation.

**Règles serveur**

- Vérifier : profil chargé, personnage dans la zone Atelier d'un train arrêté, ingrédients
  suffisants, plan possédé, condition remplie, aucune fabrication déjà en cours pour ce joueur.
- Retirer les ingrédients et ajouter la sortie dans une seule opération logique, puis mettre à jour
  quêtes et XP.
- Anti double-clic : identifiant de requête unique + verrou par joueur. Une requête rejouée n'est
  jamais exécutée deux fois.
- Durée : instantané pour les consommables (appâts, billets) ; 3 s pour un wagon ou une amélioration,
  avec animation de construction. Le serveur ne valide le résultat qu'à la fin du délai.
- Échec : code clair (`MISSING_ITEMS`, `MISSING_BLUEPRINT`, `WRONG_STATION`, `BUSY`), affiché dans
  l'UI avec les ingrédients manquants en rouge.

**Recettes V1 (extraits ; la table complète est dans `RecipeDefs`)**

| Catégorie | Recette | Ingrédients | Plan / condition |
| --- | --- | --- | --- |
| Wagon | Wagon Stockage | 25 Bois de Sylve, 10 Fibre de Mousse | Plan au coffre du chemin (Forêt) |
| Wagon | Wagon Laboratoire | 20 Éclat de Quartz, 10 Sable de Verre, 5 Sève Cristalline | Plan au coffre caché (Désert) |
| Wagon | Wagon Jardin | 20 Bois de Sylve, 15 Glace Bleue, 10 Sable de Verre | Plan à la quête « La Serre du convoi » |
| Wagon | Wagon Exposition | 20 Glace Bleue, 10 Minerai de Givre, 3 Éclat d'Aurore | Plan au coffre de la grotte (Royaume glacé) |
| Outil | Maillet Serti (T1) | 20 Bois de Sylve, 15 Minerai de Givre, 5 Sève Cristalline | Atelier |
| Outil | Maillet Prismatique (T2) | 20 Éther Léger, 15 Éclat d'Aurore, 3 Éclat d'Étoile | Atelier + T3 |
| Billet | Billet des Dunes, de Givre, des Nuages, de Braise | Voir § 3 (partie 1) | Noyau du biome précédent possédé |
| Appât | Appât de Biome (un par biome, ex. Appât de Sylve : 2 Sporange, 1 Fibre de Mousse) | 3 variantes par biome | Atelier ou Laboratoire |
| Appât | Appât Royal (légendaires) | 1 ressource rare du biome + 3 appâts du biome | Plan au Laboratoire |
| Graine | Graine de Sylve, d'Ambre, de Givre, d'Éther, de Braise | Trouvée en coffre ou récoltée au Jardin | Jardin débloqué |
| Décoration | Lanterne de gare, Fanion, Horloge de quai, etc. | 10–40 ressources communes | Plans trouvés en coffres / quêtes |

**UI de l'Atelier** : onglets par catégorie, cartes de recettes avec « possédé / requis » coloré,
bouton « Fabriquer » désactivé si incomplet, modale de confirmation pour wagons et paliers, aperçu
du résultat (stats avant/après pour une amélioration), animation de construction visible par toute
l'assemblée.

### 6.4 Améliorations

| Élément | Paliers | Comment | Effet |
| --- | --- | --- | --- |
| Locomotive | T0 → T5 | Atelier, onglet Locomotive ; Noyau possédé + ressources | Wagons max, soute, rendement, vitesse de trajet, skin (voir partie 1, § 4.3) |
| Wagon Stockage | N1 → N3 | Atelier, onglet Wagons | +80 / +140 / +200 de soute |
| Wagon Laboratoire | N1 → N3 | Atelier | N2 scanner étendu (révèle les chromatiques à 60 studs) ; N3 appâts ×2 |
| Wagon Jardin | N1 → N3 | Atelier | 4 / 5 / 6 parcelles |
| Wagon Exposition | N1 → N2 | Atelier | 4 / 6 socles |
| Wagon Atelier | N1 → N3 | Atelier | N2 recettes de décorations avancées ; N3 cosmétique |
| Maillet | T0 → T2 | Atelier | 1,2 s → 0,9 s → 0,7 s ; T2 : +1 ressource sur 3 |
| Soute | Déduite | — | 150 + bonus locomotive + bonus Stockage (max 550) |

**Règles** : aucune amélioration ne s'achète en Robux. Un palier ne se rétrograde pas. Les
statistiques sont toujours recalculées côté serveur à partir du profil
(`TrainRules.computeStats`), jamais envoyées par le client.

### 6.5 Progression

**Deux axes complémentaires** : le rang du joueur (cosmétique et confort) et la progression du train
(fonctionnelle, débloquée par les Noyaux et les ressources).

**Rang (1 → 30).** XP pour passer du rang N au rang N+1 : `80 + 20 × N` (100 XP au rang 1, 660 XP au
rang 29 ; total 11 020 XP). Récompenses : 5 Prismes par rang ; titres aux rangs 5, 10, 20 et 30 ;
+1 emplacement de décoration par wagon aux rangs 10, 20 et 30. Le rang ne bloque aucune mécanique de
jeu.

| Source d'XP | Gain |
| --- | --- |
| Quête de ligne | 150–500 |
| Quête quotidienne | 80 |
| Expédition terminée | 40 |
| Coffre ouvert | 30 |
| Secret majeur résolu | 200 |
| Première découverte d'un Écho (C / R / É / L) | 20 / 50 / 100 / 250 |
| Variante chromatique découverte | +100 |
| Nouvelle recette fabriquée | 100 |
| Nouveau biome débloqué | 150 |
| Événement d'île réussi | 60 |

**Chaîne de progression V1**

| Étape | Objectif | Débloque |
| --- | --- | --- |
| 1 | Tutoriel Forêt (5 min) | Maillet, premier Écho, Wagon Stockage |
| 2 | Secret de la Forêt | Noyau de Sylve → Billet des Dunes + locomotive T1 (4 wagons) |
| 3 | Désert : coffre caché et secret | Laboratoire, Noyau d'Ambre → T2 (5 wagons) + Billet de Givre |
| 4 | Royaume glacé : grotte et sommet | Exposition, Noyau de Givre → T3 (6 wagons) + Billet des Nuages |
| 5 | Îles célestes : girouettes et nid | Jardin, Noyau d'Éther → T4 + Billet de Braise |
| 6 | Monde volcanique : vannes et cratère | Noyau de Magma → T5 « Block Express Originel » |
| 7 | Collection | Bestiaire 5/5 par biome (titre + décor), 25/25 (titre « Maître des Échos » + ornement de locomotive) |

**Anti-impasse** : les nœuds se rechargent, la lave ne retire rien, les quêtes de déblocage ne
demandent jamais un objet unique consommé par erreur, les Noyaux ne sont jamais consommés. Un joueur
sans ressource peut toujours refaire une expédition.

### 6.6 Quêtes

**Structure de données** : identifiant, type, objectifs `{ kind, target, count }`, récompenses,
prérequis, états `locked → active → complete → claimed`. La progression est mise à jour par des
événements serveur typés (`Harvested`, `Tamed`, `Crafted`, `ChestOpened`, `SecretSolved`,
`ExpeditionCompleted`, `WagonBuilt`, `TierUp`). La réclamation est idempotente.

**12 quêtes de ligne**

| # | Quête | Objectif | Récompense |
| --- | --- | --- | --- |
| 1 | Bienvenue à bord | Parler à Brio, monter dans le train | Maillet d'Éclats, 3 Appâts de Sylve, 50 XP |
| 2 | Première récolte | 10 Bois de Sylve | 10 Fibre de Mousse, 100 XP |
| 3 | Un Écho à bord | Apprivoiser 1 Écho | 5 Appâts de Sylve, 100 XP |
| 4 | Le coffre du grand champignon | Ouvrir le coffre du chemin | 1 Graine de Sylve, 100 XP |
| 5 | La clé de la Sylve | Résoudre le secret de la Forêt | 250 XP, titre « Ami de la Sylve » |
| 6 | Premier convoi | Locomotive T1 | 150 XP, décor « Fanion de la Sylve » |
| 7 | Cap sur les Dunes | Débloquer le Désert | 150 XP |
| 8 | Le secret des Dunes | Résoudre le secret du Désert | 250 XP, titre « Marchand de Verre » |
| 9 | Un laboratoire à bord | Construire le Wagon Laboratoire | 200 XP, 5 Appâts Minéraux |
| 10 | Cap sur le Givre | Débloquer le Royaume glacé | 200 XP |
| 11 | Cap sur les Nuages et la Fournaise | Débloquer les Îles célestes puis le Monde volcanique | 250 XP |
| 12 | Block Express Originel | Atteindre la locomotive T5 | 500 XP, skin final, titre « Légende du Rail » |

**Quêtes secondaires (5)** : « Découvre les 5 Échos de [biome] » (titre + 30 Prismes), « La Serre du
convoi » (plan du Wagon Jardin), « Chasseur de chromatiques » (apprivoiser 1 chromatique), « Coffre
caché » par biome, « Premier coup de cœur reçu ».

**Quêtes quotidiennes** : 3 par jour, renouvelées à 00:00 UTC, choisies dans un pool de 8 (récolter
30 ressources, apprivoiser 2 Échos, ouvrir 2 coffres, terminer 1 expédition, réussir 1 événement,
récolter 5 nœuds rares, poser 3 appâts, récolter 2 parcelles du Jardin). Récompense : 80 XP +
10 Prismes + 1 consommable.

**UI** : panneau Quêtes à 3 onglets (Ligne, Biome, Quotidien), quête suivie affichée en permanence
dans le HUD avec barre de progression, notification et bouton « Réclamer » quand c'est terminé.

### 6.7 Coffres et secrets

**Coffres.** 2 par île et par expédition : le **Coffre du chemin** (visible, petit parcours) et le
**Coffre caché** (indice dans le décor). Chaque joueur ouvre sa propre copie logique une fois par
expédition. Le coffre s'ouvre visuellement pour tous, le prompt reste actif pour les joueurs qui ne
l'ont pas encore ouvert ; le serveur refuse un second déclenchement du même joueur.

| Biome | Coffre du chemin (garanti 1re fois) | Coffre caché (garanti 1re fois) | Butin standard |
| --- | --- | --- | --- |
| Forêt | Plan Wagon Stockage | Graine de Sylve | 25–35 ressources communes, 1 rare (75 %), 1–2 appâts |
| Désert | 1 Appât Minéral + 10 Éclat d'Ambre | Plan Wagon Laboratoire | 25–35 communes, 1 rare garantie au coffre caché, 1 Graine d'Ambre (20 %) |
| Royaume glacé | 1 Appât Givré + 5 Minerai de Givre | Plan Wagon Exposition | idem, 1 Graine de Givre (20 %) |
| Îles célestes | Plan du décor « Nuage » | Graine d'Éther + décoration rare | idem, 1 Graine d'Éther (20 %) |
| Monde volcanique | Plan du décor « Fumée volcanique » | Graine de Braise + 1 Cœur de Magma garanti | idem, 1 Graine de Braise (20 %) |

**Secrets majeurs (5).** Un puzzle en 3 étapes par biome (voir partie 1, § 3), toujours solvable en
solo, avec indices environnementaux et prompts visibles à l'approche. La résolution invoque l'Écho
légendaire, qui donne le Noyau du biome une fois apprivoisé. Aucun secret ne demande de guide
externe : chaque étape est à moins de 60 studs de la précédente et la quête de biome donne l'indice
général.

**Secrets secondaires** : les coffres cachés, plus un « point de vue » par île (bonus 20 XP,
purement exploratoire).

### 6.8 Événements aléatoires

Un événement par expédition, déclenché par le serveur entre 90 et 150 s après l'arrivée sur l'île,
d'une durée de 60 à 90 s, avec 5 s d'avertissement (bandeau + son). Il ne bloque jamais la
progression.

| Biome | Événement | Effet de jeu | Récompense de fin |
| --- | --- | --- | --- |
| Forêt | Pluie de spores | Rendement des champignons ×2, Chantelune plus présente | 1 Sève Cristalline si ≥ 5 nœuds récoltés pendant l'événement |
| Désert | Tempête de sable | Brume dorée, rendement cristaux ×2, Miragelle attire le joueur vers un coffre | 1 Cœur de Soleil (25 %) ou 5 Éclat d'Ambre |
| Royaume glacé | Aurore boréale | Nœuds d'Éclat d'Aurore temporaires, Yétika et Givrelin plus fréquents | 1 Éclat d'Aurore si ≥ 3 nœuds d'aurore |
| Îles célestes | Île au trésor éphémère | Îlot doré accessible par courant ascendant pendant 90 s | Coffre personnel : ressources + 20 Prismes + chance de décor |
| Monde volcanique | Éruption imminente | La lave monte et bloque les chemins bas, Braises Vives bonus à la fin | 2 Braises Vives si ≥ 3 récoltées pendant l'événement |

**Implémentation** : `EventService` (machine à états `Idle → Warning → Active → Ending`),
modificateurs lus par `HarvestService` et `CreatureService`, visuels pilotés par des attributs sur
le modèle d'île (les clients appliquent brouillard/particules). Déclenchement déterministe à partir
de la graine d'expédition pour les tests. Un compteur coopératif partagé s'affiche pour les
événements collectifs (ex. « Lucioles : 12/15 »). Les joueurs présents reçoivent 60 XP et 10 Prismes
à la fin.

### 6.9 Récompenses quotidiennes

Dans le **Carnet de route** du Wagon Maison. Cycle de 7 jours, remise à zéro logique à 00:00 UTC,
série conservée si la récompense est réclamée dans les 36 h ; sinon retour au jour 1 (sans punition
supplémentaire).

| Jour | Récompense |
| --- | --- |
| 1 | 10 Prismes + 5 Appâts de Sylve |
| 2 | 15 Prismes |
| 3 | 2 Graines (biome débloqué au hasard) + 3 Appâts |
| 4 | 20 Prismes + 1 Appât Royal |
| 5 | 15 Prismes + 10 Fibre de Mousse, 10 Bois de Sylve |
| 6 | 25 Prismes + 3 Appâts Royaux |
| 7 | 40 Prismes + chapeau cosmétique « Casquette de chef de gare » |

Récompenses cosmétiques ou consommables uniquement, jamais de puissance. Vérification serveur par
date UTC (`DateTime.now()`), réclamation idempotente par clé de jour, testable avec une horloge
injectée. UI : grille de 7 cases avec jour courant, bouton « Réclamer », animation d'ouverture.

### 6.10 Interactions entre joueurs

- **Bonus de convoi** : +5 % de rendement par passager à bord, plafonné à +25 %, pour tous.
  Encourager sans pénaliser le solo.
- **Événements partagés** : compteurs communs, récompenses pour tous les participants.
- **Grande veine** : nœud rare qui demande 2 joueurs à moins de 8 studs en même temps ; rendement
  ×3. Jamais obligatoire.
- **Émotes** : 4 émotes (Saluer, Cœur, Danser, Rire), roue d'émotes (touche `G` sur PC, bouton dédié
  mobile, croix directionnelle gamepad). Le serveur relaie aux joueurs à moins de 60 studs.
- **Coups de cœur** : 1 par joueur et par train et par jour, sur le Wagon Exposition du
  propriétaire ; compteur cosmétique et notification au propriétaire.
- **Invitation** : `SocialService:PromptGameInvite` et bouton « Inviter des amis » ; les amis
  rejoignent le serveur via Roblox.
- **Pas d'échange en V1** : évite la duplication, la fraude et la modération lourde. À étudier en V2.
- **Modération** : chat Roblox par défaut, aucun texte libre affiché (pas de nom de train personnalisé
  en V1), signalement et blocage natifs.

### 6.11 Système de sauvegarde

**Principe** : un profil par joueur, côté serveur uniquement, avec verrou de session (bibliothèque
**ProfileStore**, épinglée via Wally). Clé : `Player_<UserId>`. Aucune donnée de jeu stockée côté
client.

**Schéma (version 1)**

```lua
{
  schema = 1,
  resources = { BoisDeSylve = 0, /* ... */ },
  items = { toolTier = 0, baits = {}, seeds = {}, blueprints = {}, cores = {} },
  locomotive = { tier = 0 },
  wagons = { stockage = { owned = false, level = 0 }, /* ... */, loadout = { "Maison", "Atelier" } },
  appearance = { palettes = {}, patterns = {}, toppers = {}, decor = {} },
  bestiary = { Sporrin = { discovered = true, tamed = true, chroma = false, count = 1 } },
  unlocks = { biomes = { Foret = true }, tickets = {} },
  secrets = { Foret = false },
  quests = { line = {}, side = {}, daily = { dayKey = "", entries = {} } },
  daily = { lastClaimKey = "", streak = 0 },
  garden = { plots = { { seedId = "", readyExpedition = 0 } } },
  exposition = { slots = {} },
  cosmetics = { prismes = 0, owned = {}, title = "" },
  stats = { expeditions = 0, harvests = 0, tames = 0, chests = 0 },
}
```

**Règles techniques**

- Chargement au `PlayerAdded` avec écran de chargement ; si le profil n'est pas chargé en 20 s, le
  joueur est invité à revenir (jamais de profil vide attribué).
- Sauvegarde toutes les 180 s, au `PlayerRemoving`, et dans `game:BindToClose` (attente maximale
  25 s).
- Sauvegarde immédiate après un achat, une fin d'expédition et une amélioration.
- Migrations séquentielles `v1 → v2 → …` dans `Migrations.luau`, avec valeurs par défaut pour tout
  champ manquant.
- Achat : DataStore `Receipts_v1` indexé par `PurchaseId`, traité via `UpdateAsync` idempotent ;
  grant seulement après profil chargé ; en cas d'échec interne, retour `NotProcessed` pour réessai
  Roblox.
- Taille cible d'un profil : moins de 50 Ko. Journalisation des erreurs sans identifiant personnel.
- Tests : profil factice + DataStore simulé pour les migrations, la réclamation des récompenses, les
  reçus et le cycle de sauvegarde ; scénario de coupure serveur rejoué en phase 9.

## 7. Multijoueur

**Configuration** : 8 joueurs par serveur en V1 (12 en V1.1 si les mesures le permettent). Serveurs
publics Roblox standard ; les amis se rejoignent via la liste d'amis ou une invitation. Pas de
matchmaking personnalisé en V1. Une seule expédition active par serveur en V1 ; les autres joueurs
restent à la gare (décoration, bestiaire, boutique, gestion du train, Jardin).

**Déroulement d'un départ**

1. Un joueur interagit avec le **Tableau des départs** de la gare : choix du biome débloqué, option
   « Ouvert à tous » (par défaut) ou « Départ immédiat ».
2. Le serveur crée l'expédition depuis le train du chef : phase `Embarquement` (30 s, ou immédiat).
   Notification à tous + prompt « Rejoindre le convoi ».
3. Les passagers montent : ils sont ajoutés au groupe, le bonus de convoi s'applique, le train est
   assemblé (déjà prêt à la gare).
4. `Trajet aller` → `Exploration` → `Trajet retour` → `Butin` → `Gare`.
5. Chaque joueur garde ses gains personnels : ressources, XP, bestiaire, quêtes, secrets. L'île, les
   événements, les compteurs coopératifs et les visuels du train sont partagés.

**Répartition des droits**

| Élément | Chef de convoi | Passager |
| --- | --- | --- |
| Choisir destination, décoller, rentrer | Oui | Non (vote indicatif possible) |
| Modifier apparence et chargement du train | Oui | Non |
| Améliorer sa propre locomotive / fabriquer ses objets | Oui (son train) | Oui (son profil, via l'Atelier du convoi) |
| Utiliser l'Atelier et le Laboratoire | Oui | Oui |
| Parcelles du Jardin et socles d'Exposition | Oui (propriétaire) | Consultation seulement |
| Coffres, nœuds, Échos, quêtes, soute | Personnel | Personnel |

**Gestion des incidents**

| Situation | Comportement |
| --- | --- |
| Le chef quitte pendant l'embarquement, le trajet ou l'île | Retour d'urgence : compte à rebours de 8 s, tout le monde rentre à la gare avec son butin |
| Un passager quitte ou se déconnecte | Retiré de la liste ; ses gains déjà validés restent dans son profil |
| Un joueur rejoint le serveur pendant une expédition | Apparaît à la gare ; le tableau affiche « Convoi en voyage — retour dans X s » |
| Un joueur tente de monter après le départ | Refusé côté serveur (`EXPEDITION_IN_PROGRESS`) |
| Tout le monde est parti | L'expédition se termine, l'île est réinitialisée |
| Coupure réseau du chef | Même règle que « quitte » ; à son retour, il retrouve son profil à la gare |

**Sécurité et équité** : aucune requête ne permet de modifier le profil d'un autre joueur ; le
serveur valide l'appartenance à l'expédition pour chaque prompt ; les coffres et nœuds sont
personnels (pas de vol possible) ; aucune construction libre (pas de grief) ; les Échos sont propres
au joueur. Les tests multi-clients couvrent 2, 4 et 8 joueurs, avec latence simulée et déconnexions
forcées.

## 8. Monétisation

**Principes** : cosmétique uniquement. Aucun avantage de vitesse, de rendement, de soute, de chance,
de déblocage ou de créature exclusive. Pas de caisse aléatoire payante. Tout est clair et affiché à
l'avance.

| Produit | Type | Contenu | Prix indicatif |
| --- | --- | --- | --- |
| Skins de locomotive | Cosmétique | 3 packs : Bois Doré, Aurore, Magma (couleurs + particules) | 99 / 149 / 199 R$ |
| Thèmes de wagons | Cosmétique | 5 apparences : Sylve, Cristal, Givre, Nuage, Fournaise | 79 R$ l'unité |
| Décorations de wagon | Cosmétique | Packs de 4 décors (lanternes, fanions, horloges…) | 49–99 R$ |
| Effets cosmétiques | Cosmétique | Traînée de vapeur, sifflet mélodieux, fumée colorée, aura de fanion | 49–149 R$ |
| Émotes | Cosmétique | Pack de 4 émotes supplémentaires | 49 R$ |
| **Pass Bâtisseur** | Pass facultatif | +2 emplacements de décoration par wagon, palette étendue, badge | 299 R$ |
| **Pass Saisonnier** | Pass facultatif, 8–10 semaines | 3 cosmétiques de saison + 1 skin de locomotive + 50 Prismes | 399 R$ |
| Objets saisonniers | Cosmétique, vente limitée | Décors Hiver / Été / Halloween, retirés du catalogue après la saison | 49–199 R$ |
| Prismes (monnaie cosmétique) | Dev Products | 50 / 120 / 260 Prismes | 49 / 99 / 199 R$ |

**Prismes** : gagnés en jeu (5 par rang, 10 par quête quotidienne, 30 par quête de biome, événements)
et dépensés uniquement dans la Boutique cosmétique (skins, décors, effets, émotes, titres). Aucun
consommable de gameplay (appâts, graines) achetable.

**Implémentation** : `MarketplaceService:PromptGamePassPurchase` et `PromptProductPurchase` côté
client ; `ProcessReceipt` côté serveur avec DataStore de reçus idempotent ; `UserOwnsGamePassAsync`
pour l'état possédé ; aucune validation client. Les cosmétiques équipés sont stockés dans le profil
et appliqués par le serveur à l'assemblage du train.

**Interdits explicites (garde-fous produit)** : boosts de rendement/vitesse/soute, Échos ou biomes
payants, raccourcis de progression, caisses à contenu aléatoire payantes, publicités dans
l'expédition, « free Robux ». Toute proposition future passe par une revue contre cette liste.

[Suite : Partie 3 — Architecture technique](GDD_3_ARCHITECTURE_TECHNIQUE.md)
