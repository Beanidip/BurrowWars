shader_type spatial;
render_mode unshaded, cull_disabled;

// The sea round the island (experimental papercraft): strips of blue paper
// cut in waves, rocking gently, with white crests drawn on.

varying vec3 world_pos;

float line_mask(float d, float w) {
	float aa = fwidth(d) + 0.002;
	return 1.0 - smoothstep(w, w + aa, d);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 g = world_pos.xz;
	float rad = length(g - vec2(64.0)) * 0.12;
	float wave = rad + 0.35 * sin(atan(g.y - 64.0, g.x - 64.0) * 9.0 + TIME * 0.4) - TIME * 0.15;
	float band = fract(wave);
	vec3 deep = vec3(0.18, 0.40, 0.68);
	vec3 light = vec3(0.26, 0.52, 0.80);
	vec3 col = mix(deep, light, step(0.5, band));
	col = mix(col, vec3(0.88, 0.94, 0.98), line_mask(abs(band - 0.5), 0.03) * 0.8);
	col *= 1.0 - 0.18 * line_mask(min(band, 1.0 - band), 0.02);
	ALBEDO = col;
}
