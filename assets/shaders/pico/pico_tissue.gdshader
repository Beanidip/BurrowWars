shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Stained glass in paper: a frame of black card with coloured tissue glued
// behind it, lit from the back.
#include "pico_common.gdshaderinc"

uniform float glow = 0.2;

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	vec2 px = 1.0 / vec2(textureSize(tex, 0));
	float differs = 0.0;
	for (int i = 0; i < 4; i++) {
		float a = float(i) * 1.5708;
		differs = max(differs, distance(texture(tex, UV + vec2(cos(a), sin(a)) * px * 0.24).rgb, c));
	}
	float wrinkle = noise(p * 5.0) * 0.6 + noise(turned(p, 0.6) * vec2(26.0, 6.0)) * 0.4;
	vec3 pane = mix(vec3(luma(c)), c, 1.25) * (0.72 + 0.62 * wrinkle);
	pane += c * smoothstep(0.05, 0.4, e) * 0.22;
	vec3 card = vec3(0.045, 0.04, 0.055) * (0.8 + 0.5 * noise(p * 40.0));
	float lead = max(1.0 - smoothstep(0.055, 0.066, e), smoothstep(0.10, 0.16, differs));
	c = mix(max(pane, vec3(0.0)), card, lead);
	EMISSION = c * glow * (1.0 - lead);
	PICO_OUT(c)
}
