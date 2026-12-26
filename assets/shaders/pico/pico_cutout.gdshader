shader_type spatial;
render_mode cull_back, specular_disabled;
// Cut-out: flat paint in two tones, light and shade, with a pale paper edge
// round the whole thing (the outline) like the rats have.
#include "pico_common.gdshaderinc"

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float e = edge();
	c = mix(c * 0.55, c, smoothstep(0.004, 0.014, e));     // a pencil line on every fold
	PICO_OUT(c)
}

void light() {
	float lit = smoothstep(0.12, 0.2, dot(NORMAL, LIGHT) * ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR * mix(0.12, 0.62, lit) / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
}
