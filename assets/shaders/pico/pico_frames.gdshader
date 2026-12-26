shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Stacked frames: sheets of card with smaller and smaller windows, one on top
// of the other, with the picture at the bottom.
#include "pico_common.gdshaderinc"

uniform float step_ = 0.066;
uniform float wear = 1.0;

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	float w = step_ * max(wear, 0.7);
	float k = e / w;
	float id = min(floor(k), 3.0);
	float f = k - id;
	vec3 deep = mix(vec3(luma(c)), c, 1.1);
	vec3 paper = id < 0.5 ? deep * 0.50 : (id < 1.5 ? mix(deep, cream, 0.62) : (id < 2.5 ? deep * 0.78 : deep));
	paper *= id > 0.5 ? mix(0.55, 1.0, smoothstep(0.0, 0.42, f)) : 1.0;     // (the shadow of the sheet above)
	c = paper;
	PICO_OUT(c)
}
