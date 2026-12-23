# BLOCK EXPRESS — Partie 1 : monde, direction artistique, biomes, train, Échos

[Sommaire](README.md) · [Partie 2](GDD_2_GAMEPLAY_MULTIJOUEUR_MONETISATION.md) ·
[Partie 3](GDD_3_ARCHITECTURE_TECHNIQUE.md) · [Partie 4](GDD_4_UI_PHASES_PUBLICATION.md) ·
[Annexe budget polygones](ANNEXE_BUDGET_POLYGONES.md) · [Démo coffre](demo/README.md)

## 1. Concept du jeu

**Pitch.** Un train voxel, cinq mondes à raccorder, des créatures à apprivoiser. Explore, récolte,
construis tes wagons et fais du Block Express le train le plus légendaire de Roblox.

**Piliers.** 1) Voyager : le trajet fait partie du plaisir. 2) Construire : chaque expédition ramène
de quoi améliorer le train. 3) Collectionner : 25 Échos, secrets et variantes chromatiques.
4) Jouer ensemble : un convoi, des événements communs, zéro compétition.

**Boucle cœur (12–18 min).** Gare → choix de destination → embarquement (30 s) → trajet scénique
(20–35 s) → île (6–10 min) → retour → écran de butin → atelier → palier suivant.

**Objectif long terme.** Débloquer les cinq mondes, atteindre la locomotive T5 « Block Express
Originel », compléter le bestiaire (25 Échos + variantes chromatiques) et décorer son train.

**Première expérience : les 5 premières minutes**

| Temps | Ce qui se passe | Ce que le joueur apprend |
| --- | --- | --- |
| 0:00 | Réapparition devant la Grande Gare, train du joueur garé au quai (locomotive + Wagon Maison + Wagon Atelier) | Où il est, ce qu'il possède |
| 0:15 | Brio, chef de gare voxel, donne le Maillet et lance « Bienvenue à bord » | Récolter et interagir |
| 0:30 | Le joueur monte et actionne le levier : départ vers la Forêt géante (trajet tutoriel de 15 s) | Voyager en train |
| 0:50 | Arrivée au quai de la Sylve, 3 arbres à Bois de Sylve à 10 studs | Récolter (maintenir 1,2 s) |
| 1:40 | Un Sporrin apparaît près d'un champignon ; un appât est fourni, prompt « Apprivoiser » | Premier Écho + bestiaire |
| 2:30 | Trail de lucioles vers un coffre sur un champignon-plateforme | Explorer, sauter, ouvrir |
| 3:15 | Le coffre donne le plan du **Wagon Stockage** + 10 Sporanges | Blueprints |
| 3:45 | Retour au train, construction du wagon à l'Atelier (1,5 s de maintien + animation 3 s) | Construire son train |
| 4:30 | Événement « Pluie de spores », objectif « Retourne au train » | Événements |
| 5:00 | Écran de butin, carte des biomes : le Désert est visible mais verrouillé avec ses conditions | Objectif clair à long terme |

Règle : le tutoriel ne bloque jamais. Chaque étape est une quête optionnelle avec flèche et rappel
discret.

## 2. Direction artistique et audio

**Style : « Voxel Diorama ».** Le jeu se reconnaît à ses blocs de 4 studs, ses silhouettes nettes et
ses palettes chaudes.

- **Terrain** : cubes de 4 studs, strates visibles, falaises en escalier. Les volumes internes ne
  sont pas maillés ; seules les faces exposées existent (voir [l'annexe](ANNEXE_BUDGET_POLYGONES.md)).
- **Identité visuelle** : 5 couleurs de base + 2 accents par biome ; ciel et brume colorés par
  biome ; aucun contour noir ; formes arrondies par empilement de cubes (pas de meshes lisses).
- **Personnages** : avatars Roblox conservés (identité de la plateforme). Les PNJ et créatures sont
  cubiques et construits en blocs.
- **Eau** : plaques semi-transparentes turquoise de 4 studs, lignes de mousse voxel animées par
  vagues (`TweenService`), aucune texture lourde.
- **Végétation** : arbres et champignons en blocs, feuilles en amas décalés, particules de
  spores / feuilles / pétales.
- **Éclairage** : `ShadowMap` + `Bloom`, `Atmosphere`, `ColorCorrectionEffect` par biome, matériaux
  `Neon` pour la lave, les cristaux et les lucioles. Maximum 4 lumières dynamiques par île (le reste
  en émissif).
- **Effets** : particules émises par événements uniquement (récolte, coffre, apprivoisement, palier,
  trajet), pools limités, désactivables dans les paramètres.
- **Animations** : TweenService sur parties nommées (tête, queue, ailes, pattes) ; durées 150–400 ms ;
  jamais d'`AnimationController` lourd pour les créatures.
- **UI** : thème « billet de train » — crème `#F6EEDB`, encre `#173B4D`, accent corail `#FF6B4A`, or
  `#F2B441` ; coins arrondis, légers motifs pixel ; titres `FredokaOne`, texte `Gotham` /
  `BuilderSans`.
- **Audio** : sifflet (2 variantes), vapeur boucle liée à la vitesse, claquement de rails, cloche
  d'arrivée, 5 ambiances de biome, sons de récolte par matière, sons d'UI, cris des Échos par
  rareté. Tous les identifiants audio seront créés et téléversés avant la phase 8 ; des sons de test
  sont utilisés avant.
- **Modération** : aucun contenu externe, aucun texte joueur affiché sans filtre ; pas de contenu
  choquant.

### 2.1 Détail par la couleur : 4 teintes par défaut, 16 maximum (règle obligatoire)

Tout asset voxel est détaillé **en couleurs**, sans ajouter de géométrie, et reste dans son budget
de triangles.

- **Principe** : un voxel de base mesure 4 studs. Une face = 1 quad = 2 triangles = **4 teintes**
  grâce à une tuile 2 × 2 (4 quadrants : clair, base, foncé, très foncé). Le joueur perçoit 4
  sous-blocs de 2 studs : ×4 de détail perçu, 0 triangle ajouté.
- **Texture** : tuile de 8 × 8 px (4 × 4 px par teinte) dans l'atlas de 64 × 64 px par biome (64
  tuiles) ou l'atlas commun de 128 × 128 px (256 tuiles) pour les trains, Échos et props.
  `SurfaceAppearance.ColorMap`, `ResamplerMode = Pixelated`, roughness 0,9, metallic 0. Les assets
  héros utilisent un **atlas héros dédié** de 128 × 128 px (64 tuiles de 16 × 16 px).
- **Par matériau** : 4 teintes fixes (palettes dans l'annexe) et 3 tuiles d'orientation (dessus plus
  clair, côté médian, dessous plus sombre) + 1 tuile « biseau » (clair en haut à gauche, foncé en bas
  à droite, liseré sombre) pour les arêtes clés. `NormalMap` optionnelle (64 × 64 px) sur les assets
  héros (coffres, locomotive, Brio, Échos épiques et légendaires), désactivée en qualité Performance.
- **Limites de teintes par face (règle chiffrée)** :

  | Niveau | Limite | Tuile | Assets concernés |
  | --- | --- | --- | --- |
  | Héros (exception) | **16 maximum**, jamais plus | 4 × 4 (16 × 16 px), atlas héros dédié 128 × 128 px (64 tuiles de 16 × 16 px) | Liste fermée : les 3 coffres (Bois, Verre, Or), la locomotive T0 et ses kits T1–T5, Brio, les 5 Échos légendaires (10 assets max) |
  | Défaut | **4** | 2 × 2 (8 × 8 px, 4 × 4 px par case) | Tous les autres assets vus de près : wagons, Échos communs, rares et épiques, nœuds, interactifs, props ≥ 100 triangles |
  | Petit décor | **2** | 2 × 2 (2 teintes utilisées) | Petits décors ≤ 80 triangles (clôtures, cailloux, props de fond) |
  | Placeholder | **1** (couleur unie) | — | Développement uniquement, à remplacer avant la phase 8 |

- **Liste fermée des assets héros** : 3 coffres + locomotive T0 (kits T1–T5 compris) + Brio +
  5 Échos légendaires, soit **10 assets**. Leurs 14 matériaux (bois, métal sombre, or, cuivre, et
  2 par Écho légendaire) occupent 14 × 4 = 56 tuiles sur les 64 de l'atlas héros. Un asset hors
  liste reste à 4 teintes ; tout ajout à la liste est une décision explicite.
- **Preuve** : la [démo du coffre](demo/README.md) mesure 144 triangles et 288 zones perçues avec
  4 teintes par face, 1 152 zones avec 16 teintes (0,125 triangle par zone), contre 576 triangles
  pour la même finesse réelle en voxels de 2 studs.

Budgets et palettes complets : [Annexe — Budget de polygones](ANNEXE_BUDGET_POLYGONES.md).

## 3. Les cinq biomes

Chaque biome V1 = 1 île de 160 × 160 studs, 6–10 min d'exploration, 4 types de ressources, 5 Échos,
2 coffres (1 visible, 1 caché), 1 secret majeur, 1 événement, 1 quai. La structure de l'île est
conçue à la main ; le placement des nœuds, créatures et décors secondaires utilise une graine pour
varier les parties.

### 3.1 Forêt géante — « La Sylve des Murmures » (biome de départ)

- **Apparence** : verts tendres, turquoise, accents corail ; arbres géants, champignons géants,
  ruisseau lumineux, rayons de soleil.
- **Mécanique unique** : *Sève & pousses* — une Graine de sylve (coffre) plantée sur une racine fait
  pousser un champignon-plateforme temporaire pour atteindre les cimes.
- **Ressources** : Bois de Sylve, Sporange, Fibre de Mousse, Sève Cristalline (rare).
- **Échos** : Sporrin (C), Brindille (C), Chantelune (R), Sylvocorne (E), Moussarbre (L).
- **Secret majeur** : clairière cachée derrière la cascade ; activer 3 totems avec de la Sève
  Cristalline ouvre la voûte et réveille Moussarbre → **Noyau de Sylve**.
- **Événement** : *Pluie de spores* (60 s) — champignons rendement ×2, Chantelune plus présente.
- **Récompenses** : plan du Wagon Stockage (coffre du chemin), Graine de sylve, Bois, Sève, Noyau de
  Sylve, titre « Ami de la Sylve ».

### 3.2 Désert de cristal — « Les Dunes de Verre »

- **Apparence** : or, ambre, turquoise ; dunes en escalier, flèches de cristal, arches de grès,
  grotte de cristaux.
- **Mécanique unique** : *Cristaux résonants* — activer 3 paires de cristaux dans l'ordre indiqué par
  les piliers ouvre l'entrée de la Grotte du Cœur.
- **Ressources** : Sable de Verre, Éclat d'Ambre, Éclat de Quartz, Cœur de Soleil (rare).
- **Échos** : Sablix (C), Cristou (C), Miragelle (R), Dunodon (E), Solarion (L).
- **Secret majeur** : Grotte du Cœur sous une dune marquée par une boussole de cristal → Solarion →
  **Noyau d'Ambre**.
- **Événement** : *Tempête de sable* (75 s) — brume dorée, visibilité réduite, rendement des
  cristaux ×2, Miragelle apparaît. On peut s'abriter dans la grotte.
- **Récompenses** : plan du Wagon Laboratoire (coffre caché), plan du Wagon Jardin (quête), Noyau
  d'Ambre, Éclats, titre « Marchand de Verre ».

### 3.3 Royaume glacé — « Les Cimes de Givre »

- **Apparence** : bleu glacier, blanc, aurores violettes et vertes ; terrasses de neige, lac gelé
  glissant, arches de glace, sentier de montagne.
- **Mécanique unique** : *Ponts de givre* — déposer des blocs de Glace Bleue sur 3 socles pour former
  un pont vers la terrasse supérieure.
- **Ressources** : Glace Bleue, Neige Tassée, Minerai de Givre, Éclat d'Aurore (rare).
- **Échos** : Floconne (C), Givri (C), Givrelin (R), Yétika (E), Stellacorne (L).
- **Secret majeur** : sommet de la Montagne de Givre ; aligner 3 Éclats d'Aurore sur les socles
  runiques → Stellacorne → **Noyau de Givre**.
- **Événement** : *Aurore boréale* (70 s) — rubans lumineux dans le ciel, nœuds d'Éclat d'Aurore
  temporaires, Yétika et Givrelin plus fréquents.
- **Récompenses** : plan du Wagon Exposition (coffre de la grotte), Noyau de Givre, titre « Traineau
  des Cimes ».

### 3.4 Îles célestes — « L'Archipel des Nuages »

- **Apparence** : bleu ciel, rose des nuages, blanc et or ; île principale flottante, 3 îlots reliés
  par ponts de nuages, cascade vers le vide, nuit étoilée.
- **Mécanique unique** : *Courants ascendants* — nuages-trampolins et cheminées de vent projettent le
  joueur d'îlot en îlot ; 3 cloches de vent font apparaître les ponts de nuages.
- **Ressources** : Bois Flottant, Plume de Nuage, Éther Léger, Éclat d'Étoile (rare).
- **Échos** : Nuagibus (C), Zéphyrin (C), Astroblou (R), Aérocerf (E), Éthérion (L).
- **Secret majeur** : Nid de l'Éthérion, îlot secret accessible par courant ascendant après avoir
  activé 3 girouettes → **Noyau d'Éther**.
- **Événement** : *Île au trésor éphémère* (90 s) — un îlot doré apparaît ; un coffre commun
  récompense chaque joueur qui l'atteint.
- **Récompenses** : plan du Wagon Jardin (si non obtenu), Noyau d'Éther, décor « Nuage », titre
  « Bergé des Nuages ».

### 3.5 Monde volcanique — « La Fournaise de Basalte »

- **Apparence** : basalte noir, lave orange émissive, cendres violettes ; falaises, rivières de lave
  stylisées, geysers de cendres, cratère central.
- **Mécanique unique** : *Vannes de lave* — refroidir 3 cheminées avec de la Glace Bleue (Royaume
  glacé) détourne la lave et ouvre le pont de basalte vers le cratère.
- **Ressources** : Basalte, Soufre, Braise Vive, Cœur de Magma (rare).
- **Échos** : Brasix (C), Braiso (C), Pyrofée (R), Magmarok (E), Volkanos (L).
- **Secret majeur** : Cratère battant ; déposer 3 Braises Vives sur les autels → Volkanos → **Noyau
  de Magma**.
- **Événement** : *Éruption imminente* (80 s) — grondements, cendres, la lave monte et bloque les
  chemins bas ; des nœuds de Braise Vive bonus apparaissent à la fin.
- **Récompenses** : plan du Wagon Exposition (si non obtenu), Noyau de Magma, décor « Fumée
  volcanique », titre « Cœur de Fournaise ».
- **Sécurité** : la lave ne retire jamais de ressource ; elle renvoie au dernier bloc sûr avec un
  court flash « Cuit ! ».

**Déblocage des biomes** (les Noyaux ne sont jamais consommés, seulement possédés) :

| Destination | Condition | Billet (ressources consommées) |
| --- | --- | --- |
| Forêt géante | Départ | — |
| Désert de cristal | Noyau de Sylve | Billet des Dunes : 25 Bois de Sylve, 15 Sporange, 10 Fibre de Mousse |
| Royaume glacé | Noyau d'Ambre | Billet de Givre : 20 Sable de Verre, 15 Éclat d'Ambre, 2 Cœur de Soleil |
| Îles célestes | Noyau de Givre | Billet des Nuages : 20 Glace Bleue, 15 Minerai de Givre, 2 Éclat d'Aurore |
| Monde volcanique | Noyau d'Éther | Billet de Braise : 20 Bois Flottant, 15 Éther Léger, 2 Éclat d'Étoile |

## 4. Le train

### 4.1 Possession et convoi

Chaque joueur possède son propre train, sauvegardé dans son profil : locomotive, palier, wagons
débloqués, chargement des wagons, apparence et décorations. À la gare, son train est visible sur son
quai (locomotive + fanion au nom du joueur).

Quand un joueur lance une expédition, il devient **chef de convoi** : son train est assemblé, la
destination est choisie, et jusqu'à 7 autres joueurs montent à bord comme passagers. Les passagers
utilisent les wagons du chef, récoltent pour leur propre inventaire et progressent dans leur propre
bestiaire et leurs quêtes. Un passager peut être chef à son tour avec son propre train. En V1, les
passagers n'attachent pas leur wagon : le convoi reste limité à 7 voitures au total.

### 4.2 Wagons

| Wagon | Rôle | Déblocage | Niveaux et effets |
| --- | --- | --- | --- |
| **Maison** | Réapparition, carnet de route, récompense quotidienne, cadre de progression | Départ | N1 ; intérieur améliorable (cosmétique) |
| **Atelier** | Fabrication : wagons, outils, billets, décorations ; mur des plans | Départ | N2 : recettes de décorations avancées ; N3 : cosmétique |
| **Stockage** | Soute supplémentaire | Plan au coffre de la Forêt + 25 Bois de Sylve, 10 Fibre de Mousse | N1 +80 ; N2 +140 ; N3 +200 |
| **Laboratoire** | Écho-Scanner, fabrication d'appâts | Plan au coffre caché du Désert + 20 Éclat de Quartz, 10 Sable de Verre, 5 Sève Cristalline | N2 : scanner étendu, révèle les chromatiques ; N3 : appâts ×2 |
| **Jardin** | 4 parcelles : planter une graine, récolter après l'expédition suivante | Quête « La Serre du convoi » + 20 Bois de Sylve, 15 Glace Bleue, 10 Sable de Verre | N1 4 parcelles ; N2 5 ; N3 6 |
| **Exposition** | 4 socles pour Échos apprivoisés ; visiteurs et « coups de cœur » | Plan au coffre de la grotte du Royaume glacé + 20 Glace Bleue, 10 Minerai de Givre, 3 Éclat d'Aurore | N2 : 6 socles |

Les 6 types tiennent dans les 6 emplacements maximaux de la locomotive. Tout wagon peut être
personnalisé : palette (3 couleurs), motif, toit, fanion, 2 emplacements de décoration.

### 4.3 Locomotive et progression

Soute de base : 150. Soute max : 150 + 200 (T5) + 200 (Stockage N3) = **550**.

| Palier | Nom | Condition (Noyau non consommé) | Wagons max | Soute | Rendement | Trajet |
| --- | --- | --- | --- | --- | --- | --- |
| T0 | Vapeur de Bois | Départ | 3 | +0 | +0 % | base |
| T1 | Charbon Vif | Noyau de Sylve + 40 Bois de Sylve + 15 Sève Cristalline + 10 Sporange | 4 | +40 | +10 % | −10 % |
| T2 | Éclat d'Ambre | Noyau d'Ambre + 30 Éclat d'Ambre + 15 Sable de Verre + 3 Cœur de Soleil | 5 | +80 | +20 % | −15 % |
| T3 | Souffle de Givre | Noyau de Givre + 30 Glace Bleue + 20 Minerai de Givre + 3 Éclat d'Aurore | 6 | +120 | +30 % | −20 % |
| T4 | Aile d'Éther | Noyau d'Éther + 30 Éther Léger + 20 Plume de Nuage + 3 Éclat d'Étoile | 6 + skin ailé | +160 | +40 % | −35 % |
| T5 | Block Express Originel | Noyau de Magma + 30 Braise Vive + 20 Basalte + 3 Cœur de Magma + les 4 autres Noyaux | 6 + skin final | +200 | +50 % | −40 % |

Le rendement s'applique aux ressources récoltées (arrondi au supérieur, plafonné à +1 par récolte).
Aucun palier ne s'achète en Robux.

### 4.4 Déplacement du train : solution technique

Le train est **cinématique** (pas de physique), pour rester fluide et fiable avec 7 voitures et des
joueurs qui marchent dedans.

1. **Tracé** : module pur `RailPath` (splines de Catmull-Rom + table de longueur d'arc).
   `RailPath.pose(routeId, s)` renvoie position et orientation pour une distance `s`. Déterministe,
   testable sous Lune.
2. **Avance serveur** : `TrainMotion` (Heartbeat) fait avancer `s` selon `vitesse × dt` avec
   accélération/décélération. Chaque voiture est un `Model` ancré, positionné par
   `PivotTo(RailPath.pose(routeId, s − décalage_i))`. Le décalage cumule demi-longueurs + jeu de
   2 studs : les voitures suivent naturellement les courbes.
3. **Pourquoi pas de contraintes physiques** : les assemblages de 7 voitures vibrent, déraillent aux
   courbes et dépendent de la latence. Le cinématique donne un trajet identique pour tous.
4. **Réplication** : le serveur écrit l'état dans des attributs du modèle (`Phase`, `RouteId`,
   `Distance`, `Speed`). Les clients lisent ces attributs et interpolent le rendu à chaque
   `RenderStepped` avec le même `RailPath`, ce qui gomme les à-coups réseau.
5. **Transport des joueurs** : le client `TrainRideController` calcule le delta de CFrame de la
   voiture où se trouve son personnage et l'ajoute localement à son `HumanoidRootPart` : on marche
   normalement dans le train. Filet de sécurité serveur : si un personnage en voyage tombe sous le
   niveau de la voie ou s'éloigne de plus de 30 studs, il est replacé dans la voiture. Des `Seat`
   dans le Wagon Maison permettent aussi un trajet assis avec caméra fenêtre.
6. **Validation obligatoire en phase 1/2** : test de 2 clients, 60 studs/s, 200 ms de latence
   simulée, marche dans les 7 voitures, montée/descente. Si le transport local pose problème, repli
   immédiat : voyage assis obligatoire dans les sièges (mécanique 100 % fiable).
7. **Assemblage** : `TrainAssembler` clone les modèles de voitures depuis
   `ServerStorage.Templates.Train`, applique couleurs/décors, règle les `ProximityPrompt` (actifs
   seulement à l'arrêt : gare ou île), place les effets de vapeur.
8. **Effets et sons** : vapeur en boucle dont le débit suit la vitesse, poussière de rail, roues
   animées côté client d'après la distance, sifflet au départ et à l'arrivée, cloche d'embarquement.

**Machine à états d'expédition** (serveur) : `Hub → Embarquement (30 s) → Trajet aller → Exploration
(6–10 min, retour possible après 60 s) → Trajet retour → Butin → Hub`. Un compte à rebours s'affiche
à 120 s, 45 s et 15 s ; à 0, les joueurs restants sont ramenés au train.

## 5. Les créatures : les Échos

Les Échos sont des créatures nées de l'énergie des mondes. On ne les combat pas : on les apprivoise
avec de la patience et le bon appât.

**Raretés**

| Rareté | Poids | Aura / effet | XP 1re découverte | Chroma |
| --- | --- | --- | --- | --- |
| Commun (C) | 60 % | Aucune | 20 | 1/64 |
| Rare (R) | 27 % | Petites étincelles + carillon | 50 | 1/64 |
| Épique (E) | 10 % | Particules colorées + colonne de lumière au spawn | 100 | 1/64 |
| Légendaire (L) | 3 % | Aura, son unique, effet d'écran local | 250 | 1/100 |

Les taux sont par spawn ; les légendaires n'apparaissent qu'après résolution du secret du biome
(invocation). Les chromatiques sont des variantes prismatiques cosmétiques (aucun bonus de stat),
visibles grâce à une traînée arc-en-ciel.

**Les 25 Échos V1**

| Biome | Communs | Rare | Épique | Légendaire |
| --- | --- | --- | --- | --- |
| Forêt géante | Sporrin (champignon à pattes), Brindille (faon de bois) | Chantelune (chouette-champignon lunaire) | Sylvocorne (grand cerf végétal) | Moussarbre (esprit-arbre endormi) |
| Désert de cristal | Sablix (lézard des dunes), Cristou (scarabée à bille de verre) | Miragelle (renard-fennec à oreilles de quartz) | Dunodon (tortue-dune à cristaux) | Solarion (colosse de quartz solaire) |
| Royaume glacé | Floconne (renard à queue en flocon), Givri (pingouin-boule) | Givrelin (lièvre des neiges rapide) | Yétika (yéti à écharpe de neige) | Stellacorne (renne-esprit aux bois d'aurore) |
| Îles célestes | Nuagibus (mouton-nuage), Zéphyrin (oiseau de papier) | Astroblou (escargot à coquille-étoile) | Aérocerf (cerf-volant vivant) | Éthérion (raie céleste constellée) |
| Monde volcanique | Brasix (lézard de braise), Braiso (scarabée d'obsidienne) | Pyrofée (papillon de flammes) | Magmarok (golem de basalte à cœur de lave) | Volkanos (colosse à dos de cratère) |

**Système d'apprivoisement**

1. Chaque espèce a une zone et un appât préféré (Baie de mousse, Éclat sucré, Plume gelée, etc.).
2. Le joueur pose un appât (inventaire ou barre rapide) à moins de 12 studs de la créature. Bon
   appât → elle s'approche, devient curieuse 10 s. Mauvais appât → elle repart (30 s).
3. Prompt « Apprivoiser » (maintien 1,5 s) → animation de fête, +XP, entrée au bestiaire, la
   créature s'envole en étincelles et revient après 60–90 s.
4. Chaque joueur ne peut apprivoiser une même espèce qu'une fois (hors chromatique, comptée
   séparément). Les autres joueurs peuvent l'apprivoiser à leur tour au spawn suivant.
5. **Bestiaire** : « Découvert » dès qu'on approche à 15 studs ou qu'on scanne ; « Apprivoisé » après
   réussite. Fiche : nom, rareté, biome, appât, anecdote. Une silhouette garde le mystère tant que
   l'espèce n'est pas découverte.
6. **Wagon Exposition** : assigner un Écho à un socle (4 puis 6). Il s'anime en boucle ; les
   visiteurs peuvent mettre un « coup de cœur » (1 par joueur et par train et par jour, compteur
   cosmétique).
7. **Animations** : repos, déplacement (sauts ou vol), réaction (curiosité, fête). Chaque rig fait
   12–25 parties (≤ 4 MeshParts, budget ≤ 1 500 triangles, voir l'annexe) ; budget de 10 créatures
   actives maximum autour des joueurs ; spawners activés seulement à moins de 120 studs d'un joueur.

[Suite : Partie 2 — Gameplay, multijoueur, monétisation](GDD_2_GAMEPLAY_MULTIJOUEUR_MONETISATION.md)
