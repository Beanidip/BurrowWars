shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Lino print: one thick layer of ink rolled on, with pale cuts where the
// gouge went round the edges.
#include "pico_common.gdshaderinc"

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	vec3 ink = mix(vec3(luma(c)), c, 1.25) * 0.86;
	float a = along(e);
	float cuts = abs(fract(e / 0.066 + (noise(vec2(a * 3.0, e * 4.0)) - 0.5) * 0.5) - 0.5) * 2.0;
	float width = 0.52 * (1.0 - smoothstep(0.04, 0.40, e)) * smoothstep(0.22, 0.5, noise(vec2(a * 5.5 + floor(e / 0.066) * 7.0, 2.0)));
	float cut = 1.0 - smoothstep(width - 0.06, width + 0.06, cuts);
	float bare = step(0.80, noise(p * 30.0)) * 0.6;               // (where the roller missed)
	c = mix(ink, cream, clamp(max(cut * step(0.05, width), bare), 0.0, 1.0));
	PICO_OUT(c)
}
