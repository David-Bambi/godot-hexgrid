extends GutTest

# In cube coordinate q + r + s = 0
# In axial q + r = -s or -q + -r = s
# Invalid cube coordinate q + r + s != 0
# Distance axial coordinate = (|Δq| + |Δr| + |Δq + Δr|) / 2

var axial_to_cube_cases: Array = (
	ParameterFactory
	. named_parameters(
		["axial", "cube"],
		[
			[Vector2i(0, 0), Vector3i(0, 0, 0)],
			[Vector2i(2, 1), Vector3i(2, 1, -3)],
			[Vector2i(-3, 2), Vector3i(-3, 2, 1)],
		]
	)
)

var from_cube_cases: Array = (
	ParameterFactory
	. named_parameters(
		["cube", "axial"],
		[
			[Vector3i(0, 0, 0), Vector2i(0, 0)],
			[Vector3i(2, 1, -3), Vector2i(2, 1)],
			[Vector3i(-3, 2, 1), Vector2i(-3, 2)],
		]
	)
)

var from_to_cube_cases: Array = (
	ParameterFactory
	. named_parameters(
		["coordinate"],
		[
			[Vector2i(0, 0)],
			[Vector2i(5, 7)],
			[Vector2i(-4, 2)],
			[Vector2i(3, -8)],
		]
	)
)

var from_invalid_cube_cases: Array = ParameterFactory.named_parameters(
	["cube"], [[Vector3i(0, 0, 1)], [Vector3i(2, 1, 5)]]
)

var distance_cases: Array = ParameterFactory.named_parameters(
	["origin", "destination", "distance"],
	[
		[Vector2i(0, 0), Vector2i(2, 1), 3],
		[Vector2i(0, -2), Vector2i(2, -3), 2],
		[Vector2i(0, 0), Vector2i(0, 0), 0],
		[Vector2i(2, -1), Vector2i(2, 1), 2],
		[Vector2i(-3, 3), Vector2i(3, -3), 6],
		[Vector2i(3, -3), Vector2i(-3, 3), 6],
		[Vector2i(0, 0), Vector2i(1, -1), 1]
	]
)

var directions_cases: Array = ParameterFactory.named_parameters(
	["index", "direction_coord", "opposite_coord"],
	[
		[0, Vector2i(1, 0), Vector2i(-1, 0)],
		[1, Vector2i(1, -1), Vector2i(-1, 1)],
		[2, Vector2i(0, -1), Vector2i(0, 1)],
		[3, Vector2i(-1, 0), Vector2i(1, 0)],
		[4, Vector2i(-1, 1), Vector2i(1, -1)],
		[5, Vector2i(0, 1), Vector2i(0, -1)]
	]
)

var neighbor_cases: Array = ParameterFactory.named_parameters(
	["coordinate", "index", "neighbor"],
	[
		[Vector2i(1, -1), 0, Vector2i(2, -1)],
		[Vector2i(1, -1), 1, Vector2i(2, -2)],
		[Vector2i(1, -1), 2, Vector2i(1, -2)],
		[Vector2i(1, -1), 3, Vector2i(0, -1)],
		[Vector2i(1, -1), 4, Vector2i(0, 0)],
		[Vector2i(1, -1), 5, Vector2i(1, 0)],
		[Vector2i(1, -1), 6, Vector2i(2, -1)],  # Posmod
		[Vector2i(1, -1), -1, Vector2i(1, 0)]
	]
)

var offset_axial_odd_r_cases: Array = ParameterFactory.named_parameters(
	["axial", "offset"],
	[
		[Vector2i(0, 0), Vector2i(0, 0)],
		[Vector2i(1, 2), Vector2i(2, 2)],
		[Vector2i(-4, -7), Vector2i(-8, -7)],
		[Vector2i(3, -4), Vector2i(1, -4)],
		[Vector2i(1, 1), Vector2i(1, 1)]
	]
)

var offset_axial_even_r_cases: Array = ParameterFactory.named_parameters(
	["axial", "offset"],
	[
		[Vector2i(0, 0), Vector2i(0, 0)],
		[Vector2i(1, 1), Vector2i(2, 1)],
		[Vector2i(-3, 7), Vector2i(1, 7)],
		[Vector2i(-5, -4), Vector2i(-7, -4)],
		[Vector2i(1, -1), Vector2i(1, -1)]
	]
)

var offset_axial_odd_q_cases: Array = ParameterFactory.named_parameters(
	["axial", "offset"],
	[
		[Vector2i(0, 0), Vector2i(0, 0)],
		[Vector2i(2, 3), Vector2i(2, 4)],
		[Vector2i(-1, 4), Vector2i(-1, 3)],
		[Vector2i(-6, 0), Vector2i(-6, -3)],
		[Vector2i(-1, 1), Vector2i(-1, 0)],
		[Vector2i(3, 1), Vector2i(3, 2)],
		[Vector2i(1, 1), Vector2i(1, 1)]
	]
)

var offset_axial_even_q_cases: Array = ParameterFactory.named_parameters(
	["axial", "offset"],
	[
		[Vector2i(0, 0), Vector2i(0, 0)],
		[Vector2i(2, 3), Vector2i(2, 4)],
		[Vector2i(-3, 3), Vector2i(-3, 2)],
		[Vector2i(-6, -4), Vector2i(-6, -7)],
		[Vector2i(-1, 0), Vector2i(-1, 0)],
		[Vector2i(3, 0), Vector2i(3, 2)],
		[Vector2i(1, 1), Vector2i(1, 2)]
	]
)

var round_cases: Array = ParameterFactory.named_parameters(
	["unrounded", "rounded"],
	[
		[Vector2(2.0, 1.0), Vector2i(2, 1)],
		[Vector2(1.473, 0.625), Vector2i(1, 1)],
		[Vector2(1.25, 0.804), Vector2i(1, 1)],
		[Vector2(-0.6, 0.3), Vector2i(0, 0)],
		[Vector2(-1.2, 2.1), Vector2i(-1, 2)]
	]
)


func test_coord_to_cube(p = use_parameters(axial_to_cube_cases)) -> void:
	# Given axial coordinate (q, r)
	var axial_coord: Vector2i = p.axial

	# When axial coordinate is converted to cube coordinate
	var cube_coord: Vector3i = HexCoords.to_cube(axial_coord)

	# Then q and r are kept and s = -q - r
	assert_eq(cube_coord, p.cube)


func test_coord_from_cube(p = use_parameters(from_cube_cases)) -> void:
	# Given cube coordinate (q, r, s)
	var cube_coord: Vector3i = p.cube

	# When cube coordinate is converted to axial coordinate
	var axial_coord: Vector2i = HexCoords.from_cube(cube_coord)

	# Then q and r are kept and s is dropped
	assert_eq(axial_coord, p.axial)


func test_coord_from_to_cube(p = use_parameters(from_to_cube_cases)) -> void:
	# Given an axial coordinate
	var axial_coord: Vector2i = p.coordinate

	# When coordinate is converted to cube and from cube
	var result: Vector2i = HexCoords.from_cube(HexCoords.to_cube(axial_coord))

	# Then the result must be the same as the initial coordinate
	assert_eq(result, axial_coord)


func test_coord_from_invalid_cube(p = use_parameters(from_invalid_cube_cases)) -> void:
	# Given invalid cube coordinate (q, r, s)
	var cube_coord: Vector3i = p.cube

	# When invalid cube coordinate is converted to axial coordinate
	var axial_coord: Vector2i = HexCoords.from_cube(cube_coord)

	# Then an error is pushed because q + r + s must equal 0 and the returned coordinate is
	# Vector.ZERO
	assert_push_error(1)
	assert_eq(axial_coord, Vector2i.ZERO)


func test_coord_distance(p = use_parameters(distance_cases)) -> void:
	# Given two coordinates origin and destination
	var origin: Vector2i = p.origin
	var destination: Vector2i = p.destination

	# When computing the distance from origin to destination
	var distance: int = HexCoords.distance(origin, destination)

	# Then the distance is the minimal number of steps between them
	assert_eq(distance, p.distance)


func test_coord_direction(p = use_parameters(directions_cases)) -> void:
	# Given a direction index
	var dir: int = p.index

	# When getting the direction and its opposite
	var direction_coord: Vector2i = HexCoords.direction(dir)
	var direction_add_coord: Vector2i = HexCoords.direction(dir + 6)
	var direction_sub_coord: Vector2i = HexCoords.direction(dir - 6)
	var opposite_add: Vector2i = HexCoords.direction(dir + 3)
	var opposite_sub: Vector2i = HexCoords.direction(dir - 3)

	# Then direction coordinate is as expected
	assert_eq(direction_coord, p.direction_coord)
	assert_eq(direction_add_coord, p.direction_coord)
	assert_eq(direction_sub_coord, p.direction_coord)
	assert_eq(opposite_add, p.opposite_coord)
	assert_eq(opposite_sub, p.opposite_coord)


func test_coord_neighbor(p = use_parameters(neighbor_cases)) -> void:
	# Given a coordinate and a direction
	var coordinate: Vector2i = p.coordinate
	var direction: int = p.index

	# When computing the neighbor at direction from the coordinate
	var neighbor: Vector2i = HexCoords.neighbor(coordinate, direction)

	# Then the coordinate of neighbor at the direction is as expected
	assert_eq(neighbor, p.neighbor)


func test_coord_neighbors() -> void:
	# Given a coordinate
	var coordinate: Vector2i = Vector2i(1, -1)

	# When getting the neighbors from the coordinate
	var neighbors: Array[Vector2i] = HexCoords.neighbors(coordinate)

	# Then the neighbors contains six coordinates in order
	assert_eq(neighbors.size(), 6)

	if neighbors.size() != 6:
		return

	assert_eq(neighbors[0], HexCoords.neighbor(coordinate, 0))
	assert_eq(neighbors[1], HexCoords.neighbor(coordinate, 1))
	assert_eq(neighbors[2], HexCoords.neighbor(coordinate, 2))
	assert_eq(neighbors[3], HexCoords.neighbor(coordinate, 3))
	assert_eq(neighbors[4], HexCoords.neighbor(coordinate, 4))
	assert_eq(neighbors[5], HexCoords.neighbor(coordinate, 5))


func test_coord_to_offset_odd_r(p = use_parameters(offset_axial_odd_r_cases)) -> void:
	# Given an axial coordinate
	var axial_coord: Vector2i = p.axial

	# When converted into offset coordinates with a layout ODD_R
	var offset_coord: Vector2i = HexCoords.to_offset(axial_coord, HexCoords.OffsetLayout.ODD_R)

	# Then the axial coordinates are converted to offset coordinates
	assert_eq(offset_coord, p.offset)


func test_coord_to_offset_even_r(p = use_parameters(offset_axial_even_r_cases)) -> void:
	# Given an axial coordinate
	var axial_coord: Vector2i = p.axial

	# When converted into offset coordinates with a layout EVEN_R
	var offset_coord: Vector2i = HexCoords.to_offset(axial_coord, HexCoords.OffsetLayout.EVEN_R)

	# Then the axial coordinates are converted to offset coordinates
	assert_eq(offset_coord, p.offset)


func test_coord_to_offset_odd_q(p = use_parameters(offset_axial_odd_q_cases)) -> void:
	# Given an axial coordinate
	var axial_coord: Vector2i = p.axial

	# When converted into offset coordinates with a layout ODD_Q
	var offset_coord: Vector2i = HexCoords.to_offset(axial_coord, HexCoords.OffsetLayout.ODD_Q)

	# Then the axial coordinates are converted to offset coordinates
	assert_eq(offset_coord, p.offset)


func test_coord_to_offset_even_q(p = use_parameters(offset_axial_even_q_cases)) -> void:
	# Given an axial coordinate
	var axial_coord: Vector2i = p.axial

	# When converted into offset coordinates with a layout EVEN_Q
	var offset_coord: Vector2i = HexCoords.to_offset(axial_coord, HexCoords.OffsetLayout.EVEN_Q)

	# Then the axial coordinates are converted to offset coordinates
	assert_eq(offset_coord, p.offset)


func test_coord_from_offset_odd_r(p = use_parameters(offset_axial_odd_r_cases)) -> void:
	# Given an offset coordinate
	var offset_coord: Vector2i = p.offset

	# When converted into axial coordinates with a layout ODD_R
	var axial_coord: Vector2i = HexCoords.from_offset(offset_coord, HexCoords.OffsetLayout.ODD_R)

	# Then the offset coordinates are converted to axial coordinates
	assert_eq(axial_coord, p.axial)


func test_coord_from_offset_even_r(p = use_parameters(offset_axial_even_r_cases)) -> void:
	# Given an offset coordinate
	var offset_coord: Vector2i = p.offset

	# When converted into axial coordinates with a layout EVEN_R
	var axial_coord: Vector2i = HexCoords.from_offset(offset_coord, HexCoords.OffsetLayout.EVEN_R)

	# Then the offset coordinates are converted to axial coordinates
	assert_eq(axial_coord, p.axial)


func test_coord_from_offset_odd_q(p = use_parameters(offset_axial_odd_q_cases)) -> void:
	# Given an offset coordinate
	var offset_coord: Vector2i = p.offset

	# When converted into axial coordinates with a layout ODD_Q
	var axial_coord: Vector2i = HexCoords.from_offset(offset_coord, HexCoords.OffsetLayout.ODD_Q)

	# Then the offset coordinates are converted to axial coordinates
	assert_eq(axial_coord, p.axial)


func test_coord_from_offset_even_q(p = use_parameters(offset_axial_even_q_cases)) -> void:
	# Given an offset coordinate
	var offset_coord: Vector2i = p.offset

	# When converted into axial coordinates with a layout EVEN_Q
	var axial_coord: Vector2i = HexCoords.from_offset(offset_coord, HexCoords.OffsetLayout.EVEN_Q)

	# Then the offset coordinates are converted to axial coordinates
	assert_eq(axial_coord, p.axial)


func test_coord_to_from_offset_all_layouts() -> void:
	# Given all the axial coordinates from (-5, -5) to (5, 5) for each layout
	for layout: HexCoords.OffsetLayout in HexCoords.OffsetLayout.values():
		for q: int in range(-5, 6):
			for r: int in range(-5, 6):
				var axial_coord = Vector2i(q, r)

				# When converted into offset coordinates and back into axial coordinates
				var result_offset: Vector2i = HexCoords.to_offset(axial_coord, layout)
				var result_axial: Vector2i = HexCoords.from_offset(result_offset, layout)

				# Then the result is the initial axial coordinate
				assert_eq(
					result_axial,
					axial_coord,
					(
						"%s : %s -> %s"
						% [HexCoords.OffsetLayout.keys()[layout], axial_coord, result_offset]
					)
				)


func test_coord_from_offset_invalid_layout() -> void:
	# Given an offset coordinate
	var offset_coord: Vector2i = Vector2i(0, 0)

	@warning_ignore("int_as_enum_without_match")
	var invalid_layout: HexCoords.OffsetLayout = 99 as HexCoords.OffsetLayout

	# When converted into axial coordinates with an invalid layout
	var axial_coord: Vector2i = HexCoords.from_offset(offset_coord, invalid_layout)

	# Then an error is pushed for the from_offset function and the result is Vector2i.ZERO
	assert_push_error("HexCoords.from_offset")
	assert_eq(axial_coord, Vector2i.ZERO)


func test_coord_to_offset_invalid_layout() -> void:
	# Given an axial coordinate
	var axial_coord: Vector2i = Vector2i(0, 0)

	@warning_ignore("int_as_enum_without_match")
	var invalid_layout: HexCoords.OffsetLayout = 99 as HexCoords.OffsetLayout

	# When converted into offset coordinates with an invalid layout
	var offset_coord: Vector2i = HexCoords.to_offset(axial_coord, invalid_layout)

	# Then an error is pushed for the to_offset function and the result is Vector2i.ZERO
	assert_push_error("HexCoords.to_offset")
	assert_eq(offset_coord, Vector2i.ZERO)


func test_coord_round(p = use_parameters(round_cases)) -> void:
	# Given an unrounded coordinate
	var unrounded_coord: Vector2 = p.unrounded

	# When rounding the coordinate
	var rounded_coord: Vector2i = HexCoords.cube_round(unrounded_coord)

	# Then the coordinate is rounded to an integer value.
	assert_eq(rounded_coord, p.rounded)


class TestCellsInRange:
	extends GutTest

	var expected_cells_from_zero_center: Array = [
		[Vector2i(0, 0)],
		[
			Vector2i(-1, 0),
			Vector2i(-1, 1),
			Vector2i(0, -1),
			Vector2i(0, 0),
			Vector2i(0, 1),
			Vector2i(1, -1),
			Vector2i(1, 0)
		],
		[
			Vector2i(-2, 0),
			Vector2i(-2, 1),
			Vector2i(-2, 2),
			Vector2i(-1, -1),
			Vector2i(-1, 0),
			Vector2i(-1, 1),
			Vector2i(-1, 2),
			Vector2i(0, -2),
			Vector2i(0, -1),
			Vector2i(0, 0),
			Vector2i(0, 1),
			Vector2i(0, 2),
			Vector2i(1, -2),
			Vector2i(1, -1),
			Vector2i(1, 0),
			Vector2i(1, 1),
			Vector2i(2, -2),
			Vector2i(2, -1),
			Vector2i(2, 0)
		],
		[
			Vector2i(-3, 0),
			Vector2i(-3, 1),
			Vector2i(-3, 2),
			Vector2i(-3, 3),
			Vector2i(-2, -1),
			Vector2i(-2, 0),
			Vector2i(-2, 1),
			Vector2i(-2, 2),
			Vector2i(-2, 3),
			Vector2i(-1, -2),
			Vector2i(-1, -1),
			Vector2i(-1, 0),
			Vector2i(-1, 1),
			Vector2i(-1, 2),
			Vector2i(-1, 3),
			Vector2i(0, -3),
			Vector2i(0, -2),
			Vector2i(0, -1),
			Vector2i(0, 0),
			Vector2i(0, 1),
			Vector2i(0, 2),
			Vector2i(0, 3),
			Vector2i(1, -3),
			Vector2i(1, -2),
			Vector2i(1, -1),
			Vector2i(1, 0),
			Vector2i(1, 1),
			Vector2i(1, 2),
			Vector2i(2, -3),
			Vector2i(2, -2),
			Vector2i(2, -1),
			Vector2i(2, 0),
			Vector2i(2, 1),
			Vector2i(3, -3),
			Vector2i(3, -2),
			Vector2i(3, -1),
			Vector2i(3, 0)
		]
	]

	# Takes an untyped Array, unlike TestSpiral: each list of expected_cells_from_zero_center is
	# an untyped Array, and Godot refuses it for an Array[Vector2i] parameter (a cast with `as`
	# does not convert it).
	func _shift_cell_array(shift: Vector2i, cells: Array) -> Array[Vector2i]:
		var shifted: Array[Vector2i] = []

		for cell in cells:
			shifted.append(cell + shift)

		return shifted

	func test_cells_in_range_from_zero_center_returns_cells_by_column() -> void:
		# Given a center cell and the cells in range for each radius from 0 to 3, column by column
		var center: Vector2i = Vector2i(0, 0)

		# When getting the cells in range for a radius from 0 to 3
		for n in range(4):
			var cell_in_range: Array[Vector2i] = HexCoords.cells_in_range(center, n)
			var count: int = 3 * n * (n + 1) + 1

			# Then there are 3n(n + 1) + 1 cells, in the expected order
			assert_eq(cell_in_range.size(), count)
			assert_eq(cell_in_range, expected_cells_from_zero_center[n])

	func test_cells_in_range_different_from_zero_center_returns_cells_by_column() -> void:
		# Given a center cell other than the origin
		var center: Vector2i = Vector2i(-2, 6)

		# When getting the cells in range for a radius from 0 to 3
		for n in range(4):
			var cell_in_range: Array[Vector2i] = HexCoords.cells_in_range(center, n)

			var count: int = 3 * n * (n + 1) + 1
			var expected_cells := _shift_cell_array(center, expected_cells_from_zero_center[n])

			# Then they are the cells around the origin, shifted by the center
			assert_eq(cell_in_range.size(), count)
			assert_eq(cell_in_range, expected_cells)

	func test_cells_in_range_with_negative_radius_push_error() -> void:
		# Given a center cell
		var center_coord: Vector2i = Vector2i(0, 0)

		# When getting the cells in range for a negative radius
		var cell_in_range: Array[Vector2i] = HexCoords.cells_in_range(center_coord, -1)

		# Then an error from HexCoords.cells_in_range is pushed and the returned array is empty
		assert_push_error("HexCoords.cells_in_range")
		assert_eq(cell_in_range, [])


class TestSpiral:
	extends GutTest

	var expected_cells_from_zero_center: Array[Vector2i] = [
		Vector2i(0, 0),
		Vector2i(-1, 1),
		Vector2i(0, 1),
		Vector2i(1, 0),
		Vector2i(1, -1),
		Vector2i(0, -1),
		Vector2i(-1, 0),
		Vector2i(-2, 2),
		Vector2i(-1, 2),
		Vector2i(0, 2),
		Vector2i(1, 1),
		Vector2i(2, 0),
		Vector2i(2, -1),
		Vector2i(2, -2),
		Vector2i(1, -2),
		Vector2i(0, -2),
		Vector2i(-1, -1),
		Vector2i(-2, 0),
		Vector2i(-2, 1),
		Vector2i(-3, 3),
		Vector2i(-2, 3),
		Vector2i(-1, 3),
		Vector2i(0, 3),
		Vector2i(1, 2),
		Vector2i(2, 1),
		Vector2i(3, 0),
		Vector2i(3, -1),
		Vector2i(3, -2),
		Vector2i(3, -3),
		Vector2i(2, -3),
		Vector2i(1, -3),
		Vector2i(0, -3),
		Vector2i(-1, -2),
		Vector2i(-2, -1),
		Vector2i(-3, 0),
		Vector2i(-3, 1),
		Vector2i(-3, 2)
	]

	func _shift_cell_array(shift: Vector2i, cells: Array[Vector2i]) -> Array[Vector2i]:
		var shifted: Array[Vector2i] = []

		for cell in cells:
			shifted.append(cell + shift)

		return shifted

	func test_spiral_returns_cells_from_center_outwards() -> void:
		# Given a center cell and the spiral of radius 3, from the center outwards
		var center_coord: Vector2i = Vector2i(0, 0)

		# When getting the spiral for a radius from 0 to 3
		for n in range(4):
			var cell_spiral: Array[Vector2i] = HexCoords.spiral(center_coord, n)

			# Then there are 3n(n + 1) + 1 cells, in the expected order
			var count: int = 3 * n * (n + 1) + 1

			assert_eq(cell_spiral.size(), count)
			assert_eq(cell_spiral, expected_cells_from_zero_center.slice(0, count))

	func test_spiral_is_shifted_by_center() -> void:
		# Given a center cell other than the origin
		var center_coord: Vector2i = Vector2i(4, -3)
		var expected_cells := _shift_cell_array(center_coord, expected_cells_from_zero_center)

		# When getting the spiral for a radius from 0 to 3
		for n in range(4):
			var cell_spiral: Array[Vector2i] = HexCoords.spiral(center_coord, n)

			# Then it is the spiral around the origin, shifted by the center
			var count: int = 3 * n * (n + 1) + 1

			assert_eq(cell_spiral.size(), count)
			assert_eq(cell_spiral, expected_cells.slice(0, count))

	func test_spiral_with_negative_radius_pushes_error() -> void:
		# Given a center cell
		var center_coord: Vector2i = Vector2i(0, 0)

		# When getting the spiral for a negative radius
		var cell_spiral: Array[Vector2i] = HexCoords.spiral(center_coord, -1)

		# Then an error from HexCoords.spiral is pushed and the returned array is empty
		assert_push_error("HexCoords.spiral")
		assert_eq(cell_spiral, [])


class TestCellsRing:
	extends GutTest

	var expected_cells_from_zero_center: Array = [
		[Vector2i(0, 0)],
		[
			Vector2i(-1, 1),
			Vector2i(0, 1),
			Vector2i(1, 0),
			Vector2i(1, -1),
			Vector2i(0, -1),
			Vector2i(-1, 0),
		],
		[
			Vector2i(-2, 2),
			Vector2i(-1, 2),
			Vector2i(0, 2),
			Vector2i(1, 1),
			Vector2i(2, 0),
			Vector2i(2, -1),
			Vector2i(2, -2),
			Vector2i(1, -2),
			Vector2i(0, -2),
			Vector2i(-1, -1),
			Vector2i(-2, 0),
			Vector2i(-2, 1),
		],
		[
			Vector2i(-3, 3),
			Vector2i(-2, 3),
			Vector2i(-1, 3),
			Vector2i(0, 3),
			Vector2i(1, 2),
			Vector2i(2, 1),
			Vector2i(3, 0),
			Vector2i(3, -1),
			Vector2i(3, -2),
			Vector2i(3, -3),
			Vector2i(2, -3),
			Vector2i(1, -3),
			Vector2i(0, -3),
			Vector2i(-1, -2),
			Vector2i(-2, -1),
			Vector2i(-3, 0),
			Vector2i(-3, 1),
			Vector2i(-3, 2),
		],
	]

	# Takes an untyped Array, unlike TestSpiral: each ring of expected_cells_from_zero_center is
	# an untyped Array, and Godot refuses it for an Array[Vector2i] parameter (a cast with `as`
	# does not convert it).
	func _shift_cell_array(shift: Vector2i, cells: Array) -> Array[Vector2i]:
		var shifted: Array[Vector2i] = []

		for cell in cells:
			shifted.append(cell + shift)

		return shifted

	func test_ring_returns_cells_at_exact_distance() -> void:
		# Given a center cell and the rings of radius 0 to 3, in order
		var center_coord: Vector2i = Vector2i(0, 0)

		# When getting the ring for a radius from 0 to 3
		for n in range(4):
			var cells_ring: Array[Vector2i] = HexCoords.ring(center_coord, n)
			var count: int = 1 if n == 0 else 6 * n

			# Then there are 6n cells (only the center for a radius of 0), in the expected order
			assert_eq(cells_ring.size(), count)
			assert_eq(cells_ring, expected_cells_from_zero_center[n])

	func test_ring_returns_with_different_cells_at_exact_distance() -> void:
		# Given a center cell other than the origin
		var center: Vector2i = Vector2i(3, -4)

		# When getting the ring for a radius from 0 to 3
		for n in range(4):
			var cells_ring: Array[Vector2i] = HexCoords.ring(center, n)

			var count: int = 1 if n == 0 else 6 * n
			var expected_cells := _shift_cell_array(center, expected_cells_from_zero_center[n])

			# Then it is the ring around the origin, shifted by the center
			assert_eq(cells_ring.size(), count)
			assert_eq(cells_ring, expected_cells)

	func test_ring_with_negative_radius_push_error() -> void:
		# Given a center cell
		var center_coord: Vector2i = Vector2i(0, 0)

		# When getting the ring for a negative radius
		var cell_ring: Array[Vector2i] = HexCoords.ring(center_coord, -1)

		# Then an error from HexCoords.ring is pushed and the returned array is empty
		assert_push_error("HexCoords.ring")
		assert_eq(cell_ring, [])


class TestLine:
	extends GutTest

	func test_line_returns_crossed_cells_in_order() -> void:
		# Given two cells
		var cell_a: Vector2i = Vector2i(-3, 2)
		var cell_b: Vector2i = Vector2i(2, -2)

		# When getting the line between the two cells
		var line_cells: Array[Vector2i] = HexCoords.line(cell_a, cell_b)
		var expected_cells: Array[Vector2i] = [
			Vector2i(-3, 2),
			Vector2i(-2, 1),
			Vector2i(-1, 0),
			Vector2i(0, 0),
			Vector2i(1, -1),
			Vector2i(2, -2)
		]

		# Then the cells crossed by the line are returned, from the first cell to the second
		assert_eq(line_cells, expected_cells)

	func test_line_to_same_cell_returns_only_that_cell() -> void:
		# Given a cell
		var cell: Vector2i = Vector2i(-2, -2)

		# When getting the line from the cell to itself
		var line_cells: Array[Vector2i] = HexCoords.line(cell, cell)

		# Then only this cell is returned
		assert_eq(line_cells, [cell])

	func test_line_has_distance_plus_one_cells() -> void:
		# Given two cells at a distance N from each other
		var cell_a: Vector2i = Vector2i(-3, 2)
		var cell_b: Vector2i = Vector2i(2, -2)
		var distance: int = HexCoords.distance(cell_a, cell_b)

		# When getting the line between the two cells
		var line_cells: Array[Vector2i] = HexCoords.line(cell_a, cell_b)

		# Then there are N + 1 cells, starting with the first cell and ending with the second
		assert_eq(line_cells.size(), distance + 1)
		assert_eq(line_cells.front(), cell_a)
		assert_eq(line_cells.back(), cell_b)

	func test_line_cells_are_neighbors() -> void:
		# Given two cells far from each other
		var cell_a: Vector2i = Vector2i(-3, 3)
		var cell_b: Vector2i = Vector2i(3, -3)

		# When getting the line between the two cells
		var line_cells: Array[Vector2i] = HexCoords.line(cell_a, cell_b)

		# Then each cell of the line is at a distance of 1 from the previous one
		assert_eq(line_cells.size(), 7)
		var origin: Vector2i = cell_a
		for cell in line_cells:
			if cell == origin:
				continue

			assert_eq(HexCoords.distance(origin, cell), 1)
			origin = cell

	func test_line_along_direction_is_straight() -> void:
		# Given a cell and, for each direction, the cell 3 steps away in that direction
		var origin: Vector2i = Vector2i(0, 0)
		var directions: Array[Vector2i] = [
			Vector2i(1, 0),
			Vector2i(1, -1),
			Vector2i(0, -1),
			Vector2i(-1, 0),
			Vector2i(-1, 1),
			Vector2i(0, 1)
		]

		for d in directions:
			var cell_a: Vector2i = origin
			var cell_b: Vector2i = origin + (d * 3)

			# When getting the line between the two cells
			var line_cells: Array[Vector2i] = HexCoords.line(cell_a, cell_b)

			# Then the line follows the direction: the cell, then 1, 2 and 3 steps away
			assert_eq(line_cells.size(), 4)
			assert_eq(line_cells[0], cell_a)
			cell_a += d
			assert_eq(line_cells[1], cell_a)
			cell_a += d
			assert_eq(line_cells[2], cell_a)
			cell_a += d
			assert_eq(line_cells[3], cell_a)

	func test_line_on_edge_is_nudged() -> void:
		# Given two cells whose line passes exactly on an edge, (0, 0) and (2, -1)
		var cell_a: Vector2i = Vector2i(0, 0)
		var cell_b: Vector2i = Vector2i(2, -1)

		# When getting the line between the two cells
		var line_cells: Array[Vector2i] = HexCoords.line(cell_a, cell_b)
		var expected_cells: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, -1)]

		# Then the nudge settles the tie: (0, 0), (1, 0), (2, -1)
		assert_eq(line_cells, expected_cells)

	func test_line_reversed_is_same_cells() -> void:
		# Given two cells
		var cell_a: Vector2i = Vector2i(-3, 3)
		var cell_b: Vector2i = Vector2i(3, -3)

		# When getting the line from the first cell to the second, then from the second to the first
		var line_cells: Array[Vector2i] = HexCoords.line(cell_a, cell_b)
		var line_cells_reversed: Array[Vector2i] = HexCoords.line(cell_b, cell_a)

		# Then the second line is the first one reversed
		assert_eq(line_cells.size(), 7)
		assert_eq(line_cells_reversed.size(), 7)
		line_cells.reverse()
		assert_eq(line_cells, line_cells_reversed)

	func test_line_is_shifted_by_origin() -> void:
		# Given a line from the origin and the same line from another cell
		var origin: Vector2i = Vector2i(0, 0)
		var destination: Vector2i = Vector2i(2, -3)
		var line_cells: Array[Vector2i] = HexCoords.line(origin, destination)
		assert_eq(line_cells.size(), 4)

		# When getting the line from the other cell
		var shift: Vector2i = Vector2i(2, 1)
		var shifted_line: Array[Vector2i] = HexCoords.line(origin + shift, destination + shift)
		assert_eq(shifted_line.size(), 4)

		var expected_cell_array: Array[Vector2i] = []

		# Then it is the line from the origin, shifted by the other cell
		for cell in line_cells:
			expected_cell_array.append(cell + shift)

		assert_eq(shifted_line, expected_cell_array)

	func test_line_to_neighbor_returns_both_cells() -> void:
		# Given a cell and one of its neighbors
		var cell_a: Vector2i = Vector2i(-4, 5)
		var cell_b: Vector2i = HexCoords.neighbor(cell_a, 3)

		# When getting the line between the two cells
		var line_cells: Array[Vector2i] = HexCoords.line(cell_a, cell_b)

		# Then only the two cells are returned
		assert_eq(line_cells.size(), 2)
		assert_eq(line_cells[0], cell_a)
		assert_eq(line_cells[1], cell_b)
