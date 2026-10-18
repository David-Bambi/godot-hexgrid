extends GutTest

var layout: HexLayout

var cell_to_pixel_cases: Array = (
	ParameterFactory
	. named_parameters(
		["cell", "pixel", "orientation", "cell_size", "origin"],
		[
			# Pointy, regular 56 x 64, origin at the center of (0, 0)
			[
				Vector2i(0, 0),
				Vector2(0, 0),
				HexLayout.ORIENTATION.POINTY,
				Vector2(56, 64),
				Vector2.ZERO
			],
			[
				Vector2i(2, 1),
				Vector2(140, 48),
				HexLayout.ORIENTATION.POINTY,
				Vector2(56, 64),
				Vector2.ZERO
			],
			[
				Vector2i(-1, -2),
				Vector2(-112, -96),
				HexLayout.ORIENTATION.POINTY,
				Vector2(56, 64),
				Vector2.ZERO
			],
			[
				Vector2i(3, -2),
				Vector2(112, -96),
				HexLayout.ORIENTATION.POINTY,
				Vector2(56, 64),
				Vector2.ZERO
			],
			# Flat, regular 64 x 56, origin at the center of (0, 0)
			[
				Vector2i(0, 0),
				Vector2(0, 0),
				HexLayout.ORIENTATION.FLAT,
				Vector2(64, 56),
				Vector2.ZERO
			],
			[
				Vector2i(2, 1),
				Vector2(96, 112),
				HexLayout.ORIENTATION.FLAT,
				Vector2(64, 56),
				Vector2.ZERO
			],
			[
				Vector2i(-1, -2),
				Vector2(-48, -140),
				HexLayout.ORIENTATION.FLAT,
				Vector2(64, 56),
				Vector2.ZERO
			],
			[
				Vector2i(3, -2),
				Vector2(144, -28),
				HexLayout.ORIENTATION.FLAT,
				Vector2(64, 56),
				Vector2.ZERO
			],
			# Squashed 64 x 32: width and height are independent
			[
				Vector2i(2, 1),
				Vector2(160, 24),
				HexLayout.ORIENTATION.POINTY,
				Vector2(64, 32),
				Vector2.ZERO
			],
			[
				Vector2i(2, 1),
				Vector2(96, 64),
				HexLayout.ORIENTATION.FLAT,
				Vector2(64, 32),
				Vector2.ZERO
			],
			# Origin = cell_size / 2: same values as TileMapLayer.map_to_local() (Stairs Right / Down)
			[
				Vector2i(2, 1),
				Vector2(168, 80),
				HexLayout.ORIENTATION.POINTY,
				Vector2(56, 64),
				Vector2(28, 32)
			],
			[
				Vector2i(-1, -2),
				Vector2(-84, -64),
				HexLayout.ORIENTATION.POINTY,
				Vector2(56, 64),
				Vector2(28, 32)
			],
			[
				Vector2i(2, 1),
				Vector2(128, 140),
				HexLayout.ORIENTATION.FLAT,
				Vector2(64, 56),
				Vector2(32, 28)
			],
			[
				Vector2i(-1, -2),
				Vector2(-16, -112),
				HexLayout.ORIENTATION.FLAT,
				Vector2(64, 56),
				Vector2(32, 28)
			],
			[
				Vector2i(-1, -2),
				Vector2(-96, -32),
				HexLayout.ORIENTATION.POINTY,
				Vector2(64, 32),
				Vector2(32, 16)
			],
			# Any origin
			[
				Vector2i(2, 1),
				Vector2(240, 98),
				HexLayout.ORIENTATION.POINTY,
				Vector2(56, 64),
				Vector2(100, 50)
			],
		]
	)
)

var cell_from_pixel_cases: Array = (
	ParameterFactory
	. named_parameters(
		["pixel", "cell", "orientation", "cell_size", "origin"],
		[
			# Pointy, regular 56 x 64, origin at the center of (0, 0)
			[
				Vector2(0, 0),
				Vector2i(0, 0),
				HexLayout.ORIENTATION.POINTY,
				Vector2(56, 64),
				Vector2.ZERO
			],
			[
				Vector2(100, 30),
				Vector2i(1, 1),
				HexLayout.ORIENTATION.POINTY,
				Vector2(56, 64),
				Vector2.ZERO
			],
			[
				Vector2(162.4, 48),
				Vector2i(2, 1),
				HexLayout.ORIENTATION.POINTY,
				Vector2(56, 64),
				Vector2.ZERO
			],
			[
				Vector2(140, 22.4),
				Vector2i(2, 1),
				HexLayout.ORIENTATION.POINTY,
				Vector2(56, 64),
				Vector2.ZERO
			],
			[
				Vector2(-102, -106),
				Vector2i(-1, -2),
				HexLayout.ORIENTATION.POINTY,
				Vector2(56, 64),
				Vector2.ZERO
			],
			[
				Vector2(-25.2, 14.4),
				Vector2i(0, 0),
				HexLayout.ORIENTATION.POINTY,
				Vector2(56, 64),
				Vector2.ZERO
			],
			# Flat, regular 64 x 56, origin at the center of (0, 0)
			[
				Vector2(60, 80),
				Vector2i(1, 1),
				HexLayout.ORIENTATION.FLAT,
				Vector2(64, 56),
				Vector2.ZERO
			],
			[
				Vector2(121.6, 112),
				Vector2i(2, 1),
				HexLayout.ORIENTATION.FLAT,
				Vector2(64, 56),
				Vector2.ZERO
			],
			[
				Vector2(96, 89.6),
				Vector2i(2, 1),
				HexLayout.ORIENTATION.FLAT,
				Vector2(64, 56),
				Vector2.ZERO
			],
			[
				Vector2(-56, -132),
				Vector2i(-1, -2),
				HexLayout.ORIENTATION.FLAT,
				Vector2(64, 56),
				Vector2.ZERO
			],
			[
				Vector2(254, -2),
				Vector2i(5, -3),
				HexLayout.ORIENTATION.FLAT,
				Vector2(64, 56),
				Vector2.ZERO
			],
			# Squashed 64 x 32
			[
				Vector2(180, 29),
				Vector2i(2, 1),
				HexLayout.ORIENTATION.POINTY,
				Vector2(64, 32),
				Vector2.ZERO
			],
			[
				Vector2(81, 70),
				Vector2i(2, 1),
				HexLayout.ORIENTATION.FLAT,
				Vector2(64, 32),
				Vector2.ZERO
			],
			# Origin = cell_size / 2: same cells as TileMapLayer.local_to_map() (Stairs Right / Down)
			[
				Vector2(128, 62),
				Vector2i(1, 1),
				HexLayout.ORIENTATION.POINTY,
				Vector2(56, 64),
				Vector2(28, 32)
			],
			[
				Vector2(-74, -74),
				Vector2i(-1, -2),
				HexLayout.ORIENTATION.POINTY,
				Vector2(56, 64),
				Vector2(28, 32)
			],
			[
				Vector2(3, 46.4),
				Vector2i(0, 0),
				HexLayout.ORIENTATION.POINTY,
				Vector2(56, 64),
				Vector2(28, 32)
			],
			[
				Vector2(92, 108),
				Vector2i(1, 1),
				HexLayout.ORIENTATION.FLAT,
				Vector2(64, 56),
				Vector2(32, 28)
			],
			[
				Vector2(-24, -104),
				Vector2i(-1, -2),
				HexLayout.ORIENTATION.FLAT,
				Vector2(64, 56),
				Vector2(32, 28)
			],
			# Any origin
			[
				Vector2(255, 88),
				Vector2i(2, 1),
				HexLayout.ORIENTATION.POINTY,
				Vector2(56, 64),
				Vector2(100, 50)
			],
		]
	)
)


func before_each() -> void:
	layout = HexLayout.new()


func test_to_pixel(p = use_parameters(cell_to_pixel_cases)) -> void:
	# Given a hexagonal layout with the given orientation, cell size and origin
	layout.orientation = p.orientation
	layout.cell_size = p.cell_size
	layout.origin = p.origin

	# When converting the cell to a pixel position
	var pixel_pos: Vector2 = layout.cell_to_pixel(p.cell)

	# Then the pixel position is as expected
	assert_almost_eq(pixel_pos, p.pixel, Vector2(0.001, 0.001))


func test_from_pixel(p = use_parameters(cell_from_pixel_cases)) -> void:
	# Given a hexagonal layout with the given orientation, cell size and origin
	layout.orientation = p.orientation
	layout.cell_size = p.cell_size
	layout.origin = p.origin

	# When converting the pixel position to a cell
	var cell_coord: Vector2i = layout.pixel_to_cell(p.pixel)

	# Then the cell coordinate is as expected
	assert_eq(cell_coord, p.cell)


func test_to_from_pixel() -> void:
	# Given each orientation and cell size, with the origin at the center of (0, 0)
	layout.origin = Vector2.ZERO

	for orientation: HexLayout.ORIENTATION in HexLayout.ORIENTATION.values():
		layout.orientation = orientation
		for cell_size: Vector2 in [Vector2(56, 64), Vector2(64, 32)]:
			layout.cell_size = cell_size
			for q: int in range(-5, 6):
				for r: int in range(-5, 6):
					var cell_coord: Vector2i = Vector2i(q, r)

					# When converted into a pixel position and back into a cell
					var result_pixel: Vector2 = layout.cell_to_pixel(cell_coord)
					var result_cell: Vector2i = layout.pixel_to_cell(result_pixel)

					# Then the result is the initial cell coordinate
					assert_eq(
						result_cell,
						cell_coord,
						"%s %s : %s -> %s" % [orientation, cell_size, cell_coord, result_cell]
					)


func test_from_pixel_orientation_invalid() -> void:
	# Given a hexagonal layout with an invalid orientation
	@warning_ignore("int_as_enum_without_match")
	layout.orientation = 99 as HexLayout.ORIENTATION

	# When converting the pixel coordinate to a cell
	var cell_coord: Vector2i = layout.pixel_to_cell(Vector2(23.45, 1.9))

	# Then an error is pushed for the pixel_to_cell function and the result is Vector2i.ZERO
	assert_push_error("HexLayout.pixel_to_cell")
	assert_eq(cell_coord, Vector2i.ZERO)


func test_to_pixel_orientation_invalid() -> void:
	# Given a hexagonal layout with an invalid orientation
	@warning_ignore("int_as_enum_without_match")
	layout.orientation = 99 as HexLayout.ORIENTATION

	# When converting the cell to a pixel coordinate
	var pixel_coord: Vector2 = layout.cell_to_pixel(Vector2i(4, -7))

	# Then an error is pushed for the cell_to_pixel function and the result is Vector2.ZERO
	assert_push_error("HexLayout.cell_to_pixel")
	assert_eq(pixel_coord, Vector2.ZERO)
