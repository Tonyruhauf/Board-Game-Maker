@tool
@icon("res://BoardGameEngine/Shared Assets/slot-icon.png")
class_name BoardObjectSlot extends BoardObject


@export_tool_button("Save Node Size") var save_node_size_button = _set_def_size_from_self
@export var slot_def: BoardObjectSlotDefinition:
	set(value):
		slot_def = value
		slot_def.changed.connect(update_slot)
		update_slot()

var objects: Array[BoardObject]
var _placed_objects: Array[BoardObject]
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


func _set_def_size_from_self() -> void:
	slot_def.size = size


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
	if is_instance_of(obj, BoardObjectStack): return false
	if get_objects_count() >= slot_def.max_amount and slot_def.max_amount != -1: return false
	if objects.has(obj): return false
	if slot_def.filter_by_class and not slot_def.allowed_classes.has(obj.get_script()):
		return false
	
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
		obj.place_centered_at(_get_center())
		objects.append(obj)
		_on_object_added(obj)
	else:
		var first_object: BoardObject = objects[0]
		
		if first_object is BoardObjectStack:
			var action: GameAction = StackWithObjectAction.new(
				GameService.local_player.ID,
				obj.id,
				first_object.id
			)
			GameService.game.request_action(action)
			return
		
		elif first_object is StackableBoardObject and obj is StackableBoardObject:
			_disconnect_objects_signals()
			
			var stackable_objects: Array[StackableBoardObject]
			stackable_objects.assign(objects)
			stackable_objects.append(obj)
			var stack := StackingManager.create_stack(stackable_objects)
			
			objects = [stack]
			_on_object_added(stack)
			
			await get_tree().process_frame
			stack.place_centered_at(_get_center())
			return
		
		else:
			objects.append(obj)
			_on_object_added(obj)
			_place_objects_randomly()
			return


func _place_objects_randomly() -> void:
	for obj in objects:
		if _placed_objects.has(obj): continue
		
		var obj_margin: Vector2 = obj.size / 2
		var random_pos: Vector2 = Vector2(
			randf_range(global_position.x + obj_margin.x, global_position.x + size.x - obj_margin.x),
			randf_range(global_position.y + obj_margin.y, global_position.y + size.y - obj_margin.y)
		)
		
		obj.place_centered_at(random_pos)
		_placed_objects.append(obj)


func _on_object_added(obj) -> void:
	obj.lock_all()
	obj.gui_input.connect(_on_object_gui_input.bind(obj))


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
	_placed_objects.erase(obj)
	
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
