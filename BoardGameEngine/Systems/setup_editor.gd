extends Node2D


var setup: BoardSetup
var board: Board


func _ready() -> void:
	board = GameService.get_board()


func _on_save_button_pressed() -> void:
	for object in board.get_children():
		if object is BoardObject:
			setup.objects_data.append(object.object_data)
	
	ResourceSaver.save(setup, setup.resource_path)
	print('Saved Setup: "%s" to path: "%s"' %[setup.name, setup.resource_path])
