class_name UnitType
extends Resource

## Type of unit: the data shared by every unit of this type. It does not change during the game.

## Displayed name of the unit type.
@export var display_name: String

## Sprite of the unit.
@export var texture: Texture2D

## Movement budget: the total terrain cost the unit can spend in one move.
@export var unit_move: int = 3

## Range, in cells. The terrain does not matter.
@export var unit_range: int = 1
