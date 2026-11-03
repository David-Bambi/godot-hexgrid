# HexGrid

*[Version française](README.fr.md)*

A Godot 4.5 module for hexagonal grids: coordinates, one value per cell, and pathfinding.
**The logic does not depend on the visual**: display the grid with a `TileMapLayer`, `Polygon2D`
nodes, `_draw()`, 3D… or not at all (server, AI, tests).

## Features

- **Coordinates** (`HexCoords`): axial and cube coordinates, distance, neighbors, range, ring,
  spiral, line, and conversions to the four offset layouts of a Godot `TileMapLayer`.
- **Map shapes**: hexagon, parallelogram, triangles, rectangle.
- **Storage** (`HexGrid`): one value of any type per cell, in a `Resource` that can be saved as a
  `.tres` file, with a `cell_changed` signal to keep the visual up to date.
- **Searches**: breadth-first search, Dijkstra with a movement budget, greedy best-first search and
  A*, with a cost function per unit type.
- **Pixels** (`HexLayout`): conversions between cells and pixel positions, pointy or flat top.

## Installation

Copy the `addons/hex_grid/` folder into the `addons/` folder of your Godot 4.5 project. There is no
plugin to enable: the classes are available as soon as Godot has imported the folder.

## Quick start

```gdscript
var grid := HexGrid.new()
for cell in HexCoords.cells_in_range(Vector2i.ZERO, 5):   # a hexagonal map of radius 5
	grid.set_cell(cell, grass)
grid.set_cell(Vector2i(2, -1), mountain)

# Cost of entering a cell; INF blocks it.
var cost := func(cell: Vector2i) -> float:
	var terrain: Terrain = grid.get_cell(cell)
	return terrain.move_cost if terrain.walkable else INF

# Every cell a unit can reach with 4 movement points.
var area: HexSearchResult = grid.dijkstra(Vector2i.ZERO, cost, 4.0)

# The cheapest path between two cells.
var result: HexSearchResult = grid.a_star(Vector2i(-3, 0), Vector2i(3, 0), cost)
var path: Array[Vector2i] = HexGrid.reconstruct_path(result.came_from, Vector2i(3, 0))
```

Here, `Terrain`, `grass` and `mountain` belong to your game: the module never reads the values it
stores.

## Examples

The `exemples/` folder holds five scenes that share **the same script**: flat-top and pointy-top
hexagons in the *Stacked* and *Stacked Offset* layouts, and a perspective map. Only the map, the
`TileSet` and one setting change. Select a unit to see its movement area, its range and the path to
the cell under the mouse.

## Documentation

- [User guide](docs/user-guide.md): install the module, build a grid, display it, use the
  algorithms.
- [Technical guide](docs/technical-guide.md): architecture, coordinate systems, class reference,
  algorithms, tests.
- In Godot, the help (F1) documents every class and method.

## Development

- `./run_test.sh` runs `gdlint`, `gdformat --check` and the [GUT](https://github.com/bitwes/Gut)
  tests headless. It needs [gdtoolkit](https://github.com/Scony/godot-gdscript-toolkit) 4.x
  (`pipx install "gdtoolkit==4.*"`).
- `./format.sh` formats the code with `gdformat`.
- A Git hook runs `./run_test.sh` before each commit. Enable it once per clone:
  `git config core.hooksPath .githooks`.

## Use of AI

This project was made with the help of an AI assistant, Claude (Anthropic), through Claude Code,
in October and November 2026. The table below shows how much each part relies on it.

- 🤖 **AI-generated**: the AI produced the content; I directed it and reviewed it.
- 🤝 **AI-assisted**: I did the work; the AI proposed, explained, reviewed or fixed.
- ✋ **No AI**: done entirely by me.

| Area | Level | In practice |
|---|---|---|
| Project management | 🤖 AI-generated | Versions, tasks and follow-up |
| Design | 🤝 AI-assisted | The AI proposes options, I make the decisions |
| Module code | 🤝 AI-assisted | Written by hand; the AI explained, reviewed and fixed a few bugs |
| Code comments | 🤝 AI-assisted | Written by me, corrected and translated by the AI |
| Tests | 🤝 AI-assisted | Written by me, with assistance |
| Examples | 🤝 AI-assisted | Example script written by me and fixed with the AI; camera written by the AI |
| Graphic assets | 🤖 AI-generated | Tiles, effects and unit sprites |
| Guides and README | 🤖 AI-generated | Written by the AI, reviewed by me |
| Tooling (test script, Git hook) | 🤖 AI-generated | Reviewed by me |
| Versioning and releases | 🤖 AI-generated | Git history, tags, GitHub releases and publication |

## License

[MIT](LICENSE) © 2026 David Boivin
