# HexGrid — User guide

*[Version française](user-guide.fr.md)*

HexGrid is a Godot 4.5 module for hexagonal grids. It handles coordinates, stores one value per
cell and provides pathfinding, **without depending on any visual**: you can display the grid with a
`TileMapLayer`, `Polygon2D` nodes, `_draw()`, 3D… or not display it at all.

This guide shows how to use it. To understand how it works inside, read the
[technical guide](technical-guide.md).

## Contents

1. [Installation](#installation)
2. [Key ideas](#key-ideas)
3. [Create and fill a grid](#create-and-fill-a-grid)
4. [Coordinates and shapes](#coordinates-and-shapes)
5. [Display the grid with a TileMapLayer](#display-the-grid-with-a-tilemaplayer)
6. [Find the cell under the mouse](#find-the-cell-under-the-mouse)
7. [Movement costs](#movement-costs)
8. [Movement area](#movement-area)
9. [Paths](#paths)
10. [React to changes](#react-to-changes)
11. [Save and load a grid](#save-and-load-a-grid)
12. [Errors](#errors)
13. [The examples](#the-examples)

## Installation

1. Copy the `addons/hex_grid/` folder into the `addons/` folder of your project.
2. That's all: there is no plugin to enable. The classes `HexGrid`, `HexCoords`, `HexLayout` and
   `HexSearchResult` are available in every script as soon as Godot has imported the folder.

The module is a library of named classes (`class_name`), with no editor tool. It is released under
the MIT license (`addons/hex_grid/LICENSE`).

## Key ideas

| Class | Role |
|---|---|
| `HexCoords` | Static functions on cells: distance, neighbors, ranges, lines, shapes, offset conversions. No grid needed. |
| `HexGrid` | A `Resource` that stores one value per cell and runs the search algorithms. |
| `HexSearchResult` | What `dijkstra` and `a_star` return: where each cell was reached from, and at what cost. |
| `HexLayout` | Converts between cells and pixel positions, when you draw the grid yourself. |

- **A cell is a `Vector2i (q, r)` in axial coordinates.** All the module functions use axial
  coordinates. A `TileMapLayer` usually uses *offset* coordinates: convert them with
  `HexCoords.from_offset` and `HexCoords.to_offset` (see
  [Display the grid](#display-the-grid-with-a-tilemaplayer)).
- **A cell is present with a value, or missing.** The shape of the map is simply the set of present
  cells: hexagon, rectangle, island, anything. `null` is never stored.
- **The value can be anything**: an `int`, a `String`, a `Color`, your own `Resource`… The module
  never reads it. Most games store a terrain resource:

```gdscript
# terrain.gd — your game, not the module
class_name Terrain
extends Resource

@export var display_name: String
@export var move_cost: float = 1.0
@export var walkable: bool = true
```

## Create and fill a grid

```gdscript
var grid := HexGrid.new()

grid.set_cell(Vector2i(0, 0), grass)      # add a cell
grid.set_cell(Vector2i(1, 0), water)
grid.set_cell(Vector2i(0, 0), forest)     # replace its value

grid.has_cell(Vector2i(0, 0))             # true
grid.get_cell(Vector2i(0, 0))             # forest
grid.get_cell(Vector2i(5, 5))             # null: the cell is missing (no error)
grid.get_cell(Vector2i(5, 5), water)      # water: default value for a missing cell

grid.erase_cell(Vector2i(1, 0))           # true: the cell was present
grid.get_cells()                          # [(0, 0)], in no guaranteed order
grid.get_cell_count()                     # 1
grid.clear()                              # removes every cell
```

`get_cell` returns a `Variant`. To get a typed value, add a small helper in your game:

```gdscript
func terrain_at(cell: Vector2i) -> Terrain:
	return grid.get_cell(cell) as Terrain
```

`get_neighbors(cell)` returns the neighbors of a cell **that are present in the grid**, unlike
`HexCoords.neighbors(cell)`, which always returns 6 cells.

> **Note:** a `Resource` value is shared by reference. All the cells that hold `water.tres` hold
> the same object: modifying it changes all of them. To store a state specific to one cell (a
> burning forest), use another grid or a value of its own.

## Coordinates and shapes

`HexCoords` works on cells without any grid:

```gdscript
HexCoords.distance(Vector2i(0, 0), Vector2i(2, -1))   # 2 steps
HexCoords.neighbors(Vector2i(0, 0))                   # the 6 neighbors, in direction order
HexCoords.neighbor(Vector2i(0, 0), 2)                 # (0, -1): direction 2
HexCoords.cells_in_range(Vector2i(0, 0), 2)           # 19 cells at distance 2 or less
HexCoords.ring(Vector2i(0, 0), 2)                     # 12 cells at distance exactly 2
HexCoords.spiral(Vector2i(0, 0), 2)                   # same as cells_in_range, center first
HexCoords.line(Vector2i(0, 0), Vector2i(3, -1))       # the cells crossed by a straight line
```

Range and line ignore the grid: they also return missing cells. Filter them with `has_cell` if
needed.

**Map shapes.** These functions return the cells of a shape, ready to fill a grid:

```gdscript
for cell in HexCoords.cells_in_range(Vector2i.ZERO, 5):                      # hexagonal map
	grid.set_cell(cell, grass)

HexCoords.parallelogram(Vector2i.ZERO, Vector2i(10, 6))
HexCoords.triangle_up(Vector2i.ZERO, 5)
HexCoords.triangle_down(Vector2i.ZERO, 5)
HexCoords.rectangle(Vector2i.ZERO, Vector2i(10, 6), HexCoords.OffsetLayout.ODD_Q)
```

`rectangle` gives a rectangle *on screen*: it is defined in offset coordinates, so it depends on
the layout of your map (see below).

## Display the grid with a TileMapLayer

The module does not draw anything: your game (or the example) reads the grid and paints a
`TileMapLayer`.

**Offset coordinates.** With the *Stacked* and *Stacked Offset* layouts of a hexagonal `TileSet`,
the coordinates of a `TileMapLayer` are offset coordinates `(col, row)`. Pick the
`HexCoords.OffsetLayout` that matches your `TileSet`:

| Hexagon | TileSet: Tile Offset Axis | TileSet: Tile Layout | `OffsetLayout` |
|---|---|---|---|
| Pointy top | Horizontal | Stacked | `ODD_R` |
| Pointy top | Horizontal | Stacked Offset | `EVEN_R` |
| Flat top | Vertical | Stacked | `ODD_Q` |
| Flat top | Vertical | Stacked Offset | `EVEN_Q` |

Then convert at the border between the grid and the visual:

```gdscript
@export var offset: HexCoords.OffsetLayout
@export var terrain_map: TileMapLayer

var map_cell: Vector2i = HexCoords.to_offset(axial_cell, offset)      # grid -> TileMapLayer
var axial_cell: Vector2i = HexCoords.from_offset(map_cell, offset)    # TileMapLayer -> grid
```

**Fill the grid from a map painted in the editor.** Give each terrain the source ID of its tile in
the `TileSet`, then read the `TileMapLayer` once:

```gdscript
@export var terrains: Dictionary[int, Terrain] = {}   # source ID -> terrain

func _ready() -> void:
	for map_cell in terrain_map.get_used_cells():
		var terrain: Terrain = terrains[terrain_map.get_cell_source_id(map_cell)]
		grid.set_cell(HexCoords.from_offset(map_cell, offset), terrain)
```

**Paint a map built by code.** Do the opposite: for each cell of the grid, find the tile of its
value and call `terrain_map.set_cell(HexCoords.to_offset(cell, offset), source_id, atlas_coords)`.

Whichever way the map is created, **during the game only modify the grid**, then update the
`TileMapLayer` from it (see [React to changes](#react-to-changes)). The grid stays the only source
of truth: the rules of your game and your saves only read the grid.

## Find the cell under the mouse

With a `TileMapLayer`, let it find the cell, then convert it:

```gdscript
func cell_under_mouse() -> Vector2i:
	var map_cell: Vector2i = terrain_map.local_to_map(terrain_map.get_local_mouse_position())
	return HexCoords.from_offset(map_cell, offset)
```

Without a `TileMapLayer`, use a `HexLayout`:

```gdscript
var layout := HexLayout.new()
layout.orientation = HexLayout.ORIENTATION.FLAT
layout.cell_size = Vector2(64, 56)    # width and height of a cell, in pixels
layout.origin = Vector2(400, 300)     # pixel position of the center of cell (0, 0)

var cell: Vector2i = layout.pixel_to_cell(get_local_mouse_position())
var center: Vector2 = layout.cell_to_pixel(cell)   # to place a sprite or draw the hexagon
```

## Movement costs

The search algorithms do not know your terrains. You give them a **cost function**: a `Callable`
that returns the cost of *entering* a cell. `INF` blocks the cell.

```gdscript
func terrain_cost(cell: Vector2i) -> float:
	var terrain: Terrain = grid.get_cell(cell)
	return terrain.move_cost if terrain.walkable else INF
```

One unit type, one cost function: a flying unit can use another function on the same grid. Other
units can block a cell too: return `INF` if a unit stands on it. Without a cost function, entering
any cell costs 1.

A negative cost is an error: the cell is reported, blocked and listed in
`HexSearchResult.is_in_error`.

## Movement area

`dijkstra(start, cost, max_cost)` explores the grid from `start`, cheapest cells first, and stops
at the budget `max_cost`:

```gdscript
var result: HexSearchResult = grid.dijkstra(unit_cell, terrain_cost, 6.0)

for cell in result.cost_so_far:          # every cell reachable with a budget of 6
	print(cell, " costs ", result.cost_so_far[cell])
```

The start cell is included, with a cost of 0. With `max_cost = INF` (the default), the whole
connected area is explored.

**Range without terrain** (attack range, area of effect): use `HexCoords.cells_in_range`, which
only counts steps. To count steps while respecting obstacles, use
`breadth_first_search(start, cost, max_steps)`: there, the cost function only blocks cells (`INF`),
and every other cell counts as one step.

## Paths

`HexGrid.reconstruct_path(came_from, destination)` turns a search result into a path: an array of
cells from the start to the destination, both included. It is empty if the destination was not
reached.

**Cheapest path between two cells:** `a_star`.

```gdscript
var result: HexSearchResult = grid.a_star(start, goal, terrain_cost)
var path: Array[Vector2i] = HexGrid.reconstruct_path(result.came_from, goal)
if not path.is_empty():
	print("cost: ", result.cost_so_far[goal])
```

`a_star` finds the cheapest path when entering a cell always costs **at least 1**. With lower
costs, use `dijkstra` instead.

**Paths to many destinations from one start:** run `dijkstra` once, then call
`reconstruct_path` for each destination. This is what the examples do: one search gives both the
movement area and the path to the cell under the mouse.

```gdscript
var area: HexSearchResult = grid.dijkstra(unit_cell, terrain_cost, unit_move)
var path := HexGrid.reconstruct_path(area.came_from, hovered_cell)   # empty if out of reach
```

**Which search to use:**

| Method | Returns | Use it for |
|---|---|---|
| `breadth_first_search(start, cost, max_steps)` | `came_from` | Steps without terrain costs, with obstacles |
| `dijkstra(start, cost, max_cost)` | `HexSearchResult` | Movement area, paths to many destinations, costs below 1 |
| `a_star(start, goal, cost)` | `HexSearchResult` | Cheapest path between two cells |
| `greedy_best_first_search(start, goal, cost)` | `came_from` | A path found fast, not always the shortest |

## React to changes

`HexGrid` emits `cell_changed(cell)` after a cell is added, modified or removed. Read the new value
with `get_cell`: `null` means the cell was removed. This is how a view keeps a `TileMapLayer` up to
date:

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

- No signal is emitted when `set_cell` writes the value the cell already has.
- `clear()` emits one `cell_changed` per removed cell.
- Each operation that changes the grid also emits `changed`, the signal of every `Resource`, once.
- Modifying a value in place (`grid.get_cell(cell).append(x)`) does not go through `set_cell`, so
  nothing is emitted: write the value back with `set_cell`.

## Save and load a grid

`HexGrid` is a `Resource`: save it like any resource.

```gdscript
ResourceSaver.save(grid, "user://map.tres")
var loaded: HexGrid = load("user://map.tres")
```

The values are saved with it, so they must be savable themselves: built-in types (`int`, `String`,
`Color`…) or `Resource`s. A terrain `.tres` is saved as a reference to its file.

## Errors

The module never crashes on a wrong argument. It reports an error in the debugger with
`push_error` (the message starts with the class and method name, like
`HexGrid.dijkstra : Start position (9, 9) is missing from grid.`) and returns a harmless value: an
empty array, an empty result, `Vector2i.ZERO`… The documentation of each method, in the Godot help
(F1), lists its errors.

Common causes:
- the start or goal of a search is not in the grid;
- `null` passed to `set_cell` (use `erase_cell` to remove a cell);
- a negative radius, size, budget or cost.

## The examples

The `exemples/` folder of the project contains five scenes that share **the same script**,
`exemples/shared/example_hexagon.gd`. Only the map, the `TileSet` and the `offset` setting change:

| Scene | Hexagons | `offset` |
|---|---|---|
| `example_hexagon_flat_stacked` | Flat top, 64×56 | `ODD_Q` |
| `example_hexagon_flat_stacked_offset` | Flat top, 64×56 | `EVEN_Q` |
| `example_hexagon_pointy_stacked` | Pointy top, 56×64 | `ODD_R` |
| `example_hexagon_pointy_stacked_offset` | Pointy top, 56×64 | `EVEN_R` |
| `example_hexagon_perspective` | Flat top in perspective, 64×40 with a thickness | `ODD_Q` |

Controls:
- **Left click**: select a cell (click it again to unselect it).
- **Select a unit**: shows its movement area (blue), its range (red) and the path to the cell under
  the mouse. Other units block the way.
- **Right click** with a cell selected that holds no unit: shows the cheapest path (A*) to the
  clicked cell.
- **Camera**: arrow keys or middle mouse button to move, mouse wheel to zoom.

To adapt the script to your own map, set in the inspector: the terrain of each source ID
(`terrains`), the `offset` of your `TileSet`, the four `TileMapLayer`s, and the source IDs of the
effect tiles (*Effect tiles* group).
