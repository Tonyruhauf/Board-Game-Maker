@tool
class_name Board extends Node2D


@export var game_info: GameInfo
## Fixed world-space area the camera is allowed to see.
@export var bounds := Rect2(-1000, -1000, 2000, 2000):
	set(value):
		bounds = value
		queue_redraw()
@export var show_bounds_in_editor := true:
	set(value):
		show_bounds_in_editor = value
		queue_redraw()

var game: BoardGame
var common_ui: CommonUI
var interface: CanvasLayer
var selection_box: SelectionBox
var hand: Hand
var camera: BoardCamera
var turn_indicator: Control

const HAND_SCENE: PackedScene = preload("res://BoardGameEngine/Systems/hand.tscn")
const TURN_INDICATOR_SCENE: PackedScene = preload("res://BoardGameEngine/UI/Components/turn_indicator.tscn")


func _ready() -> void:
	if Engine.is_editor_hint(): return
	
	selection_box = SelectionBox.new()
	selection_box.size = bounds.size
	selection_box.position = bounds.position
	add_child(selection_box)
	move_child(selection_box, 0)
	
	interface = CanvasLayer.new()
	add_child(interface)
	
	hand = HAND_SCENE.instantiate()
	turn_indicator = TURN_INDICATOR_SCENE.instantiate()
	interface.add_child(hand)
	interface.add_child(turn_indicator)
	
	camera = BoardCamera.new()
	camera.board = self
	add_child(camera)
	camera.target_position = Vector2.ZERO
	
	game = GameService.get_board_game()


func load_setup(setup: BoardSetup) -> void:
	var loaded_objects: Array[BoardObject]
	
	for obj_setup in setup.object_setups:
		var obj: BoardObject = obj_setup.object_class.new()
		obj.id = obj_setup.object_id
		GameService.register_object(obj)
		loaded_objects.append(obj)
	
	for i in range(setup.object_setups.size()):
		var obj: BoardObject = loaded_objects[i]
		var obj_setup: ObjectSetup = setup.object_setups[i]
		obj.restore_setup(obj_setup)
		
		var parent: Node = GameService.get_object(obj_setup.parent_id)
		if parent:
			parent.add_child(obj)
		else:
			add_child(obj)


func preload_cards(cards: Array[CardDefinition]) -> void:
	for data in cards:
		await CardRenderer.get_card_textures(data)


func _draw() -> void:
	if Engine.is_editor_hint() and show_bounds_in_editor:
		draw_rect(bounds, Color(0.2, 0.8, 1.0, 0.8), false, 8.0)
