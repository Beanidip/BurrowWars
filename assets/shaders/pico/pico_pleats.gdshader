shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Accordion: folded back and forth like a paper fan, one side of each fold in
// the light and the other in shade.
#include "pico_common.gdshaderinc"

uniform float pleat = 0.19;

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	float f = fract(p.x / pleat + 0.25);
	float lit = step(f, 0.5);
	float across = abs(f - 0.5) * 2.0;
	c *= mix(0.56, 1.10, lit) * (0.94 + 0.12 * across);
	c += lit * 0.05;
	float crease = min(abs(f - 0.5), min(f, 1.0 - f)) * pleat;
	float peak = step(0.25, abs(f - 0.5));
	c = mix(mix(c * 0.6, cream, peak), c, smoothstep(0.006, 0.014, crease));
	c = mix(cream, c, smoothstep(0.012, 0.022, e));
	PICO_OUT(c)
}
