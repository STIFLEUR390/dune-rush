# Beach Buggy Racing — power-ups

Cette page recense ce que l'on sait des power-ups de la série et les leçons de
design à en tirer. **Aucun nom, visuel ou effet de BBR ne sera repris tel quel
dans Dune Rush** : on s'inspire des rôles et des façons de les combiner.

## 1. Faits documentés

- **Volume** : plus de **45 power-ups** dans *Beach Buggy Racing 2* (mobile) et
  **44** dans *Island Adventure* (selon les fiches de Vector Unit).
- **Deux slots** : le joueur conserve jusqu'à deux items et choisit lequel
  utiliser ; les items peuvent être utilisés vers l'avant ou vers l'arrière
  selon la situation (attaques, pièges, défenses).
- **Collection et amélioration** : dans BBR2, les power-ups se collectent,
  s'améliorent avec des ressources et se combinent dans un **deck
  personnalisé** (stratégie de loadout).
- **Catégories d'usage** (classement communautaire) :
  - **Offensifs** : projectiles et attaques ciblées pour ralentir ou arrêter
    les adversaires ;
  - **Défensifs / mobilité** : boosts, protections, invulnérabilité temporaire,
    objets qui aident à rattraper le peloton ;
  - **Pièges** : dépôts au sol ou zones qui pénalisent ceux qui passent dessus.
- **Exemples cités par Vector Unit** (BBR1 et BBR2/Island Adventure) :
  - *Dodgeball Frenzy*, *Fireball*, *Oil Slick* (BBR1) ;
  - *Chain Lightning*, *Donut Tires*, *Killer Bees*, *Boost Juice* (BBR2) ;
  - *Rocket Boost*, *Bouncy Tires*, *Tesla Coil*, *Ball'n'Chain*,
    *Dodgeball Fury* (Island Adventure).
  Les effets exacts de chaque item ne sont pas tous détaillés par les sources
  officielles ; on retient surtout la **variété des rôles** (projectile,
  piège, boost, pneus modifiés, chaîne d'éclairs, essaim, etc.).

## 2. Ce qui fait un bon power-up de kart

1. **Lisible en un coup d'œil** : icône, couleur et son distincts ; l'effet
   est compréhensible dès la première utilisation.
2. **Contre-jeu clair** : un bouclier contre les projectiles, un boost qui
   permet d'échapper ou d'ignorer un piège, un saut qui évite une flaque…
   aucun item ne doit être une punition inévitable.
3. **Utile à toutes les positions** : le leader reçoit plutôt des pièges et
   des défenses, le dernier des boosts et des attaques de rattrapage. La
   pondération par position crée du suspense sans rendre la course injuste.
4. **Choix tactique** : 2 slots + usage avant/arrière = conserver une défense
   plutôt que tirer immédiatement, poser un piège dans un virage, etc.
5. **Feedback généreux** : explosion, particules, secousse caméra, bruit
   spécifique, bannière ; le joueur doit savoir ce qui l'a touché.
6. **Équilibrage par le plaisir** : les items renversent la course mais ne
   doivent pas annuler la maîtrise (drift, trajectoires, raccourcis).

## 3. Erreurs à éviter

- **Items sans contre** ou qui touchent automatiquement le leader sur une
  longue distance (frustration, sentiment d'injustice).
- **Stun-lock** : enchaîner les ralentissements sans fenêtre de récupération.
- **Trop d'items à la fois** au démarrage : le joueur débutant ne peut pas
  mémoriser 45 effets ; on commence avec 3–4 puis on élargit.
- **Effets visuels illisibles** qui masquent la piste ou les projectiles.
- **Monétisation intrusive** (coffres payants, énergie) : Dune Rush est un jeu
  premium sans collecte de données ni achat dans le jeu.

## 4. Roster proposé pour Dune Rush

### MVP (porté du prototype, tâche n°29)

| Nom Dune Rush | Rôle | Effet actuel / cible |
|---|---|---|
| **Turbo** | Mobilité / défense | Boost de vitesse ~1,5 s + immunité à l'huile pendant la durée |
| **Boule de plage** | Offensif | Projectile qui rebondit sur les bords, fait tourner le premier kart touché ~1,2 s ; utilisable devant ou derrière |
| **Huile** | Piège | Flaque posée derrière (ou devant en usage arrière), fait déraper ~1 s ; ignorée par Turbo |

### Extension (tâche n°35, noms et visuels 100 % originaux)

| Piste | Rôle | Inspiration générique | Contre |
|---|---|---|---|
| **Coco-roquette** | Offensif ciblé | Projectile à guidage léger vers le kart devant | Saut / bouclier / Turbo |
| **Bouclier bulle** | Défensif | Bloque le prochain item subi pendant ~4 s | Attendre la fin, piège au sol |
| **Éclair de plage** | Offensif de zone | Ralentit brièvement les adversaires devant (pas d'effet sur le leader s'il est trop loin) | Bouclier, Turbo |
| **Mine pastèque** | Piège | Explose au contact et projette légèrement le kart | Saut, évitement |
| **Boost canette** | Mobilité | Boost court mais rechargeable ? (à équilibrer) | — |
| **Aimant à coquillages** | Utilitaire | Attire les pièces proches pendant 5 s | — |

Règles : 2 slots, cooldown de 0,5 s, pondération par position (dernier →
davantage de boosts et d'attaques ; premier → surtout pièges/défenses),
tirage aléatoire reproductible pour les tests, aucune punition inévitable.

## 5. Spéciales de pilotes (inspiration BBR/Mario Kart)

- Chaque pilote possède **une capacité spéciale** (ex. vague de surf qui
  pousse latéralement, tempête de sable qui réduit la visibilité devant,
  bouclier de corail, turbo de requin…).
- Jauge chargée par les **drifts, pièces et dépassements** ; déclenchement
  manuel au moment choisi.
- 3–4 pilotes au lancement (tâche n°35), chacun avec un style de jeu
  (vitesse, drift, défense, chaos).
- Aucun nom ni design repris de BBR (Rez, Leilani…) ou de Mario Kart (Mario,
  Bowser…).

## 6. Ce qu'on retient pour Dune Rush

- Garder **2 slots + usage avant/arrière** : c'est simple, lisible et riche.
- Commencer petit (3 items) puis élargir à 8–10 avec des **contre-jeux
  explicites** et une pondération par position.
- Un item = une **icône, une couleur, un son, une explication** dans l'aide.
- Tester chaque item en unitaire (touche, immunité, cooldown, rebond) et en
  course (équilibrage) : voir tâche n°35 et n°40.
- Pas d'items payants, pas de loot boxes : le plaisir avant la monétisation.
