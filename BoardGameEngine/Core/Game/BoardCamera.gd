class_name BoardCamera
extends Camera2D

@export var board: Board
@export_group("Panning")
@export var keyboard_speed := 900.0
@export var smoothing := 14.0
@export_group("Zoom")
@export var min_zoom := 0.4
@export var max_zoom := 2.5
@export var zoom_step := 1.12
@export var zoom_smoothing := 12.0
@export_group("Rotation")
## Radians of rotation per pixel of horizontal right-drag.
@export var rotate_sensitivity := 0.006
## Angle used by the rotate_left / rotate_right actions.
@export_range(0.0, 180.0, 1.0, "radians_as_degrees") var rotate_snap_step := PI / 2.0
@export var rotation_smoothing := 12.0

var target_position: Vector2
var target_zoom := 1.0
var target_rotation := 0.0
var _dragging := false
var _rotating := false


func _ready() -> void:
	ignore_rotation = false # Camera2D ignores its rotation by default
	position_smoothing_enabled = false
	global_position = board.bounds.size / 2
	target_position = global_position
	target_zoom = zoom.x
	target_rotation = rotation
	_clamp_target()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_MIDDLE:
				_dragging = event.pressed
			MOUSE_BUTTON_RIGHT:
				_rotating = event.pressed
			MOUSE_BUTTON_WHEEL_UP:
				if event.pressed: _zoom_at_cursor(zoom_step)
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed: _zoom_at_cursor(1.0 / zoom_step)
	elif event is InputEventMouseMotion:
		if _dragging:
			target_position -= _screen_to_world_delta(event.relative)
		elif _rotating:
			# Dragging right spins the table clockwise, so the camera turns the other way
			target_rotation -= event.relative.x * rotate_sensitivity
	elif event is InputEventScreenDrag and event.index == 0:
		target_position -= _screen_to_world_delta(event.relative)
	elif event is InputEventPanGesture:
		target_position += _screen_to_world_delta(event.delta * 20.0)
	elif event is InputEventMagnifyGesture:
		_zoom_at_cursor(event.factor)
	elif event is InputEventKey:
		if event.pressed:
			if event.keycode == KEY_A:
				_snap_rotation(-1)
			elif event.keycode == KEY_E:
				_snap_rotation(1)


func _process(delta: float) -> void:
	var dir := Input.get_vector("pan_left", "pan_right", "pan_up", "pan_down")
	if dir != Vector2.ZERO:
		target_position += _screen_to_world_delta(dir * keyboard_speed * delta)

	# Clamping every frame also covers window resizes, zoom and rotation changes
	_clamp_target()

	var t := 1.0 - exp(-smoothing * delta)
	var tz := 1.0 - exp(-zoom_smoothing * delta)
	var tr := 1.0 - exp(-rotation_smoothing * delta)
	global_position = global_position.lerp(target_position, t)
	var z := lerpf(zoom.x, target_zoom, tz)
	zoom = Vector2(z, z)
	rotation = lerp_angle(rotation, target_rotation, tr)

	if global_position.distance_squared_to(target_position) < 0.01:
		global_position = target_position
	if absf(angle_difference(rotation, target_rotation)) < 0.0005:
		rotation = target_rotation


## Converts a screen-space offset (pixels) into a world-space offset,
## accounting for the current zoom and camera rotation.
func _screen_to_world_delta(screen_delta: Vector2, zoom_value: float = -1.0) -> Vector2:
	if zoom_value <= 0.0:
		zoom_value = target_zoom
	return (screen_delta / zoom_value).rotated(target_rotation)


func _zoom_at_cursor(factor: float) -> void:
	var new_zoom := clampf(target_zoom * factor, min_zoom, max_zoom)
	if is_equal_approx(new_zoom, target_zoom):
		return
	var vp := get_viewport()
	var mouse_offset := vp.get_mouse_position() - vp.get_visible_rect().size * 0.5
	var world_under_cursor := target_position + _screen_to_world_delta(mouse_offset)
	target_zoom = new_zoom
	target_position = world_under_cursor - _screen_to_world_delta(mouse_offset)


func _snap_rotation(direction: int) -> void:
	# Snap to the nearest step first so repeated presses stay aligned
	var snapped_angle := snappedf(target_rotation, rotate_snap_step)
	target_rotation = wrapf(snapped_angle + direction * rotate_snap_step, -PI, PI)


func _clamp_target() -> void:
	if board == null:
		return
	target_rotation = wrapf(target_rotation, -PI, PI)

	var rect := board.bounds
	# Half-size of the view in world units, then the bounding box of that view once rotated
	var half_view := get_viewport_rect().size / target_zoom * 0.5
	var c := absf(cos(target_rotation))
	var s := absf(sin(target_rotation))
	var half_aabb := Vector2(
		c * half_view.x + s * half_view.y,
		s * half_view.x + c * half_view.y
	)

	var min_p := rect.position + half_aabb
	var max_p := rect.end - half_aabb
	var center := rect.get_center()
	target_position.x = center.x if min_p.x > max_p.x else clampf(target_position.x, min_p.x, max_p.x)
	target_position.y = center.y if min_p.y > max_p.y else clampf(target_position.y, min_p.y, max_p.y)


func focus_on(world_pos: Vector2, new_zoom: float = -1.0) -> void:
	if new_zoom > 0.0:
		target_zoom = clampf(new_zoom, min_zoom, max_zoom)
	target_position = world_pos
