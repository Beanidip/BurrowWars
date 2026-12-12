shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// Gizmo paths (GizmoArcView): rainbow chalk ribbons. Depth-tested, so a path
// behind a wall stays hidden behind it. UV.x runs along the path (0 at the
// gizmo, 1 where it lands: red -> violet, so the colour shows which way
// things go); UV.y runs across the ribbon. UV2.x 1: use COLOR's own colour
// (the cheese dot) instead of the rainbow; UV2.y: a random number per stroke.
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
	// chalky, uneven stroke: grain along it, soft edges across it
	float g = hash12(floor(UV * vec2(90.0, 5.0)) + seed);
	float g2 = hash12(floor(UV * vec2(30.0, 3.0)) + seed * 1.3);
	float edge = smoothstep(0.0, 0.2, UV.y) * smoothstep(1.0, 0.8, UV.y);
	vec3 rainbow = mix(hue(UV.x * 0.8 - TIME * drift), vec3(1.0), 0.18);   // pastel chalk, not neon
	ALBEDO = mix(rainbow, COLOR.rgb, step(0.5, UV2.x));
	ALPHA = COLOR.a * edge * (0.55 + 0.3 * g + 0.15 * g2);
}
