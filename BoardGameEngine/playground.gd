
extends Control


@export var game_info: GameInfo

const SETUP_EDITOR_PATH: String = "res://BoardGameEngine/Systems/setup_editor.tscn"


func _ready() -> void:
	if not game_info:
		return
	
	var match_state: MatchState = HotseatManager.create_match([
		"Player A",
		"Player B",
	])
	
	var game: BoardGame = GameLauncher.launch(
		game_info,
		match_state,
		BoardGame.GameMode.HOTSEAT,
		self
	)
	
	if not game:
		printerr("Can't start game because 'game' is null.")
		return
	
	game.start()
	
	if OS.has_environment("SETUP_EDITOR_MODE"):
		_launch_setup_editor()


func _launch_setup_editor() -> void:
	var data: Dictionary = JSON.parse_string(OS.get_environment("SETUP_EDITOR_MODE"))
	var setup: BoardSetup = ResourceLoader.load(data.setup_file_path)
	
	var setup_editor: Node = load(SETUP_EDITOR_PATH).instantiate()
	setup_editor.setup = setup
	add_child(setup_editor)
	
	print_rich("[color=yellow]Setup Editor Launched")
