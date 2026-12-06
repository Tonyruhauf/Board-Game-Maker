@tool
extends Control

@onready var front: Panel = $HBoxContainer/Front
@onready var back: Panel = $HBoxContainer/Back

var regex = RegEx.create_from_string(r"\s*\(\d+\)$")

const DEFAULT_BUILDER_PATH: String = CardDefinition.CARD_BUILDER_DEFAULT_PATH
const DEFAULT_FRONT_STYLEBOX_PATH: String = "res://BoardGameEngine/Resources/card_front_default_stylebox.tres"
const DEFAULT_BACK_STYLEBOX_PATH: String = "res://BoardGameEngine/Resources/card_back_default_stylebox.tres"


func _ready() -> void:
	var scene_root: Node = get_tree().edited_scene_root
	if scene_root == null: return
	
	if scene_root.scene_file_path == DEFAULT_BUILDER_PATH:
		return
	
	if front.get_theme_stylebox("panel").resource_path == "":
		front.add_theme_stylebox_override("panel", load(DEFAULT_FRONT_STYLEBOX_PATH).duplicate())
	
	if back.get_theme_stylebox("panel").resource_path == "":
		back.add_theme_stylebox_override("panel", load(DEFAULT_BACK_STYLEBOX_PATH).duplicate())


func apply(data: CardDefinition) -> void:
	for field in find_children("Field_*", "", true, false):
		var property_name: String = field.name.trim_prefix("Field_")
		property_name = regex.sub(property_name, "")
		
		if not property_name in data:
			push_warning("CardData has no property '%s'" % property_name)
			continue
		var value = data.get(property_name)
		
		if field.get_script() != null:
			field.setup(value)
		
		if field is Label or field is RichTextLabel:
			field.text = str(value)
		elif field is TextureRect and value is Texture2D:
			field.texture = value
