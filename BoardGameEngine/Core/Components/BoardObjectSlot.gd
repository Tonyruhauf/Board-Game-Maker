@tool
@icon("res://BoardGameEngine/Shared Assets/slot-icon.png")
class_name BoardObjectSlot extends BoardObject


@export var slot_def: BoardObjectSlotDefinition:
	set(value):
		slot_def = value
		slot_def.changed.connect(update_slot)
		update_slot()

var objects: Array[BoardObject]
var _pressed_object: BoardObject = null


func initialize_from_definition(definition) -> void:
	super(definition)
	slot_def = definition


func _ready() -> void:
	super()
	if Engine.is_editor_hint(): return


func update_slot() -> void:
	size = slot_def.size
	queue_redraw()


func get_object_setup() -> ObjectSetup:
	var obj_setup: ObjectSetup = super()
	obj_setup.register_setup({
		"slot_definition": slot_def,
	})
	return obj_setup


func restore_setup(obj_setup: ObjectSetup) -> void:
	super(obj_setup)
	slot_def = obj_setup.restore("slot_definition", slot_def)


func try_adding_object(obj: BoardObject) -> bool:
	if not obj: return false
	if get_objects_count() >= slot_def.max_amount: return false
	if objects.has(obj): return false
	if is_instance_of(obj, BoardObjectStack): return false
	
	if not objects.is_empty():
		var first_obj: BoardObject = objects[0]
		if not is_instance_of(first_obj, StackableBoardObject):
			return false
		elif is_instance_of(obj, StackableBoardObject):
			if not obj.can_stack(first_obj): return false
	
	request_adding_object(obj)
	return true


func request_adding_object(obj: BoardObject) -> void:
	var action: GameAction = AddObjectToSlotAction.new(
		GameService.local_player.ID,
		obj.id,
		id
	)
	game.request_action(action)


func _add_object(obj: BoardObject) -> void:
	if not obj: return
	
	if objects.is_empty():
		GameService.selection.remove(obj)
		obj.lock_all()
		obj.place_centered_at(_get_center())
		obj.gui_input.connect(_on_object_gui_input.bind(obj))
		
	elif objects[0] is BoardObjectStack:
		var action: GameAction = StackWithObjectAction.new(
			GameService.local_player.ID,
			obj.id,
			objects[0].id
		)
		GameService.game.request_action(action)
		return
	
	objects.append(obj)
	
	if objects.size() >= 2:
		_disconnect_objects_signals()
		
		var stackable_objects: Array[StackableBoardObject]
		stackable_objects.assign(objects)
		var stack := StackingManager.create_stack(stackable_objects)
		stack.lock_all()
		stack.gui_input.connect(_on_object_gui_input.bind(stack))
		
		objects = [stack]
		
		await get_tree().process_frame
		stack.place_centered_at(_get_center())


func _disconnect_objects_signals() -> void:
	for obj in objects:
		if obj.gui_input.is_connected(_on_object_gui_input):
			obj.gui_input.disconnect(_on_object_gui_input)


func _on_object_gui_input(event: InputEvent, obj: BoardObject) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_pressed_object = obj if event.pressed else null


func _input(event: InputEvent) -> void:
	super(event)
	
	if event is InputEventMouseMotion:
		if _pressed_object:
			request_pickup_object(_pressed_object)


func request_pickup_object(obj: BoardObject) -> void:
	if not can_interact(): return
	
	var action = TakeFromSlotAction.new(
		GameService.local_player.ID,
		obj.id,
		id,
	)
	game.request_action(action)


func _pickup_object(obj: BoardObject) -> void:
	if _pressed_object == obj:
		_pressed_object = null
	
	if obj is BoardObjectStack:
		var remainder_obj: BoardObject
		if obj.objects.size() <= 2:
			remainder_obj = obj.objects.front()
		
		obj._pickup_objects(1)
		if obj._dissolving:
			objects.erase(obj)
			_add_object(remainder_obj)
		
		return
	
	_release_object(obj)
	GameService.selection.select_only(obj)
	obj._start_drag()


func _release_object(obj: BoardObject) -> void:
	if _pressed_object == obj:
		_pressed_object = null
	
	objects.erase(obj)
	obj.unlock_all()
	obj.gui_input.disconnect(_on_object_gui_input)


func get_objects_count() -> int:
	if objects.is_empty():
		return 0
	else:
		if is_instance_of(objects[0], BoardObjectStack):
			return objects[0].objects.size()
		else:
			return objects.size()


func can_select() -> bool:
	return false


func is_flippable() -> bool:
	return false


func _draw() -> void:
	super()
	
	if slot_def and not slot_def.is_invisible:
		draw_rect(Rect2(Vector2.ZERO, slot_def.size), slot_def.border_color, false, slot_def.border_width)
