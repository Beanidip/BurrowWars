shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// What sticks out round a look: the model again, bigger and inside out, drawn
// behind it like pico_outline, but it can be bitten, torn, made of corrugated
// board or slipped to one side.
#include "pico_common.gdshaderinc"

uniform vec3 color : source_color = vec3(0.97, 0.93, 0.84);
uniform float width = 0.08;      // tenths of a block at the size the paw holds
uniform int kind = 0;            // 0 plain, 1 bites like a stamp, 2 torn, 3 corrugated board
uniform vec2 slip = vec2(0.0);   // moved this far across the screen

void vertex() {
	PICO_VERTEX
	float size = length(VERTEX) / max(length(CUSTOM2.xyz), 0.001);
	VERTEX += CUSTOM3.xyz * width * size;
	vec4 seen_at = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	seen_at.xy += slip * size * length(MODELVIEW_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * seen_at;
}

void fragment() {
	vec3 c = color;
	float e = edge();
	float a = along(e);
	float there = 1.0;
	if (kind == 1) {
		float pitch = 0.13;
		if (length(vec2((abs(fract(a / pitch) - 0.5)) * pitch, e)) < pitch * 0.33) { there = 0.0; }
	} else if (kind == 2) {
		vec2 q = vec2(a, dot(at, vec3(0.7)));
		if (e < noise(q * 9.0 + width * 40.0) * 0.045 + noise(q * 31.0) * 0.02 - 0.015) { there = 0.0; }
		c *= 0.9 + 0.2 * noise(vec2(a * 40.0, e * 40.0));
	} else if (kind == 3) {
		float w = abs(fract(a / 0.085) - 0.5) * 2.0;
		float t = clamp(e / width, 0.0, 1.0);
		float flute = 1.0 - smoothstep(0.14, 0.3, abs(t - 0.18 - w * 0.64));
		float liner = 1.0 - smoothstep(0.10, 0.2, t);
		c = mix(c * 0.42, c * 1.12, max(flute, liner));
	}
	ALBEDO = c;
	ALPHA = there;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
