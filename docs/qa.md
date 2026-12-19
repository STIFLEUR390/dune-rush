# QA — Dune Rush (vérification du vertical slice)

Date : 2026-12-19. Machine : conteneur Linux, Chromium headless via
`agent-browser 0.45.1` (rendu logiciel SwiftShader → le jeu détecte le rendu
logiciel, coupe l'anti-aliasing et rend en résolution 0.5 ; sur GPU réel la
résolution est plafonnée à 2× DPR).

## 1. Automatique (Vitest)

```bash
npm run typecheck   # tsc --noEmit : aucune erreur
npm test            # 5 fichiers, 25 tests, tous verts
npm run build       # build Vite OK
```

Couverture fonctionnelle des tests :

- `tests/save.test.ts` : défauts, JSON corrompu/partiel, clamp des volumes,
  déblocage corail à 30 pièces, records, aller-retour stockage.
- `tests/track.test.ts` : longueur/échantillonnage, inverse
  `worldAt`/`project`, checkpoints, zones (raccourci, corridor), décor, rampe.
- `tests/physics.test.ts` : accélération route vs hors-piste, frein/marche
  arrière, drift 2 paliers + mini-turbo, plafond hors-piste, tremplin + atterrissage,
  boost pad, murs de corridor.
- `tests/items.test.ts` : boîte (respawn 4 s, max 2 slots), pièce, Turbo +
  immunité, Boule de plage (touche un adversaire), Huile (piège + immunité turbo),
  utilisation avant/arrière, cooldown.
- `tests/race.test.ts` : grille 5 karts, décompte 3-2-1-GO, turbo start/calage,
  tours validés uniquement avec checkpoints, tour invalide ignoré, arrivée +
  résultats, tirage d'items pondéré par position, **les 4 IA terminent 3 tours**
  sans blocage.

Dernière sortie :

```
Test Files  5 passed (5)
     Tests  25 passed (25)
```

## 2. Navigateur (agent-browser, Chromium headless)

Serveur : `npm run build && npm run preview` (http://localhost:4173), et
http://localhost:5173 en dev. Commandes principales et observations :

| Étape | Commande / action | Résultat observé |
|---|---|---|
| Chargement | `agent-browser open http://localhost:4173` | Titre « Dune Rush », canvas 3D rendu (WebGL2), `window.__duneRush.getState().renderer === "webgl"` |
| Console | `agent-browser console` | aucune erreur ; avertissements ombres disparus après désactivation des ombres |
| Options | clic `#btn-options-title`, `#btn-options-close` | modale visible, musique 0.6, fermeture OK |
| Crédits | clic `#btn-credits`, `#btn-credits-close` | modale visible, fermeture OK |
| Sélection | clic `#btn-play` | écran « Préparer la course », Corail `disabled` (0 pièce) |
| Lancment | clic `#btn-launch` | décompte 3-2-1 (bannière live), HUD visible, 5 karts sur la grille |
| Passage en course | after countdown | `phase: "racing"`, `time` avance, bannière GO |
| Conduite | `keydown ArrowUp` 3 s | joueur `speed: 26`, `lap: 1`, IA ~21-22 m/s et dist ~180 m, classement 5/5 |
| Drift + mini-turbo | `keydown Space`, tap `ArrowRight` puis `ArrowLeft`, maintien 1,35 s, `keyup Space` | `drifting: true` pendant la charge puis `drifting: false`, `boostTime: 0.93` (palier 2), vitesse > 20 |
| Pause / reprise | `press Escape` puis clic `#btn-restart` / reprise | `phase: "paused"`, overlay pause visible, redémarrage vers `countdown` |
| Items | `debugGiveItem('turbo')`, `press e` | `items` vidé, `boostTime` 0.72 ; HUD slot 0 : `item-turbo` |
| Projectile | `debugGiveItem('ball')`, `press e` | `projectiles: 1`, item consommé |
| HUD slot | `debugGiveItem('oil')` + attente frame | slot 0 classe `item-slot item-oil`, libellé HUILE |
| Résultats | `window.__duneRush.debugFinish()` | `phase: "results"`, titre « Victoire ! », 5 lignes, badge NOUVEAU RECORD, sauvegarde écrite (`bestTimes`, `coins`) |
| Rejouer / quitter | `#btn-results-retry`, `Escape`, `#btn-quit` | nouveau `countdown`, pause, retour titre avec record affiché |
| Persistance | rechargement de page | `Record : 0:19.25` relu depuis `localStorage` (`dunerush.save.v1`) |
| Options persistées | cocher `#opt-auto`, `#opt-reduce` | `settings.autoAccel=true`, `reduceMotion=true` dans localStorage |
| Reset sauvegarde | clic `#btn-reset-save` | sauvegarde par défaut réécrite, toast « Sauvegarde réinitialisée » |
| Mobile | `set viewport 390 844 1`, relance, sélection + course | `touch-mode`, contrôles tactiles visibles, HUD bas remonté au-dessus des boutons ; `pointerdown` sur GAZ → `speed: 21.46` puis `pointerup` → `speed: 0` |

Notes : le rendu logiciel headless plafonne à ~8-15 fps selon le viewport
(mesures `ticker.FPS`), d'où un décalage de simulation borné par `dt ≤ 0,1 s`.
Sur GPU, la cible est 60 fps desktop / 30+ mobile ; la qualité adaptative
réduit la résolution si la moyenne dépasse 24 ms. Les tests unitaires couvrent
la logique indépendamment du framerate.

## 3. Limites connues (assumées pour le vertical slice)

- Ombres portées désactivées (scène légère, pas de shadow pass).
- HUD/menus en DOM (accessibilité/responsive) plutôt qu'en sprites PixiJS 2D ;
  le rendu 3D reste PixiJS/`@pixi/3d`.
- En rendu logiciel uniquement : résolution 0.5 et pas de MSAA (netteté réduite).
- Le mode headless n'a pas de sortie audio vérifiable à l'oreille : le code
  WebAudio est exercé sans erreur console (contexte créé après clic).
- `debugFinish()` / `debugGiveItem()` sont des crochets de QA exposés sur
  `window.__duneRush` (lecture d'état + accélération des tests).
