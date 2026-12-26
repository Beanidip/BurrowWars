shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// The plain brown box under a look whose sides are raised off it.
#include "pico_common.gdshaderinc"

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	vec3 c = kraft * (0.46 + 0.14 * sin(p.x * 60.0));
	c = mix(kraft * 1.2, c, smoothstep(0.012, 0.022, edge()));
	PICO_OUT(c)
}
