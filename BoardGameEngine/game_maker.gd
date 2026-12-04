@tool
extends Node2D

@export_category("Create New Board Game")
@export var game_name: String
@export_multiline() var game_desc: String
@export_tool_button("Create game files") var create_game_file_button = create_game_files

const GAME_TEMPLATE_PATH := "res://BoardGameEngine/Templates/default_template"
const GAME_PATH := "res://Game"

const GAME_INFO_PATH := "res://Game/GameInfo.tres"
const GAME_INFO_CLASS := preload("res://BoardGameEngine/Core/Game/GameInfo.gd")

const GAME_STATE_PATH := "res://Game/%sState.gd"
const GAME_STATE_TEMPLATE := """class_name %sState extends GameState"""

const BOARD_SCENE_PATH := "res://Game/board.tscn"

const BOARD_SCRIPT_PATH := "res://Game/%sBoard.gd"
const BOARD_SCRIPT_TEMPLATE_PATH := "res://script_templates/Board/base_template.gd"

const GAME_SCRIPT_PATH := "res://Game/%s.gd"
const GAME_SCRIPT_TEMPLATE_PATH := "res://script_templates/BoardGame/base_template.gd"


func create_game_files() -> void:
	if game_name.is_empty():
		print("Can't create game files: 'game_name' is empty.")
		return
	
	var existing_game_dir := DirAccess.open(GAME_PATH)
	assert(
		existing_game_dir == null or existing_game_dir.get_files().is_empty(),
		'Cannot create game files: The "Game" folder should be deleted first.'
	)
	
	# COPYING FOLDER STRUCTURE (AND FILES) FROM TEMPLATE
	if not copy_template_directory(GAME_TEMPLATE_PATH, GAME_PATH):
		return
	
	# CREATING FILES
	var class_prefix := game_name.to_pascal_case()
	
	create_game_state_script()
	create_script_from_template(
		BOARD_SCRIPT_TEMPLATE_PATH,
		BOARD_SCRIPT_PATH % class_prefix
	)
	create_script_from_template(
		GAME_SCRIPT_TEMPLATE_PATH,
		GAME_SCRIPT_PATH % class_prefix
	)
	
	var fs := EditorInterface.get_resource_filesystem()
	fs.scan()
	while fs.is_scanning():
		await get_tree().process_frame
	
	attach_board_script()
	
	fs.scan()
	while fs.is_scanning():
		await get_tree().process_frame
	
	create_game_info_script()
	
	await get_tree().create_timer(0.2).timeout
	EditorInterface.get_resource_filesystem().scan()


## Recursively copies all folders and files from [param from_path] into [param to_path].
## Existing files in the destination are overwritten.
func copy_template_directory(from_path: String, to_path: String) -> bool:
	var source := DirAccess.open(from_path)
	if source == null:
		push_error("Failed to open template directory: " + from_path)
		return false
	
	var err := DirAccess.make_dir_recursive_absolute(to_path)
	if err != OK:
		push_error("Failed to create directory '%s': %s" % [to_path, error_string(err)])
		return false
	
	# Copy files in this folder
	for file_name in source.get_files():
		var src_file := from_path.path_join(file_name)
		var dst_file := to_path.path_join(file_name)
		err = source.copy(src_file, dst_file)
		if err != OK:
			push_error("Failed to copy '%s' to '%s': %s" % [src_file, dst_file, error_string(err)])
			return false
	
	# Recurse into subfolders
	for dir_name in source.get_directories():
		if not copy_template_directory(from_path.path_join(dir_name), to_path.path_join(dir_name)):
			return false
	
	return true


## Reads a script template, replaces "_CLASS_" with the game's PascalCase name
## and writes the result to [param dest_path].
func create_script_from_template(template_path: String, dest_path: String) -> bool:
	var template_file := FileAccess.open(template_path, FileAccess.READ)
	if template_file == null:
		push_error("Failed to open template script: " + template_path)
		return false
	
	var content: String = template_file.get_as_text()
	template_file.close()
	content = content.replace("_CLASS_", game_name.to_pascal_case())
	
	var dest_file := FileAccess.open(dest_path, FileAccess.WRITE)
	if dest_file == null:
		push_error("Failed to create script: " + dest_path)
		return false
	
	dest_file.store_string(content)
	dest_file.close()
	return true


## Attaches the generated board script to the root node of the board scene
## that was copied from the template.
func attach_board_script() -> void:
	var script_path := BOARD_SCRIPT_PATH % game_name.to_pascal_case()
	var script: Script = load(script_path)
	if script == null:
		push_error("Failed to load board script: " + script_path)
		return
	
	var packed_scene: PackedScene = load(BOARD_SCENE_PATH)
	if packed_scene == null:
		push_error("Failed to load board scene: " + BOARD_SCENE_PATH)
		return
	
	var board := packed_scene.instantiate()
	board.set_script(script)
	
	var new_scene := PackedScene.new()
	var error := new_scene.pack(board)
	board.free()
	
	if error != OK:
		push_error("Failed to pack board scene: " + error_string(error))
		return
	
	error = ResourceSaver.save(new_scene, BOARD_SCENE_PATH)
	if error != OK:
		push_error("Failed to save board scene: " + error_string(error))


func create_game_info_script():
	var game_info: Resource = GAME_INFO_CLASS.new()
	game_info.name = game_name
	game_info.description = game_desc
	game_info.board_scene = load(BOARD_SCENE_PATH)
	game_info.board_class = load(BOARD_SCRIPT_PATH % game_name.to_pascal_case())
	game_info.game_class = load(GAME_SCRIPT_PATH % game_name.to_pascal_case())
	game_info.game_state_class = load(GAME_STATE_PATH % game_name.to_pascal_case())
	
	var error := ResourceSaver.save(game_info, GAME_INFO_PATH)
	
	if error != OK:
		push_error("Failed to save GameInfo: " + error_string(error))
		return


func create_game_state_script():
	var path := GAME_STATE_PATH % game_name.to_pascal_case()
	var file := FileAccess.open(path, FileAccess.WRITE)
	
	if file == null:
		push_error("Failed to create GameState script: " + path)
		return
	
	file.store_string(GAME_STATE_TEMPLATE % game_name.to_pascal_case())
	file.close()
