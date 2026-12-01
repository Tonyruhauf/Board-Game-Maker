class_name FishingGame extends BoardGame


var state: FishingGameState:
	get(): return game_state as FishingGameState

enum Action {
	SQUARE_ACTION,
	TRIANGLE_ACTION,
	PENTAGON_ACTION
}


func get_action_icon(action: Action) -> Texture2D:
	match action:
		Action.SQUARE_ACTION:
			return load("res://Game/textures/action_icon_square.png")
		Action.TRIANGLE_ACTION:
			return load("res://Game/textures/action_icon_triangle.png")
		Action.PENTAGON_ACTION:
			return load("res://Game/textures/action_icon_pentagon.png")
		_:
			return null


func _create_game_state() -> void:
	game_state = FishingGameState.new()


func start() -> void:
	if turn_manager.players.is_empty(): return
	
	start_first_turn()


func start_first_turn() -> void:
	turn_manager.start_turn([turn_manager.players[0]]) # One player at a time.
	#turn_manager.start_turn(turn_manager.players) # All players play simultaneously.
	super()


func start_next_turn() -> void:
	# One player at a time.
	var current_player_id: String = turn_manager.active_players[0].ID
	var current_index: int = turn_manager.players.find(current_player_id)
	var next_index: int = (current_index + 1) % turn_manager.players.size()
	
	turn_manager.start_turn([turn_manager.players[next_index]])
	
	super()


func end() -> void:
	pass


func reset() -> void:
	pass


func validate_action(action: GameAction) -> bool:
	if not super(action):
		return false
	
	# ---- This is a basic example of how to validate actions ----
	#if action is CustomAction:
		#return your_condition
	
	#elif action is FlipCardAction:
		#return your_condition
	
	return true


func execute_action(action: GameAction) -> void:
	# ---- This is a basic example of how to execute actions ----
	#if action is CustomAction:
		# Do something cool
	
	#elif action is AddScoreAction:
		#state.increase_player_score(action.player_id, action.value)
		#action.prevent_default_behavior()
	
	super(action)
