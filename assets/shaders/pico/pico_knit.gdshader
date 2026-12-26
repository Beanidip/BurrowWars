shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Knitted wool: thick yarn in rows of little Vs.
#include "pico_common.gdshaderinc"

uniform float stitch = 0.19;

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	float u = fract(p.x / stitch) - 0.5;
	float v = p.y / (stitch * 0.82) - abs(u) * 1.25;
	float f = fract(v);
	float yarn = sin(f * 3.1416) * smoothstep(0.0, 0.10, abs(u)) * smoothstep(0.5, 0.42, abs(u));
	float ply = 0.5 + 0.5 * sin((p.x * sign(u) * 0.6 + p.y) * 150.0);
	float n = seen(p, 0.05);
	float shade = hash(vec2(floor(p.x / stitch), floor(v)));
	vec3 wool = mix(c, vec3(luma(c)), 0.06) * (0.94 + 0.12 * shade);
	c = mix(wool * 0.34, wool * 1.12 + 0.03, smoothstep(0.05, 0.8, yarn)) * (1.0 - 0.18 * ply * n);
	PICO_OUT(c)
}
