@tool
class_name Card extends StackableBoardObject


@export var card_def: CardDefinition


func _validate_property(property: Dictionary) -> void:
	if property.name == "front_texture":
		property.usage = PROPERTY_USAGE_NO_EDITOR
	
	if property.name == "back_texture":
		property.usage = PROPERTY_USAGE_NO_EDITOR


func initialize_from_definition(definition) -> void:
	card_def = definition


func _ready() -> void:
	super()
	if Engine.is_editor_hint(): return
	
	texture = null
	renderer_3D.object_thickness = 0.2
	renderer_3D.hide_shadow_when_flipping = true
	
	if card_def:
		setup(card_def)


func setup(def: CardDefinition, upscale: float = 1.0) -> void:
	card_def = def
	
	var tex := await CardRenderer.get_card_textures(def, upscale)
	front_texture = tex.front
	back_texture = tex.back
	
	_update_size()
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture = front_texture if is_front_up else back_texture


func get_object_setup() -> ObjectSetup:
	var obj_setup: ObjectSetup = super()
	obj_setup.register_setup({
		"card_definition": card_def
	})
	return obj_setup


func restore_setup(obj_setup: ObjectSetup) -> void:
	super(obj_setup)
	
	card_def = obj_setup.restore("card_definition")
	setup(card_def)


func _update_size() -> void:
	var ref_texture = front_texture if front_texture else back_texture
	if ref_texture:
		var tex_size = ref_texture.get_size()
		if tex_size.x > 0 and tex_size.y > 0:
			# Scale uniformly to fit within max_size while maintaining aspect ratio
			var scale_factor = min(card_def.size.x / tex_size.x, card_def.size.y / tex_size.y)
			size = tex_size * scale_factor
		else:
			size = card_def.size
	else:
		size = card_def.size


func request_flip() -> void:
	var action: GameAction = FlipCardAction.new(
		GameService.local_player.ID,
		id,
		CardDefinition.Side.BACK if is_front_up else CardDefinition.Side.FRONT
	)
	game.request_action(action)


func _flip(specific_side: bool = false, side: CardDefinition.Side = CardDefinition.Side.FRONT) -> void:
	if specific_side and _get_current_side() == side:
		return
	
	super() # Normal object-flipping behavior


func is_flippable() -> bool:
	return true


func _get_current_side() -> CardDefinition.Side:
	return CardDefinition.Side.FRONT if is_front_up else CardDefinition.Side.BACK
