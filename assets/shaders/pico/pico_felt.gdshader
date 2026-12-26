shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Felt: soft wool with a rounded edge, sewn together with thick pale thread.
#include "pico_common.gdshaderinc"

uniform float seam = 0.075;      // how far in the thread runs

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	float fuzz = noise(p * 38.0) * 0.5 + noise(turned(p, 0.9) * vec2(90.0, 26.0)) * 0.5;
	c = mix(c, vec3(luma(c)), 0.10);
	c *= 0.76 + 0.42 * mix(0.5, fuzz, seen(p, 0.03));
	c *= 0.62 + 0.38 * smoothstep(0.0, 0.05, e);           // (rounded over at the edge)
	float a = along(e) / 0.155;
	float dash = abs(fract(a) - 0.5) * 0.155;
	float d = length(vec2(max(dash - 0.040, 0.0), e - seam));   // one stitch
	c *= 1.0 - 0.45 * (1.0 - smoothstep(0.016, 0.042, d));    // (it pulls the wool in)
	vec3 thread = cream * (0.88 + 0.16 * sin((dash + e) * 150.0));
	c = mix(thread, c, smoothstep(0.012, 0.017, d));
	PICO_OUT(c)
}
