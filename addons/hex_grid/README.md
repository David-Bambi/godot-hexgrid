# HexGrid

A Godot 4.5 module for hexagonal grids: coordinates, one value per cell, and pathfinding. The logic
does not depend on the visual: display the grid with a `TileMapLayer`, `Polygon2D` nodes, `_draw()`,
3D… or not at all.

## Classes

- `HexCoords`: axial coordinates, distance, neighbors, range, ring, spiral, line, map shapes, and
  conversions to the offset coordinates of a `TileMapLayer`.
- `HexGrid`: a `Resource` that stores one value per cell, with a `cell_changed` signal, and runs the
  searches: breadth-first, Dijkstra with a movement budget, greedy best-first and A*.
- `HexSearchResult`: the result of `dijkstra` and `a_star`.
- `HexLayout`: conversions between cells and pixel positions.

## Installation

Copy this `hex_grid/` folder into the `addons/` folder of your project. There is no plugin to
enable: the classes are available as soon as Godot has imported the folder.

## Documentation

Guides, examples and source: https://github.com/David-Bambi/godot-hexgrid

License: MIT (see `LICENSE`).
