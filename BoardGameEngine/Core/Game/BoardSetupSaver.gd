class_name BoardSetupSaver
extends RefCounted


static func save_board(board: Board, board_setup: BoardSetup) -> Error:
	board_setup.object_setups.clear()
	
	for obj in board.get_children():
		if obj is BoardObject:
			var obj_setup: ObjectSetup = obj.get_object_setup()
			board_setup.object_setups.append(obj_setup)
		else: continue
	
	var error: Error = ResourceSaver.save(board_setup, board_setup.resource_path)
	if error != OK:
		return error
	
	return OK


#static func save_board(board: Node, setup: BoardSetup) -> Error:
	#var packed_scene := PackedScene.new()
#
	#var error := packed_scene.pack(board)
	#if error != OK:
		#return error
#
	#error = ResourceSaver.save(
		#packed_scene,
		#setup.save_path,
		#ResourceSaver.FLAG_CHANGE_PATH
	#)
	#if error != OK:
		#return error
#
	#setup.packed_board = load(setup.save_path) as PackedScene
#
	#error = ResourceSaver.save(setup, setup.resource_path)
	#if error != OK:
		#return error
#
	#return OK
#
#
#static func load_board(setup: BoardSetup) -> Node:
	#if setup == null:
		#return null
	#
	#if setup.packed_board == null:
		#push_error("BoardSetup has no packed board.")
		#return null
#
	#return setup.packed_board.instantiate()
