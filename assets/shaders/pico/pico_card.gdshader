shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Construction paper: what the mallet, the machines and the pickups are made
// of (paper_card.gdshader), with Beani's picture printed on it. Fibres, each
// face its own sheet, a thin dark cut line and a worn, paler band inside it.
#include "pico_common.gdshaderinc"

uniform float saturation = 1.12;

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float e = edge();
	c *= 0.93 + 0.1 * hash(floor(face.xy * 3.0 + face.z * 7.0 + 0.5));
	if (detail > 0.5) {
		c = fibres(c, sheet());
	}
	float worn = smoothstep(0.018, 0.034, e) * (1.0 - smoothstep(0.04, 0.085, e));
	c = mix(c, c * 1.2 + 0.05, worn * 0.8);
	c *= mix(0.45, 1.0, smoothstep(0.0, 0.02, e));
	c = mix(vec3(luma(c)), c, saturation);
	PICO_OUT(c)
}
