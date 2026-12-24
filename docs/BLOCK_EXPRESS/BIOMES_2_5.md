# Biomes 2 à 5 — Désert, Royaume glacé, Îles célestes, Monde volcanique

Les quatre biomes au-delà de la Forêt de Sylve sont jouables dans le monde réel : chaque biome a
son île 160 × 160 (même centre et même grille 20 × 20 que la Forêt), son kit de décor, ses
4 ressources, ses 2 coffres, ses 3 activateurs de secret, sa voûte, son gardien, son événement,
ses 5 Échos, son ambiance, ses sons et son déblocage par expédition.

## Îles et kits

- `src/shared/Config/BiomeDefs.luau` : 5 définitions complètes (`BiomeDefs.ALL`, `IDS`, `get`).
  Chaque biome possède 4 nœuds sur sol plat, 2 coffres, 3 totems/activateurs, une voûte, un
  gardien, un tableau de retour, un quai, un ruisseau et une cascade.
- `src/shared/Game/BiomeKits.luau` et `src/server/World/BiomeKit.luau` : 4 kits de 8 modèles
  procéduraux en boîtes (4 teintes par face, 0 MeshPart), validés par `AssetBudget`.
- `src/server/World/IslandBuilder.luau` : construit `Island_<BiomeId>` pour les 4 nouveaux biomes
  (la Forêt garde `Island`), expose `world.islands` et `world:setBiome(biomeId)`. Les îles
  inactives sont masquées (parts invisibles, sans collision ni requête, prompts désactivés, y
  compris ceux portés par des parts) et réactivées au départ.

| Biome | Ressources (3 communes + 1 rare) | Activateurs | Coût du secret | Noyau |
| --- | --- | --- | --- | --- |
| Forêt de Sylve | Bois de Sylve, Sporange, Fibre de Mousse, Sève Cristalline | Totem 1–3 | 1 Sève Cristalline | Noyau de Sylve |
| Désert de cristal | Sable de Verre, Éclat d'Ambre, Éclat de Quartz, Cœur de Soleil | Cristal 1–3 | 1 Cœur de Soleil | Noyau d'Ambre |
| Royaume glacé | Glace Bleue, Neige Tassée, Minerai de Givre, Éclat d'Aurore | Socle 1–3 | 1 Éclat d'Aurore | Noyau de Givre |
| Îles célestes | Bois Flottant, Plume de Nuage, Éther Léger, Éclat d'Étoile | Girouette 1–3 | 1 Éclat d'Étoile | Noyau d'Éther |
| Monde volcanique | Basalte, Soufre, Braise Vive, Cœur de Magma | Vanne 1–3 | 1 Glace Bleue | Noyau de Magma |

Les Îles célestes ajoutent 3 cloches de vent (`Cloche_1..3`) : les faire sonner toutes les trois
fait apparaître les 3 ponts de nuages (`CloudBridge_1..3`, attribut `CloudBellsRung`).

## Secrets, événements et butins

- `src/shared/Game/BiomeSecrets.luau` : textes et données des 5 secrets. Résoudre les 3
  activateurs ouvre la voûte, réveille le gardien légendaire et donne le Noyau du biome
  (`profile.secrets[biomeId]`, `profile.items.cores[coreId]`). La progression est par joueur et
  par biome, réinitialisée à chaque expédition ; le joueur conserve le Noyau.
- `src/shared/Game/EventRules.luau` / `EventService.luau` : un événement par biome (seuil 5
  récoltes coopératives, ×2 sur une ressource, récompense à la fin) :

| Biome | Événement | Durée active | Ressource ×2 | Récompense |
| --- | --- | --- | --- | --- |
| Désert | Tempête de sable | 75 s | Éclat de Quartz | +1 Cœur de Soleil |
| Royaume glacé | Aurore boréale | 70 s | Éclat d'Aurore | +1 Éclat d'Aurore |
| Îles célestes | Île au trésor éphémère | 90 s | Éther Léger | +1 Éclat d'Étoile |
| Monde volcanique | Éruption imminente | 80 s | Braise Vive | +2 Braise Vive |

- `src/shared/Game/LootRules.luau` : table de butin par biome (3 ressources communes, chance de
  rare 75 %, 1–2 appâts, plan/graine garantis au premier coffre) :

| Biome | Appât | Coffre chemin | Coffre caché |
| --- | --- | --- | --- |
| Désert | Appât Minéral | Graine d'Ambre | Plan Laboratoire |
| Royaume glacé | Appât Givré | Graine de Givre | Plan Exposition |
| Îles célestes | Appât d'Éther | Plan Jardin | Graine d'Éther |
| Monde volcanique | Appât de Braise | Graine de Braise | Plan Exposition |

## Échos, ambiance et interface

- 25 Échos (5 par biome) dans `CreatureDefs` et `Strings` FR/EN : 2 Communs, 1 Rare, 1 Épique,
  1 Légendaire par biome. Le légendaire n'apparaît qu'après le secret du biome. `ExpositionRules`
  et `BestiaryViewModel` couvrent les 5 biomes ; l'écran Bestiaire affiche 25 espèces sur 5 pages
  et les 5 compteurs de biome.
- Chaque île active ses propres spawns : les Échos des autres biomes sont désactivés.
- `EnvironmentController` applique une ambiance par biome et par phase d'événement (attributs
  `AmbientMood`, `FogDensity`, `FogColor`, `SoundAmbience`, `ParticleMode`).
- 4 nouvelles cues d'ambiance (`ambience_desert`, `ambience_glace`, `ambience_celestes`,
  `ambience_volcan`) générées avec `scripts/generate-audio.py` : 25 WAV + manifeste.
- `BoardingService` accepte les 5 biomes (`DepartRequest`), refuse un biome verrouillé
  (`BIOME_LOCKED`), bascule l'île active avant l'embarquement et revient à la Forêt à la gare.
- La carte des biomes expose 5 nœuds jouables avec leurs conditions de déblocage.

## Tests et limites

- `tests/unit/Biomes.test.luau` : plans, ressources, secrets, kits et budget, événements, butins,
  cues, raretés et 25 Échos.
- `tests/headless/Biomes.test.luau` : pour chaque biome, refus verrouillé, déblocage, départ,
  île active/ancienne masquée, budget de l'île (≤ 25 000 triangles, plafond 30 000), nœuds,
  coffres, activateurs, voûte, gardien, Noyau, cloches et ponts, événement ×2 + récompense,
  Échos dont légendaire gaté, ambiance, retour à la gare et Forêt restaurée.
- Tests unitaires et headless existants adaptés (25 Échos, 5 biomes, 25 cues, 5 pages du
  bestiaire).
- Limite : aucun test Roblox Studio, visuel, mobile ou multi-client réel n'a été fait sans PC ;
  le rendu final des îles, les sons en jeu et les prompts restent à valider dans Studio.
