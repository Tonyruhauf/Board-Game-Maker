@tool
class_name Spawner extends BoardObject


func _ready() -> void:
	super()
	
	if can_spawn():
		_spawn()


func _spawn() -> void:
	pass


func _draw_editor_display() -> void:
	pass


func can_spawn() -> bool:
	if Engine.is_editor_hint(): return false
	if not GameService: return false
	if GameService.is_in_setup_mode: return false
	return true


func can_interact() -> bool:
	return GameService.is_in_setup_mode


func is_flippable() -> bool:
	return false


func _draw() -> void:
	super()
	
	if not can_spawn():
		_draw_editor_display()
