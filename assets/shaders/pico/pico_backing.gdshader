shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Cardboard backing: the picture glued on a bigger piece of thick corrugated
// board, whose ends stick out all round (the board is pico_rim, kind 3).
#include "pico_common.gdshaderinc"

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	c = detail > 0.5 ? fibres(c, p) : c;
	c = mix(cream, c, smoothstep(0.018, 0.028, e));
	PICO_OUT(c)
}
