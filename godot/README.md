# Dune Rush — projet Godot 4.8

Jeu de course kart arcade original pour **bureau (Windows/Linux/macOS) et mobile (Android/iOS)**, 100 % hors-ligne (solo + écran partagé local 2 joueurs), **sans aucune option payante** (aucun IAP, pub, abonnement, monnaie premium ni DLC payant).

## Lancer

Prérequis : Godot **4.8-stable** (`godot --version`) et, pour exporter, les templates 4.8 dans `~/.local/share/godot/export_templates/4.8.stable/`.

```bash
godot --headless --path godot --import                      # importe les GLB et scripts
godot --path godot                                          # lance le jeu (fenêtre)
godot --headless --path godot --script res://tests/test_runner.gd   # 1201 assertions logiques
godot --headless --path godot --script res://tests/test_scene.gd    # 42 assertions d'intégration
godot --headless --path godot --export-release "Linux" godot/build/linux/dune-rush.x86_64
godot --headless --path godot --export-release "Windows Desktop" godot/build/windows/dune-rush.exe
```

## Contrôles

| Action | Clavier (Flèches) | Clavier (ZQSD) | Gamepad | Tactile |
|---|---|---|---|---|
| Accélérer / freiner | ↑ / ↓ | Z / S | RT ou A / LT ou B | GAZ / FREIN |
| Tourner | ← / → | Q / D | stick gauche | `<` / `>` |
| Drift | Espace | Espace | LB / RB | DRIFT |
| Item avant / arrière | E / C | E / C | X / croix bas | ITEM / ITEM< |
| Spéciale | Q | F | Y | SPECIAL |
| Pause | Échap | Échap | Start | bouton Pause |

Écran partagé 2 joueurs : J1 = ZQSD + Espace/E/C/Q (ou gamepad 0), J2 = Flèches + Entrée/`/`/`.`/`,` (ou gamepad 1).

## Structure

- `scenes/Main.tscn` + `src/Main.gd` : machine d'écrans, boucle, entrées, audio, sauvegarde, QA.
- `src/core/` : `Content`, `Tuning`, `TrackData`, `Kart`, `KartPhysics`, `KartAI`, `RaceState`, `Progression`, `SaveGame`.
- `src/ui/GameUI.gd` : écrans/HUD Control, tactile, safe areas.
- `src/render/WorldView.gd` : monde 3D, piste ArrayMesh, GLB Sculta, caméra, écran partagé.
- `src/AudioManager.gd` : audio procédural (bus Music/SFX, musiques, moteur, SFX).
- `tests/` : suites headless.
- `assets/models/*.glb` : modèles Sculta importés.
- `export_presets.cfg` : Linux, Windows Desktop, macOS, Android, iOS (aucun preset Web).

## Contenu

- 5 circuits : Plage des Surfers, Jungle Perdue, Dunes Dorées, Fjord de Glace, Base du Lagon.
- 8 items (2 slots, avant/arrière), 4 pilotes à spéciale (Koa, Mako, Nui, Tala).
- Modes : Course rapide, Coupe Lagon (Grand Prix), Contre-la-montre + fantôme local, Drift Attack, écran partagé 2 joueurs, Carrière (10 épreuves, 30 étoiles).
- Classes 50/100/150/200 cc, difficultés facile/normal/difficile.
- Sauvegarde locale `user://dunerush_save.json` (aucune donnée envoyée sur le réseau).

## Contribuer

Guide complet (installation de Godot 4.8 et des templates d'export, lancement local, tests, exports, workflow de contribution et règles du projet) : [`../CONTRIBUTING.md`](../CONTRIBUTING.md).

## Documentation

- `../docs/adr-godot.md` — décision Godot desktop + mobile.
- `../docs/architecture-godot.md` — architecture, règles, hors-piste.
- `../docs/qa-godot.md` — tests et checklist QA.
- `../docs/builds-godot.md` — presets et CI.
- `../docs/legal/ip-review.md` — revue propriété intellectuelle.
- `../docs/legal/zero-paid-checklist.md` — checklist zéro option payante.
- `../docs/legal/privacy-godot.md` — confidentialité.
- `../docs/backlog-v3.md`, `../docs/release-godot.md`, `../docs/bilan-web-prototype.md`.

## Crédits

Dune Rush est un projet original : aucun asset, nom, personnage, circuit, item ou code de Beach Buggy Racing, Mario Kart ou d'un autre jeu n'est utilisé. Moteur Godot Engine 4.8 (MIT). Modèles 3D générés avec Sculta. Audio synthétisé par le jeu. Police par défaut de Godot (Open Sans, OFL 1.1). Logo/icône : SVG généré via FreeLLMAPI et exporté en PNG avec ImageMagick (`assets/branding/`).
