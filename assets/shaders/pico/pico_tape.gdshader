shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Taped together: striped paper tape folded over every edge, a little see
// through, in the model's own colours, so a shield's team still shows.
#include "pico_common.gdshaderinc"

uniform float width = 0.105;
uniform float wear = 1.0;        // less of it on a model with thin parts (the shield)

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	c = detail > 0.5 ? fibres(c, p) : c;
	float w = width * max(wear, 0.8);
	float a = along(e);
	float cut = w + 0.003 * sin(a * 60.0);
	c *= 1.0 - 0.38 * (1.0 - smoothstep(cut, cut + 0.045, e));   // (its shadow)
	vec3 deep = texture(tex, UV).rgb;
	float stripe = smoothstep(-0.10, 0.10, sin((a + e) * 6.2832 / 0.125));
	vec3 tape = mix(cream * 1.02, mix(deep, deep * deep, 0.35), stripe);
	tape *= 0.93 + 0.1 * noise(vec2(a * 9.0, e * 60.0));
	tape = mix(tape, vec3(1.0, 0.98, 0.93), (1.0 - smoothstep(0.006, 0.014, abs(e - cut + 0.012))) * 0.7);
	c = mix(tape, c, smoothstep(cut - 0.004, cut + 0.004, e));
	PICO_OUT(c)
}
