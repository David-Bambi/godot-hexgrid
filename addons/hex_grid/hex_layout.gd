@icon("res://addons/hex_grid/icon.svg")
class_name HexLayout
extends Resource

## Converts between cells and pixel positions, for a given orientation, cell size and origin.

## Hexagon orientation: [code]POINTY[/code] has a point on top (horizontal rows),
## [code]FLAT[/code] has a flat side on top (vertical columns).
enum ORIENTATION { POINTY, FLAT }

## Orientation of the hexagons.
@export var orientation: ORIENTATION
## Width and height of a cell, in pixels.
@export var cell_size: Vector2 = Vector2(56, 64)
## Pixel position of the center of the cell [code](0, 0)[/code].
@export var origin: Vector2


## Returns the pixel position of the center of [param cell]. Reports an error and returns
## [code]Vector2.ZERO[/code] if [member orientation] is invalid.
func cell_to_pixel(cell: Vector2i) -> Vector2:
	var x: float
	var y: float

	if orientation == ORIENTATION.POINTY:
		x = cell_size.x * (cell.x + cell.y / 2.0)
		y = 0.75 * cell_size.y * cell.y
	elif orientation == ORIENTATION.FLAT:
		x = 0.75 * cell_size.x * cell.x
		y = cell_size.y * (cell.x / 2.0 + cell.y)
	else:
		push_error("HexLayout.cell_to_pixel : Orientation %s invalid." % orientation)
		return Vector2.ZERO

	return Vector2(x, y) + origin


## Returns the cell that contains [param pixel], using [method HexCoords.cube_round]. Reports an
## error and returns [code]Vector2i.ZERO[/code] if [member orientation] is invalid.
func pixel_to_cell(pixel: Vector2) -> Vector2i:
	var p: Vector2 = pixel - origin

	var q: float
	var r: float

	if orientation == ORIENTATION.POINTY:
		r = p.y / (0.75 * cell_size.y)
		q = (p.x / cell_size.x) - (r / 2.0)
	elif orientation == ORIENTATION.FLAT:
		q = p.x / (0.75 * cell_size.x)
		r = (p.y / cell_size.y) - (q / 2.0)
	else:
		push_error("HexLayout.pixel_to_cell : Orientation %s invalid." % orientation)
		return Vector2i.ZERO

	return HexCoords.cube_round(Vector2(q, r))
