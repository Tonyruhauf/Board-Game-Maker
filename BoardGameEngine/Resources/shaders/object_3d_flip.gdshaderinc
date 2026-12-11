uniform float flip_angle = 0.0;        // 0 = not flipping, otherwise 0..PI
uniform float flip_distance = 2.5;     // camera distance in card heights
uniform float flip_thickness = 0.0;    // thickness / card height

float flip_shrink(float aspect) {
	return 1.0 - (0.5 * aspect) * abs(sin(flip_angle)) / flip_distance;
}

// Height of the plane facing the camera (the front or back face of the slab).
float flip_face_h() {
	return (cos(flip_angle) >= 0.0 ? 0.5 : -0.5) * flip_thickness;
}

// Object-local screen pixel -> pixel on a card plane at height h (card-height units).
bool flip_unproject(vec2 screen_px, vec2 object_size, float h, out vec2 out_px) {
	out_px = vec2(0.0);
	float s = sin(flip_angle);
	float c = cos(flip_angle);
	float aspect = object_size.x / object_size.y;
	vec2 q = (screen_px - object_size * 0.5) / object_size.y / flip_shrink(aspect);

	float den = c * flip_distance + q.x * s;
	if (abs(den) < 0.00001) { return false; }
	float m = (c * flip_distance - h) / den;
	if (m <= 0.0) { return false; }

	float u = q.x * m * c + flip_distance * (1.0 - m) * s;
	float v = q.y * m;
	if (c < 0.0) { u = -u; }   // seeing the back: un-mirror
	out_px = vec2(u, v) * object_size.y + object_size * 0.5;
	return true;
}

// Same, for the visible face, returning UV and false when outside the card.
bool flip_face_uv(vec2 uv, vec2 object_size, out vec2 out_uv) {
	out_uv = vec2(0.0);
	vec2 px;
	if (!flip_unproject(uv * object_size, object_size, flip_face_h(), px)) { return false; }
	out_uv = px / object_size;
	return out_uv.x >= 0.0 && out_uv.y >= 0.0 && out_uv.x <= 1.0 && out_uv.y <= 1.0;
}
