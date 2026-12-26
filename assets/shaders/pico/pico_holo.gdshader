shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Shiny sticker: a rainbow sheen over the picture and a wide white border
// with a thin dark line round it (two pico_rim).
#include "pico_common.gdshaderinc"

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	float t = (p.x + p.y * 0.8) * 0.75 + dot(normalize(VERTEX), vec3(2.2, 1.6, 0.0));
	vec3 rainbow = 0.55 + 0.45 * cos(6.2832 * (t + vec3(0.0, 0.33, 0.67)));
	float sheen = smoothstep(0.20, 0.0, abs(fract(t * 0.8) - 0.5));
	c = mix(c, c * 0.55 + rainbow * 0.55, 0.06 + 0.40 * sheen);
	c = mix(c, vec3(1.0), smoothstep(0.050, 0.030, abs(fract(t * 0.8 + 0.12) - 0.5)) * 0.75);
	c = mix(c * 0.6, c, smoothstep(0.004, 0.014, e));
	PICO_OUT(c)
}
