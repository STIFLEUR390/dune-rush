# Mécaniques de Mario Kart à s'inspirer

Mario Kart est la référence du genre kart : comprendre ses ressorts aide à
choisir ce qui rend une course **juste, lisible et palpitante**. On parle ici
de **mécaniques génériques** ; aucun nom, personnage, circuit, objet ou asset
Nintendo ne sera utilisé dans Dune Rush.

## 1. Drift, dérapage et mini-turbos

- **Déclenchement** : en tournant, on maintient la touche de drift (souvent
  avec un petit saut d'entrée — « hop » — dans la série) ; le kart glisse et
  son nez pointe vers l'intérieur du virage.
- **Contrôle** : braquer vers l'intérieur resserre la trajectoire ; contre-
  braquer élargit la courbe. On peut donc ajuster sa ligne en continu.
- **Charge en paliers visibles** : dans *Mario Kart 8 Deluxe*, les étincelles
  passent par **3 niveaux** — bleu (Mini-Turbo), orange (Super Mini-Turbo),
  rose/violet (Ultra Mini-Turbo) — puis on relâche pour obtenir un boost dont
  la durée dépend du palier. Le troisième palier est désactivé quand
  l'assistance de direction (« Smart Steering ») est active.
- **200cc** : la vitesse élevée oblige à freiner pendant le drift (« brake
  drifting ») pour rester sur la piste sans annuler le boost.
- **Équilibre** : tenir un drift plus longtemps n'est pas toujours optimal ;
  un virage court se négocie mieux avec un palier 1 propre qu'en cherchant le
  palier 3 et en touchant le mur.

### Ce qu'on retient

- Notre prototype a **2 paliers** (0,6 s / 1,4 s) et un drift maintenu tant
  qu'on appuie sur la gâchette. En Godot (tâche n°28), évaluer un **3e palier**
  pour les longs virages, avec des **couleurs d'étincelles** et un son par
  palier.
- Ajouter un **petit saut d'entrée** visuel/facultatif au déclenchement du
  drift pour la lisibilité.
- Prévoir une **classe extrême** (vitesse max élevée) où un freinage pendant le
  drift aide à rester sur la piste.
- L'assistance ne doit pas casser la récompense du drift : si on propose une
  aide à la trajectoire, la limiter aux joueurs débutants (option).

## 2. Items : philosophie et boîte à outils

- **2 emplacements** : on stocke deux items et on choisit lequel utiliser,
  ce qui permet de garder une défense en réserve. Les **double boîtes**
  remplissent les deux slots d'un coup.
- **Distribution pondérée par position** : la probabilité de recevoir les
  items puissants dépend du classement (et, dans MK8D, de la distance) ; plus
  on est loin de la première place, plus on a de chances d'obtenir une étoile,
  un Bill Balle ou une carapace à épines. Le leader reçoit surtout des pièces
  et des peaux de banane.
- **Rôles emblématiques** (à transposer avec nos propres items) :
  - **Piège défensif** : banane (posée ou traînée derrière pour bloquer une
    attaque) ;
  - **Projectile à ricochet** : carapace verte (rebondit sur les murs) ;
  - **Projectile guidé** : carapace rouge (suit le kart devant) ;
  - **Frappe du leader** : carapace bleue/à épines (vise le premier, peut
    toucher les karts sur son passage ou à l'explosion ; le Super Klaxon peut
    la détruire) — mécanique très punitive, à manier avec prudence ;
  - **Boost** : champignon (accélération immédiate, permet de couper hors-
    piste) ;
  - **Invincibilité + vitesse** : étoile ;
  - **Transformation guidée** : Bill Balle (le kart file automatiquement) ;
  - **Gêne visuelle** : Bloopers (encre à l'écran des adversaires devant) ;
  - **Armes multiples** : Fleur de feu, Plante Piranha, Boomerang, Crazy 8…
- **Lecture / contre-jeu** : chaque item a une contre-mesure ou une fenêtre
  d'esquive ; les sons et effets sont immédiatement reconnaissables.

### Ce qu'on retient

- Garder **2 slots**, les **boîtes à deux items** (plus tard), et une
  **pondération par position** claire, testée statistiquement.
- Reprendre la **banane traînée derrière** comme idée de défense active pour
  certains items (à intégrer dans l'extension d'items, tâche n°35).
- **Ne pas inclure de carapace bleue** ou d'item inévitable qui ne fait que
  punir le leader : nos items de zone (Éclair de plage) restent esquivables
  ou bornés.
- Un item = un contre-jeu documenté + un feedback fort (tâche n°35).

## 3. Structure de jeu et progression

- **Coupes** : 4 circuits par coupe, classement aux points, trophées.
- **Classes moteur** : 50cc, 100cc, 150cc, 200cc, et mode **Miroir** (circuits
  inversés) ; chaque classe change la vitesse, la difficulté et parfois les
  trajectoires des IA.
- **Modes** : Grand Prix, Contre-la-montre (avec fantômes), Bataille, etc.
  (*Mario Kart 8 Deluxe* a aussi un mode Bataille et des options en ligne —
  hors de notre périmètre).
- **Assistances** : direction assistée (« Smart Steering »), auto-accélération,
  options d'affichage ; utiles pour les débutants et l'accessibilité.
- **Multijoueur local** : écran partagé jusqu'à 4 joueurs sur console.
- **Personnages et véhicules** : stats différentes (vitesse, accélération,
  maniabilité, poids, mini-turbo…) ; les combinaisons pèsent sur le drift et
  la prise de virage.

### Ce qu'on retient

- Adopter des **coupes de 4 courses** (coupe « Lagon » au lancement) + classes
  de vitesse (tâche n°34) : 50cc/100cc/150cc/200cc ou 4 difficultés nommées
  différemment (Facile / Normal / Difficile / Extrême).
- Prévoir un mode **Miroir** local (circuits retournés) comme extension
  rejouable à faible coût.
- **Contre-la-montre avec fantôme local** et **écran partagé 2 joueurs**
  (tâche n°36) ; rien en ligne.
- **Personnages avec stats et capacités** : 3–4 pilotes au lancement, lisibles
  (Vitesse / Accélération / Drift / Défense) plutôt que 15 personnages
  déséquilibrés (tâche n°35).
- **Assistances à l'accessibilité** : auto-accélération, aide à la trajectoire
  (option), réduction des effets (tâche n°39).

## 4. Ce qu'on ne copie pas

- Aucun nom, personnage, circuit, objet, musique, logo ou interface de
  Nintendo.
- Pas de carapace bleue « inévitable », pas de modes en ligne.
- Pas de système de pièces monétisé ou de battle pass.

## 5. Résumé des idées retenues

| Mécanique Mario Kart | Décision Dune Rush | Tâche Kaneo |
|---|---|---|
| Drift 3 paliers avec étincelles | Évaluer un 3e palier + couleurs/sons par palier (base 2 paliers déjà là) | n°28 |
| Hop d'entrée de drift | Petit saut visuel au déclenchement (option) | n°28 |
| Brake drifting en 200cc | Classe extrême où freiner en drift aide à tourner | n°28, n°34 |
| Double boîte / 2 slots | 2 slots conservés ; double boîte en extension | n°35 |
| Pondération par position (+ distance) | Pondération position déjà là, à affiner et tester | n°29, n°35 |
| Banane traînée derrière | Défense active pour certains items | n°35 |
| Item qui cible le leader | Remplacé par des effets de zone esquivables (pas de punition inévitable) | n°35 |
| Coupes de 4 circuits + classes cc + Miroir | Coupe Lagon + classes de vitesse + Miroir | n°34 |
| Assistances (direction, auto-accél.) | Options d'accessibilité + handicaps | n°31, n°39 |
| Écran partagé local | Mode 2 joueurs local | n°36 |
