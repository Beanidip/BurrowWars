shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Misprint: the coloured inks slipped on the press, so blue and red stick out
// on either side (two pico_rim, shifted).
#include "pico_common.gdshaderinc"

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	vec2 slip = vec2(0.42, 0.18) / vec2(textureSize(tex, 0));
	vec3 l = texture(tex, UV - slip).rgb;
	vec3 r = texture(tex, UV + slip).rgb;
	c = mix(cream, vec3(l.r, c.g, r.b), 0.94);
	c *= 0.96 + 0.06 * noise(p * 40.0);
	PICO_OUT(c)
}
