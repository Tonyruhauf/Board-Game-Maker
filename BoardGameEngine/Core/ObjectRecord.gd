class_name ObjectRecord extends Resource

@export var scene_path: String    # set if the object was instantiated from a scene
@export var script_path: String   # fallback for objects created purely in code
@export var parent_index := -1    # index of parent record, -1 = board root
@export var properties: Dictionary
