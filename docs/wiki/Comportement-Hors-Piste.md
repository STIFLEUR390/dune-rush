# Comportement hors-piste, sortie de route et récupération

Cette page documente comment **Beach Buggy Racing** et **Mario Kart** gèrent
la déviation par rapport à la piste, puis fixe la **spécification Dune Rush**
(tâche Kaneo n°46). Les durées exactes de BBR ne sont pas publiées par Vector
Unit : les sources décrivent un comportement par zones/seuils (hors-piste,
« Out of Bounds », « Wrong Way », bloqué). Dune Rush rend donc ses propres
chronos explicites, testables.

## 1. Pourquoi c'est important

- **Lisibilité** : le joueur doit comprendre immédiatement qu'il perd de la
  vitesse s'il quitte la route, sans être puni brutalement pour une petite
  erreur.
- **Anti-triche / anti-blocage** : couper à travers le décor ou rester coincé
  ne doit jamais donner un avantage ni bloquer une course.
- **Équité** : le joueur et les IA doivent subir les mêmes règles.
- **Confort** : un retour automatique doit être **prévisible** (chrono, message,
  son) et ne jamais téléporter le joueur **en avant** ni devant un obstacle
  infranchissable.

## 2. Beach Buggy Racing (ce que disent les sources)

- **Hors-piste** : rouler en dehors de la route ralentit le kart à cause du
  terrain plus accidenté (avis Miketendo64, Pure Nintendo ; guides). On peut
  continuer à rouler un moment hors-piste, mais c'est rarement rentable.
- **Messages et états** : le jeu affiche **« Out of Bounds »** quand on sort
  des limites et **« Wrong Way »** quand on roule à contresens (guides et
  retours joueurs ; BBR2 affiche « Wrong Way » puis « Return to Track »).
- **Réinitialisation (« reset »)** : les causes documentées sont : sortir du
  circuit / être hors limites, rester coincé, rouler dans le mauvais sens, ou
  être touché par un item qui réinitialise (PSNProfiles, guides). Le reset
  replace le kart **au milieu de la route, sans élan** (PSNProfiles) ; un avis
  BBR2 parle d'un **« slow respawn »** où il faut attendre que le jeu pousse le
  kart sur la piste (GertLushGaming). Le temps perdu (attente + remise à
  vitesse) fait souvent reculer de plusieurs places (Miketendo64).
- **Items** : la plupart des armes forcent un reset (le pilote est éjecté, la
  voiture projetée, puis le kart réapparaît avec une invulnérabilité
  clignotante ~5 s — Fandom). Le **Basic Shield** évite le reset et ne fait que
  pousser légèrement (PSNProfiles/Fandom).
- **Exceptions et correctifs BBR2** (notes de version Vector Unit) :
  *Warp* peut récupérer un kart hors limites ; la capacité de *Leeta* protège
  des sorties de route ; la récupération après un tonneau a été accélérée ;
  le *Power Vacuum* soigne les effets négatifs. Un bug historique de la carte
  *Wasteland* réinitialisait le kart **avant une rampe sans assez de vitesse**
  pour sauter → leçon : ne jamais réapparaître devant un saut qui exige de
  l'élan.
- **Raccourcis** : certains raccourcis « artificiels » passent par une zone
  déclarée hors limites ; les guides les distinguent des raccourcis prévus par
  le circuit. Les réinitialisations ne doivent pas servir de téléportation
  gratuite.

## 3. Mario Kart (ce que disent Nintendo, MarioWiki et le wiki Fandom)

- **Hors-piste** : l'herbe, le sable, la neige ou la terre ralentissent
  fortement le kart et **empêchent de drifter** ; un champignon ou l'étoile
  permet de traverser le hors-piste sans ralentir (guide officiel Nintendo /
  Prima). Les stats « Off-Road » du véhicule modulent la perte de vitesse
  (Mario Kart 7 : BrakeRt/SlipRt par terrain — Super Mario Wiki).
- **Chute / hors limites** : tomber dans le vide, l'eau profonde ou la lave
  déclenche **Lakitu** qui repêche le kart à la pêche et le repose sur la
  piste après un court délai, sans élan ; on perd beaucoup de temps
  (Nintendo, MarioWiki). Dans plusieurs épisodes (Super Mario Kart, Super
  Circuit, MK7, MK8, MK8 Deluxe), Lakitu prend aussi jusqu'à **3 pièces** en
  pénalité (MarioWiki/Fandom). Taper l'accélérateur à l'atterrissage après la
  dépose donne un petit **recovery boost** (Fandom, page Lakitu).
- **Mauvais sens** : Lakitu brandit un panneau « Wrong Way » ; dans MK8/MK8
  Deluxe, après environ **10 à 15 s** à contresens, il retourne le kart dans le
  bon sens (Fandom, pages Wrong Way et Lakitu).
- **Smart Steering (MK8 Deluxe)** : un pilotage assisté suit le bord de la
  piste et empêche de sortir ; en contrepartie, l'Ultra Mini-Turbo et certains
  raccourcis hors-piste deviennent inaccessibles (Fandom, page Smart
  Steering).
- **Checkpoints et raccourcis** : un « Ultra Shortcut » saute un checkpoint clé
  et est considéré comme un glitch dans certaines catégories de speedrun
  (Fandom) — d'où l'importance de valider les tours par checkpoints.

## 4. Spécification Dune Rush (originale, tâche n°46)

Objectif : **on peut rouler hors-piste, mais pas en sortir impunément**. Les
valeurs ci-dessous sont les valeurs de référence à implémenter en Godot
(ressources de tuning, modifiables par les tests).

### 4.1 États et règles

| État | Déclencheur | Effet immédiat | Chrono | Résolution |
|---|---|---|---|---|
| **Sur la piste** | `\|latéral\| ≤ demi-largeur` (5,5 m) | Conduite normale | — | — |
| **Hors-piste proche** | Sortie de la route mais **dans le corridor** (≤ 9 m du centre, ou 21 m en zone raccourci) | Vitesse max **× 0,72** (≈ 18,7 m/s), accélération × 0,85, drift limité au **palier 1**, poussière + message discret « HORS-PISTE » | **Aucun replacement automatique** : on peut continuer à rouler indéfiniment hors-piste (mais on perd du temps) | Retour sur la route = effets normaux immédiats |
| **Hors corridor / chute** | `\|latéral\| >` limite du corridor, ou chute dans l'eau/lave/vide | Le joueur garde le contrôle pour revenir | **1,5 s** continues hors corridor ; le chrono s'annule dès le retour dans le corridor | À 0 : **replacement** (voir 4.2) |
| **Kart bloqué** | Vitesse < 1,5 m/s avec accélération demandée (> 0,5) pendant **2,0 s** (hors spin/stun) | Message « DÉBLOCAGE… » avec jauge | **2,0 s** | Replacement |
| **Mauvais sens** | Cap opposé à la tangente de la piste (> 110°) pendant **1,0 s** | Message « MAUVAIS SENS » + flèche | Alerte à 1,0 s ; **replacement à 4,0 s** | Replacement ; s'annule si le joueur se remet dans le bon sens |
| **Touché par un item** | Boule de plage / huile | Spin 1,0–1,2 s, vitesse × 0,45–0,5, drift annulé | — | Pas de téléportation ; si le recul projette hors corridor, le chrono « hors corridor » s'applique |
| **Boost / Turbo** | Item Turbo ou boost pad | — | Immunité à l'huile ; **ne protège pas** d'une sortie de route | — |

### 4.2 Replacement (respawn)

1. **Point sûr** : on mémorise sur la spline des points sûrs (centre de voie,
   sens de course) sur les sections planes, **hors rampes, hors boost pads,
   hors obstacles**. On choisit le point sûr le plus proche **à la même
   distance curviligne ou en arrière** (`s_safe ≤ s_courant`), jamais en avant
   → aucun gain de progression. S'il n'y en a pas dans les 40 m précédents, on
   utilise le **dernier checkpoint passé** (ou le point de départ).
2. **Jamais devant un saut qui exige de l'élan** : un point sûr doit laisser
   au moins 25 m d'approche avant une rampe (correction du bug *Wasteland* de
   BBR2).
3. **Vitesse** : réinitialisée à **30 % de la vitesse max** (≈ 7,8 m/s),
   boost et drift annulés, pas de mini-turbo.
4. **Contrôle** : transition de **0,35 s** (fondu + son « retour sur la
   piste »), puis le joueur reprend la main. Invulnérabilité aux items **1,5 s**
   (clignotement visuel), pas d'invulnérabilité aux murs.
5. **Aucune perte de pièces ni de score** ; seule pénalité : le temps perdu et
   la vitesse réduite.
6. **IA** : mêmes règles et mêmes chronos ; en cas de blocage, reset après
   1,5 s avec la même vitesse réduite (les IA ne trichent pas).

### 4.3 Retour visuel et sonore

- Jauge circulaire ou barre autour du kart / en bas du HUD pendant le chrono
  « hors corridor », avec bip de compte à rebours.
- Textes : « HORS-PISTE » (discret, hors-piste proche), « MAUVAIS SENS »,
  « RETOUR SUR LA PISTE », « DÉBLOCAGE… ».
- Effets : poussière hors-piste, fondu au replacement, son dédié, léger shake
  (désactivé si `reduceMotion`).
- Pas de flash agressif ; messages lisibles et accessibles.

### 4.4 Cas limites et tests attendus

- Sortir 0,5 s hors corridor puis revenir : **aucun replacement**, chrono remis
  à zéro, le joueur n'est pas pénalisé au-delà du ralentissement hors-piste.
- Rester hors corridor 1,5 s : replacement au point sûr ≤ s courant, vitesse
  = 30 % vmax, boost annulé, invulnérabilité 1,5 s.
- Replacement près d'une rampe : le point sûr choisi laisse ≥ 25 m d'élan.
- Rouler à contresens : alerte à 1,0 s, replacement à 4,0 s.
- Kart coincé contre un décor avec accélération : replacement à 2,0 s.
- Aucun test ne doit montrer de gain de `s` lors d'un replacement.
- IA bloquée : reset après 1,5 s, course terminée normalement.

## 5. Ce que ça change pour Dune Rush

- Le prototype PixiJS avait déjà : ralentissement hors-piste, murs de corridor
  (vitesse × 0,5), collisions, reset IA — mais **pas de chrono de replacement
  pour le joueur**. La cible Godot ajoute le comportement complet ci-dessus
  (tâche n°46) et les tests associés (tâche n°40).
- Pas de perte de pièces à la Mario Kart : les pièces servent aux
  déverrouillages et ne doivent pas ajouter une double peine.
- Combiné à la décision « **aucune option payante** » (tâche n°47) : aucune
  pénalité ne peut être annulée par un achat, un boost payant ou une pub.
