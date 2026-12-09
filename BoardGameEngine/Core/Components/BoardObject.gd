class_name BoardObject extends TextureRect


@onready var game: BoardGame = GameService.get_board_game() if not Engine.is_editor_hint() else null

@export var object_def: ObjectDefinition

@export var is_front_up: bool = true
@export var front_texture: Texture2D
@export var back_texture: Texture2D

var renderer_3D: Object3DRenderer = Object3DRenderer.new() if not Engine.is_editor_hint() else null
var _selection_border: SelectionBorder

var id: int

var _position_locked: bool = false
var _rotation_locked: bool = false
var _selection_locked: bool = false
var _interaction_locked: bool = false
var _can_be_hovered: bool = true
var selected: bool = false
var hovered: bool = false
var dragging: bool = false
var drag_offset: Vector2 = Vector2.ZERO
var is_pressed: bool = false
var _group_offset: Vector2
var following: bool = false
var followers: Array[BoardObject]
var _saved_mouse_filter: Control.MouseFilter = Control.MOUSE_FILTER_PASS
var original_pos: Vector2
var rotating: bool = false
var _rotate_start_mouse_angle: float = 0.0
var _rotate_start_rotation: float = 0.0
var _rotation_tween: Tween
var _rotation_target: float = 0.0
var is_flipping: bool = false
var _flip_tween: Tween
var _flip_base_scale: Vector2

const ROTATE_STEP: float = PI / 2.0
const FLIP_DURATION: float = 0.34
const FLIP_LIFT: float = 0.12      # extra size at the midpoint (% bigger)

signal released(object: BoardObject)


func _init() -> void:
	pass


func initialize_from_definition(definition) -> void:
	object_def = definition


func _ready() -> void:
	if Engine.is_editor_hint(): return
	
	if id == 0:
		id = GameService.create_id(self)
	else:
		GameService.register_object(self)
	
	released.connect(GameService.get_board_game()._on_object_released)
	resized.connect(_on_resized)
	
	pivot_offset = size / 2.0  # Rotate around the center
	original_pos = global_position
	
	_selection_border = SelectionBorder.new()
	add_child(_selection_border)
	
	renderer_3D.shadow_color.a = 0.3
	add_child(renderer_3D)


## Used to save this object as data to restore it later.
## [br]It supports objects and resources very well, but using IDs is faster to save.
func get_object_setup() -> ObjectSetup:
	var obj_setup: ObjectSetup = ObjectSetup.new()
	obj_setup.object_class = get_script()
	obj_setup.object_id = id
	obj_setup.parent_id = get_parent().id if get_parent() is BoardObject else -1
	obj_setup.register_setup({
		"position": position,
		"rotation": rotation,
		"scale": scale,
		"size": size,
		"texture": texture,
		"position_locked": _position_locked,
		"_rotation_locked": _rotation_locked,
		"_selection_locked": _selection_locked,
		"_interaction_locked": _interaction_locked,
		"_can_be_hovered": _can_be_hovered
	})
	return obj_setup


## Used to restore this object from the saved data.
func restore_setup(obj_setup: ObjectSetup) -> void:
	position = obj_setup.restore("position", position)
	original_pos = obj_setup.restore("position", position)
	rotation = obj_setup.restore("rotation", rotation)
	scale = obj_setup.restore("scale", scale)
	size = obj_setup.restore("size", size)
	texture = obj_setup.restore("texture", texture)
	_position_locked = obj_setup.restore("_position_locked", _position_locked)
	_rotation_locked = obj_setup.restore("_rotation_locked", _rotation_locked)
	_selection_locked = obj_setup.restore("_selection_locked", _selection_locked)
	_interaction_locked = obj_setup.restore("_interaction_locked", _interaction_locked)
	_can_be_hovered = obj_setup.restore("_can_be_hovered", _can_be_hovered)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint(): return
	if dragging:
		global_position = get_global_mouse_position() + drag_offset
		for other in followers:
			other.global_position = global_position + other._group_offset
	elif rotating:
		_update_rotation_from_mouse()


func _gui_input(event: InputEvent) -> void:
	if not can_select():
		return
	
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.is_pressed() and not is_pressed:
			accept_event()
			select_object(!event.shift_pressed)
		is_pressed = event.is_pressed()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if dragging or rotating:
			set_hovered(false)
		else:
			set_hovered(_is_mouse_over())
		
		if is_pressed:
			if event.is_command_or_control_pressed():
				request_rotate()
			else:
				request_drag()
	
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			if dragging:
				_on_drag_ended()
			elif rotating:
				_on_rotate_ended()
	
	if not _rotation_locked:
		if event is InputEventKey and event.pressed and not event.echo and selected and not rotating:
			match event.keycode:
				KEY_E:
					request_rotate_by_step(ROTATE_STEP)    # clockwise
				KEY_A:
					request_rotate_by_step(-ROTATE_STEP)   # counter-clockwise
	
	if can_interact():
		if event.is_action_pressed("flip_object") and hovered:
			if not is_flippable(): return
			request_flip()


func _on_resized() -> void:
	pivot_offset = size / 2.0


func _get_visual_rotation() -> float:
	return rotation


func _set_visual_rotation(value: float) -> void:
	rotation = value


func set_hovered(value: bool) -> void:
	if not _can_be_hovered:
		return
	
	if hovered == value:
		return
	
	hovered = value
	
	if hovered:
		GameService.add_object_to_hover_list(self)
	else:
		GameService.remove_object_from_hover_list(self)


func update_selected_state(value: bool) -> void:
	if selected == value: return
	selected = value
	
	if not selected:
		is_pressed = false
	
	queue_redraw()


func select_object(clear_previous_selection: bool) -> void:
	if selected: return
	
	if clear_previous_selection:
		GameService.selection.select_only(self)
	else:
		GameService.selection.toggle(self)


func _set_mouse_ignore(value: bool) -> void:
	if value:
		_saved_mouse_filter = mouse_filter
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		mouse_filter = _saved_mouse_filter


func set_dragging(value: bool) -> void:
	if dragging == value:
		return
	dragging = value
	_set_mouse_ignore(dragging)
	GameService.set_held_object(self if dragging else null)
	queue_redraw()


func set_following(value: bool) -> void:
	if following == value:
		return
	following = value
	_set_mouse_ignore(following)
	queue_redraw()


func request_drag() -> void:
	if _position_locked: return
	if dragging: return
	
	for object in GameService.selection.get_selected_objects():
		var action: GameAction = MoveObjectAction.new(
			GameService.local_player.ID,
			object.id,
			true
		)
		
		if not game.validate_action(action):
			return
	
	_start_drag()


func _start_drag() -> void:
	original_pos = global_position
	drag_offset = global_position - get_global_mouse_position()
	get_parent().move_child(self, -1)
	set_dragging(true)
	set_hovered(false)
	
	for other in GameService.selection.get_selected_objects():
		if other == self: continue
		other.original_pos = other.global_position
		other._group_offset = other.global_position - global_position
		other.get_parent().move_child(other, -1)
		other.set_following(true)
		followers.append(other)


func _on_drag_ended() -> void:
	_release_followers()
	set_dragging(false)
	
	released.emit(self)
	
	for f in followers:
		f.released.emit(f)
	followers.clear()


func cancel_drag() -> void:
	if not dragging:
		return
	
	_release_followers()
	set_dragging(false)
	return_to_origin()
	
	for f in followers:
		f.return_to_origin()
	followers.clear()


func _release_followers() -> Array:
	for f in followers:
		f.set_following(false)
	return followers


func request_flip() -> void:
	var action: GameAction = FlipObjectAction.new(
		GameService.local_player.ID,
		id,
	)
	game.request_action(action)


func is_flippable() -> bool:
	return front_texture != null and back_texture != null


func _flip(animated: bool = true) -> void:
	is_front_up = !is_front_up
	
	if Engine.is_editor_hint() or not is_inside_tree():
		_apply_face()
		return
	
	if animated:
		_play_flip_animation()
	else:
		_apply_face()


func _apply_face() -> void:
	texture = front_texture if is_front_up else back_texture


func _play_flip_animation() -> void:
	if _flip_tween:
		_flip_tween.kill()
	if not is_flipping:
		_flip_base_scale = scale
	is_flipping = true
	renderer_3D.begin_flip()
	_set_flip_angle(0.0)
	queue_redraw()
	
	var half: float = FLIP_DURATION * 0.5
	_flip_tween = create_tween()
	_flip_tween.tween_method(_set_flip_angle, 0.0, PI / 2.0, half)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_flip_tween.tween_callback(_apply_face)
	_flip_tween.tween_method(_set_flip_angle, PI / 2.0, PI, half)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_flip_tween.tween_callback(_end_flip)


func _set_flip_angle(value: float) -> void:
	renderer_3D.set_flip_angle(value)
	var lift: float = 1.0 + FLIP_LIFT * absf(sin(value))
	scale = _flip_base_scale * (lift / renderer_3D.get_flip_shrink(value))


func _end_flip() -> void:
	scale = _flip_base_scale
	is_flipping = false
	renderer_3D.end_flip()
	queue_redraw()


func place_centered_at(global_center: Vector2) -> void:
	var delta_global := global_center - _get_center()
	var parent := get_parent() as CanvasItem
	var delta_local := delta_global
	if parent:
		delta_local = parent.get_global_transform().affine_inverse().basis_xform(delta_global)
	position += delta_local


func _get_center() -> Vector2:
	# Global position of the pivot (works with any current rotation)
	return get_global_transform() * pivot_offset


func _contains_local_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(point)


func _is_mouse_over() -> bool:
	var local_mouse: Vector2 = get_global_transform().affine_inverse() * get_global_mouse_position()
	return _contains_local_point(local_mouse)


func center_on_mouse() -> void:
	global_position = get_global_mouse_position() - size / 2


func request_rotate() -> void:
	if _rotation_locked: return
	
	var action: GameAction = RotateObjectAction.new(
		GameService.local_player.ID,
		id,
		true,
		_get_visual_rotation()
	)
	
	if game.validate_action(action):
		_start_rotate()


func _start_rotate() -> void:
	if dragging or rotating: return
	
	if _rotation_tween:
		_rotation_tween.kill()
	
	rotating = true
	_rotate_start_rotation = _get_visual_rotation()
	_rotate_start_mouse_angle = (get_global_mouse_position() - _get_center()).angle()
	get_parent().move_child(self, -1)
	set_hovered(false)
	queue_redraw()


func _update_rotation_from_mouse() -> void:
	var current_angle: float = (get_global_mouse_position() - _get_center()).angle()
	_set_visual_rotation(_rotate_start_rotation + (current_angle - _rotate_start_mouse_angle))


func _on_rotate_ended() -> void:
	rotating = false
	queue_redraw()
	# TODO: if rotation should sync in multiplayer, send a RotateObjectAction here


func request_rotate_by_step(step: float) -> void:
	var action: GameAction = RotateObjectAction.new(
		GameService.local_player.ID,
		id,
		true,
		_get_visual_rotation()
	)
	
	if game.validate_action(action):
		rotate_by_step(step)


func rotate_by_step(step: float) -> void:
	var base: float = _rotation_target if (_rotation_tween and _rotation_tween.is_running()) \
		else _get_visual_rotation()
	_rotation_target = snappedf(base + step, ROTATE_STEP)
	
	if _rotation_tween:
		_rotation_tween.kill()
	
	_rotation_tween = create_tween()
	_rotation_tween.tween_method(_set_visual_rotation, _get_visual_rotation(), _rotation_target, 0.1)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func return_to_origin():
	global_position = original_pos


func set_position_locked(value: bool) -> void:
	_position_locked = value


func set_rotation_locked(value: bool) -> void:
	_rotation_locked = value


func set_selection_locked(value: bool) -> void:
	_selection_locked = value
	if value:
		update_selected_state(false)
		GameService.selection.remove(self)


func set_interaction_locked(value: bool) -> void:
	_interaction_locked = value


func set_hoverable(value: bool) -> void:
	_can_be_hovered = value
	if not value:
		set_hovered(false)


func is_position_locked() -> bool:
	return _position_locked


func is_rotation_locked() -> bool:
	return _rotation_locked


func can_select() -> bool:
	return not _selection_locked


func can_interact() -> bool:
	return not _interaction_locked


func is_hoverable() -> bool:
	return _can_be_hovered


func lock_all() -> void:
	set_position_locked(true)
	set_rotation_locked(true)
	set_selection_locked(true)
	set_interaction_locked(true)
	set_hoverable(false)


func unlock_all() -> void:
	set_position_locked(false)
	set_rotation_locked(false)
	set_selection_locked(false)
	set_interaction_locked(false)
	set_hoverable(true)


func copy() -> BoardObject:
	var _copy: BoardObject = self.duplicate()
	
	# The copy builds its own renderer and selection border, so drop the duplicates.
	for child in _copy.get_children():
		if child is Object3DRenderer or child is SelectionBorder:
			_copy.remove_child(child)
			child.free()
	
	for property in get_property_list():
		if property.type == TYPE_OBJECT:
			continue
		
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			_copy.set(property.name, get(property.name))
	
	_copy.id = GameService.create_id(_copy)
	return _copy


func _update_border() -> void:
	if _selection_border:
		_selection_border.visible = (selected and not (dragging or following or is_flipping))
		_selection_border.queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		cancel_drag()


func _draw() -> void:
	if Engine.is_editor_hint(): return
	
	_update_border()


func _exit_tree() -> void:
	if Engine.is_editor_hint(): return
	cancel_drag()
	set_hovered(false)
	GameService.selection.remove(self)
	
	if _flip_tween:
		_flip_tween.kill()
