class_name SetupEditor extends Node2D

var setup: BoardSetup
var board: Board


func _ready() -> void:
	board = GameService.get_board()


func _on_save_button_pressed() -> void:
	if setup == null:
		push_error("No BoardSetup assigned, can't save.")
		return
	
	save_setup()


func save_setup() -> void:
	#var error := BoardSetupSerializer.save_board(
		#GameService.get_board(),
		#setup
	#)
	
	var error := BoardSetupSaver.save_board(
		GameService.get_board(),
		setup
	) # NEW
	
	if error == OK:
		print("Board saved!")
