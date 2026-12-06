@tool
class_name StackSpawner extends Spawner

@export var deck: Deck
@export var cards_count: int = -1 ## Set to -1 for the amount of cards in deck.
@export var randomized: bool = true

const DISPLAY_TEXTURE: Texture2D = preload("res://BoardGameEngine/Shared Assets/deck_icon.png")


func _spawn() -> void:
	if not deck or deck.cards.is_empty(): return
	
	var choosen_cards: Array[CardDefinition]
	for i in (cards_count if cards_count > -1 else deck.cards.size()):
		if randomized:
			choosen_cards.append(deck.cards.pick_random())
		else:
			choosen_cards.append(deck.cards[i % deck.cards.size()])
	
	var stack: BoardObjectStack = StackingManager.create_stack_from_data(choosen_cards)
	for i in 3: await get_tree().process_frame
	stack.place_centered_at(global_position)


func _draw_editor_display() -> void:
	size = _get_stack_dimensions()
	draw_texture_rect(DISPLAY_TEXTURE, Rect2(Vector2.ZERO, size), false)


func _get_stack_dimensions() -> Vector2:
	if not deck or deck.cards.is_empty() or not deck.cards[0]:
		return Vector2(280, 400)
	else:
		return deck.cards[0].size


func get_object_setup() -> ObjectSetup:
	var obj_setup: ObjectSetup = super()
	obj_setup.register_setup({
		"deck": deck,
		"cards_count": cards_count,
		"randomized": randomized
	})
	return obj_setup


func restore_setup(obj_setup: ObjectSetup) -> void:
	super(obj_setup)
	deck = obj_setup.restore("deck")
	cards_count = obj_setup.restore("cards_count")
	randomized = obj_setup.restore("randomized")
