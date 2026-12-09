## Defines a specific object, so it can be created at runtime. It holds roperties that define the object's initial identity and configuration.
##[br] It should NOT contain instance-specific data such as position, rotation, etc...
@tool
class_name ObjectDefinition extends Resource


@export var object_class: GDScript


func _init() -> void:
	object_class = BoardObject
