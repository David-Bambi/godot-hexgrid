@icon("res://addons/hex_grid/icon.svg")
class_name HexSearchResult
extends RefCounted

## Result of a search on a [HexGrid] (see [method HexGrid.dijkstra]).

## Each reached cell, mapped to the cell it was reached from. The start is mapped to itself.
## Use [method HexGrid.reconstruct_path] to get the path to a reached cell.
var came_from: Dictionary[Vector2i, Vector2i] = {}

## Each reached cell, mapped to its total cost from the start. The start costs 0.
var cost_so_far: Dictionary[Vector2i, float] = {}

## The cells that were not reached because their cost is negative, each one listed once.
var is_in_error: Array[Vector2i] = []
