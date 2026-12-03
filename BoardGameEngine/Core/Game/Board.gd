@tool
class_name Board extends Node2D


## Fixed world-space area the camera is allowed to see.
@export var bounds := Rect2(-1000, -1000, 2000, 2000):
	set(value):
		bounds = value
		queue_redraw()
@export var show_bounds_in_editor := true:
	set(value):
		show_bounds_in_editor = value
		queue_redraw()

@export_group("Setup Editor")
@export var setups: Array[BoardSetup]:
	set(value):
		if not value.is_empty() and value[-1] == null:
			value[-1] = _create_BoardSetup()
		setups = value
		
		if (value.size() - 1) < default_setup_index:
			default_setup_index = (value.size() - 1)
@export var default_setup_index: int = 0:
	set(value):
		default_setup_index = clamp(value, 0, max(0, setups.size() - 1))

var game: BoardGame
var common_ui: CommonUI
var interface: CanvasLayer
var hand: Hand
var camera: BoardCamera
var turn_indicator: Control

const SETUPS_FOLDER_PATH: String = "res://Game/board_setups"
const HAND_SCENE: PackedScene = preload("res://BoardGameEngine/Systems/hand.tscn")
const TURN_INDICATOR_SCENE: PackedScene = preload("res://BoardGameEngine/UI/Components/turn_indicator.tscn")


func _ready() -> void:
	if Engine.is_editor_hint(): return
	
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


func _create_BoardSetup() -> BoardSetup:
	var save_path: String = SETUPS_FOLDER_PATH + "/setup_%d.tres" % setups.size()
	
	if FileAccess.file_exists(save_path):
		return load(save_path)
	
	var setup: BoardSetup = BoardSetup.new()
	setup.name = "Setup %d" % setups.size()
	
	ResourceSaver.save(setup, save_path)
	EditorInterface.get_resource_filesystem().scan()
	
	setup.resource_path = save_path
	return setup


func get_default_setup() -> BoardSetup:
	if setups.size() <= default_setup_index: return null
	return setups.get(default_setup_index)


func preload_cards(cards: Array[CardData]) -> void:
	for data in cards:
		await CardRenderer.get_card_textures(data)


func _draw() -> void:
	if Engine.is_editor_hint() and show_bounds_in_editor:
		draw_rect(bounds, Color(0.2, 0.8, 1.0, 0.8), false, 8.0)
