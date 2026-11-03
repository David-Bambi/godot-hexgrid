class_name CameraController
extends Camera2D

## Camera of the examples: moves with the arrow keys or by dragging with the middle mouse button,
## and zooms with the mouse wheel, towards the cursor. If [member map] is set, the camera starts at
## the center of the map and its center cannot leave it.

## Map to frame. Optional.
@export var map: TileMapLayer

## Speed of the keyboard movement, in screen pixels per second.
@export var pan_speed: float = 600.0

## Factor applied to the zoom at each step of the mouse wheel.
@export var zoom_step: float = 1.1

## Smallest zoom (zoomed out).
@export var min_zoom: float = 0.5
## Largest zoom (zoomed in).
@export var max_zoom: float = 3.0

# Area the center of the camera stays in, in global coordinates. Empty without a map.
var _bounds: Rect2 = Rect2()


func _ready() -> void:
	if map == null or map.get_used_cells().is_empty():
		return

	var used: Rect2i = map.get_used_rect()
	var top_left: Vector2 = map.to_global(map.map_to_local(used.position))
	var bottom_right: Vector2 = map.to_global(map.map_to_local(used.end - Vector2i.ONE))
	_bounds = Rect2(top_left, Vector2.ZERO).expand(bottom_right)
	global_position = _bounds.get_center()


func _process(delta: float) -> void:
	var direction: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if direction != Vector2.ZERO:
		# Dividing by the zoom keeps the same speed on screen at any zoom.
		global_position += direction * pan_speed * delta / zoom.x
		_clamp_to_bounds()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_at_mouse(zoom.x * zoom_step)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_at_mouse(zoom.x / zoom_step)

	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		global_position -= event.relative / zoom.x
		_clamp_to_bounds()


# Changes the zoom while keeping the same point of the map under the cursor.
func _zoom_at_mouse(new_zoom: float) -> void:
	new_zoom = clampf(new_zoom, min_zoom, max_zoom)

	# Offset from the center of the screen to the cursor, in screen pixels.
	var from_center: Vector2 = get_viewport().get_mouse_position() - get_viewport_rect().size / 2.0
	var point_under_mouse: Vector2 = global_position + from_center / zoom.x

	zoom = Vector2(new_zoom, new_zoom)
	global_position = point_under_mouse - from_center / new_zoom
	_clamp_to_bounds()


# Keeps the center of the camera inside the map.
func _clamp_to_bounds() -> void:
	if _bounds.has_area():
		global_position = global_position.clamp(_bounds.position, _bounds.end)
