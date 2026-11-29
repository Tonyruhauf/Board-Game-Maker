@tool
class_name CardData extends Resource


@export_tool_button("Open Card Builder") var open_card_builder_button = _open_card_builder
@export var front_texture: Texture2D
@export var back_texture: Texture2D

@export_group("Dimensions")
@export var size: Vector2 = Vector2(140, 200)
@export var scale: Vector2 = Vector2(1.0, 1.0)

@export_group("Behavior")
@export var hand_flip_preference: HandFlipPreference = HandFlipPreference.FLIP_TO_FRONT

enum Side {
	FRONT,
	BACK
}

enum HandFlipPreference {
	NEVER_FLIP,
	ALWAYS_FLIP,
	FLIP_TO_FRONT,
	FLIP_TO_BACK
}

@export_storage var card_builder_path: String

const CARD_BUILDER_DEFAULT_PATH: String = "res://BoardGameEngine/Systems/CardBuilder.tscn"
const CARD_BUILDER_COPY_PATH: String = "res://Game/card_builders/"


func _create_card_builder() -> bool:
	# Make sure the destination folder exists
	if not DirAccess.dir_exists_absolute(CARD_BUILDER_COPY_PATH):
		var dir_err: Error = DirAccess.make_dir_recursive_absolute(CARD_BUILDER_COPY_PATH)
		if dir_err != OK:
			printerr("Can't create Card Builder: failed to create folder '%s' (%s)." % [CARD_BUILDER_COPY_PATH, error_string(dir_err)])
			return false
	
	var path: String = _get_card_builder_path()
	
	# Duplicate the default scene
	var source_scene: PackedScene = load(CARD_BUILDER_DEFAULT_PATH)
	if source_scene == null:
		printerr("Can't create Card Builder: failed to load '%s'." % CARD_BUILDER_DEFAULT_PATH)
		return false
	
	var new_scene: PackedScene = source_scene.duplicate(true)
	new_scene.resource_path = ""  # Detach so it saves as a new resource
	
	var save_err: Error = ResourceSaver.save(new_scene, path)
	if save_err != OK:
		printerr("Can't create Card Builder: failed to save '%s' (%s)." % [path, error_string(save_err)])
		return false
	
	# Refresh the filesystem dock so the new file shows up
	EditorInterface.get_resource_filesystem().scan()
	
	# Point to the new scene and open it
	notify_property_list_changed()
	
	return true


func _get_card_builder_path() -> String:
	if not card_builder_path.is_empty():
		return card_builder_path
	
	# Resolve the class name of this script
	var script: Script = get_script()
	var class_name_str: String = script.get_global_name()
	if class_name_str.is_empty():
		# Fallback: use the script file name if no class_name is declared
		class_name_str = script.resource_path.get_file().get_basename()
	
	card_builder_path = CARD_BUILDER_COPY_PATH + class_name_str + ".tscn"
	return card_builder_path


func _open_card_builder() -> void:
	var path: String = _get_card_builder_path()
	
	if FileAccess.file_exists(path):
		EditorInterface.open_scene_from_path(path)
		return
	elif not _create_card_builder():
		return
	
	EditorInterface.open_scene_from_path(path)
