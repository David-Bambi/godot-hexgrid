# HexGrid — Technical guide

*[Version française](technical-guide.fr.md)*

This guide explains how the module is built: its architecture, its coordinate systems, the
behavior of each class and algorithm, and how it is tested. To learn how to use it, start with the
[user guide](user-guide.md). The full documentation of each method is also in the Godot help (F1),
generated from the `##` comments of the code.

## Contents

1. [Architecture](#architecture)
2. [Coordinate systems](#coordinate-systems)
3. [Class reference](#class-reference)
4. [Search algorithms](#search-algorithms)
5. [Signals](#signals)
6. [Error handling](#error-handling)
7. [Performance](#performance)
8. [Project layout](#project-layout)
9. [Tests and code quality](#tests-and-code-quality)

## Architecture

### The logic does not depend on the visual

The guiding principle of the module: **the scripts of the module use no rendering node.** They
never reference a `TileMapLayer`, a `Sprite2D` or a scene. The visuals (the examples, your game)
read the grid and listen to its signals; never the other way around.

```
  Game                                   Module (addons/hex_grid)
 ┌─────────────────────────┐          ┌───────────────────────────┐
 │ Terrain (Resource)      │◄─stored──│ HexGrid                   │
 │  move_cost, walkable    │   in     │  cell -> value            │
 └───────────┬─────────────┘          │  cell_changed signal      │
             │                        │  neighbors, searches      │
             │ read by                └─────────────┬─────────────┘
             ▼                                      │ signal
 ┌─────────────────────────┐                        │
 │ View                    │◄───────────────────────┘
 │  listens to HexGrid     │
 │  TileMapLayer.set_cell()│
 └─────────────────────────┘
```

- **Module** — coordinates, storage of one value per cell, algorithms. It knows neither the
  terrains nor the `TileMapLayer`.
- **Data** (game) — what a cell is for this game, usually a `Terrain` resource.
- **View** (game or example) — translates the state of the grid into tiles, sprites or meshes.

Consequences:
- The module is tested headless, without any scene.
- A game can change its visual (tiles, `Polygon2D`, 3D) without touching its logic.
- The conversions between cells and pixels (`HexLayout`) are plain math: the tests compare them to
  `TileMapLayer.map_to_local()`, but the module does not depend on it.

### The grid is the source of truth

The map exists in two places: the grid (data) and the `TileMapLayer` (tiles). To keep them from
disagreeing, **during the game only the grid is modified**; the view copies it to the
`TileMapLayer`. A map can be created two ways, identical once loaded:

- **logic first** — the map is generated or loaded into the grid, then the view paints it
  (procedural maps, saves);
- **painted in the editor** — at load time, the game reads the `TileMapLayer` once to fill the grid
  (hand-made levels). This step belongs to the game, not to the module: it reads a `TileMapLayer`.

### Generic data

`HexGrid` stores `cell -> value` in a `Dictionary[Vector2i, Variant]`. The value can be of any type
and the module never interprets it. This keeps the module free of any game model: a strategy game
stores terrains, a management game stores buildings, a puzzle stores colors.

Rules that follow:
- **`null` is never stored.** A cell is present with a real value, or missing; `has_cell` is the
  only way to test it. The shape of the map is the set of present cells, so any shape works
  without "empty" cells.
- **Rules come from outside.** The algorithms that depend on the terrain take a cost `Callable`
  instead of reading a field of the value (see [Search algorithms](#search-algorithms)).
- GDScript has no generics: the game casts the value it reads (`grid.get_cell(c) as Terrain`).
- Several pieces of information per cell (terrain, unit, fog) are stored in several grids, or in a
  composite value.

## Coordinate systems

### Axial coordinates (the module's system)

A cell is a `Vector2i (q, r)`. The cube coordinate `s = -q - r` is implied and never stored. All the
module functions take and return axial cells.

**Directions**, counterclockwise, with indices that wrap around (`direction(6) == direction(0)`,
`direction(-1) == direction(5)`):

```
0 : (+1,  0)    1 : (+1, -1)    2 : ( 0, -1)
3 : (-1,  0)    4 : (-1, +1)    5 : ( 0, +1)
```

`HexCoords.neighbors` and `HexGrid.get_neighbors` return cells in this order. Note that
`TileMapLayer.get_surrounding_cells()` uses another order (clockwise).

**Distance**: `(|Δq| + |Δr| + |Δq + Δr|) / 2`, the number of steps between two cells, ignoring
obstacles.

The axial system does not depend on the orientation of the hexagons: the same cells, distances and
algorithms work for pointy-top and flat-top maps. Only the conversion to pixels or to offset
coordinates depends on it.

### Cube coordinates

`HexCoords.to_cube(cell)` returns `(q, r, -q - r)`. `HexCoords.from_cube` checks that `q + r + s`
is 0. Cube coordinates are used internally for rounding.

**Cube rounding** (`HexCoords.cube_round`) turns fractional axial coordinates into the nearest
cell: it rounds `q`, `r` and `s`, and if their sum is not 0, recomputes the one with the largest
rounding error from the two others. It is used to convert a pixel to a cell and to draw lines.

### Offset coordinates `(col, row)`

The coordinates of a hexagonal `TileMapLayer` in the *Stacked* and *Stacked Offset* layouts. Every
other row (pointy top) or column (flat top) is shifted by half a cell. `HexCoords.OffsetLayout`
lists the four cases:

| `OffsetLayout` | Hexagon | Shifted | Godot `TileSet` layout |
|---|---|---|---|
| `ODD_R` | Pointy top | Odd rows, to the right | Stacked |
| `EVEN_R` | Pointy top | Even rows, to the right | Stacked Offset |
| `ODD_Q` | Flat top | Odd columns, downwards | Stacked |
| `EVEN_Q` | Flat top | Even columns, downwards | Stacked Offset |

Conversions, with `&` the bitwise AND (it gives the parity, and stays correct for negative
numbers):

| Layout | `to_offset(q, r)` | `from_offset(col, row)` |
|---|---|---|
| `ODD_R` | `(q + (r - (r & 1)) / 2, r)` | `(col - (row - (row & 1)) / 2, row)` |
| `EVEN_R` | `(q + (r + (r & 1)) / 2, r)` | `(col - (row + (row & 1)) / 2, row)` |
| `ODD_Q` | `(q, r + (q - (q & 1)) / 2)` | `(col, row - (col - (col & 1)) / 2)` |
| `EVEN_Q` | `(q, r + (q + (q & 1)) / 2)` | `(col, row - (col + (col & 1)) / 2)` |

Offset coordinates are only meant for the border with a `TileMapLayer`: distances and neighbors
are not simple in them, which is why the module works in axial coordinates.

### Pixels (`HexLayout`)

`HexLayout` converts between cells and pixel positions for a given `orientation`, `cell_size` (the
width and height of a cell, in pixels) and `origin` (the pixel position of the center of cell
`(0, 0)`). With `w, h = cell_size`:

| Orientation | `cell_to_pixel(q, r)` | `pixel_to_cell(x, y)`, before `cube_round` |
|---|---|---|
| `POINTY` | `x = w (q + r / 2)`, `y = 0.75 h r` | `r = y / 0.75h`, `q = x / w - r / 2` |
| `FLAT` | `x = 0.75 w q`, `y = h (q / 2 + r)` | `q = x / 0.75w`, `r = y / h - q / 2` |

(`x` and `y` are measured from `origin`.) With `origin = cell_size / 2`, `cell_to_pixel` gives the
same positions as `TileMapLayer.map_to_local()` with the *Stairs Right* (pointy) and *Stairs Down*
(flat) layouts, where Godot's cells are exactly the axial cells. The tests check it.

## Class reference

### `HexCoords` (`RefCounted`, static functions only)

Stateless computations on cells, with no grid and no visual.

| Function | Returns |
|---|---|
| `to_cube(cell)`, `from_cube(cube)` | Conversions axial ↔ cube |
| `distance(a, b)` | Number of steps between two cells |
| `direction(index)` | Direction vector; the index wraps around |
| `neighbor(cell, index)`, `neighbors(cell)` | One neighbor, or the 6 neighbors in direction order |
| `to_offset(cell, layout)`, `from_offset(offset, layout)` | Conversions axial ↔ offset |
| `cube_round(fractional)` | Nearest cell to fractional axial coordinates |
| `cells_in_range(center, radius)` | Cells at distance ≤ radius: `3N(N + 1) + 1` cells |
| `ring(center, radius)` | Cells at distance exactly radius: `6N` cells, `[center]` for 0 |
| `spiral(center, radius)` | Same cells as `cells_in_range`, center first, then ring by ring |
| `line(a, b)` | `distance + 1` cells from `a` to `b`, each one a neighbor of the previous one |
| `parallelogram(origin, size)` | `size.x * size.y` cells |
| `triangle_up(origin, size)`, `triangle_down(origin, size)` | `size (size + 1) / 2` cells |
| `rectangle(origin, size, layout)` | A rectangle on screen, defined in offset coordinates |

Details worth knowing:
- `line` nudges both ends by the same tiny offset `(1e-6, 2e-6)` before interpolating, so a point
  exactly on the edge between two cells is always rounded to the same side.
- `ring` starts at `center + direction(4) * radius` and walks `radius` steps in each direction 0
  to 5.
- The shapes return cells column by column (`q` then `r`), except `rectangle`, which goes row by
  row. `rectangle` takes its `origin` in offset coordinates, so the rectangle keeps its shape
  whatever the parity of its first row or column.
- Range, ring, spiral and line ignore any grid: they may return missing cells.

### `HexGrid` (`Resource`)

Stores one value per cell and runs the searches.

| Method | Behavior |
|---|---|
| `set_cell(cell, value)` | Adds or replaces. `null` is refused. Emits nothing if the value is equal. |
| `get_cell(cell, default = null)` | The value, or `default` if the cell is missing (no error) |
| `has_cell(cell)` | Whether the cell is present |
| `erase_cell(cell)` | Removes the cell; returns whether it was present |
| `get_cells()` | A new array of the present cells, in no guaranteed order |
| `get_cell_count()` | Number of present cells |
| `clear()` | Removes every cell |
| `get_neighbors(cell)` | The neighbors present in the grid, in direction order; `cell` may be missing |
| `breadth_first_search(start, cost, max_steps)` | See [Search algorithms](#search-algorithms) |
| `dijkstra(start, cost, max_cost)` | |
| `greedy_best_first_search(start, goal, cost)` | |
| `a_star(start, goal, cost)` | |
| `reconstruct_path(came_from, destination)` (static) | Path from the start to `destination`, both included; empty if not reached |

**Storage.** The cells live in `_grid: Dictionary[Vector2i, Variant]`, marked `@export_storage`:
saved in the `.tres` file but hidden from the inspector. A map is meant to be painted in a
`TileMapLayer` or generated, not edited cell by cell in the inspector.

**Equality.** In Godot 4, `==` between incompatible types (`"Test"` and `10`) is an error, not
`false`. `set_cell` therefore compares the types (`typeof`) before the values. As a result, going
from `0` to `0.0`, or from `0` to `false`, changes the type and counts as a change. For an `Array`
or a `Dictionary`, `==` compares the content.

### `HexSearchResult` (`RefCounted`)

What `dijkstra` and `a_star` return:

| Member | Content |
|---|---|
| `came_from: Dictionary[Vector2i, Vector2i]` | Each reached cell, mapped to the cell it was reached from. The start is mapped to itself. |
| `cost_so_far: Dictionary[Vector2i, float]` | Each reached cell, mapped to its total cost from the start. The start costs 0. |
| `is_in_error: Array[Vector2i]` | The cells not reached because their cost is negative, each listed once. |

`breadth_first_search` and `greedy_best_first_search` only compute `came_from`, and return it
directly as a dictionary.

### `HexLayout` (`Resource`)

| Member | Role |
|---|---|
| `orientation: ORIENTATION` | `POINTY` or `FLAT` |
| `cell_size: Vector2` | Width and height of a cell, in pixels (default `56 × 64`) |
| `origin: Vector2` | Pixel position of the center of cell `(0, 0)` |
| `cell_to_pixel(cell)` | Center of the cell, in pixels |
| `pixel_to_cell(pixel)` | Cell containing the pixel, through `HexCoords.cube_round` |

Being a `Resource`, a layout can be saved as a `.tres` file and shared between nodes.

## Search algorithms

### The cost function

The algorithms that depend on the terrain take a `Callable`, `func(cell: Vector2i) -> float`: the
cost of **entering** the cell. The module never reads the value of a cell itself, so the rules stay
in the game: one cost function per type of unit, on the same grid. Without a function, entering a
cell costs 1.

| Cost | Meaning |
|---|---|
| `INF` | The cell is blocked |
| `0` or more | The cost of entering the cell (0 is valid in `dijkstra`) |
| Negative | An error: reported once per cell, the cell is blocked and listed in `is_in_error` |

The cost of the start cell is never counted: the unit is already there. `breadth_first_search` and
`greedy_best_first_search` only look at `INF`: every other cell counts as one step.

All the searches only reach cells present in the grid (through `get_neighbors`). The start (and the
goal, for `greedy_best_first_search` and `a_star`) must be present, otherwise the search reports an
error and returns an empty result.

### The four searches

All of them keep a **border**: the cells seen but not explored yet. They differ by the cell they
explore next.

| Search | Next cell explored | Stops | Result |
|---|---|---|---|
| `breadth_first_search` | The oldest of the border (a queue) | When the border is empty, or at `max_steps` steps | `came_from` |
| `dijkstra` | The lowest `cost_so_far` | When the border is empty; cells over `max_cost` are skipped | `HexSearchResult` |
| `greedy_best_first_search` | The closest to the goal (`distance`) | As soon as the goal is explored | `came_from` |
| `a_star` | The lowest `cost_so_far + distance(cell, goal)` | As soon as the goal is explored | `HexSearchResult` |

- **`breadth_first_search`** reaches every cell by the fewest steps. `max_steps = -1` means no
  limit; lower is an error.
- **`dijkstra`** finds the cheapest cost to every reachable cell. `max_cost` is a budget: a cell is
  reached if its total cost is lower than or equal to it (`INF`, the default, means no limit; a
  negative budget is an error). A cell is updated when a cheaper path to it is found.
- **`greedy_best_first_search`** heads straight for the goal. It is fast, but its path is neither
  the shortest nor the cheapest for sure.
- **`a_star`** finds the cheapest path to the goal. Its heuristic, `distance(cell, goal)`, counts
  one per step: it never overestimates the remaining cost **only if entering any cell costs at
  least 1**. With cheaper cells, the result is still a valid path, but maybe not the cheapest: use
  `dijkstra` then.

`reconstruct_path` walks `came_from` back from the destination until it finds the cell mapped to
itself (the start), then reverses the path. A single `dijkstra` result can give the paths to all
the reached cells.

## Signals

| Signal | When |
|---|---|
| `cell_changed(cell: Vector2i)` | After a cell is added, modified or removed. Read the new value with `get_cell`: `null` means removed. |
| `changed` (from `Resource`) | Once per operation that changes the grid |

When they are emitted:

| Call | `cell_changed` | `changed` |
|---|---|---|
| `set_cell` on a missing cell, or with a different value | once | once |
| `set_cell` with an equal value, or with `null` (refused) | — | — |
| `erase_cell` on a present cell | once | once |
| `erase_cell` on a missing cell | — | — |
| `clear` on a non-empty grid | once per removed cell | once |

Design choices:
- **One signal with the cell only.** A listener always does the same thing: read the cell again
  and redraw or erase it. Three signals (added, removed, modified) would need three connections,
  and the new value is one `get_cell` away.
- **Nothing for an equal value**, so a loop that rewrites the whole map does not redraw it.
- **`changed`** lets an object that does not know `HexGrid` (a minimap, an "unsaved" marker) listen
  to any `Resource`. It is emitted once per operation, so a `clear` does not trigger as many
  redraws as there are cells.
- Modifying a value in place does not go through `set_cell`: nothing is emitted.

## Error handling

The module does not stop the game on a wrong argument. Each method:
1. reports the problem with `push_error`, in the form `Class.method : description.`;
2. returns a harmless value and changes nothing: an empty array or dictionary, an empty
   `HexSearchResult`, `Vector2i.ZERO`, `Vector2.ZERO`.

The `##` documentation of each method lists its errors. The tests check both the message (GUT's
`assert_push_error`) and the returned value.

## Performance

The algorithms favor simple, readable code over raw speed:
- the border of `dijkstra`, `a_star` and `greedy_best_first_search` is an array, scanned entirely
  to find the next cell: exploring `n` cells costs about `O(n²)`, instead of `O(n log n)` with a
  priority queue;
- `border.has(neighbor)` is a linear search too;
- `clear` builds the list of cells before emptying the grid, to emit their signals (`O(n)`).

This is fast enough for the maps of a turn-based game (hundreds to a few thousand cells). For very
large maps or searches every frame, limit the search (`max_cost`, `max_steps`) or reuse one
`dijkstra` result for several paths.

## Project layout

```
addons/hex_grid/        The module: the only folder to copy into a game
  hex_coords.gd           HexCoords
  hex_grid.gd             HexGrid
  hex_layout.gd           HexLayout
  hex_search_result.gd    HexSearchResult
  icon.svg, LICENSE
addons/gut/             GUT 9.5.0, the test framework (development only)
tests/                  The GUT tests of the module
exemples/               Five example scenes sharing one script (exemples/shared/)
assets/                 Tiles and unit sprites of the examples
docs/                   These guides
run_test.sh             Lint, format check and tests
format.sh               Formats the code with gdformat
.githooks/pre-commit    Runs run_test.sh before each commit
```

## Tests and code quality

- **Framework:** [GUT](https://github.com/bitwes/Gut) 9.5.0, the version for Godot 4.5, installed
  in `addons/gut/`. One test file per subject in `tests/`: coordinates, shapes, grid, layout and
  each search algorithm. Many tests are parameterized (`use_parameters`), to check a list of
  cases with a single test.
- **Run everything:** `./run_test.sh`. It runs `gdlint` and `gdformat --check` on the module, the
  tests and the examples, then the GUT tests headless. Both steps always run; the script fails if
  one of them fails. Arguments are passed to GUT, for example
  `./run_test.sh -gunit_test_name=distance`.
- **Format:** `./format.sh` formats the code with `gdformat` (`./format.sh --diff` to preview).
- **Lint and format tools:** [gdtoolkit](https://github.com/Scony/godot-gdscript-toolkit) 4.x
  (`pipx install "gdtoolkit==4.*"`). Lines are at most 100 columns.
- **Before each commit:** the hook `.githooks/pre-commit` runs `./run_test.sh` and cancels the
  commit if it fails. Enable it once per clone with `git config core.hooksPath .githooks`; skip it
  exceptionally with `git commit --no-verify`.
