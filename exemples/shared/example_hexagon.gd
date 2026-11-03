class_name ExampleHexagon
extends Node2D

# Value of the selected or hovered cell when there is none.
const NO_CELL_SELECTED: Vector2i = Vector2i(-9999, -9999)

## Starting position of each unit, in offset coordinates of [member terrain_map]. In this
## example, a unit is only a [UnitType] placed on the map: a real game needs a unit class that
## holds its own state (position, health...) and points to its [UnitType].
@export var units: Dictionary[Vector2i, UnitType] = {}

## [Terrain] of each source ID of the tile set.
@export var terrains: Dictionary[int, Terrain] = {}

## Offset layout of the hexagonal grid, used to convert map coordinates to axial coordinates.
@export var offset: HexCoords.OffsetLayout

## Layer that displays the terrain.
@export var terrain_map: TileMapLayer

## Layer that displays the selection, the hovered cell and the path.
@export var selection_hover_path_map: TileMapLayer

## Layer that displays the range of the selected unit.
@export var range_map: TileMapLayer

## Layer that displays the cells the selected unit can move to.
@export var movement_map: TileMapLayer

@export_group("Effect tiles")
## Source ID of the tile shown on the hovered cell.
@export var hover_source: int = 6
## Source ID of the tile shown on the selected cell.
@export var selection_source: int = 7
## Source ID of the tile shown on each cell of the path.
@export var path_source: int = 8
## Source ID of the tile shown on the cells in range of the selected unit.
@export var range_source: int = 9
## Source ID of the tile shown on the cells the selected unit can move to.
@export var move_source: int = 10

# Grid used for pathfinding: the Terrain of each cell, in axial coordinates.
var _hex_grid: HexGrid = HexGrid.new()

# Selected cell, in offset coordinates.
var _selected_cell: Vector2i = NO_CELL_SELECTED

# Cell under the mouse cursor, in offset coordinates.
var _hovered_cell: Vector2i = NO_CELL_SELECTED

# Cells of the displayed path, from the selected cell to the destination, in offset coordinates.
var _path_selected: Array[Vector2i] = []


# Returns the cell under the mouse cursor, in offset coordinates.
func _get_cell_terrain_map_position() -> Vector2i:
	var pos: Vector2 = terrain_map.get_local_mouse_position()
	return terrain_map.local_to_map(pos)


# Cost of entering a cell, for the HexGrid searches: INF blocks missing or unwalkable cells, and
# the cells of the other units.
func _terrain_cost(cell: Vector2i) -> float:
	if not _hex_grid.has_cell(cell):
		return INF

	var offset_cell: Vector2i = HexCoords.to_offset(cell, offset)
	if offset_cell in units and offset_cell != _selected_cell:
		return INF

	var terrain: Terrain = _hex_grid.get_cell(cell)
	return terrain.move_cost if terrain.walkable else INF


# Erases the displayed path from the map, except the selected cell.
func _clear_path() -> void:
	for cell in _path_selected:
		if cell == _selected_cell:
			continue
		selection_hover_path_map.erase_cell(cell)
	_path_selected.clear()


func _ready() -> void:
	# Fill the pathfinding grid with the terrain of each cell.
	for cell in terrain_map.get_used_cells():
		var terrain: Terrain = terrains[terrain_map.get_cell_source_id(cell)]
		_hex_grid.set_cell(HexCoords.from_offset(cell, offset), terrain)

	# Display each unit at its starting position.
	for unit_key in units.keys():
		var unit_sprite: Sprite2D = Sprite2D.new()
		unit_sprite.texture = units[unit_key].texture
		unit_sprite.global_position = terrain_map.to_global(terrain_map.map_to_local(unit_key))
		add_child(unit_sprite)


func _unhandled_input(event: InputEvent) -> void:
	# Left click: select a cell, or unselect it if it is already selected. A click outside the map
	# does nothing.
	if (
		event is InputEventMouseButton
		and event.button_index == MOUSE_BUTTON_LEFT
		and event.is_pressed()
	):
		var position_cell: Vector2i = _get_cell_terrain_map_position()
		if not _hex_grid.has_cell(HexCoords.from_offset(position_cell, offset)):
			return

		if position_cell == _selected_cell:
			_unselect_cell(position_cell)
		else:
			_select_cell(position_cell)

	# Right click with a selected cell: display the path to the clicked cell.
	elif (
		event is InputEventMouseButton
		and event.button_index == MOUSE_BUTTON_RIGHT
		and event.is_pressed()
	):
		if _selected_cell == NO_CELL_SELECTED:
			return
		var position_cell: Vector2i = _get_cell_terrain_map_position()

		if not _hex_grid.has_cell(HexCoords.from_offset(position_cell, offset)):
			return

		_draw_path(_selected_cell, position_cell)

	# Mouse motion with a unit selected: display the path to the cell under the cursor, within the
	# unit's movement budget.
	elif event is InputEventMouseMotion and _selected_cell in units:
		var position_cell: Vector2i = _get_cell_terrain_map_position()
		_draw_path(_selected_cell, position_cell)

	# Mouse motion without a selected unit: highlight the cell under the cursor.
	elif event is InputEventMouseMotion:
		var position_cell: Vector2i = _get_cell_terrain_map_position()
		_hover_cell(position_cell)


# Unselects the cell if it is the selected one, and clears the range and movement display.
func _unselect_cell(cell: Vector2i) -> void:
	if _selected_cell == cell:
		selection_hover_path_map.erase_cell(_selected_cell)
		_selected_cell = NO_CELL_SELECTED
		range_map.clear()
		movement_map.clear()
		_clear_path()


# Selects a cell. If it holds a unit, displays its range and the cells it can move to.
func _select_cell(cell: Vector2i) -> void:
	# Clear the range and movement of the previous selection.
	range_map.clear()
	movement_map.clear()

	# Move the selection to the new cell.
	selection_hover_path_map.erase_cell(_selected_cell)
	selection_hover_path_map.set_cell(cell, selection_source, Vector2i(0, 0), 0)
	_selected_cell = cell

	# If the cell holds a unit, display its range and movement.
	if _selected_cell in units:
		_show_range(_selected_cell, units[_selected_cell].unit_range)
		_show_movement(_selected_cell, units[_selected_cell].unit_move)

	# Clear the displayed path.
	_clear_path()


# Displays the cells at a distance of unit_range or less from cell, except cell itself.
func _show_range(cell: Vector2i, unit_range: int) -> void:
	var axial_cell: Vector2i = HexCoords.from_offset(cell, offset)
	var range_cells: Array[Vector2i] = HexCoords.cells_in_range(axial_cell, unit_range)
	for range_cell in range_cells:
		# Skip the cells missing from the grid.
		if not _hex_grid.has_cell(range_cell):
			continue

		var offset_range_cell: Vector2i = HexCoords.to_offset(range_cell, offset)

		# The unit's own cell is not displayed as in range.
		if offset_range_cell == cell:
			continue
		else:
			range_map.set_cell(offset_range_cell, range_source, Vector2i.ZERO, 0)


# Displays the cells reachable from cell within a movement budget of max_cost, except cell itself.
func _show_movement(cell: Vector2i, max_cost: float) -> void:
	var axial: Vector2i = HexCoords.from_offset(cell, offset)
	var result: HexSearchResult = _hex_grid.dijkstra(axial, _terrain_cost, max_cost)

	for movement_cell in result.came_from.keys():
		# No need to check that the cell exists: dijkstra only reaches cells of the grid.
		var offset_cell: Vector2i = HexCoords.to_offset(movement_cell, offset)

		# The unit's own cell is not displayed as a possible move.
		if offset_cell == cell:
			continue
		else:
			movement_map.set_cell(offset_cell, move_source, Vector2i.ZERO, 0)


# Highlights the cell under the mouse cursor and removes the highlight from the previous one.
func _hover_cell(cell: Vector2i) -> void:
	# Nothing to redraw if the cursor is still on the same cell.
	if cell == _hovered_cell:
		return

	# Remove the highlight from the cell the cursor left, unless it shows the selection or the path.
	if _hovered_cell != _selected_cell and not _hovered_cell in _path_selected:
		selection_hover_path_map.erase_cell(_hovered_cell)

	# The cursor is now on this cell.
	_hovered_cell = cell

	# Only highlight a cell that is neither selected nor on the path.
	if cell != _selected_cell and not cell in _path_selected:
		selection_hover_path_map.set_cell(cell, hover_source, Vector2i.ZERO, 0)


# Displays the path from origin to dest. If a unit is on origin, the path stays within its
# movement budget; otherwise, it is the cheapest path (A*).
func _draw_path(origin: Vector2i, dest: Vector2i) -> void:
	_clear_path()

	var axial_origin: Vector2i = HexCoords.from_offset(origin, offset)
	var axial_dest: Vector2i = HexCoords.from_offset(dest, offset)

	var result: HexSearchResult
	if origin in units:
		# Search limited to the unit's movement budget.
		result = _hex_grid.dijkstra(axial_origin, _terrain_cost, units[origin].unit_move)
	else:
		# Cheapest path between the two cells.
		result = _hex_grid.a_star(axial_origin, axial_dest, _terrain_cost)

	var path: Array[Vector2i] = HexGrid.reconstruct_path(result.came_from, axial_dest)

	for axial_cell in path:
		# Display the path, except the selected cell.
		var offset_cell: Vector2i = HexCoords.to_offset(axial_cell, offset)
		if offset_cell == _selected_cell:
			continue

		_path_selected.push_back(offset_cell)
		selection_hover_path_map.set_cell(offset_cell, path_source, Vector2i.ZERO, 0)
