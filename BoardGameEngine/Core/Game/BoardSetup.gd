@tool
class_name BoardSetup extends Resource

@export_multiline var name: String = "Unnamed setup"
@export_tool_button("Edit Setup") var edit_setup_button = _edit_setup

@export var object_setups: Array[ObjectSetup]

@export_file("*.tscn") var save_path: String
@export var packed_board: PackedScene

const PLAYGROUND_PATH: String = "res://BoardGameEngine/playground.tscn"


func is_valid() -> bool:
	return !object_setups.is_empty()


func _edit_setup() -> void:
	if FileAccess.file_exists(PLAYGROUND_PATH):
		OS.set_environment("SETUP_EDITOR_MODE", JSON.stringify({
			"setup_file_path": resource_path
		}))
		
		EditorInterface.play_custom_scene(PLAYGROUND_PATH)
		
		await Engine.get_main_loop().create_timer(1.0).timeout
		OS.unset_environment("SETUP_EDITOR_MODE")
