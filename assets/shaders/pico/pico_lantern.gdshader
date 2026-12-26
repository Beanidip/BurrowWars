shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Paper lantern: thin paper on hoops of cane, with a light inside.
#include "pico_common.gdshaderinc"

uniform float hoop = 0.21;

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	float f = abs(fract(p.y / hoop + 0.5) - 0.5) * 2.0;     // 0 on a hoop, 1 between two
	float bulge = smoothstep(0.0, 0.9, f);
	vec3 bright = mix(vec3(luma(c)), c, 1.15);
	float inside = smoothstep(0.0, 0.42, e);
	vec3 light = bright * (0.34 + 0.72 * inside * bulge) + vec3(1.0, 0.62, 0.22) * 0.20 * inside * bulge;
	vec3 cane = kraft * 0.42;
	float frame = min(1.0, 1.0 - smoothstep(0.10, 0.17, f) + 1.0 - smoothstep(0.036, 0.046, e));
	c = mix(bright * 0.42, cane * 0.6, frame);
	EMISSION = light * (1.0 - frame);
	c = unlit ? mix(light, cane, frame) : c;
	PICO_OUT(c)
}
