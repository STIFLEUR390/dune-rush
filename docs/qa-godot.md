# QA Godot — Dune Rush (tâches n°40 et vérifications associées)

Date : 20/12/2026. Environnement : Linux headless, Godot 4.8-stable (`4.8.stable.official.6b1d9928d`), sans écran ni GPU (rendu logique headless ; les visuels 3D ne sont pas capturés ici).

## 1. Suites automatisées

| Suite | Commande | Résultat |
|---|---|---|
| Logique (contenu/IP/zéro payant, 5 circuits, physique + hors-piste, sauvegarde, course/IA, items, spéciales, modes/coupe/carrière) | `godot --headless --path godot --script res://tests/test_runner.gd` | **1201 passed, 0 failed** (~1 s) |
| Intégration scène principale (Main + UI + WorldView + audio + sauvegarde) | `godot --headless --path godot --script res://tests/test_scene.gd` | **42 passed, 0 failed** |
| Démarrage de la scène | `godot --headless --path godot --quit-after 8` | code 0 |
| Binaire exporté Linux | `./godot/build/linux/dune-rush.x86_64 --headless --quit-after 10` | code 0 |

Les tests `test_runner.gd` couvrent notamment :

- **Contenu / IP / zéro payant** : 8 items, 4 pilotes, 5 circuits, coupe 4 circuits, 10 épreuves de carrière, absence de clés payantes, analyse de `src/` sans SDK monétisation/réseau.
- **Circuits** : longueur 500–1400 m, > 300 échantillons, 3 boost pads, 6 boîtes, ≥ 30 pièces, 4 arches, > 20 points sûrs ; inverse `worldAt`/`project` < 0,5 m ; `choose_safe_point` jamais en avant, ≥ 25 m avant rampe ; zone raccourci plus large ; miroir.
- **Physique + hors-piste** : accélération route vs hors-piste, vitesse × 0,72, drift palier 1, chrono hors corridor 1,5 s annulé au retour, replacement à 30 % vmax, invulnérabilité 1,5 s, jamais de gain de `s`, mauvais sens alerte 1 s / reset 4 s, kart bloqué 2 s, IA bloquée 1,5 s, aucune perte de pièces.
- **Sauvegarde** : défauts, fichier corrompu/JSON invalide, aller-retour, records/meilleur tour, pièces, livrée Corail à 30 pièces, fantômes locaux, réglages bornés.
- **Course** : décompte, turbo start/calage, validation des tours par checkpoints, classement, résultats, 4 IA terminent 3 tours, rubber-banding borné.
- **Items** : 8 items, avant/arrière, projectiles, dangers, bouclier, éclair, mine, aimant attire et collecte une pièce, tirage pondéré par position.
- **Spéciales** : 4 pilotes (vague, turbo requin, bouclier corail + aimant, tempête de sable).
- **Modes** : contre-la-montre + fantôme, Drift Attack, écran partagé 2 joueurs (entrées séparées), coupe (points, trophée), classes de vitesse, miroir, carrière (étoiles, déblocages).

`test_scene.gd` vérifie le parcours complet : titre → options (auto-accélération, contrôles, volumes, retour) → crédits → sélection (cycles) → course rapide (décompte, avance auto, pause/reprise, options depuis pause, résultats, record) → contre-la-montre (fantôme enregistré et sauvegardé) → Drift Attack → écran partagé 2 joueurs → Coupe 4 courses (trophée) → carrière (3 étoiles, Mako débloqué, retour carrière) → retour titre + monde attractif.

## 2. Checklist QA manuelle (desktop/mobile réels)

Non exécutable dans cet environnement headless (pas de Xvfb/GPU, pas de Java/adb/Android SDK, pas de macOS). À dérouler sur matériel avant publication :

- [ ] Lancer `godot --path godot` sur desktop Linux/Windows/macOS : titre, monde attractif, musique, clic/boutons lisibles.
- [ ] Course rapide 3 tours au clavier (Flèches et ZQSD) : drift 3 paliers, mini-turbo, turbo start, rampe, boost pads, collisions.
- [ ] Manette standard : stick, RT/LT, LB/RB, X/Y, Start ; combinaison clavier + manette.
- [ ] Items : chacun des 8, usage avant/arrière, bouclier, impacts ; HUD 2 slots.
- [ ] Hors-piste : message discret, chrono hors corridor, replacement au point sûr, mauvais sens, kart bloqué ; pas de téléportation en avant.
- [ ] Contre-la-montre : fantôme visible au 2ᵉ run ; Drift Attack : score affiché ; Coupe : 4 courses + classement ; Carrière : étoiles et déblocages.
- [ ] Écran partagé : 2 vues, contrôles J1/J2 indépendants.
- [ ] Options : volumes/mute, auto-accélération, réduction des effets, aide trajectoire, préréglage contrôles, reset sauvegarde.
- [ ] Mobile : tactile (gauche/droite/gaz/frein/drift/item/special), safe areas encoche, haptique, pause sur perte de focus/bouton retour, orientation paysage.
- [ ] Performances : 60 fps desktop, 30+ fps mobile (mesurer avec le moniteur Godot sur appareil cible).
- [ ] Sauvegarde `user://dunerush_save.json` : relance conserve records, pièces, étoiles, options, fantômes.

## 3. Limites connues de la vérification

- Les tests headless valident la logique et le graphe de scène, pas le rendu visuel ni le ressenti manette/tactile.
- Les builds Android/iOS ne sont pas produits localement (outils absents) ; le workflow `.github/workflows/godot.yml` les prépare (APK debug + job iOS conditionné à la signature).
- Exports locaux vérifiés : Linux et Windows uniquement.
