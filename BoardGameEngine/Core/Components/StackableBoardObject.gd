class_name StackableBoardObject extends BoardObject


var stack_id: int = -1
var stack_candidate: StackableBoardObject


func get_object_setup() -> ObjectSetup:
	var obj_setup: ObjectSetup = super()
	obj_setup.register_setup({
		"stack_id": stack_id
	})
	return obj_setup


func restore_setup(obj_setup: ObjectSetup) -> void:
	super(obj_setup)
	
	stack_id = obj_setup.restore("stack_id", stack_id)


func _input(event: InputEvent) -> void:
	super(event)
	
	if event is InputEventMouseMotion:
		_update_stack_candidate()
	
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			_clear_stack_candidate()


func _update_stack_candidate():
	if not dragging:
		_clear_stack_candidate()
		return
	
	var hovered_object: BoardObject = GameService.get_hovered_object()
	
	if not hovered_object:
		_clear_stack_candidate()
		return
	
	if not hovered_object is StackableBoardObject or not can_stack(hovered_object):
		_clear_stack_candidate()
		return
	
	stack_candidate = hovered_object
	modulate = Color.ORANGE


func _clear_stack_candidate() -> void:
	stack_candidate = null
	modulate = Color.WHITE


func is_in_stack() -> bool:
	return stack_id != -1


func _stack_with(object: StackableBoardObject):
	if object == self or is_in_stack():
		return
	
	if object is BoardObjectStack:
		object.add_object(self)
		return
	
	if object.is_in_stack():
		object.stack.add_object(self)
		return
	
	StackingManager.create_stack([object, self])


func can_stack(other: StackableBoardObject) -> bool:
	if is_in_stack() or other.is_in_stack(): return false
	
	elif other == self: return false
	
	elif other.get_script().get_global_name() != get_script().get_global_name():
		if not is_instance_of(other, BoardObjectStack)\
			and not is_instance_of(self, BoardObjectStack):
				return false
	
	return _can_stack_with(other) and other._can_stack_with(self)


func _can_stack_with(other: StackableBoardObject) -> bool:
	if other is Card and GameService.get_board().hand.has_object(other): return false
	return true
