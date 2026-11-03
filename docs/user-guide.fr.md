# HexGrid — Guide d'utilisation

*[English version](user-guide.md)*

HexGrid est un module Godot 4.5 pour les grilles hexagonales. Il gère les coordonnées, stocke une
valeur par case et fournit la recherche de chemin, **sans dépendre d'aucun visuel** : la grille
s'affiche avec un `TileMapLayer`, des `Polygon2D`, `_draw()`, de la 3D… ou pas du tout.

Ce guide montre comment l'utiliser. Pour comprendre son fonctionnement interne, lire le
[guide technique](technical-guide.fr.md).

## Sommaire

- [HexGrid — Guide d'utilisation](#hexgrid--guide-dutilisation)
	- [Sommaire](#sommaire)
	- [Installation](#installation)
	- [Notions clés](#notions-clés)
	- [Créer et remplir une grille](#créer-et-remplir-une-grille)
	- [Coordonnées et formes](#coordonnées-et-formes)
	- [Afficher la grille avec un TileMapLayer](#afficher-la-grille-avec-un-tilemaplayer)
	- [Trouver la case sous la souris](#trouver-la-case-sous-la-souris)
	- [Coûts de déplacement](#coûts-de-déplacement)
	- [Zone de déplacement](#zone-de-déplacement)
	- [Chemins](#chemins)
	- [Réagir aux changements](#réagir-aux-changements)
	- [Sauvegarder et charger une grille](#sauvegarder-et-charger-une-grille)
	- [Erreurs](#erreurs)
	- [Les exemples](#les-exemples)

## Installation

1. Copier le dossier `addons/hex_grid/` dans le dossier `addons/` du projet.
2. C'est tout : il n'y a pas de plugin à activer. Les classes `HexGrid`, `HexCoords`, `HexLayout`
   et `HexSearchResult` sont disponibles dans tous les scripts dès que Godot a importé le dossier.

Le module est une bibliothèque de classes nommées (`class_name`), sans outil d'éditeur. Il est
publié sous licence MIT (`addons/hex_grid/LICENSE`).

## Notions clés

| Classe | Rôle |
|---|---|
| `HexCoords` | Fonctions statiques sur les cases : distance, voisins, portées, lignes, formes, conversions décalées. Aucune grille nécessaire. |
| `HexGrid` | Une `Resource` qui stocke une valeur par case et lance les algorithmes de recherche. |
| `HexSearchResult` | Ce que renvoient `dijkstra` et `a_star` : d'où chaque case a été atteinte, et à quel coût. |
| `HexLayout` | Convertit entre cases et positions en pixels, quand on dessine la grille soi-même. |

- **Une case est un `Vector2i (q, r)` en coordonnées axiales.** Toutes les fonctions du module
  utilisent des coordonnées axiales. Un `TileMapLayer` utilise en général des coordonnées
  *décalées* (offset) : les convertir avec `HexCoords.from_offset` et `HexCoords.to_offset` (voir
  [Afficher la grille](#afficher-la-grille-avec-un-tilemaplayer)).
- **Une case est présente avec une valeur, ou absente.** La forme de la carte est simplement
  l'ensemble des cases présentes : hexagone, rectangle, île, n'importe quoi. `null` n'est jamais
  stocké.
- **La valeur peut être n'importe quoi** : un `int`, un `String`, une `Color`, sa propre
  `Resource`… Le module ne la lit jamais. La plupart des jeux stockent une ressource de terrain :

```gdscript
# terrain.gd — dans le jeu, pas dans le module
class_name Terrain
extends Resource

@export var display_name: String
@export var move_cost: float = 1.0
@export var walkable: bool = true
```

## Créer et remplir une grille

```gdscript
var grid := HexGrid.new()

grid.set_cell(Vector2i(0, 0), grass)      # ajoute une case
grid.set_cell(Vector2i(1, 0), water)
grid.set_cell(Vector2i(0, 0), forest)     # remplace sa valeur

grid.has_cell(Vector2i(0, 0))             # true
grid.get_cell(Vector2i(0, 0))             # forest
grid.get_cell(Vector2i(5, 5))             # null : la case est absente (pas d'erreur)
grid.get_cell(Vector2i(5, 5), water)      # water : valeur par défaut d'une case absente

grid.erase_cell(Vector2i(1, 0))           # true : la case était présente
grid.get_cells()                          # [(0, 0)], dans un ordre non garanti
grid.get_cell_count()                     # 1
grid.clear()                              # retire toutes les cases
```

`get_cell` renvoie un `Variant`. Pour obtenir une valeur typée, ajouter une petite fonction dans le
jeu :

```gdscript
func terrain_at(cell: Vector2i) -> Terrain:
	return grid.get_cell(cell) as Terrain
```

`get_neighbors(cell)` renvoie les voisins d'une case **qui sont présents dans la grille**,
contrairement à `HexCoords.neighbors(cell)`, qui renvoie toujours 6 cases.

> **Attention :** une valeur `Resource` est partagée par référence. Toutes les cases qui
> contiennent `water.tres` contiennent le même objet : le modifier les change toutes. Pour stocker
> un état propre à une case (une forêt en feu), utiliser une autre grille ou une valeur à part.

## Coordonnées et formes

`HexCoords` travaille sur les cases sans aucune grille :

```gdscript
HexCoords.distance(Vector2i(0, 0), Vector2i(2, -1))   # 2 pas
HexCoords.neighbors(Vector2i(0, 0))                   # les 6 voisins, dans l'ordre des directions
HexCoords.neighbor(Vector2i(0, 0), 2)                 # (0, -1) : direction 2
HexCoords.cells_in_range(Vector2i(0, 0), 2)           # 19 cases à une distance de 2 ou moins
HexCoords.ring(Vector2i(0, 0), 2)                     # 12 cases à une distance de 2 exactement
HexCoords.spiral(Vector2i(0, 0), 2)                   # comme cells_in_range, centre en premier
HexCoords.line(Vector2i(0, 0), Vector2i(3, -1))       # les cases traversées par une ligne droite
```

La portée et la ligne ignorent la grille : elles renvoient aussi des cases absentes. Les filtrer
avec `has_cell` si besoin.

**Formes de carte.** Ces fonctions renvoient les cases d'une forme, prêtes à remplir une grille :

```gdscript
for cell in HexCoords.cells_in_range(Vector2i.ZERO, 5):                      # carte hexagonale
	grid.set_cell(cell, grass)

HexCoords.parallelogram(Vector2i.ZERO, Vector2i(10, 6))
HexCoords.triangle_up(Vector2i.ZERO, 5)
HexCoords.triangle_down(Vector2i.ZERO, 5)
HexCoords.rectangle(Vector2i.ZERO, Vector2i(10, 6), HexCoords.OffsetLayout.ODD_Q)
```

`rectangle` donne un rectangle *à l'écran* : il est défini en coordonnées décalées, donc il dépend
de la disposition de la carte (voir plus bas).

## Afficher la grille avec un TileMapLayer

Le module ne dessine rien : le jeu (ou l'exemple) lit la grille et peint un `TileMapLayer`.

**Coordonnées décalées.** Avec les dispositions *Stacked* et *Stacked Offset* d'un `TileSet`
hexagonal, les coordonnées d'un `TileMapLayer` sont des coordonnées décalées `(col, row)`. Choisir
le `HexCoords.OffsetLayout` qui correspond au `TileSet` :

| Hexagone | TileSet : Tile Offset Axis | TileSet : Tile Layout | `OffsetLayout` |
|---|---|---|---|
| Sommet pointu | Horizontal | Stacked | `ODD_R` |
| Sommet pointu | Horizontal | Stacked Offset | `EVEN_R` |
| Sommet plat | Vertical | Stacked | `ODD_Q` |
| Sommet plat | Vertical | Stacked Offset | `EVEN_Q` |

Puis convertir à la frontière entre la grille et le visuel :

```gdscript
@export var offset: HexCoords.OffsetLayout
@export var terrain_map: TileMapLayer

var map_cell: Vector2i = HexCoords.to_offset(axial_cell, offset)      # grille -> TileMapLayer
var axial_cell: Vector2i = HexCoords.from_offset(map_cell, offset)    # TileMapLayer -> grille
```

**Remplir la grille à partir d'une carte peinte dans l'éditeur.** Associer chaque terrain au
numéro de source de sa tuile dans le `TileSet`, puis lire le `TileMapLayer` une fois :

```gdscript
@export var terrains: Dictionary[int, Terrain] = {}   # numéro de source -> terrain

func _ready() -> void:
	for map_cell in terrain_map.get_used_cells():
		var terrain: Terrain = terrains[terrain_map.get_cell_source_id(map_cell)]
		grid.set_cell(HexCoords.from_offset(map_cell, offset), terrain)
```

**Peindre une carte construite par code.** Faire l'inverse : pour chaque case de la grille, trouver
la tuile de sa valeur et appeler
`terrain_map.set_cell(HexCoords.to_offset(cell, offset), source_id, atlas_coords)`.

Quelle que soit la façon de créer la carte, **pendant la partie, ne modifier que la grille**, puis
mettre le `TileMapLayer` à jour à partir d'elle (voir
[Réagir aux changements](#réagir-aux-changements)). La grille reste la seule source de vérité :
les règles du jeu et les sauvegardes ne lisent que la grille.

## Trouver la case sous la souris

Avec un `TileMapLayer`, le laisser trouver la case, puis la convertir :

```gdscript
func cell_under_mouse() -> Vector2i:
	var map_cell: Vector2i = terrain_map.local_to_map(terrain_map.get_local_mouse_position())
	return HexCoords.from_offset(map_cell, offset)
```

Sans `TileMapLayer`, utiliser un `HexLayout` :

```gdscript
var layout := HexLayout.new()
layout.orientation = HexLayout.ORIENTATION.FLAT
layout.cell_size = Vector2(64, 56)    # largeur et hauteur d'une case, en pixels
layout.origin = Vector2(400, 300)     # position en pixels du centre de la case (0, 0)

var cell: Vector2i = layout.pixel_to_cell(get_local_mouse_position())
var center: Vector2 = layout.cell_to_pixel(cell)   # pour placer un sprite ou dessiner l'hexagone
```

## Coûts de déplacement

Les algorithmes de recherche ne connaissent pas les terrains du jeu. On leur donne une **fonction
de coût** : un `Callable` qui renvoie le coût pour *entrer* dans une case. `INF` bloque la case.

```gdscript
func terrain_cost(cell: Vector2i) -> float:
	var terrain: Terrain = grid.get_cell(cell)
	return terrain.move_cost if terrain.walkable else INF
```

Un type d'unité, une fonction de coût : une unité volante peut utiliser une autre fonction sur la
même grille. Les autres unités peuvent aussi bloquer une case : renvoyer `INF` si une unité s'y
trouve. Sans fonction de coût, entrer dans n'importe quelle case coûte 1.

Un coût négatif est une erreur : la case est signalée, bloquée et listée dans
`HexSearchResult.is_in_error`.

## Zone de déplacement

`dijkstra(start, cost, max_cost)` explore la grille depuis `start`, les cases les moins chères
d'abord, et s'arrête au budget `max_cost` :

```gdscript
var result: HexSearchResult = grid.dijkstra(unit_cell, terrain_cost, 6.0)

for cell in result.cost_so_far:          # toutes les cases atteignables avec un budget de 6
	print(cell, " coûte ", result.cost_so_far[cell])
```

La case de départ est incluse, avec un coût de 0. Avec `max_cost = INF` (la valeur par défaut),
toute la zone connexe est explorée.

**Portée sans terrain** (portée d'attaque, zone d'effet) : utiliser `HexCoords.cells_in_range`, qui
ne compte que les pas. Pour compter les pas en respectant les obstacles, utiliser
`breadth_first_search(start, cost, max_steps)` : là, la fonction de coût ne sert qu'à bloquer des
cases (`INF`), et toute autre case compte pour un pas.

## Chemins

`HexGrid.reconstruct_path(came_from, destination)` transforme le résultat d'une recherche en
chemin : un tableau de cases du départ à la destination, les deux incluses. Il est vide si la
destination n'a pas été atteinte.

**Chemin le moins cher entre deux cases :** `a_star`.

```gdscript
var result: HexSearchResult = grid.a_star(start, goal, terrain_cost)
var path: Array[Vector2i] = HexGrid.reconstruct_path(result.came_from, goal)
if not path.is_empty():
	print("coût : ", result.cost_so_far[goal])
```

`a_star` trouve le chemin le moins cher quand entrer dans une case coûte toujours **au moins 1**.
Avec des coûts plus faibles, utiliser plutôt `dijkstra`.

**Chemins vers plusieurs destinations depuis un même départ :** lancer `dijkstra` une fois, puis
appeler `reconstruct_path` pour chaque destination. C'est ce que font les exemples : une seule
recherche donne à la fois la zone de déplacement et le chemin vers la case sous la souris.

```gdscript
var area: HexSearchResult = grid.dijkstra(unit_cell, terrain_cost, unit_move)
var path := HexGrid.reconstruct_path(area.came_from, hovered_cell)   # vide si hors de portée
```

**Quelle recherche utiliser :**

| Méthode | Renvoie | À utiliser pour |
|---|---|---|
| `breadth_first_search(start, cost, max_steps)` | `came_from` | Des pas sans coût de terrain, avec obstacles |
| `dijkstra(start, cost, max_cost)` | `HexSearchResult` | Zone de déplacement, chemins vers plusieurs destinations, coûts inférieurs à 1 |
| `a_star(start, goal, cost)` | `HexSearchResult` | Chemin le moins cher entre deux cases |
| `greedy_best_first_search(start, goal, cost)` | `came_from` | Un chemin trouvé vite, pas toujours le plus court |

## Réagir aux changements

`HexGrid` émet `cell_changed(cell)` après l'ajout, la modification ou le retrait d'une case. Relire
la nouvelle valeur avec `get_cell` : `null` veut dire que la case a été retirée. C'est ainsi qu'une
vue tient un `TileMapLayer` à jour :

```gdscript
func _ready() -> void:
	grid.cell_changed.connect(_on_cell_changed)

func _on_cell_changed(cell: Vector2i) -> void:
	var map_cell := HexCoords.to_offset(cell, offset)
	var terrain: Terrain = grid.get_cell(cell)
	if terrain == null:
		terrain_map.erase_cell(map_cell)
	else:
		terrain_map.set_cell(map_cell, source_id_of(terrain), Vector2i.ZERO)
```

- Aucun signal n'est émis quand `set_cell` écrit la valeur que la case a déjà.
- `clear()` émet un `cell_changed` par case retirée.
- Chaque opération qui change la grille émet aussi `changed`, le signal de toute `Resource`, une
  seule fois.
- Modifier une valeur sur place (`grid.get_cell(cell).append(x)`) ne passe pas par `set_cell` :
  rien n'est émis. Réécrire la valeur avec `set_cell`.

## Sauvegarder et charger une grille

`HexGrid` est une `Resource` : elle se sauvegarde comme n'importe quelle ressource.

```gdscript
ResourceSaver.save(grid, "user://map.tres")
var loaded: HexGrid = load("user://map.tres")
```

Les valeurs sont sauvegardées avec elle, donc elles doivent elles-mêmes pouvoir l'être : types
intégrés (`int`, `String`, `Color`…) ou `Resource`. Un terrain `.tres` est sauvegardé comme une
référence à son fichier.

## Erreurs

Le module ne plante jamais sur un mauvais argument. Il signale l'erreur dans le débogueur avec
`push_error` (le message commence par le nom de la classe et de la méthode, comme
`HexGrid.dijkstra : Start position (9, 9) is missing from grid.`) et renvoie une valeur sans
danger : un tableau vide, un résultat vide, `Vector2i.ZERO`… La documentation de chaque méthode,
dans l'aide de Godot (F1), liste ses erreurs.

Causes fréquentes :
- le départ ou l'arrivée d'une recherche n'est pas dans la grille ;
- `null` passé à `set_cell` (utiliser `erase_cell` pour retirer une case) ;
- un rayon, une taille, un budget ou un coût négatif.

## Les exemples

Le dossier `exemples/` du projet contient cinq scènes qui partagent **le même script**,
`exemples/shared/example_hexagon.gd`. Seuls la carte, le `TileSet` et le réglage `offset`
changent :

| Scène | Hexagones | `offset` |
|---|---|---|
| `example_hexagon_flat_stacked` | Sommet plat, 64×56 | `ODD_Q` |
| `example_hexagon_flat_stacked_offset` | Sommet plat, 64×56 | `EVEN_Q` |
| `example_hexagon_pointy_stacked` | Sommet pointu, 56×64 | `ODD_R` |
| `example_hexagon_pointy_stacked_offset` | Sommet pointu, 56×64 | `EVEN_R` |
| `example_hexagon_perspective` | Sommet plat en perspective, 64×40 avec une épaisseur | `ODD_Q` |

Contrôles :
- **Clic gauche** : sélectionner une case (recliquer dessus pour la désélectionner).
- **Sélectionner une unité** : affiche sa zone de déplacement (bleu), sa portée (rouge) et le
  chemin vers la case sous la souris. Les autres unités bloquent le passage.
- **Clic droit**, quand la case sélectionnée ne contient pas d'unité : affiche le chemin le moins
  cher (A*) vers la case cliquée.
- **Caméra** : flèches ou bouton du milieu de la souris pour se déplacer, molette pour zoomer.

Pour adapter le script à sa propre carte, régler dans l'inspecteur : le terrain de chaque numéro
de source (`terrains`), l'`offset` du `TileSet`, les quatre `TileMapLayer`, et les numéros de
source des tuiles d'effet (groupe *Effect tiles*).
