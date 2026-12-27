shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Beani's picoCAD models (PicoModels): the picture as drawn, every pixel
// crisp, lit by the scene.

uniform sampler2D tex : source_color, filter_nearest, repeat_disable;
uniform bool unlit = false;         // the same brightness in the dark (cheese on a rat's head)

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	ROUGHNESS = 0.95;
	if (unlit) {
		ALBEDO = vec3(0.0);
		EMISSION = c;
	} else {
		ALBEDO = c;
	}
}
