extends GutTest

# Same map as the Dijkstra tests: a hexagon of radius 3 around (0, 0) with a wall of 5 cells in the
# middle and 3 forest cells near the goal. The greedy search ignores the cost of the forests.
var walls: Array[Vector2i] = [
	Vector2i(1, -2), Vector2i(1, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 2)
]
var forests: Array[Vector2i] = [Vector2i(1, 1), Vector2i(2, 0), Vector2i(2, 1)]
var start: Vector2i = Vector2i(-3, 2)
var goal: Vector2i = Vector2i(3, -1)

# Number of cells seen by a search that explores everything from the start. The greedy search stops
# at the goal, so it sees fewer: 21 to 24, depending on the order of the border on equal distances.
# For the same reason, the path has 9 or 10 steps: check its cells, not one exact path.
var all_reached_count: int = 32

# Top right corner of the map, enclosed by turning its 3 neighbors into walls.
var enclosed_cell: Vector2i = Vector2i(3, -3)
var enclosure: Array[Vector2i] = [Vector2i(2, -3), Vector2i(2, -2), Vector2i(3, -2)]

var grid: HexGrid


func before_each() -> void:
	grid = HexGrid.new()

	for cell in HexCoords.cells_in_range(Vector2i(0, 0), 3):
		if cell in walls:
			grid.set_cell(cell, "wall")
		elif cell in forests:
			grid.set_cell(cell, "forest")
		else:
			grid.set_cell(cell, "floor")


# Movement cost given by the game: INF for a wall, 3 for a forest, 1 elsewhere.
func _cost(cell: Vector2i) -> float:
	match grid.get_cell(cell):
		"wall":
			return INF
		"forest":
			return 3.0
		_:
			return 1.0


func test_greedy_finds_valid_path_around_the_wall() -> void:
	# Given the map and the cost function
	# When searching from the start to the goal, then rebuilding the path
	var came_from := grid.greedy_best_first_search(start, goal, _cost)
	var path := HexGrid.reconstruct_path(came_from, goal)

	# Then the path goes from the start to the goal, each cell a neighbor of the previous one,
	# without wall
	assert_eq(path.front(), start)
	assert_eq(path.back(), goal)
	for i in range(1, path.size()):
		assert_ne(grid.get_cell(path[i]), "wall")
		assert_eq(HexCoords.distance(path[i - 1], path[i]), 1)


func test_greedy_stops_at_the_goal() -> void:
	# Given the map and the cost function
	# When searching from the start to the goal
	var came_from := grid.greedy_best_first_search(start, goal, _cost)
	var path := HexGrid.reconstruct_path(came_from, goal)

	# Then the goal is reached, and fewer cells than all_reached_count are seen
	assert_lt(came_from.size(), all_reached_count)
	assert_true(came_from.has(goal))
	assert_eq(path.back(), goal)


func test_greedy_without_cost_goes_straight_to_the_goal() -> void:
	# Given the map, without a cost function: the walls block nothing
	# When searching from the start to the goal, then rebuilding the path
	var came_from := grid.greedy_best_first_search(start, goal)
	var path := HexGrid.reconstruct_path(came_from, goal)

	# Then the path has distance(start, goal) steps
	assert_eq(path.size() - 1, HexCoords.distance(start, goal))


func test_greedy_from_start_to_start_returns_start() -> void:
	# Given the map and the cost function
	# When searching from the start to the start, then rebuilding the path
	var came_from := grid.greedy_best_first_search(start, start, _cost)
	var path := HexGrid.reconstruct_path(came_from, start)

	# Then only the start is returned
	assert_eq(path, [start])


func test_greedy_does_not_reach_enclosed_goal() -> void:
	# Given a goal surrounded by walls
	for wall in enclosure:
		grid.set_cell(wall, "wall")

	assert_true(grid.has_cell(enclosed_cell))

	# When searching from the start to this goal, then rebuilding the path
	var came_from := grid.greedy_best_first_search(start, enclosed_cell, _cost)
	var path := HexGrid.reconstruct_path(came_from, enclosed_cell)

	# Then the goal is not reached and the path is empty
	assert_eq(path, [])


func test_greedy_with_absent_start_pushes_error() -> void:
	# Given a start outside the map
	var missing_start: Vector2i = Vector2i(4, 0)
	assert_false(grid.has_cell(missing_start))

	# When searching from this start
	var came_from := grid.greedy_best_first_search(missing_start, goal, _cost)

	# Then an error from HexGrid.greedy_best_first_search is pushed and the result is empty
	assert_push_error("HexGrid.greedy_best_first_search")
	assert_eq(came_from, {})


func test_greedy_with_absent_goal_pushes_error() -> void:
	# Given a goal outside the map
	var missing_goal: Vector2i = Vector2i(4, 8)
	assert_false(grid.has_cell(missing_goal))

	# When searching to this goal
	var came_from := grid.greedy_best_first_search(start, missing_goal, _cost)

	# Then an error from HexGrid.greedy_best_first_search is pushed and the result is empty
	assert_push_error("HexGrid.greedy_best_first_search")
	assert_eq(came_from, {})
