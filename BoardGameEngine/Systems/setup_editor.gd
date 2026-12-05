class_name SetupEditor extends Node2D

var setup: BoardSetup


func _on_save_button_pressed() -> void:
	if setup == null:
		push_error("No BoardSetup assigned, can't save.")
		return
	
	save_setup()


func save_setup() -> void:
	var error := BoardSetupSaver.save_board(setup)
	if error == OK:
		print("Board saved!")
