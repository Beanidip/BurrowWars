shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// Chalk Pathing (ChalkView): hand-drawn chalk dashes lying just above the
// floor. COLOR is the chalk (cream, gold over a trap, red for a breach);
// UV runs along (x) and across (y) each stroke; UV2 is a random pair per
// stroke. `fade` 0 -> 1 blows the chalk away like dust: it lifts, scatters
// and thins out.
uniform float fade : hint_range(0.0, 1.0) = 0.0;

varying float seed;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	vec2 r = UV2;
	float f = fade * fade;
	VERTEX += vec3((r.x - 0.5) * 2.4, 0.9 + 0.8 * r.y, (r.y - 0.5) * 2.4) * f;
	seed = r.x * 37.0 + r.y * 91.0;
}

void fragment() {
	// dusty, uneven stroke: coarse grain along it, soft rounded edges
	float g = hash12(floor(UV * vec2(26.0, 6.0)) + seed);
	float g2 = hash12(floor(UV * vec2(9.0, 3.0)) + seed * 1.7);
	float edge = smoothstep(0.0, 0.24, UV.y) * smoothstep(1.0, 0.76, UV.y) * smoothstep(0.0, 0.1, UV.x) * smoothstep(1.0, 0.9, UV.x);
	float a = COLOR.a * edge * (0.5 + 0.35 * g + 0.15 * g2) * (1.0 - fade);
	ALBEDO = COLOR.rgb;
	ALPHA = a;
}
