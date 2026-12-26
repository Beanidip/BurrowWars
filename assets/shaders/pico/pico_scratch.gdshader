shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Scratch art: black wax over bright paper, with the picture scratched out of
// it in strokes.
#include "pico_common.gdshaderinc"

void vertex() {
	PICO_VERTEX
}

float borders(vec2 uv, vec3 c, float reach) {
	// how close this is to where the picture changes colour
	vec2 px = reach / vec2(textureSize(tex, 0));
	float d = 0.0;
	for (int i = 0; i < 4; i++) {
		float a = float(i) * 1.5708;
		d = max(d, distance(texture(tex, uv + vec2(cos(a), sin(a)) * px).rgb, c));
	}
	return smoothstep(0.10, 0.16, d);
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	vec3 bright = mix(vec3(luma(c)), c, 1.3) * 1.18 + 0.05;
	float a = 0.6 + floor(luma(c) * 5.0) * 0.9;            // (each colour is scratched its own way)
	vec2 q = turned(p, a);
	float d = abs(fract(q.x / 0.085 + noise(q * vec2(2.0, 3.0)) * 0.5) - 0.5) * 2.0;
	float stroke = 1.0 - smoothstep(0.56, 0.72, d + (noise(q * vec2(20.0, 3.0)) - 0.5) * 0.5);
	float line = max(1.0 - smoothstep(0.012, 0.022, abs(e - 0.03)), 0.0);
	stroke *= (1.0 - borders(UV, c, 0.22)) * smoothstep(0.05, 0.065, e);
	c = mix(vec3(0.045, 0.045, 0.055), bright, max(stroke, line));
	PICO_OUT(c)
}
