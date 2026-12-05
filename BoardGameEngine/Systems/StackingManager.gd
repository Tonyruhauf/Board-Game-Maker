extends Node


func create_stack(objects: Array[StackableBoardObject]) -> BoardObjectStack:
	var stack: BoardObjectStack = BoardObjectStack.new()
	GameService.get_board().add_child.call_deferred(stack)
	stack.setup(objects)
	return stack


func create_stack_from_data(objects_data: Array[CardData]) -> BoardObjectStack:
	var objects: Array[StackableBoardObject]
	
	for card_data in objects_data:
		var obj_setup: ObjectSetup = ObjectSetup.new()
		obj_setup.object_class = card_data.object_class
		obj_setup.register_setup({"card_data": card_data})
		
		var obj: BoardObject = GameService.create_object(obj_setup)
		if obj and obj is StackableBoardObject:
			objects.append(obj)
	
	return create_stack(objects)
