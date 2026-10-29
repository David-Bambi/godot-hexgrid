extends GutTest

# Map of the course city "Parcours en largeur": a hexagon of radius 3 around (0, 0) with a wall of
# 5 cells in the middle. The start is in the bottom left corner, the goal on the other side of the
# wall.
var walls: Array[Vector2i] = [
	Vector2i(1, -2), Vector2i(1, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 2)
]
var start: Vector2i = Vector2i(-3, 2)
var goal: Vector2i = Vector2i(3, -1)

# Number of cells reached from the start for each number of steps (index = number of steps).
# 32 cells in all: the 37 cells of the map minus the 5 walls.
var cell_count_by_steps: Array[int] = [1, 4, 5, 5, 4, 4, 3, 5, 1]

# Top right corner of the map, enclosed by turning its 3 neighbors into walls. The search from the
# start then reaches 28 cells: the 32 cells that are not walls, minus the 3 new walls and the
# enclosed corner. The goal is still reached in 7 steps.
var enclosed_cell: Vector2i = Vector2i(3, -3)
var enclosure: Array[Vector2i] = [Vector2i(2, -3), Vector2i(2, -2), Vector2i(3, -2)]

var grid: HexGrid


func before_each() -> void:
	grid = HexGrid.new()

	for cell in HexCoords.cells_in_range(Vector2i(0, 0), 3):
		grid.set_cell(cell, "wall" if cell in walls else "floor")


# Movement cost given by the game: INF for a wall, 1 elsewhere.
func _cost(cell: Vector2i) -> float:
	return INF if grid.get_cell(cell) == "wall" else 1.0


func test_bfs_reaches_all_cells_except_walls() -> void:
	# Given the map with walls and the cost function
	# When searching from the start without a step limit
	var came_from: Dictionary[Vector2i, Vector2i] = grid.breadth_first_search(start, _cost)

	# Then the 32 cells that are not walls are reached, and no wall
	assert_eq(came_from.size(), 32)
	for wall in walls:
		assert_false(came_from.has(wall))

	for cell in came_from:
		assert_true(grid.has_cell(cell))


func test_bfs_start_comes_from_itself() -> void:
	# Given the map with walls and the cost function
	# When searching from the start
	var came_from: Dictionary[Vector2i, Vector2i] = grid.breadth_first_search(start, _cost)

	# Then came_from of the start is the start
	assert_eq(came_from.get(start), start)


func test_bfs_counts_cells_by_number_of_steps() -> void:
	# Given the map with walls and the cost function
	# When searching from the start, then rebuilding the path to each reached cell
	var came_from: Dictionary[Vector2i, Vector2i] = grid.breadth_first_search(start, _cost)
	var counts: Array[int] = []
	counts.resize(cell_count_by_steps.size())

	for cell in came_from:
		var steps: int = HexGrid.reconstruct_path(came_from, cell).size() - 1
		counts[steps] += 1

	# Then the number of cells for each number of steps is cell_count_by_steps
	assert_eq(counts, cell_count_by_steps)


func test_bfs_with_max_steps_stops_at_the_limit() -> void:
	# Given the map with walls and the cost function
	# When searching from the start with a limit of 2 steps, then of 0 steps
	var came_from_2: Dictionary[Vector2i, Vector2i] = grid.breadth_first_search(start, _cost, 2)
	var came_from_0: Dictionary[Vector2i, Vector2i] = grid.breadth_first_search(start, _cost, 0)

	# Then 10 cells are reached for 2 steps, and only the start for 0 steps
	assert_eq(came_from_2.size(), 10)
	for cell in came_from_2:
		assert_lte(HexGrid.reconstruct_path(came_from_2, cell).size() - 1, 2)

	assert_eq(came_from_0.size(), 1)
	assert_eq(came_from_0.get(start), start)


func test_bfs_without_cost_reaches_every_cell() -> void:
	# Given the map with walls
	# When searching from the start without a cost function
	var came_from: Dictionary[Vector2i, Vector2i] = grid.breadth_first_search(start)

	# Then the 37 cells of the map are reached, walls included
	assert_eq(came_from.size(), 37)
	for cell in came_from:
		assert_true(grid.has_cell(cell))

	for wall in walls:
		assert_true(came_from.has(wall))


func test_bfs_does_not_reach_enclosed_cell() -> void:
	# Given a cell surrounded by walls
	for wall in enclosure:
		grid.set_cell(wall, "wall")

	# When searching from the start
	var came_from: Dictionary[Vector2i, Vector2i] = grid.breadth_first_search(start, _cost)

	# Then the enclosed cell is not reached
	assert_false(came_from.has(enclosed_cell))
	assert_eq(came_from.size(), 28)
	assert_eq(HexGrid.reconstruct_path(came_from, enclosed_cell), [])


func test_bfs_does_not_reach_absent_cell() -> void:
	# Given a cell outside the map
	var missing_cell: Vector2i = Vector2i(0, 4)
	assert_false(grid.has_cell(missing_cell))

	# When searching from the start
	var came_from: Dictionary[Vector2i, Vector2i] = grid.breadth_first_search(start)

	# Then the absent cell is not reached
	assert_false(came_from.has(missing_cell))
	assert_eq(HexGrid.reconstruct_path(came_from, missing_cell), [])


func test_bfs_with_absent_start_pushes_error() -> void:
	# Given a start outside the map
	var missing_start_cell: Vector2i = Vector2i(0, 4)
	assert_false(grid.has_cell(missing_start_cell))

	# When searching from this start
	var came_from: Dictionary[Vector2i, Vector2i] = grid.breadth_first_search(missing_start_cell)

	# Then an error from HexGrid.breadth_first_search is pushed and the result is empty
	assert_push_error("HexGrid.breadth_first_search")
	assert_eq(came_from, {})


func test_bfs_with_invalid_max_steps_pushes_error() -> void:
	# Given the map and a limit of -2 steps
	# When searching from the start
	var came_from: Dictionary[Vector2i, Vector2i] = grid.breadth_first_search(start, _cost, -2)

	# Then an error from HexGrid.breadth_first_search is pushed and the result is empty
	assert_push_error("HexGrid.breadth_first_search")
	assert_eq(came_from, {})


func test_reconstruct_path_goes_around_the_wall() -> void:
	# Given the result of the search from the start
	var came_from: Dictionary[Vector2i, Vector2i] = grid.breadth_first_search(start, _cost)

	# When rebuilding the path to the goal
	var path: Array[Vector2i] = HexGrid.reconstruct_path(came_from, goal)

	# Then the path has 8 cells (7 steps), from the start to the goal, each cell a neighbor of the
	# previous one, and no wall
	assert_eq(path.size(), 8)
	assert_eq(path.front(), start)
	assert_eq(path.back(), goal)

	for i in range(1, path.size()):
		assert_eq(HexCoords.distance(path[i - 1], path[i]), 1)
		assert_true(grid.get_cell(path[i]) != "wall")


func test_reconstruct_path_to_start_returns_start() -> void:
	# Given the result of the search from the start
	var came_from: Dictionary[Vector2i, Vector2i] = grid.breadth_first_search(start, _cost)

	# When rebuilding the path to the start
	var path: Array[Vector2i] = HexGrid.reconstruct_path(came_from, start)

	# Then only the start is returned
	assert_eq(path, [start])


func test_reconstruct_path_to_unreached_cell_returns_empty() -> void:
	# Given the result of the search from the start
	var came_from: Dictionary[Vector2i, Vector2i] = grid.breadth_first_search(start, _cost)

	# When rebuilding the path to a wall
	var path: Array[Vector2i] = HexGrid.reconstruct_path(came_from, walls[0])

	# Then the returned array is empty
	assert_eq(path, [])
