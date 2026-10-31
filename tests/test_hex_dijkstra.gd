extends GutTest

# Map of the course city "Dijkstra": a hexagon of radius 3 around (0, 0) with a wall of 5 cells in
# the middle and 3 forest cells near the goal. Entering a forest costs 3, any other cell 1.
var walls: Array[Vector2i] = [
	Vector2i(1, -2), Vector2i(1, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 2)
]
var forests: Array[Vector2i] = [Vector2i(1, 1), Vector2i(2, 0), Vector2i(2, 1)]
var start: Vector2i = Vector2i(-3, 2)
var goal: Vector2i = Vector2i(3, -1)

# Cheapest cost from the start to the goal: 9, by going around the wall by the top and avoiding
# the forests (the shortest path in steps, by the bottom, would cost 11). 12 different paths cost 9:
# check the cost and the cells of the path, not one exact path.
var goal_cost: float = 9.0

# Total cost from the start of each forest cell.
var forest_costs: Dictionary[Vector2i, float] = {
	Vector2i(1, 1): 7.0,
	Vector2i(2, 1): 8.0,
	Vector2i(2, 0): 10.0,
}

# Number of cells reached for each total cost (index = cost). 32 cells in all.
var cell_count_by_cost: Array[int] = [1, 4, 5, 5, 4, 3, 1, 3, 3, 2, 1]

# Number of cells reached for a movement budget (max_cost).
var budget_cases: Array = (
	ParameterFactory
	. named_parameters(
		["max_cost", "count"],
		[
			[0.0, 1],
			[2.0, 10],
			[3.0, 15],
			[9.0, 31],
		]
	)
)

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


# Movement cost given by the game: INF for a wall, 3 for a forest, 0 for a road, -1 for a trap,
# 1 elsewhere.
func _cost(cell: Vector2i) -> float:
	match grid.get_cell(cell):
		"wall":
			return INF
		"forest":
			return 3.0
		"road":
			return 0.0
		"trap":
			return -1.0
		_:
			return 1.0


func test_dijkstra_reaches_all_cells_except_walls() -> void:
	# Given the map with walls, forests and the cost function
	# When searching from the start without a budget
	var result: HexSearchResult = grid.dijkstra(start, _cost)

	# Then the 32 cells that are not walls are reached, no wall, and came_from and cost_so_far
	# have the same cells
	assert_eq(result.came_from.size(), 32)
	assert_eq(result.cost_so_far.size(), 32)

	for wall in walls:
		assert_false(result.came_from.has(wall))
		assert_false(result.cost_so_far.has(wall))

	for cell in result.came_from.keys():
		assert_true(result.cost_so_far.has(cell))


func test_dijkstra_start_costs_zero_and_comes_from_itself() -> void:
	# Given the map and the cost function
	# When searching from the start
	var result: HexSearchResult = grid.dijkstra(start, _cost)

	# Then the cost of the start is 0 and came_from of the start is the start
	assert_eq(result.came_from.get(start), start)
	assert_eq(result.cost_so_far.get(start), 0.0)


func test_dijkstra_finds_cheapest_path_around_forests() -> void:
	# Given the map and the cost function
	# When searching from the start, then rebuilding the path to the goal
	var result: HexSearchResult = grid.dijkstra(start, _cost)
	var path: Array[Vector2i] = HexGrid.reconstruct_path(result.came_from, goal)

	# Then the goal costs goal_cost, and the path goes from the start to the goal, each cell a
	# neighbor of the previous one, without wall or forest
	assert_eq(result.cost_so_far.get(goal), goal_cost)
	assert_eq(path.front(), start)
	assert_eq(path.back(), goal)

	for i in range(1, path.size()):
		assert_eq(HexCoords.distance(path[i - 1], path[i]), 1)
		assert_true(grid.get_cell(path[i]) != "wall" and grid.get_cell(path[i]) != "forest")


func test_dijkstra_forest_costs() -> void:
	# Given the map and the cost function
	# When searching from the start
	var result: HexSearchResult = grid.dijkstra(start, _cost)

	# Then each forest cell has the total cost of forest_costs
	for forest in forest_costs:
		assert_eq(result.cost_so_far.get(forest), forest_costs.get(forest))


func test_dijkstra_counts_cells_by_cost() -> void:
	# Given the map and the cost function
	# When searching from the start
	var result: HexSearchResult = grid.dijkstra(start, _cost)

	var counts: Array[int] = []
	counts.resize(cell_count_by_cost.size())

	# Then the number of cells for each total cost is cell_count_by_cost
	for cell in result.cost_so_far:
		counts[int(result.cost_so_far[cell])] += 1

	assert_eq(counts, cell_count_by_cost)


func test_dijkstra_with_budget_reaches_cells_within_budget(
	p = use_parameters(budget_cases)
) -> void:
	# Given the map, the cost function and a movement budget
	# When searching from the start with this budget
	var result: HexSearchResult = grid.dijkstra(start, _cost, p.max_cost)

	# Then the expected number of cells is reached, each one with a cost within the budget
	assert_eq(result.came_from.size(), p.count)
	for cell in result.came_from:
		assert_lte(result.cost_so_far[cell], p.max_cost)


func test_dijkstra_path_cost_is_cost_so_far() -> void:
	# Given the map and the cost function
	# When searching from the start, then rebuilding the path to each reached cell
	var result: HexSearchResult = grid.dijkstra(start, _cost)

	# Then the sum of the costs of entering each cell of the path, start excluded, is the
	# cost_so_far of the cell
	for cell in result.came_from:
		var path: Array[Vector2i] = HexGrid.reconstruct_path(result.came_from, cell)
		var sum: float = 0.0

		for path_cell in path.slice(1):
			sum += _cost(path_cell)

		assert_eq(sum, result.cost_so_far[cell])


func test_dijkstra_without_cost_matches_breadth_first_search() -> void:
	# Given the map
	# When searching from the start without a cost function, with dijkstra and with
	# breadth_first_search
	var result_dijkstra: HexSearchResult = grid.dijkstra(start)
	var result_bfs: Dictionary[Vector2i, Vector2i] = grid.breadth_first_search(start)

	# Then the same cells are reached, and the cost of each cell is its number of steps
	assert_eq(result_dijkstra.came_from.size(), result_bfs.size())
	for cell in result_bfs:
		assert_true(result_dijkstra.came_from.has(cell))

	for cell in result_dijkstra.cost_so_far:
		var path: Array[Vector2i] = HexGrid.reconstruct_path(result_bfs, cell)
		assert_eq(result_dijkstra.cost_so_far[cell], path.size() - 1)


func test_dijkstra_with_zero_cost_cell() -> void:
	# Given a cell whose cost is 0, next to the start
	var road: Vector2i = Vector2i(-2, 1)
	grid.set_cell(road, "road")

	# When searching from the start
	var result: HexSearchResult = grid.dijkstra(start, _cost)

	# Then the cell is reached, with the same cost as the cell it comes from
	assert_true(result.cost_so_far.has(road))
	assert_eq(result.cost_so_far.get(road), result.cost_so_far.get(result.came_from.get(road)))


func test_dijkstra_with_negative_cost_pushes_error() -> void:
	# Given a cell whose cost is negative
	var trap: Vector2i = Vector2i(-2, 1)
	grid.set_cell(trap, "trap")

	# When searching from the start
	var result: HexSearchResult = grid.dijkstra(start, _cost)

	# Then an error from HexGrid.dijkstra is pushed and the cell is not reached
	assert_push_error("HexGrid.dijkstra")
	assert_false(result.came_from.has(trap))
	assert_false(result.cost_so_far.has(trap))
	assert_eq(result.came_from.size(), 31)


func test_dijkstra_with_absent_start_pushes_error() -> void:
	# Given a start outside the map
	var missing_start: Vector2i = Vector2i(4, 0)
	assert_false(grid.has_cell(missing_start))

	# When searching from this start
	var result: HexSearchResult = grid.dijkstra(missing_start, _cost)

	# Then an error from HexGrid.dijkstra is pushed and the result is empty
	assert_push_error("HexGrid.dijkstra")
	assert_eq(result.came_from, {})
	assert_eq(result.cost_so_far, {})


func test_dijkstra_with_negative_budget_pushes_error() -> void:
	# Given the map and a budget of -1
	# When searching from the start
	var result: HexSearchResult = grid.dijkstra(start, _cost, -1.0)

	# Then an error from HexGrid.dijkstra is pushed and the result is empty
	assert_push_error("HexGrid.dijkstra")
	assert_eq(result.came_from, {})
	assert_eq(result.cost_so_far, {})
