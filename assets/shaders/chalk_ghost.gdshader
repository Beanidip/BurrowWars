shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, blend_mix;
// Chalk Pathing's see-through marks: the faint dotted line and tunnel-mouth
// arrows drawn at the surface over an underground route, seen through the
// ground. Same stroke as chalk.gdshader, drawn over everything.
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
	float g = hash12(floor(UV * vec2(8.0, 4.0)) + seed);
	float edge = smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.7, UV.y) * smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x);
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * edge * (0.6 + 0.4 * g) * (1.0 - fade);
}
