class_name BoardObjectData extends Resource


@export_storage var object_class: GDScript
@export var saved_properties: Dictionary[String, Variant]


func save_value(key: String, value: Variant) -> void:
	if value is Resource:
		value = value.duplicate()
	if value is Node:
		return
	saved_properties[key] = value


func get_value(key: String, default: Variant = null) -> Variant:
	return saved_properties.get(key, default)
