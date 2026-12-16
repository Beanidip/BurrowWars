shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// Gizmo paths (GizmoArcView): rainbow chalk stripes, drawn like the Menagerie's
// chalk routes (chalk.gdshader): short hand-drawn dashes with dusty grain and
// soft rounded ends. Depth-tested, so a path behind a wall stays hidden.
// UV runs along (x) and across (y) each stroke. UV2.x is where the stroke
// sits on its path (0 at the gizmo, 1 where things land: red -> violet, so
// the colour shows which way things go); 2 or more means "use COLOR's own
// colour" (the cheese dot). UV2.y is a random number per stroke.
// COLOR.a is how strong the stroke is (bright while placing, soft otherwise).
// `drift` slides the rainbow slowly along the path (0.1 Hz at most; 0 on Potato).
uniform float drift = 0.1;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec3 hue(float h) {
	vec3 k = clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
	return k;
}

void fragment() {
	float seed = UV2.y * 57.0;
	// the same dusty, uneven stroke as the Menagerie chalk
	float g = hash12(floor(UV * vec2(26.0, 6.0)) + seed);
	float g2 = hash12(floor(UV * vec2(9.0, 3.0)) + seed * 1.7);
	float edge = smoothstep(0.0, 0.24, UV.y) * smoothstep(1.0, 0.76, UV.y) * smoothstep(0.0, 0.1, UV.x) * smoothstep(1.0, 0.9, UV.x);
	vec3 rainbow = mix(hue(UV2.x * 0.8 - TIME * drift), vec3(1.0), 0.18);   // pastel chalk, not neon
	ALBEDO = mix(rainbow, COLOR.rgb, step(1.5, UV2.x));
	ALPHA = COLOR.a * edge * (0.5 + 0.35 * g + 0.15 * g2);
}
