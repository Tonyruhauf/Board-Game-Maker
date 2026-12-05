class_name ObjectSetup extends Resource

const MAX_DEPTH := 32

@export var object_class: GDScript
@export var object_id: int
@export var parent_id: int
@export var properties: Dictionary  # StringName -> encoded value


func register_setup(dict: Dictionary) -> void:
	for key in dict:
		properties[StringName(key)] = _encode(dict[key], key)


func has_property(property_name: StringName) -> bool:
	return properties.has(property_name)


## Returns `default` (with an error) if the property is missing, so a stale
## setup degrades gracefully in release builds instead of crashing.
func restore(property_name: StringName, default: Variant = null) -> Variant:
	if not properties.has(property_name):
		push_error('ObjectSetup(%d): property "%s" not found, is this setup outdated?'
				% [object_id, property_name])
		return default
	return _decode(properties[property_name], property_name)


func _encode(value: Variant, context: Variant, depth: int = 0) -> Variant:
	if depth > MAX_DEPTH:
		push_error('ObjectSetup: "%s" is nested too deeply (cyclic?)' % context)
		return null

	match typeof(value):
		TYPE_ARRAY:
			var out: Array = []
			out.resize(value.size())
			for i in value.size():
				out[i] = _encode(value[i], context, depth + 1)
			return out

		TYPE_DICTIONARY:
			var out: Dictionary = {}
			for k in value:
				out[k] = _encode(value[k], context, depth + 1)
			return out

		TYPE_OBJECT:
			if value == null:
				return null
			if not is_instance_valid(value):
				push_warning('ObjectSetup: "%s" holds a freed object' % context)
				return null
			if "id" in value:
				return ObjectRef.new(value.id)
			if value is Resource:
				var path: String = value.resource_path
				if path.is_empty() or "::" in path:
					push_warning('ObjectSetup: "%s" is an unsaved/embedded resource, stored by value' % context)
					return value
				var uid := ResourceLoader.get_resource_uid(path)
				if uid != ResourceUID.INVALID_ID:
					path = ResourceUID.id_to_text(uid)
				return ResourceRef.new(path)
	return value


func _decode(value: Variant, context: Variant, depth: int = 0) -> Variant:
	if depth > MAX_DEPTH:
		return null

	match typeof(value):
		TYPE_ARRAY:
			var out: Array = []
			out.resize(value.size())
			for i in value.size():
				out[i] = _decode(value[i], context, depth + 1)
			return out

		TYPE_DICTIONARY:
			var out: Dictionary = {}
			for k in value:
				out[k] = _decode(value[k], context, depth + 1)
			return out

		TYPE_OBJECT:
			if value is ObjectRef:
				var obj: Variant = GameService.get_object(value.id)
				if obj == null:
					push_warning('ObjectSetup: object %d (property "%s") not found' % [value.id, context])
				return obj
			if value is ResourceRef:
				var res := load(value.path)
				if res == null:
					push_error('ObjectSetup: failed to load "%s" (property "%s")' % [value.path, context])
				return res
	return value
