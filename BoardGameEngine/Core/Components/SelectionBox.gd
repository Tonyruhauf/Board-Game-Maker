class_name SelectionBox extends Control

var _start: Vector2
var _active := false
var _additive := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_start = get_global_mouse_position()
			_active = true
			_additive = event.shift_pressed
			if not _additive:
				GameService.selection.clear()
		elif _active:
			_active = false
			_apply_box()
			queue_redraw()
	elif event is InputEventMouseMotion and _active:
		queue_redraw()


func _rect() -> Rect2:
	return Rect2(_start, get_global_mouse_position() - _start).abs()


func _apply_box() -> void:
	var box := _rect()
	var hits: Array = GameService.selection.get_selected_objects() if _additive else []
	
	for obj in GameService.get_registered_objects():
		if not is_instance_valid(obj): continue
		if not obj is BoardObject: continue
		if not obj.can_select(): continue
		if box.has_point(obj._get_center()) and obj not in hits and obj.can_interact():
			hits.append(obj)
	
	if Input.is_key_pressed(KEY_SHIFT):
		GameService.selection.add_to_selection(hits)
	else:
		GameService.selection.set_selection(hits)


func _draw() -> void:
	if _active:
		var r := _rect()
		r.position -= global_position
		draw_rect(r, Color(0.3, 0.6, 1, 0.15))
		draw_rect(r, Color(0.3, 0.6, 1, 0.8), false, 1.0)
