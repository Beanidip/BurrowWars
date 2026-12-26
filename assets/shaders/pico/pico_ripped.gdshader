shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Ripped from a box: torn off in one go, white paper and brown board sticking
// out in ragged layers (pico_rim, kind 2).
#include "pico_common.gdshaderinc"

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	float rag = noise(p * 11.0) * 0.07 + noise(p * 38.0) * 0.025;
	c = detail > 0.5 ? fibres(c, p) : c;
	c = mix(cream * (0.92 + 0.12 * noise(p * 70.0)), c, smoothstep(0.0, 0.008, e - rag + 0.012));
	PICO_OUT(c)
}
