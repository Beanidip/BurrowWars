shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Blueprint: white lines and a grid on deep coloured paper, in the colour of
// what is drawn, so a shield's team still shows.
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
	float top = max(max(c.r, c.g), c.b);
	float low = min(min(c.r, c.g), c.b);
	vec3 paper = mix(vec3(0.30, 0.32, 0.36), c / max(top, 0.01) * 0.52, smoothstep(0.12, 0.35, (top - low) / max(top, 0.01)));
	paper *= 0.92 + 0.14 * noise(p * 6.0);
	vec2 g = abs(fract(p / 0.16) - 0.5) * 0.16;
	float grid = smoothstep(0.070, 0.077, max(g.x, g.y)) * 0.26;
	float line = max(1.0 - smoothstep(0.016, 0.026, abs(e - 0.018)), borders(UV, c, 0.2));
	line = max(line, (1.0 - smoothstep(0.004, 0.012, abs(e - 0.075))) * 0.6);
	c = mix(paper, vec3(0.93, 0.97, 1.0), max(line, grid));
	PICO_OUT(c)
}
