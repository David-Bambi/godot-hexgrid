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
