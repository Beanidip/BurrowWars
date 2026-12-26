shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Poster paint on cardboard: visible brush strokes, thin at their ends so
// the brown board shows, and bare board where the edges have been handled.
#include "pico_common.gdshaderinc"

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	vec3 c = texture(tex, UV).rgb;
	float e = edge();
	vec3 board = kraft * (0.9 + 0.2 * noise(p * 30.0));
	float stroke = noise(vec2(p.x * 3.2 + noise(p * 3.0) * 0.8, p.y * 46.0));
	float load_ = noise(vec2(p.x * 2.1, p.y * 9.0) + 9.0);
	c *= 0.82 + 0.34 * stroke;
	float bare = smoothstep(0.66, 0.84, stroke * 0.55 + load_ * 0.6);
	bare = max(bare, 1.0 - smoothstep(0.012, 0.05, e + (stroke - 0.5) * 0.05));
	c = mix(c, board, bare * mix(0.4, 0.8, detail));
	PICO_OUT(c)
}
