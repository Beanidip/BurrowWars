shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Gold foil: every edge pressed with a broad band of foil that catches the
// light as it turns.
#include "pico_common.gdshaderinc"

uniform float wear = 1.0;

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	float w = 0.085 * max(wear, 0.7);
	float t = along(e) * 2.2 + dot(normalize(VERTEX), vec3(7.0, 5.0, 0.0)) + noise(p * 9.0) * 0.5;
	float shine = pow(0.5 + 0.5 * sin(t * 2.2), 2.0);
	vec3 foil = mix(vec3(0.50, 0.29, 0.05), vec3(1.0, 0.80, 0.30), shine);
	foil = mix(foil, vec3(1.0, 0.97, 0.80), smoothstep(0.80, 0.98, shine));
	foil *= mix(0.55, 1.0, smoothstep(0.0, 0.016, e)) * mix(0.6, 1.0, smoothstep(w, w - 0.014, e));
	c = detail > 0.5 ? fibres(c, p) : c;
	c *= mix(0.55, 1.0, smoothstep(w, w + 0.045, e));
	float on = 1.0 - smoothstep(w - 0.003, w + 0.003, e);
	c = mix(c, foil, on);
	EMISSION = foil * on * shine * 0.45;
	PICO_OUT(c)
}
