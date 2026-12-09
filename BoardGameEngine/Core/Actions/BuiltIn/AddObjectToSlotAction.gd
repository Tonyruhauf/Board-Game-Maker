class_name AddObjectToSlotAction extends GameAction


@export var object_id: int
@export var slot_id: int


func _init(_player_id: String, _object_id: int, _slot_id: int) -> void:
	player_id = _player_id
	object_id = _object_id
	slot_id = _slot_id
