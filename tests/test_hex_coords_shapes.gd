extends GutTest


class TestParallelogram:
	extends GutTest

	# Parallelogram of size (4, 3) from (0, 0), column by column.
	var expected_cells_from_zero_origin: Array[Vector2i] = [
		Vector2i(0, 0),
		Vector2i(0, 1),
		Vector2i(0, 2),
		Vector2i(1, 0),
		Vector2i(1, 1),
		Vector2i(1, 2),
		Vector2i(2, 0),
		Vector2i(2, 1),
		Vector2i(2, 2),
		Vector2i(3, 0),
		Vector2i(3, 1),
		Vector2i(3, 2)
	]

	func test_parallelogram_returns_cells_by_column() -> void:
		# Given the origin and a size of (4, 3)
		var origin: Vector2i = Vector2i(0, 0)
		var size: Vector2i = Vector2i(4, 3)

		# When getting the parallelogram
		var para: Array[Vector2i] = HexCoords.parallelogram(origin, size)

		# Then its 12 cells are returned, column by column
		assert_eq(para, expected_cells_from_zero_origin)

	func test_parallelogram_has_width_times_height_cells() -> void:
		# Given the origin and several sizes
		var origin: Vector2i = Vector2i(0, 0)
		var size1: Vector2i = Vector2i(1, 1)
		var size2: Vector2i = Vector2i(4, 3)
		var size3: Vector2i = Vector2i(10, 3)
		var size4: Vector2i = Vector2i(5, 5)

		# When getting the parallelogram for each size
		var para1: Array[Vector2i] = HexCoords.parallelogram(origin, size1)
		var para2: Array[Vector2i] = HexCoords.parallelogram(origin, size2)
		var para3: Array[Vector2i] = HexCoords.parallelogram(origin, size3)
		var para4: Array[Vector2i] = HexCoords.parallelogram(origin, size4)

		# Then there are size.x × size.y cells
		assert_eq(para1.size(), size1.x * size1.y)
		assert_eq(para2.size(), size2.x * size2.y)
		assert_eq(para3.size(), size3.x * size3.y)
		assert_eq(para4.size(), size4.x * size4.y)

	func test_parallelogram_is_shifted_by_origin() -> void:
		# Given a parallelogram from (0, 0) and an origin other than (0, 0)
		var origin: Vector2i = Vector2i(0, 0)
		var other: Vector2i = Vector2i(-3, 4)
		var size: Vector2i = Vector2i(4, 3)

		# When getting the same parallelogram from the other origin
		var para_origin: Array[Vector2i] = HexCoords.parallelogram(origin, size)
		var para_other: Array[Vector2i] = HexCoords.parallelogram(other, size)

		var expected_other_para: Array[Vector2i] = []
		for coord in para_origin:
			expected_other_para.append(coord + other)

		# Then it is the parallelogram from (0, 0), shifted by the origin
		assert_eq(para_other, expected_other_para)

	func test_parallelogram_with_zero_size_returns_empty() -> void:
		# Given the origin and a size with x or y at 0
		var origin: Vector2i = Vector2i(0, 0)
		var size: Vector2i = Vector2i(10, 0)

		# When getting the parallelogram
		var para: Array[Vector2i] = HexCoords.parallelogram(origin, size)

		# Then the returned array is empty
		assert_eq(para, [])

	func test_parallelogram_with_negative_size_pushes_error() -> void:
		# Given the origin and a size with x or y negative
		var origin: Vector2i = Vector2i(0, 0)
		var size: Vector2i = Vector2i(-3, 4)

		# When getting the parallelogram
		var para: Array[Vector2i] = HexCoords.parallelogram(origin, size)

		# Then an error from HexCoords.parallelogram is pushed and the returned array is empty
		assert_push_error("HexCoords.parallelogram")
		assert_eq(para, [])


class TestTriangleDown:
	extends GutTest

	# Triangle pointing down of size 4 from (0, 0), column by column.
	var expected_cells_from_zero_origin: Array[Vector2i] = [
		Vector2i(0, 0),
		Vector2i(0, 1),
		Vector2i(0, 2),
		Vector2i(0, 3),
		Vector2i(1, 0),
		Vector2i(1, 1),
		Vector2i(1, 2),
		Vector2i(2, 0),
		Vector2i(2, 1),
		Vector2i(3, 0)
	]

	func test_triangle_down_returns_cells_by_column() -> void:
		# Given the origin and a size of 4
		var origin: Vector2i = Vector2i(0, 0)
		var size: int = 4

		# When getting the triangle
		var triangle: Array[Vector2i] = HexCoords.triangle_down(origin, size)

		# Then its 10 cells are returned, column by column
		assert_eq(triangle, expected_cells_from_zero_origin)

	func test_triangle_down_has_triangular_number_of_cells() -> void:
		# Given the origin
		var origin: Vector2i = Vector2i(0, 0)

		# When getting the triangle for a size from 1 to 4
		for size in range(1, 5):
			var triangle: Array[Vector2i] = HexCoords.triangle_down(origin, size)

			# Then there are size(size + 1) / 2 cells
			@warning_ignore("integer_division")
			assert_eq(triangle.size(), (size * (size + 1)) / 2)

	func test_triangle_down_is_shifted_by_origin() -> void:
		# Given a triangle from (0, 0) and an origin other than (0, 0)
		var origin: Vector2i = Vector2i(0, 0)
		var other: Vector2i = Vector2i(-3, 2)
		var size: int = 4

		# When getting the same triangle from the other origin
		var triangle_origin: Array[Vector2i] = HexCoords.triangle_down(origin, size)
		var triangle_other: Array[Vector2i] = HexCoords.triangle_down(other, size)

		var expected_other_triangle: Array[Vector2i] = []
		for coord in triangle_origin:
			expected_other_triangle.append(coord + other)

		# Then it is the triangle from (0, 0), shifted by the origin
		assert_eq(triangle_other, expected_other_triangle)

	func test_triangle_down_with_zero_size_returns_empty() -> void:
		# Given the origin
		var origin: Vector2i = Vector2i(0, 0)

		# When getting the triangle for a size of 0
		var triangle: Array[Vector2i] = HexCoords.triangle_down(origin, 0)

		# Then the returned array is empty
		assert_eq(triangle, [])

	func test_triangle_down_with_negative_size_pushes_error() -> void:
		# Given the origin
		var origin: Vector2i = Vector2i(0, 0)

		# When getting the triangle for a negative size
		var triangle: Array[Vector2i] = HexCoords.triangle_down(origin, -1)

		# Then an error from HexCoords.triangle_down is pushed and the returned array is empty
		assert_push_error("HexCoords.triangle_down")
		assert_eq(triangle, [])


class TestTriangleUp:
	extends GutTest

	# Triangle pointing up of size 4 from (0, 0), column by column.
	var expected_cells_from_zero_origin: Array[Vector2i] = [
		Vector2i(0, 3),
		Vector2i(1, 2),
		Vector2i(1, 3),
		Vector2i(2, 1),
		Vector2i(2, 2),
		Vector2i(2, 3),
		Vector2i(3, 0),
		Vector2i(3, 1),
		Vector2i(3, 2),
		Vector2i(3, 3)
	]

	func test_triangle_up_returns_cells_by_column() -> void:
		# Given the origin and a size of 4
		var origin: Vector2i = Vector2i(0, 0)
		var size: int = 4

		# When getting the triangle
		var triangle: Array[Vector2i] = HexCoords.triangle_up(origin, size)

		# Then its 10 cells are returned, column by column
		assert_eq(triangle, expected_cells_from_zero_origin)

	func test_triangle_up_has_triangular_number_of_cells() -> void:
		# Given the origin
		var origin: Vector2i = Vector2i(0, 0)

		# When getting the triangle for a size from 1 to 4
		for size in range(1, 5):
			var triangle: Array[Vector2i] = HexCoords.triangle_up(origin, size)

			# Then there are size(size + 1) / 2 cells
			@warning_ignore("integer_division")
			assert_eq(triangle.size(), (size * (size + 1)) / 2)

	func test_triangle_up_is_shifted_by_origin() -> void:
		# Given a triangle from (0, 0) and an origin other than (0, 0)
		var origin: Vector2i = Vector2i(0, 0)
		var other: Vector2i = Vector2i(-3, 2)
		var size: int = 4

		# When getting the same triangle from the other origin
		var triangle_origin: Array[Vector2i] = HexCoords.triangle_up(origin, size)
		var triangle_other: Array[Vector2i] = HexCoords.triangle_up(other, size)

		var expected_other_triangle: Array[Vector2i] = []
		for coord in triangle_origin:
			expected_other_triangle.append(coord + other)

		# Then it is the triangle from (0, 0), shifted by the origin
		assert_eq(triangle_other, expected_other_triangle)

	func test_triangle_up_with_zero_size_returns_empty() -> void:
		# Given the origin
		var origin: Vector2i = Vector2i(0, 0)

		# When getting the triangle for a size of 0
		var triangle: Array[Vector2i] = HexCoords.triangle_up(origin, 0)

		# Then the returned array is empty
		assert_eq(triangle, [])

	func test_triangle_up_with_negative_size_pushes_error() -> void:
		# Given the origin
		var origin: Vector2i = Vector2i(0, 0)

		# When getting the triangle for a negative size
		var triangle: Array[Vector2i] = HexCoords.triangle_up(origin, -1)

		# Then an error from HexCoords.triangle_up is pushed and the returned array is empty
		assert_push_error("HexCoords.triangle_up")
		assert_eq(triangle, [])


class TestRectangle:
	extends GutTest

	# Rectangle of size (3, 3) from the offset origin (0, 0), row by row, for each layout.
	var rectangle_cases: Array = ParameterFactory.named_parameters(
		["layout", "expected"],
		[
			[
				HexCoords.OffsetLayout.ODD_R,
				[
					Vector2i(0, 0),
					Vector2i(1, 0),
					Vector2i(2, 0),
					Vector2i(0, 1),
					Vector2i(1, 1),
					Vector2i(2, 1),
					Vector2i(-1, 2),
					Vector2i(0, 2),
					Vector2i(1, 2)
				]
			],
			[
				HexCoords.OffsetLayout.EVEN_R,
				[
					Vector2i(0, 0),
					Vector2i(1, 0),
					Vector2i(2, 0),
					Vector2i(-1, 1),
					Vector2i(0, 1),
					Vector2i(1, 1),
					Vector2i(-1, 2),
					Vector2i(0, 2),
					Vector2i(1, 2)
				]
			],
			[
				HexCoords.OffsetLayout.ODD_Q,
				[
					Vector2i(0, 0),
					Vector2i(1, 0),
					Vector2i(2, -1),
					Vector2i(0, 1),
					Vector2i(1, 1),
					Vector2i(2, 0),
					Vector2i(0, 2),
					Vector2i(1, 2),
					Vector2i(2, 1)
				]
			],
			[
				HexCoords.OffsetLayout.EVEN_Q,
				[
					Vector2i(0, 0),
					Vector2i(1, -1),
					Vector2i(2, -1),
					Vector2i(0, 1),
					Vector2i(1, 0),
					Vector2i(2, 0),
					Vector2i(0, 2),
					Vector2i(1, 1),
					Vector2i(2, 1)
				]
			]
		]
	)

	# Rectangle of size (3, 3) from the offset origin (2, 1) (odd row), row by row, for each layout.
	var shifted_rectangle_cases: Array = ParameterFactory.named_parameters(
		["layout", "expected"],
		[
			[
				HexCoords.OffsetLayout.ODD_R,
				[
					Vector2i(2, 1),
					Vector2i(3, 1),
					Vector2i(4, 1),
					Vector2i(1, 2),
					Vector2i(2, 2),
					Vector2i(3, 2),
					Vector2i(1, 3),
					Vector2i(2, 3),
					Vector2i(3, 3)
				]
			],
			[
				HexCoords.OffsetLayout.EVEN_R,
				[
					Vector2i(1, 1),
					Vector2i(2, 1),
					Vector2i(3, 1),
					Vector2i(1, 2),
					Vector2i(2, 2),
					Vector2i(3, 2),
					Vector2i(0, 3),
					Vector2i(1, 3),
					Vector2i(2, 3)
				]
			],
			[
				HexCoords.OffsetLayout.ODD_Q,
				[
					Vector2i(2, 0),
					Vector2i(3, 0),
					Vector2i(4, -1),
					Vector2i(2, 1),
					Vector2i(3, 1),
					Vector2i(4, 0),
					Vector2i(2, 2),
					Vector2i(3, 2),
					Vector2i(4, 1)
				]
			],
			[
				HexCoords.OffsetLayout.EVEN_Q,
				[
					Vector2i(2, 0),
					Vector2i(3, -1),
					Vector2i(4, -1),
					Vector2i(2, 1),
					Vector2i(3, 0),
					Vector2i(4, 0),
					Vector2i(2, 2),
					Vector2i(3, 1),
					Vector2i(4, 1)
				]
			]
		]
	)

	func test_rectangle_returns_cells_row_by_row(p = use_parameters(rectangle_cases)) -> void:
		# Given the origin, a size of (3, 3) and each offset layout
		var origin: Vector2i = Vector2i(0, 0)
		var size: Vector2i = Vector2i(3, 3)
		var layout: HexCoords.OffsetLayout = p.layout

		# When getting the rectangle
		var rectangle: Array[Vector2i] = HexCoords.rectangle(origin, size, layout)

		# Then its 9 cells are returned, row by row
		assert_eq(rectangle, p.expected)

	func test_rectangle_has_width_times_height_cells() -> void:
		# Given the origin, several sizes and an offset layout
		var origin: Vector2i = Vector2i(0, 0)
		var layout: HexCoords.OffsetLayout = HexCoords.OffsetLayout.EVEN_Q

		# When getting the rectangle for each size
		for i in range(5):
			for j in range(5):
				# Then there are size.x × size.y cells
				var rect: Array[Vector2i] = HexCoords.rectangle(origin, Vector2i(i, j), layout)
				assert_eq(rect.size(), i * j)

	func test_rectangle_is_shifted_by_offset_origin(
		p = use_parameters(shifted_rectangle_cases)
	) -> void:
		# Given an offset origin with an odd row, a size of (3, 3) and an offset layout
		var shift: Vector2i = Vector2i(2, 1)
		var size: Vector2i = Vector2i(3, 3)

		# When getting the rectangle
		var rect_shift: Array[Vector2i] = HexCoords.rectangle(shift, size, p.layout)

		# Then it is the rectangle shifted by the origin in offset coordinates
		assert_eq(rect_shift, p.expected)

	func test_rectangle_with_zero_size_returns_empty() -> void:
		# Given the origin and a size with x or y at 0
		var origin: Vector2i = Vector2i(0, 0)
		var size: Vector2i = Vector2i(4, 0)
		var layout: HexCoords.OffsetLayout = HexCoords.OffsetLayout.EVEN_Q

		# When getting the rectangle
		var rect: Array[Vector2i] = HexCoords.rectangle(origin, size, layout)

		# Then the returned array is empty
		assert_eq(rect, [])

	func test_rectangle_with_negative_size_pushes_error() -> void:
		# Given the origin and a size with x or y negative
		var origin: Vector2i = Vector2i(0, 0)
		var size: Vector2i = Vector2i(-4, 2)
		var layout: HexCoords.OffsetLayout = HexCoords.OffsetLayout.EVEN_Q

		# When getting the rectangle
		var rect: Array[Vector2i] = HexCoords.rectangle(origin, size, layout)

		# Then an error from HexCoords.rectangle is pushed and the returned array is empty
		assert_push_error("HexCoords.rectangle")
		assert_eq(rect, [])
