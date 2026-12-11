shader_type canvas_item;
// Object3DRenderer - BEVEL pass (drawn ON TOP of the object, same rect, same texture).
//
// Builds a cheap height field from the silhouette: the blurred alpha is ~0.5 on the
// edge and 1.0 deeper than `bevel_width`. Its gradient gives an edge normal, which is
// lit by the same light as the shadow: edges facing the light get a highlight, edges
// facing away get darkened.

#include "res://BoardGameEngine/Resources/shaders/object_3d_flip.gdshaderinc"

const int N = 8; // samples per ring (two rings)

uniform vec2 object_size = vec2(100.0);
uniform float bevel_width = 3.0;       // px
uniform float bevel_highlight = 0.55;
uniform float bevel_shadow = 0.4;
uniform float bevel_sharpness = 1.5;   // >1 = tighter rim
uniform vec4 highlight_color : source_color = vec4(1.0);
uniform vec4 shade_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec2 light_dir = vec2(0.5, 0.86); // local-space direction light TRAVELS (same as shadow_dir)

float alpha_at(sampler2D tex, vec2 uv) {
	vec2 d = min(uv, vec2(1.0) - uv) * object_size;
	float inside = clamp(min(d.x, d.y) + 0.5, 0.0, 1.0);
	if (inside <= 0.0) {
		return 0.0;
	}
	return texture(tex, clamp(uv, vec2(0.0), vec2(1.0))).a * inside;
}

void fragment() {
	vec2 uv = UV;
	vec2 ld = light_dir;
	bool on_face = true;

	if (flip_angle != 0.0) {
		on_face = flip_face_uv(UV, object_size, uv);
	}

	COLOR = vec4(0.0);
	float a0 = on_face ? texture(TEXTURE, uv).a : 0.0;

	if (a0 >= 0.005 && bevel_width >= 0.1) {
		vec2 px = 1.0 / object_size;
		float sum = a0;
		vec2 g = vec2(0.0);
		for (int r = 0; r < 2; r++) {
			float rad = bevel_width * (r == 0 ? 1.0 : 0.5);
			float off = r == 0 ? 0.0 : PI / float(N);
			for (int i = 0; i < N; i++) {
				float ang = TAU * float(i) / float(N) + off;
				vec2 d = vec2(cos(ang), sin(ang));
				float a = alpha_at(TEXTURE, uv + d * rad * px);
				sum += a;
				g += d * a;
			}
		}

		float m = sum / float(1 + 2 * N);
		float prox = pow(clamp((1.0 - m) * 2.0, 0.0, 1.0), bevel_sharpness);

		vec2 gr = g / float(2 * N);
		float glen = length(gr);
		vec2 nrm = glen > 0.001 ? -gr / glen : vec2(0.0);

		float lit = dot(nrm, -normalize(ld));
		vec3 rgb = lit >= 0.0 ? highlight_color.rgb : shade_color.rgb;
		float strength = lit >= 0.0 ? lit * bevel_highlight : -lit * bevel_shadow;

		COLOR = vec4(rgb, clamp(strength * prox * a0, 0.0, 1.0));
	}
}
