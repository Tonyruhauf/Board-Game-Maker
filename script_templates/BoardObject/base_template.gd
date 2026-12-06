# meta-name: Base BoardObject Template
# meta-description: The recommended template when creating new classes extending BoardObject.
# meta-default: true
# meta-space-indent: 4
class_name _CLASS_ extends BoardObject


#@export var custom_object_def: _CLASS_Definition


func initialize_from_definition(definition) -> void:
	super(definition)
	#custom_object_def = definition


func _ready() -> void:
	super()


func get_object_setup() -> ObjectSetup:
	var obj_setup: ObjectSetup = super()
	obj_setup.register_setup({
		#"my_variable": my_variable,
		#"my_other_variable": my_other_variable
	})
	return obj_setup


func restore_setup(obj_setup: ObjectSetup) -> void:
	super(obj_setup)
	#my_variable = obj_setup.restore("my_variable")
	#variable_with_default = obj_setup.restore("variable_with_default", variable_with_default)


func _process(_delta: float) -> void:
	super(_delta)


func _gui_input(event: InputEvent) -> void:
	super(event)
	
	if not can_interact():
		return


func _input(event: InputEvent) -> void:
	super(event)
	
	if not can_interact():
		return


#func _get_visual_rotation() -> float:
	#return rotation
#
#
#func _set_visual_rotation(value: float) -> void:
	#rotation = value


#func can_interact() -> bool:
	#return super() and #conditions


func is_flippable() -> bool:
	return false


func request_flip() -> void:
	pass


func _flip() -> void:
	pass
