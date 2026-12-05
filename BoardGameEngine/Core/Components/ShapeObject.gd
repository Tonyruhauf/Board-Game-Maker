@tool
class_name ShapeObject extends BoardObject


@export var use_stylebox: bool = false:
	set(value):
		use_stylebox = value
		notify_property_list_changed()
		queue_redraw()
@export var stylebox: StyleBox:
	set(value):
		stylebox = value
		if stylebox:
			stylebox.changed.connect(queue_redraw)
		queue_redraw()
@export var shape: Shape:
	set(value):
		shape = value
		queue_redraw()
@export var color: Color = Color.WHITE:
	set(value):
		color = value
		queue_redraw()
@export var filled: bool = true:
	set(value):
		filled = value
		queue_redraw()
@export var borders_width: float = 4.0:
	set(value):
		borders_width = value
		queue_redraw()
@export_tool_button("Redraw") var redraw_button = queue_redraw

enum Shape {
	RECTANGLE,
	CIRCLE
}


func _validate_property(property: Dictionary) -> void:
	if use_stylebox:
		var stylebox_properties: Array = [
			"use_stylebox",
			"stylebox",
			"redraw_button"
		]
		if not stylebox_properties.has(property.name):
			property.usage = PROPERTY_USAGE_NO_EDITOR
	else:
		if property.name == "stylebox":
			property.usage = PROPERTY_USAGE_NO_EDITOR


func get_object_setup() -> ObjectSetup:
	var obj_setup: ObjectSetup = super()
	obj_setup.register_setup({
		"use_stylebox": use_stylebox,
		"stylebox": stylebox,
		"shape": shape,
		"color": color,
		"filled": filled,
		"borders_width": borders_width
	})
	return obj_setup


func restore_setup(obj_setup: ObjectSetup) -> void:
	super(obj_setup)
	use_stylebox = obj_setup.restore("use_stylebox", use_stylebox)
	stylebox = obj_setup.restore("stylebox", stylebox)
	shape = obj_setup.restore("shape", shape)
	color = obj_setup.restore("color", color)
	filled = obj_setup.restore("filled", filled)
	borders_width = obj_setup.restore("borders_width", borders_width)


func _gui_input(event: InputEvent) -> void:
	super(event)
	
	if not can_interact():
		return


func is_flippable() -> bool:
	return false


func _draw() -> void:
	super()
	
	if use_stylebox:
		if not stylebox: return
		draw_style_box(stylebox, Rect2(Vector2.ZERO, size))
		return
	
	match shape:
		Shape.RECTANGLE:
			draw_rect(Rect2(Vector2.ZERO, size), color, filled, borders_width)
		Shape.CIRCLE:
			draw_circle(size / 2.0, minf(size.x, size.y) / 2, color, filled, borders_width)
