class_name FlipStackAction extends FlipObjectAction


var stack_id: int:
	get():
		return object_id
	set(value):
		object_id = value


func _init(_player_id: String, _object_id: int) -> void:
	super(_player_id, _object_id)
