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
