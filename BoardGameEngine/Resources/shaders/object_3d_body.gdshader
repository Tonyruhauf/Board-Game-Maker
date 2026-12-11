shader_type canvas_item;
// Object3DRenderer - BODY pass (drawn BEHIND the object).
// Draws, back to front:  soft drop shadow -> contact shadow -> extruded side.
//
// The node's rect is the object's rect grown by `margin` on every side, with the
// texture stretched over the whole rect, so UV is remapped to object-local pixels.

#include "res://BoardGameEngine/Resources/shaders/object_3d_flip.gdshaderinc"

const int BLUR_TAPS = 12;
const int MAX_SIDE_STEPS = 40;

uniform vec2 object_size = vec2(100.0);
uniform float margin = 0.0;

// --- Shadow ---------------------------------------------------------------
uniform vec4 shadow_color : source_color = vec4(0.0, 0.0, 0.0, 0.45);
uniform vec2 shadow_offset = vec2(0.0);   // local space, px (already includes elevation + slab length)
uniform float shadow_blur = 0.0;          // px
uniform float shadow_strength = 1.0;
uniform vec2 shadow_dir = vec2(0.5, 0.86); // local-space direction the shadow falls toward
uniform float shadow_length = 0.0;         // px the footprint is stretched along shadow_dir (height * factor)
uniform float contact_strength = 0.5;
uniform float contact_radius = 3.0;

// --- Body / side ----------------------------------------------------------
uniform float object_thickness = 4.0;
uniform vec2 extrude_dir = vec2(0.0, 1.0); // local-space direction the side is seen in
uniform float side_visible = 1.0;
uniform float side_darkness = 0.4;         // the side = the object's edge colour, darkened by this much

// Alpha of the object's silhouette at an object-local pixel position.
// Outside the object rect it is 0 (anti-aliased on the border).
float alpha_at(sampler2D tex, vec2 px) {
	vec2 d = min(px, object_size - px);
	float inside = clamp(min(d.x, d.y) + 0.5, 0.0, 1.0);
	if (inside <= 0.0) {
		return 0.0;
	}
	return texture(tex, clamp(px / object_size, vec2(0.0), vec2(1.0))).a * inside;
}

// Shadow of the body ON THE TABLE: the footprint (the bottom face, which sits
// extrude_dir * thickness away from the top face) stretched along the light direction.
// The shadow stays anchored to the base of the object, whatever its height.
float shadow_shape(sampler2D tex, vec2 px) {
	vec2 foot = px - extrude_dir * object_thickness;
	float a = alpha_at(tex, foot);
	if (shadow_length > 0.5) {
		int nj = int(clamp(ceil(shadow_length / 4.0), 1.0, 6.0));
		for (int j = 1; j <= 6; j++) {
			if (j > nj) {
				break;
			}
			a = max(a, alpha_at(tex, foot - shadow_dir * (shadow_length * float(j) / float(nj))));
		}
	}
	return a;
}

vec2 vogel(int i, int n, float phi) {
	float r = sqrt((float(i) + 0.5) / float(n));
	float th = float(i) * 2.39996323 + phi;
	return r * vec2(cos(th), sin(th));
}

void fragment() {
	vec2 node_size = object_size + vec2(2.0 * margin);
	vec2 lp = UV * node_size - vec2(margin); // object-local pixel position
	
	vec2 ctr = object_size * 0.5;
	float flip_c = cos(flip_angle);
	vec2 sp = lp;
	if (flip_angle != 0.0) {
		float k = flip_shrink(object_size.x / object_size.y);
		sp = (lp - ctr) / k + ctr;
		sp.x = (sp.x - ctr.x) / max(abs(flip_c), 0.02) + ctr.x;   // shadow narrows with the card
	}

	// Per-pixel rotation of the blur kernel (stuck to the object) hides banding.
	float phi = fract(sin(dot(floor(lp), vec2(12.9898, 78.233))) * 43758.5453) * TAU;

	// ---------------- Soft drop shadow ----------------
	float sh_a = 0.0;
	if (shadow_color.a * shadow_strength > 0.001) {
		vec2 c = sp - shadow_offset;
		float m = 0.0;
		if (shadow_blur < 0.75) {
			m = shadow_shape(TEXTURE, c);
		} else {
			for (int i = 0; i < BLUR_TAPS; i++) {
				m += shadow_shape(TEXTURE, c + vogel(i, BLUR_TAPS, phi) * shadow_blur);
			}
			m /= float(BLUR_TAPS);
		}
		sh_a = m * shadow_color.a * shadow_strength;
	}

	// ---------------- Contact shadow under the bottom face ----------------
	if (contact_strength > 0.001) {
		vec2 c = sp - extrude_dir * object_thickness; // footprint of the bottom face
		float m = alpha_at(TEXTURE, c);
		for (int i = 0; i < 6; i++) {
			float ang = TAU * float(i) / 6.0 + phi;
			m += alpha_at(TEXTURE, c + vec2(cos(ang), sin(ang)) * contact_radius);
		}
		m /= 7.0;
		float ca = clamp(m * contact_strength, 0.0, 1.0);
		sh_a = 1.0 - (1.0 - sh_a) * (1.0 - ca);
	}

	// ---------------- Extruded side ----------------
	// True extrusion: the object's edge pixels are smeared along extrude_dir, so the
	// side automatically has the object's own colours, uniformly darkened.
	vec4 side = vec4(0.0);
	if (flip_angle != 0.0) {
		if (side_visible > 0.5 && object_thickness > 0.05) {
			float t_u = object_thickness / object_size.y;
			float sgn = flip_c >= 0.0 ? 1.0 : -1.0;
			int n = int(clamp(ceil(object_thickness), 2.0, float(MAX_SIDE_STEPS)));
			vec2 hit = vec2(0.0);
			float hit_a = 0.0;
			int hit_i = -1;
			// Walk from the camera-facing plane to the far plane; the first hit is what we see.
			for (int i = 0; i <= MAX_SIDE_STEPS; i++) {
				if (i > n) { break; }
				float f = float(i) / float(n);
				float h = sgn * t_u * (0.5 - f);
				// Same oblique offset as the rest-state extrusion, so the bottom edge stays visible.
				vec2 spx = lp - extrude_dir * object_thickness * f;
				vec2 px;
				if (!flip_unproject(spx, object_size, h, px)) { continue; }
				float a = alpha_at(TEXTURE, px);
				if (a > 0.5) { hit = px; hit_a = a; hit_i = i; break; }
			}
			// A hit on the first plane is the face itself, which the object draws.
			if (hit_i > 0) {
				vec2 cp = clamp(hit, vec2(1.5), object_size - vec2(1.5));
				vec3 rgb = texture(TEXTURE, cp / object_size).rgb;
				side = vec4(rgb * (1.0 - side_darkness), hit_a);
			}
		}
	} else if (side_visible > 0.5 && object_thickness > 0.05) {
		int n = int(clamp(ceil(object_thickness / 1.5), 1.0, float(MAX_SIDE_STEPS)));
		float best_a = 0.0;
		vec2 hit = lp;
		// March from the pixel back toward the silhouette; the nearest hit is the
		// edge pixel this part of the side is extruded from.
		for (int i = 0; i <= MAX_SIDE_STEPS; i++) {
			if (i > n) {
				break;
			}
			float k = object_thickness * float(i) / float(n);
			vec2 sp = lp - extrude_dir * k;
			float a = alpha_at(TEXTURE, sp);
			if (a > best_a + 0.001) {
				best_a = a;
				hit = sp;
			}
			if (a > 0.98) {
				break;
			}
		}
		
		if (best_a > 0.0) {
			// Sample a little inside the silhouette to avoid bleeding from transparent texels.
			vec2 cp = hit - extrude_dir * 1.5;
			vec3 edge_rgb = texture(TEXTURE, clamp(cp / object_size, vec2(0.0), vec2(1.0))).rgb;
			side = vec4(edge_rgb * (1.0 - side_darkness), best_a);
		}
	}
	
	
	// ---------------- Composite: side over shadow ----------------
	vec4 shadow = vec4(shadow_color.rgb, sh_a);
	float out_a = side.a + shadow.a * (1.0 - side.a);
	vec3 out_rgb = (side.rgb * side.a + shadow.rgb * shadow.a * (1.0 - side.a)) / max(out_a, 0.00001);
	COLOR = vec4(out_rgb, out_a);
}
