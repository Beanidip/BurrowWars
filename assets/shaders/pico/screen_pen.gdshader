shader_type canvas_item;
// Pen lines round everything: a brown ink line wherever the picture changes
// sharply, a little shaky, over slightly paler colours.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform vec3 ink : source_color = vec3(0.2, 0.13, 0.09);

float luma(vec2 uv) {
	return dot(texture(screen_tex, uv).rgb, vec3(0.4, 0.45, 0.15));
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * (1.0 / (SCREEN_PIXEL_SIZE.y * 720.0)) * 0.9;
	vec2 q = SCREEN_UV / SCREEN_PIXEL_SIZE * (720.0 * SCREEN_PIXEL_SIZE.y);
	vec2 uv = SCREEN_UV + px * 0.8 * vec2(sin(q.y * 0.11 + sin(q.x * 0.07)), sin(q.x * 0.13 + sin(q.y * 0.05)));
	float a = luma(uv + px * vec2(-1.0, -1.0)), b = luma(uv + px * vec2(1.0, -1.0));
	float c = luma(uv + px * vec2(-1.0, 1.0)), d = luma(uv + px * vec2(1.0, 1.0));
	float line = smoothstep(0.2, 0.5, abs(a - d) + abs(b - c));
	vec3 plain = texture(screen_tex, SCREEN_UV).rgb;
	vec3 col = mix(plain, vec3(1.0, 0.97, 0.9), 0.1);
	COLOR = vec4(mix(plain, mix(col, ink, line * 0.7), strength), 1.0);
}
