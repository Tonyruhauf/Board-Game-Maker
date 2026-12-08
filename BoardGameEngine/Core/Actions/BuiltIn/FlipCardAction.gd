class_name FlipCardAction extends FlipObjectAction


@export var new_side: CardDefinition.Side

var card_id: int:
	get():
		return object_id
	set(value):
		object_id = value


func _init(_player_id: String, _card_id: int, _new_side: CardDefinition.Side) -> void:
	super(_player_id, _card_id)
	new_side = _new_side
