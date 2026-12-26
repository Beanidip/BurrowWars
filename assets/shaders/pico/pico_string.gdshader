shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Parcel and string: wrapped in paper and tied criss-cross with thick
// red and white string.
#include "pico_common.gdshaderinc"

uniform float net = 0.92;

void vertex() {
	PICO_VERTEX
}

vec2 cord(float across, float run) {
	// how much string is here (x) and its red stripe (y)
	float d = abs(fract(across / net + 0.5) - 0.5) * net;
	return vec2(d, smoothstep(-0.25, 0.25, sin((run + across) * 62.0)));
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	c = detail > 0.5 ? fibres(c, p) : c;
	vec2 one = cord((at.x + at.y) * 0.7071, (at.x - at.y) * 0.7071 + at.z);
	vec2 two = cord((at.x - at.y) * 0.7071, (at.x + at.y) * 0.7071 + at.z);
	vec2 top = one.x < two.x ? one : two;
	float w = 0.042;
	c *= mix(0.52, 1.0, smoothstep(w, w + 0.05, top.x));
	vec3 yarn = mix(cream * 1.03, vec3(0.80, 0.13, 0.15), top.y) * (1.0 - 0.4 * smoothstep(0.35, 1.0, top.x / w));
	c = mix(yarn, c, smoothstep(w - 0.004, w + 0.004, top.x));
	PICO_OUT(c)
}
