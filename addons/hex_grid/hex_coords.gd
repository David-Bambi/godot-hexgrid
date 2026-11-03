@icon("res://addons/hex_grid/icon.svg")
class_name HexCoords
extends RefCounted

## Computations on axial hexagonal coordinates, stateless, with no grid and no visuals.
##
## A cell is a [Vector2i] [code](q, r)[/code]. The cube coordinate [code]s[/code] equals
## [code]-q - r[/code] and is not stored.
## [br][br]
## Directions, counterclockwise:
## [codeblock]
## 0 : (+1,  0)    1 : (+1, -1)    2 : ( 0, -1)
## 3 : (-1,  0)    4 : (-1, +1)    5 : ( 0, +1)
## [/codeblock]
##
## @tutorial(Red Blob Games, Hexagonal Grids): https://www.redblobgames.com/grids/hexagons/

## Layout of offset coordinates [code](col, row)[/code]: which rows or columns are shifted
## by half a cell.
## [br]- [code]ODD_R[/code]: pointy top, odd rows shifted right (Godot: Stacked).
## [br]- [code]EVEN_R[/code]: pointy top, even rows shifted right (Godot: Stacked Offset).
## [br]- [code]ODD_Q[/code]: flat top, odd columns shifted down (Godot: Stacked).
## [br]- [code]EVEN_Q[/code]: flat top, even columns shifted down (Godot: Stacked Offset).
enum OffsetLayout { ODD_R, EVEN_R, ODD_Q, EVEN_Q }

# Direction vectors, in the order of the table in the class description.
static var _directions: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(1, -1),
	Vector2i(0, -1),
	Vector2i(-1, 0),
	Vector2i(-1, 1),
	Vector2i(0, 1)
]


## Converts an axial cell to cube coordinates [code](q, r, -q - r)[/code].
static func to_cube(axial_coord: Vector2i) -> Vector3i:
	return Vector3i(axial_coord.x, axial_coord.y, -axial_coord.x - axial_coord.y)


## Converts cube coordinates to an axial cell. Reports an error and returns
## [code]Vector2i.ZERO[/code] if [code]q + r + s[/code] is not 0.
static func from_cube(cube_coord: Vector3i) -> Vector2i:
	if cube_coord.x + cube_coord.y + cube_coord.z == 0:
		return Vector2i(cube_coord.x, cube_coord.y)

	push_error("HexCoords.from_cube : q + r + s != 0.")
	return Vector2i.ZERO


## Returns the number of steps between two cells, ignoring obstacles:
## [code](|Δq| + |Δr| + |Δq + Δr|) / 2[/code].
static func distance(origin: Vector2i, destination: Vector2i) -> int:
	var delta_q: int = destination.x - origin.x
	var delta_r: int = destination.y - origin.y

	return (absi(delta_q) + absi(delta_r) + absi(delta_q + delta_r)) / 2


## Returns the vector of direction [param index]. The index wraps around: 6 gives 0, -1 gives 5.
static func direction(index: int) -> Vector2i:
	return _directions[wrapi(index, 0, 6)]


## Returns the neighboring cell of [param coordinate] in direction [param index].
static func neighbor(coordinate: Vector2i, index: int) -> Vector2i:
	return coordinate + direction(index)


## Returns the 6 neighboring cells of [param coordinate], in direction order.
static func neighbors(coordinate: Vector2i) -> Array[Vector2i]:
	return [
		coordinate + direction(0),
		coordinate + direction(1),
		coordinate + direction(2),
		coordinate + direction(3),
		coordinate + direction(4),
		coordinate + direction(5)
	]


## Converts an axial cell to offset coordinates [code](col, row)[/code] in [param layout].
## Reports an error and returns [code]Vector2i.ZERO[/code] if [param layout] is not a value of
## [enum OffsetLayout].
static func to_offset(axial: Vector2i, layout: OffsetLayout) -> Vector2i:
	match layout:
		OffsetLayout.ODD_R:
			return Vector2i(axial.x + (axial.y - (axial.y & 1)) / 2, axial.y)
		OffsetLayout.EVEN_R:
			return Vector2i(axial.x + (axial.y + (axial.y & 1)) / 2, axial.y)
		OffsetLayout.ODD_Q:
			return Vector2i(axial.x, axial.y + (axial.x - (axial.x & 1)) / 2)
		OffsetLayout.EVEN_Q:
			return Vector2i(axial.x, axial.y + (axial.x + (axial.x & 1)) / 2)
		_:
			push_error("HexCoords.to_offset : Offset layout %s invalid." % layout)
			return Vector2i.ZERO


## Converts offset coordinates [code](col, row)[/code] in [param layout] to an axial cell.
## Reports an error and returns [code]Vector2i.ZERO[/code] if [param layout] is not a value of
## [enum OffsetLayout].
static func from_offset(offset: Vector2i, layout: OffsetLayout) -> Vector2i:
	match layout:
		OffsetLayout.ODD_R:
			return Vector2i(offset.x - (offset.y - (offset.y & 1)) / 2, offset.y)
		OffsetLayout.EVEN_R:
			return Vector2i(offset.x - (offset.y + (offset.y & 1)) / 2, offset.y)
		OffsetLayout.ODD_Q:
			return Vector2i(offset.x, offset.y - (offset.x - (offset.x & 1)) / 2)
		OffsetLayout.EVEN_Q:
			return Vector2i(offset.x, offset.y - (offset.x + (offset.x & 1)) / 2)
		_:
			push_error("HexCoords.from_offset : Offset layout %s invalid." % layout)
			return Vector2i.ZERO


## Rounds fractional axial coordinates [code](q, r)[/code] to the nearest cell, using cube
## rounding. Used to convert a pixel to a cell and to draw a line.
static func cube_round(coordinate: Vector2) -> Vector2i:
	var s: float = -coordinate.x - coordinate.y

	var q_rounded: int = roundi(coordinate.x)
	var r_rounded: int = roundi(coordinate.y)
	var s_rounded: int = roundi(s)

	# The result is already a valid cell: q + r + s = 0.
	if (q_rounded + r_rounded + s_rounded) == 0:
		return from_cube(Vector3i(q_rounded, r_rounded, s_rounded))

	# If q + r + s != 0, one of the numbers was rounded the wrong way: it is the one with the
	# largest rounding error. Recompute it from the two others.

	var delta_q: float = absf(q_rounded - coordinate.x)
	var delta_r: float = absf(r_rounded - coordinate.y)
	var delta_s: float = absf(s_rounded - s)

	if delta_q > delta_r and delta_q > delta_s:
		q_rounded = -r_rounded - s_rounded
	elif delta_r > delta_s:
		r_rounded = -q_rounded - s_rounded
	else:
		s_rounded = -q_rounded - r_rounded

	return from_cube(Vector3i(q_rounded, r_rounded, s_rounded))


## Returns the cells at a distance of [param radius] or less from [param center]
## ([code]3N(N + 1) + 1[/code] cells for a radius N), column by column: [code]q[/code] increasing,
## then [code]r[/code] increasing.
## Reports an error and returns an empty array if [param radius] is negative.
static func cells_in_range(center: Vector2i, radius: int) -> Array[Vector2i]:
	if radius < 0:
		push_error("HexCoords.cells_in_range : radius %d must not be negative." % radius)
		return []

	var cells: Array[Vector2i] = []

	for q in range(-radius, radius + 1):
		for r in range(max(-radius, -q - radius), min(radius, -q + radius) + 1):
			cells.append(center + Vector2i(q, r))

	return cells


## Returns the same cells as [method cells_in_range], from the center outwards: [param center],
## then the rings of radius 1 to [param radius] (see [method ring]). Reports an error and returns an
## empty array if [param radius] is negative.
static func spiral(center: Vector2i, radius: int) -> Array[Vector2i]:
	if radius < 0:
		push_error("HexCoords.spiral : radius %d must not be negative." % radius)
		return []

	var cells: Array[Vector2i] = []

	for k in range(radius + 1):
		cells.append_array(ring(center, k))

	return cells


## Returns the cells at a distance of exactly [param radius] from [param center] ([code]6N[/code]
## cells for a radius N), starting at the corner [code]center + direction(4) * radius[/code], then
## [param radius] steps in each direction 0 to 5. Returns [code][center][/code] if [param radius]
## is 0. Reports an error and returns an empty array if [param radius] is negative.
static func ring(center: Vector2i, radius: int) -> Array[Vector2i]:
	if radius < 0:
		push_error("HexCoords.ring : radius %d must not be negative." % radius)
		return []

	var cells: Array[Vector2i] = []
	var cell: Vector2i = center + _directions[4] * radius

	if radius == 0:
		cells.append(cell)
		return cells

	for i in range(6):
		for n in range(radius):
			cells.append(cell)
			cell = neighbor(cell, i)

	return cells


## Returns the cells crossed by the segment from [param origin] to [param destination], both
## included, in order: [code]distance + 1[/code] cells, each one a neighbor of the previous one.
## Each point of the segment is rounded with [method cube_round]. Returns [code][origin][/code]
## if [param origin] and [param destination] are the same cell.
static func line(origin: Vector2i, destination: Vector2i) -> Array[Vector2i]:
	var dist: int = distance(origin, destination)
	var cells: Array[Vector2i] = []

	if dist == 0:
		cells.append(origin)
		return cells

	# Both ends are nudged by the same tiny offset: a point exactly on an edge between two
	# cells is then always rounded to the same side.
	var origin_epsilon: Vector2 = Vector2(origin) + Vector2(1e-6, 2e-6)
	var destination_epsilon: Vector2 = Vector2(destination) + Vector2(1e-6, 2e-6)

	for i in range(dist + 1):
		cells.append(cube_round(origin_epsilon.lerp(destination_epsilon, float(i) / dist)))

	return cells


## Returns the cells of a parallelogram with [param origin] as its corner:
## [code]origin + (q, r)[/code] for [code]q[/code] from 0 to [code]size.x - 1[/code] and
## [code]r[/code] from 0 to [code]size.y - 1[/code] ([code]size.x * size.y[/code] cells), column
## by column: [code]q[/code] increasing, then [code]r[/code] increasing.
## Returns an empty array if [code]size.x[/code] or [code]size.y[/code] is 0. Reports an error and
## returns an empty array if one of them is negative.
static func parallelogram(origin: Vector2i, size: Vector2i) -> Array[Vector2i]:
	if size.x < 0 or size.y < 0:
		push_error("HexCoords.parallelogram : size %s must not be negative." % size)
		return []

	var para: Array[Vector2i] = []

	for q in range(size.x):
		for r in range(size.y):
			para.append(Vector2i(q, r) + origin)

	return para


## Returns the cells of a triangle pointing down, with [param origin] as its corner and
## [param size] cells per side: [code]origin + (q, r)[/code] for [code]q[/code] from 0 to
## [code]size - 1[/code] and [code]r[/code] from 0 to [code]size - 1 - q[/code]
## ([code]size(size + 1) / 2[/code] cells), column by column: [code]q[/code] increasing, then
## [code]r[/code] increasing.
## Returns an empty array if [param size] is 0. Reports an error and returns an empty array if
## [param size] is negative.
static func triangle_down(origin: Vector2i, size: int) -> Array[Vector2i]:
	if size < 0:
		push_error("HexCoords.triangle_down : size %d must not be negative." % size)
		return []

	var triangle: Array[Vector2i] = []

	for q in range(size):
		for r in range(size - q):
			triangle.append(Vector2i(q, r) + origin)

	return triangle


## Returns the cells of a triangle pointing up, with [param origin] as its corner and
## [param size] cells per side: [code]origin + (q, r)[/code] for [code]q[/code] from 0 to
## [code]size - 1[/code] and [code]r[/code] from [code]size - 1 - q[/code] to [code]size - 1[/code]
## ([code]size(size + 1) / 2[/code] cells), column by column: [code]q[/code] increasing, then
## [code]r[/code] increasing.
## Returns an empty array if [param size] is 0. Reports an error and returns an empty array if
## [param size] is negative.
static func triangle_up(origin: Vector2i, size: int) -> Array[Vector2i]:
	if size < 0:
		push_error("HexCoords.triangle_up : size %d must not be negative." % size)
		return []

	var triangle: Array[Vector2i] = []

	for q in range(size):
		for r in range(size - 1 - q, size):
			triangle.append(Vector2i(q, r) + origin)

	return triangle


## Returns the cells of a rectangle in offset coordinates [code](col, row)[/code] of
## [param layout], converted to axial cells with [method from_offset]:
## [code]origin + (col, row)[/code] for [code]col[/code] from 0 to [code]size.x - 1[/code] and
## [code]row[/code] from 0 to [code]size.y - 1[/code] ([code]size.x * size.y[/code] cells), row by
## row: [code]row[/code] increasing, then [code]col[/code] increasing. [param origin] is in offset
## coordinates too, so the rectangle keeps its shape whatever the parity of its first row or column.
## Returns an empty array if [code]size.x[/code] or [code]size.y[/code] is 0. Reports an error and
## returns an empty array if one of them is negative.
static func rectangle(origin: Vector2i, size: Vector2i, layout: OffsetLayout) -> Array[Vector2i]:
	if size.x < 0 or size.y < 0:
		push_error("HexCoords.rectangle : size %s must not be negative." % size)
		return []

	var rect: Array[Vector2i] = []

	for row in range(size.y):
		for col in range(size.x):
			rect.append(from_offset(Vector2i(col, row) + origin, layout))

	return rect
