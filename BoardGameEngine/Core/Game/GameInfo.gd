@tool
class_name GameInfo extends Resource	


@export_group("References")
@export var board_scene_path: String
@export var board_class: GDScript
@export var game_class: GDScript
@export var game_state_class: GDScript

@export_group("Infos")
@export_multiline() var name: String
@export_multiline() var description: String
@export var thumbnail: Texture2D

@export var min_players: int
@export var max_players: int

@export_group("Setup Editor")
@export var board_setups: Array[BoardSetup]:
	set(value):
		if not value.is_empty() and value[-1] == null:
			value[-1] = _create_BoardSetup()
		board_setups = value
		
		if (value.size() - 1) < default_setup_index:
			default_setup_index = (value.size() - 1)
@export var default_setup_index: int = 0:
	set(value):
		default_setup_index = clamp(value, 0, max(0, board_setups.size() - 1))

const SETUPS_FOLDER_PATH: String = "res://Game/board_setups"


func to_dict() -> Dictionary:
	return {
		"board_scene_path": board_scene_path if not board_scene_path.is_empty() else "",
		"game_state_class": game_state_class.resource_path if game_state_class != null else "",
		"name": name,
		"description": description,
		"thumbnail": thumbnail.resource_path if thumbnail != null else "",
		"min_players": min_players,
		"max_players": max_players
	}


static func from_dict(data: Dictionary) -> GameInfo:
	var instance: GameInfo = GameInfo.new()
	
	var scene_path = data.get("game_scene", "")
	instance.game_scene = load(scene_path) if scene_path != "" else null
	
	var state_path = data.get("game_state_class", "")
	instance.game_state_class = load(state_path) if state_path != "" else null
	
	var thumb_path = data.get("thumbnail", "")
	instance.thumbnail = load(thumb_path) if thumb_path != "" else null
	
	instance.name = data.get("name", "")
	instance.description = data.get("description", "")
	instance.min_players = data.get("min_players", 0)
	instance.max_players = data.get("max_players", 0)
	
	return instance


func _create_BoardSetup() -> BoardSetup:
	var save_path: String = SETUPS_FOLDER_PATH + "/setup_%d.tres" % board_setups.size()
	
	if FileAccess.file_exists(save_path):
		return load(save_path)
	
	var setup: BoardSetup = BoardSetup.new()
	setup.name = "Setup %d" % board_setups.size()
	setup.save_path = save_path.replace(".tres", ".tscn")
	
	ResourceSaver.save(setup, save_path)
	EditorInterface.get_resource_filesystem().scan()
	
	setup.resource_path = save_path
	return setup


func get_default_setup() -> BoardSetup:
	if board_setups.size() <= default_setup_index: return null
	return board_setups.get(default_setup_index)
