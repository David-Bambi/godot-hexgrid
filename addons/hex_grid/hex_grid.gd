class_name HexGrid
extends Resource

## Stores one value per cell of a hexagonal map, independent of any visual.
## A cell is either present with a value, or missing: [code]null[/code] is never stored.

# Value of each present cell. Saved in the .tres file but hidden from the inspector.
@export_storage var _grid: Dictionary[Vector2i, Variant] = {}


## Sets the value of [param cell], adding the cell if it is missing. Reports an error and changes
## nothing if [param value] is [code]null[/code]: use [method erase_cell] to remove a cell.
func set_cell(cell: Vector2i, value: Variant) -> void:
	if value == null:
		push_error("HexGrid.set_cell : Null value is invalid.")
		return

	_grid[cell] = value


## Returns the value of [param cell], or [param default] if the cell is missing (no error).
func get_cell(cell: Vector2i, default: Variant = null) -> Variant:
	return _grid[cell] if has_cell(cell) else default


## Returns [code]true[/code] if [param cell] is present in the grid.
func has_cell(cell: Vector2i) -> bool:
	return _grid.has(cell)


## Removes [param cell] from the grid. Returns [code]true[/code] if the cell was present.
func erase_cell(cell: Vector2i) -> bool:
	return _grid.erase(cell)


## Returns the positions of all the present cells, in no guaranteed order. The array is a new
## copy: modifying it does not change the grid.
func get_cells() -> Array[Vector2i]:
	return _grid.keys()


## Returns the number of present cells.
func get_cell_count() -> int:
	return _grid.size()


## Removes all the cells from the grid.
func clear() -> void:
	_grid.clear()
