class_name FlipObjectAction extends GameAction


@export var object_id: int


func _init(_player_id: String, _object_id: int) -> void:
	player_id = _player_id
	object_id = _object_id
