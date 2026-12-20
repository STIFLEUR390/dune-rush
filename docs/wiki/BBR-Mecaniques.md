# Beach Buggy Racing — mécaniques de jeu

Synthèse des mécaniques documentées par Vector Unit, les guides et les avis.
Les éléments entre guillemets sont des termes officiels ou d'usage courant.

## 1. Boucle de jeu

- **Course** : 5 à 8 karts (selon opus/mode) sur un circuit fermé de plusieurs
  tours ; départ avec décompte ; classement en direct ; arrivée + podium.
- **Micro-boucle** : viser la corde, enchaîner les **drifts**, prendre les
  **tremplins**, passer sur les zones de boost, ramasser **pièces** et
  **boîtes à power-up**, utiliser ses items au bon moment.
- **Méta** : pièces et étoiles/trophées → déverrouillage de pilotes, voitures,
  peintures, autocollants et améliorations (selon opus). Dans *Island
  Adventure*, une carte d'aventure relie les événements.
- **Durée** : courses courtes (2–3 min) pensées pour le mobile et les sessions
  rapides, avec relance immédiate.

## 2. Conduite et sensations

- **Physique arcade tout-terrain** : le kart adhère, glisse et saute de façon
  exagérée mais prévisible ; les vibreurs, le sable, l'herbe ou la glace
  modifient l'adhérence et la vitesse.
- **Drift / power slide** : on déclenche un dérapage en tournant, on le
  maintient dans la courbe, on le relâche pour bénéficier d'un boost (le
  « mini-turbo » de la maison). C'est le principal outil pour aller vite.
- **Tremplins et rampes** : les circuits comportent des sauts (souvent au-dessus
  de l'eau ou d'un obstacle) qui raccourcissent le trajet ou donnent accès à
  des raccourcis.
- **Turbo start** :
  - Dans **BBR1** (Fandom), le « jump start » se déclenche en appuyant sur le
    bouton **power-up** juste avant que le décompte n'affiche « GO ! » (après
    l'apparition des trois points) : le kart part avec une avance. Trop tôt,
    cela ne fonctionne pas.
  - Dans notre prototype PixiJS et la cible Godot, le turbo start est lié à la
    **touche d'accélération** (fenêtre 0,25 s avant GO, sinon calage 0,5 s) :
    c'est une adaptation originale, plus proche des mécaniques de départ turbo
    classiques.
- **Astuces « Pro Tips » du jeu** (Fandom) : freiner en tournant déclenche le
  power slide ; maintenir le dérapage donne un boost à la relâche ; le boost
  accélère surtout au sol (inutile en l'air) ; les capacités spéciales des
  pilotes se chargent (cercle à gauche de l'écran) ; les manettes Bluetooth/USB
  sont prises en charge.
- **Auto-accélération** optionnelle : pratique sur mobile et pour les nouveaux
  joueurs ; le joueur gère alors surtout la direction, le drift et les items.
- **Destructibilité** : dans l'esprit de *Beach Buggy Blitz*, certains décors
  (barrières, objets, parfois véhicules) réagissent aux collisions.

## 3. Power-ups

- **Deux emplacements** : on peut stocker jusqu'à 2 items et choisir lequel
  utiliser, ce qui crée du Mind game (garder une défense, préparer une
  attaque).
- **Tirs avant et arrière** : selon la situation, un item peut être utilisé
  vers l'avant (attaque) ou vers l'arrière (piège, défense).
- **Catégories** : la communauté range les 40+ items en **offensifs**
  (projectiles, attaques ciblées), **défensifs** (boucliers, boosts,
  protections) et **pièges** (huile, mines, obstacles). Voir
  [BBR-Powerups](BBR-Powerups.md) pour les exemples et les leçons.
- **Collection et amélioration** (surtout BBR2) : on débloque des power-ups,
  on les améliore avec des ressources, et on compose un **deck personnalisé**
  pour personnaliser sa stratégie.
- **Boîtes à power-up** :
  - Dans **BBR1** (Fandom), ce sont des **sphères rose lumineuses** avec un
    **point d'interrogation jaune** (« power-up spheres ») : rouler dedans
    place un item dans l'emplacement de droite. Les 27 power-ups listés sont
    débloqués au départ pour 8 d'entre eux, les autres s'achètent avec des
    **gemmes** (monnaie premium sur mobile/PC). Dans Dune Rush, ces gemmes
    n'existent pas : aucun achat, tout se débloque en jouant (tâche n°47).
  - Dans **BBR2**, les guides décrivent **2 emplacements** et un **deck
    personnalisable** ; les items s'améliorent et se débloquent au fil de la
    progression.
  - Le tirage peut être interrompu en appuyant sur le bouton power-up pendant
    la roulette (astuce Fandom) ; les derniers reçoivent plus d'items de
    rattrapage.
- **Impact d'un item sur un kart** (Fandom) : le pilote est éjecté du
  véhicule, la voiture est projetée dans une autre direction, un texte en bas
  de l'écran indique l'auteur et l'arme (`Pilote = Power-up`), puis le kart
  réapparaît après quelques secondes avec une **invulnérabilité clignotante
  d'environ 5 s**.

### Hors-piste et réinitialisation (Fandom, avis, guides)

- **Hors-piste** : rouler en dehors de la route ralentit le kart (terrain plus
  accidenté) ; on peut continuer un moment, mais on perd du temps (avis
  Miketendo64, Pure Nintendo).
- **Sortie de route / hors limites** : le jeu déclenche un **« Out of Bounds »**
  puis réinitialise le kart (reset) ; il affiche aussi **« Wrong Way »** à
  contresens. Sont documentés comme causes de reset : sortir du circuit, rester
  coincé, rouler dans le mauvais sens, ou être touché par un item qui
  réinitialise (PSNProfiles, guides).
- **Effet du reset** : le kart est replacé **au milieu de la route, sans
  élan** (PSNProfiles) ; un avis BBR2 décrit un **respawn lent** où il faut
  attendre que le jeu pousse le kart sur la piste (GertLushGaming). Le temps
  perdu fait souvent reculer de plusieurs places (Miketendo64).
- **Items** : la plupart des armes forcent un reset (pilote éjecté, voiture
  projetée, puis retour avec invulnérabilité clignotante ~5 s — Fandom). Le
  **Basic Shield** évite le reset et ne fait que pousser légèrement.
- **Correctifs BBR2** (notes Vector Unit) : *Warp* peut récupérer d'une zone
  hors limites, la capacité de *Leeta* protège des sorties de route, la
  récupération après tonneau a été accélérée. Un bug de *Wasteland* remettait
  le kart avant une rampe sans assez de vitesse → ne jamais réapparaître devant
  un saut qui exige de l'élan.
- **Durée exacte** : Vector Unit ne publie pas de chrono officiel ; le
  comportement dépend de zones/seuils (hors-piste, hors limites, bloqué,
  contresens). Dune Rush définit donc ses propres chronos explicites.

➡️ Comparaison BBR / Mario Kart et **spécification chiffrée Dune Rush** :
[Comportement-Hors-Piste](Comportement-Hors-Piste.md) (tâche n°46).

## 4. Circuits, raccourcis et dangers

- **Structure** : circuits fermés, larges et lisibles, avec plusieurs lignes
  possibles, virages qui récompensent le drift, sections de sable/eau/glace,
  tremplins et zones de boost.
- **Raccourcis risqués** : passages cachés (sous un pont, dans une grotte,
  derrière une cascade, sur des tortues ou champignons, ponts de bois, etc.)
  qui font gagner du temps mais exigent un saut précis ou un boost. Les guides
  de raccourcis insistent sur le **risque** : rater le saut coûte souvent plus
  cher que rester sur la piste.
- **Dangers et créatures** : yétis, dragons, requins, pièges mobiles ou
  déclencheurs selon les mondes ; ils ajoutent de la lecture et du timing.
- **Thèmes** : voir [BBR-Circuits-Personnages](BBR-Circuits-Personnages.md).

## 5. Modes et structure

Selon les opus :

- **Carrière (BBR1, Fandom)** : mode solo principal, environ **135 niveaux**
  et **10 boss** répartis en **séries** nommées (*Easy Street*, *Coconut Cup*,
  *Sunshine Sprint*, *Chowder Bowl*, *Tropical Twist*, *Pineapple Punch*,
  *Tidal Rush*, *Typhoon Trophy*, *Danger Derby*, *Scorching Speedways*…).
  Les séries sont associées à des **classes de moteur** (100HP → 250HP →
  500HP → 1000HP) : il faut améliorer sa voiture pour passer à la suite.
  Vaincre un boss débloque son pilote.
- **Championnat (BBR1)** : liste de voitures et de classes de moteur, à
  parcourir en commençant par les 100HP.
- **Aventure / Carrière** : carte interactive, événements, étoiles, boutique
  et déverrouillages (*Island Adventure*).
- **Championnats** : suites de courses avec classement et trophées.
- **Événements rapides** : Course, **Drift Attack** (marquer un maximum de
  points en dérapant), **Firework Fury**, etc.
- **Contre-la-montre** : meilleur temps / meilleur tour (selon opus).
- **Défis quotidiens/hebdomadaires** et **tournois** (la partie tournois en
  ligne de BBR2 n'est pas dans notre périmètre).
- **Écran partagé local** : 2 à 4 joueurs sur un appareil (jusqu'à 8 joueurs
  locaux en règles personnalisées dans *Island Adventure* ; 4 max sur
  Switch/PlayStation). C'est un pilier de la série.
- **Game Crafting** (*Island Adventure*) : règles personnalisées sauvegardables
  (choix des power-ups, nombre de tours, modificateurs comme Bouncy Tires,
  Rocket Boost, Police Chase permanente…). Excellent exemple de rejouabilité
  locale, sans serveur.

## 6. Difficulté, accessibilité et équilibrage

- **4 difficultés** dans *Island Adventure* (relaxed, normal, hard, very
  hard), modifiables en cours de jeu, avec **handicaps individuels** pour que
  des joueurs de niveaux différents jouent ensemble.
- **Auto-accélération**, aides à la conduite et contrôle tactile simplifié.
- **Rubber-banding** discret : les adversaires reviennent ou ralentissent
  légèrement pour garder la course disputée (les guides parlent de courses
  « serrées » et de « comeback » via items).

## 7. Ce qu'on retient pour Dune Rush

| Mécanique BBR | Décision Dune Rush | Tâche Kaneo |
|---|---|---|
| Drift + boost à la relâche | Déjà dans le prototype (2 paliers) ; à porter et équilibrer en Godot, avec test de 3e palier | n°28 |
| Turbo start | Conservé (fenêtre 0,25 s + calage) | n°28 |
| 2 slots + usage avant/arrière | Conservé et étendu (8–10 items, contre-jeux) | n°29, n°35 |
| Distribution pondérée par position | Déjà présente (dernier = plus de turbo/boule) ; à raffiner | n°29, n°35 |
| Pilotes à capacité spéciale | 3–4 pilotes avec spéciale chargée (inspiration BBR/MK) | n°35 |
| Raccourcis risqués + hazards | 4 circuits supplémentaires avec tremplins, raccourcis, barils, créatures originales | n°34 |
| Auto-accélération, difficultés, handicaps | Options d'accessibilité desktop/mobile + 4e difficulté | n°31, n°39 |
| Écran partagé local | Mode 2 joueurs local (hors-ligne) | n°36 |
| Drift Attack, contre-la-montre + fantôme | Modes hors-ligne avec sauvegarde locale | n°36 |
| Deck améliorable / boutique | Plus tard (backlog V3), après validation du cœur de jeu | n°45 |
| Online, tournois en ligne | **Exclus** (pas de réseau) | — |
