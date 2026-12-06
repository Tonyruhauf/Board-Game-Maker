class_name CardRenderer
extends RefCounted

## Default upscale. 1.0 = no upscaling, higher = sharper (and more memory).
static var default_upscale: float = 1.0

# Finished results: key -> {front, back, upscale}
static var _cache: Dictionary = {}
# Renders in progress: key -> _Job
static var _pending: Dictionary = {}


# Lets requests wait for an in-flight render of the same card.
class _Job extends RefCounted:
	signal done


## Main entry point. Returns {front: Texture2D, back: Texture2D, upscale: float}.
static func get_card_textures(card_def: CardDefinition, upscale: float = -1.0) -> Dictionary:
	if upscale < 0.0:
		upscale = default_upscale
	upscale = maxf(upscale, 1.0)

	var key := _make_key(card_def, upscale)

	# 1. Already rendered
	if _cache.has(key):
		return _cache[key]

	# 2. Being rendered right now: wait for it
	if _pending.has(key):
		await _pending[key].done
		return _cache[key]

	# 3. First request: render it
	var job := _Job.new()
	_pending[key] = job

	var result := await _render(card_def, upscale)

	_cache[key] = result
	_pending.erase(key)
	job.done.emit()
	return result


## Call when a match/level ends or when you need to free memory.
static func clear_cache() -> void:
	_cache.clear()


static func _make_key(card_def: CardDefinition, upscale: float) -> String:
	var id := card_def.resource_path
	if id == "":
		id = str(card_def.get_instance_id())  # resources created in code
	return "%s|%s" % [id, upscale]


static func _render(card_def: CardDefinition, upscale: float) -> Dictionary:
	var tree := Engine.get_main_loop() as SceneTree

	var builder: Control = load(card_def.get_builder_path()).instantiate()
	builder.apply(card_def)

	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.add_child(builder)

	# Attached to the root so it survives the requesting card being freed.
	# Deferred because the root can be "busy" during scene setup.
	tree.root.add_child.call_deferred(vp)

	# Let the viewport enter the tree and containers compute their layout
	await tree.process_frame
	await tree.process_frame

	var box: Control = builder.get_node("HBoxContainer")
	box.position = Vector2.ZERO
	box.size = box.get_combined_minimum_size()

	# The viewport has `upscale`x the pixels, but the 2D content still sees
	# the base size, so the layout is identical and only gets sharper.
	var base_size := Vector2i(box.size)
	vp.size = Vector2i((Vector2(base_size) * upscale).round())
	vp.size_2d_override = base_size
	vp.size_2d_override_stretch = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE

	await RenderingServer.frame_post_draw

	var img := vp.get_texture().get_image()

	var result := {"upscale": upscale}
	for side in ["Front", "Back"]:
		var r: Rect2 = box.get_node(side).get_rect()
		var region := Rect2i(
			Vector2i((r.position * upscale).round()),
			Vector2i((r.size * upscale).round())
		)
		var side_img := img.get_region(region)
		if upscale > 1.0:
			side_img.generate_mipmaps()
		result[side.to_lower()] = ImageTexture.create_from_image(side_img)

	vp.queue_free()  # also frees the builder
	return result
