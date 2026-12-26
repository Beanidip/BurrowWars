shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Panels on a box: every side is its own rounded piece of card, raised off a
// brown box that shows between them (the box is pico_core).
#include "pico_common.gdshaderinc"

uniform float lift = 0.036;
uniform float inset = 0.07;
uniform float wear = 1.0;

void vertex() {
	PICO_VERTEX
	VERTEX += NORMAL * lift * length(VERTEX) / max(length(CUSTOM2.xyz), 0.001);
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	float r = 0.09 * wear;
	vec4 a = max(vec4(r + inset * wear) - e0, 0.0);
	vec4 b = max(vec4(r + inset * wear) - e1, 0.0);
	float d = r - length(vec2(length(a), length(b)));   // how far in from the rounded side
	ALPHA = step(0.0, d);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	c = detail > 0.5 ? fibres(c, p) : c;
	c = mix(cream, c * 1.04, smoothstep(0.014, 0.022, d));
	PICO_OUT(c)
}
