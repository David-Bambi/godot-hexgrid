@icon("res://addons/hex_grid/icon.svg")
class_name HexGrid
extends Resource

## Stores one value per cell of a hexagonal map, independent of any visual.
## A cell is either present with a value, or missing: [code]null[/code] is never stored.

## Emitted after [param cell] is added, modified or removed. Read the new value with
## [method get_cell]: [code]null[/code] means the cell was removed.
signal cell_changed(cell: Vector2i)

# Value of each present cell. Saved in the .tres file but hidden from the inspector.
@export_storage var _grid: Dictionary[Vector2i, Variant] = {}


## Sets the value of [param cell], adding the cell if it is missing, then emits
## [signal cell_changed] and [signal Resource.changed]. Emits nothing if the cell already has this
## value. Reports an error and changes nothing if [param value] is [code]null[/code]: use
## [method erase_cell] to remove a cell.
func set_cell(cell: Vector2i, value: Variant) -> void:
	if value == null:
		push_error("HexGrid.set_cell : Null value is invalid.")
		return

	var old_value: Variant = get_cell(cell)
	# == between incompatible types is an error: compare the types first.
	if typeof(value) == typeof(old_value) and value == old_value:
		return

	_grid[cell] = value
	cell_changed.emit(cell)
	changed.emit()


## Returns the value of [param cell], or [param default] if the cell is missing (no error).
func get_cell(cell: Vector2i, default: Variant = null) -> Variant:
	return _grid[cell] if has_cell(cell) else default


## Returns [code]true[/code] if [param cell] is present in the grid.
func has_cell(cell: Vector2i) -> bool:
	return _grid.has(cell)


## Removes [param cell] from the grid. Returns [code]true[/code] if the cell was present; only then
## emits [signal cell_changed] and [signal Resource.changed].
func erase_cell(cell: Vector2i) -> bool:
	var is_erased: bool = _grid.erase(cell)
	if is_erased:
		cell_changed.emit(cell)
		changed.emit()
	return is_erased


## Returns the positions of all the present cells, in no guaranteed order. The array is a new
## copy: modifying it does not change the grid.
func get_cells() -> Array[Vector2i]:
	return _grid.keys()


## Returns the number of present cells.
func get_cell_count() -> int:
	return _grid.size()


## Removes all the cells from the grid, then emits [signal cell_changed] once per removed cell and
## [signal Resource.changed] once. Emits nothing if the grid is already empty.
func clear() -> void:
	if _grid.is_empty():
		return

	var cleared_cells: Array[Vector2i] = get_cells()
	_grid.clear()

	for cell in cleared_cells:
		cell_changed.emit(cell)

	changed.emit()


## Returns the neighbors of [param cell] that are present in the grid, in direction order (see
## [method HexCoords.neighbors]). [param cell] itself may be missing. The array is a new copy.
func get_neighbors(cell: Vector2i) -> Array[Vector2i]:
	var neighbor_coord: Array[Vector2i] = HexCoords.neighbors(cell)
	var neighbor_to_ret: Array[Vector2i] = []

	for coord in neighbor_coord:
		if has_cell(coord):
			neighbor_to_ret.push_back(coord)

	return neighbor_to_ret


## Explores the grid from [param start], one step at a time (breadth-first search), and returns
## [code]came_from[/code]: each reached cell, mapped to the cell it was reached from.
## [param start] is mapped to itself and is always reached.
## [br]Only cells present in the grid are reached (see [method get_neighbors]). [param cost] is the
## movement cost of entering a cell, [code]func(cell: Vector2i) -> float[/code]: here only
## [constant @GDScript.INF] matters, it blocks the cell. Without [param cost], every present cell
## can be entered. [param max_steps] limits the number of steps from [param start]; -1 means no
## limit.
## [br]Use [method reconstruct_path] to get the path to a reached cell.
## Reports an error and returns an empty dictionary if [param start] is missing from the grid or
## if [param max_steps] is lower than -1.
func breadth_first_search(
	start: Vector2i, cost: Callable = Callable(), max_steps: int = -1
) -> Dictionary[Vector2i, Vector2i]:
	if not has_cell(start):
		push_error("HexGrid.breadth_first_search : Start position %s is missing from grid." % start)
		return {}

	if max_steps < -1:
		push_error("HexGrid.breadth_first_search : Max steps %d can't be lower than -1" % max_steps)
		return {}

	var border: Array[Vector2i] = [start]
	var came_from: Dictionary[Vector2i, Vector2i] = {start: start}
	var steps: Dictionary[Vector2i, int] = {start: 0}

	while not border.is_empty():
		var current_cell: Vector2i = border.pop_back()
		var neighbors: Array[Vector2i] = get_neighbors(current_cell)

		for neighbor in neighbors:
			if came_from.has(neighbor) or (cost.is_valid() and cost.call(neighbor) == INF):
				continue

			if max_steps != -1 and steps[current_cell] == max_steps:
				continue

			steps[neighbor] = steps[current_cell] + 1
			border.push_front(neighbor)
			came_from[neighbor] = current_cell

	return came_from


## Returns the path from the start of [param came_from] to [param destination], both included, by
## going back through [param came_from] (see [method breadth_first_search]). Returns an empty
## array if [param destination] was not reached.
static func reconstruct_path(
	came_from: Dictionary[Vector2i, Vector2i], destination: Vector2i
) -> Array[Vector2i]:
	if not came_from.has(destination):
		return []

	var path: Array[Vector2i] = [destination]
	var current_node: Vector2i = destination
	var came_from_node: Vector2i = came_from[destination]

	while came_from_node != current_node:
		path.push_back(came_from_node)
		current_node = came_from_node
		came_from_node = came_from[came_from_node]

	path.reverse()
	return path


## Explores the grid from [param start], cheapest cells first (Dijkstra's algorithm), and returns a
## [HexSearchResult]: each reached cell, with the cell it was reached from and its total cost from
## [param start]. [param start] costs 0, is mapped to itself and is always reached.
## [br]Only cells present in the grid are reached (see [method get_neighbors]). [param cost] is the
## movement cost of entering a cell, [code]func(cell: Vector2i) -> float[/code]:
## [constant @GDScript.INF] blocks the cell and 0 is valid. Without [param cost], entering a cell
## costs 1. [param max_cost] is the budget: a cell is reached if its total cost is lower than or
## equal to it. [constant @GDScript.INF] means no limit.
## [br]Use [method reconstruct_path] with [member HexSearchResult.came_from] to get the path to a
## reached cell.
## Reports an error once for each cell with a negative cost, blocks it and lists it in
## [member HexSearchResult.is_in_error]. Reports an error and returns an empty result if
## [param start] is missing from the grid or if [param max_cost] is negative.
func dijkstra(
	start: Vector2i, cost: Callable = Callable(), max_cost: float = INF
) -> HexSearchResult:
	var result: HexSearchResult = HexSearchResult.new()

	if not has_cell(start):
		push_error("HexGrid.dijkstra : Start position %s is missing from grid." % start)
		return result

	if max_cost < 0:
		push_error("HexGrid.dijkstra : Max cost %s can't be negative" % max_cost)
		return result

	var border: Array[Vector2i] = [start]
	result.came_from[start] = start
	result.cost_so_far[start] = 0

	while not border.is_empty():
		# Find the border cell with the lowest cost so far: it is the next cell to explore.
		var best_index: int = 0
		for i in range(1, border.size()):
			if result.cost_so_far[border[i]] < result.cost_so_far[border[best_index]]:
				best_index = i

		# Remove the cell from the border and evaluate its neighbors.
		var current_cell: Vector2i = border[best_index]
		border.remove_at(best_index)

		var neighbors: Array[Vector2i] = get_neighbors(current_cell)

		for neighbor in neighbors:
			if result.is_in_error.has(neighbor):
				continue

			# Find the cost of entering the neighbor: a negative cost or INF blocks it.
			var entry_cost: float = cost.call(neighbor) if cost.is_valid() else 1.0
			if entry_cost < 0:
				push_error("HexGrid.dijkstra : Cell %s has a negative cost" % neighbor)
				result.is_in_error.push_back(neighbor)
				continue

			if entry_cost == INF:
				continue

			# Find the total cost of the neighbor through this cell, and skip it over the budget.
			var new_cost: float = result.cost_so_far[current_cell] + entry_cost
			if new_cost > max_cost:
				continue

			# Keep this path if the neighbor was not reached yet, or if this path is cheaper.
			if not result.cost_so_far.has(neighbor) or new_cost < result.cost_so_far[neighbor]:
				result.cost_so_far[neighbor] = new_cost
				result.came_from[neighbor] = current_cell

				# Add the neighbor to the border, to explore it later.
				if not border.has(neighbor):
					border.push_front(neighbor)
	return result


## Explores the grid from [param start] towards [param goal], closest cells to [param goal] first
## (greedy best-first search), and returns [code]came_from[/code]: each seen cell, mapped to the
## cell it was reached from. [param start] is mapped to itself. The search stops as soon as
## [param goal] is explored: it is fast, but the path is neither the shortest nor the cheapest for
## sure. Use [method a_star] for the cheapest path.
## [br]Only cells present in the grid are reached (see [method get_neighbors]). [param cost] is the
## movement cost of entering a cell, [code]func(cell: Vector2i) -> float[/code]: here only
## [constant @GDScript.INF] matters, it blocks the cell. Without [param cost], every present cell
## can be entered.
## [br]Use [method reconstruct_path] to get the path to [param goal]: it is empty if [param goal]
## was not reached.
## Reports an error and returns an empty dictionary if [param start] or [param goal] is missing from
## the grid.
func greedy_best_first_search(
	start: Vector2i, goal: Vector2i, cost: Callable = Callable()
) -> Dictionary[Vector2i, Vector2i]:
	if not has_cell(start):
		push_error(
			"HexGrid.greedy_best_first_search : Start position %s is missing from grid." % start
		)
		return {}

	if not has_cell(goal):
		push_error(
			"HexGrid.greedy_best_first_search : Goal position %s is missing from grid." % goal
		)
		return {}

	var border: Array[Vector2i] = [start]
	var came_from: Dictionary[Vector2i, Vector2i] = {start: start}

	while not border.is_empty():
		# Find the border cell closest to the goal: it is the next cell to explore.
		var best_index: int = 0
		for i in range(1, border.size()):
			if HexCoords.distance(border[i], goal) < HexCoords.distance(border[best_index], goal):
				best_index = i

		# Remove the cell from the border and evaluate its neighbors.
		var current_cell: Vector2i = border[best_index]
		border.remove_at(best_index)

		if current_cell == goal:
			return came_from

		for neighbor in get_neighbors(current_cell):
			# Skip the cells already seen and the blocked cells.
			if came_from.has(neighbor) or (cost.is_valid() and cost.call(neighbor) == INF):
				continue

			came_from[neighbor] = current_cell
			border.push_front(neighbor)

	return came_from


## Finds the cheapest path from [param start] to [param goal] (A* algorithm) and returns a
## [HexSearchResult]: each seen cell, with the cell it was reached from and its total cost from
## [param start]. [param start] costs 0 and is mapped to itself. Cells are explored by lowest total
## cost plus distance to [param goal], and the search stops as soon as [param goal] is explored:
## [member HexSearchResult.cost_so_far] of [param goal] is the cost of the path.
## [br]Only cells present in the grid are reached (see [method get_neighbors]). [param cost] is the
## movement cost of entering a cell, [code]func(cell: Vector2i) -> float[/code]:
## [constant @GDScript.INF] blocks the cell. Without [param cost], entering a cell costs 1.
## [br][b]Note:[/b] the path is the cheapest only if entering any cell costs at least 1. A lower
## cost is accepted, but the path may not be the cheapest: use [method dijkstra] in that case.
## [br]Use [method reconstruct_path] with [member HexSearchResult.came_from] to get the path to
## [param goal]: it is empty if [param goal] was not reached.
## Reports an error once for each cell with a negative cost, blocks it and lists it in
## [member HexSearchResult.is_in_error]. Reports an error and returns an empty result if
## [param start] or [param goal] is missing from the grid.
func a_star(start: Vector2i, goal: Vector2i, cost: Callable = Callable()) -> HexSearchResult:
	var result: HexSearchResult = HexSearchResult.new()

	if not has_cell(start):
		push_error("HexGrid.a_star : Start position %s is missing from grid." % start)
		return result

	if not has_cell(goal):
		push_error("HexGrid.a_star : Goal position %s is missing from grid." % goal)
		return result

	var border: Array[Vector2i] = [start]
	result.came_from[start] = start
	result.cost_so_far[start] = 0

	while not border.is_empty():
		# Find the border cell with the lowest cost so far plus distance to the goal: it is the
		# next cell to explore.
		var best: int = 0
		var best_priority: float = (
			result.cost_so_far[border[best]] + HexCoords.distance(border[best], goal)
		)
		for i in range(1, border.size()):
			var priority: float = (
				result.cost_so_far[border[i]] + HexCoords.distance(border[i], goal)
			)

			if priority < best_priority:
				best_priority = priority
				best = i

		# Remove the cell from the border and evaluate its neighbors.
		var current_cell: Vector2i = border[best]
		border.remove_at(best)
		if current_cell == goal:
			return result

		var neighbors: Array[Vector2i] = get_neighbors(current_cell)

		for neighbor in neighbors:
			if result.is_in_error.has(neighbor):
				continue

			# Find the cost of entering the neighbor: a negative cost or INF blocks it.
			var entry_cost: float = cost.call(neighbor) if cost.is_valid() else 1.0
			if entry_cost < 0:
				push_error("HexGrid.a_star : Cell %s has a negative cost" % neighbor)
				result.is_in_error.push_back(neighbor)
				continue

			if entry_cost == INF:
				continue

			# Find the total cost of the neighbor through this cell.
			var new_cost: float = result.cost_so_far[current_cell] + entry_cost

			# Keep this path if the neighbor was not reached yet, or if this path is cheaper.
			if not result.cost_so_far.has(neighbor) or new_cost < result.cost_so_far[neighbor]:
				result.cost_so_far[neighbor] = new_cost
				result.came_from[neighbor] = current_cell

				# Add the neighbor to the border, to explore it later.
				if not border.has(neighbor):
					border.push_front(neighbor)
	return result
