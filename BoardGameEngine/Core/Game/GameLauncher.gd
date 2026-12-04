
class_name GameLauncher extends RefCounted


const COMMON_UI_SCENE: PackedScene = preload("res://BoardGameEngine/UI/Components/common_ui.tscn")


static func launch(
	game_info: GameInfo,
	match_state: MatchState,
	game_mode: BoardGame.GameMode,
	board_parent: Node
) -> BoardGame:
	
	if game_info == null or match_state == null or board_parent == null:
		return null
	
	if match_state.joined_players.is_empty():
		return null
	
	var game: BoardGame = game_info.game_class.new()
	
	var board: Board
	var default_board_setup: BoardSetup = game_info.get_default_setup()
	if default_board_setup and default_board_setup.is_valid():
		board = game_info.board_class.new() # NEW
		board.load_setup(default_board_setup) # NEW
	else:
		board = game_info.board_scene.instantiate() # NEW
	
	#var board: Board = BoardSetupSerializer.load_board(default_board_setup)
	
	var common_ui: CanvasLayer = COMMON_UI_SCENE.instantiate()
	board.common_ui = common_ui
	
	game.game_mode = game_mode
	
	GameService.game = game
	GameService.board = board
	
	game.setup(match_state)
	
	board_parent.add_child(common_ui)
	board_parent.add_child(board)
	
	return game
