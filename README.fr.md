# HexGrid

*[English version](README.md)*

Un module Godot 4.5 pour les grilles hexagonales : coordonnées, une valeur par case et recherche de
chemin. **La logique ne dépend pas du visuel** : la grille s'affiche avec un `TileMapLayer`, des
`Polygon2D`, `_draw()`, de la 3D… ou pas du tout (serveur, IA, tests).

## Fonctionnalités

- **Coordonnées** (`HexCoords`) : coordonnées axiales et cubiques, distance, voisins, portée,
  anneau, spirale, ligne, et conversions vers les quatre dispositions décalées d'un `TileMapLayer`
  de Godot.
- **Formes de carte** : hexagone, parallélogramme, triangles, rectangle.
- **Stockage** (`HexGrid`) : une valeur de n'importe quel type par case, dans une `Resource` qui se
  sauvegarde en fichier `.tres`, avec un signal `cell_changed` pour tenir le visuel à jour.
- **Recherches** : parcours en largeur, Dijkstra avec un budget de déplacement, recherche gloutonne
  et A*, avec une fonction de coût par type d'unité.
- **Pixels** (`HexLayout`) : conversions entre cases et positions en pixels, sommet pointu ou plat.

## Installation

Copier le dossier `addons/hex_grid/` dans le dossier `addons/` d'un projet Godot 4.5. Il n'y a pas
de plugin à activer : les classes sont disponibles dès que Godot a importé le dossier.

## Démarrage rapide

```gdscript
var grid := HexGrid.new()
for cell in HexCoords.cells_in_range(Vector2i.ZERO, 5):   # une carte hexagonale de rayon 5
	grid.set_cell(cell, grass)
grid.set_cell(Vector2i(2, -1), mountain)

# Coût pour entrer dans une case ; INF la bloque.
var cost := func(cell: Vector2i) -> float:
	var terrain: Terrain = grid.get_cell(cell)
	return terrain.move_cost if terrain.walkable else INF

# Toutes les cases qu'une unité peut atteindre avec 4 points de déplacement.
var area: HexSearchResult = grid.dijkstra(Vector2i.ZERO, cost, 4.0)

# Le chemin le moins cher entre deux cases.
var result: HexSearchResult = grid.a_star(Vector2i(-3, 0), Vector2i(3, 0), cost)
var path: Array[Vector2i] = HexGrid.reconstruct_path(result.came_from, Vector2i(3, 0))
```

Ici, `Terrain`, `grass` et `mountain` appartiennent au jeu : le module ne lit jamais les valeurs
qu'il stocke.

## Exemples

Le dossier `exemples/` contient cinq scènes qui partagent **le même script** : hexagones à sommet
plat et à sommet pointu, en disposition *Stacked* et *Stacked Offset*, et une carte en perspective.
Seuls la carte, le `TileSet` et un réglage changent. Sélectionner une unité affiche sa zone de
déplacement, sa portée et le chemin vers la case sous la souris.

## Documentation

- [Guide d'utilisation](docs/user-guide.fr.md) : installer le module, construire une grille,
  l'afficher, utiliser les algorithmes.
- [Guide technique](docs/technical-guide.fr.md) : architecture, systèmes de coordonnées, référence
  des classes, algorithmes, tests.
- Dans Godot, l'aide (F1) documente chaque classe et chaque méthode (en anglais).

## Développement

- `./run_test.sh` lance `gdlint`, `gdformat --check` et les tests
  [GUT](https://github.com/bitwes/Gut) en headless. Il faut
  [gdtoolkit](https://github.com/Scony/godot-gdscript-toolkit) 4.x
  (`pipx install "gdtoolkit==4.*"`).
- `./format.sh` met le code en forme avec `gdformat`.
- Un hook Git lance `./run_test.sh` avant chaque commit. À activer une fois par clone :
  `git config core.hooksPath .githooks`.

## Utilisation de l'IA

Ce projet a été réalisé avec l'aide d'un assistant IA, Claude (Anthropic), par Claude Code, en
octobre et novembre 2026. Le tableau ci-dessous montre à quel point chaque partie en dépend.

- 🤖 **Fait par l'IA** : l'IA a produit le contenu ; je l'ai dirigée et j'ai relu.
- 🤝 **Avec l'aide de l'IA** : j'ai fait le travail ; l'IA a proposé, expliqué, révisé ou corrigé.
- ✋ **Sans IA** : fait entièrement par moi.

| Domaine | Niveau | Concrètement |
|---|---|---|
| Gestion de projet | 🤖 Fait par l'IA | Versions, tâches et suivi |
| Conception | 🤝 Avec l'aide de l'IA | L'IA propose des options, je prends les décisions |
| Code du module | 🤝 Avec l'aide de l'IA | Écrit à la main ; l'IA a expliqué, révisé et corrigé quelques bugs |
| Commentaires du code | 🤝 Avec l'aide de l'IA | Écrits par moi, corrigés et traduits par l'IA |
| Tests | 🤝 Avec l'aide de l'IA | Écrits par moi, avec assistance |
| Exemples | 🤝 Avec l'aide de l'IA | Script d'exemple écrit par moi et corrigé avec l'IA ; caméra écrite par l'IA |
| Assets graphiques | 🤖 Fait par l'IA | Tuiles, effets et sprites d'unités |
| Guides et README | 🤖 Fait par l'IA | Écrits par l'IA, relus par moi |
| Outils (script de test, hook Git) | 🤖 Fait par l'IA | Relus par moi |
| Versionnement et publications | 🤖 Fait par l'IA | Historique Git, tags, releases GitHub et publication |

## Licence

[MIT](LICENSE) © 2026 David Boivin
