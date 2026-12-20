# AGENTS.md — Dune Rush

Contexte pour les agents qui travaillent dans ce dépôt. Réponds en français.
Ce fichier complète `~/.config/opencode/AGENTS.md` (global).

## 1. Le projet

- **Dune Rush** : jeu de course kart arcade **pour bureau et mobile** (style
  *Beach Buggy Racing* + inspirations Mario Kart), avec une IP originale
  (buggy « Riptide », circuit « Plage des Surfers », power-ups originaux).
- **Produit final (2026-12-20)** : jeu **desktop (Windows/Linux/macOS) +
  mobile (Android/iOS)** sous **Godot 4.8 / GDScript typé** dans `godot/`,
  **sans version web comme produit et sans mode en ligne/réseau**, **sans
  aucune option payante**. Implémenté et vérifié en headless : 1201 assertions
  logiques (`tests/test_runner.gd`) + 42 assertions d'intégration
  (`tests/test_scene.gd`), exports Linux/Windows OK. Docs : `docs/adr-godot.md`,
  `docs/architecture-godot.md`, `docs/qa-godot.md`, `docs/builds-godot.md`,
  `docs/legal/`, `docs/backlog-v3.md`, `docs/release-godot.md`, `godot/README.md`.
- **Wiki de design** : `docs/wiki/` (accueil `docs/wiki/Home.md`), publié aussi
  sur le **wiki GitHub** https://github.com/STIFLEUR390/dune-rush/wiki — Beach
  Buggy Racing, mécaniques Mario Kart, inspirations, comportement hors-piste et
  feuille de route.
- **Prototype web (2026-12-19)** : vertical slice PixiJS conservé comme
  référence/tag `web-prototype` (GDD, recherche, ADR, architecture, QA et
  backlog V2 dans `docs/`, bilan `docs/bilan-web-prototype.md`). Déployé sur
  GitHub Pages. Course 3 tours, 4 IA, drift/mini-turbo, turbo start, 3 power-ups,
  menus/HUD, audio synthétisé, sauvegarde locale, tactile mobile.
- **Stack prototype web** : Vite + TypeScript strict + PixiJS `8.24` + `@pixi/3d`
  `0.2.0`, Vitest. Physique arcade custom (pas de WASM). Ombres désactivées,
  modèles allégés (`palm_low`, `coin_low`). Voir `docs/adr-rendu.md`.
- **Commandes prototype** : `npm run dev`, `npm test` (25 tests), `npm run build`
  (`tsc --noEmit` + Vite), `npm run preview`, `npm run assets` (Sculta).
- **Commandes Godot (produit final)** : `godot --version` (4.8-stable),
  `godot --headless --path godot --import`,
  `godot --headless --path godot --script res://tests/test_runner.gd`
  (1201 assertions), `... res://tests/test_scene.gd` (42 assertions),
  `godot --path godot`, exports `godot --headless --path godot --export-release "Linux" godot/build/linux/dune-rush.x86_64` (idem Windows Desktop). Piège :
  `:=` depuis une expression Variant déclenche une erreur de parsing → typer
  explicitement (`var x: float = ...`).
- **Remote** : `origin` = `https://github.com/STIFLEUR390/dune-rush` (public).
  Site du prototype : `https://stifleur390.github.io/dune-rush/` (workflow
  `.github/workflows/deploy.yml`, publication automatique sur `main`).

## 2. Arborescence

```
AGENTS.md
README.md
godot/                       # PRODUIT FINAL Godot 4.8 (GDScript)
godot/project.godot          # config 4.8, GL Compatibility, 1280×720
godot/export_presets.cfg     # Linux, Windows Desktop, macOS, Android, iOS (aucun preset Web)
godot/scenes/Main.tscn       # scène principale
godot/src/Main.gd            # machine d'écrans, boucle, entrées, audio, sauvegarde
godot/src/core/*.gd          # Content, Tuning, TrackData, Kart, KartPhysics, KartAI, RaceState, Progression, SaveGame
godot/src/ui/GameUI.gd       # écrans/HUD Control, tactile, safe areas
godot/src/render/WorldView.gd# monde 3D, piste ArrayMesh, GLB Sculta, caméra, split-screen
godot/src/AudioManager.gd    # audio procédural (bus Music/SFX, musiques, moteur, SFX)
godot/tests/test_runner.gd   # 1201 assertions logiques headless
godot/tests/test_scene.gd    # 42 assertions d'intégration Main.tscn
godot/assets/models/*.glb    # 8 modèles Sculta importés
docs/adr-godot.md            # décision Godot desktop + mobile
docs/architecture-godot.md   # architecture et règles Godot
docs/qa-godot.md             # QA headless + checklist manuelle
docs/builds-godot.md         # presets d'export et CI
docs/legal/                  # revue IP, checklist zéro payant, confidentialité
docs/backlog-v3.md           # backlog V3 hors-ligne gratuit
docs/release-godot.md        # préparation release (publication après accord)
docs/bilan-web-prototype.md  # bilan du prototype PixiJS archivé
.github/workflows/godot.yml  # CI tests + exports desktop/Android/iOS
docs/gdd.md                  # Game Design Document + périmètre vertical slice
docs/recherche-et-assets.md  # recherche BBR, décisions, commandes, coûts
docs/adr-rendu.md            # décision rendu/physique (PixiJS + @pixi/3d)
docs/architecture.md         # modules, formules, boucle, rendu
docs/qa.md                   # preuves de tests et parcours agent-browser
docs/backlog-v2.md           # backlog V2 historique (online abandonné, voir wiki)
docs/wiki/Home.md            # wiki de design (BBR, Mario Kart, inspirations, roadmap)
docs/wiki/*.md               # pages du wiki + sources
index.html / src/            # prototype TypeScript archivé (référence web-prototype)
tests/                       # 25 tests Vitest
scripts/build-assets.sh      # pipeline Sculta -> GLB + aperçus
assets/models/sculta/*.sculta# scripts sources des modèles 3D
assets/models/glb/*.glb      # exports prêts pour le moteur
assets/models/previews/*.png # rendus studio (références visuelles)
references/                  # key art, concept buggy, maquette gameplay, icônes
.agents/skills/sculta/SKILL.md
.github/workflows/deploy.yml # build + tests + déploiement GitHub Pages
```

## 2 bis. Points d'entrée du code

- `src/main.ts` : boot, `setPhase()`, ticker (dt ≤ 0,1 s), événements, audio,
  `window.__duneRush` (diagnostic QA + `debugFinish()` / `debugGiveItem()`).
- `src/game/tuning.ts` : toutes les constantes de game feel.
- `src/render/scene.ts` : PixiJS/`@pixi/3d`, détection rendu logiciel,
  résolution 0.5 en SwiftShader, modèles, caméra, particules, qualité adaptative.
- `src/ui.ts` + `src/styles.css` : écrans DOM, HUD, mini-carte canvas, tactile.
- Pièges : importer `@pixi/3d` avant `app.init()` ; ne pas réintroduire
  `receiveShadow`/`castShadow` sans vérifier les perfs headless ; `import
  './styles.css'` exige `src/vite-env.d.ts` ; `?` interdit dans `text3d` Sculta.

## 3. Kaneo — suivi des tâches

- **Workspace** : `Aplix` — ID `GAiYlKA3Nr2yEh3Ea40IY0f0tvK4rjQ0`.
- **Projet** : `Dune Rush` — slug `dune-rush` — ID `oeenj4rjl8i61hsua758vg3q`.
- **Colonnes (slugs utilisables comme `status`)** : `to-do`, `in-progress`,
  `in-review`, `done`.
- **MCP** : `tools.kaneo.*` (via `search({ namespace: "kaneo" })`).
  Outils utiles : `list_tasks` (les tâches arrivent groupées dans
  `data.columns[].tasks`), `get_task`, `update_task_status`,
  `update_task`, `create_task`, `create_task_comment`, `search`.
- **Règles de travail** :
  1. Avant toute création, chercher (`search`) pour éviter les doublons.
  2. Lire la tâche (`get_task`) avant de commencer.
  3. Passer la tâche en `in-progress` dès que le travail démarre.
  4. À la fin : commenter avec les livrables + preuves (`create_task_comment`),
     puis passer en `done` (`update_task_status`).
  5. Confirmation utilisateur obligatoire avant : suppression, archivage,
     déploiement (tâche n°22) ou relation destructive.
- **Backlog prototype web (tâches n°1–23) : toutes `done`** (vertical slice
  PixiJS déployé). Le backlog **Godot desktop + mobile** correspond aux tâches
  **n°24 à n°47** : **20 `done`** (24–36, 41–47) et **4 `in-review`** (37 perf
  desktop/mobile à mesurer, 38 CI/APK à confirmer, 39 remapping/validation
  appareil, 40 QA manuelle matériel) — commentaires et preuves dans Kaneo.
  Détail des tâches :

| # | ID tâche Kaneo | Titre | Priorité | Statut |
|---|---|---|---|---|
| 24 | `ikqsihwpnooae5iwj454ml27` | ADR : basculer sur Godot 4 pour desktop + mobile (sans web ni réseau) | high | done |
| 25 | `kd65vhjqmc8wl6flc606qncm` | Installer Godot 4.x, templates d'export et squelette du projet | high | done |
| 26 | `ap7s1bbporexenvzd4l0jy0s` | Pipeline d'assets Godot : import GLB Sculta, préfabs et matériaux | high | done |
| 27 | `x01md66pt1qjtsijfkohadjm` | Porter le circuit « Plage des Surfers » : spline, checkpoints, tours, classement | high | done |
| 28 | `ltxdeq6of08arzgftcyhpvk8` | Porter la physique arcade kart et les contrôles (drift, turbo start, rampe, boosts, collisions) | high | done |
| 29 | `of1ez1ls1jiyyfigduvwlowa` | Porter l'IA des 4 adversaires, les items et les pièces/boîtes | high | done |
| 30 | `s40jukfremo2trmxoa5zt4m3` | Caméra poursuite 3D, particules et effets Godot | medium | done |
| 31 | `khr7rnzlw9zcob3u73hn5849` | UI/HUD et menus Godot (Control) pour desktop et tactile | high | done |
| 32 | `nnz91obvp2ehuq3sv3ev9hqf` | Audio Godot : bus, musique, moteur et SFX | medium | done |
| 33 | `wi1z9pq68knfdparvnz62rr1` | Sauvegarde et progression Godot (user://, records, pièces, options) | medium | done |
| 34 | `isv6t5kzt5wua98lq3465g35` | Contenu : 4 circuits supplémentaires, coupe Grand Prix et classes cc | high | done |
| 35 | `k86gzxzbso1p0e7z2ka5t6ij` | Contenu : power-ups élargis et spéciales de pilotes (inspiration BBR/Mario Kart) | high | done |
| 36 | `dxtq0bxunhsybn16c0ig7xu3` | Modes hors-ligne : Aventure/Carrière, Contre-la-montre + ghost local, Drift Attack, écran partagé local 2 joueurs | medium | done |
| 37 | `azkrfl8yhaqg6kv3yvyypqy0` | Optimisation et qualité visuelle Godot (desktop 60 fps, mobile 30+ fps) | high | in-review |
| 38 | `rnff4eievyl17f1liiq0y1bq` | Builds CI desktop (Linux/Windows/macOS) et mobile (Android/iOS) | high | in-review |
| 39 | `xb2b02cfukf7gxs1s1c4kcg1` | Conformité mobile, accessibilité et options (safe areas, manettes, remapping, haptique) | high | in-review |
| 40 | `sz000mmcpurdypti4yctuqdn` | Tests automatisés Godot et QA desktop/mobile | medium | in-review |
| 41 | `za7q91zbfpl2ad49rtc6bflv` | Documentation développeur Godot, wiki et crédits | medium | done |
| 42 | `vtzcsavon8mnpoudcg0mlxp4` | Revue propriété intellectuelle : inspiration mécaniques uniquement | high | done |
| 43 | `p86km26hna847m1p42sgoeyj` | Archiver le prototype PixiJS web et extraire le bilan | low | done |
| 44 | `ytuqmz43znhu96b115mti2v7` | Préparation release : packaging, fiches magasins/itch.io, confidentialité (après validation) | low | done |
| 45 | `iki03lk8qjlfg7f1gonppt6q` | Backlog V3 : extensions hors-ligne gratuites (contenus additionnels, Battle locale, défis locaux) | low | done |
| 46 | `gznbnh9i1fo2w5rfeypsn2n8` | Comportement hors-piste et récupération : ralentissement, chrono, replacement, vitesse réduite, mauvais sens | high | done |
| 47 | `yknx4rnu462pi4xxh6e5k1l0` | Garantir l'absence totale d'options payantes (aucun achat intégré, pub, abonnement ni monnaie premium) | high | done |

Les descriptions détaillées et les commentaires de preuves (livrables, commandes,
commit) sont dans Kaneo ; Kaneo reste la source de vérité pour le statut des
tâches. Détail des jalons : `docs/wiki/Feuille-de-route-Desktop-Mobile.md`.

## 4. Outils et chaîne d'assets (Sculta)

- CLI : `~/.local/bin/sculta` (0.4.7 natif) + MCP `sculta` connecté
  (`eval`, `inspect`, `tx`, `export`). Skill : `.agents/skills/sculta/SKILL.md`.
- Convention de modélisation : **Z-up, mètres**, avant du buggy **+Y**.
  Toujours exporter en mode strict et multi-pièces :

```bash
sculta eval --strict --scene \
  --out assets/models/glb/<nom>.glb \
  --render assets/models/previews/<nom>.png --view iso --size 640 \
  assets/models/sculta/<nom>.sculta
```

- `--scene` est obligatoire pour exporter tous les nœuds nommés (les helpers
  préfixés `_` restent locaux). Vérifier `WT=ok`, `NM=0`. Les avertissements
  `PART_INTERSECTION` entre pièces d'un même modèle de jeu sont acceptés ;
  ne jamais livrer un mesh non watertight.
- Orients : rampe monte vers **+X** ; arche « START » passage le long de
  **Y** ; pièce verticale face ±Y (tourner autour de Z en jeu) ; palmier et
  baril base à z=0.
- `text3d` : caractères limités à `A-Z 0-9 espace - . _ :` (pas de `?`).
- Messages d'erreur / pièges rencontrés : `mat` ne s'utilise pas comme une
  fonction-op dans un `def` (écrire `def f(mesh, n) = mesh | mat(n, ...)` ou
  appeler `mat(...)` directement) ; `Text3d` centré en X/Y et extrudé de z=0
  vers +Z.

## 5. Images de référence

- Fichiers dans `references/` : `keyart.png`, `buggy-concept.png`,
  `gameplay-chasecam.png`, `powerups-sheet.png`.
- Générées via `treg` (Replicate `flux-schnell`, 0,003 $/image) : le MCP
  `freellmapi` ne produit **que du texte** et le générateur natif OpenCode
  n'avait pas de solde. Toute nouvelle image payante doit être annoncée (prix)
  avant l'appel. Les rendus PNG Sculta sont gratuits et servent de référence
  modèle.
- Ne jamais committer de secret, clé API, token ou `.env`.

## 6. Décisions et règles produit

- **Cible finale (20/12/2026)** : desktop (Windows/Linux/macOS) + mobile
  (Android/iOS), Godot 4.x + GDScript, **sans web comme produit, sans mode en
  ligne ni en réseau** (solo + écran partagé local uniquement), **sans aucune
  option payante** (ni IAP, ni pub, ni abonnement, ni monnaie premium), sans
  collecte de données. Source de vérité : wiki `docs/wiki/`, GDD pour le
  contenu du prototype.
- **Inspiration** : mécaniques génériques de Beach Buggy Racing et Mario Kart
  uniquement ; aucun nom, personnage, circuit, item ou asset copié (tâche n°42).
  Wikis de référence : `docs/wiki/` (dont `Comportement-Hors-Piste.md` pour la
  spec chiffrée hors-piste/récupération, tâche n°46).
- **Aucune option payante** : pas d'IAP, pas de monnaie premium, pas de pub,
  pas d'abonnement, pas de pass, pas de DLC payant, pas de loot box ; tout se
  débloque en jouant (tâche n°47). Ne jamais réintroduire de SDK de
  monétisation/publicité.
- **Prototype web (référence)** : `docs/gdd.md` décrit le vertical slice
  PixiJS (1 circuit, 1 buggy, 4 IA, 3 power-ups, 2 slots, menus + HUD +
  résultats, audio, sauvegarde locale). Contrôles : clavier (flèches + ZQSD),
  gamepad, tactile ; drift et power-ups avant/arrière.
- **Cibles de perf** : 60 fps desktop, 30+ fps mobile (Godot) ; le prototype
  web utilisait WebGL2/WebGPU avec repli.
- `@pixi/3d` (prototype) : importer avant `app.init()`. Décision Godot :
  `docs/adr-godot.md` (tâche n°24).

## 7. Git / GitHub

- Dépôt public : `STIFLEUR390/dune-rush`, branche `main`.
- Commits atomiques, messages clairs en français, pas de secrets ni de gros
  binaires inutiles. NE PAS lancer de déploiement sans accord explicite.
