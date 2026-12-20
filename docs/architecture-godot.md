# Architecture Godot 4.8 — Dune Rush

## Vue d'ensemble

Projet Godot autonome dans [`godot/`](../godot/), GDScript typé, renderer `gl_compatibility`, scène principale `res://scenes/Main.tscn`.

```
godot/
  project.godot              # config 4.8, 1280×720 canvas_items, GL Compatibility
  export_presets.cfg         # Linux, Windows Desktop, Android, iOS, macOS (aucun preset Web)
  scenes/Main.tscn           # nœud racine + script Main.gd
  src/
    Main.gd                  # machine d'écrans, boucle, entrées, audio, sauvegarde, QA hooks
    AudioManager.gd          # GameAudio : bus Music/SFX, musique et SFX procéduraux
    core/
      Content.gd             # 8 items, 4 pilotes, 5 circuits, coupe, carrière, classes
      Tuning.gd              # constantes de game feel et helpers spline
      TrackData.gd           # spline Catmull-Rom, projection, checkpoints, points sûrs, décor
      Kart.gd                # état kart, effets temporisés, variables visuelles
      KartPhysics.gd         # physique arcade, drift 3 paliers, hors-piste/récupération
      KartAI.gd              # trajectoire, drift, items, rubber-banding borné
      RaceState.gd           # course, items, projectiles, dangers, fantôme, modes, 2P
      Progression.gd         # carrière, coupe, étoiles, déblocages
      SaveGame.gd            # sauvegarde JSON locale user:// (v2), validation/records/fantômes
    ui/GameUI.gd             # écrans Control, HUD, tactile, safe areas
    render/WorldView.gd      # monde 3D, ruban ArrayMesh, GLB Sculta, caméra, split-screen
  tests/
    test_runner.gd           # suite logique headless (1201 assertions)
    test_scene.gd            # test d'intégration Main/UI/World/audio (42 assertions)
  assets/models/             # 8 GLB importés (buggy, palm_low, barrel, ramp, boost_pad, item_box, checkpoint_arch, coin_low)
```

## Flux d'écrans

`title` → `select` (circuit, classe cc, difficulté, pilote, livrée) → modes :
- **Course rapide** (`race`, 3 tours, 6 karts, 4 IA)
- **Coupe Lagon** (`cup`, 4 circuits, points 10/7/5/3/2/1, trophée `coupe-lagon:<classe>:<difficulté>`)
- **Contre-la-montre** (`time_trial`, 1 kart, 2 tours, fantôme local enregistré/rejoué)
- **Drift Attack** (`drift_attack`, score de drift, étoiles en carrière)
- **Écran partagé 2 joueurs** (`split`, 2 SubViewports, J1 ZQSD + gamepad 0, J2 flèches + gamepad 1)

Autres écrans : `career` (10 épreuves, 30 étoiles, déblocages), `options` (volumes, mute, auto-accélération, réduction des effets, aide trajectoire, préréglage contrôles, reset sauvegarde), `credits`, `paused`, `results`.

## Physique et règles

- **Drift** : 3 paliers (0,6 s / 1,2 s / 1,8 s), mini-turbo à la relâche ; palier limité à 1 hors-piste ; annulé si spin/stun.
- **Turbo start** : fenêtre 0,25 s avant le GO, sinon calage 0,5 s.
- **Rampe** : saut balistique vertical (`y`), atterrissage + shake, pas de collision aérienne avec les murs.
- **Hors-piste (tâche n°46, spec `docs/wiki/Comportement-Hors-Piste.md`)** :
  - corridor `|latéral| ≤ 5,5 m` = route ; hors-piste proche `≤ 9 m` (21 m en raccourci) : vitesse × 0,72, accel × 0,85, drift palier 1, aucun replacement ;
  - hors corridor : chrono continu 1,5 s, annulé au retour, puis replacement ;
  - kart bloqué : vitesse < 1,5 m/s avec accélération > 0,5 pendant 2,0 s → replacement ;
  - mauvais sens : cap > 110° de la tangente pendant 1,0 s → alerte, replacement à 4,0 s ;
  - point sûr : spline `s_safe ≤ s_courant`, jamais en avant, ≥ 25 m avant une rampe, pas sur boost pad/obstacle, sinon dernier checkpoint ;
  - respawn : vitesse 30 % vmax, boost/drift annulés, transition 0,35 s, invulnérabilité 1,5 s, aucune perte de pièces ;
  - IA : mêmes règles/chronos, reset bloqué après 1,5 s.

## Items et pilotes

- 8 items (2 slots, usage avant/arrière) : Turbo, Boule de plage, Huile, Coco-roquette, Bouclier bulle, Éclair de plage, Mine pastèque, Aimant à coquillages. Tirage pondéré par position (pas de pur hasard), projectiles/pièges/zone, bouclier bloque le prochain effet négatif.
- 4 pilotes à spéciale chargée en course : Koa (Vague de surf), Mako (Turbo requin, 3★), Nui (Bouclier corail + aimant, 6★), Tala (Tempête de sable, 9★). Déblocages uniquement par étoiles de carrière.

## Contenu

- 5 circuits : Plage des Surfers, Jungle Perdue, Dunes Dorées, Fjord de Glace, Base du Lagon ; chacun avec thème visuel, rampe, boost pads, archs, palmiers/barils, boîtes, pièces, points sûrs.
- Classes de vitesse : 50 / 100 / 150 / 200 cc (×0,82 / ×0,92 / ×1,00 / ×1,12).
- Difficultés : facile / normal / difficile (IA ×0,86 / ×0,94 / ×1,02, rubber-banding borné sauf difficile).
- Carrière : 10 épreuves (courses, Drift Attack, contre-la-montre), 3 étoiles chacune, seuils testés.

## Rendu, UI, audio

- **WorldView** : ciel/couleur de thème, plan sol + océan, ruban de piste `ArrayMesh` (route + bordures), ligne de départ, GLB Sculta instanciés depuis cache, pools de projectiles/dangers, particules `CPUParticles3D` (boost, poussière), bouclier translucide, fantôme transparent, caméra poursuite lerp + FOV boost + shake annulé si `reduce_motion`. Écran partagé : 2 `SubViewport` dans `HBoxContainer`.
- **GameUI** : 100 % `Control` programmatique, thème `StyleBoxFlat`, HUD (position, tour, chronos, pièces, 2 items, jauges spéciale/drift, alertes hors-piste/récupération/mauvais sens, bannière), panneaux tactiles, safe areas (`DisplayServer.get_display_safe_area()`), pause via Échap/Start/bouton.
- **GameAudio** : 2 bus (`Music`, `SFX`), musiques titre/course bouclées générées en `AudioStreamWAV` 16 bits 22 050 Hz, moteur au pitch lié à la vitesse, ~28 SFX procéduraux ; volumes/mute appliqués aux bus. Aucun asset audio externe.

## Entrées et conformité mobile

- Clavier : préréglage Flèches (↑↓←→, Espace drift, E/C items, Q spéciale) ou ZQSD/Maj ; gamepad standard (stick, RT/LT, A/B, LB/RB, X/Y, Start) ; tactile (gauche/droite/gaz/frein/drift/item/item arrière/spéciale).
- Options : auto-accélération, réduction des secousses/particules, aide à la trajectoire, volume musique/SFX, mute.
- Mobile : orientation paysage, safe areas, vibration haptique courte sur impact/fin (si disponible), permission Internet désactivée, pause automatique sur perte de focus / `APPLICATION_PAUSED` / bouton retour.

## Sauvegarde

JSON local `user://dunerush_save.json` (API `user://`), version 2 : pièces, records et meilleur tour par circuit, fantômes locaux, réglages, déblocages (pilotes, livrée Corail à 30 pièces), carrière (étoiles), trophées de coupe. Lecture tolérante : fichier absent/corrompu/JSON invalide → valeurs par défaut ; champs invalides bornés/ignorés. Aucune donnée n'est envoyée sur le réseau.
