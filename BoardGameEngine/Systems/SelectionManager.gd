class_name SelectionManager extends Node


var _selected: Array[BoardObject] = []

signal selection_changed


func is_selected(obj: BoardObject) -> bool:
	return obj in _selected


func get_selected_objects() -> Array[BoardObject]:
	return _selected.duplicate()


func select_only(obj: BoardObject) -> void:
	set_selection([obj])


func add_to_selection(objs: Array) -> void:
	var combined: Array = _selected.duplicate()
	combined.append_array(objs)
	set_selection(combined)


func toggle(obj: BoardObject) -> void:
	var next := _selected.duplicate()
	if obj in next: next.erase(obj)
	else: next.append(obj)
	set_selection(next)


func clear() -> void:
	set_selection([])


func set_selection(objs: Array) -> void:
	var next: Array[BoardObject] = []
	for o in objs:
		if is_instance_valid(o) and not o.is_selection_locked() and o not in next:
			next.append(o)
	
	for o in _selected:
		if is_instance_valid(o) and o not in next:
			o.update_selected_state(false)
	
	_selected = next
	for o in _selected:
		o.update_selected_state(true)
	
	selection_changed.emit()


func remove(obj: BoardObject) -> void:
	if obj in _selected:
		_selected.erase(obj)
		selection_changed.emit()
