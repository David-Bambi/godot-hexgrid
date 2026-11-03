extends GutTest

var grid: HexGrid


class TerrainTest:
	pass


var grid_cell: Array = (
	ParameterFactory
	. named_parameters(
		["cell", "value"],
		[
			[Vector2i(1, 5), 5],
			[Vector2i(-2, 2), "A"],
			[Vector2i(0, 0), 0],
			[Vector2i(-6, -7), TerrainTest.new()],
			[Vector2i(4, 1), 0.0],
			[Vector2i(7, -1), "Test"],
			[Vector2i(-1, -3), Resource.new()],
			[Vector2i(-1, -3), false],
			[Vector2i(4, 1), []],
		]
	)
)


func before_each() -> void:
	grid = HexGrid.new()


func test_set_cell_grid(p = use_parameters(grid_cell)) -> void:
	# Given an empty grid
	# When setting the value of a cell
	grid.set_cell(p.cell, p.value)

	# Then the grid has a cell at this position and getting it returns the value of the cell
	assert_true(grid.has_cell(p.cell))
	assert_eq(grid.get_cell(p.cell), p.value)


func test_set_null_cell_grid() -> void:
	# Given an empty grid and a cell position
	var cell_pos: Vector2i = Vector2i(1, 1)
	# When setting the value of a cell with a null value
	grid.set_cell(cell_pos, null)

	# Then an error is pushed by the set_cell function and the cell is not set
	assert_push_error("HexGrid.set_cell")
	assert_false(grid.has_cell(cell_pos))
	assert_null(grid.get_cell(cell_pos))


func test_set_missing_cell_emits_signals() -> void:
	# Given an empty grid whose signals are watched
	watch_signals(grid)
	var cell_pos: Vector2i = Vector2i(1, 1)

	# When setting the value of a missing cell
	grid.set_cell(cell_pos, "Test")

	# Then cell_changed is emitted once with the cell, and changed is emitted once
	assert_signal_emit_count(grid.cell_changed, 1)
	assert_signal_emitted_with_parameters(grid.cell_changed, [cell_pos])
	assert_signal_emit_count(grid.changed, 1)


func test_set_null_cell_emits_no_signal() -> void:
	# Given an empty grid whose signals are watched
	watch_signals(grid)
	var cell_pos: Vector2i = Vector2i(1, 1)

	# When setting a cell with a null value
	grid.set_cell(cell_pos, null)

	# Then an error is pushed, no signal is emitted and the cell is not set
	assert_signal_emit_count(grid.cell_changed, 0)
	assert_signal_emit_count(grid.changed, 0)
	assert_push_error("HexGrid.set_cell")
	assert_false(grid.has_cell(cell_pos))


func test_clear_empty_grid_emits_no_signal() -> void:
	# Given an empty grid whose signals are watched
	watch_signals(grid)
	assert_eq(grid.get_cell_count(), 0)
	assert_eq(grid.get_cells(), [])

	# When clearing the grid
	grid.clear()

	# Then no signal is emitted
	assert_signal_emit_count(grid.cell_changed, 0)
	assert_signal_emit_count(grid.changed, 0)


func test_get_neighbors_on_empty_grid_returns_empty() -> void:
	# Given an empty grid
	# When getting the neighbors of a cell
	var neighbors: Array[Vector2i] = grid.get_neighbors(Vector2i(-2, 3))

	# Then an empty array is returned
	assert_eq(neighbors, [])


class TestFilledGrid:
	extends GutTest

	var cells: Dictionary[Vector2i, Variant] = {
		Vector2i(1, 5): 5,
		Vector2i(-2, 2): "A",
		Vector2i(0, 0): 0,
		Vector2i(-6, -7): TerrainTest.new(),
		Vector2i(4, 1): 0.0,
		Vector2i(7, -1): "Test",
		Vector2i(-1, -3): Resource.new()
	}

	var grid: HexGrid

	func before_each() -> void:
		grid = HexGrid.new()
		for cell in cells:
			grid.set_cell(cell, cells[cell])

	func test_get_missing_cell_grid() -> void:
		# Given a filled grid
		# When getting the value of a missing cell
		var value: Variant = grid.get_cell(Vector2i(1, 1))

		# Then the value of the cell is null and no error is pushed
		assert_null(value)

	func test_get_missing_cell_default_grid() -> void:
		# Given a filled grid
		# When getting the value of a missing cell with a default
		var value: Variant = grid.get_cell(Vector2i(1, 1), -1)

		# Then the default is returned because the cell is missing
		assert_eq(value, -1)

	func test_get_existing_cell_default_grid() -> void:
		# Given a filled grid with an existing cell
		var existing_cell: Vector2i = Vector2i(-2, 2)
		assert_true(grid.has_cell(existing_cell))

		# When getting the value of this cell with a default
		var value: Variant = grid.get_cell(existing_cell, false)

		# Then the value of the cell is returned and the default is ignored
		assert_eq(value, cells[existing_cell])

	func test_overwrite_cell_grid() -> void:
		# Given a filled grid and an existing cell in the grid
		var cell_pos: Vector2i = Vector2i(7, -1)
		assert_true(grid.has_cell(cell_pos))

		# When overwriting the cell with a new value
		var val: int = 10
		grid.set_cell(cell_pos, val)

		# Then the cell has the new value
		assert_eq(grid.get_cell(cell_pos), val)

	func test_set_null_existing_cell_grid() -> void:
		# Given a filled grid and an existing cell in the grid
		var cell_pos: Vector2i = Vector2i(1, 5)
		assert_true(grid.has_cell(cell_pos))

		# When setting the value of this cell with a null value
		grid.set_cell(cell_pos, null)

		# Then an error is pushed by the set_cell function and the cell keeps its old value
		assert_push_error("HexGrid.set_cell")
		assert_true(grid.has_cell(cell_pos))
		assert_eq(grid.get_cell(cell_pos), cells[cell_pos])

	func test_erase_missing_cell_grid() -> void:
		# Given a filled grid with no cell at (1, 1)
		# When erasing the value of this missing cell
		var is_erased: bool = grid.erase_cell(Vector2i(1, 1))

		# Then nothing is erased because the cell is missing, and the grid keeps all its cells
		assert_false(is_erased)
		assert_eq(grid.get_cell_count(), cells.size())

	func test_erase_cell_grid() -> void:
		# Given a filled grid with a cell at (1, 5)
		var cell_pos: Vector2i = Vector2i(1, 5)
		assert_true(grid.has_cell(cell_pos))

		# When erasing the value of this cell
		var is_erased: bool = grid.erase_cell(cell_pos)

		# Then the cell is erased and the grid no longer has it
		assert_true(is_erased)
		assert_false(grid.has_cell(cell_pos))

	func test_get_cell_count() -> void:
		# Given a grid filled with many cells
		var expected_count: int = cells.size()

		# When getting the cell count of the grid
		var cell_count: int = grid.get_cell_count()

		# Then it returns the number of cells in the grid
		assert_eq(cell_count, expected_count)

	func test_get_cells_grid() -> void:
		# Given a filled grid
		# When getting the cells of the grid
		var cells_result: Array[Vector2i] = grid.get_cells()

		# Then the positions of all the cells of the grid are returned, in any order, and the number
		# of positions is the same as the number of cells in the grid
		for cell in cells:
			assert_has(cells_result, cell)

		assert_eq(cells_result.size(), cells.size())

	func test_get_cells_copy_grid() -> void:
		# Given a filled grid and the positions of its cells
		var cells_result: Array[Vector2i] = grid.get_cells()

		# When modifying the returned array
		cells_result.clear()
		cells_result.append(Vector2i(1, 1))

		# Then the grid keeps all its cells and does not have the added position
		assert_eq(grid.get_cell_count(), cells.size())
		assert_false(grid.has_cell(Vector2i(1, 1)))
		assert_eq(grid.get_cells().size(), cells.size())

	func test_clear_grid() -> void:
		# Given a filled grid with at least one cell
		assert_gt(grid.get_cell_count(), 0)

		# When clearing the grid
		grid.clear()

		# Then the grid has no more cells
		assert_eq(grid.get_cell_count(), 0)
		assert_true(grid.get_cells().is_empty())

	func test_set_new_value_emits_signals() -> void:
		# Given a filled grid whose signals are watched
		watch_signals(grid)
		var cell_pos: Vector2i = Vector2i(1, 5)
		assert_true(grid.has_cell(cell_pos))

		# When setting the value of this existing cell with a new value
		grid.set_cell(cell_pos, "Test")

		# Then cell_changed is emitted once with the cell, changed is emitted once, and the cell has
		# the new value
		assert_signal_emit_count(grid.cell_changed, 1)
		assert_signal_emitted_with_parameters(grid.cell_changed, [cell_pos])
		assert_signal_emit_count(grid.changed, 1)
		assert_eq(grid.get_cell(cell_pos), "Test")

	func test_set_same_value_emits_no_signal() -> void:
		# Given a filled grid whose signals are watched
		watch_signals(grid)
		var cell_pos: Vector2i = Vector2i(1, 5)
		assert_true(grid.has_cell(cell_pos))

		# When setting the value of this cell with its current value
		grid.set_cell(cell_pos, cells[cell_pos])

		# Then no signal is emitted and the cell keeps its value
		assert_signal_emit_count(grid.cell_changed, 0)
		assert_signal_emit_count(grid.changed, 0)
		assert_eq(grid.get_cell(cell_pos), cells[cell_pos])

	func test_erase_missing_cell_emits_no_signal() -> void:
		# Given a filled grid whose signals are watched
		watch_signals(grid)
		var cell_pos: Vector2i = Vector2i(1, 1)
		assert_false(grid.has_cell(cell_pos))

		# When erasing this missing cell
		var is_erased: bool = grid.erase_cell(cell_pos)

		# Then nothing is erased and no signal is emitted
		assert_false(is_erased)
		assert_signal_emit_count(grid.cell_changed, 0)
		assert_signal_emit_count(grid.changed, 0)

	func test_erase_existing_cell_emits_signals() -> void:
		# Given a filled grid whose signals are watched
		watch_signals(grid)
		var cell_pos: Vector2i = Vector2i(-6, -7)
		assert_true(grid.has_cell(cell_pos))

		# When erasing this existing cell
		var is_erased: bool = grid.erase_cell(cell_pos)

		# Then the cell is erased, cell_changed is emitted once with the cell, and changed is emitted
		# once
		assert_true(is_erased)
		assert_signal_emit_count(grid.cell_changed, 1)
		assert_signal_emitted_with_parameters(grid.cell_changed, [cell_pos])
		assert_signal_emit_count(grid.changed, 1)

	func test_clear_emits_cell_changed_per_cell() -> void:
		# Given a filled grid with at least one cell, whose signals are watched
		watch_signals(grid)
		var cell_count: int = grid.get_cell_count()
		assert_gt(cell_count, 0)

		# When clearing the grid
		grid.clear()

		# Then cell_changed is emitted once per cell, changed is emitted only once, and the grid is
		# empty
		assert_signal_emit_count(grid.cell_changed, cell_count)
		assert_signal_emit_count(grid.changed, 1)
		assert_eq(grid.get_cells(), [])
		assert_eq(grid.get_cell_count(), 0)

	func test_cell_changed_is_emitted_after_set() -> void:
		# Given a filled grid, a missing cell and a receiver that reads the cell when cell_changed
		# is emitted
		var cell_pos: Vector2i = Vector2i(1, 1)
		var read_values: Array = []
		grid.cell_changed.connect(func(cell: Vector2i): read_values.append(grid.get_cell(cell)))

		# When setting the value of the cell
		grid.set_cell(cell_pos, "Test")

		# Then the receiver already reads the new value
		assert_eq(read_values, ["Test"])

	func test_cell_changed_is_emitted_after_erase() -> void:
		# Given a filled grid, an existing cell and a receiver that reads the cell when
		# cell_changed is emitted
		var cell_pos: Vector2i = Vector2i(-1, -3)
		assert_true(grid.has_cell(cell_pos))
		var read_values: Array = []
		grid.cell_changed.connect(func(cell: Vector2i): read_values.append(grid.get_cell(cell)))

		# When erasing the cell
		var is_erased: bool = grid.erase_cell(cell_pos)

		# Then the cell is erased and the receiver already reads null
		assert_true(is_erased)
		assert_eq(read_values, [null])

	func test_cell_changed_is_emitted_after_clear() -> void:
		# Given a filled grid with at least one cell and a receiver that reads the cell when
		# cell_changed is emitted
		var cell_count: int = grid.get_cell_count()
		assert_gt(cell_count, 0)

		var read_values: Array[bool]
		grid.cell_changed.connect(func(cell: Vector2i): read_values.append(grid.has_cell(cell)))

		# When clearing the grid
		grid.clear()

		# Then the receiver is called once per cell and already finds each cell missing
		assert_eq(read_values.size(), cell_count)
		for has_cell in read_values:
			assert_false(has_cell)


class TestSaveGrid:
	extends GutTest

	const PATH: String = "user://test_hex_grid.tres"

	func after_each() -> void:
		DirAccess.remove_absolute(PATH)

	func test_saved_grid_keeps_its_cells() -> void:
		# Given a grid filled with a few cells
		var grid: HexGrid = HexGrid.new()
		var cell1: Vector2i = Vector2i(0, 0)
		var cell2: Vector2i = Vector2i(-2, 3)
		var cell3: Vector2i = Vector2i(1, 8)

		grid.set_cell(cell1, 5)
		grid.set_cell(cell2, "forest")
		grid.set_cell(cell3, false)

		# When saving it to a .tres file and loading it back
		assert_eq(ResourceSaver.save(grid, PATH), OK)
		var loaded := ResourceLoader.load(PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as HexGrid

		# Then the loaded grid has the same cells with the same values
		assert_not_null(loaded)
		assert_eq(loaded.get_cell_count(), grid.get_cell_count())
		assert_eq(loaded.get_cell(cell1), grid.get_cell(cell1))
		assert_eq(loaded.get_cell(cell2), grid.get_cell(cell2))
		assert_eq(loaded.get_cell(cell3), grid.get_cell(cell3))


class TestGridNeighbors:
	extends GutTest

	# (1, -1) and its 6 neighbors, in direction order, plus the isolated cell (-3, 0)
	var cells: Dictionary[Vector2i, Variant] = {
		Vector2i(1, -1): 0,
		Vector2i(2, -1): 1,
		Vector2i(2, -2): 2,
		Vector2i(1, -2): 3,
		Vector2i(0, -1): 4,
		Vector2i(0, 0): 5,
		Vector2i(1, 0): 6,
		Vector2i(-3, 0): -1
	}

	var grid: HexGrid

	func before_each() -> void:
		grid = HexGrid.new()
		for cell in cells:
			grid.set_cell(cell, cells[cell])

	func test_get_neighbors_of_surrounded_cell_returns_all_six() -> void:
		# Given a cell whose 6 neighbors are all present
		# When getting the neighbors of this cell
		var neighbors: Array[Vector2i] = grid.get_neighbors(Vector2i(1, -1))

		# Then the 6 neighbors are returned, in direction order
		var expected_neighbors: Array[Vector2i] = [
			Vector2i(2, -1),
			Vector2i(2, -2),
			Vector2i(1, -2),
			Vector2i(0, -1),
			Vector2i(0, 0),
			Vector2i(1, 0)
		]

		assert_eq(neighbors, expected_neighbors)

	func test_get_neighbors_of_edge_cell_returns_present_ones() -> void:
		# Given a cell at the edge of the grid
		# When getting the neighbors of this cell
		var neighbors: Array[Vector2i] = grid.get_neighbors(Vector2i(0, -1))

		# Then only the present neighbors are returned, in direction order
		var expected_neighbors: Array[Vector2i] = [
			Vector2i(1, -1),
			Vector2i(1, -2),
			Vector2i(0, 0),
		]

		assert_eq(neighbors, expected_neighbors)

	func test_get_neighbors_of_isolated_cell_returns_empty() -> void:
		# Given a cell with no present neighbor
		# When getting the neighbors of this cell
		var neighbors: Array[Vector2i] = grid.get_neighbors(Vector2i(-3, 0))

		# Then an empty array is returned
		assert_eq(neighbors, [])

	func test_get_neighbors_of_missing_cell_returns_present_ones() -> void:
		# Given a missing cell next to present cells
		# When getting the neighbors of this missing cell
		var neighbors: Array[Vector2i] = grid.get_neighbors(Vector2i(2, 0))

		# Then the present neighbors are returned, in direction order, and no error is pushed
		var expected_neighbors: Array[Vector2i] = [
			Vector2i(2, -1),
			Vector2i(1, 0),
		]

		assert_eq(neighbors, expected_neighbors)

	func test_get_neighbors_returns_copy() -> void:
		# Given the neighbors of a cell
		var neighbors: Array[Vector2i] = grid.get_neighbors(Vector2i(1, -1))

		# When modifying the returned array
		neighbors.clear()

		# Then the grid is unchanged and the neighbors of the cell are still the same
		var grid_neighbors: Array[Vector2i] = grid.get_neighbors(Vector2i(1, -1))
		assert_eq(grid_neighbors.size(), 6)
		assert_eq(neighbors.size(), 0)
