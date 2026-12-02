shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// A stage flat in the papercraft backdrop (PaperBackdrop): a long strip of
// painted card standing round the island, its top edge cut to a skyline.
// Each ring of flats is its own colour and distance, so moving the camera
// slides them past each other (real parallax, not a painted sky).
//   UV.x  distance along the ring (world units)
//   UV.y  height above the sea
//   UV2.x the skyline height at this point (where the card's top edge is)
//   UV2.y the tallest peak near here (for snow caps on mountains)

uniform vec3 paper_color = vec3(0.45, 0.66, 0.38);
uniform vec3 shade_color = vec3(0.34, 0.52, 0.30);
uniform float snow = 0.0;          // 1: mountain flats get white paper snow caps
uniform float stripes = 0.0;       // painted field stripes on near hills
uniform float haze = 0.1;          // how far back this ring stands: mixed toward the sky's horizon colour
uniform vec3 haze_color = vec3(0.66, 0.80, 0.94);

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float x = UV.x;
	float y = UV.y;
	float top = UV2.x;
	float peak = UV2.y;
	float from_top = top - y;
	// soft folds: the flat is a sheet scored into panels, alternately facing the light
	float panel = step(0.5, fract(x / 9.0 + 0.13 * sin(x * 0.05)));
	vec3 col = mix(shade_color, paper_color, 0.55 + 0.45 * panel);
	col *= 0.94 + 0.08 * vnoise(vec2(x * 0.08, y * 0.2));             // brushed poster paint
	if (stripes > 0.5) col *= 0.95 + 0.06 * step(0.5, fract(y * 0.25 + 0.3 * sin(x * 0.07)));
	if (snow > 0.5 && peak > 30.0) {
		float cap = 0.24 * peak + 1.6 * sin(x * 1.3) + 1.0 * sin(x * 2.9);   // a hand-cut zigzag snow line
		if (from_top < cap) col = vec3(0.96, 0.96, 0.98) * (0.9 + 0.1 * panel);
	}
	// darker toward the sea (the flat's foot is in shadow), a cut kraft edge on top
	col *= 0.78 + 0.22 * smoothstep(0.0, 12.0, y);
	col = mix(col, vec3(0.82, 0.66, 0.46), 1.0 - smoothstep(0.18, 0.32, from_top));
	col *= 1.0 - 0.35 * (1.0 - smoothstep(0.0, 0.08, from_top));
	ALBEDO = mix(col, haze_color, haze);
}
