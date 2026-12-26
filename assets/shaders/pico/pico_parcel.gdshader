shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Taped to a box: the picture cut out and stuck to brown board with a piece
// of pale masking tape over every corner.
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
	float s = 9.0;                                      // the second nearest edge
	for (int i = 0; i < 4; i++) {
		if (e0[i] > e + 0.0001) { s = min(s, e0[i]); }
		if (e1[i] > e + 0.0001) { s = min(s, e1[i]); }
	}
	float w = 0.075 * max(wear, 0.6);
	c = detail > 0.5 ? fibres(c, p) : c;
	c = mix(cream, c, smoothstep(w + 0.012, w + 0.020, e));
	box *= mix(1.0, 0.55, smoothstep(w - 0.045, w, e));       // (the sheet's shadow)
	c = mix(box * 1.08, c, smoothstep(w - 0.003, w + 0.003, e));
	float t = abs(e + s - 0.235) - 0.058;
	c *= mix(0.6, 1.0, smoothstep(0.0, 0.03, abs(t) + step(t, 0.0)));
	vec3 tape = mix(vec3(0.96, 0.89, 0.66), c, 0.14) * (0.94 + 0.10 * noise(vec2((e - s) * 6.0, (e + s) * 70.0)));
	c = mix(tape, c, smoothstep(-0.003, 0.003, t));
	PICO_OUT(c)
}
