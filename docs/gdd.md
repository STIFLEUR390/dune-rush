# Dune Rush — Game Design Document (GDD)

> Version 1.0 — 2026-12-19 — document de cadrage du **vertical slice** (tâche Kaneo n°1).
> Toute modification du périmètre doit être reportée ici avant d'être codée.
>
> **Mise à jour 2026-12-20** : ce GDD décrit le contenu du prototype web PixiJS
> (référence de game feel). La cible finale est désormais un jeu **bureau +
> mobile sous Godot 4**, **sans web comme produit, sans mode en ligne ou en
> réseau** (solo + écran partagé local uniquement) et **sans aucune option
> payante** (ni IAP, ni publicité, ni abonnement, ni monnaie premium, ni DLC
> payant ; tout se débloque en jouant). Voir le wiki `docs/wiki/` (dont
> `Comportement-Hors-Piste.md` pour le comportement hors-piste/récupération) et
> les tâches Kaneo n°24 à n°47.

## 1. Fiche résumé

| Élément | Valeur |
|---|---|
| Titre de travail | **Dune Rush** |
| Genre | Course kart arcade tout-terrain avec power-ups |
| Inspiration | *Beach Buggy Racing* (Vector Unit) — **IP 100 % originale** |
| Plateforme | Navigateur (desktop + mobile), WebGPU avec repli WebGL2 |
| Mode MVP | Solo, 1 joueur + 4 IA (5 karts), 3 tours |
| Durée d'une course | 2 à 3 minutes |
| Contenu MVP | 1 circuit « Plage des Surfers », 1 buggy, 3 power-ups, 1 personnage (joueur) |
| Rendu | PixiJS v8.24 + `@pixi/3d` 0.2 (à valider par spike) — HUD en PixiJS 2D |
| Langue | FR (textes de jeu simples, aucune localisation externe au MVP) |

### Pitch

Un buggy de plage survit à un safari de course endiablé autour d'une lagune
tropicale : dérapages au sable, tremplins en bois, pièces « coquillage d'or »
et power-ups loufoques pour semer quatre rivaux et passer le premier sous
l'arche « START ».

### Piliers

1. **Fun immédiat** : on comprend les contrôles en 10 secondes, la première
   course est lancée en moins de 30 secondes.
2. **Course lisible et généreuse** : drift récompensé, tremplins, boosts au sol,
   largeur de piste confortable.
3. **Chaos contrôlé** : power-ups simples (3 au MVP) mais qui renversent une
   course ; l'IA les utilise aussi.
4. **Léger** : aucune dépendance lourde, chargement rapide, 60 fps desktop.

## 2. Boucle de jeu

- **Micro (5–15 s)** : viser la corde, déclencher le drift, relâcher pour un
  mini-turbo, prendre un boost pad, ramasser pièces/boîtes.
- **Course (2–3 min)** : 3 tours, 5 karts, checkpoints, classement en direct,
  arrivée et écran de résultats.
- **Méta (MVP)** : sauvegarde locale des meilleurs temps et du total de pièces ;
  déverrouillage d'une couleur de buggy alternative. Pas de carrière au MVP.

Flux d'écrans : `Titre → Sélection (couleur, difficulté) → Chargement →
Décompte → Course → Résultats → (Rejouer / Menu)` + `Pause` en course.

## 3. Contrôles

| Action | Clavier | Gamepad | Tactile |
|---|---|---|---|
| Accélérer | ↑ / Z / W | RT / A | bouton droit « Gaz » |
| Freiner / reculer | ↓ / S | LT / B | bouton gauche « Frein » |
| Tourner | ← → / Q D / A D | stick gauche | volant virtuel (drag horizontal) |
| Drift (power slide) | Espace / Maj | LB / RB | bouton « Drift » |
| Utiliser l'item | E / X | X / □ | bouton « Item » |
| Utiliser l'item vers l'arrière | E + ↓ (ou combo) / C | D-pad bas + X | appui long « Item » |

- **Auto-accélération** optionnelle (activée par défaut sur tactile).
- Les contrôles sont remappables plus tard ; au MVP : schéma fixe + option
  auto-accélération et sensibilité.
- Un appui sur **Échap / Start** met en pause.

## 4. Conduite et physique

### Modèle arcade

- Le kart est une capsule/boîte orientée ; la vitesse est un scalaire le long
  du cap, avec une composante latérale de glisse contrôlée.
- Paramètres centralisés dans un seul fichier de tuning (`tuning.ts`) :
  - vitesse max route ≈ 26 m/s, accélération ≈ 14 m/s², freinage ≈ 22 m/s² ;
  - braquage : angle maximal dépendant de la vitesse (pas de tête-à-queue à
    l'arrêt) ;
  - adhérence latérale : normale = forte, drift = faible (glisse), sable = moyenne.
- Les valeurs ci-dessus sont des points de départ, à accorder en playtest
  (tâche n°6).

### Surfaces

| Surface | Effet |
|---|---|
| Route / bois | Référence (adhérence et vitesse normales) |
| Sable hors-piste | Vitesse max −25 %, poussière, pas de drift chargé au-delà du palier 1 |
| Boost pad | Impulsion : +35 % de vitesse pendant 1,2 s, FOV élargi |
| Rampe / tremplin | Projection verticale arcade (saut), atterrissage sans dégâts |

### Drift et mini-turbo

- Maintien de **Drift** + direction pendant ≥ 0,25 s → glisse contrôlée et
  charge qui monte :
  - **Palier 1** (0,6 s) : mini-turbo 0,5 s ;
  - **Palier 2** (1,4 s) : mini-turbo 1,0 s + particules renforcées.
- Relâcher le drift (ou toucher un mur) vide la charge ; un mur annule le boost.
- Feedback : inclinaison du kart, étincelles/flammes de couleur, léger élargissement
  du FOV, son dédié. Le drift doit être **plus rapide** que tourner normalement
  dans une épingle (gain mesurable ≥ 8 % sur un tour parfait).

### Turbo start

- Pendant le décompte 3-2-1, la barre de régime pulse.
- Appuyer sur « Accélérer » dans les **250 ms avant le GO** déclenche un
  **Turbo start** (boost 1,0 s au départ). Trop tôt (< −250 ms) : calage
  0,5 s sans accélération. Trop tard : départ normal.

### Turbulence (aspiration)

- Optionnel, non requis pour le MVP ; à réévaluer après le spike.

## 5. Power-ups (MVP : 3 items, 2 slots)

- Les **boîtes étoile** (modèle `item_box.glb`) flottent sur la piste, respawn
  après 4 s, donnent un item aléatoire pondéré par la position du joueur
  (dernier → items offensifs/boost plus probables).
- **2 slots** conservés (HUD) ; l'item actif s'utilise avec « Item ».
- Les items peuvent être utilisés **vers l'avant** (projectile) ou **vers
  l'arrière** (même bouton + frein) : le projectile part derrière le kart.
- L'IA peut ramasser et utiliser les items (règles simplifiées, tâche n°12).

| Item | Type | Effet | Contre |
|---|---|---|---|
| **Turbo** | Défensif / mobilité | +35 % de vitesse pendant 1,5 s, invulnérable aux huiles au sol pendant la durée | — |
| **Boule de plage** | Offensif | Projectile lancé devant (ou derrière) qui rebondit 3 fois sur les bords et fait tourner/ralentit le premier kart touché 1,2 s | Esquive, saut de rampe |
| **Huile maléfique** | Piège | Pose une flaque derrière soi (ou devant) : le premier kart qui passe perd le contrôle 1,0 s et dérape | Turbo (immunité), évitement |

Règles transverses :

- Un projectile ou une flaque ne touche pas son lanceur pendant 0,5 s.
- Un kart touché devient éjectable 1,5 s (pas de stun-lock infini).
- Les impacts déclenchent un shake caméra léger + SFX ; les flaques disparaissent
  après 12 s ou après avoir touché un kart.

## 6. Circuit « Plage des Surfers »

- **Thème** : plage tropicale, lagune turquoise, palmiers, tiki, pontons et
  tribunes en bois ; palette corail/teal/crème (voir `references/keyart.png`).
- **Longueur** : ~900 m, **3 tours**, largeur 9–12 m (cordes larges pour 5 karts
  et les dérapages).
- **Tracé** : ligne droite de départ (arche « START »), grande courbe à droite
  le long de la lagune, chicane de tiki, tremplin en bois avec saut au-dessus
  d'une flaque d'eau, épingle sableuse (drift obligatoire), dernier virage vers
  l'arche.
- **Éléments** :
  - 4 checkpoints (dont le départ/arrivée), ordre obligatoire pour valider un tour ;
  - 3 boost pads (modèle `boost_pad.glb`) ;
  - 1 tremplin (modèle `ramp.glb`, montée +X dans le repère local, à orienter) ;
  - 2 rangées de 6 pièces (`coin.glb`) + 1 arc de pièces au-dessus du saut ;
  - 6 boîtes étoile (`item_box.glb`) réparties par groupes de 2 ;
  - 1 raccourci risqué : passage entre les barils (`barrel.glb`) sur le sable,
    plus court mais plus lent à réaccélérer ;
  - décor : palmiers (`palm_tree.glb`), barils, rochers simples, drapeaux.
- **Grille de départ** : 5 karts en 2-1-2 derrière l'arche, joueur en dernière
  ligne au MVP (l'IA de tête reste battable).
- **Collisions** : murs invisibles le long du circuit (sauf ouvertures de
  raccourci), props solides, eau = mur visuel (pas de noyade).

## 7. Adversaires (IA)

- **4 IA** + le joueur. Niveaux : **Facile / Normal / Difficile** (multiplicateurs
  de vitesse cible et de précision de trajectoire).
- Suivi de spline avec anticipation (lookahead 6–15 m), vitesse cible réduite
  dans les virages, évitement simple des karts/props, usage d'items basique.
- **Rubber-banding léger** borné : l'IA derrière le joueur gagne jusqu'à +6 %
  de vitesse, celle devant jusqu'à −4 %, désactivé en Difficulté.
- Aucune IA ne doit rester bloquée > 2 s (reset sur le waypoint le plus proche).
- Critère : les 4 IA terminent toujours la course ; en Normal, une conduite
  propre (drift + items) gagne ; en Difficile, il faut utiliser boost et
  raccourci.

## 8. Règles de course et classement

- Départ : décompte 3-2-1-GO (3 s), turbo start possible sur la dernière fenêtre.
- Classement en direct : tours bouclés, puis checkpoint atteint, puis distance
  restante. Arrivée : dès que le kart franchit l'arche après 3 tours valides.
- Chronos : temps total, meilleur tour ; les karts finissent leur course ou
  sont classés à l'arrivée du joueur (IA fantômes non nécessaires au MVP).
- **Résultats** : position finale, temps total, meilleur tour, pièces
  ramassées, boutons Rejouer / Menu, nouveau record mis en évidence.
- Pas d'élimination, pas de vies, pas de pénalité de raccourci hors checkpoints
  (un tour non validé ne compte pas).

## 9. HUD et menus

### HUD course (calque 2D PixiJS au-dessus de la vue 3D)

- Haut gauche : position (`2/5`), tour (`1/3`), chrono du tour et total.
- Haut centre : bannière d'annonce (« DERNIER TOUR », « TURBO START ! »).
- Haut droite : 2 slots d'items (icônes + touche), compteur de pièces.
- Bas gauche : jauge de drift (charge en cours) ou jauge de boost active.
- Bas droite : mini-carte simplifiée (tracé + points des karts) ou flèche vers
  le prochain checkpoint (repli mobile).
- Voyant « hors-piste » discret quand on est dans le sable.

### Écrans

- **Titre** : logo texte « DUNE RUSH », bouton Jouer, options (audio,
  accessibilité), crédits.
- **Sélection** : aperçu du buggy (couleur teal ou corail), difficulté
  (Facile/Normal/Difficile), bouton Lancer.
- **Pause** : Reprendre, Recommencer, Options, Quitter vers le titre.
- **Résultats** : voir §8.
- Style : formes épaisses, coins arrondis, palette corail/teal/crème, typo
  lisible avec contour. Sobre : pas de surcharge d'effets.

## 10. Audio (MVP)

- 1 musique de menu + 1 musique de course en boucle (libre de droits ou
  générée/personnelle, créditée dans le README).
- Moteur : boucle dont la hauteur et le volume suivent la vitesse (pas de
  samples lourds).
- SFX : décompte/GO, turbo start, collecte pièce, boîte item, tir, explosion,
  impact huile, drift (palier 1/2), boost, tour validé, arrivée, clic menu.
- Volumes séparés musique/SFX + mute, persistés ; démarrage audio seulement
  après première interaction (politique navigateurs).

## 11. Sauvegarde locale

- `localStorage` sous une clé versionnée (`dunerush.save.v1`) :
  - `coins` (total), `bestTimes[trackId]` (total + meilleur tour),
  - `unlocks` (livrée corail, …), `settings` (volumes, mute, difficulté,
    auto-accélération, réduction des effets).
- Schéma validé à la lecture ; valeurs par défaut si absent/corrompu ; bouton
  « Réinitialiser » dans Options.

## 12. Caméra, feedback et performance

- Caméra poursuite 3e personne : distance ~6 m, hauteur ~2,6 m, lissage
  exponentiel, légère avance dans les virages, FOV +8° au boost, shake borné
  sur impact/atterrissage.
- Feedback : poussière derrière les roues arrière (sable), traînée de boost,
  étincelles de drift, flash pièce, transitions fondu 200 ms.
- Accessibilité : réduction des secousses/particules, volumes, auto-accélération.
- Objectifs de perf : **60 fps desktop** (1280×720 / 1920×1080), **≥ 30 fps
  mobile** en qualité réduite ; cap `devicePixelRatio` à 2 ; canvas responsive.

## 13. Périmètre du vertical slice

### Inclus (à livrer)

- [ ] Démarrage → sélection → course de 3 tours sur « Plage des Surfers » →
      résultats → rejouer/menu.
- [ ] 1 buggy joueur (2 couleurs) + 4 IA (3 difficultés).
- [ ] Conduite arcade : accélération, frein, direction, drift à 2 paliers,
      mini-turbo, turbo start, surfaces (sable, boost, rampe).
- [ ] 3 power-ups (Turbo, Boule de plage, Huile), 2 slots, tir avant/arrière,
      boîtes étoile et pièces.
- [ ] Circuit complet avec checkpoints, tours, classement, chronos, décor
      Sculta, raccourci risqué.
- [ ] HUD et menus listés au §9, pause, résultats.
- [ ] Audio (musique + SFX), sauvegarde locale, options de base.
- [ ] Clavier + gamepad + tactile ; responsive desktop/mobile.
- [ ] Tests unitaires de la logique critique + smoke test navigateur.
- [ ] Build production reproductible + README.

### Hors-scope MVP (explicitement exclu)

- Multijoueur en ligne ou écran partagé (→ V2).
- Carrière/coupe avec carte du monde, étoiles, boutique, améliorations de
  véhicules, déblocages multiples.
- Spéciales de personnages/jauge spéciale.
- Circuits supplémentaires (jungle, désert, glace…) et power-ups au-delà des 3.
- Éditeur de circuit, replay/ghosts, classements en ligne, comptes utilisateurs.
- Support manettes exotiques, VR, 3D libre (caméra orbitale).

## 14. Critères de réussite du vertical slice (Definition of Done)

1. Un joueur externe termine une course complète sans accroc (clavier) et
   comprend drift + items sans explication écrite.
2. 60 fps desktop stables en course à 5 karts (mesure en jeu) ; ≥ 30 fps sur
   mobile récent.
3. Aucune erreur console au parcours complet ; sauvegarde/rechargement des
   options et records fonctionne.
4. 4 IA finissent la course ; en Normal le joueur peut gagner en 2–3 essais.
5. Le drift parfait rapporte un gain mesurable (≥ 5 % sur un tour) et le
   turbo start est détectable à l'oreille/à l'écran.
6. Tous les tests unitaires passent ; scénario smoke `agent-browser` vert.
7. Le périmètre livré correspond exactement aux rubriques « Inclus » ci-dessus.

## 15. Risques et mitigations

| Risque | Impact | Mitigation |
|---|---|---|
| `@pixi/3d` 0.2.0 instable / perfs insuffisantes | Bloquant rendu | Spike n°2 timeboxé ; repli Three.js ou rendu 2D iso/pseudo-3D ; GLB déjà prêts |
| Physique mal réglée (drift incontrôlable) | Fun | Paramètres centralisés + playtest précoce + tests unitaires de calcul |
| Collisions 3D coûteuses | Perf | Collisions simplifiées par volumes/waypoints, pas de triangle-mesh pour le circuit |
| IA bloquée ou trop forte | Expérience | Reset waypoint, rubber-banding borné, 3 niveaux testés |
| Charge de contenu (décor, audio) | Retard | Modèles Sculta déjà générés ; audio minimal (2 musiques + SFX libres) |
| Images/audio droites | Légalité | Crédits et licences libres documentés ; aucune ressource Beach Buggy Racing |

## 16. Décisions ouvertes (à trancher par le spike n°2)

1. Moteur de rendu : `@pixi/3d` 0.2 vs Three.js vs 2D — à documenter dans
   `docs/adr-rendu.md`.
2. Physique : custom arcade déterministe (recommandé) vs Rapier3D.
3. Format exact des données circuit (spline + sections) — tâche n°9.
4. Repères visuels : valider l'échelle buggy (≈ 2,8 m de long) et la largeur
   de piste avec les modèles Sculta.

## 17. Annexes

- Références visuelles : `references/keyart.png`, `buggy-concept.png`,
  `gameplay-chasecam.png`, `powerups-sheet.png`.
- Modèles : `assets/models/glb/*.glb` (voir `README.md` / `AGENTS.md`).
- Recherche Beach Buggy Racing : `docs/recherche-et-assets.md`.
- Backlog : Kaneo, projet **Dune Rush** (23 tâches).
