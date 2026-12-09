# meta-name: Base ObjectDefinition Template
# meta-description: The recommended template when creating new classes extending ObjectDefinition.
# meta-default: true
# meta-space-indent: 4
@tool
class_name _CLASS_ extends ObjectDefinition


func _init() -> void:
	object_class = #the class name that this definition defines (look inside DieDefinition).
