shader_type canvas_item;
#include "res://BoardGameEngine/Resources/shaders/object_3d_flip.gdshaderinc"

uniform vec2 object_size = vec2(100.0);
uniform float shade_amount : hint_range(0.0, 1.0) = 0.4;

void fragment() {
	vec2 uv;
	if (!flip_face_uv(UV, object_size, uv)) { discard; }
	COLOR = texture(TEXTURE, uv);
	COLOR.rgb *= 1.0 - shade_amount * abs(sin(flip_angle));
}
