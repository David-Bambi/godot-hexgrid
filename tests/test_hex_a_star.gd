extends GutTest

# Same map as the Dijkstra tests: a hexagon of radius 3 around (0, 0) with a wall of 5 cells in the
# middle and 3 forest cells near the goal.
var walls: Array[Vector2i] = [
	Vector2i(1, -2), Vector2i(1, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 2)
]
var forests: Array[Vector2i] = [Vector2i(1, 1), Vector2i(2, 0), Vector2i(2, 1)]
var start: Vector2i = Vector2i(-3, 2)
var goal: Vector2i = Vector2i(3, -1)

# Cheapest cost from the start to the goal: 9, the same as Dijkstra. Several paths cost 9: check the
# cost and the cells of the path, not one exact path.
var goal_cost: float = 9.0

# Number of cells seen by a search that explores everything from the start. A* stops at the goal,
# so it sees fewer: 30 or 31, depending on the order of the border on equal priorities.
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


# Movement cost given by the game: INF for a wall, 3 for a forest, -1 for a trap, 1 elsewhere.
func _cost(cell: Vector2i) -> float:
	match grid.get_cell(cell):
		"wall":
			return INF
		"forest":
			return 3.0
		"trap":
			return -1.0
		_:
			return 1.0


func test_a_star_finds_cheapest_path_around_forests() -> void:
	# Given the map and the cost function
	# When searching from the start to the goal, then rebuilding the path
	var result: HexSearchResult = grid.a_star(start, goal, _cost)
	var path := HexGrid.reconstruct_path(result.came_from, goal)

	# Then the goal costs goal_cost, and the path goes from the start to the goal, each cell a
	# neighbor of the previous one, without wall or forest
	assert_eq(result.cost_so_far.get(goal), goal_cost)
	assert_eq(path.front(), start)
	assert_eq(path.back(), goal)

	for i in range(1, path.size()):
		assert_ne(grid.get_cell(path[i]), "forest")
		assert_ne(grid.get_cell(path[i]), "wall")
		assert_eq(HexCoords.distance(path[i - 1], path[i]), 1)


func test_a_star_matches_dijkstra_for_every_goal() -> void:
	# Given the map, the cost function and the result of dijkstra from the start
	var result_dijkstra: HexSearchResult = grid.dijkstra(start, _cost)

	# When searching with a_star from the start to each cell reached by dijkstra
	for cell in result_dijkstra.came_from:
		var result_a_star: HexSearchResult = grid.a_star(start, cell, _cost)

		# Then the cost of the cell is the same with both searches
		assert_eq(result_a_star.cost_so_far.get(cell), result_dijkstra.cost_so_far.get(cell))


func test_a_star_path_cost_is_cost_so_far() -> void:
	# Given the map and the cost function
	# When searching from the start to the goal, then rebuilding the path
	var result: HexSearchResult = grid.a_star(start, goal, _cost)
	var path := HexGrid.reconstruct_path(result.came_from, goal)
	assert_gt(path.size(), 1)

	# Then the sum of the costs of entering each cell of the path, start excluded, is the
	# cost_so_far of the goal
	var sum: float = 0.0
	for i in range(1, path.size()):
		sum += _cost(path[i])

	assert_eq(sum, result.cost_so_far.get(goal))


func test_a_star_stops_at_the_goal() -> void:
	# Given the map and the cost function
	# When searching from the start to the goal
	var result: HexSearchResult = grid.a_star(start, goal, _cost)

	# Then the goal is reached, and fewer cells than all_reached_count are seen
	assert_true(result.came_from.has(goal))
	assert_lt(result.came_from.size(), all_reached_count)


func test_a_star_from_start_to_start_returns_start() -> void:
	# Given the map and the cost function
	# When searching from the start to the start, then rebuilding the path
	var result: HexSearchResult = grid.a_star(start, start, _cost)
	var path := HexGrid.reconstruct_path(result.came_from, start)

	# Then only the start is returned, and it costs 0
	assert_eq(result.cost_so_far.get(start), 0.0)
	assert_eq(path, [start])


func test_a_star_does_not_reach_enclosed_goal() -> void:
	# Given a goal surrounded by walls
	for wall in enclosure:
		grid.set_cell(wall, "wall")

	assert_true(grid.has_cell(enclosed_cell))

	# When searching from the start to this goal, then rebuilding the path
	var result: HexSearchResult = grid.a_star(start, enclosed_cell, _cost)
	var path := HexGrid.reconstruct_path(result.came_from, enclosed_cell)

	# Then the goal is not reached and the path is empty
	assert_false(result.came_from.has(enclosed_cell))
	assert_eq(path, [])


func test_a_star_with_negative_cost_pushes_error() -> void:
	# Given a cell whose cost is negative
	var trap: Vector2i = Vector2i(-2, 1)
	grid.set_cell(trap, "trap")

	# When searching from the start to the goal
	var result: HexSearchResult = grid.a_star(start, goal, _cost)

	# Then an error from HexGrid.a_star is pushed, the cell is not reached and it is listed in
	# is_in_error
	assert_push_error("HexGrid.a_star")
	assert_false(result.came_from.has(trap))
	assert_false(result.cost_so_far.has(trap))
	assert_true(result.is_in_error.has(trap))


func test_a_star_with_absent_start_pushes_error() -> void:
	# Given a start outside the map
	var missing_start: Vector2i = Vector2i(4, 0)
	assert_false(grid.has_cell(missing_start))

	# When searching from this start
	var result: HexSearchResult = grid.a_star(missing_start, goal, _cost)

	# Then an error from HexGrid.a_star is pushed and the result is empty
	assert_push_error("HexGrid.a_star")
	assert_eq(result.came_from, {})
	assert_eq(result.cost_so_far, {})


func test_a_star_with_absent_goal_pushes_error() -> void:
	# Given a goal outside the map
	var missing_goal: Vector2i = Vector2i(4, 0)
	assert_false(grid.has_cell(missing_goal))

	# When searching to this goal
	var result: HexSearchResult = grid.a_star(start, missing_goal, _cost)

	# Then an error from HexGrid.a_star is pushed and the result is empty
	assert_push_error("HexGrid.a_star")
	assert_eq(result.came_from, {})
	assert_eq(result.cost_so_far, {})
