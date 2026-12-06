extends Node


func create_stack(objects: Array[StackableBoardObject]) -> BoardObjectStack:
	var stack: BoardObjectStack = BoardObjectStack.new()
	GameService.get_board().add_child.call_deferred(stack)
	stack.setup(objects)
	return stack


func create_stack_from_data(objects_def: Array) -> BoardObjectStack:
	var objects: Array[StackableBoardObject]
	
	for obj_def in objects_def:
		var obj: BoardObject = GameService.create_object(obj_def)
		if obj and obj is StackableBoardObject:
			objects.append(obj)
	
	return create_stack(objects)
