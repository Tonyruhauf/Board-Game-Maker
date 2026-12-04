class_name Card extends StackableBoardObject


@export var card_data: CardData
@export var is_front_up: bool = true

var front_texture: Texture2D
var back_texture: Texture2D


func _ready() -> void:
	super()
	
	texture = null
	renderer_3D.object_thickness = 0.2
	
	if card_data:
		setup(card_data)


func setup(_card_data: CardData, upscale: float = 1.0) -> void:
	card_data = _card_data
	
	var tex := await CardRenderer.get_card_textures(card_data, upscale)
	front_texture = tex.front
	back_texture = tex.back
	
	_update_size()
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_update_texture()


func get_object_setup() -> ObjectSetup:
	var obj_setup: ObjectSetup = super()
	obj_setup.register_setup({
		"card_data": card_data
	})
	return obj_setup


func restore_setup(obj_setup: ObjectSetup) -> void:
	super(obj_setup)
	
	card_data = obj_setup.restore("card_data")


func _update_size() -> void:
	var ref_texture = front_texture if front_texture else back_texture
	if ref_texture:
		var tex_size = ref_texture.get_size()
		if tex_size.x > 0 and tex_size.y > 0:
			# Scale uniformly to fit within max_size while maintaining aspect ratio
			var scale_factor = min(card_data.size.x / tex_size.x, card_data.size.y / tex_size.y)
			size = tex_size * scale_factor
		else:
			size = card_data.size
	else:
		size = card_data.size


func _update_texture() -> void:
	texture = front_texture if is_front_up else back_texture


func request_flip() -> void:
	var action: GameAction = FlipCardAction.new(
		GameService.local_player.ID,
		id,
		CardData.Side.BACK if is_front_up else CardData.Side.FRONT
	)
	game.request_action(action)


func _flip(specific_side: bool = false, side: CardData.Side = CardData.Side.FRONT) -> void:
	if specific_side:
		is_front_up = (side == CardData.Side.FRONT)
	else:
		is_front_up = !is_front_up
	_update_texture()


func is_flippable() -> bool:
	return true
