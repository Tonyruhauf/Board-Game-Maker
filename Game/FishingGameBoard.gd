@tool
extends Board


func _ready() -> void:
	if Engine.is_editor_hint(): return
	super()
	
	common_ui.set_UI_element_visibility(CommonUI.UINode.SETTINGS_BUTTON, false)


# --| Examples of buttons logic. |--
# You can remove those.

#func _on_next_turn_button_pressed() -> void:
	#game.request_action(EndTurnAction.new(GameService.local_player.ID))
#
#
#func _on_score_button_pressed() -> void:
	#game.request_action(AddScoreAction.new(GameService.local_player.ID, 10))
