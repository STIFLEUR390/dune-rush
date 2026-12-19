# AGENTS.md — Dune Rush

Contexte pour les agents qui travaillent dans ce dépôt. Réponds en français.
Ce fichier complète `~/.config/opencode/AGENTS.md` (global).

## 1. Le projet

- **Dune Rush** : jeu de course kart arcade dans le navigateur, style *Beach
  Buggy Racing*, avec une IP originale (buggy « Riptide », circuit « Plage des
  Surfers », power-ups « coquillage d'or », etc.).
- **État au 2026-12-19** : **vertical slice jouable et déployé** (GitHub
  Pages). GDD, recherche, ADR, architecture, QA et backlog V2 sont dans `docs/`.
  Le jeu inclut course 3 tours, 4 IA, drift/mini-turbo, turbo start, 3
  power-ups, menus/HUD, audio synthétisé, sauvegarde locale, tactile mobile.
- **Stack réelle** : Vite + TypeScript strict + PixiJS `8.24` (rendu + DOM
  overlay pour HUD/menus) + `@pixi/3d` `0.2.0` (WebGPU → WebGL2), Vitest.
  Physique arcade custom (pas de WASM). Ombres désactivées, modèles allégés
  (`palm_low`, `coin_low`). Voir `docs/adr-rendu.md`.
- **Commandes** : `npm run dev`, `npm test` (25 tests), `npm run build`
  (`tsc --noEmit` + Vite), `npm run preview`, `npm run assets` (Sculta).
- **Remote** : `origin` = `https://github.com/STIFLEUR390/dune-rush` (public).
  Site : `https://stifleur390.github.io/dune-rush/` (workflow
  `.github/workflows/deploy.yml`, publication automatique sur `main`).

## 2. Arborescence

```
AGENTS.md
README.md
docs/gdd.md                  # Game Design Document + périmètre vertical slice
docs/recherche-et-assets.md  # recherche BBR, décisions, commandes, coûts
docs/adr-rendu.md            # décision rendu/physique (PixiJS + @pixi/3d)
docs/architecture.md         # modules, formules, boucle, rendu
docs/qa.md                   # preuves de tests et parcours agent-browser
docs/backlog-v2.md           # suite priorisée hors-scope MVP
index.html / src/            # jeu TypeScript (core/, game/, render/, ui.ts, main.ts)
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
- **Backlog actuel (23 tâches en `to-do`)** :

| # | Titre | Priorité |
|---|---|---|
| 1 | Cadrer le GDD et le périmètre du vertical slice | high |
| 2 | Spike technique : rendu 3D et physique | high |
| 3 | Scaffold du projet et pipeline d'assets Sculta | high |
| 4 | Boucle de jeu, machine d'états et ticker | high |
| 5 | Chargement des assets et robustesse WebGPU/WebGL2 | medium |
| 6 | Physique arcade du buggy et contrôles | high |
| 7 | Drift, mini-turbo et turbo start | high |
| 8 | Caméra poursuite et game feel caméra | medium |
| 9 | Circuit « Plage des Surfers » : données de piste | high |
| 10 | Décor, obstacles et collisions du circuit | high |
| 11 | Course : départ, tours, classement et résultats | high |
| 12 | IA des adversaires | high |
| 13 | Pièces, boîtes à bonus et power-ups | high |
| 14 | HUD et menus | high |
| 15 | Audio : musique, moteur et SFX | medium |
| 16 | Sauvegarde locale et progression | medium |
| 17 | Particules, vibrations et polish visuel | medium |
| 18 | Responsive, mobile et accessibilité | medium |
| 19 | Optimisation des performances | medium |
| 20 | Tests et QA navigateur | medium |
| 21 | Build production et documentation | low |
| 22 | Déploiement (après validation utilisateur) | low |
| 23 | Backlog V2 : multijoueur et contenu étendu | low |

IDs complets et descriptions : dans Kaneo.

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

- Source de vérité du périmètre : `docs/gdd.md`. Hors-scope MVP explicite :
  multijoueur en ligne/écran partagé, carrière longue, boutique/améliorations,
  spéciales de personnages, circuits supplémentaires.
- Contrôles : clavier (flèches + ZQSD), gamepad et tactile ; drift et
  power-ups avant/arrière.
- 1 circuit, 1 buggy, 4 IA (5 karts), 3 power-ups (Turbo, Boule de plage,
  Huile), 2 slots d'items, pièces, menus + HUD + résultats, audio, sauvegarde
  locale.
- Cibles : 60 fps desktop, 30+ fps mobile ; fallback WebGL2 si WebGPU absent.
- `@pixi/3d` : importer `@pixi/3d` **avant** `app.init()`. Décision finale de
  rendu/physique dans `docs/adr-rendu.md` (tâche n°2).

## 7. Git / GitHub

- Dépôt public : `STIFLEUR390/dune-rush`, branche `main`.
- Commits atomiques, messages clairs en français, pas de secrets ni de gros
  binaires inutiles. NE PAS lancer de déploiement sans accord explicite.
