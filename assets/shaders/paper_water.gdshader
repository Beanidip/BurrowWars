shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_opaque;

// See-through terrain (experimental papercraft): water is layered blue
// tissue paper with drawn ripples drifting over it; glass is cellophane.
// UV.x is ChunkMesher's paper code (19 water, 7 cellophane, 0 as given).

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float line_mask(float d, float w) {
	float aa = fwidth(d) + 0.002;
	return 1.0 - smoothstep(w, w + aa, d);
}

void fragment() {
	int code = int(UV.x + 0.5);
	vec3 col = COLOR.rgb;
	float a = COLOR.a;
	if (code == 19) {
		// two layers of tissue paper, one drifting over the other
		vec2 g = world_pos.xz + vec2(world_pos.y * 0.3);
		float w1 = sin(g.x * 1.7 + TIME * 0.8) * 0.5 + sin(g.y * 1.3 - TIME * 0.6) * 0.5;
		float layer = step(0.15, w1);
		col = mix(vec3(0.20, 0.46, 0.86), vec3(0.32, 0.62, 0.95), layer);
		// hand-drawn ripple strokes
		float r = fract(g.y * 1.4 + 0.35 * sin(g.x * 1.9 + TIME * 1.1) + TIME * 0.15);
		col = mix(col, vec3(0.86, 0.94, 1.0), 0.75 * line_mask(abs(r - 0.5), 0.025) * step(0.6, hash12(floor(g * 1.4))));
		a = 0.72;
	} else if (code == 7) {
		// cellophane: clear, with bright streaks
		float s = fract((world_pos.x + world_pos.y + world_pos.z) * 0.9);
		col = mix(col, vec3(1.0), 0.45 * line_mask(abs(s - 0.5), 0.05));
		a = max(a, 0.35);
	}
	ALBEDO = col;
	ALPHA = a;
}
