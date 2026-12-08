@tool
class_name Object3DRenderer
extends TextureRect
## Add this as a CHILD of a TextureRect (your object). It makes the flat object look
## like a solid 3D slab without touching the object itself:
##
##  - BEHIND the object (this node): soft drop shadow, contact shadow, and the
##    extruded SIDE of the object (its thickness).
##  - ON TOP of the object (an internal overlay child this node manages): a BEVEL
##    along the edges, lit by the same light as the shadow.
##
## By default the parent is the source of the silhouette. Set `source` to use a
## different TextureRect instead (it must be the parent or a sibling). This is how
## a stack uses the silhouette of its bottom object. In that case only the shadow is
## meaningful: set `show_side = false` (the stacked objects draw their own sides) and
## use `stack_rise` so the shadow covers the objects shifted above the source.
## Only a renderer whose source is its parent draws a bevel.
##
## - Follows the object's texture, size, position, rotation and scale automatically.
## - `elevation` scales shadow offset + blur: tween it up when an object is picked up
##   (see `tween_elevation`). Thickness is physical and is NOT scaled by elevation.
## - The light direction (`light_offset`) and the side direction (`extrude_direction`)
##   stay fixed in world space while the object rotates (`keep_light_direction`).
## - `casts_shadow = false` hides the shadow but keeps the side + bevel.
##
## Assumes the texture fills the object's rect (STRETCH_SCALE), and that the object is
## rotated/uniformly scaled only (no skew / mirroring).

const BODY_SHADER := preload("res://BoardGameEngine/Resources/shaders/object_3d_body.gdshader")
const BEVEL_SHADER := preload("res://BoardGameEngine/Resources/shaders/object_3d_bevel.gdshader")
const FLIP_FACE_SHADER := preload("res://BoardGameEngine/Resources/shaders/object_3d_flip_face.gdshader")

@export_group("Shadow")
## Turn the shadow off while keeping side + bevel (used for objects inside a stack).
@export var casts_shadow := true:
	set(v):
		casts_shadow = v
		_apply()
@export var shadow_color := Color(0.0, 0.0, 0.0, 0.45):
	set(v):
		shadow_color = v
		_apply()
## Shadow offset in px at elevation 1.0, in WORLD space (x right, y down).
## Its direction is also the direction the light travels (it lights the side and bevel).
@export var light_offset := Vector2(3.0, 5.0):
	set(v):
		light_offset = v
		_layout()
## Blur radius in px at elevation 1.0.
@export var blur := 4.0:
	set(v):
		blur = v
		_layout()
## 0 = object lying flat, higher = lifted. Tween this for pick-up / drop.
@export_range(0.0, 8.0, 0.01) var elevation := 0.0:
	set(v):
		elevation = v
		_apply()
## Highest elevation you will use. Decides how much room this node reserves.
@export_range(1.0, 8.0, 0.1) var max_elevation := 4.0:
	set(v):
		max_elevation = v
		_layout()
@export_range(0.0, 4.0, 0.01) var strength := 1.0:
	set(v):
		strength = v
		_apply()
## Keeps the light + side direction fixed in world space while the object rotates.
@export var keep_light_direction := true:
	set(v):
		keep_light_direction = v
		_apply()
## The shadow on the table is the object's footprint stretched along the light by
## (thickness + stack_rise) * this value. 0 = the shadow only shows once the object is elevated.
@export_range(0.0, 4.0, 0.01) var thickness_shadow_length := 1.0:
	set(v):
		thickness_shadow_length = v
		_layout()
## Tight dark shadow hugging the base of the object. Fades out as it is lifted.
@export_range(0.0, 1.0, 0.01) var contact_shadow := 0.3:
	set(v):
		contact_shadow = v
		_apply()
## Radius of the contact shadow in px.
@export_range(0.5, 16.0, 0.1) var contact_radius := 1.5:
	set(v):
		contact_radius = v
		_layout()

@export_group("Thickness / Side")
## Thickness of the object in px. 0 = perfectly flat sheet. A playing card is ~1-2 px,
## a chunky token or tile ~4-10 px.
@export_range(0.0, 64.0, 0.1) var object_thickness := 4.0:
	set(v):
		object_thickness = v
		_layout()
## For stacks: the height (px) of the objects stacked above the source. It only adds to
## the height that stretches the shadow along the light. Does not change the side.
@export_range(0.0, 512.0, 0.1) var stack_rise := 0.0:
	set(v):
		stack_rise = v
		_layout()
## Draw the extruded side of the object.
@export var show_side := true:
	set(v):
		show_side = v
		_apply()
## Direction (world space) in which the side is visible, e.g. (0, 1) = you see the bottom edge.
@export var extrude_direction := Vector2(0.0, 1.0):
	set(v):
		extrude_direction = v
		_apply()
## The side is the object's own edge colour extruded, darkened by this amount.
## 0 = same brightness as the top face, 1 = black.
@export_range(0.0, 1.0, 0.01) var side_darkness := 0.4:
	set(v):
		side_darkness = v
		_apply()

@export_group("Bevel")
## Draw a lit bevel along the edges of the top face (own-object renderers only).
@export var show_bevel := true:
	set(v):
		show_bevel = v
		_sync_bevel()
		_apply()
## Width of the bevel in px (measured inward from the edge).
@export_range(0.5, 24.0, 0.1) var bevel_width := 3.0:
	set(v):
		bevel_width = v
		_apply()
## Brightness of edges facing the light.
@export_range(0.0, 1.0, 0.01) var bevel_highlight := 0.55:
	set(v):
		bevel_highlight = v
		_apply()
## Darkness of edges facing away from the light.
@export_range(0.0, 1.0, 0.01) var bevel_shadow := 0.4:
	set(v):
		bevel_shadow = v
		_apply()
## Higher = a thinner, crisper rim; lower = a softer, rounder bevel.
@export_range(0.5, 4.0, 0.05) var bevel_sharpness := 1.5:
	set(v):
		bevel_sharpness = v
		_apply()
@export var bevel_highlight_color := Color(1.0, 1.0, 1.0, 1.0):
	set(v):
		bevel_highlight_color = v
		_apply()
@export var bevel_shade_color := Color(0.0, 0.0, 0.0, 1.0):
	set(v):
		bevel_shade_color = v
		_apply()
@export_group("Flip")
@export var flip_distance := 4.5
@export_range(0.0, 1.0, 0.01) var flip_shade := 0.18
@export var hide_shadow_when_flipping: bool = false

## The TextureRect whose silhouette is used. Defaults to the parent.
## Must be the parent or a sibling of this node.
var source: TextureRect:
	get:
		return _object
	set(v):
		if v == _object:
			return
		if is_instance_valid(_object) and _object.resized.is_connected(_layout):
			_object.resized.disconnect(_layout)
		_object = v
		if is_instance_valid(_object):
			_object.resized.connect(_layout)
		_sync_bevel()
		_layout()

## Optional silhouette texture used INSTEAD of the source's own texture. For objects that are
## drawn procedurally and have no texture (e.g. a die): its alpha is the object's shape and its
## colour is what the extruded side will look like.
var source_texture: Texture2D:
	set(v):
		source_texture = v
		_layout()

var _object: TextureRect
var _bevel: TextureRect
var _margin := 0.0
var _last_pos := Vector2.INF
var _last_size := Vector2.INF
var _last_rot := INF
var _flipping := false
var _face_material: ShaderMaterial
var _saved_object_material: Material


func _ready() -> void:
	show_behind_parent = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE

	var mat := ShaderMaterial.new()
	mat.shader = BODY_SHADER
	material = mat

	if not is_instance_valid(_object):
		source = get_parent() as TextureRect
	else:
		_sync_bevel()
		_layout()


func _enter_tree() -> void:
	# Re-entering the tree (reparenting) after _exit_tree freed the overlay.
	if is_node_ready():
		_sync_bevel()
		_layout()


func _exit_tree() -> void:
	_free_bevel()


func _process(_delta: float) -> void:
	if not is_instance_valid(_object):
		source = get_parent() as TextureRect # fall back to the parent
		if not is_instance_valid(_object):
			return
	if texture != _silhouette():
		texture = _silhouette()
	if is_instance_valid(_bevel) and _bevel.texture != _silhouette():
		_bevel.texture = _silhouette()
	# The source can move/resize inside its parent without emitting `resized`.
	if _object.position != _last_pos or _object.size != _last_size:
		_layout()
	# Only the object's rotation changes the local light direction frame-to-frame.
	var rot := _object.get_global_transform().get_rotation()
	if not is_equal_approx(rot, _last_rot):
		_last_rot = rot
		_apply()


## Convenience: smoothly lift / drop the object. Returns the Tween.
func tween_elevation(to: float, duration := 0.15) -> Tween:
	var tw := create_tween()
	tw.tween_property(self, "elevation", to, duration) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return tw


# ----------------------------------------------------------------------------
# Flipping logic
# ----------------------------------------------------------------------------

## Own-object renderers only (a stack renderer must not drive its source's material).
func begin_flip() -> void:
	if not is_instance_valid(_object) or _object != get_parent():
		return
	if not _flipping:
		_saved_object_material = _object.material
	_flipping = true
	if _face_material == null:
		_face_material = ShaderMaterial.new()
		_face_material.shader = FLIP_FACE_SHADER
	_object.material = _face_material
	set_flip_angle(0.0)
	_apply()


func set_flip_angle(angle: float) -> void:
	if not _flipping:
		return
	var thickness_units := object_thickness / maxf(_object.size.y, 1.0)
	_face_material.set_shader_parameter("object_size", _object.size)
	_face_material.set_shader_parameter("shade_amount", flip_shade)
	for mat in [_face_material, material, _bevel.material if is_instance_valid(_bevel) else null]:
		if mat is ShaderMaterial:
			mat.set_shader_parameter("flip_angle", angle)
			mat.set_shader_parameter("flip_distance", flip_distance)
			mat.set_shader_parameter("flip_thickness", thickness_units)


func end_flip() -> void:
	if not _flipping:
		return
	set_flip_angle(0.0)   # back to the normal (non-flip) rendering path
	_flipping = false
	_object.material = _saved_object_material
	_saved_object_material = null
	_apply()


## Size multiplier the shader applies at this angle (so the node can compensate for it).
func get_flip_shrink(angle: float) -> float:
	var aspect := _object.size.x / maxf(_object.size.y, 1.0)
	return 1.0 - (0.5 * aspect) * absf(sin(angle)) / flip_distance


# ----------------------------------------------------------------------------
# Bevel overlay management
# ----------------------------------------------------------------------------

## Creates / removes the overlay that draws the bevel on top of the object.
## Only the object's OWN renderer (source == parent) draws a bevel; a renderer that uses
## another source (e.g. a stack's) never does, so the bevel is never doubled.
func _sync_bevel() -> void:
	if not is_inside_tree() or not is_instance_valid(_object) or not show_bevel \
			or _object != get_parent():
		_free_bevel()
		return
	if not is_instance_valid(_bevel):
		_bevel = TextureRect.new()
		_bevel.name = "Object3DBevel"
		_bevel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bevel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_bevel.stretch_mode = TextureRect.STRETCH_SCALE
		# Fill the source's rect, always.
		_bevel.anchor_right = 1.0
		_bevel.anchor_bottom = 1.0
		var bm := ShaderMaterial.new()
		bm.shader = BEVEL_SHADER
		_bevel.material = bm
	if _bevel.get_parent() != _object:
		_attach_bevel.call_deferred(_object, _bevel)


func _attach_bevel(host: Node, bevel: Node) -> void:
	# Deferred: the host may still be busy setting up its children in _ready.
	if not is_instance_valid(host) or not is_instance_valid(bevel) or host != _object:
		return
	if bevel.get_parent() == host:
		return
	if bevel.get_parent() != null:
		bevel.get_parent().remove_child(bevel)
	# INTERNAL_MODE_BACK = last in the child list = drawn on top of the object,
	# and never saved into the scene file.
	host.add_child(bevel, false, Node.INTERNAL_MODE_BACK)
	_apply()


func _free_bevel() -> void:
	if is_instance_valid(_bevel):
		_bevel.queue_free()
	_bevel = null


# ----------------------------------------------------------------------------
# Layout + shader parameters
# ----------------------------------------------------------------------------

func _silhouette() -> Texture2D:
	return source_texture if source_texture != null else _object.texture


func _layout() -> void:
	if not is_instance_valid(_object):
		return
	# Room for the largest shadow (offset + blur at max elevation), the slab sweep
	# (side + extra shadow length) and the contact shadow.
	_margin = ceil((light_offset.length() + blur) * max_elevation \
		+ object_thickness + (object_thickness + stack_rise) * thickness_shadow_length \
		+ contact_radius + 2.0)

	# Our position lives in our parent's space. If the source IS the parent its
	# origin is (0, 0) there; if it's a sibling, it is wherever it sits.
	var origin := Vector2.ZERO if _object == get_parent() else _object.position
	position = origin - Vector2(_margin, _margin)
	size = _object.size + Vector2(_margin, _margin) * 2.0
	# Rotate/scale around the same point as the object does.
	pivot_offset = _object.pivot_offset + Vector2(_margin, _margin)
	texture = _silhouette()
	if is_instance_valid(_bevel):
		_bevel.texture = _silhouette()

	_last_pos = _object.position
	_last_size = _object.size
	_apply()


func _apply() -> void:
	var mat := material as ShaderMaterial
	if mat == null or not is_instance_valid(_object):
		return
	var e := clampf(elevation, 0.0, max_elevation)

	# World-space light/camera -> the object's local space, so they don't spin with the object.
	var w2l: float = -_object.get_global_transform().get_rotation() if keep_light_direction else 0.0

	var light_dir := light_offset.normalized() if light_offset.length() > 0.001 else Vector2(0.0, 1.0)
	var shadow_dir := light_dir.rotated(w2l)
	# Elevation lifts the shadow away from the object; the object's height stretches it along the light.
	var off := (light_offset * e).rotated(w2l)

	var ext_dir := extrude_direction.normalized() if extrude_direction.length() > 0.001 else Vector2(0.0, 1.0)
	ext_dir = ext_dir.rotated(w2l)

	var sc := shadow_color
	var can_cast_shadow: bool = casts_shadow
	if hide_shadow_when_flipping and _flipping:
		can_cast_shadow = false
	
	if not can_cast_shadow:
		sc.a = 0.0
	var contact := contact_shadow if can_cast_shadow else 0.0
	contact /= (1.0 + e * 1.5) # the contact shadow vanishes as the object lifts off

	mat.set_shader_parameter("object_size", _object.size)
	mat.set_shader_parameter("margin", _margin)
	# Shadow
	mat.set_shader_parameter("shadow_color", sc)
	mat.set_shader_parameter("shadow_offset", off)
	mat.set_shader_parameter("shadow_blur", blur * e)
	mat.set_shader_parameter("shadow_dir", shadow_dir)
	mat.set_shader_parameter("shadow_length", (object_thickness + stack_rise) * thickness_shadow_length)
	mat.set_shader_parameter("shadow_strength", strength)
	mat.set_shader_parameter("contact_strength", contact)
	mat.set_shader_parameter("contact_radius", contact_radius)
	# Side
	mat.set_shader_parameter("object_thickness", object_thickness)
	mat.set_shader_parameter("extrude_dir", ext_dir)
	mat.set_shader_parameter("side_visible", 1.0 if show_side else 0.0)
	mat.set_shader_parameter("side_darkness", side_darkness)

	# Bevel overlay (same light as the shadow)
	if is_instance_valid(_bevel):
		var bm := _bevel.material as ShaderMaterial
		if bm != null:
			bm.set_shader_parameter("object_size", _object.size)
			bm.set_shader_parameter("bevel_width", bevel_width)
			bm.set_shader_parameter("bevel_highlight", bevel_highlight)
			bm.set_shader_parameter("bevel_shadow", bevel_shadow)
			bm.set_shader_parameter("bevel_sharpness", bevel_sharpness)
			bm.set_shader_parameter("highlight_color", bevel_highlight_color)
			bm.set_shader_parameter("shade_color", bevel_shade_color)
			bm.set_shader_parameter("light_dir", shadow_dir)
