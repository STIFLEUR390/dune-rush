# Wiki Dune Rush — Beach Buggy Racing & inspirations Mario Kart

Bienvenue dans le wiki de design de **Dune Rush**. Il rassemble ce qu'il faut
savoir sur **Beach Buggy Racing** (Vector Unit) pour comprendre le genre, et
les **mécaniques de Mario Kart** dont on peut s'inspirer — sans jamais copier
noms, personnages, circuits, items, musiques ou assets.

## Orientation du projet (20/12/2026)

- **Cible finale : jeu pour bureau (Windows/Linux/macOS) et mobile (Android/iOS)**,
  pas un jeu web. Le prototype PixiJS actuel reste une **référence web** (tag
  `web-prototype`) ; la production bascule sur **Godot 4.x** (voir tâche Kaneo
  n°24).
- **Aucun mode en ligne ni en réseau** : uniquement du solo et du multijoueur
  local (écran partagé). Aucun serveur, aucun compte, aucun classement en ligne.
- **IP originale** : on s'inspire de mécaniques génériques (drift à paliers,
  turbo start, 2 slots d'items, coupes, raccourcis) avec nos propres noms,
  visuels et règles (buggy « Riptide », circuit « Plage des Surfers », items
  « Turbo », « Boule de plage », « Huile », etc.).

## Source communautaire principale

Le wiki communautaire **Beach Buggy Racing Wiki** (Fandom,
`beachbuggyracing.fandom.com`) a été parcouru le 20/12/2026 via son API
MediaWiki (109 pages : power-ups, pilotes et capacités spéciales, circuits,
astuces « Pro Tips », modes de jeu, etc.). Les informations issues de cette
source communautaire sont signalées « (Fandom) » dans les pages ; elles
complètent les fiches officielles Vector Unit et sont recoupées quand c'est
possible. Il existe aussi un wiki Fandom distinct pour BBR2
(`beachbuggyracing2.fandom.com`).

## Sommaire

| Page | Contenu |
|---|---|
| [Beach-Buggy-Racing](Beach-Buggy-Racing.md) | Histoire de la série, studio Vector Unit, opus et plateformes, ADN |
| [BBR-Mecaniques](BBR-Mecaniques.md) | Boucle de jeu, conduite, drift, power-ups, modes, progression, difficulté |
| [BBR-Powerups](BBR-Powerups.md) | Catégories, exemples documentés, deck personnalisé et leçons de design |
| [BBR-Circuits-Personnages](BBR-Circuits-Personnages.md) | Thèmes de circuits, raccourcis, pilotes et véhicules |
| [Mario-Kart-Mecaniques](Mario-Kart-Mecaniques.md) | Drift 3 paliers, items, distribution pondérée, coupes, assistances |
| [Inspirations-Dune-Rush](Inspirations-Dune-Rush.md) | Tableau mécanique → BBR → Mario Kart → décision pour Dune Rush |
| [Feuille-de-route-Desktop-Mobile](Feuille-de-route-Desktop-Mobile.md) | Migration Godot 4 desktop + mobile, jalons et tâches Kaneo n°24 à n°45 |
| [Sources](Sources.md) | Liens utilisés pour rédiger ce wiki |

## Comment lire ce wiki

1. Chaque page finit par **« Ce qu'on en retient »** : les enseignements
   concrets pour Dune Rush, avec les numéros de tâches Kaneo associées.
2. Les faits sur Beach Buggy Racing et Mario Kart sont sourcés (voir
   [Sources](Sources.md)). Les propositions de design pour Dune Rush sont
   clairement séparées des faits.
3. Pour les règles de travail (Kaneo, Sculta, Git), voir `AGENTS.md` à la racine.
