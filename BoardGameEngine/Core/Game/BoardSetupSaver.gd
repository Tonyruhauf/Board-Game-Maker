class_name BoardSetupSaver
extends RefCounted


static func save_board(board_setup: BoardSetup) -> Error:
	board_setup.object_setups.clear()
	
	for obj in GameService.get_registered_objects():
		if obj is BoardObject:
			var obj_setup: ObjectSetup = obj.get_object_setup()
			board_setup.object_setups.append(obj_setup)
	
	var error: Error = ResourceSaver.save(board_setup, board_setup.resource_path)
	if error != OK:
		return error
	
	return OK
