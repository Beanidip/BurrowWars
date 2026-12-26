shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Postage stamp: a pale margin with a printed frame, and a row of little
// bites all the way round (pico_rim, kind 1).
#include "pico_common.gdshaderinc"

uniform float wear = 1.0;

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	float w = max(wear, 0.7);
	vec3 ink = c * 0.45;
	c = detail > 0.5 ? fibres(c, p) : c;
	c = mix(ink, c, smoothstep(0.066 * w, 0.072 * w, e));
	c = mix(cream, c, smoothstep(0.040 * w, 0.046 * w, e));
	PICO_OUT(c)
}
