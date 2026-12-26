shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Comic print: shade and shine in rows of ink dots on cream paper, a black
// line on every fold.
#include "pico_common.gdshaderinc"

uniform float dots = 17.0;       // dots a tenth of a block

void vertex() {
	PICO_VERTEX
}

float ink_dot(vec2 p, float amount) {
	vec2 q = fract(mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * p * dots) - 0.5;
	float r = sqrt(clamp(amount, 0.0, 1.0)) * 0.7;
	float w = clamp(fwidth(p.x * dots) + fwidth(p.y * dots), 0.02, 0.3);
	return 1.0 - smoothstep(r - w * 0.5, r + w * 0.5, length(q));
}

void fragment() {
	vec2 p = sheet();
	vec3 c = mix(cream * 0.95, texture(tex, UV).rgb, 0.9);
	// shade in dots of a deeper ink: more on the sides turned from the light, and toward the foot
	float shade = clamp(0.34 - face.y * 0.3 + face.x * 0.16 - at.y * 0.42, 0.0, 0.62);
	c = mix(c, c * c * 0.75 + c * 0.12, ink_dot(p, shade));
	c = mix(c, cream, ink_dot(p + 0.5 / dots, clamp(at.y * 0.5 - 0.06, 0.0, 0.22)) * 0.7);   // and a shine in pale ones
	c *= mix(0.12, 1.0, smoothstep(0.012, 0.022, edge()));   // the black line plate
	PICO_OUT(c)
}
