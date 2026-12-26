shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// The picture as Beani drew it, lit by the scene.
#include "pico_common.gdshaderinc"

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	PICO_OUT(c)
}
