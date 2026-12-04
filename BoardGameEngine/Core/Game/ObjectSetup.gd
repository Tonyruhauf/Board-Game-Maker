class_name ObjectSetup extends Resource


@export var object_class: GDScript
@export var object_id: int
@export var properties: Dictionary

@export var restore_from_id: Array[StringName]
@export var restore_from_path: Array[StringName]


func register_setup(dict: Dictionary) -> void:
	for key in dict:
		properties[key] = _parse_property(StringName(key), dict[key])


func restore(property_name: StringName) -> Variant:
	assert(
		properties.has(property_name),
		'Property "%s" could not be found, is this setup outdated?' % property_name
	)

	return _restore_property(property_name, properties[property_name])


func _restore_property(property_path: StringName, value: Variant) -> Variant:
	if value is Array:
		var restored_array: Array = []
		
		for i in value.size():
			var element_path := StringName("%s/%d" % [property_path, i])
			restored_array.append(_restore_property(element_path, value[i]))
		
		return restored_array
	
	elif value is Dictionary:
		var restored_dict: Dictionary = {}
		
		for key in value:
			var element_path := StringName("%s/%s" % [property_path, key])
			restored_dict[key] = _restore_property(element_path, value[key])
		
		return restored_dict
	
	elif restore_from_id.has(property_path):
		return GameService.get_object(value)
	
	elif restore_from_path.has(property_path):
		return load(value)
	
	return value


func _parse_property(property_path: StringName, value: Variant) -> Variant:
	if value is Array:
		var parsed_array: Array = []
		
		for i in value.size():
			var element_path := StringName("%s/%d" % [property_path, i])
			parsed_array.append(_parse_property(element_path, value[i]))
		
		return parsed_array
	
	elif value is Dictionary:
		var parsed_dict: Dictionary = {}
		
		for key in value:
			var element_path := StringName("%s/%s" % [property_path, key])
			parsed_dict[key] = _parse_property(element_path, value[key])
		
		return parsed_dict
	
	elif value is Object and value.get("id") != null:
		restore_from_id.append(property_path)
		return value.id
	
	elif value is Resource:
		if _is_safe_resource(value):
			restore_from_path.append(property_path)
			return value.resource_path
	
	return value


func _is_safe_resource(value: Object) -> bool:
	return value == null or (value is Resource and value.resource_path != "" and not "::" in value.resource_path)
