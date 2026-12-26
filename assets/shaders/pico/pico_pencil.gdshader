shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Pencil sketch: coloured in lightly on sketch paper, shaded with rows of
// hatching, and every edge drawn twice in a hurry.
#include "pico_common.gdshaderinc"

void vertex() {
	PICO_VERTEX
}

float hatch(vec2 p, float a, float step_, float amount) {
	vec2 q = turned(p, a);
	q.x += (noise(q * vec2(2.0, 3.0)) - 0.5) * 0.05;
	float d = abs(fract(q.x / step_) - 0.5) * 2.0;
	float broken = smoothstep(0.15, 0.45, noise(vec2(floor(q.x / step_) * 7.3, q.y * 4.0)) + 0.12);
	return (1.0 - smoothstep(amount, amount + 0.28, d)) * broken;
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	float dark = 1.0 - luma(c);
	float shade = clamp(0.36 - face.y * 0.32 + face.x * 0.2 + dark * 0.18, 0.0, 1.0);
	vec3 tint = mix(cream * 1.02, c, 0.90 + 0.10 * noise(p * vec2(50.0, 12.0)));
	float grain = 0.55 + 0.45 * noise(p * 70.0);
	float n = seen(p, 0.06);
	float g = hatch(p, 0.75, 0.075, 0.05 + shade * 0.22) * 0.5 * step(0.2, shade);
	g = max(g, hatch(p, -0.65, 0.1, 0.06) * 0.42 * smoothstep(0.42, 0.5, shade + (0.35 - e) * 0.35));
	float wob = (noise(at.xy * 4.0 + at.z * 6.0) - 0.5) * 0.05;
	g = max(g * grain * mix(0.6, 1.0, n), (1.0 - smoothstep(0.012, 0.026, abs(e - 0.016))) * 0.95);
	g = max(g, (1.0 - smoothstep(0.006, 0.018, abs(e - 0.075 - wob))) * 0.7);
	c = mix(tint, vec3(0.13, 0.13, 0.17), g);
	PICO_OUT(c)
}
