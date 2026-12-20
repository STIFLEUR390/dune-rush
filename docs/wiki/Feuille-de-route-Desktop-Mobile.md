# Feuille de route — Dune Rush desktop + mobile (Godot 4)

## 1. Objectif final

- **Jeu pour bureau** (Windows, Linux, macOS) et **mobile** (Android, iOS).
- **Pas un jeu web** : le prototype PixiJS actuel reste une référence/tag
  (`web-prototype`), pas le produit.
- **Aucun mode en ligne ni en réseau** : solo + multijoueur local (écran
  partagé 2 joueurs). Aucun serveur, aucun compte, aucun classement en ligne.
- **Aucune option payante** : aucun achat intégré (IAP), aucune monnaie
  premium achetable, aucune publicité, aucun abonnement, aucun pass, aucun DLC
  payant, aucun coffre/loot box. Tout le contenu se débloque uniquement en
  jouant (tâche n°47).
- **Hors-ligne, sans collecte de données** (aucun serveur, aucun compte).
- **Godot 4.x stable + GDScript typé** (C# écarté pour rester exportable
  partout, y compris sur mobile). Renderer et réglages graphiques adaptés aux
  cibles (Compatibility/Mobile selon les appareils).

## 2. Ce qui est conservé du prototype PixiJS

- Le **GDD** (`docs/gdd.md`), la recherche (`docs/recherche-et-assets.md`), ce
  wiki, et l'ADR Godot (`docs/adr-godot.md`).
- Les **modèles GLB Sculta** (`assets/models/glb/`) : buggy, palmiers, rampe,
  pièce, boîte, boost pad, arche, baril ; les scripts sources restent dans
  `assets/models/sculta/`.
- Les **valeurs de tuning** et le **design du circuit** « Plage des Surfers »
  (spline, checkpoints, rampe, boost pads, raccourci).
- Le **flow d'écrans**, les règles de course, les items MVP et la sauvegarde
  comme spécifications de parité.
- Les **tests unitaires** servent de checklist de comportement attendu.

## 3. Ce qui est réécrit en Godot

- Moteur de rendu et scènes (`View3D`/`MeshInstance3D`, caméra, particules).
- Physique/contrôleur de kart, IA, gestion de course, UI `Control`, audio
  (bus et assets), sauvegarde `user://`, entrées desktop/mobile.
- Builds et déploiement (desktop + mobile, CI).

## 4. Jalons et tâches Kaneo (n°24 à n°47)

### Jalon M0 — Décision et fondations (n°24–26)

| # | Tâche | Priorité | Livrable clé |
|---|---|---|---|
| 24 | ADR : basculer sur Godot 4 pour desktop + mobile (sans web ni réseau) | high | `docs/adr-godot.md`, périmètre verrouillé |
| 25 | Installer Godot 4.x, templates d'export et squelette du projet | high | `project.godot`, input map, scène de test, presets d'export |
| 26 | Pipeline d'assets Godot (import GLB Sculta, préfabs, matériaux) | high | préfabs kart/props/pickups validés |

### Jalon M1 — Parité du vertical slice en Godot (n°27–33)

| # | Tâche | Priorité | Critère de sortie |
|---|---|---|---|
| 27 | Circuit « Plage des Surfers » : spline, checkpoints, tours, classement | high | tests headless + course complète |
| 28 | Physique arcade kart et contrôles (drift, turbo start, rampe, boosts, collisions) | high | parité de sensations, manette + tactile |
| 29 | IA des 4 adversaires, items, pièces/boîtes | high | 4 IA terminent 3 tours, items testés |
| 30 | Caméra poursuite 3D, particules et effets | medium | caméra fluide, option réduction des effets |
| 31 | UI/HUD et menus Godot (Control) desktop + tactile | high | parcours complet sans souris, mobile lisible |
| 32 | Audio Godot : bus, musique, moteur et SFX | medium | volumes/mute, pas de coupure |
| 33 | Sauvegarde et progression Godot (`user://`) | medium | tests défauts/corrompu/aller-retour |
| 46 | Comportement hors-piste et récupération : ralentissement, chrono, replacement, vitesse réduite, mauvais sens | high | spec [Comportement-Hors-Piste](Comportement-Hors-Piste.md), tests headless, joueur + IA identiques |

**Sortie de M1** : une course complète jouable en Godot sur desktop et sur un
appareil/simulateur mobile, avec les mêmes règles que le prototype PixiJS,
plus le comportement hors-piste/récupération complet (n°46).

### Jalon M2 — Contenu et identité (n°34–35)

| # | Tâche | Priorité | Contenu |
|---|---|---|---|
| 34 | 4 circuits supplémentaires, coupe Grand Prix et classes cc | high | Coupe Lagon (4 circuits), classes Facile→Extrême/cc, difficultés |
| 35 | Power-ups élargis et spéciales de pilotes (inspiration BBR/MK) | high | 8–10 items originaux + 3–4 pilotes à spéciale |

### Jalon M3 — Modes hors-ligne et confort (n°36, n°39)

| # | Tâche | Priorité | Contenu |
|---|---|---|---|
| 36 | Aventure/Carrière, Contre-la-montre + ghost local, Drift Attack, écran partagé 2 joueurs | medium | 4 modes hors-ligne, records locaux |
| 39 | Conformité mobile, accessibilité et options | high | safe areas, manettes, remapping, haptique, aides, pause arrière-plan |

### Jalon M4 — Performance, builds et qualité (n°37, n°38, n°40, n°41, n°42)

| # | Tâche | Priorité | Contenu |
|---|---|---|---|
| 37 | Optimisation et qualité visuelle Godot (desktop 60 fps, mobile 30+ fps) | high | mesures avant/après, budgets respectés |
| 38 | Builds CI desktop (Linux/Windows/macOS) et mobile (Android/iOS) | high | artefacts CI, APK testé |
| 40 | Tests automatisés Godot et QA desktop/mobile | medium | suite CI verte + checklist QA |
| 41 | Documentation développeur Godot, wiki et crédits | medium | doc suffisante pour lancer/contribuer |
| 42 | Revue propriété intellectuelle : inspiration mécaniques uniquement | high | checklist IP dans `docs/legal` |
| 47 | Garantir l'absence totale d'options payantes (aucun achat intégré, pub, abonnement ni monnaie premium) | high | checklist « zéro option payante » signée, aucun SDK monétisation, aucun écran d'achat |

### Jalon M5 — Release (n°43–45)

| # | Tâche | Priorité | Contenu |
|---|---|---|---|
| 43 | Archiver le prototype PixiJS web et extraire le bilan | low | tag `web-prototype`, note de bilan |
| 44 | Préparation release : packaging, fiches, confidentialité (après validation) | low | dossier de release prêt ; publication après accord |
| 45 | Backlog V3 : extensions hors-ligne gratuites (contenus additionnels, Battle locale, défis locaux) | low | backlog priorisé, aucun DLC payant |

## 5. Définition de « prêt à publier » (cible)

- 5 circuits jouables (Plage des Surfers + 4 nouveaux) avec raccourcis,
  tremplins, boost pads, hazards ; IA qui termine toujours.
- 8–10 items + 3–4 pilotes à spéciale ; équilibrage testé.
- Modes : Aventure/Carrière, Championnat/Coupe, Contre-la-montre + fantôme
  local, Drift Attack, écran partagé 2 joueurs.
- Comportement hors-piste/récupération de la spec
  [Comportement-Hors-Piste](Comportement-Hors-Piste.md) : ralentissement,
  chrono, replacement à vitesse réduite, mauvais sens, kart bloqué, mêmes
  règles pour les IA.
- 60 fps desktop, 30+ fps mobile cible ; builds Windows/Linux/macOS + Android
  (iOS préparé, publication selon comptes développeur).
- Accessibilité : auto-accélération, aides optionnelles, réduction des effets,
  remapping, manettes, safe areas, pause en arrière-plan.
- Aucun réseau, aucun compte, aucune collecte de données ; sauvegarde locale
  fiable ; crédits et licences complets ; revue IP passée.
- **Aucune option payante** : aucun IAP, aucune monnaie premium, aucune pub,
  aucun abonnement, aucun pass, aucun DLC payant, aucun écran d'achat ; tous
  les déblocages se font en jouant.

## 6. Hors-scope définitif

- Version web comme produit (le prototype reste une archive/référence).
- Multijoueur en ligne, coopération réseau, tournois en ligne, comptes joueurs,
  classements serveur, cloud saves.
- **Toute option payante** : free-to-play, achats intégrés, monnaie premium,
  publicités, abonnements, pass, loot boxes, DLC payants, contenus exclusifs
  payants. Le jeu est complet et se débloque uniquement en jouant.
- Copie de contenus Beach Buggy Racing, Mario Kart ou d'autres jeux.
