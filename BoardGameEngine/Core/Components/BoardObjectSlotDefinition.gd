@tool
class_name BoardObjectSlotDefinition extends ObjectDefinition


@export var filter_by_class: bool = false
## Won't do anything if "filter_by_class" is false.
@export var allowed_classes: Array[GDScript]
## How many items can be put in this slot. Set to -1 for infinite capacity.
@export_range(-1.0, 999.0) var max_amount: int = 1

@export_group("Display")
@export var size: Vector2 = Vector2(280, 400):
	set(value):
		size = value
		emit_changed()
@export var is_invisible: bool = false:
	set(value):
		is_invisible = value
		emit_changed()
@export var border_color: Color = Color.WHITE:
	set(value):
		border_color = value
		emit_changed()
@export var border_width: float = 4.0:
	set(value):
		border_width = value
		emit_changed()


func _init() -> void:
	object_class = BoardObjectSlot
