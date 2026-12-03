extends Node2D

var setup: BoardSetup
var board: Board


func _ready() -> void:
	board = GameService.get_board()


func _on_save_button_pressed() -> void:
	if setup == null:
		push_error("No BoardSetup assigned, can't save.")
		return
	
	# AAAAAAAAAAAHHHHHHH
	
	#print('Saved Setup: "%s" to path: "%s"' % [setup.name, path])
