class_name Terrain
extends Resource

## Type of terrain of a cell: its name and how units move through it. Shared by every cell of
## this terrain.

## Displayed name of the terrain.
@export var display_name: String

## Cost of entering a cell of this terrain.
@export var move_cost: float = 1.0

## If false, the cell blocks movement.
@export var walkable: bool = true
