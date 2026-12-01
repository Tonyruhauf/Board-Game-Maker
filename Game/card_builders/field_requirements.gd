extends HBoxContainer


func setup(requirements: Array[FishingGame.Action]) -> void:
	for action in requirements:
		add_icon(action)


func add_icon(action: FishingGame.Action) -> void:
	var game: FishingGame = GameService.get_board_game()
	
	var texture_rect = TextureRect.new()
	texture_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH
	texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_rect.texture = game.get_action_icon(action)
	
	add_child(texture_rect)
	reset_size()
