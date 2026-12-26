shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Pinata: rows of fringed tissue paper, each hanging over the one below.
#include "pico_common.gdshaderinc"

uniform float row = 0.2;

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	float y = p.y / row + 40.0;
	float strip = floor(p.x / 0.052);
	float gap = abs(fract(p.x / 0.052) - 0.5);
	float id = floor(y);
	float f = y - id;                                   // 0 at the tips, 1 where it is glued
	float tip = 0.10 + 0.24 * hash(vec2(strip, id));
	float under = step(f, tip) + step(0.44, gap) * step(f, 0.72);
	id -= min(under, 1.0);
	f = under > 0.0 ? 1.0 : f;
	vec3 bright = mix(vec3(luma(c)), c, 1.15);
	vec3 paper = mod(id, 2.0) < 0.5 ? bright * 1.05 : mix(bright, cream, 0.46);
	paper *= mix(1.12, 0.62, smoothstep(0.30, 1.0, f)) * (0.92 + 0.16 * hash(vec2(strip, id + 9.0)));
	c = under > 0.0 ? paper * 0.72 : paper;
	PICO_OUT(c)
}
