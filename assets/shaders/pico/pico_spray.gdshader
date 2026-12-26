shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Spray paint on cardboard: sprayed on through a stencil, thick in the middle
// and thinning out in specks to bare board at the edges, then cut out wide.
#include "pico_common.gdshaderinc"

uniform float wear = 1.0;

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	vec3 box = kraft * (1.0 + 0.10 * sin(p.x * 60.0)) * (0.9 + 0.2 * noise(p * vec2(30.0, 8.0)));
	float k = smoothstep(0.02, 0.17, e / max(wear, 0.6) + (noise(p * 6.0) - 0.5) * 0.12);
	float speck = hash(floor(p * 48.0));
	float on = smoothstep(speck * 0.75, speck * 0.75 + 0.25, k * 1.08);
	vec3 paint = mix(vec3(luma(c)), c, 1.2) * (0.92 + 0.12 * noise(p * 9.0));
	c = mix(box * 1.05, paint, clamp(on, 0.0, 1.0));
	PICO_OUT(c)
}
